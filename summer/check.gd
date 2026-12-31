extends RefCounted
var d
var n
var packaged=false
var shots=0
var missing=[]
var seen={}
func capture(key:String) -> void:
	if seen.has(key):return
	seen[key]=true
	d.queue_redraw();n.queue_redraw()
	await d.get_tree().process_frame
	await RenderingServer.frame_post_draw
	if "--order-shots" in OS.get_cmdline_user_args() and (key.begins_with("D1_") or key in ["159_第一天小抄","160_第一单","39_起子仍触发","150_订单与常驻货签"]):
		var shot_path="user://"+key+".png"
		demand(d.get_viewport().get_texture().get_image().save_png(shot_path)==OK,"write order capture")
	if n.visible:
		for spot in n.hotspots:demand(Rect2(92,20,456,292).encloses(spot[0]),"outside display: "+str(spot))
	if not packaged and (n.visible or key=="00_收摊" or int(key.get_slice("_",0))>=23):
		var im=d.get_viewport().get_texture().get_image()
		var dest=ProjectSettings.globalize_path("res://../验收/").simplify_path()
		assert(im.get_size()==Vector2i(1280,720))
		assert(im.save_png(dest.path_join(key+".png"))==OK)
	shots+=1
	if d.mode=="play":
		if d.sim.third and not d.sim.soft_stop and not d.sim.quiz and not d.sim.raffle.open:
			verify_meters(key)
		demand(d.card_rects.size()==d.sim.orders().size(),"all customer needs placed: "+key)
		demand(d.feedback.word_rects.size()==d.sim.choices().size(),"one tag per available category: "+key)
		for w in d.sim.choices():
			if w.has("cook"):
				var stove=d.sim.stove;var prefix=stove.prefix_ui
				var typing=prefix!="" and w.key.begins_with(prefix)
				demand(stove.readings_ui.has(w.id)==typing,"phonetics only while typing: "+key+w.name)
				if w.cat=="noodle":demand(d.feedback.word_rects[w.id].size.y==(31 if typing else 19),"compact noodle label")
				if typing:
					var tab=stove.readings_ui[w.id]
					var frame=d.get_viewport().get_texture().get_image()
					var colors=0
					for px in range(int(tab.position.x*2),int(tab.end.x*2)):
						for py in range(int(tab.position.y*2)+2,int(tab.end.y*2)-2):
							if frame.get_pixel(px,py).to_html(false)=="ffce65":colors+=1
					demand(colors>3,"typed ruby letters really drawn: "+key)
					if w.cat=="sausage":
						for j in 3:
							if not stove.active[j].is_empty() or stove.grill_words[j]!=null:
								demand(not tab.intersects(stove.cell(j)),"pinyin hides a second word")
			if w.cat=="sausage":
				var rr=d.feedback.word_rects[w.id]
				demand(rr==Rect2(177,220-19*w.index,80,18),"fixed station: "+key)
				demand(d.sim.stove.TRAY.encloses(rr) and d.sim.stove.TRAY in d.protected_rects,"short label fits")
			if d.sim.second and w.cat!="sausage":
				demand(not d.sim.stove.TRAY.intersects(d.feedback.word_rects[w.id]),"grill covered by "+w.cat+": "+key)
			if w.cat=="draw":
				var r65=d.feedback.word_rects[w.id]
				demand(Rect2(0,45,640,282).encloses(r65) and r65.get_center().x==d.sim.draw_guest.pos.x,"bubble aligned to guest")
		for i in d.card_rects.size():
			var r=d.card_rects[i]
			demand(Rect2(0,33,640,298).encloses(r),"outside HUD: "+key)
			for rect in d.protected_rects:demand(not r.intersects(rect),"portrait collision: "+key)
			for j in i:demand(not r.intersects(d.card_rects[j]),"order collision: "+key)
func press(k:int) -> void:
	var e=InputEventKey.new();e.keycode=k;e.pressed=true
	if n.visible:n._input(e)
	else:d._input(e)
func letters(text:String) -> void:
	for c in text:press(c.to_upper().unicode_at(0))
func at(x,y) -> void:
	var e=InputEventMouseButton.new();e.position=Vector2(x,y);e.pressed=true;e.button_index=MOUSE_BUTTON_LEFT
	if n.visible:n._input(e)
	else:d._input(e)
func play(skip:bool) -> void:
	var dt=.05;var step=0;var counts=0;var clock=0.;var word="";var tick=0;var motion_seen=false
	while d.mode!="result" and step<4600:
		step+=1
		if d.mode=="dialog":
			if not skip:await capture("dialog_"+d.dialogue)
			if d.dialogue=="meet":press(KEY_2);assert(d.mode=="dialog");press(KEY_1)
			else:press(KEY_SPACE)
			continue
		d.advance(dt);d.shop.base.box._process(dt)
		if d.mode!="play":continue
		if d.sim.has_basket() and not d.sim.final_pickup:
			demand(not d.sim.choices().any(func(v):return v.cat=="empty"),"basket locked until last drink")
		for k in d.sim.kids:
			if k.phase in ["enter","settling"]:
				demand(k.pat==k.limit and not k.reserved and not k.has("tray"),"early order or patience")
				demand(not d.sim.orders().has(k),"not yet standing")
		if not skip:
			if d.lesson36.step=="qizi":await capture("39_起子仍触发")
			if d.sim.t>30. and d.sim.t<44. and d.sim.foot.x<128:await capture("soda")
			if d.sim.t>118. and d.sim.kids.size()>=3:await capture("rush")
			if d.sim.t>70 and not seen.has("counter"):await capture("counter")
			if d.sim.motion=="pass":motion_seen=true
			if d.sim.kids.any(func(a):return a.phase=="drink"):await capture("drink")
		demand(d.lesson36.step!="prep" and d.sim.stock.count()==0,"no first-day stock or tutorial")
		if skip and d.sim.t>3.0:continue
		clock-=dt
		if clock<=0 and d.sim.backlog()<4:
			var item=d.sim.focus_item()
			if not item.is_empty() and not item.get("prep",false) and item.key.length()>d.sim.typed.length():
				letters(item.key[d.sim.typed.length()]);clock=.10;counts+=1
		if step%900==0:await d.get_tree().process_frame
	demand(d.mode=="result" and d.sim.closed and d.sim.friend and d.sim.card,"shift narrative and settlement")
	var a=d.sim.ledger
	assert(a.pay==30+roundi(a.sales*.2)+a.returns and a.cash==20+a.pay)
	if skip:demand(a.missed>0 and d.sim.late_friend,"late route")
	else:demand(a.served>=20 and a.returns>=3 and motion_seen and a.missed==0,"service route")
	print("SUMMARY: missed-test=",skip," served=",a.served," missed=",a.missed," sales=",a.sales," returns=",a.returns," tokens=",counts," peak=",d.sim.peak)
func demand(test:bool,why:String) -> void:
	if not test:
		push_error("FAIL: "+why)
		d.get_tree().quit(3)


func say(word:String) -> void:
	var before=n.page
	letters(word);press(KEY_ENTER)
	demand(n.page==before+1 and n.draft=="" and n.echo_age>0,"send "+word)
	letters("x");press(KEY_ENTER);n.advance(.8)
	demand(n.page==before+1 and n.draft=="","no skipping while typing")

func elapse(seconds:float) -> void:
	for i in roundi(seconds*20):d.advance(.05)

