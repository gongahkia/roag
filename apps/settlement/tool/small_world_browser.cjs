// Run against a normal loopback release. Each case gets disposable browser storage.
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const fixtures = process.env.SETTLEMENT_FIXTURE_DIR;
const out = process.env.SETTLEMENT_PERF_OUT;
const url = new URL(process.env.SETTLEMENT_URL);
assert(['127.0.0.1', 'localhost'].includes(url.hostname));
const diagnostic = process.env.SETTLEMENT_DIAGNOSTICS;
if (diagnostic) url.searchParams.set('profile', '1');
const cases = JSON.parse(fs.readFileSync(path.join(fixtures, 'cases.json')));
const names = process.argv.length > 2 ? process.argv.slice(2) : Object.keys(cases);
const viewport = { width: 1320, height: 940 };
const sha = value => createHash('sha256').update(value).digest('hex');
const key = 'roag.settlement.landscape.v1';
const stats = values => {
  const v = [...values].sort((a, b) => a - b);
  if (!v.length) return { count: 0 };
  const percentile = p => v[Math.ceil(v.length * p) - 1];
  return { count: v.length, mean: v.reduce((a, b) => a + b) / v.length,
    p50: percentile(.5), p95: percentile(.95), p99: percentile(.99), max: v.at(-1) };
};

