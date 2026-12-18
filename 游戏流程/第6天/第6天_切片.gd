extends Node2D
## 第六天（8月7日 · 停电）：昨天的照旧，可白天中段会停电——店里一暗，敲「蜡烛 lazhu」点上一支。
## 点上一支蜡烛光就回来一些（多点几支越亮）；过一阵子电自己来了，照常卖。
## 调试：-- --bot 自动敲完一天打印账；-- --shot 边自动敲边截图；--speed=N 加速。

const NIGHT_SCENE := "res://游戏流程/第6天/第6天_晚上电脑.tscn"
const ART := "res://素材和底层/美术_第一天/"
const PPL := "res://素材和底层/人物_缩小/"
const PPL_BIG := "res://素材和底层/人物_缩小/大店/"   # 店拉远以后人按 2/3 缩好的
const CHR := "res://素材和底层/人物_第一天/"
const FUSION := "res://素材和底层/字体/fusion.woff2"
const SndScript := preload("res://游戏流程/第1天/第1天_声音.gd")

const DAY_LEN := 150.0
const HANDS := 4
const SPEED := 150.0
const KID_SPEED := 95.0
const STRIDE := 30.0          # 我一步走多远（像素）
const KID_STRIDE := 24.0
# 店拉远了（最终_640：老构图缩到 2/3 摆在中间，四周补了墙、货架、杂物）。
# 走路、站位这些还按老构图的坐标算，画的时候整层 world 缩 2/3 挪过去；字和底栏按屏幕坐标画，不跟着缩
const CAM_S := 2.0 / 3.0
const CAM_O := Vector2(160, 35)
const HOME_X := 300.0
const STARS: Array[int] = [180, 320, 460]
const SLOT_X: Array[float] = [372.0, 328.0, 284.0, 240.0]
const DOOR := Vector2(615, 232)
const LINGER := Vector2(480, 292)
# 地上：汽水筐在左下角木箱右边。要汽水的小孩直接走到筐边等，我在筐边拿、开、递；
# 喝完的空瓶就搁筐上，敲「回收」当场收进筐里，不用再跑一趟。
# 柜台左头是杂志架堵着的，我从柜台后面顺着走过杂志架，从它左边那条缝下到地上（都是老构图坐标）
const FLOOR_Y := 385.0                     # 脚在这个高度以上算在柜台后面（老构图坐标）
const ENTRY_X := -24.0                     # 屏幕 x≈144：杂志架左边那条缝
const CORNER1 := Vector2(-24.0, 400.0)     # 屏幕 (144,302)：从缝里下来落到地上
const SODA_STAND := Vector2(-12.0, 406.5)  # 屏幕 (152,306)：站在汽水筐右前边
const SODA_SPOTS: Array[Vector2] = [Vector2(-34.0, 422.0), Vector2(2.0, 424.0)]  # 要汽水的小孩站筐边：屏幕 (137,316)/(161,318)
const CRATE_BOTTLE := Vector2(-48.0, 379.0)  # 空瓶搁筐上的位置：屏幕 (128,288)
const HAND_OFF := Vector2(-40.0, -4.0)     # 递汽水时我站在小孩左边这么远
const PANEL_Y := 322.0
# 第2天：烤肠机搁在柜台玻璃板上，我站在柜台后面夹肠，小孩在柜台前等
const GRILL_AT := Vector2(238.0, 252.0)    # 屏幕 (319,203)：烤肠机的脚
const GRILL_STAND := Vector2(245.0, 193.7) # 屏幕 (323,164)：我在柜台后夹肠的位置
const GRILL_X := 238.0
# 第3天：柜台上的暖壶和泡面（在烤肠机右边）
const NOODLE_AT := Vector2(272.0, 244.0)     # 暖壶泡面搁台面上的脚
const NOODLE_STAND := Vector2(276.0, 181.1)  # 我在柜台后泡面的位置
# 花猫：蹲在哪儿偷吃
const CAT_AT := Vector2(210.0, 314.0)
const STOCK_CAP := 2                       # 每样货默认备 2 件（保温箱能让冰棍多备）
const GEST_KEYS: Array[int] = [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]
const CATS: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
const SHELF_X := {"candy": 70.0, "latiao": 135.0, "peng": 200.0, "gan": 265.0, "tang": 330.0, "bing": 372.0}
# 字牌尖儿指的地方（屏幕坐标）。店拉远了货架挨得近，一高一低错开挂，不叠
const TAG_AT := {
	"candy": Vector2(80, 148), "latiao": Vector2(150, 108), "peng": Vector2(222, 140),
	"gan": Vector2(292, 100), "tang": Vector2(358, 132), "bing": Vector2(428, 96),
	"kaochang": Vector2(319, 178), "paomian": Vector2(362, 166),
	"ganmao": Vector2(300, 236), "lazhu": Vector2(320, 176),
}
const PACK_COL := {
	"latiao": Color("#d83a2a"), "candy": Color("#e888c8"), "gan": Color("#f0c040"),
	"bing": Color("#58b8e8"), "peng": Color("#e8a040"), "tang": Color("#f08a30"),
	"sausage": Color("#c8452e"), "noodle": Color("#e39752"),
}
const SHOUTS := {
	"candy": "要能吹泡泡的", "latiao": "五毛一包的！", "peng": "要带贴纸的", "gan": "有卡的那种！",
	"bing": "热死啦——", "tang": "要冰的！", "sausage": "来根烤肠！", "noodle": "泡碗面！",
}
const COMMANDS := {
	"kaochang": {"t": "烤肠", "p": "kao chang", "what": "烤肠机"},
	"paomian": {"t": "泡面", "p": "pao mian", "what": "暖壶泡面"},
	"ganmao": {"t": "赶猫", "p": "gan mao", "what": "花猫进店"},
}
# 老外小孩的英文单子：显示英文，玩家照样敲中文货的拼音
const EN_PROMPT := {
	"candy": "Candy, please!", "latiao": "Spicy strips!", "peng": "Chips, please!",
	"gan": "Noodles, please!", "tang": "Juice, please!", "bing": "Ice pop, please!",
	"gan2": "Crispy noodles!", "sausage": "Sausage, please!",
}
const EN_LABEL := {
	"candy": "Candy 糖", "latiao": "Spicy strip 辣条", "peng": "Chips 膨化",
	"gan": "Crispy noodle 干脆面", "tang": "Juice 饮料", "bing": "Ice pop 冰棍",
	"sausage": "Sausage 烤肠",
}
const BAYER := "float[16](0.0,8.0,2.0,10.0,12.0,4.0,14.0,6.0,3.0,11.0,1.0,9.0,15.0,7.0,13.0,5.0)"

const C_INK := Color("#5a2e16")
const C_PAPER := Color("#f6ecd2")
const C_RED := Color("#b8282c")
const C_GREY := Color("#8a7a60")
const C_GOLD := Color("#ffd75a")
const C_CREAM := Color("#fff3d0")
const C_BAD := Color("#ff6a5a")
const C_GREEN := Color("#2a7a3a")
const C_TEAL := Color("#6fd6c8")

# ---- 美术 ----
var tex_bg_room: Texture2D   # 分层/bg_empty.png  空屋子（墙、地、门）
var layers: Array = []       # 分层/layers.json：{tex, wall, bottom} 每件道具一张透明图
var _me := {}                # 我这一帧的脚下/步态参数（画的时候用）
var tex_bottle: Texture2D
var tex_me: Texture2D
var tex_me_walk: Array[Texture2D] = []   # 走路循环 8 帧（3212 出的）
var tex_grandma: Texture2D
var tex_kids: Array[Texture2D] = []
var tex_faces := {}
var f_hei: Font
var f_hei_b: Font
var f_mono: Font
var f_mono_b: Font
var f_kai: Font
var sb_kid: StyleBoxFlat

var world: Node2D
var tags: Node2D
var hud: Node2D
var over: Node2D
var snd: Node

# ---- 一天的状态 ----
var phase := "card"          # card / play / result
var t := 0.0                 # 开门后过了几秒（对话时停）
var real_t := 0.0
var ev := {}                 # 时间线上已经发生过的事
var wave := "开门"
var spawn_cd := 0.0
var kid_seq := 0
var kids: Array[Dictionary] = []
var bottles: Array[Dictionary] = []     # 筐上的空瓶 {pos, claimed}
var tasks: Array[Dictionary] = []
var targets := {}            # id → {t, p, code, what, disabled, why}
var station := {}            # 货架上正挂着的词（没人要时先收着）
var used_words := {}
var buffer := ""
var pos := Vector2.ZERO       # 我的脚（老构图坐标，开张时站在柜台后）
var path: Array[Vector2] = []  # 去下一件事的拐点
var path_goal := Vector2.ZERO
var facing := 1              # 1 朝左（图本来的方向）/ -1 朝右
var walking := false
var step_phase := 0.0          # 脚步相位：跟着走过的像素走，不走不动
var carry := ""              # 手上拿的：品类 / sausage
var carry_n := 0
var soda_taught := false
var bottle_taught := false

# 第2天：备货（每样货在货架上备着几件）＋烤肠机
var stock := {}              # 品类 → 备着几件
var stocked := 0             # 今天一共备了多少件
var grill_on := 0.0          # 烤肠机刚夹过一根，冒一会儿烟
var deaf_seen := 0           # 聋哑小孩来了几次（第一次姥姥翻译）
var blackout := false        # 停电中
var candles := 0             # 停电时点了几支蜡烛
var cat_active := false      # 花猫在店里偷吃
var cat_next := 34.0         # 下一只花猫几秒后溜进来
var cat_t := 0.0             # 花猫还要待几秒

var served := 0
var missed := 0
var sales := 0
var bottles_collected := 0
var hits := 0
var misses := 0
var combo := 0
var max_combo := 0
var money_shown := 0.0
var combo_pop := 0.0
var err_t := 0.0
var full_flash := 0.0
var why_cd := 0.0
var last_clock := -1

var floats: Array[Dictionary] = []
var ghosts: Array[Dictionary] = []
var flies: Array[Dictionary] = []
var puffs: Array[Dictionary] = []
var banner := {}

var talk := {}
var talk_queue: Array[Dictionary] = []
var talk_age := 0.0

var result := {}
var result_t := 0.0

# ---- 调试 ----
var bot := false
var shot := false
var bot_cd := 0.0
var bot_gap := 0.25         # --cps=N：bot 一秒敲几个字母
var shots_done := {}


# ============================================================
func _ready() -> void:
	GameLedger.ensure_standalone_mock(6, 1120, 9)
	pos = Vector2(HOME_X, foot_y(HOME_X))
	for cat in CATS:
		stock[cat] = 0
	var args := OS.get_cmdline_user_args()
	shot = "--shot" in args
	bot = shot or "--bot" in args
	for a in args:
		if a.begins_with("--cps="):
			bot_gap = 1.0 / float(a.substr(6))
		if a.begins_with("--speed="):
			Engine.time_scale = float(a.substr(8))

	tex_bg_room = load(ART + "分层/bg_empty.png")
	_load_layers()
	tex_bottle = load(CHR + "bottle_hand.png")
	tex_me = load(PPL_BIG + "me.png")
	for i in 8:
		tex_me_walk.append(load(PPL_BIG + "me_walk%d.png" % i))
	tex_grandma = load(PPL + "grandma.png")
	for i in 8:
		tex_kids.append(load(PPL_BIG + "walk%d.png" % i))
	tex_kids.append(load(PPL_BIG + "martian.png"))   # 8：火星文小孩（非主流）
	tex_faces[0] = load(PPL + "walk0_face.png")
	tex_faces[1] = load(PPL + "walk1_face.png")
	tex_faces[2] = load(PPL_BIG + "martian_face.png")

	var fusion: Font = load(FUSION)
	# 直接用像素字体 fusion，不再优先系统字体
	f_hei = fusion
	f_hei_b = _bold(fusion)
	f_mono = fusion
	f_mono_b = _bold(fusion)
	f_kai = fusion

	sb_kid = StyleBoxFlat.new()
	sb_kid.bg_color = Color("#fffaf0")
	sb_kid.border_color = C_INK
	sb_kid.set_border_width_all(1)
	sb_kid.set_corner_radius_all(4)
	sb_kid.shadow_color = Color(0, 0, 0, 0.35)
	sb_kid.shadow_offset = Vector2(1, 1.5)
	sb_kid.shadow_size = 1

	world = _layer_node(0, _draw_world)
	world.position = CAM_O
	world.scale = Vector2(CAM_S, CAM_S)
	# dither 着色器已移除，直接点阵渲染
	tags = _layer_node(2, _draw_tags)
	hud = _layer_node(3, _draw_hud)
	over = _layer_node(4, _draw_over)

	snd = SndScript.new()
	add_child(snd)


