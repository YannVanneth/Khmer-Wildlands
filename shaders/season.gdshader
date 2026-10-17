shader_type canvas_item;
// The dry season on the ground: green grass slowly yellows towards straw, and the
// first rains bring the green back. Only green pixels change (paths, water, sand don't).

uniform float dry = 0.0;   // 0 lush … 1 parched
uniform float wet = 0.0;   // raining: the roads and the sand darken

void fragment() {
	vec4 c = COLOR;
	float green = step(0.04, c.g - c.r) * step(c.b, c.g);
	vec3 straw = vec3(c.r * 1.22 + 0.03, c.g * 0.97, c.b * 0.78);
	c.rgb = mix(c.rgb, straw, green * dry * 0.6);
	float earth = step(c.b, c.g) * step(c.g, c.r) * (1.0 - green);   // warm path and sand pixels
	c.rgb = mix(c.rgb, c.rgb * vec3(0.8, 0.8, 0.86), earth * wet);
	COLOR = c;
}
