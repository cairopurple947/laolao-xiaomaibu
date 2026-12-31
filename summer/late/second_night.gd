extends RefCounted
# Second evening uses the existing monitor, desktop, window controls and night save.
const ICONS=[0,1,2,9,4,10]
const NAMES=["腾讯 QQ","果园小蛇","网上进货","星星兑换屋","我的电脑","关闭电脑"]
const CONTACTS=["小宇°","小禾","Ben","小满"]
const ANSWERS=[["给我留座","liuzuo","我搬凳子","bandengzi"],["我看懂啦","kandong","明天教我","jiaowo"],["See you!","seeyou","Good night!","goodnight"],["八点见","badianjian","我去搬电视","dianshi"]]
var snake=preload("res://summer/snake.gd").new()
var orchard=preload("res://summer/orchard62.gd").new()
var history:=-1
var miss:=0.
var third:=false
var people=[]
var replies=[]
func open(n) -> void:
	history=-1;people=CONTACTS;replies=ANSWERS;snake.reset()
	orchard.reset();miss=0.;n.unread=n.data.talk.size()<people.size()
func stars(n) -> int:
	var count=int(n.data.mine_stars)+int(n.data.fruit_stars)+int(n.data.snake_stars)+int(n.data.get("ridge_stars",0))
	for v in n.data.upgrades:count-=[1,2,2,2,2][int(v)]
	return count
func tick(n,dt:float) -> void:
	miss=maxf(0.,miss-dt)
	if n.app=="pit":
		if not n.pause_game:n.tick_mine(dt)
		return
	if n.app=="mine":snake.tick(n,dt)
	if n.app=="orchard":orchard.tick(n,dt)
func chat(n,code:int) -> void:
	var index=n.data.talk.size()
	if index>=people.size():
		if code in [KEY_ENTER,KEY_SPACE]:tap(n,"home")
		return
	var row=replies[index]
	if code==KEY_BACKSPACE:n.draft=n.draft.left(-1);return
	if code in [KEY_ENTER,KEY_KP_ENTER]:
		if n.draft not in [row[1],row[3]]:n.msg("先敲一条回复右侧的字母。");return
		n.data.talk.append(int(n.draft==row[3]));n.draft="";n.delay=0.;n.saved=false;GameLedger.checkpoint();n.snd.play("message");n.unread=n.data.talk.size()<people.size();return
	var ch=n.keychar(code)
	if ch=="":return
	if row[1].begins_with(n.draft+ch) or row[3].begins_with(n.draft+ch):n.draft+=ch;n.snd.key()
	else:n.snd.play("miss");miss=.18
func tap(n,action:String) -> void:
	if action=="":return
	if action=="record":history=(history+1)%people.size();return
	if action=="qq":history=-1
	if action=="mine":
		n.install_game();n.data.game_opened=true
		snake.reset()
	if action=="snake_start":snake.start(n);return
	if action=="snake_pause":snake.paused=not snake.paused;return
	if action=="orchard":orchard.reset();n.app="orchard";n.delay=0.;return
	if n.app=="end":
		if action=="next" and not third:
			n.get_viewport().set_input_as_handled();n.day.start_late(7,n.data);return
		if action=="again":n.hide();n.day.welcome(true)
		elif action=="home":n.app=""
		elif action=="quit":n.get_tree().quit()
		return
	if action in ["home","min","start"]:
		if orchard.running:orchard.reset()
		n.app="";n.draft="";n.delay=0.;return
	if action=="pit":n.pause_game=false;n.app="pit";n.menu55=0;n.phase="intro";n.draft="";n.score=0;n.remain=40.;return
	if action=="newmine":n.start_mine();return
	if action in n.APPS:
		n.app=action;n.delay=0.;n.draft="";n.snd.play("pop");return
	if action=="send":chat(n,KEY_ENTER)
	if action=="fruit":orchard.start(n)
	if action=="pause":orchard.paused=not orchard.paused
	if action=="save":n.save_night()
	if action=="power":
		if not n.day.testing:n.tap("power");return
		n.save_night()
		if n.saved:n.app="end";n.snd.play("result1")
	
	if action=="flag" and not n.data.flag:
		if n.data.cash<50:n.msg("钱包里还差一点钱。");return
		n.data.cash-=50;n.data.flag=true;n.data.dolls_left=8;n.saved=false;GameLedger.checkpoint();n.snd.play("coin")
	if action=="board" and (not n.data.board or n.data.wins>=3):
		if n.data.cash<40:n.msg("还需要 4 元进货。");return
		n.data.cash-=40;n.data.board=true;n.data.tickets=0;n.data.wins=0;n.data.sheets={};n.data.erase("prize_map");n.saved=false;GameLedger.checkpoint();n.snd.play("coin")
	if action.begins_with("buy"):
		var id=int(action.right(1));var cost=1 if id==0 else 2
		if id in n.data.upgrades:return
		if stars(n)<cost:n.msg("星星不够，去果园小蛇试试吧。");return
		n.data.upgrades.append(id);n.saved=false;GameLedger.checkpoint();n.snd.play("coin");n.msg("换好了，留到下次开店用。")
