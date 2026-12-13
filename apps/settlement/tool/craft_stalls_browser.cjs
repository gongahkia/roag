const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const {chromium}=require('playwright');
const out=process.env.CRAFT_STALLS_OUT||'/var/tmp/roag-round3-craft-stalls';
const fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const releaseSha256=crypto.createHash('sha256').update(fs.readFileSync(path.join(__dirname,'../build/site/settlement/main.dart.js'))).digest('hex');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';
(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])) {
  assert(fixtures[mode]);const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(20000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'});
  const state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
  const town=s=>s.towns.find(t=>t.site===s.active),colony=s=>town(s).colony.colony;
  const lot=(s,x,y)=>town(s).colony.lots[y*town(s).colony.width+x];
  const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
  async function point(x,y){const w=await world();return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
  async function ready(){await page.locator('#loading').waitFor({state:'detached',timeout:60000});const p=page.locator('flt-semantics-placeholder');if(await p.count())await p.press('Enter');await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});}
  async function select(name){for(let i=0;i<32;i++){const b=await btn(name).boundingBox();if(b&&b.y>300&&b.y+b.height<900){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}const w=await world();await page.mouse.move(w.x+w.width+160,650);await page.mouse.wheel(0,b&&b.y<300?-360:360);await page.waitForTimeout(100);}throw Error('Cannot reach '+name);}
  async function waitState(predicate){const until=Date.now()+60000;while(Date.now()<until){const s=await state();if(predicate(s))return s;const choices=btn(/^Choose /);if(await choices.count())await choices.first().click();await page.waitForTimeout(150);}throw Error('State wait timed out');}
  async function shot(name){await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
  async function open(x,title){await page.mouse.click(...await point(x,16));await page.getByText(title+' interior',{exact:true}).waitFor();}
  async function close(title){await page.keyboard.press('Escape');await page.getByText(title+' interior',{exact:true}).waitFor({state:'detached'});}
  try{
   console.log('Check',mode);
   await page.route('**/craft-stalls-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
   await page.goto(url+'craft-stalls-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),fixtures[mode]);await page.goto(url);await ready();
   const before=await state(),money=colony(before).money;
   for(const [label,x] of [['Leather Stall',2],['Leather Stall',11],['Leather Stall',14],['Leather Stall',17],['Pottery Stall',5],['Tool Stall',8]]){await select(new RegExp('^'+label+' ·'));await page.mouse.click(...await point(x,16));await waitState(s=>lot(s,x,16)[6]!==null);}
   const built=await state(),toolId=lot(built,8,16)[7],leather=lot(built,2,16)[7];assert.equal(colony(built).money,money-(mode==='Survival'?108000:0));assert.equal(town(built).produced.wares,0);
   await page.keyboard.press('Control+z');await waitState(s=>lot(s,8,16)[6]===null);await page.keyboard.press('Control+y');await waitState(s=>lot(s,8,16)[7]===toolId);await shot('built-stalls');
   await btn('4×').click();
   const bladed=await waitState(s=>colony(s).residents.some(p=>[2,11,14,17].some(x=>lot(s,x,16)[7]===p.workId)&&p.destination===p.workId&&p.bodyId==='plain-v1'&&p.activity==='working'&&!p.route.length));
   await btn('Ⅱ').click();const paused=await state(),worker=colony(paused).residents.find(p=>[2,11,14,17].some(x=>lot(paused,x,16)[7]===p.workId)&&p.bodyId==='plain-v1'&&p.activity==='working'&&!p.route.length);assert(worker);
   const bladeX=[2,11,14,17].find(x=>lot(paused,x,16)[7]===worker.workId);await open(bladeX,'Leather Stall');assert((await page.locator('body').ariaSnapshot()).includes(worker.name+' · Short blade work pose'));await shot('blade-worker');await close('Leather Stall');assert.deepEqual(await state(),paused);
   await btn('4×').click();await waitState(s=>town(s).produced.wares>0&&[2,5,8].every(x=>colony(s).residents.some(p=>p.workId===lot(s,x,16)[7]&&p.activity==='working'&&!p.route.length)));await btn('Ⅱ').click();
   const working=await state();assert(colony(working).workEarned>0);assert(town(working).stock.wares>0);assert.equal(town(working).produced.materials,0);assert.equal(town(working).produced.provisions,0);
   for(const [label,x,props] of [['Leather Stall',2,['Stretched hide','Shears']],['Pottery Stall',5,['Urn','Pot']],['Tool Stall',8,['Knife','Bucket']]]){await open(x,label);const text=await page.locator('body').ariaSnapshot();for(const prop of props)assert(text.includes(prop));await shot(label.replaceAll(' ','-'));await close(label);assert.deepEqual(await state(),working);}
   console.log('PASS',mode,'paid/free construction, history, real blade worker, all interiors and productive Wares');
   await page.reload();await ready();assert.deepEqual(await state(),working);
   await page.keyboard.press('3');await page.mouse.click(...await point(1,15));await waitState(s=>lot(s,1,15)[3]===false);const cut=await state();
   await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+8);await btn('Ⅱ').click();const after=await state();assert.equal(colony(after).workEarned,colony(cut).workEarned);assert.deepEqual(town(after).produced,town(cut).produced);assert.deepEqual(errors,[]);
   fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,releaseSha256,worker:worker.name,body:worker.bodyId,wares:town(working).produced.wares,errors},null,2));
   console.log('PASS',mode,'exact reload and road cut stop earnings/production; no browser errors');
  }catch(e){await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'')).slice(-6000));throw e;}finally{await browser.close();}
 }
})().catch(e=>{console.error(e);process.exitCode=1;});
