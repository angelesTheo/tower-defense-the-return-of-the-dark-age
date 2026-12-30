// Spectre : un linceul translucide, plus dense sur les bords, qui s'effiloche vers le bas.
// Le premier passage (fantome_fond) n'écrit que la profondeur : on ne voit pas l'intérieur du modèle.
shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

#include "matiere.gdshaderinc"
#include "gestes.gdshaderinc"

uniform float ombre = 0.0; // 1 : ombre d'un chef vaincu, presque noire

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
	vec3 c = mix(m.couleur, vec3(0.035, 0.02, 0.06) + m.couleur * 0.12, ombre);
	ALBEDO = c * mix(1.0, COLOR.a, 0.6);
	vec3 halo = mix(vec3(0.30, 0.75, 1.0), vec3(0.55, 0.16, 1.0), ombre);
	EMISSION = c * (0.22 + lueur) + halo * bord * mix(0.55, 0.9, ombre) + vec3(1.0) * pose.w * 0.5;
	ALPHA = clamp((0.66 + bord * 0.3) * smoothstep(0.0, 0.15, hauteur) + step(0.5, lueur), 0.0, 0.95);
}