func _sys(names: Array, fallback: Font) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.fallbacks = [fallback]
	return f


func _bold(base: Font) -> Font:
	var v := FontVariation.new()
	v.base_font = base
	v.variation_embolden = 0.9
	return v


func _layer_node(layer: int, painter: Callable) -> Node2D:
	var n := Node2D.new()
	if layer == 0:
		add_child(n)
	else:
		var cl := CanvasLayer.new()
		cl.layer = layer
		add_child(cl)
		cl.add_child(n)
	n.draw.connect(painter)
	return n


# ============================================================
# 几何
# 我脚的线（老构图坐标）：验收图上我的脚 (363,148) 落在柜台上，顺着底图柜台斜度推出来
func foot_y(x: float) -> float:
	return 169.5 - 0.406 * (x - 304.5)


# 小孩站在柜台前地上（老构图坐标）：柜台前脸底边再往下一截
func kid_foot_y(x: float) -> float:
	return 399.3 - 0.405 * x


# 台面搁瓶子的线（老构图坐标）
func top_mid(x: float) -> float:
	return 321.3 - 0.405 * x


func slot_pos(slot: int) -> Vector2:
	return Vector2(SLOT_X[slot], kid_foot_y(SLOT_X[slot]))


func feet() -> Vector2:
	return pos


# 在柜台后面（还是站在店堂地上）
func _on_counter(p: Vector2) -> bool:
	return p.y < FLOOR_Y


# 柜台后面 ↔ 店堂地上：顺着台面走到柜台左头，绕下去（回来倒过来）
func _route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if _on_counter(from) == _on_counter(to):
		out.append(to)
	elif _on_counter(from):
		out.append(Vector2(ENTRY_X, foot_y(ENTRY_X)))
		out.append(CORNER1)
		out.append(to)
	else:
		out.append(CORNER1)
		out.append(Vector2(ENTRY_X, foot_y(ENTRY_X)))
		out.append(to)
	return out


func kid_scale(k: Dictionary) -> float:
	return 0.9 + 0.1 * clampf((k.pos.y - 248.0) / 60.0, 0.0, 1.0)


# 老构图坐标 → 屏幕坐标
func scr(p: Vector2) -> Vector2:
	return CAM_O + p * CAM_S


# 缩好的图在老构图坐标里有多大（world 整层缩 2/3，按这个大小画回来正好一像素对一像素）
func big(tex: Texture2D) -> Vector2:
	return tex.get_size() / CAM_S


func _blit(c: Node2D, tex: Texture2D, pos: Vector2, mod := Color.WHITE) -> void:
	c.draw_texture_rect(tex, Rect2(pos, big(tex)), false, mod)


func kid_top(k: Dictionary) -> float:
	var tex: Texture2D = tex_kids[k.spr]
	return k.pos.y - big(tex).y * kid_scale(k)


func yuan(jiao: int) -> String:
	if jiao % 10 == 0:
		return "%d元" % (jiao / 10)
	return "%.1f元" % (jiao / 10.0)


func cat_name(cat: String) -> String:
	if cat == "soda":
		return "汽水"
	return WordData.CATEGORY_META[cat]["name"]


# 备货上限：保温箱让冰棍多备两件
func stock_cap(cat: String) -> int:
	var cap := STOCK_CAP
	if cat == "bing" and GameLedger.has_upgrade("basket"):
		cap += 2
	return cap


func stock_of(cat: String) -> int:
	return int(stock.get(cat, 0))


# ============================================================
func _process(delta: float) -> void:
	real_t += delta
	if phase == "play":
		if talk.is_empty():
			_step(delta)
		else:
			talk_age += delta
	elif phase == "result":
		_result_tick(delta)
	_fx_tick(delta)
	if bot:
		_bot_tick(delta)
	if shot:
		_shot_check()
	world.queue_redraw()
	tags.queue_redraw()
	hud.queue_redraw()
	over.queue_redraw()





func _step(dt: float) -> void:
	t += dt
	_timeline(dt)
	_kids_tick(dt)
	_tasks_tick(dt)
	_sync()
	if t >= DAY_LEN - 5.0 and int(t) != last_clock:
		last_clock = int(t)
		snd.play("clock")
	if t >= DAY_LEN:
		_finish()


# ---------- 时间线 ----------
func _timeline(dt: float) -> void:
	if _once("teach1", t >= 0.6):
		_spawn({"cats": ["latiao"], "pat": 55.0})
	if _once("noodle1", t >= 8.0) and _free_slot() >= 0:
		_spawn({"cats": ["noodle"], "pat": 70.0, "story": "noodle", "spr": 4})
	if _once("grill", t >= 18.0) and _free_slot() >= 0:
		_spawn({"cats": ["sausage"], "pat": 65.0, "story": "grill", "spr": 4})
	if _once("card_kid", t >= 30.0) and _free_slot() >= 0:
		_spawn({"cats": ["gan"], "pat": 50.0, "story": "card", "spr": 2})
	if _once("math", t >= 46.0) and _free_slot() >= 0:
		_spawn({"cats": ["latiao"], "pat": 80.0, "story": "math", "spr": 3})
	if _once("foreign", t >= 60.0) and _free_slot() >= 0:
		_spawn({"cats": ["tang"], "pat": 70.0, "story": "foreign", "spr": 5})
	if _once("deaf1", t >= 78.0) and _free_slot() >= 0:
		deaf_seen = 1
		_spawn({"cats": ["bing"], "pat": 75.0, "story": "deaf", "spr": 6, "translated": true})
	if _once("deaf2", t >= 120.0) and _free_slot() >= 0:
		deaf_seen = 2
		_spawn({"cats": ["tang"], "pat": 65.0, "story": "deaf", "spr": 6, "translated": false})
	if _once("wave_noon", t >= 36.0):
		snd.play("bell")
		_banner("晌午了，日头正毒，冰棍和饮料好卖")
	if _once("wave_pm", t >= 82.0):
		snd.play("bell")
		_banner("下午了，人又上来了")
	if _once("wave_eve", t >= 126.0):
		snd.play("bell")
		_banner("傍晚了，凉快了，最后一拨")
	if _once("blackout", t >= 56.0):
		blackout = true
		candles = 0
		snd.play("bell")
		_banner("停电啦！敲「蜡烛」点一支")
	if blackout and t >= 104.0:
		blackout = false
		_banner("来电了！")

	if t < 36.0:
		wave = "上午"
	elif t < 82.0:
		wave = "晌午"
	elif t < 126.0:
		wave = "下午"
	else:
		wave = "傍晚"
	snd.set_mood("rush" if t >= 82.0 else "class")

	var every := 0.0
	var cap := 0
	match wave:
		"上午":
			every = 4.4
			cap = 2
		"晌午":
			every = 3.6
			cap = 3
		"下午":
			every = 3.2
			cap = 3
		"傍晚":
			every = 2.4
			cap = 3
	if every == 0.0 or t > DAY_LEN - 6.0:
		return
	spawn_cd -= dt
	if spawn_cd > 0.0:
		return
	var present := 0
	for k in kids:
		if k.story == "" and k.phase in ["in", "wait", "drink"]:
			present += 1
	if present >= cap or _free_slot() < 0:
		return
	spawn_cd = every
	var pool := CATS.duplicate()
	pool.shuffle()
	var cats: Array = []
	if wave == "晌午" and randf() < 0.4:
		cats = ["bing"]
	elif randf() < 0.16:
		cats = ["sausage"]
	elif randf() < 0.14:
		cats = ["noodle"]
	else:
		cats = [pool[0]]
		if wave != "上午" and randf() < 0.25:
			cats.append(pool[1])
	var pat := 26.0 + 4.0 * cats.size()
	if wave == "傍晚":
		pat *= 0.85
	_spawn({"cats": cats, "pat": pat})


func _once(key: String, cond: bool) -> bool:
	if cond and not ev.has(key):
		ev[key] = true
		return true
	return false


# ---------- 小孩 ----------
func _free_slot() -> int:
	var free: Array[int] = []
	for s in SLOT_X.size():
		var taken := false
		for k in kids:
			if k.slot == s and k.phase in ["in", "wait", "drink"]:
				taken = true
		if not taken:
			free.append(s)
	if free.is_empty():
		return -1
	return free[randi() % free.size()]


func _spawn(o: Dictionary) -> void:
	var slot := _free_slot()
	if slot < 0:
		return
	kid_seq += 1
	var story: String = o.get("story", "")
	var cats: Array = o.cats.duplicate()
	var items: Array[Dictionary] = []
	for c in cats:
		items.append({"cat": c, "state": "want"})
	# 老外小孩：随机挑一样货，单子写成英文
	if story == "foreign":
		var en_pool: Array[String] = ["candy", "latiao", "peng", "gan", "tang", "bing"]
		var ec: String = en_pool[randi() % en_pool.size()]
		items = [{"cat": ec, "state": "want"}]
	# 店里已经有的那张脸不再挑，人多了不会俩一模一样的挨着站
	var free_spr: Array[int] = []
	for i in range(2, 8):
		if not kids.any(func(x: Dictionary) -> bool: return x.spr == i):
			free_spr.append(i)
	var spr: int = o.get("spr", free_spr.pick_random() if not free_spr.is_empty() else 2 + randi() % 6)
	var k := {
		"id": kid_seq, "spr": spr, "pos": DOOR, "goal": slot_pos(slot), "phase": "in", "slot": slot,
		"items": items, "pat": o.pat, "pat_max": o.pat, "story": story,
		"shout": "", "shout_t": 0.0, "mad": false, "happy": false, "drink_t": 0.0,
		"linger_t": 0.0, "step": 0.0, "face": 1, "alpha": 0.0, "card": false,
		"understood": (story != "deaf" and story != "math") or bool(o.get("translated", false)),
		"math_a": 0, "math_b": 0,
		"translated": bool(o.get("translated", false)),
		"gest": [], "gest_i": 0, "gest_flash": 0.0, "en": "",
	}
	if story == "foreign":
		var ec2: String = items[0].cat
		k.en = EN_LABEL.get(ec2, "")
		k.shout = EN_PROMPT.get(ec2, "Hello!")
	if story == "math":
		k.math_a = randi_range(2, 4)
		k.math_b = randi_range(1, 4)
		k.shout = "考考你！"
	if story == "deaf":
		var seq: Array[int] = []
		for i in 3:
			seq.append(GEST_KEYS[randi() % GEST_KEYS.size()])
		k.gest = seq
	elif story == "" and randf() < 0.34:
		k.shout = SHOUTS.get(cats[0], "")
	kids.append(k)
	snd.play("door")


