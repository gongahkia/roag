// Synthetic saves and isolated contexts only; ports serve frozen release builds.
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');
const {createHash} = require('node:crypto');
const {chromium} = require('playwright');
const {hostSnapshot, stallPercent} = require('./browser_profile_host.cjs');
const input = process.argv[2], out = process.argv[3];
fs.mkdirSync(out, {recursive: true});
const logger = fs.readFileSync(path.join(__dirname, 'live_profile.js'), 'utf8');
const ports = (process.env.MAX_MAP_PORTS || '37614,37615').split(',').map(Number);
const repeats = Number(process.env.MAX_MAP_REPEATS || 3);
(async () => {
  const browser = await chromium.launch({executablePath: '/usr/bin/chromium', headless: true, args: ['--no-sandbox']});
  const results = [];
  try {
    for (let repeat = 0; repeat < repeats; repeat++) {
      for (const action of ['running', 'expand', ...(repeat === 0 ? ['pixels'] : [])]) {
        if (process.env.MAX_MAP_ACTION && process.env.MAX_MAP_ACTION !== action) continue;
        for (const creative of action === 'pixels' ? [false, true] : [true]) {
          for (const port of repeat % 2 ? [...ports].reverse() : ports) {
            const name = action === 'expand' ? 'dense-parcel-5' : 'dense-max';
            const root = JSON.parse(fs.readFileSync(`${input}/${name}.json`, 'utf8'));
            root.towns.forEach(t => {
              t.colony.colony.speed = action === 'running' ? 4 : 0;
              t.colony.colony.unlimited = creative;
            });
            const context = await browser.newContext({viewport: {width: 1280, height: 800}, reducedMotion: process.env.MAX_MAP_MOTION === 'normal' ? 'no-preference' : 'reduce'});
            const page = await context.newPage(), errors = [];
            page.on('pageerror', e => { errors.push(e.message); console.error('PAGE_ERROR', e.message); });
            page.on('console', m => { if (m.type() === 'error') console.error('BROWSER_ERROR', m.text()); });
            await page.addInitScript(save => localStorage.setItem('roag.settlement.landscape.v1', save), JSON.stringify(root));
            await page.goto(`http://127.0.0.1:${port}/roag/settlement/?profile=1`);
            await page.bringToFront();
            await page.waitForFunction(() => !document.querySelector('#loading') && window.settlementMetrics, {}, {timeout: 120000});
            await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
            await page.getByRole('button', {name: 'Landscape menu', exact: true}).waitFor();
            await page.evaluate(() => document.fonts.ready);
            const cold = await page.evaluate(() => structuredClone(settlementMetrics));
            await page.evaluate(logger);
            const cdp = await context.newCDPSession(page);
            await cdp.send('Performance.enable');
            const metrics = async () => Object.fromEntries((await cdp.send('Performance.getMetrics')).metrics.map(m => [m.name, m.value]));
            const before = await metrics();
            let sample = null, hostStallPercent = null, actionLatency = null, saveSha256 = null;
            if (action === 'pixels') {
              await page.waitForTimeout(500);
              const saved = await page.evaluate(() => settlementPlatform.load());
              for (const zoom of ['close', 'wide']) {
                if (zoom === 'wide') for (let i = 0; i < 2; i++) await page.getByRole('button', {name: 'Zoom out (−)', exact: true}).click();
                await page.waitForTimeout(200);
                await page.screenshot({path: `${out}/${port}-${creative ? 'Creative' : 'Survival'}-${zoom}.png`});
              }
              assert.equal(await page.evaluate(() => settlementPlatform.load()), saved);
            } else if (action === 'expand') {
              await page.getByRole('button', {name: 'Expand land', exact: true}).click();
              await page.getByRole('button', {name: /^Direction/}).click();
              await page.keyboard.press('ArrowDown');
              await page.keyboard.press('Enter');
              await page.getByRole('button', {name: 'Direction South', exact: true}).waitFor();
              const hostBefore = hostSnapshot();
              await page.evaluate(() => {
                window.__sample = roagLiveProfile.sample('final-parcel', 5000);
                const started = performance.now();
                window.__actionLatency = new Promise(resolve => {
                  window.addEventListener('pointerup', () => {
                    const input = performance.now();
                    requestAnimationFrame(() => {
                      const firstFrame = performance.now();
                      requestAnimationFrame(() => resolve({
                        event: 'pointerup',
                        inputOffsetMs: input - started,
                        inputToFirstFrameMs: firstFrame - input,
                        inputToSecondFrameMs: performance.now() - input,
                      }));
                    });
                  }, {capture: true, once: true});
                });
              });
              await page.getByRole('button', {name: /^Unlock land/}).click();
              sample = await page.evaluate(() => window.__sample);
              hostStallPercent = stallPercent(hostBefore, hostSnapshot());
              actionLatency = await page.evaluate(() => Promise.race([
                window.__actionLatency,
                new Promise(resolve => setTimeout(() => resolve(null), 2000)),
              ]));
              assert(actionLatency, 'Unlock interaction did not produce two animation callbacks');
              const final = await page.evaluate(() => roagLiveProfile.metadata());
              assert.equal(final.width, 120);
              assert.equal(final.height, 110);
              const save = await page.evaluate(() => settlementPlatform.load());
              saveSha256 = createHash('sha256').update(save).digest('hex');
              fs.writeFileSync(`${out}/${port}-expanded-${repeat}.json`, save);
            } else {
              sample = await page.evaluate(() => roagLiveProfile.sample('dense-max-4x', 12000));
            }
            const after = await metrics(), final = await page.evaluate(() => structuredClone(settlementMetrics));
            assert.deepEqual(errors, []);
            if (sample) assert(sample.valid, `invalid sample on ${port}`);
            const row = {port, repeat, action, creative, cold, sample, before, after, final,
              hostStallPercent, actionLatency, saveSha256, errors};
            results.push(row);
            fs.writeFileSync(`${out}/results.json`, JSON.stringify(results, null, 2));
            console.log(JSON.stringify({port, repeat, action, coldBake: cold.timings.sceneBake, components: sample?.components, chunks: final.terrainChunkBuilds, chunkHits: final.terrainChunkHits}));
            await context.close();
          }
        }
      }
    }
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
