// SETTLEMENT_URL points at a local release. Each size gets an empty world.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');

async function play(browser, viewport) {
  const page = await browser.newPage({viewport, reducedMotion: 'reduce'});
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => {
    if (message.type() === 'error') errors.push(message.text().slice(0, 160));
  });
  page.setDefaultTimeout(9000);
  const wait = ms => page.waitForTimeout(ms);
  const button = name => page.getByRole('button', {name, exact: typeof name === 'string'});
  const screen = async name => {
    if (!process.env.SHELF_OUT) return;
    const file = path.join(process.env.SHELF_OUT, viewport.width + '-' + name);
    await page.screenshot({path: file + '.png'});
    fs.writeFileSync(file + '.txt', await page.locator('body').ariaSnapshot());
  };
  async function ready() {
    await page.locator('#loading').waitFor({state: 'detached', timeout: 60000});
    await page.locator('flt-semantics-placeholder').evaluate(el => el.click());
  }
  async function click(name) {
    const target = button(name);
    await target.waitFor();
    const box = await target.boundingBox();
    await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    await wait(300);
  }
  async function key(name) {
    await page.keyboard.press(name);
    await wait(290);
  }
  // The new town starts with an empty row directly above its lane.
  const x = column => column * 48 + 24;
  const y = viewport.height / 2 - 48;
  async function mark(column) {
    await page.mouse.click(x(column), y);
    await wait(160);
  }
  async function drag(start, end, preview, {hold = false, cancel = false, lane = false} = {}) {
    const line = lane ? y + 48 : y;
    await page.mouse.move(x(start), line);
    await page.mouse.down();
    if (hold) await wait(350);
    await page.mouse.move(x(end), line, {steps: 7});
    await wait(150);
    await screen(preview);
    if (cancel) await key('Escape');
    await page.mouse.up();
    await wait(230);
  }
  async function verify(cost, columns, tool = 'cottage', homes = 0, row = 14) {
    const state = await page.evaluate(() => {
      const c = JSON.parse(settlementPlatform.load()).towns[0].colony.colony;
      return {
        balance: c.money - c.grantEarned - c.workEarned - c.tradeEarned - (c.visitorEarned || 0),
        orders: (c.construction?.orders || []).map(order => order.slice(0, 4)),
        homes: c.residents.filter(r => r.active).length,
      };
    });
    assert.equal(state.balance, 200000 - cost * 1000);
    assert.equal(state.homes, homes);
    assert.deepEqual(state.orders, columns.map(c => [tool, c, row, tool === 'remove' ? 0 : 5000]));
  }
  async function waitForHomes(homes) {
    await page.waitForFunction(homes => {
      const c = JSON.parse(settlementPlatform.load()).towns[0].colony.colony;
      return c.residents.filter(r => r.active).length === homes && !c.construction?.orders?.length;
    }, homes, {timeout: 60000, polling: 250});
  }
  try {
    await page.goto(process.env.SETTLEMENT_URL);
    await ready();
    await click('Accept the land');
    await click('Pause time');
    await wait(900);
    assert(await button('Resume time').isVisible());
    await screen('shelf');
    await click('Cottage');
    await page.mouse.move(x(2), y);
    await wait(170);
    await screen('hover');
    await click('Select');
    await mark(2);
    await mark(5);
    await button('Plan 2').waitFor();
    await screen('selection');
    await verify(0, []);
    await mark(2);
    await button('Plan 1').waitFor();
    await drag(2, 3, 'add-row');
    await button('Plan 3').waitFor();
    await click('Cancel');
    await verify(0, []);
    await click('Select');
    await mark(2);
    await mark(5);
    await click('Plan 2');
    await verify(10, [2, 5]);
    await click('Undo');
    await verify(0, []);
    assert(!(await button('Undo').isVisible()));
    await drag(2, 5, 'interrupted', {cancel: true});
    await verify(0, []);
    await drag(2, 5, 'row');
    await verify(20, [2, 3, 4, 5]);
    await mark(5);
    await screen('refund');
    await click('Refund 5');
    await verify(15, [2, 3, 4]);
    await key('Control+z');
    await key('Control+z');
    await verify(0, []);
    await drag(2, 5, 'construction');
    await click('Done');
    await click('2×');
    await button('4×').waitFor();
    await click('Resume time');
    await waitForHomes(4);
    await click('Pause time');
    await verify(20, [], 'cottage', 4);
    await drag(5, 7, 'copy', {hold: true});
    await verify(30, [6, 7], 'cottage', 4);
    await click('Undo');
    await verify(20, [], 'cottage', 4);
    await click('Remove');
    await click('Select');
    await mark(2);
    await mark(5);
    await button('Remove 2').waitFor();
    await screen('remove-selected');
    await key('Enter');
    await verify(20, [2, 5], 'remove', 4);
    await click('Undo');
    await verify(20, [], 'remove', 4);
    await click('Select');
    await drag(4, 7, 'lane', {lane: true});
    await button('Remove 4').waitFor();
    assert.match(await page.locator('body').ariaSnapshot(), /2 homes lose road access/);
    await click('Remove 4');
    await verify(20, [7, 6, 5, 4], 'remove', 4, 15);
    await click('Undo');
    await verify(20, [], 'remove', 4);
    await click('Done');
    await click('Build catalogue');
    await page.keyboard.type('bridge');
    await button('Bridge').waitFor();
    await screen('catalogue');
    await page.getByRole('textbox', {name: 'Search available plans'}).fill('clear');
    await click('Clear');
    assert.match(await page.locator('body').ariaSnapshot(), /Clear woodland or marsh beside a connected road/);
    await click('Done');
    await click('Town menu');
    await click('Controls');
    await page.getByRole('heading', {name: 'Controls'}).waitFor();
    await screen('controls');
    await click('Back to the landscape');
    await click('Town chronicle');
    await page.getByRole('textbox', {name: 'Search chronicle'}).fill('Cottage');
    await key('Escape');
    await click('Close records');
    await click('Town menu');
    await screen('menu');
    await click('Region');
    await button('World files').waitFor();
    await click('Back to settlement');
    await page.keyboard.down('Alt');
    await mark(2);
    await page.keyboard.up('Alt');
    await screen('inspect');
    await click('Open interior');
    await page.getByRole('group', {name: 'House interior'}).waitFor();
    await screen('room');
    assert(!(await button('Town menu').isVisible()));
    await key('Escape');
    await key('Escape');
    await click('Remove');
    await drag(3, 5, 'remove-row');
    await verify(20, [3, 4, 5], 'remove', 4);
    await page.reload();
    await ready();
    await waitForHomes(1);
    await verify(20, [], 'remove', 1);
    await screen('reloaded');
    assert.deepEqual(errors, []);
    console.log(viewport.width, 'shelf, selection, rows, refunds, copy, records, room and reload passed');
  } catch (error) {
    await screen('error');
    console.error(viewport.width, errors, (await page.locator('body').ariaSnapshot()).slice(0, 1000));
    throw error;
  } finally {
    await page.close();
  }
}

(async () => {
  if (!process.env.SETTLEMENT_URL) throw Error('Set SETTLEMENT_URL to the local release URL.');
  if (process.env.SHELF_OUT) fs.mkdirSync(process.env.SHELF_OUT, {recursive: true});
  assert(['127.0.0.1', 'localhost', '[::1]'].includes(new URL(process.env.SETTLEMENT_URL).hostname));
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM || '/usr/bin/chromium'});
  try {
    await play(browser, {width: 1280, height: 868});
    await play(browser, {width: 768, height: 480});
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
