extends "res://summer/ink.gd"
## A local, fictional 2008 desktop. No network or account access.
const BLUE=Color("165cbf")
const DARK=Color("163c73")
const BLACK=Color("202d44")
const WHITE=Color("fffef8")
const LINE=Color("99b6d7")
const SKY=Color("e2f2ff")
const WIN=Color("eff4fb")
const GOLD=Color("ffc851")
const APPS=["qq","mine","supply","shop","journal","off"]
const NAMES=["腾讯 QQ","星石矿场","网上进货","星星兑换屋","我的电脑","关闭电脑"]
const PICTURES=[0,1,2,9,4,10]
const UP=[
	["小人书",1,"等久的小孩会翻书，5 秒内不掉耐心。"],
	["回力鞋",2,"走路速度加快 20%。"],
	["汽水提篮",2,"空瓶不过期，收摊敲一次 huishou 全退。"],
	["收音机",2,"柜台多一台收音机，换一首夏日小曲。"]
]
const SHORT_EFFECTS=["耐心暂停 5 秒","走路快 20%","整篮退空瓶","换首背景曲"]
const EFFECTS=["等久的小孩看书，耐心停 5 秒","店员走路速度提高 20%","空瓶不过期，收摊一次全退","换一首夏日背景曲","可备 5 根，烤熟自动收进箱"]
const RESULT_KEYS=["newmine","shop","home"]
var arriving:=false
var menu55:=0
var slot55:=0
var confirm55:=false
var gain55:=0
var gain_time:=0.
const ROCKS=[[40,152,14,30],[102,130,10,50],[150,194,18,80],[185,121,12,50],[239,175,25,80],[288,119,13,50],[338,169,19,80],[405,134,15,50],[35,223,12,50],[102,228,20,80],[194,239,12,30],[303,239,15,50],[396,222,16,80]]
const KEYS=["jin","shi","wa","yu"]
@onready var day=$"../Day"
@onready var snd=$"../Sound"
var data:Dictionary={}
var august=preload("res://summer/late/second_night.gd").new()
var second:=false
var app=""
var tucked=""
var unread:=true
var menu:=false
var age:=0.
var notice:=""
var delay:=0.
var stars_added:=0
var rocks:Array=[]
var elapsed:=0.
var remain:=40.
var score:=0
var turn:=0
var typed:=""
var angle:=0.
var rope:=14.
var phase:="idle"
var hauled:Array=[]
var pause_game:=false
var first_tip:=false
var echo_age:=0.
var panel_offset:=0
var saved:=false
var mines_hit:=0
var balloon_age:=0.
var draft:=""
var typo:=0.
var page:=0
const CHAT=preload("res://summer/talk53.gd")

func open(ledger:Dictionary) -> void:
	data=ledger;second=int(data.get("day",1)) in [2,3,6]
	menu55=0;slot55=0;confirm55=false;remain=40.;score=0;gain_time=0.;stars_added=0
	if not data.has("talk"):data.talk=[]
	for key in ["talk","upgrades"]:
		for i in data[key].size():data[key][i]=int(data[key][i])
	draft="";typo=0.;page=data.talk.size();hotspots.clear();pointer=Vector2(-100,-100)
	age=0.;balloon_age=0.;unread=page==0;menu=false;app="";tucked="";phase="idle";delay=0.;saved=false;echo_age=0.;first_tip=false;show();queue_redraw();snd.play("message")

	if second:august.open(self)
	arriving=int(data.get("day",1))==6 and not data.get("game_arrived",false)
func install_game():
	if not arriving:return
	arriving=false;data.game_arrived=true;saved=false;snd.play("bell")
	if not day.testing:GameLedger.checkpoint()
func arrival_note():
	if int(data.get("day",1))==3 or age>14. or data.get("game_opened",false):return
	var x=267;var y=91
	box(x,y,263,92,WHITE,BLUE);rect(x+1,y+1,261,22,SKY)
	icon(0 if not second else 4,x+6,y+3,17)
	txt(x+28,y+16,"表哥  ·  发来一个文件" if not second else "小游戏大厅  ·  每日自动更新",12,DARK)
	if second:stamp(asset("sprout62"),x+12,y+30,32,32)
	else:icon(1,x+12,y+30,32)
	txt(x+52,y+40,"新游戏《果园小蛇》" if second else "星石矿场.exe",14,BLUE)
	txt(x+52,y+59,"来电啦！果园更新了最后一款游戏。" if second else "表哥：点开试试，挖星星能换鞋！",12,BLACK)
	if arriving:
		rect(x+12,y+72,239,8,SKY);rect(x+12,y+72,239*clampf(age/1.8,0.,1.),8,Color("44ae65"))
	else:txt(x+14,y+81,"已添加到桌面　·　按 2 或点击打开",12,Color("197250"))
	hot(x,y,263,92,"mine")
func msg(text:String) -> void:notice=text;delay=2.75
func stars() -> int:
	if second:return august.stars(self)
	var n=int(data.mine_stars)
	for i in data.upgrades:n-=int(UP[int(i)][1])
	return n

