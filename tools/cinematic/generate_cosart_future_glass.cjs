const path = require('node:path');

const [core, skybridgeDirectory, liftDirectory] = process.argv.slice(2);
if (!core || !skybridgeDirectory || !liftDirectory) {
  throw new Error('Usage: node generate_cosart_future_glass.cjs <Codixel core> <skybridge asset> <elevator asset>');
}
const P = require(path.resolve(core));
const metal = [[58,68,73],[82,95,98],[111,124,124],[150,160,156]];
const bronze = [173,148,104];

function rgba(red, green, blue, alpha) {
  return ((alpha << 24) | (blue << 16) | (green << 8) | red) >>> 0;
}

const bridge = P.load(path.join(skybridgeDirectory,'贴图/skybridge_mullions.png'));
const bridgeGlass = new P.Buf(bridge.w, bridge.h);
for (let y = 4; y < bridge.h - 4; y++) {
  for (let x = 3; x < bridge.w - 3; x++) {
    if (!bridge.get(x,y)) bridgeGlass.pset(x,y,rgba(117,151,160,y < 7 ? 49 : 72));
  }
}

const shaft = new P.Buf(24,136);
const landings = [40,83,130];
for (const x of [1,20]) {
  shaft.rect(x,3,x+3,132,metal[0]);
  shaft.rect(x,3,x+1,130,metal[2]);
  shaft.rect(x+1,4,x+2,130,metal[1]);
}
shaft.rect(0,1,24,8,metal[1]);
shaft.rect(1,1,23,3,metal[2]);
shaft.rect(6,4,18,7,metal[0]);
shaft.rect(9,4,15,6,metal[2]);
shaft.rect(0,132,24,136,metal[1]);
shaft.rect(1,132,23,133,metal[3]);
for (const y of landings) {
  shaft.rect(0,y,24,y+3,metal[0]);
  shaft.rect(0,y,24,y+1,metal[2]);
  for (const x of [2,20]) shaft.rect(x,y-2,x+2,y,bronze);
}

const shaftGlass = new P.Buf(shaft.w,shaft.h);
for (let y = 8; y < 132; y++) {
  for (let x = 4; x < 20; x++) {
    if (!shaft.get(x,y)) shaftGlass.pset(x,y,rgba(106,147,157,37));
  }
}

const cabin = new P.Buf(19,30);
cabin.rect(0,0,19,4,metal[1]);
cabin.rect(1,0,18,1,metal[3]);
cabin.rect(0,26,19,30,metal[1]);
cabin.rect(1,26,18,27,metal[3]);
for (const x of [0,17]) {
  cabin.rect(x,3,x+2,27,metal[0]);
  cabin.rect(x,4,x+1,25,metal[2]);
}
cabin.rect(9,4,10,26,metal[1]);
cabin.rect(2,20,9,21,bronze);
cabin.rect(10,20,17,21,bronze);
cabin.rect(4,1,6,2,metal[3]);
cabin.rect(13,1,15,2,metal[3]);

const cabinGlass = new P.Buf(cabin.w,cabin.h);
for (let y = 4; y < 26; y++) {
  for (let x = 2; x < 17; x++) {
    if (!cabin.get(x,y)) cabinGlass.pset(x,y,rgba(127,162,167,y < 7 ? 48 : 77));
  }
}

P.save(bridgeGlass,path.join(skybridgeDirectory,'母版/skybridge_glass_native.png'));
for (const [name,sprite] of Object.entries({shaft, cabin, shaft_glass:shaftGlass, cabin_glass:cabinGlass})) {
  P.save(sprite,path.join(liftDirectory,'母版',name+'_native.png'));
}
