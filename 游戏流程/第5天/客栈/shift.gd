extends RefCounted
## One physical runner. A ticket's typed cursor may be ahead of its completed
## actions, but only the head job changes food, seats or the ledger.
signal fx(event:String)
const DEST = [Vector2(1059,468),Vector2(1401,632),Vector2(833,656),Vector2(1139,818)]
const SEAT = [Vector2(1197,494),Vector2(1539,658),Vector2(971,682),Vector2(1277,844)]
const GATE = Vector2(1542,294)
const PASS = Vector2(650,555)
const NUM = ['一','二','三','四']

const DISH = ['葱花','青菜','香菇','酱牛肉']
const SCOOP_LEAD = 1.0  # The last second accepts the word; cooking still takes its full time.
var cfg = JSON.parse_string(FileAccess.get_file_as_string('res://游戏流程/第5天/客栈/day.json'))
var atlas = JSON.parse_string(FileAccess.get_file_as_string('res://游戏流程/第5天/客栈/art/index.json'))
var role = 'M1'
var mode = 'title'
var now = 0.0
var elapsed = 0.0
var started = false
var closed = false
var cursor = 0
var seats = [null,null,null,null]
var jobs = []
var runner = Vector2(800,555)
var facing = false
var back = false
var hold = -1


var prefix = ''
var typed_for = {}
var wrong = 0.0
var hits = 0
var errors = 0
var combo = 0
var best = 0
var sales = 0
var served = 0
var missed = 0
var summary = {}
var events = []
var tip = ''
var tip_time = 0.0
var card = false
var card_t = 0.0
var audit = []
var paid = {}
var cleaned = 0
var walked = 0.0
var speed = 665.0
var motion = 'idle'
var frame = 0
var clip = []
var plate = []
var progress = 0.0
var on_way = false
# A guest who tries to skip the bill has their own timed input, not a dish.
# Suspend kitchen timers and the player's partial word until this is resolved.
var words=preload('res://游戏流程/第5天/客栈/words.gd').new()
var runaway=-1
var chase=null
var caught=0
var escaped=0
var escape_loss=0
var announcement=''
var announce_time=0.0
var face_id=-1
var face_time=0.0
var bloom_t=0.0
var flower_count=0
var intro_age=0.0
var intro_stage=0

func open_story(who):
 role=who;mode='story';intro_stage=0;intro_age=0.0;fx.emit('message')

func next_story():
 if mode!='story':return
 if intro_stage==2:
  start(role);return
 intro_stage+=1
 intro_age=0.0
 fx.emit('pop' if intro_stage==1 else 'door')

func time_ratio():return clampf(elapsed/cfg.duration,0.0,1.0)
func wall_minutes():return 480+floori(600*time_ratio())

func earn(t):
 if paid.has(t.id):return
 paid[t.id]=t.amount;sales+=t.amount;served+=1;fx.emit('coin')
 var total=0
 for goal in cfg.stars:
  if sales>=goal:total+=1
 if total>flower_count:
  flower_count=total;bloom_t=.85;fx.emit('flower')

func flee(t):
 var trail=guest_path(t.i);trail.reverse();trail.append(GATE)
 var path=PackedVector2Array(trail);var dist=0.0
 for i in range(1,path.size()):dist+=path[i].distance_to(path[i-1])
 var row=words.data.shouts.pick_random();var pos=row.find(' ');var py=row.substr(pos+1)
 chase={'guest':t,'left':words.data.escape_seconds,'text':row.left(pos),'py':py,'code':py.replace(' ',''),'typed':'','path':path,'dist':dist,'flash':0.0,'held':0.0}
 change(t,'flee');fx.emit('bell')

func chasing():return chase!=null and chase.held<=0

func chase_key(ch):
 if chase.held>0:return
 if not chase.code.begins_with(chase.typed+ch):
  errors+=1;combo=0;chase.flash=.28;fx.emit('miss');return
 hits+=1;chase.typed+=ch;fx.emit('key')
 if chase.typed!=chase.code:return
 var t=chase.guest
 caught+=1;combo+=1;best=maxi(best,combo)
 chase.held=1.35;t.state='caught';earn(t);fx.emit('clink')

