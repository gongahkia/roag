// Matched release diagnostics; synthetic saves only, never a player's origin.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const {hostSnapshot, stallPercent, browserProcesses}=require('./browser_profile_host.cjs');
const out=process.argv[2],control=process.env.OPENING_CONTROL_URL||'http://127.0.0.1:37620/roag/settlement/?profile=1',candidate=process.env.SETTLEMENT_URL||'http://127.0.0.1:37622/roag/settlement/?profile=1';
const before=process.env.OPENING_BEFORE||'/var/tmp/roag-opening-before',after=process.env.OPENING_AFTER||'/var/tmp/roag-opening-after',growthBefore=process.env.OPENING_GROWTH_BEFORE||'/var/tmp/roag-opening-growth-before',growthAfter=process.env.OPENING_GROWTH_AFTER||'/var/tmp/roag-opening-growth-after';
const logger=fs.readFileSync(path.join(__dirname,'live_profile.js'),'utf8');fs.mkdirSync(out,{recursive:true});

(async()=>{
 const launch=()=>chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 let browser=process.env.OPENING_FRESH_BROWSER==='1'?null:await launch();const results=[];
 const cases=(process.env.OPENING_CASES||'initial,parcel-4,founded-working-town').split(','),speeds=(process.env.OPENING_SPEEDS||'1,4').split(',').map(Number),builds=(process.env.OPENING_BUILD_ORDER||'control,candidate').split(',');
 try{for(const name of cases)for(const speed of speeds)for(const build of builds){
  if(!browser)browser=await launch();
  const input=name==='initial'?`${build==='control'?before:after}/202-plains-survival-initial.json`:`${build==='control'?growthBefore:growthAfter}/${name}.json`;
  const root=JSON.parse(fs.readFileSync(input,'utf8'));root.towns.forEach(t=>t.colony.colony.speed=process.env.OPENING_PAUSED_START==='1'?0:speed);
  const context=await browser.newContext({viewport:{width:1280,height:800},deviceScaleFactor:1}),page=await context.newPage(),errors=[];
  page.on('pageerror',e=>errors.push(e.message));await page.addInitScript(s=>localStorage.setItem('roag.settlement.landscape.v1',s),JSON.stringify(root));
  const loadingAt=Date.now();
  await page.goto(build==='control'?control:candidate);await page.bringToFront();await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await page.getByRole('button',{name:'Landscape menu',exact:true}).waitFor();
  const startupReadyMs=Date.now()-loadingAt;
  if(process.env.OPENING_FOCUS_BUTTON){await page.getByRole('button',{name:/^Frontier finds/}).click();await page.getByRole('button',{name:process.env.OPENING_FOCUS_BUTTON,exact:true}).nth(Number(process.env.OPENING_FOCUS_INDEX||0)).click();}
  const zoom=Number(process.env.OPENING_ZOOM||4);assert([2,4].includes(zoom),'Supported profiling zooms: 2, 4');
  for(let i=0;i<4-zoom;i++)await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  for(let i=0;i<Number(process.env.OPENING_PAN_RIGHT||0);i++)await page.keyboard.press('ArrowRight');
  const uiAt=Date.now();
  if(process.env.OPENING_UI==='menu')await page.getByRole('button',{name:'Landscape menu',exact:true}).click();
  if(['room','editor','catalogue'].includes(process.env.OPENING_UI)){
   const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
   await page.mouse.click(w.x+w.width/2+(2.5-Math.max(5,(w.width/2-24)/48))*48,w.y+w.height/2+(11.5-15.5)*48);
   await page.getByRole('button',{name:'Furnish room',exact:true}).waitFor();
   if(['editor','catalogue'].includes(process.env.OPENING_UI))await page.getByRole('button',{name:'Furnish room',exact:true}).click();
   if(process.env.OPENING_UI==='catalogue')await page.getByRole('button',{name:'Long table',exact:true}).click();
  }
  const uiReadyMs=process.env.OPENING_UI?Date.now()-uiAt:null;
  await page.evaluate(logger);await page.waitForTimeout(2000);
  const cdp=await context.newCDPSession(page);await cdp.send('Performance.enable');const metrics=async()=>Object.fromEntries((await cdp.send('Performance.getMetrics')).metrics.map(x=>[x.name,x.value]));
  const retained = process.env.OPENING_RETAINED_MEMORY === '1';
  const browserCdp = retained || process.env.OPENING_INCLUDE_COLLECTED === '1'
    ? await browser.newBrowserCDPSession() : null;
  const reclaim = async () => {
    await cdp.send('HeapProfiler.collectGarbage');
    return {
      heap: await cdp.send('Runtime.getHeapUsage'),
      processes: await browserProcesses(browserCdp),
    };
  };
  if (retained) await cdp.send('HeapProfiler.enable');
  const reclaimedStart = retained ? await reclaim() : null;
  const presentationCacheStart=await page.evaluate(()=>Object.fromEntries(Object.entries(settlementMetrics).filter(([k])=>k.startsWith('life'))));
  let gcEvents=[],gcThreads=[];
  const diagnostics=process.env.OPENING_DIAGNOSTICS==='1';
  if(diagnostics){
   cdp.on('Tracing.dataCollected',({value})=>{gcThreads.push(...value.filter(e=>e.ph==='M'&&e.name==='thread_name').map(e=>({pid:e.pid,tid:e.tid,name:e.args?.name})));gcEvents.push(...value.filter(e=>/GC|Garbage/.test(e.name)&&e.ph==='X').map(e=>({name:e.name,durationUs:e.dur||0,ts:e.ts,pid:e.pid,tid:e.tid})));});
   await cdp.send('Tracing.start',{categories:'devtools.timeline,v8,disabled-by-default-v8.gc',transferMode:'ReportEvents'});
   await cdp.send('HeapProfiler.enable');
   await cdp.send('HeapProfiler.startSampling',{samplingInterval:32768,includeObjectsCollectedByMajorGC:process.env.OPENING_INCLUDE_COLLECTED==='1',includeObjectsCollectedByMinorGC:process.env.OPENING_INCLUDE_COLLECTED==='1'});
  }
  const processStart = browserCdp ? await browserProcesses(browserCdp) : undefined;
  const hostBefore=hostSnapshot(),start=await metrics();
  const pending=page.evaluate(({label,speed,paused})=>{
   if(paused&&speed>0)Array.from(document.querySelectorAll('[role=button]')).find(e=>e.textContent===`${speed}×`).click();
   return roagLiveProfile.sample(label,10000);
  },{label:`${name}-${speed}x-${build}`,speed,paused:process.env.OPENING_PAUSED_START==='1'});
  if(process.env.OPENING_PAN_DURING==='1')for(const key of ['ArrowRight','ArrowLeft'])for(let i=0;i<10;i++){await page.keyboard.press(key);await page.waitForTimeout(100);}
  const sample=await pending,end=await metrics(),hostAfter=hostSnapshot();
  const hostStallPercent=stallPercent(hostBefore,hostAfter);
  const processEnd=browserCdp?await browserProcesses(browserCdp):undefined;
  let diagnosticResult;
  if(diagnostics){
   const {profile}=await cdp.send('HeapProfiler.stopSampling');
   const sum=n=>n.selfSize+(n.children||[]).reduce((s,c)=>s+sum(c),0);
   const complete=new Promise(resolve=>cdp.once('Tracing.tracingComplete',resolve));
   await cdp.send('Tracing.end');await complete;
   const rootGc=gcEvents.filter(e=>(e.name==='MajorGC'||e.name==='MinorGC')&&e.ts>=start.Timestamp*1e6&&e.ts<=end.Timestamp*1e6);
   const mainThreads=gcThreads.filter(e=>e.name==='CrRendererMain'),mainGc=rootGc.filter(e=>mainThreads.some(t=>t.pid===e.pid&&t.tid===e.tid));
   diagnosticResult={includesCollected:process.env.OPENING_INCLUDE_COLLECTED==='1',sampledAllocationBytes:sum(profile.head),allocationSamples:profile.samples?.length,rootGcEvents:rootGc,rootGcTotalMs:rootGc.reduce((s,e)=>s+e.durationUs,0)/1000,mainGcTotalMs:mainThreads.length?mainGc.reduce((s,e)=>s+e.durationUs,0)/1000:null,mainThreads,traceWindowUs:[start.Timestamp*1e6,end.Timestamp*1e6],processStart,processEnd,gcEvents};
  }
  let reclaimedEnd = null;
  if (retained) {
    if (speed > 0) await page.getByText('Ⅱ', {exact: true}).click();
    reclaimedEnd = await reclaim();
  }
  await browserCdp?.detach();
  assert(sample.valid,sample.label);assert.deepEqual(errors,[]);
  if(name.startsWith('district-')&&build==='candidate')assert(sample.end.lifeDistrictVisibleProps>0,'Maximum-map sample must actually show new district art');
  const cdpDelta=Object.fromEntries(['TaskDuration','ScriptDuration','LayoutDuration','RecalcStyleDuration','LayoutCount','RecalcStyleCount'].map(k=>[k,end[k]-start[k]]));
  const row={recordedAt:new Date().toISOString(),url:build==='control'?control:candidate,pausedStart:process.env.OPENING_PAUSED_START==='1',hostBefore,hostAfter,hostStallPercent,name,speed,build,startupReadyMs,uiReadyMs,view:{zoom:Number(process.env.OPENING_ZOOM||4),panRightSteps:Number(process.env.OPENING_PAN_RIGHT||0),panDuring:process.env.OPENING_PAN_DURING==='1',ui:process.env.OPENING_UI||null,focusFindId:process.env.OPENING_FOCUS_FIND||null},sample,presentationCacheStart,diagnosticResult,reclaimedStart,reclaimedEnd,cdpDelta,jsHeapUsedStart:start.JSHeapUsedSize,jsHeapUsedEnd:end.JSHeapUsedSize,errors};results.push(row);
  fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));console.log(sample.label,JSON.stringify({frameP95:sample.frameMs.p95,modelMeanUs:sample.modelUs.mean,activeUs:sample.delta.activeModelUs,backgroundUs:sample.delta.backgroundModelUs,taskMs:cdpDelta.TaskDuration*1000}));await context.close();if(process.env.OPENING_FRESH_BROWSER==='1'){await browser.close();browser=null;}
 }}finally{await browser?.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
