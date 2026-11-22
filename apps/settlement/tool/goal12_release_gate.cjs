// Fresh-context production smoke; no injected state or developer commands.
const {chromium}=require('playwright');
const fs=require('node:fs'),crypto=require('node:crypto'),assert=require('node:assert/strict');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37541/roag/settlement/';
const output=process.argv[2]||'/tmp/roag-goal12/release-gate.json';
let browser;
(async()=>{
  browser=await chromium.launch({headless:true,executablePath:process.env.CHROMIUM_BIN||'/usr/bin/chromium',args:['--no-sandbox']});
  const context=await browser.newContext({viewport:{width:1024,height:640}}),page=await context.newPage();
  page.setDefaultTimeout(45000);const errors=[],failedAssets=[];let main;
  page.on('pageerror',error=>errors.push(error.message));
  page.on('response',response=>{if(response.status()>=400)failedAssets.push(response.url());if(new URL(response.url()).pathname.endsWith('/main.dart.js'))main=response});
  await page.goto(url);await page.locator('#loading').waitFor({state:'detached'});
  const accessibility=page.locator('flt-semantics-placeholder');if(await accessibility.count())await accessibility.press('Enter');
  const button=name=>page.getByRole('button',{name,exact:true});
  if(await button('Start building').count())await button('Start building').click();
  await button('Ⅱ').click();
  const mode=await page.evaluate(()=>JSON.parse(window.settlementPlatform.load()).discoveries.mode);
  assert.equal(mode,'discovery');await button('Landscape menu').click();
  assert.equal(await page.getByRole('menuitem',{name:'Sudo / Debug view',exact:true}).count(),0);
  assert.equal(await page.evaluate(()=>typeof window.settlementDebug),'undefined');
  assert(main);const bundleSha256=crypto.createHash('sha256').update(await main.body()).digest('hex');
  assert.deepEqual(errors,[]);assert.deepEqual(failedAssets,[]);
  const result={url,bundleSha256,browser:browser.version(),mode,sudoMenuAbsent:true,debugApiAbsent:true,input:'Fresh disposable context; actual introduction, pause and menu clicks; read-only observation.',errors,failedAssets};
  await context.close();await browser.close();fs.writeFileSync(output,JSON.stringify(result,null,2));console.log('PASS production discovery mode and local-only debug boundary',bundleSha256);
})().catch(async error=>{console.error(error);if(browser)await browser.close();process.exitCode=1});