func bottles56() -> void:
	press(KEY_3);await capture("23_提篮")
	var old=JSON.stringify(n.data)
	press(KEY_B);var s=d.sim;var station=d.shop.soda
	demand(s.empties==3 and station.empties==3 and not s.has_basket(),"loose sample")
	await capture("24_倒计时")
	press(KEY_SPACE);elapse(20.);press(KEY_SPACE);demand(s.empties==3 and s.t==146.,"paused age")
	elapse(5.95);demand(s.final_pickup and s.lost==0,"last moment loose")
	letters("huishou");demand(s.due.size()==2 and s.booked_bottles==1,"one only, before timeout")
	elapse(4.2);demand(s.lost==1 and s.returns==1 and s.due.size()==1,"individual timers and reservation")
	await capture("25_剩一瓶")
	letters("huishou");elapse(2.)
	demand(s.closed and s.returns==2 and s.lost==1 and station.expired==1 and station.returned==2 and station.empties==0 and s.ledger.pay==32,"exact payout")
	press(KEY_B);s=d.sim;elapse(15.2)
	demand(s.closed and s.lost==3 and s.returns==0 and s.ledger.pay==30,"all expired no money")
	press(KEY_B);s=d.sim;letters("huishouhuishouhuishou");elapse(7.)
	demand(s.closed and s.returns==3 and s.lost==0,"three words for three bottles")
	press(KEY_T);s=d.sim
	demand(s.has_basket() and not s.choices().any(func(v):return v.cat=="empty"),"no early cash-in")
	elapse(2.);await capture("26_提篮保管");elapse(35.)
	demand(s.final_pickup and s.empties==3 and s.lost==0 and s.returns==0,"protected, no auto-claim")
	await capture("28_等候退瓶")
	letters("huix");demand(s.typed=="hui" and s.returns==0,"typo cannot submit")
	await capture("29_错误反馈");press(KEY_BACKSPACE);elapse(.25);letters("i")
	await capture("27_整篮退瓶");letters("shou")
	demand(s.booked_bottles==3 and s.due.is_empty() and s.returns==0,"one word reserves basket")
	letters("huishou");elapse(5.)
	demand(s.closed and s.returns==3 and s.lost==0 and station.returned==3 and s.ledger.pay==33,"basket returned once")
	for count in [1,2]:
		press(KEY_T);s=d.sim
		while s.due.size()>count:
			demand(station.remove_empty(1,false),"prepare smaller test sample");s.due.pop_back()
		elapse(5.);await capture("3%d_瓶数"%count);letters("huishou");elapse(5.)
		demand(s.closed and s.returns==count and s.ledger.pay==30+count,"dynamic bottle amount")
	press(KEY_T);s=d.sim;elapse(5.);press(KEY_F3);elapse(.2)
	demand(s.closed and s.returns==0 and station.empties==0,"can decline")
	demand(JSON.stringify(n.data)==old,"no trial leakage")
	print("BOTTLE56: 3 loose words=3, deadline=2+1 lost, timeout=0+3 lost, basket after 37s=3, skip=0")


func mine_run() -> void:
	press(KEY_ENTER);demand(n.phase=="aim","intro to aim")
	letters("ji");demand(n.typed=="ji","prefill")
	n.advance(.09);await capture("07_出钩前")
	press(KEY_SPACE);var left=n.remain;n.advance(.5);demand(n.remain==left,"pause");press(KEY_SPACE)
	press(KEY_ESCAPE);n.advance(.4);demand(n.remain==left,"desktop pause");press(KEY_2)
	for k in 2100:
		if n.phase=="done":break
		if n.phase=="aim" and n.score<150:
			for stone in n.rocks:
				var a=atan2(stone[0]-222.,stone[1]-47.)
				if absf(n.angle-a)<.03:
					letters(n.KEYS[n.turn%4].substr(n.typed.length()));break
		n.advance(.02)
	demand(n.phase=="done" and n.score>=150 and n.stars_added==2 and n.stars()==2,"real payout")
	print("UI57 real score=",n.score," hits=",n.mines_hit," stars=",n.stars())
	await capture("08_两星")
	demand(n.menu55==1,"keyboard defaults to shop after win")
	press(KEY_RIGHT);press(KEY_RIGHT);demand(n.menu55==0,"wrap to replay")
	press(KEY_RIGHT);press(KEY_ENTER);demand(n.app=="shop","keyboard result to shop")
	await capture("09_兑换")
	await bottles56()
	var old=JSON.stringify(n.data)
	press(KEY_1)
	for i in 4:
		demand(i==n.slot55,"selection")
		press(KEY_T);demand(d.mode=="play" and d.trial55==i and d.sim.perks==[i],"free try-on")
		if i==1:demand(is_equal_approx(d.sim.clerk41(),d.sim.base_speed55()*1.2),"shoe speed")
		if i==3:demand(d.snd.radio56,"radio mode")
		if i==0:
			letters("weilong");elapse(15.)
			demand(d.sim.reader!=-1,"book being read")
			var reader=d.sim.orders().filter(func(k):return k.id==d.sim.reader)[0];var patience=reader.pat
			elapse(.2);demand(reader.pat==patience,"reading freezes patience")
		press(KEY_ESCAPE);demand(n.visible and n.app=="shop" and JSON.stringify(n.data)==old and d.trial55==-1 and not d.snd.radio56,"trial isolated")
		press(KEY_DOWN)
	press(KEY_2)
	press(KEY_ENTER);await capture("19_确认");press(KEY_ESCAPE)
	demand(n.app=="shop" and n.stars()==2 and not n.confirm55,"cancel item")
	press(KEY_ENTER);press(KEY_ENTER);press(KEY_ENTER)
	demand(n.data.upgrades.size()==1 and n.stars()==0,"only one pair of shoes")
	press(KEY_DOWN);press(KEY_ENTER);demand(not n.confirm55 and n.stars()==0,"not enough stars")
	press(KEY_M);demand(n.app=="mine","M goes to mine")
	for points in [0,59,60,149,150,259,260,300]:
		n.start_mine();n.score=points;n.finish_mine();n.finish_mine()
		demand(n.stars_added==int(points==260),"new tier only")
	demand(n.stars()==1 and n.data.games==9,"replay accounting")
	press(KEY_ESCAPE);press(KEY_5);await capture("10_日记");press(KEY_1);await capture("11_卡片");press(KEY_ENTER)
	press(KEY_ESCAPE);press(KEY_3);await capture("12_进货");press(KEY_1);demand(n.data.board,"order board")
	press(KEY_ESCAPE);press(KEY_F5);d.welcome(true);press(KEY_F10);press(KEY_1)
	demand(n.page==3 and n.data.promise and n.stars()==1 and n.data.board,"restore record")
	await capture("13_回信");at(480,257);await capture("14_记录");press(KEY_ENTER);demand(n.page==3,"restore latest")

func cash60() -> void:
	d.welcome();d.begin(0);d.audio20.track=true;d.audio20.events.clear()
	var s=d.sim;var k=s.kids[0]
	letters("weilong")
	for i in 140:
		d.advance(.05)
		if s.served>0:break
	demand(s.sales==10 and d.cash.shown_sales(s.sales)==0 and d.cash.receipts.size()==1,"one real payment in flight")
	s.sell(k,"latiao");demand(s.sales==10 and d.cash.receipts.size()==1,"no double sale")
	elapse(.2);await capture("40_收钱")
	press(KEY_SPACE);elapse(3.);press(KEY_SPACE)
	demand(d.cash.shown_sales(s.sales)==0,"cash pauses with play")
	elapse(.35);await capture("41_飞向账本")
	elapse(.25);await capture("42_进账")
	demand(d.cash.shown_sales(s.sales)==10 and d.cash.pulse>0 and d.audio20.events.get("pay10")==1 and d.audio20.events.get("till")==1,"one click and one bell")
	elapse(.5);demand(d.cash.receipts.is_empty() and d.cash.pulse==0.,"receipt expires")
	d.cash.accept(d,Vector2(320,231),15);d.cash.accept(d,Vector2(150,320),20)
	demand(d.cash.shown_sales(45)==10 and d.audio20.events.has("pay15") and d.audio20.events.has("pay20"),"overlap and denominations")
	d.welcome();demand(d.cash.receipts.is_empty() and d.cash.pulse==0.,"reset clears money")
	d.audio20.track=false
	print("TEST: one sale, duplicate, pause, landing, overlap, clear")

