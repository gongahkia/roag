// Reuse the existing release profiler; pairs run sequentially on one browser host.
const fs=require('node:fs'),path=require('node:path'),{spawnSync}=require('node:child_process');
const out=process.env.ROUND10_OUT||'/var/tmp/roag-round10-content',phase=process.argv[2]||'matrix',inputs=process.env.ROUND10_INPUTS||out+'/matrix-input';
const common={...process.env,OPENING_CONTROL_URL:process.env.ROUND10_CONTROL_URL||'http://127.0.0.1:37641/roag/settlement/?profile=1',SETTLEMENT_URL:process.env.ROUND10_CANDIDATE_URL||'http://127.0.0.1:37644/roag/settlement/?profile=1',OPENING_BEFORE:inputs,OPENING_AFTER:inputs,OPENING_GROWTH_BEFORE:inputs,OPENING_GROWTH_AFTER:inputs};
function assertFocus(focus,name){if(!focus||!focus.focusButton)throw Error('Missing native district camera focus: '+name);}
let jobs=[];
if(phase==='matrix'){jobs.push(['initial',0]);for(const name of ['growth','towns','generated','max','content'])for(const speed of [0,1,4])jobs.push([name,speed]);}
else if(phase==='reverse')for(const name of ['towns','generated','max','content'])jobs.push([name,4]);
else if((phase==='diagnostics'||phase==='allocation'))for(const name of ['towns','max'])jobs.push([name,4]);
else if(phase==='ui')jobs=[['content',0,'menu'],['content',0,'room'],['content',0,'editor'],['content',0,'catalogue']];
else if(phase==='host')jobs=[['district-dense',4],['max',1],['content',0,'room']];
else if(phase==='room')jobs=[['content',0,'room']];
else if(phase==='editor')jobs=[['content',0,'editor'],['content',0,'catalogue']];
else if(phase==='district')jobs=[['district-generated',4],['district-dense',0],['district-dense',4]];
else if(phase==='final')jobs=[['growth',0],['growth',4],['towns',4],['generated',4],['max',1],['max',4],['content',4]];
else if(phase==='calibration')jobs=[['growth',0]];
else if(phase==='repeat')jobs=[['growth',0],['max',1]];
else if(phase==='pan')for(const name of ['max','content'])jobs.push([name,4]);
else throw Error('Unknown phase: '+phase);
for(const [name,speed,ui] of jobs){
 const dest=path.join(out,`${phase}-${name}-${speed}${ui?'-'+ui:''}`);fs.mkdirSync(dest,{recursive:true});
 const resultFile=path.join(dest,'results.json'),exitFile=path.join(dest,'exit.json'),expectedCount=phase==='calibration'?4:2;
 if(fs.existsSync(resultFile)&&fs.existsSync(exitFile)&&JSON.parse(fs.readFileSync(exitFile)).code===0&&JSON.parse(fs.readFileSync(resultFile)).length===expectedCount){console.log('Retained completed pair',dest);continue;}
 if(fs.existsSync(resultFile))fs.copyFileSync(resultFile,path.join(dest,'interrupted-'+Date.now()+'.json'));

 const env={...common,OPENING_CASES:name,OPENING_SPEEDS:String(speed),OPENING_BUILD_ORDER:process.env.ROUND10_BUILD_ORDER||((phase==='reverse'||phase==='repeat')?'candidate,control':'control,candidate')};
 if((name==='content'||phase==='pan')&&!ui)Object.assign(env,{OPENING_ZOOM:'2',OPENING_PAN_RIGHT:name==='content'?'20':'0'});
 if(phase==='district'||name.startsWith('district-')){const focus=JSON.parse(fs.readFileSync(path.join(inputs,'district-max-metadata.json'))).find(x=>x.name===name);assertFocus(focus,name);Object.assign(env,{OPENING_ZOOM:'2',OPENING_PAN_RIGHT:'0',OPENING_FOCUS_BUTTON:focus.focusButton,OPENING_FOCUS_INDEX:String(focus.focusIndex),OPENING_FOCUS_FIND:focus.focusFindId});}
 if(phase==='calibration')Object.assign(env,{SETTLEMENT_URL:common.OPENING_CONTROL_URL,OPENING_BUILD_ORDER:'control,candidate,candidate,control'});
 if(ui)env.OPENING_UI=ui;
 if(phase==='diagnostics'||phase==='allocation')env.OPENING_DIAGNOSTICS='1';
 if(phase==='allocation')Object.assign(env,{OPENING_INCLUDE_COLLECTED:'1',OPENING_FRESH_BROWSER:'1'});
 if(phase==='pan')env.OPENING_PAN_DURING='1';
 const result=spawnSync(process.execPath,[path.join(__dirname,'opening_profile_browser.cjs'),dest],{env,stdio:'inherit'});
 fs.writeFileSync(path.join(dest,'exit.json'),JSON.stringify({code:result.status,signal:result.signal,error:result.error?.message}));
 if(result.status!==0)process.exit(result.status||1);
}
console.log('PASS complete '+phase+' phase');
