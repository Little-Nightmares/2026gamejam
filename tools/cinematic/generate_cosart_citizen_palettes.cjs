const fs = require('node:fs');
const path = require('node:path');

const [core, assetDir] = process.argv.slice(2);
if (!core || !assetDir) throw new Error('Usage: node generate_cosart_citizen_palettes.cjs <Codixel core> <asset directory>');
const P = require(path.resolve(core));
const gameDir = path.join(assetDir,'贴图');
const settings = JSON.parse(fs.readFileSync(path.join(assetDir,'poses.json'),'utf8'));
const recipeFile = path.join(assetDir,'recipe.json');
const recipe = JSON.parse(fs.readFileSync(recipeFile,'utf8'));
const variants = [[110,123,127],[140,105,84]];
const basedOn = recipe.components.filter(component => !component.paletteVariant);
recipe.components = [...basedOn];
const rails = [];
for (const item of basedOn) {
  const sprite = P.load(path.join(gameDir,item.id+'.png'));
  const bounds = P.bounds(sprite);
  const first = bounds.y+Math.round(bounds.h*0.25);
  const last = bounds.y+Math.round(bounds.h*0.64);
  const row = new P.Buf(sprite.w*3,sprite.h);
  row.sprite(sprite,0,0);
  for (const [index,color] of variants.entries()) {
    const copy = P.crop(sprite,0,0,sprite.w,sprite.h);
    let changed = 0;
    for (let y=first; y<last; y++) {
      for (let x=bounds.x; x<bounds.x+bounds.w; x++) {
        const pixel = sprite.get(x,y);
        if (!pixel) continue;
        const [red,green,blue] = P.unpack(pixel);
        const average = (red+green+blue)/3;
        if (average < 55 || (red > 134 && red-green > 16 && green-blue > 12)) continue;
        const adapted = color.map(channel => Math.min(255,channel/112*average));
        const tint = P.col(P.mix([red,green,blue],adapted,0.47));
        if (tint !== pixel) changed++;
        copy.pset(x,y,tint);
      }
    }
    if (changed < 40) throw new Error(`No recognizable dye area for ${item.id}`);
    const id = `${item.id}_dye_0${index+2}`;
    P.save(copy,path.join(gameDir,id+'.png'));
    recipe.components.push({...item,id,paletteVariant:index+2,paletteBase:item.id});
    row.sprite(copy,(index+1)*sprite.w,0);
  }
  rails.push({buf:row,label:item.id.replaceAll('_',' '),scale:1});
}

recipe.placement.poseOrder = recipe.components.map(c=>c.id);
recipe.placement.citizenTypes = settings.citizenTypes;
recipe.placement.paletteSets = ['base','slate','warm_tobacco'];
fs.writeFileSync(recipeFile,JSON.stringify(recipe,null,2)+'\n');
P.save(P.sheet(rails,{cols:Math.min(2,rails.length),gap:10}),path.join(assetDir,'预览/群演姿态与换色.png'));
