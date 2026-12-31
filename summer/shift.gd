extends RefCounted
## Deterministic shift clock; arrivals, commitments and stock are distinct. No global ledger.
const WORDS=preload("res://summer/words.json")
const LANES=[Vector2(420,231),Vector2(364,255),Vector2(309,279),Vector2(254,303),Vector2(140,320)]
const DOOR=Vector2(569,161)
const HOME=Vector2(308,190)
const CORNER=Vector2(126,268)
const CRATE=Vector2(113,282)
# Jaw of the opener fixed just above the right lip of the red crate. The clerk stands at CRATE.
const OPENER=Vector2(92,246)
const STAND={"candy":124.,"latiao":179.,"peng":250.,"gan":309.,"tang":367.,"bing":411.,"soda":113.,"qizi":113.,"empty":113.}
const PRICES={"noodle":35,"sausage":15,"candy":5,"latiao":10,"peng":15,"gan":15,"tang":25,"bing":15,"soda":20}
const CATS=["candy","latiao","peng","gan","tang","bing"]
const SPECIAL={"noodle":["泡面",""],"signal":["手势",""],"english":["糖","candy"],"sausage":["烤肠",""],"soda":["汽水","qishui"],"qizi":["起子","qizi"],"empty":["回收","huishou"]}
const LENGTH=150.
# Only a completed path can start the short pause. Waypoints never open an order.
const SETTLE50=0.16
const STORY=[[7,"bing","ice",4],[24,"soda","bottle",3],[44,"gan","card",1],[96,"soda","",7],[124,"soda","",5]]
var schedule=STORY
var second:=false
func lesson_active() -> bool:return false
func draw_stop(_kid:Dictionary) -> void:pass
var third:=false
const MEAL_TIME=6.5
func extra_action(_k:Dictionary) -> bool:return false
func arrived(_k:Dictionary) -> void:pass
func sold(_k:Dictionary) -> void:pass
func claim_draw() -> void:pass
var stove
var host
var t:=0.0
var kid_id:=0
var kids:Array=[]
var queue:Array=[]
var work:Dictionary={}
var route:Array=[]
var foot:=HOME
var facing:=false
var stride:=0.0
var held:=""
var motion:=""
var phase_time:=0.
var served:=0
var missed:=0
var sales:=0
var returns:=0
const WINDOW56:=15.0
const BOOK:=0
const SHOES:=1
const BASKET:=2
const RADIO:=3
var perks:Array=[]
var due:Array[float]=[]
var booked_bottles:=0
var lost:=0
var final_pickup:=false
var empties:int:
	get:return due.size()+booked_bottles
var empty_booked:bool:
	get:return booked_bottles>0
var reader:=-1
var book_time:=0.
var book_cooldown:=0.
var max_combo:=0
var combo:=0
var hits:=0
var errors:=0

var typed:=""
var selected:=-1
var next_story:=0
var next_spawn:=13.
var opening:=true
var friend:=false
var card:=false
var late_friend:=false
var closed:=false
var soft_stop:=false
var pending_dialog:Array=[]
var rng=RandomNumberGenerator.new()
var stock=preload("res://summer/stock.gd").new()
var checkout=preload("res://summer/checkout.gd").new()
var pacing=preload("res://summer/pacing.gd").new()
var peak:=0

var last_chime:=-1
var ledger:Dictionary={}

func shift_length() -> float:
	return pacing.cfg().营业总时长_秒 if not second else LENGTH

func setup(owner,seed_value:int) -> void:
	host=owner
	rng.seed=seed_value
	checkout.reset()
	pacing.reset(owner.get_parent().get("节奏配置") if owner.get_parent() else null)
	stock.setup(WORDS.data,seed_value,not second)
	spawn(1,"latiao","first",2)

func free_lanes() -> Array:
	var slots=[0,1,2,3]
	for k in kids:
		if k.phase not in ["out","eating","draw_wait"]:slots.erase(k.lane)
	return slots

func lane_for_soda() -> bool:
	for k in kids:
		if k.lane==4 and k.phase!="out":return false
	return true

