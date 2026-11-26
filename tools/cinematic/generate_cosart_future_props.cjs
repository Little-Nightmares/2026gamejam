const path = require('node:path');

const [core, root, fishFile] = process.argv.slice(2);
if (!core || !root || !fishFile) {
  throw new Error('Usage: node generate_cosart_future_props.cjs <Codixel core> <future prop category> <lit ancient fish PNG>');
}
const P = require(path.resolve(core));

function texture(pack, id) {
  return P.load(path.join(root, 'prop_03_' + pack, '贴图', id + '.png'));
}

function master(pack, id, image) {
  P.save(image, path.join(root, 'prop_03_' + pack, '母版', id + '.png'));
}

function rgba(color, alpha) {
  return ((P.col(color) & 0xffffff) | (alpha << 24)) >>> 0;
}

function writeGlass(pack, source, frameId, glassId, areas, color, reflect, opacity) {
  const frame = P.load(path.join(root, 'prop_03_' + pack, '母版', source + '.png'));
  const glass = new P.Buf(frame.w, frame.h);
  for (const [x, y, w, h] of areas) {
    for (let row = 0; row < h; row++) {
      for (let col = 0; col < w; col++) {
        const sheen = col + row <= 6 || col === w-1;
        frame.pset(x + col, y + row, 0);
        glass.pset(x + col, y + row, rgba(sheen ? reflect : color, opacity[Number(sheen)]));
      }
    }
  }
  master(pack, frameId, frame);
  master(pack, glassId, glass);
  return frame;
}

const meal = 'smart_meal_wall';
const lockerSlots = [];
for (const y of [17, 38, 59]) {
  for (const x of [10, 34, 58, 83]) lockerSlots.push([x, y, 16, 15]);
}
writeGlass(meal, 'locker_pre_glass', 'locker_frame', 'locker_glass', lockerSlots, [105, 143, 148], [163, 192, 182], [46, 86]);
const ready = new P.Buf(16, 15);
ready.rect(0, 0, 16, 1, rgba([149, 226, 204], 212));
ready.rect(0, 14, 16, 15, rgba([102, 202, 179], 184));
ready.rect(0, 1, 1, 14, rgba([102, 202, 179], 184));
ready.rect(15, 1, 16, 14, rgba([102, 202, 179], 184));
master(meal, 'locker_ready', ready);

const museum = 'museum_cabinet';
const cabinetFrame = writeGlass(museum, 'cabinet_pre_glass', 'cabinet_frame', 'cabinet_glass',
  [[8, 11, 49, 22], [8, 38, 49, 17], [8, 59, 49, 17]], [112, 145, 149], [177, 198, 194], [44, 75]);
cabinetFrame.rect(5, 9, 7, 79, [105, 102, 87]);
cabinetFrame.rect(58, 9, 60, 79, [118, 114, 97]);
cabinetFrame.rect(7, 55, 59, 58, [91, 114, 114]);
cabinetFrame.rect(8, 55, 58, 56, [137, 160, 151]);
master(museum, 'cabinet_frame', cabinetFrame);
master(museum, 'restored_fish_lantern', P.load(fishFile));

function brightAreas(pack, id, areas, tint, threshold) {
  const base = texture(pack, id);
  const glow = new P.Buf(base.w, base.h);
  for (const [x, y, w, h] of areas) {
    for (let row = y; row < y+h; row++) {
      for (let col = x; col < x+w; col++) {
        const pixel = base.get(col, row);
        if (!pixel) continue;
        const [r, g, b] = P.unpack(pixel);
        const value = (r+g+b)/3;
        if (value >= threshold) glow.pset(col, row, rgba(tint, Math.round(Math.min(227, 85+(value-threshold)*2))));
      }
    }
  }
  master(pack, id+'_emission', glow);
}

brightAreas(museum, 'relic_plaque', [[19, 7, 74, 24]], [239, 195, 110], 103);
brightAreas('light_poles', 'light_pole_01', [[5, 12, 13, 56]], [238, 220, 163], 125);
brightAreas('light_poles', 'light_pole_02', [[5, 16, 14, 58]], [224, 227, 180], 125);
brightAreas('light_poles', 'light_pole_03', [[4, 16, 16, 64]], [229, 235, 200], 125);
brightAreas('kid_template_lamp', 'lamp_template', [[7, 23, 31, 41]], [255, 203, 132], 149);

const arcs = [
  [[39, 18], [43, 14], [42, 11], [46, 8]],
  [[39, 20], [43, 16], [42, 14], [46, 13], [44, 10], [47, 7]],
  [[40, 21], [43, 23], [45, 19], [47, 18]],
];
for (const [index, points] of arcs.entries()) {
  const spark = new P.Buf(48, 44);
  for (let n = 1; n < points.length; n++) {
    const [x0,y0] = points[n-1], [x1,y1] = points[n];
    spark.line(x0, y0+1, x1, y1+1, rgba([109, 186, 230], 160));
    spark.line(x0, y0, x1, y1, [222, 241, 242]);
  }
  spark.pset(46, 23-index*2, [203, 228, 235]);
  master('breaker_boxes', 'breaker_spark_0'+index, spark);
}
