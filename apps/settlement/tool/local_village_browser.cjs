const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const out=process.env.LOCAL_VILLAGE_OUT||'/tmp/roag-local-villages';
const fixture=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';

function town(save) {return save.towns.find(t=>t.site===save.active);}
function village(save) {return save.frontier.finds.find(f=>f.local).local;}
function origin(world) {return [Math.min(0,...world.expansion.parcels.map(p=>p.start)),Math.min(0,...world.expansion.parcels.map(p=>p.top))];}
function lot(save,x,y) {const w=town(save).colony,[left,top]=origin(w);return w.lots[(y-top)*w.width+x-left];}
function home(save,id) {const w=town(save).colony,[left,top]=origin(w),i=w.lots.findIndex(l=>l[5]===id);return [left+i%w.width,top+Math.floor(i/w.width)];}
function connected(save,target) {
 const w=town(save).colony,[left,top]=origin(w),queue=[[0,15]],seen=new Set();
 while(queue.length) {
  const [x,y]=queue.shift(),key=x+','+y;
  if(x<left||x>=left+w.width||y<top||y>=top+w.height||seen.has(key)||!lot(save,x,y)[3])continue;
  if(x===target[0]&&y===target[1])return true;
  seen.add(key);queue.push([x+1,y],[x-1,y],[x,y+1],[x,y-1]);
 }return false;
}