func _kids_tick(dt: float) -> void:
	for k in kids.duplicate():
		match k.phase:
			"in":
				if _walk_kid(k, dt):
					k.phase = "wait"
					k.shout_t = 0.7
					_arrived(k)
			"wait":
				k.pat -= dt
				if k.gest_flash > 0.0:
					k.gest_flash -= dt
				if k.shout != "" and k.shout_t > 0.0:
					k.shout_t -= dt
					if k.shout_t <= 0.0:
						_float(k.shout, Vector2(k.pos.x, kid_top(k) - 30), "small")
				# 备货自取：货架上备着，小孩就不用我递，自己拿
				if k.understood:
					for it in k.items:
						if it.state == "want":
							if it.cat != "sausage" and stock_of(it.cat) > 0:
								stock[it.cat] = stock_of(it.cat) - 1
								it.state = "done"
								_self_serve(k, it.cat)
					_paid_check(k)
					if k.phase != "wait":
						continue
				var frac: float = k.pat / k.pat_max
				if frac < 0.3 and not k.mad:
					k.mad = true
					snd.play("huff")
				if k.pat <= 0.0:
					missed += 1
					_float("等不及，走了", Vector2(k.pos.x, kid_top(k) - 8), "bad")
					snd.play("leave")
					_leave(k, false)
			"drink":
				k.drink_t -= dt
				if k.drink_t <= 0.0:
					# 汽水就在筐边喝，空瓶顺手搁回筐上，我就在旁边不用再跑一趟
					if k.story != "martian":
						bottles.append({"pos": CRATE_BOTTLE, "claimed": false})
					snd.play("clink")
					_leave(k, true)
					_sync()
					if not bottle_taught:
						bottle_taught = true
						_say("bottle", "姥姥", "喝完的空瓶搁筐上了，敲「回收」就地收进空瓶筐，一个退一毛。", tex_grandma, "好嘞", "hao lei")
			"linger":
				if k.pos.distance_to(k.goal) > 1.0:
					_walk_kid(k, dt)
				else:
					k.linger_t += dt
					k.face = 1
					if k.linger_t > 0.6 and _once("card_open%d" % k.id, true):
						_float("撕开卡包……", Vector2(k.pos.x, kid_top(k) - 6), "small")
					if k.linger_t > 2.0 and _once("card_show%d" % k.id, true):
						k.card = true
						_float("又是李逵！武松呢？", Vector2(k.pos.x, kid_top(k) - 6), "small")
					if k.linger_t > 4.5:
						k.goal = DOOR
						k.phase = "out"
			"out":
				if _walk_kid(k, dt):
					kids.erase(k)
		if not _kid_moving(k):
			k.step = _settle(k.step, dt)
		# 门口淡入淡出
		var d: float = k.pos.distance_to(DOOR)
		k.alpha = clampf(d / 40.0, 0.0, 1.0) if k.phase in ["in", "out"] else 1.0


func _walk_kid(k: Dictionary, dt: float) -> bool:
	var to: Vector2 = k.goal - k.pos
	var step := minf(KID_SPEED * dt, to.length())
	k.step += step / KID_STRIDE
	if absf(to.x) > 0.5:
		k.face = 1 if to.x < 0.0 else -1
	k.pos += to.normalized() * step
	return k.pos.distance_to(k.goal) < 0.5


func _arrived(k: Dictionary) -> void:
	_sync()
	match k.story:
		"grill":
			_say("grill", "姥姥", "这是烤肠机。有人要烤肠，就敲柜台上贴的「烤肠」，去夹一根递过去。", tex_grandma, "好嘞", "hao lei")
		"foreign":
			_float("Hello!", Vector2(k.pos.x, kid_top(k) - 28), "small")
		"noodle":
			_say("noodle0", "姥姥", "有人要泡面：敲柜台上贴的「泡面」，我去暖壶那儿泡一碗端给他。", tex_grandma, "好嘞", "hao lei")
		"math":
			_float("小朋友：考你一道题！", Vector2(k.pos.x, kid_top(k) - 28), "small")
		"deaf":
			if k.translated:
				var cname: String = cat_name(k.items[0].cat)
				_say("deaf0", "姥姥", "这孩子听不见，他打手语说：要%s。" % cname, tex_grandma, "知道了", "zhi dao le", func() -> void:
					k.understood = true
					_sync())
			else:
				_float("看不懂他比划啥……", Vector2(k.pos.x, kid_top(k) - 28), "small")


# 备着的货被小孩自己拿走：从货架飞一份过去
func _self_serve(k: Dictionary, cat: String) -> void:
	var from := Vector2(SHELF_X.get(cat, k.pos.x), 150.0)
	flies.append({"cat": cat, "from": from, "to": Vector2(k.pos.x, kid_top(k) + 40), "age": 0.0})
	_float("自己拿啦", Vector2(k.pos.x, kid_top(k) - 12), "small")
	snd.play("toss")


func _kid_moving(k: Dictionary) -> bool:
	return k.phase in ["in", "out", "linger"] and k.pos.distance_to(k.goal) > 0.5


# 停下来时把这一步走完，脚落了地再站住
func _settle(ph: float, dt: float) -> float:
	if fposmod(ph, 1.0) < 0.001:
		return ph
	return minf(ceilf(ph), ph + dt * 5.0)


# 一张站着的图走起来：一步一起一落、身子左右换着歪一点、落地压一下；站着就慢慢喘气
# 返回 y（往上为负）、rot（弧度）、sx、sy
func _gait(ph: float, lift: float, lean: float, breath: float) -> Dictionary:
	var f := fposmod(ph, 1.0)
	var up := sin(f * PI)
	var side := 1.0 if fposmod(ph, 2.0) < 1.0 else -1.0
	if f < 0.001:
		var b := sin(breath) if breath != 0.0 else 0.0
		return {"y": 0.0, "rot": 0.0, "sx": 1.0 - b * 0.006, "sy": 1.0 + b * 0.012}
	return {"y": -up * lift, "rot": side * up * lean, "sx": 1.0 + (1.0 - up) * 0.02, "sy": 1.0 + up * 0.03 - (1.0 - up) * 0.02}


func _leave(k: Dictionary, happy: bool) -> void:
	k.happy = happy
	k.phase = "out"
	k.goal = DOOR


func _paid_check(k: Dictionary) -> void:
	for it in k.items:
		if it.state != "done":
			return
	var price := 0
	var has_soda := false
	for it in k.items:
		price += int(WordData.CATEGORY_META[it.cat]["price"])
		has_soda = has_soda or it.cat == "soda"
	sales += price
	served += 1
	var head := Vector2(k.pos.x, kid_top(k) - 8)
	_float("+" + yuan(price), head, "gold")
	snd.play("coin")
	k.happy = true
	if has_soda:
		k.phase = "drink"
		k.drink_t = 2.2
	elif k.story == "card":
		k.phase = "linger"
		k.goal = LINGER
	elif k.story == "foreign":
		_float("Thank you!", Vector2(k.pos.x, kid_top(k) - 26), "gold")
		_leave(k, true)
	elif k.story == "deaf":
		_float("他竖起大拇指", Vector2(k.pos.x, kid_top(k) - 26), "gold")
		_leave(k, true)
	else:
		_leave(k, true)


func _item(k: Dictionary, cat: String, state: String) -> Dictionary:
	for it in k.items:
		if it.cat == cat and it.state == state:
			return it
	return {}


func _neediest(cat: String, state: String = "want") -> Dictionary:
	var best := {}
	for k in kids:
		if k.phase != "wait" or _item(k, cat, state).is_empty():
			continue
		if best.is_empty() or k.pat < best.pat:
			best = k
	return best


# ---------- 手上的事 ----------
func _tasks_tick(dt: float) -> void:
	var goal := Vector2(-1, -1)
	var acting := false
	if not tasks.is_empty():
		var task: Dictionary = tasks[0]
		var st: Dictionary = task.steps[0]
		if st.get("wait", false):
			goal = pos
		else:
			var tp: Vector2 = st.to.call()
			# 哨兵是 (-1,-1)：筐边这些地儿在老构图里 x 是负数，不能拿 x 判
			if tp.y >= 0.0:
				goal = tp
				acting = true
			else:
				goal = pos
	if not acting:
		path.clear()
	elif path.is_empty() or path_goal.distance_to(goal) > 2.0:
		if pos.distance_to(goal) > 1.0:
			path = _route(pos, goal)
			path_goal = goal
		else:
			path.clear()
	walking = not path.is_empty()
	if walking:
		var wp: Vector2 = path[0]
		var d := wp - pos
		var dist := d.length()
		if dist <= 1.0:
			pos = wp
			path.pop_front()
		else:
			if absf(d.x) > 0.5:
				facing = 1 if d.x < 0.0 else -1
			var mv := minf(dist, SPEED * dt)
			pos += d / dist * mv
			step_phase += mv / STRIDE
	else:
		step_phase = _settle(step_phase, dt)
	if not walking and acting and pos.distance_to(goal) <= 1.0:
		var task: Dictionary = tasks[0]
		var st: Dictionary = task.steps.pop_front()
		path.clear()
		st.act.call()
		if task.steps.is_empty():
			tasks.pop_front()
		_sync()
	elif not walking and tasks.is_empty():
		facing = 1


func _complete(id: String) -> void:
	var tg: Dictionary = targets[id]
	combo += 1
	max_combo = maxi(max_combo, combo)
	combo_pop = 0.2
	ghosts.append({"t": tg.t, "pos": _tag_anchor(id), "age": 0.0})
	buffer = ""
	snd.word_done(combo)
	if id.begins_with("shelf:"):
		var cat := id.substr(6)
		if stock_of(cat) < stock_cap(cat):
			stock[cat] = stock_of(cat) + 1
			stocked += 1
			_float("+1 备货", TAG_AT[cat], "small", false)
		station.erase(cat)
	elif id == "kaochang":
		_grill_task()
	elif id == "paomian":
		_noodle_task()
	elif id == "ganmao":
		_shoo_cat()
	elif id == "lazhu":
		_light_candle()
	_sync()


func _fetch_task(cat: String, label: String) -> void:
	var kid := _neediest(cat)
	if kid.is_empty():
		return
	_item(kid, cat, "want").state = "fetch"
	var task := {"label": label, "kid": kid, "steps": []}
	var src: Vector2 = SODA_STAND if cat == "soda" else Vector2(SHELF_X[cat], foot_y(SHELF_X[cat]))
	var pick := func() -> void:
		carry = cat
		snd.play("toss")
	task.steps.append({"to": func() -> Vector2: return src, "act": pick})
	if cat == "soda":
		task.steps.append({"wait": true})
	task.steps.append({"to": func() -> Vector2: return _hand_at(task, cat), "act": func() -> void: _hand(task, cat)})
	tasks.append(task)


func _grill_task() -> void:
	var kid := _neediest("sausage")
	if kid.is_empty():
		return
	_item(kid, "sausage", "want").state = "fetch"
	var task := {"label": "烤肠", "kid": kid, "steps": []}
	var take := func() -> void:
		carry = "sausage"
		grill_on = 1.2
		snd.play("pop")
		_puff(GRILL_AT + Vector2(0, -18), Color(1, 0.85, 0.6, 0.75))
	task.steps.append({"to": func() -> Vector2: return GRILL_STAND, "act": take})
	task.steps.append({"to": func() -> Vector2: return _hand_at(task, "sausage"), "act": func() -> void: _hand(task, "sausage")})
	tasks.append(task)


