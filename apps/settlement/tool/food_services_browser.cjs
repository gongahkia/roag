const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');
const out=process.env.ROUND5_FOOD_OUT||'/var/tmp/roag-round5/food',fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const build=process.env.SETTLEMENT_BUILD_DIR||path.join(__dirname,'../build/round5-food');
const releaseSha256=crypto.createHash('sha256').update(fs.readFileSync(path.join(build,'main.dart.js'))).digest('hex');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37615/roag/settlement/';
(async()=>{for(const mode of(process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])){
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(20000);
 const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
 const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'}),state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load())),raw=()=>page.evaluate(()=>window.settlementPlatform.load());
 const town=s=>s.towns.find(t=>t.site===s.active),colony=s=>town(s).colony.colony,lot=(s,x,y)=>town(s).colony.lots[y*town(s).colony.width+x];
 const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
 async function point(x,y){const w=await world();return[w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
 async function ready(){await page.locator('#loading').waitFor({state:'detached',timeout:180000});const p=page.locator('flt-semantics-placeholder');if(await p.count())await p.press('Enter');await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});}
 async function load(save){await page.goto(url+'food-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),save);await page.goto(url);await ready();}
 async function waitState(test){const until=Date.now()+120000;while(Date.now()<until){const s=await state();if(test(s))return s;const choices=btn(/^Choose /);if(await choices.count())await choices.first().click();await page.waitForTimeout(150);}throw Error('State wait timed out');}
 async function select(name){for(let i=0;i<45;i++){const b=await btn(name).boundingBox();if(b&&b.y>300&&b.y+b.height<900){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}const w=await world();await page.mouse.move(w.x+w.width+160,650);await page.mouse.wheel(0,b&&b.y<300?-360:360);await page.waitForTimeout(80);}throw Error('Cannot reach tool '+name);}
 async function open(label,x){await page.mouse.click(...await point(x,16));await page.getByText(label+' interior',{exact:true}).waitFor();}
 async function close(){await page.keyboard.press('Escape');}
 async function shot(name){await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
 try{
  console.log('Check',mode);await page.route('**/food-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  await load(fixtures[mode].build);const start=await state();
  for(const [label,x] of [['Bakehouse',2],['Community Kitchen',5],['Food Stall',8]]){await select(new RegExp('^'+label+' ·'));await page.mouse.click(...await point(x,16));await waitState(s=>lot(s,x,16)[6]!==null);}
  let built=await state();const id=lot(built,8,16)[7];assert.equal(colony(built).money,colony(start).money-(mode==='Survival'?40000:0));await page.keyboard.press('Control+z');await waitState(s=>lot(s,8,16)[6]===null);await page.keyboard.press('Control+y');await waitState(s=>lot(s,8,16)[7]===id);built=await state();
  assert.equal(colony(built).workEarned,0);assert(!town(built).industry);await shot('empty-food-street');
  for(const [label,x] of [['Bakehouse',2],['Community Kitchen',5],['Food Stall',8]]){await open(label,x);let text=await page.locator('body').ariaSnapshot();for(let i=1;i<=20;i++)assert(text.includes('Provision display '+i));assert(text.includes('Prepared servings: 0/4'));await shot(label.replaceAll(' ','-')+'-empty');await close();assert.deepEqual(await state(),built);}
  await select(/^Windmill ·/);await page.mouse.click(...await point(11,16));await waitState(s=>lot(s,11,16)[6]==='windmill');await btn('4×').click();await waitState(s=>Object.values(town(s).industry?.batches||{}).some(b=>b.served>0));await btn('Ⅱ').click();const active=await raw(),a=JSON.parse(active),records=Object.values(town(a).industry.batches),consumed=records.reduce((n,b)=>n+b.consumed,0),served=records.reduce((n,b)=>n+b.served,0);assert(served>0);assert.equal(town(a).stock.provisions+consumed,town(a).produced.provisions);assert(colony(a).residents.some(p=>p.mealBenefitUntil>colony(a).clock));assert(colony(a).workEarned>0);
  for(const [label,x] of [['Bakehouse',2],['Community Kitchen',5],['Food Stall',8]]){await open(label,x);const text=await page.locator('body').ariaSnapshot();assert(text.includes('Input units used:'));await shot(label.replaceAll(' ','-')+'-live');await close();assert.equal(await raw(),active);}await page.reload();await ready();assert.equal(await raw(),active);console.log('PASS',mode,'all sixty room labels, real Windmill supply, actual preparation/dining and exact reload');
  await page.keyboard.press('3');await page.mouse.click(...await point(1,15));const cut=await waitState(s=>lot(s,1,15)[3]===false),frozen=JSON.stringify(town(cut).industry),stock=JSON.stringify(town(cut).stock),earned=colony(cut).workEarned;await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+10);await btn('Ⅱ').click();const stopped=await raw(),s=JSON.parse(stopped);assert.equal(JSON.stringify(town(s).industry),frozen);assert.equal(JSON.stringify(town(s).stock),stock);assert.equal(colony(s).workEarned,earned);await page.reload();await ready();assert.equal(await raw(),stopped);assert.deepEqual(errors,[]);
  fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,releaseSha256,consumed,served,produced:town(a).produced.provisions,errors},null,2));console.log('PASS',mode,'disconnection freezes pay, supplies and servings; saved ledger/history remain exact');
 }catch(e){await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'')).slice(-6000));throw e;}finally{await browser.close();}
}})().catch(e=>{console.error(e);process.exitCode=1;});
