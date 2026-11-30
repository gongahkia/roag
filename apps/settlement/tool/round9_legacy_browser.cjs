const {chromium}=require('playwright'),assert=require('node:assert/strict'),fs=require('node:fs');
(async()=>{const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});try{
 const page=await browser.newPage({viewport:{width:1280,height:900}}),errors=[];page.on('pageerror',e=>errors.push(e.message));
 const btn=name=>page.getByRole('button',{name,exact:true}),raw=()=>page.evaluate(()=>settlementPlatform.load()),state=async()=>JSON.parse(await raw());
 const ready=async()=>{await page.waitForFunction(()=>!document.querySelector('#loading')&&window.settlementMetrics,{},{timeout:120000});await page.evaluate(()=>document.querySelector('flt-semantics-placeholder')?.click());await btn('Landscape menu').waitFor();};
 await page.goto((process.env.SETTLEMENT_URL||'http://127.0.0.1:37642/roag/settlement/')+'qa/legacy.html');await ready();
 const before=await state();assert(!Object.hasOwn(before,'journeyVersion'));
 const identities=r=>r.towns[0].colony.colony.residents.map(p=>[p.id,p.name,p.people,p.bodyId,p.palette]);
 await btn('Landscape menu').click();await page.getByRole('menuitem',{name:'Welcome regional communities',exact:true}).click();
 const after=await state();assert.equal(after.journeyVersion,1);assert.deepEqual(identities(after),identities(before));
 await page.waitForFunction(()=>settlementMetrics.lifeLayoutBuilds>0);const builds=await page.evaluate(()=>settlementMetrics.lifeLayoutBuilds);await page.waitForTimeout(1800);assert.equal(await page.evaluate(()=>settlementMetrics.lifeLayoutBuilds),builds);
 const saved=await raw();await page.reload();await ready();assert.equal(await raw(),saved);assert.deepEqual(errors,[]);
 fs.writeFileSync('/var/tmp/roag-round9/legacy-browser.json',JSON.stringify({passed:true,identitiesPreserved:identities(after).length,explicitOptIn:true,exactReload:true,layoutBuildsStable:builds,pageErrors:errors},null,2));console.log('PASS old-world opt-in, identities, cache stability and exact reload');
}finally{await browser.close();}})().catch(e=>{console.error(e);process.exitCode=1});
