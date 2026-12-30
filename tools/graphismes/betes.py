"""Bêtes : loup, sanglier, ours, crabe géant et destriers. Leurs squelettes, leurs gestes et leurs corps.

Leurs gestes vont dans la même texture que ceux des personnages (voir gestes.py) : vingt-quatre os au
plus, une ligne par image. Rien n'est capturé : chaque pied suit une courbe, et la jambe s'y adapte.

Unités : le mètre humain, comme les personnages ; l'avant regarde vers +z, la gauche vers +x.
"""
import numpy as np

from forge import tourner, v3
from gestes import TAILLE, doux


def rx(degres):
    return tourner("x", np.radians(degres))


def ry(degres):
    return tourner("y", np.radians(degres))


def rz(degres):
    return tourner("z", np.radians(degres))


class Squelette:
    """Os dans l'ordre des colonnes de la texture : {nom: (parent, place au repos)}."""

    def __init__(self, os):
        self.noms = list(os)
        self.parent = {n: p for n, (p, _) in os.items()}
        self.repos = {n: v3(*q) for n, (_, q) in os.items()}
        self.numero = {n: i for i, n in enumerate(self.noms)}
        assert len(self.noms) <= 24


class PoseBete:
    """Rotations locales (par rapport au parent) et place du premier os."""

    def __init__(self, squelette):
        self.s = squelette
        self.local = {n: np.eye(3) for n in squelette.noms}
        self.racine = squelette.repos[squelette.noms[0]].copy()
        self.absolu = {}  # os dont l'orientation ne dépend pas du parent

    def tourner(self, os, r):
        self.local[os] = r @ self.local[os]
        return self

    def monde(self):
        """Rotation et place de chaque os."""
        r, q = {}, {}
        for n in self.s.noms:
            p = self.s.parent[n]
            if p is None:
                r[n], q[n] = self.local[n], self.racine
            else:
                r[n] = r[p] @ self.local[n]
                q[n] = q[p] + r[p] @ (self.s.repos[n] - self.s.repos[p])
            if n in self.absolu:
                r[n] = self.absolu[n]
        return r, q

    def patte(self, haut, bas, pied, cible, angle_pied):
        """Pose le bout du pied sur "cible" : l'angle du pied est imposé, les deux os du haut s'y plient."""
        s = self.s
        r, q = self.monde()
        rp = rx(angle_pied)
        bout = s.repos[pied] * v3(1, 0, 1) + v3(0, 0, 0)
        bout[2] = s.repos[pied][2] + s.pointe.get(pied, 0.03)
        cheville = np.array(cible, float) - rp @ (bout - s.repos[pied])
        h, k, a = s.repos[haut], s.repos[bas], s.repos[pied]
        l1, l2 = np.linalg.norm((k - h)[1:]), np.linalg.norm((a - k)[1:])
        d = (cheville - q[haut])[1:]
        n = np.clip(np.linalg.norm(d), abs(l1 - l2) + 0.01, (l1 + l2) * 0.999)
        u = d / (np.linalg.norm(d) + 1e-9)
        # Le genou garde le côté qu'il a au repos.
        cote = np.sign((k - h)[1] * (a - h)[2] - (k - h)[2] * (a - h)[1]) or 1.0
        x = (l1 * l1 - l2 * l2 + n * n) / (2 * n)
        genou = u * x + cote * v3(0, u[1], -u[0])[1:] * np.sqrt(max(0.0, l1 * l1 - x * x))
        angle = lambda w: np.degrees(np.arctan2(w[1], w[0]))  # noqa: E731
        a1 = angle(genou) - angle((k - h)[1:])
        a2 = angle(u * n - genou) - angle((a - k)[1:])
        self.absolu[haut], self.absolu[bas], self.absolu[pied] = rx(a1), rx(a2), rp
        return self

    def matrices(self):
        r, q = self.monde()
        out = np.zeros((24, 3, 4))
        out[:, :, :3] = np.eye(3)
        for i, n in enumerate(self.s.noms):
            out[i, :, :3] = r[n]
            out[i, :, 3] = (q[n] - r[n] @ self.s.repos[n]) * TAILLE
        return out


# --- Squelettes ---------------------------------------------------------------------------------


