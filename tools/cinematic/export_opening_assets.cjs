const fs = require('node:fs');
const path = require('node:path');
const core = process.argv[2];
if (!core) throw new Error('Usage: node export_opening_assets.cjs <path/to/codixel/core/pixel.js>');
const P = require(path.resolve(core));
const root = 'art/environment/riverbank_rebuild/';
const output = root + 'opening/';
fs.mkdirSync(output,{recursive:true});
const assets = [
 ['willow',root+'willow_ground_view.png',51],
 ['reeds',root+'near_reeds.png',42],
 ['jars',root+'street/jars.png',14],
 ['crates',root+'street/crates.png',16],
 ['bench',root+'street/bench.png',21],
 ['rope',root+'street/rope.png',12],
 ['sacks',root+'street/sacks.png',14],
 ['crocks',root+'street/crocks.png',14],
 ['wall',root+'courtyard_wall.png',96],
 ['boat',root+'moored_boat.png',42],
 ['ridge','art/environment/ancient_riverbank/ridge_v01.png',680],
 ['forest','art/environment/ancient_riverbank/woodland_v01.png',540],
 ['shore','art/environment/ancient_riverbank/distant_shore_v01.png',470],
 ['workshop',root+'workshop_elevation.png',90],
 ['watergate',root+'watergate_route_proxy.png',80],
 ['passage','art/environment/ancient_riverbank/carpenter_house_v01.png',96],
 ['family','art/environment/ancient_riverbank/carpenter_relative_v01.png',24],
];
for(const [name,file,width] of assets){
 const source = P.load(file);
 const quant = P.quantize(P.resize(source,Math.min(source.w,930)),24,{dither:true});
 const pixels = P.smoothEdge(P.cleanup(P.resize(quant.buf,width,{mode:true}),{tol:20}));
 P.save(pixels,output+name+'.png');
 console.log(name,pixels.w,pixels.h);
}
const lantern=P.crop(P.load('art/environment/ancient_riverbank/lantern_post_v01.png'),0,0,42,61);
P.save(P.smoothEdge(P.cleanup(P.resize(P.quantize(lantern,16,{dither:true}).buf,7,{mode:true}),{tol:20})),output+'lantern.png');
