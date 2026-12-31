extends "res://summer/ink.gd"
const Shift = preload("res://summer/shift.gd")
var packs = preload("res://游戏流程/第1天/商品包装/包装图.gd").new()
const ITEMS=["悠悠球","拓麻歌子","MP4"]
const GOALS=[800,1200,1800]
const INTRO="第一单：用英文输入法敲 weilong"
const EVENING_SAVE="user://evening_preview.json"
const SAVE="user://v5_aug2_trial.json"
const MARKS={"candy":"rack/2/1","latiao":"rack/2/2","peng":"rack/2/3","gan":"rack/2/4","tang":"rack/1/5"}
const DIALOG={
 "invite":["小满 · 奥数小朋友","明天帮我妈看一天隔壁奶茶店吧！有工钱，晚上 QQ 见。","空格　说好了！",""],
 "card3":["干脆面小孩","今天是林冲！跟你说，明天我去奶茶店门口等你。","空格　还差武松",""],
 "late3":["干脆面小孩","我拆了自己带的面，是林冲！武松到底在哪儿啊？","空格　下次再抽",""],
 "wave":["姥姥","这是小禾。她用手比划，你照着按方向键就行。","空格　看她比划",""],
 "english":["Ben","Candy, please!　我想买糖。照着英文敲 candy 就好。","空格　试试看",""],
 "card2":["干脆面小孩","看这两把斧头，又是李逵！武松到底藏在哪包啊？","空格　明天接着找",""],
 "late2":["干脆面小孩","我自己带了包面。拆出来是李逵，还差武松呢。","空格　明天再来",""],
 "meet":["陌生的网名","莪婹①包夶緬筋，伱看嘚慬吥？","1　大面筋","2　大白兔"],
 "qq":["火星文小孩","你居然看得懂！记下我的 QQ，晚上八点，别隐身啊。","空格　收好纸条",""],
 "qq_late":["柜台上的纸条","「莪先迲踢球啦！QQ 號留給伱，晚仩見。」","空格　收好纸条",""],
 "card":["干脆面小孩","又是鲁智深！我就差一张武松了。明天再来一包。","空格　明天见",""],
 "card_late":["干脆面小孩","我拆了自己带的那包。又是鲁智深！明天早点来。","空格　明天见",""]}
@onready var shop=$"../Room"
@onready var snd=$"../Sound"
@onready var night=$"../Night"
var sim
var lesson36=preload("res://summer/lesson36.gd").new()
var audio20=preload("res://summer/day_audio.gd").new()
var feedback=preload("res://summer/feedback.gd").new()
var mode:="wish"
var previous:=""
var gallery_day:=0
var wish:=0
var age:=0.
var prompt:=""
var prompt_time:=0.
var dialogue:=""
var error_age:=0.
var cash=preload("res://summer/cash60.gd").new()
var popups:Array=[]
var hidden_goods:Array=[]
var sunset=preload("res://summer/sunset.gd").new()
var basket:=Node2D.new()
var crowd:=Node2D.new()
var diners:Array[Node2D]=[]
var arms:=Node2D.new()
var muted:=false
var save_data:Dictionary={}
# Read-only bridge for the previous independent build. Never write its user folder.
var first_night:Dictionary={}
var second_night:Dictionary={}
func load_second_night():
	var root=ProjectSettings.globalize_path("user://").trim_suffix("/").get_base_dir()
	for build in ["70","69","68","67","66","65","64","63","62","61"]:
		var path=root.path_join("SummerShop_August"+build+"/v5_aug2_trial.json")
		if not FileAccess.file_exists(path):continue
		var a=JSON.parse_string(FileAccess.get_file_as_string(path))
		if a is Dictionary and a.get("day")==2 and a.get("version")==1 and a.has_all(["cash","wish","upgrades","flag","board","talk","tickets","wins","fruit_best","fruit_stars"]):second_night=a;return
func load_first_night() -> void:
	var legacy=ProjectSettings.globalize_path("user://").trim_suffix("/").get_base_dir().path_join("SummerShop_Evening60_Day1/v5_aug2_trial.json")
	if not FileAccess.file_exists(legacy):return
	var record=JSON.parse_string(FileAccess.get_file_as_string(legacy))
	if not record is Dictionary or record.get("version")!=1 or record.get("preview53",false):return
	if not record.has_all(["wish","cast23","upgrades","talk","promise","board","cash","mine_stars","mine_best","games"]):return
	if record.wish not in ITEMS or not record.upgrades is Array or not record.talk is Array:return
	first_night=record
var testing:=false
var fast41:=true
var notice41:=0.
var card_rects:Array=[]
var protected_rects:Array=[]
var active_line:=Rect2()
var seed_id:=0
var current_stock:Node2D
var taking_from_jar:=false
var pull_point:=Vector2.ZERO
var gallery_time:=1
var ambience=AudioStreamPlayer.new()
func summer_sound(evening:bool) -> void:
	var track: AudioStreamWAV = load("res://summer/assets/crickets.wav" if evening else "res://summer/assets/trees.wav").duplicate()
	track.loop_mode=AudioStreamWAV.LOOP_FORWARD
	track.loop_begin=0
	track.loop_end=roundi(track.get_length()*track.mix_rate)
	ambience.stream=track
	ambience.volume_db=-14. if evening else -11.
	ambience.play()

# First two summer outfits. Source art faces left; shop mirror points toward the customer.
const CAST23=["M3","F2"]
var actor23:=0
func pose23(frame:=0) -> Texture2D:
	return asset("summer26/%s_%d"%[CAST23[actor23],frame])
func stand23(p:Vector2,mirror:bool) -> void:
	clear35()
	var body=shop.shop.get_node("Clerk/Body")
	body.region_enabled=false;cell38=-1;body.texture=pose23();body.scale=Vector2(.5,.5)
	body.offset=Vector2(-2*int(body.texture.get_width()/4.),-158)
	shop.base.stand(p,mirror)
func choose23() -> void:
	mode="cast";crowd.show();arms.hide();sim.kids.clear()
	sim.kids.append({"who":8,"pos":Vector2(309,279),"path":[],"phase":"wait","step":0.})
	stand23(Vector2(266,210),true);crowd.queue_redraw();queue_redraw()
# F9 is an isolated evening sample. It never replaces a real day or its save.
func try_evening53() -> void:
	var sample=Shift.new()
	sample.sales=520;sample.served=40;sample.returns=3;sample.friend=true;sample.card=true
	sample.end_day()
	var a=sample.ledger
	a.merge({"version":1,"wish":ITEMS[0],"goal":GOALS[0],"cast23":actor23,"preview53":true})
	enter_night(a)

func start_august(record:Dictionary) -> void:
	var before=record.duplicate(true)
	actor23=clampi(int(before.get("cast23",0)),0,1)
	welcome();trial55=-1;sim=preload("res://summer/aug3.gd").new();sim.second=true;sim.yesterday=before
	begin(ITEMS.find(before.wish))
func start_third(record:Dictionary):
	var from_night=record.duplicate(true);actor23=clampi(int(from_night.get("cast23",0)),0,1)
	welcome();trial55=-1;sim=preload("res://summer/aug4.gd").new();sim.second=true;sim.yesterday=from_night
	begin(ITEMS.find(from_night.wish))
func demo_third():
	var sample={"version":1,"day":2,"cash":238,"wish":ITEMS[0],"goal":GOALS[0],"cast23":actor23,"preview53":true,"talk":[1,0,0],"tickets":0,"wins":0,"upgrades":[1,2,4],"board":true,"flag":true,"promise":true,"mine_best":260,"mine_stars":3,"games":2,"fruit_stars":3,"fruit_best":10}
	start_third(sample)
func demo_orchard() -> void:
	demo_august();sim.end_day();var a=sim.ledger
	a.merge({"version":1,"wish":ITEMS[0],"goal":GOALS[0],"cast23":actor23})
	enter_night(a);night.app="mine"
func demo_august() -> void:
	var demo=Shift.new();demo.sales=520;demo.served=40;demo.returns=3;demo.friend=true;demo.card=true;demo.end_day()
	var a=demo.ledger;a.cash-=40;a.board=true;a.promise=true;a.upgrades=[2];a.mine_stars=2
	a.merge({"version":1,"wish":ITEMS[0],"goal":GOALS[0],"cast23":actor23,"preview53":true,"talk":[0,0,1]})
	start_august(a)
func pick23(code:int) -> void:
	if not testing:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:GameLedger.start_week(actor23);return
		if code not in [KEY_1,KEY_2,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB]:return
	if code==KEY_F2:sunset.preview(self);return
	if code==KEY_F3 and not second_night.is_empty():start_third(second_night);return
	if code==KEY_F5:demo_third();return
	if code==KEY_F6:demo_orchard();return
	if code==KEY_F7 and not first_night.is_empty():start_august(first_night);return
	if code==KEY_F8:demo_august();return
	if code==KEY_F9:try_evening53();return
	if code==KEY_ESCAPE:get_tree().quit();return
	if code==KEY_F10 and not save_data.is_empty():enter_night(save_data.duplicate(true));return
	if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		crowd.hide();sim.kids.clear();mode="wish";stand23(Vector2(308,190),false);hotspots.clear();queue_redraw();return
	if code in [KEY_1,KEY_2]:actor23=code-KEY_1
	elif code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_TAB]:actor23=1-actor23
	else:return
	stand23(Vector2(266,210),true);queue_redraw()
func draw_cast23() -> void:
	box(10,10,182,25,COAL,AMBER,false);txt(19,27,"暑假第一天  /  姥姥的小卖部",12,PAPER)
	box(369,35,260,288,PAPER,COAL);rect(371,37,256,3,RED)
	txt(384,63,"暑假第一天",12,RED);txt(505,63,"2008 年 8 月 2 日",12,MUTED)
	center(499,92,"谁来帮姥姥看店？",19,INK)
	for i in 2:
		var x=384+119*i;var chosen=actor23==i
		var hover=hot(x,107,111,130,str(KEY_1+i))
		box(x,107,111,130,MILK,RED if chosen else (AMBER if hover else Color("cba673")),false)
		var tex=asset("summer26/%s_0"%CAST23[i])
		stamp(tex,x+55-floori(tex.get_width()*.25),119,tex.get_width()*.5,79)
		if chosen:rect(x+1,210,109,26,RED)
		center(x+55,228,"1   橘衬衫" if i==0 else "2   红格裙",14,MILK if chosen else INK)
	center(499,259,"方向键换人，看看站在柜台后的样子",12,MUTED)
	button(384,273,230,32,"回车   选好啦，去看店",str(KEY_ENTER),true)
	if not testing:return
	button(12,69,185,29,"F2   黄昏预览",str(KEY_F2))
	if not second_night.is_empty():button(12,105,185,29,"F3   续第二晚进第三天",str(KEY_F3),true)
	button(12,141,185,29,"F5   第三天体验局",str(KEY_F5),true)
	button(12,177,185,29,"F6   泡泡果园",str(KEY_F6),true)
	if not first_night.is_empty():button(12,213,185,29,"F7   从 60 版继续第二天",str(KEY_F7),true)
	button(12,249,185,29,"F8   第二天体验局",str(KEY_F8),true)
	button(12,285,185,28,"F9   直接体验第一晚",str(KEY_F9),true)
	if not save_data.is_empty():button(12,319,185,28,"F10   继续上次保存的夜晚",str(KEY_F10))

func _ready() -> void:
	testing=OS.get_cmdline_user_args().has("--timing41") or OS.get_cmdline_user_args().has("--test-summer") or OS.get_cmdline_user_args().has("--check-build")
	add_child(ambience)
	add_child(audio20)
	shop.playing=true;shop.set_process_unhandled_key_input(false)
	basket.name="CounterStockBasket"
	shop.shop.get_node("Case").add_child(basket)
	basket.global_position=Vector2.ZERO
	basket.draw.connect(draw_basket)
	sunset.bind(self)
	var clerk=shop.shop.get_node("Clerk")
	clerk.add_child(shoes35);clerk.move_child(shoes35,clerk.get_node("Body").get_index());shoes35.draw.connect(draw_clerk35)
	shop.shop.add_child(crowd);crowd.draw.connect(draw_kids)
	for slot in 2:
		var stool=shop.station.seats.get_child(slot)
		var guest=Node2D.new();guest.name="EatingGuest"
		stool.add_child(guest);diners.append(guest)
		guest.draw.connect(draw_diner.bind(guest,slot))
	shop.shop.get_node("Clerk").add_child(arms);arms.draw.connect(draw_hand)
	welcome(testing)
	if testing:call_deferred("tests")

# The crate holds a small screw eye; the tether follows the grip, not the bottle.
func opener36() -> void:
	if mode not in ["play","pause","help"] or sim==null:return
	var at:Vector2=sim.OPENER
	var press=sim.motion=="pickup" and sim.work.get("action","")=="qizi" and not sim.work.k.has("tray")
	var active=sim.kids.any(func(k):return k.get("cat","")=="qizi" and k.phase not in ["out","drink"])
	var rot=.54+(.51*smoothstep(0.,.14,.23-sim.phase_time) if press else 0.)
	var hook=at+Vector2(-6,17);var eye=at+Vector2(0.,15.).rotated(rot)
	basket.draw_set_transform(hook,0.,Vector2(.5,.5));basket.draw_texture(asset("hook44"),Vector2(-7,-7))
	basket.draw_set_transform(Vector2.ZERO)
	var bend=eye.lerp(hook,.5)+Vector2(-1.,1.5)
	for p in [eye,hook]:
		basket.draw_line(p,bend,Color("341910"),1.5);basket.draw_line(p-Vector2(0,.5),bend-Vector2(0,.5),Color("cc8d4e"),.5)
	var tex=asset("opener44_lit" if active else "opener44")
	for shadow in [true,false]:
		basket.draw_set_transform(at+(Vector2(-1.5,1.5) if shadow else Vector2.ZERO),rot,Vector2(.5,.5))
		basket.draw_texture(tex,Vector2(-11,-9),Color(.12,.04,.02,.51) if shadow else Color.WHITE)
	basket.draw_set_transform(Vector2.ZERO)

func draw_basket() -> void:
	if sim==null or shop.art.box.visible or not shop.filled or shop.options.previous_counter:return
	if shop.layout not in [1,2]:return
	if sim.second:sim.stock.draw_basket(self,basket)
	opener36()

func welcome(choose:=false) -> void:
	sunset.reset(shop)
	shop.station.seats.position.y=0
	for guest in diners:guest.hide()
	snd.radio56=false
	ground_hint29=0.;notice41=0.
	audio20.reset();lesson36=preload("res://summer/lesson36.gd").new()
	feedback.clear()
	summer_sound(false)
	mode="wish";age=0.;dialogue="";night.hide();shop.show();show();cash.clear();popups.clear();prompt_time=0.;error_age=0.
	for a in hidden_goods:a[0].show()
	hidden_goods.clear();current_stock=null;taking_from_jar=false;sim=Shift.new();grip27=Vector2.ZERO;release27=Vector2.ZERO;seed_id=seed_id+1 if (testing or GameLedger.qa) else int(Time.get_ticks_usec()%1000000);basket.queue_redraw()
	shop.soda.act("refill");shop.base.box.refill();shop.base.box.slide(0,true)
	for node in shop.layers.fair.get_children():
		if node.name.begins_with("Flag"):node.hide()
	shop.people=true;shop.filled=true;shop.wind=true;shop.playing=true;shop.apply(1);shop.art.grill.marks=true;shop.modulate=Color.WHITE
	shop.refined=true;shop.shelf_b=true;shop.set_hour(.04);shop.wall_set.set_time(480);shop.collect_flash=0.;shop.shop.get_node("Customers").hide()
	stand23(Vector2(308,190),false)
	crowd.hide();arms.hide();snd.set_mood("class");snd.set_music(true);queue_redraw()
	if choose:choose23()

# A shop preview uses a disposable shift, never the ledger behind the evening.
var trial55:=-1
var previous_speed55:=true
func try_item55(i:int) -> void:
	previous_speed55=fast41
	welcome();trial55=i
	begin(ITEMS.find(night.data.wish))
	if i==4:sim.perks=night.data.upgrades.duplicate()
	elif i<4:sim.perks=[i]
	snd.radio56=sim.RADIO in sim.perks
	snd.beat56=0
	if i in [2,5]:
		# Matched close-of-day samples, 3 bottles dropped at different times.
		sim.kids.clear();sim.opening=false;sim.card=true;sim.friend=true;lesson36.skip()
		sim.next_story=sim.STORY.size();sim.next_spawn=999.;sim.last_chime=3
		for age56 in [9.,5.,0.]:
			sim.t=sim.LENGTH-4.-age56
			shop.soda.act("qishui");shop.soda.act("qizi");sim.add_bottle()
		sim.t=sim.LENGTH-4.;sync_scene()
		toast("提篮会一直保管到收摊。" if i==2 else "每只空瓶限时 %d 秒，先退最早的。"%int(sim.WINDOW56),3.)