func orders_only_day1() -> void:
	d.welcome();d.begin(0)
	var s=d.sim
	var cells={}
	for cat in s.CATS:
		for row in s.WORDS.data[cat]:
			var word=row[1]
			demand(d.packs.orders.has(word) and d.packs.hand.has(word),"both packet sizes: "+word)
			demand(d.packs.INDEX.data[word][2]==row[0],"name and wrapper agree")
			var cell=d.packs.orders[word].region
			demand(not cells.has(cell),"specific package: "+row[0]);cells[cell]=true
	demand(cells.size()==56 and not cells.has(d.packs.orders.qishui.region),"57 different packets")
	demand(s.choices().size()==1 and s.focus_item().key=="weilong","only Weilong")
	letters("weilongxiaobudingqishui");elapse(5.)
	demand(s.served==1 and s.sales==10 and s.stock.count()==0 and s.backlog()==0,"cannot prepare ice or glass soda")
	demand(s.choices().is_empty() and d.lesson36.step=="" and not d.lesson36.finished,"no prep lesson; keep bottle lesson")
	await capture("D1_01_idle")
	elapse(2.3);demand(s.next_story==1 and s.choices().is_empty(),"no light while entering")
	elapse(4.);demand(s.focus_item().key=="xiaobuding" and s.served==1,"ice order waits for input")
	await capture("D1_02_ice")
	letters("xiaoz");demand(s.typed=="xiao","wrong key keeps prefix")
	press(KEY_BACKSPACE);press(KEY_O);await capture("D1_03_ruby")
	demand(d.feedback.matches.size()==1 and s.focus_item().key=="xiaobuding","ice match")
	letters("buding");demand(s.choices().is_empty(),"tag turns off when accepted")
	elapse(4.);demand(s.sales==20 and s.served==2 and not s.stock.collected and not s.stock.prepared,"two actual payments")
	# Shared prefixes and simultaneous customers of the same category.
	d.welcome();d.begin(0);s=d.sim;s.kids.clear();s.next_story=s.schedule.size();s.next_spawn=999.
	s.spawn(1,"bing","",4);s.spawn(2,"gan","",1);s.spawn(0,"gan","",3);s.opening=false
	letters("xiao");demand(s.focus_item().key=="xiaobuding","first matching order")
	press(KEY_TAB);demand(s.focus_item().key=="xiaohuanxiong","Tab cycles real orders")
	letters("huanxiong");demand(s.kids[2].key=="xiaohuanxiong" and not s.kids[2].reserved,"do not swap the second child's wrapper")
	letters("xiaohuanxiong");demand(s.stock.shelf.gan[1]=="mofashi","next packet only after last order")
	s.spawn(3,"gan","",2);elapse(5.3)
	demand(s.kids.any(func(k):return k.phase=="wait" and k.key=="mofashi"),"real Mo Fa Shi order")
	await capture("D1_04_pair")
	letters("mofashi");demand(s.choices().size()==1 and s.focus_item().key=="xiaobuding","only remaining order stays lit")
	letters("xiaobuding");elapse(7.);demand(s.served==4 and s.sales==55 and s.stock.count()==0,"four orders billed once")
	# Explicitly exercise timeout and empty shelf in addition to the full missed-day route.
	s.spawn(0,"candy","",2);elapse(4.);var last=s.orders()[0];last.pat=.03;elapse(.1)
	demand(s.missed==1 and s.choices().is_empty() and s.typed=="","timeout extinguishes last label")
	await capture("D1_05_miss")
	# The old daytime prep contract still applies starting on day two.
	d.demo_august();s=d.sim;s.kids.clear();s.opening=false;s.next_story=s.schedule.size();s.next_spawn=999.
	letters("xiaobuding");demand(s.stock.count()==1,"day two: one reservation")
	elapse(6.);demand(s.stock.prepared==1 and s.stock.count(true)==1,"day two: prepared stock")
	s.spawn(1,"bing","",4);elapse(5.)
	demand(s.stock.collected==1 and s.stock.count()==0 and s.sales==10,"day two: one stock pickup, one sale")
	print("D1 CHECK: 57 unique packs, idle, arrival, no prep, typo, Tab, duplicate customer, stable wrapper, timeout; D2 prep preserved")

func run(day) -> void:
	d=day;n=d.night;packaged=OS.get_cmdline_user_args().has("--check-build");d.fast41=true
	press(KEY_ENTER);press(KEY_1);demand(d.guide_open and d.sim.t==0.,"automatic guide at opening")
	await capture("159_第一天小抄");press(KEY_ENTER);await capture("160_第一单")
	d.auto_guide=false;d.welcome(true)
	press(KEY_F9);demand(n.visible and n.data.preview53 and n.data.pay==137,"preview")
	await capture("01_电脑桌面");demand(n.arriving,"file delivery");n.advance(2.);demand(not n.arriving and n.data.game_arrived,"mine shortcut");await capture("156_收到游戏");at(50,124);demand(n.app=="","bezel")
	press(KEY_1);demand(n.app=="qq","message link");await capture("02_纸条")
	press(KEY_1);letters("z");press(KEY_ENTER);demand(n.page==0 and n.draft=="","no reply shortcut")
	letters("den");press(KEY_BACKSPACE);n.advance(.6);await capture("03_打字")
	say("ngni");await capture("04_明天");say("juzishui");await capture("05_邀请");say("kaiwan")
	press(KEY_ENTER);demand(n.app=="mine" and n.phase=="intro","accept invite")
	await capture("06_矿场引导");await mine_run()
	await orders_only_day1()
	await cash60()
	for skip in [false,true]:
		d.welcome();d.begin(int(skip));await play(skip);d.advance(1.0);await capture("00_收摊" if not skip else "low")
		press(KEY_SPACE);demand(n.visible and not n.data.has("preview53"),"normal night")
		press(KEY_1);await capture("15_晚到" if skip else "normal")
		say("jiaowo");press(KEY_F5);d.welcome(true);press(KEY_F10);press(KEY_1)
		demand(n.page==1 and n.data.late==skip and n.data.reply==1,"resume chat")
		say("zhaowo");say("mingtianjian");press(KEY_ENTER);demand(n.app=="" and not n.data.promise,"decline")
		await capture("16_约定");press(KEY_6);await capture("17_关机");press(KEY_ENTER)
		demand(n.app=="end" and n.data.games==0 and n.saved,"skip game")
		await capture("18_晚安")
		press(KEY_ENTER);await run_august(false,skip)
		if not skip:
			await evening61();press(KEY_6);press(KEY_ENTER);press(KEY_ENTER);await third63()
	d.welcome(true);press(KEY_F9);press(KEY_2)
	n.start_mine();n.score=60;n.finish_mine();await capture("20_一星")
	at(320,254);demand(n.app=="shop" and n.slot55==0,"mouse, single star")
	await capture("21_小人书");at(164,130);await capture("22_确认");at(247,178)
	demand(n.stars()==0 and n.data.upgrades==[0],"mouse confirm book")
	press(KEY_M);n.start_mine();n.score=260;n.finish_mine();press(KEY_ENTER);press(KEY_3);press(KEY_ENTER);press(KEY_ENTER)
	demand(n.stars()==0 and n.data.upgrades==[0,2],"three star alternative")
	press(KEY_P);demand(d.sim.has_basket() and 0 in d.sim.perks,"purchased perks together");press(KEY_ESCAPE)
	d.welcome();d.begin(0);d.sim.perks=[0,2]
	await play(false)
	demand(d.sim.returns==3 and d.sim.lost==0 and d.shop.soda.returned==3,"whole day with basket")
	print("FULL56: full shift, no loose returns, all three at close")
	for row in n.CHAT.CHOICES:
		for c in row:demand(n.wide(c[0]+c[1]+c[2],13)+n.wide(c[3],15)<287,"reply width: "+c[1])
	demand(seen.has("39_起子仍触发"),"opener lesson after direct ice order")
	d.welcome(true)
	if not d.first_night.is_empty():
		var original=JSON.stringify(d.first_night);await capture("79_选人");press(KEY_F7)
		demand(d.sim.second and d.sim.perks.size()==d.first_night.upgrades.size() and d.first_night.upgrades.all(func(v):return int(v) in d.sim.perks) and d.sim.yesterday.cash==d.first_night.cash,"60 read-only transfer")
		if 1 in d.sim.perks:demand(is_equal_approx(d.sim.clerk41(),d.sim.base_speed55()*1.2),"shoes carried")
		cook("SAUSAGE");elapse(7.5);cook("FLIP");elapse(6.);cook("SERVE_SAUSAGE");elapse(4.);demand(d.sim.sales==30 and original==JSON.stringify(d.first_night),"old night stays untouched")
		print("TEST: read-only 60 night to day 2")
		d.welcome(true)
	else:push_warning("No local 60 save")
	press(KEY_F8);await run_august(true)
	var carried=d.sim.tickets;press(KEY_6);press(KEY_ENTER);press(KEY_ENTER);demand(d.sim.tickets==carried and carried>0 and d.sim.stove.limit()==0,"board carry and no default warmer");await third63(true)
	d.welcome(true);press(KEY_F5);await third63()
	await warmer64()
	await bowls64()
	await pause65()
	await grill66()
	await kitchen69()
	await stock_signs70()
	await words70()
	await board_test()
	await simple_day_three()
	d.welcome(true);press(KEY_F9);press(KEY_2);n.start_mine();n.finish_mine();press(KEY_ENTER);demand(n.app=="shop" and n.stars()==0,"zero star enter exchange")
	d.welcome(true);press(KEY_F5);press(KEY_8);await capture("158_第三天小抄");press(KEY_ENTER)
	await verify_twilight()
	await verify_fixed_shadows()
	print("PASS: preview70M shots=",shots," release=",packaged)
	d.get_tree().quit()


