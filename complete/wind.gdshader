shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D leaf_mask : filter_nearest, repeat_disable;
uniform float clock = 0.0;
void fragment(){
 vec4 beam=texture(TEXTURE,UV);
 vec2 t=UV*vec2(640.,360.);
 vec2 air=vec2(1.6*sin(clock*1.17+t.y*.024)+.45*sin(t.y*.15+clock*2.65),.82*cos(clock*.94+t.x*.04));
 float a=texture(leaf_mask,UV+floor(air+.5)*TEXTURE_PIXEL_SIZE).a;
 beam.a *= 1.-a;
 COLOR=beam;
}