'use strict';
const $ = id => document.getElementById(id);
const providers = [
  ['DeepSeek','api.deepseek.com',''],
  ['OpenAI','api.openai.com','/v1'],
  ['Claude','api.anthropic.com','/v1'],
  ['Gemini','generativelanguage.googleapis.com','/v1beta/openai'],
  ['Groq','api.groq.com','/openai/v1'],
  ['OpenRouter','openrouter.ai','/api/v1'],
  ['Mistral','api.mistral.ai','/v1'],
  ['xAI','api.x.ai','/v1']
];
const sessions = new Map();
let index = 0, sequence = 0, pending = null, history = [], current = '';
providers.forEach(([name],i) => $('provider').add(new Option(name,i)));
function session(){
  if(!sessions.has(index)) sessions.set(index,{key:'',models:[],threads:new Map(),selected:''});
  return sessions.get(index);
}
function message(status){
  return ({401:'API key ditolak. Periksa kunci dan provider.',403:'Akses ditolak. Periksa izin API key.',402:'Saldo provider tidak cukup.',429:'Kuota atau batas permintaan tercapai. Coba lagi nanti.',400:'Permintaan ditolak. Periksa model dan panjang chat.',404:'Model atau layanan tidak tersedia.',0:'Koneksi gagal. Periksa internet Anda.'})[status] || 'Permintaan gagal (HTTP '+status+').';
}
function busy(value){
  for(const id of ['provider','key','load','model','custom','start','send','reset','back','clear','prompt']) $(id).disabled=value;
}
function request(kind,body,done,rollback){
  if(pending) return;
  const s=session(), id=++sequence;
  const [,host,prefix]=providers[index];
  const url='https://'+host+prefix+(kind==='models'?'/models':index===2?'/messages':'/chat/completions');
  const target=kind==='models'?'notice':'state';
  $(target).textContent=kind==='models'?'Mengambil model…':'Menunggu jawaban…';
  busy(true);
  pending={id,target,done,rollback,timer:setTimeout(()=>window.receive(id,0,''),125000)};
  const payload={id,url,key:s.key,body:body?JSON.stringify(body):''};
  try {
    if(window.Android) window.Android.request(JSON.stringify(payload));
    else window.webkit.messageHandlers.api.postMessage(payload);
  } catch { window.receive(id,0,''); }
}
window.receive = (id,status,raw) => {
  if(!pending || pending.id!==id) return;
  const {target,done,rollback,timer}=pending;
  clearTimeout(timer); pending=null; busy(false);
  $(target).textContent='';
  if(status<200||status>=300){$(target).textContent=message(status);if(rollback)rollback();return;}
  try{ done(JSON.parse(raw)); }
  catch { if(rollback)rollback(); $(target).textContent='Format balasan tidak didukung. Coba model chat lain.'; }
};
function displayModels(){
  const s=session(), menu=$('model');
  menu.replaceChildren();
  for(const name of s.models) menu.add(new Option(name,name));
  menu.add(new Option('Masukkan ID model sendiri',''));
  if(s.models.includes(s.selected)) menu.value=s.selected;
  $('custom').hidden=!!menu.value;
  $('custom').value=menu.value?'':s.selected;
}
function configure(){
  $('setup').hidden=false; $('chat').hidden=true;
  $('key').type='password'; $('show').textContent='Lihat';
  $('key').value=session().key;
  $('domain').textContent='Tujuan kunci dan pesan · '+providers[index][1];
  $('caption').textContent='Direct API';
  $('notice').textContent=''; $('prompt').value='';
  displayModels();
}
$('provider').onchange=()=>{index=Number($('provider').value);configure();};
$('key').oninput=()=>{
  const key=$('key').value.trim();
  sessions.delete(index); session().key=key;displayModels();$('notice').textContent='';
};
$('show').onclick=()=>{
  const reveal=$('key').type==='password';
  $('key').type=reveal?'text':'password';$('show').textContent=reveal?'Sembunyikan':'Lihat';
};
$('model').onchange=()=>{$('custom').hidden=!!$('model').value;};
function ready(){
  if(!/^[!-~]+$/.test(session().key)){$('notice').textContent='Masukkan API key yang valid.';return false;}
  return true;
}
$('load').onclick=()=>{
  if(!ready())return;
  request('models',null,data=>{
    const ids=data.data.map(x=>x.id).filter(id=>typeof id==='string'&&id.length);
    const s=session();
    s.models=[...new Set(ids)].sort((a,b)=>rank(a)-rank(b)||a.localeCompare(b));
    displayModels();
    $('notice').textContent=s.models.length?s.models.length+' model tersedia. Pilih model chat.':'Masukkan ID model secara manual.';
  });
};
function rank(id){
  if(/embed|moderation|image|audio|tts|transcri|realtime|whisper|dall-e|rerank|video|guard|sora/i.test(id))return 2;
  if(/deepseek.*(flash|chat)|gpt-4o-mini|gemini.*flash|claude.*sonnet|mistral-small/i.test(id))return 0;
  return 1;
}
function draw(){
  const thread=$('thread');thread.replaceChildren();
  if(!history.length){
    const intro=document.createElement('p');intro.textContent='Mulai chat dengan '+current+'.';thread.append(intro);
  }
  for(const item of history){
    const bubble=document.createElement('div');bubble.className='bubble '+item.role;
    bubble.textContent=item.content;thread.append(bubble);
  }
  thread.scrollTop=thread.scrollHeight;
}
$('start').onclick=()=>{
  if(!ready())return;
  current=$('model').value||$('custom').value.trim();
  if(!current){$('notice').textContent='Ambil daftar model atau isi ID model.';return;}
  const s=session();s.selected=current;
  if(!s.threads.has(current))s.threads.set(current,[]);
  history=s.threads.get(current);
  $('active').textContent=current;$('caption').textContent=providers[index][0];
  $('setup').hidden=true;$('chat').hidden=false;$('state').textContent='';draw();
};
$('back').onclick=configure;
$('reset').onclick=()=>{history.length=0;$('prompt').value='';$('state').textContent='';draw();};
$('clear').onclick=()=>{sessions.clear();history=[];current='';$('thread').replaceChildren();configure();$('notice').textContent='Semua kunci dan chat dihapus.';};
$('send').onclick=()=>{
  const content=$('prompt').value.trim(); if(!content||pending)return;
  const item={role:'user',content},body={model:current,messages:[...history.slice(-20),item]};
  if(index===2)body.max_tokens=4096;
  history.push(item);draw();$('prompt').value='';
  request('chat',body,data=>{
    const answer=index===2?data.content.filter(x=>x.type==='text').map(x=>x.text).join('\n'):data.choices[0].message.content;
    if(typeof answer!=='string'||!answer.trim())throw Error();
    history.push({role:'assistant',content:answer});draw();
  },()=>{history.pop();draw();$('prompt').value=content;});
};
configure();
