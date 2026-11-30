// Disposable synthetic inputs only; never attaches to a player's browser profile.
const {chromium}=require('playwright'),fs=require('node:fs'),assert=require('node:assert/strict');
const fixture=fs.readFileSync(process.argv[2],'utf8'),out=process.argv[3];
fs.mkdirSync(out,{recursive:true});
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const results=[];
 try {for(const port of [37612,37613])for(const creative of [false,true]) {
  const context=await browser.newContext({viewport:{width:1280,height:800},reducedMotion:'reduce'});
  const r=JSON.parse(fixture);r.towns.forEach(t=>{t.colony.colony.unlimited=creative;});
  const input=JSON.stringify(r);
  const page=await context.newPage(),errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(text=>localStorage.setItem('roag.settlement.landscape.v1',text),input);
  await page.goto(`http://127.0.0.1:${port}/roag/settlement/?profile=1`);
  await page.bringToFront();
  await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());
  await page.getByRole('button',{name:'Landscape menu',exact:true}).waitFor();
  await page.evaluate(()=>document.fonts.ready);
  await page.waitForTimeout(500);
  const before=await page.evaluate(()=>settlementPlatform.load());
  const name=`${port}-${creative?'Creative':'Survival'}`;
  await page.screenshot({path:`${out}/${name}-close.png`});
  await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  await page.waitForTimeout(200);await page.screenshot({path:`${out}/${name}-wide.png`});
  assert.equal(await page.evaluate(()=>settlementPlatform.load()),before,'Zoom modified the stored world');
  await page.getByRole('button',{name:'Landscape menu',exact:true}).click();
  await page.getByRole('menuitem',{name:'Simulation detail · Adaptive',exact:true}).click();
  assert(JSON.parse(await page.evaluate(()=>settlementPlatform.load())).towns.every(t=>t.colony.colony.adaptivePlanning===false));
  assert.deepEqual(errors,[]);
  results.push({port,creative,passed:true,population:await page.evaluate(()=>settlementMetrics.population),errors});
  await context.close();
 }}finally{await browser.close();}
 fs.writeFileSync(`${out}/result.json`,JSON.stringify(results,null,2));
 console.log(JSON.stringify(results));
})().catch(e=>{console.error(e);process.exitCode=1;});
