// Aperçu d'un arbre avant de le poser dans l'éditeur : ses vraies feuilles, translucides et teintées.
shader_type spatial;
render_mode cull_disabled, depth_draw_always, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D feuilles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 teinte : source_color = vec4(0.8, 1.0, 0.8, 0.6);

global uniform vec4 climat_feuilles_b : source_color;

void fragment() {
	vec4 f = texture(feuilles, UV);
	if (f.a < 0.4) {
		discard;
	}
	ALBEDO = f.rgb * mix(climat_feuilles_b.rgb, vec3(0.5), 0.2) * (0.55 + COLOR.g * 0.9) * teinte.rgb * 1.3;
	EMISSION = teinte.rgb * 0.05;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALPHA = min(1.0, teinte.a + 0.2);
}
