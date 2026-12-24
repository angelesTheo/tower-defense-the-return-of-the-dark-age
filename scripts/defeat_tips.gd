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
	"warlord": "le Seigneur est blindé, mais lent. Choisissez l'endroit où il restera le plus longtemps sous vos tirs.",
	"spectre": "les spectres ne craignent ni le fer, ni les flèches, ni le poison. Cherchez une autre force.",
	"siege_tower": "une tour de siège libère ses soldats en tombant. Mieux vaut l'abattre loin du château.",
	"necromancer": "tant qu'un nécromancien marche, ses morts se relèvent. Atteignez-le avant sa troupe.",
	"champion": "l'armure des champions arrête presque tout. Seules des tours qui s'entraident en viennent à bout.",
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
