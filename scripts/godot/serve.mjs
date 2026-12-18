/**
 * npm run web:serve [-- <folder>] [-- --port N]: a web export served as it is, on every address of this computer, so a
 * phone on the same network opens the printed address. The folder is build/web (npm run build) by default; give
 * build/web-greenzone for the test edition (npm run build:greenzone). A missing file is a 404 (no index.html fallback),
 * so a file the export lacks shows as an error, as it would on GitHub Pages. The Godot web build is the non-threaded
 * one: no special headers are needed. The installable app (PWA) and its offline cache need a secure page (https, or
 * localhost on this computer): over the network's plain http the game plays but does not install.
 * Until the switch-over (port phase 18) the TS game's `npm run dev` and `npm run preview` (Vite) served the game.
 */
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { networkInterfaces } from 'node:os';
import { extname, join, relative, resolve } from 'node:path';

const args = process.argv.slice(2);
let folder = 'build/web';
let port = Number(process.env.SV_WEB_PORT ?? 4173);
for (let i = 0; i < args.length; i++) {
  if (args[i] === '--port') port = Number(args[++i]);
  else if (args[i].startsWith('--port=')) port = Number(args[i].slice(7));
  else folder = args[i];
}
const dist = resolve(folder);
if (!existsSync(join(dist, 'index.html'))) {
  console.error(`web:serve: ${folder} has no index.html (npm run build, or npm run build:greenzone and give build/web-greenzone)`);
  process.exit(1);
}
if (!Number.isInteger(port) || port <= 0 || port > 65535) {
  console.error(`web:serve: no port ${port}`);
  process.exit(2);
}
const TYPES = {
  '.html': 'text/html',
  '.js': 'text/javascript',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.json': 'application/json',
};
const server = createServer((req, res) => {
  let path;
  try {
    path = decodeURIComponent(new URL(req.url ?? '/', 'http://localhost').pathname);
  } catch {
    res.writeHead(400, { 'content-type': 'text/plain' });
    res.end('bad request');
    return;
  }
  const file = join(dist, path.endsWith('/') ? `${path}index.html` : path);
  if (relative(dist, file).startsWith('..') || !existsSync(file) || !statSync(file).isFile()) {
    res.writeHead(404, { 'content-type': 'text/plain' });
    res.end('not found');
    console.log(`404 ${path}`);
    return;
  }
  res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream', 'cache-control': 'no-cache' });
  createReadStream(file).pipe(res);
});
server.listen(port, '0.0.0.0', () => {
  console.log(`web:serve: ${relative(process.cwd(), dist) || '.'} on`);
  console.log(`  http://localhost:${port}/`);
  for (const list of Object.values(networkInterfaces())) {
    for (const a of list ?? []) if (a.family === 'IPv4' && !a.internal) console.log(`  http://${a.address}:${port}/   (a phone on this network)`);
  }
  console.log('Ctrl+C stops it.');
});
