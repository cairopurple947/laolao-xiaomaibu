extends Node2D
const FONT=preload('res://游戏流程/第5天/客栈/art/fusion.woff2')
const GOLD=Color('ffd586')
const IVORY=Color('fff3d4')
const MINT=Color('88ebce')
const CORAL=Color('ff8863')
const FADE=Color('b1c8ba')
const INK=Color('112329')
const BRONZE=Color('ac7240')
const JADE=Color('1a4243')
const RUST=Color('a23722')
const TAGS=[Vector2(1154,310),Vector2(1483,470),Vector2(974,752),Vector2(1234,641)]
const ROLES=['M1','F4']
const SELECT=[Rect2(143,308,266,380),Rect2(438,308,266,380)]
var room
var s
var choice=0
var muted=false
var inset=false
var stations=preload('res://游戏流程/第5天/客栈/stations.gd').new()
var age=0.0
var bubble_style=StyleBoxFlat.new()
func _ready():
 bubble_style.bg_color=Color('fff7dc');bubble_style.border_color=Color('392023');bubble_style.set_border_width_all(3);bubble_style.set_corner_radius_all(12)
 bubble_style.shadow_size=4;bubble_style.shadow_offset=Vector2(2,4);bubble_style.shadow_color=Color('120c169f')
func box(x,y,w,h,c):draw_rect(Rect2(x,y,w,h),c)
func rim(x,y,w,h,c,d=2):draw_rect(Rect2(x,y,w,h),c,false,d)
func text(v,x,y,px=26,col=IVORY,align=0):
 var a=str(v);var w=width(a,px)
 draw_string(FONT,Vector2(round(x-w*align*.5),round(y+px*.355)),a,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
func width(a,n):return FONT.get_string_size(str(a),HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
func diamond(x,y,r,col):
 draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)]),col)
func panel(x,y,w,h,bg=INK,edge=BRONZE,decor=false):
 box(x+3,y+6,w,h,Color('0f0a15ad'));box(x-2,y-2,w+4,h+4,Color('200f18'));box(x,y,w,h,bg);rim(x+1,y+1,w-2,h-2,edge,2)
 if decor:
  rim(x+8,y+8,w-16,h-16,Color('775638'))
  for xx in [x+9,x+w-9]:
   for yy in [y+9,y+h-9]:diamond(xx,yy,7,edge);diamond(xx,yy,3,INK)
func icon(k,x,y,sz):
 var tx=room.tex[k];var scale_by=sz/maxf(tx.get_width(),tx.get_height());var v=tx.get_size()*scale_by
 draw_texture_rect(tx,Rect2(Vector2(x,y)-.5*v,v),false)
func seal(x,y,label,hot=false):
 var fill=RUST if hot else JADE
 box(x,y,44,44,fill);rim(x+2,y+2,40,40,GOLD if hot else MINT);text(label,x+22,y+21,31,IVORY,1)
func line(x,y,w):
 box(x,y,w,2,BRONZE);diamond(x,y+1,5,GOLD);diamond(x+w,y+1,5,GOLD)
func title():
 box(0,0,1728,972,Color('0c101940'))
 panel(86,80,676,810,Color('10272cf9'),GOLD,true)
 for i in 11:
  for j in 4:
   var pt=Vector2(130+i*58,116+j*37)
   draw_arc(pt,27,0,TAU,24,Color('d798410e'),3)
 line(144,145,127);line(576,145,127);text('八 月 六 日    ·    第 五 天',424,144,24,GOLD,1)
 text('雨 中 客 栈',424,217,76,Color('832f20'),1);text('雨 中 客 栈',422,213,76,IVORY,1)
 text('八月六日，窗外的雨一直没停。',424,274,23,FADE,1)
 for i in 2:
  var r=SELECT[i];var x=r.get_center().x;var sel=i==choice
  panel(r.position.x,r.position.y,r.size.x,r.size.y,JADE if sel else Color('182f33'),GOLD if sel else Color('536961'))
  for k in 5:draw_circle(Vector2(x,459),110-18*k,Color('f6be5220' if sel else '55756820'))
  draw_arc(Vector2(x,459),113,0,TAU,60,Color('b28144') if sel else Color('4d625e'),2)
  seal(x-118,323,str(i+1),sel)
  draw_set_transform(Vector2(x,465+sin(age*2+i)*2),0,Vector2(-1 if i==0 else 1,1));icon(ROLES[i],0,0,288.0);draw_set_transform(Vector2.ZERO)
  box(x-130,619,260,65,RUST if sel else Color('102226'));text(['男孩','女孩'][i],x,650,32,IVORY,1)
  if sel:diamond(x-69,650,6,GOLD);diamond(x+69,650,6,GOLD)
 text('按 1 或 2 选人，今天一个人当值。',424,731,25,FADE,1)
 panel(168,772,512,76,RUST,GOLD);text('空格   进入故事',424,809,34,IVORY,1)
 panel(1003,830,663,66);text('看图接单   ·   看火候捞面   ·   空闲时备货',1334,862,26,GOLD,1)

