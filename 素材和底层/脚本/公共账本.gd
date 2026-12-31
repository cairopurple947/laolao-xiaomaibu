extends Node
## 公共账本（全局自动加载，不需要手动挂载）
## 负责在「白天小卖部」和「晚上电脑」之间传递数据：钱、星星、升级道具、自营库存、剧情线索。
## 金额统一使用「角」（例如 1350 角 = 135.0 元），避免小数误差。

const TARGET_CASH_JIAO: int = 1350 # 目标：135.0 元（可按需调成 1200 = 120 元）
const TEA_BASE_PAY_JIAO: int = 500 # 第4天奶茶店保底 50 元

const UPGRADES: Array[Dictionary] = [
	{"id": "shoes", "name": "回力鞋", "cost": 2, "desc": "走路速度 +20%"},
	{"id": "notebook", "name": "小本本", "cost": 2, "desc": "待办上限 4 → 5 件"},
	{"id": "watch", "name": "电子表", "cost": 2, "desc": "烤肠翻面与取出各多 3 秒"},
	{"id": "basket", "name": "保温箱", "cost": 2, "day": 2, "desc": "保温箱多放 2 根烤肠"},
	{"id": "flask", "name": "大暖壶", "cost": 3, "desc": "每壶热水多冲 1 碗面"},
	{"id": "opener", "name": "自动开瓶器", "cost": 3, "available": false, "desc": "取汽水后自动开瓶，省敲一次起子"},
]

const MINIGAME_META: Array[Dictionary] = [
	{"id": 0, "name": "星石矿场", "day": 1, "scene": "res://游戏流程/4个小游戏/1_星石矿场.tscn", "goals": [60, 150, 260], "code": ""},
	{"id": 1, "name": "泡泡果园", "day": 2, "scene": "res://游戏流程/4个小游戏/2_泡泡果园.tscn", "goals": [2, 4, 6], "code": "paopao"},
	{"id": 2, "name": "云岭三关", "day": 4, "scene": "res://游戏流程/4个小游戏/3_云岭三关.tscn", "goals": [1, 2, 3], "code": "anzhuang"},
	{"id": 3, "name": "果园小蛇", "day": 6, "scene": "res://游戏流程/4个小游戏/4_果园小蛇.tscn", "goals": [3, 7, 12], "code": "082008"},
]

## 是否已经从主流程启动过（如果直接按 F6 单跑某一天，此项为 false，会自动灌入测试数据）
var started_from_flow: bool = false

## 个人存钱罐现金（角），开局默认 20 角 = 2.0 元
var cash_jiao: int = 20
var current_day: int = 1
var goal_cash_jiao: int = 800      # 开场挑的那样东西的价钱（攒够就自己挣的、妈妈补上）
var goal_name: String = "悠悠球"
var player_nickname: String = "追风少年"

## 自营库存：奥运小旗、抽奖板（12格3奖）
var flag_stock: int = 0
var lottery_active: bool = false
var lottery_opened: Array[int] = []
var lottery_prizes: Array[int] = [] # 3 个中奖格号 (1~12)

## 电脑系统：4 款小游戏解锁、历史最高星级、已购永久升级
var game_installed: Array[bool] = [true, false, false, false]
var game_best_stars: Array[int] = [0, 0, 0, 0]
var game_played: Array[bool] = [false, false, false, false]
var owned_upgrades: Array[String] = []

## 剧情与收集标记
var anime_cards: Array[String] = []
var zip_clues: Array[String] = [] # 08, 20, 08
var qq_replies := {}  # 按晚记录，小游戏返回时继续显示
var reserved_order: String = "" # 昨晚 QQ 答应同学留的货
var last_day_summary: Dictionary = {}
var return_to_scene: String = "" # 从小游戏返回到哪一天晚上


func reset_new_summer() -> void:
	started_from_flow = true
	cash_jiao = 20
	goal_cash_jiao = 800
	goal_name = "悠悠球"
	current_day = 1
	flag_stock = 0
	lottery_active = false
	lottery_opened.clear()
	lottery_prizes.clear()
	game_installed = [true, false, false, false]
	game_best_stars = [0, 0, 0, 0]
	game_played = [false, false, false, false]
	owned_upgrades.clear()
	anime_cards.clear()
	zip_clues.clear()
	qq_replies.clear()
	reserved_order = ""
	last_day_summary.clear()
	return_to_scene = ""


