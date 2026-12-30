"""Gestes des personnages : marche, course, tir à l'arc, coup de pique, moisson…

Point de départ : les animations « Universal Animation Library » 1 et 2 de Quaternius (CC0),
capturées sur un mannequin en T. On n'en garde que 20 os, on les adapte aux proportions du jeu,
et on corrige les bras pour tenir bouclier, bâton, pique ou arc (cinématique inverse).

Le résultat n'est pas un squelette Godot mais une texture : une ligne par image, trois pixels par
os (sa matrice 3x4). Le shader personnage.gdshader y lit la pose : des centaines de soldats
s'animent sans rien coûter au processeur.

Lancement : python tools/graphismes/gestes.py dossier_ual1 dossier_ual2 sortie
puis, dans Godot : godot --headless --path . -s tools/graphismes/gestes.gd -- sortie
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from forge import tourner, v3  # noqa: E402
from lire_glb import accesseur, matrice, ouvrir  # noqa: E402

# Les personnages sont dessinés en mètres humains (1,8 m), puis réduits à la taille du jeu.
TAILLE = 0.25

# Os du jeu : [nom, parent, nom dans la bibliothèque 1, nom dans la bibliothèque 2].
SQUELETTE = [
    ("hanches", None, "DEF-hips", "pelvis"), ("dos1", "hanches", "DEF-spine.001", "spine_01"),
    ("dos2", "dos1", "DEF-spine.002", "spine_02"), ("dos3", "dos2", "DEF-spine.003", "spine_03"),
    ("cou", "dos3", "DEF-neck", "neck_01"), ("tete", "cou", "DEF-head", "Head"),
    ("epaule_g", "dos3", "DEF-shoulder.L", "clavicle_l"), ("bras_g", "epaule_g", "DEF-upper_arm.L", "upperarm_l"),
    ("avant_g", "bras_g", "DEF-forearm.L", "lowerarm_l"), ("main_g", "avant_g", "DEF-hand.L", "hand_l"),
    ("epaule_d", "dos3", "DEF-shoulder.R", "clavicle_r"), ("bras_d", "epaule_d", "DEF-upper_arm.R", "upperarm_r"),
    ("avant_d", "bras_d", "DEF-forearm.R", "lowerarm_r"), ("main_d", "avant_d", "DEF-hand.R", "hand_r"),
    ("cuisse_g", "hanches", "DEF-thigh.L", "thigh_l"), ("jambe_g", "cuisse_g", "DEF-shin.L", "calf_l"),
    ("pied_g", "jambe_g", "DEF-foot.L", "foot_l"),
    ("cuisse_d", "hanches", "DEF-thigh.R", "thigh_r"), ("jambe_d", "cuisse_d", "DEF-shin.R", "calf_r"),
    ("pied_d", "jambe_d", "DEF-foot.R", "foot_r"),
]
# Os sans équivalent : objets tenus dans chaque main, encoche de l'arc, bas de la cape.
AJOUTES = ["objet_d", "objet_g", "corde", "cape"]
OS = [s[0] for s in SQUELETTE] + AJOUTES
PARENT = {s[0]: s[1] for s in SQUELETTE}

# Articulations au repos (bras en croix, face à +z), mesurées sur le mannequin, puis stylisées :
# jambes un peu plus courtes, épaules plus larges. x est donné pour la gauche du personnage.
JAMBES = 0.90
_MANNEQUIN = {
    "hanches": (0, 0.917, -0.05), "dos1": (0, 1.051, -0.016), "dos2": (0, 1.174, 0), "dos3": (0, 1.315, -0.005),
    "cou": (0, 1.488, -0.011), "tete": (0, 1.569, 0.005), "epaule": (0.019, 1.458, 0.071), "bras": (0.192, 1.441, -0.065),
    "avant": (0.466, 1.441, -0.07), "main": (0.739, 1.441, -0.065), "cuisse": (0.089, 0.932, 0.001),
    "jambe": (0.089, 0.532, -0.001), "pied": (0.089, 0.104, -0.036)}


def _repos():
    r = {}
    for nom in OS[:20]:
        base, _, cote = nom.partition("_")
        x, y, z = _MANNEQUIN[base]
        if base in ("cuisse", "jambe", "pied"):
            x, y = x * 1.18, y * JAMBES
        else:
            y -= 0.917 * (1 - JAMBES)
            x *= 1.12 if base in ("epaule", "bras") else 1.0
            if base in ("avant", "main"):
                x = 0.192 * 1.12 + (x - 0.192) * 0.95
        r[nom] = v3(x if cote != "d" else -x, y, z)
    # Creux du poing, là où passe le manche d'une arme.
    for c, s in (("d", -1), ("g", 1)):
        r["objet_" + c] = r["main_" + c] + v3(s * 0.085, -0.02, 0.0)
    r["corde"] = r["objet_g"] + v3(-0.16, 0, 0)
    r["cape"] = v3(0, 1.25, -0.14)
    return r


REPOS = _repos()


def quaternion(q):
    x, y, z, w = np.array(q, float) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def vers_quaternion(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]]) / 3
    _, v = np.linalg.eigh(k, UPLO="L")
    return v[:, -1]


def melanger(a, b, t):
    """Rotation intermédiaire entre deux matrices."""
    qa, qb = vers_quaternion(a), vers_quaternion(b)
    if qa.dot(qb) < 0:
        qb = -qb
    return quaternion(qa * (1 - t) + qb * t)


def doux(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


class Bibliotheque:
    """Lit les animations d'un fichier de la Universal Animation Library."""

    def __init__(self, chemin, colonne):
        self.js, self.bin = ouvrir(chemin)
        n = self.js["nodes"]
        self.parent = {c: i for i, x in enumerate(n) for c in x.get("children", [])}
        self.noeud = {x.get("name"): i for i, x in enumerate(n)}
        self.os = {s[0]: self.noeud[s[colonne]] for s in SQUELETTE}
        self.clips = {a["name"]: a for a in self.js["animations"]}
        self.repos = {b: self._global(i, {}) for b, i in self.os.items()}

    def _local(self, i, pose):
        m = matrice(self.js["nodes"][i])
        if i in pose:
            if "rotation" in pose[i]:
                m[:3, :3] = quaternion(pose[i]["rotation"])
            if "translation" in pose[i]:
                m[:3, 3] = pose[i]["translation"]
        return m

    def _global(self, i, pose):
        m = self._local(i, pose)
        while i in self.parent:
            i = self.parent[i]
            m = self._local(i, pose) @ m
        return m

    def duree(self, nom):
        a = self.clips[nom]
        return max(accesseur(self.js, self.bin, s["input"])[-1, 0] for s in a["samplers"])

    def pistes(self, nom):
        a = self.clips[nom]
        if "_pistes" not in a:
            utiles = set()
            for i in self.os.values():
                while True:
                    utiles.add(i)
                    if i not in self.parent:
                        break
                    i = self.parent[i]
            a["_pistes"] = []
            for c in a["channels"]:
                i, quoi = c["target"]["node"], c["target"]["path"]
                if i in utiles and quoi in ("rotation", "translation"):
                    s = a["samplers"][c["sampler"]]
                    a["_pistes"].append((i, quoi, accesseur(self.js, self.bin, s["input"])[:, 0].astype(float),
                                         accesseur(self.js, self.bin, s["output"]).astype(float)))
        return a["_pistes"]

    def pose(self, nom, t):
        """Pose du geste "nom" à l'instant t, dans le squelette du jeu."""
        locale = {}
        for i, quoi, temps, valeurs in self.pistes(nom):
            k = int(np.clip(np.searchsorted(temps, t) - 1, 0, max(0, len(temps) - 2)))
            if len(temps) == 1:
                v = valeurs[0]
            else:
                f = np.clip((t - temps[k]) / (temps[k + 1] - temps[k] + 1e-9), 0, 1)
                a, b = valeurs[k], valeurs[k + 1]
                if quoi == "rotation" and a.dot(b) < 0:
                    b = -b
                v = a * (1 - f) + b * f
            locale.setdefault(i, {})[quoi] = v
        p = Pose()
        for b, i in self.os.items():
            m, r = self._global(i, locale), self.repos[b]
            p.d[b] = m[:3, :3] @ r[:3, :3].T
            if b == "hanches":
                p.h = REPOS["hanches"] + (m[:3, 3] - r[:3, 3]) * JAMBES
        return p


