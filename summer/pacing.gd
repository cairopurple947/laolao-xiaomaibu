extends RefCounted
## PvZ 式手风琴波次节奏 + 预告横幅 + 进度条小旗 + 场景头顶对话气泡（独立小插件）
## 节奏结构：热身散客 → [预告横幅1] 第一波高峰 → 清场中场休息(非主流小孩) → [预告横幅2] 傍晚最终波 → 打烊接完收摊

const DEFAULT_CONFIG := preload("res://summer/节奏手感配置.tres")
const BANNER_DURATION := 2.4

var config: PacingConfig = DEFAULT_CONFIG
var wave1_shown := false
var wave2_shown := false
var intermission_spawned := false
var banner_text := ""
var banner_sub := ""
var banner_left := 0.0
var banner_total := BANNER_DURATION
var wave_grace := 0.0


func cfg() -> PacingConfig:
	return config if config != null else DEFAULT_CONFIG


func reset(custom_cfg: PacingConfig = null) -> void:
	if custom_cfg != null:
		config = custom_cfg
	wave1_shown = false
	wave2_shown = false
	intermission_spawned = false
	banner_text = ""
	banner_sub = ""
	banner_left = 0.0
	wave_grace = 0.0


func active_count(sim) -> int:
	var n := 0
	for k in sim.kids:
		if k.phase not in ["out", "drink"]:
			n += 1
	return n


func trigger_banner(title: String, sub: String = "") -> void:
	banner_text = title
	banner_sub = sub
	banner_total = BANNER_DURATION
	banner_left = BANNER_DURATION


func is_shop_quiet(sim) -> bool:
	for k in sim.kids:
		if k.phase not in ["out", "drink"]:
			return false
	return true


func in_intermission(sim) -> bool:
	if sim.second:
		return false
	if sim.t < cfg().intermission_sec() or wave2_shown:
		return false
	return true


func tick(sim, dt: float) -> void:
	if banner_left > 0.0:
		banner_left = maxf(0.0, banner_left - dt)
	if wave_grace > 0.0:
		wave_grace = maxf(0.0, wave_grace - dt)
	if sim.second or sim.soft_stop or sim.opening:
		return
	var c := cfg()
	var w1 := c.wave1_sec()
	var mid := c.intermission_sec()
	var w2 := c.wave2_sec()
	# 第一波预告：下课铃响 + 预告缓冲（PvZ 式先深吸一口气，再进第一批）
	if not wave1_shown and sim.t >= w1:
		wave1_shown = true
		wave_grace = c.预告后缓冲_秒
		sim.next_spawn = maxf(sim.next_spawn, sim.t + wave_grace)
		trigger_banner("下课铃响啦！", "一大波小孩正冲向小卖部")
		sim.host.snd.play("bell")
		sim.host.snd.set_mood("rush")
	# 进入中场休息：切回轻松曲调，等清场后放非主流小孩进门
	if sim.t >= mid and not wave2_shown:
		if sim.host.snd.scale_name != "class":
			sim.host.snd.set_mood("class")
		if not intermission_spawned and not sim.friend:
			if is_shop_quiet(sim) or sim.t >= mid + c.营业总时长_秒 * 0.09:
				var free: Array = sim.free_lanes()
				if not free.is_empty():
					intermission_spawned = true
					sim.spawn(free[0], "latiao", "qq", 8)
					sim.host.toast("店里清静了会儿，来了个怪打扮的小孩……", 2.0)
	# 第二波预告：傍晚最终波（中场小孩聊完后或到第二波占比触发）
	var ready_for_wave2: bool = sim.t >= w2 or (intermission_spawned and sim.friend and is_shop_quiet(sim) and sim.t >= mid + 7.0)
	if not wave2_shown and ready_for_wave2:
		wave2_shown = true
		wave_grace = c.预告后缓冲_秒
		sim.next_spawn = maxf(sim.next_spawn, sim.t + wave_grace)
		trigger_banner("放学大军来啦！", "傍晚最后一波高峰")
		sim.host.snd.play("bell")
		sim.host.snd.set_mood("rush")
	# PvZ 灵魂数值（提前刷新规则）：店里清得快（热身空店 / 高峰只剩≤1人）时缩短等待立刻补人；
	# 反之店里正忙时，绝不硬塞，老老实实走保底间隔！
	if not in_intermission(sim) and wave_grace <= 0.0 and sim.t < c.stop_spawn_sec():
		var active := active_count(sim)
		if sim.t < w1:
			if active == 0:
				sim.next_spawn = minf(sim.next_spawn, sim.t + c.热身_空店补客秒)
		elif active <= 1:
			sim.next_spawn = minf(sim.next_spawn, sim.t + c.高峰_清场补客秒)


func regular_gap(sim) -> float:
	var c := cfg()
	if sim.t < c.wave1_sec():
		return c.热身_保底间隔秒
	if wave2_shown:
		return c.最终波_保底间隔秒
	return c.第一波_保底间隔秒


func regular_limit(sim) -> int:
	var c := cfg()
	if sim.t < c.wave1_sec():
		return c.热身_最多同屏人
	if wave2_shown:
		return c.最终波_最多同屏人
	return c.第一波_最多同屏人


