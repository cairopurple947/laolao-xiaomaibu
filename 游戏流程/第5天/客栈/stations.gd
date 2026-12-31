extends RefCounted
# Four continuous rails: a cell never changes its position, even while typing.
const RAILS=[
 [Rect2(23,222,552,92),[11,9,12,13]],
 [Rect2(605,128,440,96),[4,5,6,7]],
 [Rect2(493,636,288,92),[8,14]],
 [Rect2(23,774,745,99),[-1,0,1,2,3]]]
const RED=Color('ff9376')
const MILK=Color('fff3cd')
const GOLD=Color('ffdf70')
const INK=Color('121e25')
const MUTED=Color('baa58a')
const ICON=['portion0','portion1','portion2','portion3','item4','item5','item6','item7','item8','item9','','broth','portion3','item11','item10']
const IDLE=['葱花','青菜','香菇','牛肉','女儿红','竹叶青','杏花酿','梨花白','桂花糕','酱牛肉','','面底','切肉','装碟','上菜']

func layout(h,opts):
 var s=h.s;var cards=[];var live={}
 for c in s.choices():live[c.id]=c
 for row in RAILS:
  var area=row[0];var stride=area.size.x/row[1].size()
  for j in row[1].size():
   var id=row[1][j]
   if id==-1 or not live.has(id):continue
   var c=live[id];var r=Rect2(area.position+Vector2(stride*j,0),Vector2(stride,area.size.y))
   var hot=c.enabled and not opts.is_empty() and opts.front().id==id and id>=10
   var typing=c.enabled and not s.prefix.is_empty()
   cards.append({'c':c,'parts':s.words.spoken[id].split(' '),'rect':r,'hot':hot,'typing':typing})
 return cards

func surface(h,r):
 var x=r.position.x;var y=r.position.y;var w=r.size.x;var height=r.size.y
 h.box(x+3,y+6,w,height,Color('170f1db5'));h.box(x,y,w,height,Color('2d1919f9'))
 h.box(x,y+height-11,w,9,Color('693219'));h.box(x,y+height-13,w,3,Color('d89146'))
 h.box(x,y+height-7,w,2,Color('a75022'));h.rim(x,y,w,height,Color('904f2f'))

func paint(h,cards):
 var s=h.s;var by_id={}
 for q in cards:by_id[q.c.id]=q
 var bowl=s.current_bowl();var bowls=s.bases()
 for row in RAILS:
  var area=row[0];var stride=area.size.x/row[1].size();var y=area.position.y
  surface(h,area)
  for j in row[1].size():
   var id=row[1][j];var x=area.position.x+stride*j;var mid=x+stride*.5
   if j>0:h.box(x,y+6,2,area.size.y-23,Color('744630'))
   if id==-1:
    h.text('熟面  ×%d'%bowls.size(),mid,y+19,22,GOLD,1)
    var pos=Vector2(mid-20,y+58);h.icon('broth',pos.x,pos.y,63)
    if bowl!=null:
     for n in bowl.added:h.icon('add'+str(n),pos.x,pos.y,63)
    h.text('＋',mid+37,y+59,29,h.MINT,1)
    continue
   var q=by_id.get(id);var live=q!=null;var active=live and q.c.enabled
   var prep=live and q.c.prep;var typed=active and q.typing
   var selected=(active and q.hot) or typed
   var target=live and not prep and active
   var cap=Color('14514a') if target else Color('48312a')
   if selected:cap=Color('84311f')
   var fg=GOLD if typed else (MILK if target else MUTED)
   var title=s.words.shown[id] if live else IDLE[id]
   h.box(x+5,y+4,stride-10,25 if typed else 32,cap)
   h.text(title,mid,y+(15 if typed else 19),22 if typed else 25,fg,1)
   var base=y+area.size.y-(26 if typed else 34);var size=30 if typed else (46 if id!=s.BASE else 56)
   if id<4:
    h.icon('item11',mid,base+3,48 if typed else 64);h.icon(ICON[id],mid,base-1,32 if typed else 40)
   elif id==s.SERVE and live:
    var items=q.c.t.items;var scale_by=30 if typed else (35 if items.size()>1 else 44)
    for z in items.size():h.icon('item'+str(items[z]),mid+(z-(items.size()-1)*.5)*34,base,scale_by)
   elif id==s.CUT:
    h.icon('item11',mid,base+3,46 if typed else 56);h.icon('portion3',mid,base-1,30 if typed else 38)
   else:h.icon(ICON[id],mid,base,size)
   if not active:h.box(x+2,y+3,stride-4,area.size.y-18,Color('1a101965'))
   if selected:h.rim(x+3,y+2,stride-6,area.size.y-5,RED if s.wrong>0 else GOLD,3)
   if id<4 and bowl!=null and id in bowl.chosen:
    h.box(x+8,y+area.size.y-10,stride-16,5,h.MINT if id in bowl.added else GOLD)
 # Syllables appear in place; no extra floating prompts or reflow.
 for q in cards:
  if not q.typing:continue
  var c=q.c;var rect=q.rect;var mid=rect.get_center().x;var y=rect.position.y
  var py=s.words.spoken[c.id];var size=19
  while size>13 and h.width(py,size)>rect.size.x-9:size-=1
  h.box(rect.position.x+4,y+29,rect.size.x-8,21,INK)
  h.pinyin(py,mid,y+38,s.prefix,size)
 var t=s.dispatch_target()
 if t!=null:
  h.box(637,728,144,30,Color('823221'));h.text(s.NUM[t.i]+'桌 · 上菜',709,742,21,GOLD,1)
 if bowl!=null:
  var title=s.NUM[bowl.i]+'桌'
  if bowls.size()>1:title+='  Tab 换碗'
  h.box(23,738,193,36,INK);h.text(title,119,755,22,GOLD,1)
  h.icon('item'+str(bowl.bowl),256,746,69)
 if s.rack.any(func(a):return not a.is_empty()):
  surface(h,Rect2(788,819,451,54));h.text('备面',836,843,22,GOLD,1)
  for n in 4:
   var xx=895+86*n;h.icon('item'+str(n),xx,842,48);h.text('×%d'%s.rack[n].size(),xx+28,842,21,MILK)

