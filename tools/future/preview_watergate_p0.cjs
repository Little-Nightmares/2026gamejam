const fs = require('node:fs');
const path = require('node:path');

const [corePath, outputPath] = process.argv.slice(2);
if (!corePath || !outputPath) {
  console.error('Usage: node tools/future/preview_watergate_p0.cjs <codixel core/pixel.js> <review directory>');
  process.exit(2);
}
const P = require(path.resolve(corePath));
const output = path.resolve(outputPath);
const root = path.resolve(__dirname, '../../art/environment/future_watergate');
const frames = new Map();
const width = 960;
const height = 540;
const walk = 394;
const waterline = 321;
const nearWaterline = 453;

function asset(id) {
  if (!frames.has(id)) frames.set(id, P.load(path.join(root, `future_${id}_v001.png`)));
  return frames.get(id);
}

function blit(target, source, x, y, { opacity = 1, flip = false, left = 0, right = width, tint } = {}) {
  for (let sy = Math.max(0, -y); sy < Math.min(source.h, target.h - y); sy++) {
    for (let sx = Math.max(0, Math.max(0, left) - x); sx < Math.min(source.w, Math.min(target.w, right) - x); sx++) {
      const c = source.get(flip ? source.w - 1 - sx : sx, sy);
      const alpha = (c >>> 24) / 255 * opacity;
      if (!alpha) continue;
      const at = (y + sy) * target.w + x + sx;
      const back = target.px[at];
      const remaining = (back >>> 24) / 255 * (1 - alpha);
      const total = alpha + remaining;
      const rgb = P.mix(P.unpack(back), tint || P.unpack(c), alpha / total).map(Math.round);
      target.px[at] = (P.rgb(...rgb) & 0xffffff) | (Math.round(total * 255) << 24);
    }
  }
}

function tile(target, names, offset, y, options = {}) {
  const images = names.map(asset);
  const panelWidth = images[0].w;
  const period = images.length * panelWidth * (options.alternate ? 2 : 1);
  const start = -((Math.round(offset) % period + period) % period);
  for (let x = start, i = 0; x < width; x += panelWidth, i++) {
    blit(target, images[i % images.length], x, y, { ...options, flip: options.alternate && i % 2 === 1 });
  }
}

function hills(target, camera) {
  const ridges = [
    { y: 159, height: 58, shift: 0.10, tint: [107, 116, 122], seed: 21 },
    { y: 202, height: 67, shift: 0.15, tint: [77, 92, 94], seed: 49 },
  ];
  for (const ridge of ridges) {
    for (let x = 0; x < width; x++) {
      const gx = x + camera * ridge.shift;
      const side = P.fbm(gx * 0.005, ridge.seed, 3, ridge.seed);
      const grain = (P.noise(gx * 0.22, ridge.seed, ridge.seed) - 0.5) * 3;
      const top = Math.round(ridge.y - side * ridge.height + grain);
      for (let y = top; y < 290; y++) {
        const haze = P.clamp((y - top) / 154) * 0.5;
        const rgb = P.mix(ridge.tint, [122, 129, 134], haze).map(Math.round);
        target.pset(x, y, P.col(rgb));
      }
    }
  }
}