func key(n,code:int) -> void:
	if n.app=="end":
		if code==KEY_ESCAPE:tap(n,"quit")
		elif code==KEY_R:tap(n,"again")
		elif code in [KEY_ENTER,KEY_KP_ENTER] and not third:tap(n,"next")
		elif code in [KEY_SPACE,KEY_ENTER]:tap(n,"home")
		return
	if code==KEY_ESCAPE:tap(n,"off" if n.app=="" else "home");return
	if code==KEY_F5:tap(n,"save");return
	if code==KEY_8 and n.app=="":tap(n,"orchard");return
	if code==KEY_7 and n.app=="":tap(n,"pit");return
	var confirm=code in [KEY_ENTER,KEY_KP_ENTER]
	match n.app:
		"":
			if code>=KEY_1 and code<=KEY_6:tap(n,n.APPS[code-KEY_1])
		"qq":chat(n,code)
		"pit":
			if n.phase in ["aim","out","in"]:
				if code==KEY_SPACE:n.pause_game=not n.pause_game
				elif code==KEY_BACKSPACE:n.typed=n.typed.left(-1)
				elif n.keychar(code)!="":n.mine_key(n.keychar(code))
			elif confirm:tap(n,n.RESULT_KEYS[n.menu55])
			elif code==KEY_4:tap(n,"shop")
			elif code in [KEY_LEFT,KEY_RIGHT,KEY_TAB,KEY_UP,KEY_DOWN]:n.menu55=posmod(n.menu55+(-1 if code in [KEY_LEFT,KEY_UP] else 1),3)
		"mine":snake.key(n,code)
		"orchard":orchard.key(n,code)
		"supply":
			if code in [KEY_1,KEY_2]:tap(n,"flag" if code==KEY_1 else "board")
		"shop":
			if code>=KEY_1 and code<=KEY_5:tap(n,"buy%d"%(code-KEY_1))
		"off":
			if confirm:tap(n,"power")
