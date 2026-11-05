/* A small privacy story, rather than a sales presentation. */
module.exports=function({assets,C,W,H,txt,tracked,rr,line,cover,imageCard,phone,alpha,clamp,ease,smooth,lerp,bg}){
  const lime='#d7f59a';
  const faceBounds=[[25,93,153,208],[230,167,160,216],[443,178,185,236],[633,74,169,225],[836,150,175,236],[1042,112,158,255]];
  const bodyBounds=[[340,100,300,810],[850,50,330,860]];
  const pop=x=>{x=clamp(x);return 1+2.1*Math.pow(x-1,3)+1.1*Math.pow(x-1,2)};
  function appear(ctx,t,delay,fn,dy=25,duration=.42){
    const p=ease((t-delay)/duration);ctx.save();ctx.globalAlpha*=p;ctx.translate(0,(1-p)*dy);fn();ctx.restore();
  }
  function top(ctx,label,dark=false){
    tracked(ctx,label,64,103,20,dark?'#b1cdbf':C.muted,2.6);
    ctx.save();ctx.fillStyle=dark?lime:C.forest;rr(ctx,990,78,26,26,8,ctx.fillStyle);ctx.restore();
  }
  function bottom(ctx,label,dark=false){
    txt(ctx,label,64,1252,28,dark?'#c2d9ce':C.muted,400);
  }
  function photoBox(ctx,img,box,zoom=1,py=.5){
    imageCard(ctx,img,...box,{zoom,py,radius:26,shadow:false});
  }
  function mapping(img,box,zoom=1,py=.5){
    const [x,y,w,h]=box,ratio=Math.max(w/img.width,h/img.height)*zoom;
    return {ratio,x:x-(img.width*ratio-w)*.5,y:y-(img.height*ratio-h)*py};
  }
  function patch(ctx,img,rect,map,progress){
    const [rx,ry,rw,rh]=rect,x=map.x+rx*map.ratio,y=map.y+ry*map.ratio,w=rw*map.ratio,h=rh*map.ratio;
    ctx.save();ctx.globalAlpha*=clamp(progress);ctx.drawImage(img,rx,ry,rw,rh,x,y,w,h);ctx.restore();
  }
  function brackets(ctx,x,y,w,h,p,color=lime){
    ctx.save();ctx.globalAlpha*=p;ctx.strokeStyle=color;ctx.lineWidth=3;const d=20;
    for(const [cx,cy,sx,sy] of [[x,y,1,1],[x+w,y,-1,1],[x,y+h,1,-1],[x+w,y+h,-1,-1]]){
      ctx.beginPath();ctx.moveTo(cx,cy+sy*d);ctx.lineTo(cx,cy);ctx.lineTo(cx+sx*d,cy);ctx.stroke();
    }ctx.restore();
  }
  function intro(ctx,t){
    bg(ctx,true,t);top(ctx,'OKAY, HEAR ME OUT.',true);
    const lines=[['What if your',366],['photos could',480],['keep a secret?',594]];
    lines.forEach(([text,y],i)=>appear(ctx,t,-.12+i*.14,()=>txt(ctx,text,64,y,102,i===2?lime:C.paper,500),30));
    appear(ctx,t,1.0,()=>txt(ctx,'Before you share them.',64,713,43,C.mint,400),18);
    const box=[64,817,952,350],zoom=1.025+.02*smooth(t/3.8);
    photoBox(ctx,assets.groupBefore,box,zoom,.3);
    const m=mapping(assets.groupBefore,box,zoom,.3);
    ctx.save();rr(ctx,...box,26);ctx.clip();
    faceBounds.forEach((b,i)=>patch(ctx,assets.facesAfter,b,m,smooth((t-1.5-i*.075)/.3)));
    ctx.restore();
    bottom(ctx,'A tiny privacy thought.',true);
  }
  function local(ctx,t){
    bg(ctx,false,t);top(ctx,'NO DETOUR THROUGH A SERVER.');
    appear(ctx,t,-.1,()=>txt(ctx,'All the editing.',64,252,99,C.ink,500));
    appear(ctx,t,.06,()=>txt(ctx,'On your device.',64,363,99,C.forest,500));
    const p=ease(t/.65);
    phone(ctx,assets.photoEditor,641+90*(1-p),440,328,{angle:.025});
    appear(ctx,t,.15,()=>{
      txt(ctx,'Your media stays',64,611,46,C.ink,500);
      txt(ctx,'with you while',64,673,46,C.ink,500);
      txt(ctx,'you edit.',64,735,46,C.forest,500);
    });
    appear(ctx,t,.45,()=>{
      rr(ctx,64,866,472,125,24,'#e4efe5');
      txt(ctx,'No media upload',88,918,31,C.forest,500);
      txt(ctx,'for processing.',88,961,31,C.forest,400);
    },15);
    bottom(ctx,'Then you choose what to share.');
  }
  function open(ctx,t){
    bg(ctx,true,t);top(ctx,'AND THE CODE IS PUBLIC.',true);
    appear(ctx,t,-.1,()=>txt(ctx,'Open source.',64,253,108,C.paper,500));
    appear(ctx,t,.06,()=>txt(ctx,'Peek inside.',64,370,108,lime,500));
    const y=477+18*(1-ease(t/.7));
    rr(ctx,64,y,952,620,28,'#102d25');
    rr(ctx,64,y,952,93,[28,28,0,0],'#183d31');
    txt(ctx,'ak375456 / privacycam',92,y+58,33,C.paper,500);
    txt(ctx,'lib/services/detection_service.dart',96,y+152,27,'#8aaf9d',400);
    const code=[
      ['Future<List<RedactionItem>>',C.mint],
      ['detectFaces(String path, Size size) async {',C.paper],
      ['  final faces = await _faceDetector',lime],
      ['      .processImage(',lime],
      ['    InputImage.fromFilePath(path),',C.paper],
      ['  );',C.paper],
      ['  // ...', '#8aaf9d'],
    ];
    code.forEach(([text,color],i)=>appear(ctx,t,.08+i*.035,()=>{
      ctx.font='400 27px monospace';ctx.textAlign='left';ctx.fillStyle=color;ctx.fillText(text,96,y+216+i*44);
    },8,.24));
    txt(ctx,'Apache License 2.0',96,y+573,25,'#a2c0ae',400);
    appear(ctx,t,.28,()=>txt(ctx,'github.com/ak375456/privacycam',64,1194,34,C.mint,400),12);
  }
  function faces(ctx,t){
    bg(ctx,false,t);top(ctx,'FACES');
    appear(ctx,t,-.1,()=>txt(ctx,'Some faces aren’t',64,236,88,C.ink,500));
    appear(ctx,t,.04,()=>txt(ctx,'for the feed.',64,340,99,C.forest,500));
    const box=[64,448,952,635],z=1.015+.035*smooth(t/3),m=mapping(assets.groupBefore,box,z);
    photoBox(ctx,assets.groupBefore,box,z);
    ctx.save();rr(ctx,...box,26);ctx.clip();
    faceBounds.forEach((b,i)=>{
      const p=smooth((t-.42-i*.12)/.23);patch(ctx,assets.facesAfter,b,m,p);
      const [x,y,w,h]=b;
      brackets(ctx,m.x+x*m.ratio,m.y+y*m.ratio,w*m.ratio,h*m.ratio,
        Math.sin(Math.PI*clamp((t-.25-i*.12)/.7))*.7,C.forest);
    });ctx.restore();
    appear(ctx,t,1.2,()=>txt(ctx,'You pick what gets hidden.',64,1165,36,C.ink,400),12);
    bottom(ctx,'Review the details before sharing.');
  }
  function plates(ctx,t){
    bg(ctx,true,t);top(ctx,'NUMBER PLATES',true);
    appear(ctx,t,-.1,()=>txt(ctx,'Your car.',64,239,108,C.paper,500));
    appear(ctx,t,.04,()=>txt(ctx,'Not your number plate.',64,341,77,lime,500));
    const box=[64,450,952,641],z=1.03+.055*smooth(t/2.8),py=.79;
    photoBox(ctx,assets.carBefore,box,z,py);
    const p=smooth((t-.64)/.28);
    ctx.save();rr(ctx,...box,26);ctx.clip();ctx.globalAlpha=p;cover(ctx,assets.carAfter,...box,z,.5,py);ctx.restore();
    const m=mapping(assets.carBefore,box,z,py);
    brackets(ctx,m.x+375*m.ratio,m.y+831*m.ratio,222*m.ratio,58*m.ratio,
      Math.sin(Math.PI*clamp((t-.2)/.8)),lime);
    appear(ctx,t,.9,()=>txt(ctx,'That part can stay private.',64,1174,36,C.paper,400),12);
    bottom(ctx,'A photo worth keeping. A detail worth hiding.',true);
  }
  function qr(ctx,t){
    bg(ctx,false,t);top(ctx,'QR CODES');
    appear(ctx,t,-.1,()=>txt(ctx,'That tiny QR code?',64,232,88,C.ink,500));
    appear(ctx,t,.06,()=>txt(ctx,'Yep. That too.',64,338,99,C.forest,500));
    const p=smooth((t-.66)/.32),y=435+Math.sin(clamp(t/2.7)*Math.PI)*-12;
    rr(ctx,210,y,660,684,33,C.white);
    tracked(ctx,'SYNTHETIC DEMO PASS',252,y+64,18,C.muted,2.2);
    const side=530,x=275,qy=y+98;
    ctx.drawImage(assets.qrBefore,x,qy,side,side);
    ctx.save();ctx.globalAlpha=p;ctx.drawImage(assets.qrAfter,x,qy,side,side);ctx.restore();
    if(p>.02)alpha(ctx,p,()=>{
      txt(ctx,'<redacted>',540,qy+side*.51,45,lime,500,'center');
      txt(ctx,'nice try.',540,qy+side*.60,27,'#c9d8c8',400,'center');
    });
    bottom(ctx,'Not everything needs to be scannable.');
  }
  function children(ctx,t){
    bg(ctx,true,t);top(ctx,'WHOLE-BODY MASKS',true);
    appear(ctx,t,-.1,()=>txt(ctx,'Not just faces.',64,235,100,C.paper,500));
    appear(ctx,t,.05,()=>txt(ctx,'The whole person.',64,344,92,lime,500));
    const box=[64,450,952,635],z=1.01+.018*smooth(t/4.3),m=mapping(assets.childrenBefore,box,z);
    photoBox(ctx,assets.childrenBefore,box,z);
    ctx.save();rr(ctx,...box,26);ctx.clip();
    bodyBounds.forEach((b,i)=>{
      const p=smooth((t-.8-i*.28)/.28);patch(ctx,assets.childrenAfter,b,m,p);
      const [x,y,w,h]=b;
      brackets(ctx,m.x+x*m.ratio,m.y+y*m.ratio,w*m.ratio,h*m.ratio,
        Math.sin(Math.PI*clamp((t-.55-i*.28)/.9)),lime);
    });ctx.restore();
    appear(ctx,t,1.45,()=>txt(ctx,'For the little ones. Or anyone.',64,1170,36,C.paper,400),12);
    bottom(ctx,'Fictional demo photo · Full-body redaction',true);
  }
  function pdf(ctx,t){
    bg(ctx,false,t);top(ctx,'PDFS');
    appear(ctx,t,-.1,()=>txt(ctx,'PDFs have secrets, too.',64,238,83,C.ink,500));
    appear(ctx,t,.04,()=>txt(ctx,'Names. Numbers. All that.',64,327,49,C.forest,400));
    const box=[64,449,952,651],z=1.0+.035*smooth(t/4.3),py=.22;
    photoBox(ctx,assets.pdfBefore,box,z,py);
    const p=smooth((t-.7)/.6);
    ctx.save();rr(ctx,...box,26);ctx.clip();ctx.beginPath();ctx.rect(box[0],box[1],box[2]*p,box[3]);ctx.clip();
    cover(ctx,assets.pdfAfter,...box,z,.5,py);ctx.restore();
    appear(ctx,t,1.25,()=>txt(ctx,'Review it. Export a flattened copy.',64,1180,35,C.ink,400),12);
    bottom(ctx,'Private details don’t need to travel with the file.');
  }
  function outro(ctx,t){
    bg(ctx,true,t);top(ctx,'ANYWAY.',true);
    appear(ctx,t,-.08,()=>{
      imageCard(ctx,assets.logo,64,208,106,106,{radius:27,shadow:false});
      txt(ctx,'That’s',64,474,114,C.paper,500);
      txt(ctx,'PrivacyCam.',64,609,133,lime,500);
    },18);
    const previews=[{img:assets.facesAfter,x:64,rot:-.025},{img:assets.childrenAfter,x:391,rot:0},{img:assets.pdfAfter,x:718,rot:.025}];
    previews.forEach((a,i)=>{
      const p=pop((t-.16-i*.08)/.7);ctx.save();ctx.globalAlpha=clamp(p);ctx.translate(a.x+149,911+(1-p)*60);ctx.rotate(a.rot);
      imageCard(ctx,a.img,-149,-171,298,342,{radius:22,shadow:false});ctx.restore();
    });
    appear(ctx,t,.42,()=>txt(ctx,'iOS · Android · Open source',64,1197,36,C.paper,400),12);
    txt(ctx,'Keep the bits you want private.',64,1265,28,'#aac8b8',400);
  }
  return [
    {start:0,end:3.8,draw:intro,name:'The question'},
    {start:3.8,end:6.4,draw:local,name:'On your device'},
    {start:6.4,end:9,draw:open,name:'Open source'},
    {start:9,end:12,draw:faces,name:'Faces'},
    {start:12,end:14.8,draw:plates,name:'Number plates'},
    {start:14.8,end:17.5,draw:qr,name:'QR codes'},
    {start:17.5,end:21.8,draw:children,name:'Whole bodies'},
    {start:21.8,end:26.1,draw:pdf,name:'PDFs'},
    {start:26.1,end:30,draw:outro,name:'A quiet ending'},
  ];
};
