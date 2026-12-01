const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const base=process.env.SETTLEMENT_URL||'http://127.0.0.1:37644/roag/settlement/',out=process.env.ROUND9_OUT||'/var/tmp/roag-round9';
(async()=>{const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
try{for(const viewport of [{width:800,height:640},{width:390,height:844}]){
 const context=await browser.newContext({viewport}),page=await context.newPage(),errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(base+'qa/creative-ready.html');await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());
 const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'});await btn(/^Frontier finds/).click();const saved=await page.evaluate(()=>settlementPlatform.load());
 for(let i=0;i<3;i++){
  await btn(process.env.SURVEY_BUTTON||'Survey landscape').nth(i).click();
  await btn('Back to discoveries').waitFor();const bounds=await btn('Back to discoveries').boundingBox();assert(bounds&&bounds.x>=0&&bounds.y>=0&&bounds.x+bounds.width<=viewport.width&&bounds.y+bounds.height<=viewport.height);
  await page.screenshot({path:`${out}/survey-${viewport.width}-${i}.png`});await btn('Back to discoveries').click();assert.equal(await page.evaluate(()=>settlementPlatform.load()),saved);
 }
 assert.deepEqual(errors,[]);results.push({viewport,surveys:3,actionFits:true,pure:true,pageErrors:errors});await context.close();
}fs.writeFileSync(`${out}/mobile-browser.json`,JSON.stringify(results,null,2));console.log('PASS all three surveys at 800×640 and 390×844');
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exitCode=1});
