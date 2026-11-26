const fs = require('node:fs');
const path = require('node:path');

const [core, root] = process.argv.slice(2);
if (!core || !root) throw new Error('Usage: node build_cosart_minigames.cjs <Codixel core> <COSArt directory>');
const P = require(path.resolve(core));
const subject = path.join(root,'小游戏与UI');
const props = path.join(root,'道具与交互');

function save(era, id, images, extra = {}) {
  const directory = path.join(subject,era,id);
  const recipePath = path.join(directory,'recipe.json');
  for (const folder of ['母版','贴图','预览']) fs.mkdirSync(path.join(directory,folder),{recursive:true});
  const recipe = fs.existsSync(recipePath) ? JSON.parse(fs.readFileSync(recipePath,'utf8')) :
    {id,components:[],placement:{},previewScale:3,previewColumns:3};
  recipe.components = recipe.components.filter(component => !Object.hasOwn(images,component.id));
  for (const [name, image] of Object.entries(images)) {
    const source = '母版/'+name+'.png';
    P.save(image,path.join(directory,source));
    P.save(image,path.join(directory,'贴图',name+'.png'));
    recipe.components.push({id:name,source,canvas:[image.w,image.h],nativePixelMaster:true});
  }
  Object.assign(recipe.placement,extra);
  fs.writeFileSync(recipePath,JSON.stringify(recipe,null,2)+'\n');
}

function rgba([r,g,b],alpha) {
  return ((P.rgb(r,g,b) & 0xffffff) | (alpha<<24))>>>0;
}

function texture(folder,id) {
  return P.load(path.join(folder,'贴图',id+'.png'));
}

function segmentedLine(image,points,color,width) {
  for (let i=1; i<points.length; i++) image.line(...points[i-1],...points[i],color,width);
}

function ellipse(image,cx,cy,rx,ry,color,outline=false) {
  const points=Array.from({length:24},(_,i) => {
    const angle=i/24*Math.PI*2;
    return [cx+rx*Math.cos(angle),cy+ry*Math.sin(angle)];
  });
  if (outline) segmentedLine(image,[...points,points[0]],color,1);
  else image.poly(points,color);
}

function grain(image,rect,palette,seed,vertical=false) {
  const [x,y,w,h] = rect;
  for (let row=y; row<y+h; row++) {
    for (let col=x; col<x+w; col++) {
      const influence = vertical ? P.noise(col/1.6,row/19,seed) : P.noise(col/19,row/1.6,seed);
      image.pset(col,row,palette[Math.min(palette.length-1,Math.floor(influence*palette.length))]);
    }
  }
}

const steam = {};
for (let i=0; i<6; i++) {
  const id='steam_0'+i;
  steam[id]=texture(path.join(props,'古代','prop_01_pancake_stall'),id);
}
save('古代/未来','mg_01_pancake_griddle',steam,{steamOrder:Object.keys(steam),steamCenter:[55,40],steamFPS:8});

const bench = new P.Buf(133,62);
bench.rect(1,3,132,61,[52,39,32]);
bench.rect(2,3,131,59,[108,77,52]);
grain(bench,[4,5,125,52],[[97,70,49],[105,77,54],[118,85,58],[127,91,60]],29);
for (const y of [18,34,49]) {
  bench.line(4,y,127,y,[78,57,42]);
  bench.line(4,y+1,127,y+1,[139,104,71]);
}

