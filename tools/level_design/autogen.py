"""Propose des tracés pour les niveaux 31 à 100, selon les règles des cartes dessinées.

Usage : python3 autogen.py [premier dernier]
Chaque carte est tirée au hasard (graine fixe par niveau) puis notée ; la meilleure
de plusieurs centaines d'essais est gardée, vérifiée par check.py et affichée.
Le résultat (maps_ext.py) est relu à la main, puis recopié/retouché dans maps.py.

Règles reprises des 30 premières cartes :
- entrées à gauche, en haut ou en bas (jamais à droite, côté château) ;
- le chemin ne longe jamais un autre chemin sans y être relié ;
- des segments droits et des virages, en serpentin, avec des cases libres
  entre deux passages pour poser les tours ;
- une deuxième ou troisième entrée rejoint la voie principale (fourche) ou
  arrive au château par une autre porte ;
- rivières droites franchies par des ponts droits ; lacs à l'écart du chemin.
"""
import random, sys
import check

COLS, ROWS = 16, 11
DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]

# Réglages par chapitre (index 3 = chapitre 4) :
# entrées par niveau local (0-9), longueur visée de la voie principale, eau.
CHAPTER = {
    3: dict(entries=[1, 1, 1, 2, 1, 2, 2, 2, 2, 2], length=(34, 46), water="lakes"),
    4: dict(entries=[1, 1, 2, 1, 2, 2, 2, 2, 2, 2], length=(32, 44), water="river"),
    5: dict(entries=[1, 2, 2, 2, 2, 2, 3, 2, 2, 3], length=(30, 42), water="coast"),
    6: dict(entries=[2, 2, 2, 2, 3, 2, 3, 2, 3, 3], length=(30, 40), water="none"),
    7: dict(entries=[2, 2, 3, 2, 3, 3, 2, 3, 3, 3], length=(28, 40), water="lakes"),
    8: dict(entries=[2, 3, 3, 2, 3, 3, 3, 3, 3, 3], length=(28, 38), water="river"),
    9: dict(entries=[3, 2, 3, 3, 3, 3, 3, 3, 3, 3], length=(26, 36), water="none"),
}
# Châteaux possibles : surtout à droite, parfois en haut à droite, en bas ou au centre-droit.
CASTLES = [(14, 4), (14, 4), (14, 1), (14, 7), (13, 4), (14, 5), (14, 3), (12, 4), (14, 8), (13, 0)]


def onb(t):
    return 0 <= t[0] < COLS and 0 <= t[1] < ROWS


def border(t):
    return t[0] in (0, COLS - 1) or t[1] in (0, ROWS - 1)


def castle_tiles(c):
    return {(c[0] + i, c[1] + j) for i in (0, 1) for j in (0, 1)}


def doors(c):
    """Cases devant le château (sur la carte), avec la case du château qu'elles touchent."""
    out = []
    for (x, y) in castle_tiles(c):
        for d in DIRS:
            t = (x + d[0], y + d[1])
            if onb(t) and t not in castle_tiles(c):
                out.append((t, (x, y)))
    return out


def edge_entry(t):
    """Case hors carte d'où l'on entre, si t est sur le bord gauche, haut ou bas."""
    x, y = t
    opts = []
    if x == 0:
        opts.append((-1, y))
    if y == 0:
        opts.append((x, -1))
    if y == ROWS - 1:
        opts.append((x, ROWS))
    return opts


def walk(rng, start, prev_dir, path_set, forbid, min_len, max_len, allow_touch=()):
    """Marche en segments droits depuis start jusqu'à un bord (gauche, haut, bas).
    Renvoie la liste des cases (start compris) ou None. Aucune case ne doit toucher
    un chemin existant (path_set), sauf les cases de allow_touch."""
    tiles = [start]
    own = {start}
    d = prev_dir
    turns = 0
    for _ in range(40):
        if len(tiles) == 1 and d:
            # Premier segment tout droit : on s'écarte du château ou de la voie rejointe.
            choices = [d]
        else:
            choices = [c for c in DIRS if c != (-d[0], -d[1]) and c != d] if d else DIRS[:]
            rng.shuffle(choices)
            # Le chemin s'éloigne du château : on favorise la gauche.
            choices.sort(key=lambda c: (c != (-1, 0)) + rng.random() * 1.6)
        moved = False
        for c in choices:
            seg = rng.randint(2, 7)
            cur = tiles[-1]
            new = []
            ok = True
            for k in range(seg):
                t = (cur[0] + c[0], cur[1] + c[1])
                if not onb(t) or t in own or t in path_set or t in forbid:
                    ok = False
                    break
                # Le bord de la carte ne sert qu'à entrer : pas de chemin qui le longe.
                if border(t) and k != seg - 1:
                    ok = False
                    break
                # Pas de case collée à un autre chemin, ni à notre propre tracé
                # (sauf la case précédente).
                for dd in DIRS:
                    u = (t[0] + dd[0], t[1] + dd[1])
                    if u == cur:
                        continue
                    if (u in own or u in path_set or u in set(new)) and u not in allow_touch:
                        ok = False
                        break
                if not ok:
                    break
                new.append(t)
                cur = t
            if not ok or len(new) < 2:
                continue
            tiles += new
            own |= set(new)
            d = c
            turns += 1
            moved = True
            break
        if not moved:
            return None
        end = tiles[-1]
        if border(end) and not (len(tiles) >= min_len and edge_entry(end)):
            return None
        if len(tiles) >= min_len and edge_entry(end) and len(tiles) <= max_len:
            return tiles
        if len(tiles) > max_len:
            return None
    return None


