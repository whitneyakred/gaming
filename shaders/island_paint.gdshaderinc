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
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(paint_hash(i), paint_hash(i + vec2(1.0, 0.0)), f.x),
		mix(paint_hash(i + vec2(0.0, 1.0)), paint_hash(i + vec2(1.0)), f.x), f.y);
}

// Three octaves: broad blob plus a little lumpy edge detail.
float paint_fbm(vec2 p) {
	return paint_noise(p) * 0.6 + paint_noise(p * 2.13 + 17.1) * 0.28 + paint_noise(p * 4.7 + 41.3) * 0.12;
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

// Voronoi paving: x = distance to the nearest edge (in cells), y = stone id hash.
vec2 paint_paving(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	float best = 8.0;
	float second = 8.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 n = vec2(float(x), float(y));
			vec2 jitter = vec2(paint_hash(cell + n), paint_hash(cell + n + 19.3)) * 0.8 + 0.1;
			float d = length(n + jitter - local);
			if (d < best) {
				second = best;
				best = d;
				id = paint_hash(cell + n + 5.5);
			} else if (d < second) {
				second = d;
			}
		}
	}
	return vec2(second - best, id);
}