func return_from_trial55() -> void:
	snd.radio56=false
	trial55=-1;fast41=previous_speed55;mode="night";hide();shop.hide();crowd.hide();arms.hide()
	summer_sound(true);snd.set_music(false);night.show();night.hotspots.clear();night.queue_redraw()
	if sim.closed:night.msg("试用结束：退了 %d 瓶，拿回 %d 角。"%[sim.returns,sim.returns])

func draw_bottles56() -> void:
	var count=sim.due.size()
	if sim.has_basket():
		stamp(asset("prize56_2"),93,293,29,29)
		box(121,300,32,19,COAL,AMBER,false);center(137,314,"×%d"%count,12,PAPER)
	elif count>0:
		var pulse:=0.5+0.5*sin(age*10.0)
		for j in count:
			var secs=ceili(maxf(0.,sim.due[j]-sim.t))
			var urgent=secs<=5
			var tint=Color("ff5a3c").lerp(Color("ffe070"),pulse) if urgent else AMBER
			var left=90+j*32
			var lift=roundi(2.0*sin(age*12.0+j)) if urgent else 0
			box(left,304-lift,31,21,Color("5a2018") if urgent else COAL,tint,false);center(left+15,318-lift,"%d秒"%secs,11,tint)
			rect(left+2,321-lift,ceili(27*clampf((sim.due[j]-sim.t)/sim.WINDOW56,0.,1.)),2,tint)
		box(90,283,106,18,Color("5a2b1c"),Color("ffcf60").lerp(Color("ff6e4a"),pulse),false)
		center(143,296,"空瓶! 敲 huishou",11,PAPER)
	if sim.RADIO in sim.perks:
		stamp(asset("prize56_3"),279,201,24,24);txt(305,209+roundi(2*sin(age*5)),"♪",13,AMBER)
	if sim.final_pickup and count>0:
		if sim.has_basket():
			return_sign57(count)
			return
		var headline="还有 %d 只空瓶，最早一只剩 %d 秒"%[count,ceili(maxf(0.,sim.due[0]-sim.t))]
		box(182,116,276,105,PAPER,INK);center(320,141,headline,15,INK)
		center(320,163,"一次退一瓶，过期就没了。",12,RED)
		box(250,173,140,25,COAL,AMBER,false);var x=320-wide("huishou",17)*.5
		txt(x,191,"huishou",17,MILK);txt(x,191,sim.typed,17,AMBER)
		center(320,214,"F3   不退了，直接收摊",11,MUTED)

# The sign uses the live reservation count, never a second bottle or payout ledger.
func return_sign57(count:int) -> void:
	rect(0,0,640,332,Color(.10,.047,.026,.46))
	stamp(asset("soda57_sign"),132,76)
	var glass=asset("soda57_glass")
	var entered=sim.typed.length()
	var spacing=mini(36,106/maxi(1,count))
	for i in count:
		var side=(i-(count-1)*.5)*spacing
		var tilt=clampf(side*.004,-.17,.17)
		var lift=2 if entered>0 and i==posmod(entered-1,count) else 0
		draw_set_transform(Vector2(216+side,185+roundi(absf(side)*.30)-lift),tilt)
		stamp(glass,-16,-86,32,91)
	draw_set_transform(Vector2.ZERO)
	stamp(asset("soda57_basket"),144,156)
	center(382,115,"整篮退瓶",20,Color("852514"));center(381,113,"整篮退瓶",20,Color("fff3c9"))
	center(330,156,"%d 只空瓶"%count,16,Color("215143"))
	txt(399,156,"退",16,INK);center(430,158,str(count),25,RED);txt(445,156,"角",16,INK)
	var word=sim.SPECIAL.empty[1]
	for i in word.length():
		var cx=381+(i-3)*22
		var ink=Color("fff2ce")
		if i<entered:
			rect(cx-9,177,19,22,Color("ae6629"));rect(cx-9,176,19,21,Color("ffd673"));ink=Color("492518")
		elif i==entered:
			var next_color=Color("ff8266") if error_age>0 else Color("ffd673")
			rect(cx-8,198,17,2,next_color);ink=next_color
		center(cx,193,word[i],18,ink)
	center(344,226,"F3",12,INK);txt(362,226,"跳过退瓶",12,Color("805538"))


func reading56(k:Dictionary) -> void:
	if sim.reader<0 or k.get("id",-1)!=sim.reader or k.phase!="wait":return
	var scale56=clampf(.78+(k.pos.y-152.)*.00185,.78,1.05)
	var p=k.pos.round()+Vector2(-13,-height28(k)*scale56*.48).round()
	crowd.draw_rect(Rect2(p,Vector2(19,11)),Color("803720"))
	crowd.draw_rect(Rect2(p+Vector2(1,1),Vector2(8,8)),PAPER)
	crowd.draw_rect(Rect2(p+Vector2(10,1),Vector2(8,8)),MILK)
	crowd.draw_rect(Rect2(p+Vector2(3,3),Vector2(4,3)),Color("22716a"))
	var flip=roundi(7*cos(sim.book_time*5.))
	crowd.draw_rect(Rect2(p+Vector2(9+mini(flip,0),-1),Vector2(absi(flip)+1,9)),Color("edce96"))
	for dx in [-1,16]:crowd.draw_rect(Rect2(p+Vector2(dx,6),Vector2(4,4)),Color("efac73"))


var auto_guide:=true
var guide_open:=false
const PICTURES=["latiao","gan","peng","candy","tang","bing","soda","qizi","sausage","draw","noodle","flag"]
func draw_guidebook():
	hotspots.clear();rect(0,0,640,360,Color(.08,.04,.02,.58))
	box(63,20,514,321,Color("f6e6ba"),COAL);box(67,24,506,313,PAPER,MUTED,false)
	rect(69,26,502,37,Color("28584b"));txt(88,51,"姥姥的看店小抄",18,MILK);txt(394,49,"营业暂停  ·  按 8 再看",12,AMBER)
	var count=12 if sim.third else (10 if sim.second else 8)
	center(320,83,"看头顶图案认商品，找亮着的货签，敲货签上的拼音。" if sim.second else "看头顶的包装，找到同样图案的亮签，敲出商品拼音。",14,INK)
	for i in count:
		var x=87+i%4*119;var y=94+floori(i/4.)*42;var key=PICTURES[i]
		box(x,y,111,37,Color("fffae0"),Color("d4b079"),false)
		if not sim.second and key!="qizi":
			var code:String="qishui" if key=="soda" else sim.stock.shelf[key][1]
			stamp(packs.orders[code],x+4,y,36,36)
		else:feedback.symbol(self,key,x+21,y+18,27)
		var name76=feedback.LABEL[key] if key!="qizi" else "开瓶"
		var action={"soda":"qishui","qizi":"qizi","draw":"chou","flag":"fuwa"}.get(key,"")
		center(x+72,y+(17 if action!="" else 24),name76,14,INK)
		if action!="":center(x+72,y+31,action,12,RED)
	var hints=["第一单是辣条。找到「卫龙」，照着敲 weilong。","绿条是耐心。条快空了，先给这位小朋友拿货。"]
	if sim.second:hints=["烤肠卖 3 元。红签嘀嘀响，赶紧翻面或递出！","看见抽奖板敲 chou，一次收 5 角，三个大奖出完就收板。"]
	if sim.third:hints=["泡面 5 元一碗，泡坨了只收一半。福娃敲 fuwa，一只 1 元。","小橘刚进门就能赶走，打它头上那个字的拼音。"]
	for i in 2:center(320,(240 if sim.second else 206)+i*21,hints[i],13,RED if i==0 else INK)
	button(215,287,210,32,"回车　我记住啦",str(KEY_ENTER),true)

func begin(i:int) -> void:
	guide_open=trial55<0 and auto_guide
	previous38={};wish=clampi(i,0,2);sim.setup(self,802 if testing else Time.get_ticks_msec());mode="play";age=0.;crowd.show();arms.show();sync_scene();queue_redraw()

func toast(s:String,period:=2.45) -> void:
	prompt=s;prompt_time=period
func fly(p:Vector2,s:String) -> void:popups.append({"p":p,"text":s,"left":.86})
func pickup_point(cat:String) -> Vector2:
	current_stock=null
	taking_from_jar=false
	# In a rush use the actual nearest jar. A loose sweet is taken, never the jar itself.
	if cat=="candy" and sim.backlog()>1:
		var lip:Vector2=shop.options.nearest_jar(sim.foot)
		if lip!=Vector2.ZERO:
			taking_from_jar=true
			pull_point=lip
			return sim.lane(lip.x-13.)
	var list:Array=shop.shelf_items[MARKS[cat]]
	var packet=list[0]
	for it in list:
		if it.visible:
			packet=it
			break
	current_stock=packet
	var tex:Texture2D=packet.get_node("Ink").texture
	pull_point=(packet.global_position+tex.get_size()*.5).round()
	var x=clampf(pull_point.x+21.,89.,371.)
	return Vector2(x,96.+.91*36.+(416.-x)*3./7.).round()

func pick(k:String) -> void:
	if not MARKS.has(k):return
	if taking_from_jar:
		taking_from_jar=false
	elif is_instance_valid(current_stock) and current_stock.visible:
		current_stock.hide()
		hidden_goods.append([current_stock,2.35])
	else:return
	shop.collect_anchor=pull_point
	shop.collect_flash=.30

# Leg layer is a sibling of the original clerk, behind the upper sprite and the pickup hand.
var shoes35:=Node2D.new()
# Direction preview affects only the two clerks. Latch the camera-facing side per leg of the trip.
var back_enabled37:=true
func away37(delta:Vector2) -> bool:
	return back_enabled37 and delta.y< -2. and delta.y< -.14*absf(delta.x)
var trail35:Dictionary={}
var feet35:Dictionary={}
func weight36(g:Dictionary) -> float:
	# Lowest shortly after heel contact, highest at midstance. No oscillation while stationary.
	return .82*cos(TAU*(g.t-.075))-.18
# 38: a distance-indexed cel, not a clock driving a second pair of legs.
var use38:=true
var pins38:Dictionary=preload("res://summer/assets/summer26/steps38.json").data
var cell38:=-1
var previous38:={}
var pivot38:=false
func plan38(k:Dictionary,delta:Vector2) -> void:
	var track:Dictionary=k.shoe29
	var steep=absf(delta.y)/maxf(1.,absf(delta.x))
	var span=(25. if actor23==0 else 23.)
	# Drawn for the long aisle. The short corner at the bottle crate still uses 37.
	k.full38=use38 and back_enabled37 and k.path.size()==1 and steep>=.22 and steep<=.50 and absf(delta.x)>=span*1.7
	if not k.full38:return
	var count=maxi(2,roundi(absf(delta.x)/span))
	track.count=count;track.span=delta.length()/count;track.marks=[]
	var flip=-track.side*(-1 if k.rear37 else 1)
	var lane=3. if actor23==0 else 2.5
	for j in count+1:
		var offset=Vector2(flip*(lane if j%2==0 else -lane),-.5 if j%2==0 else -5.)
		var pin=(k.pos+delta*float(j)/count+offset).snapped(Vector2(.5,.5))
		track.marks.append({"pin":pin,"angle":0.,"size":1.,"rear37":k.rear37})
	k.turn38=sim.motion=="carry" and (k.rear37 and k.phase=="out" and sim.work.action!="bing" or sim.work.action=="bing" and k.phase=="enter")
	k.start38=sim.motion=="walk" and k.rear37

func sheet38(body:Sprite2D,name38:String,cell:int,delta:=Vector2.ZERO) -> void:
	body.texture=asset("summer26/"+name38)
	body.region_enabled=true;body.region_rect=Rect2((cell%16)*128,int(cell/16)*184,128,184)
	body.offset=Vector2(-64,-168)+delta;cell38=cell

func stride38(body:Sprite2D,k:Dictionary,g:Dictionary,origin:Vector2,held:bool,tag:String) -> void:
	var track:Dictionary=k.shoe29
	# Index by the distance to this contact rather than normalising a short last step.
	var lane_px=6. if tag=="M3" else 5.
	var span_px=25. if tag=="M3" else 23.
	var side_px=lane_px*(1 if g.n%2==0 else -1)*(-1 if k.rear37 else 1)
	var dx=(g.plant.pin.x-k.pos.x)*track.side*2.+side_px
	var at=clampi(roundi(16.-16.*dx/span_px),16 if g.n==0 else 0,16 if g.n==track.count else 32)
	var idx=at
	if g.n==0:idx=33+at-16
	if g.n==track.count:idx=50+at
	if g.n%2==1:idx+=67
	if g.n==0 and (k.turn38 or k.start38):idx=138+at-16
	if g.n==1 and k.turn38 and at<15:idx=155+at
	var name38=tag+("_rear_" if k.rear37 else "_front_")+("hold38" if held else "walk38")
	var pin=pins38[name38][idx]
	var local=Vector2(-track.side*pin[0],pin[1])
	# Anchor the sole, including the half-unit intervals in the source raster.
	var correction=((g.plant.pin-origin)*2.-local).round()
	sheet38(body,name38,idx,correction)
	g.drawn38=origin+(local+correction)*.5
	var second=idx-67 if idx>=67 and idx<134 else idx
	if idx>=155:second=idx-155
	elif idx>=138:second=idx-138+33
	var start=second>=33 and second<50
	var end=second>=50
	var q=clampf((second-(50 if end else 33 if start else 0))/(16. if start or end else 32.),0.,1.)
	# Start and gather steps have a shorter arc than the middle of the walk.
	var lane=3. if tag=="M3" else 2.5
	var other=Vector2((1 if g.n%2==0 else -1)*track.side*lane*(-1 if k.rear37 else 1),-5. if g.n%2==0 else -.5)
	if start:g.swing.pin=(k.pos38+other).lerp(track.marks[1].pin,smoothstep(.02,.96,q))
	if end:g.swing.pin=track.marks[-2].pin.lerp(k.path.back()+other,smoothstep(.02,.96,q))

func show38(body:Sprite2D,walking:bool) -> void:
	cell38=-1;pivot38=false
	var tag=CAST23[actor23]
	if walking:
		if trail35.get("full38",false):
			stride38(body,trail35,feet35,body.position,sim.held!="",tag)
			pivot38=cell38>=138
		return
	if not previous38.get("full38",false):return
	var back=previous38.rear37
	var i=-1
	if sim.motion=="pickup" and sim.work.action not in ["soda","qizi","empty"]:
		if back and sim.work.action=="bing":i=135 if sim.phase_time<.08 else 136
		elif not sim.facing and not back:i=134
	elif sim.motion=="carry" and back:i=136
	elif sim.motion=="pass" and back and sim.phase_time>.19:i=135
	elif sim.motion=="walk":i=136 if back else 134
	if i>=0:
		sheet38(body,tag+"_front_walk38",i);pivot38=true

func shadow38(canvas:Node2D,g:Dictionary) -> void:
	for mark in [g.plant,g.swing]:
		var pressure=1. if mark==g.plant else clampf(1.-g.lift/3.6,0.,1.)
		canvas.draw_set_transform(mark.pin,0.,Vector2(1.,.25))
		canvas.draw_circle(Vector2.ZERO,6.25,Color(.12,.05,.03,.26*pressure))
		canvas.draw_circle(Vector2.ZERO,4.8,Color(.10,.04,.02,.58*pressure*pressure))
	canvas.draw_set_transform(Vector2.ZERO)

func clear35() -> void:
	trail35={};feet35={};shoes35.hide()
func track35() -> int:
	if sim.route.is_empty():
		if not trail35.is_empty():previous38=trail35
		clear35();return 0
	var id=9+actor23
	if trail35.is_empty() or trail35.who!=id or trail35.path.back()!=sim.route.back() or trail35.action!=sim.motion:
		var delta:Vector2=sim.route.back()-sim.foot
		trail35={"pos":sim.foot,"path":sim.route.duplicate(),"step":sim.stride,"who":id,"action":sim.motion,"phase":"out" if delta.x>=0. else "enter"}
		trail35.rear37=away37(delta)
		trail35.shoe29=plan29(trail35)
		trail35.pos38=sim.foot;plan38(trail35,delta)
	trail35.pos=sim.foot;trail35.step=sim.stride
	feet35=gait29(trail35);shoes35.show();shoes35.queue_redraw()
	return 1+int(feet35.i)
