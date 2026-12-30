// Aperçu d'une tour avant de la construire : le vrai modèle, translucide et teinté.
// Le premier passage (fantome_fond) n'écrit que la profondeur : on ne voit pas l'intérieur du modèle.
shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled, diffuse_lambert, specular_disabled;

#include "gestes.gdshaderinc"

uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 teinte : source_color = vec4(0.5, 1.0, 0.5, 0.6);

varying flat float couche;

void vertex() {
	couche = UV2.x;
	animer(CUSTOM0, VERTEX, NORMAL);
}

void fragment() {
	vec3 c = texture(couleurs, vec3(UV, couche)).rgb * pow(COLOR.rgb * 2.0, vec3(2.2));
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.4) * teinte.rgb * 1.3;
	EMISSION = teinte.rgb * 0.10;
	ALPHA = teinte.a;
}