const strips = {};
for (const [suffix,tone,coords] of [
  ['left',[[64,76,47],[93,111,59],[139,151,79]],[[5,31],[12,24],[25,16],[43,13],[64,15],[82,21]]],
  ['right',[[61,74,47],[99,116,64],[159,164,89]],[[7,15],[24,18],[42,26],[61,30],[80,30]]],
]) {
  const strip = new P.Buf(89,39);
  segmentedLine(strip,coords,tone[0],6);
  segmentedLine(strip,coords.map(([x,y])=>[x,y-1]),tone[1],4);
  segmentedLine(strip,coords.map(([x,y])=>[x,y-2]),tone[2],1);
  for (const [x,y] of coords.slice(1,-1)) strip.line(x,y-3,x+1,y+2,tone[0]);
  strips['bamboo_strip_'+suffix]=strip;
}
const windings = {};
for (let turns=1; turns<=3; turns++) {
  const cord = new P.Buf(42,24);
  for (let i=0; i<turns; i++) {
    const x=17+i*4;
    segmentedLine(cord,[[x+4,6],[x-1,8],[x-2,15],[x+3,18],[x+6,15],[x+7,8]],[77,54,36],3);
    segmentedLine(cord,[[x+5,6],[x,8],[x-1,15],[x+4,17],[x+6,13],[x+7,8]],[183,146,92],1);
  }
  segmentedLine(cord,[[7,20],[13,18],[17,13],[21,5]],[157,120,76],2);
  windings['cord_turn_'+turns]=cord;
}
save('古代','mg_02_bamboo_joint',{workbench:bench,...strips,...windings},
  {leftPin:[6,31],rightPin:[82,31],jointAnchor:[22,12],windings:Object.keys(windings),wrapCount:3});

const stake = new P.Buf(31,58);
stake.poly([[4,6],[10,2],[23,3],[27,7],[27,56],[4,56]],[83,62,50]);
ellipse(stake,15,7,11,5,[125,93,66]);
grain(stake,[6,10,18,43],[[65,54,44],[83,65,49],[101,78,55],[116,91,62]],73,true);
for (const x of [8,15,24]) stake.line(x,12,x-2,54,[72,56,46]);
ellipse(stake,15,6,8,2,[148,112,78]);
const ropes={};
for (const [state,points] of [
  ['slack',[[5,14],[18,13],[39,25],[61,31],[83,26],[103,14],[122,10]]],
  ['tight',[[5,14],[24,13],[48,13],[76,12],[103,10],[122,9]]],
]) {
  const rope=new P.Buf(128,37);
  segmentedLine(rope,points,[58,49,44],6);
  segmentedLine(rope,points.map(([x,y])=>[x,y-1]),[127,107,78],4);
  for (let segment=1;segment<points.length;segment++) {
    const [x0,y0]=points[segment-1], [x1,y1]=points[segment];
    for (let x=x0;x<x1;x+=4) {
      const y=y0+(y1-y0)*(x-x0)/(x1-x0);
      rope.line(x,y+1,x+2,y-2,[170,144,105]);
    }
  }
  ellipse(rope,8,13,6,4,[142,119,91],true);
  ropes['rope_'+state]=rope;
}
const tension = new P.Buf(106,11);
tension.rect(0,2,106,9,[46,56,54]);
tension.rect(2,3,104,8,[81,92,80]);
tension.rect(3,4,103,7,[48,59,56]);
const safe = new P.Buf(25,5);
safe.rect(0,0,25,5,[111,144,116]);
safe.line(0,0,24,0,[161,182,128]);
const needle = new P.Buf(9,8);
needle.poly([[0,0],[8,0],[4,5]],[225,199,143]);
save('古代','mg_03_mooring_rope',{mooring_stake:stake,...ropes,tension_track:tension,tension_gentle_zone:safe,tension_marker:needle},
  {ropeLeftPin:[5,14],gentleZone:{x:40,width:25},tensionTrackWidth:106});

