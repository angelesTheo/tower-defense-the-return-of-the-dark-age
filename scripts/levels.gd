## Campagne : 3 chapitres de 10 niveaux, avec leur histoire, leur carte,
## leurs vagues et leur musique. Les cartes (tracés, château, décor) sont
## dessinées à la main ; les vagues sont générées à partir d'une graine fixe,
## elles sont donc identiques à chaque partie.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")

const LEVELS_PER_CHAPTER := 10
const SAVE_PATH := "user://progression.cfg"

## Niveau choisi pour la prochaine partie (0 à 29).
static var current := 0

const CHAPTERS := [
	{
		"title": "La Forêt de Brumeval",
		"theme": "forest",
		"intro": "Trois cents ans après sa défaite, le Seigneur des Ténèbres s'éveille. Ses squelettes sortent des brumes de Brumeval et brûlent les hameaux de la lisière. Jeune commandant du fort d'Aubépine, vous recevez l'ordre de tenir la forêt.",
		"outro": "Le nécromancien Malgrave, lieutenant du Seigneur, s'effondre sous vos flèches. Mais avant de tomber, il murmure : « Les Marches d'Automne sont déjà à nous. » Il faut marcher vers l'est.",
	},
	{
		"title": "Les Marches d'Automne",
		"theme": "autumn",
		"intro": "Sous les feuilles rousses, les Marches d'Automne sont en flammes. Les chevaliers noirs y ont rejoint l'armée des morts, et Malgrave s'est relevé de sa tombe. Les seigneurs de l'est attendent vos ordres.",
		"outro": "Malgrave est vaincu pour de bon, et ses chevaliers noirs fuient vers l'horizon de cendre. Au loin, la Tour d'Obsidienne s'illumine : le Seigneur des Ténèbres vous attend.",
	},
	{
		"title": "Les Terres de Cendre",
		"theme": "ash",
		"intro": "Aucun soldat n'est revenu des Terres de Cendre depuis trois siècles. Le ciel y est violet, les arbres sont morts et la route mène à la Tour d'Obsidienne. C'est là que tout doit finir.",
		"outro": "Le Seigneur des Ténèbres tombe et sa tour s'écroule. La brume se lève sur les Terres de Cendre pour la première fois depuis trois cents ans. L'Âge Sombre est terminé… et votre nom entre dans la légende.",
	},
]