class Pose:
    """Une pose : rotation de chaque os depuis le repos (dans le monde), et place des hanches."""

    def __init__(self):
        self.d = {b: np.eye(3) for b in OS[:20]}
        self.h = REPOS["hanches"].copy()
        self.objets = {}  # objet_d, objet_g, corde, cape : (rotation, position du point de repos)

    def copie(self):
        p = Pose()
        p.d = {b: m.copy() for b, m in self.d.items()}
        p.h = self.h.copy()
        p.objets = dict(self.objets)
        return p

    def points(self):
        """Position de chaque articulation."""
        q = {"hanches": self.h}
        for b in OS[1:20]:
            a = PARENT[b]
            q[b] = q[a] + self.d[a] @ (REPOS[b] - REPOS[a])
        return q

    def tourner(self, os, axe, degres):
        """Tourne un os et tout ce qu'il porte."""
        r = tourner(axe, np.radians(degres))
        for b in OS[:20]:
            a = b
            while a and a != os:
                a = PARENT[a]
            if a:
                self.d[b] = r @ self.d[b]
        return self

    def vers(self, autre, t):
        """Mélange avec une autre pose."""
        p = self.copie()
        for b in OS[:20]:
            p.d[b] = melanger(self.d[b], autre.d[b], t)
        p.h = self.h * (1 - t) + autre.h * t
        for o in set(self.objets) | set(autre.objets):
            ra, pa = self.objet(o)
            rb, pb = autre.objet(o)
            # Un objet caché est réduit à rien : on garde son échelle à part.
            ea, eb = np.cbrt(abs(np.linalg.det(ra))), np.cbrt(abs(np.linalg.det(rb)))
            p.objets[o] = (melanger(ra / ea, rb / eb, t) * (ea * (1 - t) + eb * t), pa * (1 - t) + pb * t)
        return p

    def objet(self, o):
        """Rotation et position d'un objet tenu : par défaut, il suit la main."""
        if o in self.objets:
            return self.objets[o]
        q = self.points()
        if o == "cape":
            return self.d["dos3"], q["dos3"] + self.d["dos3"] @ (REPOS["cape"] - REPOS["dos3"])
        if o == "corde":
            r, p = self.objet("objet_g")
            return r, p + r @ (REPOS["corde"] - REPOS["objet_g"])
        m = "main_" + o[-1]
        return self.d[m], q[m] + self.d[m] @ (REPOS[o] - REPOS[m])

    def bras(self, cote, poignet, coude_vers):
        """Place le poignet, coude tourné vers une direction (cinématique inverse à deux os)."""
        b, a, m = "bras_" + cote, "avant_" + cote, "main_" + cote
        o = self.points()[b]
        l1, l2 = np.linalg.norm(REPOS[a] - REPOS[b]), np.linalg.norm(REPOS[m] - REPOS[a])
        d = np.array(poignet, float) - o
        n = np.clip(np.linalg.norm(d), abs(l1 - l2) + 0.02, (l1 + l2) * 0.998)
        d = d / (np.linalg.norm(d) + 1e-9)
        pole = np.array(coude_vers, float)
        pole = pole - d * pole.dot(d)
        pole /= np.linalg.norm(pole) + 1e-9
        x = (l1 * l1 - l2 * l2 + n * n) / (2 * n)
        coude = o + d * x + pole * np.sqrt(max(0.0, l1 * l1 - x * x))
        fin = o + d * n
        # Axe du pli : vertical au repos, perpendiculaire au plan du bras une fois plié.
        s = -1 if cote == "g" else 1
        pli = np.cross(coude - o, fin - coude)
        if np.linalg.norm(pli) < 1e-4:
            pli = np.cross(d, -pole)
        pli /= np.linalg.norm(pli)
        for os, u, v in ((b, o, coude), (a, coude, fin)):
            e = (v - u) / np.linalg.norm(v - u)
            e0 = v3(-s, 0, 0)
            r0 = np.stack([e0, v3(0, s, 0), np.cross(e0, v3(0, s, 0))], 1)
            r1 = np.stack([e, pli, np.cross(e, pli)], 1)
            self.d[os] = r1 @ r0.T
        self.d[m] = self.d[a].copy()
        return self

    def poing(self, cote, point, axe, coude_vers):
        """Referme le poing sur un manche : passe par "point", pouce vers "axe"."""
        s = -1 if cote == "d" else 1
        axe = np.array(axe, float) / np.linalg.norm(axe)
        ecart = REPOS["objet_" + cote] - REPOS["main_" + cote]
        poignet = np.array(point, float)
        for _ in range(4):
            self.bras(cote, poignet, coude_vers)
            f = self.d["avant_" + cote] @ v3(s, 0, 0)
            f = f - axe * f.dot(axe)
            f /= np.linalg.norm(f) + 1e-9
            r0 = np.stack([v3(s, 0, 0), v3(0, 0, 1), np.cross(v3(s, 0, 0), v3(0, 0, 1))], 1)
            r = np.stack([f, axe, np.cross(f, axe)], 1) @ r0.T
            poignet = np.array(point, float) - r @ ecart
        self.d["main_" + cote] = r
        return self

    def tenir(self, objet, point, axe, haut):
        """Place un objet : son axe z suit "axe", son axe y va vers "haut"."""
        z = np.array(axe, float) / np.linalg.norm(axe)
        y = np.array(haut, float) - z * np.dot(haut, z)
        y /= np.linalg.norm(y)
        self.objets[objet] = (np.stack([np.cross(y, z), y, z], 1), np.array(point, float))
        return self

    def matrices(self):
        """Matrices 3x4 de tous les os, du repos vers la pose, à la taille du jeu."""
        q = self.points()
        out = []
        for b in OS:
            r, p = (self.d[b], q[b]) if b in self.d else self.objet(b)
            out.append(np.concatenate([r, ((p - r @ REPOS[b]) * TAILLE)[:, None]], 1))
        return np.array(out)


