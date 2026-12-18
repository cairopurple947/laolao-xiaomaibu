extends Node
## 公共账本（全局自动加载，不需要手动挂载）
## 负责在「白天小卖部」和「晚上电脑」之间传递数据：钱、星星、升级道具、自营库存、剧情线索。
## 金额统一使用「角」（例如 1350 角 = 135.0 元），避免小数误差。

const TARGET_CASH_JIAO: int = 1350 # 目标：135.0 元（可按需调成 1200 = 120 元）
const TEA_BASE_PAY_JIAO: int = 500 # 第6天奶茶店保底 50 元

const UPGRADES: Array[Dictionary] = [
	{"id": "shoes", "name": "回力鞋", "cost": 2, "desc": "走路速度 +20%"},
	{"id": "notebook", "name": "小本本", "cost": 2, "desc": "待办上限 4 → 5 件"},
	{"id": "watch", "name": "电子表", "cost": 2, "desc": "烤肠翻面与取出各多 3 秒"},
	{"id": "basket", "name": "保温箱", "cost": 2, "day": 2, "desc": "备货容量 +2 格（冰棍不化）"},
	{"id": "flask", "name": "大暖壶", "cost": 3, "desc": "每壶热水多冲 1 碗面"},
	{"id": "opener", "name": "自动开瓶器", "cost": 3, "desc": "取汽水后自动开瓶，省敲一次起子"},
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
var goal_cash_jiao: int = 1350      # 开场挑的那样东西的价钱（攒够就自己挣的、妈妈补上）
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
var reserved_order: String = "" # 昨晚 QQ 答应同学留的货
var last_day_summary: Dictionary = {}
var return_to_scene: String = "" # 从小游戏返回到哪一天晚上


func reset_new_summer() -> void:
	started_from_flow = true
	cash_jiao = 20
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
		anime_cards.append("虹猫")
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
			if get_available_stars() < int(u["cost"]):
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
	if not lottery_active or lottery_opened.has(cell):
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
