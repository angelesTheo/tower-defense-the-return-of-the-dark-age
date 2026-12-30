// Premier passage des objets translucides (aperçu d'une tour, spectre) : la profondeur seule, sans rien peindre.
shader_type spatial;
render_mode cull_back, unshaded, depth_draw_always, shadows_disabled;

#include "gestes.gdshaderinc"

void vertex() {
	animer(CUSTOM0, VERTEX, NORMAL);
}

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