# --- Retouches ---------------------------------------------------------------------------------


def cape(p, elan, t, tours=1, couche=False):
    """Pan de cape qui pend d'aplomb quand on se penche, se soulève avec l'élan et ondule."""
    r, q = p.d["dos3"], p.points()["dos3"]
    angle = np.radians(10 + 45 * elan + 6 * np.sin(2 * np.pi * (t * tours + 0.2)) * (0.4 + elan))
    if couche:
        m = tourner("x", angle) @ r
    else:
        avant = r @ v3(0, 0, 1)
        lacet = tourner("y", np.arctan2(avant[0], avant[2]))
        m = lacet @ tourner("x", angle)
    p.objets["cape"] = (m, q + r @ (REPOS["cape"] - REPOS["dos3"]))


def bouclier(p, avance=0.36):
    """Bras gauche replié, bouclier devant l'épaule."""
    q, d = p.points(), p.d["dos3"]
    c = q["dos3"] + d @ v3(0.27, -0.08, avance)
    p.bras("g", c + v3(0.02, -0.02, -0.07), (0.7, -0.6, -0.3))
    # Dans le modèle, le bouclier regarde vers y et sa pointe va vers -z.
    y = d @ v3(0.42, 0.1, 0.9)
    y /= np.linalg.norm(y)
    z = v3(0, 1, 0) - y * y[1]
    z /= np.linalg.norm(z)
    p.objets["objet_g"] = (np.stack([np.cross(y, z), y, z], 1), c)


def arme_levee(p, balance=0.0):
    """Bras droit plié, arme dressée, prête à frapper."""
    q, d = p.points(), p.d["dos3"]
    pt = q["dos3"] + d @ v3(-0.33, -0.06, 0.20) + v3(0, 0.03 * balance, 0.04 * balance)
    p.poing("d", pt, d @ tourner("x", np.radians(14 + 10 * balance)) @ v3(-0.12, 1, 0.05), (-0.8, -0.8, -0.4))


