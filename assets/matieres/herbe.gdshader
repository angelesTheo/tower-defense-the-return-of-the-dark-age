// Brins d'herbe et fleurs des champs (petits triangles), qui ploient sous le vent.
//   COLOR : rgb = teinte propre (fleurs), a = hauteur le long du brin ; UV2.x = 1 pour une fleur
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;

global uniform float climat_vent;
global uniform vec4 climat_herbe_a : source_color;
global uniform vec4 climat_herbe_b : source_color;

varying float haut;
varying flat float touffe;
varying flat float fleur;

void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	touffe = fract(sin(dot(pied.xz, vec2(12.9898, 78.233))) * 43758.5453);
	haut = COLOR.a;
	fleur = UV2.x;
	float t = TIME * 1.7;
	vec2 vent = vec2(sin(t + pied.x * 1.1 + pied.z * 0.6), cos(t * 0.7 + pied.z * 1.3)) * 0.03;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(vent.x, 0.0, vent.y) * haut * haut * climat_vent;
	// Éclairé comme le sol, pour s'y fondre.
	NORMAL = normalize(mix(NORMAL, inverse(mat3(MODEL_MATRIX)) * vec3(0.0, 1.0, 0.0), 0.8));
}

void fragment() {
	vec3 c = mix(climat_herbe_a.rgb, climat_herbe_b.rgb, clamp(touffe * 0.7 + haut * 0.45, 0.0, 1.0));
	c = mix(c, COLOR.rgb, fleur);
	ALBEDO = c * mix(0.62, 1.12, haut);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
