// Soldats, ennemis et villageois : mêmes matières que le décor, animés par la texture des gestes.
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

#include "matiere.gdshaderinc"
#include "gestes.gdshaderinc"

void vertex() {
	couche = UV2.x;
	lueur = UV2.y;
	animer(CUSTOM0, VERTEX, NORMAL);
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	haut = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	Matiere m = lire_matiere(UV, COLOR.rgb, 0.0);
	// Métal (case 16) : poli, sans les taches de rouille du décor.
	float metal = step(abs(couche - 16.0), 0.5);
	m.couleur = mix(m.couleur, vec3(0.212, 0.219, 0.254) * pow(COLOR.rgb * 2.0, vec3(2.2)), 0.8 * metal);
	// Étoffes un peu passées, comme teintes à la main.
	vec3 c = mix(vec3(dot(m.couleur, vec3(0.3, 0.59, 0.11))), m.couleur, 0.84) * mix(1.08, COLOR.a, 0.5);
	ALBEDO = mix(c, vec3(1.0, 0.86, 0.72), pose.w * 0.6);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
	METALLIC = 0.25 * metal;
	ROUGHNESS = mix(m.relief.b, 0.42, metal);
	SPECULAR = mix(0.2, 0.6, metal);
	float bord = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION = m.couleur * lueur + vec3(1.0, 0.7, 0.4) * pose.w * 0.25 + lisere.rgb * lisere.a * bord * bord * 0.9;
}
