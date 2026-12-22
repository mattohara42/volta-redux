// Rain, but only where the sky can see it. `sheltered` is the level's cells,
// one texel each, white under a roof or inside stone (`GridRoom.indoors`).
shader_type canvas_item;

uniform sampler2D sheltered : filter_nearest, repeat_disable, hint_default_black;
// The level's size, art px, that `sheltered` covers.
uniform vec2 covers = vec2(1.0);

varying vec2 world_px;

void vertex() {
	world_px = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = world_px / covers;
	bool inside = at.x >= 0.0 && at.y >= 0.0 && at.x <= 1.0 && at.y <= 1.0;
	if (inside && texture(sheltered, at).r > 0.5) {
		discard;
	}
}