func spawn(slot:int,cat:String,story:String,sprite:int) -> void:
	kid_id+=1
	var word:Array=SPECIAL[cat] if SPECIAL.has(cat) else stock.shelf[cat]
	var patience=25. if t<90 else 20.
	if cat=="sausage":patience=42.
	if story!="":patience=48.
	if not second:patience*=pacing.cfg().顾客耐心倍率
	var path=[Vector2(511,195)]
	if slot==4:path.append_array([Vector2(290,310),Vector2(188,327)])
	elif slot>0:path.append(LANES[slot]+Vector2(16,10))
	path.append(LANES[slot])
	var k={"id":kid_id,"lane":slot,"cat":cat,"name":word[0],"key":word[1],"who":sprite,"phase":"enter","story":story,"pos":DOOR,"path":path,"pat":patience,"limit":patience,"reserved":false,"age":0.,"step":0.,"paid":false,"drink":0.}
	if opening:
		k.pos=LANES[slot]
		k.path=[]
		k.phase="wait"
	kids.append(k)
	if second and opening:stock.claim(k)
	host.snd.play("door")

# Regular traffic comes in pairs during the two rushes. The lesson, story gates,
# patience, closing time and number of places at the counter are unchanged.
var paired41:=false
func next_gap41() -> float:
	if not second:return pacing.regular_gap(self)
	var normal=4.15 if t<59. else 5.4 if t<100. else 3.35
	if not host.fast41 or t<34. or (t>=59. and t<80.) or host.lesson36.step!="":
		paired41=false
		return normal
	paired41=not paired41
	if t<59.:return 2.15 if paired41 else 4.65
	if t<100.:return 3.10 if paired41 else 4.75
	return 1.65 if paired41 else 3.60

func pace41(k:Dictionary) -> float:
	var pace=94. if k.phase=="out" else 82.
	if host.fast41:
		var rush=(t>=34. and t<59. or t>=100.) and host.lesson36.step==""
		pace=(114. if rush else 108.) if k.phase=="out" else (103. if rush else 96.)
	if k.who==6:pace*=.86 if host.fast41 else .82
	elif k.who==1:pace*=.93
	return pace

func clerk41() -> float:
	var mult:float=1.0 if second else pacing.cfg().主角走速倍率
	return base_speed55()*(1.2 if SHOES in perks else 1.)*mult

func base_speed55() -> float:
	if not host.fast41:return 145. if backlog()>=3 else 128.
	if backlog()>=3:return 165.
	return 148. if backlog()>=2 else 138.

# A scripted visit must never create a second copy of a child who is still
# walking out. Never change a kid's portrait mid-order or reroll their product.
func cast41() -> Array:
	var available=[0,1,2,3,4,5,6,7]
	for kid in kids:available.erase(kid.who)
	for i in range(next_story,schedule.size()):available.erase(schedule[i][3])
	return available

func announce() -> void:
	if next_story<schedule.size():
		var story_at:float=float(schedule[next_story][0])*(shift_length()/LENGTH if not second else 1.0)
		if t>=story_at:
			var task=schedule[next_story]
			var free=free_lanes()
			if second and kids.any(func(other):return other.who==task[3]):return
			if task[1]=="soda" and lane_for_soda():
				spawn(4,task[1],task[2],task[3]);next_story+=1
			elif task[1]!="soda" and not free.is_empty():
				spawn(free[0],task[1],task[2],task[3]);next_story+=1
			return
	if not second and pacing.in_intermission(self):return
	var stop_at:float=140. if second else pacing.cfg().stop_spawn_sec()
	if t<next_spawn or t>stop_at:return
	var free=free_lanes()
	var limit=pacing.regular_limit(self) if not second else (2 if t<33. or (t>59. and t<80.) else (4 if t>103. else 3))
	if 4-free.size()>=limit or (second and t>58. and t<65.):return
	var available=cast41()
	if available.is_empty():return
	var category=CATS[rng.randi_range(0,5)]
	if third and rng.randf()<.18 and t<125.:category="sausage"
	var spr=available[rng.randi_range(0,available.size()-1)]
	spawn(free[rng.randi_range(0,free.size()-1)],category,"",spr)
	next_spawn=t+next_gap41()+rng.randf_range(-.45,.7)

func has_basket() -> bool:return BASKET in perks

func add_bottle() -> void:
	if not host.shop.soda.act("drink"):
		push_error("Bottle not open");return
	due.append(t+WINDOW56)
	host.snd.play("clink")
	host.snd.play("bell")
	if has_basket():host.toast("提篮里有 %d 只空瓶，收摊时一起退。"%due.size())
	elif host.lesson36.finished:host.toast("有空瓶！%d 秒内敲 huishou 回收。"%int(WINDOW56),2.2)

