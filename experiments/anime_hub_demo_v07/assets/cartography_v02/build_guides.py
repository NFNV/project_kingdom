"""Create new layout-reference drawings from exported live game geometry."""
import json, math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
BASE=Path(__file__).parent
DATA=json.loads((BASE/'geometry.json').read_text())
GROUPS=[['town','district','mill_garden','palestone_coast'],['trail','river','wilds','moonlight_forest'],['moonlight_passage','moonlight_cistern','moonlight_chapel','forge'],['bakery','mill_room','mill_loft','lighthouse_keeper','lighthouse_lantern','lighthouse_keeper']]
INK='#6c654c'; PAPER='#eee0b8'; ROAD='#dbbc85'; GREEN='#9aaa7c'; WATER='#7fa9aa'
font=ImageFont.truetype('/System/Library/Fonts/Helvetica.ttc',14)
metadata={}
for index,zones in enumerate(GROUPS):
 rows=len(zones)//2
 im=Image.new('RGB',(1536,512*rows),PAPER);d=ImageDraw.Draw(im)
 for cell,zone in enumerate(zones):
  item=DATA[zone];x,y=(cell%2)*768,(cell//2)*512
  bx,by,bw,bh=item['bounds']
  def project(p):return (x+(p[0]-bx)*768/bw,y+(p[1]-by)*512/bh)
  outdoor=zone in ['town','district','mill_garden','palestone_coast','trail','river','wilds','moonlight_forest']
  d.rectangle((x,y,x+767,y+511),fill=GREEN if outdoor else '#968a73')
  d.polygon([project(p) for p in item['floor']],fill='#e0cf9f',outline=INK,width=2)
  for poly in item['blockers']:
   d.polygon([project(p) for p in poly],fill=WATER if zone=='moonlight_cistern' else ('#627c5c' if outdoor else '#77766a'),outline=INK)
  if 'route' in item:d.line([project(p) for p in item['route']],fill='#b18c55',width=9)
  if 'fountain' in item:
   px,py=project(item['fountain']);d.ellipse((px-19,py-12,px+19,py+12),fill=WATER,outline=INK,width=2)
  for landmark in item['landmarks']:
   px,py=project(landmark['at']);d.ellipse((px-3,py-3,px+3,py+3),fill=INK)
   d.text((px+6,py-5),landmark['name'].split(' · ')[0][:25],font=font,fill='#393a32')
  for exit in item['exits']:
   px,py=project(exit['at']);d.rectangle((px-6,py-6,px+6,py+6),fill='#bd6951',outline=INK)
  d.text((x+12,y+10),zone,font=font,fill='#30392d')
  if zone not in metadata:metadata[zone]={'sheet':f'areas_{index+1}.png','cell':[cell%2,cell//2,2,rows],'bounds':item['bounds']}
 im.save(BASE/'guides'/f'areas_{index+1}.png')
reg=DATA['region'];im=Image.new('RGB',(1024,1024),'#c7c59b');d=ImageDraw.Draw(im)
def p(v):return ((v[0]+240)/480*1024,(480-v[1])/560*1024)
sea=[p([240,110]),p([240,480])]+[p([198+math.sin(z*.02)*7,z]) for z in range(480,109,-3)]
d.polygon(sea,fill=WATER,outline=INK)
d.line([p([x,85+math.sin(x*.03)*8]) for x in range(-240,241,2)],fill=INK,width=22)
d.line([p([x,85+math.sin(x*.03)*8]) for x in range(-240,241,2)],fill=WATER,width=18)
for poly in reg['ponds']:d.polygon([p(v) for v in poly],fill=WATER,outline=INK)
for stream in reg['streams']:d.line([p(v) for v in stream],fill=WATER,width=5)
a=p([115,243]);b=p([175,167]);d.ellipse((*a,*b),fill=WATER,outline=INK,width=2)
for tree in reg['trees']:
 x,y=p(tree);d.polygon([(x,y-6),(x+4,y+3),(x-4,y+3)],fill='#7c9064')
for route in reg['routes']:
 d.line([p(v) for v in route['points']],fill='#a58d60',width=max(3,round(route['width']*1.6)))
 d.line([p(v) for v in route['points']],fill='#e6cea0',width=max(2,round(route['width'])))
for marker in reg['markers']+[{'at':[-88,70],'name':'Watermill'},{'at':[174,369],'name':'Lighthouse'}]:
 x,y=p(marker['at']);d.rectangle((x-7,y-5,x+7,y+7),fill='#ae8560',outline=INK,width=2)
 d.text((x+10,y-5),marker['name'],font=font,fill='#31392c')
im.save(BASE/'guides'/'region.png')
(BASE/'pages.json').write_text(json.dumps(metadata,indent=2)+'\n')
