// Shared by land and paths: clipping must use the same clearing outline.
uniform vec2 clearing_pos = vec2(700.0, 570.0);
uniform vec2 clearing_neg = vec2(700.0, 570.0);
uniform vec4 clearing_wobble = vec4(0.0);
uniform float clearing_exponent = 3.2;

float clearing_norm(vec2 p) {
	if (length(p) < 1.0) return 0.0;
	vec2 r = vec2(p.x >= 0.0 ? clearing_pos.x : clearing_neg.x, p.y >= 0.0 ? clearing_pos.y : clearing_neg.y);
	vec2 u = abs(p) / r;
	float n = pow(pow(u.x, clearing_exponent) + pow(u.y, clearing_exponent), 1.0 / clearing_exponent);
	float a = atan(p.y, p.x);
	float grow = 1.0 + clearing_wobble.x * (0.5 + 0.5 * sin(2.0 * a + clearing_wobble.y)) + clearing_wobble.z * (0.5 + 0.5 * sin(3.0 * a + clearing_wobble.w));
	return n / grow;
}


float clearing_distance(vec2 p, vec2 q) {
 // This inner rectangle is strictly inside the solid court, even at the
 // maximum edge-noise offset. Avoid outline work across its interior.
 vec2 r = vec2(p.x >= 0.0 ? clearing_pos.x : clearing_neg.x, p.y >= 0.0 ? clearing_pos.y : clearing_neg.y);
 if (all(lessThan(abs(p)/r,vec2(0.74)))) return 0.0;
 float lobes = max(0.0, paint_noise(q / 70.0 + 401.0) - 0.45) * 0.5;
 float edge = (paint_noise(q / 18.0 + 3.3) - 0.5) * 2.0;
 return clearing_norm(p) - lobes + edge * 0.03;
}
