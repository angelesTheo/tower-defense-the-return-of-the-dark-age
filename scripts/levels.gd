## Campagne : 10 chapitres de 10 niveaux, avec leur histoire, leur carte,
## leurs vagues et leur musique. Les cartes (tracés, château, décor) sont
## dessinées à la main ; les vagues sont générées à partir d'une graine fixe,
## elles sont donc identiques à chaque partie.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")
const Achievements := preload("res://scripts/achievements.gd")
const Casting := preload("res://scripts/casting.gd")

const LEVELS_PER_CHAPTER := 10
const SAVE_PATH := "user://progression.cfg"

# Textes du récit et cartes générées (tools/level_design/gen.py) : lignes longues assumées.
# gdlint: disable=max-line-length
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
		"outro": "Le Seigneur des Ténèbres tombe et sa tour s'écroule. La brume se lève sur les Terres de Cendre pour la première fois depuis trois cents ans. Mais dans les décombres, une ombre s'échappe et file vers l'ouest, vers les marais de Morteval. L'Âge Sombre n'est pas encore fini.",
	},
	{
		"title": "Les Marais de Morteval",
		"theme": "swamp",
		"intro": "L'ombre du Seigneur s'est réfugiée dans les marais de Morteval, où la brume ne se lève jamais. La Reine des Brumes, sa première générale, y lève une armée de spectres.",
		"outro": "La Reine des Brumes se dissout dans l'eau noire. Les marais respirent enfin, mais les éclaireurs signalent d'étranges machines de guerre dans les Cols de Givre.",
	},
	{
		"title": "Les Cols de Givre",
		"theme": "snow",
		"intro": "Les Cols de Givre sont gardés par Vorgrim le Briseur, maître des machines de siège. Ses tours roulantes avancent sur la neige comme des châteaux vivants.",
		"outro": "La grande tour de Vorgrim s'effondre dans le gouffre. Du sommet du col, on aperçoit la mer… et une flotte de navires noirs.",
	},
	{
		"title": "La Côte des Naufrageurs",
		"theme": "coast",
		"intro": "La Côte des Naufrageurs est battue par les tempêtes. L'Amiral Noyé y débarque ses morts, et ses nécromanciens relèvent chaque marin perdu en mer.",
		"outro": "L'Amiral Noyé retourne au fond de l'océan. Dans sa cabine, une vieille carte mène aux ruines de l'Ancien Royaume.",
	},
	{
		"title": "Les Ruines de l'Ancien Royaume",
		"theme": "ruins",
		"intro": "Les ruines de l'Ancien Royaume cachent le trône que convoite le Seigneur. Ses champions en armure dorée en gardent chaque pierre.",
		"outro": "Le Champion-Roi tombe devant le trône vide. Les érudits ont compris : le Seigneur veut les os des anciens rois pour renaître.",
	},
	{
		"title": "Le Cimetière des Rois",
		"theme": "graveyard",
		"intro": "Le Cimetière des Rois abrite les os des souverains d'autrefois. Si le Seigneur s'en empare, il renaîtra plus fort que jamais.",
		"outro": "Le Fossoyeur s'effondre au lever du soleil, les mains vides. Furieux, le Seigneur lance toutes ses armées sur les Plaines Brûlées.",
	},
	{
		"title": "Les Plaines Brûlées",
		"theme": "burnt",
		"intro": "Les Plaines Brûlées sont devenues le champ de bataille de toute une guerre. L'armée du roi et celle du Seigneur s'y affrontent jour et nuit.",
		"outro": "Le Héraut de la Fin se tait pour toujours. Le chemin de la Citadelle des Ténèbres est ouvert.",
	},
	{
		"title": "La Citadelle des Ténèbres",
		"theme": "citadel",
		"intro": "La Citadelle des Ténèbres se dresse sur un pic d'obsidienne. Le Seigneur y renaît et rassemble tout ce qui lui reste. Ce sera la dernière bataille.",
		"outro": "Le cœur de cristal vole en éclats et le Seigneur des Ténèbres disparaît pour toujours. Sur toute la terre, le soleil se lève : l'Âge Sombre est terminé, et votre nom entre dans la légende.",
	},
]