const flames={};
for (let i=0;i<6;i++) {
  const fire=new P.Buf(37,41);
  const hot=i>=3;
  const reach=(hot?7:23)+i%3*2;
  const sway=[-2,2,0][i%3];
  fire.poly([[4,35],[6,30],[11,29],[9,21],[15,25],[20+sway,reach],[25,22],[26,26],[32,20+i%3],[33,34],[29,39],[8,39]],
    hot?[173,75,44]:[93,43,36]);
  fire.poly([[8,37],[9,31],[16,32],[19+sway,reach+6],[23,26],[26,31],[31,26],[30,36],[26,39],[9,39]],
    hot?[231,139,64]:[151,65,46]);
  fire.poly([[13,37],[16,33],[19+sway,reach+12],[22,31],[25,34],[23,38]],
    hot?[255,213,119]:[201,103,65]);
  if (hot) fire.pset(26+sway,reach-2,[226,171,84]);
  flames['stove_flame_0'+i]=fire;
}
save('古代','mg_04_brick_stove',flames,
  {flameAnchor:[18,40],fireOrder:Object.keys(flames),dampFrames:[0,1,2],warmFrames:[3,4,5],fps:9});

const rack = path.join(props,'现代','prop_02_bamboo_rack');
const rackOld = texture(rack,'rack_wide');
const rackTrim = texture(rack,'rack_short');
const cutFocus = new P.Buf(52,30);
cutFocus.sprite(P.crop(rackOld,25,4,52,30),0,0);
for (let y=5;y<18;y++) {
  if(cutFocus.get(30,y)) cutFocus.pset(30,y,[68,48,35]);
  if(cutFocus.get(31,y)) cutFocus.pset(31,y,[185,143,95]);
}
const chips={};
for(let frame=0;frame<5;frame++) {
  const tile=new P.Buf(42,34);
  for (let chip=0;chip<6;chip++) {
    const x=20+(chip-3)*(2+frame*0.8);
    const y=24-(chip%3+1)*(frame+2)+frame*frame*0.37;
    tile.line(x,y,x+1+(chip%2),y-1,[194-chip*7,149-chip*6,90-chip*4]);
  }
  chips['sawdust_0'+frame]=tile;
}
save('现代','mg_05_saw_rack',{rack_uncut:rackOld,rack_cut:rackTrim,cut_face:cutFocus,...chips},
  {cutFocusX:30,sawdustOrder:Object.keys(chips),sawdustFPS:11});

const meter = new P.Buf(112,18);
meter.rect(2,1,110,17,rgba([37,51,50],222));
meter.rect(3,4,109,14,rgba([20,27,30],234));
for (let x=5;x<107;x+=4) meter.line(x,13,x,15,[72,86,79]);
const live = new P.Buf(3,10);
live.rect(0,0,3,10,[111,165,131]);
live.line(0,0,2,0,[166,192,142]);
const clipped = new P.Buf(3,10);
clipped.rect(0,0,3,10,[191,84,65]);
clipped.line(0,0,2,0,[229,127,95]);
const mic = new P.Buf(35,35);
mic.poly([[10,4],[17,2],[26,4],[29,9],[28,15],[23,18],[13,18],[8,14],[7,9]],[69,75,74]);
mic.poly([[11,5],[18,4],[25,5],[27,9],[25,14],[21,16],[12,15],[9,11]],[137,147,137]);
mic.poly([[14,16],[23,17],[21,22],[22,32],[15,33],[13,22]],[65,74,73]);
mic.line(16,21,16,29,[155,164,147]);
for(const [x,y] of [[11,7],[14,6],[19,6],[24,8],[12,10],[16,11],[22,12],[11,13]]) mic.pset(x,y,[190,198,173]);
save('现代','mg_06_sound_wave',{wave_track:meter,meter_green:live,meter_clipping:clipped,windguard_microphone:mic},
  {sampleCount:26,cellStride:4,origin:[4,4],layout:'bottom',liveInputs:['amplitude','clipping']});