func draw_banner(d) -> void:
	if banner_left <= 0.0:
		return
	var elapsed := banner_total - banner_left
	var pop := smoothstep(0.0, 0.16, elapsed)
	var fade := clampf(banner_left / 0.35, 0.0, 1.0)
	var shake := sin(elapsed * 52.0) * 2.5 * maxf(0.0, 1.0 - elapsed / 0.45)
	var cx := 320.0 + shake
	var cy := 104.0 - (1.0 - pop) * 14.0
	var bw := 312.0
	var bh := 56.0
	var x := roundf(cx - bw * 0.5)
	var y := roundf(cy - bh * 0.5)
	var bg := Color(0.24, 0.08, 0.06, 0.90 * fade)
	var border := Color(1.0, 0.82, 0.36, fade)
	var red := Color(0.95, 0.28, 0.18, fade)
	var cream := Color(1.0, 0.96, 0.84, fade)
	d.feedback.round49(d, x + 2, y + 3, bw, bh, 6, Color(0.08, 0.02, 0.01, 0.45 * fade))
	d.feedback.round49(d, x, y, bw, bh, 6, border)
	d.feedback.round49(d, x + 2, y + 2, bw - 4, bh - 4, 4, bg)
	d.rect(x + 6, y + 6, bw - 12, 3, red)
	d.rect(x + 6, y + bh - 9, bw - 12, 3, red)
	d.center(cx, y + 29, banner_text, 18, border)
	if banner_sub != "":
		d.center(cx, y + 45, banner_sub, 12, cream)


func draw_flags(d, bar_x: float, bar_y: float, bar_w: float) -> void:
	if d.sim.second:
		return
	var c := cfg()
	for t_mark in [c.wave1_sec(), c.wave2_sec()]:
		var fx := roundf(bar_x + bar_w * clampf(t_mark / d.sim.shift_length(), 0.0, 1.0))
		var passed: bool = d.sim.t >= t_mark
		var pole := Color("fff2c6") if passed else Color("c7a474")
		var flag := Color("ff5c3e") if not passed else Color("ffd46b")
		d.rect(fx, bar_y - 10, 1, 11, pole)
		d.rect(fx + 1, bar_y - 10, 7, 5, flag)
		d.rect(fx + 1, bar_y - 9, 5, 1, Color("fff3cf"))


func find_speaker(d) -> Dictionary:
	var target_story := ""
	if d.dialogue in ["meet", "qq"]:
		target_story = "qq"
	elif d.dialogue == "card":
		target_story = "card"
	if target_story != "":
		for k in d.sim.kids:
			if k.get("story", "") == target_story:
				return k
	return {}


func draw_scene_dialog(d, data: Array) -> void:
	var speaker := find_speaker(d)
	var ask: bool = d.dialogue == "meet"
	var text_w: float = maxf(float(d.wide(data[1], 13)), float(d.wide(data[0], 12)) + 28.0)
	var w := clampf(text_w + 32.0, 188.0, 320.0)
	var h := 96.0 if ask else 72.0
	var anchor := Vector2(320.0, 210.0)
	if not speaker.is_empty():
		var ht: float = d.height28(speaker) * clampf(0.78 + (speaker.pos.y - 152.0) * 0.00185, 0.78, 1.05)
		anchor = (speaker.pos - Vector2(0, ht + 10.0)).round()
	var x := clampf(roundf(anchor.x - w * 0.5), 16.0, 624.0 - w)
	var y := clampf(roundf(anchor.y - h), 44.0, 232.0 - h)

	var rim := Color("402018")
	var fill := Color("fffaf0")
	# 柔和阴影 + 圆角暖白对话气泡（尾巴指向说话人）
	d.feedback.round49(d, x + 2, y + 3, w, h, 6, Color(0.10, 0.04, 0.02, 0.34))
	d.feedback.round49(d, x, y, w, h, 6, rim)
	d.feedback.round49(d, x + 2, y + 2, w - 4, h - 4, 5, fill)
	var tip := clampf(anchor.x, x + 18.0, x + w - 18.0)
	for i in 8:
		d.rect(tip - 7 + i, y + h - 1 + i, 15 - 2 * i, 1, rim)
		if i < 7:
			d.rect(tip - 6 + i, y + h - 2 + i, 13 - 2 * i, 1, fill)

	# 说话人小名牌
	var nw: float = float(d.wide(data[0], 11)) + 14.0
	d.feedback.round49(d, x + 10, y - 9, nw, 18, 4, Color("3c241d"))
	d.center(x + 10 + nw * 0.5, y + 4, data[0], 11, Color("ffd977"))

	# 正文
	d.txt(x + 14, y + 31, data[1], 13, Color("302026"))
	if d.error_age > 0.0:
		d.txt(x + 14, y + 48, "「夶」就是「大」，再猜一次。", 11, d.RED)

	# 键盘选项条（嵌在气泡底部，不黑屏）
	if ask:
		var bw := (w - 34.0) * 0.5
		d.box(x + 12, y + h - 32, bw, 22, Color("3c241d"), Color("ffce65"), false)
		d.center(x + 12 + bw * 0.5, y + h - 17, data[2], 12, Color("fff5d8"))
		d.box(x + 22 + bw, y + h - 32, bw, 22, Color("efe1c4"), Color("9c7b55"), false)
		d.center(x + 22 + bw * 1.5, y + h - 17, data[3], 12, Color("402018"))
	else:
		d.center(x + w * 0.5, y + h - 12, data[2], 12, Color("b03a24"))
