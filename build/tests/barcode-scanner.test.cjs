const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');
const vm = require('node:vm');

const templates = path.join(__dirname, '../../SmartWareHouse/DataProcessors/РабочееМестоКладовщика/Templates');

function loadScanner() {
    const html = readFileSync(path.join(templates, 'СканерШтрихкодов/Ext/Template.txt'), 'utf8');
    const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
    assert.ok(scripts.length > 0, 'scanner JavaScript is present in the template');
    const context = vm.createContext({});
    vm.runInContext('globalThis.window = globalThis; globalThis.self = globalThis;', context);
    vm.runInContext(scripts.at(-1)[1], context);
    return context;
}

test('one camera session keeps unique EAN-13 strings and limits current-task mode', () => {
    const scanner = loadScanner();
    const batch = scanner.createScanBuffer(20);
    batch.add('2000000000015');
    batch.add('2000000000015');
    batch.add('0000000000000');
    batch.add('2000000000022');
    batch.add('invalid');
    assert.deepEqual(Array.from(batch.values()), ['2000000000015', '0000000000000', '2000000000022']);

    const currentTask = scanner.createScanBuffer(1);
    currentTask.add('2000000000022');
    currentTask.add('2000000000015');
    assert.deepEqual(Array.from(currentTask.values()), ['2000000000022']);
});

test('the bundled ZXing fallback decodes an EAN-13 luminance image', () => {
    const scanner = loadScanner();
    const library = readFileSync(path.join(templates, 'СканерZXing/Ext/Template.txt'), 'utf8');
    assert.equal(/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(library), false,
        'the ZXing source can be serialized in an XML 1.0 string by 1C');
    vm.runInContext(library, scanner);

    // EAN-13 symbol for 2000000000015, including quiet zones.
    const bits = [
        '00000000000', '101',
        '0001101', '0001101', '0100111', '0100111', '0001101', '0100111',
        '01010',
        '1110010', '1110010', '1110010', '1110010', '1100110', '1001110',
        '101', '0000000'
    ].join('');
    const row = Uint8ClampedArray.from([...bits].flatMap(bit => Array(3).fill(bit === '1' ? 0 : 255)));
    const pixels = new Uint8ClampedArray(row.length * 52);
    for (let y = 0; y < 52; y += 1) {
        pixels.set(row, y * row.length);
    }
    assert.equal(scanner.decodeEAN13(scanner.ZXing, pixels, row.length, 52), '2000000000015');
    assert.equal(scanner.decodeEAN13(scanner.ZXing, pixels.fill(255), row.length, 52), undefined);
});

test('a late detector error cannot close a newer camera session', async () => {
    const scanner = loadScanner();
    const listeners = new Map();
    const elements = Object.fromEntries(['preview', 'status', 'start', 'done', 'cancel'].map(id => [id, {
        addEventListener(event, handler) { listeners.set(id + ':' + event, handler); },
        setAttribute(name, value) { this[name] = value; }
    }]));
    Object.assign(elements.preview, { videoWidth: 640, srcObject: null, play: async () => {} });
    const stopped = [0, 0];
    let opened = 0;
    let detectionCount = 0;
    let firstDetectionStarted;
    let rejectFirstDetection;
    const detectingFirst = new Promise(resolve => { firstDetectionStarted = resolve; });

    const doc = {
        body: { dataset: { limit: '20', session: 'test-session' } },
        getElementById(id) { return elements[id]; },
        createElement() { return { getContext: () => ({}) }; },
        addEventListener() {}
    };
    const win = {
        isSecureContext: true,
        navigator: { mediaDevices: { async getUserMedia() {
            const index = opened++;
            return { getTracks: () => [{ stop() { stopped[index] += 1; } }] };
        } } },
        BarcodeDetector: class {
            static async getSupportedFormats() { return ['ean_13']; }
            async detect() {
                if (detectionCount++ === 0) {
                    return new Promise((resolve, reject) => {
                        rejectFirstDetection = reject;
                        firstDetectionStarted();
                    });
                }
                return [{ format: 'ean_13', rawValue: '2000000000015' }];
            }
        },
        setTimeout() { return 1; },
        clearTimeout() {},
        addEventListener() {}
    };
    scanner.setupScanner(doc, win);
    const first = listeners.get('start:click')();
    await detectingFirst;
    listeners.get('cancel:click')();
    await listeners.get('start:click')();
    rejectFirstDetection(new Error('old video source closed'));
    await first;
    assert.deepEqual(stopped, [1, 0]);
    assert.equal(elements.done.href, '#wms-scan=test-session:2000000000015');
    listeners.get('done:click')({ preventDefault() { assert.fail('a scanned result should be sent'); } });
    assert.deepEqual(stopped, [1, 1]);
});
