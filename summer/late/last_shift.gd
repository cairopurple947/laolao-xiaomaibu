extends "res://summer/late/aug4.gd"
# August 7 and 8 use the same counter, with distinct visit schedules and receipts.
const HEROES=[ ["武松","烧饼","shaobing","peng"], ["林冲","桂花糕","guihuagao","candy"], ["鲁智深","酱牛肉","jiangniurou","latiao"] ]
var date:=6
var outage:=false
var candles:=0
var restored:=false
var heroes:=0
var hero_sales:=0
var next_hero:=INF
var has_card_sale:=false
var crowd_story:=false
var math_done:=false
var stock_at_open:=0
func wage_jiao() -> int:return date*10
func prepare_visits():
	next_spawn=8.
	if date==6:
		schedule=[[5,"sausage","hot",2],[14,"soda","",3],[23,"gan","card",1],[35,"latiao","crew",8],[36,"peng","pal",6],[37,"tang","pal",7],[52,"noodle","lunch",0],[67,"candy","",4],[78,"sausage","grill6",2],[87,"soda","",3],[103,"noodle","late",4],[116,"english","english2",7],[125,"signal","wave2",6],[135,"noodle","supper",0]]
	else:
		schedule=[[4,"sausage","hot",2],[11,"gan","card",1],[19,"soda","",3],[29,"latiao","code",8],[42,"signal","wave2",6],[51,"noodle","lunch",0],[62,"peng","math",5],[75,"english","english3",7],[84,"noodle","late",4],[95,"soda","",3],[107,"sausage","grill7",2],[114,"signal","wave3",6],[123,"noodle","supper",0],[129,"noodle","last",4]]
func setup(owner,seed_value:int) -> void:
	super.setup(owner,seed_value)
	stock_at_open=int(yesterday.get("dolls_left",8 if yesterday.flag else 0))
	invited=date==6
	host.shop.dates.day3.hide()
	stove.blocked.append("lazhu")
	for h in HEROES:stove.blocked.append(h[2])
func first_order():
	spawn(1,"noodle","breakfast",4);opening=false
func wants_doll() -> bool:return flags<stock_at_open and super.wants_doll()
func announce() -> void:
	if card and next_story<schedule.size() and schedule[next_story][2]=="card":next_story+=1
	if date==7 and heroes<3 and t>=next_hero:
		var free=free_lanes()
		if free.is_empty():return
		var spec=HEROES[heroes]
		spawn(free[0],spec[3],"hero",11+heroes)
		var k=kids.back();k.cat="hero"+str(heroes);k.hero=heroes;k.item=spec[3];k.price=[35,40,50][heroes];k.name=spec[1];k.key=spec[2];k.pat=24.;k.limit=24.
		heroes+=1;next_hero=t+16.;host.snd.play("bell");return
	# Keep room for story guests, even on the no-input route.
	if next_story<schedule.size() and t<schedule[next_story][0] and (free_lanes().size()<2 or schedule[next_story][0]-t<3.):return
	if date==7 and heroes<3 and free_lanes().size()<2 and t<next_hero and next_hero-t<5.:return
	super.announce()
func arrived(k:Dictionary) -> void:
	if k.story=="crew":pending_dialog.append("crew");crowd_story=true
	if k.story=="code":pending_dialog.append("code");crowd_story=true
	super.arrived(k)
func sold(k:Dictionary) -> void:
	if k.has("hero"):hero_sales+=1;return
	if k.story=="card":return
	super.sold(k)
func open_card(paid:bool):
	if card:return
	card=true;has_card_sale=paid
	if date==6:pending_dialog.append("card6" if paid else "spare6")
	else:
		pending_dialog.append("card7" if paid else "spare7");pending_dialog.append("album");next_hero=t+4.
func solve(code):
	super.solve(code)
	if invited:math_done=true
func choices(prefix:String="") -> Array:
	var list=super.choices(prefix)
	if outage and candles<3 and "lazhu".begins_with(prefix):list.push_front({"cat":"flame","key":"lazhu","name":"蜡烛","id":-711,"lane":17})
	return list
func extra_action(k:Dictionary) -> bool:
	if k.cat!="flame":return super.extra_action(k)
	candles+=1;host.candle_stand.sync(self);host.snd.play("pop")
	return true
