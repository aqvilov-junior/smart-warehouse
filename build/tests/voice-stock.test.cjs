const { test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(path.join(__dirname,
    '../../SmartWareHouse/CommonTemplates/ЭкранГолосовогоЗапроса/Ext/Template.txt'), 'utf8');
const script = html.match(/<script>([\s\S]*?)<\/script>/)[1];

test('spoken address fetches stock from the current 1C publication and speaks the result', async () => {
    const elements = new Map();
    const spoken = [];
    const urls = [];
    let recognition;
    function element() {
        return {
            addEventListener(event, callback) { this[event] = callback; },
            append() {},
            replaceChildren() {}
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
            SpeechRecognition: class {
                constructor() { recognition = this; }
                start() { this.started = true; }
            },
            SpeechSynthesisUtterance: Utterance,
            speechSynthesis: { cancel() {}, speak(utterance) { spoken.push(utterance.text); } }
        },
        async fetch(url) {
            urls.push(url.pathname);
            return { ok: true, json: async () => ({
                address: 'A-1-1', items: [{ name: 'Вода питьевая', quantity: 6 }]
            }) };
        }
    });
    elements.get('voice').click();
    assert.equal(recognition.started, true);
    const say = transcript => recognition.onresult({ resultIndex: 0, results: [[{ transcript }]] });
    say('посторонняя команда');
    assert.equal(urls.length, 0);
    say('Остатки в ячейке А-1-1');
    await new Promise(resolve => setImmediate(resolve));
    assert.deepEqual(urls, ['/wms/hs/voice/stock/A-1-1']);
    assert.equal(elements.get('cell').textContent, 'Ячейка A-1-1');
    assert.match(spoken[0], /Вода питьевая, 6 единиц/);
    elements.get('replay').click();
    assert.deepEqual(spoken, [spoken[0], spoken[0]]);
});
