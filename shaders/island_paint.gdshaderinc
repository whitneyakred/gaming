// Shared lightweight paint. One tiny seamless noise texture replaces repeated
// procedural noise evaluation at every screen pixel. No runtime ground baking.
uniform sampler2D paint_pattern : filter_linear, repeat_enable;
// Shared helpers for the hand-painted island look (Whitney's island art):
// flat palette regions, blobby edges, 50% checker dither between tones,
// sparse single-pixel specks and little "+" flowers. Everything is evaluated
// per chunky pixel, so edges stay crisp at any zoom.

float paint_hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float paint_noise(vec2 p) {
	return texture(paint_pattern, (p * 8.0 + 0.5) / 512.0).r;
}

// Three octaves: broad blob plus a little lumpy edge detail.
float paint_fbm(vec2 p) {
	return paint_noise(p);
}

float paint_checker(vec2 px) {
	return mod(px.x + px.y, 2.0);
}

// 0 below the threshold, 1 above, checkerboard inside a narrow band.
float paint_step(float value, float threshold, float band, vec2 px) {
	if (value < threshold - band) return 0.0;
	if (value > threshold + band) return 1.0;
	return paint_checker(px);
}

// 1 when this pixel is part of a small "+" flower centred in its cell.
float paint_flower(vec2 px, float cell, float density, out float pick) {
	vec2 id = floor(px / cell);
	pick = paint_hash(id + 91.7);
	if (paint_hash(id) > density) return 0.0;
	vec2 centre = id * cell + floor(vec2(paint_hash(id + 3.1), paint_hash(id + 7.9)) * (cell - 2.0)) + 1.0;
	vec2 d = abs(px - centre);
	return (d.x + d.y <= 1.0) ? 1.0 : 0.0;
}

// Simple staggered stones; no per-pixel nine-neighbour Voronoi search.
vec2 paint_paving(vec2 p) {
	p.x += mod(floor(p.y), 2.0) * 0.5;
	vec2 cell = floor(p);
	vec2 local = fract(p);
	vec2 edge = min(local, 1.0 - local);
	return vec2(min(edge.x, edge.y), paint_hash(cell + 5.5));
}