func target64(pool:String) -> Dictionary:
	for item in d.sim.choices():
		if item.get("cook","")==pool:return item
	return {}
func cook(pool:String) -> void:
	var w=target64(pool)
	if w.is_empty():demand(false,"missing word "+pool+" at "+str(d.sim.t));return
	letters(w.key);demand(d.sim.typed=="","cooking completed "+pool)
func run_august(demo:bool,miss_all:=false) -> void:
	var s=d.sim
	demand(s.second and s.opening and d.shop.art.grill.visible and s.sales==0 and s.stock.count()==0,"new day, new grill")
	demand(d.shop.dates.all_stock.visible==s.yesterday.board and s.has_basket()==demo,"board, basket")
	press(KEY_8);await capture("150_图鉴");var start=s.t;elapse(10.);demand(s.t==start and d.guide_open,"guide pauses");press(KEY_ENTER)
	await capture("61_烤肠开张")
	demand(s.grill.mode.count("empty")==3,"starts empty")
	press(KEY_1);press(KEY_2);press(KEY_3);elapse(.2)
	demand(s.grill.mode.count("empty")==3 and s.stove.limit()==0 and not d.shop.art.box.visible,"digits inert and no free warmer")
	var word=target64("SAUSAGE");print("TEST: first sausage ",word.key);letters(word.key.left(3));await capture("62_首单跟打");press(KEY_BACKSPACE);letters(word.key.substr(2));elapse(.25)
	await capture("112_走向烤盘");elapse(2.75);await capture("113_正面烤制")
	demand(s.grill.mode[0]=="raw" and target64("SAUSAGE").is_empty(),"no second stock without box")
	var time=s.grill.seconds[0];press(KEY_SPACE);elapse(12.);press(KEY_SPACE);demand(time==s.grill.seconds[0],"paused")
	elapse(4.);await capture("81_翻面")
	if miss_all:
		elapse(3.9);await capture("151_翻面警告");demand(s.stove.alarm_count>0,"flip alarm")
		var count_alarm=s.stove.alarm_count;press(KEY_SPACE);elapse(4.);press(KEY_SPACE);demand(s.stove.alarm_count==count_alarm,"alarm paused")
		elapse(4.1);demand(s.stove.burnt==1 and s.sales==0,"flip timeout")
		await capture("83_清焦");cook("BURNT");elapse(.7);cook("SAUSAGE");elapse(6.)
	print("TEST: flip ",target64("FLIP").key);cook("FLIP");elapse(2.);await capture("114_反面烤制");elapse(3.6);await capture("82_可取")
	if miss_all:
		var before_alarm=s.stove.alarm_count;elapse(6.3);await capture("152_出炉警告");demand(s.stove.alarm_count>before_alarm,"serve alarm")
		elapse(2.7);demand(s.stove.burnt==2,"ready timeout");cook("BURNT");elapse(.7);cook("SAUSAGE");elapse(6.);cook("FLIP");elapse(5.6)
	print("TEST: deliver ",target64("SERVE_SAUSAGE").key);cook("SERVE_SAUSAGE");elapse(4.)
	demand(s.sales==30 and not s.opening and target64("SAUSAGE").is_empty() and s.stock.count()==0,"one customer one sale no prep")
	var bad=false
	for i in 4000:
		if d.mode=="result":break
		if d.mode=="dialog":
			await capture("63_"+d.dialogue);press(KEY_SPACE);continue
		d.advance(.05);d.shop.base.box._process(.05)
		if d.mode!="play":continue
		if i%800==0:await d.get_tree().process_frame
		if miss_all:
			if s.lesson_active():press(KEY_F3)
			continue
		demand(not s.kids.any(func(child):return child.who==8),"no Xiaoyu on day 2")
		if s.orders().size()>=2 and not s.lesson_active():await capture("140_两单同来")
		if s.lesson_active():
			var timer=s.t;var food=s.grill.seconds.duplicate();var buyer=s.tutor;var pat=buyer.pat;var draw_left=s.window
			elapse(12.)
			demand(timer==s.t and food==s.grill.seconds and buyer.pat==pat and s.window==draw_left,"instruction freezes all clocks")
			if buyer.cat=="english":
				letters("ca");await capture("108_英文教学");letters("ndy");continue
		if s.backlog()>=3:continue
		var k=s.gesture()
		if not k.is_empty():
			await capture("65_"+k.story)
			if not bad:
				press(KEY_DOWN);demand(k.cursor==0,"wrong arrow");bad=true
			press(k.pattern[k.cursor]);continue
		if s.window>0 and s.typed=="":
			demand(s.draw_guest.paid and s.draw_guest.pos==s.BOARD_POINT and s.draw_guest.path.is_empty(),"same paid guest at board")
			await capture("66_抽奖");letters("ch");await capture("109_抽奖跟打");letters("ou");var was=s.t;var count=s.tickets
			demand(s.raffle.open,"chou opens board");await capture("84_摸彩")
			press(KEY_RIGHT);press(KEY_ENTER);press(KEY_ENTER);elapse(.35)
			demand(s.t==was and s.tickets==count+1 and s.raffle.opened.size()==s.tickets,"one ticket and freeze")
			if s.wins>0:await capture("85_揭奖")
			press(KEY_ENTER);continue
		var item=s.focus_item()
		if item.is_empty() or item.get("prep",false):continue
		if item.cat=="english":await capture("67_"+item.key)
		if item.cat=="empty" and s.final_pickup:await capture("68_退瓶")
		if i%2==0:letters(item.key[s.typed.length()])
	demand(d.mode=="result" and s.closed,"second shift ends")
	var a=s.ledger
	print("TEST: August 3 ",s.sales_by_story," totals ",a.served," missed=",a.missed," returns=",a.returns," tickets=",a.tickets," sales=",a.sales," pay=",a.pay," cash=",a.cash)
	demand(a.day==2 and a.cash==int(s.yesterday.cash)+a.pay and a.pay==40+roundi(a.sales*.35)+a.returns+5*a.tickets-a.cost,"cash carried once")
	if miss_all:
		demand(s.missed>0 and s.signals==0 and s.card,"second day late path");return
	demand(s.missed==0 and s.stove.stored==0 and s.signals==2 and a.returns==1,"three arrows orders, prep, returns")
	for id in ["grill","again","wave","wave2","english","english2","card"]:demand(s.sales_by_story.has(id),"story "+id)
	demand(0<s.tickets and s.tickets==s.offers and s.tickets<=12 and s.wins<=3 if demo else s.tickets==0,"only requested tickets")
	d.advance(1.);await capture("69_提篮收摊" if demo else "69_第二天收摊");press(KEY_SPACE)
	demand(n.visible and n.second and n.data.cash==a.cash,"second evening opens")
