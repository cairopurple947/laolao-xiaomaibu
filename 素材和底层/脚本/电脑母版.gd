@tool
extends Control
## 电脑母版脚本（第1~6天晚上都继承自这个母版）
## 包含：当晚 QQ 聊天 + 4款小游戏入口 + 星星商店 + 夜间自营进货 + 睡觉跳下一天。

@export_group("当晚信息")
@export var night_number: int = 1
@export var date_label: String = "8月2日 晚上"
@export var qq_friend_name: String = "小胖"
@export_multiline var qq_messages: String = "你头像亮了！还以为是你舅舅。\n明天我带俩鸡蛋来，能给我泡碗面不？"
@export var reply_option_1: String = "行，给你留一碗"
@export var reply_option_2: String = "明天先卖饮料"
@export var night_note: String = "电脑里自带了《星石矿场》，可以玩一局拿星星！"
@export var enable_restock_shop: bool = false ## 第3天起开放自营进货（奥运小旗/抽奖板）
@export var unlock_clue_code: String = ""     ## 如 "08" / "20"
@export var must_play_game: int = -1          ## 今晚必须玩一局的小游戏编号（-1 不要求）；第4晚=2《云岭三关》

@export_group("衔接下一幕（点睡觉后去哪）")
@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第2天/第2天_白天.tscn"

@export_group("按F6单独试玩时的假状态")
@export var standalone_cash_jiao: int = 120
@export var standalone_stars: int = 2

var replied: bool = false


func _ready() -> void:
	_refresh_static_labels()
	if Engine.is_editor_hint():
		return
	GameLedger.ensure_standalone_mock(night_number, standalone_cash_jiao, standalone_stars)
	if not unlock_clue_code.is_empty() and GameLedger.zip_clues.size() < 3:
		if not (night_number == 3 and GameLedger.zip_clues.size() >= 1) and not (night_number == 5 and GameLedger.zip_clues.size() >= 2):
			GameLedger.zip_clues.append(unlock_clue_code)
	_refresh_dynamic_ui()


func _refresh_static_labels() -> void:
	var title := get_node_or_null("顶部条/标题") as Label
	if title:
		title.text = "2008 旧电脑 · %s" % date_label
	var friend_lbl := get_node_or_null("左侧_QQ聊天/好友名") as Label
	if friend_lbl:
		friend_lbl.text = "QQ 聊天：%s" % qq_friend_name
	var msg_lbl := get_node_or_null("左侧_QQ聊天/消息框") as Label
	if msg_lbl:
		msg_lbl.text = qq_messages
	var b1 := get_node_or_null("左侧_QQ聊天/回复1") as Button
	if b1:
		b1.text = reply_option_1
	var b2 := get_node_or_null("左侧_QQ聊天/回复2") as Button
	if b2:
		b2.text = reply_option_2
	var note_lbl := get_node_or_null("右侧_桌面与商店/记事贴") as Label
	if note_lbl:
		note_lbl.text = night_note
	var restock_box := get_node_or_null("右侧_桌面与商店/自营进货区") as Control
	if restock_box:
		restock_box.visible = enable_restock_shop