func tick(dt:float) -> void:
	if closed or quiz:return
	if date==6 and not restored:
		if t>=56. and not outage:
			outage=true;host.snd.set_music(false);host.snd.play("leave")
		if t>=104.:
			outage=false;restored=true;host.snd.play("bell");host.snd.set_music(true)
	# A missed customer opens their own packet. Never pay for it, never skip the story.
	if t>=57. and not card:
		var buyer=kids.filter(func(k):return k.story=="card" and not k.paid and k.phase!="out")
		if buyer.is_empty():open_card(false)
		elif not buyer[0].reserved:leave(buyer[0],false)
	super.tick(dt)
func end_day() -> void:
	if closed:return
	super.end_day();ledger.day=date
	ledger.dolls_left=maxi(0,stock_at_open-flags);ledger.flag=ledger.dolls_left>0
	ledger.snake_best=int(yesterday.get("snake_best",0));ledger.snake_stars=int(yesterday.get("snake_stars",0))
	ledger.heroes=heroes;ledger.hero_sales=hero_sales;ledger.candles=candles;ledger.card_sale=has_card_sale
	ledger.spare_card=not has_card_sale;ledger.wusong=date==7
	ledger.last_evening=yesterday.talk.duplicate()
func draw_lights(d):
	var last=date==7
	d.box(521,249,32,27,Color("ffebb8"),Color("a45939"),false)
	d.center(537,267,"今夜" if last else "明夜",12,d.RED)
	if not outage:return
	# The room mask is drawn before labels. All physical parts are in Case, not on the HUD.
	d.stamp(d.asset("blackout"+str(candles)),0,0)
func draw_hero(d,k):
	var u=clampf(.78+(k.pos.y-152.)*.00185,.8,1.02);var side=-1 if k.phase=="out" else 1
	var frame=0 if k.path.is_empty() else 1+int(k.step/6.)%8
	var at=k.pos.round();var c=d.crowd
	# Grounded cast shadow instead of an aura. The ribbon, cape and staff all move with the stride.
	c.draw_set_transform(at+Vector2(-5,0),-.22,Vector2(1.,.22)*u)
	c.draw_circle(Vector2.ZERO,19,Color(.06,.09,.12,.36))
	c.draw_set_transform(at,0.,Vector2(1.,.20)*u)
	c.draw_circle(Vector2.ZERO,12,Color(.06,.05,.03,.48))
	var h=roundi(94*u);var w=roundi(64*u)
	c.draw_set_transform(at,0.,Vector2(side,1))
	c.draw_texture_rect_region(d.asset("hero_walk"+str(k.hero)),Rect2(-floori(w*.5),-h+2,w,h),Rect2(64*frame,0,64,94))
	if k.paid:c.draw_texture(d.asset("inn"+str(k.hero)),Vector2(-19,-48)*u)
	c.draw_set_transform(Vector2.ZERO)
func special_tag(d,k,used):
	var flame=k.cat=="flame"
	var w=115 if flame else 142
	var pos=Vector2(202,78) if flame else Vector2(562,154)
	var frame=d.feedback.fit(pos,Vector2(w,31 if flame else 42),used,true)
	var at=frame.get_center()
	d.feedback.word_rects[k.id]=frame;used.append(frame)
	var x=frame.position.x;var y=frame.position.y
	d.box(x,y,w,frame.size.y,Color("342732") if not flame else Color("603019"),d.AMBER,false)
	if not flame:
		d.rect(x+1,y+1,40,40,Color("776041"))
		d.stamp(d.asset("hero_portrait"+str(k.hero)),x+1,y+1,40,40)
		d.rect(x+41,y+1,1,40,d.AMBER)
		at.x+=21;y+=5
	var caption="点蜡烛   %d / 3"%candles if flame else HEROES[k.hero][0]+" · "+k.name
	d.center(at.x,y+13,caption,12,d.PAPER)
	var left=at.x-d.wide(k.key,13)*.5;d.txt(left,y+27,k.key,13,d.CYAN)
	if typed!="" and k.key.begins_with(typed):d.txt(left,y+27,typed,13,d.AMBER);d.feedback.matches.append(k.id)
