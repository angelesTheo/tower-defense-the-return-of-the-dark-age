// Feuillage : touffes découpées dans la planche feuilles.png, qui bougent avec le vent.
//   COLOR : r = mélange des deux teintes du paysage, g = clarté, b = souplesse au vent, a = ombre
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled, alpha_to_coverage;

uniform sampler2D feuilles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float persistant = 0.0; // 1 = résineux : garde sa couleur quelle que soit la saison
uniform float fleurs = 0.0;

global uniform float climat_neige;
global uniform float climat_vent;
global uniform vec4 climat_feuilles_a : source_color;
global uniform vec4 climat_feuilles_b : source_color;
global uniform vec4 climat_feuilles_c : source_color;
global uniform vec4 climat_sapin : source_color;

varying flat float arbre;
varying vec3 haut;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	arbre = fract(sin(dot(floor(pied.xz * 7.0), vec2(127.1, 311.7))) * 43758.5453);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 1.3;
	vec2 vent = vec2(sin(t + pied.x * 0.7 + pied.z * 0.4), cos(t * 0.8 + pied.z * 0.6)) * 0.035
			+ vec2(sin(t * 3.1 + p.x * 9.0 + p.y * 7.0), cos(t * 2.7 + p.z * 9.0)) * 0.010;
	vec3 pousse = vec3(vent.x, -abs(vent.x) * 0.2, vent.y) * COLOR.b * climat_vent;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * pousse);
	haut = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec4 f = texture(feuilles, UV);
	// Les petites images perdent de la matière : on la rend pour que les arbres restent touffus de loin.
	vec2 px = UV * vec2(textureSize(feuilles, 0));
	float lod = max(0.0, 0.5 * log2(max(dot(dFdx(px), dFdx(px)), dot(dFdy(px), dFdy(px)))));
	float a = f.a * (1.0 + lod * 0.22);
	vec3 saison = mix(climat_feuilles_a.rgb, climat_feuilles_b.rgb, clamp(COLOR.r * 0.55 + arbre * 0.6, 0.0, 1.0));
	saison = mix(saison, climat_feuilles_c.rgb, step(0.8, arbre) * climat_feuilles_c.a);
	vec3 teinte = mix(saison, climat_sapin.rgb * (0.85 + 0.3 * arbre), persistant);
	vec3 c = f.rgb * mix(teinte, vec3(1.0), fleurs) * (0.55 + COLOR.g * 0.9);
	// La neige coiffe les branches du dessus et laisse voir les aiguilles dessous.
	float neige = climat_neige * smoothstep(0.42, 0.80, haut.y * 0.8 + (f.g - 0.45) * 1.1 + (COLOR.g - 0.5) * 0.5);
	c = mix(c, vec3(0.80, 0.87, 0.96), neige * 0.9);
	ALBEDO = c * mix(0.45, 1.0, COLOR.a);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = 1.0;
	BACKLIGHT = c * 0.35 * (1.0 - neige);
	// Même normale des deux côtés de la touffe : l'arbre s'éclaire comme une boule de feuilles.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = px;
}
