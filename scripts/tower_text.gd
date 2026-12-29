## Texte des statistiques d'une tour, pour le panneau du jeu (voir hud.gd).
extends RefCounted


## Statistiques d'une tour. Avec "next" (celles du niveau suivant), chaque valeur qui change
## s'affiche « avant → après » : on voit ce qu'apporte l'amélioration avant de la payer.
static func stats(s: Dictionary, next := {}) -> String:
	if s.has("aura_dmg"):
		return "Ne tire pas : renforce les tours proches\nDégâts : +%s %%\nArmure ignorée : +%s %%\nPortée : %s" % [
				_gain(s, next, "aura_dmg", "%d", 100.0), _gain(s, next, "aura_pierce", "%d", 100.0),
				_gain(s, next, "range")]
	if s.has("poison_time"):
		return "Poison : %s/s\nDurée : %s s\nPortée : %s\nCadence : %s s\nZone : %s\nArmure rongée : %s %%" % [
				_gain(s, next, "damage"), _gain(s, next, "poison_time", "%.1f"), _gain(s, next, "range"),
				_gain(s, next, "rate", "%.2f"), _gain(s, next, "splash"),
				_gain(s, next, "melt", "%d", 100.0)]
	# Avec les flèches, dégâts et portée ne tiennent plus sur la même ligne.
	var t := "Dégâts : %s%sPortée : %s\nCadence : %s s" % [_gain(s, next, "damage"), "   " if next.is_empty() else "\n",
			_gain(s, next, "range"), _gain(s, next, "rate", "%.2f")]
	if s.has("splash"):
		t += "\nZone : %s" % _gain(s, next, "splash")
	if s.has("slow"):
		t += "\nRalentit à %s %% (%s s)" % [_gain(s, next, "slow", "%d", 100.0),
				_gain(s, next, "slow_time", "%.1f")]
	if s.has("chain"):
		t += "\nRebonds : %s (%d %% de force)" % [_gain(s, next, "chain"), int(round(s["falloff"] * 100))]
	if s.get("frost", 0.0) > 0.0:
		t += "\nGivre : ralentit de %d %%" % int(round(s["frost"] * 100))
	if s.get("crit", 0.0) > 0.0:
		t += "\nCritique : %d %%" % int(round(s["crit"] * 100))
	if s.get("stun", 0.0) > 0.0:
		t += "\nÉtourdit : %d %%" % int(round(s["stun"] * 100))
	return t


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
