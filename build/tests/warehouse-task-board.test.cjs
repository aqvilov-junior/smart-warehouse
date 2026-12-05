const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');
const vm = require('node:vm');

const source = path.join(__dirname, '../../SmartWareHouse');
const html = readFileSync(path.join(source, 'CommonTemplates/ЭкранГолосовогоЗапроса/Ext/Template.txt'), 'utf8');
const scanner = readFileSync(path.join(source,
    'DataProcessors/РабочееМестоКладовщика/Templates/КодСканера/Ext/Template.txt'), 'utf8');
const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)]
    .map(([, script]) => script.replace('/* WMS_SCANNER */', () => scanner));

class Element {
    children = [];
    events = new Map();
    textContent = '';
    addEventListener(name, handler) { this.events.set(name, handler); }
    click() { return this.events.get('click')?.(); }
    append(...items) { this.children.push(...items); }
    replaceChildren() { this.children = []; }
    setAttribute() {}
    focus() {}
}

function openWorkplace() {
    const water = { id: 'a1', sku: 'SKU-0001', name: 'Вода', source: 'A-1-2', destination: '', quantity: 2, requiredScans: 2 };
    const rice = { id: 'a2', sku: 'SKU-0002', name: 'Рис', source: 'A-1-3', destination: '', quantity: 3, requiredScans: 3 };
    const corn = { id: 'b1', sku: 'SKU-0003', name: 'Кукуруза', source: 'A-1-3', destination: 'B-1-3', quantity: 1, requiredScans: 1 };
    const tasks = [
        { id: 'a', number: '1', operation: 'Отбор', positions: [water, rice] },
        { id: 'b', number: '2', operation: 'Перемещение', positions: [corn] },
    ];
    const replies = new Map([
        ['a:2000000000015', ['a1']],
        ['a:2000000000022', ['a2']],
        ['b:2000000000039', ['b1']],
    ]);
    const elements = new Map();
    const get = id => {
        if (!elements.has(id)) elements.set(id, new Element());
        return elements.get(id);
    };
    const requests = [];
    const spoken = [];
    const frames = new Map();
    let frameId = 0;
    let barcode;
    let recognition;
    let deferScan;
    let stopped = 0;
    let time = 0;
    Object.assign(get('barcode-video'), { videoWidth: 640, play: async () => {} });
    const document = {
        getElementById: get,
        createElement(tag) { return tag === 'canvas' ? { getContext: () => ({}) } : new Element(); },
        addEventListener() {},
    };
    const response = (status, data) => ({ status, ok: status < 300, json: async () => data });
    const window = {
        isSecureContext: true,
        navigator: { mediaDevices: { getUserMedia: async () => ({
            getTracks: () => [{ stop() { stopped += 1; } }],
        }) } },
        BarcodeDetector: class {
            static async getSupportedFormats() { return ['ean_13']; }
            async detect() { return [{ format: 'ean_13', rawValue: barcode }]; }
        },
        webkitSpeechRecognition: class {
            constructor() { recognition = this; }
        },
        SpeechSynthesisUtterance: class {
            constructor(text) { this.text = text; }
        },
        speechSynthesis: { cancel() {}, speak(utterance) { spoken.push(utterance.text); } },
        setTimeout(handler) { frames.set(++frameId, handler); return frameId; },
        clearTimeout(id) { frames.delete(id); },
        addEventListener() {},
    };
    const env = vm.createContext({
        document, window, URL, AbortController, SpeechSynthesisUtterance: window.SpeechSynthesisUtterance,
        Date: { now: () => time },
        location: { pathname: '/wms/hs/voice/app', origin: 'https://warehouse.local' },
        async fetch(url, options) {
            const endpoint = url.pathname.replace('/wms/hs/voice/', '');
            const body = options.body ? JSON.parse(options.body) : undefined;
            requests.push({ endpoint, body });
            if (endpoint === 'tasks') return response(200, { tasks });
            assert.equal(options.headers['X-WMS-Request'], '1');
            const [, task, action] = endpoint.split('/');
            if (action === 'scan') {
                if (deferScan) {
                    await new Promise(resolve => deferScan(resolve));
                    deferScan = undefined;
                }
                const positions = replies.get(task + ':' + body.barcode);
                return positions ? response(200, { positions }) : response(422, { error: 'Товар из другого задания.' });
            }
            tasks.splice(tasks.findIndex(item => item.id === task), 1);
            return response(200, { confirmed: body.positions.length });
        },
    });
    for (const script of scripts) vm.runInContext(script, env);
    return {
        get, requests, spoken, tasks, replies,
        async ready() { await new Promise(resolve => setImmediate(resolve)); },
        async scan(code) {
            barcode = code;
            const frame = frames.entries().next().value;
            if (!frame) return get('start-camera').click();
            frames.delete(frame[0]);
            return frame[1]();
        },
        async presentAgain(code) {
            await this.scan(undefined);
            time += 1300;
            await this.scan(code);
        },
        speak(text) {
            recognition.onresult({ resultIndex: 0, results: [[{ transcript: text }]] });
        },
        defer() {
            return new Promise(started => { deferScan = started; });
        },
        stops() { return stopped; },
    };
}