func expire_bottles() -> void:
	if has_basket():return
	while not due.is_empty() and t+0.000001>=due[0]:
		if not host.shop.soda.remove_empty(1,false):push_error("Missing expired bottle");return
		due.pop_front();lost+=1
		host.fly(Vector2(104,292),"空瓶过期")

func reserve_bottles() -> void:
	var count=due.size() if has_basket() else 1
	if has_basket():due.clear()
	else:due.pop_front()
	booked_bottles+=count
	queue.back().bottles=count
	final_pickup=false

func book_tick(dt:float) -> void:
	if not BOOK in perks or opening:return
	book_cooldown-=dt;book_time-=dt
	if book_time<=0 or not orders().any(func(k):return k.id==reader):reader=-1
	if reader!=-1 or book_cooldown>0:return
	var longest=0.
	for k in orders():
		var waited=k.limit-k.pat
		if k.cat not in ["soda","qizi"] and not k.has("read56") and waited>longest and waited>=3.:
			longest=waited;reader=k.id
	if reader!=-1:
		book_time=5.;book_cooldown=12.
		for k in kids:
			if k.id==reader:k.read56=true

func customers(dt:float) -> void:
	book_tick(dt)
	for k in kids.duplicate():
		k.age+=dt
		if k.get("sulk",0.)>0.:
			k.sulk-=dt
			if k.sulk>.94:continue
		if not k.path.is_empty():
			var old:Vector2=k.pos
			var pace=pace41(k)
			# Keep cadence constant towards the back of the shop. Settle only at the final point.
			pace*=clampf(.78+(old.y-152.)*.00185,.84,1.05)
			pace*=lerpf(.62,1.,smoothstep(0.,15.,old.distance_to(k.path.back())))
			k.pos=old.move_toward(k.path[0],dt*pace)
			k.step+=old.distance_to(k.pos)
			if k.pos.distance_to(k.path[0])<.2:
				k.step+=k.pos.distance_to(k.path[0]);k.pos=k.path.pop_front()
			if k.path.is_empty():
				if k.phase=="out":
					if k.has("draw_trip"):
						draw_stop(k)
					elif k.has("seat63"):
						k.phase="eating";k.supper=MEAL_TIME;k.erase("shoe29")
					else:kids.erase(k)
					continue
				k.phase="settling";k.still50=0.
		elif k.phase=="eating":
			k.supper-=dt
			if k.supper<=0.:
				k.erase("seat63");k.finished_meal=true;k.phase="out";k.path=[Vector2(510,209),DOOR]
		elif k.phase=="settling":
			k.still50+=dt
			if k.still50+0.000001<SETTLE50:continue
			# Check the basket now, including stock the player prepared during the walk.
			k.phase="wait"
			if second:stock.claim(k)
			arrived(k)
			if k.story=="ice" and not k.reserved:host.toast("冰柜在门边，试试"+k.name+"！")
			if k.story=="bottle" and not k.reserved and host.lesson36.finished:host.toast("有备好的汽水，敲 qizi 开瓶。" if k.has("tray") else "先拿汽水，再用起子开瓶。可以连着敲。")
			if k.story=="qq":pending_dialog.append("meet")
		elif k.phase=="booked" and k.has("tray") and k.cat!="qizi" and stock.slots[k.tray].ready:
			k.take_left-=dt
			if k.take_left<=0 and stock.consume(k):sell(k,k.cat)
		elif k.phase=="warm_take":
			k.take_left-=dt
			if k.take_left<=0:sell(k,"sausage")
		elif k.phase=="wait" and not k.reserved and not opening:
			if k.id!=reader and (host.lesson36.step not in ["soda","qizi","empty"] or host.lesson36.owner==k.id):k.pat-=dt
			if k.pat<=0:leave(k,false)
		elif k.phase=="pay" and not opening:
			k.pat-=dt*0.75
			if k.pat<=0:leave(k,false)
		elif k.phase=="drink":
			k.drink-=dt
			if k.drink<=0:
				add_bottle();leave(k,true)

