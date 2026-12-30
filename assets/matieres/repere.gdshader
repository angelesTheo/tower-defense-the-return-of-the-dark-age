// Repères tracés au sol : case visée (cadre aux coins marqués) ou portée d'une tour (cercle).
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

instance uniform vec4 couleur : source_color = vec4(1.0);
// Demi-taille (mètres) ; 1 = cercle, 0 = cadre.
instance uniform vec2 forme = vec2(0.47, 0.0);

varying vec2 place;

void vertex() {
	// Le carré de base mesure 1 m ; petite marge pour adoucir le bord.
	place = VERTEX.xz * 2.0 * (forme.x + 0.03);
	VERTEX.xz = place;
}

void fragment() {
	float bord; // distance au bord, positive à l'intérieur
	float trait = 0.022;
	if (forme.y > 0.5) {
		bord = forme.x - length(place);
	} else {
		vec2 q = abs(place);
		// Angles arrondis.
		vec2 coin = max(q - (forme.x - 0.07), 0.0);
		bord = min(forme.x - max(q.x, q.y), 0.07 - length(coin));
		trait = mix(0.016, 0.042, step(forme.x * 0.52, min(q.x, q.y)));
	}
	float px = fwidth(bord);
	float dedans = smoothstep(-px, px, bord);
	float ligne = dedans * (1.0 - smoothstep(trait - px, trait + px, bord));
	float voile = dedans * mix(0.10 + 0.22 * exp(-bord * 9.0), 0.05 + 0.20 * exp(-bord * 3.2), forme.y);
	ALBEDO = couleur.rgb;
	ALPHA = couleur.a * max(ligne * 0.95, voile);
}
