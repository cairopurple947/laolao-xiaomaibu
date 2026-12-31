extends "res://summer/late/shift.gd"
# August 3 is a new shift, never a second copy of yesterday's open orders or cash.
var yesterday:Dictionary
var sales_by_story={}
var grill

var raffle=preload("res://summer/raffle62.gd").new()
var tickets:=0
var wins:=0
var window:=0.
var bonus:=0
var prizes:Array=[]

var signals:=0
const HANDS=[[KEY_LEFT,KEY_UP],[KEY_RIGHT,KEY_DOWN,KEY_LEFT],[KEY_UP,KEY_LEFT,KEY_RIGHT]]
const ARROWS={KEY_LEFT:"←",KEY_RIGHT:"→",KEY_UP:"↑",KEY_DOWN:"↓"}
const TERMS={"english":["candy","糖","candy"],"english2":["chips","片","peng"],"english3":["drink","饮","tang"]}

func setup(owner,seed_value:int) -> void:
	host=owner;rng.seed=seed_value;stock.setup(WORDS.data,seed_value)
	friend=true
	for p in yesterday.upgrades:perks.append(int(p))
	host.snd.radio56=RADIO in perks
	host.lesson36.skip()
	prepare_visits()
	for i in 12:prizes.append(i<3)
	for i in range(11,0,-1):
		var j=rng.randi_range(0,i);var tmp=prizes[i];prizes[i]=prizes[j];prizes[j]=tmp
	stove=preload("res://summer/griddle62.gd").new();setup_store();first_order()
func prepare_visits():
	next_spawn=5.
	# Xiaoyu is still a contact from day one, not a day-two customer.
	schedule=[[14,"sausage","again",0],[33,"signal","wave",6],[68,"english","english",7],[82,"gan","card",1],[94,"signal","wave2",6],[113,"soda","",3],[131,"english","english2",7]]
func first_order():spawn(1,"sausage","grill",2)
func setup_store() -> void:
	host.shop.apply(2);host.shop.dates.all_stock.visible=yesterday.board and wins<3
	grill=host.shop.art.grill;grill.locks=true;grill.marks=false;grill.food=true
	stove.reset(self)
func spawn(slot:int,cat:String,story:String,sprite:int) -> void:
	super.spawn(slot,cat,story,sprite)
	var k=kids.back()
	if cat=="signal":
		var hand=["wave","wave2","wave3"].find(story)
		k.pattern=HANDS[hand];k.cursor=0;k.item=["candy","sausage","peng"][hand]
	elif cat=="english":
		var info=TERMS[story];k.key=info[0];k.name=info[1];k.item=info[2]
func gesture() -> Dictionary:
	for k in orders():
		if k.cat=="signal":return k
	return {}
func arrow(code:int) -> void:
	var k=gesture()
	if k.is_empty():return
	if backlog()>=4 and not lesson_active():host.toast("先等手上这单送完。",1.);return
	if k.pattern[k.cursor]!=code:
		host.audio20.miss();host.error_age=.22;errors+=1;combo=0;return
	k.cursor+=1;hits+=1;host.error_age=0.;host.snd.key()
	if k.cursor<k.pattern.size():return
	signals+=1;combo+=1;max_combo=maxi(combo,max_combo)
	if k.item=="sausage":
		k.cat="sausage";k.key="";k.name="烤肠";stove.assign(self)
		return
	k.reserved=true;k.phase="booked"
	queue.append({"k":k,"action":k.item});host.snd.word_done(combo)
func choices(prefix:String="") -> Array:
	var list=super.choices(prefix)
	var cooking=stove.targets(self,prefix)
	for w in cooking:
		if w.prep:list.append(w)
		else:list.push_front(w)
	if not soft_stop and not selling_doll and window>0 and "chou".begins_with(prefix):list.append({"cat":"draw","id":-99,"lane":15,"key":"chou","name":"抽"})
	return list
func claim_draw() -> void:
	if not selling_doll and window>0 and not draw_guest.is_empty():raffle.begin(self)
func cast41() -> Array:
	var regular=super.cast41()
	# These two friends only order with their own input method.
	regular.erase(6);regular.erase(7);regular.erase(1);regular.erase(8)
	return regular
func arrived(k:Dictionary) -> void:
	if k.story in ["wave","wave2","english"]:begin_lesson(k)
	match k.story:
		"wave","english":pending_dialog.append(k.story)
		"wave2":host.snd.play("message")
