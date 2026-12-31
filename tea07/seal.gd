extends Node2D
## The shared press and the outgoing order are independent art states, not a game clock.
const POSITIONS := {"idle":Vector2.ZERO, "loaded":Vector2(2,2), "press":Vector2(-6,-4), "sealed":Vector2(2,2)}
const FLAVORS := ["薰衣草", "香芋", "草莓", "哈密瓜", "巧克力", "蓝莓"]
const TOPPINGS := ["珍珠", "椰果", "红豆", "布丁"]

func set_sealer(mode: String, flavor: int = 0) -> bool:
    if not POSITIONS.has(mode) or flavor < 0 or flavor >= FLAVORS.size():
        return false
    $Carrier.position = POSITIONS[mode]
    for layer in $Carrier.get_children():
        match layer.get_meta("role"):
            "loaded": layer.visible = mode != "idle" and layer.get_meta("value") == flavor
            "closed": layer.visible = mode == "sealed"
    $Head/ram.position = $Head/ram.get_meta("origin") + Vector2(0, 2 if mode == "press" else 0)
    $Head/leverUp.visible = mode != "press"
    $Head/leverDown.visible = mode == "press"
    return true

func set_pickup(flavor: int, extras: Array = []) -> bool:
    if flavor < -1 or flavor >= FLAVORS.size():
        return false
    var order: Array[int] = []
    for item in extras:
        if typeof(item) != TYPE_INT or item < 0 or item >= TOPPINGS.size() or flavor < 0:
            return false
        if item not in order:
            order.append(item)
    order.sort()
    for layer in $Pickup.get_children():
        var visible_part := flavor >= 0
        var value = layer.get_meta("value", -1)
        match layer.get_meta("role"):
            "flavor": visible_part = value == flavor
            "extra":
                var rank := order.find(value)
                visible_part = rank >= 0
                layer.position = layer.get_meta("origin") - Vector2(0, roundi(maxi(rank,0)*3.5))
        layer.visible = visible_part
    return true

func set_film(active: bool) -> void:
    $Sealer/reels.visible = active
    $Sealer/filmStrip.visible = active

func set_packing(straws: bool, bags: bool) -> void:
    $Pack/strawTin.visible = straws
    $Pack/takeawayBags.visible = bags

func show_finishing(active: bool) -> void:
    for group in [$Sealer,$Carrier,$Head,$Pack,$Pickup]:
        group.visible = active

func reset_art() -> void:
    $TeaShop06.reset_art()
    show_finishing(true)
    set_film(true)
    set_sealer("idle")
    set_packing(true, true)
    set_pickup(2,[0])
