extends Node2D
## Independent layered appliance. A positive stroke slides the left pane to the right,
## exposing the left basket. Neither the box nor the floor ever moves with the glass.
const STEP := Vector2(7,3)
var skin := "B"
var stroke := 0
var target := 0
var count := [6,6]
var show_glass := true
var show_label := true
var show_reflection := true
var show_shadow := true
var clock := 0.0
var anchors := {}

func _ready() -> void:
	for child in get_children(): anchors[child.name] = child.position
	display()

func display() -> void:
	for child in get_children():
		var style: String = child.get_meta("skin")
		var kind: String = child.get_meta("kind")
		var left: bool = child.get_meta("side")=="left"
		child.visible = style=="*" or style==skin
		match kind:
			"shadow": child.visible = show_shadow
			"label": child.visible = child.visible and show_label
			"pack": child.visible = int(String(child.name).right(1)) <= count[0 if left else 1]
			"glass", "reflection":
				child.visible = show_glass and (kind=="glass" or show_reflection)
				child.position = anchors[child.name] + STEP*(maxi(stroke,0) if left else mini(stroke,0))
			"bounce": child.visible = show_reflection

func slide(to: int, instant := false) -> void:
	target = clampi(to,-4,4)
	clock = 0.
	if instant:
		stroke = target
		display()

func _process(delta: float) -> void:
	if target == stroke: return
	clock += delta
	while target!=stroke and clock >= .07:
		clock -= .07
		stroke += signi(target-stroke)
		display()

func take_one() -> bool:
	if absi(stroke)!=4 or stroke!=target: return false
	var side := 0 if stroke>0 else 1
	if count[side]<=0: return false
	count[side]-=1
	display()
	return true

func refill() -> void:
	count = [6,6]
	display()