func pursuit(dt):
 var t=chase.guest
 if chase.held>0:
  chase.held-=dt
  if chase.held<=0:
   t.state='leave';t.clock=0.0;t.path=chase.remaining.duplicate() if chase.has('remaining') else Array(chase.path).slice(1)
   if t.path.is_empty():t.path=[GATE]
   chase=null
  return
 chase.flash=maxf(0,chase.flash-dt);chase.left-=dt;t.clock+=dt
 if chase.left<=0:
  escaped+=1;escape_loss+=t.amount;combo=0;chase=null;t.pos=GATE;change(t,'dirty')
  announcement='溜走了！少收 %.1f 元'%(t.amount*.1);announce_time=2.5;fx.emit('leave');return
 var path=chase.path
 var fraction=1.0-chase.left/words.data.escape_seconds
 var run=chase.dist*pow(fraction,1.4)
 for i in range(1,path.size()):
  var seg=path[i-1].distance_to(path[i])
  if run<=seg:
   t.flip=path[i].x>path[i-1].x;t.pos=path[i-1].lerp(path[i],run/maxf(seg,.01));chase.remaining=Array(path).slice(i);break
  run-=seg


var net = AStar2D.new()
# All routes enter a station from the aisle. No straight lines through counters.
const NODES = [Vector2(310,629),Vector2(476,536),Vector2(557,522),Vector2(694,515),Vector2(812,534),Vector2(811,661),Vector2(744,710),Vector2(552,770),Vector2(459,729),Vector2(420,695),Vector2(386,627),Vector2(399,586),Vector2(997,513),Vector2(1070,546),Vector2(1260,552),Vector2(1385,519),Vector2(1367,681),Vector2(1130,693),Vector2(1055,770),Vector2(1280,405),Vector2(1412,432),Vector2(1589,495),Vector2(1586,713),Vector2(1358,844),Vector2(1032,552),Vector2(1024,707),Vector2(809,750)]
func _init():
 for i in NODES.size(): net.add_point(i,NODES[i])
 for path in [[0,11,1,2,3,4,5,6,7,8,9,10,0],[10,11],[4,12,13,14,15,20,19,14],[15,16,17,18,26,5],[20,21,22,16,23],[13,24,25,17],[25,18],[26,6],[5,12],[7,26],[14,16],[14,17]]:
  for i in range(1,path.size()): net.connect_points(path[i-1],path[i])

func route(a,b):
 var line = []
 if a.distance_to(b)>155:
  var p = net.get_point_path(net.get_closest_point(a),net.get_closest_point(b))
  for pt in p:
   if pt.distance_to(a)>35 and pt.distance_to(b)>35: line.append(pt)
 line.append(b)
 return line

func start(who):
 runaway=int(words.data.runners.pick_random())
 role = who
 mode = 'play'
 arrive()

func say(text,seconds=2.0):
 tip=text
 tip_time=seconds

func arrive():
 if closed or cursor>=cfg.orders.size():return
 var order=cfg.orders[cursor]
 if elapsed<order[0]:return
 var i=int(order[1])-1
 if seats[i]!=null:i=seats.find(null)
 if i<0:return
 var items=order[2].map(func(v):return int(v))
 var amount=0
 for id in items:amount+=int(cfg.price[id])
 var path=guest_path(i)
 seats[i]={'id':cursor,'look':int(words.data.visits[cursor]),'token':cursor,'phase':'','bowl':-1,'fresh':0.0,'slot_in_pot':-1,'ready_at':0.0,'i':i,'items':items,'amount':amount,'line':words.cast(cursor)[1],'state':'enter','pos':GATE,'path':path,'clock':0.0,'left':cfg.patience,'need':items.duplicate(),'linked':0,'from_stock':[],'pending':0,'cooking':0.0,'done':[],'chosen':[],'scooped_at':0.0,'late':false,'from_rack':false,'borrowed_half':false,'added':[],'noodle':-1,'bubble':'','bubble_t':0.0,'flip':false}
 cursor+=1
 fx.emit('door')

func guest_path(i):
 var ways=[[Vector2(1294,407)],[Vector2(1587,499)],[Vector2(1350,472),Vector2(1276,542),Vector2(1034,555),Vector2(1024,660)],[Vector2(1379,482),Vector2(1350,673),Vector2(1352,812)]]
 var a=[Vector2(1436,389)];a.append_array(ways[i]);a.append(SEAT[i]);return a