func evening61() -> void:
	await capture("70_第二晚");n.advance(2.);demand(n.data.game_arrived,"orchard automatic update");await capture("157_自动更新");press(KEY_1);await capture("71_小禾")
	letters("jizhula");press(KEY_ENTER);letters("seeyou");press(KEY_ENTER)
	demand(n.data.talk==[1,0] and not n.unread and n.august.people==["小禾","Ben"],"friends answered");await capture("72_聊天记录");press(KEY_ESCAPE);press(KEY_2)
	await capture("73_果园介绍");press(KEY_ENTER);var g=n.august.orchard;var base=n.stars()
	press(KEY_RIGHT);n.advance(.16);press(KEY_SPACE);press(KEY_P);var prior=g.left;n.advance(3.)
	demand(g.left==prior and g.bombs.size()==1,"orchard pause");press(KEY_P)
	press(KEY_LEFT);n.advance(.16);press(KEY_DOWN);n.advance(.16);await capture("74_泡泡果园")
	for i in 16:n.advance(.1)
	await capture("86_十字水浪")
	demand(g.water.has(Vector2i(3,0)) and not g.water.has(Vector2i(4,0)) and g.drops.has(Vector2i(3,0)) and g.hearts==3,"cover and crate")
	n.advance(.5);press(KEY_UP);n.advance(.17)
	for i in 3:press(KEY_RIGHT);n.advance(.16)
	demand(g.points==1,"real fruit collected")
	press(KEY_SPACE);n.advance(2.);demand(g.hearts==2,"water hurts")
	g.capacity=2;g.bombs.clear();g.bombs[Vector2i(0,0)]=.01;g.bombs[Vector2i(1,0)]=1.;n.advance(.1)
	demand(g.bombs.is_empty() and g.water.has(Vector2i(3,0)),"chain reaction")
	for j in 2:
		if j==1:press(KEY_R);demand(g.running,"explicit replay")
		g.points=10;g.finish(n,"果篮装满啦！");demand(g.done and n.stars()==base+3,"orchard stars once")
	await capture("75_果园结算");press(KEY_ENTER);demand(n.app=="shop","orchard enter exchange");await capture("76_保温箱")
	for text in n.EFFECTS:demand(n.wide(text,12)<190,"effect fits row: "+text)
	for text in n.SHORT_EFFECTS:demand(n.wide(text,11)<90,"effect fits card: "+text)
	press(KEY_5);press(KEY_5);demand(4 in n.data.upgrades and n.stars()==base+1,"warmer once")
	press(KEY_ESCAPE);press(KEY_7);press(KEY_ENTER);demand(n.app=="pit" and n.phase=="aim","mine remains playable")
	letters("jin");n.advance(.15);demand(n.phase=="out","pit launches")
	press(KEY_ESCAPE);press(KEY_3);await capture("141_两种进货用途");var cash=n.data.cash;press(KEY_1);press(KEY_1);demand(n.data.flag and n.data.cash==cash-50,"flags once")
	press(KEY_ESCAPE);press(KEY_5);await capture("77_小账本");press(KEY_ESCAPE);press(KEY_6);press(KEY_ENTER)
	demand(n.saved and n.app=="end","night 2 save");await capture("78_晚安")
	press(KEY_R);press(KEY_F10);demand(n.second and n.data.day==2 and n.data.flag and n.data.talk.size()==2 and n.stars()==base+1,"night 2 restored")
	print("TEST: two friends, orchard, savings, night 2 restore")

func quiz63(s) -> void:
	var before=s.problem;var frozen=s.t;var water=s.desk.water
	await capture("94_奥数本");press(KEY_0);press(KEY_ENTER);elapse(3.)
	demand(s.quiz and s.problem!=before and not s.invited and s.t==frozen and s.desk.water==water,"wrong answer rotates and clocks freeze")
	await capture("95_换题")
	for c in str(s.RIDDLES[s.problem][2]):press(c.unicode_at(0))
	press(KEY_ENTER);demand(not s.quiz and s.invited,"milk tea invitation")
func third63(skip:=false):
	var s=d.sim;var a=s.yesterday;var before=a.cash
	demand(s.third and s.opening and s.desk.visible and s.desk.water==3 and s.stove.limit()==(5 if 4 in s.perks else 0),"third morning equipment")
	await capture("90_泡面桌")
	var initial=s.stove.readings()
	demand(initial.water[0]==3 and not initial.has(0) and not initial.has(1) and initial.has("box")== (s.stove.box!=null),"water, no empty bowls, no imaginary warmer")
	print("TEST: fixed dial positions ",s.stove.sites)
	press(KEY_4);press(KEY_5);press(KEY_6);elapse(.3)
	demand(s.desk.water==3 and not target64("NOODLE").is_empty(),"no digit cooking")
	print("TEST: first noodles ",target64("NOODLE").key);cook("NOODLE");elapse(4.);demand(s.desk.water==2 and s.desk.bowls[0]=="steep" and target64("NOODLE").is_empty(),"one bowl per order")
	await capture("125_碗边倒计时");var before_pause=s.stove.readings()
	demand(before_pause.water[0]==2 and before_pause[0][0]==s.desk.seconds[0] and not before_pause.has(1),"only the filled bowl gets a timer")
	press(KEY_SPACE);elapse(12.);press(KEY_SPACE);demand(s.stove.readings()==before_pause,"device timers stay paused")
	elapse(5.5);await capture("91_端面词")
	demand(s.desk.bowls[0]=="ready","noodles ready")
	if skip:
		elapse(9.);demand(s.desk.bowls[0]=="soggy" and s.stove.readings()[0][0]==0,"soggy")
		await capture("126_面坨半价")
	print("TEST: serve noodles ",target64("SERVE_NOODLE").key);cook("SERVE_NOODLE");elapse(3.5)
	demand(s.sales==(25 if skip else 50) and s.bowls_sold==1,"correct fresh and late prices")
	if not skip:
		cook("SAUSAGE");elapse(2.);demand(target64("SAUSAGE").prep,"warmer permits multiple prep")
	else:demand(target64("SAUSAGE").is_empty() and not d.shop.art.box.visible,"third day without purchase still no prep")
	for i in 4000:
		if d.mode=="result":break
		if d.mode=="dialog":
			await capture("96_"+d.dialogue);press(KEY_SPACE);continue
		if s.quiz:await quiz63(s);continue
		d.advance(.05);d.shop.base.box._process(.05)
		if d.mode!="play":continue
		if i%800==0:await d.get_tree().process_frame
		if skip:continue
		if s.kids.any(func(k):return k.phase=="eating"):await capture("104_小板凳")
		if s.t>137:await capture("153_傍晚")
		if s.cat.phase=="in" and s.cat.position().x<540:
			var at_door=s.cat.position()
			letters(s.cat_word[1]);demand(s.cat.phase=="out" and s.cat.position().distance_to(at_door)<.1,"cat turns without teleport");continue
		if s.cat_left>0:
			var command=s.cat_word.duplicate()
			demand(command[0].length()==1 and command[1].length()<=3,"single Chinese character")
			await capture("92_小橘");letters(command[1].left(1));await capture("142_赶猫跟打");letters(command[1].substr(1));continue
		if s.flag_left>0:
			demand(s.draw_guest.paid and s.draw_guest.pos==s.BOARD_POINT,"fuwa buyer physically present")
			await capture("93_福娃");letters("fuwa");continue
		if s.backlog()>=3:continue
		if s.window>0:
			letters("chou");press(KEY_ENTER);elapse(.3);press(KEY_ENTER);continue
		if not target64("BOIL").is_empty():await capture("97_烧水")
		if s.desk.boiling>0 and not seen.has("127_壶旁烧水"):
			demand(s.stove.readings().water[0]==s.desk.boiling,"boil countdown at flask")
			await capture("127_壶旁烧水")
		if s.stove.stored>0:
			demand(target64("STORE").is_empty() and target64("SERVE_SAUSAGE").is_empty(),"no extra word with warmer")
			await capture("105_自动收箱")
		var k=s.gesture()
		if not k.is_empty():press(k.pattern[k.cursor]);continue
		var item=s.focus_item()
		if not item.is_empty() and not item.get("prep",false):letters(item.key)
	demand(d.mode=="result" and s.closed and s.invited and s.card,"day three completes with invitation")
	var l=s.ledger
	print("TEST: third skip=",skip," served=",s.served," missed=",s.missed," bowls=",l.bowls," cats=",s.chased," flags=",s.flags," tickets=",l.tickets," boiled=",l.refills," sales=",l.sales," pay=",l.pay," cash=",l.cash)
	demand(l.day==3 and l.attempts==2 and l.cash==before+l.pay and l.pay==50+l.share+l.returns+10*s.flags+5*l.draws_today,"ledger and no duplicate ticket money")
	if skip:
		demand(s.missed>0 and s.chased==0 and s.bowls_sold==1 and s.soggy==1,"misses still progress");return
	demand(s.seated==5 and seen.has("104_小板凳") and s.chased==3 and s.bowls_sold==5 and s.refills>0 and s.stove.stored>0 and s.stove.taken>0 and s.missed==0 and s.signals==1,"customers, kettle, spoiled, cat")
	demand(s.flags>0 if a.flag else s.flags==0,"flag supply")
	d.advance(1.);await capture("98_第三天收摊");press(KEY_SPACE)
	demand(n.visible and n.august.third and n.data.talk.is_empty() and n.data.invited,"third desktop")
	await capture("99_第三晚");press(KEY_1);await capture("100_小满")
	letters("daibenzi");press(KEY_ENTER);press(KEY_F5);d.welcome(true);press(KEY_F10);press(KEY_1)
	demand(n.data.day==3 and n.data.talk==[1],"chat restore")
	letters("kanmao");press(KEY_ENTER);letters("liubei");press(KEY_ENTER);await capture("101_隔壁奶茶店")
	press(KEY_ESCAPE);press(KEY_5);await capture("102_暑假日记");press(KEY_ESCAPE);press(KEY_6);press(KEY_ENTER)
	demand(n.data.talk==[1,1,1] and n.saved and n.app=="end" and n.data.cash==l.cash,"day three save and end")
	await capture("103_第三晚关机")