def quadrupede(dos, long, tete, avant, arriere, ecart=0.13, pointe=0.05, extra=None):
    """dos : hauteur du dos ; long : z du bassin et des épaules ; tete : cou et tête (y, z) ;
    avant, arriere : hauteur et recul de chaque articulation des pattes."""
    os = {"bassin": (None, (0, dos, long[0])), "poitrail": ("bassin", (0, dos, long[1])), "cou": ("poitrail", (0, *tete[0])),
          "tete": ("cou", (0, *tete[1])), "queue1": ("bassin", (0, dos - 0.02, long[0] - 0.16)),
          "queue2": ("queue1", (0, dos - 0.16, long[0] - 0.40))}
    for nom, tronc, z, ys in (("av", "poitrail", long[1], avant), ("ar", "bassin", long[0], arriere)):
        for c, s in (("g", 1), ("d", -1)):
            avant_os = tronc
            for partie, (y, dz) in zip(("haut", "bas", "pied"), ys):
                n = f"{nom}_{c}_{partie}"
                os[n] = (avant_os, (ecart * s, y, z + dz))
                avant_os = n
    os.update(extra or {})
    sq = Squelette(os)
    sq.pointe = {n: pointe for n in os if n.endswith("pied")}
    return sq


LOUP = quadrupede(0.78, (-0.40, 0.30), ((0.86, 0.46), (0.98, 0.70)),
                  ((0.70, 0.04), (0.45, -0.06), (0.14, 0.0)), ((0.72, 0.02), (0.44, 0.14), (0.24, -0.10)), 0.12,
                  extra={"machoire": ("tete", (0, 0.93, 0.74))})
SANGLIER = quadrupede(0.78, (-0.40, 0.30), ((0.78, 0.46), (0.76, 0.66)),
                      ((0.66, 0.04), (0.40, -0.05), (0.12, 0.0)), ((0.66, 0.02), (0.40, 0.10), (0.20, -0.06)), 0.15,
                      extra={"machoire": ("tete", (0, 0.68, 0.74))})
OURS = quadrupede(1.02, (-0.55, 0.42), ((1.04, 0.66), (1.02, 0.92)),
                  ((0.92, 0.04), (0.50, -0.06), (0.12, 0.0)), ((0.90, 0.02), (0.50, 0.12), (0.14, -0.04)), 0.23, 0.10,
                  extra={"machoire": ("tete", (0, 0.92, 1.02))})
CHEVAL = quadrupede(1.36, (-0.62, 0.46), ((1.42, 0.66), (1.92, 1.00)),
                    ((1.20, 0.06), (0.76, -0.06), (0.30, 0.02)), ((1.22, 0.02), (0.82, 0.10), (0.50, -0.16)), 0.17, 0.06,
                    extra={"cavalier": ("poitrail", (0, 1.62, -0.06)), "cav_tete": ("cavalier", (0, 2.18, -0.04)),
                           "cav_bras_d": ("cavalier", (-0.215, 2.06, -0.10)), "cav_avant_d": ("cav_bras_d", (-0.475, 2.06, -0.10)),
                           "cav_bras_g": ("cavalier", (0.215, 2.06, -0.10)), "cav_cape": ("cavalier", (0, 1.96, -0.20))})
# La lance garde son propre cap : elle prend la colonne de la mâchoire, dont le cheval se passe.
CHEVAL.parent["lance"], CHEVAL.repos["lance"] = "cav_avant_d", v3(-0.82, 2.06, -0.10)
CHEVAL.noms.remove("queue2")
CHEVAL.noms.append("lance")
CHEVAL.numero = {n: i for i, n in enumerate(CHEVAL.noms)}

_CRABE = {"corps": (None, (0, 0.34, 0))}
for _c, _s in (("g", 1), ("d", -1)):
    _CRABE["pince_%s1" % _c] = ("corps", (0.36 * _s, 0.36, 0.30))
    _CRABE["pince_%s2" % _c] = ("pince_%s1" % _c, (0.62 * _s, 0.36, 0.52))
    _CRABE["pince_%s3" % _c] = ("pince_%s2" % _c, (0.56 * _s, 0.38, 0.82))
    for _k, _z in enumerate((0.20, 0.0, -0.22)):
        _CRABE["patte_%s%d" % (_c, _k)] = ("corps", (0.42 * _s, 0.34, _z))
        _CRABE["tibia_%s%d" % (_c, _k)] = ("patte_%s%d" % (_c, _k), (0.84 * _s, 0.52, _z * 1.55))
CRABE = Squelette(_CRABE)


# --- Allures --------------------------------------------------------------------------------------