func _refresh_dynamic_ui() -> void:
	var status := get_node_or_null("顶部条/状态") as Label
	if status:
		status.text = "现金 %s  |  可用星星 %d ★" % [GameLedger.format_yuan(GameLedger.cash_jiao), GameLedger.get_available_stars()]

	# 刷新 4 个小游戏按钮
	for i in range(4):
		var meta: Dictionary = GameLedger.MINIGAME_META[i]
		var btn := get_node_or_null("右侧_桌面与商店/小游戏列表/游戏%d" % (i + 1)) as Button
		if not btn:
			continue
		var unlocked_by_day: bool = night_number >= int(meta["day"])
		var installed: bool = GameLedger.game_installed[i]
		var stars_txt := "★".repeat(GameLedger.game_best_stars[i]) + "☆".repeat(3 - GameLedger.game_best_stars[i])
		if installed:
			btn.disabled = false
			btn.text = "%s  %s" % [meta["name"], stars_txt]
		elif unlocked_by_day:
			btn.disabled = false
			btn.text = "解锁 %s（点此安装）" % meta["name"]
		else:
			btn.disabled = true
			btn.text = "%s（第%d晚开放）" % [meta["name"], int(meta["day"])]

	# 刷新星星商店 6 个升级
	for idx in range(GameLedger.UPGRADES.size()):
		var u: Dictionary = GameLedger.UPGRADES[idx]
		var btn := get_node_or_null("右侧_桌面与商店/星星商店/升级%d" % (idx + 1)) as Button
		if not btn:
			continue
		var open_day := int(u.get("day", 1))
		if GameLedger.has_upgrade(u["id"]):
			btn.disabled = true
			btn.text = "✓ %s（已购）" % u["name"]
		elif night_number < open_day:
			btn.disabled = true
			btn.text = "%s（第%d晚开放）" % [u["name"], open_day]
		else:
			btn.disabled = GameLedger.get_available_stars() < int(u["cost"])
			btn.text = "%s (%d★)" % [u["name"], int(u["cost"])]

	# 今晚必须玩的小游戏：没玩过就把提示写到记事贴上
	if must_play_game >= 0 and not GameLedger.game_played[must_play_game]:
		var note2 := get_node_or_null("右侧_桌面与商店/记事贴") as Label
		if note2:
			note2.text = "%s
【今晚先玩一局《%s》，输赢都行，玩完才能睡】" % [night_note, GameLedger.MINIGAME_META[must_play_game]["name"]]

	# 刷新自营进货状态
	var stock_lbl := get_node_or_null("右侧_桌面与商店/自营进货区/库存显示") as Label
	if stock_lbl:
		stock_lbl.text = "小旗库存:%d  抽奖板:%s" % [
			GameLedger.flag_stock,
			"已有" if GameLedger.lottery_active else "无"
		]


func _on_reply_1() -> void:
	replied = true
	GameLedger.reserved_order = reply_option_1
	var msg_lbl := get_node_or_null("左侧_QQ聊天/消息框") as Label
	if msg_lbl:
		msg_lbl.text = qq_messages + "\n\n我：" + reply_option_1 + "\n（已记入明日备忘）"


func _on_reply_2() -> void:
	replied = true
	GameLedger.reserved_order = reply_option_2
	var msg_lbl := get_node_or_null("左侧_QQ聊天/消息框") as Label
	if msg_lbl:
		msg_lbl.text = qq_messages + "\n\n我：" + reply_option_2 + "\n（已记入明日备忘）"


func _launch_game(idx: int) -> void:
	if not GameLedger.game_installed[idx]:
		GameLedger.game_installed[idx] = true
		_refresh_dynamic_ui()
		return
	GameLedger.return_to_scene = get_tree().current_scene.scene_file_path
	GameLedger.go_to_scene(GameLedger.MINIGAME_META[idx]["scene"])


func _on_game_1() -> void: _launch_game(0)
func _on_game_2() -> void: _launch_game(1)
func _on_game_3() -> void: _launch_game(2)
func _on_game_4() -> void: _launch_game(3)


func _buy_upgrade_idx(idx: int) -> void:
	GameLedger.buy_upgrade(GameLedger.UPGRADES[idx]["id"])
	_refresh_dynamic_ui()


func _on_up_1() -> void: _buy_upgrade_idx(0)
func _on_up_2() -> void: _buy_upgrade_idx(1)
func _on_up_3() -> void: _buy_upgrade_idx(2)
func _on_up_4() -> void: _buy_upgrade_idx(3)
func _on_up_5() -> void: _buy_upgrade_idx(4)
func _on_up_6() -> void: _buy_upgrade_idx(5)


func _on_buy_flags_5() -> void:
	GameLedger.buy_flags(5, 50)
	_refresh_dynamic_ui()


func _on_buy_lottery() -> void:
	GameLedger.buy_lottery_board(false)
	_refresh_dynamic_ui()


func _on_sleep_pressed() -> void:
	if must_play_game >= 0 and not GameLedger.game_played[must_play_game]:
		var note_lbl := get_node_or_null("右侧_桌面与商店/记事贴") as Label
		if note_lbl:
			note_lbl.text = "今晚先玩一局《%s》，输赢都行，玩完才能睡！" % GameLedger.MINIGAME_META[must_play_game]["name"]
		return
	GameLedger.go_to_scene(next_scene_path)