func ensure_standalone_mock(day_num: int, mock_cash_jiao: int = 350, mock_stars: int = 3) -> void:
	## 当你在编辑器里直接按 F6 单独测试任意一天时，自动补齐合理的测试数据，防止报错
	if started_from_flow:
		return
	current_day = day_num
	cash_jiao = mock_cash_jiao
	game_installed = [
		true,
		day_num >= 2,
		day_num >= 4,
		day_num >= 6,
	]
	if get_total_earned_stars() == 0 and mock_stars > 0:
		game_best_stars[0] = clampi(mock_stars, 0, 3)
	if day_num >= 4 and flag_stock == 0:
		flag_stock = 5
	if day_num >= 4 and not lottery_active:
		buy_lottery_board(true)
	if day_num >= 4 and anime_cards.is_empty():
		anime_cards.append("鲁智深")
	if day_num >= 3 and zip_clues.size() < 1:
		zip_clues.append("08")
	if day_num >= 5 and zip_clues.size() < 2:
		zip_clues.append("20")
	if day_num >= 6 and zip_clues.size() < 3:
		zip_clues.append("08")


func format_yuan(jiao: int) -> String:
	return "¥%.1f" % (float(jiao) / 10.0)


func has_upgrade(id: String) -> bool:
	return owned_upgrades.has(id)


func get_total_earned_stars() -> int:
	var total := 0
	for s in game_best_stars:
		total += s
	return total


func get_spent_stars() -> int:
	if not book.is_empty():
		var cost:=0
		for id in book.upgrades:cost+=1 if id==0 else 2
		return cost
	var spent := 0
	for u in UPGRADES:
		if owned_upgrades.has(u["id"]):
			spent += int(u["cost"])
	return spent


func get_available_stars() -> int:
	return maxi(0, get_total_earned_stars() - get_spent_stars())


func record_minigame_stars(game_index: int, new_stars: int) -> int:
	## 只补发超过历史最佳的星数，不能重复刷星
	var clamped := clampi(new_stars, 0, 3)
	game_played[game_index] = true
	var old := game_best_stars[game_index]
	if clamped > old:
		game_best_stars[game_index] = clamped
		return clamped - old
	return 0


func buy_upgrade(id: String) -> bool:
	if has_upgrade(id):
		return false
	for u in UPGRADES:
		if u["id"] == id:
			if not u.get("available", true) or get_available_stars() < int(u["cost"]):
				return false
			owned_upgrades.append(id)
			return true
	return false


func buy_flags(count: int, cost_jiao: int) -> bool:
	if cash_jiao < cost_jiao:
		return false
	cash_jiao -= cost_jiao
	flag_stock += count
	return true


func buy_lottery_board(free_mock: bool = false) -> bool:
	if lottery_active:
		return false
	if not free_mock:
		if cash_jiao < 40: # 4.0 元
			return false
		cash_jiao -= 40
	lottery_active = true
	lottery_opened.clear()
	lottery_prizes.clear()
	var pool: Array[int] = []
	for i in range(1, 13):
		pool.append(i)
	pool.shuffle()
	lottery_prizes = [pool[0], pool[1], pool[2]]
	return true


func remaining_lottery_prizes() -> int:
	if not lottery_active:
		return 0
	var left := 0
	for p in lottery_prizes:
		if not lottery_opened.has(p):
			left += 1
	return left


func open_lottery_cell(cell: int) -> Dictionary:
	if cell < 1 or cell > 12 or not lottery_active or lottery_opened.has(cell):
		return {"ok": false, "hit": false, "ended": false}
	lottery_opened.append(cell)
	cash_jiao += 10 # 每抽一格收入 1.0 元
	var hit := lottery_prizes.has(cell)
	var ended := remaining_lottery_prizes() == 0
	if ended:
		lottery_active = false
	return {"ok": true, "hit": hit, "ended": ended}


