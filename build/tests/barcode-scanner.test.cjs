const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const path = require('node:path');
const { test } = require('node:test');
const vm = require('node:vm');

const templates = path.join(__dirname, '../../SmartWareHouse/DataProcessors/РабочееМестоКладовщика/Templates');
const zxingSource = readFileSync(path.join(templates, 'СканерZXing/Ext/Template.txt'), 'utf8');
const scannerSource = readFileSync(path.join(templates, 'КодСканера/Ext/Template.txt'), 'utf8');

function loadScanner({ legacy = false } = {}) {
    const html = readFileSync(path.join(templates, 'СканерШтрихкодов/Ext/Template.txt'), 'utf8')
        .replace('/* WMS_ZXING */', () => zxingSource)
        .replace('/* WMS_SCANNER */', () => scannerSource);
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
        clicks: [],
        click() { this.clicks.push(this.href); }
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

test('EAN-13 validation preserves leading zeros and rejects invalid checksums', () => {
    const scanner = loadScanner();
    assert.equal(scanner.isValidEAN13('2000000000404'), true);
    assert.equal(scanner.isValidEAN13('0000000000000'), true);
    assert.equal(scanner.isValidEAN13('2000000000402'), false);
    assert.equal(scanner.isValidEAN13('2000000000404\n'), false);
    assert.equal(scanner.isValidEAN13('invalid'), false);
});

test('the bundled ZXing fallback decodes an EAN-13 luminance image', () => {
    const scanner = loadScanner();
    assert.equal(/[\u0000-\u0008\u000b\u000c\u000e-\u001f]/.test(zxingSource), false,
        'the ZXing source can be serialized in an XML 1.0 string by 1C');

    const { pixels, width, height } = makeLabelPixels('11001101001110');
    assert.equal(scanner.decodeEAN13(scanner.ZXing, pixels, width, height), '2000000000015');
    const invalid = makeLabelPixels('11001101101100');
    assert.equal(scanner.decodeEAN13(scanner.ZXing, invalid.pixels, invalid.width, invalid.height), undefined);
    assert.equal(scanner.decodeEAN13(scanner.ZXing, pixels.fill(255), width, height), undefined);
});

test('a late detector error cannot close a newer camera and unloading leaves the document alone', async () => {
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
        addEventListener(name, handler) { listeners.set('window:' + name, handler); }
    };
    scanner.setupScanner(doc, win);
    const first = listeners.get('start:click')();
    await detectingFirst;
    listeners.get('cancel:click')();
    await listeners.get('start:click')();
    rejectFirstDetection(new Error('old video source closed'));
    await first;
    assert.deepEqual(stopped, [1, 0]);
    assert.deepEqual(elements.done.clicks, ['#wms-scan=test-session:2000000000015']);
    Object.defineProperty(elements.preview, 'hidden', {
        set() { assert.fail('an unloading document should not be changed'); }
    });
    listeners.get('window:pagehide')();
    assert.deepEqual(stopped, [1, 1]);
});

test('a camera session reports an unreadable label once per interval', async () => {
    const scanner = loadScanner();
    const { elements, listeners } = createScannerElements();
    Object.assign(elements.preview, { videoWidth: 640, play: async () => {} });
    const doc = {
        body: { dataset: { limit: '20', session: 'camera-session' } },
        getElementById(id) { return elements[id]; },
        createElement() { return { getContext: () => ({}) }; },
        addEventListener() {},
    };
    let time = 0;
    scanner.Date = { now: () => time };
    let frame;
    const win = {
        isSecureContext: true,
        navigator: { mediaDevices: { getUserMedia: async () => ({ getTracks: () => [] }) } },
        BarcodeDetector: class {
            static async getSupportedFormats() { return ['ean_13']; }
            async detect() { return []; }
        },
        setTimeout(handler) { frame = handler; return 1; },
        clearTimeout() {},
        addEventListener() {},
    };
    scanner.setupScanner(doc, win);
    await listeners.get('start:click')();
    assert.deepEqual(elements.done.clicks, []);
    time = 8100;
    await frame();
    assert.match(elements.status.textContent, /не удалось прочитать/i);
    time = 9000;
    await frame();
    assert.deepEqual(elements.done.clicks, ['#wms-scan=camera-session:unreadable']);
});

test('each selected label image counts as a separate read without a camera or HTTPS', async () => {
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
    assert.match(elements.status.textContent, /не удалось прочитать/i);
    assert.deepEqual(elements.done.clicks, ['#wms-scan=file-session:unreadable']);
    assert.equal(elements.files.value, '');

    elements.files.files = [
        Object.assign(first, { name: 'sku-0001.png', type: 'image/png' }),
        Object.assign(second, { name: 'sku-0002.png', type: 'image/png' }),
        { ...first, name: 'another-sku-0001.png' },
        blank
    ];
    elements.files.value = 'sku-0001.png';
    await readFiles();
    assert.deepEqual(elements.done.clicks, [
        '#wms-scan=file-session:unreadable',
        '#wms-scan=file-session:2000000000015,2000000000022,2000000000015,unreadable',
    ]);
    assert.equal(activeUrls.size, 0);
    assert.equal(elements.files.value, '');
});