# An input ticket represents one whole dish. Jobs are the runner's private
# animation steps; collecting money and clearing tables never occupy input slots.
var tickets=[]
var shelf=[null,null,null,null]
var stocked=0
var used_notice=0.0
var returned=0
var discarded=0
var prepared=0
var last_item=-1
var pulse=0.0
var pop=0.0
var last_table=-1

var typed_count=0


# A basket is a place in the pot, not a runner job. Its clock starts once
# the lowering animation finishes and keeps running while other jobs execute.
const SCOOP=10
const BASE=11
const CUT=12
const PLATE=13
const VERBS=['捞面','面底','切肉','装碟','上菜']
var pots=[null,null]
var sliced=[]
var soggy=0
var first_boil=true
var slice_clock=0.0
var slice_length=0.0

func label(id):return atlas.menu[id] if id<10 else VERBS[id-10]

func actions(id):
 if id<4:return [step('下面','boil','lower',id)]
 if id==9:return [step('切肉','carve','cut0',id)]
 if id==8:return [step('取糕','dish','cake1',id)]
 return [step('取酒','dish','wine%d1'%(id-4),id)]

# IDs 0..3 are the four actual saucers. Only the common noodle base (11)
# reserves a pot. The recipe is evaluated from selections, never queued for you.
const SERVE=14
const MOTIONS=['top00','top10','top11','top32']
var bowl_focus=-1
var rack=[[],[],[],[]]
var saved_bowls=0
var used_bowls=0
var alternate=0
var passed=0
var ready_serial=0
var counter_notice=''
var notice_left=0.0

func note(message):
 counter_notice=message;notice_left=2.7

func recipe(id):
 var values=[]
 for name in atlas.recipes[atlas.menu[id]]:values.append(DISH.find(name))
 return values

func fits(parts,id):
 var possible=recipe(id)
 for x in parts:
  if x not in possible:return false
 return true

func finished_as(t):
 # Onion by itself is a complete plain bowl, but also a valid first step
 # toward beef noodles. Do not close an in-progress matching order early.
 if fits(t.chosen,t.bowl) and t.chosen.size()<recipe(t.bowl).size():return -1
 for id in 4:
  if t.chosen.size()==recipe(id).size() and fits(t.chosen,id):return id
 return -1

func can_add(t,item):
 if item in t.chosen:return false
 for id in 4:
  if fits(t.chosen+[item],id):return true
 return false

func bases():
 var a=seats.filter(func(t):return t!=null and t.state=='order' and t.phase in ['lifting','season','needs_cut'])
 a.sort_custom(func(x,y):return x.scooped_at<y.scooped_at)
 return a

func current_bowl():
 var a=bases()
 if a.is_empty():return null
 for t in a:
  if t.token==bowl_focus:return t
 return a.front()

func switch_bowl():
 var a=bases()
 if a.size()<2:return
 var ix=a.find(current_bowl());bowl_focus=a[(ix+1)%a.size()].token
 clear_text();fx.emit('clink');notice_left=0

func waiting_base():
 if not pots.has(null):return null
 # The first bowl is known at opening. No need to wait for the walk-in.
 for guest in seats:
  if guest!=null and guest.id==0 and guest.state in ['enter','sit'] and guest.need.any(func(n):return n<4):return guest
 var target=null
 for id in 4:
  var t=wanted(id)
  if t==null:continue
  if prefix!='' and typed_for.get(BASE)==t.token:return t
  if target==null or t.left<target.left:target=t
 return target

func portion(t,item):
 var command=step('加'+DISH[item],'top',MOTIONS[item],item)
 var dish=finished_as(t)
 if dish>=0:
  command.finish=dish;t.phase='garnishing';bowl_focus=-1
 else:t.phase='season'
 enqueue(t,[command])

func choose_ingredient(t,item):
 bowl_focus=t.token;t.chosen.append(item)
 if item==3:
  t.phase='needs_cut';note('牛肉要先切，敲砧板上的字。')
 else:portion(t,item)
 if not fits(t.chosen,t.bowl) and finished_as(t)<0:
  note('这碗换个口味，配齐后留作备货。' if item!=3 else '先切肉，配好的新口味可备货。')

