// uses a separate server and shortlist; never writes to the player's round-02 file.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const path=require('node:path');
const out=process.env.SPRITE_PICKER_OUT||'/tmp/roag-sprite-picker-round-02';
const url=process.env.SPRITE_PICKER_TEST_URL||'http://127.0.0.1:37615/';

(async()=>{
 await fs.writeFile(path.join(out,'test-selection.json'),'[]\n');
 const browser=await chromium.launch({executablePath:'/usr/bin/chromium',headless:true,args:['--no-sandbox']});
 try {
  const context=await browser.newContext({viewport:{width:1370,height:940},acceptDownloads:true});
  const page=await context.newPage();page.setDefaultTimeout(15000);
  const errors=[];page.on('pageerror',e=>errors.push(e.message));
  page.on('response',r=>{if(!r.ok()&&r.status()!==304)errors.push([r.status(),r.url()]);});
  await page.goto(url);
  await page.locator('#gallery .card').first().waitFor();
  const rows=await (await page.request.get(url+'sprites.json')).json();
  const summary=await (await page.request.get(url+'summary.json')).json();
  assert.equal(summary.integratedCount,70);assert.equal(summary.previousCount,70);
  assert.equal(await page.locator('#pick-count').textContent(),'0');
  assert.equal(await page.locator('#recommended-total').textContent(),String(summary.recommended));
  assert.equal(await page.locator('#gallery .card').count(),summary.recommended);
  const curated=rows.filter(r=>r.rank);
  assert(curated.every(r=>r.status==='unbound'));
  assert.equal(new Set(curated.map(r=>r.hash)).size,curated.length);
  assert.equal(curated[0].name,'Loom');
  const first=page.getByRole('button',{name:'Loom · urizen-onebit-r20-c033',exact:true});
  await page.screenshot({path:path.join(out,'desktop.png')});
  for (let i=0;i<summary.groups.length;i++) {
    const name=summary.groups[i],count=curated.filter(r=>r.group===name).length;
    await page.getByRole('button',{name:name+' '+count,exact:true}).click();
    await page.evaluate(()=>window.scrollTo(0,0));
    await page.screenshot({path:path.join(out,'category-'+(i+1)+'.png'),fullPage:true});
  }
  await page.getByRole('button',{name:'All categories 98',exact:true}).click();
  await first.click();
  await page.locator('#gallery .card').evaluateAll(cards=>cards.slice(1,65).forEach(c=>c.click()));
  await page.waitForFunction(()=>document.querySelector('#save-status').textContent.includes('saved locally'));
  const saved=await (await page.request.get(url+'api/shortlist')).json();
  assert.equal(saved.length,65,'Picks are not capped at50');
  await page.reload();await page.getByRole('button',{name:'Shortlist 65',exact:true}).click();
  assert.equal(await page.locator('#gallery .card[aria-pressed=true]').count(),65);
  const [download]=await Promise.all([page.waitForEvent('download'),page.getByRole('button',{name:'Export picks',exact:true}).click()]);
  const exported=JSON.parse(await fs.readFile(await download.path(),'utf8'));
  assert.equal(exported.schema,2);assert.equal(exported.round,2);assert.equal(exported.count,65);
  assert.deepEqual(exported.sprites.map(r=>r.id),saved);
  assert.deepEqual(exported.sprites[0].rect,[430,261,12,12]);
  await first.click();await page.waitForFunction(()=>document.querySelector('#save-status').textContent.includes('saved locally'));
  assert.equal(await page.locator('#pick-count').textContent(),'64');
  await page.getByRole('button',{name:/^All unused /}).click();
  await page.getByRole('searchbox').fill('urizen-onebit-r14-c000');
  assert.equal(await page.locator('#gallery .card').count(),0,'Integrated dog is excluded');
  await page.getByRole('searchbox').fill('urizen-onebit-r20-c033');
  assert.equal(await page.locator('#gallery .card').count(),1);
  await page.getByRole('searchbox').fill('');
  await page.getByRole('button',{name:'Extra review sheets 1,836',exact:true}).click();
  assert.equal(await page.locator('#gallery .card').count(),70);
  await page.getByRole('button',{name:'Load more',exact:true}).click();
  assert.equal(await page.locator('#gallery .card').count(),140);
  await page.getByRole('button',{name:'Used-art variants 26',exact:true}).click();
  assert.equal(await page.locator('#gallery .card').count(),26);
  await page.getByRole('button',{name:/^Recommended /}).click();
  await page.getByRole('button',{name:'Homes & shared interiors 17',exact:true}).click();
  await page.screenshot({path:path.join(out,'interiors.png')});
  await page.getByRole('button',{name:'Wildlife & husbandry 12',exact:true}).click();
  await page.screenshot({path:path.join(out,'wildlife.png')});
  await page.setViewportSize({width:390,height:844});
  await page.getByRole('button',{name:/^Recommended /}).click();
  assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
  await page.evaluate(()=>window.scrollTo(0,0));
  await page.screenshot({path:path.join(out,'mobile.png')});
  await page.getByRole('combobox',{name:'Sprite category'}).selectOption('Wildlife & husbandry');
  assert.equal(await page.locator('#gallery .card').count(),12);
  await page.locator('#gallery').scrollIntoViewIfNeeded();
  await page.screenshot({path:path.join(out,'mobile-sprites.png')});
  assert.deepEqual(errors,[]);
  const headers={'Content-Type':'application/json','Origin':url.slice(0,-1)};
  const old=await (await page.request.get(url+'api/shortlist')).text();
  for(const [data,h,code] of [
   [['missing-sprite-id'],headers,400],
   [[saved[0],saved[0]],headers,400],
   [[saved[0]],{...headers,Origin:'http://example.invalid'},403],
   [[saved[0]],{...headers,'Content-Type':'text/plain'},403],
  ]) {
   const res=await page.request.put(url+'api/shortlist',{headers:h,data:JSON.stringify(data)});
   assert.equal(res.status(),code);
   assert.equal(await (await page.request.get(url+'api/shortlist')).text(),old);
  }
  console.log('PASS70/70 integration coverage,98 distinct unused recommendations,ranked categories,65 selections,autosave,reload,exact export,removal,search,used-crop exclusion,extra-sheet pagination,separate duplicate variants,desktop/mobile layout and invalid/cross-origin writes preserving saved choices.');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
