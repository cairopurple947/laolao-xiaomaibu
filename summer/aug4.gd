extends "res://summer/aug3.gd"
# Monday, August 4. Keep per-shift timers out of the permanent ledger.
var desk
var cats:=0
var chased:=0
var cat=preload("res://summer/shop_cat.gd").new()
var cat_left:float:
	get:return cat.left
var flag_left:float:
	get:return window if selling_doll else 0.
var flags:=0
var bowls_sold:=0
var refills:=0
var soggy:=0
var next_flag:=5.
var invited:=false
var quiz:=false
var problem:=0
var wrong:=0
var answer:=""
var reply:=""
var seated:=0
const RIDDLES=[
	["两支铅笔加一块橡皮是 8 角。","一支铅笔 3 角，橡皮几角？",2],
	["鸡和兔一共 5 只，数到 14 条腿。","这里面有几只兔子？",2],
	["玻璃球按红、黄、蓝一直排下去。","前 15 颗里，有几颗蓝色的？",5],
	["我和妹妹一共 16 岁，我比她大 4 岁。","妹妹今年几岁？",6],
	["一根木棍，每锯一次要 2 分钟。","锯成 5 段要几分钟？",8],
	["橘子两颗一袋，装 6 袋还剩一颗。","原来一共有几颗橘子？",13]]
func setup(owner,seed_value:int) -> void:
	third=true;super.setup(owner,seed_value)
	# Older saves only knew aggregate draws. Never resell an already lifted slip.
	if yesterday.has("prize_map"):
		prizes=yesterday.prize_map.duplicate()
		for index in yesterday.sheets:raffle.opened[int(index)]=int(yesterday.sheets[index])
	elif yesterday.get("tickets",0)>0:
		var left_wins=int(yesterday.wins)
		for i in int(yesterday.tickets):
			prizes[i]=i<left_wins;raffle.opened[i]=i if i<left_wins else -1
		for i in range(int(yesterday.tickets),12):prizes[i]=i-int(yesterday.tickets)<3-left_wins
	tickets=raffle.opened.size();wins=int(yesterday.wins)
	host.shop.dates.all_stock.visible=yesterday.board and wins<3
	problem=rng.randi_range(0,RIDDLES.size()-1)
func prepare_visits():
	schedule=[[10,"noodle","pair",0],[22,"sausage","hot",2],[31,"soda","",3],[42,"gan","card",1],[53,"noodle","lunch",4],[66,"peng","math",5],[81,"signal","wave3",6],[91,"english","english3",7],[101,"noodle","late",0],[116,"soda","",8],[132,"noodle","supper",4]]
	next_spawn=14.
func first_order():spawn(1,"noodle","bowl",4)
func setup_store() -> void:
	host.shop.apply(3);host.shop.dates.all_stock.visible=yesterday.board;host.shop.layers.flags.hide()
	host.shop.station.seats.position.y=-10
	grill=host.shop.art.grill;desk=host.shop.station.desk;stove.reset(self)
func cast41() -> Array:
	var a=super.cast41();a.erase(5);return a
func arrived(k:Dictionary) -> void:
	if k.story=="math" and not invited:begin_quiz()
	elif k.cat=="noodle" and desk.water==0 and desk.boiling<=0:host.toast("暖壶空了，打字烧水。")
func sold(k:Dictionary) -> void:
	super.sold(k)
	if k.cat=="noodle":
		bowls_sold+=1
		# Choose a free physical seat, independent of which pot the meal came from.
		var preferred=0 if k.who==4 else 1
		for slot in [preferred,1-preferred]:
			if kids.any(func(child):return child.get("seat63",-1)==slot):continue
			k.seat63=slot;seated+=1
			k.path=[host.diners[slot].global_position]
			break
		if k.story=="bowl":host.toast("有两位客人要面时，可以一起泡。",3.)
func begin_quiz():
	quiz=true;reply="";answer="";host.snd.play("message")
func solve(key):
	if key==KEY_BACKSPACE:answer=answer.left(-1);return
	if key==KEY_ESCAPE:answer="";return
	if key>=KEY_KP_0 and key<=KEY_KP_9:key=KEY_0+key-KEY_KP_0
	if key>=KEY_0 and key<=KEY_9 and answer.length()<3:
		answer+=str(key-KEY_0);host.snd.key();return
	if key not in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or answer=="":return
	if int(answer)!=RIDDLES[problem][2]:
		wrong+=1;reply="刚才那道是 %d。换一道再试试！"%RIDDLES[problem][2]
		problem=(problem+rng.randi_range(1,RIDDLES.size()-1))%RIDDLES.size();answer="";host.snd.play("miss");return
	quiz=false;invited=true;host.snd.play("bell");pending_dialog.append("invite")
