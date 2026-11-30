// Rebuild approved source crops with the project's Codixel processing sequence.
const fs = require('node:fs');
const path = require('node:path');
if (!process.argv[2]) throw new Error('Pass the Codixel core/pixel.js path.');
const P = require(path.resolve(process.argv[2]));
const pack = path.resolve(__dirname, '../../COSArt/场景与建筑/跨时代/art_gap_batch1');
const sources = path.join(pack, '母版');
const output = path.join(pack, '像素母版');
fs.mkdirSync(output, {recursive: true});
for (const entry of JSON.parse(fs.readFileSync(path.join(sources, 'entries.json'), 'utf8'))) {
  const source = P.load(path.join(sources, entry.stem + '_source.png'));
  const reduced = P.quantize(source, 24, {dither: true});
  const pixels = P.smoothEdge(P.cleanup(P.resize(reduced.buf, entry.width, {mode: true}), {tol: 20}));
  P.save(pixels, path.join(output, entry.stem + '.png'));
}
console.log('ART_GAP_CODIXEL count=18');
