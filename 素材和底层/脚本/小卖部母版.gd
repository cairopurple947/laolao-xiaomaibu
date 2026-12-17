@tool
extends Node2D
## 小卖部母版脚本（第1~5、7天的白天都继承自这个母版）
## 在右侧属性栏修改当天开关，改完就能直接按 F6 单独试玩这一天！

@export_group("当天基础设置")
@export var day_number: int = 1
@export var date_label: String = "8月2日"
@export var day_title: String = "开张"
@export var day_duration_sec: float = 90.0 ## 标准可设 180 秒，默认 90 秒方便试玩
@export var grandma_opening_tip: String = "照货架上的拼音敲，敲完店员自己去拿！"

@export_group("今天启用哪些设备与玩法")
@export var enable_grill: bool = true          ## 烤肠机（D1起）
@export var enable_noodle: bool = false        ## 泡面与暖壶（D2起）
@export var enable_soda: bool = false          ## 玻璃瓶汽水+起子+空瓶（D3起）
@export var enable_cat: bool = false           ## 野猫干扰（D4起）
@export var enable_martian: bool = false       ## 火星文顾客（D4起）
@export var enable_anime_wave: bool = false    ## 动画角色进店彩蛋（D4）
@export var enable_english: bool = false       ## 英文顾客（D5起）
@export var enable_math: bool = false          ## 奥数算术小孩（D5起）
@export var enable_inn_event: bool = false     ## 仙侠客栈换皮彩蛋（D5）
@export var enable_gesture: bool = false       ## 方向键手势顾客（D7）
@export var enable_blackout: bool = false      ## 小镇停电点蜡烛彩蛋（D7）
@export var enable_self_business: bool = false ## 自营奥运小旗与抽奖板（D4起）

@export_group("编辑器预览开关")
@export var preview_inn_skin: bool = false:
	set(v):
		preview_inn_skin = v
		_refresh_editor_layers()
@export var preview_blackout: bool = false:
	set(v):
		preview_blackout = v
		_refresh_editor_layers()

@export_group("衔接下一幕")
@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第1天/第1天_晚上电脑.tscn"

@export_group("按F6单独试玩时的假状态")
@export var standalone_cash_jiao: int = 20
@export var standalone_stars: int = 0

## 运行时状态
var time_left: float = 90.0
var finished: bool = false
var paused: bool = false
var typed: String = ""
var sales_jiao: int = 0
var self_sales_jiao: int = 0
var served_count: int = 0
var bottles_collected: int = 0
var empty_bottles_waiting: int = 0
var total_keys: int = 0
var correct_keys: int = 0
var spawn_timer: float = 1.2
var clerk_target: Vector2 = Vector2(304, 178)
var cat_active: bool = false
var cat_timer: float = 16.0
var inn_active: bool = false
var blackout_active: bool = false
var candles_lit: int = 0
var ice_promo_chosen: bool = false
var soda_unopened: int = 0
var grandma_toast_timer: float = 4.0

## 货架当前词条 { cat_id: {t, p, code, label_node} }
var shelf_words: Dictionary = {}
## 4 个顾客槽位（null 或 Dictionary）
var slots: Array = [null, null, null, null]
var active_slot_idx: int = -1 # 用于数字/手势锁定

const SLOT_POS: Array[Vector2] = [
	Vector2(438, 102),
	Vector2(438, 152),
	Vector2(438, 202),
	Vector2(438, 252),
]

const STATION_POS: Dictionary = {
	"candy": Vector2(60, 112),
	"latiao": Vector2(142, 112),
	"peng": Vector2(226, 112),
	"gan": Vector2(310, 112),
	"tang": Vector2(392, 112),
	"bing": Vector2(102, 130),
	"noodle": Vector2(102, 186),
	"sausage": Vector2(102, 240),
	"counter": Vector2(304, 178),
}

const ARROW_KEYS: Array[Dictionary] = [
	{"code": KEY_UP, "sym": "↑"},
	{"code": KEY_DOWN, "sym": "↓"},
	{"code": KEY_LEFT, "sym": "←"},
	{"code": KEY_RIGHT, "sym": "→"},
]


