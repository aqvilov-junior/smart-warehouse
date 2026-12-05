const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const source = path.join(__dirname, '../../SmartWareHouse');
const html = fs.readFileSync(path.join(source,
    'CommonTemplates/ЭкранГолосовогоЗапроса/Ext/Template.txt'), 'utf8');
const script = html.match(/<script>([\s\S]*?)<\/script>/)[1];

test('1C publishes the stock query and grants the clerk access', () => {
    const service = fs.readFileSync(path.join(source, 'HTTPServices/ГолосСклада.xml'), 'utf8');
    const query = service.match(/<URLTemplate\b[^>]*>[\s\S]*?<\/URLTemplate>/g)
        .find(template => template.includes('<Template>/query</Template>'));
    assert.ok(query, 'The HTTP service must declare /query');
    assert.match(query, /<HTTPMethod>POST<\/HTTPMethod>\s*<Handler>ВыполнитьГолосовойЗапрос<\/Handler>/);

    const rights = fs.readFileSync(path.join(source, 'Roles/Кладовщик/Ext/Rights.xml'), 'utf8');
    assert.match(rights, /<name>HTTPService\.ГолосСклада\.URLTemplate\.Запрос\.Method\.Выполнить<\/name>\s*<right>\s*<name>Use<\/name>\s*<value>true<\/value>/);
});

function openVoicePage(stockForRequest, { hasMicrophone = true } = {}) {
    const elements = new Map();
    const spoken = [];
    const requests = [];
    let recognition;
    function element() {
        return {
            children: [],
            addEventListener(event, callback) { this[event] = callback; },
            append(...children) { this.children.push(...children); },
            replaceChildren() { this.children = []; }
        };
    }
    const document = {
        createElement: element,
        getElementById(id) {
            if (!elements.has(id)) elements.set(id, element());
            return elements.get(id);
        }
    };
    class Utterance { constructor(text) { this.text = text; } }
    vm.runInNewContext(script, {
        document, URL, AbortController, SpeechSynthesisUtterance: Utterance,
        location: new URL('https://warehouse.example/wms/hs/voice/app'),
        window: {
            isSecureContext: true,
            SpeechRecognition: hasMicrophone ? class {
                constructor() { recognition = this; }
                start() { this.started = true; }
            } : undefined,
            SpeechSynthesisUtterance: Utterance,
            speechSynthesis: { cancel() {}, speak(utterance) { spoken.push(utterance.text); } }
        },
        async fetch(url, options) {
            const body = JSON.parse(options.body);
            requests.push({ path: url.pathname + url.search, method: options.method, cache: options.cache, body });
            return { ok: true, json: async () => stockForRequest(body) };
        }
    });
    return {
        elements, spoken, requests,
        async say(...phrases) {
            if (!recognition.started) {
                elements.get('voice').click();
                assert.equal(recognition.started, true);
            }
            recognition.onresult({ resultIndex: 0, results: [phrases.map(transcript => ({ transcript }))] });
            await new Promise(resolve => setImmediate(resolve));
        },
        async type(query) {
            elements.get('address').value = query;
            elements.get('lookup').submit({ preventDefault() {} });
            await new Promise(resolve => setImmediate(resolve));
        },
        stockLines() {
            return elements.get('items').children.map(item => item.children.map(child => child.textContent));
        }
    };
}

test('spoken cell request sends alternatives to the current publication and speaks the result', async () => {
    const { elements, spoken, requests, say } = openVoicePage(() => ({
        address: 'A-1-1', items: [{ name: 'Вода питьевая', quantity: 6 }]
    }));
    await say('Остатки в ячейке неразборчиво', 'Остатки в ячейке А один один');
    assert.deepEqual(requests, [{
        path: '/wms/hs/voice/query', method: 'POST', cache: 'no-store',
        body: ['Остатки в ячейке неразборчиво', 'Остатки в ячейке А один один']
    }]);
    assert.equal(elements.get('cell').textContent, 'Ячейка A-1-1');
    assert.match(spoken[0], /Вода питьевая, 6 единиц/);
    elements.get('replay').click();
    assert.deepEqual(spoken, [spoken[0], spoken[0]]);
});

