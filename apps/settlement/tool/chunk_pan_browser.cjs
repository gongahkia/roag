const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const fixture=JSON.parse(fs.readFileSync(process.argv[2],'utf8')),out=process.argv[3];
fixture.towns.forEach(t=>t.colony.colony.speed=0);fs.mkdirSync(out,{recursive:true});
(async()=>{
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
 try{for(const port of (process.env.PAN_PORTS||'37616,37617').split(',').map(Number)){
  const context=await browser.newContext({viewport:{width:1280,height:800},reducedMotion:'reduce'}),page=await context.newPage(),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.addInitScript(text=>localStorage.setItem('roag.settlement.landscape.v1',text),JSON.stringify(fixture));
  await page.goto(`http://127.0.0.1:${port}/roag/settlement/?profile=1`);
  await page.waitForFunction(()=>window.settlementMetrics&&!document.querySelector('#loading'),{},{timeout:120000});
  await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());
  await page.getByRole('button',{name:'Landscape menu',exact:true}).waitFor();
  const saved=await page.evaluate(()=>settlementPlatform.load());
  for(let i=0;i<2;i++)await page.getByRole('button',{name:'Zoom out (−)',exact:true}).click();
  const box=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox(),cx=box.x+box.width/2,cy=box.y+box.height/2;
  const start=await page.evaluate(()=>structuredClone(settlementMetrics));
  let step=0;
  for(const direction of [1,1,1,1,1,1,1,-1,-1,-1,-1,-1,-1,-1]){
   await page.keyboard.down('Space');await page.mouse.move(cx+direction*180,cy+direction*140);await page.mouse.down();
   await page.mouse.move(cx-direction*180,cy-direction*140,{steps:8});await page.mouse.up();await page.keyboard.up('Space');
   await page.waitForTimeout(350);await page.screenshot({path:`${out}/${port}-pan-${step++}.png`});
  }
  assert.equal(await page.evaluate(()=>settlementPlatform.load()),saved);
  const end=await page.evaluate(()=>structuredClone(settlementMetrics));assert.deepEqual(errors,[]);
  results.push({port,start,end,errors});await context.close();
 }}finally{await browser.close();}
 fs.writeFileSync(`${out}/results.json`,JSON.stringify(results,null,2));console.log(JSON.stringify({passed:true,panViews:results.length*14}));
})().catch(e=>{console.error(e);process.exitCode=1;});
