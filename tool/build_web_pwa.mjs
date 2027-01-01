import { createHash } from 'node:crypto';
import { copyFile, readdir, readFile, stat, writeFile } from 'node:fs/promises';
import { resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

const projectRoot = resolve(fileURLToPath(new URL('..', import.meta.url)));

const sha256 = (contents) =>
  createHash('sha256').update(contents).digest('hex').slice(0, 8);

async function filesBelow(directory) {
  const files = [];
  for (const entry of await readdir(directory, { withFileTypes: true })) {
    const fullPath = resolve(directory, entry.name);
    if (entry.isDirectory()) {
      files.push(...(await filesBelow(fullPath)));
    } else if (entry.isFile() && !entry.name.startsWith('.')) {
      files.push(fullPath);
    }
  }
  return files;
}

function resolveManifestPath(root, url) {
  if (
    typeof url !== 'string' ||
    url.length === 0 ||
    url.startsWith('/') ||
    url.includes('\\') ||
    url.includes('?') ||
    url.includes('#') ||
    url.split('/').includes('..')
  ) {
    throw new Error(`Unsafe precache URL: ${url}`);
  }

  const filePath = resolve(root, ...url.split('/'));
  if (filePath !== root && !filePath.startsWith(`${root}${sep}`)) {
    throw new Error(`Precache URL escapes build output: ${url}`);
  }
  return filePath;
}

export async function buildWebPwa(webRoot) {
  const root = resolve(webRoot);
  const manifestPath = resolve(root, 'precache_manifest.json');
  const manifest = JSON.parse(await readFile(manifestPath, 'utf8'));

  if (manifest.version !== 1 || !Array.isArray(manifest.entries) || !manifest.entries.length) {
    throw new Error('Unsupported or empty Flutter precache_manifest.json');
  }

  let entries = [...manifest.entries].sort((a, b) => a.url.localeCompare(b.url));
  const listedUrls = new Set();
  for (const entry of entries) {
    if (
      typeof entry.hash !== 'string' ||
      !/^[a-f0-9]{8}$/i.test(entry.hash) ||
      typeof entry.size !== 'number' ||
      !Number.isSafeInteger(entry.size) ||
      typeof entry.urlHashed !== 'boolean'
    ) {
      throw new Error(`Invalid precache entry: ${JSON.stringify(entry)}`);
    }

    if (listedUrls.has(entry.url)) {
      throw new Error(`Duplicate precache URL: ${entry.url}`);
    }
    listedUrls.add(entry.url);

    const filePath = resolveManifestPath(root, entry.url);
    const [contents, fileStat] = await Promise.all([readFile(filePath), stat(filePath)]);
    if (fileStat.size !== entry.size || sha256(contents) !== entry.hash.toLowerCase()) {
      throw new Error(`Precache manifest does not match built file: ${entry.url}`);
    }
    if (entry.urlHashed) {
      const basename = entry.url.split('/').at(-1);
      const filenameHash = basename.match(/\.([a-f0-9]{8})(?:\.[^.]+)?$/i)?.[1];
      if (filenameHash?.toLowerCase() !== entry.hash.toLowerCase()) {
        throw new Error(`Content-hashed filename mismatch: ${entry.url}`);
      }
    }
  }

  for (const url of [
    'index.html',
    'flutter_bootstrap.js',
    'flutter.js',
    'manifest.json',
    'icons/Icon-192.png',
    'icons/Icon-512.png',
  ]) {
    if (!listedUrls.has(url)) {
      throw new Error(`Required app-shell file is absent from precache manifest: ${url}`);
    }
  }

  if (![...listedUrls].some((url) => /^main\.dart\.[a-f0-9]{8}\.js$/i.test(url))) {
    throw new Error('Precache manifest has no content-hashed Flutter JavaScript entrypoint');
  }
  for (const directory of [
    'assets/assets/data',
    'assets/assets/models',
    'assets/flutter_scene_generated',
    'canvaskit',
  ]) {
    const directoryPath = resolve(root, directory);
    const directoryStat = await stat(directoryPath).catch(() => null);
    if (!directoryStat?.isDirectory()) {
      throw new Error(`Required offline asset directory is missing: ${directory}`);
    }

    for (const filePath of await filesBelow(directoryPath)) {
      const url = filePath.slice(root.length + 1).split(sep).join('/');
      if (directory === 'canvaskit' && url.endsWith('.symbols')) continue;
      if (!listedUrls.has(url)) {
        throw new Error(`Offline asset is absent from precache manifest: ${url}`);
      }
    }
  }
  if (![...listedUrls].some((url) => /^assets\/flutter_scene_generated\/.*\.fsceneb$/i.test(url))) {
    throw new Error('Precache manifest has no generated Flutter scene assets');
  }

  const revenueCatAsset =
    'assets/packages/purchases_flutter/assets/web/purchases_js_hybrid_mappings.js';
  if (!entries.some((entry) => entry.url === revenueCatAsset)) {
    const hashedRevenueCatAssets = entries.filter(
      (entry) =>
        entry.urlHashed &&
        /^assets\/packages\/purchases_flutter\/assets\/web\/purchases_js_hybrid_mappings\.[a-f0-9]{8}\.js$/i.test(
          entry.url,
        ),
    );
    if (hashedRevenueCatAssets.length !== 1) {
      throw new Error('Precache manifest has no unique hashed RevenueCat web SDK');
    }

    const [hashedAsset] = hashedRevenueCatAssets;
    const aliasPath = resolveManifestPath(root, revenueCatAsset);
    await copyFile(resolveManifestPath(root, hashedAsset.url), aliasPath);
    const [aliasContents, aliasStat] = await Promise.all([
      readFile(aliasPath),
      stat(aliasPath),
    ]);
    if (
      aliasStat.size !== hashedAsset.size ||
      sha256(aliasContents) !== hashedAsset.hash.toLowerCase()
    ) {
      throw new Error('Unhashed RevenueCat web SDK alias does not match its source');
    }

    entries = entries
      .map((entry) =>
        entry.url === hashedAsset.url
          ? { ...entry, url: revenueCatAsset, urlHashed: false }
          : entry,
      )
      .sort((a, b) => a.url.localeCompare(b.url));
    manifest.entries = entries;
  }

  const entriesJson = JSON.stringify(entries.map(({ url, hash }) => ({ url, hash })));
  const workerTemplate = `/* Generated from Flutter's precache_manifest.json; do not edit. */
'use strict';
const CACHE_PREFIX = 'iron-ascent-shell-';
const CACHE_NAME = '__CACHE_NAME__';
const ENTRIES = __ENTRIES__;
const APP_SCOPE = self.registration.scope;
const PRECACHE_PATHS = new Set(ENTRIES.map((entry) => new URL(entry.url, APP_SCOPE).pathname));

async function contentHash(response) {
  const digest = await crypto.subtle.digest('SHA-256', await response.arrayBuffer());
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, '0')).join('').slice(0, 8);
}

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    await caches.delete(CACHE_NAME);
    const cache = await caches.open(CACHE_NAME);
    try {
      for (const entry of ENTRIES) {
        const url = new URL(entry.url, APP_SCOPE).href;
        const response = await fetch(url, { cache: 'reload' });
        if (!response.ok || response.type === 'opaque') {
          throw new Error('Offline asset fetch failed: ' + entry.url);
        }
        if (await contentHash(response.clone()) !== entry.hash) {
          throw new Error('Offline asset hash mismatch: ' + entry.url);
        }
        await cache.put(url, response);
      }
    } catch (error) {
      await caches.delete(CACHE_NAME);
      throw error;
    }
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const oldCaches = (await caches.keys()).filter(
      (name) => name.startsWith(CACHE_PREFIX) && name !== CACHE_NAME,
    );
    await Promise.all(oldCaches.map((name) => caches.delete(name)));
  })());
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;

  const requestUrl = new URL(request.url);
  const scopeUrl = new URL(APP_SCOPE);
  if (requestUrl.origin !== scopeUrl.origin) return;
  const withinScope = scopeUrl.pathname === '/'
    ? requestUrl.pathname.startsWith('/')
    : requestUrl.pathname === scopeUrl.pathname.slice(0, -1) ||
      requestUrl.pathname.startsWith(scopeUrl.pathname);
  if (!withinScope || requestUrl.pathname.startsWith(new URL('demo/', APP_SCOPE).pathname)) return;

  event.respondWith((async () => {
    const cache = await caches.open(CACHE_NAME);
    if (request.mode === 'navigate') {
      return (await cache.match(new URL('index.html', APP_SCOPE).href)) ||
        new Response('Offline app shell is incomplete.', { status: 503 });
    }
    const cached = await cache.match(request, { ignoreSearch: true });
    if (cached) return cached;
    if (PRECACHE_PATHS.has(requestUrl.pathname)) {
      return new Response('Offline app asset is incomplete.', { status: 503 });
    }
    return fetch(request);
  })());
});
`;

  const version = createHash('sha256')
    .update(JSON.stringify(manifest))
    .update(workerTemplate)
    .digest('hex')
    .slice(0, 16);
  const worker = workerTemplate
    .replace("'__CACHE_NAME__'", `'iron-ascent-shell-${version}'`)
    .replace('__ENTRIES__', entriesJson);

  await writeFile(resolve(root, 'service-worker.js'), worker);
  return { cacheName: `iron-ascent-shell-${version}`, entryCount: entries.length };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const webRoot = resolve(process.argv[2] ?? resolve(projectRoot, 'build/web'));
  const result = await buildWebPwa(webRoot);
  console.log(`Generated ${webRoot}/service-worker.js (${result.entryCount} verified files).`);
}
