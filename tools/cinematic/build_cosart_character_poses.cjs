const fs = require('node:fs');
const path = require('node:path');

const [core, assetDir] = process.argv.slice(2);
if (!core || !assetDir) {
  throw new Error('Usage: node build_cosart_character_poses.cjs <Codixel core> <asset directory>');
}
const P = require(path.resolve(core));
const config = JSON.parse(fs.readFileSync(path.join(assetDir,'poses.json'),'utf8'));
const gameDir = path.join(assetDir,'贴图');
fs.mkdirSync(gameDir,{recursive:true});

const [frameWidth,frameHeight] = config.designFrame ?? [80,96];
const foot = config.footAnchorDesign ?? [frameWidth / 2,84];
const sourceCache = new Map();
const inputs = config.poses.map(pose => {
  const name = pose.source ?? config.source;
  if (!sourceCache.has(name)) sourceCache.set(name,P.load(path.join(assetDir,name)));
  const master = sourceCache.get(name);
  const box = pose.crop ?? [0,0,master.w,master.h];
  const region = P.crop(master,...box);
  for (const [x,y,w,h] of pose.ignore ?? []) {
    region.rect(x-box[0],y-box[1],x+w-box[0],y+h-box[1],0);
  }
  for (let i=0;i<region.px.length;i++) {
    const color = region.px[i];
    region.px[i] = (color >>> 24) >= (pose.alphaThreshold ?? config.alphaThreshold ?? 164)
      ? (color | 0xff000000) >>> 0 : 0;
  }
  const bounds = P.bounds(region);
  if (!bounds) throw new Error(`Empty source rectangle for ${config.id}/${pose.id}`);
  return {pose,name,art:P.crop(region,bounds.x,bounds.y,bounds.w,bounds.h)};
});

const paletteSamples = new P.Buf(inputs.length * 108,138);
for (const [index,{art}] of inputs.entries()) {
  const scale = Math.min(104 / art.w,134 / art.h);
  const sample = P.resize(art,Math.max(1,Math.round(art.w * scale)),Math.max(1,Math.round(art.h * scale)),{alpha:0.35});
  paletteSamples.sprite(sample,index * 108,0);
}
const palette = P.quantize(paletteSamples,config.colors ?? 26).palette;
const reference = inputs.find(({pose}) => pose.id === config.standingReference);
if (!reference) throw new Error(`Missing standing scale reference for ${config.id}`);
const characterScale = config.standingHeight / reference.art.h;

const outputSpecs = [];
const previews = [];
for (const {pose,name,art} of inputs) {
  const position = pose.bodyFraction ?? 0.5;
  const available = Math.min(
    (foot[0]-1) / Math.max(art.w*position,1),
    (frameWidth-foot[0]-1) / Math.max(art.w*(1-position),1),
    (foot[1]-2) / art.h,
  );
  const scale = Math.min(pose.targetHeight ? pose.targetHeight / art.h : characterScale,available);
  const sampleWidth = Math.max(1,Math.round(art.w * scale));
  const sampleHeight = Math.max(1,Math.round(art.h * scale));
  const intermediate = P.resize(art,Math.min(art.w,460),{alpha:0.30});
  const colors = P.quantize(intermediate,palette.length,{palette,dither:0.24});
  const sampled = P.resize(colors.buf,sampleWidth,sampleHeight,{mode:true,alpha:pose.coverage ?? 0.30});
  const cleaned = P.cleanup(sampled,{tol:18});
  const bounds = P.bounds(cleaned);
  if (!bounds) throw new Error(`Lost silhouette for ${config.id}/${pose.id}`);
  const frame = new P.Buf(frameWidth,frameHeight);
  const localX = foot[0]-Math.round(sampleWidth*position);
  const floor = foot[1] - (pose.airbornePixels ?? 0);
  frame.sprite(cleaned,localX,floor-bounds.y-bounds.h);
  const frameBounds=P.bounds(frame);
  if (frameBounds.x === 0 || frameBounds.x+frameBounds.w === frameWidth || frameBounds.y === 0) {
    throw new Error(`Clipped silhouette for ${config.id}/${pose.id}`);
  }
  const sprite = frame.scaled(2);
  P.save(sprite,path.join(gameDir,pose.id+'.png'));
  previews.push({buf:sprite,label:pose.id.replaceAll('_',' '),scale:1});
  outputSpecs.push({id:pose.id,source:name,canvas:[sprite.w,sprite.h],normal:'character',footContactY:floor*2});
  console.log(`${config.id}/${pose.id} ${sprite.w}x${sprite.h} alpha bounds: ${JSON.stringify(P.bounds(sprite))}`);
}

const recipe={
  id:config.id,
  components:outputSpecs,
  placement:{
    sourceDensity:2,
    footAnchorPx:foot.map(n=>n*2),
    defaultFacing:'right',
    poseOrder:config.poses.map(pose=>pose.id),
  },
};
fs.writeFileSync(path.join(assetDir,'recipe.json'),JSON.stringify(recipe,null,2)+'\n');
fs.mkdirSync(path.join(assetDir,'预览'),{recursive:true});
P.save(P.sheet(previews,{cols:config.previewColumns ?? Math.min(4,previews.length),gap:10}),path.join(assetDir,'预览/Codixel角色姿态.png'));
