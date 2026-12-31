extends Control
## 第4天独立场景：隔壁奶茶店全天代班（保底 50 元 + 20% 分成）
## 还原 2008 年一两元植脂末冲粉奶茶（不选糖冰）：取杯 bei → 红茶 cha → 奶精 nai → 加粉/珍珠 → 封口 feng

@export var shift_duration_sec: float = 75.0
@export var date_label: String = "8月5日 · 隔壁奶茶店代班"
@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第4天/第4天_晚上电脑.tscn"

const RECIPES: Array[Dictionary] = [
	{"name": "原味珍珠奶茶 (¥1.5)", "price": 15, "steps": ["bei", "cha", "nai", "zhenzhu", "feng"]},
	{"name": "蓝莓冲粉奶茶 (¥1.5)", "price": 15, "steps": ["bei", "cha", "nai", "lanmei", "feng"]},
	{"name": "薰衣草奶茶 (¥2.0)", "price": 20, "steps": ["bei", "cha", "nai", "xunyicao", "feng"]},
	{"name": "香芋奶茶 (¥1.5)", "price": 15, "steps": ["bei", "cha", "nai", "xiangyu", "feng"]},
]

var time_left: float = 75.0
var cups_done: int = 0
var tea_sales_jiao: int = 0
var current_recipe: Dictionary = {}
var step_idx: int = 0
var typed: String = ""
var finished: bool = false


func _ready() -> void:
	GameLedger.ensure_standalone_mock(4, 420, 6)
	time_left = shift_duration_sec
	_next_order()


func _next_order() -> void:
	current_recipe = RECIPES[randi() % RECIPES.size()]
	step_idx = 0
	typed = ""
	_refresh()


func _process(delta: float) -> void:
	if finished:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish_shift()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if finished or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_BACKSPACE:
		typed = typed.substr(0, maxi(0, typed.length() - 1))
		_refresh()
		return
	var ch := ""
	if k.unicode >= 97 and k.unicode <= 122:
		ch = char(k.unicode)
	elif k.unicode >= 65 and k.unicode <= 90:
		ch = char(k.unicode + 32)
	if ch.is_empty():
		return
	var target: String = current_recipe["steps"][step_idx]
	if target.begins_with(typed + ch):
		typed += ch
		if typed == target:
			typed = ""
			step_idx += 1
			if step_idx >= current_recipe["steps"].size():
				cups_done += 1
				tea_sales_jiao += int(current_recipe["price"])
				_next_order()
	_refresh()


func _finish_shift() -> void:
	finished = true
	var earned := GameLedger.TEA_BASE_PAY_JIAO + int(round(float(tea_sales_jiao) * 0.2))
	GameLedger.cash_jiao += earned
	GameLedger.current_day = 4
	GameLedger.last_day_summary = {"day": 4, "served": cups_done, "sales_jiao": tea_sales_jiao,
		"wage_jiao": GameLedger.TEA_BASE_PAY_JIAO, "total_jiao": earned}
	var btn := get_node_or_null("按钮_晚上电脑") as Button
	if btn:
		btn.visible = true
	_refresh()


func _refresh() -> void:
	var top := get_node_or_null("顶部") as Label
	if top:
		top.text = "%s | 剩余 %d 秒 | 已出 %d 杯" % [date_label, int(ceil(time_left)), cups_done]
	var body := get_node_or_null("操作台") as Label
	if body:
		if finished:
			body.text = "收摊啦！\n卖出 %d 杯（销售额 %s）\n保底加分成共 %s，存钱罐里有 %s。" % [
				cups_done, GameLedger.format_yuan(tea_sales_jiao), GameLedger.format_yuan(GameLedger.last_day_summary.total_jiao),
				GameLedger.format_yuan(GameLedger.cash_jiao)]
		else:
			var steps: Array = current_recipe["steps"]
			var prog := ""
			for i in range(steps.size()):
				prog += ("✓" + steps[i]) if i < step_idx else (("[" + steps[i] + "]") if i == step_idx else steps[i])
				if i < steps.size() - 1:
					prog += " → "
			body.text = "当前订单：%s\n\n步骤：%s\n\n当前输入：%s_" % [current_recipe["name"], prog, typed]


func _on_next_pressed() -> void:
	GameLedger.go_to_scene(next_scene_path)