func warmer64():
	d.welcome(true);press(KEY_F5);var s=d.sim;var stove=s.stove
	s.kids.clear();s.opening=false;s.next_spawn=999.;s.next_story=s.schedule.size();s.cats=3;s.next_flag=999.
	for batch in [3,2]:
		for j in batch:cook("SAUSAGE")
		demand(stove.spare()<=5,"reserve space before starting")
		elapse(7.7)
		if batch==3:
			await capture("111_三格固定烤签")
			for index in 3:
				var w=s.choices().filter(func(item):return item.get("index",-1)==index and item.get("cook","")=="FLIP")[0]
				demand(d.feedback.word_rects[w.id]==stove.cell(index),"stable triple flip positions")
		for j in batch:cook("FLIP")
		elapse(6.5)
		demand(s.grill.mode.count("empty")==3 and stove.stored==stove.count() and s.sales==0 and stove.burnt==0,"automatic transfer without a sale")
	demand(stove.count()==5 and target64("SAUSAGE").is_empty() and s.stock.count()==0,"full shuts prep; no basket")
	demand(stove.readings().box[0]==5,"full stock number")
	await capture("106_满箱停止备货")
	s.spawn(1,"sausage","check",2);elapse(5.)
	demand(stove.count()==4 and stove.taken==1 and s.sales==30 and target64("SAUSAGE").prep,"customer takes exactly one, reopens prep")
	stove.box.reset(0);s.spawn(2,"sausage","check2",0);elapse(4.)
	cook("SAUSAGE");elapse(7.7);cook("FLIP");elapse(6.8)
	demand(s.sales==60 and stove.stored==6 and stove.taken==2 and stove.count()==0,"hungry customer takes fresh sausage automatically")
	print("TEST: automatic warmer 3 + 2, stops at 5, two customers, 2 sales, zero keystrokes after flip")


func bowls64():
	d.welcome(true);press(KEY_F5);var s=d.sim
	s.next_spawn=999.;s.next_story=s.schedule.size();s.next_flag=999.;s.cats=3
	s.spawn(0,"noodle","extra",0);cook("NOODLE");cook("NOODLE")
	demand(s.desk.water==1 and target64("NOODLE").is_empty(),"two reservations, no phantom third bowl")
	elapse(10.5);var tags=s.choices().filter(func(v):return v.get("cook")=="SERVE_NOODLE")
	demand(tags.size()==2 and tags[0].key!=tags[1].key and tags[0].buyer!=tags[1].buyer,"two independent labels")
	var counters=s.stove.readings()
	demand(counters[0][0]==s.desk.seconds[0] and counters[1][0]==s.desk.seconds[1] and counters.water[0]==1,"independent bowl timers")
	await capture("107_两碗各有词牌");letters(tags[1].key.left(2));await capture("132_两碗分别跟打")
	letters(tags[1].key.substr(2));letters(tags[0].key)
	var both=false;var start_step=0
	for step in 240:
		d.advance(.05)
		if s.kids.filter(func(k):return k.phase=="eating").size()==2 and not both:
			both=true;start_step=step;await capture("133_两人同时入座");verify_seats(s)
		elif both and step>=start_step+10 and s.kids.filter(func(k):return k.phase=="eating").size()==2:
			await capture("134_端碗夹面")
	demand(both,"two diners seated on different stools")
	demand(s.sales==100 and s.stove.picked==2 and s.desk.bowls.count("empty")==2,"both sold exactly once")
	demand(not s.stove.readings().has(0) and not s.stove.readings().has(1),"no empty bowl readouts")
	await capture("128_端走两碗")
	print("TEST: two independent noodle orders, served in reverse, sales 100")

func pause65():
	d.welcome(true);press(KEY_F8);var s=d.sim
	for pool in ["SAUSAGE","FLIP","SERVE_SAUSAGE","BURNT"]:
		for row in s.stove.DECK.data[pool]:
			demand(row[0].length()<=3 and row[1].length()<=9 and d.wide(row[0],14)<=42,"short word: "+row[0])
	s.next_spawn=999.;s.next_story=s.schedule.size();cook("SAUSAGE");elapse(7.)
	var w=target64("FLIP");letters(w.key.left(2));var remains=s.grill.seconds[0]
	demand(remains>0 and s.grill.mode[0]=="flip","in flip stage")
	for story in ["wave","english"]:
		s.spawn(2 if story=="wave" else 0,"signal" if story=="wave" else "english",story,6 if story=="wave" else 7)
		var child=s.kids.back();s.arrived(child);d.advance(.05)
		if d.mode=="dialog":press(KEY_SPACE)
		demand(s.lesson_active() and s.typed=="","interrupted word parked")
		var seconds=s.grill.seconds[0];elapse(25.)
		demand(seconds==s.grill.seconds[0] and s.grill.mode[0]=="flip","no cooking during another lesson")
		if story=="wave":press(KEY_LEFT);elapse(8.);await capture("110_教学中停火");press(KEY_UP)
		else:letters("can");elapse(10.);letters("dy")
		demand(not s.lesson_active() and s.typed==w.key.left(2) and seconds==s.grill.seconds[0],"partial restored on finish")
	letters(w.key.substr(2));demand(s.stove.active[0].lock,"resume cooking from parked prefix")
	print("TEST: short labels, fixed coordinates, flip paused during gestures and English, partial restored")
	d.welcome(true);press(KEY_F8);s=d.sim;s.opening=false;s.kids.clear();s.next_story=s.schedule.size();s.next_spawn=999.
	s.spawn(1,"candy","",2);elapse(4.);letters(s.kids[0].key)
	for i in 220:
		d.advance(.05)
		if s.draw_id>=0:break
	demand(s.draw_id>=0 and s.window==0 and s.kids[0].paid,"no draw in transit")
	elapse(4.);demand(s.window>0 and s.draw_guest.phase=="draw_wait","guest waits by board")
	var left=s.window;var pat=s.t;var money=s.sales
	s.spawn(0,"english","english",7);var visitor=s.kids.back();visitor.path=[];visitor.phase="wait";visitor.pos=s.LANES[0]
	s.begin_lesson(visitor);letters("can");elapse(18.)
	demand(s.window==left and s.t==pat,"live raffle pauses during tutorial")
	press(KEY_F3);demand(not s.lesson_active() and s.typed=="","skip restores prior input")
	press(KEY_SPACE);elapse(22.);press(KEY_SPACE);demand(s.window==left and s.t==pat,"pause freezes draw")
	elapse(s.window+.15);await capture("154_不高兴");demand(s.kids.any(func(k):return k.get("sulk",0.)>0),"angry guest");elapse(.8);demand(s.window==0 and s.draw_id==-1 and s.bonus==0 and s.missed==0 and s.tickets==0 and s.sales==money,"ignored draw does not cost a sale")
	print("TEST: walk to board, request only after arrival, pause, timeout without loss")


