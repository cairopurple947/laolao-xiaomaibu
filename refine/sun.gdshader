shader_type canvas_item;
render_mode blend_add, unshaded;
uniform sampler2D leaf_mask : filter_nearest, repeat_disable;
// The shared wind clock drives the fan and dust only, not the floor.
uniform float day = .43;
uniform float golden = 0.;
uniform float horizon = 0.;
uniform float nightfall = 0.;
void fragment() {
 vec4 beam=texture(TEXTURE,UV);
 vec2 p=UV/TEXTURE_PIXEL_SIZE;
 // Anchor the leaves to the tile pixels; fade this same mask as the beam lengthens.
 float mask=texture(leaf_mask,UV).a;
 float late=smoothstep(.57,1.0,day);
 beam.rgb*=mix(vec3(1.0,.99,.97),vec3(1.04,.80,.60),late);
 beam.a*= (1.-mask)*(.90+.15*sin(day*3.14159)-.08*late);
 // Coordinates follow the two edges of the actual sill. Lengthen the projection as the sun descends.
 if (golden>0.) {
  float slope=mix(.49,.39,horizon);
  float across=p.y-140.0+slope*(p.x-516.0);
  float t=across/(42.+98.*slope);
  float dist=516.+98.*t-p.x;
  float len=mix(285.,430.,horizon);
  float cone=smoothstep(.01,.036,t)*(1.-smoothstep(.965,.992,t))*smoothstep(-1.,4.,dist)*(1.-smoothstep(len-28.,len,dist));
  float leaf=mask*(1.-golden);
  float bars=1.-.81*(1.-smoothstep(.011,.023,abs(t-.34)))-.70*(1.-smoothstep(.008,.018,abs(t-.805)));
  float pool=cone*(1.-.79*leaf)*bars*(1.-.27*clamp(dist/len,0.,1.));
  vec3 fire=mix(vec3(1.,.59,.215),vec3(.99,.27,.135),horizon);
  vec3 sunset=fire*pool*(.95-.84*nightfall);
  beam=vec4(mix(beam.rgb*beam.a,sunset,golden),1.);
 }
 COLOR=beam;
}