func use_bowl(t,id):
 var half=rack[id].pop_front()
 t.need.erase(id);t.done.append(id);t.from_rack=true
 if half:t.amount-=roundi(cfg.price[id]*.5)
 t.borrowed_half=half
 note(NUM[t.i]+'桌取用备好的'+atlas.menu[id]);fx.emit('clink')

func store_bowl(id,half):
 rack[id].append(half);saved_bowls+=1
 var receiver=wanted(id)
 if receiver!=null:
  use_bowl(receiver,id);settle(receiver)
 else:note(atlas.menu[id]+'已放到备面架。')

func finish_bowl(t,dish):
 var original=t.bowl
 remove_ticket(t,original)
 t.phase='';t.noodle=-1;t.chosen.clear();t.added.clear()
 if dish==original:
  t.done.append(original);t.borrowed_half=t.late
 else:
  alternate+=1
  if t.late:t.amount+=roundi(cfg.price[original]*.5)
  t.need.push_front(original);t.bowl=-1
  store_bowl(dish,t.late)
  if not rack[original].is_empty():use_bowl(t,original)
  else:note('已备好'+atlas.menu[dish]+'，'+NUM[t.i]+'桌还要重做。' if not rack[dish].is_empty() else '已转给点这碗的客人，'+NUM[t.i]+'桌还要重做。')
 t.late=false
 settle(t)

func dispatch_target():
 var first=null
 for t in seats:
  if t==null or t.state!='dispatch':continue
  if first==null or first.ready_no>t.ready_no:first=t
 return first

# A table can take the serve word when all its manual inputs are in.
# Only settle() is allowed to release a reserved delivery to the runner.
func needs_plate_input(t):
 if t in sliced or (t.linked>0 and awaiting_plate(t)):return true
 for j in jobs:
  if j.c.kind!='carve' or j.t.get('plating',false):continue
  if j.t==t or (j.t.i<0 and shelf[j.t.slot].owner==t):return true
 return false

func can_reserve_serve(t):
 if t.state=='dispatch':return true
 if t.state!='order' or t.get('serve_queued',false) or not t.need.is_empty():return false
 if t.phase!='' and (t.phase!='garnishing' or finished_as(t)!=t.bowl):return false
 return not needs_plate_input(t)

func serve_target():
 var first=dispatch_target()
 for t in seats:
  if t==null or not can_reserve_serve(t):continue
  if prefix!='' and typed_for.get(SERVE)==t.token:return t
  if first==null or (first.state!='dispatch' and t.id<first.id):first=t
 return first

func dispatch(t):
 assert(t.state=='dispatch' and t.items.size()==t.done.size())
 t.state='delivery';passed+=1
 enqueue(t,[step('取餐','take'),step('送餐','serve')])

func heat_tick(t,dt):
 if t.get('scoop_wait',0.0)>0:
  t.scoop_wait=maxf(0,t.scoop_wait-dt)
  if t.scoop_wait==0:fx.emit('bell')
 if t.phase=='boiling':
  t.cooking=maxf(0,t.cooking-dt)
  if t.cooking<=0:
   t.phase='ready';t.fresh=cfg.fresh;t.ready_at=now;fx.emit('bell')
   if t.id==0:say('面好啦！敲锅边亮起的词，别让它坨了。',3.0)
 elif t.phase=='ready':
  t.fresh=maxf(0,t.fresh-dt)
  if t.fresh<=0:
   t.phase='late';t.late=true;soggy+=1;fx.emit('miss')
   t.amount-=roundi(cfg.price[t.bowl]*.5)
   say(NUM[t.i]+'桌的面坨了，面半价，还能捞。',2.8)

func action_target(verb):
 if verb==SERVE:return serve_target()
 if verb==BASE:return waiting_base()
 if verb==CUT:
  var t=current_bowl()
  return t if t!=null and t.phase=='needs_cut' else null
 if verb==PLATE:
  if not sliced.is_empty():return sliced.front()
  for j in jobs:
   if j.c.kind=='carve' and not j.t.get('plating',false):return j.t
  return null
 var best_t=null
 for t in seats:
  if t==null or t.state!='order':continue
  if verb==SCOOP and t.phase not in ['ready','late'] and not (t.phase=='boiling' and t.cooking<=SCOOP_LEAD):continue
  # A portion with time left can still be saved. Never switch mid-word.
  if prefix!='' and typed_for.get(verb)==t.token:return t
  if best_t==null:best_t=t;continue
  if verb==SCOOP and t.phase!=best_t.phase:
   if ['ready','late','boiling'].find(t.phase)<['ready','late','boiling'].find(best_t.phase):best_t=t
  elif t.ready_at<best_t.ready_at:best_t=t
 return best_t

