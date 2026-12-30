## Indices de l'écran de défaite. Ils décrivent le point fort de l'ennemi qui a fait tomber
## le château, sans nommer la tour à construire : au joueur de trouver sa stratégie.
extends RefCounted

const GameData := preload("res://scripts/game_data.gd")

## Or restant à partir duquel on rappelle qu'il pouvait encore servir.
const IDLE_GOLD := 150

## Nombre de types d'ennemis cités.
const MAX_KINDS := 3

const TIPS := {
	"peasant": "les pillards comptent sur leur nombre. Frappez-les quand ils sont serrés les uns contre les autres.",
	"soldier": "les hommes d'armes avancent en rangs. Une défense étalée les use moins qu'un passage bien gardé.",
	"rider": "les éclaireurs ne restent qu'un instant à portée. Couvrez plus de chemin, ou faites-les ralentir.",
	"knight": "l'armure des chevaliers noirs retire une part de chaque coup. "
			+ "Un coup puissant y perd bien moins que dix petits.",
	"ram": "un bélier encaisse très longtemps. Commencez à l'user dès son arrivée, sans compter sur les petits coups.",
	"warlord": "le Seigneur plonge vos tours dans les ténèbres, deux à la fois. Il est blindé, mais lent : "
			+ "étalez vos défenses le long de sa route.",
	"spectre": "les spectres ne craignent ni le fer, ni les flèches, ni le poison. Cherchez une autre force.",
	"siege_tower": "une tour de siège libère ses soldats en tombant. Mieux vaut l'abattre loin du château.",
	"necromancer": "tant qu'un nécromancien marche, ses morts se relèvent. Atteignez-le avant sa troupe.",
	"champion": "l'armure des champions arrête presque tout. Seules des tours qui s'entraident en viennent à bout.",
	"wolf": "les loups chassent en meute, vite et serrés. Il faut les arrêter tous à la fois.",
	"boar": "un sanglier avance au pas, puis charge. Frappez-le entre deux charges.",
	"scarecrow": "un épouvantail abattu se relève une fois. Gardez de quoi l'achever plus loin sur la route.",
	"drummer": "au son du tambour, toute la troupe accourt. Faites-le taire en premier.",
	"burned": "le feu les a déjà pris : le poison ne leur fait rien. Il faut des coups francs.",
	"royal_guard": "les premiers coups se brisent sur le bouclier d'un garde. Beaucoup de petits coups l'usent vite, "
			+ "et la magie passe au travers.",
	"wisp": "les feux follets sont aussi insaisissables que les spectres, et bien plus rapides.",
	"mudman": "un bourbeux se reforme sans cesse. Achevez-le d'un trait, ou empêchez ses plaies de se refermer.",
	"frozen": "le froid ne les quitte pas : rien ne les ralentit. Comptez sur la force plus que sur le temps.",
	"bear": "un ours blessé devient enragé et presse le pas. Gardez vos coups les plus forts pour la fin.",
	"drowned": "le poison agit mal sur les noyés. Ils sont nombreux, mais sans armure.",
	"crab": "la carapace d'un crabe retire une part de chaque coup. Dix petits coups n'y font rien.",
	"gargoyle": "les gargouilles volent : les lames ne les atteignent pas. Il faut les toucher de loin.",
	"statue": "rien ne ralentit une statue vivante, et sa pierre use les petits coups. Rongez-la ou brisez-la.",
	"ghoul": "une goule blessée court plus vite. Mieux vaut l'achever que la griffer.",
	"coffin_bearer": "chaque cercueil brisé libère trois goules. Abattez les porteurs loin du château.",
	"horseman": "les cavaliers noirs chargent dès qu'ils ont repris leur souffle. Tenez une longue portion de route.",
	"pavisier": "un pavoisier abrite tous ses voisins. Tant qu'il est debout, vos coups portent moins.",
	"obsidian_guard": "la magie glisse sur l'obsidienne. Il faut une force plus brutale.",
	"acolyte": "les acolytes soignent les blessés autour d'eux. Concentrez vos tirs au lieu de les disperser.",
	"grimoald": "Grimoald s'entoure de runes à intervalles réguliers. Frappez fort dès que son bouclier tombe.",
	"roderic": "Roderic appelle sans cesse des éclaireurs. Plus il reste sur la route, plus ils sont nombreux.",
	"aldemar": "quand Aldemar lève son bouclier, sa garde encaisse deux fois mieux. Il doit tomber avant elle.",
	"ferryman": "le Passeur fait bondir sa troupe à travers la brume. Ne misez pas tout sur un seul passage.",
	"skarn": "Skarn gèle la tour la plus proche de lui. Répartissez vos défenses pour qu'il en reste toujours assez.",
	"morgane": "Morgane pille votre or tant qu'elle marche, et rend tout quand elle tombe. Dépensez avant son arrivée.",
	"octave": "au signal d'Octave, toute sa troupe charge. Gardez une réserve près du château.",
	"weeper": "le cri de la Pleureuse fait taire les tours autour d'elle. Frappez-la de loin.",
	"harduin": "rien ne ralentit le destrier d'Harduin. Il faut l'user dès son entrée, sur toute la route.",
	"constable": "la magie glisse sur le connétable, et ses gardes le rejoignent. Il faut percer son armure.",
	"malgrave": "tant que Malgrave marche, les morts se relèvent autour de lui. Frappez-le par-dessus sa troupe.",
	"malgrave_risen": "Malgrave se relève une fois abattu. Gardez de quoi le vaincre une seconde fois.",
	"mist_queen": "sous le voile de la Reine, ses troupes échappent au fer. Seule la magie les atteint alors.",
	"vorgrim_tower": "la tour de Vorgrim ensevelit vos tours. Abattez-la loin du château : il en sortira.",
	"vorgrim": "privé de sa tour, Vorgrim fonce droit au château. Gardez des tours sur la fin de la route.",
	"drowned_admiral": "la marée soigne les noyés de l'Amiral. Frappez-le lui, plutôt que ceux qu'il relève.",
	"champion_king": "le Champion-Roi protège ses champions. Son armure ne cède qu'aux tours qui s'entraident.",
	"gravedigger": "le Fossoyeur ouvre des tombes devant lui. Défendez aussi la route qui reste derrière vos tours.",
	"herald": "le cor du Héraut fige les tours proches et presse ses troupes. Frappez-le de loin, avant qu'il ne sonne.",
}


## Ennemis passés, du plus coûteux en vies au moins coûteux. leaks : { type: nombre }.
static func worst_first(leaks: Dictionary) -> Array:
	var kinds := leaks.keys()
	kinds.sort_custom(func(a: String, b: String) -> bool:
		return leaks[a] * GameData.ENEMIES[a]["lives"] > leaks[b] * GameData.ENEMIES[b]["lives"])
	return kinds


## Texte de l'écran de défaite : qui est passé, puis un indice sur le plus dangereux.
static func text(leaks: Dictionary, gold: int) -> String:
	if leaks.is_empty():
		return ""
	var kinds := worst_first(leaks)
	var passed := []
	for kind in kinds.slice(0, MAX_KINDS):
		passed.append("%s × %d" % [GameData.ENEMIES[kind]["name"], leaks[kind]])
	var out := "Ont atteint le château : %s" % "  ·  ".join(passed)
	if kinds.size() > MAX_KINDS:
		out += "…"
	out += "\n\nIndice : " + TIPS[kinds[0]]
	if gold >= IDLE_GOLD:
		out += "\nIl vous restait %d pièces d'or à dépenser." % gold
	return out
