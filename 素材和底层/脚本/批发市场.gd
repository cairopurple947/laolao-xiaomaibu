extends Control
## 第3天特殊关卡：跟姥姥去批发市场打字进货（约 35 秒）

@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第3天/第3天_白天.tscn"

const ITEMS: Array[Dictionary] = [
	{"name": "整箱辣条", "p": "latiao"},
	{"name": "玻璃汽水", "p": "qishui"},
	{"name": "方便面箱", "p": "paomian"},
	{"name": "冰棍批发", "p": "binggun"},
	{"name": "奥运小旗", "p": "xiaoqi"},
	{"name": "抽奖展板", "p": "choujiang"},
]

var time_left: float = 35.0
var done_count: int = 0
var idx: int = 0
var typed: String = ""
var finished: bool = false


func _ready() -> void:
	GameLedger.ensure_standalone_mock(3, 180, 2)
	_refresh()


func _process(delta: float) -> void:
	if finished:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish()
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
	var target: String = ITEMS[idx]["p"]
	if target.begins_with(typed + ch):
		typed += ch
		if typed == target:
			done_count += 1
			typed = ""
			idx = (idx + 1) % ITEMS.size()
			if done_count >= ITEMS.size():
				_finish()
	_refresh()


func _finish() -> void:
	finished = true
	if GameLedger.zip_clues.is_empty():
		GameLedger.zip_clues.append("08")
	var btn := get_node_or_null("按钮_回小卖部") as Button
	if btn:
		btn.visible = true
	_refresh()


func _refresh() -> void:
	var info := get_node_or_null("状态") as Label
	if info:
		info.text = "批发市场装车中 · 剩余 %d 秒 · 已装 %d/%d 箱" % [int(ceil(time_left)), done_count, ITEMS.size()]
	var card := get_node_or_null("当前货箱") as Label
	if card:
		if finished:
			card.text = "装车完成！\n单据背面发现第一段密码：08\n今晚电脑已解锁自营进货！"
		else:
			card.text = "摊位货箱：%s\n请敲：%s\n当前输入：%s_" % [ITEMS[idx]["name"], ITEMS[idx]["p"], typed]


func _on_next_pressed() -> void:
	GameLedger.go_to_scene(next_scene_path)
