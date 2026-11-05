/* Editable, deterministic product film. Node Canvas + FFmpeg; no cloud render. */
const fs = require('node:fs');
const path = require('node:path');
const {spawn, execFileSync} = require('node:child_process');
const {once} = require('node:events');
let canvas;
try { canvas = require('@napi-rs/canvas'); }
catch { canvas = require('/Users/aftab/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/@napi-rs/canvas'); }
const {createCanvas, loadImage, GlobalFonts} = canvas;
const ROOT = path.resolve(__dirname, '..');
const OUT = path.join(__dirname, 'output', 'v2');
const WORK = path.join(__dirname, 'work');
const W = 1080, H = 1350, FPS = 30;
const C = {ink:'#12201d',forest:'#146b55',deep:'#092c24',dark:'#061d18',mint:'#c4ead7',paper:'#f7f8f5',white:'#ffffff',muted:'#60736b',line:'#d8e1da'};
GlobalFonts.registerFromPath(path.join(__dirname,'assets/dm-sans.ttf'), 'Promo');
const assets = {};
const clamp = x => Math.max(0,Math.min(1,x));
const ease = x => 1-Math.pow(1-clamp(x),3);
const smooth = x => {x=clamp(x);return x*x*(3-2*x)};
const lerp = (a,b,t) => a+(b-a)*t;

function rr(ctx,x,y,w,h,r,fill) {
  ctx.beginPath();ctx.roundRect(x,y,w,h,r);
  if(fill){ctx.fillStyle=fill;ctx.fill()}
}
function txt(ctx,text,x,y,size=40,color=C.ink,weight=500,align='left') {
  ctx.fillStyle=color;ctx.font=`${weight} ${size}px Promo, Fallback`;
  ctx.textAlign=align;ctx.textBaseline='alphabetic';ctx.fillText(text,x,y);
}
function tracked(ctx,text,x,y,size=20,color=C.muted,spacing=3) {
  ctx.fillStyle=color;ctx.font=`600 ${size}px Promo, Fallback`;
  ctx.textAlign='left';ctx.textBaseline='alphabetic';
  for(const letter of text){ctx.fillText(letter,x,y);x+=ctx.measureText(letter).width+spacing}
}
function cover(ctx,img,x,y,w,h,zoom=1,px=.5,py=.5){
  const ratio=Math.max(w/img.width,h/img.height)*zoom;
  const iw=img.width*ratio,ih=img.height*ratio;
  ctx.drawImage(img,x-(iw-w)*px,y-(ih-h)*py,iw,ih);
}
function imageCard(ctx,img,x,y,w,h,{radius=30,zoom=1,shadow=true,px=.5,py=.5}={}){
  if(shadow){ctx.save();ctx.shadowColor='#001c1820';ctx.shadowBlur=42;ctx.shadowOffsetY=20;rr(ctx,x,y,w,h,radius,C.white);ctx.restore()}
  ctx.save();rr(ctx,x,y,w,h,radius);ctx.clip();cover(ctx,img,x,y,w,h,zoom,px,py);ctx.restore();
}
function alpha(ctx,a,fn){ctx.save();ctx.globalAlpha*=clamp(a);fn();ctx.restore()}
function enter(ctx,t,delay,fn,dy=24){const p=ease((t-delay)/.65);ctx.save();ctx.globalAlpha*=p;ctx.translate(0,(1-p)*dy);fn();ctx.restore()}
function line(ctx,x1,y1,x2,y2,color,width=2){ctx.beginPath();ctx.moveTo(x1,y1);ctx.lineTo(x2,y2);ctx.strokeStyle=color;ctx.lineWidth=width;ctx.stroke()}
function check(ctx,x,y,size=14,color=C.forest){ctx.beginPath();ctx.moveTo(x-size*.7,y);ctx.lineTo(x-size*.15,y+size*.5);ctx.lineTo(x+size*.8,y-size*.65);ctx.strokeStyle=color;ctx.lineWidth=3;ctx.lineCap='round';ctx.lineJoin='round';ctx.stroke()}
function arrow(ctx,x,y,color=C.mint,size=30){line(ctx,x-size,y,x+size,y,color,3);line(ctx,x+size,y,x+size-14,y-14,color,3);line(ctx,x+size,y,x+size-14,y+14,color,3)}