func render35(canvas:Node2D,id:int,g:Dictionary,at:Vector2,shade:Color) -> void:
	for mark in [g.plant,g.swing]:
		var lift=0. if mark==g.plant else g.lift
		canvas.draw_set_transform(mark.pin,0.,Vector2(1.,.24))
		var pressure=clampf(1.-lift/3.6,0.,1.)
		canvas.draw_circle(Vector2.ZERO,6.2,Color(.12,.05,.03,.22*pressure))
		canvas.draw_circle(Vector2.ZERO,4.5,Color(.10,.04,.02,.55*pressure*pressure))
	canvas.draw_set_transform(Vector2.ZERO)
	legs34(canvas,id,g,at,1.,g.side,shade)
func draw_clerk35() -> void:
	if feet35.is_empty():return
	if feet35.has("drawn38"):shadow38(shoes35,feet35);return
	var body=shop.shop.get_node("Clerk/Body")
	render35(shoes35,9+actor23,feet35,body.position+Vector2(0.,(body.offset.y+158.)*.5),body.self_modulate)

func rest35(k:Dictionary,size:float,shade:Color) -> void:
	var id:int=k.who;var at:Vector2=k.pos;var m=model34(id)
	var g={"n":0,"lift":0.}
	for near in [true,false]:
		var v=separation29(id,near)*Vector2(-1,1)
		var mark={"pin":(at+v*size).round(),"size":size,"angle":-.16}
		g["plant" if near else "swing"]=mark;footprint29(mark,-1.,0.)
	legs34(crowd,id,g,at,size,-1.,shade)
	var base=axis34(-1.,size);var joint=at+anchor34(m.joint)*size
	if k.phase!="drink":paint34(crowd,id,"arm",axis34(-1.,size,.08),at+Vector2(-6.,m.joint[1]-1.)*size,shade*Color(.78,.76,.75,1.))
	paint34(crowd,id,"top",base,at,shade)
	paint34(crowd,id,"arm",base,joint,shade);crowd.draw_set_transform(Vector2.ZERO)
	if k.phase=="drink":refresh35(k,shade,size,m)

func refresh35(k:Dictionary,shade:Color,size:float,m:Dictionary) -> void:
	var b=bottle31(k);var at:Vector2=k.pos
	var mouth=at+Vector2(-4.,-m.h+(17. if k.who==5 else 13.5))*size
	var target:Vector2=mouth+Vector2(0.,10.).rotated(b.angle)
	b.center=b.center+(target-(b.mouth+Vector2(0.,10.).rotated(b.angle)))*b.sip*(1.-b.drop)
	var shoulder=at+Vector2(-6.,m.joint[1]-1.)*size
	var rest=shoulder+Vector2(-1.,11.)*size
	var hand:Vector2=(b.center+Vector2(0.,1.-3.*b.sip).rotated(b.angle)).lerp(rest,smoothstep(.05,.84,b.drop))
	var elbow=shoulder.lerp(hand,.47)+Vector2(1.,2.7)*size
	limb29("kid31/arm",Vector2(27,15),Vector2(25,52),shoulder,elbow+Vector2(0,.6),size,-1.,shade,.14)
	limb29("kid31/arm",Vector2(27,15),Vector2(25,52),elbow,hand,size,-1.,shade,.14)
	bottle32(b,shade);crowd.draw_set_transform(hand);crowd.draw_circle(Vector2.ZERO,1.85*size,Color("e69463")*shade);crowd.draw_set_transform(Vector2.ZERO)



func sync_scene() -> void:
	for guest in diners:
		guest.visible=sim.third
		if sim.third:guest.queue_redraw()
	for k in sim.kids:
		if k.who in CAST43 and k.path.is_empty() and not k.has("arrive43"):k.arrive43=sim.t
		if (k.who in [1,2,3,4] or k.who in NEW34) and not k.path.is_empty() and (not k.has("shoe29") or k.shoe29.phase!=k.phase):k.shoe29=plan29(k)
	var body=shop.shop.get_node("Clerk/Body")
	var walking=not sim.route.is_empty()
	var frame=track35()
	var rise=roundf(weight36(feet35)*2.) if walking else 0.
	var down=dip32()
	body.region_enabled=false;body.texture=pose23(frame)
	if walking and trail35.rear37:
		var variant="loaded" if sim.held!="" else str(frame)
		body.texture=asset("summer26/%s_rear_%s"%[CAST23[actor23],variant])
	elif walking and sim.held!="":body.texture=asset("summer26/%s_loaded"%CAST23[actor23])
	if down>0:body.texture=asset("summer26/%s_down%d"%[CAST23[actor23],down])
	elif not walking and sim.motion=="" and sin(age*3.)>.2:
		body.texture=asset("summer26/%s_breath"%CAST23[actor23])
	# Never resample the face. All 158 source rows occupy the same raster at 2x.
	body.scale=Vector2(.5,.5)
	body.offset=Vector2(-2*int(body.texture.get_width()/4.),-158+rise)
	shop.base.stand(sim.foot,sim.facing)
	show38(body,walking)
	crowd.queue_redraw();arms.queue_redraw();basket.queue_redraw()
	shop.set_hour(clampf(sim.t/150.,.04,1.))
	sunset.apply(shop,sim.t*(sim.LENGTH/sim.shift_length()),false)
	shop.wall_set.set_time(wall_minutes())

func wall_minutes() -> int:
	return 480+floori(minf(sim.t,sim.LENGTH)*4.)

# Only presentation state. No extra time, orders or inventory in the visual handoff.
var grip27:=Vector2.ZERO
var release27:=Vector2.ZERO
func dip32() -> int:
	if sim.motion!="pickup" or sim.foot.y<=268 or sim.foot.x<=100:return 0
	# Deeper bend for the bottom crate, shallow reach with the opener. No extra simulation ticks.
	var reach=2 if sim.work.action=="qizi" else 4
	var t=clampf(1.-sim.phase_time/.23,0.,1.)
	return roundi(reach*smoothstep(0.,.42,t)*(1.-smoothstep(.62,1.,t)))

func shoulder27() -> Vector2:
	var sign_x=1 if sim.facing else -1
	var down=dip32()
	return sim.foot.round()+Vector2(sign_x*(8 if actor23==0 else 7),-45 if actor23==0 else -44)+Vector2(sign_x*int(down/2),down)*.5

func carry27() -> Vector2:
	return Vector2(15 if sim.facing else -15,-35)

func pickup27() -> Vector2:
	var goal:Vector2=pull_point
	var cat=sim.work.action
	if cat=="noodle":goal=Vector2(185+19*maxi(0,sim.work.get("index",3)-3),264)
	if cat=="sausage":goal=Vector2(218,212)
	if cat=="bing":goal=Vector2(427,102)
	if cat in ["soda","empty"]:goal=Vector2(94,265)
	if cat=="qizi":goal=sim.stock.PLACES[sim.work.k.tray] if sim.work.k.has("tray") else sim.OPENER+Vector2(0,10)
	var t=smoothstep(0.,.85,1.-sim.phase_time/(.36 if cat=="bing" else .23))
	var base=shoulder27()
	var start=sim.foot.round()+(grip27 if sim.held!="" and grip27!=Vector2.ZERO else Vector2(9 if sim.facing else -9,-32))
	return start.lerp(base+(goal-base).limit_length(24.),t).round()

func update_grip27(dt:float,old_motion:String,old_pick:Vector2) -> void:
	if sim.held=="":
		grip27=Vector2.ZERO;release27=Vector2.ZERO;return
	if old_motion=="pickup" and sim.motion!="pickup":grip27=old_pick-sim.foot.round()
	if grip27==Vector2.ZERO:grip27=carry27()
	if sim.motion in ["pass","place"]:
		if old_motion!=sim.motion:release27=sim.foot.round()+grip27.round()
	elif sim.motion!="pickup":grip27=grip27.move_toward(carry27(),dt*195.)

# One grip for the end of delivery, basket self-service and the customer's exit.
func receive27(k:Dictionary) -> Vector2:
	var scale27=clampf(.78+(k.pos.y-152.)*.00185,.78,1.05)
	var h=round(height28(k)*scale27)
	if k.lane==4:return (k.pos.round()+Vector2(-10,-h*.49-1)).round()
	return (k.pos.round()+Vector2(-8,-h*.47)).round()

func point27() -> Vector2:
	if sim.motion=="pickup":return pickup27()
	var at=sim.foot.round()+(grip27 if grip27!=Vector2.ZERO else carry27())
	if not sim.motion in ["pass","place"]:return at.round()
	var start=release27 if release27!=Vector2.ZERO else at.round()
	if sim.motion=="place":
		var t=smoothstep(0.,.96,1.-sim.phase_time/.22)
		return (start.lerp(sim.stock.PLACES[sim.work.slot],t)-Vector2(0,5*sin(PI*t))).round()
	var v=smoothstep(.02,.94,1.-sim.phase_time/.27)
	return (start.lerp(receive27(sim.work.k),v)-Vector2(0,7*sin(v*PI))).round()

func package_in_hand(cat:String, order:Dictionary) -> Texture2D:
	# 顾客点单时的商品随订单走，不读取已轮换到下一件的货架。
	if not sim.second and cat in sim.CATS and packs.hand.has(order.get("key","")):
		return packs.hand[order.key]
	return held_texture(cat)

func draw_hand() -> void:
	if mode in ["wish","gallery","night"] or sim==null:return
	if sim.held=="" and sim.motion!="pickup":return
	var base=shoulder27();var pos=point27()
	var baked=cell38>=0 and not pivot38
	if pivot38 and cell38>=138:
		# Bring the packet across the chest before the back is visible.
		var side=1. if sim.facing else -1.
		var reach=smoothstep(146.,168.,cell38)
		base=sim.foot.round()+Vector2(side*lerpf(-7.,2.,reach),-44.)
	elif cell38==135:base=sim.foot.round()+Vector2(5 if sim.facing else -5,-45)
	# The package continues across the glass after the clerk lets go.
	var palm=base+(pos-base).limit_length(24.)
	if sim.motion=="pass":
		var p=1.-sim.phase_time/.27
		var reach=Vector2(21,-35) if sim.work.k.lane!=4 else Vector2(18,-32)
		palm=palm.lerp(sim.foot.round()+reach,smoothstep(.10,.38,p))
		palm=palm.lerp(sim.foot.round()+Vector2(10,-33),smoothstep(.56,1.,p))
	palm=palm.round()
	var bend=maxf(.24,1.-base.distance_to(palm)/24.)
	var elbow=(base.lerp(palm,.46)+Vector2(2 if sim.facing else -2,8)*bend).round()
	for width in ([] if baked else [5,3]):
		var c=Color("79311c") if width==5 else Color("ec8a50")
		arms.draw_line(base,elbow,c,width);arms.draw_circle(elbow,width*.5,c);arms.draw_line(elbow,palm,c,width)
	if not baked:arms.draw_circle(palm,2.4,Color("883c23"));arms.draw_circle(palm,1.8,Color("ffc17b"))
	if sim.held!="" and sim.motion!="pass":
		var tex=package_in_hand(sim.held,sim.work.get("k",{}))
		if sim.second and sim.held=="bing" and sim.work.k.get("who",-1)==4:arms.draw_texture_rect(asset("kid33/ice"),Rect2(pos-Vector2(4.5,8),Vector2(9,16)),false)
		else:arms.draw_texture(tex,pos-(tex.get_size()*.5).round())


# The striped boy and collector use their own eight frames. Keep depth, speed, stock and sales independent.
const FOOTSTEP28=[-9.,-4.,0.,5.,11.,7.,2.,-3.]
const HAND28=[Vector2(-15,-31),Vector2(-12,-28),Vector2(-7,-29),Vector2(2,-30),Vector2(2,-30),Vector2(-4,-29),Vector2(-10,-29),Vector2(-14,-31)]
# Art in native left-facing coordinates, 2 source pixels / world unit.
const NEW34=[8,0,5,6,7]
var models34:Dictionary={}
func model34(id:int) -> Dictionary:
	if not models34.has(id):
		var f="res://summer/assets/steps34/%d/model.json"%id
		models34[id]=JSON.parse_string(FileAccess.get_file_as_string(f))
	return models34[id]
func anchor34(p:Array,j:=0) -> Vector2:return Vector2(p[j],p[j+1])
func axis34(side:float,size:float,angle:=0.) -> Transform2D:
	return Transform2D(Vector2(-.5*side*size,0.).rotated(angle),Vector2(0,.5*size).rotated(angle),Vector2.ZERO)
func paint34(canvas:Node2D,id:int,key:String,t:Transform2D,point:Vector2,shade:Color) -> void:
	t.origin=point-t.basis_xform(anchor34(model34(id)[key]))
	canvas.draw_set_transform_matrix(t);canvas.draw_texture(asset("steps34/%d/"%id+key),Vector2.ZERO,shade)
func joint34(canvas:Node2D,id:int,key:String,start:Vector2,end:Vector2,size:float,side:float,shade:Color) -> void:
	var anchors=model34(id)[key];var vec=anchor34(anchors,2)-anchor34(anchors)
	var long_axis=(end-start)/vec.length();var unit=vec.normalized()
	var normal=Vector2(long_axis.y,-long_axis.x).normalized()*.5*size*side
	var tr=Transform2D(long_axis*unit.x-normal*unit.y,long_axis*unit.y+normal*unit.x,Vector2.ZERO)
	paint34(canvas,id,key,tr,start,shade)
func leg34(canvas:Node2D,id:int,front:bool,mark:Dictionary,lift:float,body:Vector2,size:float,side:float,shade:Color) -> void:
	var m=model34(id);var pin:Vector2=mark.pin-Vector2(0,lift)
	var tr=axis34(side,mark.size,side*(mark.angle+.16)*(1. if lift>.1 else .52))
	var back=mark.get("rear37",false)
	var shoe="heel" if back else "shoe"
	var ankle=pin+tr.basis_xform(anchor34(m[shoe],2)-anchor34(m[shoe]))
	var across=-side if back else side
	var hip=body+Vector2((-1. if front else 1.)*across*m.hip[0],-m.hip[1])*size
	var rest=(anchor34(m.upper,2)-anchor34(m.upper)).length()+(anchor34(m.shin,2)-anchor34(m.shin)).length()
	var bend=clampf((rest*.5*size-hip.distance_to(ankle))*.62+lift*.77+.24,0.,5.1*size)
	var knee=hip.lerp(ankle,m.knee)+Vector2(side*bend,0)
	var color=shade if front else shade*Color(.81,.80,.79,1.)
	joint34(canvas,id,"shin",knee+(knee-ankle).normalized()*.75,ankle+Vector2(0,.8),size,side,color)
	paint34(canvas,id,shoe,tr,pin,color)
	joint34(canvas,id,"upper",hip-Vector2(0,.75),knee+Vector2(0,.7),size,side,color)
func legs34(canvas:Node2D,id:int,g:Dictionary,body:Vector2,size:float,side:float,shade:Color) -> void:
	var near=g.n%2==0
	leg34(canvas,id,false,g.swing if near else g.plant,g.lift if near else 0.,body,size,side,shade)
	leg34(canvas,id,true,g.plant if near else g.swing,0. if near else g.lift,body,size,side,shade)
	canvas.draw_set_transform(Vector2.ZERO)
func note34(k:Dictionary,dist:float,shade:Color) -> void:
	# Pass the folded note towards the counter during the first two steps. Never block movement.
	if dist>=62.:return
	var u=smoothstep(0.,50.,dist)
	var center=sim.LANES[k.lane].lerp(sim.lane(clampf(sim.LANES[k.lane].x-33.,160.,386.)),u)
	center+=Vector2(4.-8.*u,-42.+18.*u-sin(u*PI)*8.)
	var c=shade;c.a=1.-smoothstep(48.,62.,dist)
	crowd.draw_set_transform(center.round(),lerpf(-.35,.13,u),Vector2(.5,.5));crowd.draw_texture(asset("steps34/paper"),Vector2(-17,-11),c)
	crowd.draw_set_transform(Vector2.ZERO)
# 43: independent traces of the four approved full figures. One coordinate system per child.
const CAST43=[0,5,6,7]
func axes43(side:float,u:float,theta:=0.) -> Transform2D:
	return Transform2D(Vector2(side*u,0.).rotated(theta),Vector2(0,u).rotated(theta),Vector2.ZERO)
