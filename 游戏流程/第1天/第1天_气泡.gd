extends Node2D
## 客人头顶的泡泡和耐心条：每帧让主场景画一遍

var game: Node2D


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game != null and game.has_method("draw_bubbles"):
		game.draw_bubbles(self)