func _ready() -> void:
	_refresh_editor_layers()
	if Engine.is_editor_hint():
		return
	GameLedger.ensure_standalone_mock(day_number, standalone_cash_jiao, standalone_stars)
	time_left = day_duration_sec
	_setup_shelves()
	_show_toast(grandma_opening_tip, 4.0)
	_spawn_customer()
	_update_ui()


func _refresh_editor_layers() -> void:
	if not is_inside_tree():
		return
	var art := get_node_or_null("像素画面层")
	if art:
		art.show_noodle = enable_noodle
		art.show_soda = enable_soda
		art.show_grill = enable_grill
		art.queue_redraw()
	var inn_node := get_node_or_null("图层5_特效开关/仙侠客栈换皮层")
	if inn_node:
		inn_node.visible = preview_inn_skin or inn_active
	var black_node := get_node_or_null("图层5_特效开关/小镇停电遮罩层")
	if black_node:
		black_node.visible = preview_blackout or blackout_active
	var lbl := get_node_or_null("图层6_底部打字条与结算/底部栏/日期与销售") as Label
	if lbl and Engine.is_editor_hint():
		lbl.text = "%s %s\n销售 ¥0.0" % [date_label, day_title]


func _setup_shelves() -> void:
	shelf_words.clear()
	var active: Array[String] = ["kaochang", "paomian", "qishui", "qizi", "huishou", "ganmao", "xiaoqi", "chou", "lazhu", "yuanjia", "cuxiao"]
	for cat: String in ["candy", "latiao", "peng", "gan", "tang", "bing"]:
		var entry := WordData.pick_non_conflicting(cat, active, inn_active)
		var code := WordData.strip_spaces(entry["p"])
		active.append(code)
		shelf_words[cat] = {"t": entry["t"], "p": entry["p"], "code": code}
	_refresh_word_cards()


func _reroll_shelf(cat: String) -> void:
	if not shelf_words.has(cat):
		return
	var active: Array[String] = ["kaochang", "paomian", "qishui", "qizi", "huishou", "ganmao", "xiaoqi", "chou", "lazhu", "yuanjia", "cuxiao"]
	for k in shelf_words.keys():
		if k != cat:
			active.append(shelf_words[k]["code"])
	var entry := WordData.pick_non_conflicting(cat, active, inn_active)
	shelf_words[cat] = {"t": entry["t"], "p": entry["p"], "code": WordData.strip_spaces(entry["p"])}
	_refresh_word_cards()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or finished or paused:
		return

	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish_day()
		return

	# 触发 D5 仙侠客栈 / D7 停电短事件（在中段自动切换）
	if enable_inn_event and not inn_active and time_left < day_duration_sec * 0.55 and time_left > day_duration_sec * 0.2:
		inn_active = true
		_setup_shelves()
		_refresh_editor_layers()
		_show_toast("【想象彩蛋】小卖部变成了古代仙侠客栈！", 3.5)
	elif inn_active and time_left <= day_duration_sec * 0.2:
		inn_active = false
		_setup_shelves()
		_refresh_editor_layers()
		_show_toast("回过神来，还是姥姥的小卖部。", 2.5)

	if enable_blackout and not blackout_active and time_left < day_duration_sec * 0.45 and time_left > day_duration_sec * 0.15:
		blackout_active = true
		candles_lit = 0
		ice_promo_chosen = false
		_refresh_editor_layers()
		_show_toast("停电啦！敲 lazhu 点蜡烛，敲 yuanjia 或 cuxiao 决定冰棍价格！", 4.5)
	elif blackout_active and time_left <= day_duration_sec * 0.15:
		blackout_active = false
		_refresh_editor_layers()
		_show_toast("来电了！冷柜和灯光恢复正常。", 2.5)

	# 野猫干扰
	if enable_cat and not cat_active:
		cat_timer -= delta
		if cat_timer <= 0.0:
			cat_active = true
			cat_timer = 22.0
			_show_toast("花猫溜进来了！快敲 ganmao 赶走它！", 3.0)

	# 主角平滑移动并同步给像素美术层
	var clerk := get_node_or_null("图层3_人物与顾客/主角") as Node2D
	var art := get_node_or_null("像素画面层")
	if clerk:
		var spd := 240.0 * (1.2 if GameLedger.has_upgrade("shoes") else 1.0)
		var prev_pos := clerk.position
		clerk.position = clerk.position.move_toward(clerk_target, spd * delta)
		if clerk.position.distance_to(clerk_target) < 4.0 and clerk_target != STATION_POS["counter"]:
			clerk_target = STATION_POS["counter"]
		if art:
			art.clerk_pos = clerk.position
			art.clerk_walking = clerk.position.distance_to(prev_pos) > 0.2
			art.anim_t += delta
			art.active_slots = [slots[0] != null, slots[1] != null, slots[2] != null, slots[3] != null]
			art.queue_redraw()

	# 刷顾客
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_customer()
		spawn_timer = 5.2 if time_left > day_duration_sec * 0.4 else 3.8

	# 顾客耐心消耗
	for i in range(4):
		var c = slots[i]
		if c == null:
			continue
		c["patience"] -= delta
		if c["patience"] <= 0.0:
			slots[i] = null
			if active_slot_idx == i:
				active_slot_idx = -1
			_show_toast("一位客人等急先走了…", 1.8)

	# 姥姥提醒倒计时
	if grandma_toast_timer > 0.0:
		grandma_toast_timer -= delta
		if grandma_toast_timer <= 0.0:
			var toast := get_node_or_null("图层6_底部打字条与结算/姥姥提醒") as Control
			if toast:
				toast.visible = false

	_update_ui()


