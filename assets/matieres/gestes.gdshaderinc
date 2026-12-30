// Animation des personnages : la pose est lue dans une texture (une ligne par image, trois pixels
// par os), voir tools/graphismes/gestes.py. Des centaines de soldats bougent sans squelette Godot.
//   CUSTOM0 : os a, os b, poids de a (0 = le modèle n'est pas un personnage)
uniform sampler2D gestes : filter_nearest, repeat_disable;

// Ligne en cours, ligne du geste précédent, part du précédent (fondu), éclair quand un coup porte.
instance uniform vec4 pose = vec4(0.0);
// Liseré d'un personnage sous l'influence d'un chef : couleur, force.
instance uniform vec4 lisere = vec4(0.0);

void ajouter_os(int os, float ligne, float poids, inout vec4 x, inout vec4 y, inout vec4 z) {
	int l = int(ligne);
	int c = os * 3;
	float f = fract(ligne);
	x += poids * mix(texelFetch(gestes, ivec2(c, l), 0), texelFetch(gestes, ivec2(c, l + 1), 0), f);
	y += poids * mix(texelFetch(gestes, ivec2(c + 1, l), 0), texelFetch(gestes, ivec2(c + 1, l + 1), 0), f);
	z += poids * mix(texelFetch(gestes, ivec2(c + 2, l), 0), texelFetch(gestes, ivec2(c + 2, l + 1), 0), f);
}

void animer(vec4 liens, inout vec3 point, inout vec3 normale) {
	if (liens.z <= 0.0) {
		return;
	}
	vec4 x = vec4(0.0);
	vec4 y = vec4(0.0);
	vec4 z = vec4(0.0);
	int a = int(liens.x + 0.5);
	int b = int(liens.y + 0.5);
	ajouter_os(a, pose.x, liens.z * (1.0 - pose.z), x, y, z);
	if (liens.z < 0.999) {
		ajouter_os(b, pose.x, (1.0 - liens.z) * (1.0 - pose.z), x, y, z);
	}
	if (pose.z > 0.001) {
		ajouter_os(a, pose.y, liens.z * pose.z, x, y, z);
		if (liens.z < 0.999) {
			ajouter_os(b, pose.y, (1.0 - liens.z) * pose.z, x, y, z);
		}
	}
	vec4 p = vec4(point, 1.0);
	point = vec3(dot(x, p), dot(y, p), dot(z, p));
	normale = normalize(vec3(dot(x.xyz, normale), dot(y.xyz, normale), dot(z.xyz, normale)) + vec3(0.0, 1e-6, 0.0));
}
