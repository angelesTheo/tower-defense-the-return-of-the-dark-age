"""Place le décor de chaque niveau selon son récit et écrit le bloc LAYOUTS (layouts.gd.txt)."""
import random, maps, check
FOOT = {"mill":(2,2),"village":(3,2),"field":(2,2),"orchard":(3,2),"woodcutters":(2,2),"range":(2,1),
        "watch":(1,1),"rocks":(2,1),"grove":(2,2),"stones":(3,3),"siege":(3,2),"abbey":(2,2),"graves":(3,2),
        "crystals":(2,2),"fair":(3,2),"ruins":(3,2),"forge":(2,2),"obsidian":(2,2),"pond":(2,1),
        "stilts":(3,2),"reeds":(2,1),"deadwood":(2,2),"camp":(2,2),"warcamp":(3,2),"wreck":(3,2),"boat":(3,2),
        "lighthouse":(1,1),"columns":(3,2),"statue":(1,1),"mausoleum":(2,2)}
DECOR = {
 1:["woodcutters","range","watch","rocks"], 2:[("mill",(8,4)),"field","pond","woodcutters"], 3:["watch","rocks","grove","pond"],
 4:["village","village","field","grove"], 5:["stones","grove","rocks"], 6:["siege","range","grove"],
 7:["watch","woodcutters","grove"], 8:["abbey","graves","field"], 9:["graves","grove","rocks"],
 10:["stones","graves","siege"], 11:["village","field","watch"], 12:["village","orchard","pond"],
 13:["orchard","orchard","woodcutters"], 14:["fair","village","field"], 15:["rocks","rocks","rocks","grove"],
 16:["siege","siege","woodcutters"], 17:["abbey","field","graves"], 18:["rocks","watch","grove","rocks"],
 19:["siege","siege","ruins"], 20:["stones","graves","ruins"], 21:["ruins","rocks","watch"],
 22:["ruins","watch","rocks"], 23:["graves","rocks","crystals"], 24:["forge","ruins","crystals"],
 25:["graves","graves","ruins"], 26:["graves","crystals","rocks"], 27:["crystals","crystals","rocks"],
 28:["stones","crystals","ruins"], 29:["obsidian","crystals","ruins"], 30:["obsidian","crystals","graves"],
 # Chapitre 4 : Marais de Morteval
 31:["reeds","deadwood","reeds","grove"], 32:["stilts","reeds","deadwood"], 33:["reeds","graves","deadwood"],
 34:["crystals","stilts","reeds"], 35:["graves","reeds","pond","deadwood"], 36:["stones","reeds","deadwood"],
 37:["camp","grove","reeds"], 38:["mill","pond","reeds"], 39:["reeds","reeds","stilts","deadwood"],
 40:["ruins","graves","deadwood","reeds"],
 # Chapitre 5 : Cols de Givre
 41:["grove","rocks","camp"], 42:["field","camp","grove"], 43:["siege","rocks","grove"],
 44:["forge","camp","rocks"], 45:["rocks","grove","siege"], 46:["rocks","rocks","watch"],
 47:["rocks","rocks","grove","rocks"], 48:["abbey","grove","stones"], 49:["siege","rocks","grove"],
 50:["siege","forge","rocks"],
 # Chapitre 6 : Côte des Naufrageurs
 51:["rocks","lighthouse","grove"], 52:["boat","village","field"], 53:["boat","graves","woodcutters"],
 54:["lighthouse","rocks","boat"], 55:["boat","rocks","camp"], 56:["boat","woodcutters","siege"],
 57:["graves","lighthouse","rocks"], 58:["rocks","rocks","boat"], 59:["boat","lighthouse","wreck"],
 60:["boat","graves","wreck"],
 # Chapitre 7 : Ruines de l'Ancien Royaume
 61:["columns","statue","ruins"], 62:["columns","columns","rocks"], 63:["ruins","statue","columns"],
 64:["stones","columns","statue"], 65:["columns","pond","ruins"], 66:["abbey","columns","orchard"],
 67:["statue","statue","statue","orchard"], 68:["ruins","graves","columns"], 69:["columns","statue","obsidian"],
 70:["ruins","columns","statue","statue"],
 # Chapitre 8 : Cimetière des Rois
 71:["graves","mausoleum","deadwood"], 72:["statue","statue","graves"], 73:["abbey","graves","deadwood"],
 74:["mausoleum","graves","ruins"], 75:["mausoleum","statue","graves"], 76:["graves","pond","deadwood"],
 77:["graves","graves","statue"], 78:["graves","woodcutters","mausoleum"], 79:["mausoleum","graves","deadwood"],
 80:["mausoleum","graves","deadwood","statue"],
 # Chapitre 9 : Plaines Brûlées
 81:["warcamp","wreck","rocks"], 82:["wreck","warcamp","rocks"], 83:["ruins","wreck","deadwood"],
 84:["mill","field","wreck"], 85:["warcamp","wreck","statue"], 86:["warcamp","camp","fair"],
 87:["wreck","wreck","forge"], 88:["deadwood","wreck","graves"], 89:["warcamp","wreck","siege"],
 90:["warcamp","wreck","obsidian"],
 # Chapitre 10 : Citadelle des Ténèbres
 91:["obsidian","crystals","rocks"], 92:["ruins","crystals","obsidian"], 93:["camp","obsidian","crystals"],
 94:["forge","forge","crystals"], 95:["obsidian","wreck","crystals"], 96:["crystals","crystals","deadwood"],
 97:["statue","statue","statue","obsidian"], 98:["stones","crystals","columns"], 99:["crystals","stones","obsidian"],
 100:["obsidian","crystals","statue","statue"],
}
def place(n, d):
    errs, tiles, river, castle, lens = check.check(n, d)
    rng = random.Random(n * 101)
    water = {t for t in river if check.onb(t) and t not in tiles}
    for (x,y,w,h) in d.get("lakes",[]):
        water |= {(x+i,y+j) for i in range(w) for j in range(h)}
    cx,cy = d["castle"]
    near_castle = {(cx+i,cy+j) for i in range(-1,3) for j in range(-1,3)}
    used = set()
    out = []
    for kind in DECOR[n]:
        fixed = None
        if isinstance(kind, tuple):
            kind, fixed = kind
        w,h = FOOT[kind]
        best=None
        if fixed:
            fp = {(fixed[0]+i,fixed[1]+j) for i in range(w) for j in range(h)}
            assert not fp & (tiles|water|near_castle|used), (n, kind)
            best=(0, fixed, fp)
        for x in range(0, 16-w+1):
            for y in range(0, 11-h+1):
                fp = {(x+i,y+j) for i in range(w) for j in range(h)}
                if fixed or fp & (tiles|water|near_castle|used): continue
                dist = min(abs(a-p)+abs(b-q) for (a,b) in fp for (p,q) in tiles)
                # Près du chemin pour être vu, mais sans manger les meilleures cases à tours.
                score = abs(dist - 2.5) + rng.random() * 1.5
                if best is None or score < best[0]: best=(score,(x,y),fp)
        if best is None:
            print("pas de place", n, kind); continue
        # Laisse une case libre autour de chaque scène.
        used |= {(a+i,b+j) for (a,b) in best[2] for i in (-1,0,1) for j in (-1,0,1)}
        out.append((kind, best[1]))
    return out, water
