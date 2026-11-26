const fs = require('node:fs');
const path = require('node:path');

const [core, assetDir] = process.argv.slice(2);
if (!core || !assetDir) throw new Error('Usage: node build_cosart_traveler.cjs <Codixel core> <asset directory>');
const P = require(path.resolve(core));
const setup = JSON.parse(fs.readFileSync(path.join(assetDir,'rig.json'),'utf8'));
const source = P.load(path.join(assetDir,setup.source));
const gameDir = path.join(assetDir,'贴图');
const masterDir = path.join(assetDir,'母版','逐帧画布');
const layerDir = path.join(assetDir,'母版','可编辑部件');
const previewDir = path.join(assetDir,'预览');
for (const directory of [gameDir,masterDir,layerDir,previewDir]) fs.mkdirSync(directory,{recursive:true});

const parts = {};
for (const part of setup.parts) {
  const cut = P.crop(source,...part.crop);
  for (let i=0; i<cut.px.length; i++) {
    const color = cut.px[i];
    cut.px[i] = (color>>>24) >= 169 ? (color | 0xff000000)>>>0 : 0;
  }
  const shape = P.trim(cut);
  const paint = P.quantize(P.resize(shape,Math.min(shape.w,460),{alpha:0.35}),part.colors,{dither:0.18});
  const sprite = P.cleanup(P.resize(paint.buf,part.width,{mode:true,alpha:0.36}),{tol:17});
  parts[part.id] = sprite;
  P.save(sprite.scaled(2),path.join(layerDir,part.id+'.png'));
}

const cloth = {
  far:[[60,65,66],[72,80,78],[91,97,91]],
  near:[[65,73,72],[85,95,90],[108,114,101]],
  farLeg:[[53,46,46],[72,60,56],[88,75,67]],
  nearLeg:[[64,52,48],[83,69,62],[108,89,76]],
};
const leather = [[49,39,36],[74,56,47],[102,78,60]];
const skin = [[125,85,62],[178,126,91],[217,161,111]];
const clamp = (n,low,high) => Math.max(low,Math.min(high,n));
const mix = (left,right,t) => left+(right-left)*t;
const ease = t => t*t*(3-2*t);

function drawJointedSegment(tile,a,b,topWidth,bottomWidth,colors) {
  const len = Math.hypot(b.x-a.x,b.y-a.y) || 1;
  const nx = -(b.y-a.y)/len;
  const ny = (b.x-a.x)/len;
  const offset = (p,n) => [p.x+nx*n,p.y+ny*n];
  tile.poly([offset(a,-topWidth),offset(a,topWidth),offset(b,bottomWidth),offset(b,-bottomWidth)],colors[0]);
  tile.poly([offset(a,-topWidth+1),offset(a,topWidth-1),offset(b,bottomWidth-1),offset(b,-bottomWidth+1)],colors[1]);
  tile.line(...offset(a,-topWidth+2),...offset(b,-bottomWidth+1),colors[2]);
}

function bend(a,b,upper,lower,direction) {
  const distance = Math.hypot(b.x-a.x,b.y-a.y) || 1;
  const dx = (b.x-a.x)/distance, dy = (b.y-a.y)/distance;
  const length = clamp(distance,Math.abs(upper-lower)+0.1,upper+lower-0.1);
  const along = (upper*upper-lower*lower+length*length)/(2*length);
  const off = Math.sqrt(Math.max(0,upper*upper-along*along))*direction;
  return {x:a.x+dx*along-dy*off,y:a.y+dy*along+dx*off};
}

function foot(tile,ankle,near) {
  const {x,y} = ankle;
  const toe = 11;
  tile.poly([[x-4,y-4],[x+4,y-4],[x+5,y],[x+toe,y+2],[x+toe,y+6],[x-5,y+6],[x-5,y]],near?leather[1]:leather[0]);
  tile.line(x-4,y+5,x+toe,y+5,leather[0]);
  if (near) tile.line(x,y,x+7,y+2,leather[2]);
}