func _noodle_task() -> void:
	var kid := _neediest("noodle")
	if kid.is_empty():
		return
	_item(kid, "noodle", "want").state = "fetch"
	var task := {"label": "泡面", "kid": kid, "steps": []}
	var take := func() -> void:
		carry = "noodle"
		snd.play("pop")
		_puff(NOODLE_AT + Vector2(0, -20), Color(1, 0.95, 0.85, 0.75))
	task.steps.append({"to": func() -> Vector2: return NOODLE_STAND, "act": take})
	task.steps.append({"to": func() -> Vector2: return _hand_at(task, "noodle"), "act": func() -> void: _hand(task, "noodle")})
	tasks.append(task)


func _light_candle() -> void:
	candles += 1
	snd.play("pop")
	_float("点上一支蜡烛！", Vector2(320, 210), "gold", false)
	if candles >= 3:
		blackout = false
		_banner("烛光把店照亮了！")


func _shoo_cat() -> void:
	if cat_active:
		cat_active = false
		snd.play("huff")
		_float("把花猫哄出去了！", CAT_AT + Vector2(0, -28), "gold")


func _hand_at(task: Dictionary, cat: String) -> Vector2:
	var kid: Dictionary = task.kid
	if cat == "soda" and kid.phase == "wait" and kid.goal in SODA_SPOTS:
		return SODA_STAND
	if kid.phase == "wait" and not _item(kid, cat, "fetch").is_empty():
		return Vector2(kid.pos.x, foot_y(kid.pos.x))
	var other := _neediest(cat, "want")
	if other.is_empty():
		return Vector2(-1, -1)
	_item(other, cat, "want").state = "fetch"
	task.kid = other
	if cat == "soda" and other.goal in SODA_SPOTS:
		return SODA_STAND
	return Vector2(other.pos.x, foot_y(other.pos.x))


func _hand(task: Dictionary, cat: String) -> void:
	var kid: Dictionary = task.kid
	var it := _item(kid, cat, "fetch")
	var from := feet() + Vector2(-facing * 10, -66)
	carry = ""
	if kid.phase != "wait" or it.is_empty():
		_float("没人要了，放回去", from + Vector2(0, -20), "small")
		return
	it.state = "done"
	flies.append({"cat": cat, "from": from, "to": Vector2(kid.pos.x, kid_top(kid) + 40), "age": 0.0})
	_paid_check(kid)


func _bottle_task() -> void:
	var list: Array[Dictionary] = []
	for b in bottles:
		if not b.claimed:
			b.claimed = true
			list.append(b)
	if list.is_empty():
		return
	var task := {"label": "回收", "steps": []}
	var grab := func() -> void:
		for b in list:
			bottles.erase(b)
		carry = "bottles"
		carry_n += list.size()
		snd.play("clink")
		_float("+%d毛" % list.size(), CRATE_BOTTLE + Vector2(0, -40), "small")
	var drop := func() -> void:
		bottles_collected += carry_n
		carry_n = 0
		carry = ""
		snd.play("clink")
		_puff(SODA_STAND + Vector2(-10, -22), Color(0.9, 0.95, 1, 0.7))
	# 空瓶都搁在筐上：走到筐边一次收完，不用掉头跑
	task.steps.append({"to": func() -> Vector2: return SODA_STAND, "act": grab})
	task.steps.append({"to": func() -> Vector2: return SODA_STAND, "act": drop})
	tasks.append(task)


# ---------- 挂在东西上的字 ----------
func _sync() -> void:
	var full := tasks.size() >= HANDS
	var live := {}
	# 备货：只要没备满，货架上就挂着这样货的字
	for cat in CATS:
		if stock_of(cat) >= stock_cap(cat):
			continue
		if not station.has(cat):
			station[cat] = _pick_word(cat)
		var w: Dictionary = station[cat]
		live["shelf:" + cat] = _target(w.t, w.p,
			"%s %d/%d" % [cat_name(cat), stock_of(cat), stock_cap(cat)], full)
	# 有人要烤肠，柜台上就挂「烤肠」
	if not _neediest("sausage").is_empty():
		live["kaochang"] = _target("烤肠", "kao chang", "烤肠机", full)
	if not _neediest("noodle").is_empty():
		live["paomian"] = _target("泡面", "pao mian", "暖壶泡面", full)
	if cat_active:
		live["ganmao"] = _target("赶猫", "gan mao", "花猫进店", full)
	if blackout:
		live["lazhu"] = _target("蜡烛", "la zhu", "点上蜡烛", full)
	targets = live
	if buffer != "":
		var ok := false
		for id in targets:
			if not targets[id].disabled and targets[id].code.begins_with(buffer):
				ok = true
		if not ok:
			buffer = ""


func _target(text: String, pinyin: String, what: String, disabled: bool) -> Dictionary:
	return {"t": text, "p": pinyin, "code": WordData.strip_spaces(pinyin), "what": what,
		"disabled": disabled, "why": "手上满了"}


func _pick_word(cat: String) -> Dictionary:
	var avoid: Array[String] = ["qishui", "qizi", "huishou", "paomian", "ganmao", "lazhu"]
	for c in station:
		avoid.append(WordData.strip_spaces(station[c].p))
	var pool: Array = WordData.SHELF_WORDS[cat].duplicate()
	pool.shuffle()
	var used: Array = used_words.get(cat, [])
	var fallback := {}
	for w in pool:
		var code := WordData.strip_spaces(w.p)
		var clash := false
		for a in avoid:
			if WordData.conflicts(code, a):
				clash = true
		if clash:
			continue
		if not used.has(w.t):
			used.append(w.t)
			used_words[cat] = used
			return w
		if fallback.is_empty():
			fallback = w
	if fallback.is_empty():
		fallback = pool[0]
	return fallback


func _tag_anchor(id: String) -> Vector2:
	if id == "qizi":
		return scr(feet() + Vector2(0, -big(tex_me).y - 6))
	if id.begins_with("shelf:"):
		return TAG_AT[id.substr(6)]
	return TAG_AT[id]


# ---------- 敲字 ----------
func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	if k.keycode == KEY_SPACE:
		_space()
	elif k.keycode == KEY_BACKSPACE:
		if phase == "play" and talk.is_empty() and buffer != "":
			buffer = buffer.substr(0, buffer.length() - 1)
	elif k.keycode == KEY_ESCAPE:
		buffer = ""
	elif k.keycode in GEST_KEYS:
		if phase == "play" and talk.is_empty():
			_gesture_key(k.keycode)
	elif k.keycode >= KEY_0 and k.keycode <= KEY_9:
		if phase == "play" and talk.is_empty():
			_math_key(k.keycode - KEY_0)
	elif k.unicode >= 97 and k.unicode <= 122:
		_key(char(k.unicode))
	elif k.unicode >= 65 and k.unicode <= 90:
		_key(char(k.unicode + 32))


# 聋哑小孩的手语：照他比的方向按方向键，按错了从头来
func _gesture_key(code: int) -> void:
	for k in kids:
		if k.story != "deaf" or k.understood or k.phase != "wait":
			continue
		if k.gest[k.gest_i] == code:
			k.gest_i += 1
			snd.key()
			if k.gest_i >= k.gest.size():
				k.understood = true
				snd.word_done(0)
				_float("看懂了！要%s" % cat_name(k.items[0].cat), Vector2(k.pos.x, kid_top(k) - 10), "gold")
				_sync()
		else:
			k.gest_i = 0
			k.gest_flash = 0.4
			snd.play("miss")
		return


# 奥数小孩：按数字键作答，答对才买；答错他再出一道
func _math_key(digit: int) -> void:
	for k in kids:
		if k.story != "math" or k.understood or k.phase != "wait":
			continue
		if digit == k.math_a + k.math_b:
			k.understood = true
			snd.word_done(0)
			_float("算对啦！明天来奶茶店看店！", Vector2(k.pos.x, kid_top(k) - 10), "gold")
			_sync()
		else:
			k.math_a = randi_range(2, 4)
			k.math_b = randi_range(1, 4)
			snd.play("miss")
			err_t = 0.28
			_float("不对，再出一道：%d+%d=?" % [k.math_a, k.math_b], Vector2(k.pos.x, kid_top(k) - 10), "bad")
		return


func _space() -> void:
	if phase == "card":
		phase = "play"
		snd.play("door")
		snd.set_music(true)
		_say("start", "姥姥", "今天白天中段会停电。店里一暗，就敲「蜡烛」点蜡烛，点上三支电就来了！", tex_grandma, "好嘞", "hao lei")
	elif phase == "result" and result_t > 2.4:
		if bot and not shot:
			return
		GameLedger.go_to_scene(NIGHT_SCENE)


func _key(ch: String) -> void:
	if phase != "play":
		return
	if not talk.is_empty():
		_talk_key(ch)
		return
	var cand := buffer + ch
	var hit := false
	var done_id := ""
	for id in targets:
		var tg: Dictionary = targets[id]
		if tg.disabled or not tg.code.begins_with(cand):
			continue
		hit = true
		if tg.code == cand:
			done_id = id
	if not hit:
		_miss(cand)
		return
	hits += 1
	buffer = cand
	snd.key()
	if done_id != "":
		_complete(done_id)


func _miss(cand: String) -> void:
	misses += 1
	snd.play("miss")
	err_t = 0.28
	for id in targets:
		var tg: Dictionary = targets[id]
		if tg.disabled and tg.code.begins_with(cand):
			full_flash = 0.4
			if why_cd <= 0.0:
				why_cd = 0.9
				_float(tg.why, Vector2(320, 306), "bad", false)
			break
	if combo >= 3:
		_float("连击断了（×%d）" % combo, Vector2(560, 300), "bad", false)
		snd.play("combo_break")
	combo = 0


# ---------- 姥姥说话 ----------
func _say(id: String, who: String, line: String, portrait: Texture2D, reply: String, pinyin: String, done: Callable = Callable()) -> void:
	var item := {"id": id, "who": who, "line": line, "portrait": portrait, "t": reply, "p": pinyin,
		"code": WordData.strip_spaces(pinyin), "typed": "", "done": done}
	if talk.is_empty():
		talk = item
		talk_age = 0.0
	else:
		talk_queue.append(item)


func _talk_key(ch: String) -> void:
	var code: String = talk.code
	var n: int = talk.typed.length()
	if code[n] != ch:
		snd.play("miss")
		err_t = 0.28
		return
	talk.typed += ch
	snd.key()
	if talk.typed == code:
		snd.word_done(0)
		var done: Callable = talk.done
		talk = {}
		if not talk_queue.is_empty():
			talk = talk_queue.pop_front()
			talk_age = 0.0
		if done.is_valid():
			done.call()


# ---------- 收摊 ----------
func _finish() -> void:
	phase = "result"
	talk = {}
	snd.set_music(false)
	snd.play("timeout")
	var money := sales + bottles_collected
	var stars := 0
	for s in STARS:
		if money >= s:
			stars += 1
	var share := int(round(sales * 0.2))
	var total := 30 + share + bottles_collected
	var acc := 1.0 if hits + misses == 0 else float(hits) / float(hits + misses)
	result = {"money": money, "stars": stars, "share": share, "total": total, "acc": acc,
		"stocked": stocked, "lit": 0, "sounded": false}
	GameLedger.cash_jiao += total
	GameLedger.current_day = 6
	GameLedger.last_day_summary = {
		"day": 6, "served": served, "missed": missed, "sales_jiao": sales, "wage_jiao": 30,
		"share_jiao": share, "stocked": stocked, "total_jiao": total,
		"accuracy": acc, "max_combo": max_combo, "stars": stars,
	}
	result_t = 0.0
	if bot and not shot:
		print("DAY6 money=%d stars=%d served=%d missed=%d sales=%d stocked=%d total=%d combo=%d acc=%.2f" % [
			money, stars, served, missed, sales, stocked, total, max_combo, acc])
		get_tree().quit()


