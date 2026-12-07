// Real input in disposable contexts; no Sudo and no player's browser storage.
const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37621/roag/settlement/',out=process.argv[2];
fs.mkdirSync(out,{recursive:true});
const key='roag.settlement.landscape.v1';
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
 try{for(const width of (process.env.OPENING_WIDTHS||'1280,800').split(',').map(Number)){
  const context=await browser.newContext({viewport:{width,height:width===800?640:800},reducedMotion:'reduce'}),page=await context.newPage(),errors=[];
  page.on('pageerror',e=>{errors.push(e.message);console.error('PAGE_ERROR',e.message)});
  const btn=n=>page.getByRole('button',{name:n,exact:typeof n==='string'}),state=()=>page.evaluate(()=>JSON.parse(settlementPlatform.load()));
  const ready=async()=>{await page.waitForFunction(()=>!document.querySelector('#loading'),{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await btn('Landscape menu').waitFor();};
  async function menu(name){await btn('Landscape menu').click();await page.getByRole('menuitem',{name,exact:true}).click();}
  async function shot(name){await page.screenshot({path:`${out}/${width}-${name}.png`});}
  async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return [w.x+w.width/2+(x+.5-Math.max(5,w.width/96))*48,w.y+w.height/2+(y+.5-15.5)*48];}
  const radial=name=>page.locator(`[flt-semantics-identifier="radial-${name}"]`);
  async function radialDrag(cell) {
    const [x,y]=await point(...cell);
    await page.mouse.move(x,y);
    await page.mouse.down();
    await page.mouse.move(x+15,y,{steps:3});
    await radial('more').waitFor();
  }
  async function stroke(tool,a,b=a){await page.keyboard.press(String(tool));await page.mouse.move(...await point(...a));await page.mouse.down();await page.mouse.move(...await point(...b),{steps:Math.max(2,Math.abs(a[0]-b[0])*4)});await page.mouse.up();await page.waitForTimeout(100);}
  await page.goto(url);await ready();
  assert.equal(await page.getByText('A place to begin',{exact:true}).count(),0);
  assert.equal(await btn('Start building').count(),0);
  assert.equal(await btn('Expand land').count(),0);
  await btn('Ⅱ').click();
  assert.equal(await btn('Unlock a region').count(),0);
  assert.equal(await btn('Land offer').count(),0);
  assert.equal(await page.getByText('Construction',{exact:true}).count(),0);
  assert.equal((await state()).constructionVersion,1);
  const start=(await state()).towns[0].colony.colony.money;
  await radialDrag([2,14]);await shot('radial-quick');
  const firstChoice=await radial('cottage').boundingBox();
  await page.mouse.move(firstChoice.x+firstChoice.width/2,firstChoice.y+firstChoice.height/2);
  await page.mouse.up();
  assert.equal((await state()).towns[0].colony.colony.money,start-5000);
  await stroke(1,[3,14],[5,14]);
  assert.equal((await state()).towns[0].colony.colony.money,start-20000);
  await menu('Settlement guide');await page.getByText('Give residents paid work',{exact:true}).waitFor();await btn('Choose Farm').click();await page.mouse.click(...await point(6,14));
  await menu('Settlement guide');await page.getByText('Open a working Market',{exact:true}).waitFor();await btn('Choose Market').click();await page.mouse.click(...await point(4,16));
  await stroke(2,[7,15],[10,15]);await stroke(6,[8,14]);
  await page.keyboard.press('Escape');
  await radialDrag([6,16]);await page.mouse.up();
  await radial('more').click();
  await shot('radial-more');
  await radial('green').click();
  assert.equal(await page.evaluate(()=>JSON.parse(settlementPlatform.buildUsage()).green),1);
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
  if(width===800)await btn('Choose Open Doors').click();else await page.getByRole('button',{name:/^Choose /}).first().click();
  await page.getByText('An offer from the Crown',{exact:true}).waitFor();
  const firstOffer=(await state()).landOffer.choices;
  assert.equal(firstOffer.length,3);
  await btn('Consider later').click();
  await btn('Ⅱ').click();
  let r=await state();assert.equal(r.discoveries.pending,null);assert.deepEqual(r.discoveries.selected,[picked]);
  assert.deepEqual(r.landOffer.choices,firstOffer);
  assert.equal(r.landOffer.announced,true);
  const deferred=await page.evaluate(()=>settlementPlatform.load());
  await page.reload();await ready();
  assert.equal(await page.getByText('An offer from the Crown',{exact:true}).count(),0);
  assert.equal(await page.evaluate(()=>settlementPlatform.load()),deferred);
  assert.equal(JSON.parse(await page.evaluate(()=>settlementPlatform.buildUsage())).green,1);
  assert.notEqual(r.towns[0].stage,'hamlet');assert(r.towns[0].colony.colony.workEarned>=3000);
  await btn('Land offer').click();
  await shot('regional-options-ready');
  const eligible=page.getByRole('button',{name:/^Unlock ·/});
  assert.equal(await eligible.count(),3);
  for (const card of await eligible.all()) assert.equal(await card.isEnabled(),true);
  const preUnlock=await state();
  await btn('Consider later').click();
  assert.deepEqual(await state(),preUnlock);
  await btn('Land offer').click();
  await eligible.nth(2).click();
  await page.waitForFunction(()=>JSON.parse(settlementPlatform.load()).towns.length===2);
  r=await state();
  assert.equal(r.active,'site-03');
  assert.equal(r.towns[0].colony.colony.money,preUnlock.towns[0].colony.colony.money-60000);
  assert.equal(r.towns[1].colony.colony.money,50000);
  const expectedCapital=preUnlock.towns[0].colony;
  expectedCapital.colony.money-=60000;
  assert.deepEqual(r.towns[0].colony,expectedCapital);
  const saved=await page.evaluate(()=>settlementPlatform.load());await page.reload();await ready();assert.equal(await page.evaluate(()=>settlementPlatform.load()),saved);
  await shot('first-region-reloaded');
  results.push({width,passed:true,mode:'survival',buildCost:start-money,villageClock:preUnlock.clock,discovery:picked,region:r.active,price:60000,errors});
  // New World must opt into the policy, while Creative exposes every tool.
  await menu('New landscape…');await page.getByRole('button',{name:/^Mode/}).click();await page.getByRole('menuitem',{name:'Creative',exact:true}).click();await page.getByRole('textbox',{name:'World seed',exact:true}).fill('5');await btn('Create world').click();await ready();await btn('Ⅱ').click();
  r=await state();assert.equal(r.constructionVersion,1);assert(r.towns[0].colony.colony.unlimited);
  const creativeMoney=r.towns[0].colony.colony.money;
  await stroke(1,[2,14],[5,14]);assert.equal((await state()).towns[0].colony.colony.money,creativeMoney);
  await shot('creative-catalogue');
  await page.getByText('An offer from the Crown',{exact:true}).waitFor();
  const free=page.getByRole('button',{name:'Unlock free',exact:true});
  assert.equal(await free.count(),3);
  await free.first().click();
  await page.waitForFunction(()=>JSON.parse(settlementPlatform.load()).towns.length===2);
  assert.equal((await state()).towns[0].colony.colony.money,creativeMoney);
  assert.deepEqual(errors,[]);await context.close();
 }
 }finally{await browser.close();}
 fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));console.log(JSON.stringify(results));
})().catch(e=>{console.error(e);process.exitCode=1;});