test('only the selected assignment advances, speaks the next location and posts its complete checklist', async () => {
    const page = openWorkplace();
    await page.ready();
    page.get('task-list').children[0].children[0].click();
    const row = index => page.get('positions').children[index].children;
    assert.equal(page.get('confirm-task').disabled, true);
    assert.match(row(0)[1].textContent, /0\/2/);
    await page.get('confirm-task').click();
    assert.deepEqual(page.requests.map(item => item.endpoint), ['tasks']);

    await page.scan('2000000000039');
    assert.match(page.get('scan-error').textContent, /другого задания/);
    assert.equal(page.get('task-progress').textContent, 'Сверено 0 из 2');

    await page.scan('2000000000015');
    assert.equal(row(0)[0].textContent, '○');
    assert.match(row(0)[1].textContent, /1\/2/);
    await page.scan('2000000000015');
    assert.match(row(0)[1].textContent, /1\/2/, 'a label held in view cannot add a second unit');
    await page.presentAgain('2000000000015');
    assert.equal(row(0)[0].textContent, '✓');
    assert.match(row(0)[1].textContent, /2\/2/);
    await page.presentAgain('2000000000015');
    assert.match(row(0)[1].textContent, /2\/2/, 'an extra scan cannot exceed the plan');
    assert.equal(page.get('scan-error').textContent, '');
    assert.equal(page.get('confirm-task').disabled, true);
    page.speak('Следующая позиция.');
    assert.match(page.spoken.at(-1), /Рис.*3 единицы.*A-1-3/);

    await page.scan('2000000000022');
    await page.presentAgain('2000000000022');
    assert.match(row(1)[1].textContent, /2\/3/);
    assert.equal(page.get('confirm-task').disabled, true);
    await page.presentAgain('2000000000022');
    assert.equal(page.get('task-progress').textContent, 'Сверено 2 из 2');
    assert.equal(page.get('confirm-task').disabled, false);
    await page.get('confirm-task').click();
    assert.deepEqual(page.requests.find(item => item.endpoint.endsWith('/confirm')), {
        endpoint: 'tasks/a/confirm',
        body: { positions: [
            { id: 'a1', barcode: '2000000000015', scans: 2 },
            { id: 'a2', barcode: '2000000000022', scans: 3 },
        ] },
    });
    assert.equal(page.stops(), 1);
    assert.equal(page.get('task-list').children.length, 1);
    page.get('task-list').children[0].children[0].click();
    assert.equal(page.get('task-progress').textContent, 'Сверено 0 из 1');
    assert.equal(page.get('confirm-task').disabled, true);
});

test('leaving an assignment cancels its camera and ignores a late scan response', async () => {
    const page = openWorkplace();
    await page.ready();
    page.get('task-list').children[0].children[0].click();
    const started = page.defer();
    const scanning = page.scan('2000000000015');
    const resolve = await started;
    page.get('back-to-tasks').click();
    page.get('task-list').children[1].children[0].click();
    resolve();
    await scanning;
    assert.equal(page.stops(), 1);
    assert.equal(page.get('positions').children[0].children[0].textContent, '○');
    assert.equal(page.get('confirm-task').disabled, true);
});

test('a shared product code requires a separate scan and address selection for each position', async () => {
    const page = openWorkplace();
    const [first, second] = page.tasks[0].positions;
    Object.assign(first, { quantity: 1, requiredScans: 1 });
    Object.assign(second, { sku: first.sku, name: first.name, quantity: 1, requiredScans: 1 });
    page.replies.set('a:2000000000015', ['a1', 'a2']);
    await page.ready();
    page.get('task-list').children[0].children[0].click();
    await page.scan('2000000000015');
    const choices = page.get('scan-choice');
    assert.equal(choices.children.length, 3);
    assert.equal(page.get('task-progress').textContent, 'Сверено 0 из 2');
    choices.children[1].click();
    assert.equal(page.get('task-progress').textContent, 'Сверено 1 из 2');

    await page.scan('2000000000015');
    assert.equal(choices.children.length, 0, 'a label held in view cannot advance another position');
    page.get('stop-camera').click();
    await page.scan('2000000000015');
    assert.equal(choices.children.length, 2);
    choices.children[1].click();
    assert.equal(page.get('confirm-task').disabled, false);
});
