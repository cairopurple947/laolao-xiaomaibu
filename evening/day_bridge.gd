extends "res://play/main.gd"
# Bridge only. All recipe and shift logic remains in the frozen daytime version.
func handle(code:int) -> void:
    if mode=="intro" and code in [KEY_ESCAPE,KEY_F10]:
        get_parent().return_to_pc(false);return
    if mode=="end" and code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:
        get_parent().return_to_pc(true);return
    super.handle(code)
