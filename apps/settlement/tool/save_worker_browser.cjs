// Exercise the shipped worker and fallback without opening a game or a saved profile.
const fs = require('node:fs');
const assert = require('node:assert/strict');
const {chromium} = require('playwright');

const [input, out] = process.argv.slice(2);
const url = new URL(process.env.SETTLEMENT_URL || 'http://127.0.0.1:37617/roag/settlement/');
assert(['127.0.0.1', 'localhost'].includes(url.hostname));
fs.mkdirSync(out, {recursive: true});

(async () => {
  const browser = await chromium.launch({executablePath: '/usr/bin/chromium', headless: true,
    args: ['--no-sandbox']});
  const results = [];
  try {
    for (const name of ['dense-max', 'towns-6']) {
      const text = JSON.stringify(JSON.parse(fs.readFileSync(`${input}/${name}.json`, 'utf8')));
      const context = await browser.newContext();
      const page = await context.newPage();
      const errors = [];
      page.on('pageerror', error => errors.push(error.message));
      async function loadStorage() {
        await page.goto(new URL('loading.css', url).href);
        for (const file of ['save_codec.js', 'platform.js']) {
          await page.addScriptTag({url: new URL(file, url).href});
        }
      }
      await loadStorage();
      const workerResponse = page.waitForResponse(r =>
        r.url() === new URL('save_worker.js', url).href && r.ok());
      const loaded = await page.evaluate(async text => {
        if (typeof Worker !== 'function') throw Error('Web Worker unavailable');
        const written = await settlementPlatform.saveAsync(text);
        return written && settlementPlatform.load() === text;
      }, text);
      await workerResponse;
      assert(loaded);
      const race = await page.evaluate(async text => {
        const region = JSON.parse(text);
        region.towns[0].name = 'Older worker';
        const pending = settlementPlatform.saveAsync(JSON.stringify(region));
        region.towns[0].name = 'Latest explicit';
        const latest = JSON.stringify(region);
        settlementPlatform.save(latest);
        return await pending === false && settlementPlatform.load() === latest;
      }, text);
      assert(race);
      await context.route('**/save_worker.js', route => route.abort());
      await loadStorage();
      const fallback = await page.evaluate(async text =>
        await settlementPlatform.saveAsync(text) && settlementPlatform.load() === text, text);
      assert(fallback);
      assert.deepEqual(errors, []);
      results.push({name, workerReload: loaded, staleSaveDiscarded: race, networkFailureFallback: fallback});
      await context.close();
    }
  } finally {
    await browser.close();
  }
  fs.writeFileSync(`${out}/results.json`, JSON.stringify(results, null, 2));
  console.log(JSON.stringify(results));
})().catch(error => { console.error(error); process.exitCode = 1; });
