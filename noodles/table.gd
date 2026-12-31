extends Node2D
## Independent illustration, no ledger. Timing follows the two serving positions of Day 3.
const Data = preload("res://noodles/design.json")
var bowls := ["sealed", "sealed"]
var seconds := [0.0, 0.0]
var water := 3
var boiling := 0.0
var elapsed := 0.0
var stopped := false
var supplies := true
var ground := true
var show_steam := true
var anchors := {}

func _ready() -> void:
	for sprite in get_children(): anchors[sprite.name] = sprite.position
	refresh()

func reset() -> void:
	bowls = ["sealed", "sealed"]
	seconds = [0.0,0.0]
	water = int(Data.data.water)
	boiling = 0.0
	elapsed = 0.0
	stopped = false
	supplies = true
	ground = true
	show_steam = true
	refresh()

func use_bowl(i: int) -> bool:
	if i not in [0,1]: return false
	match bowls[i]:
		"sealed", "empty":
			if water == 0 or boiling > 0.0: return false
			bowls[i] = "steep"
			seconds[i] = float(Data.data.steep)
			water -= 1
		"ready", "soggy":
			bowls[i] = "empty"
			seconds[i] = 0.0
		_: return false
	supplies = true
	refresh()
	return true

func boil() -> bool:
	if water > 0 or boiling > 0: return false
	boiling = float(Data.data.boil)
	return true

func tick(dt: float) -> void:
	elapsed += dt
	if boiling > 0:
		boiling = 0. if boiling-dt<.000001 else boiling-dt
		if boiling == 0: water = int(Data.data.water)
	for i in 2:
		if bowls[i] not in ["steep", "ready"]: continue
		seconds[i] -= dt
		if seconds[i] <= .000001 and bowls[i] == "steep":
			bowls[i] = "ready"
			seconds[i] += float(Data.data.serve_window)
		if seconds[i] <= .000001 and bowls[i] == "ready":
			bowls[i] = "soggy"
			seconds[i] = 0.0
	refresh()

func next_event() -> void:
	var events := [boiling,seconds[0],seconds[1]].filter(func(n): return n>0)
	if not events.is_empty(): tick(events.min())

func _process(dt: float) -> void:
	if not stopped and visible and (boiling>0 or seconds[0]>0 or seconds[1]>0): tick(dt)

func refresh() -> void:
	for s in get_children():
		var kind: String = s.get_meta("kind")
		var slot: int = s.get_meta("slot")
		if slot < 0:
			s.visible = (ground if kind == "ground" else (kind == "fixed" or supplies))
			continue
		var state: String = bowls[slot]
		s.visible = supplies and (state == kind or (kind == "bowl" and state != "empty"))
		if kind == "sticks": s.visible = supplies and state == "steep"
		if kind == "steam":
			s.visible = supplies and show_steam and state in ["steep","ready"]
			var phase := (int(elapsed*4)+slot*2)%5
			s.position = anchors[s.name]+Vector2(1 if phase>2 else 0,-phase)
			s.modulate.a = (0.5 if state=="steep" else 1.0)*(1.0-0.12*phase)