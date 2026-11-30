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
uniform vec2 clearing_pos = vec2(700.0, 570.0);
uniform vec2 clearing_neg = vec2(700.0, 570.0);
uniform vec4 clearing_wobble = vec4(0.0);
uniform float clearing_exponent = 3.2;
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

float clearing_norm(vec2 p) {
	if (length(p) < 1.0) return 0.0;
	vec2 r = vec2(p.x >= 0.0 ? clearing_pos.x : clearing_neg.x, p.y >= 0.0 ? clearing_pos.y : clearing_neg.y);
	vec2 u = abs(p) / r;
	float n = pow(pow(u.x, clearing_exponent) + pow(u.y, clearing_exponent), 1.0 / clearing_exponent);
	float a = atan(p.y, p.x);
	float grow = 1.0 + clearing_wobble.x * (0.5 + 0.5 * sin(2.0 * a + clearing_wobble.y)) + clearing_wobble.z * (0.5 + 0.5 * sin(3.0 * a + clearing_wobble.w));
	return n / grow;
}

vec3 meadow(vec2 px, vec2 q) {
	float broad = paint_fbm(q / 46.0);
	float fine = paint_fbm(q / 23.0 + 13.0);
	vec3 c = grass_base;
	c = mix(c, grass_dark, paint_step(broad, 1.0 - dark_amount, 0.018, px));
	c = mix(c, grass_light, paint_step(1.0 - fine, 1.0 - light_amount, 0.018, px) * (1.0 - step(1.0 - dark_amount + 0.03, broad)));
	if (paint_hash(px) < 0.012) c = grass_speck;
	float pick;
	if (paint_flower(px, 24.0, flower_density, pick) > 0.5) {
		c = pick < 0.45 ? flower_a : (pick < 0.8 ? flower_b : flower_c);
	}
	return c;
}

vec3 paved(vec2 px, vec2 q, vec3 a, vec3 b, vec3 dark, vec3 line, float moss_amount, vec3 moss) {
	vec2 stone = paint_paving(q / 9.0);
	// Tone follows broad regions (like worn, sun-bleached areas), with only a
	// little per-stone variation, so the paving reads calm rather than noisy.
	float region = paint_fbm(q / 38.0 + 211.0) + (stone.y - 0.5) * 0.12;
	vec3 c = region < 0.47 ? a : (region < 0.62 ? b : dark);
	if (stone.x < 0.085) c = line;
	else if (stone.y > 0.93 && paint_hash(px + 2.7) < 0.12) c = line;
	float m = paint_fbm(q / 26.0 + 71.0);
	float moss_mask = paint_step(m, 1.0 - moss_amount, 0.02, px);
	// Grass creeps along the mortar first.
	if (stone.x < 0.12 && m > 1.0 - moss_amount - 0.08) moss_mask = 1.0;
	return mix(c, moss, moss_mask);
}

vec3 mottled(vec2 px, vec2 q, vec3 base, vec3 patch, vec3 dark, vec3 speck, float flowers) {
	float broad = paint_fbm(q / 40.0 + 5.0);
	float deep = paint_fbm(q / 26.0 + 29.0);
	vec3 c = base;
	c = mix(c, patch, paint_step(broad, 0.56, 0.018, px));
	c = mix(c, dark, paint_step(deep, 0.74, 0.018, px));
	if (floor_has_light) {
		float lit = paint_fbm(q / 22.0 + 151.0);
		c = mix(c, floor_light, paint_step(lit, 0.68, 0.018, px) * (1.0 - step(0.72, deep)));
	}
	float s = paint_hash(px + 9.0);
	if (s < 0.006) c = speck;
	float pick;
	if (flowers > 0.0 && paint_flower(px, 24.0, flowers, pick) > 0.5) {
		c = pick < 0.45 ? flower_a : (pick < 0.8 ? flower_b : flower_c);
	}
	return c;
}

void fragment() {
	vec2 px = floor((world + offset) / pixel);
	vec2 q = px * pixel / 3.0; // noise scales are authored in 3 world-px units
	float edge_noise = (paint_fbm(q / 18.0 + 3.3) - 0.5) * 2.0;
	// Small ragged bites so grass and beach edges look hand-broken, not smooth.
	float rough = (paint_noise(q / 3.5 + 50.0) - 0.5) * 0.7;

	// Beach: mottled peach sand with a few darker grains.
	vec3 c = sand_base;
	c = mix(c, sand_patch, paint_step(paint_fbm(q / 34.0 + 61.0), 0.6, 0.02, px));
	float grain = paint_hash(px + 31.0);
	if (grain < 0.008) c = sand_speck;
	else if (grain > 0.998) c = vec3(1.0);

	// Meadow, with a dithered edge where it meets the beach.
	float grass_edge = beach_width + (edge_noise + rough) * beach_wobble;
	float grass = paint_step(inland, grass_edge, 3.0, px);
	if (grass > 0.5) {
		c = meadow(px, q);
		if (rock_amount > 0.0) {
			float r = paint_fbm(q / 55.0 + 97.0);
			if (paint_step(r, 1.0 - rock_amount, 0.015, px) > 0.5 && inland > grass_edge + 60.0) {
				c = paved(px, q, vec3(0.761, 0.722, 0.753), vec3(0.659, 0.612, 0.659), vec3(0.541, 0.494, 0.557), vec3(0.420, 0.373, 0.451), 0.25, grass_base);
			}
		}
	}

	if (has_clearing) {
		// Solid core (covers the arena) plus outward lobes, then a fringe where
		// the floor breaks into patches that thin out into the meadow, and a few
		// grass tufts creeping back in at the very edge.
		float lobes = max(0.0, paint_fbm(q / 70.0 + 401.0) - 0.45) * 0.5;
		float n = clearing_norm(world) - lobes + edge_noise * 0.03;
		float patches = paint_fbm(q / 26.0 + 77.0);
		float on_floor = 1.0 - paint_step(n, 1.0, 0.012, px);
		if (on_floor < 0.5 && n < 1.5) {
			on_floor = paint_step(patches, 0.47 + (n - 1.0) / 0.5 * 0.33, 0.015, px);
		}
		if (on_floor > 0.5 && n > 0.94) {
			float tuft = paint_fbm(q / 17.0 + 303.0);
			if (paint_step(tuft, 0.7 - (n - 0.94) * 1.2, 0.015, px) > 0.5) on_floor = 0.0;
		}
		if (on_floor > 0.5) {
			if (floor_mode == 1) {
				c = paved(px, q, floor_base, floor_patch, floor_dark, floor_line, floor_moss_amount, floor_moss);
			} else {
				c = mottled(px, q, floor_base, floor_patch, floor_dark, floor_speck, floor_flowers);
				if (floor_mode == 2) {
					float pool = paint_noise(q / 34.0 + 133.0) * 0.8 + paint_noise(q / 9.0 + 7.0) * 0.2;
					if (pool > 0.69) c = vec3(0.455, 0.620, 0.745);
					else if (pool > 0.665) c = vec3(0.620, 0.733, 0.824);
					else if (pool > 0.65) c = floor_line;
				}
				if (floor_moss_amount > 0.0) {
					float m = paint_fbm(q / 30.0 + 71.0);
					c = mix(c, floor_moss, paint_step(m, 1.0 - floor_moss_amount, 0.02, px));
				}
			}
		}
	}
	COLOR = vec4(c, 1.0);
}
