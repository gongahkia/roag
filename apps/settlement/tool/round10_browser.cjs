// actual release UI in disposable authored worlds; no private browser storage.
const fs=require('node:fs'),assert=require('node:assert/strict'),{chromium}=require('playwright');
const base=process.env.SETTLEMENT_URL||'http://127.0.0.1:37644/roag/settlement/',out=process.env.ROUND10_OUT||'/var/tmp/roag-round10-content';
const fixtures=JSON.parse(fs.readFileSync(`${out}/fixtures.json`));
(async()=>{const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});const results=[];
try{for(const mode of ['Survival','Creative']){
 const context=await browser.newContext({viewport:{width:1280,height:900}}),page=await context.newPage(),errors=[];
 page.on('pageerror',e=>errors.push(e.message));
 const btn=name=>page.getByRole('button',{name,exact:typeof name==='string'}),raw=()=>page.evaluate(()=>settlementPlatform.load()),state=async()=>JSON.parse(await raw()),town=s=>s.towns.find(t=>t.site===s.active);
 async function ready(){await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await btn('Landscape menu').waitFor();}
 async function shot(label){await page.screenshot({path:`${out}/${mode}-${label}.png`});}
 async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return [w.x+w.width/2+(x+.5-Math.max(5,(w.width/2-24)/48))*48,w.y+w.height/2+(y+.5-15.5)*48];}
 try{
 await page.goto(new URL(`qa/${mode.toLowerCase()}-ready.html`,base).href);await ready();
 let s=await state();assert.equal(s.journeyVersion,1);const kinds=new Set(town(s).colony.colony.residents.map(r=>r.people));
 for(const name of ['brookkin','cragfolk','rainfolk','fenling','bogkin','saffroncoil','poolkin','driftfolk','sparkfolk','copperfolk','shalekin','antlerkin','duskfolk','lichenfolk','mireling'])assert(kinds.has(name+'-v1'),name);
 await shot('residents');
 await btn(/^Frontier finds/).click();
 const pure=await raw();assert.equal(await btn('Survey working district').count(),3);
 for(let i=0;i<3;i++){await btn('Survey working district').nth(i).click();await shot('survey-'+i);await btn('Back to discoveries').click();assert.equal(await raw(),pure,'Survey changed stored model');}
 await btn('Show on map').first().click();await btn('Zoom out (−)').click();await btn('Zoom out (−)').click();await shot('world-landmarks');await page.keyboard.press('h');
 await btn('4×').click();const until=Date.now()+180000;
 while(Date.now()<until){s=await state();if(town(s).rooms.orders.every(o=>o.complete))break;const choices=btn(/^Choose /);if(await choices.count())await choices.first().click();await page.waitForTimeout(250);}
 s=await state();assert(town(s).rooms.orders.every(o=>o.complete),'Real furnishing work did not complete');await btn('Ⅱ').click();await shot('working-residents');
 await page.keyboard.press('h');await page.mouse.click(...await point(2,11));await btn('Furnish room').click();await btn('Use empty layout').click();
 const labels=['Webbed ruin screen #1','Horizontal linked span #2','Handled bucket-like vessel #3','Long rail-backed bench #4'],cells=['Room cell 1, 1','Room cell 1, 4','Room cell 4, 1','Room cell 6, 1'];
 for(let i=0;i<labels.length;i++){await btn(i===0?'Choose completed furnishing':labels[i-1]).click();await page.getByRole('menuitem',{name:labels[i],exact:true}).click();await btn(cells[i]).click();await shot('room-after-'+i);}
 s=await state();assert.equal(Object.keys(town(s).rooms.layouts[fixtures[mode].owner].items).length,4);
 const before=JSON.stringify(town(s).rooms.layouts);
 async function benchShot(label){const box=await btn('Room cell 6, 1').boundingBox();await page.screenshot({path:`${out}/${mode}-bench-${label}.png`,clip:box});}
 await benchShot('placed');await btn('Undo room edit').click();await benchShot('undo');await btn('Redo room edit').click();await benchShot('redo');assert.equal(JSON.stringify(town(await state()).rooms.layouts),before);
 await shot('furnishings');
 await btn('Long table').click();const menu=page.getByRole('menuitem',{name:'Long table',exact:true}),anchor=await menu.boundingBox();await page.mouse.move(anchor.x+anchor.width/2,anchor.y+anchor.height/2);
 const finish=page.getByRole('menuitem',{name:'Dotted floor',exact:true});
 for(let j=0;j<20;j++){if(await finish.count()){const b=await finish.boundingBox();if(b&&b.y>=0&&b.y+b.height<900)break;}await page.mouse.wheel(0,500);await page.waitForTimeout(100);}
 await finish.click();await btn('Commission furnishing').click();s=await state();assert.equal(town(s).rooms.orders.at(-1).kind,'district-r06-c001');assert.equal(town(s).rooms.orders.length,5);
 await shot('catalogue-new-finish');await btn('Done furnishing').click();await shot('native-room');await page.keyboard.press('Escape');
 const saved=await raw();await page.reload();await ready();assert.equal(await raw(),saved,'Reload changed canonical save');assert.deepEqual(errors,[]);
 results.push({mode,all15Bodies:true,pureSurveys:3,realCommissions:4,placedNativeAssemblies:4,roomUndoRedo:true,uiRequestedNewFinish:true,exactReload:true,pageErrors:errors});fs.writeFileSync(`${out}/browser.json`,JSON.stringify(results,null,2));console.log('PASS',mode);await context.close();
 }catch(e){console.error('Original browser failure:',e);try{await shot('failure');fs.writeFileSync(`${out}/${mode}-failure-buttons.json`,JSON.stringify(await page.getByRole('button').evaluateAll(es=>es.map(e=>e.getAttribute('aria-label')||e.textContent))));}catch(diagnostic){console.error('Failure capture unavailable:',diagnostic.message);}throw e;}
}
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exitCode=1});