def arme_epaule(p, balance=0.0):
    """Arme lourde posée sur l'épaule droite."""
    q, d = p.points(), p.d["dos3"]
    pt = q["dos3"] + d @ v3(-0.24, -0.10, 0.25) + v3(0, 0.015 * balance, 0)
    p.poing("d", pt, d @ v3(-0.10, 0.80, -0.62), (-0.9, -0.7, 0.1))


def baton(p, t):
    """Marche avec un bâton planté à chaque pas."""
    s = np.sin(2 * np.pi * (t + 0.12))
    pt = v3(-0.36, 1.12 + 0.05 * max(0.0, -s), 0.30 + 0.10 * s)
    p.poing("d", pt, (0.02, 1, -0.10 * s), (-0.8, -0.5, -0.5))
    p.tenir("objet_d", pt, (0.02, 1, -0.10 * s), (0, 0, 1))


def allonge(p, f=1.45):
    """Grandes enjambées : on ouvre les jambes sans décoller les pieds du sol."""
    bas = min(p.points()["pied_g"][1], p.points()["pied_d"][1])
    for c in "gd":
        cuisse, jambe = p.d["cuisse_" + c], p.d["jambe_" + c]
        genou = cuisse.T @ jambe
        p.d["cuisse_" + c] = melanger(np.eye(3), cuisse, f)
        p.d["jambe_" + c] = p.d["cuisse_" + c] @ melanger(np.eye(3), genou, 1.12)
    p.h = p.h + v3(0, bas - min(p.points()["pied_g"][1], p.points()["pied_d"][1]), 0)


def penche(p, degres):
    for b in ("dos1", "dos2"):
        p.tourner(b, "x", degres / 2)


# --- Catalogue des gestes --------------------------------------------------------------------------


class Atelier:
    def __init__(self, ual1, ual2):
        self.b1, self.b2 = Bibliotheque(ual1, 2), Bibliotheque(ual2, 3)
        self.lignes, self.clips = [], {}

    def geste(self, nom, images, duree, boucle, pose):
        """pose(t) -> Pose, t de 0 à 1. Une image de plus à la fin évite de déborder sur le geste suivant."""
        debut = len(self.lignes)
        for k in range(images + 1):
            t = k / images
            self.lignes.append(pose(t % 1.0 if boucle else t).matrices())
        self.clips[nom] = {"ligne": debut, "images": images, "duree": round(float(duree), 4), "boucle": boucle, "vitesse": 0.0}

    def capture(self, nom, source, images, boucle=True, duree=None, retouche=None, debut=0.0, fin=None, marche=False):
        """Geste tiré de la bibliothèque, éventuellement retouché par retouche(pose, t)."""
        b = self.b1 if source in self.b1.clips else self.b2
        fin = b.duree(source) if fin is None else fin

        def pose(t):
            p = b.pose(source, debut + (fin - debut) * t)
            if retouche:
                retouche(p, t)
            return p
        d = duree or (fin - debut)
        self.geste(nom, images, d, boucle, pose)
        if marche:
            self.clips[nom]["vitesse"] = round(self._foulee([pose(k / 40) for k in range(40)], d), 4)

    @staticmethod
    def _foulee(poses, duree):
        """Vitesse naturelle d'une marche : celle du bout du pied posé, qui recule sous le corps."""
        dt, v = duree / len(poses), []
        for pied in ("pied_g", "pied_d"):
            bouts = [p.points()[pied] + p.d[pied] @ v3(0, -0.08, 0.15) for p in poses]
            bas = min(b[1] for b in bouts) + 0.03
            for a, b in zip(bouts, bouts[1:] + bouts[:1]):
                if a[1] < bas and b[1] < bas and a[2] > b[2]:
                    v.append((a[2] - b[2]) / dt)
        return float(np.median(v)) * TAILLE if v else 0.0


