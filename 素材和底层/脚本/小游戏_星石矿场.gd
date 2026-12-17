extends Control
## 小游戏 1：星石矿场（黄金矿工打字版）
## 瞄准虚线，先敲前几个字母，对准时敲最后一个字母放钩！按 F6 可直接单测。

const GOALS: Array[int] = [60, 150, 260]
const WORDS: Array[String] = ["jin", "shi", "wa", "yu"]

var time_left: float = 40.0
var score: int = 0
var typed: String = ""
var turn: int = 0
var angle: float = 0.0
var elapsed: float = 0.0
var rope_len: float = 18.0
var motion: String = "aim" # aim / out / in
var held: Dictionary = {}
var rocks: Array[Dictionary] = []
var msg: String = "等虚线对准，敲最后一个字母放钩"
var done: bool = false


func _ready() -> void:
	_reset_round()


func _reset_round() -> void:
	time_left = 40.0
	score = 0
	typed = ""
	turn = 0
	elapsed = 0.0
	rope_len = 18.0
	motion = "aim"
	held = {}
	done = false
	rocks = [
		{"x": 60.0, "y": 148.0, "r": 16.0, "v": 50},
		{"x": 111.0, "y": 213.0, "r": 22.0, "v": 80},
		{"x": 159.0, "y": 145.0, "r": 13.0, "v": 30},
		{"x": 212.0, "y": 246.0, "r": 24.0, "v": 80},
		{"x": 255.0, "y": 161.0, "r": 18.0, "v": 50},
		{"x": 301.0, "y": 228.0, "r": 13.0, "v": 30},
		{"x": 380.0, "y": 183.0, "r": 22.0, "v": 80},
		{"x": 356.0, "y": 115.0, "r": 11.0, "v": 30},
		{"x": 44.0, "y": 253.0, "r": 12.0, "v": 30},
		{"x": 272.0, "y": 275.0, "r": 15.0, "v": 50},
	]
	queue_redraw()


func _current_word() -> String:
	return WORDS[turn % WORDS.size()]


func _tip() -> Vector2:
	return Vector2(212.0 + sin(angle) * rope_len, 59.0 + cos(angle) * rope_len)


func _process(delta: float) -> void:
	if done:
		return
	elapsed += delta
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish("时间到")
		return

	if motion == "aim":
		angle = 1.22 * sin(elapsed * 1.33)
	elif motion == "out":
		rope_len += 235.0 * delta
		var tip := _tip()
		for i in range(rocks.size()):
			var r: Dictionary = rocks[i]
			if tip.distance_to(Vector2(r["x"], r["y"])) < float(r["r"]) + 4.0:
				held = rocks.pop_at(i)
				motion = "in"
				break
		if motion == "out" and (tip.x < 23.0 or tip.x > 401.0 or tip.y > 289.0):
			motion = "in"
			msg = "空钩了！"
	else:
		var pull_spd: float = (220.0 - float(held["r"]) * 5.0) if not held.is_empty() else 295.0
		rope_len -= pull_spd * delta
		if rope_len <= 18.0:
			rope_len = 18.0
			if not held.is_empty():
				score += int(held["v"])
				msg = "星石 +%d！" % int(held["v"])
				held = {}
			motion = "aim"
			if rocks.is_empty():
				_finish("矿洞收空了！")
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_ESCAPE:
		_return_to_pc()
		return
	if done:
		if k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_return_to_pc()
		return
	if motion != "aim":
		return
	if k.keycode == KEY_BACKSPACE:
		typed = typed.substr(0, maxi(0, typed.length() - 1))
		queue_redraw()
		return
	var ch := ""
	if k.unicode >= 97 and k.unicode <= 122:
		ch = char(k.unicode)
	elif k.unicode >= 65 and k.unicode <= 90:
		ch = char(k.unicode + 32)
	if ch.is_empty():
		return
	var w := _current_word()
	if w.begins_with(typed + ch):
		typed += ch
		if typed == w:
			typed = ""
			motion = "out"
			turn += 1
	queue_redraw()


func _calc_stars() -> int:
	var s := 0
	for g in GOALS:
		if score >= g:
			s += 1
	return s


func _finish(reason: String) -> void:
	done = true
	var gained := GameLedger.record_minigame_stars(0, _calc_stars())
	msg = "%s！本局 %d ★（新获得 +%d ★）\n按回车返回电脑" % [reason, _calc_stars(), gained]
	queue_redraw()


func _return_to_pc() -> void:
	if not GameLedger.return_to_scene.is_empty():
		GameLedger.go_to_scene(GameLedger.return_to_scene)
	else:
		_reset_round()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.14, 0.21))
	draw_rect(Rect2(12, 46, 400, 252), Color(0.09, 0.19, 0.27))
	draw_rect(Rect2(12, 46, 400, 252), Color(0.32, 0.52, 0.6), false, 1.0)
	draw_rect(Rect2(424, 46, 204, 252), Color(0.11, 0.24, 0.32))

	draw_string(font, Vector2(16, 30), "星石矿场", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.94, 0.88))
	draw_string(font, Vector2(320, 30), "剩余 %d 秒" % int(ceil(time_left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.82, 0.42))

	# 矿石
	for r in rocks:
		var col: Color = Color(0.95, 0.78, 0.35) if int(r["v"]) == 80 else (Color(0.36, 0.86, 0.68) if int(r["v"]) == 50 else Color(0.72, 0.56, 0.95))
		draw_arc(Vector2(r["x"], r["y"]), r["r"], 0, TAU, 24, col, 2.5)
		draw_string(font, Vector2(r["x"] - 10, r["y"] + 5), str(r["v"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)

	# 卷轴与绳索
	var origin := Vector2(212, 59)
	var tip := _tip()
	if motion == "aim":
		var aim_end := origin + Vector2(sin(angle), cos(angle)) * 220.0
		draw_dashed_line(origin, aim_end, Color(0.65, 0.85, 0.95, 0.55), 1.5, 5.0)
	draw_line(origin, tip, Color(0.96, 0.84, 0.42), 2.0)
	draw_circle(origin, 7.0, Color(0.96, 0.78, 0.35))
	draw_circle(tip, 4.0, Color(1, 0.9, 0.5))
	if not held.is_empty():
		draw_arc(tip, held["r"], 0, TAU, 24, Color(0.98, 0.85, 0.4), 2.5)

	# 右侧信息
	draw_string(font, Vector2(450, 88), "得分  %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	var st := "★".repeat(_calc_stars()) + "☆".repeat(3 - _calc_stars())
	draw_string(font, Vector2(464, 120), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	draw_string(font, Vector2(440, 152), "星级目标 60 / 150 / 260", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.92, 0.94))
	draw_string(font, Vector2(440, 188), "最后一字母放钩", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.92, 0.94))
	draw_string(font, Vector2(440, 210), "大矿80 中矿50 小矿30", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.92, 0.94))
	draw_string(font, Vector2(436, 250), msg.split("\n")[0], HORIZONTAL_ALIGNMENT_LEFT, 184, 12, Color(0.55, 0.92, 0.88))

	# 底部输入条
	draw_rect(Rect2(12, 310, 616, 38), Color(0.09, 0.19, 0.27))
	var cur := _current_word() if motion == "aim" else "回收中..."
	draw_string(font, Vector2(24, 334), "当前词：%s   已输入：%s" % [cur, typed], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.98, 0.88, 0.48))
	draw_string(font, Vector2(490, 334), "退格改字  Esc返回", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.85, 0.88))
