// Run against an isolated release. This never opens the user's browser profile.
// Include fresh in the selection for an empty town. CONNECTED_SAMPLE_ALL=1
// adds steady 2× and 1× runs and a fixed maximum zoom-out at 4×.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {spawn} = require('node:child_process');
const {createInterface} = require('node:readline');
const {chromium} = require('playwright');

const [release, fixtureDir, output, selection = 'connected,maximum'] = process.argv.slice(2);
if (!release || !fixtureDir || !output) {
  throw Error('Usage: node connected_load_browser.cjs RELEASE_DIR FIXTURE_DIR OUTPUT_DIR [fresh,connected,maximum]');
}
const fixturePath = path.resolve(fixtureDir);
const outputPath = path.resolve(output);
const fixtureInfo = JSON.parse(fs.readFileSync(path.join(fixturePath, 'connected-load.json')));
const accelerated = process.env.CONNECTED_ACCELERATED === '1';
const sampleAll = process.env.CONNECTED_SAMPLE_ALL === '1';
fs.mkdirSync(outputPath, {recursive: true});
const key = 'roag.settlement.landscape.v1';
const now = () => performance.now();
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));
const hostPressure = () => Object.fromEntries(['cpu', 'memory', 'io'].map(name => {
  try { return [name, fs.readFileSync('/proc/pressure/' + name, 'utf8').trim()]; }
  catch (_) { return [name, null]; }
}));

function instrument(storageKey) {
  const saves = [], writes = [], frames = [], longFrames = [], inputs = [];
  let monitoring = false;
  let previous;
  function frame(time) {
    if (monitoring && previous !== undefined) frames.push(time - previous);
    previous = time;
    requestAnimationFrame(frame);
  }
  requestAnimationFrame(frame);
  if (PerformanceObserver.supportedEntryTypes.includes('long-animation-frame')) {
    new PerformanceObserver(list => {
      for (const entry of list.getEntries()) {
        longFrames.push([entry.startTime, entry.duration, entry.blockingDuration]);
      }
    }).observe({type:'long-animation-frame'});
  }
  for (const type of ['pointerup', 'keydown', 'wheel']) {
    addEventListener(type, event => {
      if (!monitoring || inputs.length >= 300) return;
      const time = event.timeStamp;
      const handled = performance.now();
      requestAnimationFrame(() => requestAnimationFrame(() =>
        inputs.push({type, time, queueMs: handled - time, frameMs: performance.now() - time})));
    }, {capture:true, passive:true});
  }
  const setItem = Storage.prototype.setItem;
  Storage.prototype.setItem = function(name, value) {
    if (name !== storageKey) return setItem.call(this, name, value);
    const start = performance.now();
    let error;
    try { return setItem.call(this, name, value); }
    catch (failure) { error = failure.name; throw failure; }
    finally {
      writes.push({at:start, ms:performance.now()-start, chars:value.length, error});
    }
  };
  let platform;
  Object.defineProperty(window, 'settlementPlatform', {
    configurable: true,
    get() {return platform;},
    set(value) {
      platform = value;
      for (const name of ['save','saveAsync']) {
        const run = value[name];
        value[name] = function(text) {
          const start = performance.now();
          const root = text.lastIndexOf(',"nextRegionalAt":');
          const clockAt = text.lastIndexOf(',"clock":', root);
          const clock = clockAt < 0 ? null : parseFloat(text.slice(clockAt+9, clockAt+28));
          const active = /"active":"(site-\d+)","discovered":/.exec(text)?.[1];
          const save = {name, start, clock, active, chars:text.length};
          saves.push(save);
          try {
            const result = run.call(this, text);
            if (name === 'saveAsync') {
              result.then(
                written => {save.end=performance.now(); save.written=written;},
                error => {save.end=performance.now(); save.error=String(error);},
              );
            } else {
              save.end=performance.now();
              save.written=true;
            }
            return result;
          } catch (error) {
            save.end=performance.now();
            save.error=String(error);
            throw error;
          }
        };
      }
    },
  });
  window.connectedLoad = {
    start() {
      frames.length=0;
      longFrames.length=0;
      inputs.length=0;
      previous=undefined;
      monitoring=true;
      return performance.now();
    },
    finish(start) {
      monitoring=false;
      const end=performance.now();
      return {
        start,end,frames:[...frames],inputs:inputs.filter(input => input.time>=start && input.time<=end),
        longFrames:longFrames.filter(([time]) => time>=start && time<=end),
        saves:saves.filter(save=>save.start>=start),writes:writes.filter(write=>write.at>=start),
        visible:document.visibilityState, focused:document.hasFocus(),
      };
    },
    saves,writes,
  };
}