async function run(browser, name) {
  const fixture = fs.readFileSync(path.join(fixtures, `${name}-initial.json`), 'utf8');
  const metadata = cases[name];
  const context = await browser.newContext({ viewport, deviceScaleFactor: 1 });
  await context.addInitScript(({ key, fixture }) => {
    if (!localStorage.getItem(key)) localStorage.setItem(key, fixture);
  }, { key, fixture });
  if(process.env.SETTLEMENT_CPU_CANVAS==='1') await context.route('**/flutter_bootstrap.js',async route=>{const response=await route.fetch(),body=await response.text();assert(body.includes('_flutter.loader.load({'));await route.fulfill({response,body:body.replace('_flutter.loader.load({','_flutter.loader.load({ config: {canvasKitForceCpuOnly: true},')});});
  const page = await context.newPage();
  page.setDefaultTimeout(20000);
  const cdp = await context.newCDPSession(page);
  await cdp.send('Performance.enable');
  const metrics = async () => Object.fromEntries((await cdp.send('Performance.getMetrics'))
    .metrics.map(m => [m.name, m.value]));
  const errors = [];
  let main;
  page.on('pageerror', e => errors.push(e.message));
  page.on('response', r => {
    if (r.status() >= 400) errors.push(`${r.status()} ${r.url()}`);
    if (new URL(r.url()).pathname.endsWith('/main.dart.js')) main ??= r.body().then(sha);
  });
  const button = name => page.getByRole('button', { name, exact: typeof name === 'string' });
  const world = page.getByRole('group', { name: 'Settlement world', exact: true });
  const pause = () => process.env.SETTLEMENT_PAUSE_KEY
    ? button('Ⅱ').press('Enter') : button('Ⅱ').click();
  const state = () => page.evaluate(() => JSON.parse(window.settlementPlatform.load()));
  const twoFrames = () => page.evaluate(() => new Promise(resolve => {
    requestAnimationFrame(() => requestAnimationFrame(() => resolve(performance.now())));
  }));
  const ready = async () => {
    await page.locator('#loading').waitFor({ state: 'detached', timeout: 180000 });
    const semantics = page.locator('flt-semantics-placeholder');
    if (await semantics.count()) await semantics.press('Enter');
    await button(/^Region ·/).waitFor({timeout:180000});
    await world.waitFor();
    await twoFrames();
    await page.getByText('Preparing world', { exact: true })
      .waitFor({ state: 'hidden' });
  };

  async function sample(label, duration, act) {
    console.log('SAMPLE', name, label);
    const before = await metrics();
    await page.evaluate(label => {
      performance.mark(`${label}:start`);
      const capture = { frames: [], tasks: [], begin: performance.now(), metrics: window.settlementMetrics };
      window.perfCapture = capture;
      capture.observer = new PerformanceObserver(list => {
        capture.tasks.push(...list.getEntries().map(e => e.duration));
      });
      capture.observer.observe({ type: 'longtask' });
      let previous;
      function next(now) {
        if (previous !== undefined) capture.frames.push(now - previous);
        previous = now;
        capture.frame = requestAnimationFrame(next);
      }
      capture.frame = requestAnimationFrame(next);
    }, label);
    if (act) await act();
    const data = await page.evaluate(async ({ label, duration }) => {
      const capture = window.perfCapture;
      const remaining = duration - (performance.now() - capture.begin);
      if (remaining > 0) await new Promise(resolve => setTimeout(resolve, remaining));
      cancelAnimationFrame(capture.frame);
      capture.tasks.push(...capture.observer.takeRecords().map(e => e.duration));
      capture.observer.disconnect();
      const m = window.settlementMetrics;
      const start = capture.metrics;
      const deltas = {};
      if (m && start) {
        for (const key of ['clock', 'modelCalls', 'routeSearches', 'cacheHits', 'expansions',
          'fieldsBuilt', 'cacheEvictions', 'activeModelUs', 'backgroundModelUs', 'tradeUs', 'regionalSchedulingUs',
          'worldRenders', 'coveredRenders', 'terrainViewBuilds', 'terrainViewHits']) {
          if (typeof m[key] === 'number' && typeof start[key] === 'number') {
            deltas[key] = m[key] - start[key];
          }
        }
      }
      performance.mark(`${label}:end`);
      return { elapsed: performance.now() - capture.begin, frames: capture.frames, tasks: capture.tasks,
        deltas, model: deltas.modelCalls ? m.modelMicros.slice(-deltas.modelCalls) : [],
        presentation: deltas.modelCalls ? m.presentationMicros.slice(-deltas.modelCalls) : [] };
    }, { label, duration });
    const after = await metrics();
    const cdpDelta = {};
    for (const key of ['TaskDuration', 'ScriptDuration', 'LayoutDuration', 'RecalcStyleDuration',
      'LayoutCount', 'RecalcStyleCount', 'JSHeapUsedSize']) cdpDelta[key] = after[key] - before[key];
    const result = { durationMs: data.elapsed, frameMs: stats(data.frames), longTaskMs: stats(data.tasks),
      cdpDelta, jsHeapBytes: after.JSHeapUsedSize, ...data.deltas,
      modelUs: stats(data.model), presentationUs: stats(data.presentation) };
    fs.writeFileSync(path.join(out, `${name}-${label}.json`), JSON.stringify(result, null, 2));
    return result;
  }

  let diagnosticsFinished = false;
  async function finishDiagnostics() {
    if (diagnosticsFinished) return;
    diagnosticsFinished = true;
    if (diagnostic === 'trace') {
      const { profile } = await cdp.send('Profiler.stop');
      fs.writeFileSync(path.join(out, `${name}.cpuprofile`), JSON.stringify(profile));
      const done = new Promise(resolve => cdp.once('Tracing.tracingComplete', resolve));
      await cdp.send('Tracing.end');
      const { stream } = await done;
      const fd = fs.openSync(path.join(out, `${name}.trace.json`), 'w');
      for (;;) {
        const block = await cdp.send('IO.read', { handle: stream, size: 1048576 });
        fs.writeSync(fd, Buffer.from(block.data, block.base64Encoded ? 'base64' : 'utf8'));
        if (block.eof) break;
      }
      fs.closeSync(fd);
      await cdp.send('IO.close', { handle: stream });
    }
    if (diagnostic === 'heap' || process.env.SETTLEMENT_ALLOCATIONS) {
      const { profile } = await cdp.send('HeapProfiler.stopSampling');
      fs.writeFileSync(path.join(out, `${name}.heap.json`), JSON.stringify(profile));
    }
  }

  async function acceptance() {
    for (const mode of ['Creative', 'Survival']) {
      await button(/^Landscape menu/).click();
      await page.getByRole('menu').waitFor();
      assert.equal(await page.getByRole('menuitem', { name: 'Sudo / Debug view', exact: true }).count(), 0);
      await page.getByRole('menuitem', { name: 'New landscape…', exact: true }).click();
      const dialog = page.getByRole('alertdialog');
      await dialog.getByRole('button', { name: /^Mode/ }).click();
      const modes = page.getByRole('menu').getByRole('menuitem');
      await modes.first().waitFor();
      assert.equal(await modes.count(), 2);
      await page.getByRole('menuitem', { name: mode, exact: true }).click();
      await dialog.getByRole('textbox', { name: 'World seed', exact: true }).fill('5');
      await button('Create world').click();
      await button('Start building').click();
      await button('Ⅱ').click();
      const initial = await state();
      assert.equal(initial.discoveries.mode, mode === 'Creative' ? 'freeBuild' : 'discovery');
      assert.equal(await button(/^Commons ·/).count(), mode === 'Creative' ? 1 : 0);
      await button(mode === 'Creative'
        ? '1 Cottage · Free A cottage beside a connected path.'
        : '1 Cottage · 5.0 coins A cottage beside a connected path.').waitFor();
      await page.keyboard.press('1');
      const canvas = await world.boundingBox();
      const cell = x => [canvas.x + canvas.width / 2 +
        (x + .5 - Math.max(9, (canvas.width / 2 - 24) / 48)) * 48,
        canvas.y + canvas.height / 2 - 48];
      await page.mouse.move(...cell(2));
      await page.mouse.down();
      await page.mouse.move(...cell(5), { steps: 12 });
      await page.mouse.up();
      const built = await state();
      assert.equal(built.towns[0].colony.lots.filter(l => l[4] !== null).length, 4);
      assert.equal(built.towns[0].colony.colony.money,
        initial.towns[0].colony.colony.money - (mode === 'Survival' ? 20000 : 0));
      await page.screenshot({ path: path.join(out, `${mode}-construction.png`) });
      await page.setViewportSize({ width: 800, height: 640 });
      await twoFrames();
      await page.screenshot({ path: path.join(out, `${mode}-narrow.png`) });
      await page.setViewportSize(viewport);
      await twoFrames();
      assert.deepEqual(await state(), built);
      await page.reload();
      await ready();
      assert.deepEqual(await state(), built);
    }
    assert.equal(await button(/^Commons ·/).count(), 0);
    const beforeImport = await state();
    const previousRevision = beforeImport.towns.find(t => t.site === beforeImport.active)
      .colony.colony.navigationRevision;
    await button('Landscape menu').click();
    const chooser = page.waitForEvent('filechooser');
    await page.getByRole('menuitem', { name: 'Import landscape…', exact: true }).click();
    const imported = path.join(fixtures, 'local-Survival-initial.json');
    await (await chooser).setFiles(imported);
    await button('Replace settlement').click();
    await button(/^Commons ·/).waitFor();
    const expected = JSON.parse(fs.readFileSync(imported, 'utf8'));
    for (const town of expected.towns) {
      const colony = town.colony.colony, old = colony.navigationRevision;
      colony.navigationRevision = Math.max(old + 1, previousRevision + 1);
      for (const request of colony.planning) {
        if (request.revision === old) request.revision = colony.navigationRevision;
      }
    }
    assert.deepEqual(await state(), expected);
  }

  try {
    const loadAt = performance.now();
    await page.goto(url.href);
    await ready();
    const startupMs = performance.now() - loadAt;
    const original = await state();
    assert.equal(original.towns.length, metadata.towns.length);
    const activeMetadata = metadata.towns.find(t => t.site === original.active);
    await page.getByText(`${activeMetadata.residents} people`, { exact: true }).waitFor();
    assert.equal(typeof await page.evaluate(() => window.settlementDebug), 'undefined');
    if (process.env.SETTLEMENT_ACCEPTANCE_ONLY) {
      await acceptance();
      assert.deepEqual(errors, []);
      return { name, fixtureSha256: sha(fixture), bundleSha256: await main,
        modeSwitchAndImportVerified: true, pausedReloadVerified: true };
    }
    const timers = {};
    if (process.env.SETTLEMENT_ASSET_TIMINGS) {
      timers.startupResources = await page.evaluate(() => {
        const resources = performance.getEntriesByType('resource');
        const images = resources.filter(r => r.name.includes('/images/') && r.name.endsWith('.png'));
        return {
          imageRequests: images.length,
          imageTransferBytes: images.reduce((n, r) => n + r.transferSize, 0),
          firstImageStart: Math.min(...images.map(r => r.startTime)),
          lastImageEnd: Math.max(...images.map(r => r.responseEnd)),
          images: images.map(r => ({ name: r.name.split('/').at(-1), start: r.startTime,
            responseEnd: r.responseEnd, duration: r.duration, transferSize: r.transferSize })),
        };
      });
    }
    if (diagnostic) {
      await page.waitForFunction(() => !!window.settlementMetrics);
      await page.evaluate(() => {
        const platform = window.settlementPlatform;
        const save = platform.save;
        window.packTimes = [];
        platform.save = text => {
          const start = performance.now();
          save(text);
          window.packTimes.push({ start, ms: performance.now() - start, characters: text.length });
          performance.measure('settlement-storage-bridge', { start, end: performance.now() });
        };
      });
    }
    if (diagnostic === 'trace') {
      await cdp.send('Tracing.start', { categories: 'devtools.timeline,blink.user_timing,v8,cc,disabled-by-default-v8.gc', transferMode: 'ReturnAsStream' });
      await cdp.send('Profiler.enable');
      await cdp.send('Profiler.start');
    }
    if (diagnostic === 'heap' || process.env.SETTLEMENT_ALLOCATIONS) {
      await cdp.send('HeapProfiler.startSampling', { samplingInterval: 16384,
        includeObjectsCollectedByMajorGC: true, includeObjectsCollectedByMinorGC: true });
    }

    if (process.env.SETTLEMENT_INTERIOR_ONLY === '1') {
      const initial = await state(), w = await world.boundingBox();
      const [x, y] = metadata.interiorCell || metadata.home;
      await page.mouse.click(w.x + w.width / 2 + (x + .5 - Math.max(9, (w.width / 2 - 24) / 48)) * 48,
        w.y + w.height / 2 + (y - 15) * 48);
      await page.getByText(metadata.interiorLabel || /(?:Cottage|House) interior$/).waitFor();
      await page.waitForTimeout(1000);
      await twoFrames();
      const opened = await state(); assert.equal(opened.clock, initial.clock);
      if (diagnostic) {
        await page.waitForFunction(() => window.settlementMetrics.interiorVisible === true);
        if (await page.evaluate(() => typeof window.settlementMetrics.cameraGesture === 'boolean')) {
          await page.waitForFunction(() => window.settlementMetrics.terrainViewPixelBytes === 0);
          timers.roomTerrainPixelBytes = 0;
        }
      }
      const interior = await sample('interior', Number(process.env.SETTLEMENT_INTERIOR_MS || 30000));
      assert.deepEqual(await state(), opened, 'Paused room changed its authoritative input');
      if (diagnostic) {assert.equal(interior.worldRenders, 0);assert(interior.coveredRenders > 0);}
      await finishDiagnostics(); assert.deepEqual(errors, []);
      return {name, fixtureSha256: sha(fixture), bundleSha256: await main, metadata, startupMs,
        interior, interiorOnly: true, ...timers};
    }
    const sampleDuration = Number(process.env.SETTLEMENT_IDLE_MS || 9000);
    const paused = await sample('paused', 4000);
    const start = await state();
    const speedAt = performance.now();
    await button('1×').click();
    const running = await sample('running', sampleDuration);
    if (diagnostic) timers.navigationCache = await page.evaluate(() => ({
      fields: window.settlementMetrics?.cachedFields,
      bytes: window.settlementMetrics?.cachedFieldBytes,
      terrainViewPixelBytes:window.settlementMetrics?.terrainViewPixelBytes,
      terrainViewHits:window.settlementMetrics?.terrainViewHits,
      terrainViewBuilds:window.settlementMetrics?.terrainViewBuilds,
    }));
    if (diagnostic && process.env.SETTLEMENT_PROFILE_RUNNING_ONLY) await finishDiagnostics();
    if (process.env.SETTLEMENT_SAMPLE_ONLY) {
      await finishDiagnostics();
      assert.deepEqual(errors, []);
      return { name, fixtureSha256: sha(fixture), bundleSha256: await main, metadata,
        startupMs, paused, running, sampleOnly: true, ...timers };
    }
    await pause();
    const achievedSpeed = ((await state()).clock - start.clock) * 1000 / (performance.now() - speedAt);

    if (process.env.SETTLEMENT_PROBE) {
      const fastAt = performance.now(), fastClock = (await state()).clock;
      await button('4×').click();
      const fast = await sample('4x', 5000);
      await pause();
      fast.achievedSpeed = ((await state()).clock - fastClock) * 1000 / (performance.now() - fastAt);
      const end = await state();
      timers.populationAtEnd = end.towns.map(t => ({
        residents: t.colony.colony.residents.length,
        arrived: t.colony.colony.residents.filter(p => p.arrived).length,
      }));
      if (diagnostic) timers.storageBridge = await page.evaluate(() => window.packTimes);
      await finishDiagnostics();
      assert.deepEqual(errors, []);
      return { name, fixtureSha256: sha(fixture), bundleSha256: await main, metadata, startupMs,
        paused, running, achievedSpeed, fast, ...timers };
    }

    if (metadata.villages) {
      await button(/^Frontier finds/).click();
      await button('View village').first().click();
      await button('Zoom out (−)').click();
      await button('Zoom out (−)').click();
      await button('1×').click();
      timers.villages = await sample('near-village', 3500);
      await button('Ⅱ').click();
    }
    const w = await world.boundingBox();
    const cx = w.x + w.width / 2, cy = w.y + w.height / 2;
    const pan = await sample('pan-and-zoom', 2600, async () => {
      await page.keyboard.down('Space');
      await page.mouse.move(cx - 180, cy);
      await page.mouse.down();
      if (await page.evaluate(() => typeof window.settlementMetrics?.cameraGesture === 'boolean')) {
        await page.waitForFunction(() => window.settlementMetrics.cameraGesture === true);
      }
      const rasterBuilds = await page.evaluate(() => window.settlementMetrics?.terrainViewBuilds);
      const rasterHits = await page.evaluate(() => window.settlementMetrics?.terrainViewHits);
      for (let j = 0; j < 3; j++) {
        await page.mouse.move(cx + 170, cy + 100, { steps: 12 });
        await page.mouse.move(cx - 180, cy, { steps: 12 });
      }
      await twoFrames();
      const held = await page.evaluate(() => ({
        builds: window.settlementMetrics?.terrainViewBuilds,
        hits: window.settlementMetrics?.terrainViewHits,
        gesture: window.settlementMetrics?.cameraGesture,
      }));
      if (typeof rasterBuilds === 'number') {
        timers.heldPanRasterBuilds = held.builds - rasterBuilds;
        timers.heldPanRasterHits = held.hits - rasterHits;
        if (typeof held.gesture === 'boolean') {
          assert.equal(held.gesture, true);
          assert.equal(timers.heldPanRasterBuilds, 0);
          assert.equal(timers.heldPanRasterHits, 0);
        }
      }
      await page.mouse.up();
      if (typeof held.gesture === 'boolean') {
        await page.waitForFunction(() => window.settlementMetrics.cameraGesture === false);
      }
      await page.keyboard.up('Space');
      await page.mouse.move(cx, cy);
      await page.mouse.wheel(0, -90);
      await twoFrames();
      await page.mouse.wheel(0, 90);
    });

    await page.keyboard.press('h');
    await page.keyboard.press('2');
    const px = (x, y) => [cx + (x + .5 - Math.max(9, (w.width / 2 - 24) / 48)) * 48,
      cy + (y - 15) * 48];
    const [first, , last] = metadata.drag.map(([x, y]) => px(x, y));
    const [middleX, middleY] = px(...metadata.drag[1]);
    const clip = { x: Math.round(middleX - 6), y: Math.round(middleY - 6), width: 12, height: 12 };
    await page.mouse.move(...first);
    const beforeRoad = sha(await page.screenshot({ clip }));
    const active = s => s.towns.find(t => t.site === s.active).colony;
    const money = active(await state()).colony.money;
    const drag = await sample('path-drag', 2600, async () => {
      await page.mouse.down();
      await page.mouse.move(...last, { steps: 16 });
      await page.mouse.up();
    });
    // Capture the first frame we explicitly observed after another identical
    // stroke below. Keep screenshot cost outside the frame-time window.
    const road = await state();
    const worldSave = active(road);
    assert(metadata.drag.every(([x, y]) => worldSave.lots[y * worldSave.width + x][3]));
    assert.equal(worldSave.colony.money, money);
    assert.notEqual(sha(await page.screenshot({ clip })), beforeRoad);
    await page.keyboard.press('Control+z');
    await page.mouse.move(...first);
    const dragStart = performance.now();
    await page.mouse.down();
    await page.mouse.move(...last, { steps: 16 });
    await page.mouse.up();
    await twoFrames();
    assert.notEqual(sha(await page.screenshot({ clip })), beforeRoad);
    const dragUpperBound = performance.now() - dragStart;

    await page.mouse.click(...px(...(metadata.interiorCell || metadata.home)));
    await page.getByText(metadata.interiorLabel || /(?:Cottage|House) interior$/).waitFor();
    if (diagnostic && await page.evaluate(() => typeof window.settlementMetrics?.worldRenders === 'number')) {
      await page.waitForFunction(() => window.settlementMetrics.interiorVisible === true);
      if (await page.evaluate(() => typeof window.settlementMetrics.cameraGesture === 'boolean')) {
        await page.waitForFunction(() => window.settlementMetrics.terrainViewPixelBytes === 0);
        timers.roomTerrainPixelBytes = await page.evaluate(() => window.settlementMetrics.terrainViewPixelBytes);
      }
    }
    const interior = await sample('interior', Number(process.env.SETTLEMENT_INTERIOR_MS || 2200));
    if (diagnostic && typeof interior.worldRenders === 'number') {
      assert.equal(interior.worldRenders, 0);
      assert(interior.coveredRenders > 0);
    }
    if (process.env.SETTLEMENT_ROOM_RUNNING) {
      const roomStart = await state();
      await button(/^Resume simulation/).click();
      timers.interiorRunning = await sample('interior-running', 4000);
      await button(/^Pause simulation/).click();
      const roomEnd = await state();
      assert(roomEnd.clock > roomStart.clock + 1);
      assert(roomEnd.towns.every(t => t.colony.colony.clock === roomEnd.clock));
    }
    await page.screenshot({ path: path.join(out, `${name}-interior.png`) });
    await page.keyboard.press('Escape');

    if (metadata.towns.length === 2) {
      await button(/^Region ·/).click();
      await page.locator('[flt-semantics-identifier="regional-site-01"]').click();
      const visitAt = performance.now();
      await button('Visit settlement').click();
      await page.waitForFunction(() => JSON.parse(window.settlementPlatform.load()).active === 'site-01');
      await world.waitFor();
      await twoFrames();
      timers.switchMs = performance.now() - visitAt;
    }
    if (diagnostic) timers.storageBridge = await page.evaluate(() => window.packTimes);
    await finishDiagnostics();

    const beforeReload = await state();
    const reloadAt = performance.now();
    await page.reload();
    await ready();
    const reloadMs = performance.now() - reloadAt;
    assert.deepEqual(await state(), beforeReload);
    assert(beforeReload.towns.every(t => t.colony.colony.clock === beforeReload.clock));
    assert.deepEqual(errors, []);
    const storage = await page.evaluate(key => {
      const loadAt = performance.now(), raw = window.settlementPlatform.load();
      return { loadMs: performance.now() - loadAt, exportCharacters: raw.length,
        storedCharacters: localStorage.getItem(key).length };
    }, key);
    if (process.env.SETTLEMENT_ACCEPTANCE) await acceptance();
    assert.deepEqual(errors, []);
    return { name, fixtureSha256: sha(fixture), bundleSha256: await main, metadata, startupMs,
      paused, running, achievedSpeed, pan, drag, dragUpperBound, interior, reloadMs, storage, ...timers,
      modeSwitchAndImportVerified: !!process.env.SETTLEMENT_ACCEPTANCE };
  } catch (error) {
    await page.screenshot({ path: path.join(out, `${name}-failed.png`) }).catch(() => {});
    console.log((await page.locator('body').ariaSnapshot().catch(() => '')).slice(0, 10000));
    throw error;
  } finally {
    await context.close();
  }
}