## [titre, récit avant le niveau]. Un par niveau, dans l'ordre de la campagne.
const STORIES := [
	# Chapitre 1 : La Forêt de Brumeval
	["Le fort d'Aubépine", "Les premiers pillards squelettes approchent du fort. Montrez à vos hommes que les morts peuvent tomber une seconde fois."],
	["Le moulin de la Saule", "Le meunier signale des silhouettes dans la brume, le long de la rivière. Protégez le moulin : il nourrit toute la vallée."],
	["Le gué des Corbeaux", "Les éclaireurs à capuche rouge traversent le gué à toute allure. Ils sont rapides : postez vos archers tôt."],
	["Le village de Fougères", "Les villageois se sont réfugiés derrière la palissade. Les hommes d'armes squelettes arrivent en rangs serrés."],
	["La clairière des Pierres", "Au centre de la forêt, un cercle de pierres anciennes. Malgrave y puise sa magie, et Grimoald en garde les runes. Repoussez-le."],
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
	["Le col du Faucon", "Un passage étroit entre deux collines. L'ennemi doit s'y engager en file, derrière Roderic le Faucon et ses éclaireurs."],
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
	["Le cimetière des rois", "Les anciens rois oubliés reposent ici. Le Seigneur des Ténèbres a réveillé leur garde personnelle, et Aldemar, son capitaine."],
	["Le pont d'os", "Un pont fait d'ossements traverse un gouffre sans fond. L'ennemi ne doit pas atteindre l'autre rive."],
	["Les cristaux maudits", "Des cristaux violets nourrissent l'armée des morts. Chaque vague est plus forte que la précédente."],
	["L'éclipse", "Le soleil disparaît derrière la lune. Pendant l'éclipse, les morts ne craignent plus rien."],
	["Les portes d'Obsidienne", "Les portes de la tour du Seigneur sont devant vous. Toute son armée s'y est rassemblée."],
	["Le Seigneur des Ténèbres", "Le Seigneur des Ténèbres descend lui-même sur le champ de bataille. Tenez bon : c'est la dernière bataille de l'Âge Sombre."],
	# Chapitre 4 : Les Marais de Morteval
	["Les brumes de Morteval", "L'âme du Seigneur a fui vers l'ouest, dans les marais de Morteval. Ses derniers fidèles s'y regroupent : coupez-leur la route."],
	["Le village sur pilotis", "Les pêcheurs de Morteval vivent sur des maisons de bois plantées dans la vase. Les pillards arrivent par les passerelles."],
	["Les feux follets", "Des silhouettes pâles glissent au-dessus de l'eau. Flèches et lames les traversent sans les blesser. La vieille mage Iselde propose son aide."],
	["La tour d'Iselde", "Iselde vous confie sa tour de cristal. Les spectres en ont fait leur cible : tenez-la à tout prix."],
	["Le gué des Noyés", "On dit que le gué des Noyés rend ses morts. Ce soir, le Passeur les conduit par dizaines sur votre rive."],
	["La chaussée de pierre", "Une ancienne chaussée traverse le marais. C'est la seule route sûre, et l'ennemi la veut aussi."],
	["L'île aux Saules", "Sur l'île aux Saules, les chevaliers noirs ont dressé un camp. Les spectres les guident dans la brume."],
	["Le moulin englouti", "Un moulin à moitié noyé garde la dernière digue du marais. Si elle cède, toute la vallée sera inondée."],
	["La nuit des lanternes", "Mille lanternes vertes s'allument dans les roseaux : toute l'armée spectrale se met en marche."],
	["La Reine des Brumes", "La Reine des Brumes, première générale du Seigneur, sort de son tombeau de vase. Brisez-la et le marais sera libre."],
	# Chapitre 5 : Les Cols de Givre
	["Le pied des montagnes", "Les survivants de la Reine ont fui vers les Cols de Givre. La neige commence à tomber sur votre colonne."],
	["Le refuge des bergers", "Les bergers des cols vous offrent un abri. En échange, défendez leurs troupeaux contre les pillards gelés."],
	["Les forteresses roulantes", "Vorgrim fait avancer d'immenses tours de siège sur la glace. Les nains de Pierrefroide vous livrent leur première bombarde."],
	["La forge de Pierrefroide", "Les forges naines tournent jour et nuit pour fondre vos canons. Protégez-les des tours de siège."],
	["Le pont de glace", "Un pont de glace enjambe le gouffre. S'il tient sous le poids des tours de siège, Skarn, le seigneur du gel, passera avec elles."],
	["Le col du Loup", "Le col est si étroit que deux hommes n'y passent pas de front. Un piège parfait… pour l'un des deux camps."],
	["L'avalanche", "Une avalanche a coupé la route principale. L'ennemi contourne par les sentiers de chèvres."],
	["Le monastère des Neiges", "Les moines du monastère des Neiges sonnent le cor : une armée entière gravit la montagne."],
	["La tempête blanche", "La tempête efface tout. On n'entend que le grincement des tours de siège dans le blizzard."],
	["Vorgrim le Briseur", "Vorgrim mène sa plus grande tour de siège vers le sommet. Abattez-la, et le Briseur avec elle."],
	# Chapitre 6 : La Côte des Naufrageurs
	["Les falaises blanches", "Au-delà des montagnes, la mer. Une flotte de navires noirs mouille au large de la côte."],
	["Le port de Sel", "Le port de Sel est la dernière ville libre de la côte. Ses marins se joignent à vous."],
	["Les morts de la marée", "Sur les plages, des nécromanciens relèvent les noyés. Les charpentiers du port montent un trébuchet pour les frapper de loin."],
	["Le phare de Brisemer", "Si le phare s'éteint, les navires du roi s'écraseront sur les récifs. Gardez sa flamme allumée."],
	["La crique des contrebandiers", "Morgane la contrebandière connaît un passage secret dans les falaises. Elle l'a vendu à l'ennemi, et vient chercher votre or."],
	["Les chantiers navals", "L'ennemi veut brûler les chantiers où l'on construit la flotte royale. Ne le laissez pas approcher."],
	["Le cimetière marin", "Les tombes des marins disparus bordent la falaise. Les nécromanciens y trouvent une armée toute prête."],
	["Les récifs", "La marée basse découvre plusieurs chemins entre les récifs. L'ennemi les prend tous à la fois."],
	["La tempête sur Brisemer", "La plus grande tempête depuis cent ans frappe la côte, et la flotte noire en profite pour débarquer."],
	["L'Amiral Noyé", "L'Amiral Noyé, nécromancien des mers, débarque à la tête de ses morts. Renvoyez-le au fond de l'océan."],
	# Chapitre 7 : Les Ruines de l'Ancien Royaume
	["La route des rois", "La carte de l'Amiral mène aux ruines de l'Ancien Royaume, où le Seigneur rassemble ses meilleurs guerriers."],
	["Les colonnes brisées", "Des colonnes de marbre jonchent le sol. Derrière elles, l'ennemi vous guette."],
	["Les champions d'os", "Des champions en armure dorée marchent en tête. Vos coups glissent sur leur armure : les vétérans lèvent l'étendard de guerre."],
	["Le grand amphithéâtre", "Dans l'amphithéâtre de l'Ancien Royaume, les champions s'entraînent au combat. Faites-en leur tombeau."],
	["L'aqueduc", "L'aqueduc apporte encore l'eau aux ruines. Le légat Octave le suit comme une route, au pas de charge."],
	["La bibliothèque engloutie", "Les livres de l'Ancien Royaume parlent d'un moyen de vaincre le Seigneur pour toujours. Protégez les érudits."],
	["Le jardin de pierre", "Des statues de héros oubliés bordent les allées. Certaines semblent bouger quand on ne les regarde pas."],
	["Les catacombes", "Sous les ruines s'étendent des catacombes. Les morts en sortent par plusieurs portes à la fois."],
	["Le trône vide", "Le trône de l'Ancien Royaume attend un nouveau roi. Le Seigneur des Ténèbres veut s'y asseoir."],
	["Le Champion-Roi", "Le Champion-Roi, général de fer du Seigneur, défend le trône en personne. Que vos étendards flottent sur les ruines."],
	# Chapitre 8 : Le Cimetière des Rois
	["Les portes du cimetière", "Le Seigneur a besoin des os des anciens rois pour renaître. Leur cimetière est sa prochaine cible."],
	["L'allée des gisants", "Les statues des rois couchés bordent l'allée. Les morts marchent entre elles."],
	["La chapelle ardente", "Les prêtres veillent la chapelle ardente. Ses cierges doivent brûler jusqu'à l'aube."],
	["Les cryptes", "Les cryptes s'ouvrent l'une après l'autre. Chaque tombe libère un nouveau mort."],
	["Le mausolée d'Aldric", "Aldric, le premier roi, repose ici. La Pleureuse hante son mausolée, et son cri fait taire jusqu'aux tours."],
	["La brume des tombes", "Une brume froide monte des tombes. Spectres et nécromanciens avancent ensemble."],
	["Le carré des chevaliers", "Les chevaliers de l'Ancien Royaume reposent sous des dalles de bronze. Les champions veulent leurs armes."],
	["Les fossoyeurs", "Les fossoyeurs connaissent chaque allée du cimetière. Écoutez-les : les morts arrivent de partout."],
	["La veillée des rois", "Toute la nuit, les morts assiègent la nécropole. Tenez jusqu'à l'aube."],
	["Le Fossoyeur des Rois", "Le Fossoyeur, plus vieux serviteur du Seigneur, vient chercher les os d'Aldric. Arrêtez-le avant le lever du soleil."],
	# Chapitre 9 : Les Plaines Brûlées
	["Le front", "Les armées du roi et du Seigneur s'affrontent dans les plaines. Vous tenez le flanc gauche."],
	["Les tranchées", "Des tranchées zèbrent la plaine. L'ennemi s'y glisse pour surprendre vos tours."],
	["Le village en cendres", "Il ne reste du village que des cheminées noircies. Les survivants comptent sur vous."],
	["Les moulins de guerre", "Les moulins de la plaine moulent le grain de l'armée royale. Sans eux, plus de pain pour les soldats."],
	["La charge des champions", "Harduin le Rouge lance ses champions en ligne, épaule contre épaule. Vos étendards doivent tenir."],
	["Le camp du roi", "Le roi lui-même campe derrière vos lignes. Pas un ennemi ne doit l'atteindre."],
	["Les tours en flammes", "L'ennemi lance ses tours de siège en flammes contre vos remparts."],
	["La plaine des Corbeaux", "Les corbeaux tournent au-dessus du champ de bataille. Toutes les armées convergent ici."],
	["La dernière ligne", "Derrière vous, la route de la capitale. Devant vous, toute l'armée du Seigneur."],
	["Le Héraut de la Fin", "Le Héraut de la Fin, porte-voix du Seigneur, mène l'assaut final sur les plaines. Faites-le taire."],
	# Chapitre 10 : La Citadelle des Ténèbres
	["Les portes de la Citadelle", "Au bout des plaines se dresse la Citadelle des Ténèbres. C'est là que le Seigneur renaît."],
	["Les remparts noirs", "Vos tours prennent pied au pied des remparts noirs. L'ennemi tente de vous rejeter."],
	["La cour des captifs", "Dans la cour de la Citadelle, les prisonniers du Seigneur attendent qu'on les libère."],
	["Les forges d'obsidienne", "Les forges de la Citadelle fabriquent les armures des champions. Éteignez-les."],
	["Le pont-levis", "Le pont-levis s'abaisse : le connétable d'Obsidienne et toute sa garnison sortent à votre rencontre."],
	["Les jardins de cendre", "Rien ne pousse dans les jardins de cendre, sinon les cristaux noirs du Seigneur."],
	["La salle des généraux", "Les ombres des quatre généraux vaincus se relèvent une dernière fois."],
	["L'escalier sans fin", "L'escalier monte vers le sommet de la Citadelle. Chaque marche se paie cher."],
	["Le cœur de cristal", "Au sommet bat le cœur de cristal noir du Seigneur. Il faut le briser."],
	["Le Seigneur des Ténèbres", "Le Seigneur des Ténèbres renaît dans toute sa puissance, entouré de ses deux ombres. C'est la bataille finale : l'Âge Sombre doit finir pour toujours."],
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
	# 31
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 9), Vector2i(3, 9), Vector2i(3, 2), Vector2i(6, 2), Vector2i(6, 9), Vector2i(8, 9), Vector2i(8, 7), Vector2i(12, 7), Vector2i(12, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [], "lakes": [Rect2i(8, 3, 5, 3)],
		"decor": [["reeds", Vector2i(1, 1)], ["deadwood", Vector2i(0, 4)], ["reeds", Vector2i(8, 2)], ["grove", Vector2i(4, 8)]]},
	# 32
	{"castle": Vector2i(12, 4), "lanes": [[Vector2i(8, 11), Vector2i(8, 8), Vector2i(10, 8), Vector2i(10, 5), Vector2i(5, 5), Vector2i(5, 8), Vector2i(1, 8), Vector2i(1, 3), Vector2i(8, 3), Vector2i(8, 1), Vector2i(13, 1), Vector2i(13, 4)]],
		"rivers": [], "lakes": [Rect2i(12, 8, 4, 3), Rect2i(1, 0, 5, 2)],
		"decor": [["stilts", Vector2i(9, 9)], ["reeds", Vector2i(2, 10)], ["deadwood", Vector2i(2, 6)]]},
	# 33
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 9), Vector2i(4, 9), Vector2i(4, 6), Vector2i(1, 6), Vector2i(1, 3), Vector2i(6, 3), Vector2i(6, 8), Vector2i(11, 8), Vector2i(11, 3), Vector2i(14, 3), Vector2i(14, 8)]],
		"rivers": [], "lakes": [Rect2i(8, 0, 5, 2), Rect2i(0, 0, 5, 2)],
		"decor": [["reeds", Vector2i(6, 1)], ["graves", Vector2i(5, 9)], ["deadwood", Vector2i(8, 5)]]},
	# 34
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(-1, 8), Vector2i(2, 8), Vector2i(2, 2), Vector2i(5, 2), Vector2i(5, 9), Vector2i(12, 9), Vector2i(12, 2), Vector2i(14, 2), Vector2i(14, 5)], [Vector2i(8, -1), Vector2i(8, 4), Vector2i(12, 4), Vector2i(12, 2), Vector2i(14, 2), Vector2i(14, 5)]],
		"rivers": [], "lakes": [Rect2i(7, 6, 4, 2)],
		"decor": [["crystals", Vector2i(0, 0)], ["stilts", Vector2i(12, 0)], ["reeds", Vector2i(14, 10)]]},
	# 35
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(1, -1), Vector2i(1, 3), Vector2i(5, 3), Vector2i(5, 6), Vector2i(2, 6), Vector2i(2, 9), Vector2i(9, 9), Vector2i(9, 2), Vector2i(14, 2), Vector2i(14, 7)]],
		"rivers": [], "lakes": [Rect2i(3, 0, 5, 2)],
		"decor": [["graves", Vector2i(13, 0)], ["reeds", Vector2i(9, 0)], ["pond", Vector2i(6, 2)], ["deadwood", Vector2i(11, 8)]]},
	# 36
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 9), Vector2i(3, 9), Vector2i(3, 2), Vector2i(7, 2), Vector2i(7, 6), Vector2i(9, 6), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 8)], [Vector2i(11, 11), Vector2i(11, 4), Vector2i(14, 4), Vector2i(14, 8)]],
		"rivers": [], "lakes": [Rect2i(5, 8, 5, 3)],
		"decor": [["stones", Vector2i(0, 0)], ["reeds", Vector2i(0, 7)], ["deadwood", Vector2i(0, 4)]]},
	# 37
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 9), Vector2i(3, 9), Vector2i(3, 2), Vector2i(8, 2), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(6, 11), Vector2i(6, 2), Vector2i(8, 2), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 2)]],
		"rivers": [], "lakes": [Rect2i(10, 3, 3, 3)],
		"decor": [["camp", Vector2i(1, 0)], ["grove", Vector2i(0, 5)], ["reeds", Vector2i(10, 6)]]},
	# 38
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(-1, 9), Vector2i(7, 9), Vector2i(7, 5), Vector2i(5, 5), Vector2i(5, 1), Vector2i(10, 1), Vector2i(10, 8), Vector2i(14, 8), Vector2i(14, 5)], [Vector2i(1, -1), Vector2i(1, 4), Vector2i(5, 4), Vector2i(5, 1), Vector2i(10, 1), Vector2i(10, 8), Vector2i(14, 8), Vector2i(14, 5)]],
		"rivers": [], "lakes": [Rect2i(12, 0, 4, 3), Rect2i(0, 6, 4, 2)],
		"decor": [["mill", Vector2i(4, 6)], ["pond", Vector2i(11, 10)], ["reeds", Vector2i(3, 0)]]},
	# 39
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(6, -1), Vector2i(6, 2), Vector2i(1, 2), Vector2i(1, 4), Vector2i(5, 4), Vector2i(5, 6), Vector2i(11, 6), Vector2i(11, 1), Vector2i(14, 1), Vector2i(14, 5)], [Vector2i(-1, 9), Vector2i(4, 9), Vector2i(4, 7), Vector2i(2, 7), Vector2i(2, 4), Vector2i(5, 4), Vector2i(5, 6), Vector2i(11, 6), Vector2i(11, 1), Vector2i(14, 1), Vector2i(14, 5)]],
		"rivers": [], "lakes": [Rect2i(9, 8, 5, 3)],
		"decor": [["reeds", Vector2i(9, 0)], ["reeds", Vector2i(0, 0)], ["stilts", Vector2i(6, 9)], ["deadwood", Vector2i(7, 3)]]},
	# 40
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 8), Vector2i(3, 8), Vector2i(3, 5), Vector2i(1, 5), Vector2i(1, 2), Vector2i(6, 2), Vector2i(6, 9), Vector2i(9, 9), Vector2i(9, 7), Vector2i(11, 7), Vector2i(11, 2), Vector2i(14, 2)], [Vector2i(8, -1), Vector2i(8, 5), Vector2i(11, 5), Vector2i(11, 2), Vector2i(14, 2)]],
		"rivers": [], "lakes": [Rect2i(13, 8, 3, 3)],
		"decor": [["ruins", Vector2i(13, 5)], ["graves", Vector2i(0, 9)], ["deadwood", Vector2i(11, 9)], ["reeds", Vector2i(3, 0)]]},
	# 41
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(1, 11), Vector2i(1, 3), Vector2i(6, 3), Vector2i(6, 9), Vector2i(8, 9), Vector2i(8, 2), Vector2i(14, 2), Vector2i(14, 8)]],
		"rivers": [[Vector2i(9, -1), Vector2i(9, 11)]], "lakes": [],
		"decor": [["grove", Vector2i(3, 8)], ["rocks", Vector2i(7, 0)], ["camp", Vector2i(11, 6)]]},
	# 42
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(2, 11), Vector2i(2, 3), Vector2i(4, 3), Vector2i(4, 5), Vector2i(6, 5), Vector2i(6, 9), Vector2i(9, 9), Vector2i(9, 5), Vector2i(11, 5), Vector2i(11, 1), Vector2i(14, 1), Vector2i(14, 4)]],
		"rivers": [[Vector2i(-1, 7), Vector2i(16, 7)]], "lakes": [],
		"decor": [["field", Vector2i(3, 0)], ["camp", Vector2i(12, 9)], ["grove", Vector2i(7, 0)]]},
	# 43
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(1, -1), Vector2i(1, 2), Vector2i(3, 2), Vector2i(3, 9), Vector2i(5, 9), Vector2i(5, 3), Vector2i(9, 3), Vector2i(9, 9), Vector2i(14, 9), Vector2i(14, 6)], [Vector2i(12, -1), Vector2i(12, 4), Vector2i(9, 4), Vector2i(9, 9), Vector2i(14, 9), Vector2i(14, 6)]],
		"rivers": [[Vector2i(6, -1), Vector2i(6, 11)]], "lakes": [],
		"decor": [["siege", Vector2i(8, 0)], ["rocks", Vector2i(11, 7)], ["grove", Vector2i(14, 1)]]},
	# 44
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 1), Vector2i(2, 1), Vector2i(2, 8), Vector2i(5, 8), Vector2i(5, 3), Vector2i(11, 3), Vector2i(11, 9), Vector2i(13, 9), Vector2i(13, 1)]],
		"rivers": [[Vector2i(10, -1), Vector2i(10, 11)]], "lakes": [],
		"decor": [["forge", Vector2i(7, 9)], ["camp", Vector2i(8, 5)], ["rocks", Vector2i(5, 0)]]},
	# 45
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(6, -1), Vector2i(6, 7), Vector2i(3, 7), Vector2i(3, 9), Vector2i(8, 9), Vector2i(8, 5), Vector2i(10, 5), Vector2i(10, 1), Vector2i(14, 1), Vector2i(14, 7)], [Vector2i(-1, 5), Vector2i(6, 5), Vector2i(6, 7), Vector2i(3, 7), Vector2i(3, 9), Vector2i(8, 9), Vector2i(8, 5), Vector2i(10, 5), Vector2i(10, 1), Vector2i(14, 1), Vector2i(14, 7)]],
		"rivers": [[Vector2i(5, -1), Vector2i(5, 11)]], "lakes": [],
		"decor": [["rocks", Vector2i(10, 10)], ["grove", Vector2i(0, 8)], ["siege", Vector2i(1, 1)]]},
	# 46
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(1, -1), Vector2i(1, 5), Vector2i(5, 5), Vector2i(5, 2), Vector2i(8, 2), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(3, 11), Vector2i(3, 8), Vector2i(8, 8), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [[Vector2i(-1, 6), Vector2i(16, 6)]], "lakes": [],
		"decor": [["rocks", Vector2i(10, 3)], ["rocks", Vector2i(0, 10)], ["watch", Vector2i(4, 1)]]},
	# 47
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 7), Vector2i(2, 7), Vector2i(2, 2), Vector2i(9, 2), Vector2i(9, 7), Vector2i(12, 7), Vector2i(12, 1), Vector2i(14, 1), Vector2i(14, 8)], [Vector2i(6, 11), Vector2i(6, 6), Vector2i(2, 6), Vector2i(2, 2), Vector2i(9, 2), Vector2i(9, 7), Vector2i(12, 7), Vector2i(12, 1), Vector2i(14, 1), Vector2i(14, 8)]],
		"rivers": [[Vector2i(11, -1), Vector2i(11, 11)]], "lakes": [],
		"decor": [["rocks", Vector2i(1, 10)], ["rocks", Vector2i(0, 0)], ["grove", Vector2i(7, 3)], ["rocks", Vector2i(8, 9)]]},
	# 48
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(12, 11), Vector2i(12, 3), Vector2i(8, 3), Vector2i(8, 5), Vector2i(1, 5), Vector2i(1, 3), Vector2i(6, 3), Vector2i(6, 1), Vector2i(13, 1)], [Vector2i(-1, 8), Vector2i(4, 8), Vector2i(4, 5), Vector2i(1, 5), Vector2i(1, 3), Vector2i(6, 3), Vector2i(6, 1), Vector2i(13, 1)]],
		"rivers": [[Vector2i(-1, 2), Vector2i(16, 2)]], "lakes": [],
		"decor": [["abbey", Vector2i(9, 7)], ["grove", Vector2i(14, 8)], ["stones", Vector2i(5, 8)]]},
	# 49
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 9), Vector2i(3, 9), Vector2i(3, 3), Vector2i(7, 3), Vector2i(7, 1), Vector2i(9, 1), Vector2i(9, 4), Vector2i(11, 4), Vector2i(11, 8), Vector2i(14, 8), Vector2i(14, 1)], [Vector2i(6, 11), Vector2i(6, 3), Vector2i(7, 3), Vector2i(7, 1), Vector2i(9, 1), Vector2i(9, 4), Vector2i(11, 4), Vector2i(11, 8), Vector2i(14, 8), Vector2i(14, 1)]],
		"rivers": [[Vector2i(10, -1), Vector2i(10, 11)]], "lakes": [],
		"decor": [["siege", Vector2i(3, 0)], ["rocks", Vector2i(0, 4)], ["grove", Vector2i(8, 6)]]},
	# 50
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(4, 11), Vector2i(4, 8), Vector2i(1, 8), Vector2i(1, 1), Vector2i(4, 1), Vector2i(4, 3), Vector2i(11, 3), Vector2i(11, 7), Vector2i(14, 7), Vector2i(14, 1)], [Vector2i(8, 11), Vector2i(8, 6), Vector2i(1, 6), Vector2i(1, 1), Vector2i(4, 1), Vector2i(4, 3), Vector2i(11, 3), Vector2i(11, 7), Vector2i(14, 7), Vector2i(14, 1)]],
		"rivers": [[Vector2i(6, -1), Vector2i(6, 11)]], "lakes": [],
		"decor": [["siege", Vector2i(7, 0)], ["forge", Vector2i(13, 9)], ["rocks", Vector2i(10, 9)]]},
	# 51
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 9), Vector2i(4, 9), Vector2i(4, 5), Vector2i(2, 5), Vector2i(2, 3), Vector2i(6, 3), Vector2i(6, 8), Vector2i(11, 8), Vector2i(11, 6), Vector2i(13, 6), Vector2i(13, 1)]],
		"rivers": [[Vector2i(-1, 2), Vector2i(16, 2)]], "lakes": [Rect2i(13, 8, 3, 3)],
		"decor": [["rocks", Vector2i(0, 7)], ["lighthouse", Vector2i(4, 1)], ["grove", Vector2i(10, 3)]]},
	# 52
	{"castle": Vector2i(14, 4), "lanes": [[Vector2i(1, 11), Vector2i(1, 8), Vector2i(6, 8), Vector2i(6, 1), Vector2i(8, 1), Vector2i(8, 4), Vector2i(11, 4), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 5)], [Vector2i(-1, 2), Vector2i(3, 2), Vector2i(3, 6), Vector2i(6, 6), Vector2i(6, 1), Vector2i(8, 1), Vector2i(8, 4), Vector2i(11, 4), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 5)]],
		"rivers": [[Vector2i(5, -1), Vector2i(5, 11)]], "lakes": [Rect2i(10, 0, 5, 3)],
		"decor": [["boat", Vector2i(7, 9)], ["village", Vector2i(0, 6)], ["field", Vector2i(8, 6)]]},
	# 53
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 1), Vector2i(6, 1), Vector2i(6, 5), Vector2i(3, 5), Vector2i(3, 9), Vector2i(8, 9), Vector2i(8, 2), Vector2i(14, 2)], [Vector2i(13, 11), Vector2i(13, 8), Vector2i(8, 8), Vector2i(8, 2), Vector2i(14, 2)]],
		"rivers": [[Vector2i(5, -1), Vector2i(5, 11)]], "lakes": [Rect2i(11, 4, 5, 3)],
		"decor": [["boat", Vector2i(0, 3)], ["graves", Vector2i(0, 7)], ["woodcutters", Vector2i(11, 0)]]},
	# 54
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(5, 11), Vector2i(5, 6), Vector2i(2, 6), Vector2i(2, 3), Vector2i(8, 3), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(-1, 9), Vector2i(3, 9), Vector2i(3, 6), Vector2i(2, 6), Vector2i(2, 3), Vector2i(8, 3), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [[Vector2i(4, -1), Vector2i(4, 11)]], "lakes": [Rect2i(6, 0, 5, 2)],
		"decor": [["lighthouse", Vector2i(0, 6)], ["rocks", Vector2i(11, 3)], ["boat", Vector2i(10, 6)]]},
	# 55
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 3), Vector2i(2, 3), Vector2i(2, 9), Vector2i(4, 9), Vector2i(4, 2), Vector2i(11, 2), Vector2i(11, 5), Vector2i(14, 5), Vector2i(14, 1)], [Vector2i(9, 11), Vector2i(9, 7), Vector2i(4, 7), Vector2i(4, 2), Vector2i(11, 2), Vector2i(11, 5), Vector2i(14, 5), Vector2i(14, 1)]],
		"rivers": [[Vector2i(-1, 4), Vector2i(16, 4)]], "lakes": [Rect2i(11, 7, 5, 3)],
		"decor": [["boat", Vector2i(1, 0)], ["rocks", Vector2i(10, 0)], ["camp", Vector2i(6, 9)]]},
	# 56
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(7, -1), Vector2i(7, 3), Vector2i(2, 3), Vector2i(2, 9), Vector2i(6, 9), Vector2i(6, 5), Vector2i(9, 5), Vector2i(9, 2), Vector2i(14, 2)], [Vector2i(12, 11), Vector2i(12, 8), Vector2i(6, 8), Vector2i(6, 5), Vector2i(9, 5), Vector2i(9, 2), Vector2i(14, 2)]],
		"rivers": [[Vector2i(4, -1), Vector2i(4, 11)]], "lakes": [Rect2i(11, 4, 5, 3)],
		"decor": [["boat", Vector2i(1, 0)], ["woodcutters", Vector2i(14, 8)], ["siege", Vector2i(9, 0)]]},
	# 57
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(-1, 3), Vector2i(3, 3), Vector2i(3, 1), Vector2i(6, 1), Vector2i(6, 6), Vector2i(1, 6), Vector2i(1, 8), Vector2i(8, 8), Vector2i(8, 4), Vector2i(13, 4)], [Vector2i(14, 11), Vector2i(14, 7), Vector2i(8, 7), Vector2i(8, 4), Vector2i(13, 4)], [Vector2i(12, -1), Vector2i(12, 2), Vector2i(6, 2), Vector2i(6, 6), Vector2i(1, 6), Vector2i(1, 8), Vector2i(8, 8), Vector2i(8, 4), Vector2i(13, 4)]],
		"rivers": [[Vector2i(2, -1), Vector2i(2, 11)]], "lakes": [Rect2i(10, 9, 3, 2)],
		"decor": [["graves", Vector2i(13, 1)], ["lighthouse", Vector2i(7, 0)], ["rocks", Vector2i(7, 10)]]},
	# 58
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(6, 11), Vector2i(6, 8), Vector2i(1, 8), Vector2i(1, 5), Vector2i(7, 5), Vector2i(7, 3), Vector2i(10, 3), Vector2i(10, 8), Vector2i(14, 8), Vector2i(14, 1)], [Vector2i(-1, 2), Vector2i(5, 2), Vector2i(5, 5), Vector2i(7, 5), Vector2i(7, 3), Vector2i(10, 3), Vector2i(10, 8), Vector2i(14, 8), Vector2i(14, 1)]],
		"rivers": [[Vector2i(-1, 6), Vector2i(16, 6)]], "lakes": [Rect2i(7, 0, 5, 2)],
		"decor": [["rocks", Vector2i(3, 0)], ["rocks", Vector2i(14, 10)], ["boat", Vector2i(1, 3)]]},
	# 59
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 1), Vector2i(4, 1), Vector2i(4, 6), Vector2i(1, 6), Vector2i(1, 9), Vector2i(7, 9), Vector2i(7, 2), Vector2i(14, 2)], [Vector2i(11, 11), Vector2i(11, 8), Vector2i(14, 8), Vector2i(14, 6), Vector2i(7, 6), Vector2i(7, 2), Vector2i(14, 2)]],
		"rivers": [[Vector2i(-1, 5), Vector2i(16, 5)]], "lakes": [],
		"decor": [["boat", Vector2i(7, 0)], ["lighthouse", Vector2i(15, 9)], ["wreck", Vector2i(0, 3)]]},
	# 60
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 1), Vector2i(5, 1), Vector2i(5, 4), Vector2i(10, 4), Vector2i(10, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(1, 11), Vector2i(1, 3), Vector2i(5, 3), Vector2i(5, 4), Vector2i(10, 4), Vector2i(10, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(6, 11), Vector2i(6, 7), Vector2i(8, 7), Vector2i(8, 4), Vector2i(10, 4), Vector2i(10, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [[Vector2i(-1, 8), Vector2i(16, 8)]], "lakes": [Rect2i(7, 0, 5, 3)],
		"decor": [["boat", Vector2i(2, 6)], ["graves", Vector2i(11, 5)], ["wreck", Vector2i(3, 9)]]},
	# 61
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(1, 11), Vector2i(1, 4), Vector2i(7, 4), Vector2i(7, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(7, -1), Vector2i(7, 2), Vector2i(12, 2), Vector2i(12, 6), Vector2i(7, 6), Vector2i(7, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["columns", Vector2i(0, 0)], ["statue", Vector2i(5, 6)], ["ruins", Vector2i(3, 9)]]},
	# 62
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 9), Vector2i(5, 9), Vector2i(5, 2), Vector2i(8, 2), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 2)], [Vector2i(2, -1), Vector2i(2, 6), Vector2i(5, 6), Vector2i(5, 2), Vector2i(8, 2), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 2)]],
		"rivers": [], "lakes": [],
		"decor": [["columns", Vector2i(10, 4)], ["columns", Vector2i(6, 0)], ["rocks", Vector2i(13, 10)]]},
	# 63
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(1, -1), Vector2i(1, 3), Vector2i(6, 3), Vector2i(6, 9), Vector2i(11, 9), Vector2i(11, 2), Vector2i(14, 2), Vector2i(14, 7)], [Vector2i(2, 11), Vector2i(2, 3), Vector2i(6, 3), Vector2i(6, 9), Vector2i(11, 9), Vector2i(11, 2), Vector2i(14, 2), Vector2i(14, 7)]],
		"rivers": [], "lakes": [],
		"decor": [["ruins", Vector2i(8, 0)], ["statue", Vector2i(0, 7)], ["columns", Vector2i(3, 0)]]},
	# 64
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(6, -1), Vector2i(6, 5), Vector2i(1, 5), Vector2i(1, 9), Vector2i(8, 9), Vector2i(8, 2), Vector2i(14, 2)], [Vector2i(12, 11), Vector2i(12, 4), Vector2i(8, 4), Vector2i(8, 2), Vector2i(14, 2)]],
		"rivers": [], "lakes": [],
		"decor": [["stones", Vector2i(2, 1)], ["columns", Vector2i(13, 9)], ["statue", Vector2i(14, 5)]]},
	# 65
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(2, 11), Vector2i(2, 3), Vector2i(4, 3), Vector2i(4, 1), Vector2i(9, 1), Vector2i(9, 8), Vector2i(14, 8)], [Vector2i(11, -1), Vector2i(11, 3), Vector2i(14, 3), Vector2i(14, 5), Vector2i(9, 5), Vector2i(9, 8), Vector2i(14, 8)], [Vector2i(5, 11), Vector2i(5, 6), Vector2i(2, 6), Vector2i(2, 3), Vector2i(4, 3), Vector2i(4, 1), Vector2i(9, 1), Vector2i(9, 8), Vector2i(14, 8)]],
		"rivers": [], "lakes": [],
		"decor": [["columns", Vector2i(13, 1)], ["pond", Vector2i(6, 3)], ["ruins", Vector2i(0, 0)]]},
	# 66
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(3, 11), Vector2i(3, 3), Vector2i(8, 3), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(6, 11), Vector2i(6, 3), Vector2i(8, 3), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["abbey", Vector2i(8, 0)], ["columns", Vector2i(3, 0)], ["orchard", Vector2i(10, 6)]]},
	# 67
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 3), Vector2i(7, 3), Vector2i(7, 9), Vector2i(10, 9), Vector2i(10, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5), Vector2i(14, 1)], [Vector2i(14, 11), Vector2i(14, 8), Vector2i(10, 8), Vector2i(10, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5), Vector2i(14, 1)], [Vector2i(3, 11), Vector2i(3, 3), Vector2i(7, 3), Vector2i(7, 9), Vector2i(10, 9), Vector2i(10, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["statue", Vector2i(11, 10)], ["statue", Vector2i(1, 6)], ["statue", Vector2i(5, 7)], ["orchard", Vector2i(7, 0)]]},
	# 68
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(1, -1), Vector2i(1, 6), Vector2i(4, 6), Vector2i(4, 8), Vector2i(9, 8), Vector2i(9, 3), Vector2i(12, 3), Vector2i(12, 8), Vector2i(14, 8), Vector2i(14, 5)], [Vector2i(4, -1), Vector2i(4, 2), Vector2i(6, 2), Vector2i(6, 8), Vector2i(9, 8), Vector2i(9, 3), Vector2i(12, 3), Vector2i(12, 8), Vector2i(14, 8), Vector2i(14, 5)]],
		"rivers": [], "lakes": [],
		"decor": [["ruins", Vector2i(8, 0)], ["graves", Vector2i(1, 9)], ["columns", Vector2i(13, 0)]]},
	# 69
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 1), Vector2i(5, 1), Vector2i(5, 4), Vector2i(11, 4), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(4, 11), Vector2i(4, 8), Vector2i(8, 8), Vector2i(8, 4), Vector2i(11, 4), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 1)], [Vector2i(-1, 9), Vector2i(2, 9), Vector2i(2, 3), Vector2i(5, 3), Vector2i(5, 4), Vector2i(11, 4), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["columns", Vector2i(7, 1)], ["statue", Vector2i(0, 7)], ["obsidian", Vector2i(7, 9)]]},
	# 70
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(1, 11), Vector2i(1, 8), Vector2i(4, 8), Vector2i(4, 2), Vector2i(11, 2), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(8, 11), Vector2i(8, 5), Vector2i(4, 5), Vector2i(4, 2), Vector2i(11, 2), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(-1, 4), Vector2i(2, 4), Vector2i(2, 8), Vector2i(4, 8), Vector2i(4, 2), Vector2i(11, 2), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 2)]],
		"rivers": [], "lakes": [],
		"decor": [["ruins", Vector2i(1, 0)], ["columns", Vector2i(9, 0)], ["statue", Vector2i(7, 0)], ["statue", Vector2i(0, 6)]]},
	# 71
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 3), Vector2i(6, 3), Vector2i(6, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1), Vector2i(14, 8)], [Vector2i(3, 11), Vector2i(3, 5), Vector2i(6, 5), Vector2i(6, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1), Vector2i(14, 8)]],
		"rivers": [], "lakes": [Rect2i(2, 0, 5, 2), Rect2i(10, 5, 3, 3)],
		"decor": [["graves", Vector2i(10, 9)], ["mausoleum", Vector2i(0, 6)], ["deadwood", Vector2i(11, 3)]]},
	# 72
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 8), Vector2i(5, 8), Vector2i(5, 2), Vector2i(11, 2), Vector2i(11, 8), Vector2i(14, 8), Vector2i(14, 1)], [Vector2i(2, -1), Vector2i(2, 4), Vector2i(5, 4), Vector2i(5, 2), Vector2i(11, 2), Vector2i(11, 8), Vector2i(14, 8), Vector2i(14, 1)]],
		"rivers": [], "lakes": [Rect2i(7, 7, 3, 3)],
		"decor": [["statue", Vector2i(10, 10)], ["statue", Vector2i(4, 10)], ["graves", Vector2i(7, 5)]]},
	# 73
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(-1, 7), Vector2i(6, 7), Vector2i(6, 2), Vector2i(11, 2), Vector2i(11, 8), Vector2i(13, 8), Vector2i(13, 1)], [Vector2i(1, -1), Vector2i(1, 3), Vector2i(6, 3), Vector2i(6, 2), Vector2i(11, 2), Vector2i(11, 8), Vector2i(13, 8), Vector2i(13, 1)], [Vector2i(9, 11), Vector2i(9, 6), Vector2i(6, 6), Vector2i(6, 2), Vector2i(11, 2), Vector2i(11, 8), Vector2i(13, 8), Vector2i(13, 1)]],
		"rivers": [], "lakes": [Rect2i(2, 9, 5, 2)],
		"decor": [["abbey", Vector2i(14, 9)], ["graves", Vector2i(3, 0)], ["deadwood", Vector2i(0, 9)]]},
	# 74
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(-1, 8), Vector2i(2, 8), Vector2i(2, 1), Vector2i(7, 1), Vector2i(7, 3), Vector2i(12, 3), Vector2i(12, 9), Vector2i(14, 9), Vector2i(14, 6)], [Vector2i(9, 11), Vector2i(9, 5), Vector2i(2, 5), Vector2i(2, 1), Vector2i(7, 1), Vector2i(7, 3), Vector2i(12, 3), Vector2i(12, 9), Vector2i(14, 9), Vector2i(14, 6)]],
		"rivers": [], "lakes": [Rect2i(4, 8, 4, 3), Rect2i(9, 0, 5, 2)],
		"decor": [["mausoleum", Vector2i(10, 4)], ["graves", Vector2i(0, 9)], ["ruins", Vector2i(3, 3)]]},
	# 75
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(6, 11), Vector2i(6, 3), Vector2i(1, 3), Vector2i(1, 1), Vector2i(8, 1), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 5)], [Vector2i(14, -1), Vector2i(14, 3), Vector2i(8, 3), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 5)], [Vector2i(2, 11), Vector2i(2, 3), Vector2i(1, 3), Vector2i(1, 1), Vector2i(8, 1), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 5)]],
		"rivers": [], "lakes": [Rect2i(10, 0, 3, 2)],
		"decor": [["mausoleum", Vector2i(10, 5)], ["statue", Vector2i(8, 10)], ["graves", Vector2i(3, 6)]]},
	# 76
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(3, 11), Vector2i(3, 8), Vector2i(1, 8), Vector2i(1, 5), Vector2i(7, 5), Vector2i(7, 2), Vector2i(10, 2), Vector2i(10, 8), Vector2i(14, 8)], [Vector2i(2, -1), Vector2i(2, 3), Vector2i(7, 3), Vector2i(7, 2), Vector2i(10, 2), Vector2i(10, 8), Vector2i(14, 8)], [Vector2i(14, -1), Vector2i(14, 5), Vector2i(10, 5), Vector2i(10, 8), Vector2i(14, 8)]],
		"rivers": [], "lakes": [Rect2i(5, 8, 4, 3)],
		"decor": [["graves", Vector2i(2, 6)], ["pond", Vector2i(7, 0)], ["deadwood", Vector2i(4, 0)]]},
	# 77
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 2), Vector2i(2, 2), Vector2i(2, 9), Vector2i(6, 9), Vector2i(6, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5), Vector2i(14, 8)], [Vector2i(8, 11), Vector2i(8, 8), Vector2i(10, 8), Vector2i(10, 2), Vector2i(12, 2), Vector2i(12, 5), Vector2i(14, 5), Vector2i(14, 8)]],
		"rivers": [], "lakes": [],
		"decor": [["graves", Vector2i(3, 0)], ["graves", Vector2i(13, 0)], ["statue", Vector2i(1, 10)]]},
	# 78
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(-1, 3), Vector2i(4, 3), Vector2i(4, 8), Vector2i(6, 8), Vector2i(6, 5), Vector2i(8, 5), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 5)], [Vector2i(1, 11), Vector2i(1, 6), Vector2i(4, 6), Vector2i(4, 8), Vector2i(6, 8), Vector2i(6, 5), Vector2i(8, 5), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 5)], [Vector2i(10, -1), Vector2i(10, 5), Vector2i(12, 5), Vector2i(12, 9), Vector2i(14, 9), Vector2i(14, 5)]],
		"rivers": [], "lakes": [Rect2i(0, 0, 5, 2), Rect2i(12, 0, 4, 3)],
		"decor": [["graves", Vector2i(6, 0)], ["woodcutters", Vector2i(7, 3)], ["mausoleum", Vector2i(6, 9)]]},
	# 79
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 5), Vector2i(4, 5), Vector2i(4, 1), Vector2i(6, 1), Vector2i(6, 5), Vector2i(8, 5), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(12, -1), Vector2i(12, 4), Vector2i(9, 4), Vector2i(9, 2), Vector2i(6, 2), Vector2i(6, 5), Vector2i(8, 5), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(5, 11), Vector2i(5, 7), Vector2i(8, 7), Vector2i(8, 9), Vector2i(14, 9), Vector2i(14, 2)]],
		"rivers": [], "lakes": [Rect2i(0, 8, 4, 3), Rect2i(0, 1, 3, 3)],
		"decor": [["mausoleum", Vector2i(10, 6)], ["graves", Vector2i(1, 6)], ["deadwood", Vector2i(8, 0)]]},
	# 80
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(12, -1), Vector2i(12, 3), Vector2i(6, 3), Vector2i(6, 9), Vector2i(8, 9), Vector2i(8, 7), Vector2i(14, 7), Vector2i(14, 2)], [Vector2i(3, 11), Vector2i(3, 6), Vector2i(6, 6), Vector2i(6, 9), Vector2i(8, 9), Vector2i(8, 7), Vector2i(14, 7), Vector2i(14, 2)], [Vector2i(2, -1), Vector2i(2, 4), Vector2i(6, 4), Vector2i(6, 9), Vector2i(8, 9), Vector2i(8, 7), Vector2i(14, 7), Vector2i(14, 2)]],
		"rivers": [], "lakes": [Rect2i(10, 9, 5, 2), Rect2i(4, 0, 5, 2)],
		"decor": [["mausoleum", Vector2i(0, 9)], ["graves", Vector2i(0, 6)], ["deadwood", Vector2i(9, 0)], ["statue", Vector2i(8, 5)]]},
	# 81
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 2), Vector2i(5, 2), Vector2i(5, 4), Vector2i(2, 4), Vector2i(2, 9), Vector2i(9, 9), Vector2i(9, 2), Vector2i(14, 2)], [Vector2i(13, 11), Vector2i(13, 4), Vector2i(9, 4), Vector2i(9, 2), Vector2i(14, 2)]],
		"rivers": [[Vector2i(11, -1), Vector2i(11, 11)]], "lakes": [],
		"decor": [["warcamp", Vector2i(6, 0)], ["wreck", Vector2i(4, 6)], ["rocks", Vector2i(0, 0)]]},
	# 82
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(2, -1), Vector2i(2, 5), Vector2i(6, 5), Vector2i(6, 8), Vector2i(9, 8), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 7)], [Vector2i(5, -1), Vector2i(5, 3), Vector2i(9, 3), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 7)], [Vector2i(12, 11), Vector2i(12, 5), Vector2i(9, 5), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 7)]],
		"rivers": [[Vector2i(3, -1), Vector2i(3, 11)]], "lakes": [],
		"decor": [["wreck", Vector2i(0, 7)], ["warcamp", Vector2i(11, 2)], ["rocks", Vector2i(7, 10)]]},
	# 83
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 5), Vector2i(4, 5), Vector2i(4, 8), Vector2i(9, 8), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 8)], [Vector2i(6, -1), Vector2i(6, 8), Vector2i(9, 8), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 8)], [Vector2i(12, 11), Vector2i(12, 6), Vector2i(9, 6), Vector2i(9, 1), Vector2i(14, 1), Vector2i(14, 8)]],
		"rivers": [[Vector2i(3, -1), Vector2i(3, 11)]], "lakes": [],
		"decor": [["ruins", Vector2i(0, 9)], ["wreck", Vector2i(0, 1)], ["deadwood", Vector2i(11, 3)]]},
	# 84
	{"castle": Vector2i(13, 0), "lanes": [[Vector2i(10, -1), Vector2i(10, 4), Vector2i(3, 4), Vector2i(3, 8), Vector2i(8, 8), Vector2i(8, 6), Vector2i(13, 6), Vector2i(13, 1)], [Vector2i(-1, 1), Vector2i(4, 1), Vector2i(4, 4), Vector2i(3, 4), Vector2i(3, 8), Vector2i(8, 8), Vector2i(8, 6), Vector2i(13, 6), Vector2i(13, 1)]],
		"rivers": [[Vector2i(-1, 3), Vector2i(16, 3)]], "lakes": [],
		"decor": [["mill", Vector2i(11, 9)], ["field", Vector2i(7, 1)], ["wreck", Vector2i(0, 9)]]},
	# 85
	{"castle": Vector2i(12, 4), "lanes": [[Vector2i(-1, 9), Vector2i(4, 9), Vector2i(4, 7), Vector2i(6, 7), Vector2i(6, 2), Vector2i(8, 2), Vector2i(8, 9), Vector2i(13, 9), Vector2i(13, 5)], [Vector2i(-1, 3), Vector2i(6, 3), Vector2i(6, 2), Vector2i(8, 2), Vector2i(8, 9), Vector2i(13, 9), Vector2i(13, 5)], [Vector2i(14, -1), Vector2i(14, 3), Vector2i(11, 3), Vector2i(11, 6), Vector2i(8, 6), Vector2i(8, 9), Vector2i(13, 9), Vector2i(13, 5)]],
		"rivers": [[Vector2i(5, -1), Vector2i(5, 11)]], "lakes": [],
		"decor": [["warcamp", Vector2i(1, 5)], ["wreck", Vector2i(0, 0)], ["statue", Vector2i(15, 10)]]},
	# 86
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 6), Vector2i(6, 6), Vector2i(6, 2), Vector2i(11, 2), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(3, 11), Vector2i(3, 8), Vector2i(11, 8), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(3, -1), Vector2i(3, 3), Vector2i(6, 3), Vector2i(6, 2), Vector2i(11, 2), Vector2i(11, 9), Vector2i(14, 9), Vector2i(14, 2)]],
		"rivers": [[Vector2i(4, -1), Vector2i(4, 11)]], "lakes": [],
		"decor": [["warcamp", Vector2i(6, 9)], ["camp", Vector2i(0, 8)], ["fair", Vector2i(8, 0)]]},
	# 87
	{"castle": Vector2i(14, 7), "lanes": [[Vector2i(-1, 9), Vector2i(6, 9), Vector2i(6, 3), Vector2i(8, 3), Vector2i(8, 5), Vector2i(12, 5), Vector2i(12, 2), Vector2i(14, 2), Vector2i(14, 7)], [Vector2i(11, 11), Vector2i(11, 8), Vector2i(6, 8), Vector2i(6, 3), Vector2i(8, 3), Vector2i(8, 5), Vector2i(12, 5), Vector2i(12, 2), Vector2i(14, 2), Vector2i(14, 7)], [Vector2i(3, -1), Vector2i(3, 5), Vector2i(6, 5), Vector2i(6, 3), Vector2i(8, 3), Vector2i(8, 5), Vector2i(12, 5), Vector2i(12, 2), Vector2i(14, 2), Vector2i(14, 7)]],
		"rivers": [[Vector2i(7, -1), Vector2i(7, 11)]], "lakes": [],
		"decor": [["wreck", Vector2i(9, 0)], ["wreck", Vector2i(0, 6)], ["forge", Vector2i(0, 0)]]},
	# 88
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(2, 11), Vector2i(2, 3), Vector2i(7, 3), Vector2i(7, 8), Vector2i(14, 8), Vector2i(14, 2)], [Vector2i(12, -1), Vector2i(12, 8), Vector2i(14, 8), Vector2i(14, 2)], [Vector2i(9, -1), Vector2i(9, 8), Vector2i(14, 8), Vector2i(14, 2)]],
		"rivers": [[Vector2i(4, -1), Vector2i(4, 11)]], "lakes": [],
		"decor": [["deadwood", Vector2i(1, 0)], ["wreck", Vector2i(6, 9)], ["graves", Vector2i(10, 9)]]},
	# 89
	{"castle": Vector2i(14, 3), "lanes": [[Vector2i(-1, 8), Vector2i(2, 8), Vector2i(2, 2), Vector2i(8, 2), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 4)], [Vector2i(11, -1), Vector2i(11, 5), Vector2i(8, 5), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 4)], [Vector2i(6, 11), Vector2i(6, 2), Vector2i(8, 2), Vector2i(8, 8), Vector2i(14, 8), Vector2i(14, 4)]],
		"rivers": [[Vector2i(10, -1), Vector2i(10, 11)]], "lakes": [],
		"decor": [["warcamp", Vector2i(2, 9)], ["wreck", Vector2i(13, 0)], ["siege", Vector2i(7, 9)]]},
	# 90
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 9), Vector2i(6, 9), Vector2i(6, 2), Vector2i(9, 2), Vector2i(9, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(3, -1), Vector2i(3, 2), Vector2i(1, 2), Vector2i(1, 5), Vector2i(6, 5), Vector2i(6, 2), Vector2i(9, 2), Vector2i(9, 9), Vector2i(14, 9), Vector2i(14, 2)], [Vector2i(-1, 7), Vector2i(6, 7), Vector2i(6, 2), Vector2i(9, 2), Vector2i(9, 9), Vector2i(14, 9), Vector2i(14, 2)]],
		"rivers": [[Vector2i(7, -1), Vector2i(7, 11)]], "lakes": [],
		"decor": [["warcamp", Vector2i(10, 0)], ["wreck", Vector2i(2, 3)], ["obsidian", Vector2i(11, 3)]]},
	# 91
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(-1, 2), Vector2i(5, 2), Vector2i(5, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1), Vector2i(14, 4)], [Vector2i(-1, 8), Vector2i(2, 8), Vector2i(2, 5), Vector2i(5, 5), Vector2i(5, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1), Vector2i(14, 4)], [Vector2i(14, 11), Vector2i(14, 7), Vector2i(12, 7), Vector2i(12, 1), Vector2i(14, 1), Vector2i(14, 4)]],
		"rivers": [], "lakes": [],
		"decor": [["obsidian", Vector2i(11, 9)], ["crystals", Vector2i(3, 9)], ["rocks", Vector2i(3, 0)]]},
	# 92
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(5, 11), Vector2i(5, 8), Vector2i(1, 8), Vector2i(1, 3), Vector2i(8, 3), Vector2i(8, 9), Vector2i(14, 9)], [Vector2i(12, -1), Vector2i(12, 6), Vector2i(8, 6), Vector2i(8, 9), Vector2i(14, 9)]],
		"rivers": [], "lakes": [],
		"decor": [["ruins", Vector2i(6, 0)], ["crystals", Vector2i(5, 5)], ["obsidian", Vector2i(14, 5)]]},
	# 93
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(-1, 9), Vector2i(2, 9), Vector2i(2, 4), Vector2i(7, 4), Vector2i(7, 1), Vector2i(9, 1), Vector2i(9, 8), Vector2i(14, 8)], [Vector2i(4, 11), Vector2i(4, 6), Vector2i(9, 6), Vector2i(9, 8), Vector2i(14, 8)], [Vector2i(14, -1), Vector2i(14, 2), Vector2i(9, 2), Vector2i(9, 8), Vector2i(14, 8)]],
		"rivers": [], "lakes": [],
		"decor": [["camp", Vector2i(14, 4)], ["obsidian", Vector2i(2, 1)], ["crystals", Vector2i(11, 4)]]},
	# 94
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(1, 11), Vector2i(1, 3), Vector2i(5, 3), Vector2i(5, 1), Vector2i(9, 1), Vector2i(9, 8), Vector2i(14, 8)], [Vector2i(14, -1), Vector2i(14, 5), Vector2i(9, 5), Vector2i(9, 8), Vector2i(14, 8)], [Vector2i(7, 11), Vector2i(7, 6), Vector2i(5, 6), Vector2i(5, 8), Vector2i(3, 8), Vector2i(3, 3), Vector2i(5, 3), Vector2i(5, 1), Vector2i(9, 1), Vector2i(9, 8), Vector2i(14, 8)]],
		"rivers": [], "lakes": [],
		"decor": [["forge", Vector2i(2, 0)], ["forge", Vector2i(11, 2)], ["crystals", Vector2i(8, 9)]]},
	# 95
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 1), Vector2i(3, 1), Vector2i(3, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1)], [Vector2i(5, -1), Vector2i(5, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1)], [Vector2i(13, 11), Vector2i(13, 5), Vector2i(8, 5), Vector2i(8, 1), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["obsidian", Vector2i(0, 8)], ["wreck", Vector2i(7, 9)], ["crystals", Vector2i(0, 4)]]},
	# 96
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 2), Vector2i(2, 2), Vector2i(2, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1)], [Vector2i(14, 11), Vector2i(14, 5), Vector2i(8, 5), Vector2i(8, 1), Vector2i(14, 1)], [Vector2i(6, -1), Vector2i(6, 5), Vector2i(2, 5), Vector2i(2, 8), Vector2i(8, 8), Vector2i(8, 1), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["crystals", Vector2i(10, 9)], ["crystals", Vector2i(3, 0)], ["deadwood", Vector2i(0, 9)]]},
	# 97
	{"castle": Vector2i(14, 8), "lanes": [[Vector2i(7, -1), Vector2i(7, 2), Vector2i(1, 2), Vector2i(1, 6), Vector2i(8, 6), Vector2i(8, 9), Vector2i(14, 9)], [Vector2i(-1, 9), Vector2i(5, 9), Vector2i(5, 6), Vector2i(8, 6), Vector2i(8, 9), Vector2i(14, 9)], [Vector2i(14, -1), Vector2i(14, 2), Vector2i(10, 2), Vector2i(10, 5), Vector2i(14, 5), Vector2i(14, 8)]],
		"rivers": [], "lakes": [],
		"decor": [["statue", Vector2i(9, 0)], ["statue", Vector2i(2, 0)], ["statue", Vector2i(3, 4)], ["obsidian", Vector2i(9, 6)]]},
	# 98
	{"castle": Vector2i(14, 1), "lanes": [[Vector2i(-1, 2), Vector2i(2, 2), Vector2i(2, 8), Vector2i(9, 8), Vector2i(9, 1), Vector2i(14, 1)], [Vector2i(6, -1), Vector2i(6, 6), Vector2i(9, 6), Vector2i(9, 1), Vector2i(14, 1)], [Vector2i(12, 11), Vector2i(12, 3), Vector2i(9, 3), Vector2i(9, 1), Vector2i(14, 1)]],
		"rivers": [], "lakes": [],
		"decor": [["stones", Vector2i(13, 7)], ["crystals", Vector2i(14, 4)], ["columns", Vector2i(5, 9)]]},
	# 99
	{"castle": Vector2i(13, 4), "lanes": [[Vector2i(-1, 3), Vector2i(5, 3), Vector2i(5, 8), Vector2i(12, 8), Vector2i(12, 1), Vector2i(14, 1), Vector2i(14, 4)], [Vector2i(1, 11), Vector2i(1, 7), Vector2i(5, 7), Vector2i(5, 8), Vector2i(12, 8), Vector2i(12, 1), Vector2i(14, 1), Vector2i(14, 4)], [Vector2i(8, -1), Vector2i(8, 5), Vector2i(12, 5), Vector2i(12, 1), Vector2i(14, 1), Vector2i(14, 4)]],
		"rivers": [], "lakes": [],
		"decor": [["crystals", Vector2i(14, 9)], ["stones", Vector2i(2, 8)], ["obsidian", Vector2i(1, 0)]]},
	# 100
	{"castle": Vector2i(14, 5), "lanes": [[Vector2i(-1, 4), Vector2i(3, 4), Vector2i(3, 8), Vector2i(7, 8), Vector2i(7, 1), Vector2i(10, 1), Vector2i(10, 6), Vector2i(14, 6)], [Vector2i(3, -1), Vector2i(3, 2), Vector2i(7, 2), Vector2i(7, 1), Vector2i(10, 1), Vector2i(10, 6), Vector2i(14, 6)], [Vector2i(13, -1), Vector2i(13, 4), Vector2i(10, 4), Vector2i(10, 6), Vector2i(14, 6)]],
		"rivers": [], "lakes": [],
		"decor": [["obsidian", Vector2i(11, 9)], ["crystals", Vector2i(0, 9)], ["statue", Vector2i(15, 2)], ["statue", Vector2i(5, 6)]]},
]
# gdlint: enable=max-line-length

