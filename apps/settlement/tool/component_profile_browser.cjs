const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {chromium}=require('playwright');
const input=process.argv[2],out=process.argv[3];fs.mkdirSync(out,{recursive:true});
const logger=fs.readFileSync(path.join(__dirname,'live_profile.js'),'utf8');
const scenarios=[
 ['generated-initial',0,4],['generated-parcel-5',0,4],['generated-max',0,4],
 ['generated-max',4,4],['generated-max',0,2],
 ['dense-initial',4,4],['dense-max',0,4],['dense-max',4,4],['dense-max',4,2],
 ['dense-parcel-5',0,4,'expand'],
];
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const results=[];
 try{for(const [name,speed,zoom,action] of scenarios.filter(s=>!process.env.COMPONENT_CASE || (s[3]||s[0])===process.env.COMPONENT_CASE)){
  const root=JSON.parse(fs.readFileSync(`${input}/${name}.json`,'utf8'));
  root.towns.forEach(t=>t.colony.colony.speed=speed);
  const context=await browser.newContext({viewport:{width:1280,height:800},deviceScaleFactor:1});
  const page=await context.newPage(),errors=[];page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(save=>localStorage.setItem('roag.settlement.landscape.v1',save),JSON.stringify(root));
  await page.goto(process.env.SETTLEMENT_URL||'http://127.0.0.1:37614/roag/settlement/?profile=1');await page.bringToFront();
  await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());
  await page.getByRole('button',{name:'Landscape menu',exact:true}).waitFor();
  if(zoom===2)for(let i=0;i<2;i++)await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  await page.evaluate(logger);
  const cold=await page.evaluate(()=>structuredClone(window.settlementMetrics.timings));
  const cdp=await context.newCDPSession(page);await cdp.send('Performance.enable');
  const metrics=async()=>Object.fromEntries((await cdp.send('Performance.getMetrics')).metrics.map(m=>[m.name,m.value]));
  const before=await metrics();
  let sample;
  if(action==='expand'){
   await page.getByRole('button',{name:'Expand land',exact:true}).click();
   await page.getByRole('button',{name:/^Direction/}).click();
   await page.keyboard.press('ArrowDown');
   await page.keyboard.press('Enter');
   await page.getByRole('button',{name:'Direction South',exact:true}).waitFor();
   await page.evaluate(()=>{window.__sample=roagLiveProfile.sample('final-parcel-unlock',12000);});
   await page.getByRole('button',{name:/^Unlock land/}).click();
   sample=await page.evaluate(()=>window.__sample);
  }else sample=await page.evaluate(({label})=>roagLiveProfile.sample(label,12000),{label:`${name}-${speed}x-z${zoom}`});
  const after=await metrics(),cdpDelta={};
  for(const key of ['TaskDuration','ScriptDuration','LayoutDuration','RecalcStyleDuration','LayoutCount','RecalcStyleCount'])cdpDelta[key]=(after[key]||0)-(before[key]||0);
  const final=await page.evaluate(()=>roagLiveProfile.metadata());
  assert(sample.valid,`Invalid sample: ${sample.label}`);assert.deepEqual(errors,[]);
  if(action==='expand'){assert.equal(final.width,120);assert.equal(final.height,110);}
  results.push({name,speed,zoom,action:action||null,cold,sample,cdpDelta,jsHeapUsedStart:before.JSHeapUsedSize,jsHeapUsedEnd:after.JSHeapUsedSize,final,errors});
  fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));
  console.log('MEASURED',sample.label,JSON.stringify(sample.components));
  await context.close();
 }}finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