## [titre, récit avant le niveau]. Un par niveau, dans l'ordre de la campagne.
const STORIES := [
	# Chapitre 1 : La Forêt de Brumeval
	["Le fort d'Aubépine", "Les premiers pillards squelettes approchent du fort. Montrez à vos hommes que les morts peuvent tomber une seconde fois."],
	["Le moulin de la Saule", "Le meunier signale des silhouettes dans la brume, le long de la rivière. Protégez le moulin : il nourrit toute la vallée."],
	["Le gué des Corbeaux", "Les éclaireurs à capuche rouge traversent le gué à toute allure. Ils sont rapides : postez vos archers tôt."],
	["Le village de Fougères", "Les villageois se sont réfugiés derrière la palissade. Les hommes d'armes squelettes arrivent en rangs serrés."],
	["La clairière des Pierres", "Au centre de la forêt, un cercle de pierres anciennes. Malgrave y puise sa magie. Repoussez ses gardes."],
	["Les premiers chevaliers", "Pour la première fois, des chevaliers en armure noire marchent avec les squelettes. Leurs armures arrêtent les flèches : pensez à l'alchimiste."],
	["Le pont de bois", "Le seul pont vers l'est doit tenir. Si l'ennemi le franchit, les renforts du roi seront coupés de vous."],
	["L'abbaye de Saint-Fiacre", "Les moines ont sonné les cloches toute la nuit. Un bélier de siège approche de leurs portes."],
	["La nuit sans lune", "La brume est si épaisse qu'on n'y voit rien. Les morts frappent par vagues, sans répit."],
	["Malgrave", "Le nécromancien Malgrave en personne mène l'assaut final sur Brumeval. Abattez-le et la forêt sera libre."],
	# Chapitre 2 : Les Marches d'Automne
	["La route des Marches", "Votre colonne entre dans les Marches d'Automne. Une avant-garde ennemie attend au bord de la route."],
	["Le château de Rousseval", "Le vieux baron de Rousseval vous ouvre ses portes. En échange, il vous demande de défendre ses terres."],
	["Les vergers brûlés", "Les vergers de pommiers fument encore. Des éclaireurs y pillent les dernières récoltes."],
	["La foire de Mirecourt", "La ville marchande a fermé ses portes. Les chevaliers noirs veulent prendre son or pour payer leur guerre."],
	["Le col du Faucon", "Un passage étroit entre deux collines. L'ennemi doit s'y engager en file : c'est l'endroit idéal pour une catapulte."],
	["Les béliers de Vorn", "Le maître de siège Vorn a construit de nouveaux béliers. Ils sont lents mais énormes : ralentissez-les avec les piquiers."],
	["Le monastère rouge", "Les moines guerriers du monastère rouge se joignent à vous, mais les morts sont plus nombreux que jamais."],
	["La vallée des Vents", "Le vent emporte les feuilles et les cris des morts. Trois armées convergent vers la vallée."],
	["Le siège de Hautemure", "La forteresse de Hautemure est assiégée depuis dix jours. Brisez l'encerclement avant qu'elle ne tombe."],
	["Le retour de Malgrave", "Relevé d'entre les morts, Malgrave revient avec toute sa puissance. Cette fois, il ne doit pas se relever."],
	# Chapitre 3 : Les Terres de Cendre
	["La frontière de cendre", "Au-delà de la dernière colline, la terre devient grise. Installez un camp avant que la nuit tombe."],
	["Les ruines d'Ostrel", "Une ancienne cité engloutie par les ténèbres. Ses morts se relèvent pour défendre leur maître."],
	["Le lac de suie", "Une eau noire et immobile. Les squelettes en sortent par centaines, encore ruisselants."],
	["La forge des Ombres", "C'est ici que sont forgées les armures des chevaliers noirs. Détruisez la forge en tenant la position."],
	["Le cimetière des rois", "Les anciens rois oubliés reposent ici. Le Seigneur des Ténèbres a réveillé leur garde personnelle."],
	["Le pont d'os", "Un pont fait d'ossements traverse un gouffre sans fond. L'ennemi ne doit pas atteindre l'autre rive."],
	["Les cristaux maudits", "Des cristaux violets nourrissent l'armée des morts. Chaque vague est plus forte que la précédente."],
	["L'éclipse", "Le soleil disparaît derrière la lune. Pendant l'éclipse, les morts ne craignent plus rien."],
	["Les portes d'Obsidienne", "Les portes de la tour du Seigneur sont devant vous. Toute son armée s'y est rassemblée."],
	["Le Seigneur des Ténèbres", "Le Seigneur des Ténèbres descend lui-même sur le champ de bataille. Tenez bon : c'est la dernière bataille de l'Âge Sombre."],
]

