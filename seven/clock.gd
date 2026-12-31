extends "res://wall/wall.gd"
## Same two wall planes as 06. All positions are in the 640x360 stage, not screen pixels.
const PAPERS=preload("res://seven/prints.json")
const ROOT="res://seven/art/"
var old_items:Array=[]
var flyers:Array=[]
var boards:Array=[]
var large=Node2D.new()
var modern_hands=Node2D.new()
var fan:Sprite2D
var pendulum:Sprite2D
var paper_style:=0 # 0 newspaper, 1 illustrated posters, 2 bare wall
var legacy:=false

func piece(parent:Node,file:String,x:int,y:int,count:=1) -> Sprite2D:
	var spr=Sprite2D.new()
	spr.name=file
	spr.centered=false
	spr.position=Vector2(x,y)
	spr.texture=load(ROOT+file+".png")
	spr.hframes=count
	parent.add_child(spr)
	return spr

func _ready() -> void:
	super._ready()
	for key in ["FanMount","FanDrop","Motor","Grille","Badge","WoodDrop","Wood","Dial","Hands","Blades"]:
		old_items.append(get_node(key))
	for item in printed.get_children():
		if str(item.name).begins_with("Flyer"):flyers.append(item)
	for style in PAPERS.data:
		var group=Node2D.new()
		printed.add_child(group)
		boards.append(group)
		for item in style:
			piece(group,item[0]+"Drop",int(item[1])-4,int(item[2])-2)
			piece(group,item[0],int(item[1]),int(item[2]))
	large.name="BrassAndIron"
	add_child(large)
	piece(large,"FanDrop",0,34)
	piece(large,"FanMount",0,0)
	piece(large,"Motor",6,34)
	fan=piece(large,"blades",6,34,12)
	piece(large,"Grille",6,34)
	piece(large,"Badge",6,34)
	piece(large,"WoodDrop",60,31)
	piece(large,"BackCase",68,52)
	pendulum=piece(large,"Swing",68,52,24)
	piece(large,"Rim",68,52)
	piece(large,"Wood",65,32)
	piece(large,"Dial",65,32)
	modern_hands.position=Vector2(82,47)
	large.add_child(modern_hands)
	modern_hands.draw.connect(draw_time)

func set_layout(allowed:bool) -> void:
	posters=legacy or paper_style!=2
	super.set_layout(allowed)
	for old in old_items:old.visible=legacy
	for item in flyers:item.visible=legacy
	large.visible=not legacy
	for i in boards.size():boards[i].visible=not legacy and i==paper_style

func set_time(minutes:int) -> void:
	if minute_of_day==minutes:return
	super.set_time(minutes)
	modern_hands.queue_redraw()

func set_frame(t:float) -> void:
	super.set_frame(t)
	fan.frame=rotor.frame
	# A full cycle takes 1.5 seconds. Reversals are eased in the pre-drawn strip.
	pendulum.frame=floori(elapsed*16.)%24

func draw_time() -> void:
	var little=clock_tip(float(minute_of_day%720)/720.,4.6)
	var big=clock_tip(float(minute_of_day%60)/60.,6.8)
	modern_hands.draw_line(Vector2.ZERO,little,Color("402422"),1.8,false)
	modern_hands.draw_line(Vector2.ZERO,big,Color("311f20"),1.,false)
	modern_hands.draw_rect(Rect2(-1,-1,2,2),Color("ad4227"))
