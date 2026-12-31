extends Node2D
## Artwork only. No orders, inventory deductions or sealing in stage 06.
const FLAVORS := ["薰衣草", "香芋", "草莓", "哈密瓜", "巧克力", "蓝莓"]
const TOPPINGS := ["珍珠", "椰果", "红豆", "布丁"]
const TAKEN := -1
const EMPTY := -2

func set_cup(side: String, flavor: int, cold: bool, extras: Array = []) -> bool:
    if side not in ["left", "right"] or flavor < EMPTY or flavor >= FLAVORS.size():
        return false
    var selected: Array[int] = []
    for item in extras:
        if typeof(item) != TYPE_INT or item < 0 or item >= TOPPINGS.size() or flavor < 0:
            return false
        if item not in selected:
            selected.append(item)
    selected.sort()
    var slot := $Left if side == "left" else $Right
    for layer in slot.get_children():
        var value = layer.get_meta("value", -1)
        match layer.get_meta("role"):
            "pad": layer.visible = true
            "vessel": layer.visible = flavor != TAKEN
            "flavor": layer.visible = flavor == value
            "temperature": layer.visible = flavor >= 0 and value == ("cold" if cold else "hot")
            "extra":
                var rank := selected.find(value)
                layer.visible = rank >= 0
                layer.position.y = int(layer.get_meta("original_y")) - roundi(maxi(0, rank) * 3.5)
    return true

func take_cup(side: String) -> bool:
    return set_cup(side, TAKEN, false)

func set_mix(item: int, level: String) -> bool:
    if item < 0 or item >= TOPPINGS.size() or level not in ["full", "low", "empty"]:
        return false
    for layer in $Mix.get_children():
        if layer.get_meta("role") == "mix%d" % item:
            layer.visible = layer.get_meta("value") == level
    return true

func show_station(active: bool) -> void:
    for group in [$Mix, $Left, $Right]:
        group.visible = active

func reset_art() -> void:
    $TeaShop05.reset_art()
    show_station(true)
    for i in TOPPINGS.size():
        set_mix(i,"full")
    set_cup("left", 0, true, [0])
    set_cup("right", 4, false, [3])