const paperTone=[[159,147,118],[209,193,154],[233,222,188],[242,232,201]];
const folded={
  base:[[15,7],[78,9],[77,69],[16,68]],
  up:[[15,9],[78,9],[77,61],[16,61]],
  right:[[23,15],[78,10],[77,60],[20,64]],
  down:[[18,24],[49,9],[76,25],[78,60],[16,62]],
  left:[[14,38],[32,36],[48,21],[63,33],[80,35],[71,61],[29,62]],
  crooked:[[13,38],[29,39],[48,21],[63,32],[81,30],[72,61],[29,64]],
};
const drawings={
  base:[[18,47],[77,47]],
  up:[[18,54],[77,54],[19,59]],
  right:[[25,18],[43,35],[27,62]],
  down:[[48,11],[48,38],[17,53],[75,54]],
  left:[[15,39],[80,35],[69,59],[30,60]],
  crooked:[[15,42],[81,31],[69,59],[30,62]],
};
const papers={};
const arrows=['up','right','down','left'];
for(const [id,silhouette] of Object.entries(folded)) {
  const page=new P.Buf(94,78);
  page.poly(silhouette,paperTone[1]);
  const center=[47,42];
  page.poly(silhouette.map(([x,y])=>[P.lerp(x,center[0],0.05),P.lerp(y,center[1],0.05)]),paperTone[2]);
  for(let y=24;y<65;y+=7) {
    for(let x=17;x<77;x++) if(page.get(x,y)) page.pset(x,y,[205,196,169]);
  }
  if(id==='down') page.poly([[18,25],[49,10],[77,25],[49,36]],paperTone[3]);
  segmentedLine(page,drawings[id],paperTone[0],1);
  for(const [a,b] of [[0,1],[1,2]]) {
    const start=drawings[id][a],end=drawings[id][b];
    if(!end) continue;
    const length=Math.hypot(end[0]-start[0],end[1]-start[1]);
    for(let i=0;i<=length;i+=5) {
      const t=i/length;
      const x=P.lerp(start[0],end[0],t),y=P.lerp(start[1],end[1],t);
      if(page.get(x,y)) page.line(x,y,x+1,y,[121,113,93]);
    }
  }
  const ink=[109,80,83];
  const glyphX=id==='right'?50:42,y=43;
  page.line(glyphX,y+2,glyphX+8,y+2,ink);
  page.line(glyphX-1,y+6,glyphX+9,y+6,ink);
  page.line(glyphX+4,y,glyphX+4,y+11,ink);
  page.line(glyphX+1,y+4,glyphX+2,y+5,ink);
  page.line(glyphX+7,y+4,glyphX+6,y+5,ink);
  page.line(glyphX+4,y+6,glyphX,y+10,ink);
  page.line(glyphX+4,y+6,glyphX+9,y+10,ink);
  papers['fold_'+id]=page;
}
save('现代','mg_07_paper_boat_folds',papers,{steps:arrows.map(a=>'fold_'+a),inputOrder:arrows,initial:'fold_base',
  crooked:'fold_crooked',persistentFlag:'crooked_corner',keepsakeAsset:'prop_02_paper_boat_prop'});

const ticketRoom=path.join(subject,'现代','mg_08_ticket_punch');
const punched={};
for(const [id,hole] of [['ticket_ferry',[67,34]],['ticket_monthly',[44,65]]]) {
  const cut=texture(ticketRoom,id);
  ellipse(cut,hole[0],hole[1],4,3,[122,107,82]);
  ellipse(cut,hole[0],hole[1],3,2,0);
  punched[id+'_punched']=cut;
}
save('现代','mg_08_ticket_punch',punched,{punchedState:Object.keys(punched)});

