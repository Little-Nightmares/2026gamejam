"""Hand-plotted native pixel silhouettes; deterministic, offline, no external API."""
from PIL import Image,ImageDraw
from pathlib import Path
import random
OUT=Path('art/cosart/night_watch_bay');OUT.mkdir(exist_ok=True)
INK='#121a23';WOOD='#5a4230';PAPER='#e9dfc7';GOLD='#e8aa48';RED='#b94838';TEAL='#526f69';BLUE='#4c6987'
def sprite(kind):
 im=Image.new('RGBA',(96,80));d=ImageDraw.Draw(im);rng=random.Random(kind)
 def poly(p,c):d.polygon(p,fill=c)
 def box(p,c):d.rectangle(p,fill=c)
 def line(p,c,w=1):d.line(p,fill=c,width=w)
 if kind in ['powder_keg','guard_post']:
  poly([(18,62),(76,62),(70,70),(25,72)],INK)
  for x in range(22,75,5):line([(x,63),(x-2,68)],WOOD,3)
  if kind=='powder_keg':
   poly([(33,29),(58,26),(68,56),(61,66),(31,66),(26,57)],INK)
   poly([(35,32),(57,30),(63,57),(58,62),(34,62),(30,55)],'#85513a')
   for x in range(36,61,5):line([(x,34),(x+2,60)],WOOD,2)
   for y in [38,54]:box((29,y,64,y+4),TEAL);line([(31,y),(61,y)],PAPER)
   box((40,22,53,30),WOOD);line([(46,22),(50,17),(57,19),(60,13)],GOLD,2)
   poly([(59,12),(61,7),(64,13),(62,16)],RED);box((60,11,62,13),PAPER)
   poly([(42,42),(52,41),(54,51),(43,52)],PAPER);line([(45,43),(51,50)],RED,2)
  else:
   for x in [26,65]:box((x,24,x+4,63),WOOD);line([(x,25),(x,62)],GOLD)
   poly([(21,28),(45,15),(74,26),(67,31),(27,32)],INK);line([(22,28),(45,18),(72,27)],TEAL,3)
   d.ellipse((40,29,53,41),fill='#cfc09e');poly([(38,33),(40,26),(52,25),(56,34)],INK)
   poly([(39,42),(54,42),(58,57),(35,57)],BLUE);box((39,58,43,65),INK);box((50,58,54,65),INK)
   line([(59,24),(59,64)],GOLD,2);poly([(59,22),(55,29),(63,29)],PAPER)
   box((39,45,54,48),TEAL);box((43,49,49,54),GOLD)
 else:
  heavy=kind in ['turtle','warship','carrier','flagship'];left=7 if heavy else 20;right=91 if heavy else 83
  poly([(left,53),(right,49),(right-8,65),(left+14,71),(left+3,64)],INK)
  poly([(left+4,55),(right-3,52),(right-10,62),(left+15,67),(left+7,62)],WOOD)
  for y in [57,61,65]:line([(left+10,y),(right-10,y-3)],'#906749')
  line([(left+7,54),(right-4,51)],GOLD,2)
  for x in range(left+13,right-10,9):box((x,58,x+2,60),INK);box((x,58,x+1,58),GOLD)
  if kind in ['swift','ram']:
   for x in [28,40,52,64]:line([(x,59),(x-14,74)],PAPER,2);box((x-17,72,x-11,75),WOOD)
   if kind=='ram':poly([(69,48),(92,45),(82,55),(72,58)],TEAL);line([(73,49),(90,46)],PAPER,2)
   else:poly([(41,42),(39,22),(66,37)],PAPER);line([(41,20),(42,54)],WOOD,2)
  elif kind=='turtle':
   poly([(17,51),(28,31),(66,28),(82,47),(71,55),(28,58)],INK)
   poly([(22,49),(30,34),(65,31),(77,47),(68,51),(29,54)],TEAL)
   for x in range(30,70,9):line([(x,34),(x-4,52)],BLUE)
   for y in [39,46]:line([(28,y),(71,y-2)],PAPER)
   for x in [35,49,63]:poly([(x,36),(x+3,28),(x+5,35)],INK)
  elif kind in ['warship','carrier','flagship']:
   for x in [29,58]:
    line([(x,9),(x,53)],WOOD,3);poly([(x+2,12),(x+20,14),(x+17,36),(x+2,39)],RED if kind=='flagship' else BLUE)
    for y in range(17,38,6):line([(x+3,y),(x+17,y-1)],GOLD)
   if kind=='carrier':
    box((28,39,70,51),WOOD);poly([(22,40),(49,29),(77,39)],INK);line([(24,39),(49,32),(73,39)],TEAL,2)
    for x in [36,53]:box((x,42,x+10,50),INK);box((x+2,43,x+7,45),GOLD)
   elif kind=='flagship':
    poly([(43,38),(55,38),(58,53),(40,53)],GOLD);poly([(45,39),(54,41),(49,50)],RED)
    for x in [26,65]:line([(x,46),(x+17,43)],INK,5);line([(x,45),(x+16,42)],TEAL,2)
   else:
    for x in [26,42,58,74]:box((x,48,x+8,54),INK);box((x+2,48,x+7,50),TEAL)
  elif kind=='trebuchet':
   poly([(32,54),(41,27),(51,54)],WOOD);line([(37,39),(72,17)],GOLD,3)
   line([(71,17),(79,31)],INK,2);d.ellipse((74,28,86,38),fill=TEAL);line([(33,53),(61,53)],PAPER,2)
   line([(42,37),(56,57)],PAPER)
  elif kind=='horn':
   line([(35,14),(35,53)],WOOD,2);poly([(37,15),(64,18),(55,30),(37,29)],RED)
   poly([(44,41),(53,37),(61,32),(70,34),(62,43),(53,46)],GOLD);d.ellipse((60,31,71,41),fill=INK);line([(62,32),(69,31)],PAPER,2)
   box((34,42,44,53),BLUE)
  elif kind=='fire':
   for x,y in [(30,46),(46,44),(62,45)]:
    d.ellipse((x,y-9,x+13,y+9),fill=RED);line([(x+2,y-6),(x+10,y-7)],GOLD,2)
    poly([(x+3,y-10),(x+1,y-17),(x+7,y-14),(x+9,y-23),(x+12,y-10)],GOLD);box((x+7,y-14,x+9,y-10),PAPER)
  elif kind=='merchant':
   poly([(28,49),(32,32),(66,30),(75,47)],INK)
   for x in range(33,68,6):line([(x,33),(x+3,46)],GOLD,3)
   box((43,43,57,51),PAPER);line([(50,43),(50,51)],RED,2)
   line([(70,20),(70,49)],WOOD,2);d.ellipse((65,22,75,33),fill=GOLD);box((68,25,72,29),PAPER)
  elif kind=='ghost':
   im=Image.new('RGBA',(96,80));d=ImageDraw.Draw(im)
   poly([(23,59),(29,39),(37,31),(61,30),(73,46),(77,64),(61,59),(49,67),(35,60)],TEAL)
   d.ellipse((30,30,47,45),fill=INK);d.ellipse((53,28,70,43),fill=INK)
   for x in [36,59]:box((x,33,x+5,38),GOLD);box((x+2,34,x+3,37),PAPER)
   line([(39,49),(48,53),(59,47)],INK,2);line([(26,62),(13,67),(31,67)],BLUE,2)
  elif kind=='smoke':
   poly([(40,44),(32,27),(43,24),(38,15),(58,10),(71,19),(62,26),(74,32),(63,43)],'#526272')
   poly([(43,32),(43,19),(55,14),(65,20),(54,26),(62,33)],'#829091')
   box((35,45,63,54),INK);line([(36,45),(62,45)],TEAL,2)
 # Sparse pixel highlights restricted to opaque material, never antialiased.
 for _ in range(38):
  x=rng.randrange(15,84);y=rng.randrange(25,67)
  if im.getpixel((x,y))[3] and rng.random()<.45:d.point((x,y),fill=GOLD)
 return im
for key in ['powder_keg','guard_post']:
 sprite(key).save(OUT/f'deploy_{key}.png')
for key in ['swift','turtle','fire','trebuchet','horn','warship','ghost','carrier','merchant','ram','flagship','smoke']:
 sprite(key).save(OUT/f'v13_enemy_{key}.png')
print('14 native RGBA sprites rebuilt')
