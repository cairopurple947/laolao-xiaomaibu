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
@export var reply_echo_1 := ""
@export var reply_echo_2 := ""
@export var night_note: String = "电脑里自带了《星石矿场》，可以玩一局拿星星！"
@export var enable_restock_shop: bool = false ## 是否开放自营进货（奥运小旗/抽奖板）
@export var unlock_clue_code: String = ""     ## 如 "08" / "20"
@export var must_play_game: int = -1          ## 今晚必须玩一局的小游戏编号（-1 不要求）；第4晚=2《云岭三关》

@export_group("衔接下一幕（点睡觉后去哪）")
@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第2天/第2天_白天.tscn"

@export_group("按F6单独试玩时的假状态")
@export var standalone_cash_jiao: int = 120
@export var standalone_stars: int = 2

var replied: bool = false


func _ready() -> void:
	_style_desktop()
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
		title.text = "QQ 2008     |     %s" % date_label
	var friend_lbl := get_node_or_null("左侧_QQ聊天/好友名") as Label
	if friend_lbl:
		friend_lbl.text = "●  %s   -   正在聊天" % qq_friend_name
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
	_refresh_chat()
	var status := get_node_or_null("顶部条/状态") as Label
	if status:
		status.text = "%s  %s / %s    ★ %d" % [GameLedger.goal_name, GameLedger.format_yuan(GameLedger.cash_jiao), GameLedger.format_yuan(GameLedger.goal_cash_jiao), GameLedger.get_available_stars()]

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
			btn.text = "安装  %s" % meta["name"]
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
		btn.tooltip_text = u["desc"]
		if not u.get("available", true):
			btn.disabled = true
			btn.text = "%s · 暂缺" % u["name"]
		elif GameLedger.has_upgrade(u["id"]):
			btn.disabled = true
			btn.text = "✓ %s（已购）" % u["name"]
		elif night_number < open_day:
			btn.disabled = true
			btn.text = "%s（第%d晚开放）" % [u["name"], open_day]
		else:
			btn.disabled = GameLedger.get_available_stars() < int(u["cost"])
			btn.text = "%s (%d★)" % [u["name"], int(u["cost"])]

	var need_game := must_play_game >= 0 and not GameLedger.game_played[must_play_game]
	var note := $"右侧_桌面与商店/记事贴" as Label
	note.text = "今晚先玩一局《%s》，输赢都行，玩完才能睡。" % GameLedger.MINIGAME_META[must_play_game].name if need_game else night_note
	var stock := $"右侧_桌面与商店/自营进货区"
	var flags := stock.get_node("买小旗") as Button
	var board := stock.get_node("买抽奖板") as Button
	# 头一晚只试进 4 元的抽奖板，个人存款既不截断也不额外发放。
	flags.disabled = night_number == 1 or GameLedger.flag_stock > 0 or GameLedger.cash_jiao < 50
	flags.tooltip_text = "剩余小旗卖完再进货，每面卖 2 元。" if night_number > 1 else "明晚开始进小旗。"
	board.disabled = GameLedger.lottery_active or GameLedger.cash_jiao < 40
	board.tooltip_text = "每抽 1 元，三个奖都抽完再进新板。"
	stock.get_node("库存显示").text = "货架    小旗 %d 面     抽奖板 %s" % [GameLedger.flag_stock,
		"剩 %d 个奖" % GameLedger.remaining_lottery_prizes() if GameLedger.lottery_active else "未进货"]


func _refresh_chat() -> void:
	var choice := int(GameLedger.qq_replies.get(night_number, 0))
	replied = choice > 0
	var chat := $"左侧_QQ聊天/消息框" as Label
	chat.text = qq_messages
	if replied:
		var echo := reply_echo_1 if choice == 1 else reply_echo_2
		chat.text += "\n\n我：" + (reply_option_1 if choice == 1 else reply_option_2)
		if echo != "":
			chat.text += "\n" + qq_friend_name + "：" + echo
	for i in [1, 2]:
		var button := get_node("左侧_QQ聊天/回复%d" % i) as Button
		button.disabled = replied
		button.text = ("√  " if choice == i else "") + (reply_option_1 if i == 1 else reply_option_2)