func leave(k:Dictionary,paid:bool) -> void:
	if k.phase=="out":return
	if not paid:
		if second:stock.release(k)
		if k.cat=="qizi" and host.shop.soda.hand==1:
			host.shop.soda.hand=0
			host.shop.soda.full+=1
			host.shop.soda.display()
			if held=="soda":held=""
		k.sulk=1.4;missed+=1;combo=0;host.snd.play("leave")
		if k.story=="card" and not card:card=true;pending_dialog.append("late3" if third else ("late2" if second else "card_late"))
		if k.story=="qq" and not friend:friend=true;late_friend=true;pending_dialog.append("qq_late")
	if selected==k.id:selected=-1
	k.phase="out";k.path=[]
	if k.lane==4:k.path.append(Vector2(198,330))
	else:k.path.append(k.pos+Vector2(24,10))
	k.path.append_array([Vector2(510,209),DOOR])

func orders() -> Array:
	var out=[]
	for k in kids:
		if k.phase=="wait" and k.path.is_empty() and not k.reserved:out.append(k)
	out.sort_custom(func(a,b):return a.pat<b.pat if a.pat!=b.pat else a.id<b.id)
	return out

func choices(prefix:String="") -> Array:
	var list=[];var offered={}
	for k in orders():
		if k.cat in ["noodle","sausage"]:continue
		if k.cat=="signal" or offered.has(k.cat):continue
		offered[k.cat]=true
		if k.key.begins_with(prefix):list.append(k)
	if not due.is_empty() and (not has_basket() or final_pickup) and "huishou".begins_with(prefix):
		list.append({"id":-2,"cat":"empty","name":"回收","key":"huishou","lane":5})
	# 首日只有已站稳的真实订单和到期可退的空瓶；后续营业日仍允许备货。
	if not second or soft_stop:return list
	for i in 7:
		var cat:String=CATS[i] if i<6 else "soda"
		if offered.has(cat):continue
		if cat=="soda" and (offered.has("qizi") or kids.any(func(k):return k.lane==4 and k.phase not in ["enter","settling","out"]) or stock.slots.any(func(v):return v.get("cat")=="soda")):continue
		var word:Array=stock.shelf[cat] if i<6 else SPECIAL[cat]
		if word[1].begins_with(prefix):list.append({"id":-10-i,"cat":cat,"name":word[0],"key":word[1],"lane":6+i,"prep":true})
	return list

func rotate(cat:String) -> void:
	# 同类顾客共用一张签。只要还有人拿着这张订单，就不能替他换成另一个包装。
	if not second and kids.any(func(k):return k.cat==cat and not k.reserved and k.phase not in ["out","drink"]):return
	stock.rotate(cat,WORDS.data)
	for k in kids:
		if k.cat==cat and not k.reserved:
			k.name=stock.shelf[cat][0];k.key=stock.shelf[cat][1]

func focus_item() -> Dictionary:
	var candidates=choices(typed)
	for k in candidates:
		if k.id==selected:return k
	return {} if candidates.is_empty() else candidates[0]

func cycle() -> void:
	var items=choices(typed)
	if items.is_empty():return
	var target=focus_item()
	for i in items.size():
		if items[i].id==target.id:selected=items[(i+1)%items.size()].id;return

func backlog() -> int:
	return queue.size()+int(not work.is_empty())