func talk(n) -> void:
	var i=n.data.talk.size()
	var messages=["明晚一起看开幕式吧。坐第一排，怎么样？","我比的最后一个手势，是‘明天见’。","See you at the shop tomorrow?","姥姥家的电视能搬出来吗？我带插线板。"]
	if n.data.candles>0:messages[1]="你点的蜡烛好亮，连我比的手势都看清啦。"
	var finished=i>=people.size()
	if finished:i=people.size()-1 if history<0 else history
	n.chat_frame(people[i]);n.txt(114,97,people[i]+"   20:0%d"%(i+5),12,n.BLUE)
	n.txt(122,119,messages[i],12,n.BLACK)
	var row=replies[i]
	if finished:
		n.txt(114,144,"我   20:0%d"%(i+6),12,Color("197250"));n.txt(122,164,row[int(n.data.talk[i])*2],13,n.BLACK)
		n.txt(114,219,"暑假好友    %d / %d"%[i+1,people.size()],12,n.BLUE)
		n.xp(444,247,90,25,"下一段记录","record");n.xp(280,242,146,27,"回车　回到桌面","home",true);return
	n.txt(113,166,"还有 %d 位好友发来消息。"%(people.size()-i-1) if i+1<people.size() else "这是最后一条未读消息。",11,n.DARK)
	for j in 2:
		var y=198+j*27;var word:String=row[j*2+1];var matches=word.begins_with(n.draft) and n.draft!=""
		n.rect(108,y,324,25,Color("e2f6e8") if matches else n.WHITE);n.txt(115,y+18,row[j*2],13,n.DARK)
		var x=425-n.wide(word,15);n.txt(x,y+18,word,15,n.BLUE)
		if matches:n.txt(x,y+18,n.draft,15,Color("198365"))
	n.rect(104,253,332,26,n.SKY);n.txt(111,271,"敲右边的字母  "+n.draft,12,n.RED if miss>0 else n.DARK)
	n.xp(342,255,91,22,"回车  发送","send",true)
func draw(n) -> void:
	if n.app=="ridge":
		n.stamp(n.asset("bliss54"),92,20,456,292);n.ridge.draw(n);n.stamp(n.asset("room55"),0,0);return
	n.stamp(n.asset("bliss54"),92,20,456,292)
	if n.app=="pit":n.mine()
	elif n.app=="end":
		n.rect(92,20,456,292,Color(.03,.06,.25,.76))
		n.center(320,93,"8 月 7 日   ·   第六天结束",21,n.MILK)
		n.center(320,141,"明天八点，店门口见。",15,n.PAPER)
		n.center(320,184,"存钱罐 %s 元　·　剩余 %d 星"%[n.money(n.data.cash),stars(n)],14,n.AMBER)
		n.center(320,226,"第六晚已保存。",12,n.MILK)
		n.button(117,259,117,30,"空格　回电脑","home");n.button(247,259,143,30,"回车　去第七天","next",true)
		n.button(400,259,118,30,"Esc　退出","quit")
	else:
		if n.app=="":n.arrival_note()
		for i in 6:
			if i==1 and n.arriving:continue
			var x=132 if i<5 else 508;var y=27+i*51 if i<5 else 27
			if i==1:n.stamp(n.asset("sprout62"),x-16,y,32,32)
			else:n.icon(ICONS[i],x-16,y,32)
			var text="%d %s"%[i+1,NAMES[i]];n.center(x+1,y+45,text,11,n.DARK);n.center(x,y+44,text,11,n.WHITE);n.hot(x-34,y-1,68,50,n.APPS[i])
		n.stamp(preload("res://evening/disc.png"),196,137,32,32);n.center(212,182,"9 云岭三关",11,n.WHITE);n.hot(180,135,64,50,"ridge")
		n.icon(1,196,27,32);n.center(212,72,"7 星石矿场",11,n.WHITE);n.hot(180,25,64,50,"pit")
		n.stamp(n.asset("fruit61"),196,82,32,32);n.center(212,127,"8 泡泡果园",11,n.WHITE);n.hot(180,80,64,50,"orchard")
		if n.app!="":n.hotspots.clear()
		match n.app:
			"":
				n.box(325,205,215,75,n.WHITE,n.BLUE);n.rect(326,206,213,21,n.SKY);n.txt(337,221,"8 月 7 日    ·    第六晚",12,n.DARK);n.txt(337,246,"钱包 %s 元　剩余 %d 星"%[n.money(n.data.cash),stars(n)],13,n.BLACK);n.txt(337,266,"1  打开好友消息" if n.data.talk.size()<people.size() else "2  今晚新游戏：果园小蛇",12,n.BLUE);n.hot(325,205,215,75,"qq" if n.data.talk.size()<people.size() else "mine")
			"qq":talk(n)
			"mine":snake.draw(n)
			"orchard":orchard.draw(n)
			"supply","shop","journal","off":panel(n)
		n.rect(92,289,456,23,n.BLUE);n.txt(103,305,"Esc 返回     F5 存档",12,n.WHITE);n.txt(427,305,"8 月 7 日  20:15",11,n.WHITE)
		if n.delay>0:n.box(167,253,306,24,n.PAPER,n.MUTED);n.center(320,270,n.notice,12,n.INK)
	n.stamp(n.asset("room55"),0,0);n.center(611,68,"北京 2008",11,Color("ffc665"))
