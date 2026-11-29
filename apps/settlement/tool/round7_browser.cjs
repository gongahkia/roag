// normal release, authored fixtures, isolated Chromium contexts; never a user profile.
const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {chromium}=require('playwright');
const out=process.env.ROUND7_OUT||'/var/tmp/roag-round7-implementation/browser',fixtures=JSON.parse(fs.readFileSync(path.join(out,'fixtures.json'))),build=process.env.SETTLEMENT_BUILD_DIR;
const sha=crypto.createHash('sha256').update(fs.readFileSync(path.join(build,'main.dart.js'))).digest('hex'),url=process.env.SETTLEMENT_URL;
(async()=>{for(const mode of(process.argv.slice(2).length?process.argv.slice(2):['Survival','Creative']))for(const kind of (process.env.ROUND7_KINDS?process.env.ROUND7_KINDS.split(','):['water','room','journey'])){
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const page=await browser.newPage({viewport:{width:1320,height:940}});page.setDefaultTimeout(30000);const errors=[];page.on('pageerror',e=>errors.push(e.message));page.on('response',r=>{if(r.status()>=400)errors.push([r.status(),r.url()]);});
 const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'}),raw=()=>page.evaluate(()=>window.settlementPlatform.load()),state=async()=>JSON.parse(await raw()),town=s=>s.towns.find(t=>t.site===s.active),colony=s=>town(s).colony.colony;
 async function ready(){await page.locator('#loading').waitFor({state:'detached',timeout:180000});const placeholder=page.locator('flt-semantics-placeholder');if(await placeholder.count())await placeholder.press('Enter');await btn(/^Region ·/).waitFor({timeout:180000});}
 async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return[w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48];}
 async function waitState(test){const until=Date.now()+240000;while(Date.now()<until){const s=await state();if(test(s))return s;const choices=btn(/^Choose /);if(await choices.count())await choices.first().click();await page.waitForTimeout(200);}throw Error('State wait timed out');}
 async function shot(stage){await page.screenshot({path:path.join(out,`${mode}-${kind}-${stage}.png`)});}
 async function roomAt(x,y){await page.mouse.click(...await point(x,y));await page.getByText(/ interior$/).first().waitFor();}
 try{
  await page.route('**/round7-fixture',r=>r.fulfill({contentType:'text/html',body:'<!doctype html><title>Disposable Round 7 fixture</title><script src="platform.js"></script>'}));await page.goto(url+'round7-fixture');await page.evaluate(s=>window.settlementPlatform.save(s),fixtures[mode][kind]);await page.goto(url);await ready();
  if(kind==='water'){
    await roomAt(6,13);await page.getByText('Wash Place interior',{exact:true}).waitFor();await shot('empty-room');await page.keyboard.press('Escape');
    await btn('4×').click();await waitState(s=>Object.entries(town(s).industry?.batches||{}).some(([id,b])=>id.startsWith('washPlace-')&&b.served>0));await btn('Ⅱ').click();await shot('live-world');await roomAt(6,13);await shot('live-room');await page.keyboard.press('Escape');
    const t=town(await state()),b=Object.entries(t.industry.batches);const cistern=b.find(([id])=>id.startsWith('cistern-'))[1],wash=b.find(([id])=>id.startsWith('washPlace-'))[1];assert.equal(t.stock.materials+cistern.consumed,t.produced.materials);assert.equal(t.stock.wares+wash.consumed,t.produced.wares);assert.equal(wash.served+wash.portions,wash.completed);
  }else if(kind==='room'){
    await roomAt(2,14);await btn('Furnish room').click();await btn('Commission furnishing').click();await btn('Done furnishing').click();await page.keyboard.press('Escape');
    await btn('4×').click();await waitState(s=>town(s).rooms.orders.length===4&&town(s).rooms.orders.every(o=>o.complete));await btn('Ⅱ').click();await roomAt(2,14);await shot('native-room');await btn('Furnish room').click();
    await page.getByText('Choose completed furnishing',{exact:true}).click();await page.getByRole('menuitem',{name:'Long table #4',exact:true}).click();
    const before=JSON.stringify(town(await state()).rooms.layouts);await btn('Room cell 4, 5').click();assert.equal(JSON.stringify(town(await state()).rooms.layouts),before);
    await btn('Room cell 2, 3').click();assert.deepEqual(town(await state()).rooms.layouts[fixtures[mode].roomOwner].items['furnishing-4'],[2,3]);
    await btn('Store selected furnishing').click();await btn('Undo room edit').click();await btn('Redo room edit').click();await btn('Undo room edit').click();await shot('editor');await btn('Done furnishing').click();await page.keyboard.press('Escape');
  }else{
    await roomAt(...fixtures[mode].archive);await btn('Field journal').click();await btn('Pause journey collection').click();await btn('Collect future journeys').click();await shot('journal-empty');await btn('Close field journal').click();await page.keyboard.press('Escape');
    await btn('4×').click();await waitState(s=>s.towns[0].journal?.reports.some(r=>r.progress===12));await btn('Ⅱ').click();await roomAt(...fixtures[mode].archive);await shot('study-room');await btn('Field journal').click();await shot('journal-written');assert.match(await page.locator('body').ariaSnapshot(),/Written report/);await btn('Close field journal').click();await page.keyboard.press('Escape');
  }
  const saved=await raw();fs.writeFileSync(path.join(out,`${mode}-${kind}-before-reload.json`),saved);await page.reload();await ready();assert.equal(await raw(),saved);
  await btn('1×').click();const start=colony(await state()).clock;await page.evaluate(()=>{window.round7Frames=[];window.round7Sampling=true;let last;function f(t){if(!window.round7Sampling)return;if(last!==undefined)window.round7Frames.push(t-last);last=t;requestAnimationFrame(f);}requestAnimationFrame(f);});const began=Date.now();await page.waitForTimeout(9000);const frames=await page.evaluate(()=>{window.round7Sampling=false;return window.round7Frames;});await btn('Ⅱ').click();frames.sort((a,b)=>a-b);const wall=(Date.now()-began)/1000,performance={seconds:wall,frames:frames.length,p95:frames[Math.floor(frames.length*.95)],achievedSpeed:(colony(await state()).clock-start)/wall};assert(frames.length>10);
  if(kind==='water'||kind==='room'){
    await page.keyboard.press('3');await page.mouse.click(...await point(1,15));await page.waitForTimeout(300);const cut=await state(),record=JSON.stringify(kind==='water'?town(cut).industry:town(cut).rooms);await btn('4×').click();await waitState(s=>colony(s).clock>colony(cut).clock+10);await btn('Ⅱ').click();assert.equal(JSON.stringify(kind==='water'?town(await state()).industry:town(await state()).rooms),record);
  }
  const final=await raw();fs.writeFileSync(path.join(out,`${mode}-${kind}-final-state.json`),final);await page.reload();await ready();assert.equal(await raw(),final);assert.deepEqual(errors,[]);fs.writeFileSync(path.join(out,`${mode}-${kind}-browser.json`),JSON.stringify({mode,kind,passed:true,sha,performance,errors},null,2));console.log('PASS',mode,kind,JSON.stringify(performance));
 }catch(e){fs.writeFileSync(path.join(out,`${mode}-${kind}-failure-state.json`),await raw().catch(()=>''));await shot('failed').catch(()=>{});console.log((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(-4000));throw e;}finally{await browser.close();}
}})().catch(e=>{console.error(e);process.exitCode=1;});