def tout(a):
    # -- Vie quotidienne --
    a.capture("repos", "Idle_Loop", 20)
    a.capture("parle", "Idle_Talking_Loop", 30)
    a.capture("bras_croises", "Idle_FoldArms_Loop", 16)

    def flane(p, t):
        allonge(p, 1.3)
        cape(p, 0.15, t, 2)

    a.capture("marche", "Walk_Loop", 24, marche=True, retouche=flane)
    a.capture("fuite", "Jog_Fwd_Loop", 20, marche=True)
    a.capture("porte", "Walk_Carry_Loop", 30, marche=True)
    a.capture("moisson", "Farm_Harvest", 36)
    a.capture("arrose", "Farm_Watering", 36)
    a.capture("hache", "TreeChopping_Loop", 24)
    a.capture("assis", "Sitting_Idle_Loop", 16)
    a.capture("assis_parle", "Sitting_Talking_Loop", 28)
    a.capture("danse", "Dance_Loop", 24)
    a.capture("travaille", "Fixing_Kneeling", 40)

    # -- Armée des Ténèbres --
    def coureur(p, t):
        penche(p, 6)
        cape(p, 0.75, t, 2)

    def pillard(p, t):
        penche(p, 8)
        arme_levee(p, np.sin(4 * np.pi * t))
        cape(p, 0.6, t, 2)

    def au_pas(p, t):
        allonge(p, 1.75)
        au_bouclier(p, t)

    def au_bouclier(p, t):
        bouclier(p)
        arme_levee(p, np.sin(4 * np.pi * t) * 0.7)
        cape(p, 0.35, t, 2)

    def a_l_epaule(p, t):
        allonge(p, 1.65)
        arme_epaule(p, np.sin(4 * np.pi * t))
        cape(p, 0.25, t, 2)

    def au_baton(p, t):
        allonge(p)
        penche(p, 5)
        baton(p, t)
        cape(p, 0.2, t, 2)

    def flotte(p, t):
        # Le spectre glisse : jambes pendantes, bras tendus vers les vivants.
        s = np.sin(2 * np.pi * t)
        for b in ("cuisse_g", "cuisse_d", "jambe_g", "jambe_d", "pied_g", "pied_d"):
            p.d[b] = tourner("x", np.radians(18 + 6 * s))
        penche(p, 14)
        q = p.points()["dos3"]
        p.bras("g", q + v3(0.20, -0.10 + 0.03 * s, 0.50), (0.7, -0.6, -0.2))
        p.bras("d", q + v3(-0.20, -0.06 - 0.03 * s, 0.50), (-0.7, -0.6, -0.2))
        p.h = p.h + v3(0, 0.16 + 0.05 * s, 0)
        cape(p, 0.7, t)

    a.capture("course", "Sprint_Loop", 18, marche=True, retouche=coureur)
    a.capture("charge", "Jog_Fwd_Loop", 20, marche=True, retouche=pillard)
    a.capture("trot_bouclier", "Jog_Fwd_Loop", 20, marche=True, retouche=au_bouclier)
    a.capture("marche_bouclier", "Walk_Loop", 24, marche=True, retouche=au_pas)
    a.capture("marche_epaule", "Walk_Loop", 24, marche=True, retouche=a_l_epaule)
    a.capture("marche_baton", "Walk_Formal_Loop", 24, marche=True, retouche=au_baton)
    a.capture("pousse", "Push_Loop", 36, marche=True)
    a.capture("flotte", "Idle_Loop", 24, duree=1.8, retouche=flotte)
    a.capture("mort", "Death01", 26, boucle=False, duree=1.05, fin=2.3, retouche=lambda p, t: cape(p, 0.0, t, couche=True))

    # -- Tours --
    pique(a)
    arc(a)
    servants(a)


