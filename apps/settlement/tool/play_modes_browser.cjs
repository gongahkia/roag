// Local release verification with real browser input and disposable storage.
const assert = require('node:assert/strict');
const path = require('node:path');
const { chromium } = require('playwright');

const url = process.env.SETTLEMENT_URL || 'http://127.0.0.1:37541/roag/settlement/';
const town = state => state.towns.find(entry => entry.site === state.active).colony;

async function main() {
  assert(['127.0.0.1', 'localhost'].includes(new URL(url).hostname));
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM_BIN || '/usr/bin/chromium',
    headless: true,
    args: ['--no-sandbox'],
  });
  const page = await browser.newPage({ viewport: { width: 1024, height: 640 } });
  try {
    page.setDefaultTimeout(20000);
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    page.on('response', response => {
      if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`);
    });
    const button = name => page.getByRole('button', { name, exact: typeof name === 'string' });
    const state = () => page.evaluate(() => JSON.parse(window.settlementPlatform.load()));
    async function ready() {
      await page.locator('#loading').waitFor({ state: 'detached' });
      const semantics = page.locator('flt-semantics-placeholder');
      if (await semantics.count()) await semantics.press('Enter');
      await button(/^Region(?: ·|$)/).waitFor();
    }
    async function menu(name) {
      await button('Landscape menu').click();
      await page.getByRole('menuitem', { name, exact: true }).click();
    }
    async function pause() {
      await button('Ⅱ').click();
    }
    async function proofOfMode(mode) {
      await menu('World information & seed');
      await page.getByText(`Mode · ${mode}`, { exact: true }).waitFor();
      await button('Back to settlement').click();
    }
    async function newWorld(mode) {
      await menu('New landscape…');
      const dialog = page.getByRole('alertdialog');
      await dialog.getByRole('button', { name: /^Mode/ }).click();
      const modes = page.getByRole('menu').getByRole('menuitem');
      await modes.first().waitFor();
      assert.equal(await modes.count(), 2);
      assert.equal(await page.getByRole('menuitem', { name: 'Survival', exact: true }).count(), 1);
      assert.equal(await page.getByRole('menuitem', { name: 'Creative', exact: true }).count(), 1);
      await page.getByRole('menuitem', { name: mode, exact: true }).click();
      assert.equal(await dialog.getByRole('button', { name: /^(Progression|Scenario|Incidents)/ }).count(), 0);
      await dialog.getByRole('textbox', { name: 'World seed', exact: true }).fill('5');
      await button('Create world').click();
      await button('Start building').click();
      await pause();
      await proofOfMode(mode);
    }
    async function buildCottages() {
      const world = await page.getByRole('group', { name: 'Settlement world', exact: true }).boundingBox();
      const cell = x => [world.x + world.width / 2 + (x + .5 - Math.max(9, (world.width / 2 - 24) / 48)) * 48,
        world.y + world.height / 2 - 48];
      await page.keyboard.press('1');
      await page.mouse.move(...cell(2));
      await page.mouse.down();
      await page.mouse.move(...cell(5), { steps: 12 });
      await page.mouse.up();
      await page.waitForFunction(() => JSON.parse(window.settlementPlatform.load())
        .towns[0].colony.lots.filter(lot => lot[4] != null).length === 4);
    }

    await page.goto(url);
    await ready();
    await button('Start building').click();
    await pause();
    await proofOfMode('Survival');

    await newWorld('Survival');
    let saved = await state();
    const survivalMoney = town(saved).colony.money;
    assert.equal(saved.discoveries.mode, 'discovery');
    assert.equal(town(saved).colony.preparedness.mode, 'standard');
    assert.equal(saved.discovered.includes('site-12'), false);
    await buildCottages();
    assert.equal(town(await state()).colony.money, survivalMoney - 20000);
    await menu('Watch a year · 16×');
    const defer = button('Choose later');
    await defer.waitFor({ timeout: 120000 });
    if (process.env.SETTLEMENT_DISCOVERY_SHOT) {
      await page.waitForTimeout(220);
      await page.screenshot({ path: process.env.SETTLEMENT_DISCOVERY_SHOT });
    }
    const cards = page.locator('[flt-semantics-identifier^="discovery-card-"]');
    assert.equal(await cards.count(), 3);
    const bounds = await Promise.all([0, 1, 2].map(i => cards.nth(i).boundingBox()));
    assert(bounds.every(rect => rect && Math.abs(rect.y - bounds[0].y) < 1));
    assert(bounds[0].x < bounds[1].x && bounds[1].x < bounds[2].x);
    const offer = (await state()).discoveries.pending;
    await defer.click();
    await pause();
    saved = await state();
    assert.deepEqual(saved.discoveries.pending, offer);
    await page.reload();
    await ready();
    assert.equal(await defer.count(), 0);
    assert.deepEqual((await state()).discoveries.pending, saved.discoveries.pending);
    await button(/^New discovery ·/).click();
    const firstChoice = button(/^Choose (?!later$)/).first();
    await firstChoice.click();
    await page.waitForFunction(() => JSON.parse(window.settlementPlatform.load()).discoveries.pending == null);
    assert.deepEqual((await state()).discoveries.selected, [offer.choices[0]]);
    console.log('PASS Survival charges for construction, auto-opens three discovery cards, and supports deferral, reload and selection');

    await newWorld('Creative');
    saved = await state();
    const creativeMoney = town(saved).colony.money;
    assert.equal(saved.discoveries.mode, 'freeBuild');
    assert.equal(town(saved).colony.preparedness.mode, 'peaceful');
    assert(saved.discovered.includes('site-12'));
    await buildCottages();
    assert.equal(town(await state()).colony.money, creativeMoney);
    await button('4×').click();
    await page.waitForFunction(() => JSON.parse(window.settlementPlatform.load()).towns[0].colony.colony.residents
      .some(resident => resident.arrived));
    await pause();
    saved = await state();
    assert.equal(saved.discoveries.pending, null);
    await page.reload();
    await ready();
    await proofOfMode('Creative');
    assert.deepEqual(await state(), saved);
    console.log('PASS Creative builds for free, runs resident activity and reloads with peaceful rules and all biomes');

    await button('Landscape menu').click();
    assert.equal(await page.getByRole('menuitem', { name: /Unlimited building|Sudo|^Incidents:/ }).count(), 0);
    await page.getByRole('menuitem', { name: 'Preparedness & incidents', exact: true }).click();
    assert.equal(await button(/^(Peaceful|Standard)$/).count(), 0);
    await button('Back to building').click();
    assert.equal(await page.evaluate(() => typeof window.settlementDebug), 'undefined');

    const chooser = page.waitForEvent('filechooser');
    await menu('Import landscape…');
    await (await chooser).setFiles(path.resolve(__dirname, '../test/fixtures/goal09-town.json'));
    await button('Replace settlement').click();
    await pause();
    saved = await state();
    assert.equal(saved.discoveries.mode, 'legacy');
    assert.equal(saved.discoveries.pending, null);
    assert(town(saved).colony.residents.length > 0);
    await button('Discoveries').click();
    assert.equal(await button('Enable Seasonal Discoveries').count(), 0);
    await button('Back to building').click();
    await page.reload();
    await ready();
    assert.deepEqual(await state(), saved);
    assert.deepEqual(errors, []);
    console.log('PASS a legacy town imports and reloads exactly; mode toggles and Sudo are absent in the normal build');
  } finally {
    await browser.close();
  }
}

main().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
