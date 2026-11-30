shader_type canvas_item;
render_mode unshaded;
uniform float motion = 1.0;
varying vec4 speck;
void vertex() {
    float phase = INSTANCE_CUSTOM.r * 6.283;
    VERTEX += vec2(sin(TIME*0.35+phase)*5.0,cos(TIME*0.27+phase)*3.0)*motion;
    speck = COLOR;
    speck.a *= 0.4+0.6*max(0.0,sin(TIME*0.8+phase));
}
void fragment() {
    float pixel = step(abs(UV.x-0.5)+abs(UV.y-0.5),0.55);
    COLOR = vec4(speck.rgb,speck.a*pixel);
}