def monstres(a):
    """Monstres, généraux et boss : démarches raides, titubantes ou rampantes, vol, incantations."""
    def epouvantail(p, t):
        # Bras cloués à sa croix, il avance en se dandinant.
        s = np.sin(2 * np.pi * t)
        allonge(p, 1.2)
        for b in ("bras_g", "avant_g", "main_g", "bras_d", "avant_d", "main_d", "epaule_g", "epaule_d"):
            p.d[b] = tourner("z", np.radians(7 * s))
        for b in ("dos1", "dos2", "dos3", "cou"):
            p.d[b] = tourner("z", np.radians(7 * s))
        p.d["tete"] = tourner("z", np.radians(16 * s)) @ tourner("x", np.radians(10))
        cape(p, 0.2, t, 2)

    def lourd(p, t):
        # Statue : pas pesant, mains jointes sur la garde de l'épée.
        allonge(p, 1.5)
        q, d = p.points()["dos3"], p.d["dos3"]
        pt = q + d @ v3(0.0, -0.16, 0.30)
        p.poing("d", pt, (0.0, 1, 0.12), (-0.9, -0.4, 0))
        p.poing("g", pt - v3(0, 0.09, 0.01), (0.0, 1, 0.12), (0.9, -0.4, 0))
        p.tenir("objet_d", pt, (0.0, 1, 0.12), (0, 0, 1))

    def tambour(p, t):
        # Une baguette frappe pendant que l'autre remonte.
        allonge(p, 1.3)
        q, d = p.points()["dos3"], p.d["dos3"]
        for c, s, ph in (("d", -1, 0.0), ("g", 1, 0.5)):
            h = max(0.0, np.sin(2 * np.pi * (2 * t + ph))) ** 0.7
            pt = q + d @ v3(0.22 * s, -0.24 + 0.17 * h, 0.27)
            p.poing(c, pt, (-0.35 * s, -0.55 + 1.2 * h, 0.75), (0.9 * s, -0.5, -0.2))
        cape(p, 0.3, t, 2)

    def titube(p, t):
        # Mort-vivant pesant : le corps ballotte, mais la face regarde la route.
        penche(p, -20)
        p.tourner("cou", "x", -22)
        p.tourner("tete", "x", -14)
        cape(p, 0.15, t)

    def goule(p, t):
        # Voûtée, griffes en avant, presque à quatre pattes.
        s = np.sin(2 * np.pi * t)
        penche(p, 62)
        p.tourner("dos3", "x", 12)
        p.tourner("cou", "x", -46)
        p.h = p.h + v3(0, -0.10 + 0.02 * np.sin(4 * np.pi * t), -0.10)
        for c in "gd":
            p.d["cuisse_" + c] = tourner("x", np.radians(-24)) @ p.d["cuisse_" + c]
            p.d["jambe_" + c] = tourner("x", np.radians(14)) @ p.d["jambe_" + c]
        bas = min(p.points()["pied_g"][1], p.points()["pied_d"][1])
        p.h = p.h - v3(0, bas - REPOS["pied_g"][1], 0) * 0.8
        q = p.points()["dos3"]
        p.bras("d", q + v3(-0.24, -0.42 + 0.12 * max(0, s), 0.28 + 0.24 * s), (-0.8, 0.4, -0.5))
        p.bras("g", q + v3(0.24, -0.42 + 0.12 * max(0, -s), 0.28 - 0.24 * s), (0.8, 0.4, -0.5))
        cape(p, 0.4, t, 2)

    def vole(p, t):
        # Gargouille : jambes pendantes, serres en avant ; les ailes suivent les os « objets ».
        s = np.sin(2 * np.pi * t)
        for b in ("cuisse_g", "cuisse_d"):
            p.d[b] = tourner("x", np.radians(-22 + 8 * s))
        for b in ("jambe_g", "jambe_d", "pied_g", "pied_d"):
            p.d[b] = tourner("x", np.radians(48 + 6 * s))
        penche(p, 26)
        p.tourner("cou", "x", -18)
        p.h = p.h + v3(0, 0.10 - 0.09 * s, 0)
        q, d = p.points()["dos3"], p.d["dos3"]
        p.bras("g", q + v3(0.20, -0.22, 0.36), (0.8, -0.4, -0.3))
        p.bras("d", q + v3(-0.20, -0.22, 0.36), (-0.8, -0.4, -0.3))
        for c, cote in (("g", 1), ("d", -1)):
            # Coup d'aile : descente vive, remontée plus lente.
            bat = np.sin(2 * np.pi * t + 0.45 * np.sin(2 * np.pi * t))
            r = d @ tourner("z", np.radians(cote * (14 + 40 * bat))) @ tourner("y", np.radians(cote * 10))
            p.objets["objet_" + c] = (r, q + d @ v3(0.07 * cote, 0.06, -0.12))
        p.objets["corde"] = (tourner("x", np.radians(24 + 14 * s)), p.h + v3(0, -0.02, -0.10))

    def charge_lourde(p, t):
        # Courbé sous son fardeau, une main à chaque épaule pour le retenir.
        allonge(p, 1.35)
        penche(p, 24)
        p.tourner("cou", "x", -18)
        q, d = p.points()["dos3"], p.d["dos3"]
        p.bras("d", q + d @ v3(-0.20, 0.12, 0.20), (-0.7, -0.7, 0.3))
        p.bras("g", q + d @ v3(0.20, 0.12, 0.20), (0.7, -0.7, 0.3))

    def encensoir(p, t):
        # L'encensoir se balance au bout de sa chaîne ; un livre ouvert dans l'autre main.
        allonge(p, 1.4)
        q, d = p.points()["dos3"], p.d["dos3"]
        pt = q + d @ v3(-0.30, -0.02, 0.34)
        p.poing("d", pt, (0, 1, 0), (-0.9, -0.5, -0.1))
        balance = np.radians(26 * np.sin(2 * np.pi * t))
        p.tenir("objet_d", pt, (0, np.cos(balance), np.sin(balance)), (0, -np.sin(balance), np.cos(balance)))
        p.bras("g", q + d @ v3(0.17, -0.16, 0.30), (0.8, -0.6, -0.1))
        cape(p, 0.2, t, 2)

    def feu(p, t):
        # Le feu follet n'a qu'une flamme : elle ondule du bas vers le haut.
        for k, b in enumerate(("hanches", "dos1", "dos2", "dos3", "cou", "tete")):
            a_ = 2 * np.pi * (t - 0.11 * k)
            p.d[b] = tourner("z", np.radians(4 + 3 * k) * np.sin(a_)) @ tourner("x", np.radians(9 * np.cos(a_)))
        p.h = REPOS["hanches"] + v3(0.02 * np.sin(2 * np.pi * t), 0.05 * np.sin(2 * np.pi * t), 0)

    def incante(p, t):
        # Un chef use de son pouvoir : l'arme se lève au ciel, puis s'abat.
        k = doux(t / 0.30) * (1 - doux((t - 0.62) / 0.38))
        repos = p.copie()
        q = p.points()["dos3"]
        p.tourner("dos2", "x", -10)
        p.tourner("tete", "x", -12)
        p.poing("d", q + v3(-0.20, 0.44, 0.10), (0.05, 1, 0.12), (-0.9, 0.2, -0.2))
        p.bras("g", q + v3(0.40, 0.16, 0.22), (0.6, -0.8, -0.1))
        arme_epaule(repos)
        r = repos.vers(p, k)
        p.d, p.h = r.d, r.h
        cape(p, 0.25 + 0.5 * k, t)

    def sonne(p, t):
        # Le héraut embouche son cor.
        k = doux(t / 0.25) * (1 - doux((t - 0.75) / 0.25))
        repos = p.copie()
        p.tourner("dos2", "x", -8 * k)
        tete_ = p.points()["tete"]
        p.poing("d", tete_ + v3(-0.10, 0.02, 0.34), (0.30, -0.25, -0.9), (-0.9, -0.5, 0))
        p.bras("g", tete_ + v3(0.10, -0.10, 0.36), (0.8, -0.7, 0))
        baton(repos, 0.0)
        repos.objets.pop("objet_d", None)
        r = repos.vers(p, k)
        p.d, p.h = r.d, r.h
        cape(p, 0.3, t)

    def releve(p, t):
        cape(p, 0.0, t, couche=True)

    a.capture("raide", "Walk_Formal_Loop", 24, marche=True, retouche=epouvantail)
    a.capture("pas_lourd", "Walk_Loop", 24, marche=True, retouche=lourd)
    a.capture("tambourine", "Walk_Formal_Loop", 24, marche=True, retouche=tambour)
    a.capture("titube", "Zombie_Walk_Fwd_Loop", 30, marche=True, retouche=titube)
    a.capture("rampe", "Jog_Fwd_Loop", 20, marche=True, retouche=goule)
    a.capture("vole", "Idle_Loop", 20, duree=0.80, retouche=vole)
    a.capture("marche_charge", "Walk_Loop", 24, marche=True, retouche=charge_lourde)
    a.capture("marche_encensoir", "Walk_Formal_Loop", 24, marche=True, retouche=encensoir)
    a.capture("danse_feu", "Idle_Loop", 20, duree=1.1, retouche=feu)
    a.capture("incante", "Idle_Loop", 24, boucle=False, duree=0.95, retouche=incante)
    a.capture("sonne", "Idle_Loop", 24, boucle=False, duree=1.3, retouche=sonne)
    a.capture("releve", "Death01", 24, boucle=False, duree=0.8, debut=2.3, fin=0.0, retouche=releve)


