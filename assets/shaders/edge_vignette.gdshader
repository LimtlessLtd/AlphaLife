shader_type canvas_item;

// Pulsing scratchy-noise vignette hugging the screen edges - used for the
// "ew stinky" fail reaction (see fail_feedback.gd). `intensity` is tweened
// 1.0 -> 0.0 by main.flash_edges() to fade it out, same pattern as
// main.flash_screen()'s flat-color tween.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.15, 0.9, 0.35, 1.0);

float _rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float edge_dist = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float vignette = smoothstep(0.32, 0.0, edge_dist);
	float noise = _rand(floor(uv * vec2(240.0, 160.0)) + vec2(TIME * 40.0, 0.0));
	vec3 col = mix(tint.rgb, vec3(noise), 0.45);
	COLOR = vec4(col, vignette * intensity * 0.85);
}
