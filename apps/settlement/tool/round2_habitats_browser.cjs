const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const out=process.env.ROUND2_OUT||'/tmp/roag-round2-habitats';
const fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';

(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])) {
  const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(18000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'});
  const state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
  const town=s=>s.towns.find(t=>t.site===s.active);
  const colony=s=>town(s).colony.colony;
  const lot=(s,x,y)=>town(s).colony.lots[y*town(s).colony.width+x];
  const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
  async function point(x,y) {const w=await world();return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
  async function choose() {
   const options=btn(/^Choose /);
   if(await options.count()) {await options.first().click();await options.first().waitFor({state:'detached'});}
  }
  async function ready() {
   await page.locator('#loading').waitFor({state:'detached',timeout:45000});
   const placeholder=page.locator('flt-semantics-placeholder');if(await placeholder.count())await placeholder.press('Enter');
   await choose();await btn(/^Region(?: ·|$)/).waitFor();await page.waitForTimeout(400);
  }
  await page.route('**/round2-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  async function load(save) {await page.goto(url+'round2-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),save);await page.goto(url);await ready();}
  async function hudTop() {const w=await world();await page.mouse.move(w.x+w.width+160,500);await page.mouse.wheel(0,-6000);await page.waitForTimeout(200);}
  async function select(name) {
   for(let i=0;i<20;i++) {
    const b=await btn(name).boundingBox();
    if(b&&b.y>300&&b.y+b.height<900){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}
    const w=await world();await page.mouse.move(w.x+w.width+160,650);await page.mouse.wheel(0,b&&b.y<300?-360:360);await page.waitForTimeout(100);
   }throw Error('Could not reach tool '+name);
  }
  async function waitState(predicate) {
   const until=Date.now()+40000;
   while(Date.now()<until) {await choose();const s=await state();if(predicate(s))return s;await page.waitForTimeout(150);}
   throw Error('Timed out waiting for actual simulation state');
  }
  async function shot(name) {await page.mouse.move(1310,930);await page.waitForTimeout(300);await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
  async function open(x,y,title) {
   await page.mouse.click(...await point(x,y));await page.getByText(title,{exact:true}).waitFor();
  }
  async function close(title,click=false) {
   if(click){const w=await world();await page.mouse.click(w.x+w.width/2,w.y+w.height/2);}
   else await page.keyboard.press('Escape');
   await page.getByText(title,{exact:true}).waitFor({state:'detached'});
  }
  function homeCell(s,id) {const w=town(s).colony,i=w.lots.findIndex(l=>l[5]===id);return [i%w.width,Math.floor(i/w.width)];}
  try {
   console.log('Check',mode);
   await load(fixtures['build-'+mode]);
   const initial=await state(),money=colony(initial).money;
   await select(/^Duck Pond ·/);await page.mouse.click(...await point(2,16));
   await page.waitForTimeout(250);assert.equal(lot(await state(),2,16)[6],null);assert.equal(colony(await state()).money,money);
   for(const [name,x,y] of [['Shade Grove',2,13],['Palm Grove',4,13],['Meadow',5,13],['Reed Garden',7,16],['Dry Garden',7,13],['Duck Pond',8,16],['Hippo Sanctuary',10,16]]) {
    await select(new RegExp('^'+name+' ·'));await page.mouse.click(...await point(x,y));await waitState(s=>lot(s,x,y)[6]!==null);
   }
   const built=await state(),pond=lot(built,8,16)[7],garden=lot(built,7,13)[7];
   assert.equal(colony(built).money,money-(mode==='Survival'?30500:0));
   await page.keyboard.press('Control+z');await waitState(s=>lot(s,10,16)[6]===null);
   await page.keyboard.press('Control+y');await waitState(s=>lot(s,10,16)[6]==='wetlandSanctuary');
   assert.equal(lot(await state(),7,13)[7],garden);
   await hudTop();await shot('built-habitats');
   const redone=await state();await page.reload();await ready();assert.deepEqual(await state(),redone);
   console.log('PASS seven actual construction tools, water requirement, Survival costs / free Creative, Undo/Redo and exact reload');
   await load(fixtures['lively-'+mode]);const lively=await state();
   assert(colony(lively).habitats.visits>0);assert(colony(lively).habitats.observed.length>0);
   assert(colony(lively).residents.some(p=>p.natureBenefitUntil>colony(lively).clock));
   for(const x of [8,10]) {const target=lot(lively,x,16)[7];assert(colony(lively).residents.some(p=>p.workId===target&&p.activity==='working'));}
   assert(town(lively).produced.provisions>0);
   await shot('living-town');
   await btn(/^Day \d+ ·/).click();await page.getByText(/completed nature visits/).waitFor();await shot('habitat-metrics');
   await btn('Back to settlement').click();assert.deepEqual(await state(),lively);
   // ordinary inspection presents the ecology, separate from full-size world sprites.
   await btn('Inspect (I)').click();await page.mouse.click(...await point(7,16));await page.getByText(/Habitat: .*connected plant forms/).waitFor();await shot('wet-garden-inspector');
   await btn('Inspect (I)').click();
   const people=fixtures['people-'+mode];
   for(const [kind,home] of Object.entries(people)) {
    await page.mouse.click(...await point(...homeCell(lively,home)));
    await page.getByText('Cottage interior',{exact:true}).waitFor();
    const person=colony(lively).residents.find(p=>p.id===home);
    assert((await page.locator('body').ariaSnapshot()).includes(person.name));
    if(['Hearthling','Reedkin','Ironbound'].includes(kind))await shot(kind.toLowerCase()+'-day-home');
    await close('Cottage interior');assert.deepEqual(await state(),lively);
   }
   await load(fixtures['night-'+mode]);const night=await state();
   await shot('sleeping-town');
   for(const [kind,home] of Object.entries(people)) {
    await page.mouse.click(...await point(...homeCell(night,home)));
    await page.getByText('Cottage interior',{exact:true}).waitFor();await page.getByText(/^Inside this house ·/).waitFor();
    await shot(kind.toLowerCase()+'-occupied-home');await close('Cottage interior',kind==='Hearthling');assert.deepEqual(await state(),night);
   }
   await page.mouse.click(...await point(...homeCell(night,people.Mossling)));
   await page.getByText('Cottage interior',{exact:true}).waitFor();
   await page.setViewportSize({width:800,height:640});await page.waitForTimeout(400);await shot('narrow-native-home');await close('Cottage interior');
   await page.setViewportSize({width:1320,height:940});
   console.log('PASS actual keepers / Provisions / completed nature rewards, metrics and inspector, all eight real new inhabitants by day and occupied native-scale homes at night, click/Escape return and narrow room');
   await load(fixtures['lively-'+mode]);await page.keyboard.press('3');await page.mouse.click(...await point(1,15));await waitState(s=>lot(s,1,15)[3]===false);
   const cut=await state(),earned=colony(cut).workEarned,provisions=town(cut).produced.provisions,visits=colony(cut).habitats.visits;
   await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+8);await btn('Ⅱ').click();
   assert.equal(colony(await state()).workEarned,earned);assert.equal(town(await state()).produced.provisions,provisions);assert.equal(colony(await state()).habitats.visits,visits);
   await shot('broken-road');console.log('PASS broken road stops keeper production and nature visits');
   assert.deepEqual(errors,[]);
   fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,errors,visibleAnimalForms:fixtures['visible-'+mode],people:Object.keys(people),natureVisits:colony(lively).habitats.visits,natureObserved:colony(lively).habitats.observed},null,2));
  }catch(error){await page.screenshot({path:path.join(out,mode+'-failed.png')}).catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,10000));throw error;}
  finally{await browser.close();}
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
