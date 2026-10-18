shader_type canvas_item;
// Plants swaying in the wind: the top of the sprite leans, its base stays rooted.
// One material is shared by every plant; Atmosphere sets `strength` from the weather.

uniform float strength = 0.5;   // pixels the top of a 40 px plant moves
uniform float speed = 1.3;

void vertex() {
	vec2 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float lift = clamp(-VERTEX.y / 40.0, 0.0, 1.6);
	float phase = origin.x * 0.07 + origin.y * 0.031;
	float gust = sin(TIME * speed + phase) + 0.45 * sin(TIME * speed * 2.3 + phase * 1.7);
	VERTEX.x += gust * strength * lift;
}
