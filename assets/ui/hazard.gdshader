shader_type spatial;
varying vec3 panel;

// Hazard Stripe finish: bold diagonal warning bands in safety orange and
// charcoal, with a thin cream pinstripe between them. Reads at a glance on
// the crane body without hiding the silhouette.
void vertex() {
	panel = VERTEX;
}

void fragment() {
	float band = fract((panel.x + panel.y * 0.6 + panel.z) * 2.4);
	float orange = smoothstep(0.00, 0.04, band) - smoothstep(0.46, 0.50, band);
	vec3 ink = vec3(0.075, 0.098, 0.129);
	vec3 safety = vec3(1.0, 0.459, 0.149);
	vec3 cream = vec3(1.0, 0.961, 0.875);
	float pin = smoothstep(0.50, 0.52, band) - smoothstep(0.56, 0.58, band);
	ALBEDO = mix(mix(ink, safety, orange), cream, pin);
	METALLIC = 0.18;
	ROUGHNESS = 0.42;
}