func part43(m:Dictionary,key:String,base:Vector2,local:Vector2,tr:Transform2D,tint:Color) -> void:
	tr.origin=base+tr.basis_xform(anchor34(m.parts[key])-local)
	tr.x*=2.;tr.y*=2.;crowd.draw_set_transform_matrix(tr)
	crowd.draw_texture(asset("steps34/%d/"%int(m.who)+key),Vector2.ZERO,tint)
func bone43(m:Dictionary,key:String,a:Vector2,b:Vector2,p:Vector2,q:Vector2,side:float,u:float,tint:Color) -> void:
	var axis=(b-a).normalized();var along=(q-p)/maxf(1.,b.distance_to(a))
	var cross=along.normalized().orthogonal()*side*u
	var tr=Transform2D(along*axis.x+cross*axis.y,along*axis.y-cross*axis.x,Vector2.ZERO)
	part43(m,key,p,a,tr,tint)
func leg43(m:Dictionary,j:int,mark:Dictionary,lift:float,body:Vector2,side:float,size:float,shade:Color,drive:float) -> void:
	var bone:Array=m.legs[j];var key="near" if j==0 else "far";var u:float=size*m.h/500.
	var hip=anchor34(bone);var knee=anchor34(bone,2);var ankle=anchor34(bone,4);var sole=anchor34(bone,6)
	var p=body+(hip-Vector2(m.cx,500))*Vector2(side,1.)*u
	var pin:Vector2=mark.pin-Vector2(0,lift)
	var roll=clampf((mark.angle+.20)*(.65 if lift>.1 else .28),-.29,.22)*side*drive
	var boot=axes43(side,mark.size*m.h/500.,roll)
	var q=pin+boot.basis_xform(ankle-sole)
	var a=hip.distance_to(knee)*u;var b=knee.distance_to(ankle)*u
	var bend=clampf((a+b-p.distance_to(q))*.43+lift*.74+.22*size,0.,4.8*size)
	var mid=p.lerp(q,a/(a+b))+Vector2(side*bend,0.)
	mid=(body+(knee-Vector2(m.cx,500))*Vector2(side,1.)*u).lerp(mid,drive)
	var color=shade if j==0 else shade*Color(.95,.94,.93)
	bone43(m,key+"Calf",knee,ankle,mid,q,side,u,color)
	part43(m,key+"Shoe",pin,sole,boot,color)
	bone43(m,key+"Thigh",hip,knee,p,mid,side,u,color)
func drink43(k:Dictionary,m:Dictionary) -> Dictionary:
	var b=bottle31(k);var u:float=m.h*depth29(k.pos.y)/500.
	var neck:Vector2=k.pos+(anchor34(m.neck)-Vector2(m.cx,500))*Vector2(-u,u)
	var point=neck+((anchor34(m.mouth)-anchor34(m.neck))*Vector2(-u,u)).rotated(b.tilt)
	b.center+=(point-b.mouth)*b.sip*(1.-b.drop);b.neck=neck;b.mouth=point
	return b
func receive43(k:Dictionary) -> float:
	if sim.motion=="pass" and sim.work.has("k") and sim.work.k.id==k.get("id",-700):return smoothstep(.30,.93,1.-sim.phase_time/.27)
	if k.phase=="booked" and k.has("tray") and k.cat!="qizi":return smoothstep(.30,.92,1.-k.take_left/.32)
	return 0.
func guest43(k:Dictionary,size:float,side:float,shade:Color) -> void:
	var m=model34(k.who);var at:Vector2=k.pos;var moving=not k.path.is_empty();var exit=k.phase=="out"
	var g:Dictionary;var dist=0.;var drive=0.;var swing=0.;var turn=0.;var body=at;var tail=0.
	var u:float=size*m.h/500.;var origin=Vector2(m.cx,500);var sip=k.phase=="drink";var b=drink43(k,m) if sip else {}
	var reach=receive43(k);var carry=exit and k.paid and not k.get("finished_meal",false) and k.product!="soda"
	if moving:
		g=gait29(k);dist=k.step-k.shoe29.start
		drive=smoothstep(0.,11.,dist)*smoothstep(0.,12.,at.distance_to(k.path.back()))
		if exit:turn=smoothstep(0.,17.*size,dist)
		var phase:float=(g.n+g.t-.5)*PI
		swing=sin(phase)*drive;tail=.115*sin(phase*2.-.65)*drive
		body+=Vector2(side*.28*sin(phase),weight36(g)*.83+sin(turn*PI)*.73)*size*drive
		if not use_ground29:
			var t=(g.i%4)/4.;var span:float=m.span*size;g.n=int(g.i/4)
			var a=separation29(k.who,g.i<4)*Vector2(side,1.)*size;var v=separation29(k.who,g.i>=4)*Vector2(side,1.)*size
			g.plant={"pin":at+a+Vector2(side*span*(.5-t),0),"angle":-.2,"size":size}
			g.swing={"pin":at+v+Vector2(side*span*(2.*smoothstep(.03,.98,t)-.5-t),0),"angle":-.2,"size":size};g.lift=sin(t*PI)*4.*size
	else:
		var dt=sim.t-k.get("arrive43",sim.t-1.)
		if k.who==5 and dt<.34:tail=.16*sin(dt*TAU*3.3)*exp(-9.*dt)
		g={"n":0,"lift":0.}
		for j in 2:g["plant" if j==0 else "swing"]={"pin":at+separation29(k.who,j==0)*Vector2(-1,1)*size,"size":size,"angle":-.20}
	footprint29(g.plant,side,0.);footprint29(g.swing,side,g.lift)
	if not moving and not sip and reach==0. and absf(tail)<.008:
		var tex=asset("steps34/%d/idle"%k.who);var dims=tex.get_size()*size*.5
		crowd.draw_set_transform(at.round(),0.,Vector2(-1,1));crowd.draw_texture_rect(tex,Rect2(Vector2(-m.center*size,-dims.y),dims),false,shade);crowd.draw_set_transform(Vector2.ZERO);return
	var look=1. if turn>.5 else -1.;var frontal=turn>.18 and turn<.79
	var face=1. if turn>.41 else -1.
	var pose=axes43(look,u);pose.y.x=-look*u*.023*drive
	var hip=Vector2(m.cx,250);var base=body+Vector2(0,-250*u)
	var shoulder=anchor34(m.shoulder);var elbow=anchor34(m.elbow);var hand=anchor34(m.hand)
	var home=base+pose.basis_xform(shoulder-hip);var far=base+pose.basis_xform(Vector2(m.cx-shoulder.x,shoulder.y-250))
	var rest_angle=atan2(hand.x-shoulder.x,hand.y-shoulder.y)
	var fartr=axes43(look,u,look*(.42*swing+rest_angle-.08));var farcolor=shade*Color(.76,.74,.72)
	for key in ["sleeve","fore","palm"]:part43(m,key,far,shoulder,fartr,farcolor)
	for j in [1,0]:
		var planted=g.n%2==j
		leg43(m,j,g.plant if planted else g.swing,0. if planted else g.lift,body,side,size,shade,drive)
	if k.who==6:pose.x.y=.024*u*swing
	part43(m,"torso",base,hip,pose,shade)
	var neck=anchor34(m.neck);var pivot=base+pose.basis_xform(neck-hip)
	var head=axes43(face,u,b.tilt if sip else -.024*face*drive)
	if k.who==5:
		var band=Vector2(84,36);var tie=pivot+head.basis_xform(band-neck)
		part43(m,"tail",tie,band,axes43(face,u,(b.tilt*.36 if sip else tail*face)),shade)
	part43(m,"pivot" if frontal else "head",pivot,neck,head,shade)
	var counter=rest_angle*drive-.49*swing
	var normal=axes43(look,u,look*counter)
	var wrist=home+normal.basis_xform(hand-shoulder);var joint=home+normal.basis_xform(elbow-shoulder)
	var load=0.;var packet=Vector2.ZERO
	if sip:
		load=1.-smoothstep(.07,.87,b.drop)
		packet=b.center+Vector2(1.,1.-3.6*b.sip).rotated(b.angle)
	elif carry:
		load=1.;packet=receive27(k).lerp(body+Vector2(7.5+.7*swing,-m.h*.415+.86*swing)*size,smoothstep(0.,18.,dist))
	elif reach>0.:load=reach;packet=receive27(k)
	if load>0.:
		var target=packet+Vector2(0,1.3)*size
		home+=Vector2(look*1.6,-.8)*size*load
		var delta=target-home;var reach_len=maxf(1.,delta.length());var a=shoulder.distance_to(elbow)*u;var c=elbow.distance_to(hand)*u
		var factor=clampf((a*a-c*c+reach_len*reach_len)/(2.*reach_len*reach_len),.25,.74)
		var bend=sqrt(maxf(0.,a*a-pow(factor*reach_len,2)))
		var offset=delta.normalized().orthogonal()*look*minf(bend,6.5*size)
		if offset.y<0.:offset=-offset
		joint=joint.lerp(home.lerp(target,factor)+offset,load);wrist=wrist.lerp(target,load)
	bone43(m,"sleeve",shoulder,elbow,home,joint,look,u,shade)
	bone43(m,"fore",elbow,hand,joint,wrist,look,u,shade)
	crowd.draw_set_transform(Vector2.ZERO)
	if sip:bottle32(b,shade)
	elif carry:
		var item=package_in_hand(k.product,k);crowd.draw_texture(item,packet.round()-(item.get_size()*.5).round(),shade)
	part43(m,"palm",wrist,hand,axes43(look,u,look*(counter*(1.-load)-.55*load)),shade)
	crowd.draw_set_transform(Vector2.ZERO)


func guest34(k:Dictionary,size:float,side:float,shade:Color) -> void:
	var id:int=k.who;var m=model34(id);var at:Vector2=k.pos
	if k.path.is_empty():
		if id!=8:rest35(k,size,shade);return
		for near in [true,false]:
			var v=separation29(id,near)
			footprint29({"pin":at+v*Vector2(-1.,1.)*size,"size":size,"angle":-.13},-1.,0.)
		var tex=asset("steps34/%d/idle"%id)
		var dims=tex.get_size()*size*.5
		crowd.draw_set_transform(at.round());crowd.draw_texture_rect(tex,Rect2(Vector2(-m.center*size,-dims.y),dims),false,shade)
		crowd.draw_set_transform(Vector2.ZERO)
		if k.phase=="drink":sip34(k,shade,size,m.h)
		return
	var g=gait29(k);var exit=k.phase=="out";var dist:float=k.step-k.shoe29.start
	var body=at+Vector2(0.,weight36(g))*size
	if not use_ground29:
		# F5: show the same eight poses without the route lock.
		var t=(g.i%4)/4.;var span:float=m.span*size
		var a=separation29(id,g.i<4)*Vector2(side,1.)*size
		var b=separation29(id,g.i>=4)*Vector2(side,1.)*size
		g.n=int(g.i/4);g.plant={"pin":at+a+Vector2(side*span*(.5-t),0),"angle":-.16,"size":size}
		g.swing={"pin":at+b+Vector2(side*span*(2.*smoothstep(.03,.98,t)-.5-t),0),"angle":-.16,"size":size};g.lift=sin(t*PI)*4.*size
	footprint29(g.plant,side,0.);footprint29(g.swing,side,g.lift)
	legs34(crowd,id,g,body,size,side,shade)
	var look=-1. if exit and dist<6. else side
	var turn=exit and dist>=6. and dist<19. and id==8
	var base=axis34(look,size)
	var swing=cos(g.i*PI/4.)*smoothstep(0.,12.,dist)*smoothstep(0.,13.,at.distance_to(k.path.back()))
	var carry=exit and k.paid and not k.get("finished_meal",false) and k.product!="soda"
	var joint=body+anchor34(m.joint)*Vector2(-look,1.)*size
	var arm=axis34(look,size,look*(.57*swing if not carry else .48+.10*swing))
	if id!=8:
		var far=body+Vector2(6.*look,m.joint[1]-1.)*size
		paint34(crowd,id,"arm",axis34(look,size,-look*.47*swing),far,shade*Color(.78,.76,.75,1.))
	paint34(crowd,id,"front" if turn else "top",base,body,shade)
	paint34(crowd,id,"arm",arm,joint,shade)
	crowd.draw_set_transform(Vector2.ZERO)
	if carry:
		var hand=joint+arm.basis_xform(anchor34(m.arm,2)-anchor34(m.arm))
		var grip=receive27(k).lerp(hand+Vector2(1.,-3.),smoothstep(0.,16.,dist))
		var tex=package_in_hand(k.product,k);crowd.draw_texture(tex,grip.round()-(tex.get_size()*.5).round(),shade)
	if id==8 and exit:note34(k,dist,shade)
func sip34(k:Dictionary,shade:Color,size:float,height:float) -> void:
	var sip=sin(PI*clampf((2.4-k.drink)/2.4,0.,1.));var foot:Vector2=k.pos.round();var h=height*size
	var pivot=foot+Vector2(-11,-h*.49-(h*.30-5.)*sip)
	crowd.draw_line(foot+Vector2(-8,-h*.46),pivot,Color("e59e60"),4)
	crowd.draw_set_transform(pivot,.25+.77*sip,Vector2.ONE);crowd.draw_texture(image("res://soda/assets/open.png"),Vector2(-3,-12),shade);crowd.draw_set_transform(Vector2.ZERO)


func height28(k:Dictionary) -> float:
	if k.who in NEW34:return model34(k.who).h
	if k.who==4:return 68.
	if k.who==3:return 71.5
	if k.who==1:return 69.
	if k.who==2:return 72.
	return float(asset("martian" if k.who==8 else "walk%d"%k.who).get_height())
func frame28(k:Dictionary) -> int:
	if k.path.is_empty():return -1
	if k.who in NEW34 or (use_ground29 and k.who in [1,2,3,4]):return gait29(k).i
	return floori(k.step/6.5)%8
func texture28(k:Dictionary) -> Texture2D:
	if k.who==4:
		var f=frame28(k)
		return asset("kid33/idle" if f<0 else "kid33/walk_%d"%f)
	if k.who==3:
		var j=frame28(k)
		return asset("kid31/idle" if j<0 else "kid31/walk_%d"%j)
	if k.who==1:
		var i=frame28(k)
		return asset("kid30/idle" if i<0 else "kid30/walk_%d"%i)
	if k.who!=2:return asset("martian" if k.who==8 else "walk%d"%k.who)
	var frame=frame28(k)
	return asset("kid28/idle" if frame<0 else "kid28/walk_%d"%frame)
func packet28(k:Dictionary,scale28:float) -> Vector2:
	var start=receive27(k);var i=frame28(k)
	if i<0:return start
	var dist=k.pos.distance_to(sim.LANES[k.lane])
	var target:Vector2=k.pos.round()+HAND28[i]*scale28
	return start.lerp(target,smoothstep(0.,14.,dist)).round()

# A contact is a world-space point on the floor, not a point on the moving sprite.
# Never feed a visual correction back into the shift path, timers or queue.
var use_ground29:=true
var ground_hint29:=0.
func depth29(y:float) -> float:
	return clampf(.78+(y-152.)*.00185,.78,1.05)
func route_point29(path:Array,dist:float) -> Vector2:
	for j in range(1,path.size()):
		var start:Vector2=path[j-1];var length=start.distance_to(path[j])
		if dist<=length:return start.move_toward(path[j],maxf(0.,dist))
		dist-=length
	return path.back()
# The card stays against the near hip. The packet travels with the free, far hand.
const HAND30=[Vector2(16,-39),Vector2(16,-38),Vector2(17,-38),Vector2(15,-33),Vector2(12,-31),Vector2(11,-31),Vector2(15,-32),Vector2(16,-36)]
func packet30(k:Dictionary,size:float) -> Vector2:
	var start=receive27(k);var i=frame28(k)
	if i<0:return start
	var dist=k.pos.distance_to(sim.LANES[k.lane])
	return start.lerp(k.pos+HAND30[i]*size,smoothstep(0.,16.,dist)).round()