func story():
 var t=s.intro_age;var stage=s.intro_stage
 if stage==0:
  stamp('monitor',0,0,1728,972);stamp('ridge',507,117,714,492)
  var phase=int(t*9)%8
  var px=631+minf(1,t/2.7)*161
  draw_set_transform(Vector2(px,273),0,Vector2(-1,1))
  draw_texture_rect_region(room.tex['g6'],Rect2(-93,0,186,242),Rect2((1+phase)*120,0,120,156))
  draw_set_transform(Vector2.ZERO)
  stamp('clouds',906,304+18*sin(t*5),200,73)
  for i in 2:box(991+i*26,339+18*sin(t*5),8,12,INK)
  for i in 3:
   var d=fmod(t*1.46+i*.32,1.0);var tip=Vector2(px+65+d*222,357+sin(d*5)*36)
   draw_line(tip-Vector2(43,-19),tip,Color('fffaae'),4)
  text('云 岭 三 关',864,178,49,IVORY,1);text('第三关   ·   云团王',864,235,25,GOLD,1)
  box(571,541,584,40,INK);text('云  yun          盾  dun          药  yao',864,559,24,IVORY,1)
  for i in 82:box(507,117+6*i,714,1,Color('11152139'))
 elif stage==1:
  var q=minf(t/3.3,1.0)
  box(0,0,1728,972,Color(0.03,.10,.14,.77-.39*q))
  for i in 10:
   var u=910*sin(1.4*i+.6*t)+864;var v=95+i*80
   stamp('clouds',u-490,v,915,218,Color(1,.94,.81,.22))
  var key=s.role+'summer'
  var ph=clampf((q-.32)*3,0,1)
  draw_circle(Vector2(864,412),220+40*q,Color('ffd4752e'))
  if ph<1:draw_texture_rect(room.tex[key],Rect2(768,189,192,446),false,Color(1,1,1,1-ph))
  if ph>0:
   var dim=room.tex[s.role].get_size();draw_texture_rect(room.tex[s.role],Rect2(Vector2(864,404)-dim*.41,dim*.82),false,Color(1,1,1,ph))
  for i in 32:
   var angle=i*2.4+t;var point=Vector2(864,415)+Vector2(cos(angle),sin(angle))*(145+92*sin(t+i))
   diamond(point.x,point.y,3+i%5,GOLD)
 else:
  var u=clampf(t/2.1,0,1);var pos=Vector2(1403,382).lerp(Vector2(797,550),smoothstep(0,1,u))+Vector2(0,93*sin(u*PI))
  var act='walk' if u<1 else 'idle'
  draw_texture_rect_region(room.tex[s.role+act],Rect2(pos-Vector2(104,146),Vector2(208,160)),Rect2(int(t*11)%8*208,0,208,160))
  if u>.7:
   panel(648,333,289,64,INK,GOLD);text('小二，开门喽！',792,364,30,IVORY,1)
 var words=['昨晚玩完《云岭三关》，关了电脑，我脑袋里还全是刀光剑影。','今早听着雨声，我又想起了游戏里的江湖。要是我也能进去……','咦，说好当大侠的……我怎么成了在客栈端面的店小二？']
 if stage>0:
  var veil=clampf(1-t/.64,0,1)
  if veil>0:box(0,0,1728,972,Color(1,.88,.61,veil*.94))
 panel(187,745,1354,152,Color('12272cf9'),GOLD,true)
 text(['八月五日 · 夜里','八月六日 · 雨声里','第五天 · 雨中客栈'][stage],241,788,26,GOLD)
 text(words[stage],241,847,32,IVORY)
 text('空格  下一步' if stage<2 else '空格  开门营业',1489,787,25,GOLD,2)

func stamp(k,x,y,w,h,tint=Color.WHITE):
 draw_texture_rect(room.tex[k],Rect2(x,y,w,h),false,tint)

