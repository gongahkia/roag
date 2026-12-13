// Run against a normal loopback release. Each case gets disposable browser storage.
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright');

const fixtures = process.env.SETTLEMENT_FIXTURE_DIR;
const out = process.env.SETTLEMENT_BROWSER_OUT || process.env.SETTLEMENT_PERF_OUT;
const url = new URL(process.env.SETTLEMENT_URL);
assert(['127.0.0.1', 'localhost'].includes(url.hostname));
const cases = JSON.parse(fs.readFileSync(path.join(fixtures, 'cases.json')));
const names = process.argv.length > 2 ? process.argv.slice(2) : Object.keys(cases);
const viewport = { width: 1320, height: 940 };
const sha = value => createHash('sha256').update(value).digest('hex');
const key = 'roag.settlement.landscape.v1';
async function run(browser, name) {
  const fixture = fs.readFileSync(path.join(fixtures, `${name}-initial.json`), 'utf8');
  const metadata = cases[name];
  const context = await browser.newContext({ viewport, deviceScaleFactor: 1 });
  await context.addInitScript(({ key, fixture }) => {
    if (!localStorage.getItem(key)) localStorage.setItem(key, fixture);
  }, { key, fixture });
  if(process.env.SETTLEMENT_CPU_CANVAS==='1') await context.route('**/flutter_bootstrap.js',async route=>{const response=await route.fetch(),body=await response.text();assert(body.includes('_flutter.loader.load({'));await route.fulfill({response,body:body.replace('_flutter.loader.load({','_flutter.loader.load({ config: {canvasKitForceCpuOnly: true},')});});
  const page = await context.newPage();
  page.setDefaultTimeout(20000);
  const errors = [];
  let main;
  page.on('pageerror', e => errors.push(e.message));
  page.on('response', r => {
    if (r.status() >= 400) errors.push(`${r.status()} ${r.url()}`);
    if (new URL(r.url()).pathname.endsWith('/main.dart.js')) main ??= r.body().then(sha);
  });
  const button = name => page.getByRole('button', { name, exact: typeof name === 'string' });
  const world = page.getByRole('group', { name: 'Settlement world', exact: true });
  const pause = () => process.env.SETTLEMENT_PAUSE_KEY
    ? button('Ⅱ').press('Enter') : button('Ⅱ').click();
  const state = () => page.evaluate(() => JSON.parse(window.settlementPlatform.load()));
  const twoFrames = () => page.evaluate(() => new Promise(resolve => {
    requestAnimationFrame(() => requestAnimationFrame(() => resolve(performance.now())));
  }));
  const ready = async () => {
    await page.locator('#loading').waitFor({ state: 'detached', timeout: 180000 });
    const semantics = page.locator('flt-semantics-placeholder');
    if (await semantics.count()) await semantics.press('Enter');
    await button(/^Region(?: ·|$)/).waitFor({timeout:180000});
    await world.waitFor();
    await twoFrames();
    await page.getByText('Preparing world', { exact: true })
      .waitFor({ state: 'hidden' });
  };

  async function acceptance() {
    for (const mode of ['Creative', 'Survival']) {
      await button(/^Landscape menu/).click();
      await page.getByRole('menu').waitFor();
      assert.equal(await page.getByRole('menuitem', { name: 'Sudo / Debug view', exact: true }).count(), 0);
      await page.getByRole('menuitem', { name: 'New landscape…', exact: true }).click();
      const dialog = page.getByRole('alertdialog');
      await dialog.getByRole('button', { name: /^Mode/ }).click();
      const modes = page.getByRole('menu').getByRole('menuitem');
      await modes.first().waitFor();
      assert.equal(await modes.count(), 2);
      await page.getByRole('menuitem', { name: mode, exact: true }).click();
      await dialog.getByRole('textbox', { name: 'World seed', exact: true }).fill('5');
      await button('Create world').click();
      await button('Start building').click();
      await button('Ⅱ').click();
      const initial = await state();
      assert.equal(initial.discoveries.mode, mode === 'Creative' ? 'freeBuild' : 'discovery');
      assert.equal(await button(/^Commons ·/).count(), mode === 'Creative' ? 1 : 0);
      await button(mode === 'Creative'
        ? '1 Cottage · Free A cottage beside a connected path.'
        : '1 Cottage · 5.0 coins A cottage beside a connected path.').waitFor();
      await page.keyboard.press('1');
      const canvas = await world.boundingBox();
      const cell = x => [canvas.x + canvas.width / 2 +
        (x + .5 - Math.max(9, (canvas.width / 2 - 24) / 48)) * 48,
        canvas.y + canvas.height / 2 - 48];
      await page.mouse.move(...cell(2));
      await page.mouse.down();
      await page.mouse.move(...cell(5), { steps: 12 });
      await page.mouse.up();
      const built = await state();
      assert.equal(built.towns[0].colony.lots.filter(l => l[4] !== null).length, 4);
      assert.equal(built.towns[0].colony.colony.money,
        initial.towns[0].colony.colony.money - (mode === 'Survival' ? 20000 : 0));
      await page.screenshot({ path: path.join(out, `${mode}-construction.png`) });
      await page.setViewportSize({ width: 800, height: 640 });
      await twoFrames();
      await page.screenshot({ path: path.join(out, `${mode}-narrow.png`) });
      await page.setViewportSize(viewport);
      await twoFrames();
      assert.deepEqual(await state(), built);
      await page.reload();
      await ready();
      assert.deepEqual(await state(), built);
    }
    assert.equal(await button(/^Commons ·/).count(), 0);
    const beforeImport = await state();
    const previousRevision = beforeImport.towns.find(t => t.site === beforeImport.active)
      .colony.colony.navigationRevision;
    await button('Landscape menu').click();
    const chooser = page.waitForEvent('filechooser');
    await page.getByRole('menuitem', { name: 'Import landscape…', exact: true }).click();
    const imported = path.join(fixtures, 'local-Survival-initial.json');
    await (await chooser).setFiles(imported);
    await button('Replace settlement').click();
    await button(/^Commons ·/).waitFor();
    const expected = JSON.parse(fs.readFileSync(imported, 'utf8'));
    for (const town of expected.towns) {
      const colony = town.colony.colony, old = colony.navigationRevision;
      colony.navigationRevision = Math.max(old + 1, previousRevision + 1);
      for (const request of colony.planning) {
        if (request.revision === old) request.revision = colony.navigationRevision;
      }
    }
    assert.deepEqual(await state(), expected);
  }

  try {
    await page.goto(url.href);
    await ready();
    const original = await state();
    assert.equal(original.towns.length, metadata.towns.length);
    const activeMetadata = metadata.towns.find(t => t.site === original.active);
    await page.getByText(`${activeMetadata.residents} people`, { exact: true }).waitFor();
    assert.equal(typeof await page.evaluate(() => window.settlementDebug), 'undefined');
    await pause();
    if (process.env.SETTLEMENT_ACCEPTANCE_ONLY) {
      await acceptance();
      assert.deepEqual(errors, []);
      return { name, fixtureSha256: sha(fixture), bundleSha256: await main,
        modeSwitchAndImportVerified: true, pausedReloadVerified: true };
    }
    if (metadata.villages) {
      await button(/^Frontier finds/).click();
      await button('View village').first().click();
      await button('Zoom out (−)').click();
      await button('Zoom out (−)').click();
      await twoFrames();
    }
    const w = await world.boundingBox();
    const cx = w.x + w.width / 2, cy = w.y + w.height / 2;
    await page.keyboard.down('Space');
    await page.mouse.move(cx - 180, cy);
    await page.mouse.down();
    await page.mouse.move(cx + 170, cy + 100, { steps: 12 });
    await page.mouse.move(cx - 180, cy, { steps: 12 });
    await page.mouse.up();
    await page.keyboard.up('Space');
    await page.mouse.move(cx, cy);
    await page.mouse.wheel(0, -90);
    await twoFrames();
    await page.mouse.wheel(0, 90);

    await page.keyboard.press('h');
    await page.keyboard.press('2');
    const px = (x, y) => [cx + (x + .5 - Math.max(9, (w.width / 2 - 24) / 48)) * 48,
      cy + (y - 15) * 48];
    const [first, , last] = metadata.drag.map(([x, y]) => px(x, y));
    const [middleX, middleY] = px(...metadata.drag[1]);
    const clip = { x: Math.round(middleX - 6), y: Math.round(middleY - 6), width: 12, height: 12 };
    await page.mouse.move(...first);
    const beforeRoad = sha(await page.screenshot({ clip }));
    const active = s => s.towns.find(t => t.site === s.active).colony;
    const money = active(await state()).colony.money;
    await page.mouse.down();
    await page.mouse.move(...last, { steps: 16 });
    await page.mouse.up();
    await twoFrames();
    const road = await state();
    const worldSave = active(road);
    assert(metadata.drag.every(([x, y]) => worldSave.lots[y * worldSave.width + x][3]));
    assert.equal(worldSave.colony.money, money);
    assert.notEqual(sha(await page.screenshot({ clip })), beforeRoad);
    await page.keyboard.press('Control+z');
    await page.mouse.move(...first);
    await page.mouse.down();
    await page.mouse.move(...last, { steps: 16 });
    await page.mouse.up();
    await twoFrames();
    assert.notEqual(sha(await page.screenshot({ clip })), beforeRoad);

    await page.mouse.click(...px(...(metadata.interiorCell || metadata.home)));
    await page.getByText(metadata.interiorLabel || /(?:Cottage|House) interior$/).waitFor();
    if (process.env.SETTLEMENT_ROOM_RUNNING) {
      const roomStart = await state();
      await button(/^Resume simulation/).click();
      await page.waitForFunction(clock => JSON.parse(settlementPlatform.load()).clock > clock + 1,
        roomStart.clock);
      await button(/^Pause simulation/).click();
      const roomEnd = await state();
      assert(roomEnd.clock > roomStart.clock + 1);
      assert(roomEnd.towns.every(t => t.colony.colony.clock === roomEnd.clock));
    }
    await page.screenshot({ path: path.join(out, `${name}-interior.png`) });
    await page.keyboard.press('Escape');

    if (metadata.towns.length === 2) {
      await button(/^Region(?: ·|$)/).click();
      await page.locator('[flt-semantics-identifier="regional-site-01"]').click();
      await button('Visit settlement').click();
      await page.waitForFunction(() => JSON.parse(window.settlementPlatform.load()).active === 'site-01');
      await world.waitFor();
      await twoFrames();
    }
    const beforeReload = await state();
    await page.reload();
    await ready();
    assert.deepEqual(await state(), beforeReload);
    assert(beforeReload.towns.every(t => t.colony.colony.clock === beforeReload.clock));
    assert.deepEqual(errors, []);
    if (process.env.SETTLEMENT_ACCEPTANCE) await acceptance();
    assert.deepEqual(errors, []);
    return { name, fixtureSha256: sha(fixture), bundleSha256: await main, metadata,
      pausedReloadVerified: true, modeSwitchAndImportVerified: !!process.env.SETTLEMENT_ACCEPTANCE };
  } catch (error) {
    await page.screenshot({ path: path.join(out, `${name}-failed.png`) }).catch(() => {});
    console.log((await page.locator('body').ariaSnapshot().catch(() => '')).slice(0, 10000));
    throw error;
  } finally {
    await context.close();
  }
}

async function main() {
  fs.mkdirSync(out, { recursive: true });
  const browser = await chromium.launch({ executablePath: process.env.CHROMIUM_BIN || '/usr/bin/chromium',
    headless: true, args: ['--no-sandbox', ...(process.env.SETTLEMENT_CPU_NO_GPU === '1'
      ? ['--disable-gpu'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'])] });
  try {
    const result = { browser: browser.version(), viewport, results: [] };
    for (const name of names) {
      const entry = await run(browser, name);
      result.results.push(entry);
      fs.writeFileSync(path.join(out, 'summary.json'), JSON.stringify(result, null, 2));
    }
  } finally {
    await browser.close();
  }
}

main().catch(error => { console.error(error); process.exitCode = 1; });
