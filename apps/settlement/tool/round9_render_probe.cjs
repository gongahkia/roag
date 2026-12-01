// Identical paused authored inputs, two release builds; PNG comparison is external.
const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const out=process.env.ROUND9_OUT||'/var/tmp/roag-round9';
(async()=>{const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
try{for(const [build,url] of [['scalar',process.env.ROUND9_SCALAR_URL||'http://127.0.0.1:37642/roag/settlement/?profile=1'],['batched',process.env.SETTLEMENT_URL||'http://127.0.0.1:37643/roag/settlement/?profile=1']]){
 const root=JSON.parse(fs.readFileSync(`${out}/props-on/props.json`));root.towns.forEach(t=>t.colony.colony.speed=0);
 const context=await browser.newContext({viewport:{width:1280,height:800},deviceScaleFactor:1,reducedMotion:'reduce'}),page=await context.newPage(),errors=[];
 page.on('pageerror',e=>errors.push(e.message));await page.addInitScript(s=>localStorage.setItem('roag.settlement.landscape.v1',s),JSON.stringify(root));await page.goto(url);
 await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await page.getByRole('button',{name:'Landscape menu',exact:true}).waitFor();
 for(let step=0;step<3;step++){
  if(step===1)for(let i=0;i<2;i++)await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  if(step===2)for(let i=0;i<10;i++)await page.keyboard.press('ArrowRight');
  if(process.env.RENDER_HIDE_SPEECH==='1')await page.getByRole('button',{name:'Landscape menu',exact:true}).click();
  await page.waitForTimeout(2000);const start=await page.evaluate(()=>Object.fromEntries(Object.entries(settlementMetrics).filter(([k])=>k.startsWith('life'))));
  await page.screenshot({path:`${out}/render-${build}-${step}.png`});await page.waitForTimeout(1200);
  const end=await page.evaluate(()=>Object.fromEntries(Object.entries(settlementMetrics).filter(([k])=>k.startsWith('life'))));
  assert.equal(start.lifeLayoutBuilds,end.lifeLayoutBuilds);
  if(build==='batched'){assert.equal(start.lifeViewportBuilds,end.lifeViewportBuilds);assert.equal(start.lifeQueryChecks,end.lifeQueryChecks);}
  results.push({build,step,start,end,hideSpeech:process.env.RENDER_HIDE_SPEECH==='1'});
  if(process.env.RENDER_HIDE_SPEECH==='1'){await page.mouse.click(4,4);await page.getByRole('menuitem').first().waitFor({state:'hidden'});}
 }
 assert.deepEqual(errors,[]);await context.close();
}fs.writeFileSync(`${out}/render-cache.json`,JSON.stringify(results,null,2));console.log('PASS stationary viewport cache, both zooms and pan, no page errors');
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exitCode=1});
