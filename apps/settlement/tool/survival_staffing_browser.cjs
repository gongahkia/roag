// run against make settlement-serve with SETTLEMENT_URL set to its local URL.
// each viewport starts with an empty Chromium context.
const assert = require('node:assert/strict');
const {chromium} = require('playwright');

async function play(browser, viewport, reloadPlan) {
  const page = await browser.newPage({viewport});
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const button = name => page.getByRole('button', {name, exact: typeof name === 'string'});
  async function ready() {
    await page.locator('#loading').waitFor({state: 'detached', timeout: 60000});
    await page.locator('flt-semantics-placeholder').evaluate(el => el.click());
  }
  async function click(name) {
    const target = typeof name === 'string' ? button(name) : name;
    await target.waitFor();
    const box = await target.boundingBox();
    await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    await page.waitForTimeout(350);
  }
  async function speed(rate) {
    for (let i = 0; i < 2 && !(await button(rate + '×').isVisible()); i++) {
      await click(button(/^[124]×$/));
    }
    await button(rate + '×').waitFor();
  }
  const queued = tool => page.waitForFunction(tool =>
    JSON.parse(settlementPlatform.load()).towns[0].colony.colony.construction?.orders
      .some(order => order[0] === tool), tool, {timeout: 5000});
  // at founding zoom the road starts at the left edge, halfway down the map.
  async function stroke(x, row, end = x) {
    const y = viewport.height / 2 + row * 48;
    await page.mouse.move(x, y);
    await page.mouse.down();
    if (x !== end) await page.mouse.move(end, y, {steps: 6});
    await page.mouse.up();
    await page.waitForTimeout(200);
  }
  const jobs = () => page.evaluate(() =>
    JSON.parse(settlementPlatform.load()).towns[0].colony.colony.residents.map(r => r.workId));
  try {
    await page.goto(process.env.SETTLEMENT_URL);
    await ready();
    await click('Accept the land');
    await click('View settlement checklist');
    await click('Choose Cottage');
    await stroke(120, -1, 264);
    await queued('cottage');
    await page.keyboard.press('4');
    await stroke(120, 1, 168);
    await speed(4);
    await page.waitForFunction(() => {
      const residents = JSON.parse(settlementPlatform.load()).towns[0].colony.colony.residents;
      return residents.length === 4 && residents.every(r => r.workId?.startsWith('garden-'));
    }, null, {timeout: 60000, polling: 500});
    await click('Town chronicle');
    const hud = await page.locator('body').ariaSnapshot();
    assert.match(hud, /Home residents · 4/);
    assert.match(hud, /Visiting merchants ·/);
    await click('Close records');
    if (reloadPlan) await speed(1);
    await page.keyboard.press('7');
    await stroke(264, 1);
    if (reloadPlan) {
      await queued('market');
      await page.reload();
      await ready();
      await speed(4);
    }
    // Placing the Market is the last order. The next interaction is the
    // Village discovery, even if the player reloads while building.
    const discovery = page.getByRole('heading', {name: 'Seasonal Discoveries'});
    await discovery.waitFor({timeout: 60000});
    const assigned = await jobs();
    assert.equal(assigned.filter(id => id.startsWith('market-')).length, 1);
    const farms = assigned.filter(id => id.startsWith('garden-'));
    assert.equal(farms.length, 3);
    assert.equal(new Set(farms).size, 2);
    await page.reload();
    await ready();
    await discovery.waitFor({timeout: 60000});
    assert.deepEqual(await jobs(), assigned);
    assert.equal(await page.evaluate(() => JSON.parse(settlementPlatform.load()).towns[0].stage), 'village');
    if (reloadPlan) {
      await click(button(/^Choose /).first());
      await discovery.waitFor({state: 'hidden'});
      if (await button('Back to settlement').isVisible()) await click('Back to settlement');
      await click('Town inbox');
      const board = page.getByRole('heading', {name: 'Town noticeboard'});
      await board.waitFor();
      await page.keyboard.press('w');
      await page.keyboard.press('4');

      // Allow one last in-flight checkpoint, then hold past the next save.
      const clock = () => page.evaluate(() => JSON.parse(settlementPlatform.load()).clock);
      await page.waitForTimeout(3500);
      const held = await clock();
      await page.waitForTimeout(3500);
      assert(await board.isVisible());
      assert(!(await button('World files').isVisible()));
      assert.equal(await clock(), held);
      await click('Close noticeboard');
      assert.doesNotMatch(await page.locator('body').ariaSnapshot(), /Farm · 8/);
      await page.waitForFunction(old => JSON.parse(settlementPlatform.load()).clock > old,
        held, {timeout: 15000});
      await page.keyboard.press('w');
      await button('World files').waitFor();
      await click('Back to settlement');
    }
    assert.deepEqual(errors, []);
    console.log(viewport.width, reloadPlan ? 'Reloaded plan' : 'Live plan', 'reached Village with both Farms staffed');
  } catch (error) {
    console.error(viewport.width, errors, (await page.locator('body').ariaSnapshot()).slice(0, 1000));
    throw error;
  } finally {
    await page.close();
  }
}

(async () => {
  if (!process.env.SETTLEMENT_URL) throw Error('Set SETTLEMENT_URL to the local release URL.');
  assert(['127.0.0.1', 'localhost', '[::1]'].includes(new URL(process.env.SETTLEMENT_URL).hostname));
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM || '/usr/bin/chromium'});
  try {
    await play(browser, {width: 1280, height: 868}, false);
    await play(browser, {width: 820, height: 540}, true);
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