## Tracés, décor et château de chaque niveau, dessinés à la main (voir README).
## lanes : une polyligne par entrée (première case hors carte, dernière dans le château).
## rivers : rivières (polylignes) ; lakes : lacs (x, y, largeur, hauteur) ;
## decor : scènes du décor [type, case en haut à gauche] (voir map_builder.gd).
const LAYOUTS := [
	# 1
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 2), Vector2i(2, 2), Vector2i(2, 8), Vector2i(5, 8), Vector2i(5, 1), Vector2i(8, 1), Vector2i(8, 9), Vector2i(11, 9), Vector2i(11, 3), Vector2i(13, 3), Vector2i(13, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["woodcutters", Vector2i(11, 0)], ["range", Vector2i(13, 7)], ["watch", Vector2i(14, 2)], ["rocks", Vector2i(0, 9)]]},
	# 2
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(-1, 8), Vector2i(3, 8), Vector2i(3, 2), Vector2i(12, 2), Vector2i(12, 8), Vector2i(14, 8)]],
		"rivers": [[Vector2i(7, -1), Vector2i(7, 11)]], "lakes": [],
		"decor": [["mill", Vector2i(8, 4)], ["field", Vector2i(1, 0)], ["pond", Vector2i(5, 6)], ["woodcutters", Vector2i(14, 2)]]},
	# 3
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 1), Vector2i(10, 1), Vector2i(10, 5), Vector2i(2, 5), Vector2i(2, 9), Vector2i(14, 9)]],
		"rivers": [[Vector2i(6, -1), Vector2i(6, 11)]], "lakes": [],
		"decor": [["watch", Vector2i(9, 7)], ["rocks", Vector2i(13, 1)], ["grove", Vector2i(0, 3)], ["pond", Vector2i(13, 5)]]},
	# 4
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(3, -1), Vector2i(3, 8), Vector2i(7, 8), Vector2i(7, 2), Vector2i(11, 2), Vector2i(11, 8), Vector2i(13, 8), Vector2i(13, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["village", Vector2i(12, 0)], ["village", Vector2i(8, 9)], ["field", Vector2i(5, 0)], ["grove", Vector2i(14, 9)]]},
	# 5
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 3), Vector2i(10, 3), Vector2i(10, 8), Vector2i(6, 8), Vector2i(6, 1), Vector2i(13, 1), Vector2i(13, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["stones", Vector2i(2, 8)], ["grove", Vector2i(3, 5)], ["rocks", Vector2i(1, 0)]]},
	# 6
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 7), Vector2i(3, 7), Vector2i(3, 9), Vector2i(8, 9), Vector2i(8, 4), Vector2i(5, 4), Vector2i(5, 1), Vector2i(11, 1), Vector2i(11, 6), Vector2i(13, 6), Vector2i(13, 2), Vector2i(14, 2)]],
		"rivers": [], "lakes": [],
		"decor": [["siege", Vector2i(1, 1)], ["range", Vector2i(14, 7)], ["grove", Vector2i(12, 9)]]},
	# 7
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(-1, 5), Vector2i(3, 5), Vector2i(3, 1), Vector2i(6, 1), Vector2i(6, 9), Vector2i(10, 9), Vector2i(10, 3), Vector2i(13, 3), Vector2i(13, 6), Vector2i(14, 6)]],
		"rivers": [[Vector2i(8, -1), Vector2i(8, 11)]], "lakes": [],
		"decor": [["watch", Vector2i(3, 8)], ["woodcutters", Vector2i(0, 0)], ["grove", Vector2i(14, 1)]]},
	# 8
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(2, 11), Vector2i(2, 7), Vector2i(6, 7), Vector2i(6, 3), Vector2i(2, 3), Vector2i(2, 1), Vector2i(9, 1), Vector2i(9, 8), Vector2i(12, 8), Vector2i(12, 4), Vector2i(13, 4), Vector2i(13, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["abbey", Vector2i(14, 5)], ["graves", Vector2i(5, 9)], ["field", Vector2i(14, 8)]]},
	# 9
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(-1, 2), Vector2i(4, 2), Vector2i(4, 7), Vector2i(9, 7), Vector2i(9, 3), Vector2i(12, 3), Vector2i(12, 6), Vector2i(14, 6)], [Vector2i(7, -1), Vector2i(7, 5), Vector2i(9, 5), Vector2i(9, 3), Vector2i(12, 3), Vector2i(12, 6), Vector2i(14, 6)]],
		"rivers": [], "lakes": [],
		"decor": [["graves", Vector2i(9, 9)], ["grove", Vector2i(3, 9)], ["rocks", Vector2i(12, 0)]]},
	# 10
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 8), Vector2i(3, 8), Vector2i(3, 4), Vector2i(6, 4), Vector2i(6, 9), Vector2i(10, 9), Vector2i(10, 2), Vector2i(13, 2), Vector2i(13, 5), Vector2i(14, 5)], [Vector2i(4, -1), Vector2i(4, 2), Vector2i(8, 2), Vector2i(8, 6), Vector2i(6, 6), Vector2i(6, 9), Vector2i(10, 9), Vector2i(10, 2), Vector2i(13, 2), Vector2i(13, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["stones", Vector2i(12, 8)], ["graves", Vector2i(0, 0)], ["siege", Vector2i(12, 0)]]},
	# 11
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 9), Vector2i(3, 9), Vector2i(3, 3), Vector2i(6, 3), Vector2i(6, 9), Vector2i(9, 9), Vector2i(9, 3), Vector2i(12, 3), Vector2i(12, 8), Vector2i(14, 8), Vector2i(14, 2)]],
		"rivers": [], "lakes": [],
		"decor": [["village", Vector2i(10, 0)], ["field", Vector2i(0, 6)], ["watch", Vector2i(10, 10)]]},
	# 12
	{"castle": Vector2i(7, 0), "lanes": [[Vector2i(-1, 3), Vector2i(3, 3), Vector2i(3, 9), Vector2i(12, 9), Vector2i(12, 3), Vector2i(9, 3), Vector2i(9, 1), Vector2i(8, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["village", Vector2i(13, 1)], ["orchard", Vector2i(7, 5)], ["pond", Vector2i(14, 10)]]},
	# 13
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 8), Vector2i(1, 8), Vector2i(1, 5), Vector2i(3, 5), Vector2i(3, 1), Vector2i(11, 1), Vector2i(11, 5), Vector2i(14, 5)], [Vector2i(-1, 8), Vector2i(1, 8), Vector2i(1, 5), Vector2i(3, 5), Vector2i(3, 9), Vector2i(11, 9), Vector2i(11, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["orchard", Vector2i(13, 7)], ["orchard", Vector2i(13, 1)], ["woodcutters", Vector2i(8, 6)]]},
	# 14
	{"castle": Vector2i(14, 2), "lanes": [[Vector2i(-1, 2), Vector2i(5, 2), Vector2i(5, 6), Vector2i(9, 6), Vector2i(9, 3), Vector2i(14, 3)], [Vector2i(3, 11), Vector2i(3, 8), Vector2i(9, 8), Vector2i(9, 6), Vector2i(9, 3), Vector2i(14, 3)]],
		"rivers": [], "lakes": [],
		"decor": [["fair", Vector2i(8, 0)], ["village", Vector2i(0, 4)], ["field", Vector2i(11, 5)]]},
	# 15
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 6), Vector2i(4, 6), Vector2i(4, 2), Vector2i(7, 2), Vector2i(7, 8), Vector2i(10, 8), Vector2i(10, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["rocks", Vector2i(11, 9)], ["rocks", Vector2i(0, 9)], ["rocks", Vector2i(1, 4)], ["grove", Vector2i(4, 9)]]},
	# 16
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 1), Vector2i(13, 1), Vector2i(13, 4), Vector2i(2, 4), Vector2i(2, 7), Vector2i(11, 7), Vector2i(11, 9), Vector2i(14, 9)]],
		"rivers": [], "lakes": [],
		"decor": [["siege", Vector2i(7, 9)], ["siege", Vector2i(0, 9)], ["woodcutters", Vector2i(14, 5)]]},
	# 17
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 4), Vector2i(10, 4), Vector2i(10, 8), Vector2i(12, 8), Vector2i(12, 5), Vector2i(14, 5)], [Vector2i(5, -1), Vector2i(5, 8), Vector2i(8, 8), Vector2i(8, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["abbey", Vector2i(13, 0)], ["field", Vector2i(2, 1)], ["graves", Vector2i(13, 9)]]},
	# 18
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 2), Vector2i(4, 2), Vector2i(4, 5), Vector2i(8, 5), Vector2i(8, 7), Vector2i(12, 7), Vector2i(12, 5), Vector2i(14, 5)], [Vector2i(8, -1), Vector2i(8, 5), Vector2i(8, 7), Vector2i(12, 7), Vector2i(12, 5), Vector2i(14, 5)], [Vector2i(3, 11), Vector2i(3, 8), Vector2i(6, 8), Vector2i(6, 5), Vector2i(8, 5), Vector2i(8, 7), Vector2i(12, 7), Vector2i(12, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["rocks", Vector2i(9, 10)], ["watch", Vector2i(11, 0)], ["grove", Vector2i(11, 2)], ["rocks", Vector2i(0, 5)]]},
	# 19
	{"castle": Vector2i(12, 4), "lanes": [[Vector2i(-1, 4), Vector2i(2, 4), Vector2i(2, 1), Vector2i(6, 1), Vector2i(6, 4), Vector2i(12, 4)], [Vector2i(9, 11), Vector2i(9, 8), Vector2i(13, 8), Vector2i(13, 5)], [Vector2i(14, -1), Vector2i(14, 2), Vector2i(10, 2), Vector2i(10, 4), Vector2i(12, 4)]],
		"rivers": [], "lakes": [],
		"decor": [["siege", Vector2i(5, 7)], ["siege", Vector2i(1, 7)], ["ruins", Vector2i(3, 4)]]},
	# 20
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 7), Vector2i(3, 7), Vector2i(3, 1), Vector2i(7, 1), Vector2i(7, 9), Vector2i(11, 9), Vector2i(11, 2), Vector2i(13, 2), Vector2i(13, 5), Vector2i(14, 5)], [Vector2i(5, -1), Vector2i(5, 5), Vector2i(7, 5), Vector2i(7, 9), Vector2i(11, 9), Vector2i(11, 2), Vector2i(13, 2), Vector2i(13, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["stones", Vector2i(13, 7)], ["graves", Vector2i(2, 9)], ["ruins", Vector2i(4, 6)]]},
	# 21
	{"castle": Vector2i(14, 6), "lanes": [[Vector2i(-1, 3), Vector2i(4, 3), Vector2i(4, 8), Vector2i(8, 8), Vector2i(8, 2), Vector2i(12, 2), Vector2i(12, 7), Vector2i(14, 7)]],
		"rivers": [], "lakes": [],
		"decor": [["ruins", Vector2i(5, 0)], ["rocks", Vector2i(2, 9)], ["watch", Vector2i(3, 1)]]},
	# 22
	{"castle": Vector2i(9, 6), "lanes": [[Vector2i(-1, 9), Vector2i(13, 9), Vector2i(13, 1), Vector2i(2, 1), Vector2i(2, 7), Vector2i(7, 7), Vector2i(7, 3), Vector2i(11, 3), Vector2i(11, 7), Vector2i(10, 7)]],
		"rivers": [], "lakes": [],
		"decor": [["ruins", Vector2i(3, 4)], ["watch", Vector2i(15, 5)], ["rocks", Vector2i(0, 0)]]},
	# 23
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 6), Vector2i(2, 6), Vector2i(2, 2), Vector2i(11, 2), Vector2i(11, 5), Vector2i(14, 5)], [Vector2i(4, 11), Vector2i(4, 8), Vector2i(11, 8), Vector2i(11, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [Rect2i(5, 4, 5, 3)],
		"decor": [["graves", Vector2i(13, 7)], ["rocks", Vector2i(1, 9)], ["crystals", Vector2i(13, 1)]]},
	# 24
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 2), Vector2i(5, 2), Vector2i(5, 7), Vector2i(9, 7), Vector2i(9, 4), Vector2i(14, 4)], [Vector2i(2, 11), Vector2i(2, 9), Vector2i(12, 9), Vector2i(12, 4), Vector2i(14, 4)]],
		"rivers": [], "lakes": [],
		"decor": [["forge", Vector2i(12, 1)], ["ruins", Vector2i(1, 6)], ["crystals", Vector2i(14, 9)]]},
	# 25
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 5), Vector2i(2, 5), Vector2i(2, 2), Vector2i(6, 2), Vector2i(6, 5), Vector2i(9, 5), Vector2i(9, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5)], [Vector2i(-1, 5), Vector2i(2, 5), Vector2i(2, 8), Vector2i(6, 8), Vector2i(6, 5), Vector2i(9, 5), Vector2i(9, 8), Vector2i(12, 8), Vector2i(12, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["graves", Vector2i(13, 9)], ["graves", Vector2i(3, 3)], ["ruins", Vector2i(13, 0)]]},
	# 26
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(-1, 3), Vector2i(10, 3), Vector2i(10, 9), Vector2i(4, 9), Vector2i(4, 6), Vector2i(13, 6), Vector2i(13, 8), Vector2i(14, 8)], [Vector2i(3, -1), Vector2i(3, 3), Vector2i(10, 3), Vector2i(10, 9), Vector2i(4, 9), Vector2i(4, 6), Vector2i(13, 6), Vector2i(13, 8), Vector2i(14, 8)]],
		"rivers": [[Vector2i(7, -1), Vector2i(7, 11)]], "lakes": [],
		"decor": [["graves", Vector2i(12, 1)], ["crystals", Vector2i(8, 0)], ["rocks", Vector2i(14, 5)]]},
	# 27
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 2), Vector2i(8, 2), Vector2i(8, 4), Vector2i(14, 4)], [Vector2i(-1, 8), Vector2i(8, 8), Vector2i(8, 6), Vector2i(12, 6), Vector2i(12, 4), Vector2i(14, 4)]],
		"rivers": [], "lakes": [],
		"decor": [["crystals", Vector2i(11, 8)], ["crystals", Vector2i(12, 1)], ["rocks", Vector2i(3, 5)]]},
	# 28
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(3, -1), Vector2i(3, 7), Vector2i(6, 7), Vector2i(6, 2), Vector2i(10, 2), Vector2i(10, 5), Vector2i(14, 5)], [Vector2i(12, 11), Vector2i(12, 8), Vector2i(8, 8), Vector2i(8, 4), Vector2i(10, 4), Vector2i(10, 5), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["stones", Vector2i(13, 0)], ["crystals", Vector2i(0, 5)], ["ruins", Vector2i(1, 9)]]},
	# 29
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(-1, 1), Vector2i(6, 1), Vector2i(6, 4), Vector2i(14, 4)], [Vector2i(-1, 9), Vector2i(6, 9), Vector2i(6, 6), Vector2i(10, 6), Vector2i(10, 4), Vector2i(14, 4)], [Vector2i(10, -1), Vector2i(10, 2), Vector2i(12, 2), Vector2i(12, 4), Vector2i(14, 4)]],
		"rivers": [], "lakes": [],
		"decor": [["obsidian", Vector2i(9, 8)], ["crystals", Vector2i(0, 4)], ["ruins", Vector2i(12, 7)]]},
	# 30
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(-1, 2), Vector2i(6, 2), Vector2i(6, 5), Vector2i(10, 5), Vector2i(10, 8), Vector2i(12, 8), Vector2i(12, 5), Vector2i(13, 5)], [Vector2i(-1, 9), Vector2i(6, 9), Vector2i(6, 5), Vector2i(10, 5), Vector2i(10, 8), Vector2i(12, 8), Vector2i(12, 5), Vector2i(13, 5)], [Vector2i(10, -1), Vector2i(10, 8), Vector2i(12, 8), Vector2i(12, 5), Vector2i(13, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["obsidian", Vector2i(12, 1)], ["crystals", Vector2i(3, 4)], ["graves", Vector2i(13, 9)]]},
]

