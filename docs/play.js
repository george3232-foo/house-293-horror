'use strict';
const el=id=>document.getElementById(id);
const start=el('start'),canvas=el('canvas'),statusLine=el('state');
const touch=matchMedia('(pointer:coarse)').matches||navigator.maxTouchPoints>0;
const pad=el('playpad'),expand=el('expand');
let mode='loading',failed=false,started=false;
let engine;
function fail(message){
  failed=true;
  el('cover').hidden=false;el('meter').hidden=true;pad.hidden=true;expand.hidden=true;
  start.hidden=false;start.textContent='Try again';statusLine.textContent=message;
}
function showGame(){
  if(failed)return;
  el('cover').hidden=true;
  canvas.focus({preventScroll:true});
  if(mode==='loading')window.gameMode('title');
}
window.gameMode=function(next){
  if(next!=='play')resetPad();
  mode=next;document.body.dataset.screen=mode;
  pad.hidden=!touch||mode!=='play';expand.hidden=mode==='play'||!document.fullscreenEnabled;
};
expand.onclick=async()=>{
  if(document.fullscreenElement)await document.exitFullscreen();
  else await document.documentElement.requestFullscreen();
  canvas.focus();
};
canvas.oncontextmenu=e=>e.preventDefault();
canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();fail('The browser lost graphics memory. Close other 3D tabs and try again.');});
async function request(path){
  const r=await fetch(path);
  if(!r.ok)throw new Error(`${path} returned ${r.status}`);
  return r;
}
async function decompress(path,expected){
  for(let attempt=0;attempt<3;attempt++){
    try{
      const r=await request(path);
      const packed=await r.arrayBuffer();
      if(packed.byteLength!==expected)throw new Error('Incomplete download');
      const stream=new Blob([packed]).stream().pipeThrough(new DecompressionStream('gzip'));
      return new Uint8Array(await new Response(stream).arrayBuffer());
    }catch(e){if(attempt===2)throw e;}
  }
}
async function launch(){
  if(failed){location.reload();return;}
  if(started)return;
  started=true;
  try{
    if(!window.Engine||!window.WebAssembly||!window.DecompressionStream)throw new Error('Use a current browser with WebAssembly and gzip support.');
    if(!Engine.isWebGLAvailable(2))throw new Error('Enable WebGL 2 and hardware acceleration in your browser.');
    start.hidden=true;el('meter').hidden=false;statusLine.textContent='Starting the engine…';
    const [manifest,info]=await Promise.all(['scene.json','engine.json'].map(async p=>(await request(p)).json()));
    const total=manifest.total+info.game+info.wasm;
    let done=0;
    function progress(count){
      done+=count;el('progress').value=done/total;
      statusLine.textContent=`Loading the house · ${Math.floor(done/1048576)} / ${Math.ceil(total/1048576)} MiB`;
    }
    engine=new Engine({executable:'house',canvas,canvasResizePolicy:2,focusCanvas:true,
      onPrint:(...line)=>{console.log(...line);if(String(line[0]).startsWith('READY '))requestAnimationFrame(()=>requestAnimationFrame(showGame));},
      onExit:()=>{if(!failed)location.reload();},
      onPrintError:(...line)=>console.error(...line)});
    await engine.init('house');progress(info.wasm);
    const pack=await decompress('game.bin?v='+info.revision,info.game);
    engine.copyToFS('house.pck',pack.buffer);progress(info.game);
    const queue=manifest.groups.slice(),partial=new Map();
    async function worker(){
      while(queue.length){
        const group=queue.shift();
        const data=await decompress(group.url,group.bytes);
        let cursor=0;
        for(const piece of group.pieces){
          const {offset,bytes,length,name}=piece;
          const src=data.subarray(cursor,cursor+bytes);cursor+=bytes;
          if(length===bytes)engine.copyToFS('/estate/'+name,src);
          else{
            if(!partial.has(name))partial.set(name,{data:new Uint8Array(length),count:0});
            const target=partial.get(name);target.data.set(src,offset);target.count+=bytes;
            if(target.count===length){engine.copyToFS('/estate/'+name,target.data.buffer);partial.delete(name);}
          }
        }
        if(cursor!==data.length)throw new Error('Scene data length mismatch');
        progress(group.bytes);
      }
    }
    await Promise.all(Array.from({length:4},worker));
    if(partial.size)throw new Error('Incomplete room geometry');
    statusLine.textContent='Preparing the rooms and lighting…';
    await engine.start({args:['--main-pack','house.pck']});
  }catch(e){console.error(e);fail(e.message||'Unable to start. Please retry.');}
}
start.addEventListener('click',launch);
// A single Godot input path serves touch buttons, keyboard and the pause overlay.
const controls=window.estateControls={x:0,y:0,dx:0,dy:0,crouch:false,touch};
const look=el('look'),stick=el('stick');
function resetPad(){
  controls.x=controls.y=controls.dx=controls.dy=0;
  controls.crouch=false;stick.firstElementChild.style.transform='';
}
function pointerZone(node,begin,drag,release){
  let owner=null;
  node.onpointerdown=e=>{
    if(owner!==null)return;
    owner=e.pointerId;node.setPointerCapture(owner);e.preventDefault();begin(e);
  };
  node.onpointermove=e=>{if(e.pointerId===owner)drag(e);};
  node.onlostpointercapture=e=>{if(e.pointerId===owner){owner=null;release();}};
}
function move(e){
  const bounds=stick.getBoundingClientRect();
  const x=e.clientX-bounds.left-bounds.width/2,y=e.clientY-bounds.top-bounds.height/2;
  const strength=Math.max(Math.hypot(x,y),bounds.width*.35);
  controls.x=x/strength;controls.y=-y/strength;
  stick.firstElementChild.style.transform=`translate(${controls.x*37}px,${-controls.y*37}px)`;
}
pointerZone(stick,move,move,()=>{controls.x=controls.y=0;stick.firstElementChild.style.transform='';});
let prev;
pointerZone(look,e=>prev=e,e=>{
  controls.dx+=(e.clientX-prev.clientX)*2.45;controls.dy+=(e.clientY-prev.clientY)*2.45;prev=e;
},()=>prev=null);
for(const button of pad.querySelectorAll('button')){
  const action=button.dataset.act;
  pointerZone(button,()=>{
    if(action==='crouch')controls.crouch=true;
    else window.houseAction?.(action);
  },()=>{},()=>{
    if(action==='use')window.houseAction?.('release');
    if(action==='crouch')controls.crouch=false;
  });
}
window.addEventListener('blur',resetPad);
document.addEventListener('pointerlockchange',()=>{
  if(!document.pointerLockElement&&!touch&&mode==='play')window.houseAction?.('pause');
});
