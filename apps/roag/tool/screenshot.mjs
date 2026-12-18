// Dev aid: node tool/screenshot.mjs URL OUT.png [waitMs] [width] [height] [script]
// Drives headless Chromium over the DevTools protocol, waits in real time, saves a PNG.
// An optional script (JS source) runs in the page after the wait, before the shot.
// MOUSE='[["down"|"up"|"move", x, y, "left"|"right"], ...]' replays mouse input.
// WHEEL=dy sends one mouse-wheel event at the centre (zoom), then waits a moment.
import { spawn } from 'node:child_process';
import { writeFileSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const [url, out, wait = '8000', width = '1100', height = '700', script = ''] = process.argv.slice(2);
const port = 9300 + Math.floor(Math.random() * 500);
const chrome = spawn(process.env.CHROMIUM || 'chromium', [
  '--headless=new', '--no-sandbox', '--disable-gpu', '--use-gl=swiftshader',
  '--enable-unsafe-swiftshader', `--remote-debugging-port=${port}`,
  `--user-data-dir=${mkdtempSync(join(tmpdir(), 'roag-shot-'))}`,
  `--window-size=${width},${height}`, 'about:blank',
], { stdio: 'ignore' });
const sleep = ms => new Promise(r => setTimeout(r, ms));
try {
  let target;
  for (let i = 0; i < 50 && !target; i++) {
    await sleep(200);
    try {
      const list = await (await fetch(`http://127.0.0.1:${port}/json`)).json();
      target = list.find(t => t.type === 'page');
    } catch {}
  }
  const ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise(r => ws.addEventListener('open', r, { once: true }));
  let id = 0;
  const pending = new Map();
  ws.addEventListener('message', e => {
    const m = JSON.parse(e.data);
    if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
    if (m.method === 'Runtime.consoleAPICalled') {
      console.log('[page]', m.params.args.map(a => a.value ?? a.description).join(' '));
    }
  });
  const send = (method, params = {}) => new Promise(r => {
    pending.set(++id, r);
    ws.send(JSON.stringify({ id, method, params }));
  });
  await send('Runtime.enable');
  await send('Page.enable');
  await send('Page.navigate', { url });
  await sleep(Number(wait));
  if (script) await send('Runtime.evaluate', { expression: script, awaitPromise: true });
  if (process.env.WHEEL) {
    await send('Input.dispatchMouseEvent', {
      type: 'mouseWheel', x: Number(width) / 2, y: Number(height) / 3,
      deltaX: 0, deltaY: Number(process.env.WHEEL),
    });
    await sleep(1500);
  }
  let pressed = 'none';
  for (const [kind, x, y, button = 'left'] of JSON.parse(process.env.MOUSE || '[]')) {
    const type = { down: 'mousePressed', up: 'mouseReleased', move: 'mouseMoved' }[kind];
    if (kind === 'down') pressed = button;
    const mask = { none: 0, left: 1, right: 2 }[kind === 'up' ? 'none' : pressed];
    await send('Input.dispatchMouseEvent', {
      type, x, y, button: kind === 'move' ? pressed : button, buttons: mask,
      clickCount: kind === 'move' ? 0 : 1,
    });
    if (kind === 'up') pressed = 'none';
    await sleep(30);
  }
  if (process.env.MOUSE) await sleep(1500);
  const shot = await send('Page.captureScreenshot', { format: 'png' });
  writeFileSync(out, Buffer.from(shot.result.data, 'base64'));
  ws.close();
} finally {
  chrome.kill();
}
