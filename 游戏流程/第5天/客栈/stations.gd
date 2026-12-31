extends RefCounted
# Each point is the tip of a sign, in the room's 1728 x 972 art coordinates.
# The four saucers and the four bottles are only 44–48 px apart.
const TIPS=[
 Vector2(201,627),Vector2(248,650),Vector2(296,674),Vector2(344,696),
 Vector2(830,388),Vector2(874,368),Vector2(920,346),Vector2(965,322),
 Vector2(681,542),Vector2(321,431),Vector2.ZERO,Vector2(229,513),
 Vector2(420,439),Vector2(507,401),Vector2.ZERO]
const GOLD=Color('ffda72')
const MILK=Color('fff8e7')
const RED=Color('ff8865')
const INK=Color('23161bf5')
const MINT=Color('8bffda')
const GLYPH=28
const STEP=28
const STYLES=[['51241b','ffcd78'],['382326','a47654'],['81351f','ffe27f'],['126059','a4ffde'],['932920','ff9770']]
var signs=[]

func _init():
 for pair in STYLES:
  var style=StyleBoxFlat.new()
  style.bg_color=Color(pair[0]);style.border_color=Color(pair[1])
  style.set_border_width_all(2);style.set_corner_radius_all(8)
  style.shadow_color=Color('1a0b13bd');style.shadow_offset=Vector2(1,3);style.shadow_size=3
  signs.append(style)

func bounds(tip,count,vertical):
 var size=Vector2(40,STEP*count+12) if vertical else Vector2(STEP*count+16,42)
 return Rect2(tip-Vector2(size.x*.5,size.y+7),size)

func pot_y(slot):return 319-86*slot

# Keep the pointer above the near-left edge, clear of the seated guest.
func serve_tip(room,seat):return room.CENTRE[seat]+Vector2(-32,-25)

func layout(h,opts):
 var s=h.s;var cards=[]
 if s.chasing():return cards
 # Keep the next words readable even while another one is being typed.
 var visible=opts if s.prefix=='' else s.choices(true).filter(func(c):return c.enabled)
 for c in visible:
  var id=c.id;var vertical=id<8;var tip=TIPS[id]
  if id==s.SCOOP:tip=Vector2(90,pot_y(c.t.slot_in_pot)+25)
  elif id==s.SERVE:tip=serve_tip(h.room,c.t.i)
  var rect=bounds(tip,s.words.shown[id].length(),vertical)
  var typing=s.prefix!='' and opts.any(func(o):return o.id==id)
  var hot=not opts.is_empty() and opts.front().id==id and id>=10
  cards.append({'c':c,'parts':s.words.spoken[id].split(' '),'rect':rect,'hot':hot,'typing':typing})
 return cards

# A pin points to the object. Completed syllables light up without moving the sign.
func badge(h,r,label,parts,typed,style,vertical=false):
 var p=Vector2(r.get_center().x,r.end.y-1)
 h.draw_colored_polygon(PackedVector2Array([p-Vector2(8,0),p+Vector2(8,0),p+Vector2(0,9)]),signs[style].border_color)
 h.draw_style_box(signs[style],r)
 var axis=Vector2.DOWN if vertical else Vector2.RIGHT
 var left=typed.length()
 for i in label.length():
  var at=r.get_center()+axis*STEP*(i-(label.length()-1)*.5)
  var color=Color('e5c8a2') if style==1 else MILK
  if left>=parts[i].length():color=MINT
  elif left>0:color=GOLD
  left-=parts[i].length()
  h.text(label[i],at.x+1,at.y,GLYPH,color,1)
  h.text(label[i],at.x,at.y,GLYPH,color,1)

func paint(h,cards):
 var s=h.s;var bowl=s.current_bowl();var bowls=s.bases()
 if s.chasing():return
 for q in cards:
  var c=q.c;var id=c.id
  # The restaurant has a chopping block, but no permanent finished-beef sprite.
  if id==9:h.icon('item9',321,449,58)
  if id==s.SERVE and c.t.state=='dispatch':
   var items=c.t.items
   h.icon('item10',571,696,114)
   for z in items.size():h.icon('item'+str(items[z]),571+(z-(items.size()-1)*.5)*40,688,44)
   h.panel(641,670,86,41,INK,GOLD);h.text(s.NUM[c.t.i]+'桌',684,689,25,GOLD,1)
  var style=1 if c.prep else (2 if q.hot else 0)
  if q.typing:style=4 if s.wrong>0 else 3
  badge(h,q.rect,s.words.shown[id],q.parts,s.prefix if q.typing else '',style,id<8)
 if bowl!=null:
  h.panel(24,766,392,100,INK,h.BRONZE)
  h.icon('broth',82,814,88)
  for n in bowl.chosen:h.icon('add'+str(n),82,814,88)
  h.text('配面 ×%d'%bowls.size(),192,792,23,MILK,1)
  h.text('Tab 换碗' if bowls.size()>1 else '对照配料',192,833,22,h.MINT,1)
  h.box(254,776,2,80,h.BRONZE);h.text(s.NUM[bowl.i]+'桌',292,816,24,GOLD,1)
  h.icon('item'+str(bowl.bowl),364,814,84)
 if s.rack.any(func(a):return not a.is_empty()):
  h.panel(788,819,451,54,INK,h.BRONZE);h.text('备面',836,843,22,GOLD,1)
  for n in 4:
   var xx=895+86*n;h.icon('item'+str(n),xx,842,48);h.text('×%d'%s.rack[n].size(),xx+28,842,21,MILK)

func meter(h,x,y,w,fraction,color):
 h.box(x,y,w,10,Color('090f18'));h.box(x+1,y+1,(w-2)*clampf(fraction,0,1),8,color)

func timers(h):
 var s=h.s;var first=s.action_target(s.SCOOP)
 for k in 2:
  var t=s.pots[k]
  if t==null:continue
  var y=pot_y(k);var hot=t==first;var done=t.phase in ['ready','late']
  var tone=h.MINT if not done else (GOLD if t.fresh>3 else RED)
  h.panel(27,y-27,270,81,INK,tone if hot else h.BRONZE)
  h.icon('broth',90,y+35,44)
  var ratio=0.0;var clock='等待下锅';var desc='准备中'
  var phase=t.phase if t.phase in ['waiting','boiling','ready','late'] else 'lifting'
  match phase:
   'boiling':
    ratio=1.0-t.cooking/s.cfg.cook[t.bowl];clock='%.1f 秒'%(ceilf(t.cooking*10)/10);desc='正在煮面'
   'ready','late':
    ratio=t.fresh/s.cfg.fresh
    clock='%.1f 秒后坨'%(ceilf(t.fresh*10)/10) if t.phase=='ready' else '面坨半价'
    desc='快捞面' if hot else '待捞'
   'lifting':ratio=1.0;clock='可先配料' if t.chosen.is_empty() else '已记下';desc='捞面中'
  if not hot:h.text('面底',90,y,22,MILK,1)
  h.text(s.NUM[t.i]+'桌  '+desc,140,y-3,20,MILK)
  h.text(clock,140,y+20,21,tone)
  meter(h,140,y+37,141,ratio,tone)
 if s.slice_clock>0:
  h.panel(363,241,222,65,INK,h.BRONZE)
  h.text('切牛肉',376,263,24,MILK);h.text('%.1f 秒'%(ceilf(s.slice_clock*10)/10),574,263,23,GOLD,2)
  meter(h,376,284,196,1-s.slice_clock/s.slice_length,GOLD)
