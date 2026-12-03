"""Vérifie chaque carte (entrées, arrivée dans le château, chemins collés) et l'affiche en ASCII."""
import sys, importlib
import maps; importlib.reload(maps)
COLS, ROWS = 16, 11
def tiles_of(poly):
    out=[]
    for a,b in zip(poly, poly[1:]):
        assert a[0]==b[0] or a[1]==b[1], (a,b)
        dx=(b[0]>a[0])-(b[0]<a[0]); dy=(b[1]>a[1])-(b[1]<a[1])
        t=a
        while True:
            if not out or out[-1]!=t: out.append(t)
            if t==b: break
            t=(t[0]+dx,t[1]+dy)
    return out
def onb(t): return 0<=t[0]<COLS and 0<=t[1]<ROWS
def check(n, d):
    errs=[]
    cx,cy=d["castle"]; castle={(cx+i,cy+j) for i in (0,1) for j in (0,1)}
    links={}; tiles=set(); lens=[]
    for lane in d["lanes"]:
        ts=tiles_of(lane)
        e=ts[0]
        if onb(e) or not (e[0]==-1 or e[1]==-1 or e[1]==ROWS): errs.append(f"entrée {e}")
        if ts[-1] not in castle: errs.append(f"fin {ts[-1]} hors château")
        for t in ts[:-1]:
            if t in castle: errs.append(f"traverse château {t}")
        lens.append(sum(1 for t in ts if onb(t)))
        for a,b in zip(ts,ts[1:]):
            links.setdefault(a,set()).add(b); links.setdefault(b,set()).add(a)
        for t in ts:
            if onb(t) and t not in castle: tiles.add(t)
            elif not onb(t) and t!=ts[0]: errs.append(f"sort de la carte {t}")
    for t in tiles:
        for o in [(1,0),(0,1)]:
            u=(t[0]+o[0],t[1]+o[1])
            if u in tiles and u not in links.get(t,()): errs.append(f"cases collées {t}-{u}")
    river=set()
    for poly in d.get("rivers",[]):
        for t in tiles_of(poly):
            river.add(t)
            if t in castle: errs.append("rivière dans château")
    for t in river & tiles:
        if len(links[t])!=2 or not (all(u[0]==t[0] for u in links[t]) or all(u[1]==t[1] for u in links[t])):
            errs.append(f"pont pas droit {t}")
    return errs, tiles, river, castle, lens
def show(n, d):
    errs, tiles, river, castle, lens = check(n,d)
    print(f"--- niveau {n}  longueurs {lens}  voies {len(d['lanes'])} {'ERREURS '+str(errs) if errs else ''}")
    for y in range(-1, ROWS+1):
        row=""
        for x in range(-1, COLS+1):
            t=(x,y)
            if t in castle: row+="C"
            elif t in tiles and t in river: row+="="
            elif t in tiles: row+="#"
            elif t in river: row+="~"
            elif any(lane[0]==t for lane in d["lanes"]): row+="E"
            elif not onb(t): row+=" "
            else: row+="."
        print(row)
    return errs
if __name__=="__main__":
    sel=[int(a) for a in sys.argv[1:]] or sorted(maps.L)
    bad=0
    for n in sel:
        bad+=bool(show(n, maps.L[n]))
    print("niveaux en erreur :", bad)
