// Ant Defence web smoke test at iPhone size (390x844 CSS, touch). Usage: node web_test.js URL SHOT_DIR
const puppeteer = require('puppeteer-core');
const [url, shots] = process.argv.slice(2);
const sleep = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const b = await puppeteer.launch({ executablePath: '/usr/bin/google-chrome', headless: 'new',
    args: ['--no-sandbox', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const p = await b.newPage();
  let errors = 0;
  p.on('pageerror', e => { errors++; console.log('pageerror', e.message); });
  p.on('console', m => { const t = m.text(); if (/SCRIPT ERROR|ERROR:|USER ERROR/.test(t)) { errors++; console.log('console:', t.slice(0, 300)); } });
  const resp = {};
  p.on('response', r => { const u = r.url(); if (/index\.(wasm|pck|js)$/.test(u)) resp[u.split('/').pop()] = [r.status(), r.headers()['content-type']]; });
  await p.setViewport({ width: 390, height: 844, deviceScaleFactor: 2, isMobile: true, hasTouch: true });
  const t0 = Date.now();
  await p.goto(url, { waitUntil: 'load', timeout: 120000 });
  await p.waitForFunction(() => window.antdef && window.antdef.slots, { timeout: 120000 });
  console.log('loaded in', ((Date.now() - t0) / 1000).toFixed(1), 's', JSON.stringify(resp));
  const st = () => p.evaluate(() => window.antdef);
  let s = await st();
  const K = 390 / s.vw;
  console.log('vw', s.vw, 'vh', s.vh, 'fps', s.fps, 'draw_calls', s.draw_calls);
  const tap = async (x, y) => { await p.touchscreen.touchStart(x, y); await sleep(50); await p.touchscreen.touchEnd(); await sleep(700); };
  // 1) tap a visible cannon slot, then Build
  const vis = s.slots.filter(q => q.vis && !q.built);
  console.log('visible slots', vis.map(q => q.id).join(','));
  const c = vis.find(q => q.id.startsWith('C')); const t = vis.find(q => q.id.startsWith('T'));
  await tap(c.x * K, c.y * K);
  s = await st(); console.log('after tap slot popup=', s.popup);
  await p.screenshot({ path: shots + '/web_popup.png' });
  await tap(267 * K, (s.vh - 203) * K);
  s = await st(); console.log('after build: cannons', s.cannons, 'goo', s.goo, 'popup', s.popup);
  if (t) { await tap(t.x * K, t.y * K); await tap(267 * K, (s.vh - 203) * K); s = await st(); console.log('after tree: trees', s.trees, 'goo', s.goo); }
  // 2) swipe should rotate and NOT open a popup
  const before = (await st()).slots[0];
  await p.touchscreen.touchStart(300, 450);
  for (let i = 1; i <= 10; i++) { await p.touchscreen.touchMove(300 - i * 15, 452); await sleep(16); }
  await p.touchscreen.touchEnd(); await sleep(1200);
  s = await st(); const after = s.slots[0];
  console.log('swipe moved slot0 by', Math.hypot(after.x - before.x, after.y - before.y).toFixed(0), 'px, popup after swipe =', s.popup);
  // 3) start wave
  await tap(195, (s.vh - 83) * K);
  s = await st(); console.log('state after start', s.state, 'wave', s.wave);
  await sleep(15000); s = await st(); console.log('t+15s ants', s.ants, 'kills', s.kills, 'fps', s.fps, 'draw_calls', s.draw_calls, 'hp', s.hp);
  await p.screenshot({ path: shots + '/web_wave.png' });
  await sleep(15000); s = await st(); console.log('t+30s ants', s.ants, 'kills', s.kills, 'fps', s.fps, 'draw_calls', s.draw_calls, 'hp', s.hp, 'goo', s.goo, 'orbs', s.orbs);
  await p.screenshot({ path: shots + '/web_wave2.png' });
  console.log('errors', errors);
  await b.close();
})();