## Points de vie des ennemis, niveau par niveau. Réglés par mesure avec les joueurs simulés
## (tests/human_campaign.gd) pour qu'on rate souvent au premier essai, puis qu'on gagne en
## changeant de stratégie, sans rester bloqué. Les niveaux 1 à 3 restent accueillants, un
## niveau sur trois est un peu plus facile et le dernier de chaque chapitre plus dur. À partir
## du niveau 11, les valeurs tiennent compte des armées (voir crowd_waves) : elles sont souvent
## plus basses, mais les ennemis sont deux à cinq fois plus nombreux. Le joueur de référence
## (tests/campaign.gd) vérifie que chaque niveau reste gagnable.
const HP_SCALE := [1.36, 2.6, 1.45, 2.53, 3.1, 3.62, 2.81, 2.9, 3.45, 2.85,
	1.82, 2.09, 5.02, 2.97, 2.7, 2.59, 2.29, 1.84, 0.81, 3.25,
	2.76, 3.46, 2.64, 1.13, 1.91, 2.84, 1.76, 2.46, 1.45, 3.09,
	4.39, 5.34, 2.23, 2.13, 2.13, 1.92, 2.07, 2.3, 2.73, 2.88,
	4.88, 4.11, 3.88, 3.45, 4.59, 2.34, 4.68, 4.84, 5.38, 4.05,
	5.9, 4.71, 4.53, 4.91, 4.3, 5.38, 4.9, 6.18, 3.55, 6.21,
	3.98, 4.47, 2.62, 1.52, 2.58, 2.71, 4.15, 5.93, 4.69, 3.96,
	4.21, 3.78, 4.26, 4.27, 3.54, 3.36, 6.12, 6.49, 4.09, 5.31,
	3.85, 3.3, 2.76, 4.36, 3.23, 3.77, 4.81, 4.48, 5.38, 7.35,
	2.92, 5.31, 4.31, 4.2, 3.42, 2.57, 3.08, 3.71, 3.69, 4.66]

