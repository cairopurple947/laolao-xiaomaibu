extends CanvasLayer
## 全局纯键盘守卫（独立小插件）
## 拦截全场景鼠标点击，并在当前视口弹出「请使用键盘操作」提示，适配 640×360 与客栈 1728×972 视口。

const SHOW_DURATION := 1.6
const FADE_DURATION := 0.25

var _timer := 0.0
var _shake := 0.0
var _panel: PanelContainer
var _label: Label
var _style: StyleBoxFlat


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS

	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false

	_style = StyleBoxFlat.new()
	_style.bg_color = Color("302026f0")
	_style.border_color = Color("ffce65")
	_style.set_border_width_all(2)
	_style.set_corner_radius_all(4)
	_style.content_margin_left = 14
	_style.content_margin_right = 14
	_style.content_margin_top = 6
	_style.content_margin_bottom = 6
	_panel.add_theme_stylebox_override("panel", _style)

	_label = Label.new()
	_label.text = "请使用键盘操作"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color("fff5d8"))
	_panel.add_child(_label)
	add_child(_panel)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			get_viewport().set_input_as_handled()
			_show_tip()


func _show_tip() -> void:
	_timer = SHOW_DURATION
	_shake = 0.18
	_panel.visible = true
	_panel.modulate.a = 1.0
	_layout_panel()


func _layout_panel() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var sz := vp.get_visible_rect().size
	var scale_k := clampf(sz.y / 360.0, 1.0, 3.0)
	_label.add_theme_font_size_override("font_size", roundi(14 * scale_k))
	_style.set_border_width_all(maxi(1, roundi(2 * scale_k)))
	_style.content_margin_left = roundi(14 * scale_k)
	_style.content_margin_right = roundi(14 * scale_k)
	_style.content_margin_top = roundi(6 * scale_k)
	_style.content_margin_bottom = roundi(6 * scale_k)
	_panel.reset_size()
	var psize := _panel.get_combined_minimum_size()
	var offset_x := sin(_shake * 65.0) * 4.0 * scale_k if _shake > 0.0 else 0.0
	_panel.position = Vector2(
		roundf((sz.x - psize.x) * 0.5 + offset_x),
		roundf(sz.y * 0.14)
	)


func _process(delta: float) -> void:
	if _timer <= 0.0:
		return
	_timer -= delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		_layout_panel()
	if _timer <= 0.0:
		_panel.visible = false
	elif _timer < FADE_DURATION:
		_panel.modulate.a = clampf(_timer / FADE_DURATION, 0.0, 1.0)
