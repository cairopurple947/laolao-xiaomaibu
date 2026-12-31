extends Node2D
## 1728 × 972. The source layers keep their native pixel grid.
var s
var tex={}
var wind=0.0
const CENTRE=[Vector2(1154,408),Vector2(1496,572),Vector2(928,596),Vector2(1234,758)]
func _ready():
 var keys=['front','hall','prep','broth','15','16','40','44','47','52','108']
 for item in ['ink0','ink1','ink2','ledger','stock','blank','noon','dusk']:keys.append('hud48_'+item)
 keys.append_array(['hud45_sun','M1summer','F4summer','ridge','clouds','monitor'])
 for i in 4:keys.append_array(['table'+str(i),'add'+str(i),'portion'+str(i)])
 for i in 12:keys.append('item'+str(i))
 for i in 10:keys.append('g'+str(i))
 for r in ['F4','M1']:
  for a in ['','idle','walk','back','serve','carry','wipe']:keys.append(r+a)
 for key in keys:tex[key]=load('res://游戏流程/第5天/客栈/art/'+key+'.png')

func layer(key,delta=Vector2.ZERO):
 var p=s.atlas.pos[key];draw_texture(tex[key],Vector2(p[0],p[1])+delta)

func parts(n,paint):
 for el in paint:
  if el[0]<0:
   var task=s.jobs.front();var at=Vector2(el[1],el[2])
   draw_texture(tex.broth,at)
   for item in task.t.added:draw_texture(tex['add'+str(item)],at)
   if el[0]==-2:draw_texture(tex['add'+str(task.c.item)],at)
   continue
  var r=s.atlas.rects[n][el[0]]
  draw_texture_rect_region(tex[n],Rect2(el[1],el[2],r[2],r[3]),Rect2(r[0],r[1],r[2],r[3]))

func image(key,p,scale_by=1.0):
 var sz=tex[key].get_size()*scale_by
 draw_texture_rect(tex[key],Rect2((p-sz*.5).round(),sz),false)

func tray(items,p,zoom=1.0):
 if items.is_empty():return
 image('item10',p,zoom)
 var side=[]
 for id in items:
  if id>=4 and id<=7:image('item'+str(id),p+Vector2(0,-22)*zoom,zoom)
  else:side.append(id)
 for k in side.size():
  var q=Vector2(0,-4) if side.size()==1 else Vector2(-20+k*40,1-k*3)
  image('item'+str(side[k]),p+q*zoom,zoom)

func shadow(p,w=24.0):
 draw_set_transform(p,0,Vector2(1,.35));draw_circle(Vector2.ZERO,w,Color('361a23aa'));draw_set_transform(Vector2.ZERO)

func draw_guest(t):
 var moving=t.state in ['enter','leave','flee']
 var idx=1+int(t.clock*(15 if t.state=='flee' else 10))%8 if moving else 9
 var point=t.pos
 if t.state=='eat':idx=[9,10,11,12,9,9][int(t.clock*5)%6]
 if t.state=='sit':point.y+=10*(1-minf(1,t.clock/.55))
 if t.state=='caught':idx=0
 shadow(point-Vector2(0,3),22)
 if t.state=='flee':
  for j in 3:
   var p=point+Vector2(-33 if t.flip else 33,-22-17*j)
   draw_line(p,p+Vector2((-1 if t.flip else 1)*(22+10*sin(wind*22+j)),0),Color('ffd787'),2)
 draw_set_transform(point.round(),0,Vector2(-1 if moving and t.flip else 1,1))
 draw_texture_rect_region(tex['g'+str(t.look)],Rect2(-60,-146,120,156),Rect2(idx*120,0,120,156))
 draw_set_transform(Vector2.ZERO)
 if t.state=='caught':
  for i in 3:
   var r=27.+i*2
   draw_set_transform(point-Vector2(0,43+10*i),.05,Vector2(1,.35));draw_arc(Vector2.ZERO,r,0,TAU,30,Color('ffcb57'),5)
  draw_set_transform(Vector2.ZERO)

func staged(i):return Vector2(572+29*i,610-14*i)

func draw_player(hide_tray=false):
 var p=s.runner.round();var f=1 if s.facing else -1
 shadow(p-Vector2(0,5))
 draw_set_transform(p,0,Vector2(-f,1))
 draw_texture_rect_region(tex[s.role+s.motion],Rect2(-104,-146,208,160),Rect2(s.frame*208,0,208,160))
 draw_set_transform(Vector2.ZERO)
 var items=s.plate
 var at=p+Vector2(f*45,-44+sin(s.frame*PI/2)*2)
 if s.motion=='serve' and not s.jobs.is_empty():
  var j=s.jobs[0]
  if j.c.kind=='serve':at=at.lerp(CENTRE[j.t.i],smoothstep(.1,.84,s.progress))
  if j.c.kind=='take':
   items=j.t.items;at=staged(j.t.i).lerp(at,s.progress)
  if j.c.kind=='bill':image('108',CENTRE[j.t.i].lerp(at,s.progress))
 if not hide_tray:tray(items,at,.86)