func flowers(x,y,spacing,size,n):
 for j in 3:
  var a=size
  if j==n-1 and s.bloom_t>0:a+=size*.38*sin(PI*s.bloom_t/.85)
  var key='hud48_ink'+str(j) if j<n else 'hud48_blank'
  stamp(key,x+(j-1)*spacing-a*.5,y-a*.5-(3 if j==1 else 0),a,a)

func clock_panel():
 var t=s.time_ratio();var minutes=s.wall_minutes()
 stamp('hud48_dusk' if t>.78 else 'hud48_noon',1263,835,454,135)
 stamp('hud45_sun',1282+364*t,851-8*sin(t*PI),51,51)
 box(1279,903,421,5,Color('163324'));box(1279,903,421*t,5,GOLD)
 text('%02d:%02d'%[int(minutes/60.0),minutes%60],1300,931,31,IVORY)
 box(1443,916,3,34,Color('719087'))
 var left=ceili(s.cfg.duration-s.elapsed)
 text('收尾中' if s.closed else '剩余 %d 秒'%left,1563,932,28,CORAL if left<=15 else GOLD,1)

func stats():
 stamp('hud48_stock',16,16,432,111);text('备货',81,76,30,IVORY,1)
 for i in 4:
  var x=[181,254,324,400][i];var e=s.shelf[i]
  if e!=null:
   icon('item'+str(e.item),x,65,48)
   if not e.ready:box(x-21,83,42,5,GOLD)
   else:box(x-21,83,42,5,MINT)
 stamp('hud48_ledger',1212,14,505,132)
 text('营业额',1242,54,28,IVORY);text('%.1f'%(s.sales*.1),1386,54,32,GOLD,1);text('元',1446,54,28,IVORY)
 text('连击',1242,99,27,IVORY);text('× %d'%s.combo,1355,100,31,MINT)
 flowers(1592,76,56,56,s.flower_count)
 if s.chase!=null:return
 if s.announce_time>0:
  panel(559,23,610,73,RUST,GOLD);text(s.announcement,864,57,29,IVORY,1)
 elif s.bloom_t>0:
  panel(649,30,430,59,JADE,GOLD);text('得到了第'+s.NUM[s.flower_count-1]+'朵小红花！',864,58,25,GOLD,1)
 elif s.face_time<=0 and s.bloom_t<=0 and s.announce_time<=0:
  panel(710,27,286,55,Color('241c1ce9'));text('第五天  ·  8 月 6 日',853,54,25,GOLD,1)
 if s.notice_left>0:
  panel(26,135,543,66,JADE,BRONZE);text(s.counter_notice,43,166,23,IVORY)
 elif s.card_t>0:
  panel(27,130,508,78,Color('48271ff5'));text('拆卡啦！又是李逵，武松呢？',48,168,26,IVORY)
 elif not s.started:
  panel(26,126,510,85,INK,BRONZE)
  text('敲汤锅煮面  ·  也可以先备货',46,149,26,GOLD)
  text('连续敲词，不用等店员走完。',46,184,24,IVORY)
 elif s.tip_time>0:
  panel(26,139,522,65,Color('112529f4'));text(s.tip,43,170,23,MINT if s.used_notice>0 else IVORY)
 if s.face_time>0 and s.face_id>=0 and s.card_t<=0 and s.announce_time<=0 and s.bloom_t<=0:
  var data=s.words.cast(s.face_id)
  var w=clampf(width(data[1],22)+149,403,664);var l=853-w*.5
  panel(l,20,w,83,Color('211920ee'),BRONZE)
  var id=int(s.words.data.visits[s.face_id]);var src=Rect2(26,20,70,64)
  draw_texture_rect_region(room.tex['g'+str(id)],Rect2(l+7,22,85,78),src)
  text(data[0]+'  ·  进店',l+94,41,22,GOLD);text(data[1],l+94,75,22,IVORY)