function bg(ctx,dark=false,t=0){
  ctx.fillStyle=dark?C.deep:C.paper;ctx.fillRect(0,0,W,H);
  if(dark){
    const g=ctx.createRadialGradient(960,400,5,700,600,1030);
    g.addColorStop(0,'#175e4b55');g.addColorStop(.7,'#0b322a00');g.addColorStop(1,'#03130f66');ctx.fillStyle=g;ctx.fillRect(0,0,W,H);
    ctx.strokeStyle='#b4e8cc0c';ctx.lineWidth=1;
    for(let i=0;i<5;i++){ctx.beginPath();ctx.arc(1060,600,230+i*130+8*Math.sin(t*.4),0,Math.PI*2);ctx.stroke()}
  }
}
function brand(ctx,dark=false,section=''){
  imageCard(ctx,assets.logo,64,55,48,48,{radius:12,shadow:false});
  txt(ctx,'PrivacyCam',128,89,28,dark?C.paper:C.ink,600);
  if(section){ctx.textAlign='right';ctx.fillStyle=dark?'#b1cdbf':C.muted;ctx.font='500 19px Promo';ctx.fillText(section,1016,88)}
}
function footer(ctx,dark=false,label='Review before sharing.'){
  line(ctx,64,1252,1016,1252,dark?'#b3d5c026':C.line,1);
  txt(ctx,label,64,1298,22,dark?'#bed6c9':C.muted,400);
  tracked(ctx,'PRIVATE BY DESIGN',749,1298,17,dark?'#9ebdaf':C.muted,1.8);
}
function pill(ctx,label,x,y,w,{dark=false,active=false}={}){
  rr(ctx,x,y,w,49,24,active?(dark?C.mint:C.forest):(dark?'#ffffff10':'#e5ede7'));
  txt(ctx,label,x+w/2,y+33,21,active?(dark?C.deep:C.white):(dark?C.paper:C.forest),500,'center');
}
function phone(ctx,img,x,y,w,{angle=0,alphaValue=1}={}){
  const h=w*(2532/1170)+20;
  ctx.save();ctx.globalAlpha*=alphaValue;ctx.translate(x+w/2,y+h/2);ctx.rotate(angle);
  ctx.shadowColor='#032d2433';ctx.shadowBlur=50;ctx.shadowOffsetY=24;
  rr(ctx,-w/2-9,-h/2-9,w+18,h+18,47,C.ink);
  ctx.shadowColor='transparent';rr(ctx,-w/2,-h/2,w,h,39,C.paper);
  ctx.save();rr(ctx,-w/2,-h/2,w,h,39);ctx.clip();ctx.drawImage(img,-w/2,-h/2+10,w,h-20);ctx.restore();
  line(ctx,-w/2+14,-h/2+2,w/2-14,-h/2+2,'#ffffff55',1);
  ctx.restore();return h;
}

const scenes=require('./scenes-v2.cjs')({assets,C,W,H,txt,tracked,rr,line,cover,imageCard,phone,alpha,clamp,ease,smooth,lerp,bg});
const master=createCanvas(W,H),mc=master.getContext('2d');
function renderAt(t){
  t=Math.min(29.999,Math.max(0,t));
  const scene=scenes.find(s=>t<s.end);
  mc.globalAlpha=1;mc.clearRect(0,0,W,H);scene.draw(mc,t-scene.start);
  return master;
}

