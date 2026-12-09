// Ant Defence v2 web smoke test at iPhone size. Usage: node web_test_v2.js URL SHOT_DIR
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
  let s = await st(); const K = 390 / s.vw;
  const tap = async (x, y) => { await p.touchscreen.touchStart(x, y); await sleep(50); await p.touchscreen.touchEnd(); await sleep(600); };
  const buildBtn = async () => { s = await st(); await tap(267 * K, (s.vh - 203) * K); };
  const vis = () => st().then(q => q.slots.filter(z => z.vis && !z.built));
  let v = await vis();
  const c = v.find(q => /^C(5|7|1|2)$/.test(q.id)) || v.find(q => q.id[0] === 'C');
  const t = v.find(q => q.id[0] === 'T');
  console.log('tap', c.id, 'then', t.id);
  await tap(c.x * K, c.y * K); s = await st(); console.log('popup', s.popup);
  await buildBtn(); s = await st(); console.log('after order: goo', s.goo, 'queue', s.queue, 'alien', s.alien_state, 'cannons', s.cannons);
  // second order while the first is in progress -> queue
  v = await vis(); const t2 = v.find(q => q.id === t.id);
  if (t2) { await tap(t2.x * K, t2.y * K); await buildBtn(); s = await st(); console.log('queued second: queue', s.queue, 'goo', s.goo); }
  const seen = new Set(); let shotRun = false, shotWork = false;
  for (let i = 0; i < 70; i++) {
    s = await st(); seen.add(s.alien_state);
    if (s.alien_state === 'run' && !shotRun && i > 1) { shotRun = true; await p.screenshot({ path: shots + '/web_alien_run.png' }); }
    if (s.alien_state === 'work' && !shotWork) { shotWork = true; await p.screenshot({ path: shots + '/web_alien_work.png' }); }
    if (s.cannons >= 1 && s.trees >= 1) break;
    await sleep(300);
  }
  s = await st(); console.log('alien states seen', [...seen].join(','), 'cannons', s.cannons, 'trees', s.trees, 'queue', s.queue);
  const before = (await st()).slots[0];
  await p.touchscreen.touchStart(300, 450);
  for (let i = 1; i <= 10; i++) { await p.touchscreen.touchMove(300 - i * 15, 452); await sleep(16); }
  await p.touchscreen.touchEnd(); await sleep(1200);
  s = await st(); const after = s.slots[0];
  console.log('swipe moved slot0 by', Math.hypot(after.x - before.x, after.y - before.y).toFixed(0), 'px, popup after swipe =', s.popup);
  await tap(195, (s.vh - 83) * K);
  s = await st(); console.log('state after start', s.state, 'wave', s.wave);
  await sleep(20000); s = await st(); console.log('t+20s ants', s.ants, 'kills', s.kills, 'fps', s.fps, 'draw_calls', s.draw_calls, 'hp', s.hp);
  await p.screenshot({ path: shots + '/web_ants.png' });
  console.log('errors', errors);
  await b.close();
})();