func save_night() -> void:
	saved=false
	if day.testing:
		var test_path="user://qa_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())+".json"
		var check_file=FileAccess.open(test_path,FileAccess.WRITE)
		if check_file==null:return
		check_file.store_string(JSON.stringify(data));check_file.close()
		day.save_data=JSON.parse_string(FileAccess.get_file_as_string(test_path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
		saved=true;return
	saved=GameLedger.checkpoint()
	msg("今晚已保存。" if saved else "暂时没能保存。")

func _process(dt:float) -> void:
	if not visible:return
	if not day.testing:advance(minf(dt,.12))
	queue_redraw()
func advance(dt:float) -> void:
	age+=dt;delay-=dt;balloon_age+=dt;typo-=dt
	if arriving and age>=1.8:install_game()
	if app=="ridge":ridge.tick(self,dt);return
	if second:august.tick(self,dt);return
	if not first_tip and age>1.2:
		first_tip=true
		if unread:snd.play("message")
	if echo_age>0:
		echo_age-=dt
		if echo_age<=0:
			snd.play("message")
			if app!="qq":unread=true
	if app=="mine" and not pause_game and not menu:tick_mine(dt)

func tap(action:String) -> void:
	if not day.testing and action=="power":
		data.asleep=true
		if GameLedger.checkpoint():app="end";snd.play("result1");hotspots.clear()
		else:data.asleep=false
		return
	if not day.testing and app=="end":
		if action=="home":app="";data.asleep=false;GameLedger.checkpoint()
		elif action=="quit":get_tree().quit()
		elif action in ["next","tomorrow"]:GameLedger.sleep_now()
		return
	if action=="mine":
		install_game();data.game_opened=true
		if not day.testing:GameLedger.checkpoint()
	if action=="ridge":app="ridge";return
	if app=="ridge":
		if action=="begin":ridge.start(self);return
		if action=="pause":ridge.paused=not ridge.paused;return
	if second:august.tap(self,action);return
	if action=="":return
	if confirm55:
		if action=="confirm55":pick_item(slot55)
		else:confirm55=false
		return
	if app=="end":
		if action=="tomorrow":get_viewport().set_input_as_handled();day.start_late(7,data);return
		if action=="again":hide();day.welcome(true)
		elif action=="quit":get_tree().quit()
		elif action=="home":app=""
		return
	if action=="start":menu=not menu;return
	if action=="collection":app="cards";snd.play("pop");return
	menu=false
	if action in APPS:
		app=action;tucked="";delay=0.;snd.play("pop")
		if app=="qq":unread=false;page=data.talk.size()
		if app=="mine" and phase=="idle":phase="intro";menu55=0
		if app=="shop":slot55=0 if stars()<2 else 1
		return
	if action in ["home","min"]:
		tucked=app if action=="min" else "";app="";delay=0.;return
	if action=="resume":app=tucked;tucked="";unread=unread and app!="qq";return
	if action=="save":save_night();return
	if action=="power":
		save_night()
		if saved:app="end";snd.play("result1")
		return
	if app=="qq" and action=="send":send_chat();return
	if app=="qq" and action=="history":page=0 if page==data.talk.size() else page+1;return
	if app=="qq" and action=="latest":page=data.talk.size();return
	if action=="board" and not data.board:
		if data.cash>=40:data.cash-=40;data.board=true;saved=false;GameLedger.checkpoint();snd.play("coin");msg("已订好一块抽奖板，钱包扣了 4 元。")
		else:msg("钱包还差一点钱，今晚先不进货也可以。")
	elif action.begins_with("pick"):pick_item(int(action.right(1)))
	elif action=="newmine":start_mine()
	elif action=="pause":pause_game=not pause_game
	queue_redraw()

func _input(e:InputEvent) -> void:
	if not visible:return
	if e is InputEventMouseMotion:pointer=e.position;return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		pointer=e.position;tap(hit());return
	if e is InputEventKey and e.pressed and not e.echo and not e.ctrl_pressed and not e.alt_pressed:handle(e.keycode)

func handle(code:int) -> void:
	if app=="end" and not day.testing:
		if code in [KEY_ENTER,KEY_KP_ENTER]:tap("next")
		elif code==KEY_SPACE:tap("home")
		elif code==KEY_ESCAPE:tap("quit")
		return
	if code==KEY_F4:day.muted=not day.muted;AudioServer.set_bus_mute(0,day.muted);GameLedger.checkpoint();return
	if app=="" and code==KEY_9:tap("ridge");return
	if app=="ridge" and code!=KEY_ESCAPE:ridge.key(self,code);return
	if second:august.key(self,code);return
	if app=="end":
		if code==KEY_R:tap("again")
		elif code==KEY_ESCAPE:tap("quit")
		elif code in [KEY_ENTER,KEY_KP_ENTER]:tap("tomorrow")
		elif code==KEY_SPACE:tap("home")
		return
	if code==KEY_ESCAPE:
		if confirm55:confirm55=false
		elif menu:menu=false
		elif app=="":tap("off")
		else:tap("home")
		return
	if menu:return
	if app=="mine" and phase in ["aim","out","in"]:
		if code==KEY_SPACE:tap("pause")
		elif code==KEY_BACKSPACE:typed=typed.left(-1)
		elif keychar(code)!="":mine_key(keychar(code))
		return
	if code==KEY_F5:tap("save");return
	if app=="journal" and code==KEY_1:tap("collection");return
	if app=="cards" and code in [KEY_SPACE,KEY_ENTER]:tap("journal");return
	if app=="" and code>=KEY_1 and code<=KEY_6:tap(APPS[code-KEY_1]);return
	match app:
		"qq":
			chat_key(code)
		"supply":
			if code in [KEY_1,KEY_ENTER]:tap("board")
		"shop":
			shop_key(code)
		"mine":
			if code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_TAB]:
				menu55=posmod(menu55+(-1 if code in [KEY_LEFT,KEY_UP] else 1),3);snd.key()
			elif code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:tap(RESULT_KEYS[menu55])
			elif code==KEY_4:tap("shop")
		"off":
			if code in [KEY_ENTER,KEY_SPACE]:tap("power")

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and app=="ridge" and ridge.state=="play":ridge.paused=true
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and second and august.snake.state=="play":august.snake.paused=true
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and second and august.orchard.running:august.orchard.paused=true
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and app in ["mine","pit"] and phase in ["aim","out","in"]:pause_game=true

func start_mine() -> void:
	gain_time=0.;rocks=ROCKS.duplicate(true);score=0;turn=0;typed="";remain=40.;elapsed=0.;angle=0.;rope=14.;phase="aim";hauled=[];pause_game=false;stars_added=0;mines_hit=0;delay=0.;snd.play("bell")
func tip() -> Vector2:return Vector2(222,47)+Vector2(sin(angle),cos(angle))*rope
func mine_key(c:String) -> void:
	if phase!="aim" or pause_game:return
	var word=KEYS[turn%KEYS.size()]
	if not word.begins_with(typed+c):snd.play("miss");return
	typed+=c;snd.key()
	if typed==word:phase="out";typed="";snd.play("toss")
func tick_mine(dt:float) -> void:
	if phase not in ["aim","out","in"]:return
	elapsed+=dt;remain-=dt;gain_time-=dt
	if remain<=0:finish_mine();return
	if phase=="aim":angle=1.22*sin(elapsed*1.33)
	elif phase=="out":
		rope+=230.*dt;var t=tip()
		for stone in rocks:
			if t.distance_to(Vector2(stone[0],stone[1]))<=stone[2]+3:
				hauled=stone;rocks.erase(stone);phase="in";snd.play("clink");break
		if t.x<5 or t.x>437 or t.y>257:phase="in"
	elif phase=="in":
		rope-=dt*(146. if not hauled.is_empty() else 280.)
		if rope<=14:
			if not hauled.is_empty():score+=int(hauled[3]);mines_hit+=1;hauled=[];snd.play("coin")
			turn+=1;rope=14;phase="aim"
			if rocks.is_empty():finish_mine()
func finish_mine() -> void:
	if phase=="done":return
	phase="done";var total=int(score>=60)+int(score>=150)+int(score>=260);stars_added=maxi(0,total-int(data.mine_stars));data.mine_stars+=stars_added;data.mine_best=maxi(int(data.mine_best),score);data.games+=1;saved=false
	if not day.testing:data.played[0]=true;GameLedger.checkpoint()
	snd.result(total)
	menu55=1

func win(x,y,w,h,title:String) -> void:
	rect(x+2,y+4,w+4,h+4,Color(.07,.12,.21,.21))
	box(x-2,y-2,w+4,h+5,BLUE,DARK);rect(x,y,w,h,WIN)
	for n in 22:
		var t=float(n)/21.
		rect(x,y+n,w,1,Color("479cff").lerp(Color("0957c8"),pow(t,.64)))
	rect(x+2,y+1,w-4,1,Color("92ccff"));rect(x,y+21,w,2,Color("073eaa"))
	var i=APPS.find(app)
	if i>=0:icon(PICTURES[i],x+5,y+3,17)
	elif app=="cards":icon(8,x+5,y+3,17)
	txt(x+27,y+17,title,13,DARK);txt(x+26,y+16,title,13,WHITE)
	xp(x+w-43,y+3,18,17,"_","min",true);xp(x+w-22,y+3,18,17,"×","home",false,true)
func xp(x,y,w,h,text,action,blue=false,red=false) -> void:
	var hover=hot(x,y+panel_offset,w,h,action);var fill=Color("d54b33") if red else (Color("2876ce") if blue else Color("e9f2fe"));box(x,y,w,h,fill,WHITE if red else (Color("eaab3e") if hover else Color("4278b5")),false);rect(x+1,y+1,w-2,1,Color("a6cdf4") if blue else WHITE);center(x+w/2.,y+h/2.+4,text,12,WHITE if blue or red else DARK)
func supply() -> void:
	win(106,43,433,241,"小镇批发网   ·   第一次进货");txt(123,92,"钱包："+money(data.cash)+" 元",14,DARK);txt(123,113,"第一晚试进货：只开放 4 元的抽奖板。",12,BLACK)
	box(120,125,401,66,WHITE,LINE,false)
	for i in 12:rect(133+(i%4)*10,135+floori(i/4.)*15,8,13,[RED,BLUE,Color("ec9f34")][i%3])
	txt(187,149,"抽奖板　12 格 · 3 个大奖",13,DARK);txt(187,172,"未抽的格子会留到明天。",11,BLACK)
	if data.board:txt(427,163,"已订好",13,Color("368348"))
	else:xp(399,141,112,33,"1  进货 4 元","board",true)
	box(120,195,401,52,SKY,LINE,false)
	txt(129,215,"看见抽奖图案就敲 chou。每次收 5 角，3 个大奖出完就收板。",12,DARK)
	txt(129,236,"第 8 抽回本。第 3 抽就收板亏 2.5 元，第 12 抽收板赚 2 元。",12,RED)
	stamp(asset("fuwa2"),127,250,19,26);txt(153,269,"福娃明晚到货，一包 8 只，进价 5 元。",12,DARK)
func pick_item(i:int) -> void:
	if app!="shop" or i<0 or i>=UP.size():return
	delay=0.;slot55=i
	if i in data.upgrades:
		confirm55=false;msg("已经在书包里了。按 T 可以试用。")
	elif stars()<UP[i][1]:
		confirm55=false;msg("还差 %d 颗星，按 M 回矿场挑战。"%(UP[i][1]-stars()))
	elif not confirm55:
		confirm55=true;snd.play("pop")
	else:
		data.upgrades.append(i);GameLedger.checkpoint();confirm55=false;saved=false;snd.play("coin")
		msg(UP[i][0]+" 已放进书包。")

func shop_key(code:int) -> void:
	if confirm55:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:pick_item(slot55)
		elif code in [KEY_BACKSPACE,KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP]:confirm55=false
		return
	if code in [KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_TAB]:
		slot55=posmod(slot55+(-1 if code in [KEY_UP,KEY_LEFT] else 1),UP.size());delay=0.;snd.key()
	elif code>=KEY_1 and code<=KEY_4:
		slot55=code-KEY_1;delay=0.
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:pick_item(slot55)
	elif code==KEY_M:tap("mine")
	elif code==KEY_T or (code==KEY_B and slot55==2) or code==KEY_P:
		if code==KEY_P and data.upgrades.is_empty():msg("还没兑换道具，可以先按 T 试用。 ");return
		get_viewport().set_input_as_handled();delay=0.
		day.try_item55(4 if code==KEY_P else 5 if code==KEY_B else slot55)

func shop_panel() -> void:
	win(114,32,410,251,"星星兑换屋    /    暑假小铺")
	rect(115,55,408,227,Color("ffedc0"))
	rect(115,55,408,29,Color("245647"));stamp(asset("star55"),126,60)
	txt(154,75,"我的星星  %d"%stars(),14,PAPER);txt(345,74,"M 矿场   P 试已换道具",11,PAPER)
	for i in 4:
		var x=125+98*i;var chosen=slot55==i;var owned=i in data.upgrades
		box(x,92,94,100,Color("ffd374") if chosen else Color("fff8de"),Color("ad4226") if chosen else Color("c59459"),false)
		if chosen:rect(x+1,93,92,3,RED)
		stamp(asset("prize56_"+str(i)),x+28,97,38,38)
		center(x+47,146,"%d %s"%[i+1,UP[i][0]],13,INK)
		center(x+47,162,SHORT_EFFECTS[i],11,Color("245647"))
		if owned:center(x+47,181,"已拥有",12,Color("246444"))
		else:
			for j in UP[i][1]:stamp(asset("star55"),x+47-9*UP[i][1]+j*18,168,16,16)
		hot(x,92+panel_offset,94,100,"pick"+str(i))
	rect(115,192,408,4,Color("9b5629"));rect(115,196,408,2,Color("703922"))
	center(319,219,UP[slot55][2],13,INK)
	center(319,240,"B 对比：不带提篮，空瓶逐只倒计时" if slot55==2 else "兑换后放进书包，不用每天重新装备。",11,MUTED)
	box(125,250,388,25,Color("245647"),Color("894626"),false)
	center(319,267,"方向键选择   T 免费试用   回车兑换   Esc 返回",12,PAPER)
	if confirm55:
		rect(115,55,408,227,Color(.03,.09,.18,.57));hot(114,31+panel_offset,410,252,"cancel55")
		box(161,104,316,116,WHITE,BLUE);stamp(asset("prize56_"+str(slot55)),183,110,38,38)
		txt(232,135,"用 %d 星换%s？"%[UP[slot55][1],UP[slot55][0]],15,DARK)
		center(319,157,EFFECTS[slot55],12,INK)
		xp(194,170,119,31,"回车   确认","confirm55",true);xp(326,170,120,31,"Esc   取消","cancel55")


func journal() -> void:
	win(116,39,412,247,"我的电脑   /   我的暑假");icon(5+day.ITEMS.find(data.wish),134,76,50);txt(201,91,"心愿："+data.wish,16,DARK);txt(201,114,"钱包 %s 元  /  %s 元"%[money(data.cash),money(data.goal)],12,BLACK)
	var rows=["今天接待了 %d 位客人，最高 %d 连击。"%[data.served,data.combo],"","小宇："+("给他留一瓶冰橘子水。" if data.promise else ("下回来玩玻璃球。" if data.talk.size()>=2 else "八点约好在 QQ 见。")),"抽奖板："+("已经订好。" if data.board else "还没有订。")]
	for i in rows.size():txt(136,149+i*22,rows[i],13,DARK)
	xp(133,156,324,21,"1   打开同学发来的「水浒卡交换表.txt」","collection")
	xp(135,234,146,31,"F5   保存这一晚","save",true);xp(298,234,210,31,"关机，结束第一天","off")
func cards() -> void:
	win(119,51,403,235,"水浒卡交换表.txt  -  记事本")
	rect(124,79,393,170,WHITE);icon(8,138,96,58)
	txt(209,106,"小浣熊 · 暑假换卡登记",15,BLACK)
	txt(209,132,"8 月 2 日   又拆到一张鲁智深。",12,BLACK)
	txt(138,172,"能换：鲁智深（两张）、李逵。",13,BLACK)
	txt(138,195,"缺：武松！谁有多的？明天下午来店门口。",13,BLACK)
	txt(138,226,"PS：用橡皮筋捆卡片，四个角都压皱了。",12,BLUE)
	xp(339,253,167,26,"回车   返回我的电脑","journal")
func off() -> void:
	win(148,89,343,175,"关闭电脑");icon(10,165,130,36);txt(213,142,"明天再玩吧？",16,DARK);txt(213,166,"保存今晚的记录，结束第一天。",12,BLACK)
	if unread:txt(170,194,"还有一条 QQ 消息没看。",12,RED)
	elif data.games==0:txt(170,194,"还没试过星石矿场，明天玩也行。",12,DARK)
	xp(168,212,169,32,"回车　保存并关机","power",true);xp(348,212,123,32,"再玩一会儿","home")
func ending() -> void:
	rect(92,20,456,292,Color("111d39"));stamp(asset("bliss54"),92,20,456,292);rect(92,20,456,292,Color(.03,.06,.25,.76))
	for i in 48:rect((i*83+14)%640,(i*i*3+47)%163,1,1,Color(1.,.9,.7,.6))
	center(320,77,"8 月 2 日   ·   第一天结束",21,MILK);center(320,116,"关了电脑，窗外还有人在拍皮球。",14,PAPER)
	center(320,145,"给小宇留的橘子水，可不能忘了。" if data.promise else ("找个空罐子，装小宇的玻璃球。" if data.talk.size()>=2 else "明天要是抽到武松，他一定跳起来。"),14,AMBER)
	center(320,198,"今天赚了 %s 元，存钱罐里有 %s 元。"%[money(data.pay),money(data.cash)],13,MILK);center(320,222,"今晚的记录已保存。",11,SKY)
	button(123,265,117,33,"空格  回电脑","home");button(249,265,152,33,"回车  去第二天","tomorrow",true);button(411,265,103,33,"Esc  退出","quit")

func ore55(p:Vector2,r:float,worth:int) -> void:
	var size=roundi(r*2+2);var x=roundi(p.x-size*.5);var y=roundi(p.y-size*.5)
	stamp(asset("ore55_"+str(worth)),x,y,size,size)
	var label=str(worth)
	rect(p.x-7,p.y-5,15,12,Color(.12,.06,.1,.65))
	for off in [Vector2(1,1),Vector2(-1,0),Vector2(0,-1),Vector2(1,0),Vector2(0,1)]:center(p.x+off.x,p.y+5+off.y,label,11,Color("291c26"))
	center(p.x,p.y+5,label,11,WHITE)
	if worth!=30 and sin(age*3.5+p.x*.9)>.83:
		rect(x+size*.26,y+size*.22-3,1,7,WHITE);rect(x+size*.26-3,y+size*.22,7,1,WHITE)

func pit_hud55() -> void:
	var hot_time=remain<10 and phase in ["aim","in","out"]
	center(40,19,"时间",11,PAPER);center(40,38,"%02d 秒"%ceili(maxf(0,remain)),15,Color("ff8161") if hot_time else MILK)
	center(123,19,"得分",11,PAPER);center(123,38,str(score),16,AMBER)
	for i in 3:
		var x=298+i*52;var goal=[60,150,260][i]
		if score>=goal:stamp(asset("star55"),x-8,8,16,16)
		else:draw_texture_rect(asset("star55"),Rect2(x-8,8,16,16),false,Color(.57,.61,.72,.73))
		center(x,38,str(goal),12,AMBER if score>=goal else MILK)
	if phase in ["done","intro"]:center(222,29,"星石矿场",17,INK);return
	if phase=="aim":
		var word=KEYS[turn%4];var x=222-wide(word,22)*.5
		txt(x,31,word,22,COAL);txt(x,31,typed,22,RED)
		if typed!="":rect(x,34,wide(typed,22),2,RED)
	else:center(222,29,"放钩中" if phase=="out" else "收钩中",15,INK)

func mine() -> void:
	var active=phase in ["aim","out","in"]
	win(94,22,452,288,"星石矿场    ·    末字母放钩    空格暂停    Esc 返回" if active else "星石矿场    ·    左右选择    回车确认    4 商店    Esc 返回")
	draw_set_transform(Vector2(98,46));stamp(asset("pit55"),0,0)
	# Gentle lantern glows and falling dust stay behind all of the playable targets.
	for x in [52,392]:
		for r in [8,14,21]:draw_circle(Vector2(x,121),r,Color(1,.55,.12,.05+.02*cos(6*age+x)))
	for i in 26:
		var y=64+fmod(i*71+age*(3+i%7),190)
		rect(20+(i*97)%400+sin(.8*age+i)*3,y,1,1,Color(1,.84,.50,.4+.32*sin(age*2+i)))
	if active:
		for stone in rocks:ore55(Vector2(stone[0],stone[1]),stone[2],stone[3])
	pit_hud55()
	if active:
		var anchor=Vector2(222,47);var unit=Vector2(sin(angle),cos(angle))
		if phase=="aim":
			draw_dashed_line(anchor+unit*16,anchor+unit*minf(203./unit.y,213./maxf(.01,absf(unit.x))),Color(1,.95,.73,.79),1.,4.)
			if turn==0 and data.games==0:
				box(74,61,106,22,Color("192235"),AMBER,false);center(127,76,"先打 ji" if typed.length()<2 else "瞄准后敲 n",12,PAPER)
		var end=tip().clamp(Vector2(9,58),Vector2(434,251))
		draw_line(anchor,end,Color("42252a"),4);draw_line(anchor,end,Color("f7c975"),2)
		draw_circle(anchor,7,COAL);draw_circle(anchor,5,AMBER);draw_circle(anchor,3,INK)
		if not hauled.is_empty():ore55(end,hauled[2],hauled[3])
		else:
			draw_set_transform(Vector2(98,46)+end,-angle);stamp(asset("claw55"),-11,-9);draw_set_transform(Vector2(98,46))
		if gain_time>0:center(124,69-10*(1-gain_time),"+%d"%gain55,14,AMBER)
		if pause_game:box(152,102,140,46,COAL,AMBER);center(222,129,"空格　继续",15,MILK)
	else:
		rect(0,49,444,214,Color(.03,.04,.08,.34));stamp(asset("board55"),49,53,346,196)
		if phase=="intro":
			for i in 3:
				var pts=[30,50,80][i];stamp(asset("ore55_"+str(pts)),91+i*93,63,32,32)
				txt(129+i*93,85,"%d 分"%pts,14,MILK)
			center(222,131,"先敲 ji，瞄准矿石，敲 n 放钩。",15,AMBER)
			center(222,155,"每次看新拼音，最后一键放钩。40 秒一局。",12,MILK)
			center(222,180,"60 / 150 / 260 分得 1 / 2 / 3 星，可换道具。",12,PAPER)
		else:
			center(222,88,"本局 %d 分   新得 %d 星"%[score,stars_added],19,AMBER)
			center(222,132,"最高 %d 分　　可用 %d 星"%[data.mine_best,stars()],14,MILK)
			var hint="60 分拿第 1 颗星，换小人书。"
			if stars()>=2:hint="可以换回力鞋、汽水提篮或收音机！"
			elif stars()==1:hint="1 星可换小人书，也可以先攒着。"
			elif data.mine_stars>0:hint="星星已兑换，去商店试试书包里的道具吧。"
			center(222,156,hint,13,AMBER)
			center(222,179,"回车去兑换　·　重玩只补星级差额",11,PAPER)
	draw_set_transform(Vector2.ZERO)
	if not active:
		var labels=["开始" if phase=="intro" else "再玩一局","星星兑换屋","回桌面"]
		for i in 3:
			var bx=167+i*105;var on=menu55==i;var over=hot(bx,242,97,31,RESULT_KEYS[i])
			box(bx,242,97,31,Color("ffcf64") if on else Color("214451"),MILK if on or over else Color("587689"),false)
			center(bx+48,262,("▶ " if on else "")+labels[i],13,INK if on else MILK)



func desktop() -> void:
	stamp(asset("bliss54"),92,20,456,292)
	if app!="":return
	arrival_note()
	for i in APPS.size():
		if i==1 and arriving:continue
		var x=132 if i<5 else 508
		var y=27+i*51 if i<5 else 27
		var over=hot(x-34,y-1,68,50,APPS[i])
		if over:box(x-34,y-1,68,50,Color(.05,.23,.58,.45),SKY,false)
		var jump=2 if i==0 and unread and int(age*4)%2==0 else 0
		icon(PICTURES[i],x-16,y-jump,32)
		if i<5:
			box(x-17,y+21,10,9,WHITE,Color("204895"),false)
			line(x-15,y+28,x-10,y+23,BLUE);line(x-14,y+23,x-10,y+23,BLUE);line(x-10,y+23,x-10,y+27,BLUE)
		var label="%d %s"%[i+1,NAMES[i]]
		rect(x-wide(label,11)*.5-3,y+32,wide(label,11)+6,15,Color(.04,.13,.28,.50))
		center(x+1,y+45,label,11,DARK);center(x,y+44,label,11,WHITE)
	if unread:
		box(304,210,235,72,WHITE,BLUE)
		rect(305,211,233,21,Color("d6edff"));icon(0,311,213,17)
		txt(333,226,"QQ 消息   ·   小宇°",12,BLUE)
		stamp(asset("martian_face"),310,235,29,41)
		var preview="伱撿到紙條啦！" if data.late else "伱來啦！我没隐身哦。"
		txt(347,251,preview if data.talk.is_empty() else "小宇回消息啦！",13,BLACK)
		txt(347,272,"按 1 或点这里，回消息",12,BLUE)
		hot(304,210,235,72,"qq")
	elif data.talk.size()<3:
		box(361,245,177,34,SKY,BLUE);txt(370,267,"1   和小宇接着聊聊吧",13,DARK);hot(361,245,177,34,"qq")
	else:
		var note="给小宇留瓶冰橘子水。" if data.promise else "下次和小宇玩玻璃球。"
		box(337,217,199,62,Color("fff1ba"),Color("a07442"))
		rect(400,214,55,7,Color("dcc588"));txt(346,239,"8 月 2 日　钱包 "+money(data.cash)+" 元",12,INK)
		rect(345,246,181,1,Color("e4c690"));txt(346,265,note,12,INK)

func bar() -> void:
	for dy in 23:
		var tint=float(dy)/23.
		rect(92,289+dy,456,1,Color("377ef0").lerp(Color("154ab1"),tint))
		rect(92,289+dy,61,1,Color("64b649").lerp(Color("278035"),tint))
	rect(92,290,456,1,Color(.9,1.,1.,.5))
	for j in 4:rect(101+(j%2)*6,295+floori(j/2.)*6,5,5,[RED,Color("ace85e"),CYAN,GOLD][j])
	txt(117,305,"开始",13,WHITE);hot(92,289,61,23,"start")
	var active=app if app!="" else tucked
	if active!="":
		var label="记事本" if active=="cards" else NAMES[APPS.find(active)]
		xp(159,292,98,18,label,"min" if app!="" else "resume",true)
	txt(272,305,"Esc 返回   F5 存档",11,WHITE)
	rect(406,291,142,21,Color("148bd6"));icon(0,411,292,18);hot(406,291,28,21,"qq")
	if unread and int(age*3)%2==0:draw_circle(Vector2(426,295),3,Color("fb4941"))
	txt(437,305,"8月2日  20:%02d"%mini(59,8+maxi(int(age/16.),data.talk.size())),12,WHITE)
	if menu:
		hot(92,20,456,269,"start")
		box(94,98,151,191,WIN,BLUE);rect(95,99,149,26,BLUE);txt(108,117,"暑假里的我",13,WHITE)
		for i in 6:xp(98,126+27*i,143,26,NAMES[i],APPS[i])

func chat_key(code:int) -> void:
	if echo_age>0:return
	if page<data.talk.size():
		if code in [KEY_ENTER,KEY_SPACE]:page=data.talk.size()
		return
	if page==3:
		if code in [KEY_ENTER,KEY_KP_ENTER]:tap("mine" if data.talk[2]==0 else "home")
		return
	if code==KEY_BACKSPACE:draft=draft.left(-1);typo=0.;return
	if code in [KEY_ENTER,KEY_KP_ENTER]:send_chat();return
	var c=keychar(code)
	if c.is_empty():return
	for choice in CHAT.CHOICES[page]:
		if choice[3].begins_with(draft+c):draft+=c;typo=0.;snd.key();return
	typo=.45;snd.play("miss")

func send_chat() -> void:
	if echo_age>0 or page!=data.talk.size() or page>=3:return
	for i in 2:
		if draft!=CHAT.CHOICES[page][i][3]:continue
		if page==0:data.reply=i
		if page==1:data.promise=(i==0)
		data.talk.append(i);GameLedger.checkpoint();draft="";page+=1;typo=0.;saved=false;echo_age=.6;snd.play("message")
		return
	typo=.45

func chat_option(y:int,c:Array) -> void:
	var selected=not draft.is_empty() and c[3].begins_with(draft)
	var green=Color("198365")
	var blue=Color("245b9b")
	var w=wide(c[1],13)+10
	var x=115+wide(c[0],13)
	if selected:rect(108,y-16,324,25,Color("e2f6e8"))
	txt(115,y,c[0],13,BLACK);rect(x,y-13,w,18,green if selected else blue)
	txt(x+5,y+1,c[1],13,WHITE);txt(x+w+2,y,c[2],13,BLACK)
	var at=425-wide(c[3],15)
	txt(at,y,c[3],15,Color("70849f") if selected else blue)
	if selected:txt(at,y,draft,15,green);rect(at,y+3,wide(draft,15),2,green)

# Friend portraits and the two character showcases use the same sprites as the daytime store.
func portrait(tex,x,y,side):
	box(x-1,y-1,side+2,side+2,WHITE,LINE,false)
	var w=mini(tex.get_width(),tex.get_height())
	draw_texture_rect_region(tex,Rect2(x,y,side,side),Rect2(0,0,w,w))
func showcase(tex,y,tint,label):
	box(441,y,94,81,WHITE,LINE,false)
	for j in 8:rect(443,y+2+j*9,90,9,tint.lerp(WHITE,j/9.))
	rect(443,y+68,90,11,tint);rect(467,y+67,43,3,Color(.2,.27,.48,.22))
	for dot in [[11,30],[74,13],[79,45],[19,51]]:
		var x=443+dot[0];var top=y+dot[1];rect(x-2,top,5,1,WHITE);rect(x,top-2,1,5,WHITE)
	var width=roundi(66.*tex.get_width()/tex.get_height());stamp(tex,488-width*.5,y+3,width,66)
	center(488,y+79,label,10,DARK)
func chat_frame(who:String):
	var id={"小宇°":8,"Ben":7,"小禾":6,"小满":5}[who]
	var mood={8:"莪嘀丗堺，伱懂吥懂？",7:"Summer in China!",6:"手会说话，心也会。",5:"今天也要解开一道题。"}
	var friend_tex=asset("steps34/%d/idle"%id)
	win(98,25,444,258,"腾讯 QQ 2008    ·    与 "+who+" 聊天中")
	for i in 30:rect(100,48+i,440,1,Color("b9dfff").lerp(Color("eff8ff"),i/29.))
	portrait(asset("martian_face") if id==8 else friend_tex,107,51,24)
	draw_circle(Vector2(132,73),4,Color("53c642"));txt(142,68,who,14,DARK);txt(194,67,mood[id],11,BLUE)
	rect(104,79,332,201,WHITE);rect(104,178,332,19,SKY);rect(104,178,332,1,LINE)
	txt(113,192,"A",14,DARK);draw_circle(Vector2(142,187),7,GOLD)
	for x in [139,144]:rect(x,184,2,2,INK)
	line(139,189,142,191,INK);line(142,191,145,189,INK)
	txt(160,192,"表情   |   字体   |   发送图片",11,BLUE)
	center(488,69,"QQ 秀",12,DARK);showcase(friend_tex,80,Color("aedaff"),who)
	showcase(day.pose23(),163,Color("ffd7ae"),"我")
func qq() -> void:
	chat_frame("小宇°")
	if data.talk.size()>0:xp(444,247,90,25,"聊天记录" if page==data.talk.size() else "下一段","history")
	var y=93
	if page>0:
		txt(113,y,"我  "+CHAT.full(page-1,int(data.talk[page-1])),12,Color("197250"));y+=15
	txt(113,y,"小宇°  20:%02d"%(8+page),11,BLUE);y+=16
	if echo_age>0 and page==data.talk.size():
		txt(119,y,"对方正在输入…",13,BLUE);return
	for text in CHAT.lines(page,data):
		txt(119,y,text,12,BLACK);y+=15
	if page<data.talk.size():
		txt(116,224,"我  "+CHAT.full(page,int(data.talk[page])),13,Color("197250"))
		xp(277,242,148,27,"回车  回到最新消息","latest",true);return
	if page==3:
		if data.talk[2]==0:
			xp(114,228,177,31,"回车   去星石矿场","mine",true);xp(300,228,124,31,"晚点再玩","home")
		else:
			xp(114,228,177,31,"回车   回桌面","home",true);xp(300,228,124,31,"星石矿场","mine")
		return
	var ready=false
	for i in 2:
		var c=CHAT.CHOICES[page][i];chat_option(216+27*i,c)
		if draft==c[3]:ready=true
	rect(104,253,332,26,Color("e3f2ff"))
	var hint="敲关键词拼音选一句，再按回车" if draft.is_empty() else "已输入  "+draft+"   退格修改"
	if typo>0:hint="对照右边拼音再试试，退格可修改"
	txt(111,271,hint,11,RED if typo>0 else DARK)
	if ready:xp(342,255,91,22,"回车  发送","send",true)
	else:center(387,270,"发送",12,Color("8193aa"))

func _draw() -> void:
	hotspots.clear()
	if not visible or data.is_empty():return
	if second:august.draw(self);return
	if app=="end":ending()
	else:
		desktop()
		match app:
			"qq":qq()
			"mine":mine()
			"supply","shop","journal","cards","off":
				# Keep the old windows at native pixel size, moving their hit areas with them.
				panel_offset={"supply":-14,"shop":-6,"journal":-6,"cards":-5,"off":-15}[app]
				draw_set_transform(Vector2(0,panel_offset))
				match app:
					"supply":supply()
					"shop":shop_panel()
					"journal":journal()
					"cards":cards()
					"off":off()
				draw_set_transform(Vector2.ZERO)
				panel_offset=0
		if app!="mine":bar()
		if confirm55:hot(92,289,456,23,"cancel55")
		if delay>0:
			var w=wide(notice,12)+18;box(320-w*.5,260,w,24,Color("fff3bc"),Color("9b672f"));center(320,277,notice,12,INK)
	stamp(asset("room55"),0,0)
	center(612,69,"北京 2008",11,Color("712415"))
	center(611,68,"北京 2008",11,Color("ffc665"))




var ridge=preload("res://evening/ridge.gd").new()
func persist()->bool:return GameLedger.checkpoint()
