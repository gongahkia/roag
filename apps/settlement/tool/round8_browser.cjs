// Real UI and work in authored local worlds, isolated CPU CanvasKit contexts.
const assert = require('node:assert/strict'), fs = require('node:fs'), path = require('node:path');
const {createHash} = require('node:crypto'), {chromium} = require('playwright');
const out = process.env.ROUND8_OUT, url = process.env.SETTLEMENT_URL;
const fixtures = JSON.parse(fs.readFileSync(path.join(out, 'fixtures.json')));
assert(['127.0.0.1', 'localhost'].includes(new URL(url).hostname));
const sha = createHash('sha256').update(fs.readFileSync(path.join(process.env.SETTLEMENT_BUILD_DIR, 'main.dart.js'))).digest('hex');
(async () => {
 for (const mode of (process.argv.slice(2).length ? process.argv.slice(2) : ['Survival', 'Creative'])) {
  const browser = await chromium.launch({executablePath: '/usr/bin/chromium', headless: true, args: ['--no-sandbox', '--disable-gpu']});
  const page = await browser.newPage({viewport: {width: 1320, height: 940}}), errors = [];
  page.setDefaultTimeout(30000);
  page.on('pageerror', e => errors.push(e.message));
  page.on('response', r => {if (r.status() >= 400) errors.push(`${r.status()} ${r.url()}`);});
  await page.route('**/flutter_bootstrap.js', async route => {
   const response = await route.fetch(), body = await response.text();
   assert(body.includes('_flutter.loader.load({'));
   await route.fulfill({response, body: body.replace('_flutter.loader.load({', '_flutter.loader.load({ config: {canvasKitForceCpuOnly: true},')});
  });
  const btn = name => page.getByRole('button', {name, exact: typeof name === 'string'});
  const raw = () => page.evaluate(() => window.settlementPlatform.load());
  const state = async () => JSON.parse(await raw());
  const town = s => s.towns.find(t => t.site === s.active);
  async function ready() {
   await page.locator('#loading').waitFor({state: 'detached', timeout: 180000});
   const p = page.locator('flt-semantics-placeholder'); if (await p.count()) await p.press('Enter');
   await btn(/^Region ·/).waitFor({timeout: 180000});
  }
  async function point(x, y) {
   const w = await page.getByRole('group', {name: 'Settlement world', exact: true}).boundingBox();
   return [w.x + w.width / 2 + (x + .5 - Math.max(9, (w.width / 2 - 24) / 48)) * 48, w.y + w.height / 2 + (y - 15) * 48];
  }
  async function waitState(predicate) {
   const until = Date.now() + 300000;
   while (Date.now() < until) {
    const s = await state(); if (predicate(s)) return s;
    const choices = btn(/^Choose /); if (await choices.count()) await choices.first().click();
    await page.waitForTimeout(200);
   }
   throw Error('Actual-work state wait timed out');
  }
  const shot = stage => page.screenshot({path: path.join(out, `${mode}-crafts-${stage}.png`)});
  try {
   await page.route('**/round8-fixture', r => r.fulfill({contentType: 'text/html', body: '<!doctype html><script src="platform.js"></script>'}));
   await page.goto(url + 'round8-fixture');
   await page.evaluate(fixture => window.settlementPlatform.save(fixture), fixtures[mode].crafts);
   await page.goto(url); await ready();
   await btn('4×').click();
   await waitState(s => town(s).rooms.orders.every(o => o.complete)); await btn('Ⅱ').click();
   assert.equal((await state()).history.filter(h => h.kind === 'craft-commission').length, 4);
   await page.mouse.click(...await point(2, 14)); await btn('Furnish room').click();
   await page.getByText('Local craft proposals', {exact: true}).click();
   const request = btn(/^Request /); assert.equal(await request.count(), 3);
   await request.first().click(); assert.equal(town(await state()).rooms.orders.length, 5);
   await shot('proposals'); await btn('Done furnishing').click(); await page.keyboard.press('Escape');
   await btn('4×').click(); await waitState(s => town(s).rooms.orders.every(o => o.complete)); await btn('Ⅱ').click();
   await page.mouse.click(...await point(2, 14)); await btn('Furnish room').click();
   await btn('Use empty layout').click();
   await page.getByText('Choose completed furnishing', {exact: true}).click();
   await page.getByRole('menuitem', {name: 'Fantasy vessel 1 #2', exact: true}).click();
   await btn('Room cell 2, 1').click();
   const owner = fixtures[mode].craftOwner;
   assert.deepEqual(town(await state()).rooms.layouts[owner].items['furnishing-2'], [2, 1]);
   const before = JSON.stringify(town(await state()).rooms.layouts);
   await btn('Room cell 4, 5').click(); assert.equal(JSON.stringify(town(await state()).rooms.layouts), before);
   await btn('Store selected furnishing').click(); await btn('Undo room edit').click(); await btn('Redo room edit').click(); await btn('Undo room edit').click();
   await shot('editor'); await btn('Done furnishing').click(); await shot('native-room'); await page.keyboard.press('Escape');
   const saved = await raw(); fs.writeFileSync(path.join(out, `${mode}-crafts-final-state.json`), saved);
   await page.reload(); await ready(); assert(await raw() === saved, 'Canonical export changed on reload');
   assert.deepEqual(errors, []);
   fs.writeFileSync(path.join(out, `${mode}-crafts-browser.json`), JSON.stringify({mode, passed: true, sha, canvasBackend: 'CanvasKit CPU, GPU disabled', errors}, null, 2));
   console.log('PASS', mode, 'craft commissions');
  } catch (e) {
   fs.writeFileSync(path.join(out, `${mode}-crafts-failed.json`), await raw().catch(() => '') || '');
   await shot('failed').catch(() => {}); fs.writeFileSync(path.join(out, `${mode}-crafts-failed-aria.txt`), await page.locator('body').ariaSnapshot().catch(() => ''));
   throw e;
  } finally {await browser.close();}
 }
})().catch(e => {console.error(e); process.exitCode = 1;});
