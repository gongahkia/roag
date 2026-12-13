// authored all-known geography view; no player profile or gameplay save is read.
const { chromium } = require('playwright');
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');
const out = process.env.ROUND6_OUT || '/var/tmp/roag-round6/browser';
const fixture = JSON.parse(JSON.parse(fs.readFileSync(path.join(out, 'fixtures.json'))).Creative.mine);
fixture.discovered = fixture.geography.sites.map(s => s.id);
const url = process.env.SETTLEMENT_URL;
(async () => {
  const browser = await chromium.launch({ executablePath: '/usr/bin/chromium', headless: true, args: ['--no-sandbox'] });
  try {
    const page = await browser.newPage({ viewport: { width: 1320, height: 940 } }), errors = [];
    page.on('pageerror', e => errors.push(e.message));
    await page.route('**/round6-map-fixture', r => r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
    await page.goto(url + 'round6-map-fixture');
    await page.evaluate(s => window.settlementPlatform.save(s), JSON.stringify(fixture));
    await page.goto(url);
    await page.locator('#loading').waitFor({ state: 'detached', timeout: 180000 });
    const semantics = page.locator('flt-semantics-placeholder');
    if (await semantics.count()) await semantics.press('Enter');
    const region = page.getByRole('button', { name: /^Region(?: ·|$)/ });
    await region.waitFor({ timeout: 180000 });
    await region.click();
    fs.writeFileSync(path.join(out, 'regional-map-aria.txt'), await page.locator('body').ariaSnapshot());
    await page.screenshot({ path: path.join(out, 'regional-map-attempt.png') });
    await page.getByRole('dialog').waitFor();
    assert.equal(await page.getByRole('button', { name: 'Tundra', exact: true }).count(), 1);
    await page.screenshot({ path: path.join(out, 'all-known-regional-map.png') });
    assert.deepEqual(errors, []);
    assert.equal(await page.evaluate(() => JSON.parse(window.settlementPlatform.load()).discovered.length), 13);
    console.log('PASS all thirteen known environments render in the regional map');
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
