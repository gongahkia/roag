const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');
const out = process.env.FRONTIER_OUT || '/tmp/roag-frontier-visual';
const fixtures = JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const url = process.env.SETTLEMENT_URL || 'http://127.0.0.1:37612/roag/settlement/';

(async () => {
 for (const mode of (process.argv.slice(2).length ? process.argv.slice(2) : ['choice','Survival','Creative'])) {
  const browser = await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page = await browser.newPage({viewport:{width:1320,height:940}});
  page.setDefaultTimeout(18000);
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('response',r=>{if(r.status()>=400) errors.push([r.status(),r.url()]);});
  const btn = name => page.getByRole('button',{name,exact:typeof name==='string'});
  const state = () => page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
  async function ready(choice=false) {
   await page.locator('#loading').waitFor({state:'detached',timeout:45000});
   const placeholder=page.locator('flt-semantics-placeholder');
   if(await placeholder.count()) await placeholder.press('Enter');
   if(choice) await btn(/^Choose /).first().waitFor();
   else await btn(/^Region(?: ·|$)/).waitFor();
  }
  await page.route('**/frontier-fixture',route=>route.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  async function load(save,choose=false) {
   await page.goto(url+'frontier-fixture');
   await page.evaluate(s=>window.settlementPlatform.save(s),save);
   await page.goto(url);
   const pending=JSON.parse(save).discoveries.pending;
   await ready(choose || !!pending);
   if(pending && !choose) { await btn(/^Choose /).first().click(); await btn(/^Choose /).first().waitFor({state:'detached'}); }
  }
  const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
  async function point(x,y) {
   const w=await world();
   return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];
  }
  async function screenshot(name) { await page.mouse.move(1310,930);await page.waitForTimeout(250);await page.screenshot({path:path.join(out,mode+'-'+name+'.png')}); }
  async function clickInDialog(locator) {
   for(let i=0;i<20;i++) {
    const b=await locator.boundingBox();
    if(b && b.y>100 && b.y+b.height<820) {await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}
    await page.mouse.move(740,500);await page.mouse.wheel(0,b&&b.y<100?-240:240);await page.waitForTimeout(120);
   }
   throw Error('Dialog control is outside viewport');
  }
  function villageOf(r) {return r.frontier.finds.find(f=>f.local).local;}
  function homeCell(r,id) {
   const w=r.towns.find(t=>t.site===r.active).colony,i=w.lots.findIndex(l=>l[5]===id);
   const left=Math.min(0,...w.expansion.parcels.map(p=>p.start)),top=Math.min(0,...w.expansion.parcels.map(p=>p.top));
   return [left+i%w.width,top+Math.floor(i/w.width)];
  }
  async function atVillage(x,y,root) {const w=await world();return [w.x+w.width/2+(x-root[0])*48,w.y+w.height/2+(y-root[1])*48];}
  async function viewVillage() {await btn(/^Frontier finds/).click();await clickInDialog(btn('View village'));}
  async function takeover() {
   await load(fixtures['grown-'+mode]);
   const opening=await state(),v=villageOf(opening),ids=opening.towns[0].colony.colony.residents.map(r=>r.id);
   await viewVillage();
   await page.keyboard.press('3');await page.mouse.click(...await atVillage(...homeCell(opening,v.homes[0]),v.root));
   await page.waitForFunction(()=>JSON.parse(window.settlementPlatform.load()).frontier.finds.find(f=>f.local).local.managed);
   await page.keyboard.press('Control+z');
   await page.waitForFunction(id=>JSON.parse(window.settlementPlatform.load()).towns[0].colony.lots.some(l=>l[5]===id),v.homes[0]);
   const checkpoint=await state();assert.deepEqual(checkpoint.towns[0].colony.colony.residents.map(r=>r.id).sort(),ids.sort());
   assert(villageOf(checkpoint).managed);
   await page.reload();await ready();assert.deepEqual(await state(),checkpoint);
   console.log('PASS local village management and player Undo retain generated households and reload');
  }
  try {
   console.log('Check',mode);
   if(process.env.TAKEOVER_ONLY) {await takeover();assert.deepEqual(errors,[]);continue;}
   if(mode==='choice') {
    await load(fixtures.choice,true);
    const initial=await state();
    assert.equal(await btn('Choose later').count(),0);
    await screenshot('three-cards');
    await page.keyboard.press('Escape');await page.mouse.click(4,4);
    assert.equal(await btn(/^Choose /).count(),3);
    assert.deepEqual((await state()).discoveries.pending,initial.discoveries.pending);
    await page.reload();await ready(true);
    assert.deepEqual((await state()).discoveries.pending,initial.discoveries.pending);
    await btn(/^Choose /).first().click();await btn(/^Choose /).first().waitFor({state:'detached'});
    assert.equal((await state()).discoveries.pending,null);
    assert((await state()).discoveries.selected.includes(initial.discoveries.pending.choices[0]));
    assert.deepEqual(errors,[]);console.log('PASS mandatory choice: no Later, Escape/backdrop blocked, reload retains offer, actual choice saves');
    continue;
   }
   await load(fixtures['base-'+mode]);
   await screenshot('house-colours');
   const base=await state();
   const home=base.towns[0].colony.lots[14*40+5][5];
   const resident=base.towns[0].colony.colony.residents.find(p=>p.id===home);
   assert.equal(resident.activity,'working');
   await page.mouse.click(...await point(5,14));
   await page.getByText('Cottage interior',{exact:true}).waitFor();
   await page.getByText(resident.name+' · Working · Market',{exact:true}).waitFor();
   await page.getByText(new RegExp('In town at '+(resident.cell[0]+1)+', '+(resident.cell[1]+1))).waitFor();
   await page.waitForTimeout(1500);await screenshot('live-resident');
   await btn('Find resident').click();
   await page.getByText('Cottage interior',{exact:true}).waitFor({state:'detached'});
   await page.getByText(new RegExp(resident.name+' · ')).waitFor();
   assert.deepEqual(await state(),base);
   await screenshot('resident-located');
   await page.keyboard.press('Escape');await page.keyboard.press('h');
   await page.keyboard.press('3');await page.mouse.click(...await point(1,15));
   await btn('Expand land').click();
   const unlock=btn(/^Unlock land ·/);
   assert.equal(await unlock.isEnabled(),mode==='Creative');
   if(mode==='Survival') await page.getByText(/0\/8 connected improved tiles/).first().waitFor();
   await screenshot('local-gate');
   await btn('Keep building').click();
   await page.keyboard.press('9');await page.mouse.click(...await point(1,15));
   await btn(/^Region(?: ·|$)/).click();await btn('Uncharted site-01').click();
   const scout=btn(mode==='Survival'?/^Discover location · 10\.0 coins/:'Discover location · Free');
   assert(await scout.isEnabled());
   const money=(await state()).towns[0].colony.colony.money;
   await screenshot('exploration-price');await scout.click();
   assert.equal((await state()).towns[0].colony.colony.money,money-(mode==='Survival'?10000:0));
   await btn(/^Back to settlement/).click();
   await btn('Expand land').click();
   const landMoney=(await state()).towns[0].colony.colony.money;
   await unlock.click();await page.waitForTimeout(220);await screenshot('parcel-reveal');
   assert.equal((await state()).towns[0].colony.colony.money,landMoney-(mode==='Survival'?40000:0));
   assert.equal((await state()).frontier.finds.length,3);
   console.log('PASS live resident status and locate, varied houses, Survival gate, Creative bypass, paid/free scouting and parcel reveal');
   await load(fixtures['unconnected-'+mode]);await btn(/^Frontier finds/).click();
   for(const name of ['Explore ruins','Open treasure','Meet village']) assert.equal(await btn(name).isEnabled(),false);
   await screenshot('road-required');await btn('Back to town').click();
   await load(fixtures['connected-'+mode]);await btn(/^Frontier finds/).click();
   await clickInDialog(btn('Show on map').first());
   const w=await world();await page.mouse.move(1310,930);await page.waitForTimeout(150);
   await screenshot('native-ruins');
   await page.mouse.click(w.x+w.width/2,w.y+w.height/2);
   await page.getByText('Frontier discoveries',{exact:true}).waitFor();
   const before=(await state()).towns[0].colony.colony.money;
   await clickInDialog(btn('Explore ruins'));
   await clickInDialog(btn('Open treasure'));
   let after=await state();
   assert(after.frontier.finds.filter(f=>f.kind!=='village').every(f=>f.claimedAt!=null));
   assert(after.towns[0].colony.colony.money>before);assert.equal(after.towns[0].supplied.materials,2);
   assert.equal(await btn('Open treasure').count(),0);
   await clickInDialog(btn('Meet village'));
   after=await state();const village=villageOf(after);
   assert(village);assert.equal(after.towns.length,1);assert(village.homes.every(id=>after.towns[0].colony.colony.residents.some(r=>r.id===id)));
   await screenshot('met-village');
   await clickInDialog(btn('View village'));
   assert.equal((await state()).active,'site-00');await screenshot('living-village');
   const checkpoint=await state();await page.reload();await ready();assert.deepEqual(await state(),checkpoint);
   await takeover();
   await load(fixtures['grown-'+mode]);
   const grown=await state(),v=villageOf(grown);assert(v.homes.length>=5);
   await viewVillage();await screenshot('grown-village');
   await page.mouse.click(...await atVillage(...homeCell(grown,v.homes[0]),v.root));await page.getByText(/(?:Cottage|House) interior$/).waitFor();
   await page.setViewportSize({width:800,height:640});await page.waitForTimeout(1500);await screenshot('narrow-resident');
   await page.keyboard.press('Escape');assert.equal(await page.getByText(/(?:Cottage|House) interior$/).count(),0);
   assert.deepEqual(errors,[]);
   console.log('PASS road-gated finds, native marker click, once-only rewards, populated village, exact reload, natural growth and narrow interior');
  } catch(error) {
   await page.screenshot({path:path.join(out,mode+'-failed.png')}).catch(()=>{});
   console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,10000));
   throw error;
  } finally {await browser.close();}
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