func _reply(choice: int) -> void:
	if replied:
		return
	GameLedger.qq_replies[night_number] = choice
	GameLedger.reserved_order = reply_option_1 if choice == 1 else reply_option_2
	_refresh_chat()


func _on_reply_1() -> void: _reply(1)
func _on_reply_2() -> void: _reply(2)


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
	if enable_restock_shop and night_number > 1 and GameLedger.flag_stock == 0:
		GameLedger.buy_flags(5, 50)
	_refresh_dynamic_ui()


func _on_buy_lottery() -> void:
	if enable_restock_shop:
		GameLedger.buy_lottery_board(false)
	_refresh_dynamic_ui()


func _on_sleep_pressed() -> void:
	if must_play_game >= 0 and not GameLedger.game_played[must_play_game]:
		var note_lbl := get_node_or_null("右侧_桌面与商店/记事贴") as Label
		if note_lbl:
			note_lbl.text = "今晚先玩一局《%s》，输赢都行，玩完才能睡！" % GameLedger.MINIGAME_META[must_play_game]["name"]
		return
	GameLedger.go_to_scene(next_scene_path)


# XP 风格的公共桌面。沿用场景里的真实按钮，键盘导航和点击范围与画面完全相同。
func _style_desktop() -> void:
	var wall := $"桌面壁纸" as Control
	if not wall.draw.is_connected(_draw_wallpaper):
		wall.draw.connect(_draw_wallpaper)
	wall.queue_redraw()
	if Engine.is_editor_hint():
		return
	for button in find_children("*", "Button"):
		var power: bool = button == $"右侧_桌面与商店/按钮_睡觉去下一天"
		for state in ["normal", "hover", "pressed", "disabled"]:
			var skin := StyleBoxFlat.new()
			skin.bg_color = Color("#fffef6")
			skin.border_color = Color("#6a849f")
			if state == "hover":
				skin.bg_color = Color("#fff2bb")
				skin.border_color = Color("#ca842b")
			elif state == "pressed":
				skin.bg_color = Color("#b1d9fc")
			elif state == "disabled":
				skin.bg_color = Color("#dbe3ea")
				skin.border_color = Color("#b4c3cc")
			if power:
				skin.bg_color = Color("#378440") if state == "normal" else Color("#479e45")
				skin.border_color = Color("#e2f6bd")
			skin.set_corner_radius_all(3)
			skin.set_border_width_all(1)
			button.add_theme_stylebox_override(state, skin)
		for key in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(key, Color.WHITE if power else Color("#183e63"))
		button.add_theme_color_override("font_disabled_color", Color("#526878"))
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _draw_wallpaper() -> void:
	var c := $"桌面壁纸" as Control
	c.draw_rect(Rect2(0,0,640,360), Color("#68aeef"))
	for i in 36:
		var ridge := 202 + 30 * sin(i * 0.16)
		c.draw_rect(Rect2(i * 18, ridge, 18, 330 - ridge), Color("#89ba49"))
		c.draw_rect(Rect2(i * 18, ridge + 6, 18, 330 - ridge - 6), Color("#6da135"))
	for r in [Rect2(12,14,256,300), Rect2(280,14,348,300)]:
		c.draw_rect(Rect2(r.position + Vector2(2,3),r.size),Color(0.02,0.08,0.15,0.42))
		c.draw_rect(r,Color("#154fa9"))
		c.draw_rect(Rect2(r.position+Vector2(1,1),Vector2(r.size.x-2,2)), Color("#83c3ff"))
		c.draw_rect(Rect2(r.position+Vector2(2,3),Vector2(r.size.x-4,11)), Color("#2d70d6"))
		c.draw_rect(Rect2(r.position+Vector2(2,24),r.size-Vector2(4,26)), Color("#edf2f6"))
	c.draw_rect(Rect2(20,53,240,168), Color.WHITE)
	c.draw_rect(Rect2(20,53,240,168), Color("#8da4bd"), false, 1)
	c.draw_rect(Rect2(290,43,328,36), Color("#fff6c8"))
	c.draw_rect(Rect2(290,43,328,36), Color("#d9b96b"), false, 1)
	c.draw_rect(Rect2(290,236,328,1), Color("#aebfcd"))