func _result_tick(dt: float) -> void:
	result_t += dt
	for i in 3:
		if result_t >= 1.0 + i * 0.38 and result.lit <= i:
			result.lit = i + 1
			if i < result.stars:
				snd.star(i + 1)
	if result_t >= 1.0 + 3 * 0.38 + 0.1 and not result.sounded:
		result.sounded = true
		snd.result(result.stars)


# ---------- 飘字、弹一下、飞过去、冒烟 ----------
# pos 默认是老构图坐标（跟着人走的），底栏旁边那几句传 in_world=false 直接用屏幕坐标
func _float(text: String, pos: Vector2, kind: String, in_world := true) -> void:
	floats.append({"text": text, "pos": scr(pos) if in_world else pos, "kind": kind, "age": 0.0})


func _banner(text: String) -> void:
	banner = {"text": text, "age": 0.0}


func _puff(pos: Vector2, col: Color) -> void:
	puffs.append({"pos": pos, "col": col, "age": 0.0})


func _fx_tick(dt: float) -> void:
	for f in floats.duplicate():
		f.age += dt
		if f.age > 1.1:
			floats.erase(f)
	for g in ghosts.duplicate():
		g.age += dt
		if g.age > 0.4:
			ghosts.erase(g)
	for f in flies.duplicate():
		f.age += dt
		if f.age > 0.3:
			flies.erase(f)
	for p in puffs.duplicate():
		p.age += dt
		if p.age > 0.45:
			puffs.erase(p)
	if not banner.is_empty():
		banner.age += dt
		if banner.age > 2.2:
			banner = {}
	combo_pop = maxf(0.0, combo_pop - dt)
	grill_on = maxf(0.0, grill_on - dt)
	if phase == "play":
		if cat_active:
			cat_t -= dt
			if cat_t <= 0.0:
				cat_active = false
				sales = maxi(0, sales - 5)
				_float("花猫叼走一根烤肠 -5毛", CAT_AT + Vector2(0, -26), "bad")
				snd.play("leave")
		elif talk.is_empty():
			cat_next -= dt
			if cat_next <= 0.0 and t < DAY_LEN - 18.0 and t > 2.0:
				cat_active = true
				cat_t = 11.0
				cat_next = 38.0
				_banner("花猫溜进来了！快敲「赶猫」")
	err_t = maxf(0.0, err_t - dt)
	full_flash = maxf(0.0, full_flash - dt)
	why_cd -= dt
	var money := sales + bottles_collected
	if money_shown < money:
		money_shown = minf(money, money_shown + ceilf((money - money_shown) / 6.0))


# ============================================================
# 画：屋子（这一层整个过抖动）
func _load_layers() -> void:
	var f := FileAccess.open(ART + "分层/layers.json", FileAccess.READ)
	if f == null:
		push_error("分层/layers.json 读不到")
		return
	var data: Dictionary = JSON.parse_string(f.get_as_text())
	for d in data["layers"]:
		var raw: Array = d["bottom"]
		var b := PackedInt32Array()
		b.resize(raw.size())
		for i in raw.size():
			b[i] = int(raw[i])
		layers.append({"tex": load(ART + "分层/" + d["file"]), "wall": bool(d["wall"]),
			"name": String(d.get("name", "")), "bottom": b})


func _draw_world() -> void:
	var c := world
	_screen_space(c)
	c.draw_texture(tex_bg_room, Vector2.ZERO)             # 空屋子
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 墙挂类（货架/挂历/电话/灯泡…）永远在人后面
	_screen_space(c)
	for L in layers:
		if L.wall:
			c.draw_texture(L.tex, Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 地面道具 + 人：按屏幕脚的远近排；道具某列最低的不透明像素（前沿）比人脚更靠下 = 道具挡人
	var floor_layers: Array = []
	for L in layers:
		if not L.wall:
			floor_layers.append(L)
	var chars: Array = []
	chars.append({"me": true, "p": scr(pos)})
	for k in kids:
		chars.append({"k": k, "p": scr(k.pos)})
	chars.sort_custom(func(a, b): return a.p.y < b.p.y)
	var buckets: Array = []
	for i in floor_layers.size() + 1:
		buckets.append([])
	for ch in chars:
		var idx := floor_layers.size()
		var bx := int(round(ch.p.x))
		for i in floor_layers.size():
			if bx >= 0 and bx < 640:
				var by: int = floor_layers[i].bottom[bx]
				if by >= 0 and by > int(ch.p.y) + 2:
					idx = i
					break
		buckets[idx].append(ch)
	for i in floor_layers.size():
		for ch in buckets[i]:
			_draw_char(c, ch)
		_screen_space(c)
		c.draw_texture(floor_layers[i].tex, Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 烤肠机搁在柜台上，跟柜台一起画（压住柜台后面的人）
		if String(floor_layers[i].get("name", "")) == "counter":
			_draw_grill(c)
			_draw_noodle_station(c)
	if cat_active:
		_draw_cat(c)
	for ch in buckets[floor_layers.size()]:
		_draw_char(c, ch)
	# 筐上的空瓶
	var f := feet()
	var g := _gait(step_phase, 3.0, 0.035, 0.0)
	var bob: float = g.y
	var bi := 0
	for b in bottles:
		_draw_bottle(c, b.pos + Vector2((bi % 3) * 5.0, 0))
		bi += 1
	# 手上拿的
	if carry != "":
		var hand := Vector2(f.x - facing * 12.0, f.y + bob - 64.0)
		if carry == "bottles":
			for i in carry_n:
				_draw_bottle(c, hand + Vector2(i * 6 - (carry_n - 1) * 3, 10))
		else:
			_draw_item(c, carry, hand)
	for fl in flies:
		var u: float = fl.age / 0.3
		var p: Vector2 = fl.from.lerp(fl.to, u) + Vector2(0, -sin(u * PI) * 18.0)
		_draw_item(c, fl.cat, p)
	for pf in puffs:
		var u: float = pf.age / 0.45
		var col: Color = pf.col
		col.a *= 1.0 - u
		for i in 5:
			var a := i * TAU / 5.0
			c.draw_circle(pf.pos + Vector2(cos(a), sin(a) * 0.6) * (4.0 + u * 10.0), 2.5 * (1.0 - u) + 1.0, col)
	_screen_space(c)
	if blackout and phase == "play":
		var dark := clampf(0.72 - 0.18 * float(candles), 0.12, 0.72)
		c.draw_rect(Rect2(0, 0, 640, PANEL_Y), Color(0.02, 0.02, 0.08, dark))
		for i in candles:
			var cx := 240.0 + i * 70.0
			c.draw_circle(Vector2(cx, 200), 90.0, Color(1.0, 0.8, 0.4, 0.08))
	_draw_panel(c)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# world 整层缩了 2/3，底图、柜台、底栏这些按屏幕坐标画的先抵回去
func _screen_space(c: Node2D) -> void:
	c.draw_set_transform(-CAM_O / CAM_S, 0.0, Vector2.ONE / CAM_S)


func _draw_char(c: Node2D, ch: Dictionary) -> void:
	if ch.has("me"):
		_draw_me(c)
	else:
		_draw_kid(c, ch.k)


func _draw_me(c: Node2D) -> void:
	var f := feet()
	var tex := tex_me
	var bob := 0.0
	var rot := 0.0
	var sx := 1.0
	var sy := 1.0
	if walking and tex_me_walk.size() == 8:
		# 一步（STRIDE 像素）走半个循环，8 帧摊到两步上
		tex = tex_me_walk[int(step_phase * 4.0) % 8]
	else:
		var g := _gait(step_phase, 3.0, 0.035, 0.0)
		bob = g.y
		rot = g.rot
		sx = g.sx
		sy = g.sy
	var me := big(tex)
	c.draw_set_transform(Vector2(f.x, f.y + bob), rot * facing, Vector2(facing * sx, sy))
	_blit(c, tex, Vector2(-me.x / 2.0, -me.y))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_kid(c: Node2D, k: Dictionary) -> void:
	var tex: Texture2D = tex_kids[k.spr]
	var s := kid_scale(k)
	var p: Vector2 = k.pos
	var hop := 4.0 if k.happy and k.phase == "out" else 2.5
	var g := _gait(k.step, hop, 0.06, real_t * 2.4 + k.id)
	var y_off: float = g.y
	var x_off := 0.0
	var mod := Color(1, 1, 1, k.alpha)
	var frac: float = k.pat / k.pat_max
	var angry: bool = k.phase == "wait" and frac < 0.3
	if angry:
		mod = Color(1.0, 0.72, 0.68, k.alpha)
		x_off = sin(real_t * 40.0) * 0.8
	# 影子（脚抬起来影子缩一点）
	c.draw_set_transform(p, 0.0, Vector2(1, 0.35))
	c.draw_circle(Vector2.ZERO, 12.0 * s * (1.0 + y_off * 0.03), Color(0, 0, 0, 0.28 * k.alpha))
	c.draw_set_transform(p + Vector2(x_off, y_off), g.rot * k.face, Vector2(s * k.face * g.sx, s * g.sy))
	var ts := big(tex)
	_blit(c, tex, Vector2(-ts.x / 2.0, -ts.y), mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var top := kid_top(k)
	if angry:
		c.draw_string_outline(f_hei_b, Vector2(p.x + 10, top + 8), "井", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(1, 1, 1, k.alpha))
		c.draw_string(f_hei_b, Vector2(p.x + 10, top + 8), "井", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.1, 0.1, k.alpha))
	if k.happy and k.phase == "out":
		var ny := top - 4 - absf(sin(real_t * 5.0)) * 4.0
		c.draw_string_outline(f_hei_b, Vector2(p.x + 8, ny), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color(0, 0, 0, 0.6 * k.alpha))
		c.draw_string(f_hei_b, Vector2(p.x + 8, ny), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.4, k.alpha))
	if k.phase == "drink" and k.story != "martian":
		_draw_bottle(c, Vector2(p.x - 9, top + 52))
	if k.phase == "linger" and k.linger_t > 0.6:
		var cp := Vector2(p.x - 14, top + 44)
		if k.card:
			c.draw_rect(Rect2(cp - Vector2(1, 9), Vector2(10, 14)), Color("#f3e2b0"))
			c.draw_rect(Rect2(cp - Vector2(1, 9), Vector2(10, 14)), Color("#8a2a1a"), false, 1.0)
			c.draw_rect(Rect2(cp + Vector2(1, -7), Vector2(6, 6)), Color("#3a4a6a"))
		else:
			_draw_item(c, "gan", cp)


func _draw_item(c: Node2D, cat: String, p: Vector2) -> void:
	if cat == "soda" or cat == "soda_open":
		_draw_bottle(c, p + Vector2(0, 10))
		return
	if cat == "noodle":
		var nr := Rect2(p - Vector2(5, 6), Vector2(10, 12))
		c.draw_rect(nr, Color("#f2ead8"))
		c.draw_rect(Rect2(nr.position, Vector2(10, 3)), Color("#e8a040"))
		c.draw_rect(nr, Color("#7a3a1a"), false, 1.0)
		return
	if cat == "sausage":
		var sr := Rect2(p - Vector2(3, 7), Vector2(6, 14))
		c.draw_rect(sr, Color("#c8452e"))
		c.draw_rect(Rect2(sr.position, Vector2(6, 2)), Color("#e88a6a"))
		c.draw_rect(sr, Color("#7a1e14"), false, 1.0)
		return
	var col: Color = PACK_COL.get(cat, Color.WHITE)
	var r := Rect2(p - Vector2(4, 6), Vector2(8, 11))
	c.draw_rect(r, col)
	c.draw_rect(Rect2(r.position + Vector2(1, 3), Vector2(6, 2)), Color(1, 1, 1, 0.75))
	c.draw_rect(r, col.darkened(0.55), false, 1.0)


# 柜台上的烤肠机（老构图坐标，跟柜台一起画）
func _draw_grill(c: Node2D) -> void:
	var base := GRILL_AT
	var w := 56.0
	var h := 34.0
	var r := Rect2(base.x - w / 2.0, base.y - h, w, h)
	c.draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size), Color(0, 0, 0, 0.35))
	c.draw_rect(r, Color("#4a3a2a"))
	c.draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size - Vector2(4, 4)), Color("#b8b0a2"))
	# 加热滚筒和一排烤肠
	c.draw_rect(Rect2(r.position + Vector2(3.0, 2.0), Vector2(w - 6.0, 10.0)), Color("#3a2218"))
	for i in 6:
		var sx: float = r.position.x + 5.0 + i * 8.0
		c.draw_rect(Rect2(sx, r.position.y + 7.0, 7.0, 3.0), Color("#5a3020"))
		c.draw_rect(Rect2(sx, r.position.y + 6.0, 7.0, 2.5), Color("#c8452e"))
		c.draw_rect(Rect2(sx, r.position.y + 6.0, 7.0, 1.0), Color("#e88a6a"))
	c.draw_rect(Rect2(r.position.x + 5.0, r.position.y + 16.0, w - 10.0, 6.0), Color("#6a6258"))
	c.draw_rect(Rect2(r.position.x + 7.0, r.position.y + 18.0, 10.0, 2.0), Color("#2a2a2a"))
	var on := 0.5 + 0.5 * sin(real_t * 3.0)
	c.draw_circle(Vector2(r.position.x + w - 9.0, r.position.y + 6.0), 2.0,
		Color(1.0, 0.35, 0.15, 0.55 + 0.45 * on))
	if grill_on > 0.0:
		var a := clampf(grill_on / 1.2, 0.0, 1.0)
		for i in 3:
			var px: float = r.position.x + 12.0 + i * 14.0
			var py: float = r.position.y - 4.0 - fmod(real_t * 18.0 + i * 7.0, 14.0)
			c.draw_circle(Vector2(px, py), 2.0, Color(1, 1, 1, 0.35 * a))


