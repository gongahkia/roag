// Start on a phone-sized window and reuse one disposable browser context.
const assert = require('node:assert/strict');
const {chromium} = require('playwright');

(async () => {
  const url = process.env.SETTLEMENT_URL;
  assert(['127.0.0.1', 'localhost', '[::1]'].includes(new URL(url).hostname));
  const browser = await chromium.launch({executablePath: process.env.CHROMIUM_BIN || '/usr/bin/chromium'});
  try {
    const page = await browser.newPage({viewport: {width: 390, height: 844}});
    const errors = [], boots = [];
    page.on('pageerror', e => errors.push(e.message));
    page.on('console', m => {if (m.type() === 'error') errors.push(m.text().slice(0, 150));});
    page.on('request', r => {if (r.url().endsWith('/flutter_bootstrap.js')) boots.push(r.url());});
    await page.goto(url);
    const notice = page.getByRole('dialog', {name: 'Play on a desktop'});
    await notice.waitFor();
    await page.keyboard.press('Escape');
    for (const [width, height] of [[844, 390], [767, 600], [1100, 479]]) {
      await page.setViewportSize({width, height});
      assert(await notice.isVisible());
    }
    assert.equal(boots.length, 0);
    assert.equal(await page.evaluate(() => localStorage.length), 0);
    await page.setViewportSize({width: 768, height: 480});
    await page.locator('#loading').waitFor({state: 'detached', timeout: 90000});
    await page.locator('flt-semantics-placeholder').evaluate(e => e.click());
    const accept = page.getByRole('button', {name: 'Accept the land'});
    await accept.waitFor();
    const box = await accept.boundingBox();
    await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
    await page.waitForFunction(() => !!settlementPlatform.load() && JSON.parse(settlementPlatform.load()).clock > 0);
    const stored = () => page.evaluate(() => JSON.parse(settlementPlatform.load()));
    await page.setViewportSize({width: 390, height: 844});
    await notice.waitFor();
    await page.waitForTimeout(500);
    const prior = await stored();
    for (const key of ['w', 't', 'Escape']) await page.keyboard.press(key);
    await page.waitForTimeout(3600);
    assert.deepEqual(await stored(), prior);
    assert(await notice.isVisible());
    await page.setViewportSize({width: 1280, height: 868});
    await notice.waitFor({state: 'hidden'});
    await page.waitForFunction(clock => JSON.parse(settlementPlatform.load()).clock > clock, prior.clock);
    assert.equal(boots.length, 1);
    assert.equal((await stored()).active, prior.active);
    assert.deepEqual(errors, []);
    console.log('Small window starts without a game, an open town pauses and resumes without a second load.');
  } finally {
    await browser.close();
  }
})().catch(error => {console.error(error); process.exitCode = 1;});