def foulee(sq, t, phases, foulee_, appui, leve, avance=0.0, pli=(55, -50)):
    """Pose les quatre pieds. phases : départ de chaque patte (av_g, av_d, ar_g, ar_d) ;
    foulee_ : chemin d'un pied posé ; appui : part du temps où il touche le sol ; leve : hauteur du pas."""
    def poser(p):
        for (nom, c), ph in zip((("av", "g"), ("av", "d"), ("ar", "g"), ("ar", "d")), phases):
            base = f"{nom}_{c}_"
            pied = sq.repos[base + "pied"]
            u = (t - ph) % 1.0
            if u < appui:
                k = u / appui
                z, y, a = foulee_ * (0.5 - k), 0.0, 22 * max(0.0, k - 0.6) / 0.4
            else:
                k = (u - appui) / (1 - appui)
                z = foulee_ * (-0.5 + doux(k))
                y = leve * np.sin(np.pi * k) ** 0.9
                # Pied replié sous le corps, puis tendu vers l'avant.
                a = (22 * (1 - k) + pli[0 if nom == "av" else 1] * -1 * np.sin(np.pi * k) * (1.0 if nom == "av" else -0.9))
            p.patte(base + "haut", base + "bas", base + "pied", (pied[0], y, pied[2] + sq.pointe[base + "pied"] + z + avance), a)
        return p
    return poser


def galop(sq, t, longueur, leve, bond=0.09, dos=11, tete=8, queue=0):
    """Galop : les postérieurs, puis les antérieurs, puis un temps en l'air."""
    p = PoseBete(sq)
    s, c = np.sin(2 * np.pi * t), np.cos(2 * np.pi * t)
    p.racine = p.racine + v3(0, bond * np.sin(2 * np.pi * (t + 0.10)), 0)
    p.tourner("bassin", rx(dos * 0.5 * c))
    p.tourner("poitrail", rx(-dos * c))
    p.tourner("cou", rx(tete * s))
    p.tourner("tete", rx(-tete * 0.7 * s))
    p.tourner("queue1", rx(queue + 12 * c))
    if "queue2" in sq.noms:
        p.tourner("queue2", rx(10 * s))
    return foulee(sq, t, (0.44, 0.56, 0.0, 0.10), longueur, 0.30, leve)(p)


def trot(sq, t, longueur, leve, bond=0.03, roulis=3.0, appui=0.5, phases=(0.0, 0.5, 0.5, 0.0), tete=4, lacet=2.0):
    p = PoseBete(sq)
    s, s2 = np.sin(2 * np.pi * t), np.sin(4 * np.pi * t)
    p.racine = p.racine + v3(0, bond * s2, 0)
    p.tourner("bassin", rz(roulis * s) @ ry(lacet * s))
    p.tourner("poitrail", rz(-roulis * 1.6 * s) @ ry(-2 * lacet * s))
    p.tourner("cou", rx(tete * s2) @ ry(lacet * s))
    p.tourner("tete", rx(-tete * 0.6 * s2))
    p.tourner("queue1", ry(9 * s))
    if "queue2" in sq.noms:
        p.tourner("queue2", ry(12 * np.sin(2 * np.pi * (t - 0.12))))
    return foulee(sq, t, phases, longueur, appui, leve)(p)


def chute(sq, t, rayon, cote=1):
    """La bête s'écroule sur le flanc."""
    p = PoseBete(sq)
    k, m = doux(t / 0.55), doux((t - 0.15) / 0.5)
    rebond = 0.05 * np.sin(np.pi * np.clip((t - 0.55) / 0.25, 0, 1))
    for n in sq.noms:
        if n.endswith("_haut"):
            p.tourner(n, rx((-34 if n.startswith("av") else 28) * m))
        elif n.endswith("_bas"):
            p.tourner(n, rx((46 if n.startswith("av") else -40) * m))
        elif n.endswith("_pied"):
            p.tourner(n, rx(20 * m))
    p.tourner("cou", rx(14 * m) @ rz(-8 * cote * m))
    p.tourner("tete", rx(10 * m))
    p.local["bassin"] = rz(86 * cote * k)
    p.racine = p.racine * (1 - k) + v3(0.35 * cote, rayon, sq.repos["bassin"][2]) * k + v3(0, rebond, 0)
    return p


def monter(p, t, lance=0.0, tours=2, elan=0.5):
    """Cavalier en selle : buste souple, lance ou épée à la main droite, cape au vent."""
    s = np.sin(2 * np.pi * (t * tours + 0.1))
    p.tourner("cavalier", rx(6 + 4 * s))
    p.tourner("cav_tete", rx(-3 * s))
    p.local["cav_bras_d"] = rz(62) @ ry(18)
    p.local["cav_avant_d"] = rz(-62) @ ry(72)
    p.local["cav_bras_g"] = rz(-58) @ ry(-34)
    r, _ = p.monde()
    p.absolu["lance"] = rx(-lance + 3 * s) @ ry(4)
    p.absolu["cav_cape"] = r["poitrail"] @ rx(24 + 34 * elan + 7 * np.sin(2 * np.pi * (t * tours - 0.2)))
    return p


