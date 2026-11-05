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
const OUT = path.join(__dirname, 'output');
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

// 0–4.8 s: immediate benefit, with a real synthetic before/after pair.
function hook(ctx,t){
  bg(ctx,true,t);brand(ctx,true,'PHOTOS / VIDEOS / PDFS');
  enter(ctx,t,-.35,()=>{
    txt(ctx,'Share the moment.',64,248,83,C.paper,600);
    txt(ctx,'Keep details private.',64,348,79,C.mint,500);
  },16);
  const x=64,y=443,w=952,h=635;
  const z=1.025+.018*smooth(t/4.8);
  const reveal=smooth((t-.85)/2.25);
  imageCard(ctx,assets.groupBefore,x,y,w,h,{zoom:z,radius:30,shadow:false});
  ctx.save();rr(ctx,x,y,w,h,30);ctx.clip();ctx.beginPath();ctx.rect(x,y,w*reveal,h);ctx.clip();cover(ctx,assets.groupAfter,x,y,w,h,z);ctx.restore();
  if(reveal>.005&&reveal<.999){
    line(ctx,x+w*reveal,y+12,x+w*reveal,y+h-12,C.mint,3);
    rr(ctx,x+w*reveal-21,y+h/2-28,42,56,21,C.paper);
    line(ctx,x+w*reveal-5,y+h/2-8,x+w*reveal-5,y+h/2+8,C.forest,2);
    line(ctx,x+w*reveal+5,y+h/2-8,x+w*reveal+5,y+h/2+8,C.forest,2);
  }
  pill(ctx,'Protected',x+22,y+22,145,{dark:true,active:reveal>.55});
  if(reveal<.97)pill(ctx,'Original',x+w-160,y+22,138,{dark:true});
  enter(ctx,t,.2,()=>txt(ctx,'Faces. Plates. Private text.',64,1161,32,C.paper,400),14);
  footer(ctx,true,'Find it. Review it. Hide it.');
}

// 4.8–9 s: actual source widgets, with a clean illustrative result close-up.
function photo(ctx,t){
  bg(ctx,false,t);brand(ctx,false,'01 / PHOTO');
  enter(ctx,t,-.15,()=>{
    txt(ctx,'Hide only what',64,230,83,C.ink,600);
    txt(ctx,'you choose.',64,326,83,C.forest,500);
  });
  const py=385+lerp(40,0,ease(t/.9));
  const reviewFade=1-smooth((t-1.1)/.65);
  phone(ctx,assets.photoEditor,596,py,370,{angle:.032});
  if(reviewFade>.001)phone(ctx,assets.photoReview,596,py,370,{angle:.032,alphaValue:reviewFade});
  const cx=64,cy=456,cw=445,ch=352;
  const progress=smooth((t-.3)/1.3);
  imageCard(ctx,assets.carBefore,cx,cy,cw,ch,{zoom:1.55,py:.88,radius:24});
  ctx.save();rr(ctx,cx,cy,cw,ch,24);ctx.clip();ctx.globalAlpha=progress;cover(ctx,assets.carAfter,cx,cy,cw,ch,1.55,.5,.88);ctx.restore();
  enter(ctx,t,.3,()=>{
    check(ctx,79,889,13);txt(ctx,'Blur faces',111,900,31,C.ink,500);
    check(ctx,79,954,13);txt(ctx,'Pixelate plates',111,965,31,C.ink,500);
    check(ctx,79,1019,13);txt(ctx,'Cover private text',111,1030,31,C.ink,500);
  },20);
  enter(ctx,t,.7,()=>txt(ctx,'Review. Refine. Export.',64,1146,27,C.muted,400),14);
  footer(ctx,false);
}

