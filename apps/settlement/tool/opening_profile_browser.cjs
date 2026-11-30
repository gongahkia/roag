// Matched release diagnostics; synthetic saves only, never a player's origin.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const out=process.argv[2],control=process.env.OPENING_CONTROL_URL||'http://127.0.0.1:37620/roag/settlement/?profile=1',candidate=process.env.SETTLEMENT_URL||'http://127.0.0.1:37622/roag/settlement/?profile=1';
const before=process.env.OPENING_BEFORE||'/var/tmp/roag-opening-before',after=process.env.OPENING_AFTER||'/var/tmp/roag-opening-after',growthBefore=process.env.OPENING_GROWTH_BEFORE||'/var/tmp/roag-opening-growth-before',growthAfter=process.env.OPENING_GROWTH_AFTER||'/var/tmp/roag-opening-growth-after';
const logger=fs.readFileSync(path.join(__dirname,'live_profile.js'),'utf8');fs.mkdirSync(out,{recursive:true});
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
 const cases=(process.env.OPENING_CASES||'initial,parcel-4,founded-working-town').split(','),speeds=(process.env.OPENING_SPEEDS||'1,4').split(',').map(Number),builds=(process.env.OPENING_BUILD_ORDER||'control,candidate').split(',');
 try{for(const name of cases)for(const speed of speeds)for(const build of builds){
  const input=name==='initial'?`${build==='control'?before:after}/202-plains-survival-initial.json`:`${build==='control'?growthBefore:growthAfter}/${name}.json`;
  const root=JSON.parse(fs.readFileSync(input,'utf8'));root.towns.forEach(t=>t.colony.colony.speed=speed);
  const context=await browser.newContext({viewport:{width:1280,height:800},deviceScaleFactor:1}),page=await context.newPage(),errors=[];
  page.on('pageerror',e=>errors.push(e.message));await page.addInitScript(s=>localStorage.setItem('roag.settlement.landscape.v1',s),JSON.stringify(root));
  const loadingAt=Date.now();
  await page.goto(build==='control'?control:candidate);await page.bringToFront();await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await page.getByRole('button',{name:'Landscape menu',exact:true}).waitFor();
  const startupReadyMs=Date.now()-loadingAt;
  if(process.env.OPENING_ZOOM==='2')for(let i=0;i<2;i++)await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  for(let i=0;i<Number(process.env.OPENING_PAN_RIGHT||0);i++)await page.keyboard.press('ArrowRight');
  await page.evaluate(logger);await page.waitForTimeout(2000);
  const cdp=await context.newCDPSession(page);await cdp.send('Performance.enable');const metrics=async()=>Object.fromEntries((await cdp.send('Performance.getMetrics')).metrics.map(x=>[x.name,x.value]));
  const presentationCacheStart=await page.evaluate(()=>Object.fromEntries(Object.entries(settlementMetrics).filter(([k])=>k.startsWith('life'))));
  const start=await metrics(),sample=await page.evaluate(label=>roagLiveProfile.sample(label,10000),`${name}-${speed}x-${build}`),end=await metrics();
  assert(sample.valid,sample.label);assert.deepEqual(errors,[]);
  const cdpDelta=Object.fromEntries(['TaskDuration','ScriptDuration','LayoutDuration','RecalcStyleDuration','LayoutCount','RecalcStyleCount'].map(k=>[k,end[k]-start[k]]));
  const row={name,speed,build,startupReadyMs,view:{zoom:Number(process.env.OPENING_ZOOM||4),panRightSteps:Number(process.env.OPENING_PAN_RIGHT||0)},sample,presentationCacheStart,cdpDelta,jsHeapUsedStart:start.JSHeapUsedSize,jsHeapUsedEnd:end.JSHeapUsedSize,errors};results.push(row);
  fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));console.log(sample.label,JSON.stringify({frameP95:sample.frameMs.p95,modelMeanUs:sample.modelUs.mean,activeUs:sample.delta.activeModelUs,backgroundUs:sample.delta.backgroundModelUs,taskMs:cdpDelta.TaskDuration*1000}));await context.close();
 }}finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
