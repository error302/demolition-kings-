shader_type spatial;
varying vec3 panel;

void vertex() {
	panel = VERTEX;
}

void fragment() {
	float tide = fract(panel.y * 1.6 + 0.10 * sin(4.0 * (panel.x + panel.z)));
	float stripe = smoothstep(0.30, 0.33, tide) - smoothstep(0.43, 0.46, tide);
	ALBEDO = mix(vec3(0.01, 0.44, 0.51), vec3(1.0, 0.76, 0.39), stripe);
	METALLIC = 0.24;
	ROUGHNESS = 0.34;
}
