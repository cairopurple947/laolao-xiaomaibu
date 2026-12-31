extends Node2D
## Only the three independent display slots. Art review does not post transactions.
const Spec = preload("res://grill/design.json")
var locks := true
var style := "B"
var mode := ["raw", "flip", "ready"]
var seconds := [5.0, 0.0, 9.0]
var sold := 0
var clock := 0.0
var glass := true
var marks := true
var shadows := true
var food := true
var anchors := {}

func _ready() -> void:
	for part in get_children(): anchors[part.name] = part.position
	preset(true)

func preset(sample: bool) -> void:
	mode = ["raw", "flip", "ready"] if sample else ["empty", "empty", "empty"]
	seconds = [float(Spec.data.turn),0.0,float(Spec.data.window)] if sample else [0.0,0.0,0.0]
	locks = sample
	food = true
	sold = 0
	clock = 0.0
	display()

func press(i: int) -> bool:
	if i not in [0,1,2] or not visible: return false
	match mode[i]:
		"empty":
			mode[i] = "raw"
			seconds[i] = float(Spec.data.turn)
		"flip":
			mode[i] = "heating"
			seconds[i] = float(Spec.data.cook)
		"ready", "burnt":
			if mode[i] == "ready": sold += 1
			mode[i] = "empty"
			seconds[i] = 0.0
		_: return false
	food = true
	display()
	return true

func advance(delta: float) -> void:
	clock += delta
	for i in 3:
		if seconds[i] <= 0: continue
		seconds[i] -= delta
		if seconds[i] > .000001: continue
		if mode[i] == "heating":
			mode[i] = "ready"
			seconds[i] += float(Spec.data.window)
		if seconds[i] <= .000001:
			mode[i] = "flip" if mode[i] == "raw" else "burnt"
			seconds[i] = 0.0
	display()

func step() -> void:
	var events := seconds.filter(func(n): return n>0)
	if not events.is_empty(): advance(events.min())

func _process(delta: float) -> void:
	if visible and not locks and mode != ["empty","empty","empty"]: advance(delta)

func display() -> void:
	for part in get_children():
		var skin: String = part.get_meta("style")
		var kind: String = part.get_meta("kind")
		var i: int = part.get_meta("slot")
		part.visible = skin == "*" or skin == style
		if not part.visible: continue
		match kind:
			"panel_glass": part.visible = glass
			"badge": part.visible = marks and glass
			"contact": part.visible = shadows
			"food_shadow": part.visible = food and mode[i] != "empty"
			"vapor":
				part.visible = food and mode[i] in ["flip","burnt"]
				var phase := (int(clock*4.0)+i*2)%5
				part.position = anchors[part.name] + Vector2(1 if phase>=3 else 0, -phase)
				part.modulate.a = (1.0 if mode[i]=="burnt" else .77)*(1.0-phase*.13)
			_:
				if i >= 0: part.visible = food and mode[i] == kind