func work(c):
 var t=c.t
 match c.id:
  SCOOP:
   # Accepting the keystroke claims this portion: walking time cannot overcook it.
   t.scoop_wait=t.cooking;t.cooking=0;t.scooped_at=now
   t.phase='lifting';enqueue(t,[step('捞面','scoop','scoop',t.bowl)])
  CUT:
   enqueue(t,[step('切肉','cut','cut0')]);portion(t,3)
  SERVE:
   if t.state=='dispatch':dispatch(t)
   else:
    t.serve_queued=true
    note(NUM[t.i]+'桌已记下，菜齐就送。')
  PLATE:
   if t in sliced:sliced.erase(t)
   else:t.plating=true
   enqueue(t,[step('装碟','dish','cut0',9)])

func remove_ticket(t,id):
 for k in tickets.size():
  var z=tickets[k]
  if z.i==t.i and z.id==id and z.owner==t.token:
   tickets.remove_at(k);return
 assert(false,'no matching food reservation')

func awaiting_plate(t):
 for prep in sliced:
  if prep.i<0 and shelf[prep.slot].owner==t:return true
 return false

func release_kitchen(t):
 # Unclaimed slices go back to the prep board when their intended guest leaves.
 for e in shelf:
  if e!=null and e.owner==t:e.owner=null
 t.linked=0
 if t.slot_in_pot>=0:pots[t.slot_in_pot]=null;t.slot_in_pot=-1
 if t in sliced:sliced.erase(t)
 tickets=tickets.filter(func(z):return z.owner!=t.token)
 t.phase='';t.cooking=0

func step(label,kind,anim='',item=-1):
 return {'label':label,'kind':kind,'anim':anim,'item':item}

func enqueue(t,steps,front=false):
 t.pending+=steps.size()
 for n in steps.size():
  var action=steps[steps.size()-n-1 if front else n]
  var j={'t':t,'c':action,'stage':'new','time':0.0}
  if front:jobs.push_front(j)
  else:jobs.append(j)

func settle(t):
 if t.state=='order' and t.pending==0 and t.need.is_empty() and t.linked==0 and t.phase=='' and t not in sliced:
  assert(t.done.size()==t.items.size())
  ready_serial+=1;t.ready_no=ready_serial;change(t,'dispatch')
  if t.get('serve_queued',false):dispatch(t)
  else:fx.emit('bell')

func use_slot(k,t):
 var entry=shelf[k];var id=entry.item
 assert(t.state=='order' and id not in t.done and entry.ready)
 shelf[k]=null;t.done.append(id);t.from_stock.append(id)
 t.bubble='备好啦';t.bubble_t=1.35;fx.emit('clink')
 used_notice=2.0;say(NUM[t.i]+'桌用备货：'+'、'.join(t.from_stock.map(func(d):return atlas.menu[d])),2.0)

func supply(t):
 for id in t.need.duplicate():
  if id<4 and not rack[id].is_empty():use_bowl(t,id)
 # Reserve finished plates first, then claim outstanding prep exactly once.
 for ready in [true,false]:
  for k in shelf.size():
   var e=shelf[k]
   if e==null or e.ready!=ready or e.owner!=null or e.item not in t.need:continue
   t.need.erase(e.item)
   if ready:use_slot(k,t)
   else:e.owner=t;t.linked+=1
 settle(t)

func wanted(id):
 var best_t=null
 for t in seats:
  if t==null or t.state!='order' or id not in t.need:continue
  if prefix!='' and typed_for.get(id)==t.token:return t
  if best_t==null or t.left<best_t.left:best_t=t
 return best_t