func letter(ch:String) -> void:
	if backlog()>=4 and not lesson_active():
		if host.audio20.modern:host.audio20.blocked()
		host.toast("手里有四件事，等一下再敲。",.72);return
	var text=typed+ch
	var found=choices(text)
	if found.is_empty():
		if second and typed=="" and ch=="q" and stock.slots.any(func(slot):return slot.get("cat")=="soda"):
			if host.audio20.modern:host.audio20.blocked()
			host.toast("汽水已备一瓶，有人要再开瓶。",1.2);return
		if choices().is_empty():return
		host.feedback.key(ch,true,{})
		errors+=1;host.error_age=.18
		combo=0
		if host.audio20.modern:host.audio20.miss()
		else:host.snd.play("miss")
		return
	typed=text
	var target=focus_item()
	for cand in found:
		if cand.key==typed:target=cand;break
	selected=target.id
	host.error_age=0.
	if target.get("prep",false) and not target.has("cook") and target.key==typed and stock.free_slot()<0:
		if host.audio20.modern:host.audio20.blocked()
		host.feedback.key(ch,true,{});host.toast("备货筐已满，先接亮签的单。",1.4);typed="";selected=-1;return
	hits+=1
	if host.audio20.modern:host.audio20.accepted(found,typed.length(),combo)
	else:host.snd.key()
	host.feedback.key(ch,false,{"id":target.id,"cat":target.cat,"key":target.key,"name":target.name} if target.key==typed else {})
	if target.key!=typed:return
	var cat=target.cat
	if target.has("cook"):stove.accept(self,target)
	elif extra_action(target):pass
	elif cat=="draw":claim_draw()
	elif target.get("prep",false):
		queue.append({"k":target,"action":cat,"slot":stock.reserve(cat)})
	else:
		queue.append({"k":target,"action":target.get("item",cat)})
		if cat=="empty":reserve_bottles()
		elif cat=="soda":target.cat="qizi";target.key="qizi";target.name="起子";target.pat=32.;target.limit=32.
		else:
			target.reserved=true
			if target.phase=="wait":target.phase="booked"
		if target.get("story","") in ["first","grill"]:opening=false
	if cat in CATS:rotate(cat)
	typed="";selected=-1;combo+=1;max_combo=maxi(combo,max_combo);peak=maxi(peak,backlog())
	if not host.audio20.modern:host.snd.word_done(combo)

func lane(x:float) -> Vector2:
	return Vector2(x,143.88+(416.-x)*3./7.).round()

func go(p:Vector2) -> void:
	route=[]
	if p==foot:return
	if foot==CRATE and p!=CRATE:route.append(CORNER)
	if p==CRATE and foot!=CRATE:route.append(CORNER)
	route.append(p)
	# Face the first segment immediately, including the pickup-to-carry frame.
	if absf(route[0].x-foot.x)>.1:facing=route[0].x>foot.x

func tasks(dt:float) -> void:
	if work.is_empty():
		if queue.is_empty():return
		# Direct orders outrank unclaimed prep. A staged opener must wait for its bottle.
		var index=0
		for j in queue.size():
			var task=queue[j]
			if task.has("slot"):
				if stock.slots[task.slot].owner!=-1:index=j;break
				continue
			if task.action=="qizi" and task.k.has("tray") and not stock.slots[task.k.tray].ready:continue
			index=j;break
		work=queue.pop_at(index);motion="walk";phase_time=0.
		var cat=work.action
		if cat=="qizi" and work.k.has("tray"):go(lane(stock.PLACES[work.k.tray].x-12))
		elif cat=="qizi":
			if host.shop.soda.hand==1:held="soda"
			go(CRATE)
		elif cat in ["soda","empty"]:go(CRATE)
		elif cat=="bing":go(Vector2(411,152))
		elif cat=="sausage":go(Vector2(202,240))
		elif cat=="noodle":go(Vector2(150,285))
		else:go(host.pickup_point(cat))
	var k=work.k
	var cat=work.action
	if not work.has("cook") and not work.has("slot") and k.id!=-2 and (not kids.has(k) or k.phase=="out"):
		work={};route=[];motion="";held="";return
	if not route.is_empty():
		var old=foot
		var speed=clerk41()
		var settle=lerpf(.68,1.,smoothstep(0.,16.,foot.distance_to(route.back())))
		foot=foot.move_toward(route[0],dt*speed*settle);stride+=foot.distance_to(old)
		if absf(foot.x-old.x)>.1:facing=foot.x>old.x
		if foot.distance_to(route[0])<.2:
			stride+=foot.distance_to(route[0]);foot=route.pop_front()
		return
	if motion=="walk":
		motion="pickup";phase_time=.23;facing=cat in ["bing","sausage","noodle"] or (cat=="qizi" and k.has("tray")) or (cat=="candy" and host.pull_point.x>foot.x)
		if cat=="bing":host.shop.base.box.slide(4);phase_time=.36
		return
	phase_time-=dt
	if phase_time>0:return
	if motion=="pickup":
		if work.has("cook") and not stove.process_job(self,work):finish_work();return
		if cat=="empty":
			var count=int(work.bottles)
			if host.shop.soda.remove_empty(count,true):
				host.fly(CRATE-Vector2(8,57),"+%d角"%count);returns+=count;host.snd.play("clink")
			else:push_error("Missing reserved bottle")
			booked_bottles-=count;finish_work(true);return
		if cat=="soda":
			if host.shop.soda.full<=0:host.shop.soda.act("refill")
			if work.has("slot"):
				host.shop.soda.act("stage");held="soda";motion="carry";go(lane(stock.PLACES[work.slot].x-12));return
			host.shop.soda.act("qishui");held="soda";host.snd.play("clink");finish_work(true);return
		if cat=="qizi":
			if k.has("tray"):
				if not stock.consume(k):push_error("Missing staged soda");return
				host.shop.soda.act("unstage");held="soda";go(CRATE);motion="walk";return
			host.shop.soda.act("qizi");host.snd.play("pop")
		if cat=="bing":
			var fridge=host.shop.base.box
			if fridge.count[0]==0:fridge.refill()
			fridge.take_one();fridge.slide(0)
		if cat not in ["qizi","bing"]:host.pick(cat)
		if host.audio20.modern and cat in CATS:host.audio20.cue("wrap",true)
		held="soda" if cat=="qizi" else cat
		motion="carry"
		if work.has("slot"):go(lane(stock.PLACES[work.slot].x-12))
		elif cat!="qizi":go(lane(clampf(k.pos.x-33 if k.phase!="enter" else LANES[k.lane].x-33,160.,386.)))
		return
	if motion=="place":
		stock.place(work.slot)
		if host.audio20.modern:host.audio20.put(cat)
		else:host.snd.play("pop")
		finish_work();return
	if motion=="carry":
		if work.has("slot"):motion="place";phase_time=.22;facing=true;return
		if k.phase=="enter":return
		motion="pass";phase_time=.27;facing=true;host.snd.play("toss");return
	if motion=="pass":
		checkout.begin_pay(self,k,held);finish_work()

