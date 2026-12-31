shader_type canvas_item;
// The noon sun patches are baked into the pavement. Fade out just that contrast,
// keeping the original sprite coverage, the door and the separate canopy intact.
uniform float evening = 0.0;
uniform float dusk = 0.0;
varying vec4 tint;
void vertex() {
    tint = COLOR;
}
void fragment() {
    vec4 road = texture(TEXTURE, UV);
    if (evening > 0.0 && road.a > 0.0) {
        vec2 px = floor(UV / TEXTURE_PIXEL_SIZE);
        float depth = 140.0 + (px.x - 516.0) * 0.42857 - px.y;
        float spill = 1.0 - smoothstep(-12.0, 117.0, depth);
        // Soft reflection of the last light rather than a second silhouette.
        float rose = exp(-pow(abs((depth - 48.0) / 48.0), 2.0));
        vec3 late = mix(vec3(165.,117.,155.),vec3(252.,175.,116.),spill) + rose*vec3(23.,9.,-8.);
        vec3 violet = mix(vec3(106.,83.,148.),vec3(128.,92.,132.),spill) + rose*vec3(48.,7.,-3.);
        // Very low contrast broken grain, fixed to native pixels, not screen space.
        vec2 cell = vec2(floor((px.x + mod(px.y*7.,13.))/3.),px.y);
        float grain = fract(52.982*fract(dot(cell,vec2(.06711,.00584))))-.5;
        vec3 indirect = mix(late,violet,dusk) + grain*6.;
        road.rgb = mix(road.rgb, floor(indirect/3.0+.5)*3.0/255.0, evening);
    }
    COLOR = road*tint;
}
