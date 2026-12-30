// Sol du plateau : herbe, terre battue, route de dalles et berges, mélangés par une carte.
//   controle : r = distance à la route, g = terre battue, b = distance à l'eau (1 = 1,5 m), a = libre
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dalles : filter_nearest, repeat_enable;
uniform sampler2D bruits : filter_linear_mipmap, repeat_enable;
uniform sampler2D controle : filter_linear, repeat_disable;
uniform vec4 zone = vec4(0.0, 0.0, 1.0, 1.0);

uniform float couche_herbe = 20.0;
uniform float couche_terre = 19.0;
uniform float couche_route = 11.0;
uniform vec3 herbe_a : source_color = vec3(1.0);
uniform vec3 herbe_b : source_color = vec3(1.0);
uniform vec3 terre : source_color = vec3(1.0);
uniform vec3 route : source_color = vec3(1.0);
uniform float pavage = 1.0; // 1 = dalles entières, 0 = chemin de terre
uniform float largeur = 0.42;
uniform float plaques = 0.0; // plaques de terre dans l'herbe
uniform float neige = 0.0; // neige tassée entre les dalles

const float PORTEE = 1.5;
const float PAS = 1.36; // taille de la planche de dalles, en mètres

varying vec3 monde;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec4 lire(vec2 p) {
	return texture(controle, (p - zone.xy) / zone.zw);
}

void fragment() {
	vec2 p = monde.xz;
	vec4 ct = lire(p);
	float d_route = ct.r * PORTEE;
	float d_eau = ct.b * PORTEE;
	vec4 b1 = texture(bruits, p * 0.083);
	vec4 b2 = texture(bruits, p * 0.41);
	float bord = (b2.g - 0.5) * 0.42 + (b2.b - 0.5) * 0.2;

	// Herbe : deux teintes par grandes plaques.
	vec3 uv_h = vec3(p * 0.42, couche_herbe);
	vec3 c = texture(couleurs, uv_h).rgb * mix(herbe_a, herbe_b, smoothstep(0.25, 0.75, b1.r * 0.7 + b2.r * 0.3));
	vec3 r = texture(reliefs, uv_h).rgb;

	// Terre battue : au bord de la route, sur les berges, autour des bâtiments.
	float usure = max(ct.g, 1.0 - smoothstep(largeur + 0.02, largeur + 0.26, d_route + bord));
	usure = max(usure, (1.0 - smoothstep(0.02, 0.24, d_eau + bord * 0.6)) * 0.85);
	usure = max(usure, plaques * smoothstep(0.62, 0.78, b1.g * 0.65 + b2.g * 0.35));
	float k_terre = smoothstep(0.38, 0.6, usure + (b2.b - 0.5) * 0.35);
	vec3 uv_t = vec3(p * 0.62, couche_terre);
	vec3 ct_c = texture(couleurs, uv_t).rgb * terre * (0.86 + 0.28 * b2.r);
	// Un liseré sombre sépare l'herbe de la terre, comme une petite marche.
	float lisere = smoothstep(0.0, 0.5, k_terre) * (1.0 - smoothstep(0.5, 1.0, k_terre));
	vec3 fond = c;
	c = mix(c, ct_c, k_terre) * (1.0 - 0.28 * lisere);
	r = mix(r, texture(reliefs, uv_t).rgb, k_terre);
	c = mix(c, fond * 0.94, neige * (1.0 - smoothstep(largeur - 0.14, largeur + 0.02, d_route + bord * 0.5)));

	// Route : chaque dalle est posée en entier, ou pas du tout.
	vec2 uv_d = p / PAS;
	vec4 dc = texture(dalles, uv_d);
	// Même centre pour toute la dalle, même quand elle est à cheval sur deux planches.
	vec2 centre = (floor(uv_d - dc.rg + 0.5) + dc.rg) * PAS;
	float d_c = lire(centre).r * PORTEE;
	float pose = step(d_c + (dc.b - 0.5) * 0.16, largeur) * pavage;
	// La terre remplit les joints.
	pose *= smoothstep(0.5, 0.95, dc.a);
	vec3 uv_r = vec3(uv_d, couche_route);
	vec3 c_r = texture(couleurs, uv_r).rgb * route * (0.84 + 0.32 * dc.b);
	vec3 r_r = texture(reliefs, uv_r).rgb;
	// Chemin de terre : plus clair au milieu, tassé par les pas.
	float milieu = (1.0 - pavage) * (1.0 - smoothstep(0.05, largeur, d_route + bord * 0.5));
	c = mix(c, c * 1.22 + 0.012, milieu);
	c = mix(c, c_r, pose);
	r = mix(r, r_r, pose);
	// Poussière de terre par endroits sur les dalles.
	c = mix(c, ct_c * 0.95, pose * smoothstep(0.6, 0.85, b2.g * 0.6 + b1.b * 0.4) * 0.55);

	// Berge humide.
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.16, d_eau + bord * 0.3));

	vec3 n = vec3(r.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, n.z, -n.y)), 0.0)).xyz);
	ALBEDO = c * mix(0.5, 1.0, COLOR.a);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.2;
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
