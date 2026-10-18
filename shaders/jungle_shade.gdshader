shader_type canvas_item;
// Dappled shade under the jungle canopy: the floor is darker, with flecks of sunlight
// that sway as the wind moves the leaves overhead.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D mask : filter_linear;   // one texel per tile: how thick the canopy is
uniform vec2 map_size = vec2(1792.0, 1152.0);   // the map in world pixels
uniform float shade = 0.3;
uniform float flecks = 1.0;   // sunlight getting through (0 at night and under rain clouds)
uniform float wind = 0.3;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world);
	float m = texture(mask, p / map_size).r;
	vec2 sway = vec2(sin(TIME * (0.5 + wind)), cos(TIME * 0.37)) * (1.5 + wind * 4.0);
	float n = texture(noise, (p + sway) / 190.0).r * 0.65
		+ texture(noise, (p * 1.9 - sway * 0.7 + vec2(37.0, 11.0)) / 190.0).r * 0.35;
	float fleck = smoothstep(0.64, 0.69, n) * flecks;
	fleck = floor(fleck * 3.0 + 0.5) / 3.0;
	vec3 col = mix(vec3(0.07, 0.15, 0.1), vec3(1.0, 0.94, 0.68), fleck);
	COLOR = vec4(col, m * max(shade * (1.0 - fleck), fleck * 0.22));
}
