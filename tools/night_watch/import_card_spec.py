"""Import user-authorized card metadata; implementations remain in GDScript."""
import json,re,pathlib,argparse
p=argparse.ArgumentParser();p.add_argument('source');args=p.parse_args()
s=pathlib.Path(args.source).read_text(encoding='utf-8')
parts=re.split(r'^#### (\d+) · (.*?) `([^`]+)`\s*$',s,flags=re.M)
rows={}
for i in range(1,len(parts),4):
 _,name,key,body=parts[i:i+4]
 head=re.search(r'\*\*(军防|烟火|鱼灯|舟楫|通用|衍生|污牌)[^\n]*',body)
 cost=re.search(r'(\d+)\s*费',head[0] if head else '')
 attrs=[line for line in body.splitlines() if line.startswith('|')]
 rows[key]={'name':name,'cost':int(cost[1]) if cost else 0,'type':head[0].strip('*') if head else '', 'description':' '.join(line[2:] for line in body.splitlines() if line.startswith('> ')), 'attributes':attrs}
assert len(rows)==199,len(rows)
pathlib.Path('scripts/ancient/night_watch/card_spec_v13.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print('Imported',len(rows),'source entries')
