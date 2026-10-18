shader_type canvas_item;
// Sunlight on the water: slow bright ripple lines and tiny pixel glints on the blue
// pixels of water and flooded-paddy tiles (foam, dikes and rails are left alone).
// Works in world pixels, so the glints stay on the pixel grid like the art.

uniform float glint = 1.0;   // 0 at night; lower under clouds
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec4 c = COLOR;   // already the texture colour times the modulate
	float watery = step(0.05, c.b - c.r) * step(c.r, 0.8);
	vec2 px = floor(world);
	float wave = sin(px.x * 0.31 + px.y * 0.83 - TIME * 1.4) * sin(px.y * 0.21 + px.x * 0.05 - TIME * 0.6);
	float ripple = step(0.93, wave) * 0.09;
	float sparkle = step(0.9988, hash(px + vec2(floor(TIME * 2.5), 0.0))) * 0.45;
	c.rgb += watery * glint * (ripple + sparkle) * vec3(1.0, 1.0, 0.93);
	COLOR = c;
}
