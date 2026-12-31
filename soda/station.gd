extends Node2D
## 只属于试装；瓶子从后箱到店员、顾客、前箱、回收，不改正式库存。
enum Hand { NONE, SEALED, OPEN }
const CAPACITY := 8
const STOCK = [preload("res://soda/assets/soda.png"), preload("res://soda/assets/soda_in.png")]
const CLEAR = [preload("res://soda/assets/empty.png"), preload("res://soda/assets/empty_in.png")]
var staged:=0
var full := CAPACITY
var empties := 0
var returned := 0
var expired := 0
var hand := Hand.NONE
var show_fronts := true
var show_bottles := true

func _ready() -> void:
	display()

func display() -> void:
	assert(full + staged + empties + expired + returned + int(hand != Hand.NONE) == CAPACITY)
	for row in [$Back,$Front]:
		for piece in row.get_children():
			match piece.get_meta("kind"):
				"stock":
					piece.texture = STOCK[int(show_fronts)]
					piece.visible = show_bottles and piece.get_meta("slot") <= full
				"return":
					piece.texture = CLEAR[int(show_fronts)]
					piece.visible = show_bottles and piece.get_meta("slot") <= empties
				"base": piece.visible = not show_fronts
				"well", "front": piece.visible = show_fronts

func act(command: String) -> bool:
	match command:
		"stage":
			if full==0 or hand!=Hand.NONE or staged!=0:return false
			full-=1;staged+=1
		"unstage":
			if staged!=1 or hand!=Hand.NONE:return false
			staged-=1;hand=Hand.SEALED
		"qishui":
			if full == 0 or hand != Hand.NONE: return false
			full -= 1
			hand = Hand.SEALED
		"qizi":
			if hand != Hand.SEALED: return false
			hand = Hand.OPEN
		"drink":
			if hand != Hand.OPEN: return false
			hand = Hand.NONE
			empties += 1
		"huishou":
			if empties == 0 or hand != Hand.NONE: return false
			returned += empties
			empties = 0
		"refill":
			expired = 0
			full = CAPACITY
			staged=0
			empties = 0
			returned = 0
			hand = Hand.NONE
		_: return false
	display()
	return true
# The shift reserves the oldest bottle when the word is complete. Removing a
# bottle from the blue crate never changes the bottle currently being served.
func remove_empty(n:int,paid:bool) -> bool:
	if n<=0 or n>empties:return false
	empties-=n
	if paid:returned+=n
	else:expired+=n
	display()
	return true