# 柜台上的暖壶和泡面碗
func _draw_noodle_station(c: Node2D) -> void:
	var b := NOODLE_AT
	c.draw_rect(Rect2(b.x - 16, b.y - 28, 14, 28), Color("#c8402a"))
	c.draw_rect(Rect2(b.x - 14, b.y - 33, 10, 6), Color("#e0b880"))
	c.draw_rect(Rect2(b.x - 16, b.y - 28, 14, 28), Color("#5a1a10"), false, 1.0)
	c.draw_rect(Rect2(b.x - 13, b.y - 22, 8, 2), Color("#f0d8a0"))
	for i in 3:
		c.draw_rect(Rect2(b.x + 2, b.y - 8 - i * 6, 18, 6), Color("#f2ead8"))
		c.draw_rect(Rect2(b.x + 2, b.y - 8 - i * 6, 18, 6), Color("#7a5a3a"), false, 1.0)
	c.draw_rect(Rect2(b.x + 2, b.y - 22, 18, 3), Color("#e8a040"))


# 花猫：蹲在地上偷吃
func _draw_cat(c: Node2D) -> void:
	var p := CAT_AT
	var bob := absf(sin(real_t * 5.0)) * 1.5
	var col := Color("#d8863a")
	c.draw_rect(Rect2(p.x - 6, p.y + 6, 24, 5), Color(0, 0, 0, 0.22))
	c.draw_set_transform(Vector2(p.x, p.y - bob), 0.0, Vector2.ONE)
	c.draw_rect(Rect2(-11, -13, 20, 11), col)          # 身子
	c.draw_rect(Rect2(-12, -24, 11, 11), col)          # 头
	c.draw_rect(Rect2(-12, -28, 4, 5), col)            # 耳朵
	c.draw_rect(Rect2(-6, -28, 4, 5), col)
	c.draw_rect(Rect2(-10, -20, 2, 2), Color("#2a1a0e"))
	c.draw_rect(Rect2(-5, -20, 2, 2), Color("#2a1a0e"))
	c.draw_rect(Rect2(9, -12, 9, 3), col)              # 尾巴
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bottle(c: Node2D, bottom: Vector2) -> void:
	var bs := big(tex_bottle)
	_blit(c, tex_bottle, bottom - Vector2(bs.x / 2.0, bs.y))


func _draw_panel(c: Node2D) -> void:
	var y := PANEL_Y
	c.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(640, y), Vector2(640, 360), Vector2(0, 360)]),
		PackedColorArray([Color("#5a3018"), Color("#5a3018"), Color("#2e160a"), Color("#2e160a")]))
	var x := 9.0
	while x < 640.0:
		c.draw_line(Vector2(x, y), Vector2(x, 360), Color(0, 0, 0, 0.25), 1.0)
		x += 18.0
	c.draw_rect(Rect2(0, y, 640, 2), Color("#9a6a32"))
	c.draw_rect(Rect2(0, y + 2, 640, 1), Color("#1a0a04"))


# ============================================================
# 画：挂着的字和小孩头上的单子（不过抖动，字要清楚）
func _draw_tags() -> void:
	var c := tags
	if phase != "play":
		return
	# 先画货架上的备货字，再画小孩头上的单子：小孩的单子压在上头，别被货架字遮住
	var ids := targets.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return _tag_anchor(a).y < _tag_anchor(b).y)
	for id in ids:
		_draw_station_tag(c, id, targets[id])
	for k in kids:
		if k.phase == "wait":
			if k.story == "deaf" and not k.understood:
				_draw_gesture(c, k)
			elif k.story == "math" and not k.understood:
				_draw_math_tag(c, k)
			else:
				_draw_kid_tag(c, k)


func _station_layout(text: String, pinyin: String, han: int, py: int, fh: Font, fp: Font) -> Array:
	var syl := pinyin.split(" ")
	var cols: Array = []
	var w := 0.0
	var n := mini(text.length(), syl.size())
	for i in n:
		var cw := maxf(fh.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, han).x,
			fp.get_string_size(syl[i], HORIZONTAL_ALIGNMENT_LEFT, -1, py).x)
		cols.append({"ch": text[i], "py": syl[i], "w": cw})
		w += cw + 2.0
	return [cols, w - 2.0]


func _draw_station_tag(c: Node2D, id: String, tg: Dictionary) -> void:
	var anchor := _tag_anchor(id)
	var lay := _station_layout(tg.t, tg.p, 12, 8, f_hei, f_mono)
	var cols: Array = lay[0]
	var inner: float = lay[1]
	var what: String = tg.what + ("·" + tg.why if tg.disabled else "")
	var ww := f_hei_b.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var w := maxf(inner, ww) + 8.0
	var h := 37.0
	var r := Rect2(anchor.x - w / 2.0, anchor.y - 5.0 - h, w, h)
	var a := 0.38 if tg.disabled else 1.0
	var bg := C_PAPER
	var urgent := false
	if id.begins_with("shelf:") or id == "soda":
		var cat := "soda" if id == "soda" else id.substr(6)
		var nk := _neediest(cat)
		urgent = not nk.is_empty() and nk.pat / nk.pat_max < 0.3
	if urgent and fmod(real_t, 0.5) < 0.25:
		bg = Color("#ffe0b0")
	if id == "qizi":
		bg = Color("#fff6c8")
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.5 * a))
	c.draw_rect(r, Color(bg, a))
	c.draw_rect(r, Color(C_INK, a), false, 1.5)
	var tip := PackedVector2Array([Vector2(anchor.x - 4, r.end.y), Vector2(anchor.x + 4, r.end.y), Vector2(anchor.x, anchor.y)])
	c.draw_colored_polygon(tip, Color(C_INK, a))
	c.draw_string(f_hei_b, Vector2(r.position.x + 4, r.position.y + 10), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(C_RED, a))
	var typed := 0
	if not tg.disabled and buffer != "" and String(tg.code).begins_with(buffer):
		typed = buffer.length()
	var x := anchor.x - inner / 2.0
	var done_letters := 0
	for col in cols:
		var sy: String = col.py
		var cw: float = col.w
		var full := typed >= done_letters + sy.length()
		var hc := C_RED if full else Color("#2a1a0e")
		var hw := f_hei.get_string_size(col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		c.draw_string(f_hei, Vector2(x + (cw - hw) / 2.0, r.position.y + 23), col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(hc, a))
		var pw := f_mono.get_string_size(sy, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var lx := x + (cw - pw) / 2.0
		for i in sy.length():
			var lc := C_RED if done_letters + i < typed else C_GREY
			c.draw_string(f_mono_b if done_letters + i < typed else f_mono, Vector2(lx, r.position.y + 33), sy[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(lc, a))
			lx += pw / sy.length()
		done_letters += sy.length()
		x += cw + 2.0


# 聋哑小孩还没看懂时，头上挂着他比的三下方向
func _draw_gesture(c: Node2D, k: Dictionary) -> void:
	var head := scr(Vector2(k.pos.x, kid_top(k)))
	var n: int = k.gest.size()
	var pw := 16.0 * n + 8.0 * (n - 1) + 12.0
	var h := 26.0
	var bottom := head.y - 4.0 - float(k.slot % 2) * 15.0
	var r := Rect2(head.x - pw / 2.0, bottom - h, pw, h)
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.5))
	c.draw_rect(r, Color("#fffaf0"))
	c.draw_rect(r, C_INK, false, 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y - 1), Vector2(head.x + 3, r.end.y - 1), Vector2(head.x, r.end.y + 4)]), Color("#fffaf0"))
	c.draw_polyline(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x, r.end.y + 4), Vector2(head.x + 3, r.end.y)]), C_INK, 1.0)
	var flash: bool = k.gest_flash > 0.0 and fmod(real_t, 0.12) < 0.06
	for i in n:
		var bx: float = r.position.x + 6.0 + i * 24.0
		var br := Rect2(bx, r.position.y + 4.0, 16.0, 16.0)
		var done: bool = i < k.gest_i
		var col := C_GREEN if done else Color("#2a1a0e")
		var bg := Color("#d8f0d0") if done else Color("#f0e6cc")
		if i == k.gest_i:
			bg = Color("#fff2b0")
		if flash:
			bg = Color("#ffb0a0")
		c.draw_rect(br, bg)
		c.draw_rect(br, col if done else C_INK, false, 1.0)
		_draw_arrow(c, br.get_center(), k.gest[i], col)
	var frac := clampf(k.pat / k.pat_max, 0.0, 1.0)
	var bc := Color("#3a9a4a") if frac >= 0.6 else (Color("#d8a020") if frac >= 0.3 else Color("#d83a2a"))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, pw - 8, 3.0), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, (pw - 8) * frac, 3.0), bc)


