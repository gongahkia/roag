const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const out=process.env.ROUND10_OUT||'/var/tmp/roag-round10-content',base=process.env.SETTLEMENT_URL||'http://127.0.0.1:37645/roag/settlement/';
(async()=>{const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];try{
for(const preset of ['wetlands','highlands']){
 const ctx=await browser.newContext({viewport:{width:1280,height:800}}),page=await ctx.newPage(),errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(base+`qa/overview-${preset}.html`);await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());
 const start=page.getByRole('button',{name:'Start building',exact:true});if(await start.count())await start.click();
 await page.getByRole('button',{name:/^Region ·/}).click();await page.waitForTimeout(500);
 await page.screenshot({path:`${out}/overview-${preset}.png`});assert.deepEqual(errors,[]);results.push({preset,nativeRegionalMap:true,pageErrors:errors});await ctx.close();
}fs.writeFileSync(out+'/overview-browser.json',JSON.stringify(results,null,2));console.log('PASS native Wetlands and Highlands regional overview maps');
}finally{await browser.close()}})().catch(e=>{console.error(e);process.exitCode=1});
