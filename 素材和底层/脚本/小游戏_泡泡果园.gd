extends Control
## 小游戏 2：泡泡果园（泡泡堂打字版）
## 支持敲方向词（shang/xia/zuo/you 或 方向键）走位 + 敲 bao 放水泡，躲开橙色水花浇亮花苞！

const GOALS: Array[int] = [2, 4, 6]
const WALLS: Array[int] = [10, 16, 46, 52, 21, 23, 39, 41]

var time_left: float = 45.0
var score: int = 0
var lives: int = 3
var pos: int = 31
var bubble: int = -1
var bubble_timer: float = 0.0
var wet: Array[int] = []
var flowers: Array[int] = []
var bloomed: Array[int] = []
var typed: String = ""
var msg: String = "方向键或敲 zuo/you/shang/xia 走，敲 bao 放泡"
var done: bool = false


func _ready() -> void:
	_reset_round()


func _reset_round() -> void:
	time_left = 45.0
	score = 0
	lives = 3
	pos = 31
	bubble = -1
	bubble_timer = 0.0
	wet.clear()
	flowers = [2, 6, 18, 26, 29, 33, 36, 44, 56, 60]
	bloomed.clear()
	typed = ""
	done = false
	queue_redraw()


func _adj(p: int, dx: int, dy: int) -> int:
	var x := p % 9 + dx
	var y := p / 9 + dy
	if x < 0 or y < 0 or x >= 9 or y >= 7:
		return -1
	return y * 9 + x


func _try_move(dx: int, dy: int) -> void:
	var np := _adj(pos, dx, dy)
	if np >= 0 and not WALLS.has(np) and np != bubble:
		pos = np


func _drop_bubble() -> void:
	if bubble_timer > 0.0:
		return
	bubble = pos
	bubble_timer = 3.5
	wet = [pos]
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		for k in range(1, 3):
			var np: int = _adj(pos, d.x * k, d.y * k)
			if np < 0 or WALLS.has(np):
				break
			wet.append(np)
	msg = "放水泡啦！快躲开橙色十字！"


func _process(delta: float) -> void:
	if done:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish("时间到")
		return
	if bubble_timer > 0.0:
		bubble_timer -= delta
		if bubble_timer <= 0.0:
			bubble_timer = 0.0
			bubble = -1
			if wet.has(pos):
				lives -= 1
				msg = "被淋到了，扣一颗心！"
				if lives <= 0:
					_finish("心用完了")
					return
			var newly: Array[int] = []
			for f in flowers:
				if wet.has(f):
					newly.append(f)
			for f in newly:
				flowers.erase(f)
				bloomed.append(f)
				score += 1
			wet.clear()
			if flowers.is_empty():
				_finish("整座果园开花啦！")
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
	match k.keycode:
		KEY_LEFT: _try_move(-1, 0); queue_redraw(); return
		KEY_RIGHT: _try_move(1, 0); queue_redraw(); return
		KEY_UP: _try_move(0, -1); queue_redraw(); return
		KEY_DOWN: _try_move(0, 1); queue_redraw(); return
		KEY_BACKSPACE:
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
	var cmds := ["zuo", "you", "shang", "xia", "bei", "nan", "bao"]
	var next := typed + ch
	var ok := false
	for w in cmds:
		if w.begins_with(next):
			ok = true
			break
	if ok:
		typed = next
		match typed:
			"zuo": _try_move(-1, 0); typed = ""
			"you": _try_move(1, 0); typed = ""
			"shang", "bei": _try_move(0, -1); typed = ""
			"xia", "nan": _try_move(0, 1); typed = ""
			"bao": _drop_bubble(); typed = ""
	queue_redraw()


func _calc_stars() -> int:
	if lives <= 0:
		return 0
	var s := 0
	for g in GOALS:
		if score >= g:
			s += 1
	return s


func _finish(reason: String) -> void:
	done = true
	var gained := GameLedger.record_minigame_stars(1, _calc_stars())
	msg = "%s！本局 %d ★（新获得 +%d ★）按回车返回" % [reason, _calc_stars(), gained]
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
	draw_rect(Rect2(424, 46, 204, 252), Color(0.11, 0.24, 0.32))
	draw_string(font, Vector2(16, 30), "泡泡果园", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.94, 0.88))
	draw_string(font, Vector2(320, 30), "剩余 %d 秒" % int(ceil(time_left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.82, 0.42))

	# 9x7 网格
	for i in range(63):
		var gx := 31 + (i % 9) * 40
		var gy := 53 + (i / 9) * 34
		var rect := Rect2(gx, gy, 36, 30)
		var col := Color(0.13, 0.31, 0.38)
		if WALLS.has(i):
			col = Color(0.35, 0.43, 0.5)
		elif wet.has(i):
			col = Color(0.68, 0.29, 0.15)
		draw_rect(rect, col)
		if flowers.has(i):
			draw_circle(Vector2(gx + 18, gy + 14), 7.0, Color(0.95, 0.62, 0.48))
		elif bloomed.has(i):
			draw_circle(Vector2(gx + 18, gy + 14), 8.0, Color(0.98, 0.88, 0.38))
		if i == bubble:
			draw_circle(Vector2(gx + 18, gy + 15), 11.0, Color(0.38, 0.78, 0.98))
		if i == pos:
			draw_rect(Rect2(gx + 8, gy + 5, 20, 20), Color(0.98, 0.82, 0.32))

	draw_string(font, Vector2(450, 88), "开花  %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	var st := "★".repeat(_calc_stars()) + "☆".repeat(3 - _calc_stars())
	draw_string(font, Vector2(464, 120), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	draw_string(font, Vector2(440, 152), "目标 2 / 4 / 6 朵", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.88, 0.92, 0.94))
	draw_string(font, Vector2(440, 188), "心 %d  |  水泡 %.1f秒" % [lives, bubble_timer], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.55, 0.92, 0.88))
	draw_string(font, Vector2(436, 224), msg, HORIZONTAL_ALIGNMENT_LEFT, 184, 12, Color(0.95, 0.92, 0.85))

	draw_rect(Rect2(12, 310, 616, 38), Color(0.09, 0.19, 0.27))
	draw_string(font, Vector2(24, 334), "敲 bao 放泡 / 方向键走位 | 输入：%s" % typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.88, 0.48))
	draw_string(font, Vector2(510, 334), "Esc 返回", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.85, 0.88))
