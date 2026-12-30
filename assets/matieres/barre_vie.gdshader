// Barre de vie d'un ennemi : un cadre d'ardoise, une jauge qui vire au rouge.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

// Part de vie restante, largeur de la barre (mètres).
instance uniform vec2 vie = vec2(1.0, 0.5);

const float HAUTEUR = 0.085;
const float BORD = 0.014;

void vertex() {
	VERTEX.x *= vie.y;
	// Toujours face à la caméra.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * vec2(vie.y, HAUTEUR);
	bool dedans = p.x > BORD && p.x < vie.y - BORD && p.y > BORD && p.y < HAUTEUR - BORD;
	float x = (p.x - BORD) / (vie.y - 2.0 * BORD);
	vec3 jauge = mix(vec3(0.72, 0.09, 0.05), vec3(0.92, 0.48, 0.07), smoothstep(0.1, 0.45, vie.x));
	jauge = mix(jauge, vec3(0.36, 0.62, 0.13), smoothstep(0.5, 0.85, vie.x)) * mix(1.25, 0.8, UV.y);
	bool plein = dedans && x < vie.x;
	ALBEDO = plein ? jauge : vec3(0.018, 0.021, 0.026);
	ALPHA = plein ? 1.0 : 0.82;
}