## Coût relatif de chaque ennemi pour composer les vagues.
const ENEMY_COST := {"peasant": 1.0, "soldier": 2.2, "rider": 4.0, "knight": 8.0, "ram": 30.0, "warlord": 60.0}
## Points de vie des ennemis, niveau par niveau. Réglés par mesure : le joueur de
## référence (tests/smart_bot.gd) doit gagner chaque niveau, avec une marge qui se
## resserre au fil de la campagne (il gagnerait encore avec des ennemis 50 % plus
## résistants au niveau 1, environ 25 % à la fin du chapitre 1, 15 % au chapitre 2,
## 10 % au chapitre 3), avec un niveau de répit tous les trois niveaux.
const HP_SCALE := [1.36, 2.5, 1.42, 2.9, 1.54, 1.65, 1.66, 1.55, 4.31, 1.6,
	1.7, 1.91, 5.6, 3.45, 2.93, 2.37, 3.12, 4.4, 2.18, 3.7,
	3.45, 2.8, 4.5, 1.83, 2.6, 4.74, 3.15, 4.64, 5.6, 9.5]
## Niveau global (0-29) à partir duquel chaque ennemi apparaît.
const UNLOCK := {"peasant": 0, "soldier": 0, "rider": 2, "knight": 5, "ram": 7}
## Intervalle entre deux apparitions, par type.
const INTERVAL := {"peasant": 0.6, "soldier": 0.8, "rider": 0.55, "knight": 1.4, "ram": 5.0, "warlord": 1.0}

