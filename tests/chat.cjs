const {chromium}=require('playwright'), assert=require('node:assert/strict');
const fs=require('fs'),path=require('path');
(async()=>{
 const browser=await chromium.launch({executablePath:process.env.CHROME, args:['--no-sandbox']});
 try {
 const page=await browser.newPage({viewport:{width:375,height:667}});
 page.setDefaultTimeout(3000);
 page.on('pageerror',e=>console.error(e));
 page.on('console',m=>{if(m.type()==='error') console.error(m.text())});
 await page.addInitScript(()=>{
   window.calls=[];
   function fake(p){
     window.calls.push(p);
     const model=p.url.endsWith('/models');
     const data=model?{data:[{id:'model-test'}]}:p.url.endsWith('/messages')?{content:[{type:'text',text:'OK'}]}:{choices:[{message:{content:'OK'}}]};
     setTimeout(()=>window.receive(p.id,p.key==='bad'?401:200,JSON.stringify(data)),10);
   }
   window.Android={request:r=>fake(JSON.parse(r))};
   window.webkit={messageHandlers:{api:{postMessage:fake}}};
 });
 await page.goto('file://'+path.resolve('ui/index.html'));
 assert.equal(await page.locator('#provider option').count(),9);
 for(let i=0;i<8;i++){
   if(i===4) await page.evaluate(()=>delete window.Android);
   await page.selectOption('#provider',String(i));
   assert.equal(await page.inputValue('#key'),'');
   await page.fill('#key','dummy-'+i);await page.click('#load');
   await page.waitForFunction(()=>document.querySelector('#model').value==='model-test');
   await page.click('#start');
   await page.fill('#prompt','Halo');await page.click('#send');
   await page.waitForSelector('.assistant');
   assert.equal(await page.textContent('.assistant'),'OK');
   const [a,b]=await page.evaluate(()=>window.calls.slice(-2));
   assert(a.url.endsWith('/models')); assert.equal(a.key,'dummy-'+i);
   assert.equal(b.key,a.key);assert.equal(new URL(a.url).host,new URL(b.url).host);
   for(const f of ['ios/Main.swift','android/Main.java']) assert(fs.readFileSync(f,'utf8').includes(a.url.slice(0,-7)));
   assert.equal(JSON.parse(b.body).messages.length,1);
   await page.click('#back');
 }
 await page.fill('#key','bad');await page.click('#load');
 await page.waitForFunction(()=>document.querySelector('#notice').textContent.includes('ditolak'));
 await page.fill('#custom','custom-chat');await page.click('#start');
 await page.fill('#prompt','Ulangi');await page.click('#send');
 await page.waitForFunction(()=>document.querySelector('#state').textContent.includes('ditolak'));
 assert.equal(await page.inputValue('#prompt'),'Ulangi');
 await page.click('#back');await page.click('#clear');await page.selectOption('#provider','0');
 assert.equal(await page.inputValue('#key'),'');
 await page.selectOption('#provider','8');
 for(const bad of ['http://insecure.example/v1','https://a@other.example/v1','https://api.example/v1?key=x']){
   await page.fill('#base',bad);await page.check('#trusted');await page.fill('#key','dummy');await page.click('#load');
   assert.match(await page.textContent('#notice'),/Periksa Base URL/);
 }
 for(const format of ['openai','claude']){
   await page.selectOption('#format',format);
   await page.fill('#base','https://test.example:8443/proxy/v1/');
   assert.equal(await page.inputValue('#key'),'');
   await page.fill('#key','dummy-custom');
   await page.click('#load');assert.match(await page.textContent('#notice'),/Periksa Base URL/);
   await page.check('#trusted');await page.click('#load');
   await page.waitForFunction(()=>document.querySelector('#model').value==='model-test');
   await page.click('#start');await page.fill('#prompt','Tes');await page.click('#send');
   await page.waitForSelector('.assistant');
   const [a,b]=await page.evaluate(()=>window.calls.slice(-2));
   assert.equal(a.url,'https://test.example:8443/proxy/v1/models');
   assert.equal(b.url,'https://test.example:8443/proxy/v1/'+(format==='claude'?'messages':'chat/completions'));
   assert.equal(b.claude,format==='claude');
   await page.click('#back');
 }
 await page.fill('#base','https://new.example/v1');
 assert.equal(await page.inputValue('#key'),'');
 assert.equal(await page.isChecked('#trusted'),false);
 console.log('PASS custom endpoints, consent, key reset and both formats');
 console.log('PASS 8 providers, native URL parity, model list, chat, key isolation, failure and reset');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
