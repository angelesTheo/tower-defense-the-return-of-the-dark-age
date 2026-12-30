// Bouclier de runes : une bulle dont on ne voit que le bord et des signes qui dérivent.
shader_type spatial;
render_mode cull_back, depth_draw_never, shadows_disabled, unshaded, blend_add;

uniform sampler2D bruits : filter_linear_mipmap, repeat_enable;
uniform vec4 teinte : source_color = vec4(0.35, 1.0, 0.78, 1.0);

void fragment() {
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	// Signes gravés : des traits fins tirés d'un bruit, qui tournent lentement autour du chef.
	vec2 p = vec2(UV.x * 7.0 + TIME * 0.12, UV.y * 5.0);
	vec2 grille = fract(p) - 0.5;
	float n = texture(bruits, floor(p) * 0.137).r;
	float a = n * 6.283;
	float trait = min(abs(dot(grille, vec2(cos(a), sin(a)))), abs(dot(grille, vec2(sin(a), 0.6 * cos(a)))));
	float rune = (1.0 - smoothstep(0.03, 0.08, trait)) * step(max(abs(grille.x), abs(grille.y)), 0.30);
	ALBEDO = teinte.rgb;
	ALPHA = clamp(bord * 0.85 + rune * (0.20 + 0.35 * bord), 0.0, 1.0) * teinte.a;
}
