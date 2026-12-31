extends Node2D
## The box stays on the shelf; each product and its contact shadow move together.
const LIMIT := 8
var taken := 0
func set_taken(amount:int) -> void:
	taken = clampi(amount,0,LIMIT)
	for part in get_children():
		var order: int = part.get_meta("take")
		part.visible = order==0 or order>taken
func take_one() -> bool:
	if taken==LIMIT: return false
	set_taken(taken+1)
	return true