func panel(n) -> void:
	n.win(105,35,430,245,NAMES[n.APPS.find(n.app)]+"  ·  第六晚")
	match n.app:
		"supply":
			n.txt(125,82,"钱包 %s 元"%n.money(n.data.cash),14,n.DARK)
			for i in 2:
				var y=93+i*54;var bought=n.data.flag if i==0 else (n.data.board and n.data.wins<3)
				if i==0:n.stamp(n.asset("fuwa2"),129,y,30,41)
				else:n.day.feedback.symbol(n,"draw",144,y+19)
				n.txt(174,y+15,"福娃 8 只　5 元" if i==0 else "抽奖板 12 格　4 元",14,n.DARK)
				n.txt(174,y+36,"敲 fuwa 卖 1 元，卖完净赚 3 元。" if i==0 else "敲 chou 收 5 角，3 个大奖出完收板。",12,n.BLACK)
				var label=("余 %d 只"%n.data.dolls_left if i==0 else "继续卖") if bought else "%d   进货"%(i+1)
				if i==1 and n.data.wins>=3:label="2   换新板"
				n.xp(405,y+6,106,29,label,"flag" if i==0 else "board",not bought and not third)
			n.box(117,201,405,65,n.SKY,n.LINE,false)
			n.txt(125,220,"抽奖板第 8 抽回本。大奖出得早会亏，撑到最后赚 2 元。",12,n.DARK)
			var account="已抽 %d 次，余 %d 个大奖，累计收 %s 元。"%[n.data.tickets,3-n.data.wins,n.money(n.data.tickets*5)]
			n.txt(125,242,account if n.data.board else "奖藏在哪格，开摊前就定好了。",12,n.BLUE)
			n.txt(125,259,"福娃有余货就继续卖；大奖抽完才能换板。",11,n.DARK)
		"shop":
			n.txt(120,77,"可用 %d 星"%stars(n),13,n.DARK)
			n.txt(298,77,"兑换后自动生效，不用装备。",12,n.BLUE)
			for i in 5:
				var y=84+i*34;var owned=i in n.data.upgrades;var price=1 if i==0 else 2
				if i%2==0:n.rect(112,y-2,416,32,n.SKY)
				n.stamp(n.asset("prize56_%d"%i if i<4 else "warmer61"),117,y,28,28)
				n.txt(151,y+19,n.UP[i][0] if i<4 else "保温箱",13,n.DARK)
				n.txt(216,y+19,n.EFFECTS[i],12,n.BLACK)
				n.xp(409,y+1,111,27,"已兑换" if owned else "%d　换 %d 星"%[i+1,price],"buy%d"%i,not owned)
		"journal":
			var a=n.data
			var lines=["心愿：%s    %s / %s 元"%[a.wish,n.money(a.cash),n.money(a.goal)],"今天接待 %d 人，挣了 %s 元。"%[a.served,n.money(a.pay)],"点了 %d 根蜡烛，卖了 %d 碗面。"%[a.candles,a.bowls],"水浒卡：鲁智深。还差一张武松。","明晚八点，大家约好在小卖部门口见。"]
			for i in 5:n.txt(124,93+i*36,lines[i],13,n.DARK)
		"off":
			n.center(320,133,"今天也辛苦了。保存后关电脑吗？",16,n.DARK);n.xp(144,188,182,32,"回车　保存并关机","power",true);n.xp(342,188,148,32,"再玩一会儿","home")
