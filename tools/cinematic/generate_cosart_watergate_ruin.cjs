const fs = require('node:fs');
const path = require('node:path');

const [core, ancientFacade, ruinDirectory, markDirectory] = process.argv.slice(2);
if (!core || !ancientFacade || !ruinDirectory || !markDirectory) {
  throw new Error('Usage: node generate_cosart_watergate_ruin.cjs <Codixel core> <ancient facade PNG> <ruin master dir> <mark master dir>');
}
const P = require(path.resolve(core));
const ancient = P.load(ancientFacade);
const ruin = new P.Buf(ancient.w, ancient.h);
const stone = [[74,76,80], [92,95,99], [104,106,110], [115,117,117], [127,127,127], [142,142,139]];
const roofline = [[6,30],[9,30],[9,25],[15,25],[15,22],[25,22],[25,19],[30,19],[30,15],[43,15],
  [43,18],[49,18],[49,20],[60,20],[60,25],[71,25],[71,28],[75,28],[75,69],[6,69]];
ruin.poly(roofline, stone[1]);

const masonry = new P.Buf(ancient.w, ancient.h);
for (let y = 15, row = 0; y < masonry.h; y += 6, row++) {
  for (let x = row % 2 === 0 ? -3 : 1, block = 0; x < masonry.w; x += 9, block++) {
    const shade = (block * 3 + row * 5) % 4;
    masonry.rect(x, y, x + 8, y + 5, stone[shade + 1]);
    masonry.rect(x + 1, y, x + 7, y + 1, stone[shade + 2]);
    masonry.rect(x + 1, y + 4, x + 8, y + 5, stone[shade]);
  }
}

const archStone = new Set([[57,58,62],[70,72,76],[83,84,89],[97,98,103],
  [110,111,115],[124,123,126],[142,139,139]].map(col => P.col(col)));
for (let y = 15; y < ruin.h; y++) {
  for (let x = 6; x < 75; x++) {
    if (!ruin.get(x,y)) continue;
    if (y >= 30 && x > 20 && x < 60 && !ancient.get(x,y)) {
      ruin.pset(x,y,0);
    } else if (y >= 24 && x >= 18 && x <= 62 && archStone.has(ancient.get(x,y))) {
      const original = P.unpack(ancient.get(x,y));
      ruin.pset(x,y,stone[P.nearest(stone, original)]);
    } else if (masonry.get(x,y)) {
      ruin.pset(x,y,masonry.get(x,y));
    }
  }
}
for (const [x,y,w] of [[10,30,7],[14,43,10],[60,54,6],[11,62,8],[67,62,5]]) {
  ruin.rect(x,y,x+w,y+2,[104,107,94]);
}

const rail = new P.Buf(66,13);
const railTone = [[55,66,71],[78,90,92],[102,114,115]];
rail.rect(1,3,65,5,railTone[1]);
rail.rect(2,3,64,4,railTone[2]);
rail.rect(2,10,64,11,railTone[0]);
for (let x = 3; x < 64; x += 5) rail.rect(x,4,x+1,11,railTone[1]);
for (const x of [1,31,62]) {
  rail.rect(x,2,x+2,13,railTone[0]);
  rail.rect(x,2,x+1,11,railTone[2]);
}

const plaque = new P.Buf(17,16);
plaque.rect(6,8,10,15,[77,88,89]);
plaque.rect(4,14,12,16,[91,93,92]);
plaque.rect(1,2,16,10,[58,63,65]);
plaque.rect(2,3,15,9,[96,103,101]);
plaque.rect(3,4,13,5,[160,155,139]);
plaque.rect(3,6,11,7,[135,138,126]);

const fresh = new P.Buf(18,8);
const eroded = new P.Buf(18,8);
fresh.rect(1,2,16,3,[79,82,83]);
fresh.rect(1,3,16,4,[158,156,144]);
fresh.rect(7,1,8,6,[83,87,88]);
fresh.rect(7,6,8,7,[147,147,136]);
eroded.poly([[0,3],[3,2],[9,2],[9,1],[11,1],[12,2],[17,2],[17,4],[12,4],
  [12,6],[9,7],[7,5],[5,5],[5,4],[0,4]],[103,105,103]);
eroded.rect(2,3,9,4,[121,122,116]);
eroded.rect(10,2,11,5,[93,97,96]);
eroded.rect(12,3,16,4,[122,121,114]);

fs.mkdirSync(ruinDirectory, { recursive: true });
fs.mkdirSync(markDirectory, { recursive: true });
for (const [name, image] of Object.entries({ruin, safety_rail: rail, heritage_plaque: plaque})) {
  P.save(image, path.join(ruinDirectory, name + '_native.png'));
}
for (const [name, image] of Object.entries({fresh, eroded})) {
  P.save(image, path.join(markDirectory, name + '_native.png'));
}
