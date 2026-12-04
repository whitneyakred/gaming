shader_type canvas_item;
render_mode unshaded;
uniform sampler2D cover_atlas : source_color, filter_nearest, repeat_disable;
uniform sampler2D rock_atlas : source_color, filter_nearest, repeat_disable;
uniform vec4 rock_region_a;
uniform vec4 rock_region_b;
uniform vec4 rock_region_c;
varying float kind;
uniform float wind_strength = 1.0;
varying vec2 cell;
varying vec4 tint;
void vertex() {
    kind = INSTANCE_CUSTOM.r;
    cell = vec2(mod(INSTANCE_CUSTOM.r,4.0),floor(INSTANCE_CUSTOM.r/4.0));
    tint = COLOR;
    float crown = UV.y;
    if (kind != 5.0 && kind < 8.0) VERTEX.x += floor(sin(TIME*1.4+INSTANCE_CUSTOM.g*6.283)*2.0*wind_strength)*crown*crown/64.0;
}
void fragment() {
    // Keep cell edges out of the neighbouring sprite and discard soft generator halos.
    vec2 uv = (cell + mix(vec2(0.01),vec2(0.99),vec2(UV.x,1.0-UV.y)))/vec2(4.0,2.0);
    vec4 plant = texture(cover_atlas,uv);
    if (kind >= 8.0) {
        vec4 region = kind < 8.5 ? rock_region_a : (kind < 9.5 ? rock_region_b : rock_region_c);
        plant = texture(rock_atlas, region.xy + vec2(UV.x,1.0-UV.y)*region.zw);
    }
    if (plant.a < 0.55) { discard; }
    COLOR = vec4(plant.rgb*tint.rgb,plant.a*tint.a);
}