func sold(k:Dictionary) -> void:
	if k.story!="":sales_by_story[k.story]=true
	if k.story=="grill":host.toast("第一根卖出去啦！" if stove.limit()==0 else "烤熟自动入箱，顾客自己拿。",1.7)
	if k.cat in ["noodle","soda"] or k.lane==4 or draw_id>=0 or soft_stop or t>=134.:return
	var can_draw=yesterday.board and tickets<12 and wins<3 and t>=next_draw and k.story==""
	selling_doll=wants_doll()
	if not can_draw and not selling_doll:return
	draw_id=k.id;k.draw_trip=true
	k.path=[k.pos+Vector2(16,9),Vector2(476,259),BOARD_POINT]
func wants_doll() -> bool:return false
func side_time() -> float:return 9. if selling_doll else DRAW_TIME

func tick(dt:float) -> void:
	if lesson_active():return
	follow_guest(dt);stove.tick(self,dt);super.tick(dt)
	if soft_stop and not draw_guest.is_empty():release_guest()
func end_day() -> void:
	if closed:return
	super.end_day()
	ledger.burnt=stove.burnt;ledger.cost=3*stove.burnt;ledger.pay+=bonus-ledger.cost;ledger.cash=int(yesterday.cash)+ledger.pay
	for key in ["board","upgrades","mine_best","mine_stars","games","promise","preview53"]:
		if yesterday.has(key):ledger[key]=yesterday[key].duplicate() if key=="upgrades" else yesterday[key]
	ledger.merge({"prize_map":prizes.duplicate(),"sheets":raffle.opened.duplicate(),"day":2,"tickets":tickets,"bonus":bonus,"wins":wins,"signals":signals,"fruit_best":0,"fruit_stars":0,"flag":false,"talk":[]})
func draw_guide(d) -> void:
	stove.draw(self,d)
	var k=gesture()
	if not k.is_empty():
		d.box(13,45,191,55,d.PAPER,d.COAL);var tip="姥姥：她想要糖。" if k.story=="wave" else ("姥姥：这回是烤肠。" if k.story=="wave2" else "小禾指了指货架。")
		d.txt(22,62,tip,12,d.INK);d.txt(22,87,"按方向键",12,d.INK)
		for i in k.pattern.size():
			var x=91+34*i;var col=d.RED if i==k.cursor and d.error_age>0 else (Color("37674a") if i<k.cursor else d.COAL)
			d.box(x,68,29,25,col,d.MUTED,false);d.center(x+14,87,ARROWS[k.pattern[i]],18,d.AMBER if i<k.cursor else d.MILK)
		# A tiny pointing hand at the same customer, following the next arrow.
		var hand_pos=k.pos.round()+Vector2(-14,-34);var angle={KEY_UP:0.,KEY_DOWN:PI,KEY_LEFT:-PI*.5,KEY_RIGHT:PI*.5}[k.pattern[k.cursor]]
		d.draw_set_transform(hand_pos,angle);d.stamp(d.asset("point61"),-7,-12+roundi(sin(d.age*7)),15,22);d.draw_set_transform(Vector2.ZERO)
	if lesson_active():
		if tutor.cat=="english":
			d.box(13,45,191,55,d.PAPER,d.COAL);d.txt(22,63,"Ben 想买糖，照着敲英文。",12,d.INK)
			d.txt(22,87,"candy",16,d.COAL);d.txt(22,87,typed,16,d.RED);d.txt(97,87,"糖果",12,d.MUTED)
		d.box(13,101,191,20,d.COAL,d.MUTED,false);d.center(108,115,"火候和时间暂停　F3 跳过",11,d.AMBER)
	draw_request(d)

# Day 2: keep one task in focus, preserve the partial word it interrupted.
var tutor:Dictionary={}
var prior_text:=""
var prior_target:=-1
var next_draw:=0.
var selling_doll:=false
var draw_id:=-1
var draw_guest:Dictionary={}
var wait_still:=0.
var offers:=0
const BOARD_POINT=Vector2(502,271)
const DRAW_TIME=14.
func lesson_active() -> bool:return not tutor.is_empty()
func begin_lesson(k):
	if third or lesson_active():return
	tutor=k;prior_text=typed;prior_target=selected;typed="";selected=k.id
	host.feedback.clear();host.error_age=0.;host.prompt_time=0.