# S2. The shoe anchors and knee length use this child's 512 px trace, not T3's proportions.
func leg31(front:bool,mark:Dictionary,lift:float,base:Vector2,size:float,side:float,shade:Color) -> void:
	var pin:Vector2=mark.pin-Vector2(0,lift)
	var x=Vector2.RIGHT.rotated(mark.angle)*mark.size*.149;var y=Vector2.DOWN.rotated(mark.angle)*mark.size*.149
	x.x*=side;y.x*=side
	var ankle=pin-x*22.-y*47.
	var hip=base+Vector2((-2.65 if front else 2.65)*side,-31.5)*size
	var delta=ankle-hip;var bend=clampf((24.5*size-delta.length())*.72+lift*.58+.65,.5,5.3)
	var knee=hip.lerp(ankle,.41)+Vector2(side*bend,0.)
	var top=knee-(ankle-knee).normalized()*1.5;var low=ankle+delta.normalized()*1.4
	var prefix="kid31/" if front else "kid31/back_"
	limb29(prefix+"calf",Vector2(26,33),Vector2(26,117),top,low,size,side,shade,.15 if front else .144)
	sprite29(prefix+"shoe",pin-52.*x-64.*y,2.*x,2.*y,shade)
	limb29(prefix+"shorts",Vector2(40,22),Vector2(49,77),hip,knee,size,side,shade,.15 if front else .14)

const HAND31=[Vector2(-15,-32),Vector2(-14,-32),Vector2(-10,-28),Vector2(-4,-28),Vector2(0,-31),Vector2(-3,-30),Vector2(-9,-28),Vector2(-14,-30)]
func packet31(k:Dictionary,size:float) -> Vector2:
	var start=receive27(k);var i=frame28(k)
	if i<0:return start
	return start.lerp(k.pos+HAND31[i]*size,smoothstep(0.,14.,k.pos.distance_to(sim.LANES[k.lane]))).round()

func moving31(k:Dictionary,g:Dictionary,size:float,side:float,shade:Color) -> void:
	var near=g.n%2==0;var bob:float=[3.,7.,0.,-2.,3.,7.,0.,-2.][g.i]
	var slope=clampf(absf(g.plant.angle+.20)/.32,0.,1.)
	var settle=(.5+.5*cos(TAU*g.t))*slope
	var body:Vector2=k.pos+Vector2(-.25*side*sin(g.i*PI/4.),weight36(g)+1.35*settle)*size
	var hip=body+Vector2(0.,(.048*bob+.16*sin(TAU*g.t)))*size
	var x=Vector2(side*.30*size,0.);var y=Vector2(0.,.30*size)
	leg31(false,g.swing if near else g.plant,g.lift if near else 0.,hip,size,side,shade)
	sprite29("kid31/hips",hip-x*31.-y*126.,x,y,shade)
	leg31(true,g.plant if near else g.swing,0. if near else g.lift,hip,size,side,shade)
	# Neck and stride are independent; turn starts before the first outbound stride.
	var dist:float=k.step-k.shoe29.start
	var exit=k.phase=="out"
	var arrival=not exit and k.pos.distance_to(sim.LANES[k.lane])<12.
	var turn=0
	if exit:
		turn=roundi(4.*(1.-clampf(dist/18.,0.,1.))) if k.paid and k.product=="soda" else roundi(8.*(1.-clampf(dist/30.,0.,1.)))
	var key="shirt%d"%g.i
	if arrival:key="shirt2"
	if exit and turn>=3:key="pivot"
	var sway=clampf(-g.plant.angle*1.25+.1,-.4,.7)*size
	var neck=body+Vector2(.6*size+sway,-53.6*size)*Vector2(side,1.)
	var u=Vector2(.284*side*size,0);var v=Vector2(-side*sway/70.,.302*size)
	sprite29("kid31/"+key,neck-u*80.-v*68.,u,v,shade)
	look32(neck,size,-1. if turn>4 else side,mini(turn,8-turn),0.,shade)
	if k.phase=="out" and k.paid and not k.get("finished_meal",false) and k.product!="soda":
		crowd.draw_set_transform(Vector2.ZERO)
		var tex=package_in_hand(k.product,k)
		crowd.draw_texture(tex,packet31(k,size)-(tex.get_size()*.5).round(),shade)

# Use the existing 2.4 s clock. Never change the rack count, scene transforms or sale timing.
func bottle31(k:Dictionary) -> Dictionary:
	var t=clampf(1.-k.drink/2.4,0.,1.);var size=depth29(k.pos.y)
	var sip=smoothstep(.045,.27,t)*(1.-smoothstep(.66,.83,t))
	var tip=smoothstep(.21,.4,t)*(1.-smoothstep(.59,.73,t))
	var tilt=.10*sip+(.21+.025*sin(t*TAU*6.))*tip
	var neck:Vector2=k.pos+Vector2(-.6,-53.6)*size
	var mouth=neck+Vector2(-3.9,-2.5).rotated(tilt)*size
	var angle=sip*1.03+tip*(.80+.05*sin(t*TAU*6.))
	var center=receive27(k).lerp(mouth+Vector2(0.,10.).rotated(angle),sip)
	var drop=smoothstep(.805,.996,t)
	var slot=clampi(shop.soda.empties+1,1,8)
	var target=crowd.to_local(shop.soda.get_node("Front/Front%d"%slot).global_position)+Vector2(3.5,11.)
	center=center.lerp(target,drop)-Vector2(0.,sin(PI*drop)*6.)
	return {"center":center,"angle":angle,"tilt":tilt,"neck":neck,"sip":sip,"drop":drop,"time":t,"mouth":mouth}

func look32(neck:Vector2,size:float,side:float,index:int,tilt:float,shade:Color) -> void:
	# Same pivot, head, and scale from entry to the last step. Quantise only the translation.
	var x=Vector2(.332*size*side,0.).rotated(tilt);var y=Vector2(0.,.332*size).rotated(tilt)
	var origin=neck-54.*x-57.*y
	sprite29("kid31/look%d"%index,origin.snapped(Vector2(.5,.5)),x,y,shade)

func drink31(k:Dictionary,size:float,shade:Color) -> void:
	var drinking=k.phase=="drink";var b=bottle31(k)
	var at:Vector2=k.pos;var x=Vector2(-.332*size,0);var y=Vector2(0,.332*size)
	var turn=roundi(clampf((b.time-.916)*48.,0.,4.)) if drinking else 0
	# Ease onto the outside foot as the bottle reaches the crate. One shoe remains planted.
	var pivot=clampf((b.time-.93)/.07,0.,1.) if drinking else 0.
	var left={"pin":(at+Vector2(-2.7,lerpf(-3.8,-.5,pivot))*size).round(),"size":size,"angle":-.12}
	var right={"pin":(at+Vector2(2.6,lerpf(-.5,-3.8,pivot))*size).round(),"size":size,"angle":-.12}
	var side=1. if pivot>.60 else -1.
	# Turn the lead toe first, then roll the trailing sole through the planted heel.
	var far_side=1. if pivot>.28 else -1.
	if pivot>.60 and pivot<.85:far_side=-1.
	leg31(false,right if side>0 else left,0.,at,size,far_side,shade)
	sprite29("kid31/hips",at-Vector2(9.3*side,37.8)*size,Vector2(.30*side*size,0.),Vector2(0.,.30*size),shade)
	leg31(true,left if side>0 else right,0.,at,size,side,shade)
	if pivot>.6:
		sprite29("kid31/pivot",at-Vector2(22.5,74.1)*size,Vector2(.284*size,0.),Vector2(0.,.302*size),shade)
	else:
		sprite29("kid31/raised" if b.sip>.02 else "kid31/top",at-52.*x-220.*y,x,y,shade)
	look32(b.neck,size,-1.,turn,b.tilt if drinking else 0.,shade)
	if pivot>.6:
		bottle32(b,shade);return
	var origin:Vector2=at+Vector2(6.5,-36.6)*size
	if b.sip>.02:
		var theta=1.60*b.sip
		var pivot_arm=at+Vector2(4.3,-47.)*size
		var ux=x.rotated(theta);var uy=y.rotated(theta)
		sprite29("kid31/sleeve",pivot_arm-29.*ux-16.*uy,ux,uy,shade)
		origin=pivot_arm+Vector2(2.2,10.4).rotated(theta)*size
	var rest=at+Vector2(6.,-27.)*size
	var grip:Vector2=rest
	if drinking:
		grip=(b.center+Vector2(1.,1.-4.5*b.sip).rotated(b.angle)).lerp(rest,smoothstep(.09,.84,b.drop))
	elif sim.motion=="pass" and sim.work.k.id==k.id:
		grip=rest.lerp(receive27(k)+Vector2(1.,1.),smoothstep(.48,.94,1.-sim.phase_time/.27))
	var delta=grip-origin
	var reach=clampf((origin.x-grip.x)/(10.*size),0.,1.)
	var elbow=origin.lerp(grip,.45)+Vector2(1.+reach,reach*(4.3-1.5*b.sip))*size
	var arm_length=maxf(1.,delta.length());var width=clampf(arm_length/15.,.88,1.06)*.167
	limb29("kid31/arm",Vector2(27,15),Vector2(25,52),origin,elbow+delta.normalized(),size,-1.,shade,width)
	limb29("kid31/arm",Vector2(27,15),Vector2(25,52),elbow-(grip-elbow).normalized(),grip,size,-1.,shade,width)
	if drinking:bottle32(b,shade)
	var angle=delta.angle()-PI*.5;x=x.rotated(angle);y=y.rotated(angle)
	sprite29("kid31/grip",grip-10.*x-12.*y,x,y,shade)


func bottle32(b:Dictionary,shade:Color) -> void:
	crowd.draw_set_transform(b.center,b.angle,Vector2.ONE)
	var open=image("res://soda/assets/open.png");var clear=image("res://soda/assets/empty.png")
	crowd.draw_texture(clear,Vector2(-3.5,-11.),shade)
	var amount=1.-smoothstep(.31,.65,b.time)
	if amount>.01:
		var width_px=ceilf(7.*amount)
		crowd.draw_texture_rect_region(open,Rect2(-3.5,-11,width_px,22),Rect2(0,0,width_px,22),shade)

# The T1 boy from the unused 28 plate. Coordinates are on the 1024 scan, the textures half size.
func leg33(near:bool,mark:Dictionary,lift:float,body:Vector2,size:float,side:float,shade:Color) -> void:
	var pre="kid33/" if near else "kid33/back_"
	var pin:Vector2=mark.pin-Vector2(0,lift)
	var x=Vector2.RIGHT.rotated(mark.angle)*mark.size*.082;var y=Vector2.DOWN.rotated(mark.angle)*mark.size*.082
	x.x*=side;y.x*=side
	var ankle=pin-23.*x-86.*y
	var hip=body+Vector2((-2.8 if near else 2.8)*side,-30.5)*size
	var delta=ankle-hip
	var knee=hip+.55*delta+Vector2(side*clampf((23.*size-delta.length())*.67+lift*.63+.5,.5,5.1),0.)
	limb29(pre+"calf",Vector2(41,23),Vector2(48,133),knee-Vector2(0,1.2),ankle+Vector2(0,1),size,side,shade,.082)
	sprite29(pre+"shoe",pin-x*79.-y*100.,x*2.,y*2.,shade)
	limb29(pre+"shorts",Vector2(67,39),Vector2(49,205),hip-Vector2(0,.9),knee+Vector2(0,.85),size,side,shade,.082)

func packet33(k:Dictionary,size:float) -> Vector2:
	var dist:float=k.step-k.shoe29.start
	var to=Vector2(13.,-42.)
	if k.product=="bing":
		# Take a taste once the boy has turned, then keep the stick upright.
		var taste=smoothstep(35.,66.,dist)*(1.-smoothstep(93.,124.,dist))
		to=to.lerp(Vector2(9.,-48.),taste)
	return receive27(k).lerp(k.pos+to*size,smoothstep(0.,30.,dist)).round()

func ice33(k:Dictionary,g:Dictionary,size:float,side:float,shade:Color) -> void:
	var moving=not g.is_empty();var leaving=k.phase=="out";var paid=leaving and k.paid and not k.get("finished_meal",false)
	var dist:float=k.step-k.shoe29.start if moving else 0.
	var pivot=leaving and dist>=5. and dist<22.
	var face=-1. if not leaving or dist<5. else 1.
	var bob=weight36(g) if moving else 0.
	var body:Vector2=k.pos+Vector2(0.,bob*size)
	var near=g.n%2==0 if moving else true
	var front={"pin":k.pos+Vector2(-2.3*side,-.4)*size,"angle":-.06,"size":size}
	var back={"pin":k.pos+Vector2(3.*side,-4.)*size,"angle":-.06,"size":size}
	var swing=0.
	if moving:
		front=g.plant if near else g.swing;back=g.swing if near else g.plant;swing=g.lift
	leg33(false,back,swing if near else 0.,body,size,side,shade)
	leg33(true,front,0. if near else swing,body,size,side,shade)
	var u=Vector2(.164*size*face,0);var v=Vector2(0,.164*size)
	var phase=cos(g.i*PI/4.) if moving else 0.
	var reach=0.
	if sim.motion=="pass" and sim.work.k.id==k.id:reach=smoothstep(.15,.85,1.-sim.phase_time/.27)
	var carrying=paid or reach>0.
	var far=body+Vector2(7.5*face,-43.)*size
	var hand=far+Vector2(face*(2.+phase*3.),10.)*size
	var center=Vector2.ZERO
	if carrying:
		center=packet33(k,size) if paid else receive27(k)
		var offset=5. if (k.product if paid else sim.held)=="bing" else 1.
		hand=hand.lerp(center+Vector2(0,offset),1. if paid else reach)
	# The original empty arm hangs behind the shirt; a purchase comes across the front at the pivot.
	if not carrying:
		limb29("kid33/arm",Vector2(45,20),Vector2(48,140),far,hand,size,face,shade*.89,.075)
	var key="front" if pivot else "left" if face<0 else "tee"
	sprite29("kid33/"+key,body-u*79.-v*427.,u,v,shade)
	var ang=.47*phase if moving and not pivot else 0.
	var a=u.rotated(ang*face);var b=v.rotated(ang*face)
	var base=body+Vector2(-6.7*face,-37.8)*size
	sprite29("kid33/arm",base-a*22.5-b*10.,a,b,shade)
	if carrying:
		var start=body+Vector2(7.5*face,-42.)*size
		var elbow=start.lerp(hand,.46)+Vector2(face*(3. if pivot else 1.5),4.1)*size
		limb29("kid33/arm",Vector2(45,18),Vector2(45,147),start,elbow,size,face,shade,.076)
		limb29("kid33/arm",Vector2(45,18),Vector2(45,144),elbow,hand,size,face,shade,.073)
		if paid:
			var tex=package_in_hand(k.product,k)
			var tilt=-.27*smoothstep(32.,64.,dist)*(1.-smoothstep(93.,125.,dist)) if k.product=="bing" else 0.
			crowd.draw_set_transform(center,tilt)
			if k.product=="bing":crowd.draw_texture_rect(asset("kid33/ice"),Rect2(-4.5,-8,9,16),false,shade)
			else:crowd.draw_texture(tex,-(tex.get_size()*.5).round(),shade)
		sprite29("kid33/fist",hand-u*19.-v*25.,u,v,shade)
	crowd.draw_set_transform(Vector2.ZERO)


func separation29(who:int,front:bool) -> Vector2:
	if who in NEW34 or who>=9:return anchor34(model34(who).foot,0 if front else 2)
	if who==4:return Vector2(-2.3,-.4) if front else Vector2(3.,-4.)
	if who==3:return Vector2(-2.4,-.5) if front else Vector2(2.7,-3.8)
	if who==1:return Vector2(-2.9,-.5) if front else Vector2(3.3,-4.4)
	return Vector2(-2.3,-.5) if front else Vector2(2.8,-3.7)

func leg30(front:bool,mark:Dictionary,lift:float,base:Vector2,size:float,side:float,shade:Color) -> void:
	var pin:Vector2=mark.pin-Vector2(0,lift)
	var bx=Vector2.RIGHT.rotated(mark.angle)*mark.size*.144;var by=Vector2.DOWN.rotated(mark.angle)*mark.size*.144
	bx.x*=side;by.x*=side
	var ankle=pin-bx*23.-by*43.
	var hip=base+Vector2((-3. if front else 3.)*side,-25.6)*size
	var delta=ankle-hip;var bend=clampf((19.5*size-delta.length())*.63+lift*.56+.42,.5,4.5)
	var knee=hip.lerp(ankle,.46)+Vector2(side*bend,0.)
	var above=knee-(ankle-knee).normalized()*1.3;var below=ankle+delta.normalized()*1.1
	var prefix="kid30/" if front else "kid30/far"
	limb29(prefix+"calf",Vector2(38,18),Vector2(43,83),above,below,size,side,shade,.145 if front else .136)
	sprite29(prefix+"sole",pin-66.*bx-64.*by,2.*bx,2.*by,shade)
	if front:limb29("kid30/near",Vector2(50,28),Vector2(71,85),hip,knee,size,side,shade,.154)
	else:limb29("kid30/far",Vector2(42,31),Vector2(46,84),hip,knee,size,side,shade,.184)