func grill66():
	d.welcome(true);press(KEY_F5);var s=d.sim;var stove=s.stove
	s.kids.clear();s.opening=false;s.next_spawn=999.;s.next_story=s.schedule.size();s.cats=3;s.next_flag=999.
	for j in 3:cook("SAUSAGE")
	elapse(7.7)
	var rows=s.choices().filter(func(w):return w.get("cook")=="FLIP")
	demand(rows.size()==3,"three flip words at once")
	var front=rows.filter(func(w):return w.index==0)[0]
	var back=rows.filter(func(w):return w.index==2)[0]
	var pixels=[]
	for j in 3:
		s.foot=[Vector2(145,267),Vector2(202,240),Vector2(275,207)][j]
		d.advance(0.);await capture("%d_店员换位"%(115+j))
		var image=d.get_viewport().get_texture().get_image()
		for i in 3:
			var r=stove.cell(i);var crop=image.get_region(Rect2i(r.position*2,r.size*2)).get_data()
			if j==0:pixels.append(crop)
			else:demand(pixels[i]==crop,"row pixels moved with clerk: "+str(i))
	# Simulate the middle sausage leaving for the warmer while both neighbours remain.
	stove.clear_slot(1);stove.box.reset(3);await capture("118_中间空位")
	demand(target64("SAUSAGE").is_empty(),"no prompt for a full warmer")
	for w in [front,back]:
		demand(d.feedback.word_rects[w.id]==stove.cell(w.index),"row shifted after removal")
		var r=stove.cell(w.index);var region=Rect2i(r.position*2,r.size*2)
		demand(d.get_viewport().get_texture().get_image().get_region(region).get_data()==pixels[w.index],"neighbour pixels changed")
	stove.box.reset(0);var prep=target64("SAUSAGE");demand(prep.index==1,"next offer in middle")
	letters(prep.key.left(2));stove.clear_slot(0);await capture("119_备肠打字不移位")
	demand(target64("SAUSAGE").index==1 and d.feedback.word_rects[prep.id]==stove.cell(1),"keep partial in original slot")
	print("TEST: 3 grill rows pixel-stable at 3 clerk positions and across a middle gap, prep stays anchored")

	# Check the real glyphs on the tray, not the text already present in the footer.
	d.welcome(true);press(KEY_F8);s=d.sim;stove=s.stove
	var first=target64("SAUSAGE");var checked=0;var margin;var samples={}
	for pool in ["SAUSAGE","FLIP","SERVE_SAUSAGE","BURNT"]:
		for pair in stove.DECK.data[pool]:
			var name:String=pair[0];var key:String=pair[1]
			var parts:Array=d.feedback.PARTS.data[key]
			demand(parts.size()==name.length() and "".join(parts)==key,"syllable alignment: "+name)
			stove.words[first.token]={"pool":"SAUSAGE","name":name,"key":key}
			d.queue_redraw();await d.get_tree().process_frame;await RenderingServer.frame_post_draw
			var screen=d.get_viewport().get_texture().get_image()
			var outside=screen.get_region(Rect2i(514,442,12,30)).get_data()
			if checked==0:margin=outside
			demand(outside==margin,"grill word outside tray: "+name)
			var start=195 if name.length()==3 else 203
			for px in range(355,514):
				if px>=2*start and px<2*(start+15*name.length()-1):continue
				for py in range(444,472):
					demand(screen.get_pixel(px,py)==screen.get_pixel(355,444),"extra text or divider: "+name)
			for j in name.length():
				var left=2*(start+15*j)
				var glyph=screen.get_region(Rect2i(left,444,28,28))
				var lit=0
				for px in 28:
					for py in 28:
						if glyph.get_pixel(px,py).g>.9:lit+=1
				demand(d.FONT.has_char(name.unicode_at(j)) and lit>20,"missing Hanzi: "+name[j])
				var signature=hash(glyph.get_data())
				demand(samples.get(signature,name[j])==name[j],"different Chinese characters look identical: "+name)
				samples[signature]=name[j]
			checked+=1
			if key=="fangyigen":await capture("120_放一根")
	print("TEST: rendered ",checked," centered Chinese words without task labels, ",samples.size()," distinct glyphs; no overflow; all syllables aligned")
	stove.words[first.token]={"pool":"SAUSAGE","name":"放一根","key":"fangyigen"}
	letters("fan");await capture("121_首字未满");check_hanzi(0)
	letters("g");await capture("122_放字点亮");check_hanzi(1)
	letters("yi");await capture("123_放一点亮");check_hanzi(2)
	press(KEY_BACKSPACE);await capture("124_退格还原");check_hanzi(1)
	press(KEY_ESCAPE);demand(s.typed=="","clear partial input")
	print("TEST: highlight only completed syllables and undo per syllable on backspace")

func check_hanzi(done:int) -> void:
	var frame=d.get_viewport().get_texture().get_image()
	for j in 3:
		var lit=0
		var left=2*[192,213,230][j]
		for px in range(left,left+28):
			for py in range(444,472):
				var color=frame.get_pixel(px,py)
				if color.r>.95 and color.g>.7 and color.b<.55:lit+=1
		demand(lit>150 if j<done else lit==0,"wrong Chinese progress: "+str(done)+" char "+str(j))

func verify_meters(key:String) -> void:
	var stove=d.sim.stove;var view=d.get_viewport().get_texture().get_image()
	var zones=[]
	for id in stove.readings():
		var p=stove.sites[id];var r=Rect2(p-Vector2(10,10),Vector2(20,20))
		demand(Rect2(0,45,640,281).encloses(r) and not r.intersects(stove.TRAY),"meter location: "+key+str(p))
		for item in d.feedback.word_rects.values():demand(not r.intersects(item),"word on count: "+key)
		for other in zones:demand(not r.intersects(other),"meter overlap: "+key)
		zones.append(r)
		var ink=0
		for x in range(int(2*p.x)-10,int(2*p.x)+8):
			for y in range(int(2*p.y)-12,int(2*p.y)+12):
				if view.get_pixel(x,y).r>.92:ink+=1
		demand(ink>14,"missing digit: "+key+str(id))

func verify_seats(s):
	var seen_slots=[]
	for k in s.kids:
		if k.phase!="eating":continue
		var seat=d.diners[k.seat63];var top=seat.get_parent().get_node("Plank")
		demand(seat.is_visible_in_tree() and seat.get_index()>top.get_index(),"sitting layer must cover plank")
		demand(k.pos==seat.global_position and k.seat63 not in seen_slots,"one real seat per guest")
		var rest=top.global_position+top.texture.get_size()*.5
		demand((k.pos-Vector2(0,20)).distance_to(rest)<=3.,"hip centered on stool")
		seen_slots.append(k.seat63)
		print("TEST: seated guest=",k.who," stool=",k.seat63," hip=",k.pos-Vector2(0,20)," plank=",rest)
func kitchen69():
	d.welcome(true);press(KEY_F5);var s=d.sim
	for pool in ["NOODLE","SERVE_NOODLE","BOIL"]:
		for item in s.stove.DECK.data[pool]:
			var parts:Array=d.feedback.PARTS.data[item[1]]
			demand(parts.size()==item[0].length() and "".join(parts)==item[1],"noodle syllables: "+item[0])
	var offer=target64("NOODLE")
	letters(offer.key.left(4));await capture("129_冲泡面跟打")
	var before=d.feedback.word_rects[offer.id].end.y
	demand(before==271,"first bowl tag beside table")
	press(KEY_ESCAPE);await capture("130_面词收起")
	demand(s.stove.readings_ui.is_empty() and d.feedback.word_rects[offer.id].end.y==before,"clear spelling without moving label baseline")
	s.kids.clear();s.opening=false;s.next_spawn=999.;s.next_story=s.schedule.size();s.next_flag=999.
	s.desk.water=0;var boil=target64("BOIL");letters(boil.key.left(2));await capture("131_烧水跟打");press(KEY_ESCAPE)
	s.t=15.7;elapse(1.);await capture("135_小橘进店")
	demand(s.cat.phase=="in" and s.cat_left==0 and s.cat.position().x<640 and s.choices().any(func(w):return w.cat=="cat"),"cat approaches before taking basket")
	var frozen=s.cat.position();press(KEY_SPACE);elapse(4.);press(KEY_SPACE);demand(s.cat.position()==frozen,"cat paused")
	elapse(1.15);await capture("136_小橘跃上")
	demand(s.cat.position().y<190 and s.cat_left==0,"jump before timer")
	elapse(.25);await capture("137_小橘落稳");demand(s.cat_left>11.8 and s.cat.phase=="perch","full timer after landing")
	letters(s.cat_word[1]);demand(s.cat.phase=="out" and s.cat_left==0 and s.chased==1,"release basket before exit")
	elapse(.3);await capture("138_跳下柜台");elapse(1.);await capture("139_跑出店门");elapse(1.2)
	demand(s.cat.phase=="away","exit to offscreen")
	s.t=72.;elapse(14.6);demand(s.cat.phase=="out" and s.chased==1,"timeout exits without chase credit")
	print("TEST: compact Chinese kitchen labels, conditional ruby, two seated diners, MJ cat arrival/jump/pause/chase/timeout")

