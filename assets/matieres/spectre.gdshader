// Spectre : un linceul translucide, plus dense sur les bords, qui s'effiloche vers le bas.
// Le premier passage (fantome_fond) n'écrit que la profondeur : on ne voit pas l'intérieur du modèle.
shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

#include "matiere.gdshaderinc"
#include "gestes.gdshaderinc"

varying float hauteur;

void vertex() {
	couche = UV2.x;
	lueur = UV2.y;
	hauteur = VERTEX.y;
	animer(CUSTOM0, VERTEX, NORMAL);
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	haut = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	Matiere m = lire_matiere(UV, COLOR.rgb, 0.0);
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = m.couleur * mix(1.0, COLOR.a, 0.6);
	EMISSION = m.couleur * (0.22 + lueur) + vec3(0.30, 0.75, 1.0) * bord * 0.55 + vec3(1.0) * pose.w * 0.5;
	ALPHA = clamp((0.66 + bord * 0.3) * smoothstep(0.0, 0.15, hauteur) + step(0.5, lueur), 0.0, 0.95);
}
