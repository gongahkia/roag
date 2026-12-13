const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');
const out = process.env.ROUND3_OUT || '/var/tmp/roag-round3-completion/atlas';
const fixtures = JSON.parse(fs.readFileSync(path.join(out, 'fixtures.json')));
const url = process.env.SETTLEMENT_URL || 'http://127.0.0.1:37612/roag/settlement/';
(async () => {
  for (const mode of (process.argv.slice(2).length?process.argv.slice(2):['Survival', 'Creative'])) {
    const browser = await chromium.launch({executablePath:'/usr/bin/chromium', headless:true, args:['--no-sandbox']});
    try {
      const page = await browser.newPage({viewport:{width:1320,height:940}});
      const errors=[];
      page.on('pageerror', e=>errors.push(e.message));
      page.on('response', r=>{if(r.status()>=400)errors.push(`${r.status()} ${r.url()}`);});
      await page.route('**/round3-fixture', r=>r.fulfill({contentType:'text/html',body:'<script src="/roag/settlement/platform.js"></script>'}));
      await page.goto(url+'round3-fixture');
      await page.evaluate(s=>window.settlementPlatform.save(s),fixtures[mode]);
      await page.goto(url);
      await page.locator('#loading').waitFor({state:'detached',timeout:180000});
      const placeholder=page.locator('flt-semantics-placeholder');
      if(await placeholder.count())await placeholder.press('Enter');
      await page.getByRole('button',{name:/^Region(?: ·|$)/}).waitFor({timeout:180000});
      const state=()=>page.evaluate(()=>window.settlementPlatform.load());
      const before=await state();
      const rooms=[[2,'Reading Room',['Scroll','Written scroll','Calendar','Flower sign','Small table','Padded chair','Stepped-back chair','Desert illustration','Hills illustration','Plains illustration','Camp illustration','Tent illustration','Volcano illustration']],
        [5,'Music Hall',['Guitar','Balalaika','Candelabrum','Hanging light','Furnished table','Fork','Plate']],
        [8,'Market',['Open chest','Full chest','Mug','Bowl','Bottle','Teapot','Cooking pot','Mushroom display','Carrot display','Apple display','Cherries display','Pumpkin display','Pear display','Cabbage display','Strawberry display']], [11,'Inn',['Cheese display','Meat display','Egg display','Acorn display','Shrimp display','Banana display','Soup display','Rice display','Stew display','Cookie display','Milk display']]];
      for(const [x,label,objects] of rooms){
        const w=await page.getByRole('group',{name:'Settlement world',exact:true}).boundingBox();
        await page.mouse.click(w.x+w.width/2+(x+.5-Math.max(9,(w.width/2-24)/48))*48,w.y+w.height/2+48);
        await page.getByText(label+' interior',{exact:true}).waitFor();
        const snapshot=await page.locator('body').ariaSnapshot();
        for(const object of objects)assert(snapshot.includes(object),object);
        await page.screenshot({path:path.join(out,`${mode}-${label.replaceAll(' ','-')}.png`)});
        await page.keyboard.press('Escape');
        await page.getByText(label+' interior',{exact:true}).waitFor({state:'detached'});
        assert.equal(await state(),before,'Opening rooms must not change saved state');
      }
      await page.reload();
      await page.locator('#loading').waitFor({state:'detached',timeout:180000});
      assert.equal(await state(),before,'Exact reload');
      assert.deepEqual(errors,[]);
      fs.writeFileSync(path.join(out,mode+'-browser.json'),JSON.stringify({mode,passed:true,errors,provisionDisplays:11,atlasIllustrations:6,exactReload:true},null,2));
      console.log(`PASS ${mode}: four rooms with eleven provision displays and six atlas illustrations, Escape, unchanged save and exact reload; no browser/HTTP errors`);
    } finally {await browser.close();}
  }
})().catch(e=>{console.error(e);process.exitCode=1;});