func finish_lesson():
	if not lesson_active():return
	tutor={};typed=prior_text;selected=prior_target;prior_text="";prior_target=-1
	host.feedback.clear();host.error_age=0.;host.prompt_time=0.
	next_spawn=maxf(next_spawn,t+4.)
func lesson_key(code:int) -> bool:
	if not lesson_active():return false
	if code==KEY_F3:finish_lesson();return true
	if code in [KEY_F1,KEY_F4,KEY_SPACE]:return false
	if tutor.cat=="signal":
		if code in ARROWS:
			arrow(code)
			if tutor.cat!="signal" or tutor.reserved:finish_lesson()
	elif code==KEY_BACKSPACE or code==KEY_ESCAPE:
		typed="" if code==KEY_ESCAPE else typed.left(-1);host.feedback.clear();host.error_age=0.
	else:
		var ch=host.keychar(code)
		if ch!="":
			if not tutor.key.begins_with(typed+ch):
				host.audio20.miss();host.error_age=.2;return true
			letter(ch)
			if tutor.reserved:finish_lesson()
	return true
func busy_period() -> bool:
	return (t>=39. and t<63.) or (t>=100. and t<126.)
func next_gap41() -> float:
	if third:return super.next_gap41()
	if t<33.:return 6.5
	if busy_period():return 4.25 if host.fast41 else 4.9
	return 5.6 if host.fast41 else 6.1
func announce() -> void:
	if third:super.announce();return
	var due_in=999. if next_story>=schedule.size() else float(schedule[next_story][0])-t
	if due_in<=0.:
		if schedule[next_story][2] in ["wave","wave2","english"] and backlog()>=3:return
		var previous=next_story;super.announce()
		if next_story!=previous:next_spawn=maxf(next_spawn,t+(5. if t<33. else 3.4))
		return
	# Keep a buffer around the first demonstrations. Never release a pair at once.
	if due_in<(5. if t<33. else 3.5) or t<next_spawn:return
	var active_buyers=kids.filter(func(k):return k.phase not in ["out","draw_wait","eating"]).size()
	var limit=1 if t<33. else (3 if busy_period() else 2)
	if active_buyers>=limit or backlog()>=3:return
	super.announce()
func draw_stop(k:Dictionary) -> void:
	k.erase("draw_trip");k.erase("shoe29");k.phase="draw_wait";k.reserved=true
	draw_guest=k;wait_still=SETTLE50
func release_guest():
	if not draw_guest.is_empty():
		draw_guest.phase="out";draw_guest.path=[Vector2(510,209),DOOR];draw_guest.erase("shoe29")
	if not selling_doll:next_draw=t+(3. if third else 7.)
	draw_guest={};window=0.;draw_id=-1;wait_still=0.;selling_doll=false
	if typed!="" and choices(typed).is_empty():typed="";selected=-1
func follow_guest(dt:float):
	if draw_guest.is_empty():return
	if soft_stop or window<=0. and wait_still<=0.:release_guest();return
	if wait_still>0.:
		wait_still=maxf(0.,wait_still-dt)
		if wait_still<=0.:
			window=side_time();host.snd.play("message")
			if not selling_doll:offers+=1
		return
	window=maxf(0.,window-dt)
	if window<=0.:
		draw_guest.sulk=1.4;host.snd.play("leave");release_guest()
func bubble_rect(d) -> Rect2:
	if draw_guest.is_empty() or window<=0.:return Rect2()
	var size=clampf(.78+(draw_guest.pos.y-152.)*.00185,.78,1.05)
	return Rect2(roundf(draw_guest.pos.x)-19,roundf(draw_guest.pos.y-d.height28(draw_guest)*size)-41,38,32)
func draw_request(d):
	if window<=0. or draw_guest.is_empty() or soft_stop:return
	var item="flag" if selling_doll else "draw"
	var key="fuwa" if selling_doll else "chou"
	var focus=typed!="" and key.begins_with(typed)
	d.feedback.picture(d,bubble_rect(d),item,window/side_time(),focus,BOARD_POINT.x)
	# Put the input on the stall, never on the child.
	d.box(527,286,96,20,d.COAL,d.AMBER,false)
	d.txt(533,300,d.feedback.LABEL[item],12,d.MILK);d.txt(568,300,key,14,d.PAPER)
	if focus:d.txt(568,300,typed,14,d.AMBER)
