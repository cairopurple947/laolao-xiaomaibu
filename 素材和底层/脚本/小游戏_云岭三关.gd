extends Control
## 小游戏 3：云岭三关（仙剑打字战斗版）
## 敲 yun 进攻(5)、dun 格挡反弹(重击反弹全伤)、yao 恢复体力(8)。按 F6 可直接单测。

const FOES: Array[String] = ["松果精", "石灯灵", "云团王"]
const FOE_HP: Array[int] = [8, 13, 19]
const PATTERNS: Array = [[2, 5, 2], [3, 6, 3], [4, 7, 4, 7]]

var time_left: float = 60.0
var stage_cleared: int = 0
var hp: int = 16
var enemy_hp: int = 8
var turn: int = 0
var cool: float = 0.0
var typed: String = ""
var msg: String = "看对方下一招：重击用 dun 反弹！"
var done: bool = false
var failed: bool = false


func _ready() -> void:
	_reset_round()


func _reset_round() -> void:
	time_left = 60.0
	stage_cleared = 0
	hp = 16
	enemy_hp = FOE_HP[0]
	turn = 0
	cool = 0.0
	typed = ""
	done = false
	failed = false
	queue_redraw()


func _next_attack() -> int:
	var p: Array = PATTERNS[mini(stage_cleared, 2)]
	return int(p[turn % p.size()])


func _process(delta: float) -> void:
	if done:
		return
	cool = maxf(0.0, cool - delta)
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish("时间到", false)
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
	if cool > 0.0:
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
	var cmds := ["yun", "dun", "yao"]
	var next := typed + ch
	for w in cmds:
		if w.begins_with(next):
			typed = next
			if typed == w:
				typed = ""
				_act(w)
			break
	queue_redraw()


func _act(w: String) -> void:
	var hit := _next_attack()
	var guard := w == "dun"
	var dmg := (hit if hit >= 5 else 1) if guard else (5 if w == "yun" else 0)
	if w == "yao":
		hp = mini(16, hp + 8)
	enemy_hp = maxi(0, enemy_hp - dmg)
	turn += 1
	cool = 0.35
	if enemy_hp <= 0:
		stage_cleared += 1
		if stage_cleared >= 3:
			_finish("三关全过！", false)
			return
		hp = mini(16, hp + 4)
		enemy_hp = FOE_HP[stage_cleared]
		turn = 0
		msg = "过关！体力恢复 4 点！"
	else:
		if not guard:
			hp = maxi(0, hp - hit)
		msg = ("挡住反弹 %d！" % dmg) if guard else (("回血后受伤 %d" % hit) if w == "yao" else ("打出5，受伤%d" % hit))
		if hp <= 0:
			_finish("体力用完了", true)


func _calc_stars() -> int:
	return 0 if failed else stage_cleared


func _finish(reason: String, is_fail: bool) -> void:
	done = true
	failed = is_fail
	var gained := GameLedger.record_minigame_stars(2, _calc_stars())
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
	draw_string(font, Vector2(16, 30), "云岭三关", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.94, 0.88))
	draw_string(font, Vector2(320, 30), "剩余 %d 秒" % int(ceil(time_left)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.82, 0.42))

	var foe_idx := mini(stage_cleared, 2)
	draw_string(font, Vector2(130, 82), "第 %d 关  %s" % [foe_idx + 1, FOES[foe_idx]], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.98, 0.84, 0.4))
	draw_string(font, Vector2(56, 118), "我 %d / 16" % hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.45, 0.92, 0.78))
	draw_string(font, Vector2(276, 118), "对手 %d / %d" % [enemy_hp, FOE_HP[foe_idx]], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.56, 0.42))

	# 主角与对手色块占位
	draw_rect(Rect2(72, 148, 36, 56), Color(0.36, 0.86, 0.72))
	draw_rect(Rect2(308, 148, 36, 56), Color(0.95, 0.48, 0.38))
	draw_string(font, Vector2(174, 152), "对方下招", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.92, 0.95))
	var atk := _next_attack()
	draw_string(font, Vector2(188, 184), "-%d%s" % [atk, " (重!)" if atk >= 5 else ""], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.52, 0.38))

	# 三招提示框
	draw_rect(Rect2(28, 224, 112, 54), Color(0.11, 0.28, 0.34))
	draw_string(font, Vector2(44, 248), "鼓云 yun", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.86, 0.42))
	draw_string(font, Vector2(50, 268), "攻击 5", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.95, 0.95))
	draw_rect(Rect2(154, 224, 112, 54), Color(0.11, 0.28, 0.34))
	draw_string(font, Vector2(170, 248), "结盾 dun", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.86, 0.42))
	draw_string(font, Vector2(170, 268), "反弹重击", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.95, 0.95))
	draw_rect(Rect2(280, 224, 112, 54), Color(0.11, 0.28, 0.34))
	draw_string(font, Vector2(296, 248), "用药 yao", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.98, 0.86, 0.42))
	draw_string(font, Vector2(302, 268), "回复 8", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.9, 0.95, 0.95))

	# 右侧
	draw_string(font, Vector2(450, 88), "过关  %d" % stage_cleared, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	var st := "★".repeat(_calc_stars()) + "☆".repeat(3 - _calc_stars())
	draw_string(font, Vector2(464, 120), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.84, 0.4))
	draw_string(font, Vector2(436, 178), msg, HORIZONTAL_ALIGNMENT_LEFT, 184, 12, Color(0.55, 0.92, 0.88))

	draw_rect(Rect2(12, 310, 616, 38), Color(0.09, 0.19, 0.27))
	draw_string(font, Vector2(24, 334), "招式：yun / dun / yao  |  输入：%s" % typed, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.98, 0.88, 0.48))
	draw_string(font, Vector2(510, 334), "Esc 返回", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.85, 0.88))
