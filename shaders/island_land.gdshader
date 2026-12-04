shader_type canvas_item;
render_mode unshaded;
// Whole-island ground in the hand-painted palette: beach, meadow, optional flat
// stone patches and the themed minigame clearing. COLOR.r carries the inland
// distance from the generated coastline (world px / 1000), so any random
// coastline gets a natural, dithered beach edge.
#include "res://shaders/island_paint.gdshaderinc"

uniform float pixel = 1.25;
uniform vec2 offset = vec2(0.0);

group_uniforms beach;
uniform float beach_width = 150.0;
uniform float beach_wobble = 45.0;
uniform vec3 sand_base : source_color = vec3(0.945, 0.859, 0.796);
uniform vec3 sand_patch : source_color = vec3(0.894, 0.780, 0.698);
uniform vec3 sand_speck : source_color = vec3(0.851, 0.737, 0.651);

group_uniforms meadow;
uniform vec3 grass_base : source_color = vec3(0.435, 0.561, 0.447);
uniform vec3 grass_dark : source_color = vec3(0.310, 0.420, 0.369);
uniform vec3 grass_light : source_color = vec3(0.580, 0.682, 0.533);
uniform vec3 grass_speck : source_color = vec3(0.337, 0.424, 0.365);
uniform float dark_amount = 0.32;
uniform float light_amount = 0.22;
uniform float flower_density = 0.10;
uniform vec3 flower_a : source_color = vec3(0.878, 0.627, 0.651);
uniform vec3 flower_b : source_color = vec3(0.976, 0.745, 0.745);
uniform vec3 flower_c : source_color = vec3(0.851, 0.894, 0.929);
uniform float rock_amount = 0.0;

group_uniforms clearing;
uniform bool has_clearing = false;
#include "res://shaders/island_clearing.gdshaderinc"
// 0 mottled (sand/meadow/forest/dirt), 1 paved stones, 2 marsh with puddles.
uniform int floor_mode = 0;
uniform vec3 floor_base : source_color = vec3(0.945, 0.859, 0.796);
uniform vec3 floor_patch : source_color = vec3(0.894, 0.780, 0.698);
uniform vec3 floor_dark : source_color = vec3(0.851, 0.737, 0.651);
uniform vec3 floor_speck : source_color = vec3(1.0);
uniform vec3 floor_line : source_color = vec3(0.420, 0.373, 0.451);
uniform vec3 floor_light : source_color = vec3(0.580, 0.682, 0.533);
uniform bool floor_has_light = false;
uniform vec3 floor_moss : source_color = vec3(0.435, 0.561, 0.447);
uniform float floor_moss_amount = 0.0;
uniform float floor_flowers = 0.0;

varying vec2 world;
varying float inland;

void vertex() {
	world = VERTEX;
	inland = COLOR.r * 1000.0;
}

void fragment() {
 vec2 px = floor((world + offset) / pixel);
 vec2 q = px * pixel / 3.0;
 float broad = paint_noise(q / 40.0);
 float fine = paint_noise(q / 18.0 + 31.0);
 float grain = paint_hash(px);
 float grass = paint_step(inland, beach_width + (fine - 0.5) * beach_wobble, 3.0, px);
 vec3 c = mix(sand_base, sand_patch, paint_step(broad, 0.6, 0.02, px));
 if (grass > 0.5) {
  c = mix(grass_base, grass_dark, paint_step(broad, 1.0-dark_amount, 0.02, px));
  if (fine < light_amount) c = grass_light;
 }
 if (has_clearing) {
  // Skip clearing math outside its maximum footprint. Paths use this exact
  // boundary too, so their ends overlap the solid floor instead of stopping short.
  vec2 radius = max(clearing_pos,clearing_neg)*1.7;
  float n = 2.0;
  if (all(lessThan(abs(world),min(clearing_pos,clearing_neg)*0.74))) n = 0.0;
  else if (all(lessThan(abs(world),radius))) n = clearing_distance(world,q);
  float floor_mask = 1.0-paint_step(n,1.04,0.04,px);
  if (floor_mask > 0.5) {
   c = mix(floor_base,floor_patch,paint_step(broad,0.56,0.02,px));
   if (fine > 0.74) c = floor_dark;
   if (floor_has_light && fine < 0.26) c = floor_light;
   if (floor_mode == 1) {
    vec2 stone = paint_paving(q/9.0);
    if (stone.x < 0.085) c = floor_line;
   } else if (floor_mode == 2 && fine > 0.69) {
    c = vec3(0.455,0.620,0.745);
   }
  }
 }
 if (grain < 0.006) c *= 0.9;
 else if (grain > 0.998) c = mix(c,vec3(1.0),0.55);
 COLOR = vec4(c,1.0);
}