func go_to_scene(scene_path: String) -> void:
	if scene_path.is_empty():
		return
	started_from_flow = true
	get_tree().change_scene_to_file(scene_path)

# 七天：营业脚本仍保有临时订单；电脑直接编辑本账本的同一个 Dictionary。
const ENTRY="res://游戏流程/00_开场剧情_留空可编辑.tscn"
const INTRO="res://游戏流程/00_妈妈的约定.tscn"
const CAST="res://游戏流程/00_选择主角.tscn"
const TV="res://游戏流程/第7天/第7天_开幕式.tscn"
const FINALE="res://游戏流程/99_结尾剧情_留空可编辑.tscn"
const PERK_IDS=["comic","shoes","bottle_basket","radio","basket"]
const GAMES=["mine","fruit","ridge","snake"]
const CARDS=["鲁智深","李逵","林冲","鲁智深","李逵","鲁智深","武松"]
var book:Dictionary={}
var formal:=false
var standalone:=false
var revision:=0
var transitioning:=false
var save_error:Label
var qa:=OS.get_cmdline_user_args().has("--week-qa")
var folder:="user://week_" if not qa else "user://qa_week_"

func _ready():
	get_tree().scene_changed.connect(func():transitioning=false)
	var guard=load("res://素材和底层/脚本/键盘提示.gd").new()
	add_child(guard)
	if qa:
		var bot=load("res://scripts/week_qa.gd").new()
		add_child(bot)

func make_book(day:int,phase:String,actor:int):
	book={"day":day,"phase":phase,"cast23":actor,"wish":goal_name,"goal":goal_cash_jiao,"cash":cash_jiao,
		"talk":[],"yesterday_talk":[],"last_evening":[],"promise":false,"reply":-1,"friends":[],"chats":{},"history":{},"cards":[],"tutorials":{},"events":{},
		"board":false,"sheets":{},"tickets":0,"wins":0,"flag":false,"dolls_left":0,"upgrades":[],"goods":{},
		"games":0,"ridge_played":day>4,"ridge_rounds":int(day>4),"ridge_last":"","late":false,"asleep":false,
		"signals":0,"candles":0,"bowls":0,"refills":0,"chased":0,"bonus":0,"pay":0,"wage":0,"sale":0,"sales":0,"share":0,"combo":0,"served":0,"missed":0,"balance_before":cash_jiao,
		"page":0,"muted":AudioServer.is_bus_mute(0),"settings":{},"played":[false,false,false,false],"unlocked":[true,false,false,false]}
	for game in GAMES:
		book[game+"_stars"]=0
		book[game+"_best"]=0
	sync_fields()

func prepare(day:int,phase:String):
	if not book.is_empty():return
	# F6 或命令行单跑：不打开正式文件，切到后续场景仍保持隔离。
	reset_new_summer()
	if not formal:standalone=true;cash_jiao=350
	make_book(day,phase,0)
	if phase=="ending":book.page=4

func start_week(actor:int):
	if not formal:standalone=true
	make_book(1,"day",actor)
	checkpoint()
	route()

func sync_fields():
	current_day=book.day
	cash_jiao=book.cash
	goal_name=book.wish
	goal_cash_jiao=book.goal
	owned_upgrades.clear()
	for id in book.upgrades:owned_upgrades.append(PERK_IDS[id])
	for i in 4:
		book.unlocked[i]=current_day>MINIGAME_META[i].day or (current_day==MINIGAME_META[i].day and book.phase=="night")
		game_installed[i]=book.unlocked[i]
		game_best_stars[i]=book[GAMES[i]+"_stars"]
		game_played[i]=book.played[i] or (i==2 and book.ridge_played)
	flag_stock=book.dolls_left
	lottery_active=book.board and book.wins<3
	lottery_opened.clear();lottery_prizes.clear()
	for cell in book.sheets:lottery_opened.append(int(cell)+1)
	for i in book.get("prize_map",[]).size():
		if book.prize_map[i]:lottery_prizes.append(i+1)
	anime_cards.assign(book.cards)
	qq_replies=book.chats
	last_day_summary=book.history.get(current_day,book.history.get(current_day-1,{}))

