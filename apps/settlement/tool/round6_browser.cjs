// real release UI and disposable authored saves; no default browser profile.
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');
const out=process.env.ROUND6_OUT||'/var/tmp/roag-round6/browser',fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const build=process.env.SETTLEMENT_BUILD_DIR||path.join(__dirname,'../build/round6-content');
const releaseSha256=crypto.createHash('sha256').update(fs.readFileSync(path.join(build,'main.dart.js'))).digest('hex');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37617/roag/settlement/';
(async()=>{for(const mode of(process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])){for(const kind of ['mine','textile']){
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(20000);
 const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
 const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'}),state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load())),raw=()=>page.evaluate(()=>window.settlementPlatform.load());
 const town=s=>s.towns.find(t=>t.site===s.active),colony=s=>town(s).colony.colony;
 const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
 async function point(x,y){const w=await world();return[w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
 async function ready(){await page.locator('#loading').waitFor({state:'detached',timeout:180000});const p=page.locator('flt-semantics-placeholder');if(await p.count())await p.press('Enter');await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});}
 async function waitState(test){const until=Date.now()+180000;while(Date.now()<until){const s=await state();if(test(s))return s;const choices=btn(/^Choose /);if(await choices.count())await choices.first().click();await page.waitForTimeout(150);}throw Error('State wait timed out');}
 async function shot(name){await page.screenshot({path:path.join(out,mode+'-'+kind+'-'+name+'.png')});}
 const rooms=kind==='mine'?[['Mineral Works',0,11],['Mine Depot',1,14]]:[['Tailor',5,16],['Wardrobe',8,16]];
 async function roomsCheck(stage){for(const [label,x,y] of rooms){await page.mouse.click(...await point(x,y));await page.getByText(label+' interior',{exact:true}).waitFor();await shot(label.replaceAll(' ','-')+'-'+stage);await page.keyboard.press('Escape');}}
 try{
  console.log('Check',mode,kind);await page.route('**/round6-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  await page.goto(url+'round6-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),fixtures[mode][kind]);await page.goto(url);await ready();await roomsCheck('empty');
  await btn('4×').click();await waitState(s=>kind==='mine'?Object.values(town(s).mine?.loads||{}).some(b=>b.delivered>0):Object.entries(town(s).industry?.batches||{}).some(([id,b])=>id.startsWith('wardrobe-')&&b.served>0));await btn('Ⅱ').click();
  const active=await raw(),a=JSON.parse(active);assert(colony(a).workEarned>0);
  if(kind==='mine'){const b=Object.values(town(a).mine.loads);assert.equal(town(a).produced.materials,b.reduce((n,b)=>n+b.created,0));assert.equal(town(a).stock.materials,b.reduce((n,b)=>n+b.delivered,0));}
  else {const batches=Object.entries(town(a).industry.batches),tailor=batches.find(([id])=>id.startsWith('tailor-'))[1],wardrobe=batches.find(([id])=>id.startsWith('wardrobe-'))[1];assert.equal(town(a).produced.wares,tailor.completed);assert.equal(town(a).stock.wares+wardrobe.consumed,tailor.completed);assert(colony(a).residents.some(p=>p.careBenefitUntil>colony(a).clock));}
  await shot('live');await roomsCheck('live');assert.equal(await raw(),active);await page.reload();await ready();assert.equal(await raw(),active);
  await btn('1×').click();const start=colony(await state()).clock;
  await page.evaluate(()=>{window.r6Frames=[];window.r6Sampling=true;let last;function frame(t){if(!window.r6Sampling)return;if(last!==undefined)window.r6Frames.push(t-last);last=t;requestAnimationFrame(frame);}requestAnimationFrame(frame);});
  const began=Date.now();await page.waitForTimeout(9000);const frames=await page.evaluate(()=>{window.r6Sampling=false;return window.r6Frames;});await btn('Ⅱ').click();const after=await state(),wall=(Date.now()-began)/1000;
  frames.sort((a,b)=>a-b);const performance={seconds:wall,frames:frames.length,p95:frames[Math.min(frames.length-1,Math.floor(frames.length*.95))],achievedSpeed:(colony(after).clock-start)/wall};assert(frames.length>10);assert(performance.achievedSpeed>0);
  await page.keyboard.press('3');await page.mouse.click(...await point(kind==='mine'?0:1,kind==='mine'?13:15));await page.waitForTimeout(300);const cut=await state(),record=JSON.stringify(kind==='mine'?town(cut).mine:town(cut).industry);
  await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+10);await btn('Ⅱ').click();const stopped=await raw();assert.equal(JSON.stringify(kind==='mine'?town(JSON.parse(stopped)).mine:town(JSON.parse(stopped)).industry),record);
  await page.reload();await ready();assert.equal(await raw(),stopped);assert.deepEqual(errors,[]);
  fs.writeFileSync(path.join(out,mode+'-'+kind+'-browser.json'),JSON.stringify({mode,kind,passed:true,releaseSha256,performance,errors},null,2));console.log('PASS',mode,kind,JSON.stringify(performance));
 }catch(e){fs.writeFileSync(path.join(out,mode+'-'+kind+'-failure-state.json'),await raw().catch(()=>''));await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'')).slice(-3000));throw e;}finally{await browser.close();}
}}})().catch(e=>{console.error(e);process.exitCode=1;});
