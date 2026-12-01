// App Center detail images from docs/index.html with headless Chrome (CDP):
//   PC:     1236x824 CSS px @1.5x -> 1854x1236
//   mobile:  375x812 CSS px @3x   -> 1125x2436
// Plain screenshots of the page, no overlays.  Usage: node scripts/screenshots.mjs
// CHROME overrides the browser binary. Needs Node 22+ (global WebSocket).
import { spawn } from 'node:child_process';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '..');
const CHROME = process.env.CHROME || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const page = `file://${root}/docs/index.html`;
const shots = [
  { file: 'pc-01-overview-light.png', w: 1236, h: 824, s: 1.5, dark: false, y: 0 },
  { file: 'pc-02-overview-dark.png', w: 1236, h: 824, s: 1.5, dark: true, anchor: '#setup', pad: 24 },
  { file: 'mobile-01-overview-light.png', w: 375, h: 812, s: 3, dark: false, y: 0, mobile: true },
  { file: 'mobile-02-setup-dark.png', w: 375, h: 812, s: 3, dark: true, anchor: '#setup', pad: 16, mobile: true },
];

const port = 9333;
const chrome = spawn(CHROME, ['--headless=new', `--remote-debugging-port=${port}`, '--hide-scrollbars',
  `--user-data-dir=${mkdtempSync(join(tmpdir(), 'ugts-shot-'))}`, 'about:blank'], { stdio: 'ignore' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let ver;
for (let i = 0; i < 50 && !ver; i++) { await sleep(200); ver = await fetch(`http://127.0.0.1:${port}/json/version`).then((r) => r.json()).catch(() => null); }
const targets = await fetch(`http://127.0.0.1:${port}/json`).then((r) => r.json());
const ws = new WebSocket(targets.find((t) => t.type === 'page').webSocketDebuggerUrl);
await new Promise((r) => ws.addEventListener('open', r, { once: true }));
let id = 0; const pending = new Map();
ws.addEventListener('message', (e) => { const m = JSON.parse(e.data); if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); } });
const send = (method, params = {}) => new Promise((r) => { const i = ++id; pending.set(i, r); ws.send(JSON.stringify({ id: i, method, params })); });

for (const s of shots) {
  await send('Emulation.setDeviceMetricsOverride', { width: s.w, height: s.h, deviceScaleFactor: s.s, mobile: !!s.mobile });
  await send('Emulation.setEmulatedMedia', { features: [{ name: 'prefers-color-scheme', value: s.dark ? 'dark' : 'light' }] });
  await send('Page.navigate', { url: page });
  await sleep(800);
  const y = s.anchor ? `document.querySelector('${s.anchor}').getBoundingClientRect().top + scrollY - ${s.pad}` : '0';
  await send('Runtime.evaluate', { expression: `scrollTo(0, ${y})` });
  await sleep(200);
  const r = await send('Page.captureScreenshot', { format: 'png' });
  const out = join(root, 'docs/screenshots', s.file);
  writeFileSync(out, Buffer.from(r.result.data, 'base64'));
  const b = Buffer.from(r.result.data, 'base64');
  console.log(s.file, b.readUInt32BE(16), 'x', b.readUInt32BE(20));
}
ws.close(); chrome.kill();
