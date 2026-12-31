extends Node2D

# Visual states only. Quantities, recipes and timers are deliberately not part of this scene.
const FLAVORS := ["薰衣草", "香芋", "草莓", "哈密瓜", "巧克力", "蓝莓"]
const SLOTS := ["powder0", "powder1", "powder2", "powder3", "powder4", "powder5", "ice", "pearls", "water", "cups", "refill"]
var levels := {}
var opened := true
var enabled := true

func set_stock(slot: String, amount: String) -> bool:
    if not slot in SLOTS or not amount in ["full", "low", "empty"]:
        return false
    levels[slot] = amount
    refresh()
    return true

func set_lid(is_open: bool) -> void:
    opened = is_open
    refresh()

func show_prep(active: bool) -> void:
    enabled = active
    refresh()

func reset_art() -> void:
    enabled = true
    levels.clear()
    opened = true
    $Clerk/clerkScale.hide()
    refresh()

func refresh() -> void:
    for sprite in find_children("*", "Sprite2D", true, false):
        if not sprite.has_meta("prep"):
            continue
        var slot := str(sprite.get_meta("stock", ""))
        var amount := str(levels.get(slot, "full"))
        var active := slot == "" or amount == str(sprite.get_meta("level", ""))
        if slot == "ice":
            active = active and opened
        match str(sprite.name):
            "cooler_shut": active = not opened
            "cooler_open": active = opened
            "iceScoop": active = opened and levels.get("ice", "full") != "empty"
            "steamHot": active = levels.get("water", "full") != "empty"
            "steamPot": active = levels.get("pearls", "full") != "empty"
            "bag0", "bag1": active = levels.get("refill", "full") == "full"
            "bag2": active = levels.get("refill", "full") != "empty"
        sprite.visible = enabled and active
