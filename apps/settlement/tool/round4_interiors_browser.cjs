const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');
const out=process.env.LANDMARKS_OUT||'/var/tmp/roag-round4/interiors';
const fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const releaseSha256=crypto.createHash('sha256').update(fs.readFileSync(path.join(__dirname,'../build/site/settlement/main.dart.js'))).digest('hex');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';
const sites=[['Pyramidal Hall',2,['Hall column','Town records','Portrait bust','Civic statue','Carved bust','Framed panel']],['Domed Pavilion',5,['Pavilion planting','Teapot','Display board','Round display','Display pointer','Patterned panel']],['Terraced Shrine',8,['Gathering bell','Shrine light']],['Fortified Gate',11,['Town sign','Courtyard light','Civic figurine','Stone basin','Low seat','Cushioned seat']],['Stone Retreat',14,['Cellar hatch','Quiet reading shelves','Serving bench','Storage bench','Slatted screen','Slatted partition']]];
(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])){
  const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(20000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'}),state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
  const town=s=>s.towns.find(t=>t.site===s.active),colony=s=>town(s).colony.colony,lot=(s,x,y)=>town(s).colony.lots[y*town(s).colony.width+x];
  const world=()=>page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
  async function point(x,y){const w=await world();return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
  async function ready(){await page.locator('#loading').waitFor({state:'detached',timeout:60000});const p=page.locator('flt-semantics-placeholder');if(await p.count())await p.press('Enter');await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});}
  async function select(name){for(let i=0;i<32;i++){const b=await btn(name).boundingBox();if(b&&b.y>300&&b.y+b.height<900){await page.mouse.click(b.x+b.width/2,b.y+b.height/2);return;}const w=await world();await page.mouse.move(w.x+w.width+160,650);await page.mouse.wheel(0,b&&b.y<300?-360:360);await page.waitForTimeout(100);}throw Error('Cannot reach '+name);}
  async function waitState(test){const until=Date.now()+60000;while(Date.now()<until){const s=await state();if(test(s))return s;const choices=btn(/^Choose /);if(await choices.count())await choices.first().click();await page.waitForTimeout(150);}throw Error('State wait timed out');}
  async function shot(name){await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
  try{
   console.log('Check',mode);await page.route('**/civic-landmark-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
   await page.goto(url+'civic-landmark-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),fixtures[mode]);await page.goto(url);await ready();
   const start=await state(),money=colony(start).money;
   for(const [label,x] of sites){await select(new RegExp('^'+label+' ·'));await page.mouse.click(...await point(x,16));await waitState(s=>lot(s,x,16)[6]!==null);}
   const built=await state(),key=lot(built,14,16)[7],landmarkIds=sites.map(([,x])=>lot(built,x,16)[7]);assert.equal(colony(built).money,money-(mode==='Survival'?46000:0));
   await page.keyboard.press('Control+z');await waitState(s=>lot(s,14,16)[6]===null);await page.keyboard.press('Control+y');await waitState(s=>lot(s,14,16)[7]===key);await shot('built-landmarks');
   await btn('4×').click();await waitState(s=>colony(s).residents.some(p=>p.heritage?.until>colony(s).clock));await btn('Ⅱ').click();const visiting=await state();
   const reward=colony(visiting).residents.filter(p=>p.heritage?.until>colony(visiting).clock);assert(reward.length);assert(reward.every(p=>p.heritage.strength===3));assert.equal(colony(visiting).workEarned,0);assert.equal(town(visiting).produced.wares,0);
   for(const [label,x,props] of sites){await page.mouse.click(...await point(x,16));await page.getByText(label+' interior',{exact:true}).waitFor();const text=await page.locator('body').ariaSnapshot();for(const prop of props)assert(text.includes(prop));await shot(label.replaceAll(' ','-'));await page.keyboard.press('Escape');await page.getByText(label+' interior',{exact:true}).waitFor({state:'detached'});assert.deepEqual(await state(),visiting);}
   console.log('PASS',mode,'five constructions, paid/free prices, history, interiors and actual fellowship');
   await btn('Inspect (I)').click();await page.keyboard.down('Alt');await page.mouse.click(...await point(2,16));await page.keyboard.up('Alt');await page.getByText(/Completed civic visits:/).waitFor();await shot('civic-inspector');await btn('Inspect (I)').click();assert.deepEqual(await state(),visiting);
   await page.reload();await ready();assert.deepEqual(await state(),visiting);
   await page.keyboard.press('3');await page.mouse.click(...await point(1,15));await waitState(s=>lot(s,1,15)[3]===false);const cut=await state();
   function uses(s){const records=colony(s).preparedness.conditions;assert(records);return landmarkIds.reduce((sum,id)=>sum+(records[id]?.uses||0),0);}assert(uses(cut)>0);
   await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+8);await btn('Ⅱ').click();const after=await state();assert.equal(uses(after),uses(cut));assert.deepEqual(errors,[]);
   fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,releaseSha256,rewardedResidents:reward.map(p=>p.name),heritageStrength:3,completedLandmarkVisitsBeforeCut:uses(cut),completedLandmarkVisitsAfterCut:uses(after),errors},null,2));console.log('PASS',mode,'inspector, exact reload and disconnection; no browser errors');
  }catch(e){await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'')).slice(-6000));throw e;}finally{await browser.close();}
 }
})().catch(e=>{console.error(e);process.exitCode=1;});
