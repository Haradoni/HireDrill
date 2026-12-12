const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');

const buildPath = path.resolve(__dirname, '../build/web');
const host = '127.0.0.1';
const port = Number(process.env.HIREDRILL_PREVIEW_PORT ?? 8765);
const mime = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
};

if (!fs.existsSync(path.join(buildPath, 'index.html'))) {
  throw new Error('Build HireDrill web before starting the preview server.');
}
if (!Number.isInteger(port) || port < 1024 || port > 65535) {
  throw new Error('HIREDRILL_PREVIEW_PORT must be between 1024 and 65535.');
}

const root = fs.realpathSync(buildPath);

http.createServer((request, response) => {
  response.setHeader('Content-Security-Policy', "frame-ancestors 'none'; base-uri 'self'; object-src 'none'");
  response.setHeader('Referrer-Policy', 'no-referrer');
  response.setHeader('X-Content-Type-Options', 'nosniff');
  if (request.headers.host !== `${host}:${port}`) {
    response.writeHead(400).end();
    return;
  }
  if (request.method !== 'GET' && request.method !== 'HEAD') {
    response.writeHead(405, { Allow: 'GET, HEAD' }).end();
    return;
  }

  let pathname;
  try {
    pathname = decodeURIComponent(new URL(request.url, `http://${host}:${port}`).pathname);
  } catch {
    response.writeHead(400).end();
    return;
  }
  const file = path.resolve(root, pathname === '/' ? 'index.html' : pathname.slice(1));
  if (!file.startsWith(root + path.sep) || pathname.includes('\0')) {
    response.writeHead(404).end();
    return;
  }
  fs.realpath(file, (resolveError, realFile) => {
    if (resolveError || !realFile.startsWith(root + path.sep)) {
      response.writeHead(404).end();
      return;
    }
    fs.stat(realFile, (error, info) => {
      if (error || !info.isFile()) {
        response.writeHead(404).end();
        return;
      }
      response.writeHead(200, {
        'Cache-Control': 'no-store',
        'Content-Length': info.size,
        'Content-Type': mime[path.extname(file)] ?? 'application/octet-stream',
      });
      if (request.method === 'HEAD') {
        response.end();
        return;
      }
      fs.createReadStream(realFile).on('error', () => response.destroy()).pipe(response);
    });
  });
}).listen(port, host, () => {
  process.stdout.write(`HireDrill preview: http://${host}:${port}/\n`);
});
