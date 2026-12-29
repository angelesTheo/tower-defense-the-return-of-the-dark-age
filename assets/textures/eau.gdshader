// Eau des lacs et des mares : deux couches du motif « eau.png » (Material Maker) glissent l'une sur
// l'autre. Le seuil net donne des reflets dessinés, sans flou, à toutes les tailles.
shader_type spatial;
render_mode specular_disabled;

uniform vec3 deep : source_color;
uniform vec3 light : source_color;
uniform sampler2D pattern : repeat_enable, filter_linear_mipmap;

varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float a = texture(pattern, ground * 0.32 + vec2(TIME * 0.012, TIME * 0.008)).r;
	float b = texture(pattern, ground * 0.27 - vec2(TIME * 0.010, TIME * 0.013)).r;
	float v = max(a, b) + 0.35 * min(a, b);
	float w = fwidth(v) + 0.01;
	ALBEDO = mix(deep, light, 0.45 * smoothstep(0.98 - w, 0.98 + w, v));
	ROUGHNESS = 0.85;
}