func table(i):
 layer('table'+str(i));var t=s.seats[i];var p=CENTRE[i]
 if t==null:return
 if t.state=='eat':
  tray(t.items,p,.91)
  if t.items[0]<4:steam(p-Vector2(0,19))
 elif t.state in ['bill','flee','caught','dirty'] or (t.state=='leave' and s.paid.has(t.id)):
  var v=1.0
  if not s.jobs.is_empty() and s.jobs[0].t==t and s.jobs[0].c.kind=='wipe':v=1-s.progress
  if v>.2:
   image('item10',p,.82*v);image('item11',p-Vector2(8,3),v)
   if t.state=='bill':image('108',p+Vector2(25,-3))

func steam(p):
 for i in 4:
  var z=fmod(wind*1.1+i*.27,1.0)
  draw_circle(p+Vector2(6*sin(wind*3+i*2),-32*z),2+z*3,Color(1,.96,.77,.72*(1-z)))

func weather():
 for i in 84:
  var x=fposmod(i*131.1-wind*36,520)+1208
  var y=fposmod(i*41.7+wind*(295+i%6*54),460)
  if y>933-x*.55 and y<.52*x-445:
   draw_line(Vector2(x,y),Vector2(x-1,y+13+i%6),Color('9defffa1'),1.5)
 for k in 2:
  var p=[Vector2(250,626),Vector2(349,580)][k]
  layer(['47','40'][k],Vector2(0,int(sin(22*wind+k)*2)))
  layer(['52','44'][k],Vector2(int(3*sin(wind*4+k)),int(3*cos(wind*4+k))))
  for i in 6:
   var y=fmod(wind*1.7+i*.17,1.0);draw_circle(p+Vector2(15*sin(i*21+wind*2),-24*y),1.8,Color(1,.75,.24,1-y))
 for i in 45:
  var p=Vector2(510+fmod(i*173.3+wind*13,1000.0),500+fmod(i*117.2-wind*6+5000,332.0))
  draw_circle(p,1.3,Color(1,.88,.42,.4+.36*sin(i*103+wind*2)))

func _draw():
 if s==null:return
 layer('hall');weather()
 var playing=not s.clip.is_empty()
 var food=playing and s.jobs[0].c.kind in ['dish','cut','carve']
 if not food:
  parts('16',s.atlas.station)
  if not s.sliced.is_empty():
   var after_cut=s.atlas.clips[s.role+'cut0'][30][2]
   parts('16',after_cut.slice(3,7))
 if not playing or food:layer('prep')
 if playing:parts('16' if food else '15',s.clip[2])
 var depth=[]
 var pass_in_front=not playing and s.runner.x<746 and s.runner.y<632 and s.motion!='serve'
 if pass_in_front and s.mode not in ['title','story']:
  draw_player(true);parts('16',[s.atlas.station[-1]])
  if not s.plate.is_empty():tray(s.plate,s.runner+Vector2(45 if s.facing else -45,-44),.86)
 for slot in s.shelf.size():
  var e=s.shelf[slot]
  if e!=null and e.ready:image('item'+str(e.item),Vector2(524+33*slot,624-16*slot),.73)
 var active=s.jobs.front() if not s.jobs.is_empty() else null
 for i in 4:
  var t=s.seats[i]
  depth.append([CENTRE[i].y+78,0,i])
  if t==null:continue
  if t.state!='dirty':depth.append([t.pos.y,1,t])
  if not playing and t.cooking!=0 and t.state=='order' and t.cooking>0:steam(Vector2(228+8*i,550))
  if t.state in ['order','dispatch','delivery'] and s.hold!=i:
   if active!=null and active.t==t and (active.stage=='pass' or playing or (active.c.kind=='take' and active.stage=='action')):continue
   var at=staged(i)
   if t.noodle>=0:
    image('broth',at,.8)
    for add in t.added:image('add'+str(add),at,.8)
   elif not t.done.is_empty():tray(t.done,at,.49)
 if not playing and s.mode not in ['title','story'] and not pass_in_front:depth.append([s.runner.y,2,null])
 depth.sort_custom(func(a,b):return a[0]<b[0])
 for d in depth:
  if d[1]==0:table(d[2])
  elif d[1]==1:draw_guest(d[2])
  else:draw_player()
 # The pass occludes legs on the kitchen side; it must not cover the tray in the aisle.

 layer('front')
