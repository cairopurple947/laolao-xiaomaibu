extends RefCounted
## Native 640×360 sprites. Cache both skins once; no viewport shader or extra scene copy.
const VARIANTS = preload("res://pixel10/variants.json")
const MASK = "room/assets/leaves.png"
var sprites: Dictionary = {}
var old_mask: Texture2D
var leaf_ink: Texture2D
var enabled := false

func bind(store) -> void:
	var found := {}
	for node in store.find_children("*", "Sprite2D", true, false):
		if not node.texture: continue
		var key: String = node.texture.resource_path.trim_prefix("res://")
		if not VARIANTS.data.has(key): continue
		var ink: Texture2D = load("res://" + VARIANTS.data[key])
		assert(ink.get_size() == node.texture.get_size())
		sprites[node] = [node.texture, ink]
		found[key] = true
	old_mask = store.wind05.get_shader_parameter("leaf_mask")
	leaf_ink = load("res://" + VARIANTS.data[MASK])
	found[MASK] = true
	for path in VARIANTS.data:
		if not found.has(path): push_error("Unbound style layer: " + path)
	print("STYLE: ", sprites.size(), " sprites + leaf mask, ", found.size(), " source textures bound")

func apply(use_ink:bool, light:ShaderMaterial) -> void:
	if enabled == use_ink: return
	enabled = use_ink
	for node in sprites:
		node.texture = sprites[node][int(enabled)]
	light.set_shader_parameter("leaf_mask", leaf_ink if enabled else old_mask)