async function loadAssets(){
  const files={
    logo:'assets/app_icon.png',groupBefore:'assets/images/4_1.webp',groupAfter:'assets/images/4_2.webp',
    carBefore:'assets/images/1_1.webp',carAfter:'assets/images/1_2.webp',
    pdfBefore:'assets/onboarding/pdf_original_1.webp',pdfAfter:'assets/onboarding/pdf_protected_1.webp',
    photoReview:'promo/assets/photo-review.png',photoEditor:'promo/assets/photo-editor.png',pdfEditor:'promo/assets/pdf-editor.png',
    facesAfter:'promo/assets/faces-protected-v2.png',childrenBefore:'promo/assets/children-original-v2.png',childrenAfter:'promo/assets/children-protected-v2.png',qrBefore:'promo/assets/qr-original-v2.png',qrAfter:'promo/assets/qr-protected-v2.png'
  };
  for(const [key,file] of Object.entries(files)){
    const local=path.join(__dirname,'assets',path.basename(file));
    assets[key]=await loadImage(fs.existsSync(local)?local:path.join(ROOT,file));
  }

}

function originalSoundtrack(file){
  const sr=48000,duration=30,n=sr*duration;
  const left=new Float32Array(n),right=new Float32Array(n);
  const chords=[[146.832,174.614,220],[116.541,146.832,174.614],[130.813,174.614,220],[130.813,164.814,195.998],[146.832,174.614,220]];
  // Soft detuned pads, restrained plucked notes, and a low pulse. Entirely synthesized here.
  for(let i=0;i<n;i++){
    const t=i/sr,ci=Math.min(4,Math.floor(t/6)),u=t%6;
    const env=smooth(u/.65)*smooth((6-u)/.9)*.027;
    let l=0,r=0;
    for(const f of chords[ci]){
      l+=(Math.sin(2*Math.PI*f*.998*t)+.28*Math.sin(2*Math.PI*f*2*t))*env;
      r+=(Math.sin(2*Math.PI*f*1.002*t)+.28*Math.sin(2*Math.PI*f*2.002*t))*env;
    }
    const beat=t%(.5),pulse=Math.sin(2*Math.PI*(47*beat+4*(1-Math.exp(-22*beat))))*Math.exp(-beat*19)*.07;
    const step=Math.floor(t/.5),pt=t%(.5),note=[440,523.251,587.33,659.255,523.251,440,391.995,523.251][step%8];
    const pluck=Math.sin(2*Math.PI*note*pt)*Math.exp(-pt*10)*Math.min(1,pt/.005)*.035;
    const fade=smooth(t/.8)*smooth((duration-t)/1.4);
    const pace=smooth((t-2.7)/1.1);
    left[i]=(l*.7+pulse*pace+pluck*.8*pace)*fade;right[i]=(r*.7+pulse*pace+pluck*pace)*fade;
  }
  // Sparse soft confirmation sounds on picture changes.
  for(const when of [1.55,3.8,6.4,9.5,12.65,15.46,18.3,18.58,22.55,26.1]){
    const start=Math.round(when*sr);
    for(let j=0;j<sr*.3&&start+j<n;j++){
      const t=j/sr,s=Math.sin(2*Math.PI*(880*t-240*t*t))*Math.exp(-t*26)*.055*Math.min(1,t/.004);
      left[start+j]+=s;right[start+j]+=s*.85;
    }
  }
  for(let i=sr*.17;i<n;i++){left[i]+=right[i-Math.round(sr*.17)]*.08;right[i]+=left[i-Math.round(sr*.23)]*.07||0}
  const pcm=Buffer.alloc(n*4);
  for(let i=0;i<n;i++){pcm.writeInt16LE(Math.round(Math.tanh(left[i])*32767),i*4);pcm.writeInt16LE(Math.round(Math.tanh(right[i])*32767),i*4+2)}
  const header=Buffer.alloc(44);header.write('RIFF');header.writeUInt32LE(36+pcm.length,4);header.write('WAVEfmt ',8);header.writeUInt32LE(16,16);header.writeUInt16LE(1,20);header.writeUInt16LE(2,22);header.writeUInt32LE(sr,24);header.writeUInt32LE(sr*4,28);header.writeUInt16LE(4,32);header.writeUInt16LE(16,34);header.write('data',36);header.writeUInt32LE(pcm.length,40);
  fs.writeFileSync(file,Buffer.concat([header,pcm]));
}

