extends RefCounted
## 同一拼音对应同一包商品。货签和递货共用小图；气泡用大图，均按整数像素显示。
const INDEX = preload("res://游戏流程/第1天/商品包装/包装索引.json")
const ORDER = preload("res://游戏流程/第1天/商品包装/点单包装.png")
const HAND = preload("res://游戏流程/第1天/商品包装/手持包装.png")
var orders := {}
var hand := {}

func _init():
	for word in INDEX.data:
		var entry: Array = INDEX.data[word]
		var cell = Vector2(entry[0], entry[1])
		orders[word] = _region(ORDER, cell, 36)
		hand[word] = _region(HAND, cell, 14)

func _region(sheet: Texture2D, cell: Vector2, side: int) -> AtlasTexture:
	var tile = AtlasTexture.new()
	tile.atlas = sheet
	tile.region = Rect2(cell * side, Vector2.ONE * side)
	tile.filter_clip = true
	return tile