function rigid(tile,part,pivot,x,y,angle,stretch=1) {
  const cos = Math.cos(angle), sin = Math.sin(angle);
  const radius = Math.ceil(Math.hypot(part.w,part.h));
  const px = part.w*pivot[0], py = part.h*pivot[1];
  for(let row=Math.max(0,Math.floor(y-radius));row<Math.min(tile.h,Math.ceil(y+radius));row++) {
    for(let col=Math.max(0,Math.floor(x-radius));col<Math.min(tile.w,Math.ceil(x+radius));col++) {
      const ox = col-x, oy = row-y;
      const color = part.get((ox*cos+oy*sin)/stretch+px,-ox*sin+oy*cos+py);
      if (color) tile.pset(col,row,color);
    }
  }
}

function stride(phase,duty,reaching,lift) {
  const p = ((phase%1)+1)%1;
  if (p<duty) return {x:mix(reaching,-reaching,p/duty),y:162};
  const travel = (p-duty)/(1-duty);
  return {x:mix(-reaching,reaching,ease(travel)),y:162-Math.sin(Math.PI*travel)*lift};
}

function idle(t=0) {
  const breath = t*Math.PI*2;
  return {lean:0.02,near:{x:7,y:162},far:{x:-5,y:162},bob:Math.sin(breath)*1.25,
    arm:0,cloth:0.03+Math.sin(breath-0.7)*0.07,mirror:false,front:false};
}

function gait(phase,fast) {
  const extent = fast?30:18;
  const duty = fast?0.39:0.57;
  const lift = fast?19:9;
  return {lean:fast?0.27:0.09,near:stride(phase,duty,extent,lift),far:stride(phase+0.5,duty,extent,lift),
    bob:Math.cos(phase*Math.PI*4)*(fast?3.3:1.9),arm:Math.sin(phase*Math.PI*2)*(fast?8:3.6),
    cloth:(fast?0.48:0.17)+Math.sin(phase*Math.PI*2-0.6)*0.1,mirror:false,front:false};
}

function transition(a,b,t) {
  const u=ease(t);
  return {...a,lean:mix(a.lean,b.lean,u),near:{x:mix(a.near.x,b.near.x,u),y:mix(a.near.y,b.near.y,u)},
    far:{x:mix(a.far.x,b.far.x,u),y:mix(a.far.y,b.far.y,u)},bob:mix(a.bob,b.bob,u),
    arm:mix(a.arm,b.arm,u),cloth:mix(a.cloth,b.cloth,u)};
}

function stop(a,b,t) {
  const settled = transition(a,b,t);
  return {...settled,cloth:settled.cloth-Math.sin(t*Math.PI*2)*0.14};
}

function turn(t) {
  const cross = Math.sin(t*Math.PI);
  const entering = transition(idle(),gait(0,false),0.25);
  const pose = transition(idle(),entering,t);
  return {...pose,near:{x:pose.near.x+5*cross,y:162-5*cross},bob:2*cross,
    mirror:t>=0.5,front:t>=0.33&&t<=0.67,arm:-8*cross};
}

const motion = {
  idle:(t)=>idle(t),
  walk:(t)=>gait(t,false),
  sprint:(t)=>gait(t,true),
  start:(t)=>transition(idle(),gait(0,false),t),
  brake:(t)=>stop({...gait(0,false),lean:-0.12},idle(),t),
  sprint_start:(t)=>transition(gait(0,false),gait(0,true),t),
  sprint_stop:(t)=>transition({...gait(0,true),lean:0.12},gait(0,false),t),
  sprint_brake:(t)=>stop({...gait(0,true),lean:-0.19,cloth:0.32},idle(),t),
  turn,
};

