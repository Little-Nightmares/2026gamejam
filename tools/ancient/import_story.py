"""Extract ancient chapter paragraphs without writing new dialogue. Keep source lines."""
from pathlib import Path
import json,re
root=Path(__file__).resolve().parents[2]
source=root/'docs/永昌刻痕_游戏剧情剧本_V3.3_定稿版.md'
text=source.read_text(encoding='utf-8')
def section(a,b):
 start=text.index(a);end=text.index(b,start)
 return text[start:end],start
spec={
 'road.neighbours':('**乡邻甲：**','3. **城外小渡口'),
 'arrival':('**陈顺：** （抹了把汗）','【玩家行动】'),
 'market':('**阿秀：** 饼不等人','【场景 · 陈家院落'),
 'home':('**陈伯：** 再抹','【玩家行动：扶灯骨'),
 'bamboo.after':('**陈伯：** （在窗下淡淡开口）','## 场 1-2'),
 'daily.rope':('**老周头：** 别拉死','**互动二'),
 'daily.guard':('**沈安：** （往旁边退半步','【场景 · 黄昏院落'),
 'dinner':('天色比平日早黄了一截','## 场 1-3'),
 'escape.choice':('**阿秀：** （在巷口点人','【玩家分流选择'),
 'escape.alley':('阿秀把阿囡和哭鼻子','### 路线二'),
 'escape.dock':('老周头撑着小船贴近','### 汇合'),
 'gate.arrival':('无论走哪一路','【玩家行动】\n1. 旅人沿高岸'),
 'gate.closed':('河面上，陈顺抛缆','## 场 1-4'),
 'morning':('晨光斜照进塌了一角','临出发前，阿囡'),
 'promise':('临出发前，阿囡','【场景 · 水门石壁'),
 'waterline':('旅人沿水门高岸向外走','【时代过渡（声画渐融）】'),
}
out={}
for key,(a,b) in spec.items():
 body,offset=section(a,b);pages=[]
 for match in re.finditer(r'[^\n]+(?:\n(?!\s*\n)[^\n]+)*',body):
  raw=match.group().strip()
  if raw.startswith(('---','#','【')):continue
  raw=re.sub(r'\*|`','',raw)
  if raw.startswith('旅人可选「借道'):raw='[choice:identity]'
  elif raw.startswith('旅人可选「我会'):raw='[choice:promise]'
  line=text[:offset+match.start()].count('\n')+1
  pages.append({'text':raw,'source_line':line})
 out[key]=pages
out['road.ferry']=[{'text':'摆渡人：进堡的快上船！水门刚开，头一趟进城顺水！','source_line':text[:text.index('3. **城外小渡口')].count('\n')+1}]
stele='路旁立着一块半截浸过水汽的旧指路碑，青苔爬过半边，勉强能辨出“永昌水门”与往外乡去的里程字样。'
out['road.stele']=[{'text':stele,'source_line':text[:text.index(stele)].count('\n')+1}]
request=re.search('阿囡把旅人拽到院角，小声道：“([^”]+)”',text)
out['bamboo.before']=[{'text':'阿囡：'+request[1],'source_line':text[:request.start()].count('\n')+1}]

# Inclusive line ranges in the V3.3 final script. Keep distinct encounters
# separate so they can be played at their respective landmarks.
later = {
 'modern.watergate': (373, 373),
 'modern.pier': (375, 389),
 'modern.market': (394, 398),
 'modern.foodhall': (401, 401),
 'modern.community': (403, 419),
 'modern.fold': (430, 430),
 'modern.record': (431, 431),
 'modern.crisis': (434, 466),
 'modern.board': (469, 469),
 'ferry.helm': (489, 491),
 'ferry.bench': (494, 500),
 'ferry.stern': (503, 503),
 'modern.shore_lamps': (513, 515),
 'modern.shore_kitchen': (518, 518),
 'modern.dinner': (524, 534),
 'modern.dawn': (537, 547),
 'future.restaurant': (564, 574),
 'future.street': (576, 580),
 'future.console': (593, 606),
 'future.cabinet': (608, 620),
 'future.alarm': (638, 640),
 'future.safety': (642, 650),
 'future.lights': (652, 660),
 'future.late_table': (663, 663),
 'future.late_pool': (664, 664),
 'future.late_walk': (665, 665),
 'future.farewell': (670, 696),
 'ending.gaze': (721, 729),
}
lines = text.splitlines()
for key, (first, last) in later.items():
 pages = []
 for number in range(first, last + 1):
  raw = lines[number - 1].strip()
  if not raw or raw == '>' or raw.startswith('**【'):
   continue
  if number == 543:
   page = '[choice:return]'
  else:
   page = re.sub(r'\*|`', '', raw.lstrip('> ').strip())
   page = re.sub(r'^(\d+\. |[-] )', '', page)
  pages.append({'text':page, 'source_line':number})
 out[key] = pages

dest=root/'data/ancient/story.json';dest.write_text(json.dumps(out,ensure_ascii=False,indent=2),encoding='utf-8')
print('ANCIENT_STORY',len(out),'segments',sum(map(len,out.values())),'paragraphs')
