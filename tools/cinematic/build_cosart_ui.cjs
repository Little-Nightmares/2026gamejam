const fs = require('node:fs');
const path = require('node:path');

const [core, root] = process.argv.slice(2);
if (!core || !root) throw new Error('Usage: node build_cosart_ui.cjs <Codixel core> <UI asset category>');
const P = require(path.resolve(core));

function color([r, g, b, a = 255]) {
  return ((P.rgb(r, g, b) & 0xffffff) | (a << 24)) >>> 0;
}

function panel(w,h,{ridge,edge,field,lower=field}) {
  const image = new P.Buf(w,h);
  image.poly([[2,0],[w-3,0],[w-1,2],[w-1,h-3],[w-3,h-1],[2,h-1],[0,h-3],[0,2]],color(edge));
  image.rect(3,1,w-3,h-1,color(field));
  image.rect(1,3,w-1,h-3,color(field));
  image.rect(3,h-5,w-3,h-1,color(lower));
  image.rect(3,1,w-3,2,color(ridge));
  return image;
}

const river = {ridge:[100,118,117,246],edge:[75,92,95,249],field:[23,31,36,235],lower:[29,40,43,240]};
const mist = {ridge:[126,142,135,230],edge:[91,110,109,231],field:[24,33,36,224],lower:[35,47,47,227]};
const brass = {ridge:[200,165,103],edge:[115,92,61],field:[74,59,49,248],lower:[79,64,52,249]};
const glass = {ridge:[117,159,160,235],edge:[80,121,125,236],field:[18,38,46,236],lower:[24,49,54,239]};
const focus = {ridge:[175,198,168],edge:[114,151,141],field:[50,83,80,251],lower:[53,94,84,251]};

const tail = new P.Buf(13,8);
tail.poly([[1,0],[10,0],[4,7]],color(mist.edge));
tail.poly([[3,0],[8,0],[4,5]],color(mist.lower));
const more = new P.Buf(11,8);
more.poly([[0,0],[10,0],[5,6]],[221,188,128]);
more.poly([[2,1],[8,1],[5,4]],[241,213,162]);
const active = new P.Buf(9,9);
active.poly([[4,0],[8,4],[4,8],[0,4]],[113,161,152]);
active.poly([[4,2],[6,4],[4,6],[2,4]],[206,222,178]);

const kits = [
  {id:'ui_world_speech_bubble',era:'全局',
    images:{speech_panel:panel(72,30,mist),speech_tail:tail},
    placement:{ninePatch:{speech_panel:[5,5,5,5]},minSize:[64,22],maxWidth:172,textPadding:[9,6,9,6],
      chineseLines:[1,2],lineHeight:15,tailSocket:'bottom',textColor:[230,225,201],pointerPassthrough:true}},
  {id:'ui_dialogue_panel',era:'全局',
    images:{dialogue_panel:panel(216,63,river),speaker_nameplate:panel(68,21,brass),
      option_highlight:panel(138,18,focus),next_page:more},
    placement:{ninePatch:{dialogue_panel:[6,6,6,6],speaker_nameplate:[5,4,5,4],option_highlight:[5,4,5,4]},
      anchor:'bottom',textPadding:[13,10,13,12],namePadding:[9,4,9,4],marginBottom:22,
      bodyText:[233,228,207],speakerText:[246,219,165],selectedText:[238,240,218]}},
  {id:'ui_elevator_selector',era:'未来',
    images:{elevator_panel:panel(92,101,glass),floor_button:panel(70,19,glass),
      floor_button_focused:panel(70,19,focus),floor_current_marker:active},
    placement:{ninePatch:{elevator_panel:[5,5,5,5],floor_button:[4,4,4,4],floor_button_focused:[4,4,4,4]},
      floorLabels:['1F','2F','3F'],buttonRows:[[11,13],[11,41],[11,69]],textColor:[215,231,217],
      focusTextColor:[239,244,221],currentMarkerOffset:[56,5]}},
  {id:'ui_gaze_end_overlay',era:'尾声',
    images:{gaze_prompt:panel(88,24,mist),ending_button:panel(115,24,river),ending_button_focused:panel(115,24,brass)},
    placement:{ninePatch:{gaze_prompt:[5,4,5,4],ending_button:[5,4,5,4],ending_button_focused:[5,4,5,4]},
      prompt:'驻足观看',buttons:['再待一会儿','结束旅程'],anchor:'bottom_center',textColor:[235,231,211],
      focusedTextColor:[245,216,162],buttonGap:12}},
];

for (const {id,era,images,placement} of kits) {
  const directory = path.join(root,era,id);
  for (const folder of ['母版','贴图','预览']) fs.mkdirSync(path.join(directory,folder),{recursive:true});
  const components = Object.entries(images).map(([name,image]) => {
    const source = '母版/'+name+'.png';
    P.save(image,path.join(directory,source));
    P.save(image,path.join(directory,'贴图',name+'.png'));
    return {id:name,source,nativePixelMaster:true,canvas:[image.w,image.h]};
  });
  const art = {id,components,placement,previewColumns:2,previewScale:2};
  fs.writeFileSync(path.join(directory,'recipe.json'),JSON.stringify(art,null,2)+'\n');
}