function render(pose) {
  const image = new P.Buf(160,192);
  const root = {x:80,y:104+pose.bob};
  const shoulder = {x:root.x+Math.sin(pose.lean)*42,y:root.y-Math.cos(pose.lean)*43};
  const neck = {x:shoulder.x+2,y:shoulder.y-8};
  const wrist = {x:112+pose.arm,y:82+pose.bob+pose.arm*0.16};
  const farHand = {x:70-pose.arm,y:99+pose.bob};

  const drawLeg = (anchor,isNear) => {
    const start = {x:root.x+(isNear?3:-4),y:root.y};
    const tip = {x:root.x+anchor.x,y:anchor.y};
    const knee = bend(start,tip,30,29,-1);
    const color = isNear?cloth.nearLeg:cloth.farLeg;
    drawJointedSegment(image,start,knee,6.7,4.9,color);
    drawJointedSegment(image,knee,tip,4.9,3.7,color);
    foot(image,tip,isNear);
  };
  const drawArm = (start,hand,isNear) => {
    const elbow = bend(start,hand,19,17,1);
    const color = isNear?cloth.near:cloth.far;
    drawJointedSegment(image,start,elbow,5.2,3.5,color);
    drawJointedSegment(image,elbow,hand,3.6,2.8,color);
    image.rect(hand.x-2,hand.y-2,hand.x+3,hand.y+4,skin[0]);
    image.rect(hand.x-1,hand.y-2,hand.x+3,hand.y+2,skin[1]);
    if (isNear) image.pset(hand.x+1,hand.y-1,skin[2]);
  };

  drawLeg(pose.far,false);
  drawArm({x:shoulder.x-5,y:shoulder.y},farHand,false);
  rigid(image,parts.scarf_tail,[0.67,0.09],neck.x-7,neck.y+9,0.22+pose.cloth);
  drawLeg(pose.near,true);
  rigid(image,parts.coat,[0.54,0.83],root.x,root.y,pose.lean,pose.front?0.9:1);
  rigid(image,parts.bag,[0.7,0.1],root.x-11,root.y-11,pose.cloth*0.4);
  rigid(image,pose.front?parts.head_front:parts.head_side,[0.51,0.9],neck.x,neck.y+1,pose.lean*0.28);
  rigid(image,parts.scarf_collar,[0.58,0.45],neck.x-1,neck.y+6,pose.lean*0.55);
  drawArm({x:shoulder.x+6,y:shoulder.y+2},wrist,true);

  if (!pose.mirror) return {image,hand:[Math.round(wrist.x),Math.round(wrist.y)]};
  const facingLeft = new P.Buf(image.w,image.h);
  for (let y=0;y<image.h;y++) for(let x=1;x<image.w;x++) facingLeft.pset(160-x,y,image.get(x,y));
  return {image:facingLeft,hand:[160-Math.round(wrist.x),Math.round(wrist.y)]};
}

function atlas(frames,scale) {
  const cols = Math.min(frames.length,5);
  const width=160*scale,height=192*scale;
  const sheet=new P.Buf(width*cols,height*Math.ceil(frames.length/cols));
  const regions=[];
  for (const [index,frame] of frames.entries()) {
    const x=index%cols*width,y=Math.floor(index/cols)*height;
    sheet.sprite(scale===1?frame.image:frame.image.scaled(scale),x,y);
    regions.push([x,y,width,height]);
  }
  return {sheet,regions};
}

const clips = {};
const components = [];
const previews = [];
for (const [clip,{game,master,fps,loop}] of Object.entries(setup.clips)) {
  const makeFrames = count => Array.from({length:count},(_,i)=>render(motion[clip](i/(loop?count:count-1))));
  const frames = makeFrames(game);
  const masters = makeFrames(master);
  const reduced = atlas(frames,1);
  const editable = atlas(masters,2);
  const id=`traveler_${clip}`;
  P.save(reduced.sheet,path.join(gameDir,id+'.png'));
  P.save(editable.sheet,path.join(masterDir,id+'.png'));
  const masterSource=`母版/逐帧画布/${id}.png`;
  clips[clip] = {texture:`贴图/${id}.png`,master:masterSource,frames:reduced.regions,
    masterFrames:editable.regions,handPoints:frames.map(frame=>frame.hand),
    masterHandPoints:masters.map(frame=>frame.hand.map(value=>value*2)),fps,loop};
  components.push({id,source:masterSource,canvas:[reduced.sheet.w,reduced.sheet.h],normal:null});
  previews.push({buf:frames[Math.floor(frames.length*0.37)].image,label:clip,scale:1});
}
const recipe = {id:setup.id,components,placement:{gameFrame:[160,192],masterFrame:[320,384],
  sourceDensity:2,footAnchorPx:[80,168],dynamicNormalShader:'res://shaders/cinematic/actor_normal.gdshader',
  footContacts:[0,0.5],clip_order:Object.keys(clips),clips}};
fs.writeFileSync(path.join(assetDir,'recipe.json'),JSON.stringify(recipe,null,2)+'\n');
P.save(P.sheet(previews,{cols:3,gap:12}),path.join(previewDir,'Codixel旅人动作.png'));