async function main() {
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_BIN || '/usr/bin/chromium',
    headless: true, args: ['--no-sandbox', ...(process.env.SETTLEMENT_CPU_NO_GPU === '1'
      ? ['--disable-gpu'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'])] });
  try {
    const cdp = await browser.newBrowserCDPSession();
    const gpu = (await cdp.send('SystemInfo.getInfo')).gpu;
    const result = { browser: browser.version(), viewport, canvasBackend:process.env.SETTLEMENT_CPU_CANVAS==='1'?'CanvasKit CPU':'CanvasKit WebGL',
      gpuCompositor: process.env.SETTLEMENT_CPU_NO_GPU === '1' ? 'disabled' : 'SwiftShader', diagnostic: diagnostic ?? null,
      pauseMethod: process.env.SETTLEMENT_PAUSE_KEY ? 'keyboard Enter' : 'pointer click',
      profileScope: process.env.SETTLEMENT_PROFILE_RUNNING_ONLY ? 'paused and 1x' : 'all phases',
      hostLoad: require('node:os').loadavg(), measuredAt: new Date().toISOString(),
      renderer: gpu.auxAttributes.glRenderer, results: [] };
    for (const name of names) {
      const entry = await run(browser, name);
      result.results.push(entry);
      fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(result, null, 2));
      console.log(name, JSON.stringify({ paused: entry.paused?.frameMs, running: entry.running?.frameMs,
        drag: entry.drag?.frameMs, achievedSpeed: entry.achievedSpeed }));
    }
  } finally {
    await browser.close();
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
