// Fixed navigation trace. Never log VM credentials or access real APIs.
const { execFileSync } = require('node:child_process');
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const directory = path.resolve(process.argv[2]);
fs.mkdirSync(directory, { recursive: true });
const adb = path.join(process.env.LOCALAPPDATA, 'Android/sdk/platform-tools/adb.exe');
const run = args => execFileSync(adb, ['-s', 'emulator-5554', ...args], { encoding: 'utf8', windowsHide: true, timeout: 20000, maxBuffer: 16 * 1024 * 1024 });
const pid = run(['shell', 'pidof', 'com.example.petcare_mobile_app']).trim();
const log = run(['logcat', '-d', '--pid=' + pid, '-s', 'flutter:I']);
const match = [...log.matchAll(/Dart VM service is listening on http:\/\/127\.0\.0\.1:(\d+)\/([^\s/]+)\//g)].at(-1);
assert(match, 'Start ux_probe debug/profile APK first');
const port = run(['forward', 'tcp:0', 'tcp:' + match[1]]).trim();
const socket = new WebSocket('ws://127.0.0.1:' + port + '/' + match[2] + '/ws');
const pause = ms => new Promise(resolve => setTimeout(resolve, ms));
let id = 0; const pending = new Map();
socket.onmessage = event => { const r = JSON.parse(event.data); const p = pending.get(r.id); if (p) { clearTimeout(p.timer); pending.delete(r.id); r.error ? p.reject(new Error('VM command error ' + r.error.code + ': ' + r.error.message)) : p.resolve(r.result); } };
function rpc(method, params = {}) { return new Promise((resolve, reject) => { const key = String(++id); pending.set(key, { resolve, reject, timer: setTimeout(() => reject(new Error('Command timed out')), 15000) }); socket.send(JSON.stringify({ jsonrpc: '2.0', id: key, method, params })); }); }
(async () => {
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('VM connection timed out')), 15000);
    socket.onopen = () => { clearTimeout(timer); resolve(); };
    socket.onerror = () => { clearTimeout(timer); reject(new Error('VM connection failed')); };
  });
  const isolateId = (await rpc('getVM')).isolates.find(i => i.name === 'main').id;
  async function command(command, args = {}) { const r = await rpc('ext.flutter.driver', { isolateId, command, timeout: '10000', ...args }); assert(!r.isError && r.response !== undefined, 'Driver action failed: ' + command); return r.response; }
  await command('set_frame_sync', { enabled: 'false' });
  await pause(1500);
  const fixture = JSON.parse((await command('request_data', { message: 'metrics' })).message);
  assert.equal(fixture.network, 'mock only', 'Replay requires ux_probe; stop before touching UI');
  await command('request_data', { message: 'reset' });
  const icon = codePoint => ({ finderType: 'ByIconCodePoint', codePoint: String(codePoint) });
  const tap = async finder => { await command('tap', finder); await pause(650); };
  for (let i = 0; i < 3; i++) {
    await tap(icon(0xee98)); // assignment_outlined
    await tap(icon(0xf48c)); // videocam_outlined
    await tap(icon(0xef44)); // chat_outlined
    await tap(icon(0xf27b)); // person_outlined
    await tap(icon(0xf107)); // home_outlined
  }
  fs.writeFileSync(path.join(directory, 'home.png'), execFileSync(adb,
    ['-s', 'emulator-5554', 'exec-out', 'screencap', '-p'], { windowsHide: true, timeout: 20000, maxBuffer: 16 * 1024 * 1024 }));
  const result = JSON.parse((await command('request_data', { message: 'metrics' })).message);
  assert(result.frames.length, 'No frame timings captured');
  const values = result.frames.map(f => Math.max(f.buildMs, f.rasterMs)).sort((a, b) => a - b);
  result.summary = { frames: values.length, p50Ms: values[Math.floor(values.length * .5)], p95Ms: values[Math.floor(values.length * .95)],
    overBudget: values.filter(v => v > 1000 / result.refreshHz).length, budgetMs: 1000 / result.refreshHz,
    buildOverBudget: result.frames.filter(f => f.buildMs > 1000 / result.refreshHz).length,
    rasterOverBudget: result.frames.filter(f => f.rasterMs > 1000 / result.refreshHz).length };
  fs.writeFileSync(path.join(directory, 'metrics.json'), JSON.stringify(result, null, 2));
  console.log(JSON.stringify({ summary: result.summary, requests: result.requests, mode: result.mode }));
  // Extra visual checks are outside the timed sample.
  for (const [name, codePoint] of [['history', 0xee98], ['profile', 0xf27b], ['monitoring', 0xf48c], ['consultation', 0xef44]]) {
    await tap(icon(codePoint));
    fs.writeFileSync(path.join(directory, name + '.png'), execFileSync(adb,
      ['-s', 'emulator-5554', 'exec-out', 'screencap', '-p'], { windowsHide: true, timeout: 20000 }));
  }
  if (process.argv.includes('--extended')) {
    const text = value => ({ finderType: 'ByText', text: value });
    const visible = async value => {
      console.log('UI step: ' + value);
      await command('scrollIntoView', { ...text(value), alignment: '0.5' });
      await pause(300);
      await tap(text(value));
    };
    const shot = name => fs.writeFileSync(path.join(directory, name + '.png'), execFileSync(adb,
      ['-s', 'emulator-5554', 'exec-out', 'screencap', '-p'], { windowsHide: true, timeout: 20000 }));
    const back = async () => { run(['shell', 'input', 'keyevent', '4']); await pause(700); };
    await command('request_data', { message: 'welcome' });
    await pause(700);
    shot('welcome');
    await visible('Masuk');
    shot('login');
    const field = async index => {
      const finder = { finderType: 'ByFieldIndex', index: String(index) };
      await command('scrollIntoView', { ...finder, alignment: '0.5' });
      await pause(300);
      await tap(finder);
    };
    await field(0);
    await command('enter_text', { text: 'ux@example.test' });
    await field(1);
    await command('enter_text', { text: 'fixture-only' });
    // Driver emulates text entry without showing the Android keyboard.
    await visible('Masuk');
    await command('waitFor', { finderType: 'ByType', type: 'MainNavigation' });
    shot('login-home');
    await visible('Grooming');
    await command('waitFor', { finderType: 'ByType', type: 'FormBookingScreen' });
    shot('booking');
    await visible('Grooming Biasa');
    await visible('Lanjutkan');
    await command('waitFor', text('10:00'));
    shot('booking-schedule');
    await back();
    // Restore Home if booking back returned to a preceding step; never submit.
    await command('request_data', { message: 'home' });
    await pause(700);
    await visible('Info Klinik');
    shot('clinic-detail');
    await back();
    await command('request_data', { message: 'chat' });
    await pause(1000);
    shot('chat-camera');
    await tap({ finderType: 'ByValueKey', keyValueString: 'video_call_button', keyValueType: 'String' });
    await command('waitFor', text('Ajukan Video Call'));
    shot('chat-video');
    await visible('Ajukan Video Call');
    await command('waitFor', text('Menunggu persetujuan dokter.'));
    shot('video-pending');
    await back();
    fs.writeFileSync(path.join(directory, 'extended.json'), JSON.stringify({
      result: 'passed', network: 'mock only', video: 'request/pending only; no conference',
      checks: ['welcome/login/home', 'grooming form/schedule/back', 'clinic detail/back', 'chat/video request/back'],
    }, null, 2));
    console.log('Extended mock UI replay passed');
  }
})().catch(error => { console.error(error.message); process.exitCode = 1; }).finally(() => { socket.close(); run(['forward', '--remove', 'tcp:' + port]); });
