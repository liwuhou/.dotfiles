import http from 'node:http';
import https from 'node:https';
import { execFile } from 'node:child_process';
import os from 'node:os';

const HOST = '127.0.0.1';
const PORT = 8787;
const UPSTREAM_HOST = 'metarouter-ai.xiaoe-tools.com';
const UPSTREAM_PATH = '/api/v1/chat/completions';
const KEYCHAIN_SERVICE = 'pi/metarouter';

function responseJson(res, status, value) {
  if (res.destroyed) return;
  const body = JSON.stringify(value);
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'content-length': Buffer.byteLength(body),
  });
  res.end(body);
}

function loadKey() {
  return new Promise((resolve, reject) => {
    const username = os.userInfo().username;
    const args = ['find-generic-password', '-a', username, '-s', KEYCHAIN_SERVICE, '-w'];
    execFile('/usr/bin/security', args, { encoding: 'utf8', maxBuffer: 4096 }, (error, stdout) => {
      if (!error) {
        const key = stdout.trimEnd();
        if (key) return resolve(key);
        return reject(new Error('Keychain credential unavailable'));
      }
      if (error.code !== 44) return reject(new Error('Keychain credential unavailable'));
      execFile('/usr/bin/security', ['find-generic-password', '-s', KEYCHAIN_SERVICE, '-w'], {
        encoding: 'utf8', maxBuffer: 4096,
      }, (fallbackError, fallbackStdout) => {
        if (fallbackError || !fallbackStdout.trimEnd()) return reject(new Error('Keychain credential unavailable'));
        resolve(fallbackStdout.trimEnd());
      });
    });
  });
}

const server = http.createServer(async (req, res) => {
  if (req.headers.origin !== undefined || req.headers.host !== `${HOST}:${PORT}`) {
    req.resume();
    responseJson(res, 403, { error: 'Forbidden' });
    return;
  }

  if (req.method === 'GET' && req.url === '/health') {
    req.resume();
    responseJson(res, 200, { status: 'ok' });
    return;
  }

  if (req.method !== 'POST' || req.url !== '/v1/chat/completions') {
    req.resume();
    responseJson(res, 404, { error: 'Not found' });
    return;
  }

  const contentType = req.headers['content-type'];
  if (typeof contentType !== 'string' || !/^application\/json(?:\s*;|\s*$)/i.test(contentType)) {
    req.resume();
    responseJson(res, 415, { error: 'Content-Type must be application/json' });
    return;
  }

  let key;
  try {
    key = await loadKey();
  } catch {
    req.resume();
    responseJson(res, 503, { error: 'Upstream credential unavailable' });
    return;
  }

  if (req.destroyed || res.destroyed) return;

  const headers = {
    'content-type': contentType,
    authorization: `Bearer ${key}`,
  };
  for (const name of ['content-length', 'accept', 'accept-encoding']) {
    if (req.headers[name] !== undefined) headers[name] = req.headers[name];
  }

  const upstreamReq = https.request({
    hostname: UPSTREAM_HOST,
    port: 443,
    path: UPSTREAM_PATH,
    method: 'POST',
    headers,
  }, (upstreamRes) => {
    if (res.destroyed) {
      upstreamRes.destroy();
      return;
    }
    const hopByHop = new Set([
      'connection', 'keep-alive', 'proxy-authenticate', 'proxy-authorization',
      'proxy-connection', 'te', 'trailer', 'transfer-encoding', 'upgrade',
      'authorization', 'set-cookie',
    ]);
    for (const value of upstreamRes.headers.connection?.split(',') || []) {
      hopByHop.add(value.trim().toLowerCase());
    }
    const responseHeaders = {};
    for (const [name, value] of Object.entries(upstreamRes.headers)) {
      if (value !== undefined && !hopByHop.has(name)) responseHeaders[name] = value;
    }
    res.writeHead(upstreamRes.statusCode || 502, responseHeaders);
    upstreamRes.on('error', () => res.destroy());
    upstreamRes.pipe(res);
  });

  upstreamReq.on('error', () => {
    if (!res.headersSent) responseJson(res, 502, { error: 'Upstream request failed' });
    else res.destroy();
  });
  req.on('aborted', () => upstreamReq.destroy());
  res.on('close', () => {
    if (!res.writableEnded) upstreamReq.destroy();
  });
  req.pipe(upstreamReq);
});

server.listen(PORT, HOST);
