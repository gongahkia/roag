const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const out=process.env.FERRY_OUT||'/tmp/roag-round2-ferries';
const fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';

(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])) {
  const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(18000);
  const monitor=setInterval(()=>page.screenshot({path:path.join(out,mode+'-current.png')}).catch(()=>{}),5000);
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
  async function ready(preserve=false) {
   await page.locator('#loading').waitFor({state:'detached',timeout:45000});
   const placeholder=page.locator('flt-semantics-placeholder');if(await placeholder.count())await placeholder.press('Enter');
   if(preserve)await btn(/^Choose /).first().waitFor();else {await choose();await btn(/^Region(?: ·|$)/).waitFor();}await page.getByText('Opening the landscape…',{exact:true}).waitFor({state:'detached',timeout:45000});await page.getByRole('group',{name:'Settlement world',exact:true}).waitFor();await page.waitForTimeout(400);
  }
  await page.route('**/round2-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  async function load(save,preserve=false) {await page.goto(url+'round2-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),save);await page.goto(url);await ready(preserve);}
  async function hudTop() {const w=await world();await page.mouse.move(w.x+w.width+160,500);await page.mouse.wheel(0,-20000);await page.waitForTimeout(200);}
  async function select(name) {
   for(let i=0;i<45;i++) {
    const b=await btn(name).boundingBox({timeout:500}).catch(()=>null);
    if(b&&b.y+b.height/2>300&&b.y+b.height/2<page.viewportSize().height-12){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}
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
  async function dialogClick(control) {
   for(let i=0;i<30;i++) {const b=await control.boundingBox();if(b&&b.y>100&&b.y+b.height<835){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}await page.mouse.move(745,500);await page.mouse.wheel(0,b&&b.y<100?-230:230);await page.waitForTimeout(100);}throw Error('Dialog control is outside the viewport');
  }
  const centre=async()=>{const w=await world();return [w.x+w.width/2,w.y+w.height/2];};
  try {
   console.log('Check',mode);
   if(process.env.FERRY_COAST_ONLY) {
    await load(fixtures['coast-'+mode]);assert.equal(town(await state()).colony.generation.preset,'saltCoast');await shot('coastline-variants');assert.deepEqual(errors,[]);fs.writeFileSync(path.join(out,mode+'-coast-browser.json'),JSON.stringify({mode,passed:true,preset:'saltCoast',errors},null,2));console.log('PASS actual ocean shore variants');continue;
   }
   if(!process.env.FERRY_SKIP_BUILD) {
   await load(fixtures['build-'+mode]);console.log('Loaded build');const initial=await state(),money=colony(initial).money;
   await select(/^Ferry Landing ·/);console.log('Selected landing');await page.mouse.click(...await point(5,14));await waitState(s=>lot(s,5,14)[6]==='ferryLanding');
   await page.mouse.click(...await point(10,14));await waitState(s=>lot(s,10,14)[6]==='ferryLanding');
   assert.equal(colony(await state()).money,money-(mode==='Survival'?24000:0));assert.equal(lot(await state(),10,15)[3],true);
   await page.keyboard.press('Control+z');await waitState(s=>lot(s,10,14)[6]===null);assert.equal(lot(await state(),10,15)[3],false);
   await page.keyboard.press('Control+y');await waitState(s=>lot(s,10,14)[6]==='ferryLanding');
   await hudTop();await btn('Ferries').click();await btn('Connect landings').click();await btn('View ferry deck').waitFor();
   assert.equal(colony(await state()).ferries.routes.length,1);await shot('configured-route');
   await btn('Pause departures').click();assert.equal(colony(await state()).ferries.routes[0].paused,true);
   await dialogClick(btn('Resume departures'));assert.equal(colony(await state()).ferries.routes[0].paused,false);
   await btn('Back to town').click();const built=await state();await page.reload();await ready();assert.deepEqual(await state(),built);
   await open(5,14,'Ferry Landing interior');await shot('landing-room');await close('Ferry Landing interior',true);
   console.log('PASS paid/free landing construction, remote road apron, Undo/Redo, pairing, pause/resume and exact reload');
   }
   await load(fixtures['sailing-'+mode]);let sailing=await state();const f=colony(sailing).ferries.routes[0];assert.equal(f.passengers.length,2);
   await shot('actual-crossing');const boat=fixtures['boat-'+mode];await open(boat[0],boat[1],'Passenger ferry deck');
   const aria=await page.locator('body').ariaSnapshot();for(const name of fixtures['riders-'+mode])assert(aria.includes(name));
   await shot('occupied-deck');await close('Passenger ferry deck');assert.deepEqual(await state(),sailing);
   await open(boat[0],boat[1],'Passenger ferry deck');await close('Passenger ferry deck',true);assert.deepEqual(await state(),sailing);
   await page.reload();await ready();assert.deepEqual(await state(),sailing);
   await btn('Ferries').click();await shot('live-manifest');await dialogClick(btn('View ferry deck'));await page.getByText('Passenger ferry deck',{exact:true}).waitFor();
   await page.setViewportSize({width:800,height:640});await shot('narrow-deck');await close('Passenger ferry deck');await page.setViewportSize({width:1320,height:940});
   console.log('PASS real two-person manifest, boat hit testing, native occupied deck, click/Escape, narrow view and in-flight reload');
   await load(fixtures['blocked-'+mode]);await btn('Ferries').click();await dialogClick(btn('Return to departure landing'));assert.equal(colony(await state()).ferries.routes[0].returning,true);
   await shot('return-control');await btn('Back to town').click();await btn('4×').click();
   await waitState(s=>!colony(s).ferries.routes[0].underway);await btn('Ⅱ').click();
   const returned=await state(),rf=colony(returned).ferries.routes[0];assert.equal(rf.passengers.length,0);assert.equal(rf.delivered,0);assert.equal(colony(returned).residents.length,4);
   assert(colony(returned).residents.every(p=>p.ferryRide===undefined));await shot('returned-passengers');
   console.log('PASS actual return voyage unloads passengers, preserves identities and awards no delivery');
   await load(fixtures['working-'+mode]);const working=await state();assert(colony(working).ferries.routes[0].delivered>0);assert(colony(working).workEarned>0);
   await shot('connected-town');await open(13,14,'Farm work shed interior');await shot('remote-work');await close('Farm work shed interior');
   await load(fixtures['coast-'+mode]);assert.equal(town(await state()).colony.generation.preset,'saltCoast');await shot('coastline-variants');
   assert.deepEqual(errors,[]);fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,errors,passengers:fixtures['riders-'+mode],delivered:colony(working).ferries.routes[0].delivered,workEarned:colony(working).workEarned},null,2));
   console.log('PASS real remote work, coast rendering and no browser/asset errors');
  }catch(error){await page.screenshot({path:path.join(out,mode+'-failed.png')}).catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,12000));throw error;}
  finally{clearInterval(monitor);await browser.close();}
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