static var _cache := {}
## Tests automatiques : niveaux considérés comme terminés (voir Achievements.sandbox).
static var sandbox_unlocked := 0


static func count() -> int:
	return STORIES.size()


static func chapter_of(i: int) -> int:
	return int(float(i) / LEVELS_PER_CHAPTER)


static func is_chapter_start(i: int) -> bool:
	return i % LEVELS_PER_CHAPTER == 0


static func is_chapter_end(i: int) -> bool:
	return i % LEVELS_PER_CHAPTER == LEVELS_PER_CHAPTER - 1


## Toutes les données d'un niveau : titre, récit, chemin, château, vagues, or, musique.
static func get_level(i: int) -> Dictionary:
	if _cache.has(i):
		return _cache[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (i + 1)
	var layout: Dictionary = LAYOUTS[i]
	var lanes: Array = layout["lanes"]
	# Plus le chemin est court, moins les tours ont de temps : les vagues s'allègent.
	# On compte la longueur moyenne des voies et celle de la plus courte : une entrée
	# très proche du château laisse peu de temps aux tours.
	var total := 0
	var shortest := 999
	for lane in lanes:
		total += _lane_length(lane)
		shortest = mini(shortest, _lane_length(lane))
	var eff := (float(total) / lanes.size() + shortest) * 0.5
	var reach := clampf(eff / 38.0, 0.45, 1.15) * pow(0.88, lanes.size() - 1)
	var lvl := {
		"index": i,
		"chapter": chapter_of(i),
		"title": STORIES[i][0],
		"story": STORIES[i][1],
		"path": lanes[0],
		"lanes": lanes,
		"castle": Rect2i(layout["castle"], Vector2i(2, 2)),
		"rivers": layout["rivers"],
		"lakes": layout["lakes"],
		"water": _water(layout),
		"decor": layout["decor"],
		"waves": _make_waves(i, rng, lanes.size(), reach),
		# Chaque entrée de plus demande des tours de plus : un peu d'or en renfort.
		"gold": GameData.START_GOLD + 30 * chapter_of(i) + 25 * (lanes.size() - 1) + ((60 + 40 * chapter_of(i)) if is_chapter_end(i) else 0),
		"lives": GameData.START_LIVES,
		"hp_mult": HP_SCALE[i],
		"music": "res://assets/audio/niveau_%02d.ogg" % (i + 1),
		"seed": 1347 + i * 31,
	}
	_cache[i] = lvl
	return lvl


## Longueur sur la carte (en cases) d'une voie.
static func _lane_length(pts: Array) -> int:
	var n := 0
	for k in range(1, pts.size()):
		n += absi(pts[k].x - pts[k - 1].x) + absi(pts[k].y - pts[k - 1].y)
	return n - 1 # la première case est hors de la carte


## Cases d'eau : rivières (sauf sous les ponts) et lacs, sur la carte.
static func _water(layout: Dictionary) -> Array:
	var path := {}
	for lane in layout["lanes"]:
		for t in _tiles(lane):
			path[t] = true
	var out := {}
	for river in layout["rivers"]:
		for t in _tiles(river):
			if not path.has(t) and t.x >= 0 and t.y >= 0 and t.x < 16 and t.y < 11:
				out[t] = true
	for r in layout["lakes"]:
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				out[Vector2i(x, y)] = true
	return out.keys()


## Toutes les cases d'une polyligne.
static func _tiles(pts: Array) -> Array:
	var out: Array = [pts[0]]
	for k in range(1, pts.size()):
		var a: Vector2i = pts[k - 1]
		var b: Vector2i = pts[k]
		var step := Vector2i(signi(b.x - a.x), signi(b.y - a.y))
		var t := a
		while t != b:
			t += step
			out.append(t)
	return out


## Vagues : un budget de puissance qui grandit avec la vague et le niveau,
## réparti entre les ennemis déjà apparus dans la campagne.
static func _make_waves(i: int, rng: RandomNumberGenerator, n_lanes: int, reach: float) -> Array:
	var local := i % LEVELS_PER_CHAPTER
	var n := 6 + int(local / 3.0) + chapter_of(i)
	var base := (7.0 + 0.03 * i) * reach
	var tiers := ["peasant", "soldier", "rider", "knight", "ram"]
	var waves: Array = []
	for w in n:
		var budget := base * (1.0 + 1.1 * w)
		# Les ennemis plus coriaces n'arrivent qu'au fil des vagues : d'abord les
		# pillards, puis hommes d'armes, éclaireurs, chevaliers et béliers.
		var kinds: Array = []
		for t in tiers.size():
			if i >= UNLOCK[tiers[t]] and t <= 1 + int(w / 2.0):
				kinds.append(tiers[t])
		if w == 0:
			kinds = ["peasant"]
		var groups: Array = []
		var used := {}
		var delay := 0.0
		var n_groups := 1 if w == 0 else rng.randi_range(2, 3)
		for g in n_groups:
			var kind: String = kinds[rng.randi() % kinds.size()]
			# Pas deux groupes du même type dans une vague, si possible.
			for retry in 4:
				if not used.has(kind):
					break
				kind = kinds[rng.randi() % kinds.size()]
			# Les ennemis les plus forts arrivent surtout en fin de niveau.
			if g == n_groups - 1 and w >= int(n / 2.0) and kinds.size() > 2:
				var strong: String = kinds[kinds.size() - 1 - rng.randi() % 2]
				if not used.has(strong):
					kind = strong
			var share := budget / n_groups
			# Un ennemi trop cher pour la part de la vague est remplacé par un plus faible.
			while share < ENEMY_COST[kind] * 0.8 and kinds.find(kind) > 0:
				kind = kinds[kinds.find(kind) - 1]
			used[kind] = true
			var cnt := maxi(1, int(round(share / ENEMY_COST[kind])))
			# Avec plusieurs entrées, les groupes se répartissent entre elles.
			groups.append({"type": kind, "count": cnt, "interval": INTERVAL[kind], "delay": delay, "lane": (g + w) % n_lanes})
			delay += 3.0 + cnt * INTERVAL[kind] * 0.5
		waves.append(groups)
	# Boss de fin de chapitre.
	if is_chapter_end(i):
		var last: Array = waves[waves.size() - 1]
		# L'escorte du boss est plus réduite que les autres groupes de la vague.
		for g in last:
			g["count"] = maxi(1, int(g["count"] * 0.6))
		last.append({"type": "warlord", "count": 1, "interval": 1.0, "delay": 10.0, "lane": 0})
		# Au dernier chapitre, deux seigneurs arrivent par deux routes : chacun est un peu
		# moins résistant, pour que le total reste à la portée d'une bonne défense.
		if chapter_of(i) == 2:
			last[last.size() - 1]["hp"] = 0.6
			last.append({"type": "warlord", "count": 1, "interval": 1.0, "delay": 40.0, "lane": mini(1, n_lanes - 1), "hp": 0.6})
	return waves


# --- Progression sauvegardée ------------------------------------------------

## Nombre de niveaux terminés (le niveau suivant est débloqué).
static func unlocked() -> int:
	if load("res://scripts/achievements.gd").sandbox:
		return sandbox_unlocked
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("campagne", "termines", 0))


## Niveaux ouverts sur la carte : tous en mode admin.
static func open_count() -> int:
	return count() if load("res://scripts/achievements.gd").is_admin() else unlocked()


static func mark_won(i: int) -> void:
	if load("res://scripts/achievements.gd").sandbox:
		return
	if i + 1 <= unlocked():
		return
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("campagne", "termines", i + 1)
	cfg.save(SAVE_PATH)
