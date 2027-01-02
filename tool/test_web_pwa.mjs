import assert from 'node:assert/strict';
import { createHash, webcrypto } from 'node:crypto';
import { mkdir, readFile, rm, writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import vm from 'node:vm';
import { buildWebPwa } from './build_web_pwa.mjs';

const projectRoot = resolve(fileURLToPath(new URL('..', import.meta.url)));
const fixtureRoot = resolve(projectRoot, `.web-pwa-test-${process.pid}`);
const sha256 = (contents) =>
  createHash('sha256').update(contents).digest('hex').slice(0, 8);

function cacheEntry(path, text, hashed = false) {
  const contents = Buffer.from(text);
  const hash = sha256(contents);
  const url = hashed
    ? path.replace(/(\.[^/.]+)$/, `.${hash}$1`)
    : path;
  return { url, hash, size: contents.length, urlHashed: hashed, contents };
}

async function writeFixture(root, entries) {
  for (const entry of entries) {
    const path = resolve(root, ...entry.url.split('/'));
    await mkdir(dirname(path), { recursive: true });
    await writeFile(path, entry.contents);
  }
  await writeFile(
    resolve(root, 'precache_manifest.json'),
    JSON.stringify({
      version: 1,
      entries: entries.map(({ url, hash, size, urlHashed }) => ({
        url,
        hash,
        size,
        urlHashed,
      })),
    }),
  );
}

function makeWorkerContext(worker, entries, { corruptUrl } = {}) {
  const listeners = new Map();
  const storedCaches = new Map();
  const scope = 'https://app.test/game/';
  let fetchCount = 0;
  let online = true;

  const caches = {
    async open(name) {
      if (!storedCaches.has(name)) storedCaches.set(name, new Map());
      const store = storedCaches.get(name);
      return {
        async put(key, response) {
          store.set(typeof key === 'string' ? key : key.url, response.clone());
        },
        async match(key) {
          const response = store.get(typeof key === 'string' ? key : key.url);
          return response?.clone();
        },
      };
    },
    async keys() {
      return [...storedCaches.keys()];
    },
    async delete(name) {
      return storedCaches.delete(name);
    },
  };
  storedCaches.set('iron-ascent-shell-old', new Map());

  const fetch = async (input) => {
    fetchCount++;
    if (!online) throw new Error('network offline');
    const url = new URL(typeof input === 'string' ? input : input.url);
    const relativeUrl = decodeURIComponent(url.pathname.slice(new URL(scope).pathname.length));
    const entry = entries.find((item) => item.url === relativeUrl);
    if (!entry) return new Response('missing', { status: 404 });
    return new Response(
      entry.url === corruptUrl ? Buffer.from('wrong payload') : entry.contents,
      { status: 200 },
    );
  };

  const self = {
    registration: { scope },
    location: { origin: new URL(scope).origin },
    addEventListener(type, handler) {
      listeners.set(type, handler);
    },
  };
  vm.runInNewContext(worker, {
    self,
    caches,
    fetch,
    crypto: webcrypto,
    URL,
    Response,
    console,
  });

  const dispatch = (type, request) => {
    const pending = [];
    let response;
    listeners.get(type)({
      request,
      waitUntil(promise) {
        pending.push(promise);
      },
      respondWith(promise) {
        response = Promise.resolve(promise);
      },
    });
    return { pending, response };
  };

  return {
    caches,
    dispatch,
    goOffline() {
      online = false;
    },
    fetchCount: () => fetchCount,
    storedCaches,
  };
}

async function main() {
  await rm(fixtureRoot, { recursive: true, force: true });
  try {
    const entries = [
      cacheEntry('index.html', '<html>IRON ASCENT</html>'),
      cacheEntry('flutter_bootstrap.js', 'loader config'),
      cacheEntry('flutter.js', 'flutter loader'),
      cacheEntry('manifest.json', '{"name":"IRON ASCENT"}'),
      cacheEntry('icons/Icon-192.png', 'icon 192'),
      cacheEntry('icons/Icon-512.png', 'icon 512'),
      cacheEntry('main.dart.js', 'compiled Flutter entrypoint', true),
      cacheEntry(
        'assets/packages/purchases_flutter/assets/web/purchases_js_hybrid_mappings.js',
        'RevenueCat hybrid mappings',
        true,
      ),
      cacheEntry('assets/assets/data/quests.json', '{"quest":"start"}', true),
      cacheEntry('assets/assets/models/player.glb', 'glb model', true),
      cacheEntry('assets/flutter_scene_generated/scene.test.2893c73f.fsceneb', 'scene bytes', true),
      cacheEntry('canvaskit/canvaskit.js', 'local CanvasKit js'),
      cacheEntry('canvaskit/canvaskit.wasm', 'local CanvasKit wasm'),
    ];
    const revenueCatAssetPath =
      'assets/packages/purchases_flutter/assets/web/purchases_js_hybrid_mappings.js';
    const revenueCatAsset = entries.find((entry) =>
      entry.url.startsWith(
        'assets/packages/purchases_flutter/assets/web/purchases_js_hybrid_mappings.',
      ),
    );
    const workerEntries = entries.map((entry) =>
      entry === revenueCatAsset
        ? { ...entry, url: revenueCatAssetPath, urlHashed: false }
        : entry,
    );

    await writeFixture(fixtureRoot, entries);
    await writeFile(
      resolve(fixtureRoot, 'canvaskit/canvaskit.js.symbols'),
      'debug symbols',
    );
    const first = await buildWebPwa(fixtureRoot);
    const workerPath = resolve(fixtureRoot, 'service-worker.js');
    const firstWorker = await readFile(workerPath, 'utf8');
    assert.equal(
      await readFile(resolve(fixtureRoot, revenueCatAssetPath), 'utf8'),
      'RevenueCat hybrid mappings',
    );
    assert.match(
      firstWorker,
      /assets\/packages\/purchases_flutter\/assets\/web\/purchases_js_hybrid_mappings\.js/,
    );
    assert.doesNotMatch(
      firstWorker,
      /purchases_js_hybrid_mappings\.[a-f0-9]{8}\.js/i,
    );
    assert.match(firstWorker, /assets\/assets\/data\//);
    assert.match(firstWorker, /assets\/assets\/models\//);
    assert.match(firstWorker, /assets\/flutter_scene_generated\//);
    assert.match(firstWorker, /canvaskit\/canvaskit\.wasm/);
    assert.doesNotMatch(firstWorker, /skipWaiting|clients\.claim/);

    const updatedEntries = entries.map((entry) => ({ ...entry }));
    const model = updatedEntries.find((entry) => entry.url.includes('/models/'));
    model.contents = Buffer.from('updated model bytes');
    model.hash = sha256(model.contents);
    model.size = model.contents.length;
    model.url = model.url.replace(/\.[a-f0-9]{8}\.glb$/i, `.${model.hash}.glb`);
    await rm(resolve(fixtureRoot, 'assets/assets/models'), { recursive: true, force: true });
    await writeFixture(fixtureRoot, updatedEntries);
    const second = await buildWebPwa(fixtureRoot);
    assert.notEqual(first.cacheName, second.cacheName);

    await rm(resolve(fixtureRoot, 'assets/assets/models'), { recursive: true, force: true });
    await writeFixture(fixtureRoot, entries);
    await buildWebPwa(fixtureRoot);
    const worker = await readFile(workerPath, 'utf8');
    const context = makeWorkerContext(worker, workerEntries);
    const install = context.dispatch('install');
    await Promise.all(install.pending);
    assert.equal((await context.caches.keys()).includes(first.cacheName), true);

    const activate = context.dispatch('activate');
    await Promise.all(activate.pending);
    assert.equal((await context.caches.keys()).includes('iron-ascent-shell-old'), false);

    const requestsBeforeOffline = context.fetchCount();
    context.goOffline();
    const navigation = context.dispatch('fetch', {
      method: 'GET',
      mode: 'navigate',
      url: 'https://app.test/game/',
    });
    assert.equal(await (await navigation.response).text(), '<html>IRON ASCENT</html>');

    const asset = entries.find((entry) => entry.url.includes('/models/'));
    const modelRequest = context.dispatch('fetch', {
      method: 'GET',
      mode: 'cors',
      url: `https://app.test/game/${asset.url}`,
    });
    assert.equal(await (await modelRequest.response).text(), 'glb model');
    const revenueCatRequest = context.dispatch('fetch', {
      method: 'GET',
      mode: 'cors',
      url: `https://app.test/game/${revenueCatAssetPath}`,
    });
    assert.equal(
      await (await revenueCatRequest.response).text(),
      'RevenueCat hybrid mappings',
    );
    assert.equal(context.fetchCount(), requestsBeforeOffline);
    const modelCache = context.storedCaches.get(first.cacheName);
    modelCache.delete(`https://app.test/game/${asset.url}`);
    const missingAsset = context.dispatch('fetch', {
      method: 'GET',
      mode: 'cors',
      url: `https://app.test/game/${asset.url}`,
    });
    assert.equal((await missingAsset.response).status, 503);
    assert.equal(context.fetchCount(), requestsBeforeOffline);

    const corrupt = makeWorkerContext(worker, workerEntries, {
      corruptUrl: entries.find((entry) => entry.url.includes('/models/')).url,
    });
    const failedInstall = corrupt.dispatch('install');
    await assert.rejects(Promise.all(failedInstall.pending), /hash mismatch/i);
    assert.equal((await corrupt.caches.keys()).includes(first.cacheName), false);

    const invalidEntries = entries.map((entry) => ({ ...entry }));
    invalidEntries[0].hash = '00000000';
    await writeFixture(fixtureRoot, invalidEntries);
    await assert.rejects(buildWebPwa(fixtureRoot), /does not match built file/i);

    console.log('Offline app-shell worker verification passed (fixture; no Flutter required).');
  } finally {
    await rm(fixtureRoot, { recursive: true, force: true });
  }
}

await main();
