shader_type canvas_item;
render_mode unshaded;
// Worn dirt path (Line2D, UV.y runs across the path). Dithered shoulders blend
// into the meadow; the path fades out where it reaches the minigame clearing.
#include "res://shaders/island_paint.gdshaderinc"

uniform float pixel = 1.25;
uniform vec3 path_base : source_color = vec3(0.894, 0.780, 0.698);
uniform vec3 path_light : source_color = vec3(0.945, 0.859, 0.796);
uniform vec3 path_speck : source_color = vec3(0.851, 0.737, 0.651);
uniform vec2 clearing_pos = vec2(700.0, 570.0);
uniform vec2 clearing_neg = vec2(700.0, 570.0);
uniform vec4 clearing_wobble = vec4(0.0);
uniform float clearing_exponent = 3.2;
uniform vec2 offset = vec2(0.0);

varying vec2 world;

float clearing_norm(vec2 p) {
	if (length(p) < 1.0) return 0.0;
	vec2 r = vec2(p.x >= 0.0 ? clearing_pos.x : clearing_neg.x, p.y >= 0.0 ? clearing_pos.y : clearing_neg.y);
	vec2 u = abs(p) / r;
	float n = pow(pow(u.x, clearing_exponent) + pow(u.y, clearing_exponent), 1.0 / clearing_exponent);
	float a = atan(p.y, p.x);
	float grow = 1.0 + clearing_wobble.x * (0.5 + 0.5 * sin(2.0 * a + clearing_wobble.y)) + clearing_wobble.z * (0.5 + 0.5 * sin(3.0 * a + clearing_wobble.w));
	return n / grow;
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 px = floor(world / pixel);
	vec2 q = px * pixel / 3.0;
	float n = clearing_norm(world);
	// Same floor outline as island_land (shares its noise via offset).
	vec2 lq = floor((world + offset) / pixel) * pixel / 3.0;
	float lobes = max(0.0, paint_fbm(lq / 70.0 + 401.0) - 0.45) * 0.5;
	float edge = (paint_fbm(lq / 18.0 + 3.3) - 0.5) * 2.0;
	if (n - lobes + edge * 0.03 < 0.97) discard;
	float across = abs(UV.y - 0.5) * 2.0 + (paint_noise(q / 6.0) - 0.5) * 0.25;
	if (across > 0.98) discard;
	if (across > 0.88 && paint_checker(px) > 0.5) discard;
	vec3 c = path_base;
	if (across < 0.35 && paint_noise(q / 11.0 + 7.0) > 0.55) c = path_light;
	if (paint_hash(px + 5.0) < 0.03) c = path_speck;
	COLOR = vec4(c, 1.0);
}
