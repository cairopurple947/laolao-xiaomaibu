extends Node2D
## Day 4 visual states only. No action keys, timers or stock deductions.
const PHASES := ["open", "poured", "closed", "ready", "bagged"]
const LEVELS := ["empty", "low", "full"]
var phase := "ready"
var batter := "full"
var bag_count := 3
var steam := true

func set_iron(value: String) -> bool:
    if not PHASES.has(value):
        return false
    phase = value
    _refresh()
    return true

func set_batter(value: String) -> bool:
    if not LEVELS.has(value):
        return false
    batter = value
    _refresh()
    return true

func set_bags(value: int) -> bool:
    if value < 0 or value > 3:
        return false
    bag_count = value
    _refresh()
    return true

func set_steam(enabled: bool) -> void:
    steam = enabled
    _refresh()

func show_station(enabled: bool) -> void:
    for section in [$Iron, $Batter, $Packing]:
        section.visible = enabled

func _refresh() -> void:
    for group in [$Iron, $Batter, $Packing]:
        for part in group.get_children():
            var enabled: bool = not part.has_meta("when") or phase in part.get_meta("when")
            var option := str(part.get_meta("option", ""))
            if option == "steam":
                enabled = enabled and steam
            elif option.begins_with("bag"):
                enabled = int(option.right(1)) >= 3 - bag_count
            elif option != "":
                enabled = option == batter
            part.visible = enabled

func reset_art() -> void:
    $TeaShop08.reset_art()
    phase = "ready"
    batter = "full"
    bag_count = 3
    steam = true
    show_station(true)
    _refresh()