func stock_signs70():
	d.welcome(true);press(KEY_F8);var s=d.sim
	await capture("150_订单与常驻货签")
	var marks={}
	for w in s.choices():
		if not w.get("prep",false):continue
		var r=d.feedback.word_rects[w.id];marks[w.id]=r
		demand(r.size==Vector2(14+12*w.name.length(),19),"full prep label: "+w.name)
	demand(marks.size()==7,"all seven prep signs available without a key")
	letters("kao");await capture("151_烤肠跟打货签不收起")
	for id in marks:demand(d.feedback.word_rects[id]==marks[id],"prep labels stable while cooking")
	press(KEY_ESCAPE);s.kids.clear();s.opening=false;s.next_spawn=999.;s.next_story=s.schedule.size()
	elapse(1.);await capture("152_空闲货签常驻")
	for id in marks:demand(d.feedback.word_rects[id]==marks[id],"idle sign identical to busy sign")
	print("TEST: seven full prep signs fixed across order, typing and idle")
func words70():
	d.welcome(true);press(KEY_F5);var s=d.sim
	s.kids.clear();s.opening=false;s.next_spawn=999.;s.next_story=s.schedule.size();s.next_flag=999.;s.invited=true
	for i in 3:
		s.t=[16.,72.,119.][i];elapse(2.5)
		demand(s.cat_word==s.CAT_WORDS[i],"cat rotation "+str(i))
		var pair=s.cat_word.duplicate();await capture(str(147+i)+"_单字"+pair[0]);letters(pair[1]);elapse(2.5)
		demand(s.chased==i+1 and s.cat_word.is_empty() and not pair[1] in s.stove.blocked,"chase completion "+pair[0])
	s.cats=2;s.t=119.;s.stock.shelf.candy=["泡泡糖","paopaotang"];s.spawn(0,"candy","",2);elapse(3.7)
	demand(s.cat_word[1]!="pa","don't consume paopaotang")
	letters("paopaotang");demand(s.cat_left>0 and s.chased==3,"longer order stays usable")
	print("TEST: qu / zou / pa plus conflict-free longer orders")

func board_test():
	for last in [3,8,12]:
		d.welcome(true);press(KEY_F8);var s=d.sim
		for i in 12:s.prizes[i]=i in [0,1,last-1]
		for i in 12:
			s.raffle.begin(s)
			if i>=last:demand(not s.raffle.open,"sold out board");continue
			s.raffle.key(s,KEY_ENTER);s.raffle.age=.5
			if i==last-1:await capture("155_收板"+str(last))
			s.raffle.key(s,KEY_ENTER)
		demand(s.tickets==last and s.wins==3 and s.bonus-40==last*5-40,"stop when prizes run out")
	print("TEST: board net -25, 0, +20 jiao; no resale")

func simple_day_three():
	d.welcome(true);press(KEY_F5)
	var record=d.sim.yesterday.duplicate(true);record.upgrades=[];record.flag=false;record.board=false
	d.start_third(record);var s=d.sim
	for step in 4300:
		if d.mode=="result":break
		if d.mode=="dialog":press(KEY_SPACE);continue
		if s.quiz:
			for ch in str(s.RIDDLES[s.problem][2]):press(ch.unicode_at(0))
			press(KEY_ENTER);continue
		d.advance(.05)
		if d.mode!="play":continue
		if step%500==0:await d.get_tree().process_frame
		if step%2==1 or s.backlog()>=3:continue
		var k=s.gesture()
		if not k.is_empty():press(k.pattern[k.cursor]);continue
		var item=s.focus_item()
		if not item.is_empty() and not item.get("prep",false) and item.key.length()>s.typed.length():letters(item.key[s.typed.length()])
	demand(s.closed and s.bonus==0 and s.ledger.pay>155 and s.bowls_sold>0,"third day income even without upgrades or side stall")
	print("TEST: day 3 no purchases or upgrades, sales=",s.sales," pay=",s.ledger.pay," served=",s.served," missed=",s.missed)

func verify_twilight():
	d.welcome(true)
	var save=JSON.stringify(d.save_data);var actor=d.actor23;var wish=d.wish
	var street=d.shop.room.get_node("Street")
	var road=street.get_node("门外街道").texture;var tree=street.get_node("门外树冠").texture
	press(KEY_F2);demand(d.mode=="twilight" and d.sunset.running,"cast preview")
	var reference=[]
	for stage in 6:
		press(KEY_1+stage);await capture("170_预览_%d"%(stage+1))
		demand(not d.sunset.running and d.sunset.sample==d.sunset.STAGES[stage],"preview time")
		var im=d.get_viewport().get_texture().get_image()
		var a=im.get_pixel(1136,216);var b=im.get_pixel(1184,216)
		var delta=absf(a.get_luminance()-b.get_luminance())*255.
		if stage==0:demand(delta>50.,"daytime dapple")
		if stage>=2:demand(delta<15.,"daytime dapple fades")
		if stage>=4:demand(a.b>a.g and a.r>a.g,"violet exterior")
		reference.append(a)
	press(KEY_SPACE);d.advance(5.);press(KEY_SPACE);d.advance(2.)
	demand(d.sunset.sample==105.,"pause preview")
	press(KEY_ESCAPE)
	demand(d.mode=="cast" and save==JSON.stringify(d.save_data) and actor==d.actor23 and wish==d.wish,"preview leaves choices and save intact")
	for date in [1,2,3]:
		d.welcome(true)
		if date==1:press(KEY_ENTER);press(KEY_1)
		else:press(KEY_F8 if date==2 else KEY_F5)
		demand(d.mode=="play" and d.shop.layout==date and not d.sunset.glow.visible and d.sunset.warmth==0.,"fresh morning %d"%date)
		demand(street.get_child_count()==2 and street.get_node("门外街道").texture==road and street.get_node("门外树冠").texture==tree,"original street art")
		for stage in [0,2,3,4,5]:
			d.sim.t=d.sunset.STAGES[stage];d.sync_scene()
			await capture("17%d_营业_%d"%[date,stage+1])
			var px=d.get_viewport().get_texture().get_image().get_pixel(1136,216)
			demand(px.is_equal_approx(reference[stage]),"street matches preview %d/%d"%[date,stage+1])
			demand(d.sunset.glow.visible==(stage>=3) and d.sunset.pool.visible==(stage>=3),"lamp follows clock")
		if date==1:
			d.gallery();demand(not d.sunset.glow.visible,"gallery starts in daylight")
			press(KEY_T);demand(d.sunset.glow.visible,"gallery evening")
			press(KEY_T);demand(not d.sunset.glow.visible,"gallery morning")
			d.gallery();demand(d.sunset.glow.visible,"resume after gallery")
		print("TEST: twilight and warm lamp verified, day=",date)

# A patch of lit tiles below the dust particles. Keep the business hour fixed while
# stepping through the same 5.2 seconds of wind as the reported screen recording.
func verify_fixed_shadows():
	var patch=Rect2i(752,492,92,72)
	var beam=d.shop.room.get_node("Lighting/门口阳光")
	var start_clock=d.shop.clock
	for date in [1,2,3]:
		d.welcome(true)
		if date==1:press(KEY_ENTER);press(KEY_1)
		else:press(KEY_F8 if date==2 else KEY_F5)
		if d.guide_open:press(KEY_ENTER)
		d.sim.kids.clear()
		var previous=PackedByteArray()
		for hour in [60.,115.,145.]:
			d.sim.t=hour;d.sync_scene()
			demand(d.mode=="play" and d.shop.wind and d.shop.pollen.visible and beam.visible,"active daytime light and air")
			var baseline=PackedByteArray()
			var fan=0.0
			for tick in 14:
				d.shop.clock=start_clock+tick*.4
				d.shop._process(0.)
				await RenderingServer.frame_post_draw
				var pixels=d.get_viewport().get_texture().get_image().get_region(patch).get_data()
				if tick==0:baseline=pixels;fan=d.shop.rotor.rotation
				else:demand(pixels==baseline,"moving floor day %d time %s tick %d"%[date,hour,tick])
			demand(d.shop.rotor.rotation!=fan,"fan moves during each sampling window");demand(baseline!=previous,"lighting changes with hour")
			previous=baseline
			if hour==60.:
				beam.hide();await RenderingServer.frame_post_draw
				var dark=d.get_viewport().get_texture().get_image().get_region(patch).get_data()
				beam.show();demand(dark!=baseline,"test patch includes real sunlit floor")
		print("TEST: fixed floor day=",date," times=3 samples=42; fan, dust and daylight active")
	d.shop.clock=start_clock;d.welcome(true)