def corners(tiles):
    """Polyligne réduite aux coins."""
    pts = [tiles[0]]
    for a, b, c in zip(tiles, tiles[1:], tiles[2:]):
        if (b[0] - a[0], b[1] - a[1]) != (c[0] - b[0], c[1] - b[1]):
            pts.append(b)
    pts.append(tiles[-1])
    return pts


def make_trunk(rng, castle, lo, hi, path_set=frozenset(), avoid_doors=()):
    ct = castle_tiles(castle)
    ds = [d for d in doors(castle) if d[0] not in path_set and d[0] not in avoid_doors]
    if not ds:
        return None
    door, inside = rng.choice(ds)
    # Pas de porte collée à un chemin existant.
    for dd in DIRS:
        u = (door[0] + dd[0], door[1] + dd[1])
        if u in path_set:
            return None
    first_dir = (door[0] - inside[0], door[1] - inside[1])
    forbid = ct | {t for t in path_set}
    w = walk(rng, door, first_dir, set(path_set), forbid, lo, hi)
    if not w:
        return None
    entry = rng.choice(edge_entry(w[-1]))
    tiles = [entry] + list(reversed(w)) + [inside]
    return tiles


def make_branch(rng, trunk, castle, path_set, lo, hi):
    """Nouvelle entrée qui rejoint la voie principale sur une case droite."""
    ct = castle_tiles(castle)
    cand = []
    for k in range(4, len(trunk) - 4):
        a, b, c = trunk[k - 1], trunk[k], trunk[k + 1]
        if a[0] == c[0] or a[1] == c[1]:  # case droite
            cand.append(k)
    rng.shuffle(cand)
    for k in cand[:12]:
        t = trunk[k]
        a, c = trunk[k - 1], trunk[k + 1]
        horiz = a[1] == c[1]
        for side in ((0, 1), (0, -1)) if horiz else ((1, 0), (-1, 0)):
            s = (t[0] + side[0], t[1] + side[1])
            if not onb(s) or s in path_set or s in ct:
                continue
            bad = any((s[0] + dd[0], s[1] + dd[1]) in path_set and (s[0] + dd[0], s[1] + dd[1]) != t for dd in DIRS)
            if bad:
                continue
            w = walk(rng, s, side, set(path_set), ct, lo, hi, allow_touch=())
            if not w:
                continue
            entry = rng.choice(edge_entry(w[-1]))
            return [entry] + list(reversed(w)) + trunk[k:]
    return None