const modelBoat = new P.Buf(111,62);
const outside=[[8,16],[16,10],[66,9],[90,14],[104,30],[92,47],[67,53],[16,52],[8,45]];
modelBoat.poly(outside,[48,68,68]);
modelBoat.poly([[10,19],[18,13],[68,12],[89,17],[100,30],[88,43],[66,50],[17,49],[10,42]],[88,111,107]);
modelBoat.poly([[18,20],[67,19],[85,22],[94,30],[84,40],[67,44],[18,43]],[62,67,61]);
modelBoat.poly([[21,23],[68,22],[84,24],[90,30],[83,37],[67,41],[21,39]],[125,108,79]);
for(const x of [30,49,68]) {
  modelBoat.rect(x-8,23,x+8,40,[75,96,90]);
  modelBoat.rect(x-7,24,x+7,39,[96,119,107]);
}
ellipse(modelBoat,87,28,3,2,[221,190,111]);
const batteries={};
for(const [i,tones] of [[[95,115,97],[180,168,120]],[[110,91,76],[188,153,111]]].entries()) {
  const pack=new P.Buf(18,19);
  pack.rect(3,5,14,17,[53,61,55]);
  pack.rect(4,5,13,16,tones[0]);
  pack.rect(5,3,8,5,[181,163,117]);
  pack.rect(10,3,12,5,[182,163,117]);
  pack.rect(5,6,12,9,tones[1]);
  pack.line(6,11,11,11,[49,57,52]);
  batteries['battery_0'+(i+1)]=pack;
}
const tape=new P.Buf(21,15);
tape.poly([[2,8],[5,2],[19,5],[18,12],[4,13]],[98,103,94]);
tape.poly([[5,3],[18,5],[17,10],[5,11]],[159,165,145]);
tape.line(5,9,16,8,[184,188,167]);
save('未来','mg_09_toy_boat_balance',{small_lamp_boat_top:modelBoat,...batteries,waterproof_tape:tape},
  {slotCenters:[[30,31],[49,31],[68,31]],portableParts:['battery_01','battery_02','waterproof_tape']});

const rod=new P.Buf(108,60);
const rodSpine=[[7,54],[19,46],[33,35],[51,22],[70,15],[88,11],[103,10]];
segmentedLine(rod,rodSpine.slice(0,4),[108,91,53],4);
segmentedLine(rod,rodSpine.slice(3),[128,112,66],2);
segmentedLine(rod,rodSpine.map(([x,y])=>[x,y-1]),[178,156,88],1);
rod.line(7,55,22,46,[79,67,45],4);
for(const [x,y] of rodSpine.slice(1,-1)) rod.line(x,y-2,x+1,y+1,[92,83,53]);
const bobber=new P.Buf(12,23);
bobber.line(6,2,6,21,[141,110,79]);
ellipse(bobber,6,12,4,7,[105,92,74]);
ellipse(bobber,6,12,3,6,[221,207,164]);
bobber.rect(3,6,9,12,[174,66,52]);
bobber.line(4,8,4,11,[205,101,67]);
bobber.line(4,14,4,17,[242,223,182]);
const oldBamboo=new P.Buf(36,19);
oldBamboo.poly([[3,6],[6,6],[5,4],[17,7],[22,8],[33,11],[31,13],[33,15],[21,14],[12,12],[4,10]],
  [97,97,66]);
oldBamboo.poly([[5,6],[15,7],[22,9],[30,12],[23,12],[15,10],[6,9]],[133,135,85]);
oldBamboo.line(7,7,31,12,[170,159,103]);
oldBamboo.line(17,8,16,12,[100,100,70]);
save('古代','mg_11_fishing_kit',{bamboo_fishing_rod:rod,red_white_bobber:bobber,catch_bamboo_strip:oldBamboo},
  {rodHandle:[8,54],lineSocket:[103,10],floatWaterline:[6,13],lineColor:[181,177,153]});