func _spawn_customer() -> void:
	var free_idx := -1
	for i in range(4):
		if slots[i] == null:
			free_idx = i
			break
	if free_idx == -1:
		return

	var base_cats: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
	if enable_grill:
		base_cats.append("sausage")
	if enable_noodle:
		base_cats.append("noodle")
	if enable_soda:
		base_cats.append("soda")

	var mode := "normal"
	var r := randf()
	if enable_self_business and GameLedger.flag_stock > 0 and r < 0.16:
		mode = "flag"
	elif enable_self_business and GameLedger.lottery_active and r < 0.28:
		mode = "lottery"
	elif enable_gesture and r < 0.42:
		mode = "gesture"
	elif enable_math and r < 0.54:
		mode = "math"
	elif enable_english and r < 0.66:
		mode = "english"
	elif enable_martian and r < 0.78:
		mode = "martian"

	var cust := {
		"mode": mode,
		"cat": base_cats[randi() % base_cats.size()],
		"max_patience": 26.0 if mode != "normal" else 20.0,
		"patience": 26.0 if mode != "normal" else 20.0,
		"unlocked": mode == "normal" or mode == "martian" or mode == "flag" or mode == "lottery",
		"label": "",
		"extra_word": "",
		"math_ans": "",
		"gestures": [],
		"gesture_step": 0,
		"lottery_cell": 0,
		"sprite_idx": randi() % 4,
	}

	match mode:
		"normal":
			var cname: String = WordData.CATEGORY_META[cust["cat"]]["name"]
			if enable_anime_wave and randf() < 0.35:
				cust["label"] = "【侠客】来份" + cname
			else:
				cust["label"] = cname
		"martian":
			var simple_cats: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
			cust["cat"] = simple_cats[randi() % simple_cats.size()]
			cust["label"] = WordData.MARTIAN_MAP[cust["cat"]]
		"english":
			var en: Dictionary = WordData.ENGLISH_ORDERS[randi() % WordData.ENGLISH_ORDERS.size()]
			cust["cat"] = en["cat"]
			cust["extra_word"] = en["word"]
			cust["label"] = en["prompt"] + " (" + en["word"] + ")"
		"math":
			var a := randi_range(2, 5)
			var b := randi_range(1, 3)
			cust["cat"] = "latiao"
			cust["math_ans"] = str(a + b)
			cust["label"] = "奥数：%d+%d包辣条？(按数字+回车)" % [a, b]
		"gesture":
			var simple_cats2: Array[String] = ["candy", "latiao", "peng", "tang", "bing"]
			cust["cat"] = simple_cats2[randi() % simple_cats2.size()]
			var seq: Array[Dictionary] = []
			for _k in range(3):
				seq.append(ARROW_KEYS[randi() % ARROW_KEYS.size()])
			cust["gestures"] = seq
			cust["label"] = _format_gesture_label(cust)
		"flag":
			cust["cat"] = "flag"
			cust["label"] = "★ 奥运小旗 (敲 xiaoqi)"
		"lottery":
			var avail: Array[int] = []
			for n in range(1, 13):
				if not GameLedger.lottery_opened.has(n):
					avail.append(n)
			if avail.is_empty():
				return
			cust["lottery_cell"] = avail[randi() % avail.size()]
			cust["cat"] = "lottery"
			cust["label"] = "★ 抽第%d格 (敲 chou)" % cust["lottery_cell"]

	slots[free_idx] = cust