func settle(receipt:Dictionary,stock:Dictionary={}):
	if book.phase!="day" or book.history.has(book.day):return
	var r=receipt.duplicate(true)
	var before:int=book.cash
	var pay:int=r.get("total_jiao",r.get("pay",0))
	book.balance_before=before
	book.cash=before+pay
	book.pay=pay
	book.sale=r.get("sales_jiao",r.get("sales",0));book.sales=book.sale
	book.share=r.get("share_jiao",r.get("share",0));book.wage=r.get("wage_jiao",r.get("wage",0))
	book.combo=r.get("max_combo",r.get("combo",0))
	book.served=r.served;book.missed=r.missed
	for k in ["signals","candles","bowls","refills","chased","bonus"]:book[k]=r.get(k,0)
	book.late=r.get("late",false)
	if book.day in [2,3,6,7]:
		for k in ["prize_map","sheets","tickets","wins"]:book[k]=r[k]
		if book.day==3:book.dolls_left=maxi(0,book.dolls_left-r.flags_sold)
		elif book.day>=6:book.dolls_left=r.dolls_left
		book.flag=book.dolls_left>0
	if not stock.is_empty():book.goods=stock.duplicate(true)
	book.cards.append(CARDS[book.day-1]);book.tutorials[book.day]=true
	for who in [["小宇°"],["小禾","Ben"],["小满"],[],[],[],[]][book.day-1]:book.friends.append(who)
	for k in ["invited","signals","candles","heroes","hero_sales","wusong","caught","escaped","chased","bowls","card_sale","late"]:
		if not r.has(k):continue
		if k=="candles" and book.day!=6:continue
		if k in ["heroes","hero_sales","wusong"] and book.day!=7:continue
		book.events[k]=r[k]
	book.last_evening=book.talk.duplicate();book.yesterday_talk=book.talk.duplicate();book.talk=[]
	book.game_arrived=false;book.game_opened=false
	r.cash=book.cash;r.day=book.day;r.balance_before=before;r.income=pay;r.expense=0;r.balance=book.cash
	r.last_evening=book.last_evening;r.wish=book.wish;r.goal=book.goal;r.cast23=book.cast23
	book.history[book.day]=r
	book.phase="result"
	checkpoint()

func after_result():
	if transitioning or book.phase!="result":return
	book.phase="cinema" if book.day==7 else "night"
	checkpoint();route()

func sleep_now():
	if transitioning or book.phase!="night" or (book.day==4 and not book.ridge_played):return
	if not checkpoint():return
	book.asleep=false;book.day+=1;book.phase="day"
	if checkpoint():route()
	else:
		book.day-=1;book.phase="night";sync_fields()

func route():
	match book.phase:
		"cinema":travel(TV)
		"ending":travel(FINALE)
		"cast":travel(CAST)
		_:
			var n=book.day
			travel("res://游戏流程/第%d天/第%d天_%s.tscn"%[n,n,"晚上电脑" if book.phase=="night" else "白天"])

func travel(path:String):
	if transitioning:return
	transitioning=true
	get_viewport().set_input_as_handled()
	go_to_scene.call_deferred(path)

func checkpoint() -> bool:
	if book.is_empty():return true
	if book.phase=="night":
		book.chats[book.day]=book.talk.duplicate()
		if book.day==4:book.events.ridge_complete=book.ridge_played
	book.muted=AudioServer.is_bus_mute(0)
	sync_fields()
	if book.history.has(book.day):
		var row=book.history[book.day]
		row.expense=row.balance_before+row.income-book.cash;row.balance=book.cash
		row.stars=get_available_stars();row.items=owned_upgrades.duplicate();row.tickets=book.tickets;row.stock=flag_stock;row.events=book.events.duplicate()
	if not formal or standalone:return true
	var next=revision+1
	var path=folder+str(next%2)+".sav"
	var bytes=var_to_bytes({"version":1,"revision":next,"state":book})
	var file=FileAccess.open(path,FileAccess.WRITE)
	if file:
		file.store_32(hash(bytes));file.store_buffer(bytes);file.flush();file.close()
		if read_slot(path).get("revision")==next:
			revision=next
			if is_instance_valid(save_error):save_error.hide()
			return true
	if not is_instance_valid(save_error):
		var layer=CanvasLayer.new();layer.layer=110;add_child(layer)
		save_error=Label.new();layer.add_child(save_error);save_error.text="存档失败，请检查磁盘空间及写入权限。"
		save_error.add_theme_color_override("font_color",Color.YELLOW)
	save_error.show()
	return false

