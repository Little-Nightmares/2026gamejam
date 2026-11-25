const path = require('node:path');

const corePath = process.argv[2];
if (!corePath) {
  throw new Error('Usage: node tools/cinematic/export_watergate_assets.cjs <Codixel core/pixel.js>');
}

const P = require(path.resolve(corePath));
const root = path.resolve(__dirname, '../..');
const sourceDirectory = path.join(root, 'art/source/ancient_opening');
const outputDirectory = path.join(root, 'art/environment/riverbank_rebuild/opening');

const assets = [
  { name: 'watergate_facade', sampleWidth: 83, colors: 24 },
  { name: 'watergate_leaf', sampleWidth: 37, colors: 16 },
];

function finishGateLeaf(pixels) {
  const seam = [63, 52, 44];
  const iron = [47, 38, 32];
  for (const x of [5, 10, 16, 21, 26, 31]) {
    pixels.line(x, 1, x, 20, seam);
    pixels.line(x, 25, x, 38, seam);
    pixels.line(x, 43, x, 44, seam);
  }
  for (const x of [2, 8, 13, 18, 23, 29, 34]) {
    pixels.pset(x, 22, iron);
    pixels.pset(x, 40, iron);
  }
}

for (const { name, sampleWidth, colors } of assets) {
  const source = P.load(path.join(sourceDirectory, name + '_source.png'));
  for (let index = 0; index < source.px.length; index += 1) {
    const pixel = source.px[index];
    source.px[index] = (pixel >>> 24) >= 128 ? (pixel | 0xff000000) >>> 0 : 0;
  }

  const cropped = P.trim(source);
  const palette = P.quantize(P.resize(cropped, Math.min(cropped.w, 930)), colors, { dither: true });
  const sampled = P.resize(palette.buf, sampleWidth, { mode: true });
  const cleaned = P.cleanup(sampled, { tol: 20 });
  const pixels = P.trim(P.smoothEdge(P.smoothEdge(cleaned)));
  if (name === 'watergate_leaf') {
    finishGateLeaf(pixels);
  }
  const edges = P.edgeCheck(pixels);
  if (Object.values(edges).some(points => points.length > 0)) {
    throw new Error(name + ' has stray edge pixels.');
  }

  P.save(pixels, path.join(outputDirectory, name + '.png'));
  console.log(name, pixels.w, pixels.h, P.colorCount(pixels).length + ' colors');
}