## Vies à garder pour les 3 étoiles, sur les niveaux (0-99) où finir sans perdre une vie est
## presque hors de portée, même pour un bon joueur (mesuré avec tests/stars.gd). Partout
## ailleurs, il ne faut perdre aucune vie. Ne change rien à la difficulté des combats.
const THREE_STARS_LIVES := {3: 16, 12: 12, 13: 12, 22: 16, 31: 16, 41: 12, 42: 16, 44: 16, 46: 14, 49: 16, 50: 14,
	52: 12, 55: 14, 57: 18, 58: 12, 61: 14, 63: 16, 66: 16, 67: 14, 68: 16, 71: 18, 74: 14, 75: 14, 76: 14, 77: 12,
	78: 14, 79: 12, 80: 18, 81: 16, 82: 16, 88: 16, 91: 12, 92: 12, 93: 14, 94: 16, 96: 12, 97: 12, 98: 18, 99: 16}

## Niveau global (0-99) à partir duquel chaque ennemi apparaît. Chacun des quatre
## ennemis des chapitres 4 à 7 arrive au 3e niveau du chapitre, avec la tour qui le
## contre (voir Skills.TOWER_UNLOCK).
const UNLOCK := {"peasant": 0, "soldier": 0, "rider": 2, "knight": 5, "ram": 7,
	"spectre": 32, "siege_tower": 42, "necromancer": 52, "champion": 62}