# 奥数小孩头上的题：a + b = ?
func _draw_math_tag(c: Node2D, k: Dictionary) -> void:
	var head := scr(Vector2(k.pos.x, kid_top(k)))
	var txt := "%d + %d = ?" % [k.math_a, k.math_b]
	var w := 80.0
	var h := 32.0
	var bottom := head.y - 4.0 - float(k.slot % 2) * 15.0
	var r := Rect2(head.x - w / 2.0, bottom - h, w, h)
	c.draw_rect(Rect2(r.position + Vector2(1.5, 1.5), r.size), Color(0, 0, 0, 0.5))
	c.draw_rect(r, Color("#fff6d8"))
	c.draw_rect(r, C_INK, false, 1.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y - 1), Vector2(head.x + 3, r.end.y - 1), Vector2(head.x, r.end.y + 4)]), Color("#fff6d8"))
	c.draw_polyline(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x, r.end.y + 4), Vector2(head.x + 3, r.end.y)]), C_INK, 1.0)
	c.draw_string(f_hei_b, Vector2(r.position.x + 5, r.position.y + 11), "奥数", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, C_RED)
	c.draw_string(f_hei_b, Vector2(r.position.x + 5, r.position.y + 26), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#2a1a0e"))
	var frac := clampf(k.pat / k.pat_max, 0.0, 1.0)
	var bc := Color("#3a9a4a") if frac >= 0.6 else (Color("#d8a020") if frac >= 0.3 else Color("#d83a2a"))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, w - 8, 3.0), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 4.5, (w - 8) * frac, 3.0), bc)


func _draw_arrow(c: Node2D, center: Vector2, code: int, col: Color) -> void:
	var s := 4.2
	match code:
		KEY_UP:
			c.draw_line(center + Vector2(0, s), center + Vector2(0, -s), col, 2.0)
			c.draw_line(center + Vector2(0, -s), center + Vector2(-s * 0.8, -s * 0.2), col, 2.0)
			c.draw_line(center + Vector2(0, -s), center + Vector2(s * 0.8, -s * 0.2), col, 2.0)
		KEY_DOWN:
			c.draw_line(center + Vector2(0, -s), center + Vector2(0, s), col, 2.0)
			c.draw_line(center + Vector2(0, s), center + Vector2(-s * 0.8, s * 0.2), col, 2.0)
			c.draw_line(center + Vector2(0, s), center + Vector2(s * 0.8, s * 0.2), col, 2.0)
		KEY_LEFT:
			c.draw_line(center + Vector2(s, 0), center + Vector2(-s, 0), col, 2.0)
			c.draw_line(center + Vector2(-s, 0), center + Vector2(-s * 0.2, -s * 0.8), col, 2.0)
			c.draw_line(center + Vector2(-s, 0), center + Vector2(-s * 0.2, s * 0.8), col, 2.0)
		KEY_RIGHT:
			c.draw_line(center + Vector2(-s, 0), center + Vector2(s, 0), col, 2.0)
			c.draw_line(center + Vector2(s, 0), center + Vector2(s * 0.2, -s * 0.8), col, 2.0)
			c.draw_line(center + Vector2(s, 0), center + Vector2(s * 0.2, s * 0.8), col, 2.0)


func _draw_kid_tag(c: Node2D, k: Dictionary) -> void:
	var parts: Array = []
	for it in k.items:
		var label: String = cat_name(it.cat)
		if k.story == "foreign":
			label = String(k.en)
		elif k.story == "martian":
			label = WordData.MARTIAN_MAP[it.cat]
		if it.state == "fetch":
			label += "…"
		parts.append({"text": label, "state": it.state})
	var w := 0.0
	for p in parts:
		p.w = f_hei.get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		w += p.w + 5.0
	w = w - 5.0 + 10.0
	var h := 20.0
	var head := scr(Vector2(k.pos.x, kid_top(k)))
	var bottom := head.y - 4.0 - float(k.slot % 2) * 15.0
	var r := Rect2(head.x - w / 2.0, bottom - h, w, h)
	sb_kid.draw(c.get_canvas_item(), r)
	c.draw_colored_polygon(PackedVector2Array([Vector2(head.x - 3, r.end.y - 1), Vector2(head.x + 3, r.end.y - 1), Vector2(head.x, r.end.y + 4)]), Color("#fffaf0"))
	c.draw_polyline(PackedVector2Array([Vector2(head.x - 3, r.end.y), Vector2(head.x, r.end.y + 4), Vector2(head.x + 3, r.end.y)]), C_INK, 1.0)
	var x := r.position.x + 5.0
	for p in parts:
		var col := C_GREEN if p.state == "done" else (Color("#7a2a90") if k.story == "martian" else Color("#2a1a0e"))
		c.draw_string(f_hei, Vector2(x, r.position.y + 12), p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
		if p.state == "done":
			c.draw_line(Vector2(x, r.position.y + 8), Vector2(x + p.w, r.position.y + 8), C_GREEN, 1.0)
		x += p.w + 5.0
	var frac := clampf(k.pat / k.pat_max, 0.0, 1.0)
	var bc := Color("#3a9a4a") if frac >= 0.6 else (Color("#d8a020") if frac >= 0.3 else Color("#d83a2a"))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 5.5, w - 8, 3.5), Color(0, 0, 0, 0.18))
	c.draw_rect(Rect2(r.position.x + 4, r.end.y - 5.5, (w - 8) * frac, 3.5), bc)