# Order bubbles are image-only. A finished item leaves the bubble immediately.
func order_bubble(t):
 if t.state!='order' or t.get('serve_queued',false) or s.can_reserve_serve(t):return
 var shown_items=t.need.duplicate()
 if t.bowl>=0 and t.phase!='':shown_items.push_front(t.bowl)
 if shown_items.is_empty():return
 var x=TAGS[t.i].x;var y=TAGS[t.i].y;var w=82*shown_items.size()+18
 var r=Rect2(roundf(x-w*.5),y-46,w,84)
 var tint=Color('fff7dc');var edge=Color('392023')
 var tip=Vector2(x,r.position.y if t.i==2 else r.end.y)
 diamond(tip.x,tip.y,15,edge);diamond(tip.x,tip.y,11,tint)
 if s.current_bowl()==t:draw_rect(r.grow(5),GOLD,false,4)
 draw_style_box(bubble_style,r)
 for k in shown_items.size():
  var id=shown_items[k];var cx=r.position.x+50+k*82
  icon('item'+str(id),cx,y-10,76 if id<4 else 55)
  if k>0:box(cx-40,y-28,2,37,Color('ddc9ac'))
 var ratio=clampf(t.left/s.cfg.patience,0,1)
 box(r.position.x+10,y+22,w-20,7,Color('e1c79c'))
 box(r.position.x+10,y+22,(w-20)*ratio,7,Color('ce4032') if ratio<.28 else Color('31926a'))

func pinyin(py,x,y,typed,n=31):
 var remaining=typed.length();var k=0
 while k<py.length() and (remaining>0 or py[k]==' '):
  if py[k]!=' ':remaining-=1
  k+=1
 x-=width(py,n)*.5
 if k>0:
  text(py.left(k),x,y,n,MINT);x+=width(py.left(k),n)
 text(py.substr(k),x,y,n,IVORY)
 if k<py.length():box(x,y+n*.59,width(py[k],n),3,MINT)

func bottom(opts):
 box(0,888,1728,84,Color('2d1f1c'));box(0,888,1728,4,Color('ffc574'));box(0,892,1728,3,BRONZE)
 if s.chasing():
  text('敲逃客头上的字，火候已暂停。',40,931,27,GOLD)
 elif not opts.is_empty() and (s.prefix!='' or opts[0].id>=10 or not s.started):
  var c=opts[0]
  var action='备货' if c.prep or c.t.i<0 else ('配料' if c.id<4 else ('接单' if c.id<10 else s.label(c.id)))
  if c.id==s.SERVE:action=s.NUM[c.t.i]+'桌上菜'
  box(20,905,112,52,JADE);rim(20,905,112,52,BRONZE);text(action,76,930,24 if c.id==s.SERVE else 27,IVORY,1)
  if c.id<4:icon('portion'+str(c.id),168,930,42)
  elif c.id<10:icon('item'+str(c.id),168,930,48)
  text(s.words.shown[c.id],210,930,31,GOLD)
  pinyin(s.words.spoken[c.id],478,929,s.prefix,29)
  if s.wrong>0:rim(346,904,269,54,CORAL,3)
 else:
  var info='等客人落座…' if not s.started else '金边是客单，暗边可备货'
  if not opts.is_empty() and not opts[0].prep:info='看气泡，敲食物旁的字'
  elif s.closed:info='不再迎客，忙完就打烊'
  elif s.pots.any(func(t):return t!=null and t.phase=='boiling'):info='煮面时可备货，最后一秒可敲捞面词'
  elif not s.shelf.has(null):info='备货已满，客人点到自动取用'
  if opts.is_empty() and not s.jobs.is_empty():info='已记下，店员正在按顺序做菜'
  if s.current_bowl()!=null:info='对照金框气泡，逐样选料  ·  8 图鉴'
  text(info,28,929,26,IVORY)
 for i in 4:
  var x=650+51*i;box(x,909,44,44,Color('462c26'));rim(x,909,44,44,BRONZE)
  if i==3 and s.tickets.size()>4:text('+%d'%(s.tickets.size()-3),x+22,930,23,GOLD,1)
  elif i<s.tickets.size():icon('broth' if s.tickets[i].id<4 else 'item'+str(s.tickets[i].id),x+22,930,39)
 for k in 3:
  var x=[879,988,1135][k];var w=[36,65,49][k]
  box(x+2,911,w,43,Color('b6744a'));box(x,907,w,43,IVORY)
  text(['8','空格','F1'][k],x+w*.5,928,24,INK,1);text(['图鉴','暂停','帮助'][k],x+w+8,928,23,IVORY)
 clock_panel()

