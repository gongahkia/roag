// Matched opening measurements from authored paused saves, never a player profile.
const assert = require('node:assert/strict');
const fs = require('node:fs'), path = require('node:path'), os = require('node:os');
const {createHash} = require('node:crypto');
const {chromium} = require('playwright');
const out = process.env.LOADING_OUT, url = process.env.SETTLEMENT_URL;
const fixtures = JSON.parse(fs.readFileSync(process.env.LOADING_FIXTURES));
const sha = value => createHash('sha256').update(value).digest('hex');
fs.mkdirSync(out, {recursive: true});
assert(['127.0.0.1', 'localhost'].includes(new URL(url).hostname));
(async () => {
  const results = [];
  for (const mode of (process.argv.slice(2).length ? process.argv.slice(2) : ['Survival', 'Creative'])) {
    const browser = await chromium.launch({executablePath: '/usr/bin/chromium', headless: true,
      args: ['--no-sandbox', '--disable-gpu']});
    try {
      const page = await browser.newPage({viewport: {width: 1320, height: 940}});
      const fixture = fixtures[mode].room, errors = [];
      page.on('pageerror', e => errors.push(e.message));
      await page.addInitScript(fixture => {
        if (!localStorage.getItem('roag.settlement.landscape.v1'))
          localStorage.setItem('roag.settlement.landscape.v1', fixture);
      }, fixture);
      await page.route('**/flutter_bootstrap.js', async route => {
        const response = await route.fetch(), body = await response.text();
        assert(body.includes('_flutter.loader.load({'));
        await route.fulfill({response, body: body.replace('_flutter.loader.load({',
          '_flutter.loader.load({ config: {canvasKitForceCpuOnly: true},')});
      });
      const cdp = await page.context().newCDPSession(page);
      await cdp.send('Profiler.enable');
      await cdp.send('Profiler.setSamplingInterval', {interval: 2000});
      await cdp.send('Profiler.start');
      const began = Date.now(), hostLoad = os.loadavg();
      await page.goto(url);
      await page.locator('#loading').waitFor({state: 'detached', timeout: 180000});
      const placeholder = page.locator('flt-semantics-placeholder');
      if (await placeholder.count()) await placeholder.press('Enter');
      await page.getByRole('button', {name: /^Region ·/}).waitFor({timeout: 180000});
      await page.getByText('Preparing world', {exact: true}).waitFor({state: 'hidden', timeout: 180000});
      const openingMs = Date.now() - began;
      const {profile} = await cdp.send('Profiler.stop');
      fs.writeFileSync(path.join(out, `${mode}-opening.cpuprofile`), JSON.stringify(profile));
      const nodes = new Map(profile.nodes.map(n => [n.id, n])), selfUs = {};
      for (let i = 0; i < profile.samples.length; i++) {
        const frame = nodes.get(profile.samples[i]).callFrame;
        const group = frame.url.includes('/canvaskit/') ? 'CanvasKit'
          : frame.url.endsWith('main.dart.js') ? 'application' : 'other';
        selfUs[group] = (selfUs[group] || 0) + profile.timeDeltas[i];
      }
      assert.equal(await page.evaluate(() => window.settlementPlatform.load()), fixture);
      assert.deepEqual(errors, []);
      results.push({mode, openingMs, sampledSelfUs: selfUs, fixtureSha256: sha(fixture),
        bundleSha256: sha(fs.readFileSync(path.join(process.env.SETTLEMENT_BUILD_DIR, 'main.dart.js'))),
        browser: browser.version(), canvasBackend: 'CanvasKit CPU, GPU disabled', hostLoad,
        viewport: {width: 1320, height: 940}, exactPausedSave: true, errors});
      fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(results, null, 2));
      console.log('PASS', mode, openingMs, JSON.stringify(selfUs));
    } finally { await browser.close(); }
  }
})().catch(e => { console.error(e); process.exitCode = 1; });