func choices(visible=false):
 var result=[]
 var bowl=current_bowl()
 for id in 15:
  var t=bowl if id<4 else (action_target(id) if id>=10 else wanted(id))
  if id<4 and (t==null or t.phase not in ['lifting','season'] or not can_add(t,id)):continue
  if id>=10 and t==null:continue
  if t==null and closed and not (prefix!='' and typed_for.get(id)==-1):continue
  var code=words.code[id]
  var enabled=t!=null or shelf.has(null)
  var target=-1 if t==null else t.token
  if prefix!='' and not visible:
   enabled=enabled and code.begins_with(prefix) and typed_for.has(id) and (typed_for[id]==-1 or typed_for[id]==target)
  result.append({'id':id,'code':code,'target':target,'t':t,'enabled':enabled,'prep':t==null})
 return result

func options():
 var out=choices().filter(func(c):return c.enabled)
 out.sort_custom(func(a,b):
  if a.id>=10 or b.id>=10:
   var rank=[SCOOP,CUT,PLATE,SERVE,BASE]
   if a.id<10 or b.id<10:return a.id>=10
   return rank.find(a.id)<rank.find(b.id)
  if a.prep!=b.prep:return not a.prep
  if a.prep:return a.id>b.id
  if a.id<4 or b.id<4:return a.id<b.id
  if a.t==b.t:return a.t.need.find(a.id)<a.t.need.find(b.id)
  return a.t.left<b.t.left)
 return out

func clear_text():
 prefix='';typed_for.clear()

func order_item(option):
 var t=option.t;var id=option.id
 if id<4:
  choose_ingredient(t,id);pop=0;return
 if id==BASE:
  id=t.need.filter(func(n):return n<4).front()
 elif id>=10:
  work(option);pop=0;return
 if t==null:
  var pos=shelf.find(null)
  assert(pos>=0 and id>=4)
  shelf[pos]={'item':id,'ready':false,'owner':null}
  t={'id':-1,'token':-2-typed_count,'i':-1,'slot':pos,'pending':0,'done':[],'state':'stock'}
 else:
  t.need.erase(id)
  if id<4:
   t.chosen.clear();t.added.clear();t.late=false
   t.bowl=id;t.phase='waiting';t.slot_in_pot=pots.find(null);pots[t.slot_in_pot]=t
  if not started:say('可以接着打字，店员会按顺序做。',3)
  started=true
 tickets.append({'i':t.i,'id':id,'owner':t.token})
 last_item=id;last_table=t.i;pop=.3
 enqueue(t,actions(id))

func letter(ch):
 if mode!='play':return
 if chasing():chase_key(ch);return
 var a=options()
 if a.is_empty():return
 var cand=prefix+ch
 var matches=a.filter(func(c):return c.code.begins_with(cand))
 if matches.is_empty():
  # A full rack must not penalize an attempted prep key.
  for c in choices():
   if not c.enabled and c.prep and c.code.begins_with(cand) and shelf.find(null)<0:
    say('备货已满，先做客人点的菜。',1.3);return
  errors+=1;wrong=.28;combo=0;fx.emit('miss');return
 if prefix=='':
  for c in a:typed_for[c.id]=c.target
 hits+=1;prefix=cand;wrong=0;pulse=.16;fx.emit('key')
 for c in matches:
  if c.code==prefix:
   typed_count+=1;combo+=1;best=maxi(combo,best);clear_text();order_item(c);words.advance(c.id);fx.emit('word');return

func change(t,state):
 t.state=state;t.clock=0.0
 if state=='leave':
  t.path=guest_path(t.i);t.path.reverse();t.path.pop_front();t.path.append(GATE)
 if state=='dirty':enqueue(t,[step('收桌','wipe')])
 if state=='bill':enqueue(t,[step('收钱','bill')])
 if state=='order':supply(t)

func tick(dt):
 if mode=='story':
  # The clock animates this scene only. Advancing requires a key press.
  intro_age+=dt
  return
 if mode!='play':return
 bloom_t=maxf(0,bloom_t-dt)
 if chase!=null:pursuit(dt);return
 face_time=maxf(0,face_time-dt);announce_time=maxf(0,announce_time-dt)
 notice_left=maxf(0,notice_left-dt)
 now+=dt;used_notice-=dt;wrong=maxf(0,wrong-dt);tip_time-=dt;card_t-=dt
 if started:elapsed+=dt
 if not closed and elapsed>=cfg.duration:
  closed=true;say('打烊了，招待完堂里的客人再走。',4);fx.emit('timeout')
 if cursor<cfg.orders.size():arrive()
 elif not closed:
  closed=true;say('最后一位客人到了，不用再备货。',4)
 for t in seats:
  if t!=null:tick_guest(t,dt)
  if chase!=null:return
 pulse=maxf(0,pulse-dt);pop=maxf(0,pop-dt)
 tick_runner(dt)
 if prefix!='' and options().is_empty():clear_text()
 if closed and seats.count(null)==4 and jobs.is_empty() and card_t<=0:
  # Unclaimed sliced prep at closing is never counted as a sale.
  for spare in sliced:
   assert(spare.state=='stock' and shelf[spare.slot].owner==null)
   shelf[spare.slot]=null;remove_ticket(spare,9)
  sliced.clear();finish()