func read_slot(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var file=FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<24 or file.get_length()>4000000:return {}
	var check=file.get_32();var bytes=file.get_buffer(file.get_length()-4)
	if hash(bytes)!=check:return {}
	var pack=bytes_to_var(bytes)
	if not pack is Dictionary or pack.get("version")!=1 or not pack.get("revision") is int or not pack.get("state") is Dictionary:return {}
	var s=pack.state
	if not s.has_all(["day","phase","cash","goal","wish","cast23","history","chats","talk","upgrades","played","cards","settings","ridge_played","ridge_rounds","page"]):return {}
	if s.day not in [1,2,3,4,5,6,7] or s.phase not in ["day","result","night","cinema","ending","cast"] or s.cast23 not in [0,1]:return {}
	if not s.cash is int or not s.history is Dictionary or not s.upgrades is Array or not s.talk is Array:return {}
	if s.ridge_played!=(s.ridge_rounds>0) or (s.day>4 and not s.ridge_played):return {}
	if s.phase in ["result","night","cinema","ending"] and not s.history.has(s.day):return {}
	if s.page<0 or s.page>7 or (s.phase=="night" and s.day==7):return {}
	if not s.has_all(["goods","sheets","events","tutorials","friends","unlocked","muted","flag","board","dolls_left","tickets","wins","asleep"]):return {}
	if not s.goods is Dictionary or not s.sheets is Dictionary or not s.events is Dictionary or not s.settings is Dictionary or not s.chats is Dictionary:return {}
	if not s.cards is Array or not s.unlocked is Array or s.unlocked.size()!=4 or not s.played is Array or s.played.size()!=4:return {}
	if s.wish not in ["悠悠球","拓麻歌子","MP4"] or not s.goal is int or s.goal<=0:return {}
	if s.phase in ["cinema","ending"] and s.day!=7:return {}
	if s.phase=="day" and s.history.has(s.day):return {}
	if s.phase=="cast" and (s.day!=1 or not s.history.is_empty()):return {}
	if s.history.size()!=s.day-int(s.phase in ["day","cast"]):return {}
	# 日间保留昨天的聊天用于剧情回响，收摊时才换成本晚的聊天。
	var chat_date:int=s.day-1 if s.phase=="day" else s.day
	if s.get("inn_pages",0) not in [0,1,2,3] or s.talk.size()>[0,3,2,3,4,1,4,0][chat_date]:return {}
	for i in s.upgrades:
		if i not in [0,1,2,3,4] or s.upgrades.count(i)!=1:return {}
	for i in s.talk:
		if i not in [0,1]:return {}
	for name in GAMES:
		if s.get(name+"_stars") not in [0,1,2,3] or not s.get(name+"_best") is int:return {}
	for i in range(1,s.history.size()+1):
		var r=s.history.get(i)
		if not r is Dictionary or not r.has_all(["day","income","balance_before","balance","expense"]):return {}
		if r.day!=i or r.balance!=r.balance_before+r.income-r.expense:return {}
		if i>1 and r.balance_before!=s.history[i-1].balance:return {}
	if not s.history.is_empty() and s.history[s.history.size()].balance!=s.cash:return {}
	return pack

func latest()->Dictionary:
	var best:Dictionary={}
	for i in 2:
		var pack=read_slot(folder+str(i)+".sav")
		if pack.get("revision",0)>best.get("revision",0):best=pack
	revision=best.get("revision",0)
	return best.get("state",{})

func resume_week(state:Dictionary):
	formal=true;started_from_flow=true;book=state.duplicate(true);sync_fields()
	AudioServer.set_bus_mute(0,book.muted)
	route()