async function encode(name,duration,mapTime){
  const dest=path.join(OUT,name),sound=path.join(WORK,'soundtrack-v2.wav');
  const ff=spawn('ffmpeg',['-y','-hide_banner','-loglevel','warning','-f','rawvideo','-pixel_format','rgba','-video_size',`${W}x${H}`,'-framerate',`${FPS}`,'-i','pipe:0','-i',sound,'-map','0:v','-map','1:a','-t',`${duration}`,'-c:v','libx264','-preset','medium','-crf','18','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-af',`afade=t=out:st=${duration-1}:d=1,loudnorm=I=-20:TP=-2:LRA=7`,'-ar','48000','-movflags','+faststart','-metadata','title=PrivacyCam — What if your photos could keep a secret?',dest],{stdio:['pipe','ignore','inherit']});
  let pipeError;
  ff.stdin.on('error',e=>{pipeError=e});
  for(let f=0;f<duration*FPS;f++){
    if(pipeError)throw pipeError;
    renderAt(mapTime(f/FPS));
    if(!ff.stdin.write(master.data()))await once(ff.stdin,'drain');
    if(f%(FPS*5)===0)console.log(`${name}: ${f/FPS}/${duration}s`);
  }
  ff.stdin.end();const [code]=await once(ff,'close');if(code!==0)throw new Error(`FFmpeg exited ${code}`);
  console.log(`Saved ${dest}`);
}

async function stills(){
  const times=[2.4,5.6,8.1,11.1,14.1,16.7,20.1,24.4,28.5];
  const sheet=createCanvas(1080,1215),sc=sheet.getContext('2d');sc.fillStyle='#e8ede7';sc.fillRect(0,0,1080,1215);
  for(let i=0;i<times.length;i++){
    renderAt(times[i]);const png=master.toBuffer('image/png');fs.writeFileSync(path.join(OUT,`frame-${i+1}.png`),png);
    const x=(i%4)*270,y=Math.floor(i/4)*405;
    sc.drawImage(await loadImage(png),x,y,270,337.5);txt(sc,`${times[i].toFixed(1)} s`,x+14,y+371,20,C.ink,500);
  }
  fs.writeFileSync(path.join(OUT,'contact-sheet.png'),sheet.toBuffer('image/png'));
  renderAt(2.6);fs.writeFileSync(path.join(OUT,'privacycam-cover-v2.png'),master.toBuffer('image/png'));
}

(async()=>{
  fs.mkdirSync(OUT,{recursive:true});fs.mkdirSync(WORK,{recursive:true});
  await loadAssets();await stills();
  if(process.argv.includes('--stills'))return;
  originalSoundtrack(path.join(WORK,'soundtrack-v2.wav'));
  await encode('privacycam-reddit-v2-30s.mp4',30,t=>t);
  const edit=[
    {a:0,b:2.6,src:0,len:3.8},{a:2.6,b:4.1,src:3.8,len:2.6},
    {a:4.1,b:5.3,src:6.4,len:2.6},{a:5.3,b:6.7,src:9,len:3},
    {a:6.7,b:8,src:12,len:2.8},{a:8,b:9.2,src:14.8,len:2.7},
    {a:9.2,b:11.2,src:17.5,len:4.3},{a:11.2,b:13.1,src:21.8,len:4.3},
    {a:13.1,b:15,src:26.1,len:3.9}
  ];
  await encode('privacycam-reddit-v2-15s.mp4',15,t=>{
    const s=edit.find(s=>t<s.b);return s.src+(t-s.a)/(s.b-s.a)*(s.len-.05);
  });
})().catch(e=>{console.error(e);process.exitCode=1});
