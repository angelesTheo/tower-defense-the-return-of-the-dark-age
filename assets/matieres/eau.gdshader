// Eau des rivières et des lacs : turquoise au large, claire et mousseuse au bord, reflets peints.
//   COLOR : r = distance au bord (1 = 1 m) ; UV2 = sens du courant
shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D motif : filter_linear_mipmap, repeat_enable;
uniform sampler2D bruits : filter_linear_mipmap, repeat_enable;
uniform sampler2D controle : filter_linear, repeat_disable;
uniform vec4 zone = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 profonde : source_color = vec3(0.10, 0.36, 0.38);
uniform vec3 claire : source_color = vec3(0.30, 0.62, 0.60);
uniform vec3 ecume : source_color = vec3(0.85, 0.95, 0.93);
uniform float gel = 0.0;

varying vec3 monde;
varying vec2 courant;

void vertex() {
	monde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	courant = UV2;
}

void fragment() {
	vec2 p = monde.xz;
	float bord = texture(controle, (p - zone.xy) / zone.zw).a;
	float t = TIME * 0.22 * (1.0 - gel);
	vec2 dir = courant * t;
	vec4 b = texture(bruits, p * 0.35 - dir * 0.6);
	float m1 = texture(motif, p * 0.55 - dir + (b.rg - 0.5) * 0.12).r;
	float m2 = texture(motif, p * 0.83 - dir * 1.4 + vec2(0.37, 0.11) - (b.gb - 0.5) * 0.12).r;
	float reflet = smoothstep(0.62, 0.95, m1 * 0.6 + m2 * 0.6);
	vec3 c = mix(claire, profonde, smoothstep(0.08, 0.75, bord + (b.r - 0.5) * 0.25));
	c = mix(c, claire * 1.25 + 0.04, reflet * 0.42);
	// Liseré d'écume qui respire le long des berges.
	float vague = 0.055 + 0.03 * sin(TIME * 1.4 * (1.0 - gel) + p.x * 3.0 + p.y * 2.3) + (b.b - 0.5) * 0.07;
	float mousse = 1.0 - smoothstep(vague, vague + 0.035, bord);
	c = mix(c, ecume, mousse * 0.6);
	c = mix(c, vec3(0.72, 0.84, 0.92) * (0.85 + 0.25 * b.r), gel);
	ALBEDO = c;
	vec2 pente = vec2(dFdx(m1 + m2), dFdy(m1 + m2));
	NORMAL = normalize(NORMAL + vec3(-pente * 0.35, 0.0));
	ROUGHNESS = mix(0.16, 0.35, gel);
	SPECULAR = 0.45;
}
