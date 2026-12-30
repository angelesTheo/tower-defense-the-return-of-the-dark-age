// Matière commune à tous les modèles du jeu : une seule planche de textures peintes
// (couleurs + reliefs), dont chaque face choisit la case.
//   UV    : position dans la texture (répétée)
//   UV2   : x = numéro de la matière, y = lueur (fenêtres éclairées ; au-delà de 2 : flamme qui
//           vacille) ou, si négatif, souplesse d'une étoffe au vent (en mètres)
//   COLOR : rgb = teinte (0,5 = couleur d'origine), a = ombre des creux
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

#include "matiere.gdshaderinc"

global uniform float climat_vent;

void vertex() {
	couche = UV2.x;
	lueur = max(UV2.y, 0.0);
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 pousse = vec3(0.0);
	if (UV2.y < -0.0001) {
		float t = TIME * 2.4;
		pousse = vec3(sin(t + monde.x * 3.0 + monde.y * 6.0), 0.3 * sin(t * 1.3 + monde.x * 4.0),
				cos(t * 0.8 + monde.z * 3.0 + monde.y * 5.0)) * -UV2.y * climat_vent;
	} else if (UV2.y > 2.0) {
		float t = TIME * 9.0;
		pousse = vec3(sin(t - monde.y * 40.0 + monde.x * 17.0), 1.2 * sin(t * 1.4 + monde.x * 20.0 + monde.z * 13.0),
				cos(t * 0.8 - monde.y * 34.0 + monde.z * 11.0)) * 0.010;
		lueur *= 0.9 + 0.2 * sin(t * 1.2 + monde.x * 30.0 + monde.z * 20.0);
	}
	VERTEX += inverse(mat3(MODEL_MATRIX)) * pousse;
	haut = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	Matiere m = lire_matiere(UV, COLOR.rgb, 1.0);
	ALBEDO = m.couleur * mix(1.0, COLOR.a, 0.55);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL_MAP = vec3(m.relief.rg, 1.0);
	NORMAL_MAP_DEPTH = 1.0 - 0.7 * m.neige;
	ROUGHNESS = mix(m.relief.b, 0.85, m.neige);
	SPECULAR = 0.22;
	EMISSION = m.couleur * lueur;
}