const shuttle = new P.Buf(28,36);
for (const [tips,colors] of [
  [[[6,5],[5,12],[10,22],[14,27],[17,25],[13,13],[12,7]],[[85,115,117],[136,160,150]]],
  [[[15,1],[11,10],[13,21],[16,28],[19,25],[20,13],[20,5]],[[167,91,65],[220,140,82]]],
  [[[23,8],[19,8],[16,18],[15,28],[20,25],[25,15],[26,10]],[[149,128,72],[205,180,105]]],
]) {
  shuttle.poly(tips,colors[0]);
  shuttle.line(...tips[0],...tips[3],colors[1]);
}
ellipse(shuttle,15,28,8,3,[177,134,63]);
ellipse(shuttle,15,31,8,3,[100,71,42]);
shuttle.line(10,29,19,29,[215,169,88]);
shuttle.rect(12,26,18,29,[203,170,107]);
const combo = new P.Buf(72,17);
combo.rect(1,4,71,16,rgba([40,48,43],211));
combo.line(2,4,69,4,rgba([132,129,92],230));
save('古代','mg_12_shuttlecock',{shuttlecock:shuttle,combo_line:combo},
  {contactPoint:[15,33],comboText:'连击 ×{count}',comboColor:[227,208,155]});

const grid=new P.Buf(122,130);
const cells=[
  [[47,99],[75,99],[78,121],[44,121]],
  [[48,81],[74,81],[75,99],[47,99]],
  [[38,64],[61,64],[61,81],[35,81]],
  [[61,64],[84,64],[87,81],[61,81]],
  [[49,48],[73,48],[74,64],[48,64]],
  [[41,33],[61,33],[61,48],[39,48]],
  [[61,33],[81,33],[83,48],[61,48]],
  [[51,17],[71,17],[73,33],[49,33]],
];
for(const corners of cells) {
  for(let side=0;side<4;side++) {
    const [x0,y0]=corners[side], [x1,y1]=corners[(side+1)%4];
    const length=Math.ceil(Math.hypot(x1-x0,y1-y0));
    for(let step=0;step<=length;step++) {
      const t=step/length;
      const r=P.hash(step+side*7, x0+y0, 17);
      if(r>0.07) grid.pset(P.lerp(x0,x1,t),P.lerp(y0,y1,t),rgba([212,211,186],101+Math.round(r*129)));
    }
  }
}
const tile=new P.Buf(23,17);
tile.poly([[2,9],[7,3],[16,2],[21,7],[17,12],[6,14]],[94,72,60]);
tile.poly([[3,8],[9,3],[16,3],[20,7],[16,10],[7,11]],[154,114,82]);
tile.line(6,8,15,5,[183,138,96]);
save('现代','mg_13_hopscotch',{hopscotch_chalk:grid,throw_tile:tile},
  {tileOrigin:[12,10],cells:cells.map((corners,i)=>({index:i+1,corners,textCenter:corners[0].map((v,k)=>Math.round((v+corners[2][k])/2))})),
    chalkText:[217,215,193]});

const chess=new P.Buf(158,178);
chess.rect(1,1,157,177,[71,53,38]);
grain(chess,[3,3,152,172],[[136,98,65],[151,109,73],[161,120,83],[175,132,88]],37);
const gridInk=[72,51,39];
for(let row=0;row<10;row++) chess.line(15,17+row*16,143,17+row*16,gridInk);
for(let col=0;col<9;col++) {
  const x=15+col*16;
  if (col===0||col===8) chess.line(x,17,x,161,gridInk);
  else {
    chess.line(x,17,x,81,gridInk);
    chess.line(x,97,x,161,gridInk);
  }
}
for(const y of [17,129]) {
  chess.line(63,y,95,y+32,gridInk);
  chess.line(95,y,63,y+32,gridInk);
}
const counters={};
for(const [id,base,ring] of [
  ['red',[191,153,103],[134,66,53]],['black',[169,139,103],[64,56,53]],
]) {
  const piece=new P.Buf(17,17);
  ellipse(piece,8,8,7,7,[83,59,44]);
  ellipse(piece,8,7,6.5,6.5,base);
  ellipse(piece,8,7,5.6,5.6,ring,true);
  counters['piece_'+id+'_blank']=piece;
}
save('现代','mg_14_chess_puzzles',{board_grain:chess,...counters},
  {columns:9,rows:10,gridOrigin:[15,17],gridSpacing:16,pieceOrigin:[8,8],pieceScale:1,
    riverLabels:[{label:'楚河',position:[48,89]},{label:'漢界',position:[111,89]}],
    glyphs:{red:{king:'帥',guard:'仕',elephant:'相',horse:'馬',chariot:'車',cannon:'炮',pawn:'兵'},
      black:{king:'將',guard:'士',elephant:'象',horse:'馬',chariot:'車',cannon:'砲',pawn:'卒'}},
    pieceColors:{red:[125,49,38],black:[48,39,37]}});

