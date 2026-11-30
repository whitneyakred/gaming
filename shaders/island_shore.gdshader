shader_type canvas_item;
render_mode unshaded;
// Stepped shallow-water bands around any generated coastline, in the painted
// island palette: a pale wave line on the sand, then light, mid and deep blue
// bands with checker-dithered edges, dithering out into the open ocean.
#include "res://shaders/island_paint.gdshaderinc"

uniform float pixel = 1.25;
uniform vec3 foam : source_color = vec3(0.851, 0.894, 0.929);
uniform vec3 shallow : source_color = vec3(0.620, 0.733, 0.824);
uniform vec3 middle : source_color = vec3(0.455, 0.620, 0.745);
uniform vec3 deeper : source_color = vec3(0.373, 0.518, 0.659);
uniform vec3 deepest : source_color = vec3(0.306, 0.361, 0.584);

varying vec2 ground;
varying float depth;

void vertex() {
	ground = VERTEX;
	depth = COLOR.r;
}

void fragment() {
	vec2 px = floor(ground / pixel);
	vec2 q = px * pixel / 3.0;
	// Lumpy offsets keep each band's edge irregular, like hand-drawn contours.
	float wobble = (paint_fbm(q / 22.0) - 0.5) * 0.16 + (paint_noise(q / 4.0 + 8.0) - 0.5) * 0.025;
	float band = depth + wobble;
	float b = 0.012;
	vec3 c = shallow;
	c = mix(c, middle, paint_step(band, 0.30, 0.006, px));
	c = mix(c, deeper, paint_step(band + (paint_fbm(q / 15.0 + 9.0) - 0.5) * 0.06, 0.52, 0.006, px));
	c = mix(c, deepest, paint_step(band, 0.72, 0.006, px));
	// Wave line hugging the sand, plus a broken second ripple further out.
	float near = depth + (paint_noise(q / 9.0) - 0.5) * 0.012;
	if (near > 0.004 && near < 0.0085) c = foam;
	float ripple = depth + (paint_fbm(q / 12.0 + 4.0) - 0.5) * 0.05;
	if (abs(ripple - 0.12) < 0.0022 && paint_noise(q / 5.0 + 2.0) > 0.42) c = foam;
	// Dither out into the ocean instead of a hard rim.
	float fade = paint_step(band, 0.9, 0.025, px);
	float alpha = 1.0 - fade;
	alpha *= 1.0 - step(0.985, depth);
	COLOR = vec4(c, alpha);
}
