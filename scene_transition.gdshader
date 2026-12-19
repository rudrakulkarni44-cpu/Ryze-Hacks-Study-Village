shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 transition_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float softness : hint_range(0.001, 0.5) = 0.08;
uniform bool use_iris_wipe = true;

void fragment() {
	float mask = 0.0;

	if (use_iris_wipe) {
		// Aspect-corrected distance from screen center for a circular wipe
		vec2 centered = (UV - 0.5) * vec2(1.7777778, 1.0);
		float dist = length(centered) * 1.45;
		float radius = mix(1.5, 0.0, progress);
		mask = smoothstep(radius - softness, radius + softness, dist);
	} else {
		mask = progress;
	}

	COLOR = vec4(transition_color.rgb, transition_color.a * clamp(mask, 0.0, 1.0));
}