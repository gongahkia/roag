// Local synthetic checkpoint strings; no connection to a player's browser profile.
const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const input=process.argv[2],out=process.argv[3];
fs.mkdirSync(out,{recursive:true});
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 const results=[];
 try {
  for(const name of ['dense-max','towns-6']) {
   const text=fs.readFileSync(`${input}/${name}.json`,'utf8');
   for(const port of [37616,37617]) {
    const context=await browser.newContext(),page=await context.newPage(),errors=[];
    page.on('pageerror',e=>errors.push(e.message));
    // Exercise the exact shipped storage scripts without starting a game loop.
    await page.goto(`http://127.0.0.1:${port}/roag/settlement/save_codec.js`).catch(()=>{});
    await page.goto(`http://127.0.0.1:${port}/roag/settlement/loading.css`);
    if(port===37617)await page.addScriptTag({url:`http://127.0.0.1:${port}/roag/settlement/save_codec.js`});
    await page.addScriptTag({url:`http://127.0.0.1:${port}/roag/settlement/platform.js`});
    for(let repeat=0;repeat<5;repeat++) {
     const row=await page.evaluate(async ({text,asyncMode})=>{
      const start=performance.now();
      const pending=asyncMode?settlementPlatform.saveAsync(text):settlementPlatform.save(text);
      const submitMs=performance.now()-start;
      const written=asyncMode?await pending:true;
      const totalMs=performance.now()-start;
      settlementPlatform.reportMetrics('{}');
      return {submitMs,totalMs,written,loaded:JSON.stringify(JSON.parse(settlementPlatform.load()))===JSON.stringify(JSON.parse(text)),stats:settlementMetrics.asyncSave||null};
     },{text,asyncMode:port===37617});
     assert(row.written&&row.loaded,JSON.stringify({name,port,...row}));results.push({name,port,repeat,characters:text.length,...row});
    }
    if(port===37617) {
     const race=await page.evaluate(async text=>{
      const root=JSON.parse(text);
      root.towns[0].name='Older worker';const old=JSON.stringify(root),pending=settlementPlatform.saveAsync(old);
      root.towns[0].name='Latest explicit';const latest=JSON.stringify(root);settlementPlatform.save(latest);
      return {staleDiscarded:await pending===false,latestPreserved:settlementPlatform.load()===latest};
     },text);
     assert(race.staleDiscarded&&race.latestPreserved);
     await context.route('**/save_worker.js',route=>route.abort());
     // A new document owns a fresh worker, exercising actual network failure fallback.
     await page.reload();
     await page.addScriptTag({url:`http://127.0.0.1:${port}/roag/settlement/save_codec.js`});
     await page.addScriptTag({url:`http://127.0.0.1:${port}/roag/settlement/platform.js`});
     const fallback=await page.evaluate(async text=>({written:await settlementPlatform.saveAsync(text),same:JSON.stringify(JSON.parse(settlementPlatform.load()))===JSON.stringify(JSON.parse(text))}),text);
     assert(fallback.written&&fallback.same);
    }
    assert.deepEqual(errors,[]);
    await context.close();
   }
  }
 } finally {await browser.close();}
 fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));
 console.log(JSON.stringify({passed:true,measurements:results.length,realWorkerRace:true,networkFailureFallback:true}));
})().catch(e=>{console.error(e);process.exitCode=1;});
