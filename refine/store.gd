extends "res://complete/study.gd"
## V5: keep V4 underneath and switch complete, independent groups, never alter a background.
const Stock=preload("res://refine/stock.json")
const Cabinet=preload("res://refine/counter.json")
const Detail=preload("res://refine/details.json")
const Grid05=preload("res://room/room.gd")
const Wind05=preload("res://refine/sun.gdshader")
const ORIGINAL_GROUPS=["rack1","rack2","rack3","labels","counter1","counter2"]
var refined:=true
# Same room, same light. Switch only the four groups attached to the wooden shelf.
const BayArt=preload("res://b01/goods.json")
const BAY_GROUPS=["rack1","rack2","rack3","labels"]
var shelf_b:=true
var tall:=true
var stock_b:Dictionary={}

var wall_set=preload("res://wall/wall.tscn").instantiate()
var options=preload("res://seven/display.gd").new()
var enabled_through:=6
var integrated:=false
var new_groups:Dictionary={}
var old_stock:Dictionary={}
var display_stock:Dictionary={}
var dates:Dictionary={}
var old_signs:Array=[]
var pollen:=Node2D.new()
var daylight:=.43
var dust:=true
var wind04:ShaderMaterial
var wind05:ShaderMaterial
var warm_gradient:=Sprite2D.new()
# 09: the existing ceiling anchor holds both the original fixture and the unshaded glass.
const BARE_BULB = preload("res://refine/assets/BareBulb.png")
const OLD_BULB = preload("res://complete/assets/Bulb.png")
var old_bulb := false
var pixel_b := true
var ink = preload("res://pixel10/ink.gd").new()
var filament := Sprite2D.new()
var target_level:=0
var collect_flash:=0.
var collect_anchor:=Vector2.ZERO

func _ready() -> void:
	super._ready()
	old_stock=shelf_items.duplicate()
	for set_data in [Stock,Cabinet,Detail]:
		for item in set_data.data:install(item)
	for item in BayArt.data:install(item,true)
	for item in preload("res://b01/loft.json").data:install(item)
	for slot in stock_b:
		stock_b[slot].sort_custom(func(x,y):return x.get_meta("order")<y.get_meta("order"))
	for slot in display_stock:
		display_stock[slot].sort_custom(func(x,y):return x.get_meta("order")<y.get_meta("order"))
	for key in ["Count","CountDrop","DrawBoard","DrawBoardDrop","ComicBook"]:
		var group="prize" if key.begins_with("Draw") else "fair"
		old_signs.append(layers[group].get_node(key))
	wind04=sun
	wind05=ShaderMaterial.new()
	wind05.shader=Wind05
	wind05.set_shader_parameter("leaf_mask",sun.get_shader_parameter("leaf_mask"))
	pollen.name="DustInDoorway"
	add_child(pollen)
	pollen.draw.connect(draw_dust)
	warm_gradient.texture=preload("res://refine/assets/Grade.png")
	warm_gradient.centered=false
	warm_gradient.name="Afternoon"
	add_child(warm_gradient)
	room.add_child(wall_set)
	room.move_child(wall_set,layers.wall.get_index())
	wall_set.bind(self)
	options.bind(self)
	ink.bind(self)
	filament.name = "Filament"
	filament.texture = preload("res://refine/assets/Filament.png")
	filament.centered = false
	layers.ceiling.get_node("Bulb").add_child(filament)
	integrated=true
	apply(0)
	if OS.get_cmdline_user_args().has("--test-v5-art"):
		await load("res://seven/art_test.gd").new().run(self)

func parent_for(tag:String):
	if tag.begins_with("rack") or tag.begins_with("counter") or tag=="labels":return layers[tag].get_parent()
	match tag:
		"loft","reserve":return shop.get_node("Rack/Shelf")
		"cords","wallpaper":return room
		"jamb":return room.get_node("Joinery")
		"paper":return shop.get_node("Case/Glass")
		"pane":return shop.get_node("Case/Shine")
		"coins":return shop.get_node("Case")
		"apron":return layers.fair
		_:return self

func install(item:Dictionary,alternate:=false) -> void:
	var tag:String=("b01_" if alternate else "")+item.group
	if not new_groups.has(tag):
		var layer:=Node2D.new()
		layer.name="V5_"+tag
		layer.set_meta("step",int(item.stage))
		var parent=parent_for(item.group)
		parent.add_child(layer)
		if tag=="cords":parent.move_child(layer,layers.wall.get_index())
		if tag=="paper":parent.move_child(layer,parent.get_node("glass_top").get_index())
		if tag=="apron":parent.move_child(layer,parent.get_node("RedCloth").get_index()+1)
		new_groups[tag]=layer
	var node:=Node2D.new()
	node.name=item.name
	new_groups[tag].add_child(node)
	node.global_position=Vector2(item.xy[0],item.xy[1])
	if item.shadow!="":
		var shadow:=Sprite2D.new()
		shadow.name="Contact";shadow.centered=false;shadow.texture=load("res://"+item.shadow)
		node.add_child(shadow)
		if item.has("shadow_xy"):shadow.global_position=Vector2(item.shadow_xy[0],item.shadow_xy[1])
	var sprite:=Sprite2D.new()
	sprite.centered=false;sprite.name="Ink";sprite.texture=load("res://"+item.texture)
	node.add_child(sprite)
	if item.mode!="all":dates[item.mode]=node
	if item.kind!="":
		node.set_meta("order",int(item.take))
		var inventory=stock_b if alternate else display_stock
		if not inventory.has(item.kind):inventory[item.kind]=[]
		inventory[item.kind].append(node)

