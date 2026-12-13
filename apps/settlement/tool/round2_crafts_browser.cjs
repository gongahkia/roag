const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const out=process.env.ROUND2_OUT||'/tmp/roag-round2-crafts';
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
   const before=await state(),money=colony(before).money;
   await select(/^Weaver’s House ·/);await page.mouse.click(...await point(2,16));
   await waitState(s=>lot(s,2,16)[6]==='weaver');
   await select(/^Carpenter’s Shop ·/);await page.mouse.click(...await point(5,16));
   await waitState(s=>lot(s,5,16)[6]==='carpenter');
   let built=await state();const weaver=lot(built,2,16)[7],carpenter=lot(built,5,16)[7];
   assert.equal(colony(built).money,money-(mode==='Survival'?34000:0));
   await page.keyboard.press('Control+z');await waitState(s=>lot(s,5,16)[6]===null);
   assert.equal(lot(await state(),2,16)[7],weaver);
   await page.keyboard.press('Control+y');await waitState(s=>lot(s,5,16)[7]===carpenter);
   await hudTop();await shot('craft-street');
   console.log('PASS actual craft construction, paid/free modes and charged Undo/Redo');
   await btn('4×').click();
   await waitState(s=>town(s).produced.wares>0&&[weaver,carpenter].every(id=>colony(s).residents.some(p=>p.workId===id&&p.activity==='working')));
   await choose();await btn('Ⅱ').click();
   const working=await state();assert(colony(working).workEarned>0);assert(town(working).produced.wares>0);
   await open(2,16,'Weaver’s House interior');
   const worker=colony(working).residents.find(p=>p.workId===weaver&&p.activity==='working'&&p.cell[0]===2&&p.cell[1]===15&&!p.route.length&&!p.sheltered);
   await page.getByText(new RegExp((worker?'1':'0')+'/1 working · 0 visitors here')).waitFor();
   if(worker) assert((await page.locator('body').ariaSnapshot()).includes(worker.name));
   else await page.getByText(/No one is inside right now/).waitFor();
   await shot('built-weaver-room');await close('Weaver’s House interior',true);assert.deepEqual(await state(),working);
   await open(5,16,'Carpenter’s Shop interior');await shot('built-carpenter-room');await close('Carpenter’s Shop interior');assert.deepEqual(await state(),working);
   await page.reload();await ready();assert.deepEqual(await state(),working);
   await page.keyboard.press('3');await page.mouse.click(...await point(1,15));
   await waitState(s=>lot(s,1,15)[3]===false);
   const cut=await state(),earnings=colony(cut).workEarned,wares=town(cut).produced.wares;
   await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+8);await btn('Ⅱ').click();
   assert.equal(colony(await state()).workEarned,earnings);assert.equal(town(await state()).produced.wares,wares);
   await page.keyboard.press('2');await open(2,16,'Weaver’s House interior');
   await page.getByText(/No one is inside right now/).waitFor();await shot('disconnected-weaver');await close('Weaver’s House interior');
   console.log('PASS real work and wares, actual worker indoors, click/Escape return, exact reload and broken-road production stop');
   await load(fixtures['lively-'+mode]);const lively=await state();
   await shot('lively-street');
   for(const [x,title,label] of [[2,'Weaver’s House interior','live-weaver'],[5,'Carpenter’s Shop interior','live-carpenter']]) {
    const id=lot(lively,x,16)[7],person=colony(lively).residents.find(p=>p.workId===id&&p.activity==='working');
    assert(person);await open(x,16,title);await page.getByText(/1\/1 working · 0 visitors here/).waitFor();
    assert((await page.locator('body').ariaSnapshot()).includes(person.name));
    await shot(label);await close(title);assert.deepEqual(await state(),lively);
   }
   await open(8,16,'Inn interior');await page.getByText(/1\/1 working · 3 visitors here/).waitFor();
   const innId=lot(lively,8,16)[7],guests=colony(lively).residents.filter(p=>p.activity==='socialising'&&p.destination===innId);
   assert.equal(guests.length,3);const snapshot=await page.locator('body').ariaSnapshot();assert(guests.every(g=>snapshot.includes(g.name)));
   await shot('live-inn');await close('Inn interior');assert.deepEqual(await state(),lively);
   await open(10,16,'Farm work shed interior');await shot('farm-shed');await close('Farm work shed interior');
   for(let i=0;i<3;i++) {
    const id=fixtures['home-layouts-'+mode][i],cell=homeCell(lively,id);
    await page.mouse.click(...await point(...cell));await page.getByText(/^Cottage interior$/).waitFor();
    await shot('home-layout-'+(i+1));await close('Cottage interior');assert.deepEqual(await state(),lively);
   }
   await open(8,16,'Inn interior');await page.setViewportSize({width:800,height:640});await page.waitForTimeout(500);await shot('narrow-inn');await close('Inn interior');
   await page.setViewportSize({width:1320,height:940});
   await load(fixtures['mineral-'+mode].save);const cave=await state(),cell=fixtures['mineral-'+mode].cell;
   await open(...cell,'Mineral Works interior');await shot('mineral-works');await close('Mineral Works interior');assert.deepEqual(await state(),cave);
   console.log('PASS actual workers in both craft rooms, Inn worker and three actual visitors, Farm shed, all three stable home layouts, narrow native room and occupied Mineral Works');
   assert.deepEqual(errors,[]);
  }catch(error){await page.screenshot({path:path.join(out,mode+'-failed.png')}).catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,12000));throw error;}
  finally{await browser.close();}
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
