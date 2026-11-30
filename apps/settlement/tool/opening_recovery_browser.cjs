// Real paid mistakes and Undo in a disposable context, plus an old-save UI check.
const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37622/roag/settlement/?profile=1',out=process.argv[2],legacy=process.argv[3];
fs.mkdirSync(out,{recursive:true});
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const results=[];
 try{for(const old of [false,true]){
  const context=await browser.newContext({viewport:{width:1280,height:800}}),page=await context.newPage(),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  if(old)await page.addInitScript(s=>localStorage.setItem('roag.settlement.landscape.v1',s),fs.readFileSync(legacy,'utf8'));
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'}),state=()=>page.evaluate(()=>JSON.parse(settlementPlatform.load()));
  await page.goto(url);await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await btn('Landscape menu').waitFor();
  if(old){
   const r=await state();assert(!Object.hasOwn(r,'constructionVersion'));
   await page.getByText('Homes · 6 ▾',{exact:true}).waitFor();
   await page.getByText(/Chimney Cottage · 5.0 coins/).waitFor();
   await page.screenshot({path:`${out}/legacy-catalogue.png`});
   results.push({legacy:true,constructionVersionAbsent:true,baseCatalogueAvailable:true,errors});
  }else{
   await btn('Start building').click();await btn('Ⅱ').click();
   const startingMoney=(await state()).towns[0].colony.colony.money;
   async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return [w.x+w.width/2+(x+.5-Math.max(5,(w.width/2-24)/48))*48,w.y+w.height/2+(y+.5-15.5)*48];}
   async function stroke(key,a,b=a){await page.keyboard.press(key);await page.mouse.move(...await point(...a));await page.mouse.down();await page.mouse.move(...await point(...b),{steps:Math.max(2,Math.abs(a[0]-b[0])*4)});await page.mouse.up();await page.waitForTimeout(100);}
   await stroke('2',[7,15],[8,15]);
   await stroke('6',[2,14],[7,14]);await stroke('6',[2,16],[7,16]);await stroke('1',[8,14]);
   let r=await state();assert.equal(r.towns[0].colony.colony.money,startingMoney-197000);
   const beforeCancel=await page.evaluate(()=>settlementPlatform.load());
   await page.keyboard.press('2');await page.mouse.move(...await point(9,15));await page.mouse.down();await page.keyboard.press('Escape');await page.mouse.up();
   assert.equal(await page.evaluate(()=>settlementPlatform.load()),beforeCancel);
   await btn('1×').click();await page.waitForFunction(()=>settlementMetrics.clock>4.5);await btn('Ⅱ').click();
   await btn('Landscape menu').click();await page.getByRole('menuitem',{name:'Settlement guide',exact:true}).click();
   await page.getByText('Recover your building budget',{exact:true}).waitFor();await page.screenshot({path:`${out}/recover-budget.png`});
   const before=await state();assert(before.towns[0].colony.colony.workEarned>0);await btn('Undo last construction').click();
   const after=await state();assert.equal(after.towns[0].colony.colony.money,before.towns[0].colony.colony.money+5000);
   assert.equal(after.clock,before.clock);assert.equal(after.towns[0].colony.colony.workEarned,before.towns[0].colony.colony.workEarned);
   await btn('Undo').click();const recovered=await state();assert.equal(recovered.towns[0].colony.colony.money,after.towns[0].colony.colony.money+96000);
   await page.screenshot({path:`${out}/recovered.png`});
   results.push({legacy:false,paidWorkshops:12,initialMistakeBalance:r.towns[0].colony.colony.money,cancelExact:true,refunds:[5000,96000],clockPreserved:true,earnedIncomePreserved:true,earnedBeforeUndo:before.towns[0].colony.colony.workEarned,errors});
  }
  assert.deepEqual(errors,[]);await context.close();
 }}finally{await browser.close();}
 fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));console.log(JSON.stringify(results));
})().catch(e=>{console.error(e);process.exitCode=1;});
