## Statistiques d'une tour, pour sa fiche en bas de l'écran (voir battle_hud.gd).
extends RefCounted

const UiSkin := preload("res://scripts/ui_skin.gd")

## Espace insécable : une valeur reste sur la même ligne que son nom.
const NBSP := "\u00a0"


## Statistiques d'une tour, à la suite, en BBCode. Avec "next" (celles du niveau suivant), chaque valeur
## qui change s'affiche « avant → après », en vert : on voit ce qu'apporte l'amélioration avant de la payer.
static func stats(s: Dictionary, next := {}) -> String:
	var out: Array = []
	for row in rows(s, next):
		var value: String = row[1].replace(" ", NBSP)
		if value.contains("→"):
			value = "[color=#%s]%s[/color]" % [UiSkin.GREEN.to_html(false), value]
		out.append("[color=#%s]%s%s:%s[/color]%s" % [UiSkin.SOFT.to_html(false), row[0].replace(" ", NBSP), NBSP,
				NBSP, value])
	return " \u2003".join(out)


## Chaque statistique : [nom, valeur].
static func rows(s: Dictionary, next := {}) -> Array:
	if s.has("aura_dmg"):
		return [["Dégâts des tours proches", "+%s %%" % _gain(s, next, "aura_dmg", "%d", 100.0)],
				["Armure ignorée", "+%s %%" % _gain(s, next, "aura_pierce", "%d", 100.0)],
				["Portée", _gain(s, next, "range")]]
	if s.has("poison_time"):
		return [["Poison", "%s/s" % _gain(s, next, "damage")], ["Durée", "%s s" % _gain(s, next, "poison_time", "%.1f")],
				["Portée", _gain(s, next, "range")], ["Cadence", "%s s" % _gain(s, next, "rate", "%.2f")],
				["Zone", _gain(s, next, "splash")], ["Armure rongée", "%s %%" % _gain(s, next, "melt", "%d", 100.0)]]
	var out := [["Dégâts", _gain(s, next, "damage")], ["Portée", _gain(s, next, "range")],
			["Cadence", "%s s" % _gain(s, next, "rate", "%.2f")]]
	if s.has("splash"):
		out.append(["Zone", _gain(s, next, "splash")])
	if s.has("slow"):
		out.append(["Ralentit à", "%s %% (%s s)" % [_gain(s, next, "slow", "%d", 100.0),
				_gain(s, next, "slow_time", "%.1f")]])
	if s.has("chain"):
		out.append(["Rebonds", "%s (%d %% de force)" % [_gain(s, next, "chain"), int(round(s["falloff"] * 100))]])
	for extra in [["frost", "Givre"], ["crit", "Critique"], ["stun", "Étourdit"]]:
		if s.get(extra[0], 0.0) > 0.0:
			out.append([extra[1], "%d %%" % int(round(s[extra[0]] * 100))])
	return out


## Valeur d'une statistique, suivie de « → valeur au niveau suivant » si elle change.
static func _gain(s: Dictionary, next: Dictionary, key: String, format := "%d", factor := 1.0) -> String:
	var values := []
	for d in [s, next]:
		if d.has(key):
			var v: float = d[key] * factor
			values.append(format % (roundi(v) if format == "%d" else v))
	if values.size() == 2 and values[0] != values[1]:
		return "%s → %s" % values
	return values[0]