def v(t): return "Vector2i(%d, %d)" % t
lines = ["## Tracés, décor et château de chaque niveau, dessinés à la main (voir README).",
         "## lanes : une polyligne par entrée (première case hors carte, dernière dans le château).",
         "## rivers : rivières (polylignes) ; lakes : lacs (x, y, largeur, hauteur) ;",
         "## decor : scènes du décor [type, case en haut à gauche] (voir map_builder.gd).",
         "const LAYOUTS := ["]
for n in range(1, 101):
    d = maps.L[n]
    decor, water = place(n, d)
    lanes = ", ".join("[" + ", ".join(v(t) for t in lane) + "]" for lane in d["lanes"])
    rivers = ", ".join("[" + ", ".join(v(t) for t in r) + "]" for r in d.get("rivers", []))
    lakes = ", ".join("Rect2i(%d, %d, %d, %d)" % l for l in d.get("lakes", []))
    dec = ", ".join('["%s", %s]' % (k, v(p)) for k, p in decor)
    lines.append("\t# %d" % n)
    lines.append('\t{"castle": %s, "lanes": [%s],' % (v(d["castle"]), lanes))
    lines.append('\t\t"rivers": [%s], "lakes": [%s],' % (rivers, lakes))
    lines.append('\t\t"decor": [%s]},' % dec)
lines.append("]")
open("layouts.gd.txt","w").write("\n".join(lines)+"\n")
# Aperçu avec décor
for n in range(1, 101):
    d = maps.L[n]; decor, water = place(n, d)
    errs, tiles, river, castle, lens = check.check(n, d)
    grid = {}
    for k,(x,y) in decor:
        w,h=FOOT[k]
        for i in range(w):
            for j in range(h): grid[(x+i,y+j)] = k[0].upper()
    print("niveau", n, decor)
    for y in range(11):
        print(" " + "".join("C" if (x,y) in castle else "#" if (x,y) in tiles else "~" if (x,y) in water else grid.get((x,y),".") for x in range(16)))