// 9–13.6 s: the project's existing redaction demo, at a compact display size.
function video(ctx,t){
  bg(ctx,true,t);brand(ctx,true,'02 / VIDEO');
  enter(ctx,t,-.1,()=>{
    txt(ctx,'Private details.',64,235,83,C.paper,600);
    txt(ctx,'Even in motion.',64,333,83,C.mint,500);
  });
  const frame=assets.video[Math.min(assets.video.length-1,Math.max(0,Math.floor(t*FPS)))];
  const x=226,y=435,w=628,h=706.5;
  ctx.save();ctx.shadowColor='#00000035';ctx.shadowBlur=45;ctx.shadowOffsetY=20;rr(ctx,x-10,y-10,w+20,h+20,32,'#174b3d');ctx.restore();
  imageCard(ctx,frame,x,y,w,h,{radius:24,shadow:false});
  // The file is a stacked original/protected composition. Labels are added outside the media.
  pill(ctx,'Original',x+18,y+18,130,{dark:true});
  pill(ctx,'Protected',x+18,y+h/2+18,151,{dark:true,active:true});
  line(ctx,x,y+h/2,x+w,y+h/2,C.mint,2);
  enter(ctx,t,.3,()=>txt(ctx,'Track. Adjust. Review.',540,1202,29,C.paper,400,'center'),12);
  footer(ctx,true,'Review the whole clip before sharing.');
}

// 13.6–18.4 s: real PDF editor plus an enlarged protected-document crop.
function pdf(ctx,t){
  bg(ctx,false,t);brand(ctx,false,'03 / PDF');
  enter(ctx,t,-.1,()=>{
    txt(ctx,'Keep private text',64,228,82,C.ink,600);
    txt(ctx,'private.',64,326,87,C.forest,500);
  });
  phone(ctx,assets.pdfEditor,63,421,347,{angle:-.035});
  const x=473,y=444,w=543,h=508;
  imageCard(ctx,assets.pdfBefore,x,y,w,h,{zoom:1.53,px:.5,py:.25,radius:24});
  ctx.save();rr(ctx,x,y,w,h,24);ctx.clip();ctx.globalAlpha=smooth((t-.6)/1.0);cover(ctx,assets.pdfAfter,x,y,w,h,1.53,.5,.25);ctx.restore();
  enter(ctx,t,.4,()=>{
    txt(ctx,'Review every page.',473,1036,31,C.ink,500);
    txt(ctx,'Export a flattened copy.',473,1084,27,C.muted,400);
    rr(ctx,473,1140,543,52,26,'#e4efe7');check(ctx,502,1167,10);txt(ctx,'Your original stays separate.',527,1175,23,C.forest,500);
  },16);
  footer(ctx,false);
}

// 18.4–21.4 s: a brief pause, tying the three use cases to the privacy model.
function device(ctx,t){
  bg(ctx,true,t);brand(ctx,true,'ON YOUR DEVICE');
  enter(ctx,t,-.1,()=>{
    txt(ctx,'Your media.',64,266,96,C.paper,600);
    txt(ctx,'Your device.',64,375,96,C.mint,500);
  });
  const items=[{img:assets.groupAfter,label:'Photos',x:64,rot:-.035},{img:assets.video[60],label:'Videos',x:391,rot:0},{img:assets.pdfAfter,label:'PDFs',x:718,rot:.035}];
  items.forEach((a,i)=>{
    const p=ease((t-.08*i)/.65),y=511+(1-p)*50;
    ctx.save();ctx.globalAlpha=p;ctx.translate(a.x+149,y+239);ctx.rotate(a.rot);imageCard(ctx,a.img,-149,-239,298,478,{radius:25,shadow:false});
    rr(ctx,-149,166,298,73,[0,0,25,25],C.paper);txt(ctx,a.label,0,213,27,C.ink,600,'center');ctx.restore();
  });
  enter(ctx,t,.35,()=>{
    txt(ctx,'Processed on-device.',64,1104,42,C.paper,500);
    txt(ctx,'No account required.',64,1162,30,'#b9d8c9',400);
  });
  footer(ctx,true,'Choose what you share.');
}