func sell(k:Dictionary,product:String) -> void:
	if k.paid:return
	var price=25 if k.get("soggy",false) else PRICES[product]
	sales+=price;served+=1;k.paid=true;k.product=product
	host.cash.accept(host,k.pos,price)
	if product=="soda":k.phase="drink";k.drink=2.4
	else:leave(k,true)
	sold(k)
	if k.story=="card":card=true;pending_dialog.append("card3" if third else ("card2" if second else "card"))
	if k.story=="qq":friend=true;pending_dialog.append("qq")

func finish_work(keep:=false) -> void:
	if not keep:held=""
	work={};motion="";phase_time=0.;route=[]

func end_day() -> void:
	if closed:return
	closed=true
	if not friend:friend=true;late_friend=true;pending_dialog.append("qq_late")
	if not card:card=true;pending_dialog.append("late3" if third else ("late2" if second else "card_late"))
	var wage=50 if third else (40 if second else 30)
	var rate=35 if second else 20
	var share=roundi(sales*rate/100.);var pay=wage+share+returns
	var stars=int(sales+returns>=180)+int(sales+returns>=320)+int(sales+returns>=460)
	ledger={"wage":wage,"rate":rate,"sales":sales,"pay":pay,"share":share,"served":served,"missed":missed,"returns":returns,"expired":lost,"combo":max_combo,"accuracy":roundi(hits*100./maxi(1,hits+errors)),"stars":stars,"late":late_friend,"cash":pay+20,"reply":-1,"promise":false,"board":false,"mine_best":0,"mine_stars":0,"games":0,"upgrades":[]}

func tick(dt:float) -> void:
	if closed:return
	if not opening and not (final_pickup and has_basket()):t+=dt
	if t<shift_length():
		pacing.tick(self,dt)
		announce()
		if second:
			var wave=0 if t<12 else (1 if t<59 else (2 if t<100 else 3))
			if wave!=last_chime:
				last_chime=wave;host.snd.set_mood("rush" if wave in [1,3] else "class")
				if wave==3:host.snd.play("bell")
	elif not soft_stop:
		soft_stop=true
		host.toast("打烊啦，把店里客人都送完再收摊。",2.2)
	expire_bottles();checkout.tick(self,dt);customers(dt);tasks(dt)
	if second:stove.assign(self)
	if not typed.is_empty() and choices(typed).is_empty():typed="";selected=-1
	if soft_stop and backlog()==0 and kids.all(func(k):return k.phase=="out" and k.get("sulk",0.)<.5 and k.get("smile",0.)<=0. and not k.has("seat63")):
		if not due.is_empty():
			final_pickup=true
			return
		end_day()