def servants(a):
    """Gestes de ceux qui font tourner les tours : alchimiste, artilleur, servant d'engin, garde."""
    def garde(p, t):
        # Hallebarde ou étendard tenu droit.
        pt = v3(-0.36, 1.16, 0.12 + 0.005 * np.sin(2 * np.pi * t))
        p.poing("d", pt, (0.0, 1, 0.0), (-0.9, -0.5, -0.3))
        p.tenir("objet_d", pt, (0, 1, 0), (0, 0, 1))

    def touille(p, t):
        # L'alchimiste remue son chaudron, penché dessus.
        an = 2 * np.pi * t
        penche(p, 16)
        pt = v3(-0.10 + 0.13 * np.cos(an), 1.02, 0.42 + 0.10 * np.sin(an))
        axe = pt - v3(-0.02 - 0.10 * np.cos(an), 0.35, 0.62 - 0.10 * np.sin(an))
        p.poing("d", pt, axe, (-0.9, -0.3, -0.2))
        p.poing("g", pt - axe / np.linalg.norm(axe) * 0.20, axe, (0.9, -0.3, -0.2))
        p.tenir("objet_d", pt, axe, (0, 0, 1))

    def meche(p, t):
        # L'artilleur approche sa mèche de la lumière du canon.
        penche(p, 10)
        pt = p.points()["dos3"] + v3(-0.18, -0.20, 0.42 + 0.01 * np.sin(2 * np.pi * t))
        p.poing("d", pt, (0.25, 0.25, 0.9), (-0.8, -0.6, -0.2))
        p.tenir("objet_d", pt, (0.25, 0.25, 0.9), (0, 1, 0))

    def treuil(p, t):
        # Servant d'engin : il hale la corde vers le bas, main après main.
        s = np.sin(2 * np.pi * t)
        penche(p, 12 + 8 * s)
        q = p.points()["dos3"]
        p.poing("d", q + v3(-0.10, 0.02 - 0.16 * s, 0.40), (0, 1, 0.2), (-0.9, -0.5, 0))
        p.poing("g", q + v3(0.10, 0.02 + 0.16 * s, 0.40), (0, 1, 0.2), (0.9, -0.5, 0))

    a.capture("lancer", "OverhandThrow", 24, boucle=False, duree=0.9, debut=0.42, fin=1.33)
    a.capture("garde", "Idle_Loop", 20, retouche=garde)
    a.capture("touille", "Idle_Loop", 24, duree=2.4, retouche=touille)
    a.capture("meche", "Idle_Loop", 20, retouche=meche)
    a.capture("treuil", "Idle_Loop", 24, duree=1.3, retouche=treuil)


def pique(a):
    """Piquiers : pique dressée au repos, abaissée pour l'estoc."""
    def tenue(p, main, axe, coudes=((-0.8, -0.6, -0.3), (0.8, -0.5, -0.2)), ecart=0.42, glisse=0.0):
        """Deux mains sur la hampe. glisse : la pique coulisse vers l'avant dans les poings."""
        axe = np.array(axe, float) / np.linalg.norm(axe)
        main = np.array(main, float)
        p.poing("d", main, axe, coudes[0])
        p.poing("g", main + axe * ecart, axe, coudes[1])
        return p.tenir("objet_d", main + axe * glisse, axe, (0, 0, 1) if abs(axe[1]) > 0.7 else (0, 1, 0))

    def repos(t):
        p = a.b1.pose("Idle_Loop", t * a.b1.duree("Idle_Loop"))
        return tenue(p, v3(-0.20, 0.95, 0.24), v3(0.06, 1, 0.10 + 0.008 * np.sin(2 * np.pi * t)), ecart=0.36)

    def fente(k):
        """k = 0 : pique basse ramenée ; k = 1 : fente avant, pique tendue."""
        p = a.b1.pose("Idle_Loop", 0.0)
        # Jambe gauche devant, droite derrière.
        for b, ang in (("cuisse_g", -34 - 22 * k), ("jambe_g", 16 + 34 * k), ("pied_g", 0), ("cuisse_d", 20 + 16 * k),
                       ("jambe_d", 34 - 12 * k), ("pied_d", 22 + 18 * k)):
            p.d[b] = tourner("x", np.radians(ang))
        p.h = REPOS["hanches"] + v3(0, -0.07 - 0.13 * k, 0.04 + 0.26 * k)
        for b, ang in (("hanches", 0), ("dos1", 5), ("dos2", 9), ("dos3", 12), ("cou", 4), ("tete", 4)):
            lacet = 0 if b in ("cou", "tete") else -34 + 12 * k
            p.d[b] = tourner("y", np.radians(lacet)) @ tourner("x", np.radians(ang * (0.6 + k)))
        q = p.points()["dos3"]
        return tenue(p, v3(-0.10 + 0.05 * k, q[1] - 0.24, q[2] - 0.12 + 0.24 * k), v3(0.02, -0.05, 1),
                     ((-0.7, -0.4, -0.8), (0.6, -0.9, 0)), 0.34 - 0.06 * k, 0.05 + 0.40 * k)

    debut, bas, haut = repos(0.0), fente(0.0), fente(1.0)

    def estoc(t):
        # Dès les premières images la pique s'abaisse : le coup porte au moment du tir.
        if t < 0.22:
            return debut.vers(bas, 0.55 + 0.45 * doux(t / 0.10)).vers(haut, doux((t - 0.05) / 0.17))
        if t < 0.40:
            return haut
        if t < 0.65:
            return haut.vers(bas, doux((t - 0.40) / 0.25))
        return bas.vers(debut, doux((t - 0.65) / 0.35))

    a.geste("pique_repos", 16, 2.6, True, repos)
    a.geste("pique_estoc", 26, 0.85, False, estoc)