## Intervalle entre deux apparitions, par type.
const INTERVAL := {"peasant": 0.6, "soldier": 0.8, "rider": 0.55, "knight": 1.4, "ram": 5.0,
	"spectre": 0.7, "siege_tower": 6.0, "necromancer": 2.5, "champion": 1.3,
	"wolf": 0.45, "boar": 1.3, "scarecrow": 0.9, "drummer": 2.0, "burned": 0.7, "royal_guard": 1.4, "wisp": 0.6,
	"mudman": 1.6, "frozen": 0.8, "bear": 2.2, "drowned": 0.8, "crab": 1.7, "gargoyle": 0.9, "statue": 2.4,
	"ghoul": 0.7, "coffin_bearer": 2.6, "horseman": 1.4, "pavisier": 1.8, "obsidian_guard": 1.6, "acolyte": 1.8}

## Celui des généraux et des boss, dans les niveaux des joueurs qui en veulent plusieurs.
const CHIEF_INTERVAL := 6.0

## Ennemis des chapitres 4 à 7 : ils apparaissent dès la 2e vague (la tour de siège
## dès la 3e), et plus souvent dans le chapitre qui les présente.
const NEW_ENEMIES := ["spectre", "siege_tower", "necromancer", "champion"]

## À partir de ce niveau (0-99), donc du chapitre 2, les vagues deviennent des armées : voir crowd_waves.
const CROWD_FROM := 10

