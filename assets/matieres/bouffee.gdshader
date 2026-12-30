// Nuage soulevé d'un coup (impact d'un rocher, fiole brisée, chantier) : les bouffées s'écartent du centre,
// montent et se dissipent ; un cercle au sol montre l'étendue touchée.
//   UV : coin de la bouffée ; UV2 : x = hasard (0 à 1), y = numéro (-1 = cercle au sol)
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D bruits : filter_linear_mipmap, repeat_enable;

instance uniform vec4 teinte : source_color = vec4(0.62, 0.52, 0.40, 0.7);
// Âge (0 à 1), rayon (mètres), part de lumière propre (poison, étincelles), force du cercle au sol.
instance uniform vec4 nuage = vec4(0.0, 1.0, 0.0, 1.0);

varying flat float numero;

void vertex() {
	float t = nuage.x;
	float r = nuage.y;
	numero = UV2.y;
	if (UV2.y < 0.0) {
		VERTEX = vec3((UV.x - 0.5) * 2.4 * r, 0.03, (UV.y - 0.5) * 2.4 * r);
	} else {
		vec3 pied = MODEL_MATRIX[3].xyz;
		float a = UV2.y * 2.39996;
		float elan = 1.0 - pow(1.0 - t, 3.0);
		float d = r * (0.12 + 0.80 * UV2.x) * elan;
		float haut = 0.07 + r * (0.45 - 0.30 * UV2.x) * elan;
		vec3 centre = pied + vec3(cos(a) * d, haut, sin(a) * d);
		float s = r * (0.35 + 0.35 * fract(UV2.y * 0.618)) * (0.45 + 0.75 * elan);
		float b = UV2.y * 1.7 + t * 0.8;
		vec2 coin = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * (UV - 0.5);
		vec3 p = centre + (INV_VIEW_MATRIX[0].xyz * coin.x + INV_VIEW_MATRIX[1].xyz * coin.y) * s;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	}
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0));
}

void fragment() {
	float t = nuage.x;
	vec2 q = UV - 0.5;
	float n = texture(bruits, UV * 0.35 + vec2(numero * 0.31, numero * 0.17)).g;
	float a;
	if (numero < 0.0) {
		// Cercle qui s'élargit : bord net, voile léger à l'intérieur.
		float d = length(q) * 2.4 / (0.35 + 0.65 * (1.0 - pow(1.0 - t, 3.0)));
		float px = fwidth(d);
		float dedans = 1.0 - smoothstep(1.0 - px, 1.0 + px, d);
		a = dedans * (0.10 + 0.55 * smoothstep(0.72, 1.0, d)) * (0.75 + 0.5 * n);
		a *= (1.0 - smoothstep(0.4, 1.0, t)) * nuage.w;
	} else {
		float bord = length(q) * 2.0 + (n - 0.5) * 1.0;
		a = (1.0 - smoothstep(0.35, 0.95, bord)) * smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.25, 1.0, t));
	}
	vec3 c = teinte.rgb * (0.80 + 0.4 * n);
	ALBEDO = c;
	EMISSION = c * nuage.z;
	ALPHA = a * teinte.a;
	ROUGHNESS = 1.0;
	// Éclairé comme le sol, des deux côtés.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
