extends Node2D
## 06: real, separate wall items, behind all shop fittings.
const PLAN=preload("res://wall/layout.json")
var previous:Array=[]
var hands:=Node2D.new()
var printed:=Node2D.new()
var rotor:=Sprite2D.new()
var enabled:=true
var posters:=true
var minute_of_day:=480
var elapsed:=0.
func _ready() -> void:
	printed.name="PrintedMatter"
	add_child(printed)
	for item in PLAN.data.parts:
		if item.name=="Grille":
			rotor.centered=false
			rotor.name="Blades"
			rotor.texture=preload("res://wall/art/rotor.png")
			rotor.hframes=12
			rotor.position=Vector2(PLAN.data.motor_xy[0],PLAN.data.motor_xy[1])
			add_child(rotor)
		var piece:=Sprite2D.new()
		piece.name=item.name
		piece.centered=false
		piece.texture=load("res://wall/art/"+item.name+".png")
		piece.position=Vector2(item.xy[0],item.xy[1])
		if item.group=="board":printed.add_child(piece)
		else:add_child(piece)
	hands.name="Hands"
	hands.position=Vector2(PLAN.data.pivot[0],PLAN.data.pivot[1])
	add_child(hands)
	hands.draw.connect(draw_clock)

func bind(store) -> void:
	for key in ["calendar","calendarDrop","poster","posterDrop","phone","phoneDrop","FanFront","FanBack","FanBackDrop","Rotor"]:
		previous.append(store.layers.wall.get_node(key))
	previous.append(store.new_groups.cords.get_node("TwistedPair"))
	previous.append(store.new_groups.wallpaper.get_node("PaperCurl"))

func set_layout(allowed:bool) -> void:
	visible=enabled and allowed
	for p in previous:p.visible=not visible
	printed.visible=posters

func set_time(minutes:int) -> void:
	if minutes==minute_of_day:return
	minute_of_day=minutes
	hands.queue_redraw()

func set_frame(t:float) -> void:
	elapsed=fposmod(t,60.)
	rotor.frame=floori(elapsed*30.)%12

func advance(dt:float) -> void:
	if is_visible_in_tree():set_frame(elapsed+dt)

func clock_tip(amount:float,r:float) -> Vector2:
	var x=sin(amount*TAU)*r*.77
	return Vector2(x,-cos(amount*TAU)*r-x*.35).round()

func draw_clock() -> void:
	var little=clock_tip(float(minute_of_day%720)/720.,5.4)
	var big=clock_tip(float(minute_of_day%60)/60.,8.)
	hands.draw_line(Vector2.ZERO,little,Color("402422"),1.9,false)
	hands.draw_line(Vector2.ZERO,big,Color("311f20"),1.,false)
	hands.draw_rect(Rect2(-1,-1,2,2),Color("ad4227"))