def score(lanes, castle, lo, hi):
    main_len = sum(1 for t in lanes[0] if onb(t))
    s = -abs(main_len - (lo + hi) / 2) * 1.5
    tiles = set()
    for lane in lanes:
        tiles |= {t for t in lane if onb(t)}
        s -= max(0, len(corners(lane)) - 13) * 2
    # Bonnes cases à tours : libres et voisines (à 1 case) de 2 passages ou plus.
    good = 0
    for x in range(COLS):
        for y in range(ROWS):
            t = (x, y)
            if t in tiles:
                continue
            near = sum(1 for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (x + dx, y + dy) in tiles)
            if near >= 4:
                good += 1
    s += min(good, 30) * 0.4
    # Toute la carte est utilisée.
    xs = [t[0] for t in tiles]
    ys = [t[1] for t in tiles]
    s += (max(xs) - min(xs)) * 0.3 + (max(ys) - min(ys)) * 0.5
    # Deux passages séparés d'une seule case, sur une longue distance : trop serré.
    links = set()
    for lane in lanes:
        for a, b in zip(lane, lane[1:]):
            links.add((a, b)); links.add((b, a))
    tight = 0
    for t in tiles:
        for dd in ((2, 0), (0, 2)):
            u = (t[0] + dd[0], t[1] + dd[1])
            m = (t[0] + dd[0] // 2, t[1] + dd[1] // 2)
            if u in tiles and m not in tiles:
                tight += 1
    s -= max(0, tight - 6) * 0.9
    # Chaque zone de la carte (grille 4 x 3) est traversée ou bordée par le chemin.
    zones = {(t[0] * 4 // COLS, t[1] * 3 // ROWS) for t in tiles}
    s += len(zones) * 2.5
    # Entrées sur des bords variés.
    sides = {("L" if l[0][0] == -1 else "T" if l[0][1] == -1 else "B") for l in lanes}
    s += len(sides) * 1.5
    return s


def add_water(rng, d, kind):
    lanes = [check.tiles_of(l) for l in d["lanes"]]
    tiles = set()
    links = {}
    for ts in lanes:
        for a, b in zip(ts, ts[1:]):
            links.setdefault(a, set()).add(b)
            links.setdefault(b, set()).add(a)
        tiles |= {t for t in ts if onb(t)}
    ct = castle_tiles(d["castle"])
    if kind in ("river", "coast"):
        opts = []
        for x in range(2, 12):
            col = [(x, y) for y in range(ROWS)]
            if any(t in ct for t in col):
                continue
            ok = all(t not in tiles or (len(links[t]) == 2 and all(u[1] == t[1] for u in links[t])) for t in col)
            crossings = sum(1 for t in col if t in tiles)
            if ok and 1 <= crossings <= 4:
                opts.append(("v", x, crossings))
        for y in range(1, ROWS - 1):
            row = [(x, y) for x in range(COLS)]
            if any(t in ct for t in row):
                continue
            ok = all(t not in tiles or (len(links[t]) == 2 and all(u[0] == t[0] for u in links[t])) for t in row)
            crossings = sum(1 for t in row if t in tiles)
            if ok and 1 <= crossings <= 4:
                opts.append(("h", y, crossings))
        if opts:
            o = rng.choice(opts)
            if o[0] == "v":
                d["rivers"] = [[(o[1], -1), (o[1], ROWS)]]
            else:
                d["rivers"] = [[(-1, o[1]), (COLS, o[1])]]
    if kind in ("lakes", "coast"):
        lakes = []
        n = 2 if kind == "lakes" else 1
        river = set()
        for r in d.get("rivers", []):
            river |= set(check.tiles_of(r))
        best = []
        for w in (5, 4, 3):
            for h in (3, 2):
                for x in range(0, COLS - w + 1):
                    for y in range(0, ROWS - h + 1):
                        fp = {(x + i, y + j) for i in range(w) for j in range(h)}
                        ring = {(a + i, b + j) for (a, b) in fp for i in (-1, 0, 1) for j in (-1, 0, 1)}
                        if ring & (tiles | ct | river):
                            continue
                        best.append((w * h + rng.random() * 3, (x, y, w, h), ring))
        best.sort(reverse=True)
        used = set()
        for _, r, ring in best:
            if len(lakes) >= n:
                break
            if ring & used:
                continue
            lakes.append(r)
            used |= ring | {(a + i, b + j) for (a, b) in ring for i in (-1, 0, 1) for j in (-1, 0, 1)}
        if lakes:
            d["lakes"] = lakes
    return d


def gen(n, tries=9000):
    ch = (n - 1) // 10
    local = (n - 1) % 10
    p = CHAPTER[ch]
    lo, hi = p["length"]
    n_entries = p["entries"][local]
    rng = random.Random(n * 7717)
    best = None
    for _ in range(tries):
        castle = rng.choice(CASTLES)
        trunk = make_trunk(rng, castle, lo - 2, hi)
        if not trunk:
            continue
        lanes = [trunk]
        path_set = {t for t in trunk if onb(t)}
        ok = True
        for e in range(1, n_entries):
            # Une fois sur trois : une autre porte du château plutôt qu'une fourche.
            if rng.random() < 0.35:
                other = make_trunk(rng, castle, 14, hi - 6, frozenset(path_set), avoid_doors=())
            else:
                other = make_branch(rng, trunk, castle, path_set, 6, 22)
            if not other:
                ok = False
                break
            lanes.append(other)
            path_set |= {t for t in other if onb(t)}
        if not ok:
            continue
        d = dict(castle=castle, lanes=[corners(l) for l in lanes])
        errs = check.check(n, d)[0]
        if errs:
            continue
        sc = score(lanes, castle, lo, hi)
        if best is None or sc > best[0]:
            best = (sc, d)
    if best is None:
        return None
    d = best[1]
    if p["water"] != "none":
        add_water(rng, d, p["water"])
    if check.check(n, d)[0]:
        d.pop("rivers", None)
    return d


def fmt(n, d):
    parts = ["castle=%s" % (d["castle"],)]
    if d.get("rivers"):
        parts.append("rivers=%s" % d["rivers"])
    if d.get("lakes"):
        parts.append("lakes=%s" % d["lakes"])
    lanes = ",\n            ".join(str(l) for l in d["lanes"])
    return "L[%d] = dict(%s,\n            lanes=[%s])" % (n, ", ".join(parts), lanes)


if __name__ == "__main__":
    a, b = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else (31, 100)
    out = ['"""Tracés des niveaux %d à %d proposés par autogen.py (relus à la main)."""' % (a, b), "L = {}"]
    for n in range(a, b + 1):
        d = gen(n)
        if d is None:
            print("aucune carte pour", n)
            continue
        out.append(fmt(n, d))
        check.show(n, d)
    open("maps_ext.py", "w").write("\n".join(out) + "\n")
