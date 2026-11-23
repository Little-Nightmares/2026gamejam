const fs = require('node:fs');
const path = require('node:path');

const [corePath, sourcePath, outputPath] = process.argv.slice(2);
if (!corePath || !sourcePath || !outputPath) {
  console.error('Usage: node export_codixel_frontage.cjs <codixel core/pixel.js> <approved source.png> <output.png>');
  process.exit(2);
}
const P = require(path.resolve(corePath));
const source = P.load(sourcePath);
if (source.w !== 2042 || source.h !== 770) throw new Error('Expected the approved 2042x770 frontage source.');
const trimmed = P.crop(source, 18, 9, 2007, 744);
const reduced = P.quantize(P.resize(trimmed, 930), 24, {dither: true});
const art = P.smoothEdge(P.cleanup(P.resize(reduced.buf, 186, {mode: true}), {tol: 20}));

// These edits simplify mullions and slats at native size using existing palette colors.
const ink = (rgb) => reduced.palette.reduce((best, color) => P.dist2(color, rgb) < P.dist2(best, rgb) ? color : best);
const dark = ink([57, 45, 38]);
const timber = ink([86, 69, 55]);
const lit = ink([127, 105, 87]);
const paper = ink([156, 141, 124]);
const paperShade = ink([128, 115, 100]);
const paperLight = ink([169, 152, 133]);
function lattice(x0, y0, x1, y1, rails) {
  art.rect(x0, y0, x1, y1, dark);
  art.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, paperShade);
  for (let x = x0 + 2, i = 0; x < x1 - 1; x += 3, i++) {
    const pane = i % 5 === 1 ? paperLight : paper;
    art.rect(x, y0 + 2, Math.min(x + 2, x1 - 1), y1 - 1, pane);
    art.line(x - 1, y0 + 1, x - 1, y1 - 2, timber);
  }
  for (const rail of rails) art.line(x0 + 1, y0 + rail, x1 - 2, y0 + rail, timber);
  art.line(x0 + 1, y1 - 1, x1 - 2, y1 - 1, lit);
}
for (const window of [[12, 11, 41, 22], [56, 12, 84, 24], [90, 12, 125, 24], [141, 15, 175, 26]]) {
  lattice(...window, [4, 8]);
}
lattice(167, 37, 177, 52, [5, 10]);
for (const [left, right] of [[136, 149], [151, 164]]) {
  art.rect(left, 37, right, 60, dark);
  for (let x = left + 1; x < right - 1; x += 2) art.line(x, 38, x, 58, lit);
  for (const row of [45, 53, 59]) art.line(left, row, right - 1, row, timber);
}

const edges = P.edgeCheck(art);
if (art.w !== 186 || art.h !== 69 || Object.values(edges).some((part) => part.length !== 0)) {
  throw new Error('Frontage failed the approved size or silhouette check.');
}
fs.mkdirSync(path.dirname(outputPath), {recursive: true});
P.save(art, outputPath);
console.log(`Saved ${art.w}x${art.h} with ${P.colorCount(art).length} colors to ${outputPath}`);