const stone=new P.Buf(25,14);
stone.poly([[2,7],[8,4],[20,4],[23,8],[19,11],[6,11]],[75,84,86]);
stone.poly([[4,6],[10,3],[19,4],[21,6],[17,8],[7,8]],[125,136,132]);
stone.line(8,5,17,5,[168,170,152]);
const arc=new P.Buf(81,40);
for(let i=0;i<12;i++) {
  const t=i/11,x=7+t*65,y=30-19*Math.sin(t*Math.PI*0.69);
  arc.line(x,y,x+2,y,rgba([222,194,130],93+Math.round(t*138)));
}
arc.poly([[69,8],[78,14],[71,18]],[221,195,130]);
const rings={};
for(let i=0;i<5;i++) {
  const ring=new P.Buf(94,31);
  ellipse(ring,46,15,10+i*8,3+i*2,rgba([248,205,130],230-i*36),true);
  if(i>1) ellipse(ring,46,15,5+i*7,1+i*2,rgba([205,173,119],96-i*10),true);
  rings['ripple_0'+i]=ring;
}
save('尾声','mg_15_stone_skipping',{flat_skipping_stone:stone,charge_angle_arc:arc,...rings},
  {arcOrigin:[7,30],rippleOrigin:[46,15],rippleOrder:Object.keys(rings),fps:12});

const rc = new P.Buf(101,43);
rc.poly([[6,26],[20,24],[91,23],[95,25],[87,33],[76,36],[25,37],[13,34]],[46,62,63]);
rc.poly([[9,26],[30,25],[92,24],[87,29],[75,33],[26,34],[14,31]],[103,113,91]);
rc.line(13,28,89,26,[151,141,91]);
rc.rect(40,11,68,26,[85,73,58]);
rc.poly([[38,11],[43,5],[65,6],[70,11],[61,13],[44,13]],[54,74,76]);
rc.rect(43,14,65,24,[146,113,67]);
rc.rect(46,15,54,22,[210,159,84]);
rc.rect(56,15,63,22,[224,178,104]);
rc.line(55,14,55,23,[115,86,60]);
rc.line(22,23,22,13,[110,121,110]);
rc.pset(22,12,[186,175,124]);
const windows=new P.Buf(rc.w,rc.h);
windows.rect(46,15,54,22,rgba([255,197,116],230));
windows.rect(56,15,63,22,rgba([253,196,119],228));
const gate=new P.Buf(95,38);
ellipse(gate,47,19,40,13,rgba([150,187,180],180),true);
ellipse(gate,47,19,37,11,rgba([156,204,195],88),true);
const wake={};
for(let i=0;i<5;i++) {
  const trail=new P.Buf(68,37);
  segmentedLine(trail,[[65,18],[55,16+i%2],[36,10-i],[14,6-i/2]],rgba([229,187,113],166-i*23),1);
  segmentedLine(trail,[[64,18],[54,21],[34,26+i],[9,30+i]],rgba([235,188,112],192-i*26),1);
  for(let j=0;j<4;j++) trail.pset(7+j*13,12+(j*3+i*2)%15,rgba([239,194,117],171-i*15));
  wake['gold_wake_0'+i]=trail;
}
save('未来','mg_16_rc_light_boat',{rc_lamp_boat:rc,boat_window_emission:windows,water_light_gate:gate,...wake},
  {boatOrigin:[50,34],wakeMount:[11,32],gateOrigin:[47,19],wakeOrder:Object.keys(wake),wakeFPS:14});
