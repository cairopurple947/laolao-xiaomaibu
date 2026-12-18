@tool
extends Control
## 视觉小说式剧情空幕（用于「00_开场剧情」和「99_结尾剧情」）
## 你直接在右侧属性栏修改 lines 里的每一句台词即可，空格/回车/点击继续。

@export var chapter_title: String = "开场剧情（留空可编辑）"
@export var is_opening_reset: bool = false ## 开场勾选，进游戏时重置新暑假账本
@export var is_ending_vault: bool = false  ## 结尾勾选，自动展示本次暑假存钱罐真实余额作为2026密保
@export var mom_ending: bool = false       ## 结尾：妈妈买礼物（按攒没攒够换台词）
@export var wish_choice: bool = false      ## 开场：在最后一句后按 1/2/3 挑一样最想要的
@export var wish_names: PackedStringArray = PackedStringArray(["悠悠球", "拓麻歌子", "MP4"])
@export var wish_prices: PackedInt32Array = PackedInt32Array([800, 1200, 1800]) ## 角
@export var lines: PackedStringArray = PackedStringArray([
	"【这里留空给你填开场剧情】",
	"2026年8月8日，小学同学群翻出了一张旧QQ空间截图……",
	"按空格或点右下角按钮，直接进入第1天白天！"
])
@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第1天/第1天_白天.tscn"

var line_idx: int = 0
var wish_picked := ""


func _ready() -> void:
	_refresh_view()
	if Engine.is_editor_hint():
		return
	if is_opening_reset:
		GameLedger.reset_new_summer()
	elif is_ending_vault:
		GameLedger.ensure_standalone_mock(7, 1380, 9)
		if mom_ending:
			_build_mom_lines()
	_refresh_view()


# 妈妈买礼物：攒够了和没攒够两套台词
func _build_mom_lines() -> void:
	var got: bool = GameLedger.cash_jiao >= GameLedger.goal_cash_jiao
	var wish := GameLedger.goal_name
	var head := PackedStringArray([
		"开幕式散了，妈妈骑着车来接你回家。",
		"妈妈问：你攒的%s，挣够了吗？存钱罐里一共 %s。" % [wish, GameLedger.format_yuan(GameLedger.cash_jiao)],
	])
	if got:
		head.append("你把存钱罐递过去。妈妈数了数，笑了：「你自己挣的，妈妈补上。」")
		head.append("回家的路上，你把%s放在膝盖上，抱得紧紧的。" % wish)
	else:
		head.append("你低着头数了数，还差一点。妈妈说：「想要就自己挣——不过这个暑假，你也够辛苦了。」")
		head.append("她还是把%s买回来塞到你手里。「剩下的，下个暑假再还妈妈。」" % wish)
	head.append("这年暑假，姥姥的小卖部，还有那几个奇奇怪怪的朋友，你都记了一辈子。")
	lines = head


func _refresh_view() -> void:
	var title_lbl := get_node_or_null("标题") as Label
	if title_lbl:
		title_lbl.text = chapter_title
	var box := get_node_or_null("对话框/台词") as Label
	if box:
		if lines.is_empty():
			box.text = "（台词列表为空，请在右侧 Inspector 的 lines 中添加）"
		else:
			var idx := clampi(line_idx, 0, lines.size() - 1)
			var txt := lines[idx]
			if is_ending_vault and not Engine.is_editor_hint():
				txt = txt.replace("{现金}", GameLedger.format_yuan(GameLedger.cash_jiao))
			if wish_choice and line_idx == lines.size() - 1 and not Engine.is_editor_hint():
				txt += "

"
				for i in wish_names.size():
					txt += "  [%d] %s（%s）" % [i + 1, wish_names[i], GameLedger.format_yuan(wish_prices[i])]
				txt += "
  按数字键挑一样你最想要的。"
			box.text = txt
	var btn := get_node_or_null("对话框/按钮_继续") as Button
	if btn:
		if line_idx < lines.size() - 1:
			btn.text = "下一句 ▶"
		elif not next_scene_path.is_empty():
			btn.text = "进入下一幕 ▶"
		else:
			btn.text = "返回开场 ↺"


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if wish_choice and line_idx == lines.size() - 1 and event.keycode >= KEY_1 and event.keycode <= KEY_3:
			var pick: int = event.keycode - KEY_1
			if pick >= 0 and pick < wish_names.size():
				GameLedger.goal_name = wish_names[pick]
				GameLedger.goal_cash_jiao = wish_prices[pick]
				advance()
			return
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			advance()
		elif event.keycode == KEY_ESCAPE and not next_scene_path.is_empty():
			GameLedger.go_to_scene(next_scene_path)


func advance() -> void:
	if line_idx < lines.size() - 1:
		line_idx += 1
		_refresh_view()
	elif not next_scene_path.is_empty():
		GameLedger.go_to_scene(next_scene_path)
	else:
		GameLedger.go_to_scene("res://游戏流程/00_开场剧情_留空可编辑.tscn")


func _on_next_pressed() -> void:
	advance()
