// Wall-clock measurement on an isolated Sudo copy; every town keeps full model ticks.
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const crypto=require('node:crypto');
const url=process.env.SETTLEMENT_URL||'http://127.0.0.1:37543/roag/settlement/?profile=1';
const dir=process.env.SETTLEMENT_FIXTURE_DIR||'/tmp/roag-goal12/fixtures';
const output=process.argv[2]||'/tmp/roag-goal12/fastforward-browser.json';
let browser;
(async()=>{
  browser=await chromium.launch({headless:true,executablePath:process.env.CHROMIUM_BIN||'/usr/bin/chromium',args:['--no-sandbox']});
  const results=[];
  for(const name of (process.env.SETTLEMENT_CASES||'society-scale-4,society-developed-85,society-region-761').split(',')){
    const context=await browser.newContext({viewport:{width:1024,height:640}});
    const fixture=fs.readFileSync(path.join(dir,name+'.json'),'utf8');
    await context.addInitScript(text=>localStorage.setItem('roag.settlement.landscape.v1',text),fixture);
    const page=await context.newPage(),errors=[];page.on('pageerror',e=>errors.push(e.message));
    await page.goto(url);await page.locator('#loading').waitFor({state:'detached'});
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByRole('button',{name:'Ⅱ',exact:true}).click();
    const raw=await page.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1'));
    await page.getByRole('button',{name:'Landscape menu',exact:true}).click();
    await page.getByRole('menuitem',{name:'Sudo / Debug view',exact:true}).click();
    await page.waitForFunction(()=>!!window.settlementDebug);
    const measured=await page.evaluate(async()=>{
      const debug=window.settlementDebug,startState=debug.snapshot().state;
      const started=performance.now(),frames=[];let previous=started,measuring=true;
      function frame(now){if(!measuring)return;frames.push(now-previous);previous=now;requestAnimationFrame(frame)}
      requestAnimationFrame(frame);
      const start=debug.command({action:'speed',value:20});if(!start.ok)throw Error(start.error);
      await new Promise(resolve=>setTimeout(resolve,10000));
      const paused=debug.command({action:'speed',value:0});if(!paused.ok)throw Error(paused.error);
      const elapsedMs=performance.now()-started;measuring=false;
      const state=debug.snapshot().state,diagnostics=debug.snapshot().diagnostics;
      frames.sort((a,b)=>a-b);
      return{elapsedMs,advanced:state.clock-startState.clock,
        clocks:state.towns.map(t=>t.colony.colony.clock),towns:state.towns.length,
        population:state.towns.reduce((n,t)=>n+t.colony.colony.residents.length,0),
        frameMs:{samples:frames.length,mean:frames.reduce((a,b)=>a+b,0)/frames.length,p95:frames[Math.floor(frames.length*.95)],max:frames.at(-1)},
        diagnostics};
    });
    assert(measured.clocks.every(clock=>clock===measured.clocks[0]));assert(measured.advanced>0);
    assert.equal(await page.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1')),raw);
    await page.getByRole('button',{name:'Exit Sudo',exact:true}).click();
    assert.equal(await page.evaluate(()=>localStorage.getItem('roag.settlement.landscape.v1')),raw);
    assert.deepEqual(errors,[]);
    const result={name,fixtureSha256:crypto.createHash('sha256').update(fixture).digest('hex'),requestedSpeed:20,...measured,achievedSpeed:measured.advanced/(measured.elapsedMs/1000),normalSaveUnchanged:true,errors};
    results.push(result);console.log('MEASURED',name,result.achievedSpeed,'simulated seconds/wall second');
    await context.close();
  }
  await browser.close();fs.writeFileSync(output,JSON.stringify({url,sampling:'Ten wall seconds per case, including bounded Sudo command/snapshot overhead; shared Linux host, software-rendered Chromium. No sustained-speed guarantee.',results},null,2));
})().catch(async error=>{console.error(error);if(browser)await browser.close();process.exitCode=1});