func guide():
 box(0,0,1728,972,Color('0e0e19bb'));panel(324,83,1080,799,INK,GOLD,true)
 text('雨中客栈  ·  酒食图鉴',864,149,46,GOLD,1);text('捞面、配料、桌边上菜可以连着打，不用等动作结束。',864,208,25,FADE,1)
 for i in 10:
  var id=[0,1,2,3,9,4,5,6,7,8][i];var x=380+502*int(i/5);var y=266+100*(i%5)
  box(x,y-38,451,85,JADE);icon('item'+str(id),x+62,y,91 if id<4 else 70)
  text(s.atlas.menu[id],x+125,y-17,29,IVORY)
  var note='酒柜 · 直接取' if id<8 else ('糕台 · 直接取' if id==8 else '砧板 · 切好再装碟')
  if id<4:note='、'.join(s.atlas.recipes[s.atlas.menu[id]])
  text(note,x+125,y+18,23,MINT)
 text('8 或空格返回   ·   营业时间已暂停',864,806,26,GOLD,1)

func chase_panel():
 var e=s.chase;var g=e.guest;var center=g.pos-Vector2(0,58)
 draw_arc(center,77,0,TAU,48,GOLD if e.held>0 else CORAL,4)
 if e.held<=0:
  var tag=stations.bounds(center-Vector2(0,85),e.text.length(),false)
  stations.badge(self,tag,e.text,e.py.split(' '),e.typed,4)
 panel(503,11,704,114,Color('722521') if e.flash<=0 else RUST,GOLD,true)
 if e.held>0:
  text('抓住了！追回饭钱  %.1f 元'%(g.amount*.1),855,67,35,GOLD,1)
  return
 var who=s.words.cast(g.id)[0]
 text(who+'吃霸王餐！',536,43,27,IVORY);text('快拦住他  %.1f 秒'%e.left,536,81,24,GOLD)
 text(e.text,855,62,39,IVORY,1);pinyin(e.py,1070,61,e.typed,33)
 box(525,106,657*clampf(e.left/s.words.data.escape_seconds,0,1),6,GOLD)

func overlay():
 box(0,0,1728,972,Color('080e1bb0'));panel(464,133,800,700,Color('12292d'),GOLD,true)
 if s.mode=='pause':
  text('歇 会 儿',864,226,58,GOLD,1);line(553,293,622)
  var rows=['煮面最后一秒可敲捞面词。超八秒面半价。','看金框气泡逐碟配料，可按 Tab 切换熟面。','做成别的口味就转桌或留作备货。','可连打配料和桌边上菜词，菜做好再送。','8 图鉴   F2 声音   F3 特写   F11 全屏   R 主菜单']
  for k in rows.size():text(rows[k],864,353+k*66,27,IVORY if k<3 else FADE,1)
  panel(636,689,456,76,RUST,GOLD);text('空格   继续营业',864,725,32,IVORY,1)
 else:
  var r=s.summary;text('今日打烊',864,224,54,GOLD,1)
  flowers(864,302,97,84,r.stars)
  text('接待 %d 位   ·   等急 %d 位   ·   用掉备货 %d 份'%[s.served,s.missed,s.stocked+s.used_bowls],864,384,30,IVORY,1)
  text('捉住 %d 人   ·   逃单 %d 人   ·   准确率 %.1f%%'%[r.caught,r.escaped,r.accuracy*100],864,436,27,MINT,1);line(552,487,624)
  text('流水 %.1f 元   ·   工钱 %.1f 元   ·   两成分红 %.1f 元'%[s.sales*.1,r.wage_jiao*.1,r.share_jiao*.1],864,538,27,IVORY,1)
  text('今日挣了 %.1f 元'%(r.total_jiao*.1),864,617,46,GOLD,1)
  panel(636,682,456,72,RUST,GOLD);text('空格   回家上网',864,718,29,IVORY,1);text('八月六日  ·  梦里忙了一整天',864,790,23,FADE,1)
func _draw():
 if s==null:return
 if s.mode=='title':title();return
 if s.mode=='story':story();return
 var opts=s.options();stats()
 if inset:
  rim(434,718,314,158,BRONZE,2)
 for t in s.seats:
  if t!=null:order_bubble(t)
 for e in s.events:
  var dt=s.now-e[2]
  if dt<1.3:
   var p=e[0]-Vector2(0,104+42*dt);var hw=width(e[1],27)*.5+18;panel(p.x-hw,p.y-24,hw*2,48,JADE);text(e[1],p.x,p.y,27,MINT,1)
 stations.timers(self)
 stations.paint(self,stations.layout(self,opts))
 bottom(opts)
 if s.chase!=null:chase_panel()
 if s.mode=='guide':guide()
 if s.mode in ['pause','result']:overlay()