# A short command must never consume the first letters of a longer order.
const CAT_WORDS=[["去","qu"],["走","zou"],["爬","pa"]]
var cat_word:Array=[]
func choose_cat_word():
	var existing=super.choices()
	for offset in CAT_WORDS.size():
		var pair=CAT_WORDS[posmod(cats-1+offset,CAT_WORDS.size())]
		if existing.any(func(w):return w.key.begins_with(pair[1]) or pair[1].begins_with(w.key)):continue
		if stock.shelf.candy[1].begins_with(pair[1]):continue
		cat_word=pair;stove.blocked.append(pair[1]);return
func clear_cat_word():
	if cat_word.is_empty():return
	stove.blocked.erase(cat_word[1]);cat_word=[]
	if typed!="" and choices(typed).is_empty():typed="";selected=-1
func rotate(category:String) -> void:
	super.rotate(category)
	if category=="candy" and not cat_word.is_empty() and stock.shelf.candy[1].begins_with(cat_word[1]):
		clear_cat_word();choose_cat_word()
func choices(prefix:String="") -> Array:
	var list=super.choices(prefix)
	if soft_stop:return list
	if cat.phase in ["in","perch"]:
		if cat.phase=="perch":list=list.filter(func(k):return not k.get("prep",false))
		if not cat_word.is_empty() and cat_word[1].begins_with(prefix):list.push_front({"cat":"cat","id":-101,"key":cat_word[1],"name":cat_word[0],"lane":18})
	if flag_left>0 and "fuwa".begins_with(prefix):list.append({"cat":"flag","id":-102,"key":"fuwa","name":"福娃","lane":19})
	return list
func wants_doll() -> bool:
	return yesterday.flag and flags<8 and t>=next_flag
func draw_stop(k:Dictionary) -> void:
	super.draw_stop(k)
	if selling_doll:next_flag=t+13.
func extra_action(k:Dictionary) -> bool:
	match k.cat:
		"cat":
			cat.leave();clear_cat_word();chased+=1;host.snd.play("pop")
		"flag":
			flags+=1;release_guest();bonus+=10;host.snd.play("coin");host.toast("福娃卖出去了！自营 +1元",1.5)
		_:return false
	return true
func tick(dt:float) -> void:
	if quiz or closed:return
	if not opening and not soft_stop:
		if cats<3 and cat.phase=="away" and t+cat.APPROACH>=[18.,74.,121.][cats]:
			cats+=1;cat.arrive();choose_cat_word();host.snd.play("message")
		if cat.advance(dt):
			if typed!="" and choices(typed).is_empty():typed="";selected=-1
		elif cat.phase not in ["in","perch"] and not cat_word.is_empty():clear_cat_word()
		if t>=126. and not invited:begin_quiz();return
	super.tick(dt)
func end_day() -> void:
	if closed:return
	super.end_day();ledger.day=3;ledger.flag=yesterday.flag;ledger.fruit_best=yesterday.fruit_best;ledger.fruit_stars=yesterday.fruit_stars
	ledger.merge({"bowls":bowls_sold,"refills":refills,"chased":chased,"invited":invited,"attempts":wrong+1,"flags_sold":flags,"draws_today":tickets-int(yesterday.tickets),"yesterday_talk":yesterday.talk.duplicate()})
func draw_quiz(d):
	d.hotspots.clear();d.rect(0,0,640,360,Color(.12,.065,.025,.57))
	d.box(117,68,406,225,Color("fbefc9"),d.COAL);d.rect(117,68,406,6,Color("286053"))
	for i in 5:d.line(135,129+i*28,503,129+i*28,Color("ddcba2"))
	d.txt(138,104,"小满的奥数本",18,Color("26554c"));d.txt(385,103,"8 月 4 日　星期一",12,d.MUTED)
	d.txt(138,149,RIDDLES[problem][0],15,d.INK);d.txt(138,177,RIDDLES[problem][1],15,d.INK)
	d.txt(138,211,"答：",15,d.INK);d.box(178,186,75,31,d.COAL,d.INK,false);d.center(216,208,answer+"_",17,d.MILK)
	d.txt(270,208,"输入数字，回车确认",12,d.MUTED)
	d.txt(138,242,reply if wrong else "算对了，我就告诉你一个打工的好地方。",13,d.RED if wrong else d.INK)
	d.button(340,253,160,28,"回车　交给小满",str(KEY_ENTER),true)