(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative','gallery'])) {
  const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(18000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'});
  const state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
  const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
  const interior=()=>page.getByText(/(?:Cottage|House) interior$/);
  async function ready(pending=false) {
   await page.locator('#loading').waitFor({state:'detached',timeout:45000});
   const placeholder=page.locator('flt-semantics-placeholder');if(await placeholder.count())await placeholder.press('Enter');
   if(pending) {await btn(/^Choose /).first().click();await btn(/^Choose /).first().waitFor({state:'detached'});}
   await btn(/^Region(?: ·|$)/).waitFor();
  }
  await page.route('**/village-fixture',route=>route.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  async function load(save) {await page.goto(url+'village-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),save);await page.goto(url);await ready(!!JSON.parse(save).discoveries.pending);}
  async function view() {
   await btn(/^Frontier finds/).click();
   const target=btn('View village').first(),b=await target.boundingBox();
   if(b.y>800){await page.mouse.move(740,580);await page.mouse.wheel(0,450);await page.waitForTimeout(150);}
   await target.click();await page.getByText('Frontier discoveries',{exact:true}).waitFor({state:'detached'});
  }
  async function at(x,y,root) {const w=await world();return [w.x+w.width/2+(x-root[0])*48,w.y+w.height/2+(y-root[1])*48];}
  async function shot(name) {await page.mouse.move(1310,930);await page.waitForTimeout(250);await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
  try {
   console.log('Check',mode);
   if(mode==='gallery') {
    for(let i=0;i<fixture.gallery.length;i++) {
     await load(fixture.gallery[i].save);await view();await shot('layout-'+(i+1));
     assert.equal((await state()).towns.length,1);
     console.log('PASS layout',fixture.gallery[i].layout);
    }
    assert.deepEqual(errors,[]);continue;
   }
   await load(fixture['before-'+mode]);
   const before=await state(),money=town(before).colony.colony.money;
   await btn('Expand land').click();await btn(/^Unlock land ·/).click();
   await shot('parcel-reveal');
   await btn('Continue building').waitFor({state:'detached'});
   const purchased=await state();assert.equal(purchased.active,before.active);assert.equal(purchased.towns.length,1);
   assert.equal(town(purchased).colony.colony.money,money-(mode==='Survival'?40000:0));
   assert(village(purchased).homes.every(id=>town(purchased).colony.colony.residents.some(r=>r.id===id)));
   const old=town(before).colony,next=town(purchased).colony;
   for(let y=0;y<old.height;y++)for(let x=0;x<old.width;x++)assert.deepEqual(next.lots[y*next.width+x],old.lots[y*old.width+x]);
   await shot('purchased-local');
   console.log('PASS paid/free land purchase creates local houses and residents; original town tiles remain');
   await load(fixture[mode].save);const isolated=await state(),v=village(isolated);
   assert(!connected(isolated,v.root));assert.equal(isolated.towns.length,1);
   assert(v.homes.some(id=>town(isolated).colony.colony.residents.find(r=>r.id===id).workedSeconds>0));
   await view();await shot('isolated-village');
   const houseId=v.homes[0],person=town(isolated).colony.colony.residents.find(r=>r.id===houseId);
   await page.mouse.click(...await at(...home(isolated,houseId),v.root));await interior().waitFor();
   await page.getByText(new RegExp(person.name+' · ')).waitFor();await page.waitForTimeout(1300);await shot('local-house');
   await page.keyboard.press('Escape');assert.deepEqual(await state(),isolated);
   await page.keyboard.press('2');
   const buildMoney=town(await state()).colony.colony.money;
   const newRoad=fixture[mode].connection.filter(([x,y])=>!lot(isolated,x,y)[3]);
   for(const [x,y]of newRoad) {
    await page.mouse.click(...await at(x,y,v.root));
    await page.waitForFunction(([x,y])=>{const r=JSON.parse(window.settlementPlatform.load()),w=r.towns.find(t=>t.site===r.active).colony;return w.lots[y*w.width+x][3];},[x,y]);
   }
   const joined=await state();assert(connected(joined,v.root));
   assert.equal(town(joined).colony.colony.money,buildMoney);
   assert.equal(village(joined).managed,false,'Connecting a road should not take over village construction');
   await shot('connected-village');
   await btn(/^Frontier finds/).click();await btn('Meet village').click();await btn('View village').click();
   assert.equal((await state()).active,'site-00');assert.equal((await state()).towns.length,1);
   const localHomes=v.homes;
   await btn('4×').click();
   await page.waitForFunction(ids=>{const r=JSON.parse(window.settlementPlatform.load()),c=r.towns[0].colony;return c.colony.residents.some(p=>ids.includes(p.id)&&p.workId&&p.x<40&&p.workedSeconds>0&&c.lots.find(l=>l[7]===p.workId)?.[6]==='workshop');},localHomes,{timeout:45000});
   await btn('Ⅱ').click();
   const moving=await state(),commuter=town(moving).colony.colony.residents.find(p=>localHomes.includes(p.id)&&p.workId&&p.x<40&&town(moving).colony.lots.find(l=>l[7]===p.workId)?.[6]==='workshop');
   assert(commuter);await shot('shared-road-travel');
   await page.mouse.click(...await at(...home(moving,commuter.id),v.root));await interior().waitFor();
   await page.getByText(new RegExp(commuter.name+' · ')).waitFor();await page.waitForTimeout(1000);await shot('commuter-house');
   await btn('Find resident').click();await page.getByText(new RegExp(commuter.name+' · ')).waitFor();await shot('commuter-at-work');
   await page.keyboard.press('Escape');
   const checkpoint=await state();await page.reload();await ready();assert.deepEqual(await state(),checkpoint);
   await view();
   await page.mouse.click(...await at(...home(checkpoint,houseId),v.root));await interior().waitFor();
   await page.setViewportSize({width:800,height:640});await page.waitForTimeout(1200);await shot('narrow-house');
   await page.keyboard.press('Escape');assert.equal(await interior().count(),0);
   await page.setViewportSize({width:1320,height:940});
   await load(fixture['pair-'+mode]);
   const pair=await state(),villages=pair.frontier.finds.filter(f=>f.local).map(f=>f.local);
   assert.equal(pair.towns.length,1);assert.equal(villages.length,2);
   assert(villages.every(v=>connected(pair,v.root)));
   assert.equal(new Set(villages.flatMap(v=>v.homes)).size,villages.reduce((n,v)=>n+v.homes.length,0));
   await view();await btn('Zoom out (−)').click();await btn('Zoom out (−)').click();
   const canvas=await world(),cx=canvas.x+canvas.width/2,cy=canvas.y+canvas.height/2;
   const mid=[(villages[0].root[0]+villages[1].root[0])/2,(villages[0].root[1]+villages[1].root[1])/2];
   await page.keyboard.down('Space');await page.mouse.move(cx,cy);await page.mouse.down();
   await page.mouse.move(cx+(villages[0].root[0]-mid[0])*24,cy+(villages[0].root[1]-mid[1])*24,{steps:8});
   await page.mouse.up();await page.keyboard.up('Space');await shot('two-connected-villages');
   console.log('PASS autonomous work before connection, click actual village house, build real connection, commute into original town, find actor, exact reload narrow interior and two connected discovered villages');
   assert.deepEqual(errors,[]);
  }catch(error){await page.screenshot({path:path.join(out,mode+'-failed.png')}).catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,12000));throw error;}
  finally{await browser.close();}
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
