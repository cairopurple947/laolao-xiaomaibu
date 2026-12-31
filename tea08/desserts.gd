extends Node2D
## Art-only display states. No sale, restocking or scoring side effects.
const CASES := {"milk": "Pudding", "tart": "Tarts"}
const SLOTS := 6

func set_piece(kind: String, slot: int, present: bool) -> bool:
    if not CASES.has(kind) or slot < 0 or slot >= SLOTS:
        return false
    var sprite := get_node("%s/%s_serve%d" % [CASES[kind],kind,slot]) as Sprite2D
    sprite.visible = present
    return true

func set_count(kind: String, count: int) -> bool:
    if not CASES.has(kind) or count < 0 or count > SLOTS:
        return false
    for slot in SLOTS:
        set_piece(kind, slot, slot < count)
    return true

func show_glass(kind: String, enabled: bool) -> bool:
    if not CASES.has(kind):
        return false
    for part in ["glass", "glints"]:
        get_node("%s/%s_%s" % [CASES[kind],kind,part]).visible = enabled
    return true

func show_case(kind: String, enabled: bool) -> bool:
    if not CASES.has(kind):
        return false
    get_node(CASES[kind]).visible = enabled
    return true

func reset_art() -> void:
    $TeaShop07.reset_art()
    for kind in CASES:
        show_case(kind,true)
        show_glass(kind,true)
        set_count(kind,SLOTS)

    set_piece("milk",2,false)
    set_piece("tart",3,false)
