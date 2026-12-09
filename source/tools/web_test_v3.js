// Ant Defence v3b web smoke test at iPhone size. Usage: node web_test_v3.js URL SHOT_DIR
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
  await p.waitForFunction(() => window.antdef && window.antdef.spots, { timeout: 120000 });
  console.log('loaded in', ((Date.now() - t0) / 1000).toFixed(1), 's', JSON.stringify(resp));
  const st = () => p.evaluate(() => window.antdef);
  let s = await st(); const K = 390 / s.vw;
  const tap = async (x, y) => { await p.touchscreen.touchStart(x, y); await sleep(50); await p.touchscreen.touchEnd(); await sleep(650); };
  // 0) dense screen-space tap grid over the plateau
  {
    const dx = s.door.x * K, dy = s.door.y * K;
    const res = {}; let n = 0, ok = 0;
    for (let gy = 10; gy <= 110; gy += 20) for (let gx = -140; gx <= 140; gx += 35) {
      await tap(dx + gx, dy + gy); const q = await st();
      if (!q.ghost.active) { const k = q.popup ? 'tree/cannon ring selected' : 'orb or sky'; res[k] = (res[k] || 0) + 1; continue; }
      n++; if (q.ghost.valid) ok++; else res[q.ghost.problem] = (res[q.ghost.problem] || 0) + 1;
    }
    console.log('TAPGRID taps with ghost', n, 'valid', ok, (100 * ok / Math.max(1, n)).toFixed(1) + '%', JSON.stringify(res));
    await tap(195, 120); s = await st();
  }
  // 1) tap a free spot on the plateau -> ghost
  let placed = false;
  for (const sp of s.spots.filter(q => q.vis)) {
    await tap(sp.x * K, sp.y * K); s = await st();
    console.log('tap spot', sp.id, 'ghost', JSON.stringify(s.ghost), 'btn', JSON.stringify(s.btn));
    if (s.ghost.active && s.ghost.valid && s.btn.vis && !s.btn.disabled) {
      await p.screenshot({ path: shots + '/web_ghost_valid.png' });
      await tap(s.btn.x * K, s.btn.y * K); s = await st();
      console.log('after confirm: goo', s.goo, 'queue', s.queue, 'alien', s.alien_state, 'ghost', JSON.stringify(s.ghost));
      placed = true; break;
    }
  }
  // 2) tap right next to the door -> invalid ghost expected
  await tap(s.door.x * K + 25, s.door.y * K + 25); s = await st();
  console.log('tap near door ghost', JSON.stringify(s.ghost), 'btn disabled', s.btn.disabled);
  if (s.ghost.active) await p.screenshot({ path: shots + '/web_ghost_invalid.png' });
  await tap(195, 120); // tap the sky to close
  const seen = new Set();
  for (let i = 0; i < 60; i++) { s = await st(); seen.add(s.alien_state); if (s.cannons >= 1) break; await sleep(300); }
  console.log('alien states seen', [...seen].join(','), 'cannons', s.cannons, 'placed', placed);
  // 3) start wave
  s = await st();
  await tap(195, (s.vh - 83) * K);
  s = await st(); console.log('state after start', s.state, 'wave', s.wave);
  await sleep(25000); s = await st(); console.log('t+25s ants', s.ants, 'kills', s.kills, 'fps', s.fps, 'draw_calls', s.draw_calls, 'hp', s.hp);
  await p.screenshot({ path: shots + '/web_wave.png' });
  console.log('errors', errors);
  await b.close();
})();
