shader_type canvas_item;
// Shadows of clouds drifting over the land, in soft pixel steps.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec2 drift = vec2(5.0, 1.5);   // world pixels per second
uniform float cover = 0.35;            // 0 = clear sky … 1 = overcast
uniform float strength = 0.16;         // how dark a shadow is
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 p = floor(world / 2.0) * 2.0;
	float n = texture(noise, (p - TIME * drift) / 720.0).r;
	float m = smoothstep(1.0 - cover, 1.0 - cover + 0.14, n);
	m = floor(m * 3.0 + 0.5) / 3.0;
	COLOR = vec4(0.1, 0.12, 0.24, m * strength);
}