func _format_gesture_label(cust: Dictionary) -> String:
	var s := "手势："
	for idx in range(cust["gestures"].size()):
		var sym: String = cust["gestures"][idx]["sym"]
		s += ("[" + sym + "]") if idx < cust["gesture_step"] else sym
	return s + " → " + WordData.CATEGORY_META[cust["cat"]]["name"]


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or finished:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return

	var k := event as InputEventKey
	if k.keycode == KEY_ESCAPE:
		paused = not paused
		var p := get_node_or_null("图层6_底部打字条与结算/暂停遮罩") as Control
		if p:
			p.visible = paused
		return
	if paused:
		return
	if k.keycode == KEY_TAB:
		var l := get_node_or_null("图层6_底部打字条与结算/账本弹窗") as Control
		if l:
			l.visible = not l.visible
			_update_ledger_modal()
		get_viewport().set_input_as_handled()
		return

	# 1. 方向键：处理手势顾客
	if k.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		for i in range(4):
			var c = slots[i]
			if c != null and c["mode"] == "gesture" and not c["unlocked"]:
				var expected: int = c["gestures"][c["gesture_step"]]["code"]
				if k.keycode == expected:
					c["gesture_step"] += 1
					if c["gesture_step"] >= c["gestures"].size():
						c["unlocked"] = true
						c["label"] = "✓ " + WordData.CATEGORY_META[c["cat"]]["name"]
						_show_toast("手势回应成功！现在敲货名拿货。", 2.0)
					else:
						c["label"] = _format_gesture_label(c)
				else:
					c["gesture_step"] = 0
					c["label"] = _format_gesture_label(c)
					_show_toast("方向按错了，重来一次。", 1.2)
				return
		return

	# 2. 数字键：处理奥数小孩
	if k.keycode >= KEY_0 and k.keycode <= KEY_9:
		var digit := str(k.keycode - KEY_0)
		for i in range(4):
			var c = slots[i]
			if c != null and c["mode"] == "math" and not c["unlocked"]:
				if digit == c["math_ans"]:
					c["unlocked"] = true
					c["label"] = "✓ 算对啦！拿辣条"
					_show_toast("算对啦！快敲辣条货名。", 1.8)
				else:
					_show_toast("算错了，再算一遍！", 1.2)
				return
		return

	# 3. 退格
	if k.keycode == KEY_BACKSPACE:
		if typed.length() > 0:
			typed = typed.substr(0, typed.length() - 1)
			_update_ui()
		return

	# 4. 英文字母拼词
	if k.unicode >= 97 and k.unicode <= 122:
		var ch := char(k.unicode)
		_handle_letter(ch)
	elif k.unicode >= 65 and k.unicode <= 90:
		var ch := char(k.unicode + 32)
		_handle_letter(ch)


