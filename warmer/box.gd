extends Node2D
## The clean tray has either three evenly spaced channels or five narrow channels.
const THREE := [0,2,4]
const FIVE := [0,1,2,3,4]
var style := "A"
var capacity := 3
var stock := [true,false,false,false,true]
var lamp := true
var cover := true
var contact := true
var collected := 0
var transferred := 0

func _ready() -> void:
	display()

func positions() -> Array:
	return THREE if capacity==3 else FIVE

func reset(amount: int) -> void:
	stock.fill(false)
	for i in range(mini(capacity, amount)): stock[positions()[i]]=true
	collected=0
	transferred=0
	display()

func resize_tray(to: int) -> bool:
	var count := stock.count(true)
	if to not in [3,5] or count>to: return false
	if to==capacity: return true
	capacity=to
	if to==3:
		stock.fill(false)
		for i in count: stock[THREE[i]]=true
	display()
	return true

func store_from(grill, slot: int) -> bool:
	if not visible or slot not in [0,1,2] or grill.mode[slot]!="ready": return false
	for dest in positions():
		if not stock[dest]:
			# Moving a cooked item is not a sale. Never consume it if every slot is full.
			grill.mode[slot]="empty"
			grill.seconds[slot]=0.0
			grill.display()
			stock[dest]=true
			transferred+=1
			display()
			return true
	return false

func take(index: int = -1) -> bool:
	if not visible: return false
	if index == -1: index=stock.find(true)
	if index not in positions() or not stock[index]: return false
	stock[index]=false
	collected+=1
	display()
	return true

func display() -> void:
	for part in get_children():
		var skin: String = part.get_meta("style")
		var kind: String = part.get_meta("kind")
		var slot: int = part.get_meta("slot")
		part.visible = skin=="*" or skin==style
		if not part.visible: continue
		match kind:
			"contact": part.visible=contact
			"shade","food": part.visible=stock[slot]
			"rack": part.visible=slot==capacity
			"lamp": part.visible=lamp
			"cover": part.visible=cover
			"strip": part.visible=cover and lamp