func tick_guest(t,dt):
 t.clock+=dt;t.bubble_t-=dt
 heat_tick(t,dt)
 match t.state:
  'enter','leave':
   var p=t.path[0];t.flip=p.x>t.pos.x
   t.pos=t.pos.move_toward(p,dt*248)
   if t.pos==p:t.path.pop_front()
   if t.path.is_empty():
    if t.state=='enter':change(t,'sit')
    elif paid.has(t.id):change(t,'dirty')
    else:seats[t.i]=null
  'sit':
   if t.clock>.55:
    face_id=t.id;face_time=3.0;change(t,'order');fx.emit('message')
    if t.id==5:
     card=true;card_t=5.0;fx.emit('pop')
  'order':
   var needs_plate=t.linked>0 and awaiting_plate(t)
   var needs_input=not t.need.is_empty() or t.phase!='' or t in sliced or needs_plate
   if started and not t.get('serve_queued',false) and t.pending==0 and (t.linked==0 or needs_plate) and t.phase not in ['waiting','boiling'] and needs_input:
    t.left-=dt
    if t.left<=0:
     missed+=1;combo=0;release_kitchen(t);change(t,'leave');t.need.clear();t.noodle=-1
     for item in t.done:
      if item<4:
       store_bowl(item,t.borrowed_half);continue
      if shelf.has(null):
       shelf[shelf.find(null)]={'item':item,'ready':true,'owner':null}
       if item not in t.from_stock:returned+=1
      elif item in t.from_stock:discarded+=1
     t.done.clear()
     fx.emit('leave');say(NUM[t.i]+'桌等不及了，没收钱。')
  'eat':
   if t.clock>=cfg.eat:
    if t.id==runaway:flee(t)
    else:change(t,'bill')

func begin(j):
 var c=j.c;var t=j.t
 var dest=PASS if t.i<0 else DEST[t.i]
 if c.anim!='':
  j.reel=atlas.clips[role+c.anim]
  if c.kind=='carve':j.reel=j.reel.slice(0,31)
  if c.kind=='dish' and c.item==9:j.reel=j.reel.slice(31)
  var f=j.reel[0][0];dest=Vector2(f[0],f[1])
 elif c.kind=='take':dest=PASS
 j.path=route(runner,dest) if runner.distance_to(dest)>1 else []
 j.stage='walk';j.time=0.0

