// Colonne de fumée : une dizaine de bouffées qui montent, tournées vers la caméra.
//   UV : coin de la bouffée, UV2.x : son moment de départ (0 à 1), UV2.y : son numéro
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D bruits : filter_linear_mipmap, repeat_enable;
uniform vec4 couleur : source_color = vec4(0.62, 0.60, 0.58, 0.42);
uniform float hauteur = 1.5;
uniform float taille = 0.30;
uniform float duree = 5.0;
uniform float lueur = 0.0; // part de lumière propre (brume de poison)
uniform float mobile = 0.0; // 1 = suit un personnage : son rythme ne dépend plus de sa place

global uniform float climat_vent;

varying float age;
varying flat float numero;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	float ech = length(MODEL_MATRIX[1].xyz);
	age = fract(TIME / duree + UV2.x + (pied.x * 0.37 + pied.z * 0.21) * (1.0 - mobile));
	numero = UV2.y;
	float t = TIME * 0.7 + numero * 2.1;
	vec3 centre = pied + vec3(0.0, age * hauteur * ech, 0.0);
	centre.xz += vec2(0.30, -0.10) * climat_vent * age * age * hauteur * ech;
	centre.xz += vec2(sin(t + age * 5.0), cos(t * 0.8 + age * 4.0)) * 0.05 * (0.3 + age) * ech;
	float s = taille * ech * mix(0.28, 1.0, sqrt(age));
	vec2 coin = UV - 0.5;
	float a = numero * 1.7 + age * 1.2;
	coin = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * coin;
	vec3 p = centre + (INV_VIEW_MATRIX[0].xyz * coin.x + INV_VIEW_MATRIX[1].xyz * coin.y) * s;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	vec2 q = UV - 0.5;
	float n = texture(bruits, UV * 0.35 + vec2(numero * 0.31, numero * 0.17)).g;
	float bord = length(q) * 2.0 + (n - 0.5) * 0.9;
	float a = 1.0 - smoothstep(0.45, 0.95, bord);
	ALBEDO = couleur.rgb * (0.85 + 0.3 * n);
	ALPHA = a * couleur.a * smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.35, 1.0, age));
	EMISSION = ALBEDO * lueur;
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