function end(ctx,t){
  bg(ctx,true,t);
  const p=ease(t/.85);
  ctx.save();ctx.translate(540,231);ctx.rotate((1-p)*-.06);
  ctx.scale(.88+.12*p,.88+.12*p);imageCard(ctx,assets.logo,-94,-94,188,188,{radius:44,shadow:false});ctx.restore();
  enter(ctx,t,.08,()=>txt(ctx,'PrivacyCam',540,414,43,C.mint,500,'center'));
  enter(ctx,t,.18,()=>{
    txt(ctx,'Share with',540,609,104,C.paper,600,'center');
    txt(ctx,'confidence.',540,725,104,C.paper,600,'center');
  },28);
  enter(ctx,t,.4,()=>{
    txt(ctx,'Get PrivacyCam',491,910,37,C.paper,500,'center');arrow(ctx,699,898,C.mint,27);
    line(ctx,323,938,757,938,'#d3e9dc55',1);
    txt(ctx,'App Store',420,1014,30,C.mint,500,'center');
    txt(ctx,'/',540,1014,30,'#82a795',400,'center');
    txt(ctx,'Google Play',683,1014,30,C.mint,500,'center');
    txt(ctx,'Free to start · Optional Pro',540,1111,26,'#b9d8c9',400,'center');
  },18);
  footer(ctx,true,'Available now on iOS and Android.');
}

const scenes=[
  {start:0,end:4.8,draw:hook},
  {start:4.8,end:9,draw:photo},
  {start:9,end:13.6,draw:video},
  {start:13.6,end:18.4,draw:pdf},
  {start:18.4,end:21.4,draw:device},
  {start:21.4,end:25,draw:end},
];
const master=createCanvas(W,H),mc=master.getContext('2d');
const layer=createCanvas(W,H),lc=layer.getContext('2d');
function renderAt(t){
  t=Math.min(24.999,Math.max(0,t));
  const index=scenes.findIndex(s=>t<s.end),s=scenes[index];
  mc.globalAlpha=1;mc.clearRect(0,0,W,H);s.draw(mc,t-s.start);
  if(index<scenes.length-1 && t>s.end-.24){
    lc.clearRect(0,0,W,H);scenes[index+1].draw(lc,0);
    alpha(mc,smooth((t-(s.end-.24))/.24),()=>mc.drawImage(layer,0,0));
  }
  return master;
}

async function loadAssets(){
  const files={
    logo:'assets/app_icon.png',groupBefore:'assets/images/4_1.webp',groupAfter:'assets/images/4_2.webp',
    carBefore:'assets/images/1_1.webp',carAfter:'assets/images/1_2.webp',
    pdfBefore:'assets/onboarding/pdf_original_1.webp',pdfAfter:'assets/onboarding/pdf_protected_1.webp',
    photoReview:'promo/assets/photo-review.png',photoEditor:'promo/assets/photo-editor.png',pdfEditor:'promo/assets/pdf-editor.png'
  };
  for(const [key,file] of Object.entries(files)){
    const local=path.join(__dirname,'assets',path.basename(file));
    assets[key]=await loadImage(fs.existsSync(local)?local:path.join(ROOT,file));
  }
  const dir=path.join(WORK,'video');
  if(!fs.existsSync(path.join(dir,'001.jpg'))){
    fs.mkdirSync(dir,{recursive:true});
    const localVideo=path.join(__dirname,'assets/video_before_after.mp4');
    execFileSync('ffmpeg',['-hide_banner','-loglevel','error','-ss','0.6','-i',fs.existsSync(localVideo)?localVideo:path.join(ROOT,'assets/onboarding/video_before_after.mp4'),'-t','4.6','-vf','fps=30','-q:v','3',path.join(dir,'%03d.jpg')]);
  }
  assets.video=[];
  for(const file of fs.readdirSync(dir).filter(x=>x.endsWith('.jpg')).sort())assets.video.push(await loadImage(path.join(dir,file)));
}

