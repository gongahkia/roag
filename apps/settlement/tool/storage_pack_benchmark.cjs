// Isolated V8 storage microbenchmark; no browser profile or private saves.
const fs = require('node:fs'), vm = require('node:vm'), assert = require('node:assert/strict');
const {execFileSync} = require('node:child_process');
const path = require('node:path');
const before = execFileSync('git', ['show', 'afdab06f:apps/settlement/web/platform.js'], {encoding:'utf8'});
const after = fs.readFileSync(path.join(__dirname,'../web/platform.js'),'utf8');
const input = fs.readFileSync(process.argv[2],'utf8');
function scope(source) {
  const values=new Map();
  const context={window:{},document:{addEventListener(){}},localStorage:{getItem:k=>values.get(k)??null,setItem:(k,v)=>values.set(k,v)}};
  vm.createContext(context);vm.runInContext(source,context);
  return {platform:context.window.settlementPlatform,values};
}
const a=scope(before),b=scope(after),key='roag.settlement.landscape.v1';
a.platform.save(input);b.platform.save(input);
assert.equal(a.values.get(key),b.values.get(key),'Packed save bytes changed');
assert.equal(a.platform.load(),b.platform.load());
for(let i=0;i<5;i++){a.platform.save(input);b.platform.save(input);}
const results=[];
for(let repeat=0;repeat<3;repeat++)for(const optimized of repeat%2?[true,false]:[false,true]) {
  const s=optimized?b:a,start=performance.now();
  for(let i=0;i<30;i++)s.platform.save(input);
  results.push({optimized,repeat,meanMs:(performance.now()-start)/30});
}
fs.writeFileSync(process.argv[3],JSON.stringify({runtime:process.version,inputCharacters:input.length,packedCharacters:a.values.get(key).length,exactPackedBytes:true,results},null,2)+'\n');
