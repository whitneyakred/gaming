shader_type canvas_item;
render_mode unshaded;
// Worn dirt path (Line2D, UV.y runs across the path). Dithered shoulders blend
// into the meadow; the path fades out where it reaches the minigame clearing.
#include "res://shaders/island_paint.gdshaderinc"

uniform float pixel = 1.25;
uniform vec3 path_base : source_color = vec3(0.894, 0.780, 0.698);
uniform vec3 path_light : source_color = vec3(0.945, 0.859, 0.796);
uniform vec3 path_speck : source_color = vec3(0.851, 0.737, 0.651);
#include "res://shaders/island_clearing.gdshaderinc"
uniform vec2 offset = vec2(0.0);
uniform bool clip_at_clearing = true;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 px = floor(world / pixel);
	vec2 q = px * pixel / 3.0;
	vec2 lq = floor((world + offset) / pixel) * pixel / 3.0;
 // Stop only inside the solid floor. The small overlap prevents a grass gap.
 float fade = 1.0;
 if (clip_at_clearing) {
  fade = smoothstep(0.84,1.10,clearing_distance(world,lq));
  if (fade <= 0.0) discard;
 }
	float across = abs(UV.y - 0.5) * 2.0 + (paint_noise(q / 6.0) - 0.5) * 0.25;
	if (across > 0.98) discard;
	if (across > 0.88 && paint_checker(px) > 0.5) discard;
	vec3 c = path_base;
	if (across < 0.35 && paint_noise(q / 11.0 + 7.0) > 0.55) c = path_light;
	if (paint_hash(px + 5.0) < 0.03) c = path_speck;
	COLOR = vec4(c, fade);
}
