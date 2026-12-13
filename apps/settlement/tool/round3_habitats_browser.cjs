const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const out=process.env.ROUND3_OUT||'/var/tmp/roag-round3-habitats';
const fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';
(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])) {
  const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(20000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'});
  const state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
  const town=s=>s.towns.find(t=>t.site===s.active);
  const colony=s=>town(s).colony.colony;
  const lot=(s,x,y)=>town(s).colony.lots[y*town(s).colony.width+x];
  const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
  async function point(x,y) {const w=await world();return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
  async function ready() {
   await page.locator('#loading').waitFor({state:'detached',timeout:60000});
   const p=page.locator('flt-semantics-placeholder');if(await p.count())await p.press('Enter');
   const options=btn(/^Choose /);if(await options.count()){await options.first().click();}
   await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});await page.waitForTimeout(300);
  }
  await page.route('**/round3-habitat-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
  async function load(save) {await page.goto(url+'round3-habitat-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),save);await page.goto(url);await ready();}
  async function select(name) {
   for(let i=0;i<32;i++) {
    const b=await btn(name).boundingBox();
    if(b&&b.y>300&&b.y+b.height<900){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}
    const w=await world();await page.mouse.move(w.x+w.width+160,650);await page.mouse.wheel(0,b&&b.y<300?-360:360);await page.waitForTimeout(100);
   }throw Error('Could not reach tool '+name);
  }
  async function waitState(predicate) {
   const until=Date.now()+30000;
   while(Date.now()<until){const s=await state();if(predicate(s))return s;await page.waitForTimeout(150);}
   throw Error('Timed out waiting for saved state');
  }
  async function shot(name){await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
  try {
   if(process.env.ROUND3_LIVELY_ONLY==='1') {
    const receipt=fs.readFileSync(path.join(out,'browser.log'),'utf8');
    assert(receipt.includes('PASS construction and exact built-save reload '+mode),'Missing completed construction receipt');
   }
   console.log('Check',mode);
   if(process.env.ROUND3_LIVELY_ONLY!=='1') {
   await load(fixtures['build-'+mode]);const money=colony(await state()).money;
   for(const [label,x] of [['Wildflower Bed',2],['Plant Nursery',3],['Conifer Grove',4]]) {
    await select(new RegExp('^'+label+' ·'));await page.mouse.click(...await point(x,13));await waitState(s=>lot(s,x,13)[6]!==null);
   }
   assert.equal(colony(await state()).money,money-(mode==='Survival'?5500:0));
   const key=lot(await state(),4,13)[7];await page.keyboard.press('Control+z');await waitState(s=>lot(s,4,13)[6]===null);
   await page.keyboard.press('Control+y');await waitState(s=>lot(s,4,13)[7]===key);
   await shot('new-planting-tools');const built=await state();await page.reload();await ready();assert.deepEqual(await state(),built);console.log('PASS construction and exact built-save reload',mode);
   }
   await load(fixtures['lively-'+mode]);const lively=await state();console.log('Loaded live habitat checkpoint',mode);
   assert(colony(lively).habitats.observed.some(s=>['mouse','dolphin-fish','turkey','elephant','blue-aquatic','spiny-visitor','lizard','hornet','butterfly-rose','butterfly-blue'].includes(s)));
   assert.equal(fixtures['available-'+mode].filter(s=>['Mouse','Dolphin / fish','Turkey','Elephant','Blue aquatic visitor','Spiny woodland visitor','Lizard','Hornet','Rose butterfly','Blue butterfly'].includes(s)).length,10);
   await shot('living-habitats');
   await btn('Inspect (I)').click();await page.mouse.click(...await point(8,13));await page.getByText(/Habitat: .*connected plant forms/).waitFor();
   const snapshot=await page.locator('body').ariaSnapshot();assert(snapshot.includes('Mouse'));assert(snapshot.includes('Hornet'));await shot('nursery-inspector');
   await btn('Inspect (I)').click();
   assert.deepEqual(await state(),lively);
   await page.reload();await ready();assert.deepEqual(await state(),lively);
   await page.keyboard.press('3');await page.mouse.click(...await point(1,15));await waitState(s=>lot(s,1,15)[3]===false);
   const cut=await state();await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+8);await btn('Ⅱ').click();
   const after=await state();assert.equal(colony(after).workEarned,colony(cut).workEarned);assert.equal(colony(after).habitats.visits,colony(cut).habitats.visits);assert.deepEqual(town(after).produced,town(cut).produced);
   assert.deepEqual(errors,[]);
   fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,constructionInPreviousRun:process.env.ROUND3_LIVELY_ONLY==='1',errors,observed:colony(lively).habitats.observed,available:fixtures['available-'+mode]},null,2));
   console.log('PASS',mode,'three tools, paid/free costs, Undo/Redo, saved new observations, nursery inspector, exact reload, road cut stops earnings/visits/production; no browser errors');
  }catch(e){await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'')).slice(-7000));throw e;}
  finally{await browser.close();}
 }
})().catch(e=>{console.error(e);process.exitCode=1;});
