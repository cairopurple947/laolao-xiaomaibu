extends RefCounted
## Only the sixth-day power cut changes the room. Preserve original pixel skins and visibility.
const DARK_LAYERS={
	"Street/门外街道":preload("res://summer/assets/outage_street.png"),
	"Street/门外树冠":preload("res://summer/assets/outage_leaves.png"),
	"Door/外开木门":preload("res://summer/assets/outage_door.png"),
	"Joinery/石门槛":preload("res://summer/assets/outage_sill.png"),
	"Joinery/木门框":preload("res://summer/assets/outage_casing.png"),
	"Floor/陶土地砖":preload("res://summer/assets/outage_tiles.png")
}
const SUN_PATHS=["Lighting/门口阳光","Lighting/室内反光","Door/木门受光","Joinery/门框受光"]
var active:=false
var textures:Dictionary={}
var visibility:Dictionary={}

func set_dark(store,on:bool):
	if on==active:return
	active=on
	if not on:
		for sprite in textures:sprite.texture=textures[sprite]
		for node in visibility:node.visible=visibility[node]
		textures.clear();visibility.clear()
		return
	for path in DARK_LAYERS:
		var sprite=store.room.get_node(path)
		textures[sprite]=sprite.texture
		sprite.texture=DARK_LAYERS[path]
	var layers=[store.pollen,store.filament,store.warm_gradient]
	for path in SUN_PATHS:layers.append(store.room.get_node(path))
	for node in layers:
		visibility[node]=node.visible;node.hide()