# Timers are fixed to the two portions at the stove, never to a guest or the HUD.
func meter(h,x,y,w,fraction,color):
 h.box(x,y,w,11,Color('090f18'));h.box(x+1,y+1,(w-2)*clampf(fraction,0,1),9,color)
 for j in range(1,5):h.box(x+w*j/5.0,y,2,11,Color('1c2027aa'))

func timers(h):
 var s=h.s;var first=s.action_target(s.SCOOP)
 for k in 2:
  var t=s.pots[k]
  if t==null:continue
  var x=26;var y=410-86*k
  var hot=t==first;var done=t.phase in ['ready','late']
  var tone=h.MINT if not done else (GOLD if t.fresh>3 else RED)
  h.panel(x,y,322,78,INK,tone if hot else h.BRONZE)
  h.icon('broth',x+25,y+27,40)
  h.text(s.NUM[t.i]+'桌 · 面底',x+49,y+19,21,MILK)
  var ratio=0.0;var clock='等待下锅';var desc='准备中'
  match t.phase:
   'boiling':
    ratio=1.0-t.cooking/s.cfg.cook[t.bowl];clock='%.1f 秒'%(ceilf(t.cooking*10)/10);desc='正在煮面'
   'ready','late':
    ratio=t.fresh/s.cfg.fresh
    clock='%.1f 秒后坨'%(ceilf(t.fresh*10)/10) if t.phase=='ready' else '面坨半价'
    desc=s.words.shown[s.SCOOP] if hot else '下一碗待捞'
   'lifting':ratio=1.0;clock='已接手';desc='准备捞面'
  h.text(clock,x+310,y+19,20,tone,2)
  h.text(desc,x+48,y+45,23,tone)
  if hot:
   var active=s.prefix!='' and s.words.code[s.SCOOP].begins_with(s.prefix) and s.typed_for.get(s.SCOOP)==t.token
   var n=s.prefix.length() if active else 0
   var py=s.words.spoken[s.SCOOP];var pos=n+(1 if n>=py.find(' ') else 0)
   h.text(py.left(pos),x+158,y+45,23,GOLD)
   var px=x+158+h.width(py.left(pos),23)
   h.text(py.substr(pos),px,y+45,23,MILK)
   h.box(px,y+58,h.width(py.substr(pos,1),23),2,GOLD)
  meter(h,x+10,y+63,302,ratio,tone)
 if s.slice_clock>0:
  h.panel(367,343,222,65,INK,h.BRONZE)
  h.text('切牛肉',380,365,24,MILK);h.text('%.1f 秒'%(ceilf(s.slice_clock*10)/10),578,365,23,GOLD,2)
  meter(h,380,386,196,1-s.slice_clock/s.slice_length,GOLD)


