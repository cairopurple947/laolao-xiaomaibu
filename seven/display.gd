extends RefCounted
## Selected 08 layout, rendered on the real glass case behind customers and the noodle table.
const MORE=preload("res://seven/stock.json")
const CHOSEN=preload("res://seven/approved.json")
var packed:=true
var previous_counter:=false
var rows:Dictionary={}
var magazines:=Node2D.new()
var till:=Node2D.new()
var suppressed:Dictionary={}
var anchors:Dictionary={}

func sprite(parent:Node,path:String,pos:Vector2,title:String) -> Sprite2D:
	var s=Sprite2D.new()
	s.texture=load("res://"+path)
	s.centered=false
	s.name=title
	parent.add_child(s)
	s.global_position=pos
	return s

func bind(store) -> void:
	for item in MORE.data:
		var key=item.group
		if not rows.has(key):
			var node=Node2D.new()
			node.name="RearStock_"+key
			var edge=store.new_groups["reserve" if key=="loft" else "b01_"+key]
			edge.get_parent().add_child(node)
			edge.get_parent().move_child(node,edge.get_index())
			rows[key]=node
		var p=Vector2(item.xy[0],item.xy[1])
		sprite(rows[key],item.shadow,p,item.name+"Drop")
		sprite(rows[key],item.texture,p,item.name)
	var counter=store.shop.get_node("Case")
	till.name="JarsAndScale"
	magazines.name="MagazineRack"
	counter.add_child(till)
	counter.add_child(magazines)
	for prop in CHOSEN.data.parts:
		var group=till if prop.group=="Surface" else magazines
		var item=sprite(group,prop.image,Vector2(prop.xy[0],prop.xy[1]),prop.name)
		anchors[item]=item.position
	till.hide()
	magazines.hide()

func restore() -> void:
	for node in suppressed:node.visible=suppressed[node]
	suppressed.clear()
	till.hide()
	magazines.hide()

func mute(node:CanvasItem) -> void:
	suppressed[node]=node.visible
	node.hide()

func apply(store) -> void:
	var current=store.refined and store.shelf_b and store.tall and store.enabled_through>=4 and not store.wall_set.legacy
	for row in rows.values():row.visible=current and packed and store.filled
	if not current or (not store.playing and previous_counter):return
	# Keep actual glass, all eight case slots, B appliances, real red/blue crates and fair table.
	for tag in ["basket","till","surface"]:mute(store.layers[tag])
	for tag in ["coins","paper"]:mute(store.new_groups[tag])
	var offset=CHOSEN.data.noodle_offset if store.station.desk.visible else CHOSEN.data.rack_offset
	magazines.position=Vector2(offset[0],offset[1])
	magazines.show()
	for prop in till.get_children():
		prop.position=anchors[prop]
		if store.art.box.visible:
			var nudge=CHOSEN.data.with_warmer.get(str(prop.name).trim_suffix("Contact"),[0,0])
			prop.position+=Vector2(nudge[0],nudge[1])
	till.visible=store.filled

func nearest_jar(foot:Vector2) -> Vector2:
	var best=Vector2.ZERO
	var dist=INF
	for key in CHOSEN.data.jar_lip:
		var jar=till.get_node(key)
		if not jar.is_visible_in_tree():continue
		var lip=CHOSEN.data.jar_lip[key]
		var point=jar.global_position+Vector2(lip[0],lip[1])
		var cost=absf(foot.x-(point.x-13.))
		if cost<dist:
			dist=cost
			best=point
	return best
