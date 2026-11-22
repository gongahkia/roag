// Normal-input release journey. Contexts are disposable; state reads are observations.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37541/roag/settlement/';
const out=path.resolve(process.argv[2]||'/tmp/roag-goal12/sudo');fs.mkdirSync(out,{recursive:true});
let browser,context,page;
(async()=>{
 browser=await chromium.launch({executablePath:process.env.CHROMIUM_BIN||'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 context=await browser.newContext({viewport:{width:1024,height:640},acceptDownloads:true,recordVideo:{dir:out,size:{width:1024,height:640}}});
 page=await context.newPage();const errors=[],failedAssets=[],checks=[],shots=[],started=Date.now();let bundleHash;
 page.on('pageerror',e=>errors.push(e.message));page.on('response',async r=>{if(r.status()>=400)failedAssets.push([r.status(),r.url()]);if(r.url().endsWith('/main.dart.js')&&r.status()===200)bundleHash=crypto.createHash('sha256').update(await r.body()).digest('hex')});
 const btn=n=>page.getByRole('button',{name:n,exact:typeof n==='string'});
 const state=()=>page.evaluate(()=>window.settlementDebug?window.settlementDebug.snapshot().state:JSON.parse(window.settlementPlatform.load()));
 const town=(r,id=r.active)=>r.towns.find(t=>t.site===id),col=(r,id)=>town(r,id).colony.colony,world=(r,id)=>town(r,id).colony;
 const pass=message=>{checks.push(message);console.log('PASS',message)};
 async function ready(){await page.locator('#loading').waitFor({state:'detached'});const a=page.locator('flt-semantics-placeholder');if(await a.count())await a.press('Enter');await btn(/^Region ·/).waitFor()}
 async function pause(){await btn('Ⅱ').click();await page.waitForTimeout(100)}
 async function menu(name){await btn('Landscape menu').click();await page.getByRole('menuitem',{name,exact:true}).click()}
 async function speed(n){if(n===16&&!await btn('16×').count()){await menu('Watch a year · 16×')}else await btn(n+'×').click()}
 async function snap(name){await page.mouse.move(710,8);await page.waitForTimeout(100);await page.screenshot({path:path.join(out,name+'.png')});shots.push({name,seconds:(Date.now()-started)/1000})}
 async function waitState(fn,args={},timeout=180000){await page.waitForFunction(({code,args})=>{try{return Function('r','args','return ('+code+')(r,args)')(JSON.parse(window.settlementPlatform.load()),args)}catch(_){return false}},{code:fn.toString(),args},{polling:200,timeout})}
 async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48]}
 async function scrollTo(target,dialog=false){for(let i=0;i<45;i++){const b=await target.boundingBox(),s=dialog?await page.getByRole('dialog').or(page.getByRole('alertdialog')).last().boundingBox():await page.getByRole('group',{name:'Settlement controls',exact:true}).boundingBox();const top=dialog?s.y+70:(await btn('Undo').boundingBox()).y+35,bottom=dialog?s.y+s.height-55:s.y+s.height-12;if(b&&b.y>=top&&b.y+b.height<=bottom)return;await page.mouse.move(s.x+s.width-50,bottom-30);await page.mouse.wheel(0,b&&b.y<top?-250:250);await page.waitForTimeout(100)}throw Error('Unable to scroll to '+await target.textContent())}
 async function tool(t){if(typeof t==='number'){await page.keyboard.press(String(t));return;}const escaped=t.replace(/[.*+?^${}()|[\]\\]/g,'\\$&'),target=btn(new RegExp('^(?:[0-9] )?'+escaped+' ·'));await scrollTo(target);await target.click()}
 async function stroke(t,a,b=a){await tool(t);await page.mouse.move(...await point(...a));await page.mouse.down();await page.mouse.move(...await point(...b),{steps:Math.max(4,(Math.abs(b[0]-a[0])+Math.abs(b[1]-a[1]))*4)});await page.mouse.up();await page.waitForTimeout(100)}
 async function map(){await btn(/^Region ·/).click();await page.getByRole('dialog').waitFor()}
 async function node(id){await page.locator('[flt-semantics-identifier="regional-'+id+'"]').click()}
 async function visit(id){await map();await node(id);const current=(await state()).active===id;await btn(current?'Return to this settlement':'Visit settlement').click();await btn(/^Return to lane \(H\)/).first().click()}
 async function found(id,name){await map();await node(id);if(!(await state()).discovered.includes(id))await btn('Discover location · 2 coins').click();await btn('Found settlement · 60 coins').click();await page.getByRole('textbox',{name:'Settlement name',exact:true}).fill(name);await btn('Confirm founding').click();await btn('Visit settlement').click();await btn(/^Return to lane \(H\)/).first().click()}
 async function connect(other){const r=await state(),targetTown=r.towns.find(t=>t.name===other),activeTown=town(r);assert(targetTown);await map();await node(targetTown.site);const target=btn(new RegExp('^Connect '+activeTown.name));await scrollTo(target,true);await target.click();await btn('Back to settlement').click()}
 async function chooseDiscovery(preference){const r=await state(),offer=r.discoveries.pending;assert(offer&&offer.choices.length>0);const id=preference.find(id=>offer.choices.includes('discovery-'+id+'-v1'))||offer.choices[0].replace('discovery-','').replace('-v1','');await btn(/^(Discoveries|New discovery ·)/).click();const labels={commons:'Shared Hearths',causeway:'All-weather Causeways',stonefolk:'Stonefolk Delegation',rootkin:'Rootkin Welcome',tundra:'Northern Lights',deepForest:'Old-growth Trails',caverns:'Beneath the Hearth',harvest:'Seed Keepers',craft:'Artisan Exchange',routes:'Wayfarer Agreements',preparedness:'Mutual Readiness',hospitality:'Open Doors',stewardship:'Common Stewardship',mineralWorks:'Stonecraft',mushroomFarm:'Cavern Cultivation',lanternRoad:'Lamplit Galleries'};const target=btn('Choose '+labels[id]);await scrollTo(target,true);await snap('offer-'+offer.milestone);await target.click();assert((await state()).discoveries.selected.includes('discovery-'+id+'-v1'));pass('Selected '+id+' from persisted '+offer.milestone+' through normal UI');return id}
 async function plantTimber(){const r=await state(),w=world(r);const p=[[2,12],[2,13],[1,13],[3,12]].find(([x,y])=>w.lots[y*40+x][1]==='none'&&!w.lots[y*40+x][3]&&!w.lots[y*40+x][4]&&!w.lots[y*40+x][6]);assert(p);await stroke('Plant',p)}
 async function develop(id){if(id==='site-11'){await stroke(1,[3,14],[5,14]);await plantTimber();await stroke('Lumber Camp',[2,14]);await stroke(7,[6,16]);await stroke(5,[4,16]);}else if(id==='site-12'){await stroke(1,[2,14],[5,14]);await stroke(6,[4,16]);await stroke(7,[6,16]);}else{await stroke(1,[2,14],[5,14]);await stroke(4,[2,16]);await stroke(7,[6,16]);await stroke(5,[4,16]);}await connect('First Hearth');await snap('developed-'+id)}

 const fixtures=process.env.SETTLEMENT_FIXTURE_DIR||'/tmp/roag-goal12/fixtures';
 async function importFixture(name){
  const file=name.includes('/')?name:path.join(fixtures,name+'.json');
  const chooser=page.waitForEvent('filechooser');await menu('Import landscape…');await(await chooser).setFiles(file);
  await btn('Replace settlement').click();await pause();await btn(/^Return to lane \(H\)/).first().click();
 }

 const command=async data=>{const r=await page.evaluate(data=>window.settlementDebug.command(data),data);assert(r.ok,r.error);return r;};
 await page.goto(url);await ready();if(await btn('Start building').count())await btn('Start building').click();await pause();await importFixture('four-biome-trade');await visit('site-12');
 const normal=await state(),raw=await page.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1'));
 await menu('Sudo / Debug view');await page.waitForFunction(()=>!!window.settlementDebug);let copy=await state();assert.equal(copy.clock,normal.clock);
 const diagnostics=await page.evaluate(()=>window.settlementDebug.snapshot().diagnostics);assert(diagnostics.towns.every(t=>t.society&&'labour'in t.society));await snap('sudo-community-and-regional-diagnostics');
 await command({action:'advanceDay'});copy=await state();assert(Math.abs(copy.clock-normal.clock-150)<1e-7);assert(copy.towns.every(t=>t.colony.colony.clock===copy.clock));
 await command({action:'discoveryFixture',choices:['discovery-causeway-v1','discovery-preparedness-v1','discovery-craft-v1']});await chooseDiscovery(['causeway']);assert((await state()).discoveries.selected.includes('discovery-causeway-v1'));
 await command({action:'incident',kind:'caveBats'});copy=await state();assert.equal(col(copy,'site-12').preparedness.active.kind,'caveBats');await snap('sudo-real-cavern-bats');await command({action:'step',ticks:200});
 assert.equal(await page.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1')),raw);await page.evaluate(()=>window.retiredSudo=window.settlementDebug);await btn('Exit Sudo').click();assert.deepEqual(await state(),normal);assert.equal(await page.evaluate(()=>window.retiredSudo.command({action:'advanceDay'}).ok),false);assert.equal(await page.evaluate(()=>typeof window.settlementDebug),'undefined');
 await menu('Sudo / Debug view');await command({action:'advanceDay'});await page.reload();await ready();assert.deepEqual(await state(),normal);assert.equal(await page.evaluate(()=>typeof window.settlementDebug),'undefined');pass('Sudo diagnostics, exact day stepping, deterministic discovery selection and real cavern incident affect only the disposable copy; Exit/reload/stale handles protect the normal save');
 assert.deepEqual(errors,[]);assert.deepEqual(failedAssets,[]);const video=page.video();await context.close();await video.saveAs(path.join(out,'actual-sudo.webm'));await browser.close();fs.writeFileSync(path.join(out,'results.json'),JSON.stringify({url,bundleHash,input:'Real UI entry/selection/Exit/import plus the explicitly enabled Sudo command API. Authored four-biome fixture; fresh browser context.',checks,shots,diagnostics,normalBytesUnchanged:true,errors,failedAssets},null,2));console.log('DONE',checks.length);
})().catch(async e=>{console.error(e);if(page){await page.screenshot({path:path.join(out,'error.png')}).catch(()=>{});console.error((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,7000))}if(context)await context.close().catch(()=>{});if(browser)await browser.close().catch(()=>{});process.exitCode=1});
