const assert = require('node:assert/strict');
const path = require('node:path');

module.exports = ({ P, sources, loadArtwork, cleanArtwork, reduce, wall }) => {
  const loadSheet = name => P.load(path.join(sources, `${name}.png`));

  function cell(sheet, cols, rows, index) {
    const x = index % cols;
    const y = Math.floor(index / cols);
    const left = Math.floor(x * sheet.w / cols);
    const top = Math.floor(y * sheet.h / rows);
    const right = Math.floor((x + 1) * sheet.w / cols);
    const bottom = Math.floor((y + 1) * sheet.h / rows);
    return cleanArtwork(P.crop(sheet, left, top, right - left, bottom - top), `sheet cell ${index}`);
  }

  function sprite(source, width, colors, keepDetail = false) {
    const output = reduce(source, width, colors);
    const silhouette = keepDetail ? output : P.smoothEdge(output);
    return P.crop(silhouette, -2, -2, silhouette.w + 4, silhouette.h + 4);
  }

  function atHeight(source, height, colors, keepDetail = false) {
    return sprite(source, Math.round(source.w * height / source.h), colors, keepDetail);
  }

  function character(source, height, colors, faceLeft = false, seated = false) {
    const width = Math.round(source.w * height / source.h);
    let sampled = P.resize(source, width, height);
    if (seated) {
      // Preserve the silhouette above the hip and align the legs to a 22-unit seat.
      const hip = Math.round(source.h * 0.67);
      const seat = 44;
      sampled = new P.Buf(width, height);
      sampled.sprite(P.resize(P.crop(source, 0, 0, source.w, hip), width, height - seat), 0, 0);
      sampled.sprite(P.resize(P.crop(source, 0, hip, source.w, source.h - hip), width, seat), 0, height - seat);
    }
    const palette = P.quantize(sampled, colors, { dither: 0.18 }).buf;
    const cleaned = P.smoothEdge(P.cleanup(palette, { tol: 20 }));
    const trimmed = P.trim(cleaned);
    const frame = new P.Buf(160, 192);
    frame.sprite(trimmed, 80 - Math.floor(trimmed.w / 2), 168 - trimmed.h, faceLeft);
    const bounds = P.bounds(frame);
    assert.equal(bounds.y + bounds.h, 168);
    return frame;
  }

  function emission(base, inside, cutoff) {
    const mask = new P.Buf(base.w, base.h);
    for (let y = 0; y < base.h; y++) {
      for (let x = 0; x < base.w; x++) {
        const color = base.get(x, y);
        const [r, g, b] = P.unpack(color);
        if (!(color >>> 24) || !inside(x / base.w, y / base.h) || r < cutoff || r - g < 8 || g - b < 5) continue;
        const alpha = Math.round(P.clamp((r - cutoff + 18) / 110) * 170);
        mask.pset(x, y, (alpha << 24) | 0xffffff);
      }
    }
    assert.ok(P.bounds(mask), 'Expected a nonempty emission mask');
    return mask;
  }

  function mirroredPair(left) {
    const right = new P.Buf(left.w, left.h);
    right.sprite(left, 0, 0, true);
    for (let y = 0; y < left.h; y++) {
      assert.equal(left.get(left.w - 1, y), right.get(0, y));
      assert.equal(right.get(right.w - 1, y), left.get(0, y));
    }
    return [left, right];
  }

  const [pavingLeft, pavingRight] = mirroredPair(reduce(loadArtwork('wet_paving'), 368, 30));
  const quay = P.resize(P.crop(wall, 0, 2, wall.w, wall.h - 4), wall.w, 43);
  const [quayLeft, quayRight] = mirroredPair(P.quantize(quay, 42, { dither: 0.18 }).buf);

  const steps = new P.Buf(78, 43);
  for (let row = 0; row < 5; row++) {
    const width = 49 + row * 6;
    const x = (steps.w - width) >> 1;
    const stone = P.crop(quayLeft, 42 + row * 9, 4 + row * 5, width, 8);
    steps.sprite(stone, x, 3 + row * 8);
    steps.line(x, 3 + row * 8, x + width - 1, 3 + row * 8, [110 - row * 6, 110 - row * 6, 101 - row * 6]);
  }

  const bench = new P.Buf(88, 26);
  bench.sprite(P.crop(quayLeft, 90, 0, 84, 8), 2, 4);
  bench.sprite(P.crop(quayLeft, 9, 14, 10, 14), 10, 12);
  bench.sprite(P.crop(quayLeft, 29, 14, 10, 14), 68, 12);
  bench.line(3, 4, 84, 4, [137, 134, 122]);

  const rail = new P.Buf(72, 42);
  const iron = [72, 80, 74];
  const rim = [105, 112, 98];
  rail.rect(0, 4, 72, 8, iron);
  rail.line(0, 4, 71, 4, rim);
  rail.rect(0, 24, 72, 27, iron);
  const post = new P.Buf(10, 42);
  post.rect(2, 2, 8, 39, iron);
  post.line(2, 3, 2, 36, rim);
  post.rect(0, 38, 10, 42, [91, 94, 85]);
  const railEnd = P.crop(rail, 0, 0, 21, rail.h);
  railEnd.sprite(post, 1, 0);

  const water = new P.Buf(960, 192);
  const bedColors = P.palette([[50, 65, 65], [44, 57, 58], [34, 44, 48]], 15);
  for (let y = 0; y < water.h; y++) {
    for (let x = 0; x < water.w; x++) {
      const fold = (P.fbm(x * 0.007, y * 0.055, 2, 24) - 0.5) * 0.21;
      const depth = y / water.h;
      water.pset(x, y, bedColors[P.ditherIndex(depth + fold, bedColors.length, x, y, 0.15)]);
    }
  }

  function ripples(width, height, count, seed, warm = false) {
    const image = new P.Buf(width, height);
    const random = P.rng(seed);
    const tones = warm ? [[111, 81, 48], [155, 110, 60], [197, 148, 86]] : [[79, 96, 96], [101, 114, 112], [120, 130, 126]];
    for (let i = 0; i < count; i++) {
      const y = 1 + Math.floor(random() * (height - 2));
      const length = 2 + Math.floor(random() * (3 + y * 0.15));
      const x = warm
        ? Math.floor(width / 2 + (random() - 0.5) * width * (0.2 + y / height * 0.65))
        : Math.floor(random() * (width - length));
      const base = P.col(tones[Math.floor(random() * tones.length)]);
      const alpha = Math.floor((warm ? 86 : 47) + random() * (warm ? 94 : 81));
      image.line(x, y, Math.min(image.w - 1, x + length), y, (base & 0xffffff) | (alpha << 24));
    }
    return image;
  }

  const lights = loadSheet('lights');
  const publicLamp = atHeight(cell(lights, 3, 1, 0), 98, 38, true);
  const bollard = atHeight(cell(lights, 3, 1, 2), 32, 26);
  const shop = sprite(loadArtwork('shop'), 288, 52);
  const hanging = new P.Buf(14, 18);
  hanging.line(7, 0, 7, 7, [97, 83, 67]);
  hanging.poly([[3, 8], [10, 8], [12, 12], [2, 12]], [95, 79, 58]);
  hanging.rect(4, 12, 10, 15, [170, 116, 61]);
  hanging.rect(5, 13, 9, 14, [226, 171, 105]);

  const plants = loadSheet('foreground_twigs');
  const people = loadSheet('residents');
  const props = loadSheet('daily_props');

  return {
    bridge: sprite(loadArtwork('bridge'), 236, 36, true),
    shop_base: shop,
    shop_emission: emission(shop, (x, y) => x > 0.50 && x < 0.88 && y > 0.49 && y < 0.69, 75),
    public_lamp: publicLamp,
    public_lamp_emission: emission(publicLamp, (x, y) => x < 0.56 && y < 0.14, 148),
    wayfinding: atHeight(cell(lights, 3, 1, 1), 48, 29),
    bollard: bollard,
    bollard_emission: emission(bollard, (x, y) => y < 0.29, 138),
    paving_left: pavingLeft,
    paving_right: pavingRight,
    quay_left: quayLeft,
    quay_right: quayRight,
    shore_steps: steps,
    railing_run: rail,
    railing_end: railEnd,
    railing_post: post,
    bench,
    foreground_camphor: sprite(cell(plants, 2, 1, 0), 224, 37, true),
    foreground_willow: sprite(cell(plants, 2, 1, 1), 166, 34, true),
    traveler_idle: character(loadArtwork('traveler_v002'), 136, 28),
    vendor_idle: character(cell(people, 3, 1, 0), 128, 30),
    elder_seated: character(cell(people, 3, 1, 1), 112, 30, false, true),
    child_idle: character(cell(people, 3, 1, 2), 88, 25, true),
    shop_table: sprite(cell(props, 3, 2, 0), 24, 24),
    shop_stool: sprite(cell(props, 3, 2, 1), 17, 23),
    shop_bowls: sprite(cell(props, 3, 2, 2), 15, 25),
    shop_sign: sprite(cell(props, 3, 2, 3), 39, 28, true),
    shop_plant: sprite(cell(props, 3, 2, 4), 18, 25, true),
    shop_basket: sprite(cell(props, 3, 2, 5), 21, 26),
    shop_hanging_lamp: hanging,
    shop_hanging_lamp_emission: emission(hanging, (x, y) => y > 0.61, 155),
    water_base: water,
    ripples_near: ripples(440, 96, 76, 42),
    ripples_far: ripples(440, 56, 46, 21),
    reflection_lamp: ripples(64, 104, 38, 17, true),
    reflection_shop: ripples(90, 80, 36, 69, true),
  };
};