function render(camera) {
  const canvas = new P.Buf(width, height);
  const layers = [];
  function layer(name, draw) {
    const art = new P.Buf(width, height);
    draw(art);
    layers.push({ name, art });
    blit(canvas, art, 0, 0);
  }
  const delta = camera - 560;
  const gateX = 130 - Math.round(delta * 0.67);
  const lampX = 705 - Math.round(delta * 0.67);
  const shopX = -105 - delta;
  const benchX = 768 - delta;
  const draw = (target, id, x, y, options) => blit(target, asset(id), x, y, options);
  const anchor = (target, id, x, baseline, options) => draw(target, id, x, baseline - asset(id).h + 2, options);

  layer('00 sky', image => blit(image, P.resize(asset('sky'), width, height), 0, 0));
  layer('01 high clouds', image => {
    tile(image, ['high_cloud'], camera * 0.06 + 53, 36, { opacity: 0.61 });
    tile(image, ['high_cloud'], camera * 0.06 + 510, 67, { opacity: 0.36 });
  });
  layer('02 far town and bridge', image => {
    hills(image, camera);
    tile(image, ['skyline'], camera * 0.19 + 112, 191, { opacity: 0.77 });
    anchor(image, 'bridge', 570 - Math.round(delta * 0.19), 283, { opacity: 0.58 });
  });
  layer('03 roofs', image => tile(image, ['old_roofs'], camera * 0.67 + 75, 180, { opacity: 0.90 }));
  layer('04 woodland', image => tile(image, ['woodland'], camera * 0.42 - 188, 38, { alternate: true }));
  layer('05 far bank', image => {
    const wallNames = ['retaining_wall_left', 'retaining_wall_right'];
    const wallY = waterline - 59;
    tile(image, wallNames, camera * 0.67, wallY, { right: Math.max(0, gateX + 10) });
    tile(image, wallNames, camera * 0.67, wallY, { left: Math.min(width, gateX + asset('watergate_base').w - 10) });
    const gateY = waterline - 118;
    draw(image, 'watergate_recess', gateX, gateY);
    draw(image, 'watergate_base', gateX, gateY);
    anchor(image, 'public_lamp', lampX, waterline - 9);
  });
  layer('06 far lamp glow', image => {
    const height = asset('public_lamp').h;
    const y = waterline - 7 - height;
    image.blob(lampX + 15, y + 16, 28, 0x2067a4d5, 0.82, 0.45, 0.52);
    image.blob(lampX + 18, waterline - 14, 56, 0x1c5a9bce, 0.74, 0.48, 0.15);
    draw(image, 'public_lamp_emission', lampX, y, { tint: [255, 194, 120], opacity: 0.85 });
  });

  const far = P.crop(canvas, 0, 0, width, height);
  layer('07 canal base', image => blit(image, P.resize(asset('water_base'), width, height - waterline), 0, waterline));
  layer('08 structure reflections', image => {
    for (let y = waterline; y < walk - 13; y++) {
      const depth = y - waterline;
      for (let x = 0; x < width; x++) {
        const bend = (P.fbm(x * 0.022, y * 0.17, 2, 61) - 0.5) * (3 + depth * 0.16);
        const sample = far.get(x + Math.round(bend), waterline - 1 - Math.floor(depth * 1.15));
        const alpha = Math.round(P.clamp(0.66 - depth * 0.007) * 255);
        if (sample >>> 24) image.pset(x, y, (sample & 0xffffff) | (alpha << 24));
      }
    }
  });
  layer('09 water glints', image => {
    tile(image, ['ripples_far'], camera * 0.67 + 29, waterline + 3, { opacity: 0.42 });
    tile(image, ['ripples_near'], camera, nearWaterline + 3, { opacity: 0.52 });
    draw(image, 'reflection_lamp', lampX - 17, waterline + 5, { opacity: 0.84 });
    draw(image, 'reflection_shop', shopX + 150, nearWaterline, { opacity: 0.90 });
  });
  layer('10 paving and near quay', image => {
    tile(image, ['quay_left', 'quay_right'], camera + 70, nearWaterline - asset('quay_left').h);
    tile(image, ['paving_left', 'paving_right'], camera, nearWaterline - asset('quay_left').h - asset('paving_left').h + 2);
    draw(image, 'shore_steps', 913 - delta, nearWaterline - 43);
    draw(image, 'railing_run', 610 - delta, walk - 40, { opacity: 0.86 });
    draw(image, 'railing_post', 607 - delta, walk - 40);
    draw(image, 'railing_end', 679 - delta, walk - 40, { flip: true });
  });
  layer('11 shop and furnishings', image => {
    const shopY = walk + 1 - asset('shop_base').h;
    draw(image, 'shop_base', shopX, shopY);
    draw(image, 'shop_emission', shopX, shopY, { tint: [240, 174, 104], opacity: 0.56 });
    draw(image, 'shop_hanging_lamp', shopX + 213, shopY + 88);
    draw(image, 'shop_hanging_lamp_emission', shopX + 213, shopY + 88, { tint: [255, 201, 134], opacity: 0.95 });
    draw(image, 'shop_sign', shopX + 217, shopY + 70);
    anchor(image, 'shop_table', 142 - delta, walk);
    anchor(image, 'shop_bowls', 147 - delta, walk - 24);
    anchor(image, 'shop_stool', 174 - delta, walk + 3);
    anchor(image, 'shop_basket', 26 - delta, walk + 2);
    anchor(image, 'shop_plant', 114 - delta, walk + 2);
    anchor(image, 'wayfinding', 659 - delta, walk + 3);
    anchor(image, 'bollard', 717 - delta, walk + 4);
    anchor(image, 'bollard_emission', 717 - delta, walk + 4, { tint: [245, 176, 111], opacity: 0.8 });
    draw(image, 'bench', benchX, walk - 26);
  });
  layer('12 local warmth', image => {
    image.blob(shopX + 220, walk + 5, 102, 0x32609cdd, 0.82, 0.54, 0.16);
    image.blob(725 - delta, walk + 4, 30, 0x3a69a6dc, 0.88, 0.45, 0.14);
  });
  layer('13 residents', image => {
    for (const [id, x] of [['vendor_idle', 97 - delta], ['traveler_idle', 477], ['child_idle', benchX - 25], ['elder_seated', benchX + 33]]) {
      image.blob(x, walk, 9, 0x25151a19, 0.7, 0, 0.22);
      const pose = P.resize(asset(id), 80, 96);
      blit(image, pose, x - 40, walk - 84);
    }
  });
  layer('14 foreground', image => {
    const sway = Math.round(P.clamp(delta * 0.18, -53, 53));
    draw(image, 'foreground_camphor', -169 - sway, -38, { opacity: 0.84 });
    draw(image, 'foreground_willow', 848 - sway, -77, { opacity: 0.92, flip: true });
  });
  return { canvas, layers };
}

fs.mkdirSync(output, { recursive: true });
const center = render(560);
const stack = center.layers.map(({ name, art }, index) => {
  const source = `layers/${String(index).padStart(2, '0')}.png`;
  fs.mkdirSync(path.join(output, 'layers'), { recursive: true });
  P.save(art, path.join(output, source));
  return { name, source };
});
fs.writeFileSync(path.join(output, 'stack.json'), JSON.stringify({ width, height, order: 'bottom-to-top', layers: stack }, null, 2));
P.save(center.canvas, path.join(output, 'future_watergate_p0.png'));
const checks = [0, 560, 1120].map((position, index) => ({
  buf: P.resize(position === 560 ? center.canvas : render(position).canvas, 432),
  label: ['LEFT', 'CENTER', 'RIGHT'][index],
}));
P.save(P.sheet(checks, { cols: 3, gap: 12 }), path.join(output, 'future_watergate_p0_camera_check.png'));
console.log(`Review art ${width}x${height}, ${stack.length} independent groups, three camera positions`);