func _get_active_command_map() -> Dictionary:
	var cmds: Dictionary = {}
	for cat in shelf_words.keys():
		cmds[shelf_words[cat]["code"]] = {"type": "shelf", "cat": cat}
	if enable_grill:
		cmds["kaochang"] = {"type": "shelf", "cat": "sausage"}
	if enable_noodle:
		cmds["paomian"] = {"type": "shelf", "cat": "noodle"}
	if enable_soda:
		cmds["qishui"] = {"type": "soda_get"}
		if soda_unopened > 0:
			cmds["qizi"] = {"type": "soda_open"}
		if empty_bottles_waiting > 0:
			cmds["huishou"] = {"type": "bottle_collect"}
	if cat_active:
		cmds["ganmao"] = {"type": "cat"}
	if enable_self_business and GameLedger.flag_stock > 0:
		cmds["xiaoqi"] = {"type": "flag"}
	if enable_self_business and GameLedger.lottery_active:
		cmds["chou"] = {"type": "lottery"}
	if blackout_active:
		cmds["lazhu"] = {"type": "candle"}
		if not ice_promo_chosen:
			cmds["yuanjia"] = {"type": "promo", "val": false}
			cmds["cuxiao"] = {"type": "promo", "val": true}
	for i in range(4):
		var c = slots[i]
		if c != null and c["mode"] == "english" and not c["unlocked"]:
			cmds[c["extra_word"]] = {"type": "english_unlock", "slot": i}
	return cmds


func _handle_letter(ch: String) -> void:
	total_keys += 1
	var cmds := _get_active_command_map()
	var next := typed + ch
	var matched_prefix := false
	for word in cmds.keys():
		if word.begins_with(next):
			matched_prefix = true
			break
	if not matched_prefix:
		_show_toast("看准货架上的拼音再敲~", 0.8)
		return

	correct_keys += 1
	typed = next
	if cmds.has(typed):
		var action: Dictionary = cmds[typed]
		typed = ""
		_execute_action(action)
	_update_ui()


func _execute_action(action: Dictionary) -> void:
	match action["type"]:
		"shelf":
			var cat: String = action["cat"]
			clerk_target = STATION_POS.get(cat, STATION_POS["counter"])
			if _try_serve_category(cat):
				_reroll_shelf(cat)
			else:
				_show_toast("现在还没人要" + WordData.CATEGORY_META[cat]["name"] + "。", 1.2)
		"soda_get":
			clerk_target = STATION_POS["tang"]
			if GameLedger.has_upgrade("opener"):
				if _try_serve_category("soda"):
					empty_bottles_waiting += 1
					_show_toast("自动开瓶器『啵』一声开了！", 1.5)
			else:
				soda_unopened += 1
				_show_toast("拿到汽水！敲 qizi 用起子撬开。", 2.0)
		"soda_open":
			soda_unopened = maxi(0, soda_unopened - 1)
			if _try_serve_category("soda"):
				empty_bottles_waiting += 1
				_show_toast("『啵』开瓶交付！空瓶留柜台上了，敲 huishou 回收。", 2.0)
		"bottle_collect":
			bottles_collected += empty_bottles_waiting
			empty_bottles_waiting = 0
			_show_toast("空瓶全收进筐啦！（每瓶 1 毛）", 1.5)
		"cat":
			cat_active = false
			_show_toast("把花猫哄出门了！", 1.5)
		"flag":
			if _try_serve_category("flag"):
				GameLedger.flag_stock = maxi(0, GameLedger.flag_stock - 1)
				self_sales_jiao += 20
				_show_toast("卖出自己的奥运小旗 +2.0元！", 1.8)
		"lottery":
			for i in range(4):
				var c = slots[i]
				if c != null and c["mode"] == "lottery":
					var res := GameLedger.open_lottery_cell(c["lottery_cell"])
					slots[i] = null
					served_count += 1
					self_sales_jiao += 10
					var msg: String = "抽奖第%d格：" % int(c["lottery_cell"])
					msg += "中大奖啦！" if res["hit"] else "谢谢惠顾~"
					if res["ended"]:
						msg += "（三个奖全抽完，收摊！）"
					_show_toast(msg, 2.2)
					return
		"english_unlock":
			var idx: int = action["slot"]
			if slots[idx] != null:
				slots[idx]["unlocked"] = true
				_try_serve_category(slots[idx]["cat"])
		"candle":
			candles_lit += 1
			_show_toast("点亮一支蜡烛！（已点 %d 支）" % candles_lit, 1.5)
		"promo":
			ice_promo_chosen = true
			_show_toast("已选择：" + ("冰棍降价促销！" if action["val"] else "坚持冰棍原价！"), 2.0)


