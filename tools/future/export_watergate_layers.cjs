const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const [corePath, outputPath] = process.argv.slice(2);
if (!corePath) {
  console.error('Usage: node tools/future/export_watergate_layers.cjs <codixel core/pixel.js> [output directory]');
  process.exit(2);
}

const P = require(path.resolve(corePath));
const root = path.resolve(__dirname, '../..');
const sources = path.join(root, 'art/source/future_watergate');
const output = outputPath ? path.resolve(outputPath) : path.join(root, 'art/environment/future_watergate');
const prefix = 'future_';
const suffix = '_v001.png';

function cleanArtwork(image, name, minAlpha = 140, removeMatte = false) {
  for (let i = 0; i < image.px.length; i++) {
    const pixel = image.px[i];
    const [r, g, b] = P.unpack(pixel);
    const paleMatte = removeMatte && Math.min(r, g, b) >= 205;
    if ((pixel >>> 24) < minAlpha || paleMatte) image.px[i] = 0;
  }
  assert.ok(P.bounds(image), `${name} has no visible pixels`);
  return P.trim(image);
}

function loadArtwork(name, minAlpha = 140, removeMatte = false) {
  return cleanArtwork(P.load(path.join(sources, `${name}.png`)), name, minAlpha, removeMatte);
}

function reduce(image, width, maxColors) {
  const resized = P.resize(image, width);
  const quantized = P.quantize(resized, maxColors, { dither: 0.18 }).buf;
  return P.cleanup(quantized, { tol: 20 });
}

function makeBand(name, width, maxColors, removeMatte = false) {
  const art = P.smoothEdge(reduce(loadArtwork(name, 140, removeMatte), width, maxColors));
  // The transparent margins expose the deeper layers over the wrap point.
  return P.crop(art, -6, -2, art.w + 12, art.h + 4);
}

function makeHighCloud() {
  const image = loadArtwork('high_cloud', 68, true);
  const coverage = new P.Buf(image.w, image.h);
  for (let i = 0; i < image.px.length; i++) {
    const alpha = image.px[i] >>> 24;
    coverage.px[i] = P.rgb(alpha, alpha, alpha);
  }
  const art = reduce(image, 1056, 26);
  const scaledCoverage = P.resize(coverage, art.w, art.h);
  for (let i = 0; i < art.px.length; i++) {
    if (!(art.px[i] >>> 24)) continue;
    const alpha = Math.round((scaledCoverage.px[i] & 255) / 51) * 29;
    art.px[i] = (art.px[i] & 0x00ffffff) | (alpha << 24);
  }
  return P.crop(art, -6, -2, art.w + 12, art.h + 4);
}

function makeWatergate() {
  const reduced = reduce(loadArtwork('watergate'), 352, 50);
  // Keep the dark tunnel and the stone facade on independent layers.
  const arch = P.removeBg(reduced, {
    color: [5, 5, 5], tol: 20,
    seeds: [[Math.floor(reduced.w / 2), Math.floor(reduced.h * 0.78)]],
  });
  const art = P.smoothEdge(arch);
  const gate = P.crop(art, -2, -2, art.w + 4, art.h + 4);
  const recess = new P.Buf(gate.w, gate.h);
  const tones = P.palette([[23, 29, 30], [31, 43, 42], [45, 56, 51]], 9);
  for (let y = 0; y < reduced.h; y++) {
    for (let x = 0; x < reduced.w; x++) {
      if (!(reduced.get(x, y) >>> 24) || (arch.get(x, y) >>> 24)) continue;
      const depth = (y / reduced.h - 0.45) * 1.2;
      const texture = (P.fbm(x * 0.10, y * 0.025, 2, 12) - 0.5) * 0.22;
      recess.pset(x + 2, y + 2, tones[P.ditherIndex(depth + texture, tones.length, x, y, 0.16)]);
    }
  }
  assert.equal(gate.get(gate.w / 2, gate.h - 4) >>> 24, 0, 'Water opening must show the backdrop');
  assert.equal(recess.get(gate.w / 2, gate.h - 4) >>> 24, 255, 'Tunnel shading must meet the water');
  assert.equal(gate.get(gate.w * 0.15, gate.h - 4) >>> 24, 255, 'The stone bank beside the arch must remain');
  return [gate, recess];
}

function makeWalls() {
  const base = reduce(loadArtwork('retaining_wall'), 368, 42);
  const left = P.crop(base, 0, -2, base.w, base.h + 4);
  const right = new P.Buf(left.w, left.h);
  right.sprite(left, 0, 0, true);
  for (let y = 0; y < left.h; y++) {
    assert.equal(left.get(left.w - 1, y), right.get(0, y));
    assert.equal(right.get(right.w - 1, y), left.get(0, y));
  }
  return [left, right];
}

const sky = new P.Buf(960, 480);
P.sky(sky, {
  cols: P.palette([[151, 154, 160], [139, 145, 156], [114, 122, 136], [98, 107, 124]], 24),
  y0: 0,
  y1: sky.h,
  dither: 0.16,
});
const [leftWall, rightWall] = makeWalls();
const [watergate, watergateRecess] = makeWatergate();
const assets = {
  sky,
  high_cloud: makeHighCloud(),
  skyline: makeBand('skyline', 1024, 34, true),
  old_roofs: makeBand('old_roofs', 1104, 42, true),
  woodland: makeBand('woodland', 864, 42),
  watergate_base: watergate,
  watergate_recess: watergateRecess,
  retaining_wall_left: leftWall,
  retaining_wall_right: rightWall,
};

Object.assign(assets, require('./nearbank_assets.cjs')({
  P, sources, loadArtwork, cleanArtwork, reduce, wall: leftWall,
}));

fs.mkdirSync(output, { recursive: true });
for (const [name, image] of Object.entries(assets)) {
  assert.ok(P.bounds(image), `${name} export is blank`);
  const filename = `${prefix}${name}${suffix}`;
  P.save(image, path.join(output, filename));
  console.log(`${filename} ${image.w}x${image.h} colors=${P.colorCount(image).length}`);
}
