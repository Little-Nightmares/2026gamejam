const fs = require('node:fs');
const path = require('node:path');

const [core, stall, lantern] = process.argv.slice(2);
if (!core || !stall || !lantern) {
  throw new Error('Usage: node generate_cosart_ancient_prop_effects.cjs <Codixel core> <pancake stall dir> <fish lantern dir>');
}
const P = require(path.resolve(core));

function saveMaster(folder, id, image) {
  P.save(image, path.join(folder, '母版', id + '.png'));
}

function rgba(color, alpha) {
  return ((P.col(color) & 0xffffff) | (alpha << 24)) >>> 0;
}

for (let frame = 0; frame < 6; frame++) {
  const steam = new P.Buf(38, 32);
  for (const [index, base] of [9, 19, 28].entries()) {
    const age = ((frame + index * 2) % 6 + 0.5) / 6;
    const rise = Math.round(age * 19);
    const bottom = 30 - rise;
    const width = Math.round(2 + age * 2);
    for (let y = bottom - 8; y < bottom; y++) {
      const bend = Math.round(Math.sin((y + frame * 1.5 + index * 4) / 3.2) * (1 + age));
      const fade = Math.round(164 * (1 - age * 0.65) * (y - bottom + 9) / 9);
      steam.rect(base + bend - width, y, base + bend + width, y + 1, rgba([148, 142, 128], Math.round(fade * 0.55)));
      steam.rect(base + bend - 1, y, base + bend + 1, y + 1, rgba([203, 196, 177], fade));
    }
  }
  saveMaster(stall, 'steam_0' + frame, steam);
}

const lit = P.load(path.join(lantern, '贴图', 'fish_lit.png'));
const glow = new P.Buf(lit.w, lit.h);
for (let y = 0; y < lit.h; y++) {
  for (let x = 0; x < lit.w; x++) {
    const color = lit.get(x, y);
    if (!color) continue;
    const [r, g, b] = P.unpack(color);
    const radius = Math.hypot((x - lit.w * 0.62) / 12, (y - lit.h * 0.52) / 8);
    const emission = P.clamp((r * 0.55 + g * 0.35 + b * 0.1 - 137) / 95) * P.clamp(1 - radius * 0.63);
    if (emission > 0.05) glow.pset(x, y, rgba([244, 176, 81], Math.round(229 * emission)));
  }
}
saveMaster(lantern, 'fish_lit_emission', glow);
