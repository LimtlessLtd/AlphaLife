shader_type canvas_item;

// Pulsing gold/pink gradient border framing the screen edges while
// Alpha Life is active (see main.gd is_alpha_life). `intensity` is driven
// every frame from main._process rather than a one-shot tween, since this
// stays on for the whole power-up duration.
//
// Overclocked Rizz (.todo.md Mode Stacking & Secret Synergies) pushes
// `intensity` past its normal 0-1 range instead of using a second shader -
// anything above 1.0 blends the border toward hot magenta with its own
// faster pulse, reading as visibly "overloaded." Alpha itself stays clamped
// to 1.0 so the border's opacity never changes, only its color/pulse do.
uniform float intensity : hint_range(0.0, 2.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float edge_dist = min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y));
	float band = smoothstep(0.22, 0.0, edge_dist);
	float pulse = 0.65 + 0.35 * sin(TIME * 6.0);
	float scroll = fract(uv.x + uv.y + TIME * 0.15);
	vec3 gold_a = vec3(1.0, 0.82, 0.15);
	vec3 gold_b = vec3(1.0, 0.55, 0.85);
	vec3 col = mix(gold_a, gold_b, scroll);

	float overload = clamp(intensity - 1.0, 0.0, 1.0);
	vec3 overload_color = vec3(1.0, 0.2, 0.75);
	float overload_pulse = 0.6 + 0.4 * sin(TIME * 10.0);
	col = mix(col, overload_color, overload * overload_pulse);

	COLOR = vec4(col, band * clamp(intensity, 0.0, 1.0) * pulse);
}