func tick_runner(dt):
 clip=[];on_way=false;motion='idle';back=false;plate=[];progress=0.0
 if hold>=0:plate=seats[hold].items;motion='carry'
 frame=int(now*5)%8
 if jobs.is_empty():return
 var j=jobs[0];var t=j.t;var c=j.c

 if c.kind=='scoop' and t.scoop_wait>0:return
 if j.stage=='new':begin(j)
 if j.stage=='walk' or j.stage=='pass':
  if j.stage=='pass':plate=[j.food] if c.has('finish') and j.food!=t.bowl else t.done+[j.food]
  if not j.path.is_empty():
   var p=j.path[0];var diff=p-runner
   if absf(diff.x)>1:facing=diff.x>0
   back=diff.y< -absf(diff.x)*.38
   var last=runner;runner=runner.move_toward(p,dt*speed);walked+=last.distance_to(runner)
   motion=('back' if back else 'walk') if plate.is_empty() else 'carry';frame=int(walked/27)%8;on_way=true
   if runner==p:j.path.pop_front()
   return
  if j.stage=='pass':complete(j);return
  j.stage='action';j.time=0.0;j.k=0;facing=c.kind!='take'
  if c.kind in ['cut','carve']:
   slice_length=0.0
   for f in j.reel:slice_length+=f[1]*.001/1.65
   slice_clock=slice_length
  if c.kind=='take':fx.emit('clink')
  if c.kind=='wipe':fx.emit('toss')
 if c.anim!='':
  var cutting=c.kind in ['cut','carve']
  if cutting:slice_clock=maxf(0,slice_clock-dt)
  j.time+=dt*(1.65 if cutting else 3.65 if c.anim.begins_with('cut') or c.anim.begins_with('cake') else 2.55)
  while j.k<j.reel.size() and j.time>=j.reel[j.k][1]*.001:
   j.time-=j.reel[j.k][1]*.001;j.k+=1
   if cutting and j.k in [11,17,23,29]:fx.emit('toss')
  if j.k<j.reel.size():
   clip=j.reel[j.k];runner=Vector2(clip[0][0],clip[0][1]);motion='clip';return
  if c.kind=='dish' or c.has('finish'):
   j.stage='pass';j.food=c.get('finish',c.item);j.path=route(runner,PASS);return
 else:
  j.time+=dt
  progress=minf(1.0,j.time/({'wipe':.59,'bill':.32,'take':.31,'serve':.56}[c.kind]))
  frame=mini(7,int(progress*8));motion='wipe' if c.kind=='wipe' else 'serve'
  if progress<1:return
 complete(j)

func complete(j):
 var c=j.c;var t=j.t
 assert((t.i<0 or t==seats[t.i]) and t.pending>0)
 audit.append([t.id,c.kind,c.label]);t.pending-=1
 match c.kind:
  'boil':
   t.cooking=cfg.cook[t.bowl];t.phase='boiling';fx.emit('pop')
   if first_boil:
    say('等水开时，敲暗签可以提前备货。',4);first_boil=false
  'scoop':
   pots[t.slot_in_pot]=null;t.slot_in_pot=-1;t.noodle=c.item;fx.emit('clink')
   # An already typed topping or cut must not be reset by this animation.
   if t.phase=='lifting':t.phase='season'
   if t.id==0 and t.chosen.is_empty():say('看客人碗里的浇头，自己选料。',3.5)
  'carve':
   slice_clock=0;fx.emit('clink')
   if not t.get('plating',false):sliced.append(t)
  'cut':slice_clock=0;fx.emit('clink')
  'top':
   t.added.append(c.item)
   fx.emit('clink')
  'dish':t.done.append(c.item)
  'take':
   assert(t.state=='delivery' and t.done.size()==t.items.size() and hold<0);hold=t.i;fx.emit('clink')
  'serve':
   if t.from_rack:used_bowls+=1
   assert(t.i==hold);hold=-1;stocked+=t.from_stock.size();change(t,'eat');t.bubble='多谢！';t.bubble_t=1.2;fx.emit('clink')
  'bill':
   assert(not paid.has(t.id));earn(t);change(t,'leave')
   events.append([DEST[t.i],'+ %.1f 元'%(t.amount*.1),now])
  'wipe':seats[t.i]=null;cleaned+=1;fx.emit('toss')
 jobs.pop_front();plate=[];motion='idle';progress=0
 if c.has('finish'):finish_bowl(t,c.finish)
 elif c.kind=='dish':
  remove_ticket(t,c.item)
  if t.i<0:
   var e=shelf[t.slot];e.ready=true;prepared+=1;fx.emit('toss')
   if e.owner!=null:
    var guest=e.owner;guest.linked-=1;use_slot(t.slot,guest);settle(guest)
   elif used_notice<=0:say(atlas.menu[e.item]+'  已放进备货格',1.6)
  else:settle(t)

func finish():
 var share=roundi(sales*cfg.share);var stars=0
 for s in cfg.stars:
  if sales>=s:stars+=1
 summary={'day':5,'served':served,'missed':missed,'sales_jiao':sales,'wage_jiao':int(cfg.wage),'share_jiao':share,'total_jiao':int(cfg.wage)+share,'accuracy':float(hits)/maxi(1,hits+errors),'max_combo':best,'stars':stars,'stocked':stocked,'prepared':prepared,'words':typed_count,'soggy':soggy,'caught':caught,'escaped':escaped,'lost_jiao':escape_loss,'passed':passed,'used_bowls':used_bowls,'alternate':alternate}
 mode='result';fx.emit('result')