# ============================================================
# 画：底下一条（日子/手上/敲的字/进账/连击）、飘字、弹一下
func _draw_hud() -> void:
	var c := hud
	if phase == "card":
		return
	var y := PANEL_Y
	# 左：日子和钟
	_box(c, Rect2(6, y + 3, 144, 32))
	c.draw_string(f_kai, Vector2(11, y + 16), "8月7日", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_GOLD)
	c.draw_string(f_hei, Vector2(60, y + 15), wave, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e8c890"))
	var mins := 10 + int(floor(minf(t, DAY_LEN) / DAY_LEN * 50.0))
	c.draw_string(f_mono_b, Vector2(112, y + 16), "%d:%02d" % [11 + mins / 60, mins % 60], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_CREAM)
	c.draw_dashed_line(Vector2(11, y + 27), Vector2(145, y + 27), Color(1, 1, 1, 0.2), 2.0, 3.0)
	c.draw_line(Vector2(11, y + 27), Vector2(11 + 134 * clampf(t / DAY_LEN, 0, 1), y + 27), C_GOLD, 2.0)
	# 中：手上的事
	c.draw_string(f_hei_b, Vector2(158, y + 13), "手上", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e8c890"))
	for i in HANDS:
		var r := Rect2(182 + i * 62, y + 2, 58, 14)
		var bg := Color(0, 0, 0, 0.35)
		if full_flash > 0.0 and tasks.size() >= HANDS:
			bg = Color(0.75, 0.12, 0.1, 0.8)
		elif i == 0 and not tasks.is_empty():
			bg = Color("#8a3a1a")
		c.draw_rect(r, bg)
		c.draw_rect(r, C_GOLD if i == 0 and not tasks.is_empty() else Color("#7a4a22"), false, 1.0)
		var label := "·"
		if i < tasks.size():
			label = tasks[i].label
			if i == 0 and tasks[0].steps[0].get("wait", false):
				label += "·等起子"
		c.draw_string(f_hei, Vector2(r.position.x, r.position.y + 11), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 9, C_CREAM if i < tasks.size() else Color(1, 1, 1, 0.3))
	# 中：正在敲的
	var shown := buffer if buffer != "" else ("_" if fmod(real_t, 1.0) < 0.5 else " ")
	var tw := maxf(70.0, f_mono_b.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 20.0)
	var shake := sin(real_t * 70.0) * 2.0 if err_t > 0.0 else 0.0
	var tr := Rect2(320 - tw / 2.0 + shake, y + 19, tw, 15)
	c.draw_rect(tr, Color(0.55, 0.08, 0.06, 0.9) if err_t > 0.0 else Color(20 / 255.0, 10 / 255.0, 4 / 255.0, 0.8))
	c.draw_rect(tr, Color("#8a5a2a"), false, 1.0)
	c.draw_string(f_mono_b, Vector2(tr.position.x, tr.position.y + 12), shown, HORIZONTAL_ALIGNMENT_CENTER, tw, 12, C_GOLD)
	# 右：进账和星
	_box(c, Rect2(490, y + 3, 144, 32))
	c.draw_string(f_hei, Vector2(495, y + 15), "进账", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#e8c890"))
	c.draw_string(f_mono_b, Vector2(520, y + 16), yuan(int(money_shown)), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_GOLD)
	var bar := Rect2(495, y + 24, 134, 5)
	var top_money := STARS[2] * 1.15
	c.draw_rect(bar, Color(0, 0, 0, 0.45))
	c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(money_shown / top_money, 0, 1), bar.size.y)), Color("#e0a030"))
	for s in STARS:
		var sx := bar.position.x + bar.size.x * s / top_money
		var lit := money_shown >= s
		c.draw_string_outline(f_hei_b, Vector2(sx - 5, y + 31), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 2, Color(0, 0, 0, 0.7))
		c.draw_string(f_hei_b, Vector2(sx - 5, y + 31), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, C_GOLD if lit else Color(0.45, 0.4, 0.35))
	# 连击
	if combo >= 2 and phase == "play":
		var cs := 1.0 + combo_pop / 0.2 * 0.3
		var txt := "连击 ×%d" % combo
		c.draw_set_transform(Vector2(630, 314), 0.0, Vector2(cs, cs))
		var cw := f_hei_b.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		c.draw_string_outline(f_hei_b, Vector2(-cw, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		c.draw_string(f_hei_b, Vector2(-cw, 0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, C_GOLD)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 敲完弹一下
	for g in ghosts:
		var u: float = g.age / 0.4
		var gs := 1.0 + 0.25 * u
		var gw := f_hei_b.get_string_size(g.t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 10.0
		var gp: Vector2 = g.pos + Vector2(0, -22 - 1.25 * 30.0 * u)
		c.draw_set_transform(gp, 0.0, Vector2(gs, gs))
		var gr := Rect2(-gw / 2.0, -10, gw, 18)
		c.draw_rect(gr, Color(1, 0.965, 0.784, 1.0 - u))
		c.draw_rect(gr, Color(C_GOLD, 1.0 - u), false, 1.5)
		c.draw_string(f_hei_b, Vector2(-gw / 2.0, 4), g.t, HORIZONTAL_ALIGNMENT_CENTER, gw, 12, Color(C_RED, 1.0 - u))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 飘字
	for f in floats:
		var u: float = f.age / 1.1
		var size := 11 if f.kind == "small" else 15
		var col := C_GOLD
		if f.kind == "bad":
			col = C_BAD
		elif f.kind == "small":
			col = C_CREAM
		col.a = 1.0 - u * u
		var fp: Vector2 = f.pos + Vector2(0, -2.6 * size * u)
		var fw := f_hei_b.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		fp.x = clampf(fp.x, fw / 2.0 + 4, 636 - fw / 2.0)
		c.draw_string_outline(f_hei_b, fp - Vector2(fw / 2.0, 0), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(0, 0, 0, col.a * 0.85))
		c.draw_string(f_hei_b, fp - Vector2(fw / 2.0, 0), f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	# 上课/下课/放学
	if not banner.is_empty():
		var u: float = banner.age / 2.2
		var ba := clampf(minf(banner.age / 0.2, (2.2 - banner.age) / 0.4), 0.0, 1.0)
		var bw := f_kai.get_string_size(banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
		var br := Rect2(320 - bw / 2.0, 30 - u * 4.0, bw, 30)
		c.draw_rect(br, Color(0.1, 0.05, 0.02, 0.75 * ba))
		c.draw_rect(br, Color(C_GOLD, ba), false, 1.0)
		c.draw_string(f_kai, Vector2(br.position.x, br.position.y + 22), banner.text, HORIZONTAL_ALIGNMENT_CENTER, bw, 20, Color(C_GOLD, ba))


func _box(c: Node2D, r: Rect2) -> void:
	c.draw_rect(r, Color(0, 0, 0, 0.35))
	c.draw_rect(r, Color("#7a4a22"), false, 1.0)


# ============================================================
# 画：开门牌 / 说话 / 收摊卡
func _draw_over() -> void:
	var c := over
	if phase == "card":
		_draw_day_card(c)
	elif phase == "result":
		_draw_result(c)
	elif not talk.is_empty():
		_draw_talk(c)


func _frame(c: Node2D, r: Rect2) -> void:
	c.draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.03, 0.02, 0.55))
	c.draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.5))
	c.draw_rect(r, Color("#f3e6c4"))
	c.draw_rect(r, C_INK, false, 2.0)
	c.draw_rect(r.grow(-4), Color("#b08850"), false, 1.0)


func _draw_day_card(c: Node2D) -> void:
	var r := Rect2(90, 34, 460, 292)
	_frame(c, r)
	var x := r.position.x + 24
	var w := r.size.x - 48
	c.draw_string(f_kai, Vector2(r.position.x, r.position.y + 40), "第6天 · 停电", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, C_INK)
	c.draw_string(f_hei, Vector2(r.position.x, r.position.y + 62), "8月7日 星期四 · 上午 · 姥姥的小卖部", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color("#7a5a3a"))
	c.draw_line(Vector2(x, r.position.y + 72), Vector2(x + w, r.position.y + 72), Color("#c8a878"), 1.0)
	c.draw_multiline_string(f_kai, Vector2(x, r.position.y + 94), "姥姥说：今天白天要停电，店里一暗就点蜡烛。", HORIZONTAL_ALIGNMENT_LEFT, w, 14, -1, Color("#7a5a8a"))
	var lines := [
		"货架上的字照样敲，备好的货小孩来了自己拿",
		"有人要泡面就敲「泡面」，花猫来了敲「赶猫」",
		"白天中段停电：画面一暗，敲「蜡烛」点一支",
		"点上 3 支蜡烛电就来了；撑过这一阵就照常卖",
		"奥数、聋哑、老外小孩照旧，明天就是开幕式",
	]
	var yy := r.position.y + 126
	for l in lines:
		c.draw_string(f_hei_b, Vector2(x, yy), "·", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, C_RED)
		c.draw_multiline_string(f_hei, Vector2(x + 10, yy), l, HORIZONTAL_ALIGNMENT_LEFT, w - 10, 12, -1, Color("#3a2414"))
		yy += 32 if f_hei.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > w - 10 else 20
	c.draw_string(f_hei, Vector2(x, yy + 6), "进账到 %s / %s / %s 各亮一颗 ★" % [yuan(STARS[0]), yuan(STARS[1]), yuan(STARS[2])], HORIZONTAL_ALIGNMENT_LEFT, w, 11, Color("#8a5a2a"))
	c.draw_string(f_hei, Vector2(r.position.x, r.end.y - 38), "敲拼音。敲错不用删，接着敲对的就行；退格删一个，Esc 全清", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color("#7a6a50"))
	if fmod(real_t, 1.0) < 0.65:
		c.draw_string(f_hei_b, Vector2(r.position.x, r.end.y - 16), "按 空格 开门", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, C_RED)


func _draw_talk(c: Node2D) -> void:
	var top := 360.0 * 0.45
	c.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(640, top), Vector2(640, 360), Vector2(0, 360)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.04, 0.02, 0.01, 0.92), Color(0.04, 0.02, 0.01, 0.92)]))
	var pt: Texture2D = talk.portrait
	var slide := clampf(talk_age / 0.2, 0.0, 1.0)
	c.draw_texture(pt, Vector2(8 - (1.0 - slide) * 30.0, 360 - pt.get_height()), Color(1, 1, 1, slide))
	var x := 200.0
	c.draw_string(f_hei_b, Vector2(x, 248), talk.who, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, C_TEAL)
	c.draw_multiline_string(f_hei_b, Vector2(x, 274), talk.line, HORIZONTAL_ALIGNMENT_LEFT, 420, 17, -1, C_CREAM)
	# 回话框
	var lay := _station_layout(talk.t, talk.p, 20, 11, f_hei_b, f_mono)
	var cols: Array = lay[0]
	var inner: float = lay[1]
	var w := inner + 60.0
	var r := Rect2(620 - w, 314, w, 40)
	c.draw_rect(r, Color("#f4ead0"))
	c.draw_rect(r, C_GOLD, false, 2.0)
	c.draw_string(f_hei, Vector2(r.position.x + 6, r.position.y + 14), "回：", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8a6a4a"))
	var typed: int = talk.typed.length()
	var xx := r.position.x + 40
	var n := 0
	for col in cols:
		var sy: String = col.py
		var cw: float = col.w
		var full := typed >= n + sy.length()
		var hw := f_hei_b.get_string_size(col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		c.draw_string(f_hei_b, Vector2(xx + (cw - hw) / 2.0, r.position.y + 22), col.ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, C_RED if full else Color("#2a1a0e"))
		var pw := f_mono.get_string_size(sy, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var lx := xx + (cw - pw) / 2.0
		for i in sy.length():
			c.draw_string(f_mono_b, Vector2(lx, r.position.y + 35), sy[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, C_RED if n + i < typed else C_GREY)
			lx += pw / sy.length()
		n += sy.length()
		xx += cw + 2.0
	if err_t > 0.0:
		c.draw_rect(r.grow(1), Color(0.85, 0.1, 0.1, err_t / 0.28), false, 2.0)


func _draw_result(c: Node2D) -> void:
	var r := Rect2(110, 40, 420, 280)
	_frame(c, r)
	c.draw_string(f_kai, Vector2(r.position.x, r.position.y + 38), "8月7日 · 收摊了", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 23, C_INK)
	for i in 3:
		var sx := 320.0 + (i - 1) * 46.0
		var lit: bool = result.lit > i and i < result.stars
		var pop := 1.0
		if result.lit > i:
			pop = 1.0 + 0.4 * maxf(0.0, 1.0 - (result_t - 1.0 - i * 0.38) / 0.25)
		c.draw_set_transform(Vector2(sx, r.position.y + 78), 0.0, Vector2(pop, pop))
		c.draw_string_outline(f_hei_b, Vector2(-15, 12), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, 3, C_INK)
		c.draw_string(f_hei_b, Vector2(-15, 12), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, C_GOLD if lit else Color("#c8b898"))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var u := clampf(result_t / 0.9, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - u, 3.0)
	c.draw_string(f_hei_b, Vector2(r.position.x, r.position.y + 124), "今天进账 " + yuan(int(round(result.money * e))), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, C_RED)
	var stats := [
		["接待了", "%d 个" % served], ["等急走了", "%d 个" % missed], ["最长连击", "×%d" % max_combo],
		["准确率", "%d%%" % int(round(result.acc * 100.0))], ["卖了", yuan(sales)], ["备了货", "%d 件" % int(result.stocked)],
	]
	for i in stats.size():
		var col := i % 3
		var row := i / 3
		var sx := r.position.x + 30 + col * 125.0
		var sy := r.position.y + 152 + row * 36.0
		c.draw_string(f_hei, Vector2(sx, sy), stats[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#8a6a4a"))
		c.draw_string(f_hei_b, Vector2(sx, sy + 17), stats[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#3a2414"))
	c.draw_line(Vector2(r.position.x + 24, r.position.y + 226), Vector2(r.end.x - 24, r.position.y + 226), Color("#c8a878"), 1.0)
	c.draw_string(f_hei_b, Vector2(r.position.x, r.position.y + 246), "存钱罐 +%s（工钱 3元 + 卖的两成）" % yuan(result.total), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, C_INK)
	if result_t > 2.4 and fmod(real_t, 1.0) < 0.65:
		c.draw_string(f_hei_b, Vector2(r.position.x, r.end.y - 12), "按 空格 收摊回家", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, C_RED)


# ============================================================
# 自动敲（--bot / --shot）：大约一秒四个字母，挑最急的
func _bot_tick(dt: float) -> void:
	bot_cd -= dt
	if bot_cd > 0.0:
		return
	bot_cd = bot_gap
	if phase == "card":
		if real_t > 1.6:
			_space()
		return
	if phase == "result":
		if shot and result_t > 3.5:
			get_tree().quit()
		return
	if not talk.is_empty():
		if talk_age > 1.2:
			_key(talk.code[talk.typed.length()])
		return
	# 聋哑小孩的手势：跟着按方向键
	for k in kids:
		if k.story == "deaf" and not k.understood and k.phase == "wait":
			_gesture_key(k.gest[k.gest_i])
			return
	for k in kids:
		if k.story == "math" and not k.understood and k.phase == "wait":
			_math_key(k.math_a + k.math_b)
			return
	var goal := ""
	if targets.has("lazhu") and not targets.lazhu.disabled:
		goal = "lazhu"
	if goal == "" and targets.has("ganmao") and not targets.ganmao.disabled:
		goal = "ganmao"
	if goal == "" and targets.has("kaochang") and not targets.kaochang.disabled and not _neediest("sausage").is_empty():
		goal = "kaochang"
	if goal == "" and targets.has("paomian") and not targets.paomian.disabled and not _neediest("noodle").is_empty():
		goal = "paomian"
	if goal == "":
		var best := -1.0
		for id in targets:
			if not id.begins_with("shelf:") or targets[id].disabled:
				continue
			var cat: String = id.substr(6)
			var score := float(stock_cap(cat) - stock_of(cat))
			for k in kids:
				if k.phase != "wait" or not k.understood:
					continue
				for it in k.items:
					if it.cat == cat and it.state == "want":
						score += 20.0 + (1.0 - k.pat / k.pat_max) * 10.0
			if score > best:
				best = score
				goal = id
	if goal == "":
		return
	var code: String = targets[goal].code
	if not code.begins_with(buffer):
		buffer = ""
	_key(code[buffer.length()])


func _shot_check() -> void:
	# --film：开门后头几秒每隔几帧拍一张，看走路
	if "--film" in OS.get_cmdline_user_args() and phase == "play" and t > 0.8 and t < 4.0 and Engine.get_frames_drawn() % 3 == 0:
		_snap("film_%04d" % Engine.get_frames_drawn())
	var want := ""
	if phase == "card" and real_t > 0.8:
		want = "01_开门牌"
	elif phase == "play" and not talk.is_empty() and talk_age > 0.5:
		want = {"start": "02_姥姥", "grill": "04_烤肠", "deaf0": "06_聋哑翻译", "noodle0": "05_泡面"}.get(talk.id, "")
	elif phase == "play" and talk.is_empty():
		if t > 6.5 and not targets.is_empty():
			want = "03_备货"
		if targets.has("kaochang"):
			want = "05_烤肠机"
		for k in kids:
			if k.phase == "wait" and k.story == "foreign":
				want = "07_老外"
			if k.phase == "wait" and k.story == "deaf" and not k.understood and not k.translated:
				want = "08_聋哑手语"
			if k.phase == "wait" and k.story == "math" and not k.understood:
				want = "12_奥数"
			if k.phase == "linger" and k.card:
				want = "09_干脆面"
		if blackout:
			want = "14_停电"
		if cat_active:
			want = "13_花猫"
		if t > DAY_LEN - 18.0:
			want = "10_傍晚"
	elif phase == "result" and result_t > 3.0:
		want = "11_收摊"
	if want == "" or shots_done.has(want):
		return
	shots_done[want] = true
	_snap(want)


func _snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("C:/Users/youziye/AppData/Local/Temp/d6_%s.png" % name)
