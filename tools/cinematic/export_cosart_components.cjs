const fs = require('node:fs');
const path = require('node:path');

const [corePath, recipePath] = process.argv.slice(2);
if (!corePath || !recipePath) {
  throw new Error('Usage: node export_cosart_components.cjs <Codixel core/pixel.js> <asset recipe.json>');
}

const P = require(path.resolve(corePath));
const assetRoot = path.dirname(path.resolve(recipePath));
const recipe = JSON.parse(fs.readFileSync(recipePath, 'utf8'));
const gameDir = path.join(assetRoot, '贴图');
fs.mkdirSync(gameDir, { recursive: true });

function pad(sprite, size) {
  const [width, height] = size;
  if (width < sprite.w || height < sprite.h) throw new Error('Sprite exceeds its delivery canvas');
  const result = new P.Buf(width, height);
  result.sprite(sprite, Math.floor((width - sprite.w) / 2), height - sprite.h);
  return result;
}

function joinHorizontalEdges(sprite, band, palette) {
  if (band < 2 || 2 * band > sprite.w) throw new Error('Invalid horizontal seam band');
  const last = sprite.w - 1;
  for (let y = 0; y < sprite.h; y++) {
    const left = sprite.get(0, y);
    const right = sprite.get(last, y);
    const midpoint = left && right
      ? P.col(palette[P.nearest(palette, P.mix(P.unpack(left), P.unpack(right), 0.5))])
      : left || right;
    for (let step = 0; step < band; step++) {
      const mix = step / (band - 1);
      for (const x of [step, last - step]) {
        const original = sprite.get(x, y);
        const value = original && midpoint
          ? palette[P.nearest(palette, P.mix(P.unpack(midpoint), P.unpack(original), mix))]
          : mix < 0.5 ? midpoint : original;
        sprite.pset(x, y, value);
      }
    }
  }
}

function removeSmallIslands(sprite, minimumSize) {
  const seen = new Uint8Array(sprite.px.length);
  const { w, h } = sprite;
  for (let i = 0; i < seen.length; i++) {
    if (seen[i] || !sprite.px[i]) continue;
    const island = [i];
    seen[i] = 1;
    for (const point of island) {
      const x = point % w;
      const y = Math.floor(point / w);
      for (let row = Math.max(0, y - 1); row <= Math.min(h - 1, y + 1); row++) {
        for (let col = Math.max(0, x - 1); col <= Math.min(w - 1, x + 1); col++) {
          const neighbor = row * w + col;
          if (seen[neighbor] || !sprite.px[neighbor]) continue;
          seen[neighbor] = 1;
          island.push(neighbor);
        }
      }
    }
    if (island.length < minimumSize) {
      for (const point of island) sprite.px[point] = 0;
    }
  }
}

const palettes = new Map();
for (const component of recipe.components) {
  const source = P.load(path.join(assetRoot, component.source));
  if (component.nativePixelMaster) {
    P.save(source, path.join(gameDir, component.id + '.png'));
    console.log(JSON.stringify({ id: component.id, size: [source.w, source.h], colors: P.colorCount(source).length }));
    continue;
  }
  const crop = component.crop ? P.crop(source, ...component.crop) : source;
  const threshold = component.alphaThreshold ?? 128;
  for (let index = 0; index < crop.px.length; index++) {
    const pixel = crop.px[index];
    crop.px[index] = (pixel >>> 24) >= threshold ? (pixel | 0xff000000) >>> 0 : 0;
  }
  const cut = component.preserveFrame ? crop : P.trim(crop);
  if (!P.bounds(cut)) throw new Error(`Empty component: ${component.id}`);
  const alpha = component.alphaCoverage ?? 0.5;
  const palette = P.quantize(P.resize(cut, Math.min(cut.w, 930), { alpha }), component.colors, {
    palette: palettes.get(component.base), dither: true,
  });
  palettes.set(component.id, palette.palette);
  const sample = P.resize(palette.buf, component.width, { mode: true, alpha });
  let sprite = P.cleanup(sample, { tol: 20 });
  for (let pass = 0; pass < (component.smoothPasses ?? 2); pass++) {
    sprite = P.smoothEdge(sprite);
  }
  if (component.minimumIsland) removeSmallIslands(sprite, component.minimumIsland);
  if (!component.preserveFrame) sprite = P.trim(sprite);
  if (component.canvas) sprite = pad(sprite, component.canvas);
  for (const { area, rgb } of component.details ?? []) {
    const [x, y, width, height] = area;
    sprite.rect(x, y, x + width, y + height, palette.palette[P.nearest(palette.palette, rgb)]);
  }
  if (component.base) {
    const base = P.load(path.join(gameDir, component.base + '.png'));
    if (base.w !== sprite.w || base.h !== sprite.h) throw new Error(`Mismatched base frame for ${component.id}`);
    const [left, top, width, height] = component.patch;
    for (let y = top; y < top + height; y++) {
      for (let x = left; x < left + width; x++) base.px[y * base.w + x] = sprite.px[y * sprite.w + x];
    }
    sprite = base;
  }
  if (component.loopX) joinHorizontalEdges(sprite, component.loopX, palette.palette);
  const issues = P.edgeCheck(sprite);
  P.save(sprite, path.join(gameDir, component.id + '.png'));
  console.log(JSON.stringify({
    id: component.id,
    size: [sprite.w, sprite.h],
    colors: P.colorCount(sprite).length,
    edges: Object.fromEntries(Object.entries(issues).map(([name, points]) => [name, points.length])),
  }));
}