func moving30(k:Dictionary,g:Dictionary,size:float,side:float,shade:Color) -> void:
	var near=g.n%2==0;var bob:float=[3.,7.,0.,-3.,3.,7.,0.,-3.][g.i]
	var slope=clampf(absf(g.plant.angle+.20)/.32,0.,1.)
	var settle=(.5+.5*cos(TAU*g.t))*slope
	var body:Vector2=k.pos+Vector2(-.25*side*sin(g.i*PI/4.),weight36(g)+1.25*settle)*size
	var hip=body+Vector2(0.,(.048*bob+.16*sin(TAU*g.t)))*size
	var x=Vector2(side*.32*size,0.);var y=Vector2(0.,.30*size)
	leg30(false,g.swing if near else g.plant,g.lift if near else 0.,hip,size,side,shade)
	sprite29("kid30/hips",hip-x*38.-y*106.,x,y,shade)
	leg30(true,g.plant if near else g.swing,0. if near else g.lift,hip,size,side,shade)
	var lean=clampf(-g.plant.angle*2.+.24,0.,1.55)*size
	sprite29("kid30/body_%d"%g.i,body-x*77.-y*238.+Vector2(side*lean,0),x,Vector2(-side*lean/146.,y.y),shade)
	if k.phase=="out" and k.paid and not k.get("finished_meal",false) and k.product!="soda":
		crowd.draw_set_transform(Vector2.ZERO)
		var tex=package_in_hand(k.product,k)
		crowd.draw_texture(tex,packet30(k,size)-(tex.get_size()*.5).round(),shade)


func plan29(k:Dictionary) -> Dictionary:
	var side=1. if k.phase=="out" else -1.
	var path:Array=[k.pos];path.append_array(k.path)
	var length=0.
	for j in range(1,path.size()):length+=path[j-1].distance_to(path[j])
	var mean_scale=1. if k.who>=9 else depth29(.5*(path[0].y+path[-1].y))
	var span36:float=[25.,22.,25.,24.,23.,24.,19.,23.,26.,27.,24.][k.who]
	if k.who in CAST43:span36=model34(k.who).span
	var steps=maxi(1,roundi(length/(span36*mean_scale)))
	var span=maxf(.01,length/steps)
	var marks=[]
	for j in range(steps+1):
		var at=route_point29(path,span*j)
		var dir=(route_point29(path,span*j+13)-route_point29(path,span*j-13)).normalized()
		var tilt=clampf(atan2(dir.y,absf(dir.x)),-.64,.54)
		var depth=1. if k.who>=9 else depth29(at.y)
		# Anchor the left/right sandals on two narrow lanes, not one centre line.
		var separation=separation29(k.who,j%2==0)
		if k.who in CAST43 and j>0 and j<steps:
			separation.x=clampf(separation.x,-2.8,3.1)
			separation.y=clampf(separation.y,-4.1,-.25)
		if k.get("rear37",false):separation.x=-separation.x
		var pin=(at+Vector2(side*separation.x,separation.y)*depth).round()
		marks.append({"pin":pin,"angle":tilt*.57-.20,"size":depth,"rear37":k.get("rear37",false)})
	return {"phase":k.phase,"start":k.step,"span":span,"count":steps,"marks":marks,"side":side}
func gait29(k:Dictionary) -> Dictionary:
	if not k.has("shoe29") or k.shoe29.phase!=k.phase:k.shoe29=plan29(k)
	var track:Dictionary=k.shoe29
	var u=clampf((k.step-track.start)/track.span,0.,track.count)
	var n=roundi(u);var t=u-n+.5;var plant:Dictionary=track.marks[n];var other=1-n%2
	var a:Dictionary=track.marks[maxi(0,n-1)];var b:Dictionary=track.marks[mini(track.count,n+1)]
	var q=t;var start:Vector2=a.pin;var end:Vector2=b.pin
	var offset=(separation29(k.who,other==0)-separation29(k.who,other==1))*Vector2(track.side,1)*plant.size
	if plant.get("rear37",false):offset.x=-offset.x
	if n==0:start=plant.pin+offset.round();q=2.*(t-.5)
	if n==track.count:end=plant.pin+offset.round();q=2.*t
	var swing_time=clampf((q-.075)/.82,0.,1.)
	var travel=smoothstep(0.,1.,swing_time)
	var lift=sin(PI*swing_time)*(.88+.19*cos(PI*swing_time))
	var swing={"pin":start.lerp(end,travel),"angle":lerpf(a.angle,b.angle,travel)+.19*sin(TAU*swing_time)*lift,"size":lerpf(a.size,b.size,travel)}
	swing.rear37=plant.get("rear37",false)
	var i=roundi((u+.5)*4.)%8
	return {"n":n,"t":t,"i":i,"plant":plant,"swing":swing,"lift":lift*(3.25 if k.who in [6,10] else 3.9 if k.who==4 else 3.65 if k.who==1 else 4.2 if k.who==3 else 4.)*plant.size,"side":track.side}
func oval29(at:Vector2,angle:float,rx:float,ry:float,alpha:float) -> void:
	crowd.draw_set_transform(at,angle,Vector2(rx,ry));crowd.draw_circle(Vector2.ZERO,1.,Color(.135,.065,.047,alpha))
func footprint29(mark:Dictionary,side:float,lift:float) -> void:
	var q=clampf(1.-lift/3.7,0.,1.);var at:Vector2=mark.pin;var size:float=mark.size
	var ang=side*(mark.angle+.24)
	oval29(at,ang,6.*size,1.65*size,.06+.14*q)
	if q>.1:oval29(at,ang,4.8*size,.98*size,.46*q*q)
func sprite29(key:String,origin:Vector2,bx:Vector2,by:Vector2,shade:Color) -> void:
	crowd.draw_set_transform_matrix(Transform2D(bx,by,origin))
	crowd.draw_texture(asset(key if key.begins_with("kid30/") or key.begins_with("kid31/") or key.begins_with("kid33/") else "kid29/"+key),Vector2.ZERO,shade)
func limb29(key:String,a:Vector2,b:Vector2,from:Vector2,to:Vector2,size:float,side:float,shade:Color,width:=.15) -> void:
	# Image anchors use the full-size trace; textures are half that resolution.
	var axis=(b-a).normalized();var perp=Vector2(-axis.y,axis.x)
	var along=(to-from)/a.distance_to(b)
	var across=Vector2(-along.y,along.x).normalized()*width*size*side
	var x=along*axis.x+across*perp.x;var y=along*axis.y+across*perp.y
	sprite29(key,from-x*a.x-y*a.y,2.*x,2.*y,shade)
func leg29(front:bool,mark:Dictionary,lift:float,base:Vector2,size:float,side:float,shade:Color) -> void:
	var pin:Vector2=mark.pin-Vector2(0,lift)
	var scale29:float=mark.size*.15
	var bx=Vector2.RIGHT.rotated(mark.angle)*scale29;var by=Vector2.DOWN.rotated(mark.angle)*scale29
	bx.x*=side;by.x*=side
	var ankle=pin-bx*18.-by*47.
	var hip=base+Vector2(-2.85*side,-28.95)*size if front else base+Vector2(2.55*side,-29.25)*size
	var delta=ankle-hip;var bend=clampf((22.5*size-delta.length())*.72+lift*.62+.65,.5,5.2)
	var knee=hip.lerp(ankle,.54)+Vector2(side*bend,0.)
	# Ensure overlap at both ends of the joints even on the downhill stride.
	var below=ankle+delta.normalized()*1.1
	var above=knee-(ankle-knee).normalized()*1.6
	if front:limb29("calf",Vector2(31,20),Vector2(36,81),above,below,size,side,shade)
	else:limb29("farcalf",Vector2(36,16),Vector2(35,93),above,below,size,side,shade)
	sprite29("sole" if front else "farsole",pin-54.*bx-68.*by,2.*bx,2.*by,shade)
	if front:limb29("near",Vector2(45,29),Vector2(69,112),hip,knee,size,side,shade)
	else:limb29("far",Vector2(50,27),Vector2(65,87),hip,knee,size,side,shade)
func draw_ground29(k:Dictionary) -> void:
	var at:Vector2=k.pos;var size=depth29(at.y);var side=1. if k.phase=="out" else -1.
	var sun=smoothstep(368.,533.,at.x+.34*(at.y-217.))
	var shade=Color(.935,.865,.798).lerp(Color(1.08,1.005,.91),sun)
	var reach=Vector2(-5.-10.*sun,1.+3.*sun)*size
	oval29(at+reach,-.25,(15.+12.*sun)*size,4.3*size,.11+.11*sun)
	oval29(at+Vector2(-2,-1),-.14,12.*size,3.7*size,.16)
	if k.who in CAST43:guest43(k,size,side,shade);return
	if k.who==8:guest34(k,size,side,shade);return
	if k.path.is_empty():
		var feet=[Vector2(-2.3,-.4),Vector2(3.,-4.)] if k.who==4 else [Vector2(-2.6,-.5),Vector2(2.7,-3.8)] if k.who==3 else [Vector2(-5,0),Vector2(7,-9)] if k.who==1 else [Vector2(3,0),Vector2(-6,-8)]
		if k.who==3 and k.phase=="drink" and k.drink<.07:side=1.
		for v in feet:footprint29({"pin":at+Vector2(v.x*side if k.who in [1,3,4] else v.x,v.y)*size,"angle":.03,"size":size},side,0.)
		crowd.draw_set_transform(at.round(),0.,Vector2(side,1))
		if k.who==4:ice33(k,{},size,side,shade)
		elif k.who==3:drink31(k,size,shade)
		elif k.who==1:crowd.draw_texture_rect(asset("kid30/idle"),Rect2(-32.*size,-76.*size,64.*size,80.*size),false,shade)
		else:crowd.draw_texture_rect(asset("kid28/idle"),Rect2(-24.*size,-78.*size,48.*size,78.*size),false,shade)
	else:
		var g=gait29(k);var near=g.n%2==0;var bob:float=[5.,8.,0.,-2.,5.,8.,0.,-2.][g.i]
		footprint29(g.plant,side,0.);footprint29(g.swing,side,g.lift)
		if k.who==4:
			ice33(k,g,size,side,shade);return
		if k.who==3:
			moving31(k,g,size,side,shade);crowd.draw_set_transform(Vector2.ZERO);return
		if k.who==1:
			moving30(k,g,size,side,shade);crowd.draw_set_transform(Vector2.ZERO);return
		# Bend into double support at the ends of a sloping stride instead of stretching the downhill shin.
		var slope=clampf(absf(g.plant.angle+.20)/.32,0.,1.)
		var settle=(.5+.5*cos(TAU*g.t))*slope
		var body=at+Vector2(0.,weight36(g)+1.35*settle)*size
		var hip=body+Vector2(0.,(.048*bob+.16*sin(TAU*g.t)))*size
		var x=Vector2(side*.30*size,0.);var y=Vector2(0.,.30*size)
		leg29(false,g.swing if near else g.plant,g.lift if near else 0.,hip,size,side,shade)
		sprite29("hips",hip-x*32.-y*112.,x,y,shade)
		leg29(true,g.plant if near else g.swing,0. if near else g.lift,hip,size,side,shade)
		# A slight lean in the direction of travel. No independent head edits.
		var lean=clampf(-g.plant.angle*2.3+.35,0.,1.8)*size
		var down=Vector2(-side*lean/150.,y.y)
		sprite29("body_%d"%g.i,body-x*80.-y*257.+Vector2(side*lean,0),x,down,shade)
		if k.phase=="out" and k.paid and not k.get("finished_meal",false) and k.product!="soda":
			crowd.draw_set_transform(Vector2.ZERO)
			var tex=package_in_hand(k.product,k);var pos=packet28(k,size)
			crowd.draw_texture(tex,pos-(tex.get_size()*.5).round(),shade)
	crowd.draw_set_transform(Vector2.ZERO)


func draw_diner(canvas:Node2D,slot:int) -> void:
	if sim==null or not sim.third:return
	for k in sim.kids:
		if k.phase!="eating" or k.seat63!=slot:continue
		var who=4 if k.who==4 else 0
		var t=sim.MEAL_TIME-k.supper
		var bite=.5-.5*cos(t*TAU/1.3)
		var nod=roundf(2.*bite*2.)*.5
		var side=1. if slot==0 else -1.
		var facing=Vector2(side,1.)
		# The seat top is at local y=-20. Knees and shoes never follow the nod.
		canvas.draw_set_transform(Vector2.ZERO,0.,facing)
		canvas.draw_texture_rect(asset("shop69/knees_%d"%who),Rect2(-12,-24,34,33),false)
		canvas.draw_texture_rect(asset("shop69/sitting_%d"%who),Rect2(-12,-60+nod,34,46-nod),false)
		canvas.draw_texture(image("res://noodles/assets/Seat1Meal.png"),Vector2(3,-37))
		var plume=fmod(t,1.)
		canvas.draw_texture(image("res://noodles/assets/Seat1Vapor.png"),Vector2(11,-46-roundf(plume*5.)),Color(1,1,1,.8-.65*plume))
		canvas.draw_set_transform(Vector2(18*side,-34),side*(-.58+.44*bite),facing)
		canvas.draw_texture(image("res://noodles/assets/Seat1Sticks.png"),Vector2(-12,-9))
		canvas.draw_set_transform(Vector2.ZERO)
		break

func draw_kids() -> void:
	if sim==null:return
	if mode=="gallery":
		var group=shop.shop.get_node("Customers")
		for i in 4:
			var guest=group.get_node("Kid%d"%(i+1))
			if guest.is_visible_in_tree():draw_ground29({"who":[4,1,3,2][i],"pos":crowd.to_local(guest.global_position),"path":[],"phase":"wait","step":0.,"drink":0.,"lane":i,"id":-800-i})
		return
	var sort=sim.kids.duplicate();sort.sort_custom(func(a,b):return a.pos.y<b.pos.y)
	for k in sort:
		if k.phase=="eating":continue
		if k.who in NEW34 or (use_ground29 and k.who in [1,2,3,4] and k.phase!="drink") or (k.who==3 and k.phase=="drink"):
			draw_ground29(k);reading56(k);continue
		var tex=texture28(k)
		var foot:Vector2=k.pos.round();var walking=not k.path.is_empty();var side=1 if k.phase=="out" else -1
		var f=clampf(.78+(foot.y-152.)*.00185,.78,1.05)
		var width=round(tex.get_width()*.5*f);var h=round(tex.get_height()*.5*f)
		var sunlit=clampf((foot.x-216.)/310.,0,1.)
		var shade=Color(.939+.11*sunlit,.9+.1*sunlit,.84+.13*sunlit)
		# Long contact ellipse towards the shade and small, dark shoe contacts.
		crowd.draw_set_transform(foot+Vector2(-3,0),-.11,Vector2(1.,.29));crowd.draw_circle(Vector2.ZERO,(11.+sunlit*4.)*f,Color(.16,.054,.016,.13))
		crowd.draw_set_transform(foot,0.,Vector2(1.,.45))
		if k.who==2 and walking:
			crowd.draw_circle(Vector2(FOOTSTEP28[frame28(k)]*f*side,-2),4.*f,Color(.15,.052,.026,.26))
		else:
			for offset in [-4,4]:crowd.draw_circle(Vector2(offset,0),3.*f,Color(.15,.052,.026,.26))
		crowd.draw_set_transform(Vector2.ZERO)
		crowd.draw_set_transform(foot+Vector2(0,4.*f if k.who in [1,3,4] else 0.),0,Vector2(side,1))
		crowd.draw_texture_rect(tex,Rect2(-width*.5,-h,width,h),false,shade)
		crowd.draw_set_transform(Vector2.ZERO)
		reading56(k)
		if k.phase=="drink":
			var sip=sin(PI*clampf((2.4-k.drink)/2.4,0.,1.));var pivot=foot+Vector2(-11,-h*.49-14*sip)
			crowd.draw_line(foot+Vector2(-8,-h*.46),pivot,Color("e59e60"),4)
			crowd.draw_set_transform(pivot,.25+.77*sip,Vector2.ONE);crowd.draw_texture(image("res://soda/assets/open.png"),Vector2(-3,-12));crowd.draw_set_transform(Vector2.ZERO)
		elif k.phase=="out" and k.paid and not k.get("finished_meal",false) and k.product!="soda":
			var tex27=package_in_hand(k.product,k)
			var pos27=packet31(k,f) if k.who==3 else packet30(k,f) if k.who==1 else packet28(k,f) if k.who==2 else receive27(k)
			crowd.draw_texture(tex27,pos27-(tex27.get_size()*.5).round())
	if sim.motion=="pass":
		var dest=receive27(sim.work.k)
		var v=smoothstep(.15,.72,1.-sim.phase_time/.27)
		var wrist=dest+Vector2(4,5)
		var fingers=wrist.lerp(dest,v).round()
		if v>.01 and sim.work.k.who!=4:crowd.draw_line(wrist,fingers,Color("c57542"),4)
		if v>.01 and sim.work.k.who!=4:crowd.draw_circle(fingers,2,Color("fac28d"))
		var tex27=image("res://soda/assets/open.png") if sim.held=="soda" and sim.work.k.who in [3,5,7] else package_in_hand(sim.held,sim.work.get("k",{}))
		if sim.second and sim.held=="bing" and sim.work.k.get("who",-1)==4:crowd.draw_texture_rect(asset("kid33/ice"),Rect2(point27()-Vector2(4.5,8),Vector2(9,16)),false)
		else:crowd.draw_texture(tex27,point27()-(tex27.get_size()*.5).round())


