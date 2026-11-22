// Focused large-world Sudo smoke, not a physical speed or frame-rate benchmark.
const {chromium}=require('playwright'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const out=path.resolve(process.argv[2]||'/var/tmp/roag-sudo/scale');fs.mkdirSync(out,{recursive:true});
(async()=>{const b=await chromium.launch({headless:true,executablePath:'/usr/bin/chromium',args:['--no-sandbox']});try{
 const c=await b.newContext({viewport:{width:1024,height:640}}),text=fs.readFileSync(process.env.SETTLEMENT_SCALE_FIXTURE||'/var/tmp/roag-goal11/fixtures/region-scale-500.json','utf8');
 await c.addInitScript(text=>localStorage.setItem('roag.settlement.landscape.v1',text),text);const p=await c.newPage(),errors=[];p.on('pageerror',e=>errors.push(e.message));
 await p.goto(process.env.SETTLEMENT_URL||'http://127.0.0.1:34257/roag/settlement/');await p.locator('#loading').waitFor({state:'detached'});await p.locator('flt-semantics-placeholder').press('Enter');await p.getByRole('button',{name:'Ⅱ',exact:true}).click();
 const raw=await p.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1'));
 await p.getByRole('button',{name:'Landscape menu',exact:true}).click();await p.getByRole('menuitem',{name:'Sudo / Debug view',exact:true}).click();await p.waitForFunction(()=>!!window.settlementDebug);
 const at=await p.evaluate(()=>window.settlementDebug.snapshot().state.clock);
 await p.getByRole('button',{name:'20×',exact:true}).click();await p.waitForTimeout(3000);await p.getByRole('button',{name:'Pause',exact:true}).click();const state=await p.evaluate(()=>window.settlementDebug.snapshot().state);
 assert(state.clock>at+1);assert(state.towns.every(t=>t.colony.colony.clock===state.clock));assert.equal(state.towns[0].colony.colony.residents.length,500);
 const started=Date.now(),step=await p.evaluate(()=>window.settlementDebug.command({action:'step',ticks:200}));assert(step.ok,step.error);const stepRoundTripMs=Date.now()-started,next=await p.evaluate(()=>window.settlementDebug.snapshot().state.clock);assert(Math.abs(next-state.clock-10)<1e-6);
 assert.equal(await p.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1')),raw);await p.screenshot({path:path.join(out,'sudo-500.png')});await p.getByRole('button',{name:'Exit Sudo',exact:true}).click();assert.equal(await p.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1')),raw);assert.deepEqual(errors,[]);
 fs.writeFileSync(path.join(out,'results.json'),JSON.stringify({input:'Real mouse selects 20×/Pause/Exit; explicit Sudo API performs the same bounded 10-second step. Isolated authored Goal11 scaling fixture.',population:755,towns:4,requestedSpeed:20,advancedDuringThreeSecondWait:state.clock-at,stepRoundTripMs,stepAdvancedSeconds:next-state.clock,normalSaveUnchanged:true,errors,limitation:'The wait includes browser/driver scheduling. This is a responsiveness/isolation smoke, not achieved physical 20× speed or display latency.'},null,2));await c.close();
 }finally{await b.close()}})().catch(e=>{console.error(e);process.exitCode=1});
