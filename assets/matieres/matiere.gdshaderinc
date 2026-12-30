// Lecture de la planche de matières peintes, partagée par les décors et les personnages.
//   UV2   : x = numéro de la matière, y = lueur
//   COLOR : rgb = teinte (0,5 = couleur d'origine), a = ombre des creux
uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

global uniform float climat_neige;

varying flat float couche;
varying flat float lueur;
varying vec3 monde;
varying vec3 haut;

struct Matiere {
	vec3 couleur;
	vec3 relief; // pente (rg) et rugosité (b)
	float neige;
};

// "prise" : part de la neige qui tient sur l'objet.
Matiere lire_matiere(vec2 uv, vec3 teinte, float prise) {
	Matiere m;
	vec3 uvw = vec3(uv, couche);
	m.couleur = texture(couleurs, uvw).rgb * pow(teinte * 2.0, vec3(2.2));
	m.relief = texture(reliefs, uvw).rgb;
	// Neige posée sur tout ce qui regarde le ciel.
	float grain = fract(sin(dot(floor(monde.xz * 24.0), vec2(12.99, 78.23))) * 43758.5);
	m.neige = climat_neige * prise * smoothstep(0.42, 0.62, haut.y + (m.relief.g - 0.5) * 0.5 + grain * 0.06);
	m.neige *= step(lueur, 0.01);
	// Planchers et dallages, foulés sans arrêt : la neige n'y reste que par plaques.
	float plaques = sin(monde.x * 17.0 + sin(monde.z * 11.0) * 1.7) * sin(monde.z * 15.0 + sin(monde.x * 13.0) * 1.7);
	if (abs(couche - 1.0) < 0.5 || abs(couche - 11.0) < 0.5) {
		m.neige *= smoothstep(0.10, 0.34, plaques + grain * 0.08) * 0.9;
	}
	m.couleur = mix(m.couleur, vec3(0.78, 0.85, 0.95), m.neige);
	return m;
}
