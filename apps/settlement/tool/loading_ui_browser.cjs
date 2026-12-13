// Disposable local contexts: boot illustration, both new-world modes and Crown charters.
const assert = require('node:assert/strict'), fs = require('node:fs'), path = require('node:path');
const {chromium} = require('playwright');
const out = process.env.LOADING_OUT, url = process.env.SETTLEMENT_URL;
const fixtures = JSON.parse(fs.readFileSync(process.env.LOADING_FIXTURES));
fs.mkdirSync(out, {recursive: true});
assert(['127.0.0.1', 'localhost'].includes(new URL(url).hostname));
(async () => {
  const browser = await chromium.launch({executablePath: '/usr/bin/chromium', headless: true,
    args: ['--no-sandbox', '--disable-gpu']});
  const errors = [], results = [];
  let lastPage;
  async function context(fixture, options = {}) {
    const context = await browser.newContext({viewport: {width: 1320, height: 940}, ...options});
    if (fixture) await context.addInitScript(fixture => {
      if (!localStorage.getItem('roag.settlement.landscape.v1'))
        localStorage.setItem('roag.settlement.landscape.v1', fixture);
    }, fixture);
    const page = await context.newPage();
    lastPage = page;
    page.setDefaultTimeout(30000);
    page.on('pageerror', e => errors.push(e.message));
    page.on('response', r => { if (r.status() >= 400) errors.push(`${r.status()} ${r.url()}`); });
    await page.route('**/flutter_bootstrap.js', async route => {
      const response = await route.fetch(), body = await response.text();
      assert(body.includes('_flutter.loader.load({'));
      await route.fulfill({response, body: body.replace('_flutter.loader.load({',
        '_flutter.loader.load({ config: {canvasKitForceCpuOnly: true},')});
    });
    return {context, page};
  }
  async function ready(page) {
    await page.locator('#loading').waitFor({state: 'detached', timeout: 180000});
    const placeholder = page.locator('flt-semantics-placeholder');
    if (await placeholder.count()) await placeholder.press('Enter');
    await page.getByRole('button', {name: /^Region(?: ·|$)/})
      .or(page.getByText('An offer from the Crown', {exact: true})).first()
      .waitFor({timeout: 180000});
  }
  const state = page => page.evaluate(() => JSON.parse(window.settlementPlatform.load()));
  const town = s => s.towns.find(t => t.site === s.active);
  try {
    // Hold bootstrap to inspect real DOM artwork without spending simulation time.
    for (const reducedMotion of ['no-preference', 'reduce']) {
      const {context: ctx, page} = await context(null, {reducedMotion});
      await page.unroute('**/flutter_bootstrap.js');
      await page.route('**/flutter_bootstrap.js', r => r.fulfill({body: '', contentType: 'text/javascript'}));
      await page.goto(url);
      await page.waitForLoadState('networkidle');
      assert.equal(await page.locator('#loading-progress').isVisible(), false);
      if (reducedMotion === 'reduce') {
        const first = await page.locator('#loading canvas').evaluate(c => c.toDataURL());
        await page.waitForTimeout(600);
        assert.equal(await page.locator('#loading canvas').evaluate(c => c.toDataURL()), first);
      }
      await page.evaluate(() => window.settlementPlatform.loadingProgress(.52));
      assert.equal(await page.locator('#loading-progress').evaluate(p => p.value), .52);
      await page.screenshot({path: path.join(out, `patchwork-${reducedMotion}.png`)});
      await page.setViewportSize({width: 390, height: 844});
      assert.equal(await page.evaluate(() => document.documentElement.scrollWidth > innerWidth), false);
      await page.screenshot({path: path.join(out, `patchwork-${reducedMotion}-phone.png`)});
      await page.evaluate(() => {
        window.settlementPlatform.loadingProgress(.2);
        if (document.querySelector('progress').value !== .52) throw Error('Regressing progress');
        window.settlementPlatform.hideLoading();
        window.settlementPlatform.loadingProgress(.9);
      });
      assert.equal(await page.locator('#loading').count(), 0);
      await page.evaluate(() => window.settlementPlatform.showLoading());
      assert.equal(await page.locator('#loading').count(), 1);
      if (reducedMotion === 'reduce') {
        const {layouts, biomeSamples} = await page.evaluate(() => {
          const {start, update, finish} = window.settlementLoading;
          const random = Math.random, layouts = [], biomeSamples = [];
          function reopen(biomeRoll, seed) {
            let n = seed, chooseBiome = true;
            Math.random = () => {
              if (chooseBiome) {
                chooseBiome = false;
                return biomeRoll;
              }
              n = (Math.imul(1664525, n) + 1013904223) >>> 0;
              return n / 4294967296;
            };
            finish();
            start();
            return document.querySelector('#loading canvas');
          }
          const colorAt = (pixels, offset) =>
            pixels[offset] << 16 | pixels[offset + 1] << 8 | pixels[offset + 2];
          try {
            for (const roll of [0, .25, .5, .75]) {
              const canvas = reopen(roll, 42);
              const ctx = canvas.getContext('2d');
              const opening = ctx.getImageData(0, 0, canvas.width, canvas.height).data;
              const colors = new Map();
              for (let i = 0; i < opening.length; i += 4) {
                const color = colorAt(opening, i);
                colors.set(color, (colors.get(color) ?? 0) + 1);
              }
              const [background] = [...colors].reduce((a, b) => a[1] > b[1] ? a : b);
              update(1);
              const complete = ctx.getImageData(0, 0, canvas.width, canvas.height).data;
              const paintedColors = new Set();
              for (let i = 0; i < complete.length; i += 4) {
                const before = colorAt(opening, i), after = colorAt(complete, i);
                if (before !== background && before !== after) throw Error('Revealed tiles changed');
                paintedColors.add(after);
              }
              biomeSamples.push({background, colors: paintedColors.size, bitmap: canvas.toDataURL()});
            }
            for (let seed = 1; seed <= 8; seed++) {
              const canvas = reopen(0, seed);
              update(1);
              const pixels = canvas.getContext('2d').getImageData(0, 0,
                canvas.width, canvas.height).data;
              const water = [], grove = [], rock = [], trail = [];
              for (let cell = 0; cell < 200; cell++) {
                const x = cell % 20, y = Math.floor(cell / 20);
                const offset = (y * 24 * canvas.width + x * 24) * 4;
                const color = colorAt(pixels, offset);
                if (color === 0x294d57 || color === 0x3b6670) water.push(cell);
                if (color === 0x293c30 || color === 0x83a66c) grove.push(cell);
                if (color === 0x46504b || color === 0xa0aaa1) rock.push(cell);
                if (color === 0x9a895b || color === 0xb2a06a) trail.push(cell);
              }
              const before = canvas.toDataURL();
              start();
              if (document.querySelector('#loading canvas').toDataURL() !== before) {
                throw Error('Active layout changed');
              }
              layouts.push({grove, rock, trail, horizontal: water.some(i => i % 20 === 0) &&
                water.some(i => i % 20 === 19)});
            }
          } finally { Math.random = random; }
          return {layouts, biomeSamples};
        });
        assert.equal(new Set(biomeSamples.map(sample => sample.background)).size, 4,
          'Reopening should select among four distinct biome backdrops');
        for (const [index, sample] of biomeSamples.entries()) {
          assert(sample.colors > 5, 'The biome should render sprite masks as well as terrain colors');
          fs.writeFileSync(path.join(out, `patchwork-biome-${index + 1}.png`),
            Buffer.from(sample.bitmap.split(',')[1], 'base64'));
        }
        for (const feature of ['grove', 'rock', 'trail']) {
          assert(new Set(layouts.map(layout => layout[feature].join())).size >= 3,
            `Reopening should change ${feature} positions even at full reveal`);
        }
        assert(layouts.some(layout => layout.horizontal) && layouts.some(layout => !layout.horizontal),
          'Reopened layouts should have rivers running in both directions');
      }
      await page.evaluate(() => window.settlementPlatform.hideLoading());
      await ctx.close();
    }
    for (const mode of ['Survival', 'Creative']) {
      // match the existing browser codec's JSON number representation before reload.
      const fixture = JSON.stringify(JSON.parse(fixtures[mode].room));
      const {context: ctx, page} = await context(fixture);
      const btn = name => page.getByRole('button', {name, exact: typeof name === 'string'});
      const began = Date.now();
      await page.goto(new URL('?profile=1', url).href);
      await ready(page);
      const openingMs = Date.now() - began;
      assert(await page.evaluate(() => !('settlementDebug' in window) &&
        !('settlementMetrics' in window) && !('reportMetrics' in settlementPlatform) &&
        !('registerDebug' in settlementPlatform)), 'Legacy profile URL exposed development hooks');
      const authored = JSON.parse(fixture);
      const loaded = await state(page);
      delete loaded.landOffer;
      assert.deepEqual(loaded, authored, 'Opening changed the authored landscape');
      const crown = page.getByText('An offer from the Crown', {exact: true});
      if (mode === 'Creative') await crown.waitFor();
      if (await crown.isVisible()) await btn('Consider later').click();
      const original = await page.evaluate(() => settlementPlatform.load());
      await page.reload(); await ready(page);
      assert.equal(await page.evaluate(() => settlementPlatform.load()), original);
      await btn(/^Landscape menu/).click();
      assert.equal(await page.getByRole('menuitem', {name: 'Sudo / Debug view', exact: true}).count(), 0);
      await page.getByRole('menuitem', {name: 'New landscape…', exact: true}).click();
      const dialog = page.getByRole('alertdialog');
      await dialog.getByRole('button', {name: /^Mode/}).click();
      await page.getByRole('menuitem', {name: mode, exact: true}).click();
      await dialog.getByRole('textbox', {name: 'World seed', exact: true}).fill('202');
      await btn('Create world').click();
      await page.locator('#loading').waitFor({state: 'visible'});
      await page.screenshot({path: path.join(out, `${mode}-creating.png`)});
      await ready(page);
      assert.equal(await btn('Start building').count(), 0);
      assert.equal(await btn('Expand land').count(), 0);
      await btn('Ⅱ').click();
      const before = await state(page);
      assert.equal(before.discoveries.mode, mode === 'Creative' ? 'freeBuild' : 'discovery');
      assert.equal(await btn('Unlock a region').count(), 0);
      assert.equal(await btn('Land offer').count(), 0);
      assert.equal(await crown.count(), 0);
      const world = page.getByRole('group', {name: 'Settlement world', exact: true});
      if (mode === 'Creative') {
        const bounds = await world.boundingBox();
        const x = bounds.x + bounds.width / 2 + (2.5 - Math.max(5, bounds.width / 96)) * 48;
        const y = bounds.y + bounds.height / 2 - 48;
        await page.keyboard.press('1');
        await page.mouse.move(x, y);
        await page.mouse.down();
        await page.mouse.move(x + 144, y, {steps: 10});
        await page.mouse.up();
        await crown.waitFor();
        const unlock = btn('Unlock free');
        assert.equal(await unlock.count(), 3);
        await unlock.first().click();
        const bought = await state(page);
        assert.equal(bought.towns.length, before.towns.length + 1);
        assert.equal(bought.towns[0].colony.colony.money, before.towns[0].colony.colony.money);
        assert.deepEqual(bought.towns[0].colony.expansion, before.towns[0].colony.expansion);
      }
      const saved = await page.evaluate(() => window.settlementPlatform.load());
      await page.reload(); await ready(page);
      assert.equal(await page.evaluate(() => window.settlementPlatform.load()), saved);
      results.push({mode, exactAuthoredRoomReload: true, newWorld: true, milestoneOffer: true,
        creativeFreePurchase: mode === 'Creative', openingMs, canvasBackend: 'CanvasKit CPU, GPU disabled'});
      await ctx.close();
      console.log('PASS', mode, 'loading and regional choices');
    }
    // A developed Survival town enables the existing paid transaction.
    const fixture = fs.readFileSync(process.env.LOADING_DEVELOPED_FIXTURE, 'utf8');
    const {context: ctx, page} = await context(fixture);
    await page.goto(url); await ready(page);
    const before = await state(page), money = town(before).colony.colony.money;
    await page.getByText('An offer from the Crown', {exact: true}).waitFor();
    const unlock = page.getByRole('button', {name: /^Unlock ·/}).first();
    assert.equal(await unlock.isEnabled(), true);
    await page.screenshot({path: path.join(out, 'Survival-ready-regional-choices.png')});
    await unlock.click();
    const bought = await state(page);
    assert.equal(bought.towns.length, before.towns.length + 1);
    const previousTown = bought.towns.find(t => t.site === before.active);
    assert.deepEqual(previousTown.colony.expansion, town(before).colony.expansion);
    assert.equal(bought.towns[0].colony.colony.money, money - 60000);
    assert.equal(town(bought).colony.colony.money, 50000);
    assert.deepEqual(previousTown.colony.colony.residents, town(before).colony.colony.residents);
    const saved = await page.evaluate(() => window.settlementPlatform.load());
    await page.reload(); await ready(page);
    assert.equal(await page.evaluate(() => window.settlementPlatform.load()), saved);
    await ctx.close();
    assert.deepEqual(errors, []);
    fs.writeFileSync(path.join(out, 'ui-results.json'), JSON.stringify({results, paidSurvivalPurchase: true,
      reducedMotion: true, phoneIllustration: true, loadingBiomes: 4, errors}, null, 2));
  } catch (e) {
    if (lastPage && !lastPage.isClosed()) {
      await lastPage.screenshot({path: path.join(out, 'failed.png')}).catch(() => {});
      fs.writeFileSync(path.join(out, 'failed-aria.txt'), await lastPage.locator('body').ariaSnapshot().catch(() => ''));
      fs.writeFileSync(path.join(out, 'failed-save.json'), await lastPage.evaluate(() => window.settlementPlatform?.load()).catch(() => '') || '');
    }
    throw e;
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