def arc(a):
    """Archers : arc baissé au repos, tir (la flèche part à la première image), visée."""
    def base(t, tourne):
        p = a.b1.pose("Idle_Loop", (t % 1.0) * a.b1.duree("Idle_Loop"))
        # De profil : l'épaule gauche vers la cible, le regard droit devant.
        p.tourner("hanches", "y", -58 * tourne)
        p.tourner("cou", "y", 52 * tourne)
        return p

    def tendu(k, t=0.0):
        """k = 0 : corde au repos ; 1 : corde à la joue. L'arc est déjà pointé vers la cible."""
        p = base(t, 1.0)
        ep = p.points()["bras_g"]
        prise = ep + v3(-ep[0] * 0.75, 0.02, 0.52)
        vise = v3(0, -0.10, 1.0) / np.linalg.norm(v3(0, -0.10, 1.0))
        haut = v3(0.10, 1, 0.10)
        p.poing("g", prise, haut, (0.8, -0.7, 0))
        # Dans le modèle, la flèche file vers +x (loin du corps) et les branches suivent z.
        z = haut - vise * haut.dot(vise)
        z /= np.linalg.norm(z)
        r = np.stack([vise, np.cross(z, vise), z], 1)
        p.objets["objet_g"] = (r, prise)
        joue = prise - vise * (0.16 + 0.40 * k)
        p.objets["corde"] = (r, joue)
        p.poing("d", joue + v3(-0.02, 0.0, 0), haut, (-0.7, 0.25, -0.9))
        return p

    def sans_fleche(p):
        r, c = p.objet("corde")
        p.objets["corde"] = (r * 1e-3, c)
        return p

    def baisse(t):
        """Repos : l'arc pend au bout du bras gauche."""
        p = base(t, 0.25)
        q = p.points()["bras_g"]
        p.poing("g", q + v3(0.10, -0.46, 0.16), v3(0.12, 0.55, 0.82), (0.7, -0.2, -0.6))
        return sans_fleche(p)

    def carquois():
        """La main droite va chercher une flèche dans le dos."""
        p = tendu(0.0)
        q = p.points()["bras_d"]
        p.poing("d", q + v3(-0.02, 0.26, -0.16), (0.2, 0.9, -0.3), (-0.8, 0.5, 0.4))
        return sans_fleche(p)

    plein, vide, prend = tendu(1.0), tendu(0.0), carquois()

    def tir(t):
        if t < 0.18:
            # La corde claque ; la main droite reste en arrière.
            p = plein.copie()
            p.objets["corde"] = vide.objet("corde")
            return sans_fleche(p)
        if t < 0.42:
            p = plein.vers(prend, doux((t - 0.18) / 0.24))
            p.objets["corde"] = vide.objet("corde")
            return sans_fleche(p)
        if t < 0.66:
            p = prend.vers(vide, doux((t - 0.42) / 0.24))
            p.objets["corde"] = vide.objet("corde")
            return sans_fleche(p) if t < 0.60 else p
        return vide.vers(plein, doux((t - 0.66) / 0.34))

    a.geste("arc_repos", 16, 2.6, True, baisse)
    a.geste("arc_vise", 12, 2.0, True, lambda t: tendu(1.0, t))
    a.geste("arc_tir", 34, 0.95, False, tir)


def main():
    u1 = next(Path(sys.argv[1]).rglob("AnimationLibrary_Godot_Standard.glb"))
    u2 = next(Path(sys.argv[2]).rglob("UAL2_Standard.glb"))
    sortie = Path(sys.argv[3])
    sortie.mkdir(parents=True, exist_ok=True)
    a = Atelier(u1, u2)
    tout(a)
    monstres(a)
    # Les bêtes ont leur propre squelette, dans la même texture.
    import betes
    betes.tout(a)
    m = np.array(a.lignes, np.float32)
    m.reshape(len(m), -1, 4).astype("<f4").tofile(sortie / "gestes.bin")
    infos = {"largeur": len(OS) * 3, "hauteur": len(m), "gestes": a.clips}
    (sortie / "gestes.json").write_text(json.dumps(infos, ensure_ascii=False, indent=1))
    print(m.shape, f"{m.nbytes / 1024:.0f} Ko")
    for n, c in a.clips.items():
        print(f"{n:16s} {c}")


if __name__ == "__main__":
    main()
