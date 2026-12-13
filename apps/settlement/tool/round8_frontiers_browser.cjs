// Real UI and work in authored local worlds, isolated CPU CanvasKit contexts.
const assert = require('node:assert/strict'), fs = require('node:fs'), path = require('node:path');
const {createHash} = require('node:crypto'), {chromium} = require('playwright');
const out = process.env.ROUND8_OUT, url = process.env.SETTLEMENT_URL;
const fixtures = JSON.parse(fs.readFileSync(path.join(out, 'fixtures.json')));
assert(['127.0.0.1', 'localhost'].includes(new URL(url).hostname));
const sha = createHash('sha256').update(fs.readFileSync(path.join(process.env.SETTLEMENT_BUILD_DIR, 'main.dart.js'))).digest('hex');
(async () => {
 for (const mode of (process.argv.slice(2).length ? process.argv.slice(2) : ['Survival', 'Creative'])) {
  for (const preset of (process.env.ROUND8_CASES?.split(',') || ['sunlands','emberlands','tidalIsles','islesFerry'])) {
  const browser = await chromium.launch({executablePath: '/usr/bin/chromium', headless: true, args: ['--no-sandbox', '--disable-gpu']});
  const page = await browser.newPage({viewport: {width: 1320, height: 940}}), errors = [], loadedImages = new Set(), consoleErrors = [];
  page.setDefaultTimeout(30000);
  page.on('pageerror', e => errors.push(e.message));
  page.on('console', m => {if (m.type() === 'error' || /exception|unable to load asset|failed to decode/i.test(m.text())) consoleErrors.push(m.text());});
  page.on('response', r => {if (r.status() >= 400) errors.push(`${r.status()} ${r.url()}`);});
  page.on('response', r => {
   if (r.ok() && new URL(r.url()).pathname.endsWith('.png')) {
    r.finished().then(() => loadedImages.add(new URL(r.url()).pathname.split('/').pop())).catch(() => {});
   }
  });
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
   const choices=btn(/^Choose /);
   await btn(/^Region(?: ·|$)/).or(choices.first()).first().waitFor({timeout:180000});
   if(await choices.count()) await choices.first().click();
   await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});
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
  async function pauseWorld() {
   for(let attempt=0;attempt<10;attempt++) {
    if(town(await state()).colony.colony.speed===0) return;
    const choices=btn(/^Choose /); if(await choices.count()) await choices.first().click();
    try {await btn('Ⅱ').click({timeout:2000,noWaitAfter:true});}
    catch(e) {if(town(await state()).colony.colony.speed===0) return;if(!await choices.count()) throw e;}
   }
   throw Error('Could not pause after resolving discovery');
  }
  const shot = stage => page.screenshot({path: path.join(out, `${mode}-${preset}-${stage}.png`)});
  try {
   await page.route('**/round8-fixture', r => r.fulfill({contentType: 'text/html', body: '<!doctype html><script src="platform.js"></script>'}));
   await page.goto(url + 'round8-fixture');
   await page.evaluate(fixture => window.settlementPlatform.save(fixture), fixtures[mode][preset]);
   await page.goto(url); await ready();
   const initial=await state(), people=town(initial).colony.colony.residents;
   assert(people.every(r => /^(sunfolk|dunefolk|emberkin|cinderwings|tidefolk|coilfolk)-v1$/.test(r.people)));
   await shot('landscape');
   await page.mouse.click(...await point(2,14));
   await page.getByText(/Cottage interior$/).waitFor();
   const owner = people.find(r => r.id === 'home-1'); assert(owner);
   const portrait = `person-${owner.bodyId}-${['cream','teal','clay','lilac'][owner.palette]}.png`;
   const imageDeadline = Date.now() + 30000;
   while (!loadedImages.has(portrait)) {assert(Date.now() < imageDeadline, `Portrait did not load: ${portrait}`);await page.waitForTimeout(50);}
   await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(resolve)))));
   await shot('native-home');
   if (process.env.ROUND8_VISUAL_ONLY === '1') {
    assert.deepEqual(errors, []); assert.deepEqual(consoleErrors, []);
    fs.writeFileSync(path.join(out, `${mode}-${preset}-visual.json`), JSON.stringify({mode,preset,sha,portrait,passed:true,errors,consoleErrors},null,2));
    console.log('PASS',mode,preset,'loaded native portrait'); continue;
   }
   await page.keyboard.press('Escape');
   await btn('4×').click();
   await waitState(s => preset==='islesFerry' ? town(s).colony.colony.ferries?.routes?.[0]?.delivered > 0 :
     town(s).colony.colony.workEarned > 1000 && town(s).produced.provisions > 0 && (preset!=='emberlands'||town(s).produced.materials>0));
   await pauseWorld();
   const final=await state(), actual=town(final).colony.colony.residents;
   for(const before of people) {
     const after=actual.find(r=>r.id===before.id);assert(after);assert.equal(after.name,before.name);assert.equal(after.bodyId,before.bodyId);assert.equal(after.palette,before.palette);
   }
   await shot('working');
   const saved=await raw(); fs.writeFileSync(path.join(out,`${mode}-${preset}-final-state.json`),saved);
   await page.reload();await ready();assert.equal(await raw(),saved,'Canonical export changed on reload');
   if(preset==='sunlands') {
     await btn('Landscape menu').click();await page.getByRole('menuitem',{name:'New landscape…',exact:true}).click();
     const dialog=page.getByRole('alertdialog');
     await dialog.getByRole('button',{name:/^Mode/}).click();await page.getByRole('menuitem',{name:mode,exact:true}).click();
     await dialog.getByRole('button',{name:/^Environment/}).click();await page.getByRole('menuitem',{name:'Sunlands',exact:true}).click();
     await btn('Create world').click();await page.locator('#loading').waitFor({state:'visible'});await shot('new-world-patchwork');
     await ready();await btn('Start building').click();
     const choices=btn(/^Choose /);if(await choices.count()) await choices.first().click();
     await pauseWorld();
     assert.equal(town(await state()).colony.generation.preset,'sunlands');await shot('new-world');
   }
   assert.deepEqual(errors,[]); assert.deepEqual(consoleErrors,[]);
   fs.writeFileSync(path.join(out,`${mode}-${preset}-browser.json`),JSON.stringify({mode,preset,passed:true,sha,canvasBackend:'CanvasKit CPU, GPU disabled',errors},null,2));
   console.log('PASS',mode,preset,'native work and identities');
  } catch (e) {
   fs.writeFileSync(path.join(out, `${mode}-${preset}-failed.json`), await raw().catch(() => '') || '');
   await shot('failed').catch(() => {}); fs.writeFileSync(path.join(out, `${mode}-${preset}-failed-aria.txt`), await page.locator('body').ariaSnapshot().catch(() => ''));
   throw e;
  } finally {await browser.close();}
 }}
})().catch(e => {console.error(e); process.exitCode = 1;});
