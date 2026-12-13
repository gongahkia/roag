const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const out=process.env.CIVIC_OUT||'/tmp/roag-round2-civic';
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
  async function ready(preserve=false) {
   await page.locator('#loading').waitFor({state:'detached',timeout:45000});
   const placeholder=page.locator('flt-semantics-placeholder');if(await placeholder.count())await placeholder.press('Enter');
   if(preserve)await btn(/^Choose /).first().waitFor();else {await choose();await btn(/^Region(?: ·|$)/).waitFor();}await page.waitForTimeout(400);
  }
  await page.route('**/round2-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  async function load(save,preserve=false) {await page.goto(url+'round2-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),save);await page.goto(url);await ready(preserve);}
  async function hudTop() {const w=await world();await page.mouse.move(w.x+w.width+160,500);await page.mouse.wheel(0,-20000);await page.waitForTimeout(200);}
  async function select(name) {
   for(let i=0;i<45;i++) {
    const b=await btn(name).boundingBox();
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
   if(!process.env.CIVIC_SKIP_BUILD) {
   if(mode==='Survival') {
    await load(fixtures.charter,true);const before=await state();
    assert.equal(await btn('Choose later').count(),0);assert.equal(await btn(/^Choose /).count(),3);
    await page.keyboard.press('Escape');assert.equal(await btn(/^Choose /).count(),3);
    await shot('new-charter-cards');await btn(/^Choose Scribes/).click();await btn(/^Choose /).first().waitFor({state:'detached'});
    const selected=await state();assert(selected.discoveries.selected.includes('discovery-archive-v1'));assert.equal(colony(selected).money,colony(before).money);
    assert.equal(selected.discoveries.pending,null);await page.reload();await ready();assert.deepEqual(await state(),selected);
    console.log('PASS native charter cards, mandatory choice, persistent selection and no coin award');
   }
   await load(fixtures['build-'+mode]);const before=await state(),money=colony(before).money;
   for(const [name,x,y,expected] of [['Gabled Cottage',2,14,'home'],['Courtyard House',4,14,'home'],['Archive',4,16,'archive'],['Civic Palace',6,16,'civicPalace'],['Forum',2,16,'forum'],['Ancient Column',2,13,'ancientColumn'],['Ceremonial Gate',4,13,'ceremonialGate'],['Memorial Garden',10,13,'memorial']]) {
    console.log('Build',name);await select(new RegExp('^'+name+' ·'));await page.mouse.click(...await point(x,y));await waitState(s=>expected==='home'?lot(s,x,y)[5]!==null:lot(s,x,y)[6]===expected);
   }
   let built=await state();assert.equal(colony(built).money,money-(mode==='Survival'?76000:0));
   const memorial=lot(built,10,13)[7];await page.keyboard.press('Control+z');await waitState(s=>lot(s,10,13)[6]===null);
   await page.keyboard.press('Control+y');await waitState(s=>lot(s,10,13)[7]===memorial);
   await hudTop();await shot('constructed-civic-street');
   built=await state();await page.reload();await ready();assert.deepEqual(await state(),built);
   await open(4,16,'Archive interior');await page.getByText(/0.1 working · 0 visitors here/).waitFor();await shot('empty-archive');await close('Archive interior');
   console.log('PASS eight real construction tools, native house variants, Survival prices / free Creative, Undo/Redo and exact reload');
   }
   await load(fixtures['lively-'+mode]);const lively=await state(),archive=lot(lively,4,16)[7],palace=lot(lively,6,16)[7];
   assert(colony(lively).preparedness.conditions[archive].productive>=30);
   assert(colony(lively).residents.some(p=>p.heritage?.strength===6&&p.heritage.until>colony(lively).clock));
   await shot('living-civic-town');
   await btn('Inspect (I)').click();await page.keyboard.down('Alt');await page.mouse.click(...await point(4,16));await page.keyboard.up('Alt');await page.getByText(/Archive research: .*actual work seconds/).waitFor();await shot('archive-research-inspector');await btn('Inspect (I)').click();
   for(const [x,title,label] of [[4,'Archive interior','live-archive'],[6,'Civic Palace interior','live-palace'],[2,'Forum interior','live-forum'],[8,'Chapel interior','chapel'],[10,'Domed Sanctuary interior','domed-sanctuary'],[12,'Stepped Shrine interior','stepped-shrine'],[14,'Tiered Shrine interior','tiered-shrine'],[16,'Citadel Hall interior','citadel-hall']]) {
    if(x===4)await load(fixtures['archive-work-'+mode]);
    await open(x,16,title);
    if(x===4||x===6) {const snapshot=await state(),target=x===4?archive:palace,p=colony(snapshot).residents.find(p=>p.activity==='working'&&p.workId===target);assert(p);assert((await page.locator('body').ariaSnapshot()).includes(p.name));await page.getByText(/^1.1 working/).waitFor();}
    const paused=await state();await shot(label);await close(title,x===2);assert.deepEqual(await state(),paused);
    if(x===4)await load(fixtures['lively-'+mode]);
   }
   await btn(/^Day [0-9]+ ·/).click();await page.getByText(/connected civic sites/).waitFor();await shot('civic-metrics');await btn('Back to settlement').click();
   await load(fixtures['night-'+mode]);const night=await state();await shot('sleeping-civic-town');
   for(const [cell,title,label] of [[[2,14],'Gabled Cottage interior','gabled-home'],[[3,14],'Courtyard House interior','courtyard-home']]) {
    await open(...cell,title);await page.getByText(/^Inside this house ·/).waitFor();await shot(label);await close(title);assert.deepEqual(await state(),night);
   }
   await open(2,14,'Gabled Cottage interior');await page.setViewportSize({width:800,height:640});await page.waitForTimeout(400);await shot('narrow-native-house');await close('Gabled Cottage interior');await page.setViewportSize({width:1320,height:940});
   console.log('PASS actual research and fellowship, occupied civic interiors with full-cell props, new house occupancy, click/Escape return and narrow view');
   await load(fixtures['ruins-'+mode]);let ruins=await state();const cell=fixtures['ruin-cell-'+mode],original=colony(ruins).money,reward=fixtures['ruin-reward-'+mode];
   await btn(/^Frontier finds/).click();await page.getByText(/Buried archive ·/).waitFor();await shot('themed-discovery');
   await dialogClick(btn('Show on map').first());await shot('buried-archive-marker');
   await page.mouse.click(...await centre());await page.getByText('Frontier discoveries',{exact:true}).waitFor();
   await dialogClick(btn('Explore ruins'));await waitState(s=>s.frontier.finds.find(f=>f.kind==='ruins').claimedAt!==undefined);
   assert.equal(colony(await state()).money,original+reward);assert.equal(await btn('Explore ruins').count(),0);
   await dialogClick(btn('Restore heritage site'));await waitState(s=>lot(s,...cell)[6]==='archive');
   assert.equal(colony(await state()).money,original+reward-(mode==='Survival'?16000:0));
   const restored=lot(await state(),...cell)[7];await page.getByText('Restored · civic site on the town map',{exact:true}).waitFor();await shot('restored-discovery');
   await btn('Back to town').click();await shot('restored-archive-world');
   await page.mouse.click(...await centre());await page.getByText('Archive interior',{exact:true}).waitFor();await page.getByText(/0.1 working · 0 visitors here/).waitFor();await shot('restored-archive-room');await close('Archive interior');
   await page.keyboard.press('Control+z');await waitState(s=>lot(s,...cell)[6]===null);assert((await state()).frontier.finds.find(f=>f.kind==='ruins').claimedAt!==undefined);
   await page.keyboard.press('Control+y');await waitState(s=>lot(s,...cell)[7]===restored);
   const resume=await state();await page.reload();await ready();assert.deepEqual(await state(),resume);
   await btn(/^Frontier finds/).click();assert.equal(await btn('Explore ruins').count(),0);assert.equal(await btn('Restore heritage site').count(),0);await btn('Back to town').click();
   console.log('PASS themed native marker, one-off exploration reward, real paid/free Archive restoration, empty room, ordinary Undo/Redo and saved outcome without reward replay');
   await load(fixtures['lively-'+mode]);await page.keyboard.press('3');await page.mouse.click(...await point(1,15));await waitState(s=>lot(s,1,15)[3]===false);
   const cut=await state(),earned=colony(cut).workEarned,uses=Object.entries(colony(cut).preparedness.conditions).filter(([id])=>id===archive||id===palace).reduce((n,[,v])=>n+v.uses,0);
   await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+8);await btn('Ⅱ').click();const disconnected=await state();
   assert.equal(colony(disconnected).workEarned,earned);assert.equal(Object.entries(colony(disconnected).preparedness.conditions).filter(([id])=>id===archive||id===palace).reduce((n,[,v])=>n+v.uses,0),uses);
   await shot('broken-road');assert.deepEqual(errors,[]);
   fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,errors,researchSeconds:colony(lively).preparedness.conditions[archive].productive,heritageReward:6,restoredSite:restored,explorationReward:reward},null,2));
   console.log('PASS broken road stops work and visits; no browser/asset errors');
  }catch(error){await page.screenshot({path:path.join(out,mode+'-failed.png')}).catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,12000));throw error;}
  finally{await browser.close();}
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
