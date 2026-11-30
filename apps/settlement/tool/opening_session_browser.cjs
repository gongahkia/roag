// Real input in disposable contexts; no Sudo and no player's browser storage.
const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37621/roag/settlement/?profile=1',out=process.argv[2];
fs.mkdirSync(out,{recursive:true});
const key='roag.settlement.landscape.v1';
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
 try{for(const width of (process.env.OPENING_WIDTHS||'1280,800').split(',').map(Number)){
  const context=await browser.newContext({viewport:{width,height:width===800?640:800},reducedMotion:'reduce'}),page=await context.newPage(),errors=[];
  page.on('pageerror',e=>{errors.push(e.message);console.error('PAGE_ERROR',e.message)});
  const btn=n=>page.getByRole('button',{name:n,exact:typeof n==='string'}),state=()=>page.evaluate(()=>JSON.parse(settlementPlatform.load()));
  const ready=async()=>{await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await btn('Landscape menu').waitFor();};
  async function menu(name){await btn('Landscape menu').click();await page.getByRole('menuitem',{name,exact:true}).click();}
  async function shot(name){await page.screenshot({path:`${out}/${width}-${name}.png`});}
  async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return [w.x+w.width/2+(x+.5-Math.max(5,(w.width/2-24)/48))*48,w.y+w.height/2+(y+.5-15.5)*48];}
  async function stroke(tool,a,b=a){await page.keyboard.press(String(tool));await page.mouse.move(...await point(...a));await page.mouse.down();await page.mouse.move(...await point(...b),{steps:Math.max(2,Math.abs(a[0]-b[0])*4)});await page.mouse.up();await page.waitForTimeout(100);}
  await page.goto(url);await ready();
  const before=await page.evaluate(()=>({clock:settlementMetrics.clock,models:settlementMetrics.modelCalls,intro:settlementMetrics.introductionVisible}));
  await page.waitForTimeout(1800);
  const after=await page.evaluate(()=>({clock:settlementMetrics.clock,models:settlementMetrics.modelCalls,intro:settlementMetrics.introductionVisible}));
  assert(before.intro&&after.intro);assert.equal(after.clock,before.clock);assert.equal(after.models,before.models);
  await shot('welcome-paused');await btn('Start building').click();await btn('Ⅱ').click();
  assert.equal((await state()).constructionVersion,1);
  await menu('Settlement guide');await page.getByText('Welcome four households',{exact:true}).waitFor();await shot('guide-start');await btn('Choose Cottage').click();
  const start=(await state()).towns[0].colony.colony.money;
  await stroke(1,[2,14],[5,14]);
  assert.equal((await state()).towns[0].colony.colony.money,start-20000);
  await menu('Settlement guide');await page.getByText('Give residents paid work',{exact:true}).waitFor();await btn('Choose Farm').click();await page.mouse.click(...await point(6,14));
  await menu('Settlement guide');await page.getByText('Open a working Market',{exact:true}).waitFor();await btn('Choose Market').click();await page.mouse.click(...await point(4,16));
  await stroke(2,[7,15],[10,15]);await stroke(6,[8,14]);await stroke(5,[6,16]);
  const built=await state(),money=built.towns[0].colony.colony.money;
  await btn('Undo').click();assert.equal((await state()).towns[0].colony.colony.money,money+6000);
  await btn('Redo').click();assert.equal((await state()).towns[0].colony.colony.money,money);
  await menu('Settlement guide');await shot('guide-before-work');await btn('Back to settlement').click();
  await btn('1×').click();
  await page.locator('[flt-semantics-identifier^="discovery-card-"]').first().waitFor({timeout:60000});
  assert.equal(await btn('Choose later').count(),0);
  const cards=page.locator('[flt-semantics-identifier^="discovery-card-"]');assert.equal(await cards.count(),3);
  const view=page.getByRole('button',{name:/^View \d+ construction unlocks/});
  if(await view.count()){await view.first().click();await shot('unlock-details');await btn('Back to choices').click();}
  await shot('discovery-choice');const pending=(await state()).discoveries.pending;
  const picked=width===800?pending.choices.find(id=>id.includes('hospitality')):pending.choices[0];assert(picked);
  if(width===800)await btn('Choose Open Doors').click();else await page.getByRole('button',{name:/^Choose /}).first().click();await btn('Ⅱ').click();
  let r=await state();assert.equal(r.discoveries.pending,null);assert.deepEqual(r.discoveries.selected,[picked]);
  if(width===800){await btn('Food and hospitality · 3 ▸').click();await page.getByText(/Bakehouse · 16.0 coins/).waitFor();await page.mouse.move(width-80,560);await page.mouse.wheel(0,1800);await page.waitForTimeout(500);await shot('family-unlocked');}
  assert.notEqual(r.towns[0].stage,'hamlet');assert(r.towns[0].colony.colony.workEarned>=3000);
  await btn('Expand land').click();await page.getByText('Requirements',{exact:true}).waitFor();await shot('land-ready');
  const preLand=await state();await btn(/^Unlock land/).click();
  await page.waitForFunction(()=>JSON.parse(settlementPlatform.load()).towns[0].colony.width>40);
  r=await state();assert.equal(r.towns[0].colony.colony.money,preLand.towns[0].colony.colony.money-40000);
  const saved=await page.evaluate(()=>settlementPlatform.load());await page.reload();await ready();assert.equal(await page.evaluate(()=>settlementPlatform.load()),saved);
  await shot('first-parcel-reloaded');
  results.push({width,passed:true,mode:'survival',buildCost:start-money,villageClock:preLand.clock,discovery:picked,firstParcelWidth:r.towns[0].colony.width,errors});
  // New World must opt into the policy, while Creative exposes every tool.
  await menu('New landscape…');await page.getByRole('button',{name:/^Mode/}).click();await page.getByRole('menuitem',{name:'Creative',exact:true}).click();await page.getByRole('textbox',{name:'World seed',exact:true}).fill('5');await btn('Create world').click();await btn('Start building').waitFor();await btn('Start building').click();await btn('Ⅱ').click();
  r=await state();assert.equal(r.constructionVersion,1);assert(r.towns[0].colony.colony.unlimited);
  const creativeMoney=r.towns[0].colony.colony.money;
  await stroke(1,[2,14],[5,14]);assert.equal((await state()).towns[0].colony.colony.money,creativeMoney);
  await shot('creative-catalogue');assert.deepEqual(errors,[]);await context.close();
 }
 }finally{await browser.close();}
 fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));console.log(JSON.stringify(results));
})().catch(e=>{console.error(e);process.exitCode=1;});
