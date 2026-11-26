const fs = require('node:fs');
const path = require('node:path');

const [core, assetDirectory] = process.argv.slice(2);
if (!core || !assetDirectory) {
  throw new Error('Usage: node generate_cosart_monument_states.cjs <Codixel core> <monument asset directory>');
}
const P = require(path.resolve(core));
const recipe = JSON.parse(fs.readFileSync(path.join(assetDirectory,'recipe.json'),'utf8'));
const names = recipe.components.filter(component => /^module_\d+_[a-z]+$/.test(component.id)).map(component => component.id);
if (names.length !== 5) throw new Error('The installation must have five removable modules');

const lightHues = [[239,197,115],[230,205,147],[242,220,160],[233,189,105],[220,199,145]];
const modulePreviews = [];
for (const [index,name] of names.entries()) {
  const frame = P.load(path.join(assetDirectory,'贴图',name+'.png'));
  const emissive = new P.Buf(frame.w,frame.h);
  for (let y = 0; y < frame.h - 3; y++) {
    for (let x = 0; x < frame.w; x++) {
      const pixel = frame.get(x,y);
      if (!pixel) continue;
      const [red,green,blue] = P.unpack(pixel);
      if (red >= 120 && green >= 90 && red - blue >= 25) {
        const tone = Math.min((red - 107) / 95,1);
        emissive.pset(x,y,P.mix([134,101,52],lightHues[index],tone));
      }
    }
  }
  if (!P.bounds(emissive)) throw new Error(`No emissive frame for ${name}`);
  P.save(emissive,path.join(assetDirectory,'母版',name+'_emission_native.png'));
  const lit = new P.Buf(frame.w,frame.h);
  lit.sprite(frame,0,0);
  lit.sprite(emissive,0,0);
  modulePreviews.push({buf:lit,label:`MODULE ${index+1} LIT`,scale:3});
}

const dock = new P.Buf(19,6);
dock.rect(2,2,17,6,[91,93,95]);
dock.rect(2,2,17,3,[136,135,128]);
for (const x of [4,13]) dock.rect(x,1,x+2,4,[62,65,67]);
P.save(dock,path.join(assetDirectory,'母版/empty_slot_native.png'));

const bright = [246,222,150];
const orange = [210,149,76];
const traces = [
  [[1,7,5,5],[5,5,7,6],[7,6,11,3]],
  [[2,7,5,4],[5,4,6,6],[6,6,10,2],[6,6,12,8]],
  [[3,6,5,5],[5,5,9,7],[8,3,10,2]],
];
for (const [index,lines] of traces.entries()) {
  const spark = new P.Buf(14,11);
  for (const line of lines) spark.line(...line,orange);
  spark.pset(5,5,bright);
  spark.pset(11,1+index,orange);
  P.save(spark,path.join(assetDirectory,'母版',`spark_0${index+1}_native.png`));
  modulePreviews.push({buf:spark,label:`FAULT ${index+1}`,scale:3});
}
P.save(P.sheet(modulePreviews,{cols:3,gap:12}),path.join(assetDirectory,'预览/点亮与故障状态.png'));
