const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const {chromium}=require('playwright');
const crypto=require('node:crypto');
const releaseSha256=crypto.createHash('sha256').update(fs.readFileSync(path.join(__dirname,'../build/site/settlement/main.dart.js'))).digest('hex');
const out=process.env.PERFORMANCE_OUT||'/var/tmp/roag-round3-completion/performance';
const fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json')));
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37612/roag/settlement/';
(async()=>{
 for(const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative'])) {
  const f=fixtures[mode];assert(f,'Unknown player mode');
  const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
  const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(20000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
  const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'});
  const raw=()=>page.evaluate(()=>window.settlementPlatform.load());
  const colony=s=>s.towns.find(t=>t.site===s.active).colony.colony;
  const person=s=>colony(s).residents.find(p=>p.id===f.home);
  async function ready() {
   await page.locator('#loading').waitFor({state:'detached',timeout:60000});
   const placeholder=page.locator('flt-semantics-placeholder');if(await placeholder.count())await placeholder.press('Enter');
   await btn(/^Region(?: ·|$)/).waitFor({timeout:180000});
   for(let i=0;i<4;i++){const choices=btn(/^Choose /);if(!await choices.count())break;await choices.first().click();await page.waitForTimeout(100);}
  }
  async function open() {
   const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox(),[x,y]=f.cell;
   await page.mouse.click(w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48);
   await page.getByText(f.place+' interior',{exact:true}).waitFor();
  }
  async function close(){await page.keyboard.press('Escape');await page.getByText(f.place+' interior',{exact:true}).waitFor({state:'detached'});}
  async function shot(name){await page.screenshot({path:path.join(out,mode+'-'+name+'.png')});}
  try {
   console.log('Check',mode);
   await page.route('**/performance-fixture',r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
   await page.goto(url+'performance-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),f.save);await page.goto(url);await ready();
   const before=await raw(),worker=person(JSON.parse(before));
   assert.equal(worker.bodyId,f.body);assert.equal(worker.palette,f.palette);assert.equal(worker.name,f.name);assert.equal(worker.activity,'socialising');
   await shot('performing-street');await open();
   assert((await page.locator('body').ariaSnapshot()).includes(f.label),'Live worker must expose its stage stance');
   await shot('performing-room');await close();assert.equal(await raw(),before);
   console.log('PASS actual performing stance, identity, interior and exact paused state',mode);
   await page.reload();await ready();assert.equal(await raw(),before);await open();assert((await page.locator('body').ariaSnapshot()).includes(f.label));await close();
   console.log('PASS exact reload and stage stance restoration',mode);
   await btn('4×').click();
   let changed=false;const until=Date.now()+90000;
   while(Date.now()<until){const s=JSON.parse(await raw());if(person(s).activity!=='socialising'){changed=true;break;}await page.waitForTimeout(200);}
   assert(changed,'Worker must leave its actual Music Hall visit');await btn('Ⅱ').click();
   const after=JSON.parse(await raw()),p=person(after);assert.notEqual(p.activity,'socialising');assert.equal(p.bodyId,f.body);assert.equal(p.name,f.name);assert.equal(p.palette,f.palette);
   await open();assert(!(await page.locator('body').ariaSnapshot()).includes(f.label),'Old stage stance must not remain in a venue after departure');await shot('after-performance');await close();
   assert.deepEqual(errors,[]);
   fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,releaseSha256,home:f.home,body:f.body,palette:f.palette,pose:f.sprite,activityAfterWork:p.activity,errors},null,2));
   console.log('PASS',mode,'real stage stance, palette/identity, native street and room rendering, exact reload and return to ordinary activity; no browser errors');
  }catch(e){await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'')).slice(-5000));throw e;}
  finally{await browser.close();}
 }
})().catch(e=>{console.error(e);process.exitCode=1;});
