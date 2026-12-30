// Falaises et berges : bancs de terre et de calcaire, avec un chapeau d'herbe.
//   UV : x = position le long du mur, y = hauteur (m) ; UV2.x = distance au sommet (m) ; COLOR.a = ombre
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2DArray couleurs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bruits : filter_linear_mipmap, repeat_enable;
uniform float couche_roche = 21.0;
uniform float couche_herbe = 20.0;
uniform vec3 roche : source_color = vec3(1.0);
uniform vec3 roche_bas : source_color = vec3(0.8);
uniform vec3 herbe_a : source_color = vec3(1.0);
uniform vec3 herbe_b : source_color = vec3(1.0);

varying vec3 monde;
varying vec3 dehors;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dehors = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 uvw = vec3(UV.x * 0.62, -UV.y * 0.62, couche_roche);
	vec3 c = texture(couleurs, uvw).rgb;
	vec3 r = texture(reliefs, uvw).rgb;
	vec4 b = texture(bruits, vec2(UV.x * 0.3, UV.y * 0.3 + 0.37));
	vec4 b1 = texture(bruits, monde.xz * 0.083);
	c *= mix(roche_bas, roche, smoothstep(0.0, 0.9, UV.y)) * (0.86 + 0.3 * b.r);
	// L'herbe retombe sur le bord, avec une frange de terre sombre dessous.
	float frange = UV2.x + (b.b - 0.5) * 0.09 + (b.g - 0.5) * 0.05;
	float terre = 1.0 - smoothstep(0.045, 0.11, frange);
	c = mix(c, vec3(0.10, 0.065, 0.035), terre * 0.75);
	float herbe = 1.0 - smoothstep(0.018, 0.034, frange);
	vec3 h = texture(couleurs, vec3(monde.xz * 0.42, couche_herbe)).rgb * mix(herbe_a, herbe_b, b1.r);
	c = mix(c, h, herbe);

	vec3 n = vec3(r.rg * 2.0 - 1.0, 0.0) * (1.0 - herbe);
	n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
	vec3 cote = normalize(cross(vec3(0.0, 1.0, 0.0), dehors + vec3(0.0, 0.0, 1e-4)));
	vec3 dessus = cross(dehors, cote);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(cote * n.x + dessus * n.y + dehors * n.z), 0.0)).xyz);
	ALBEDO = c * mix(0.45, 1.0, COLOR.a);
	AO = COLOR.a;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = 0.97;
	SPECULAR = 0.15;
}