func _process(dt:float) -> void:
	ground_hint29=maxf(0.,ground_hint29-dt)
	if mode=="play":notice41=maxf(0.,notice41-dt)
	if not visible:return
	if not testing:advance(minf(dt,.15))
	queue_redraw()

func advance(dt:float) -> void:
	if mode=="twilight":sunset.tick(self,dt);return
	if mode=="play" and guide_open:return
	if mode in ["pause","help"]:return
	if mode=="play" and sim.third and sim.quiz:return
	if mode=="play" and sim.second and sim.lesson_active():
		feedback.tick(dt);age+=dt;error_age-=dt;return
	if mode=="play" and sim.second and sim.raffle.open:
		sim.raffle.age+=dt;return
	if mode in ["wish","play"] and shop.wind:shop.wall_set.advance(dt)
	feedback.tick(dt)
	age+=dt;prompt_time-=dt;error_age-=dt
	if mode!="play":return
	for a in hidden_goods.duplicate():
		a[1]-=dt
		if a[1]<=0:a[0].show();hidden_goods.erase(a)
	cash.tick(self,dt)
	for item in popups.duplicate():
		item.left-=dt
		if item.left<=0:popups.erase(item)
	var prior_motion:String=sim.motion
	var prior_pick=pickup27() if prior_motion=="pickup" else Vector2.ZERO
	var service_dt=lesson36.tick(sim,dt)
	if service_dt>0.:sim.tick(service_dt)
	lesson36.sync(sim);update_grip27(service_dt,prior_motion,prior_pick);sync_scene()
	if not sim.pending_dialog.is_empty():
		dialogue=sim.pending_dialog.pop_front();mode="dialog";snd.play("message");prompt_time=0.;error_age=0.
	elif sim.closed:
		if trial55>=0:return_from_trial55();return
		sim.ledger.wish=ITEMS[wish];sim.ledger.goal=GOALS[wish];sim.ledger.version=1;sim.ledger.cast23=actor23
		if not testing:
			GameLedger.settle(sim.ledger,{"shelf":sim.stock.shelf,"bags":sim.stock.bags,"prepared":sim.stock.prepared,"collected":sim.stock.collected})
		mode="result";age=0.;snd.set_music(false);snd.result(sim.ledger.stars)

func enter_night(record:Dictionary) -> void:
	summer_sound(true)
	mode="night";hide();shop.hide();snd.set_music(false);night.open(record)

func gallery_hint(layout_name:String) -> String:
	var version = "10 像素B" if shop.pixel_b else "09 原版"
	var bulb = "原灯" if shop.old_bulb else "裸灯"
	return version+"　K 对照　T 时段　J "+bulb+"　R "+layout_name+"　0 全店　1 首日　P 人物　H 隐藏"

func gallery() -> void:
	sunset.reset(shop)
	if mode=="gallery":
		shop.shop.get_node("Customers").modulate.a=1.;crowd.hide();mode=previous;shop.options.previous_counter=false;shop.playing=true;shop.people=true;shop.filled=true;shop.refined=true;shop.shelf_b=true;shop.apply(3 if sim.third else (2 if sim.second else 1));basket.queue_redraw();shop.set_hour(.04)
		if sim.second:shop.dates.all_stock.visible=sim.yesterday.board and sim.wins<3;shop.art.box.visible=sim.stove.limit()>0
		if mode!="wish":crowd.show();arms.show();sync_scene()
		else:shop.wall_set.set_time(480)
		shop.wind=mode!="pause";return
	previous=mode;mode="gallery";gallery_day=1;gallery_time=1;shop.refined=true;shop.shelf_b=true;shop.lamp=true;shop.set_hour(.49);open_gallery();return

func open_gallery() -> void:
	shop.playing=false;shop.people=true;shop.filled=true;shop.wind=true
	stand23(Vector2(308,190),false)
	shop.shop.get_node("Clerk/Body").scale=Vector2(.5,.5);shop.apply(gallery_day);basket.queue_redraw();shop.wall_set.set_time(774);arms.hide()
	shop.shop.get_node("Customers").modulate.a=0.;crowd.show();crowd.queue_redraw()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="play" and not testing:mode="pause";shop.wind=false

func _input(e:InputEvent) -> void:
	if not visible:return
	if e is InputEventMouseMotion:pointer=e.position;return
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		pointer=e.position;var code=hit()
		if code!="":input_key(int(code))
	elif e is InputEventKey and e.pressed and not e.echo and not e.ctrl_pressed and not e.alt_pressed:input_key(e.keycode)

func input_key(code:int) -> void:
	if GameLedger.transitioning:return
	if not testing and not GameLedger.book.is_empty():
		if mode=="result" and code in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]:GameLedger.after_result();return
		if mode=="pause" and code==KEY_R and trial55<0:GameLedger.travel(GameLedger.ENTRY);return
		if code in [KEY_F2,KEY_F5,KEY_F8,KEY_F10,KEY_F11,KEY_F12]:return
		if code in [KEY_F4,KEY_F6,KEY_F7,KEY_F9,KEY_9,KEY_KP_9,KEY_0]:call_deferred("save_preferences")
	if mode=="twilight" and code!=KEY_F4:sunset.key(self,code);return
	if mode=="play" and guide_open:
		if code==KEY_F4:muted=not muted;AudioServer.set_bus_mute(0,muted);return
		if code in [KEY_8,KEY_KP_8,KEY_SPACE,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_F3]:guide_open=false;snd.play("pop")
		return
	if mode=="play" and code in [KEY_8,KEY_KP_8] and sim.checkout.payers(sim).is_empty() and not (sim.third and sim.quiz) and not (sim.second and sim.raffle.open):
		guide_open=true;return
	if mode=="play" and sim.second and code!=KEY_F4:
		if sim.third and sim.quiz:sim.solve(code);return
		if sim.raffle.open:sim.raffle.key(sim,code);return
		if sim.lesson_key(code):return
	if trial55>=0:
		if code==KEY_ESCAPE or (mode=="pause" and code==KEY_R):return_from_trial55();return
		if code==KEY_F2:return
	if code in [KEY_9,KEY_KP_9] and mode=="pause":
		feedback.fixed44=not feedback.fixed44;notice41=0.;queue_redraw();return
	if code in [KEY_0,KEY_KP_0] and mode=="pause":
		fast41=not fast41;sim.paired41=false;notice41=1.55;toast("忙时加快" if fast41 else "原速营业",1.55);queue_redraw();return
	if code==KEY_F12 and mode in ["play","pause"]:
		use38=not use38;back_enabled37=true
		toast("下段路：38 整身走帧" if use38 else "下段路：37 斜背步态",1.6);queue_redraw();return
	if code==KEY_F11 and mode in ["play","pause"]:
		back_enabled37=not back_enabled37
		toast(("下段路：38 整身走帧" if use38 else "下段路：37 斜背步态") if back_enabled37 else "下段路：36 原朝向",1.6);queue_redraw();return
	if code==KEY_F5 and mode in ["play","pause"]:
		use_ground29=not use_ground29;ground_hint29=1.1;crowd.queue_redraw();queue_redraw();return
	if code==KEY_F4:
		muted=not muted;AudioServer.set_bus_mute(0,muted);return
	if mode=="cast":pick23(code);return
	if mode=="wish" and code==KEY_TAB:choose23();return
	if code==KEY_F2 and mode=="play" and sim.third:return
	if code==KEY_F2 and mode=="pause" and sim.third:return
	if code==KEY_F2 and mode not in ["dialog","help","result"]:gallery();return
	if mode=="gallery":
		if code in [KEY_ESCAPE,KEY_ENTER]:gallery();return
		if code in [KEY_0,KEY_1,KEY_2,KEY_3]:gallery_day=code-KEY_0;shop.options.previous_counter=false
		if code==KEY_V:shop.shelf_b=not shop.shelf_b;shop.options.previous_counter=false
		if code in [KEY_W,KEY_B,KEY_D,KEY_R]:shop.choose_view(code)
		if code==KEY_G:shop.tall=not shop.tall;shop.shelf_b=true;shop.options.previous_counter=false
		if code==KEY_T:
			gallery_time=(gallery_time+1)%3
			shop.set_hour([.04,.49,.99][gallery_time])
		if code==KEY_P:shop.people=not shop.people
		if code==KEY_F:shop.filled=not shop.filled
		if code==KEY_L:shop.wind=not shop.wind
		if code==KEY_H:shop.lamp=not shop.lamp
		if code==KEY_J:shop.old_bulb=not shop.old_bulb
		if code==KEY_K:shop.pixel_b=not shop.pixel_b
		shop.apply(gallery_day);sunset.apply(shop,shop.daylight*150.,false)
		basket.queue_redraw();crowd.queue_redraw();return
	if code==KEY_F1 and mode in ["play","help","wish","pause"]:
		if mode=="help":mode=previous
		else:previous=mode;mode="help"
		return
	match mode:
		"wish":
			if code>=KEY_1 and code<=KEY_3:begin(code-KEY_1)
			elif code in [KEY_ENTER,KEY_SPACE]:begin(wish)
			elif code in [KEY_LEFT,KEY_RIGHT]:wish=posmod(wish+(1 if code==KEY_RIGHT else -1),3)
			elif code==KEY_C and not save_data.is_empty():enter_night(save_data.duplicate(true))
			elif code==KEY_ESCAPE:get_tree().quit()
		"help":
			if code in [KEY_ENTER,KEY_SPACE,KEY_ESCAPE]:mode=previous
		"pause":
			if code in [KEY_SPACE,KEY_ENTER,KEY_ESCAPE]:mode="play";shop.wind=true
			elif code==KEY_R:welcome(true)
		"dialog":
			if dialogue=="meet" and code==KEY_2:error_age=.5;snd.play("miss");return
			if (dialogue=="meet" and code==KEY_1) or (dialogue!="meet" and code in [KEY_SPACE,KEY_ENTER,KEY_1]):
				mode="play";snd.play("pop");dialogue="";error_age=0.
		"result":
			if code in [KEY_ENTER,KEY_SPACE]:enter_night(sim.ledger)
		"play":
			if sim.checkout.input_key(sim,code):pass
			elif sim.second and code in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:sim.arrow(code)
			elif code==KEY_F3 and sim.final_pickup:
				var count=sim.due.size()
				if count>0 and shop.soda.remove_empty(count,false):
					sim.lost+=count;sim.due.clear();sim.final_pickup=false;sim.typed=""
			elif code==KEY_SPACE:mode="pause";shop.wind=false
			elif code==KEY_F3 and lesson36.step!="":lesson36.skip();queue_redraw()
			elif code==KEY_F8:toast("打字声："+audio20.compare36(),1.2)
			elif code==KEY_F10:toast("音效对照："+audio20.toggle(),1.2)
			elif code==KEY_F9:toast("打字音量："+audio20.volume(),1.2)
			elif code==KEY_F6:feedback.enabled=not feedback.enabled;feedback.clear();toast("大字母回显："+("开" if feedback.enabled else "关"),1.)
			elif code==KEY_F7:feedback.trail=not feedback.trail;feedback.clear();toast("按键残影："+("开" if feedback.trail else "关"),1.)
			elif code==KEY_ESCAPE:feedback.clear();error_age=0.;sim.typed="";sim.selected=-1
			elif code==KEY_BACKSPACE:
				if audio20.modern and sim.typed!="":audio20.undo()
				feedback.clear();error_age=0.;sim.typed=sim.typed.left(-1);sim.selected=-1
			elif code==KEY_TAB:sim.cycle()
			elif keychar(code)!="" and (not sim.soft_stop or not sim.choices().is_empty()):
				sim.letter(keychar(code));lesson36.sync(sim)
func _draw() -> void:
	draw_screen29()
	if trial55>=0:
		box(220,52,200,21,COAL,AMBER,false);center(320,67,"试用："+(["小人书","回力鞋","汽水提篮","收音机","已换道具","没有提篮"][trial55])+"   Esc 返回",12,PAPER)
	if mode=="pause":
		box(235,250,170,22,COAL,AMBER,false);center(320,265,"8 图鉴  ·  9 固定签" if feedback.fixed44 else "8 图鉴  ·  9 活动签",12,PAPER)
		var x41=238
		box(x41,278,164,23,COAL,AMBER,false);center(x41+82,294,"0   节奏：忙时加快" if fast41 else "0   节奏：原速",12,PAPER)
	elif ground_hint29>0. and mode in ["play","pause"]:
		box(12,278,134,22,COAL,AMBER,false);center(79,293,"F5  脚底接地" if use_ground29 else "F5  整帧步态",12,PAPER)