## Par combien les armées multiplient chaque type d'ennemi.
const CROWD := {"peasant": 2.2, "soldier": 2.0, "rider": 1.8, "knight": 1.6, "ram": 1.3,
	"spectre": 1.8, "siege_tower": 1.0, "necromancer": 1.4, "champion": 1.5}

## Les ennemis d'une armée se suivent de plus près.
const CROWD_PACE := 0.75

## Or total rapporté par les ennemis d'une armée, par rapport aux vagues d'origine : bien plus
## d'ennemis, mais à peine plus d'or, sinon chaque renfort ennemi paierait sa propre défense.
const CROWD_GOLD := 1.25

## Niveau choisi pour la prochaine partie (0 à 99).
static var current := 0

## Niveau créé par un joueur (voir custom_levels.gd), joué à la place du niveau de la campagne.
static var custom := {}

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


## Niveau de la prochaine partie : celui d'un joueur, sinon celui de la campagne.
static func to_play() -> Dictionary:
	return get_level(current) if custom.is_empty() else custom


## Toutes les données d'un niveau : titre, récit, chemin, château, vagues, or, musique.
static func get_level(i: int) -> Dictionary:
	if _cache.has(i):
		return _cache[i]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (i + 1)
	var layout: Dictionary = LAYOUTS[i]
	var lanes: Array = layout["lanes"]
	var few := make_waves(i, rng, lanes.size(), reach(lanes))
	var waves := cast_waves(i, crowd_waves(i, few, lanes.size()))
	var lvl := {
		"index": i,
		"chapter": chapter_of(i),
		"theme": CHAPTERS[chapter_of(i)]["theme"],
		"title": STORIES[i][0],
		"story": STORIES[i][1],
		"path": lanes[0],
		"lanes": lanes,
		"castle": Rect2i(layout["castle"], Vector2i(2, 2)),
		"rivers": layout["rivers"],
		"lakes": layout["lakes"],
		"water": water_tiles(layout),
		"decor": layout["decor"],
		"waves": waves,
		"bounty": bounty(few, waves),
		"gold": start_gold(i, lanes.size()),
		"lives": GameData.START_LIVES,
		"star_lives": THREE_STARS_LIVES.get(i, GameData.START_LIVES),
		"hp_mult": HP_SCALE[i],
		"music": music_path(i),
		"seed": 1347 + i * 31,
	}
	_cache[i] = lvl
	return lvl


