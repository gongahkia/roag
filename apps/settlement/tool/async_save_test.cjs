// controlled worker delivery exercises races without touching a browser profile.
const assert = require('node:assert/strict'), fs = require('node:fs'), vm = require('node:vm'), path = require('node:path');
function setup(workerMode = 'normal') {
  const values = new Map(), workers = [];
  let quota = false;
  class Worker {
    constructor() { if (workerMode === 'denied') throw Error('Worker blocked'); workers.push(this); this.requests = []; }
    postMessage(data) { this.requests.push(data); }
    terminate() { this.stopped = true; }
  }
  const scope = {URL, atob, setTimeout, clearTimeout,
    window:{location:{href:'http://localhost/platform.js'}},
    document:{currentScript:{src:'http://localhost/platform.js'},addEventListener(){}},
    localStorage:{getItem:k=>values.get(k)??null,setItem(k,v){if(quota)throw Error('Quota denied');values.set(k,v);}},
    ...(workerMode === 'absent' ? {} : {Worker})};
  vm.createContext(scope);
  for (const name of ['save_codec.js','platform.js']) vm.runInContext(fs.readFileSync(path.join(__dirname,'../web',name),'utf8'),scope);
  function deliver(error = false) {
    const w = workers.at(-1), request = w.requests.shift();
    assert(request);
    w.onmessage({data:error?{id:request.id,error:true}:{id:request.id,packed:scope.settlementSaveCodec.packRegion(request.text)}});
  }
  return {p:scope.window.settlementPlatform, values, workers, deliver, quota:v=>quota=v};
}
const text = n => JSON.stringify({schema:7,n,unicode:'森林 🏘️',nested:{'__proto__literal':null},array:[{},[],true]});
(async()=>{
  const s = setup(), {p} = s;
  p.save(text(0));
  const old = p.saveAsync(text(1));
  p.save(text(2)); s.deliver(); assert.equal(await old,false); assert.equal(p.load(),text(2));
  const a = p.saveAsync(text(3)), b = p.saveAsync(text(4)), c = p.saveAsync(text(5));
  assert.equal(await b,false); assert.equal(s.workers[0].requests.length,1);
  s.deliver(); assert.equal(await a,false); s.deliver(); assert.equal(await c,true); assert.equal(p.load(),text(5));
  const packed = s.values.get('roag.settlement.landscape.v1');
  p.save(text(5)); assert.equal(s.values.get('roag.settlement.landscape.v1'),packed);
  const denied = p.saveAsync(text(6)); s.quota(true); s.deliver();
  await assert.rejects(denied,/Quota/); s.quota(false); assert.equal(p.load(),text(5));
  const invalid = p.saveAsync(text(7)); s.deliver(true); await assert.rejects(invalid,/packing/); assert.equal(p.load(),text(5));
  const fallback = p.saveAsync(text(9)); s.workers[0].onerror(); assert.equal(await fallback,true); assert.equal(p.load(),text(9));
  const lot = ['grass', false, null, null, null, false, null, null];
  const compact = JSON.stringify({schema:7,towns:[{colony:{lots:{$tiles:[[lot],'AAAAAA==']}}}]});
  p.save(compact);
  assert.equal(JSON.parse(s.values.get('roag.settlement.landscape.v1')).storageFormat,'roag-region-dictionary-v2');
  assert.equal(p.restore(),compact);
  assert.deepEqual(JSON.parse(p.load()).towns[0].colony.lots,[lot,lot]);
  const broken = compact.replace('AAAAAA==','AAIAAA==');
  p.save(broken);
  assert.throws(()=>p.load(),/terrain index/);
  const worker = setup();
  const checkpoint = worker.p.saveAsync(compact); worker.deliver();
  assert.equal(await checkpoint,true);
  assert.equal(worker.p.restore(),compact);
  for (const mode of ['denied','absent']) {
    const x = setup(mode); assert.equal(await x.p.saveAsync(text(10)),true); assert.equal(x.p.load(),text(10));
  }
  console.log(JSON.stringify({passed:true,exactPackedBytes:true,latestWriteWins:true,quotaPreservesPrior:true,workerFallback:true,compactTerrain:true}));
})().catch(e=>{console.error(e);process.exitCode=1;});