function originalSoundtrack(file){
  const sr=48000,duration=25,n=sr*duration;
  const left=new Float32Array(n),right=new Float32Array(n);
  const chords=[[146.832,174.614,220],[116.541,146.832,174.614],[130.813,174.614,220],[130.813,164.814,195.998],[146.832,174.614,220]];
  // Soft detuned pads, restrained plucked notes, and a low pulse. Entirely synthesized here.
  for(let i=0;i<n;i++){
    const t=i/sr,ci=Math.min(4,Math.floor(t/5)),u=t%5;
    const env=smooth(u/.65)*smooth((5-u)/.9)*.027;
    let l=0,r=0;
    for(const f of chords[ci]){
      l+=(Math.sin(2*Math.PI*f*.998*t)+.28*Math.sin(2*Math.PI*f*2*t))*env;
      r+=(Math.sin(2*Math.PI*f*1.002*t)+.28*Math.sin(2*Math.PI*f*2.002*t))*env;
    }
    const beat=t%(.625),pulse=Math.sin(2*Math.PI*(47*beat+4*(1-Math.exp(-22*beat))))*Math.exp(-beat*19)*.07;
    const step=Math.floor(t/.625),pt=t%(.625),note=[440,523.251,587.33,659.255,523.251,440,391.995,523.251][step%8];
    const pluck=Math.sin(2*Math.PI*note*pt)*Math.exp(-pt*10)*Math.min(1,pt/.005)*.035;
    const fade=smooth(t/.8)*smooth((duration-t)/1.4);
    left[i]=(l+pulse+pluck*.8)*fade;right[i]=(r+pulse+pluck)*fade;
  }
  // Sparse soft confirmation sounds on picture changes.
  for(const when of [1.15,4.8,9,13.6,18.4,21.4]){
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
  const dest=path.join(OUT,name),sound=path.join(WORK,'soundtrack.wav');
  const ff=spawn('ffmpeg',['-y','-hide_banner','-loglevel','warning','-f','rawvideo','-pixel_format','rgba','-video_size',`${W}x${H}`,'-framerate',`${FPS}`,'-i','pipe:0','-i',sound,'-map','0:v','-map','1:a','-t',`${duration}`,'-c:v','libx264','-preset','medium','-crf','18','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-af',`afade=t=out:st=${duration-1}:d=1,loudnorm=I=-20:TP=-2:LRA=7`,'-ar','48000','-movflags','+faststart','-metadata','title=PrivacyCam — Share with confidence',dest],{stdio:['pipe','ignore','inherit']});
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
  const times=[2.2,4.1,7.1,11.1,16,19.8,23.6];
  const sheet=createCanvas(1080,810),sc=sheet.getContext('2d');sc.fillStyle='#e8ede7';sc.fillRect(0,0,1080,810);
  for(let i=0;i<times.length;i++){
    renderAt(times[i]);const png=master.toBuffer('image/png');fs.writeFileSync(path.join(OUT,`frame-${i+1}.png`),png);
    const x=(i%4)*270,y=Math.floor(i/4)*405;
    sc.drawImage(await loadImage(png),x,y,270,337.5);txt(sc,`${times[i].toFixed(1)} s`,x+14,y+371,20,C.ink,500);
  }
  fs.writeFileSync(path.join(OUT,'contact-sheet.png'),sheet.toBuffer('image/png'));
  renderAt(4.1);fs.writeFileSync(path.join(OUT,'privacycam-cover.png'),master.toBuffer('image/png'));
}

(async()=>{
  fs.mkdirSync(OUT,{recursive:true});fs.mkdirSync(WORK,{recursive:true});
  await loadAssets();await stills();
  if(process.argv.includes('--stills'))return;
  originalSoundtrack(path.join(WORK,'soundtrack.wav'));
  await encode('privacycam-reddit-25s.mp4',25,t=>t);
  // 10-second edit: benefit → actual editor → platform availability.
  await encode('privacycam-reddit-10s.mp4',10,t=>t<3.6?t*1.2:t<6.5?4.8+(t-3.6)*1.15:21.4+(t-6.5)*1.02);
})().catch(e=>{console.error(e);process.exitCode=1});
