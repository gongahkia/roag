// Normal-input release journey. Contexts are disposable; state reads are observations.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),crypto=require('node:crypto');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37541/roag/settlement/';
const out=path.resolve(process.argv[2]||'/tmp/roag-goal12/browser-edges');fs.mkdirSync(out,{recursive:true});
let browser,context,page;
(async()=>{
 browser=await chromium.launch({executablePath:process.env.CHROMIUM_BIN||'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 context=await browser.newContext({viewport:{width:1024,height:640},acceptDownloads:true,recordVideo:{dir:out,size:{width:1024,height:640}}});
 page=await context.newPage();const errors=[],failedAssets=[],checks=[],shots=[],started=Date.now();let bundleHash;
 page.on('pageerror',e=>errors.push(e.message));page.on('response',async r=>{if(r.status()>=400)failedAssets.push([r.status(),r.url()]);if(r.url().endsWith('/main.dart.js')&&r.status()===200)bundleHash=crypto.createHash('sha256').update(await r.body()).digest('hex')});
 const btn=n=>page.getByRole('button',{name:n,exact:typeof n==='string'});
 const state=()=>page.evaluate(()=>JSON.parse(window.settlementPlatform.load()));
 const town=(r,id=r.active)=>r.towns.find(t=>t.site===id),col=(r,id)=>town(r,id).colony.colony,world=(r,id)=>town(r,id).colony;
 const pass=message=>{checks.push(message);console.log('PASS',message)};
 async function ready(){await page.locator('#loading').waitFor({state:'detached'});const a=page.locator('flt-semantics-placeholder');if(await a.count())await a.press('Enter');await btn(/^Region(?: ·|$)/).waitFor()}
 async function pause(){await btn('Ⅱ').click();await page.waitForTimeout(100)}
 async function menu(name){await btn('Landscape menu').click();await page.getByRole('menuitem',{name,exact:true}).click()}
 async function speed(n){if(n===16&&!await btn('16×').count()){await menu('Watch a year · 16×')}else await btn(n+'×').click()}
 async function snap(name){await page.mouse.move(710,8);await page.waitForTimeout(100);await page.screenshot({path:path.join(out,name+'.png')});shots.push({name,seconds:(Date.now()-started)/1000})}
 async function waitState(fn,args={},timeout=180000){await page.waitForFunction(({code,args})=>{try{return Function('r','args','return ('+code+')(r,args)')(JSON.parse(window.settlementPlatform.load()),args)}catch(_){return false}},{code:fn.toString(),args},{polling:200,timeout})}
 async function point(x,y){const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();return [w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+(y-15)*48]}
 async function scrollTo(target,dialog=false){for(let i=0;i<45;i++){const b=await target.boundingBox(),s=dialog?await page.getByRole('dialog').or(page.getByRole('alertdialog')).last().boundingBox():await page.getByRole('group',{name:'Settlement controls',exact:true}).boundingBox();const top=dialog?s.y+70:(await btn('Undo').boundingBox()).y+35,bottom=dialog?s.y+s.height-55:s.y+s.height-12;if(b&&b.y>=top&&b.y+b.height<=bottom)return;await page.mouse.move(s.x+s.width-50,bottom-30);await page.mouse.wheel(0,b&&b.y<top?-250:250);await page.waitForTimeout(100)}throw Error('Unable to scroll to '+await target.textContent())}
 async function tool(t){if(typeof t==='number'){await page.keyboard.press(String(t));return;}const escaped=t.replace(/[.*+?^${}()|[\]\\]/g,'\\$&'),target=btn(new RegExp('^(?:[0-9] )?'+escaped+' ·'));await scrollTo(target);await target.click()}
 async function stroke(t,a,b=a){await tool(t);await page.mouse.move(...await point(...a));await page.mouse.down();await page.mouse.move(...await point(...b),{steps:Math.max(4,(Math.abs(b[0]-a[0])+Math.abs(b[1]-a[1]))*4)});await page.mouse.up();await page.waitForTimeout(100)}
 async function map(){await btn(/^Region(?: ·|$)/).click();await page.getByRole('dialog').waitFor()}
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
 await page.goto(url);await ready();if(await btn('Start building').count())await btn('Start building').click();await pause();
 await importFixture(process.env.SETTLEMENT_NORMAL_EXPORT||'/tmp/roag-goal12/browser-normal/normal-developed-region.json');
 let r=await state();assert.equal(r.towns.length,5);assert(r.discoveries.selected.includes('discovery-caverns-v1'));await snap('normal-paid-region-final-build');
 await visit('site-10');await snap('tundra-final-build');await visit('site-11');await snap('deep-forest-final-build');await visit('site-12');await snap('underground-final-build');
 const before=await state();await stroke(3,[1,15]);assert.equal(world(await state()).lots[15*40+1][3],false);await map();await snap('shaft-road-blocked');await btn('Back to settlement').click();
 await page.keyboard.press('Control+z');assert.equal(world(await state()).lots[15*40+1][3],true);assert.deepEqual((await state()).discoveries,before.discoveries);
 await map();await snap('shaft-road-restored');await btn('Back to settlement').click();pass('Final release imports the paid five-town journey, renders all three environments, and physical shaft-road removal/Undo preserves discoveries');
 const exported=page.waitForEvent('download');await menu('Export landscape…');const downloaded=await exported;await downloaded.saveAs(path.join(out,'five-town-export.json'));assert.deepEqual(JSON.parse(fs.readFileSync(path.join(out,'five-town-export.json'))),await state());
 await page.reload();await ready();assert.equal((await state()).towns.length,5);pass('Real file export and reload preserve the five-town region on the final release');
 for(const kind of ['groveCat','caveBats','coldSnap','caveObstruction']){
  await importFixture('warning-'+kind);let initial=await state(),id=initial.active,c=col(initial,id);assert.equal(c.preparedness.active.kind,kind);
  // Observe brief actor phases at normal speed: 16× can finish a visit between autosaves.
  await snap(kind+'-warning');await speed(1);
  await waitState((r,a)=>{const c=r.towns.find(t=>t.site===a.id).colony.colony;return c.preparedness.active&&c.preparedness.active.state!=='warning'}, {id});await pause();await snap(kind+'-active');
  await speed(16);await waitState((r,a)=>r.towns.find(t=>t.site===a.id).colony.colony.preparedness.history.some(h=>h.kind===a.kind),{id,kind});await pause();r=await state();c=col(r,id);const result=c.preparedness.history.find(h=>h.kind===kind);assert(result);assert(result.damage<=8);if(kind==='groveCat')assert.equal(result.damage,0);
  await btn('Community').click();await snap(kind+'-concern');await btn('Back to building').click();
  for(let y=0;y<30;y++)for(let x=0;x<40;x++){const lot=world(r,id).lots[y*40+x],building=lot[5]||lot[7];if(building&&c.preparedness.conditions[building]?.health<100)await stroke('Repair',[x,y]);}
  await snap(kind+'-recovered');const saved=await state();await page.reload();await ready();assert.deepEqual(await state(),saved);pass('Real '+kind+' actor/closure, bounded outcome, Community inspection, physical repair and exact reload (explicit warning fixture)');
 }
 await importFixture('snowbound-pass');await speed(1);await waitState(r=>r.trade.observedClosures.includes('link-0-10'));await pause();await map();await snap('snowbound-regional-pass');await btn('Back to settlement').click();
 const deliveries=(await state()).trade.routes.find(t=>t.a==='site-10'||t.b==='site-10').deliveries;
 await stroke('Causeway',[1,15]);await visit('site-10');await stroke('Causeway',[1,15]);await speed(16);
 await waitState((r,a)=>!r.trade.observedClosures.includes('link-0-10')&&r.trade.routes.find(t=>t.a==='site-10'||t.b==='site-10').deliveries>a.deliveries,{deliveries});await pause();await map();await snap('causeways-reopen-regional-trade');await btn('Back to settlement').click();pass('Paid connected Causeways at both entrances reopen a real snowbound pass and freight completes another delivery (explicit snow fixture)');
 await importFixture('four-biome-trade');r=await state();const people=r.towns.flatMap(t=>t.colony.colony.records||[]);fs.writeFileSync(path.join(out,'ecology-state.json'),JSON.stringify(r));
 await btn('Community').click();await snap('mixed-community-inspection');await btn('Back to building').click();await snap('new-peoples-in-cavern');
 await importFixture('paid-first-discovery');r=await state();const pending=JSON.stringify(r.discoveries.pending);assert(r.discoveries.pending);
 await page.evaluate(()=>{window.originalSetItem=Storage.prototype.setItem;Storage.prototype.setItem=function(){throw new DOMException('Explicit disposable quota fixture','QuotaExceededError')}});
 await btn(/^New discovery ·/).click();assert.equal(await btn('Choose later').count(),0);assert.equal(JSON.stringify((await state()).discoveries.pending),pending);
 await page.evaluate(()=>{Storage.prototype.setItem=window.originalSetItem;delete window.originalSetItem});pass('A failed pre-display checkpoint preserves the pending offer and withholds unpersisted choices');
 await btn(/^New discovery ·/).click();await snap('final-three-discovery-choices');await btn('Choose later').click();await page.reload();await ready();assert.equal(JSON.stringify((await state()).discoveries.pending),pending);pass('Final build defers and reloads the exact pending discovery choices');
 const legacyRegion=JSON.parse(fs.readFileSync(path.join(fixtures,'three-biome-trade.json'),'utf8'));assert.equal(legacyRegion.discoveries,undefined);await importFixture('three-biome-trade');r=await state();assert.equal(r.discoveries.mode,'legacy');assert.equal(r.discoveries.pending,null);assert.equal(r.clock,legacyRegion.clock);assert.deepEqual(r.geography,legacyRegion.geography);assert.deepEqual(r.trade,legacyRegion.trade);
 for(const original of legacyRegion.towns){const restored=town(r,original.site);assert(restored);assert.deepEqual(restored.colony.lots,original.colony.lots);assert.equal(restored.colony.colony.money,original.colony.colony.money);const identities=t=>t.colony.colony.residents.map(p=>['id','name','bodyId','palette','trait','people'].map(k=>p[k]));assert.deepEqual(identities(restored),identities(original));}await snap('legacy-regional-migration');pass('Real legacy regional import retains concrete geography, lots, money, resident identities and exact trade state without retrospective discoveries');
 await importFixture(path.resolve(__dirname,'../test/fixtures/goal09-town.json'));r=await state();assert.equal(r.discoveries.mode,'legacy');assert.equal(r.discoveries.pending,null);await snap('legacy-migration');pass('Real legacy single-town file import preserves existing construction access without retroactive discoveries');
 assert.deepEqual(errors,[]);assert.deepEqual(failedAssets,[]);const video=page.video();await context.close();await video.saveAs(path.join(out,'actual-edge-journey.webm'));await browser.close();fs.writeFileSync(path.join(out,'results.json'),JSON.stringify({url,bundleHash,input:'Actual Playwright mouse/keyboard/wheel/file controls in a fresh context. Paid normal export plus explicitly authored warning and population fixtures; no private saves.',checks,shots,errors,failedAssets,elapsedSeconds:(Date.now()-started)/1000},null,2));console.log('DONE',checks.length);
})().catch(async e=>{console.error(e);if(page){await page.screenshot({path:path.join(out,'error.png')}).catch(()=>{});console.error((await page.locator('body').ariaSnapshot().catch(()=>'' )).slice(0,7000));await page.evaluate(()=>window.settlementPlatform.load()).then(s=>fs.writeFileSync(path.join(out,'failure-state.json'),s)).catch(()=>{})}if(context)await context.close().catch(()=>{});if(browser)await browser.close().catch(()=>{});process.exitCode=1});