def crabe(t, vite=1.0):
    p = PoseBete(CRABE)
    s = np.sin(2 * np.pi * t)
    p.racine = p.racine + v3(0.015 * s, 0.018 * np.sin(4 * np.pi * t), 0)
    p.tourner("corps", rz(2.5 * s))
    for c, signe in (("g", 1), ("d", -1)):
        for k in range(3):
            ph = 2 * np.pi * (t + 0.5 * ((k + (c == "d")) % 2))
            pas, leve = np.cos(ph), max(0.0, np.sin(ph))
            p.tourner(f"patte_{c}{k}", ry(-signe * 15 * pas) @ rz(signe * 15 * leve))
            p.tourner(f"tibia_{c}{k}", rz(-signe * 10 * leve))
        balance = np.sin(2 * np.pi * t + (0 if c == "g" else 1.6))
        p.tourner(f"pince_{c}1", rx(-10 - 8 * balance) @ ry(signe * 5 * balance))
        p.tourner(f"pince_{c}3", rx(-14 - 14 * max(0.0, balance)))
    return p


def crabe_mort(t):
    p = PoseBete(CRABE)
    k = doux(t / 0.6)
    p.local["corps"] = rx(-172 * k)
    p.racine = p.racine * (1 - k) + v3(0, 0.26, 0) * k + v3(0, 0.55 * np.sin(np.pi * np.clip(t / 0.6, 0, 1)), 0)
    for c, signe in (("g", 1), ("d", -1)):
        for i in range(3):
            tremble = 6 * np.sin(24 * t + i) * (1 - t)
            p.tourner(f"patte_{c}{i}", rz(signe * (34 * k + tremble)))
            p.tourner(f"tibia_{c}{i}", rz(-signe * 58 * k))
        p.tourner(f"pince_{c}1", ry(-signe * 30 * k))
    return p


def tout(a):
    """Ajoute les gestes des bêtes à l'atelier de gestes.py."""
    def allure(nom, images, duree, pose, chemin, appui):
        a.geste(nom, images, duree, True, pose)
        a.clips[nom]["vitesse"] = round(chemin / (appui * duree) * TAILLE, 4)

    allure("galop_loup", 20, 0.46, lambda t: galop(LOUP, t, 0.62, 0.20, queue=-28), 0.62, 0.30)
    allure("trot_sanglier", 20, 0.52, lambda t: trot(SANGLIER, t, 0.46, 0.13), 0.46, 0.5)
    allure("pas_ours", 28, 1.10, lambda t: trot(OURS, t, 0.62, 0.16, bond=0.02, roulis=4.5, appui=0.62, phases=(0.25, 0.75, 0.0, 0.5), tete=5, lacet=4),
           0.62, 0.62)
    allure("galop_cheval", 22, 0.62, lambda t: monter(galop(CHEVAL, t, 1.05, 0.34, bond=0.11, dos=7, tete=7, queue=-22), t, tours=1, elan=0.9), 1.05, 0.30)
    allure("pas_cheval", 24, 0.95, lambda t: monter(trot(CHEVAL, t, 0.80, 0.22, bond=0.03, roulis=1.5, appui=0.58, tete=3, lacet=1), t, elan=0.3), 0.80, 0.58)
    allure("marche_crabe", 16, 0.62, crabe, 0.36, 0.5)
    a.geste("mort_loup", 24, 1.05, False, lambda t: chute(LOUP, t, 0.17))
    a.geste("mort_sanglier", 24, 1.05, False, lambda t: chute(SANGLIER, t, 0.24, -1))
    a.geste("mort_ours", 26, 1.25, False, lambda t: chute(OURS, t, 0.34))
    a.geste("mort_cheval", 28, 1.25, False, _cheval_tombe)
    a.geste("mort_crabe", 24, 1.0, False, crabe_mort)


def _cheval_tombe(t):
    p = monter(chute(CHEVAL, t, 0.30), 0.0, elan=0.2 * (1 - t))
    k = doux(t / 0.6)
    r, _ = p.monde()
    # Le cavalier roule avec sa monture, la lance lui échappe.
    p.tourner("cavalier", rz(-24 * k))
    p.absolu["lance"] = r["bassin"] @ rx(60 * k)
    p.absolu["cav_cape"] = r["bassin"] @ rx(12)
    return p