## Or de départ. Chaque entrée de plus demande des tours de plus : un peu d'or en renfort.
static func start_gold(i: int, n_lanes: int) -> int:
	return GameData.START_GOLD + 30 * mini(chapter_of(i), 5) + 25 * (n_lanes - 1) \
			+ ((60 + 40 * mini(chapter_of(i), 5)) if is_chapter_end(i) else 0)


static func music_path(i: int) -> String:
	return "res://assets/audio/niveau_%02d.ogg" % (i + 1)


## Poids des vagues selon les voies.
static func reach(lanes: Array) -> float:
	# Plus le chemin est court, moins les tours ont de temps : les vagues s'allègent.
	# On compte la longueur moyenne des voies et celle de la plus courte : une entrée
	# très proche du château laisse peu de temps aux tours.
	var total := 0
	var shortest := 999
	for lane in lanes:
		total += _lane_length(lane)
		shortest = mini(shortest, _lane_length(lane))
	var eff := (float(total) / lanes.size() + shortest) * 0.5
	return clampf(eff / 38.0, 0.45, 1.15) * pow(0.88, lanes.size() - 1)


## Longueur sur la carte (en cases) d'une voie.
static func _lane_length(pts: Array) -> int:
	var n := 0
	for k in range(1, pts.size()):
		n += absi(pts[k].x - pts[k - 1].x) + absi(pts[k].y - pts[k - 1].y)
	return n - 1 # la première case est hors de la carte