func _try_serve_category(cat: String) -> bool:
	for i in range(4):
		var c = slots[i]
		if c != null and c["cat"] == cat and c["unlocked"]:
			var price: int = WordData.CATEGORY_META[cat]["price"]
			if cat != "flag":
				sales_jiao += price
			served_count += 1
			slots[i] = null
			if day_number == 2 and cat == "noodle" and GameLedger.anime_cards.is_empty():
				GameLedger.anime_cards.append("虹猫")
				_show_toast("卖泡面附赠一张【虹猫】动画角色卡！", 2.5)
			return true
	return false


func _finish_day() -> void:
	finished = true
	var base_wage := 30 # 底薪 3.0 元
	var share := int(round(float(sales_jiao) * 0.2)) # 姥姥商品 20% 分成
	var bottle_income := bottles_collected * 1 # 1 毛/个
	var earned := base_wage + share + self_sales_jiao + bottle_income
	GameLedger.cash_jiao += earned
	GameLedger.last_day_summary = {
		"day": day_number,
		"date": date_label,
		"sales_jiao": sales_jiao,
		"self_sales_jiao": self_sales_jiao,
		"earned_jiao": earned,
		"served": served_count,
		"bottles": bottles_collected,
		"accuracy": 100.0 if total_keys == 0 else (float(correct_keys) / float(total_keys) * 100.0),
	}

	var panel := get_node_or_null("图层6_底部打字条与结算/结算面板") as Control
	if panel:
		panel.visible = true
		var body := panel.get_node_or_null("内容") as Label
		if body:
			body.text = (
				"%s · %s 收摊结算\n\n"
				+ "完成用时：%.0f 秒\n"
				+ "小卖部销售：%s（工钱+分成 %s）\n"
				+ "自营收入：%s   空瓶回收：%d 个\n"
				+ "服务客人：%d 人   准确度：%.1f%%\n\n"
				+ "今天入账：%s   存钱罐余额：%s"
			) % [
				date_label, day_title,
				day_duration_sec,
				GameLedger.format_yuan(sales_jiao),
				GameLedger.format_yuan(base_wage + share),
				GameLedger.format_yuan(self_sales_jiao),
				bottles_collected,
				served_count,
				GameLedger.last_day_summary["accuracy"],
				GameLedger.format_yuan(earned),
				GameLedger.format_yuan(GameLedger.cash_jiao),
			]


func _show_toast(msg: String, duration: float = 2.4) -> void:
	grandma_toast_timer = duration
	var toast := get_node_or_null("图层6_底部打字条与结算/姥姥提醒") as Control
	if toast:
		toast.visible = true
		var lbl := toast.get_node_or_null("文字") as Label
		if lbl:
			lbl.text = "姥姥：" + msg


func _refresh_word_cards() -> void:
	var card_map := {
		"candy": ["图层4_拼音字牌/牌底_糖果", "图层4_拼音字牌/词牌_糖果"],
		"latiao": ["图层4_拼音字牌/牌底_辣条", "图层4_拼音字牌/词牌_辣条"],
		"peng": ["图层4_拼音字牌/牌底_膨化", "图层4_拼音字牌/词牌_膨化"],
		"gan": ["图层4_拼音字牌/牌底_干脆面", "图层4_拼音字牌/词牌_干脆面"],
		"tang": ["图层4_拼音字牌/牌底_饮料", "图层4_拼音字牌/词牌_饮料"],
		"bing": ["图层4_拼音字牌/牌底_冰棍", "图层4_拼音字牌/词牌_冰棍"],
	}
	# 跟 V7.1 原版一致：只给「当前有顾客要买」的货架亮出词牌，彻底杜绝 5 张牌挤在一起叠字
	var needed: Dictionary = {}
	for c in slots:
		if c != null:
			needed[c["cat"]] = true
	for cat: String in card_map.keys():
		var pair: Array = card_map[cat]
		var bg := get_node_or_null(str(pair[0])) as Control
		var lbl := get_node_or_null(str(pair[1])) as Label
		var show_it: bool = needed.has(cat)
		if bg:
			bg.visible = show_it
		if lbl:
			lbl.visible = show_it
			if show_it and shelf_words.has(cat):
				var w: Dictionary = shelf_words[cat]
				lbl.text = "%s\n%s" % [w["t"], w["p"]]