async function serve() {
  const log = fs.openSync(path.join(outputPath, 'server.log'), 'w');
  const child = spawn('python3', ['-u','-B',path.join(__dirname,'serve.py'),
    '--port','0','--base-path','/roag/settlement/','--build-dir',path.resolve(release)],
    {stdio:['ignore','pipe',log]});
  fs.closeSync(log);
  try {
    const lines = createInterface({input:child.stdout});
    const line = await Promise.race([
      new Promise(resolve => lines.once('line',resolve)),
      new Promise((_,reject)=>child.once('exit',code=>reject(Error('server exit '+code)))),
    ]);
    return [child, new URL(line.replace(/^ROAG settlement: /,''))];
  } catch (error) {
    child.kill('SIGTERM');
    throw error;
  }
}

function summarize(values) {
  if (!values.length) return null;
  const sorted = [...values].sort((a,b)=>a-b);
  const pick = q => sorted[Math.max(0,Math.ceil(sorted.length*q)-1)];
  return {count:sorted.length,p50:pick(.5),p95:pick(.95),p99:pick(.99),max:sorted.at(-1)};
}

async function probe(browser, url, scenario) {
  const fresh = scenario === 'fresh';
  const info = fresh ? {towns:1} : fixtureInfo[scenario];
  assert.ok(info, scenario);
  const context = await browser.newContext({viewport:{width:1280,height:868},deviceScaleFactor:1});
  const page = await context.newPage(), errors = [], failures = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('response', response => {if (response.status() >= 400 && !response.url().endsWith('favicon.ico')) failures.push([response.status(),response.url()]);});
  page.setDefaultTimeout(20000);
  await context.addInitScript(instrument, key);
  const session = await context.newCDPSession(page);
  await session.send('Performance.enable');
  await session.send('Network.enable');
  let transferBytes=0;
  session.on('Network.loadingFinished', request => {transferBytes+=request.encodedDataLength;});
  const result = {scenario,info,phases:{},checks:{},errors,failures};
  const initial = fresh ? null : JSON.parse(fs.readFileSync(path.join(fixturePath, scenario+'.json')));
  function worldChecks(save) {
    const colony=save.towns?.find(town=>town.site===info.active)?.colony;
    const [x,y]=info.build;
    const lot=colony?.lots[(y-(colony.top ?? 0))*colony.width+x-(colony.left ?? 0)];
    const sumDeliveries=state=>state.towns.reduce((sum,town)=>sum+town.deliveries,0);
    const oldShipments=new Map(initial.trade.shipments.map(ship=>[ship.id,ship]));
    const advancedShipments=save.trade?.shipments.filter(ship=>{
      const old=oldShipments.get(ship.id);
      return !old || ship.state!==old.state || ship.leg!==old.leg || ship.progress!==old.progress;
    }).length;
    const offscreenTownsThatEarned=save.towns.filter(town=>
      town.site!==info.active && town.site!==save.active &&
      town.colony.colony.workEarned>initial.towns.find(previous=>previous.site===town.site)?.colony.colony.workEarned
    ).length;
    return {active:save.active,towns:save.towns?.length,clock:save.clock,
      constructionAtTarget:lot?.includes('green') ?? false,
      completedDeliveries:sumDeliveries(save)-sumDeliveries(initial),
      advancedShipments,offscreenTownsThatEarned};
  }
  const button = name => page.getByRole('button',{name,exact:typeof name==='string'}).first();
  const legacyHud = name => button(new RegExp('^Region.*'+name.replace(/[.*+?^${}()|[\]\\]/g,'\\$&')));
  const hud = id => page.locator('[flt-semantics-identifier="region-button-'+id+'"]')
    .or(legacyHud(info.names[id])).first();
  const savedTown = () => page.evaluate(()=>connectedLoad.saves.findLast(save=>save.written)?.active);
  const waitForTown = (id, timeout=20000) => page.waitForFunction(id=>
    connectedLoad.saves.findLast(save=>save.written)?.active===id,id,{timeout});
  async function click(target) {
    await target.waitFor({state:'visible'});
    let box=await target.boundingBox();
    // Flutter can replace the accessibility node between visibility and
    // layout. Reacquire the bounds before sending a single physical click.
    if (!box) {
      const end=now()+20000;
      do {
        await sleep(16);
        box=await target.boundingBox();
      } while (!box && now()<end);
      assert.ok(box,'No clickable bounds for '+target);
    }
    await page.mouse.click(box.x+box.width/2,box.y+box.height/2);
  }
  // The same probe also runs against the original sidebar release.
  async function townAction(name) {
    const target=button(name), menu=button('Town menu');
    // Both layouts hide their controls while a dialog is closing.
    await target.or(menu).first().waitFor();
    if (!(await target.isVisible())) await click(menu);
    await click(target);
  }
  async function setSpeed(speed) {
    const target=button(new RegExp('^'+speed+'×'));
    if (!(await button('Town menu').isVisible())) {
      await click(target);
      return;
    }
    for (let n=0;n<2 && !(await target.isVisible());n++) {
      for (const rate of [1,2,4]) {
        const current=button(rate+'×');
        if (!(await current.isVisible())) continue;
        await click(current);
        await current.waitFor({state:'hidden'});
        break;
      }
    }
    await target.waitFor();
  }
  async function ready() {
    await page.locator('#loading').waitFor({state:'detached',timeout:80000});
    const activate=page.locator('flt-semantics-placeholder');
    if(await activate.count()) await activate.evaluate(element=>element.click());
    const controls=button('Town menu').or(button('Almanac')).first(), founding=button('Accept the land');
    await controls.or(founding).first().waitFor();
    if (await founding.isVisible()) await click(founding);
    await controls.waitFor();
  }
  async function phase(name,run) {
    const pressure=hostPressure();
    const heap=await session.send('Runtime.getHeapUsage').catch(()=>null);
    const start=await page.evaluate(()=>connectedLoad.start());
    let error;
    try { await run(); }
    catch (failure) { error=String(failure); }
    const data=await page.evaluate(start=>connectedLoad.finish(start),start);
    const allSaves=await page.evaluate(()=>connectedLoad.saves);
    const saves=allSaves.filter(save=>save.start>=data.start && save.start<=data.end);
    const ticks=saves.filter(save=>Number.isFinite(save.clock));
    result.phases[name]={
      durationMs:data.end-data.start,
      frames:summarize(data.frames), gapsOver50:data.frames.filter(ms=>ms>50).length,
      gapsOver100:data.frames.filter(ms=>ms>100).length,
      inputToTwoFrames:summarize(data.inputs.map(input=>input.frameMs)),
      inputQueue:summarize(data.inputs.map(input=>input.queueMs)),
      handlerToTwoFrames:summarize(data.inputs.map(input=>input.frameMs-input.queueMs)),
      longFrames:summarize(data.longFrames.map(entry=>entry[1])),
      syncSave:summarize(saves.filter(s=>s.name==='save' && s.end).map(s=>s.end-s.start)),
      asyncSave:summarize(saves.filter(s=>s.name==='saveAsync' && s.end).map(s=>s.end-s.start)),
      saveErrors:saves.filter(s=>s.error).map(s=>s.error),
      storageWrites:data.writes, heapStart:heap,
      heapEnd:await session.send('Runtime.getHeapUsage').catch(()=>null),
      foreground:data.visible==='visible' && data.focused,
      simulatedPerSecond:ticks.length<2?null:
        1000*(ticks.at(-1).clock-ticks[0].clock)/(ticks.at(-1).start-ticks[0].start),
      pressureStart:pressure,pressureEnd:hostPressure(),error,
    };
    fs.writeFileSync(path.join(outputPath,scenario+'-frames-'+name+'.json'),JSON.stringify(data));
    if (error) {
      console.log(scenario,name,error.split('\n')[0]);
      await page.screenshot({path:path.join(outputPath,scenario+'-'+name+'-error.png')}).catch(()=>{});
      const tree=await page.locator('body').ariaSnapshot().catch(()=>null);
      if(tree) fs.writeFileSync(path.join(outputPath,scenario+'-'+name+'-accessibility.txt'),tree);
    }
    return !error;
  }
  async function place() {
    await page.keyboard.press('h');
    const world=page.getByRole('group',{name:'Settlement world'});
    const viewport=await world.isVisible() ? await world.boundingBox() : null;
    const size=viewport ?? {x:0,y:0,width:922,height:868};
    const cameraX=Math.max(60,(size.width/2-24)/4);
    const [x,y]=info.build;
    await page.mouse.click(size.x+size.width/2+((x+.5)*12-cameraX)*4,
      size.y+size.height/2+(y-info.arrival[1])*48);
    const tool = page.locator('[flt-semantics-identifier="radial-green"]');
    const more = page.locator('[flt-semantics-identifier="radial-more"]');
    await tool.or(more).first().waitFor();
    if (!(await tool.isVisible())) {
      await click(more);
      await sleep(160);
    }
    while (!(await tool.isVisible()) && await button('Next tools').isEnabled()) {
      await click(button('Next tools'));
      await sleep(160);
    }
    await click(tool);
  }
  async function headHome() {
    await townAction(/^Region(?: ·|$)/);
    await click(page.locator('[flt-semantics-identifier="regional-'+info.active+'"]'));
    await waitForTown(info.active);
  }
  async function quickPan(from, to) {
    const y=394;
    await page.mouse.move(from,y);
    // end the 90 ms gesture at dispatch so the batch has no future timestamps.
    const end=Date.now()/1000, start=end-.09;
    await Promise.all([
      session.send('Input.dispatchMouseEvent',{
        type:'mousePressed',x:from,y,button:'right',buttons:2,clickCount:1,timestamp:start,
      }),
      ...Array.from({length:8},(_,i)=>session.send('Input.dispatchMouseEvent',{
        type:'mouseMoved',x:from+(to-from)*(i+1)/8,y,buttons:2,
        timestamp:start+.01*(i+1),
      })),
      session.send('Input.dispatchMouseEvent',{
        type:'mouseReleased',x:to,y,button:'right',buttons:0,clickCount:1,timestamp:end,
      }),
    ]);
  }
  try {
    await page.bringToFront();
    let start=now();
    await page.goto(url.href);
    await ready();
    result.coldStartMs=now()-start;
    result.initialTransferBytes=transferBytes;
    if (fresh) {
      await setSpeed(4);
    } else {
      let imported;
      result.checks.importDisplayed=await phase('import',async()=>{
        await townAction(/^Region(?: ·|$)/);
        await click(button('World files'));
        const uploading=page.waitForEvent('filechooser');
        await click(button('Import'));
        await (await uploading).setFiles(path.join(fixturePath,scenario+'.json'));
        await click(button('Replace settlement'));
        await page.waitForFunction(()=>connectedLoad.saves.some(s=>s.clock>=120 && s.end));
        imported=await page.evaluate(()=>connectedLoad.saves.find(s=>s.clock>=120 && s.end));
        await hud(info.active).waitFor();
      });
      result.checks.importPersisted=imported?.written===true;
      if (!imported) throw Error('The stress fixture never reached the live game');
    }
    await sleep(1700);
    await phase('steady4x', async()=>sleep(Number(process.env.CONNECTED_SAMPLE_MS ?? 8000)));
    if (process.env.CONNECTED_CPU_PROFILE==='1') {
      await session.send('Profiler.enable');
      await session.send('Profiler.start');
      await sleep(3500);
      const {profile}=await session.send('Profiler.stop');
      fs.writeFileSync(path.join(outputPath,scenario+'.cpuprofile'),JSON.stringify(profile));
    }
    if (process.env.CONNECTED_SAMPLE_2X==='1' || sampleAll) {
      await setSpeed(2);
      await sleep(700);
      await phase('steady2x', async()=>sleep(10000));
      if (sampleAll) {
        await setSpeed(1);
        await sleep(700);
        await phase('steady1x', async()=>sleep(10000));
      }
      await setSpeed(4);
    }
    if (sampleAll) {
      await page.mouse.move(460,434);
      for(let i=0;i<4;i++) { await page.mouse.wheel(0,210); await sleep(200); }
      await phase('overview',async()=>sleep(6000));
      await page.screenshot({path:path.join(outputPath,scenario+'-overview.png')});
      await page.keyboard.press('h');
      await sleep(500);
    }
    if (fresh) return result;
    await phase('pan-and-zoom',async()=>{
      await page.keyboard.press('h');
      for (let i=0;i<8;i++) {
        const forward=i%2===0;
        await quickPan(forward?115:805,forward?805:115);
        if (i===0) {
          result.checks.crossedSeam=await waitForTown(info.west,6000)
            .then(()=>true,()=>false);
        }
      }
      await page.mouse.move(510,425);
      for (const distance of [210,210,-210,-210]) {
        await page.mouse.wheel(0,distance);
        await sleep(180);
      }
    });
    result.checks.panVisitedTowns=await page.evaluate(()=>[...new Set(connectedLoad.saves.map(s=>s.active).filter(Boolean))]);
    if (await savedTown()!==info.active) await headHome();
    await phase('construction',place);
    await page.keyboard.press('Escape');
    await phase('townsfolk',async()=>{
      await townAction('Townsfolk');
      const field=page.getByRole('textbox',{name:'Search townsfolk'});
      await field.waitFor();
      const box=await field.boundingBox();
      await page.mouse.move(box.x+box.width/2,box.y+box.height+180);
      for(let i=0;i<9;i++){await page.mouse.wheel(0,125);await sleep(50);}
      await field.fill(info.search);
      await button(/^Follow /).waitFor();
      await click(button('Close'));
    });
    await phase('almanac',async()=>{
      await townAction('Almanac');
      try {
        const field=page.getByRole('textbox',{name:'Search almanac'});
        await field.waitFor();
        const box=await field.boundingBox();
        const toggle=page.locator('[aria-label="Show undiscovered"]').first();
        if (await toggle.isVisible()) {
          await click(toggle);
        } else {
          // CanvasKit can omit the chip's label from the accessibility tree.
          await page.mouse.click(620,206);
        }
        await page.mouse.move(box.x+box.width/2,box.y+box.height+240);
        for(let i=0;i<9;i++){await page.mouse.wheel(0,170);await sleep(50);}
      } finally {
        await click(button('Close almanac'));
      }
    });
    await phase('research-tree',async()=>{
      await townAction('Tech tree');
      await click(button('Fit tech tree'));
      await click(button('Center on Founding'));
      await click(button('Back to town'));
    });
    await phase('regional-map-and-travel',async()=>{
      await townAction(/^Region(?: ·|$)/);
      await click(page.locator('[flt-semantics-identifier="regional-'+info.far+'"]'));
      await waitForTown(info.far,30000);
    });
    await phase('export',async()=>{
      await townAction(/^Region(?: ·|$)/);
      await click(button('World files'));
      const download=page.waitForEvent('download');
      await click(button('Export'));
      const file=await (await download).path();
      result.checks.exportBytes=fs.statSync(file).size;
      result.checks.exportedWorld=worldChecks(JSON.parse(fs.readFileSync(file)));
    });
    const terminal=await page.evaluate(storageKey=>{
      const packed=localStorage.getItem(storageKey);
      try {
        const save=JSON.parse(settlementPlatform.load());
        return {packedChars:packed?.length,active:save.active,towns:save.towns?.length,clock:save.clock};
      } catch(error) {return {packedChars:packed?.length,error:String(error)};}
    },key);
    result.checks.beforeRestart=terminal;
    start=now();
    await page.reload();
    await ready();
    if (terminal.active) await hud(terminal.active).waitFor();
    result.restartMs=now()-start;
    result.checks.restartTowns=await page.evaluate(()=> {
      try {return JSON.parse(settlementPlatform.load()).towns?.length;}
      catch(error) {return String(error);}
    });
  } catch(error) {
    result.error=String(error);
    console.error(scenario,error);
    await page.screenshot({path:path.join(outputPath,scenario+'-error.png')}).catch(()=>{});
  } finally {
    fs.writeFileSync(path.join(outputPath,scenario+'.json'),JSON.stringify(result,null,2));
    await context.close();
  }
  return result;
}