test('unclear address, missing cell and empty cell have distinct messages', async () => {
    const { elements, spoken, say } = openVoicePage(([phrase]) => {
        if (phrase === 'Остатки в ячейке А-99-99') return { error: 'Ячейка A-99-99 не найдена.', address: 'A-99-99' };
        if (phrase === 'Остатки в ячейке А-1-2') return { address: 'A-1-2', items: [] };
        return { error: 'Адрес не распознан. Скажите «Остатки в ячейке А-1-1».' };
    });
    await say('Остатки в ячейке А-1-2');
    assert.equal(elements.get('empty').hidden, false);
    assert.match(spoken[0], /пуста/);
    await say('Остатки в ячейке неразборчиво');
    assert.match(elements.get('status').textContent, /^Адрес не распознан/);
    assert.equal(elements.get('result').hidden, true);
    await say('Остатки в ячейке А-99-99');
    assert.equal(elements.get('status').textContent, 'Ячейка A-99-99 не найдена.');
    assert.equal(elements.get('result').hidden, true);
});

test('repeating a product request displays the new cell quantities after a move', async () => {
    let cells = [{ address: 'A-1-1', quantity: 10 }];
    const { elements, spoken, requests, say, stockLines } = openVoicePage(() => ({
        products: [{ name: 'Вода питьевая', sku: 'SKU-0001', quantity: 10, cells }]
    }));
    await say('Где лежит SKU-0001');
    assert.deepEqual(stockLines(), [['Вода питьевая (SKU-0001)', 'Всего 10 ед.'], ['A-1-1', '10 ед.']]);
    cells = [{ address: 'A-1-1', quantity: 6 }, { address: 'A-1-2', quantity: 4 }];
    await say('Где лежит SKU-0001');
    assert.equal(requests.length, 2);
    assert.equal(requests[1].cache, 'no-store');
    assert.deepEqual(stockLines(), [['Вода питьевая (SKU-0001)', 'Всего 10 ед.'], ['A-1-1', '6 ед.'], ['A-1-2', '4 ед.']]);
    assert.equal(elements.get('empty').hidden, true);
    assert.match(spoken[1], /Ячейка А, 1, 2, 4 единицы/);
    cells = [{ address: 'A-1-2', quantity: 10 }];
    await say('Где лежит SKU-0001');
    assert.deepEqual(stockLines(), [['Вода питьевая (SKU-0001)', 'Всего 10 ед.'], ['A-1-2', '10 ед.']]);
});

test('a short product name shows each matching variant with its own cell quantities', async () => {
    const products = [
        { name: 'Губки кухонные 1 л', sku: 'SKU-0061', quantity: 9, cells: [{ address: 'B-1-12', quantity: 9 }] },
        { name: 'Губки кухонные стандарт', sku: 'SKU-0029', quantity: 18, cells: [{ address: 'A-1-16', quantity: 18 }] }
    ];
    const { requests, say, stockLines } = openVoicePage(() => ({ products }));
    for (const phrase of ['Губки кухонные', 'Кухонные губки']) {
        await say(phrase);
        assert.deepEqual(stockLines(), [
            ['Губки кухонные 1 л (SKU-0061)', 'Всего 9 ед.'], ['B-1-12', '9 ед.'],
            ['Губки кухонные стандарт (SKU-0029)', 'Всего 18 ед.'], ['A-1-16', '18 ед.']
        ]);
    }
    assert.deepEqual(requests.map(request => request.body), [['Губки кухонные'], ['Кухонные губки']]);
});

test('one text field searches for products and cell addresses without speech recognition', async () => {
    const { elements, requests, type, stockLines } = openVoicePage(([query]) => {
        if (query === 'B-1-12') {
            return { address: 'B-1-12', items: [{ name: 'Губки кухонные 1 л', quantity: 9 }] };
        }
        return {
            products: [
                { name: 'Губки кухонные 1 л', sku: 'SKU-0061', quantity: 9, cells: [{ address: 'B-1-12', quantity: 9 }] }
            ]
        };
    }, { hasMicrophone: false });

    await type('  Где кухонные губки лежат? ');
    assert.equal(elements.get('voice').disabled, true);
    assert.deepEqual(stockLines(), [['Губки кухонные 1 л (SKU-0061)', 'Всего 9 ед.'], ['B-1-12', '9 ед.']]);
    await type('B-1-12');
    assert.equal(elements.get('cell').textContent, 'Ячейка B-1-12');
    assert.deepEqual(stockLines(), [['Губки кухонные 1 л', '9 ед.']]);
    assert.deepEqual(requests.map(request => [request.path, request.body]), [
        ['/wms/hs/voice/query?manual=1', ['Где кухонные губки лежат?']],
        ['/wms/hs/voice/query?manual=1', ['B-1-12']]
    ]);
});
