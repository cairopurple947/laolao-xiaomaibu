shader_type canvas_item;
render_mode blend_add, unshaded;
// The door projection and the shadow mask are separate. No UV warp on the floor.
uniform sampler2D leaf_mask : filter_nearest, repeat_disable;
uniform bool show_leaf_shadow = true;
void fragment(){
    vec4 shaft = texture(TEXTURE,UV);
    if (show_leaf_shadow) shaft.a *= 1.0 - texture(leaf_mask,UV).a;
    COLOR = shaft;
}