func apply(day:int) -> void:
	if integrated:
		options.restore()
		if playing:
			# Gallery comparisons are temporary. Every return to play uses the approved layout.
			wall_set.legacy=false;wall_set.enabled=true;wall_set.paper_style=0
			options.packed=true;options.previous_counter=false
			old_bulb = false
			pixel_b = true
			shelf_b=true;tall=true;refined=true;filled=true
	super.apply(day)
	if not integrated:return
	for tag in ORIGINAL_GROUPS:
		var replacement=refined and int(new_groups[tag].get_meta("step"))<=enabled_through
		layers[tag].visible=filled and not replacement
	for tag in new_groups:
		var step=int(new_groups[tag].get_meta("step"))
		new_groups[tag].visible=refined and step<=enabled_through and (step>=4 or filled)
		if tag in ["loft","reserve"]:new_groups[tag].visible=refined and shelf_b and tall and enabled_through>=2 and (tag=="loft" or filled)
		if tag in BAY_GROUPS and shelf_b:new_groups[tag].hide()
		if tag.begins_with("b01_") and not shelf_b:new_groups[tag].hide()
	wall_set.set_layout(refined and shelf_b and tall and enabled_through>=4)
	for row in old_signs:row.visible=not refined or enabled_through<5
	for item in dates:
		dates[item].visible=(day==0 if item=="all_stock" else item=="day"+str(maxi(day,1)))
	for slot in old_stock:
		var which=2 if slot.begins_with("rack") else 3
		shelf_items[slot]=display_stock[slot] if refined and enabled_through>=which else old_stock[slot]
		if refined and enabled_through>=2 and shelf_b and stock_b.has(slot):shelf_items[slot]=stock_b[slot]
	options.apply(self)
	ink.apply(pixel_b, wind05)
	layers.ceiling.get_node("Bulb").texture = OLD_BULB if old_bulb else BARE_BULB
	filament.visible = not old_bulb
	var lighting=refined and enabled_through>=6
	sun=wind05 if lighting else wind04
	room.get_node("Lighting/门口阳光").material=sun
	pollen.visible=lighting and dust
	warm_gradient.visible=lighting
	set_hour(daylight)

func set_hour(t:float) -> void:
	daylight=clampf(t,0.,1.)
	if integrated and not playing:wall_set.set_time(480+roundi(daylight*600.))
	if not integrated:return
	# Fade just the filament and its narrow rim; the room light still comes from the doorway.
	filament.self_modulate.a = smoothstep(.56, .94, daylight)
	if sun.shader==Wind:sun.set_shader_parameter("clock",clock)
	var body=shop.get_node("Clerk/Body")
	if refined and enabled_through>=6:
		wind05.set_shader_parameter("day",daylight)
		var evening=smoothstep(.56,1.,daylight)
		modulate=Color(1.,1.-.085*evening,1.-.155*evening)
		warm_gradient.modulate.a=.18+.24*evening+.13*(1.-daylight)
		var right=smoothstep(178.,437.,body.position.x)
		body.self_modulate=Color(.95+.11*right,.906+.096*right,.86+.09*right)
	else:
		modulate=Color.WHITE
		body.self_modulate=Color.WHITE
	pollen.queue_redraw()

func _process(dt:float) -> void:
	super._process(dt)
	if not integrated:return
	if wind and not playing:wall_set.advance(dt)
	if collect_flash>0:collect_flash=maxf(0.,collect_flash-dt)
	if wind or collect_flash>0:pollen.queue_redraw()

func draw_dust() -> void:
	# Sparse dust at the doorway only; don't scroll any furniture, tiles, or typography.
	for i in 20:
		var a=clock*.48+float(i)*11.2
		var t=sin(a*.86+i*.33)
		var x=428+posmod(i*47,153)+int(sin(a)*5.)
		var y=104+posmod(i*87,127)+int(t*4.0)-int((x-438)*.24)
		if x>503 and y<122:continue
		var alpha=.17+.40*maxf(0.,sin(a*1.4))
		pollen.draw_rect(Rect2(x,y,1,1),Color(1.,.91,.67,alpha))
	if collect_flash>0:
		var k=1.-collect_flash/.30
		for i in 3:
			var q=collect_anchor+Vector2((i-1)*(5+4*k),-8*k-2*i)
			pollen.draw_rect(Rect2(q.round(),Vector2(1,2)),Color(1,.78,.35,1.-k))

func _unhandled_key_input(event:InputEvent) -> void:
	if playing:return
	var e=event as InputEventKey
	if e and e.pressed and not e.echo:
		if e.keycode in [KEY_W,KEY_B,KEY_R,KEY_D]:choose_view(e.keycode);apply(layout);return
		if e.keycode==KEY_K:pixel_b=not pixel_b;apply(layout);return
		if e.keycode==KEY_G:tall=not tall;shelf_b=true;apply(layout);return
		if e.keycode==KEY_V:shelf_b=not shelf_b;apply(layout);return
		if e.keycode==KEY_T:set_hour(fposmod(daylight+.333,1.));return
	super._unhandled_key_input(event)
func choose_view(code:int) -> void:
	var current=wall_set.is_visible_in_tree() and not wall_set.legacy
	shelf_b=true;tall=true;refined=true;wall_set.enabled=true
	match code:
		KEY_W:
			wall_set.legacy=current
			options.previous_counter=false
		KEY_R:
			wall_set.legacy=false
			options.previous_counter=not options.previous_counter
			filled=true
		KEY_D:
			wall_set.legacy=false
			options.packed=not options.packed
			filled=true
		KEY_B:
			wall_set.legacy=false
			wall_set.paper_style=(wall_set.paper_style+1)%3