func draw_screen29() -> void:
	hotspots.clear();card_rects.clear()
	match mode:
		"twilight":sunset.draw(self)
		"cast":draw_cast23()
		"wish":
			rect(0,0,640,360,Color(0.08,.03,.01,.19));box(8,5,284,28,COAL,AMBER);txt(17,25,"姥姥的小卖部",17,AMBER);txt(139,24,"2008 年 8 月 2 日　周六",12,MILK)
			box(337,35,280,268);rect(339,37,276,3,RED);txt(355,65,"暑假第一天",20,RED);txt(355,89,"妈妈说，想要就自己挣。我想买……",13)
			for i in 3:
				var y=102+i*45;var over=hot(352,y,250,40,str(KEY_1+i));var yes=i==wish or over
				box(352,y,250,40,Color("f6d385") if yes else MILK,RED if yes else MUTED,false);icon(5+i,361,y+4,31);txt(403,y+24,"%d   %s"%[i+1,ITEMS[i]],14);txt(540,y+24,"%d 元"%(GOALS[i]/10.),13,RED)
			button(351,247,250,30,"回车开店   /   直接按 1、2、3 选心愿",str(KEY_ENTER),true)
			center(476,293,"攒够与否，不影响通关。",11,MUTED)
			button(29,317,108,26,"F2  整店漫游",str(KEY_F2));button(145,317,106,26,"F1  怎么玩",str(KEY_F1));button(260,317,120,26,"Tab  重选主角",str(KEY_TAB))
			if not save_data.is_empty():button(418,317,198,26,"C  继续上次保存的夜晚",str(KEY_C),true)
		"gallery":
			if shop.lamp:
				var banner="07 柜面" if shop.options.previous_counter else ("08 满铺" if shop.options.packed else "原货量")
				if shop.wall_set.legacy or not shop.wall_set.visible:banner="上版" if shop.wall_set.visible else "旧柜"
				box(7,330,626,25,COAL,AMBER,false);txt(15,347,gallery_hint(banner),11,PAPER);button(539,331,93,23,"F2  返回",str(KEY_F2))
		"play":
			draw_shift()
			if guide_open:draw_guidebook()
		"dialog":
			if not sim.second:
				draw_shift()
				sim.pacing.draw_scene_dialog(self,DIALOG[dialogue])
				return
			rect(0,0,640,360,Color(0.08,.04,.02,.19));var data=DIALOG[dialogue];box(69,211,502,131);box(81,222,81,105,Color("e7c278"),MUTED,false)
			if dialogue.begins_with("card") or dialogue in ["late2","late3"]:icon(8,82,231,79)
			elif sim.second:
				var face61={"wave":6,"english":7,"invite":5}.get(dialogue,8)
				if face61==8:stamp(asset("martian_face"),85,223,73,102)
				else:
					var portrait61=asset("steps34/%d/idle"%face61)
					var size61=portrait61.get_size()*minf(77./portrait61.get_width(),94./portrait61.get_height())
					stamp(portrait61,121-size61.x*.5,320-size61.y,size61.x,size61.y)
			else:stamp(asset("martian_face"),85,223,73,102)
			txt(177,239,data[0],15,RED);txt(177,264,data[1],12);var ask=dialogue=="meet"
			if error_age>0:txt(177,284,"「夶」就是「大」，再猜一次。",11,RED)
			button(177,294,159 if ask else 203,31,data[2],str(KEY_1),true)
			if ask:button(348,294,159,31,data[3],str(KEY_2))
			if dialogue in ["qq","qq_late"]:stamp(asset("steps34/paper"),474,288,51,35)
		"help":
			rect(0,0,640,360,Color(0,0,0,.42));box(88,37,464,288);txt(109,67,"看店小抄",19,RED);txt(339,65,"营业中按 8 看商品图鉴",12,MUTED)
			var guide=["客人站稳才点单。看头顶图标，找亮签打拼音。","有人点单才会亮签。每敲完一次，只给一位客人拿货。","有多个目标时按 Tab 切换；退格改字，Esc 清空。","汽水先敲 qishui 拿瓶，再敲 qizi 开瓶。","空瓶限时 %d 秒，huishou 退一瓶。有提篮收摊全退。"%int(sim.WINDOW56),"空格暂停，0 切节奏，F4 声音，R 回主菜单。","F6 大字母，F7 残影。打错不会清掉前面的字。","F9 调音量，F3 跳过当前引导。"]
			if sim.second:
				guide[1]="烤肠须有保温箱才能备货；焦一根损失三角。"
				guide[0]="烤肠敲首字母看拼音。没箱时还要打字递出。"
				guide[3]="小禾比划按方向键；Ben 的订单直接敲英文。"
				guide[7]="抽奖敲 chou，五角一次，第八抽回本，大奖出完收板。"
			if sim.third:
				guide[1]="泡面敲首字母看拼音。焖 7 秒，超 8 秒半价。"
				guide[2]="壶旁是余水，最多三碗。打烧水词，6 秒加满。"
				guide[4]="有箱才能备肠。烤好自动入箱，箱旁是存量。"
				guide[5]="打猫头上单字的拼音；福娃 fuwa。"
				guide[6]="奥数题输入数字，退格修改，回车提交。"
			for i in guide.size():txt(110,92+23*i,guide[i],13)
			button(204,274,234,32,"空格   返回",str(KEY_SPACE),true)
		"pause":
			rect(0,0,640,360,Color(0,0,0,.39));box(179,86,282,186);center(320,124,"歇一会儿",21,RED);center(320,150,"打字、客人耐心和营业时间已暂停",12);button(203,166,234,33,"空格   继续看店",str(KEY_SPACE),true);button(203,211,110,30,"F1   小抄",str(KEY_F1));button(325,211,112,30,"R   主菜单",str(KEY_R))
		"result":settlement52(sim.ledger)

func settlement52(a:Dictionary) -> void:
	rect(0,0,640,360,Color(.12,.045,.02,.53))
	stamp(asset("settle52"),0,0)
	center(325,72,"收摊啦！",22,Color("fff2bf"))
	for i in 3:
		var earned=i<a.stars and age>.22*i
		var flower="hud48_ink"+str(i) if earned else "hud48_blank"
		stamp(asset(flower),299+(i-1)*51,99 if i==1 else 105,42,42)

	# Show the player's earnings, not the shop's turnover or total savings.
	var amount=money(a.pay)
	var amount_width=wide(amount,34)
	var x=roundi(320-(wide("今天赚了",17)+10+amount_width+5+wide("元",17))*.5)
	txt(x,186,"今天赚了",17,INK)
	x+=int(wide("今天赚了",17))+10
	txt(x,188,amount,34,RED)
	txt(x+amount_width+5,186,"元",17,RED)
	var green=Color("285447")
	center(266,239,"接待 %d 人"%a.served,15,green)
	center(374,239,"漏单 %d"%a.missed,15,green)
	rect(318,231,4,4,Color("c58d53"))
	if a.get("day",1)>=2:
		var line61="钱包 %s 元"%money(a.cash)
		if a.get("cost",0)>0:line61="焦肠 -%s 元  ·  "%money(a.cost)+line61
		if a.bonus>0:line61="自营 +%s  ·  "%money(a.bonus)+line61
		center(320,256,line61,12,INK)
	var wages="工钱%s元 + 营业额%s元 × %d%%"%[money(a.wage),money(a.sales),a.rate]
	if a.returns>0:wages+=" + 退瓶%s元"%money(a.returns)
	center(320,211,wages,12,INK)
	if a.get("board",false):
		var net=a.tickets*5-40
		center(320,275,"抽奖板累计 %d 抽 · 扣进价后%s"%[a.tickets,("赚" if net>0 else "亏")+money(abs(net))+"元" if net!=0 else "回本"],12,RED)
	var hover=hot(228,300,182,36,str(KEY_SPACE))
	center(264,321,"空格",12,INK);center(331,322,"回家上网",15,AMBER if hover else PAPER)

func message_box() -> Rect2:
	var w=wide(prompt,12)+14
	if sim.second:return Rect2(435,56,mini(w,202),22) if w<=202 else Rect2(320-w*.5,112,w,22)
	if w<=214:return Rect2(316-w*.5,7,w,25)
	return Rect2(287-w,37,w,22) if feedback.fixed44 else Rect2(419-w,37,w,22)

# UI draft: no mutation of inventory, sales or day length.
func hud45() -> void:
	if sim.second:
		stamp(asset("hud48_stock"),6,6,160,41)
		center(30,28,"备货",12,PAPER)
		for i in 4:
			var slot=sim.stock.slots[i];var x=[67,94,120,148][i]
			if slot.is_empty():
				pass
			else:
				rect(x-7,32,14,1,Color(0.12,0.03,0.01,0.4));product(slot.cat,x,24)
				if not slot.ready:rect(x-8,30,16,2,AMBER)
	stamp(asset("hud48_ledger"),449,5,187,49)
	txt(460,24,"营业额",12,PAPER);cash.ledger(self);txt(532,24,"元",12,PAPER)
	txt(460,41,"连击",12,PAPER);txt(501,41,"× %d"%sim.combo,13,Color("a9f7cf"))
	var total=sim.sales+sim.returns
	for j in 3:stamp(asset("hud48_ink"+str(j) if total>=[180,320,460][j] else "hud48_blank"),558+21*j,[18,17,18][j],21,21)
	hot(450,6,183,44,str(KEY_SPACE))

func footer45(focus:Dictionary) -> void:
	rect(0,332,640,28,Color("2d1f1c"));rect(0,332,640,1,Color("402017"));rect(0,333,640,1,Color("ffc574"));rect(0,334,640,1,Color("99613b"))
	if sim.lesson_active():
		txt(12,352,"跟着手势按方向键" if sim.tutor.cat=="signal" else "照着英文敲 candy",12,PAPER)
	elif sim.second and focus.get("prep",false) and sim.typed=="" and sim.selected==-1:
		txt(12,352,"小筐已满，等顾客来取" if sim.stock.count()==4 else "暗签可备货   小筐 %d/4"%sim.stock.count(),12,PAPER)
	elif focus.has("cook"):
		txt(12,352,focus.name,13,PAPER)
		if sim.typed!="":
			var start=24+wide(focus.name,13)
			txt(start,352,focus.key,13,PAPER);txt(start,352,sim.typed,13,AMBER)
	elif not sim.checkout.payers(sim).is_empty() and sim.typed=="":
		var pk:Dictionary=sim.checkout.payers(sim)[0]
		var pcode:String=String(pk.get("pay_code","1.0"))
		box(8,338,44,19,Color("9a3d1f"),Color("ffd46b"),false);center(30,352,"收钱",12,PAPER)
		txt(60,352,"敲数字价码",12,PAPER)
		var px=132
		for i in pcode.length():
			var done_p=i<sim.checkout.typed.length()
			if done_p:rect(px+i*10,355,8,1,AMBER)
			txt(px+i*10,352,pcode[i],14,AMBER if done_p else Color("fff2d4"))
	elif not focus.is_empty():
		var action="备货" if focus.get("prep",false) else ("取货" if focus.cat in ["sausage","noodle"] else ("开瓶" if focus.cat=="qizi" else ("回收" if focus.cat=="empty" else feedback.LABEL[focus.cat])))
		var w=wide(action)+12
		box(8,338,w,19,Color("215647"),Color("90b18a"),false);center(8+w*.5,352,action,12,PAPER)
		txt(w+15,352,focus.name if focus.cat!="english" else "",12,PAPER)
		var x=w+wide(focus.name)+25
		var space64=mini(8,floori((237.-x)/focus.key.length()))
		for i in focus.key.length():
			if i<sim.typed.length():rect(x+i*space64,355,space64-1,1,AMBER)
			txt(x+i*space64,352,focus.key[i],mini(14,space64*2),AMBER if i<sim.typed.length() else Color("d7baa1"))
	else:txt(12,352,"正在递货……" if sim.backlog()>0 else "等下一位小伙伴进门。",12,PAPER)
	for i in 3:
		var x=[242,317,400][i];var key=["Tab","空格","F1"][i];var w=[30,35,23][i]
		var over=hot(x,336,w+35,23,str([KEY_TAB,KEY_SPACE,KEY_F1][i]))
		rect(x,341,w,15,Color("a66e48"));rect(x+1,339,w-2,16,Color("e6c499"));rect(x,340,w,14,PAPER)
		center(x+w*.5,351,key,12,INK);txt(x+w+5,352,["换单","暂停","帮助"][i],12,AMBER if over else Color("edd7b6"))
	var total_len:float=sim.shift_length()
	var ratio=clampf(sim.t/total_len,0.,1.);var mins=wall_minutes();var left=ceili(maxf(0,total_len-sim.t))
	stamp(asset("hud48_dusk" if ratio>.78 else "hud48_noon"),468,309,168,50)
	if ratio>.82:
		box(473,313,40,17,Color("723b34"),AMBER,false);center(493,326,"傍晚",12,PAPER)
	stamp(asset("hud45_sun"),475+roundi(135*ratio),315-roundi(3*sin(PI*ratio)))
	rect(474,334,156,2,Color("153127"));rect(474,334,roundi(156*ratio),2,Color("ffcb62"))
	sim.pacing.draw_flags(self,474,334,156)
	txt(482,349,"%02d:%02d"%[floori(mins/60.),mins%60],13,PAPER);rect(535,339,1,10,Color("659481"))
	center(579,349,"剩余 %d 秒"%left,12,AMBER if left>15 else Color("ffae89"))

func reactions():
	for k in sim.kids:
		if k.get("sulk",0.)<=0.:continue
		var p=k.pos-Vector2(0,height28(k)*clampf(.78+(k.pos.y-152.)*.00185,.78,1.05)+17)
		var x=roundf(p.x+sin(k.sulk*27.)*2);var y=roundf(p.y-abs(sin(k.sulk*8.))*4)
		feedback.round49(self,x-13,y-12,26,24,6,COAL);feedback.round49(self,x-12,y-11,24,22,5,Color("ff8056"))
		for side in [-1,1]:
			for j in 5:rect(x+side*(j+2)-1,y-4-floori(j*.6),2,2,COAL)
			rect(x+side*4-1,y-2,2,3,COAL);rect(x+side*4-1,y+5,2,2,COAL)
			line(x+side*14,y-4,x+side*18,y-9,AMBER,2)
		rect(x-3,y+4,7,2,COAL)

func draw_shift() -> void:
	if sim.third and sim.yesterday.flag and sim.flags<8:
		for j in mini(3,8-sim.flags):stamp(asset("fuwa"+str([2,0,4][j])),570+j*12,247-j*5,17,23)
	if sim.third:sim.cat.draw(self)
	hud45()
	var focus=sim.focus_item()
	var all=sim.choices()
	all.sort_custom(func(a,b):return a.lane<b.lane)
	protected_rects=[Rect2(sim.foot-Vector2(12,80),Vector2(24,26))]
	if not sim.second:protected_rects.append(Rect2(449,5,187,49))
	if sim.second and not sim.gesture().is_empty():protected_rects.append(Rect2(13,44,213,57))
	if sim.second:
		protected_rects.append(Rect2(4,4,630,39))
		# Keep movable order cards and noodle prompts off the grill, even between words.
		if not sim.soft_stop:
			protected_rects.append(sim.stove.TRAY)
			for i in 3:
				if sim.stove.danger(sim.stove.active[i]):protected_rects.append(Rect2(sim.stove.cell(i).position+Vector2(80,0),Vector2(26,18)))
		sim.stove.plan_labels(sim,all,protected_rects)
		if sim.opening:protected_rects.append(Rect2(10,45,204,53))
		if sim.third and not sim.soft_stop:sim.stove.reserve_counters(protected_rects)
		if sim.lesson_active():protected_rects.append(Rect2(13,45,191,76))
		if sim.window>0:protected_rects.append(sim.bubble_rect(self).grow(2))
		if sim.third and sim.cat.phase in ["in","perch"]:protected_rects.append(Rect2(sim.cat.position()-Vector2(24,45),Vector2(49,49)))
	if lesson36.step!="":protected_rects.append(Rect2(lesson36.PANEL.position,Vector2(205,57)) if feedback.fixed44 else lesson36.PANEL)
	if sim.empties>0 or sim.has_basket():protected_rects.append(Rect2(88,294,100,32))
	lesson36.shade(self)
	if prompt_time>0 and not sim.opening and (lesson36.step=="" or wide(prompt,12)<=214):
		protected_rects.append(message_box())
	if sim.opening and not sim.second:protected_rects.append(Rect2(209,7,214,25))
	for k in sim.kids:
		if k.phase=="eating":
			protected_rects.append(Rect2(k.pos-Vector2(23,62),Vector2(46,71)))
			continue
		var f=clampf(.78+(k.pos.y-152.)*.00185,.78,1.05)
		var ht=height28(k)*f
		protected_rects.append(Rect2(k.pos.x-12,k.pos.y-ht-2,24,24))
	# Avoid the actual item at rest and in flight, not just the clerk's face.
	if sim.held!="":
		var size27=package_in_hand(sim.held,sim.work.get("k",{})).get_size()
		protected_rects.append(Rect2(point27()-(size27*.5).round(),size27).grow(3))
	protected_rects.append(Rect2(286,275,68,57))
	if sim.second:sim.stock.draw(self)
	cash.draw(self)
	feedback.render(self,all)
	reactions()
	lesson36.draw(self)
	for k in sim.kids:
		if k.phase=="booked" and not k.has("tray"):draw_circle(k.pos-Vector2(0,ceilf(height28(k)*clampf(.78+(k.pos.y-152.)*.00185,.78,1.05))+7 if k.who in [1,2,3,4] or k.who in NEW34 else 69),3,AMBER)
	for b in popups:
		var pos=b.p-Vector2(0,25*(1-b.left))
		if card_rects.any(func(o):return o.intersects(Rect2(pos.x-16,pos.y-15,32,18))):continue
		center(pos.x+1,pos.y+1,b.text,13,COAL);center(pos.x,pos.y,b.text,13,AMBER)
	if prompt_time>0 and not sim.opening and (lesson36.step=="" or wide(prompt,12)<=214):
		var note=message_box()
		box(note.position.x,note.position.y,note.size.x,note.size.y,COAL,AMBER,false)
		center(note.get_center().x,note.position.y+int(note.size.y*.5)+5,prompt,12,PAPER)
	if sim.second:sim.draw_guide(self)
	elif sim.opening:
		box(209,7,214,25,COAL,AMBER,false);center(316,24,INTRO,12,PAPER)
	draw_bottles56()
	sim.pacing.draw_banner(self)
	footer45(focus)
	if sim.second and sim.raffle.open:sim.raffle.draw(self,sim)
	if sim.third and sim.quiz:sim.draw_quiz(self)

func tests() -> void:
	await load("res://summer/check.gd").new().run(self)


func save_preferences():
	GameLedger.book.settings.merge({"fast41":fast41,"enabled":feedback.enabled,"trail":feedback.trail,"fixed44":feedback.fixed44,"volume":audio20.level},true)
	GameLedger.checkpoint()
