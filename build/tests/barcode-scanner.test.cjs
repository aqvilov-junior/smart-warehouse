const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');
const vm = require('node:vm');

const templates = path.join(__dirname, '../../SmartWareHouse/DataProcessors/РабочееМестоКладовщика/Templates');
const zxingSource = readFileSync(path.join(templates, 'СканерZXing/Ext/Template.txt'), 'utf8');

function loadScanner({ legacy = false } = {}) {
    const html = readFileSync(path.join(templates, 'СканерШтрихкодов/Ext/Template.txt'), 'utf8')
        .replace('/* WMS_ZXING */', () => zxingSource);
    const context = vm.createContext({});
    vm.runInContext('this.window = this; this.self = this;', context);
    if (legacy) {
        vm.runInContext('delete this.globalThis; delete this.BigInt;', context);
    }
    for (const [, script] of html.matchAll(/<script>([\s\S]*?)<\/script>/g)) {
        vm.runInContext(script, context);
    }
    return context;
}

function createScannerElements() {
    const listeners = new Map();
    const elements = Object.fromEntries(['preview', 'status', 'start', 'done', 'cancel', 'files'].map(id => [id, {
        addEventListener(event, handler) { listeners.set(id + ':' + event, handler); },
        setAttribute(name, value) { this[name] = value; }
    }]));
    return { elements, listeners };
}

function makeLabelPixels(lastDigits) {
    // Both samples start with 20000000000. The right half encodes the last two digits.
    const bits = [
        '00000000000', '101',
        '0001101', '0001101', '0100111', '0100111', '0001101', '0100111',
        '01010',
        '1110010', '1110010', '1110010', '1110010', lastDigits,
        '101', '0000000'
    ].join('');
    const row = Uint8ClampedArray.from([...bits].flatMap(bit => Array(3).fill(bit === '1' ? 0 : 255)));
    const height = 52;
    const pixels = new Uint8ClampedArray(row.length * height);
    for (let y = 0; y < height; y += 1) {
        pixels.set(row, y * row.length);
    }
    return { pixels, width: row.length, height };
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
    assert.equal(/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(zxingSource), false,
        'the ZXing source can be serialized in an XML 1.0 string by 1C');

    const { pixels, width, height } = makeLabelPixels('11001101001110');
    assert.equal(scanner.decodeEAN13(scanner.ZXing, pixels, width, height), '2000000000015');
    assert.equal(scanner.decodeEAN13(scanner.ZXing, pixels.fill(255), width, height), undefined);
});

test('a late detector error cannot close a newer camera session', async () => {
    const scanner = loadScanner();
    const { elements, listeners } = createScannerElements();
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

test('selected label files are decoded and deduplicated without a camera or HTTPS', async () => {
    const scanner = loadScanner({ legacy: true });
    const { elements, listeners } = createScannerElements();
    const first = makeLabelPixels('11001101001110');
    const second = makeLabelPixels('11011001101100');
    const blank = makeLabelPixels('11001101001110');
    blank.pixels.fill(255);
    const activeUrls = new Map();
    let urlId = 0;
    let currentPixels;
    const canvas = {
        drawImage(image) { currentPixels = image.fixture.pixels; },
        getImageData() {
            const data = new Uint8ClampedArray(currentPixels.length * 4);
            currentPixels.forEach((value, index) => {
                data.fill(value, index * 4, index * 4 + 3);
                data[index * 4 + 3] = 255;
            });
            return { data };
        },
        fillRect() {},
        rotate() {},
        translate() {}
    };
    const doc = {
        body: { dataset: { limit: '20', session: 'file-session' } },
        getElementById(id) { return elements[id]; },
        createElement() { return { getContext: () => canvas }; },
        addEventListener() {}
    };
    const win = {
        isSecureContext: false,
        navigator: {},
        ZXing: scanner.ZXing,
        Image: class {
            set src(url) {
                assert.match(url, /^data:image\/png;base64,/);
                this.fixture = activeUrls.get(url);
                activeUrls.delete(url);
                this.naturalWidth = this.fixture.width;
                this.naturalHeight = this.fixture.height;
                this.onload();
            }
        },
        FileReader: class {
            readAsDataURL(file) {
                if (!elements.files.value) {
                    this.onerror();
                    return;
                }
                this.result = 'data:image/png;base64,' + ++urlId;
                activeUrls.set(this.result, file);
                this.onload();
            }
        },
        clearTimeout() {},
        addEventListener() {}
    };
    scanner.setupScanner(doc, win);
    const readFiles = listeners.get('files:change');
    assert.equal(typeof readFiles, 'function', 'the scanner accepts image files');
    elements.files.files = [Object.assign(blank, { name: 'blank.png', type: 'image/png' })];
    elements.files.value = 'blank.png';
    await readFiles();
    assert.match(elements.status.textContent, /не найден/i);
    assert.equal(elements.done.href, undefined);
    assert.equal(elements.files.value, '');

    elements.files.files = [
        Object.assign(first, { name: 'sku-0001.png', type: 'image/png' }),
        Object.assign(second, { name: 'sku-0002.png', type: 'image/png' }),
        first
    ];
    elements.files.value = 'sku-0001.png';
    await readFiles();
    assert.equal(elements.done.href, '#wms-scan=file-session:2000000000015,2000000000022');
    assert.equal(activeUrls.size, 0);
    assert.equal(elements.files.value, '');
});
