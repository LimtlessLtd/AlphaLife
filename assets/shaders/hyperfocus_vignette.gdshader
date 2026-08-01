shader_type canvas_item;

// Hyperfocus (.todo.md Mode Stacking & Secret Synergies) - a clean, tight
// radial dark vignette that closes in around center as `intensity` climbs,
// distinct from edge_vignette.gdshader's scratchy-noise edge treatment used
// for Stinky Mode/fail reactions - this is meant to read as heightened
// focus, not damage/punishment, so no noise or color tint, just darkness
// closing in while the game underneath keeps moving at full speed.
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered * vec2(1.0, 1.2));
	float inner = mix(0.62, 0.24, intensity);
	float outer = mix(0.95, 0.58, intensity);
	float vignette = smoothstep(inner, outer, dist);
	COLOR = vec4(0.0, 0.0, 0.0, vignette * intensity * 0.92);
}