## Cases d'eau : rivières (sauf sous les ponts) et lacs, sur la carte.
static func water_tiles(layout: Dictionary) -> Array:
	var path := {}
	for lane in layout["lanes"]:
		for t in polyline_tiles(lane):
			path[t] = true
	var out := {}
	for river in layout["rivers"]:
		for t in polyline_tiles(river):
			if not path.has(t) and t.x >= 0 and t.y >= 0 and t.x < 16 and t.y < 11:
				out[t] = true
	for r in layout["lakes"]:
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				out[Vector2i(x, y)] = true
	return out.keys()


## Toutes les cases d'une polyligne (chemin ou rivière), dans l'ordre, coins compris.
static func polyline_tiles(pts: Array) -> Array:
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
static func make_waves(i: int, rng: RandomNumberGenerator, n_lanes: int, length_factor: float) -> Array:
	var local := i % LEVELS_PER_CHAPTER
	var n := 6 + int(local / 3.0) + mini(chapter_of(i), 4)
	var featured := ""
	for e in NEW_ENEMIES:
		if chapter_of(UNLOCK[e]) == chapter_of(i) and i >= UNLOCK[e]:
			featured = e
	var base := (7.0 + 0.03 * i) * length_factor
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
		# Ennemis des chapitres 4 à 7 déjà apparus (la tour de siège dès la 4e vague).
		var extra: Array = []
		for e in NEW_ENEMIES:
			if i >= UNLOCK[e] and w >= (3 if e == "siege_tower" else 1):
				extra.append(e)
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
			# L'ennemi présenté par le chapitre revient souvent ; ceux des chapitres
			# précédents, de temps en temps.
			var special := ""
			if extra.has(featured) and not used.has(featured) and rng.randf() < 0.4:
				special = featured
			elif not extra.is_empty() and rng.randf() < 0.22:
				special = extra[rng.randi() % extra.size()]
			# Un ennemi très lourd (tour de siège) vient seul s'il dépasse la part de la vague.
			if special != "" and not used.has(special) \
					and share >= Casting.COST[special] * (0.25 if special == featured else 0.45):
				kind = special
				share = maxf(share, Casting.COST[special])
			# Un ennemi trop cher pour la part de la vague est remplacé par un plus faible.
			while share < Casting.COST[kind] * 0.8 and kinds.find(kind) > 0:
				kind = kinds[kinds.find(kind) - 1]
			used[kind] = true
			var cnt := maxi(1, int(round(share / Casting.COST[kind])))
			# Avec plusieurs entrées, les groupes se répartissent entre elles.
			groups.append({"type": kind, "count": cnt, "interval": INTERVAL[kind], "delay": delay,
					"lane": (g + w) % n_lanes})
			delay += 3.0 + cnt * INTERVAL[kind] * 0.5
		waves.append(groups)
	# Général ou boss.
	Casting.add_chiefs(i, waves[waves.size() - 1], n_lanes)
	return waves


## Transforme les vagues d'un niveau en armées, à partir du chapitre 2 : chaque groupe grossit, et une
## horde complète les vagues encore trop maigres. Les vagues d'origine ne sont pas modifiées.
static func crowd_waves(i: int, waves: Array, n_lanes: int) -> Array:
	if i < CROWD_FROM:
		return waves
	var out: Array = []
	for w in waves.size():
		var groups: Array = []
		var used := {}
		var total := 0
		var delay := 0.0
		for g in waves[w]:
			# Un chef garde son moment d'arrivée ; les autres groupes se suivent.
			if Casting.Bestiary.is_chief(g["type"]):
				groups.append(g)
				continue
			var big: Dictionary = g.duplicate()
			big["count"] = maxi(1, int(round(g["count"] * CROWD[g["type"]])))
			big["interval"] = g["interval"] * CROWD_PACE
			big["delay"] = delay
			delay += 3.0 + big["count"] * big["interval"] * 0.5
			groups.append(big)
			used[g["type"]] = true
			total += big["count"]
		var missing := crowd_size(i, w, waves.size()) - total
		if missing > 0:
			var kind := "peasant" if used.has("soldier") or w < int(waves.size() / 2.0) else "soldier"
			groups.append({"type": kind, "count": missing, "interval": INTERVAL[kind] * CROWD_PACE, "delay": 2.0,
					"lane": (w + 1) % n_lanes})
		out.append(groups)
	return out


## Donne une partie des rôles aux monstres du chapitre (voir casting.gd).
static func cast_waves(i: int, waves: Array) -> Array:
	return Casting.cast(i, waves, INTERVAL, 1.0 if i < CROWD_FROM else CROWD_PACE)


## Nombre minimal d'ennemis d'une vague : il monte jusqu'à la dernière, et d'un chapitre à
## l'autre. Une vague sur trois laisse un peu souffler.
static func crowd_size(i: int, w: int, n: int) -> int:
	var size := 11.0 + 0.05 * i + (27.0 + 0.12 * i) * w / (n - 1)
	return int(round(size * (0.75 if w % 3 == 2 and w < n - 1 else 1.0)))


## Part de sa récompense habituelle que rapporte chaque ennemi d'une armée (voir CROWD_GOLD).
static func bounty(few: Array, many: Array) -> float:
	if few == many:
		return 1.0
	return minf(1.0, CROWD_GOLD * _reward_of(few) / _reward_of(many))


static func _reward_of(waves: Array) -> float:
	var total := 0.0
	for wave in waves:
		for g in wave:
			total += g["count"] * GameData.ENEMIES[g["type"]]["reward"]
	return total


## Nom complet d'un niveau : « Niveau 4 · Le gué », ou seulement le titre d'un niveau de joueur.
static func full_name(lv: Dictionary, sep: String) -> String:
	return lv["title"] if lv.has("custom") else "Niveau %d%s%s" % [lv["index"] + 1, sep, lv["title"]]


## Ce qu'il faut réussir pour les 3 étoiles, affiché avant le niveau et après une victoire.
static func three_stars_goal(lv: Dictionary) -> String:
	if lv["star_lives"] >= lv["lives"]:
		return "3 étoiles : ne perdre aucune vie."
	return "3 étoiles : garder au moins %d vies sur %d." % [lv["star_lives"], lv["lives"]]


# --- Progression sauvegardée ------------------------------------------------

## Nombre de niveaux terminés (le niveau suivant est débloqué).
static func unlocked() -> int:
	if Achievements.sandbox:
		return sandbox_unlocked
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0
	return int(cfg.get_value("campagne", "termines", 0))


## Niveaux ouverts sur la carte : tous en mode admin.
static func open_count() -> int:
	return count() if Achievements.is_admin() else unlocked()


static func mark_won(i: int) -> void:
	# En mode admin, une victoire de test n'ouvre pas les niveaux de la vraie campagne.
	if Achievements.sandbox or Achievements.is_admin():
		return
	if i + 1 <= unlocked():
		return
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("campagne", "termines", i + 1)
	cfg.save(SAVE_PATH)
