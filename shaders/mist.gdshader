shader_type canvas_item;
// Morning mist lying low over the water and the flooded fields.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D mask : filter_linear;   // one texel per tile: 1 over water and paddy
uniform vec2 map_size = vec2(1792.0, 1152.0);   // the map in world pixels
uniform float amount = 0.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world / 2.0) * 2.0;
	float n = texture(noise, (p + vec2(TIME * 4.0, sin(TIME * 0.13) * 10.0)) / 420.0).r;
	float m = texture(mask, p / map_size).r;
	float a = smoothstep(0.38, 0.78, n) * m * amount;
	a = floor(a * 6.0 + 0.5) / 6.0;
	COLOR = vec4(0.95, 0.96, 1.0, a * 0.42);
}
