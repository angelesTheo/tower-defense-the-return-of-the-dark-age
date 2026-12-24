#!/usr/bin/env python3
"""Résume les parties des joueurs simulés (tests/human_campaign.gd).

Usage : python3 tools/human_report.py resultats/*.jsonl

Pour chaque niveau : part de réussite au premier essai par profil, joueurs bloqués après
tous leurs essais, vies restantes, vague et ennemi qui font perdre. Puis les niveaux à
revoir : murs, pics de difficulté et niveaux sans danger.
"""
import collections
import json
import statistics
import sys

PROFILES = ["debutant", "moyen", "habitue"]
MAX_LIVES = 20
NEIGHBOURS = 3  # niveaux comparés de chaque côté pour repérer un pic


def load(paths):
    """Parties regroupées par (niveau, profil, joueur), dans l'ordre des essais."""
    games = collections.defaultdict(list)
    for path in paths:
        with open(path, encoding="utf-8") as f:
            for line in f:
                g = json.loads(line)
                games[(g["level"], g["profile"], g["player"])].append(g)
    return games


def summarize(games):
    """Bilan de chaque niveau : {niveau: {profil ou "tous": chiffres}}."""
    levels = collections.defaultdict(dict)
    for level in sorted({k[0] for k in games}):
        for profile in PROFILES + ["tous"]:
            runs = [r for k, r in games.items() if k[0] == level and profile in (k[1], "tous")]
            if not runs:
                continue
            wins = [r[-1]["lives"] for r in runs if r[-1]["won"]]
            losses = [g for r in runs for g in r if not g["won"]]
            killers = collections.Counter()
            for g in losses:
                killers.update(g["leaks"])
            levels[level][profile] = {
                "players": len(runs),
                "first": sum(r[0]["won"] for r in runs) / len(runs),
                "blocked": sum(not r[-1]["won"] for r in runs),
                "attempts": statistics.mean(len(r) for r in runs),
                "lives": statistics.mean(wins) if wins else 0.0,
                "perfect": sum(r[0]["won"] and r[0]["lives"] == MAX_LIVES for r in runs) / len(runs),
                "lost_wave": statistics.median(g["wave"] / g["waves"] for g in losses) if losses else None,
                "killer": killers.most_common(1)[0][0] if killers else "",
                "minutes": statistics.median(r[-1]["seconds"] for r in runs) / 60,
            }
    return levels


def spikes(levels):
    """Niveaux nettement plus durs que leurs voisins : (niveau, réussite, réussite voisine)."""
    out = []
    for n, by_profile in levels.items():
        near = [levels[k]["tous"]["first"] for k in range(n - NEIGHBOURS, n + NEIGHBOURS + 1) if k != n and k in levels]
        if near and statistics.mean(near) - by_profile["tous"]["first"] >= 0.35:
            out.append((n, by_profile["tous"]["first"], statistics.mean(near)))
    return out


def main():
    games = load(sys.argv[1:])
    levels = summarize(games)
    print("niveau | réussite 1er essai (déb./moy./hab.) | bloqués | essais | vies si gagné | perdu vers | à cause de")
    for n, s in levels.items():
        t = s["tous"]
        firsts = " ".join("%4.0f%%" % (100 * s[p]["first"]) if p in s else "   –" for p in PROFILES)
        lost = "%3.0f %%" % (100 * t["lost_wave"]) if t["lost_wave"] else "  –  "
        print("%6d | %s | %2d/%-2d | %.1f | %4.1f | %s | %s" % (
            n, firsts, t["blocked"], t["players"], t["attempts"], t["lives"], lost, t["killer"]))
    print("\nPar chapitre (réussite au 1er essai, joueurs bloqués par niveau, minutes par partie gagnée) :")
    for ch in range(10):
        nums = [n for n in levels if (n - 1) // 10 == ch]
        for p in PROFILES:
            rows = [levels[n][p] for n in nums if p in levels[n]]
            if rows:
                print("  ch. %2d %-9s %3.0f %%   %3.0f %% bloqués   %.1f essais   %.1f min" % (
                    ch + 1, p, 100 * statistics.mean(r["first"] for r in rows),
                    100 * sum(r["blocked"] for r in rows) / sum(r["players"] for r in rows),
                    statistics.mean(r["attempts"] for r in rows), statistics.mean(r["minutes"] for r in rows)))
    print("\nPics (bien plus durs que leurs voisins) :",
          ", ".join("%d (%.0f %% contre %.0f %%)" % (n, 100 * a, 100 * b) for n, a, b in spikes(levels)) or "aucun")
    print("Murs (au moins un tiers des joueurs bloqués) :",
          ", ".join(str(n) for n, s in levels.items() if s["tous"]["blocked"] * 3 >= s["tous"]["players"]) or "aucun")
    print("Sans danger (tous gagnent du premier coup sans perdre une vie) :",
          ", ".join(str(n) for n, s in levels.items() if s["tous"]["perfect"] == 1.0) or "aucun")
    every = [g for r in games.values() for g in r]
    won = [g for g in every if g["won"]]
    dead = collections.Counter(d for g in every for d in g["dead_clicks"])
    print("\n%d parties. Victoires sans perdre une vie : %.0f %%. Clics sans effet : %s" % (
        len(every), 100 * sum(g["lives"] == MAX_LIVES for g in won) / max(1, len(won)), dict(dead) or "aucun"))
    clicks = sum(g["tower_clicks"] for g in every)
    print("Tours manquées en cliquant dessus : %d sur %d clics" % (sum(g["missed_towers"] for g in every), clicks))
    print("Parties arrêtées par la limite de temps : %d" % sum(g["timeout"] for g in every))


if __name__ == "__main__":
    main()