func _update_ui() -> void:
	var left_lbl := get_node_or_null("图层6_底部打字条与结算/底部栏/日期与销售") as Label
	if left_lbl:
		left_lbl.text = "%s %s\n销售 %s" % [date_label, day_title, GameLedger.format_yuan(sales_jiao + self_sales_jiao)]

	var mid_lbl := get_node_or_null("图层6_底部打字条与结算/底部栏/当前打字") as Label
	if mid_lbl:
		mid_lbl.text = ("输入：" + typed + "_") if not typed.is_empty() else "直接敲拼音拿货（Tab账本 / Esc暂停）"

	var right_lbl := get_node_or_null("图层6_底部打字条与结算/底部栏/倒计时") as Label
	if right_lbl:
		right_lbl.text = "剩余 %02d:%02d\n钱 %s  Tab账本" % [int(time_left) / 60, int(time_left) % 60, GameLedger.format_yuan(GameLedger.cash_jiao)]

	# 更新 4 个顾客槽
	for i in range(4):
		var slot_node := get_node_or_null("图层3_人物与顾客/顾客槽_%d" % (i + 1)) as Node2D
		if not slot_node:
			continue
		var c = slots[i]
		slot_node.visible = c != null
		if c != null:
			var bubble := slot_node.get_node_or_null("气泡文字") as Label
			if bubble:
				bubble.text = c["label"]
			var bar := slot_node.get_node_or_null("耐心条") as ProgressBar
			if bar:
				bar.max_value = c["max_patience"]
				bar.value = c["patience"]

	# 同步刷新按需显示的货架词牌
	_refresh_word_cards()
	# 紧急提示（猫/汽水/空瓶）
	var extra_bg := get_node_or_null("图层4_拼音字牌/牌底_紧急") as Control
	var extra_lbl := get_node_or_null("图层4_拼音字牌/词牌_紧急操作") as Label
	if extra_lbl:
		var hints: Array[String] = []
		var need_sausage := false
		var need_noodle := false
		var need_soda := false
		for c in slots:
			if c != null:
				if c["cat"] == "sausage": need_sausage = true
				elif c["cat"] == "noodle": need_noodle = true
				elif c["cat"] == "soda": need_soda = true
		if enable_grill and need_sausage:
			hints.append("烤肠 kaochang")
		if enable_noodle and need_noodle:
			hints.append("泡面 paomian")
		if enable_soda and need_soda:
			hints.append("汽水 qishui")
		if soda_unopened > 0:
			hints.append("【开瓶 qizi】")
		if empty_bottles_waiting > 0:
			hints.append("【收瓶(%d) huishou】" % empty_bottles_waiting)
		if cat_active:
			hints.append("【赶猫 ganmao!】")
		var has_hints := not hints.is_empty()
		if extra_bg:
			extra_bg.visible = has_hints
		extra_lbl.visible = has_hints
		extra_lbl.text = "  ".join(hints)


func _update_ledger_modal() -> void:
	var lbl := get_node_or_null("图层6_底部打字条与结算/账本弹窗/内容") as Label
	if lbl:
		lbl.text = (
			"【随身账本】（按 Tab 关闭）\n"
			+ "当前天数：第 %d 天（%s）\n"
			+ "存钱罐现金：%s（目标 %s）\n"
			+ "奥运小旗库存：%d 个   抽奖板：%s\n"
			+ "可用星星：%d ★   已买升级：%d 项\n"
			+ "已收集 ZIP 密码：%s"
		) % [
			day_number, date_label,
			GameLedger.format_yuan(GameLedger.cash_jiao),
			GameLedger.format_yuan(GameLedger.TARGET_CASH_JIAO),
			GameLedger.flag_stock,
			"营业中(剩%d奖)" % GameLedger.remaining_lottery_prizes() if GameLedger.lottery_active else "未进货",
			GameLedger.get_available_stars(),
			GameLedger.owned_upgrades.size(),
			" - ".join(GameLedger.zip_clues) if not GameLedger.zip_clues.is_empty() else "暂无",
		]


func _on_next_button_pressed() -> void:
	GameLedger.go_to_scene(next_scene_path)


func _on_retry_button_pressed() -> void:
	get_tree().reload_current_scene()
