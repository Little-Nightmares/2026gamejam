const path = require('node:path');

const [core, rack, lamps, boat] = process.argv.slice(2);
if (!core || !rack || !lamps || !boat) {
  throw new Error('Usage: node generate_cosart_modern_props.cjs <Codixel core> <rack dir> <table lamps dir> <paper boat dir>');
}
const P = require(path.resolve(core));

function texture(pack, id) {
  return P.load(path.join(pack, '贴图', id + '.png'));
}

function saveMaster(pack, id, image) {
  P.save(image, path.join(pack, '母版', id + '.png'));
}

const full = texture(rack, 'rack_wide');
const bounds = P.bounds(full);
const shortRack = new P.Buf(full.w, full.h);
const removeWidth = 4;
const cutX = bounds.x + bounds.w - 17;
for (let y = 0; y < full.h; y++) {
  for (let x = 0; x < cutX; x++) shortRack.pset(x + 2, y, full.get(x, y));
  for (let x = cutX + removeWidth; x < full.w - 2; x++) {
    shortRack.pset(x - 2, y, full.get(x, y));
  }
}
saveMaster(rack, 'rack_short', shortRack);

for (const [id, center, color] of [
  ['lamp_01', [0.50, 0.38], [251, 170, 92]],
  ['lamp_02', [0.51, 0.37], [248, 189, 106]],
  ['lamp_03', [0.49, 0.35], [255, 215, 147]],
]) {
  const base = texture(lamps, id);
  const emission = new P.Buf(base.w, base.h);
  for (let y = 0; y < base.h; y++) {
    for (let x = 0; x < base.w; x++) {
      const solid = base.get(x, y);
      if (!solid) continue;
      const radius = Math.hypot((x / base.w - center[0]) * 2.85, (y / base.h - center[1]) * 4.15);
      const inputColor = P.unpack(solid);
      const brightness = Math.min(1, (inputColor[0] + inputColor[1] + inputColor[2]) / 370);
      const alpha = Math.round(210 * P.clamp(1 - radius) * brightness);
      if (alpha > 11) emission.pset(x, y, (P.col(color) & 0xffffff) | (alpha << 24));
    }
  }
  saveMaster(lamps, id + '_emission', emission);
}

const paper = texture(boat, 'boat_blank');
const ink = [
  '....#....',
  '.#######.',
  '....#....',
  '..#.#.#..',
  '...###...',
  '#########',
  '...###...',
  '..#.#.#..',
  '.#..#..#.',
  '#...#...#',
];
for (const [y, line] of ink.entries()) {
  for (const [x, bit] of Array.from(line).entries()) {
    if (bit === '#') paper.pset(24 + x - Math.floor(y / 5), 15 + y, [103, 67, 61]);
  }
}
saveMaster(boat, 'boat_lettered', paper);
