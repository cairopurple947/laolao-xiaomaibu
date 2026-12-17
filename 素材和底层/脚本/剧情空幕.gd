@tool
extends Control
## 视觉小说式剧情空幕（用于「00_开场剧情」和「99_结尾剧情」）
## 你直接在右侧属性栏修改 lines 里的每一句台词即可，空格/回车/点击继续。

@export var chapter_title: String = "开场剧情（留空可编辑）"
@export var is_opening_reset: bool = false ## 开场勾选，进游戏时重置新暑假账本
@export var is_ending_vault: bool = false  ## 结尾勾选，自动展示本次暑假存钱罐真实余额作为2026密保
@export var lines: PackedStringArray = PackedStringArray([
	"【这里留空给你填开场剧情】",
	"2026年8月8日，小学同学群翻出了一张旧QQ空间截图……",
	"按空格或点右下角按钮，直接进入第1天白天！"
])
@export_file("*.tscn") var next_scene_path: String = "res://游戏流程/第1天/第1天_白天.tscn"

var line_idx: int = 0


func _ready() -> void:
	_refresh_view()
	if Engine.is_editor_hint():
		return
	if is_opening_reset:
		GameLedger.reset_new_summer()
	elif is_ending_vault:
		GameLedger.ensure_standalone_mock(7, 1380, 9)
	_refresh_view()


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
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_advance()
		elif event.keycode == KEY_ESCAPE and not next_scene_path.is_empty():
			GameLedger.go_to_scene(next_scene_path)


func _advance() -> void:
	if line_idx < lines.size() - 1:
		line_idx += 1
		_refresh_view()
	elif not next_scene_path.is_empty():
		GameLedger.go_to_scene(next_scene_path)
	else:
		GameLedger.go_to_scene("res://游戏流程/00_开场剧情_留空可编辑.tscn")


func _on_next_pressed() -> void:
	_advance()