(async()=>{
  const [server,url]=await serve();
  let browser;
  try {
    browser=await chromium.launch({
      executablePath:process.env.CHROMIUM_BIN||'/usr/bin/chromium',
      headless:process.env.SETTLEMENT_FOREGROUND!=='1',
      args:['--no-sandbox','--force-device-scale-factor=1',
        ...(process.env.SETTLEMENT_FOREGROUND==='1'?['--ozone-platform=x11']:[]),
        ...(accelerated ? ['--use-gl=angle','--use-angle=vulkan',
          '--enable-features=Vulkan','--disable-vulkan-surface','--enable-gpu'] : [])],
    });
    const platform=await browser.newBrowserCDPSession();
    const device=await platform.send('SystemInfo.getInfo');
    fs.writeFileSync(path.join(outputPath,'machine.json'),JSON.stringify({version:browser.version(),gpu:device.gpu,
      mode:process.env.SETTLEMENT_FOREGROUND==='1'?'foreground X11':'headless',pressure:hostPressure()},null,2));
    for (const scenario of selection.split(',')) {
      const result=await probe(browser,url,scenario);
      console.log(scenario, JSON.stringify({
        check:result.checks,phases:Object.fromEntries(Object.entries(result.phases).map(([id,p])=>[id,p.frames?.p95])),
        errors:[...result.errors,...result.failures,...(result.error?[result.error]:[])],
      }));
      if (process.env.CONNECTED_REQUIRE_PERSISTENCE==='1') {
        assert.ok(!result.error && !result.errors.length && !result.failures.length);
        assert.deepEqual(Object.entries(result.phases)
          .filter(([,phase])=>phase.error || !phase.foreground).map(([name])=>name), []);
        if (scenario==='fresh') {
          assert.ok(result.phases.steady4x.simulatedPerSecond>0);
          continue;
        }
        assert.equal(result.checks.importPersisted,true);
        assert.equal(result.checks.crossedSeam,true);
        assert.equal(result.checks.exportedWorld.constructionAtTarget,true);
        assert.ok(result.checks.exportedWorld.advancedShipments>0);
        assert.ok(result.checks.exportedWorld.offscreenTownsThatEarned>0);
        assert.equal(result.checks.beforeRestart.active, fixtureInfo[scenario].far);
        assert.equal(result.checks.restartTowns, fixtureInfo[scenario].towns);
      }
    }
  } finally {
    if(browser) await browser.close();
    server.kill('SIGTERM');
  }
})().catch(error=>{console.error(error);process.exitCode=1;});
