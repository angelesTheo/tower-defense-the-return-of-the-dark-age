# The Return of the Dark Age

Jeu tower defense original sur le thème du Moyen Âge, développé avec **Godot 4** (GDScript).
Les armées du Seigneur des Ténèbres marchent sur votre château : construisez des tours
le long du chemin et repoussez-les au fil d'une campagne de **3 chapitres et 30 niveaux**,
chacun avec son histoire, sa carte, ses vagues et sa musique.

![Capture d'écran](docs/capture.png)

## Lancer le jeu

1. Installer [Godot 4.7](https://godotengine.org/download) ou plus récent (version standard, pas .NET).
2. Ouvrir Godot, cliquer sur **Importer** et choisir le fichier `project.godot` de ce dossier.
3. Appuyer sur **F5** (ou le bouton ▶) pour jouer.

## Comment jouer

La page d'accueil propose **Jouer** (carte de la campagne), **Tutoriel** (8 étapes guidées : choisir, poser et améliorer une tour,
lancer une vague…) et le réglage du volume, mémorisé d'une partie à l'autre.

| Action | Souris | Clavier |
| --- | --- | --- |
| Choisir une tour à construire | bouton du panneau de droite | `1`, `2`, `3`, `4` |
| Poser la tour | clic gauche sur une case d'herbe libre | |
| Poser plusieurs tours d'affilée | `Maj` + clic gauche | |
| Sélectionner une tour | clic gauche sur la tour | |
| Améliorer / vendre la tour sélectionnée | boutons du panneau | `U` / `Suppr` |
| Annuler | clic droit | `Échap` |
| Pause : reprendre, recommencer, carte des niveaux, menu principal | bouton « Pause » | `Échap` ou `P` |
| Lancer la vague suivante | bouton « Lancer la vague » | `Espace` |
| Vitesse x1 / x2 / x3 | bouton en bas du panneau | |
| Régler le volume de la musique et des bruitages | curseurs « Musique » et « Effets » (accueil et panneau) | |
| Couper / remettre le son | | `M` |

Les vagues partent aussi toutes seules : 30 s de préparation avant la première, puis 20 s entre deux
vagues, avec un décompte à l'écran pendant les 5 dernières secondes (arrêté pendant le tutoriel).

### Campagne

| Chapitre | Lieu | Ambiance |
| --- | --- | --- |
| 1 | La Forêt de Brumeval | forêt verte, ciel clair |
| 2 | Les Marches d'Automne | feuillages roux, lumière dorée |
| 3 | Les Terres de Cendre | arbres morts, ciel violet |

Chaque chapitre compte 10 niveaux et se conclut par un boss (Malgrave le nécromancien, puis le
Seigneur des Ténèbres). Un court récit précède chaque niveau, et une introduction et une conclusion
encadrent chaque chapitre. Un niveau s'ouvre quand le précédent est gagné ; la progression est
sauvegardée (`user://progression.cfg`). Après une victoire : **Niveau suivant**, **Rejouer** ou
**Carte des niveaux**.

### Level design

Les 30 cartes sont dessinées à la main (`LAYOUTS` dans `scripts/levels.gd`), en s'inspirant des
principes des grands tower defense (Kingdom Rush, Bloons TD, Defense Grid, Fieldrunners) :

- **une idée nouvelle par niveau** : long serpentin pour apprendre, puis rivière et pont, entrée
  par le nord, boucle qui se croise, château dans un coin, deux entrées qui se rejoignent,
  chemin qui se sépare puis se reforme, voies qui se croisent, trois entrées, spirale, lac noir…
- **des carrefours stratégiques** : les virages en épingle et les points de jonction sont les
  meilleurs emplacements, une tour bien placée y couvre plusieurs passages ;
- **une difficulté qui vient de la forme** : le chapitre 1 offre de longs chemins uniques, le
  chapitre 2 ajoute des fourches et des fusions, le chapitre 3 des chemins courts et plusieurs
  entrées qu'il faut défendre en même temps ;
- **des respirations** : après un niveau difficile vient souvent une carte plus simple ;
- **la longueur et le nombre de chemins règlent les vagues** : un chemin court ou une carte à
  plusieurs entrées reçoit moins d'ennemis par voie, pour rester jouable.

Chaque carte a aussi **son propre décor**, lié à son récit : moulin à vent dont les ailes tournent,
village, champs, verger, abbaye, cimetière, foire, forge, ruines, engins de siège, cristaux,
obsidienne… Le château s'oriente toujours face à l'arrivée du chemin, et le camp ennemi se place
à l'entrée principale.

Les outils de conception sont dans `tools/level_design/` : `maps.py` (tracés), `check.py`
(vérifie chaque carte et l'affiche en ASCII) et `gen.py` (place le décor et écrit le bloc
`LAYOUTS` à recopier dans `levels.gd`). À lancer depuis ce dossier : `python3 gen.py`.

Chaque ennemi tué rapporte de l'or, et chaque vague repoussée donne un bonus.
Un ennemi qui atteint le château coûte des vies (davantage pour les béliers et le boss).
La revente rend 70 % de l'or investi dans la tour.

### Tours (3 niveaux chacune)

On commence avec les seuls piquiers ; chaque nouvelle tour arrive avec l'ennemi qui la rend
nécessaire. Le récit du niveau l'annonce, une fiche l'explique avant la première vague, et son
bouton est encadré d'or dans le panneau. Seul le niveau joué compte : rejouer le niveau 2 se
fait toujours avec les seuls piquiers (sauf en mode admin).

- **Piquiers** (90 or, dès le niveau 1) : courte portée, frappent tous les ennemis proches et les ralentissent.
- **Tour d'archers** (70 or, niveau 3, avec les éclaireurs rapides) : tirs rapides à longue portée, faible contre les armures.
- **Catapulte** (125 or, niveau 6, avec les chevaliers noirs) : lente, dégâts de zone, perce une grande partie de l'armure.
- **Alchimiste** (100 or, niveau 8, avec les béliers) : fioles de poison en petite zone, dégâts continus qui ignorent l'armure.

### Arbre de compétences

L'écran **Compétences** (carte de la campagne) propose 10 compétences passives par tour, sur
4 paliers (portée, dégâts, cadence, prix, ralentissement, critiques, double tir, étourdissement,
corrosion, contagion du poison…). Elles s'achètent avec les étoiles gagnées : chaque arbre coûte
22 étoiles, soit 88 pour les quatre, sur 90 possibles. Certaines demandent une compétence
précédente. **Réinitialiser** rend toutes les étoiles, gratuitement, pour essayer un autre
assortiment. Les compétences d'une tour restent visibles mais verrouillées tant qu'elle n'est
pas débloquée. Liste et effets : `scripts/skills.gd`.

### Mode admin (pour tester)

Bouton **Admin** en bas à droite de l'accueil, mot de passe `12345`. Il ouvre les 30 niveaux et
les quatre tours, ajoute 99 étoiles pour les compétences, et donne deux raccourcis en partie :
`G` pour +1000 pièces d'or, `V` pour gagner le niveau tout de suite. Il reste actif d'une
partie à l'autre jusqu'à ce qu'on le désactive au même endroit ; la vraie progression n'est pas
modifiée.

### Ennemis

Pillards, hommes d'armes, éclaireurs (rapides), chevaliers noirs (très blindés),
béliers (énormes points de vie) et, à la fin de chaque chapitre, le Seigneur des Ténèbres.
Les ennemis plus coriaces apparaissent au fil de la campagne (éclaireurs au niveau 3,
chevaliers noirs au niveau 6, béliers au niveau 8).

L'armée des Ténèbres est animée (course, marche, chute) : squelettes du pack
[KayKit Skeletons](https://kaylousberg.itch.io/kaykit-skeletons) de Kay Lousberg pour les pillards,
hommes d'armes, éclaireurs et le Seigneur (mage squelette géant), et
[chevalier animé de Quaternius](https://quaternius.itch.io/lowpoly-animated-knight), assombri,
pour les chevaliers noirs (tous deux CC0).

## Organisation du code

- `scripts/skills.gd` : arbre de compétences (40 compétences) et niveau de déblocage des tours.
- `scripts/achievements.gd` : étoiles, succès, statistiques et mode admin.
- `scripts/game_data.gd` : équilibrage des tours et des ennemis (prix, dégâts, points de vie).
- `scripts/levels.gd` : **la campagne** : chapitres, histoire de chaque niveau, cartes dessinées
  (chemins, rivières, lacs, décor), vagues (graine fixe, identiques à chaque partie), or, progression.
- `scripts/ui_skin.gd` : habillage de l'interface (cadres du pack Kenney Fantasy UI Borders).
- `scripts/sfx.gd` : bruitages des tours, facultatifs (limite de cadence, variation de hauteur, fondu).
- `scripts/main.gd` : carte, or, vies, vagues, construction et ciblage.
- `scripts/tower.gd`, `scripts/enemy.gd`, `scripts/projectile.gd`, `scripts/effect.gd` : objets du jeu.
- `scripts/hud.gd` : interface, page d'accueil, carte des niveaux, récits, volume, musique,
  écrans de victoire et de défaite.
- `scripts/tutorial.gd` : tutoriel guidé ; `scripts/settings.gd` : réglages sauvegardés.
- `scripts/map_builder.gd` : construction 3D de la carte (route, forêts, collines, château, camp ennemi).
- `scripts/models.gd` : chargement des modèles Kenney (`assets/models/td` et `assets/models/castle`).
- `scripts/ambient.gd` : animations de décor (feux de camp et fumée).
- `scripts/mesh_kit.gd` : petites formes en code (soldats, piquiers, ombres sous les unités).
- `tests/simulate.gd` : test automatique qui joue des parties entières sans affichage.
- `tests/campaign.gd` : le joueur automatique joue les 30 niveaux (vérifie l'équilibrage).

## Graphismes

Jeu en **3D low-poly** vu de trois quarts, avec les packs gratuits
[Kenney Tower Defense Kit](https://kenney.nl/assets/tower-defense-kit),
[Kenney Castle Kit](https://kenney.nl/assets/castle-kit) et
[Kenney Mini Forest](https://kenney.nl/assets/mini-forest) (licence CC0, domaine public,
voir `assets/models/LICENSE-*.txt`). Les modèles utilisent des couleurs unies, sans texture :
l'image reste nette quelle que soit la résolution. L'interface (panneau, boutons, cartes,
séparateurs, bulles d'aide) utilise les cadres du pack
[Kenney Fantasy UI Borders](https://kenney.nl/assets/fantasy-ui-borders) (CC0), teintés en code ;
`tools/prepare_ui.py` copie les cadres retenus dans `assets/ui/`.

Polices (licence SIL Open Font License, dans `assets/fonts/`) : **Pirata One** pour les titres,
une gothique épaisse dans l'esprit des jeux de fantasy sombre, et **Alegreya** (demi-gras) pour
le texte, une écriture calligraphique de livre ancien qui reste lisible en petit. La caméra plonge assez pour que les tours,
volontairement basses, ne cachent jamais le chemin.

Le décor suit quelques règles de mise en scène : une forêt dense encadre le plateau (avec des
clairières), le premier plan reste bas, de petites scènes racontent quelque chose (camp des
Ténèbres, bûcherons, champ de tir, mare, cabane de guet, éperon rocheux) et de larges clairières
restent libres le long du chemin pour construire. Les petits détails posés sur l'herbe
disparaissent quand on construit une tour à leur place. Chaque chapitre recolore les feuillages
et l'herbe (automne, cendre) et change la lumière et le ciel.

## Musique

La musique d'ambiance (`assets/audio/ambiance.ogg`) est une composition originale entièrement
synthétisée par `tools/compose_music.py` (luth, flûte, cordes, bourdon, tambour), sans échantillon
externe. Pour la régénérer après avoir modifié la partition :

```
python3 tools/compose_music.py assets/audio/ambiance.ogg
```

Chaque niveau a aussi sa propre boucle (`assets/audio/niveau_01.ogg` à `niveau_30.ogg`), composée
par `tools/compose_levels.py` : tonalité, mode, tempo, accords, mélodie et instrument soliste
(flûte, vièle, chalumeau, cor) changent d'un niveau à l'autre, avec une couleur par chapitre
(modes clairs en forêt, tambourin en automne, phrygien et tambours de guerre sur les Terres de
Cendre). L'accueil et la carte gardent la musique d'ambiance.

```
python3 tools/compose_levels.py assets/audio
```

## Bruitages

Chaque tour a ses sons d'attaque, tirés du **Sonniss #GameAudioGDC Bundle 2026** (libre de droits,
usage commercial sans attribution obligatoire) : tir à l'arc et impact de la flèche, coup de bois de
la catapulte et fracas du rocher, élan puis impact sourd des piquiers (avec un frottement d'étoffe du pack
[Kenney RPG Audio](https://kenney.nl/assets/rpg-audio), CC0), fiole lancée puis liquide qui
éclate pour l'alchimiste. `tools/prepare_sfx.py` extrait le bon passage de chaque fichier source,
ajoute des fondus, égalise le volume et écrit des `.ogg` mono légers dans `assets/audio/sfx/`.
En jeu, chaque son est coupé en fondu après 0,7 s, limité en cadence, et réglable avec le curseur
« Effets ».

```
python3 tools/prepare_sfx.py <dossier contenant Sonniss.com-GDC2026-GameAudioBundle>
```

## Étoiles et succès

Chaque niveau gagné rapporte des étoiles : **3** sans perdre une seule vie, **2** en gardant au
moins la moitié des vies, **1** sinon. La meilleure note est gardée et affichée sur la carte de
la campagne (90 étoiles en tout). 27 **succès** récompensent les étoiles, l'avancée dans la
campagne, les ennemis abattus (dont béliers et Seigneur des Ténèbres), les tours construites,
améliorées ou revendues, l'or gagné, et quelques défis (gagner avec 4 tours au plus, avec un seul
type de tour, avec une seule vie, lancer les vagues en avance…). Un bandeau annonce chaque succès
obtenu, et l'écran « Succès » (accueil et carte) montre l'avancement de chacun. Le tout est
sauvegardé avec la progression (`scripts/achievements.gd`, `user://progression.cfg`).

## Mettre en ligne (itch.io)

Le projet contient un préréglage d'export **Web** (`export_presets.cfg`, sans threads, donc
compatible avec itch.io sans réglage serveur). Dans Godot : *Éditeur > Gérer les modèles
d'exportation* (une fois), puis *Projet > Exporter… > Web > Exporter le projet* vers
`export/web/index.html`. En ligne de commande :

```
godot --headless --path . --export-release "Web" export/web/index.html
```

Compresser le contenu de `export/web/` en `.zip`, puis sur itch.io : *Upload new project*, type
**HTML**, cocher *This file will be played in the browser*, taille **1280 × 720**, bouton plein
écran. Dans un navigateur, le bouton « Quitter » de l'accueil est masqué.

## Tests

```
godot --headless --fixed-fps 60 --path . -s tests/simulate.gd
```

Le test vérifie la construction, l'amélioration et la revente, le poison, qu'une partie sans tour
est perdue, et qu'un joueur automatique simple gagne le premier niveau.

```
godot --headless --fixed-fps 60 --path . -s tests/campaign.gd -- 0 29 3
```

```
godot --headless --fixed-fps 60 --path . -s tests/skills_test.gd
```

Vérifie l'arbre de compétences (environ 330 contrôles) : données (10 compétences par tour,
prérequis valides, descriptions conformes aux effets, chaque compétence a un effet réel),
règles d'achat (étoiles, prérequis, tours verrouillées, réinitialisation, mode admin),
sauvegarde sur disque, et effets en partie (prix, portée, ralentissement, critique,
étourdissement et immunité, volée, poison, corrosion, contagion, onde de choc).

Le joueur de référence (`tests/smart_bot.gd`) joue les niveaux 1 à 30 (vitesse x3) et doit tous
les gagner. À chaque instant il compare toutes les constructions et améliorations possibles et
choisit la plus rentable (dégâts utiles contre les prochaines vagues × part du chemin couverte ÷
prix), ou économise. Arguments en plus : `-- premier dernier vitesse pv types`, où `pv` multiplie
les points de vie des ennemis et `types` limite les tours (`archer`, `catapult,poison`…, ou
`simple` pour l'ancien joueur à plan fixe).

## Équilibrage

La difficulté se règle par mesure, comme dans la plupart des tower defense : on cherche la
**marge** de chaque niveau, c'est-à-dire de combien on peut renforcer les ennemis avant que le
joueur de référence perde. Cible : environ +50 % au niveau 1, +25 % à la fin du chapitre 1,
+15 % au chapitre 2, +10 % au chapitre 3, avec un niveau de répit tous les trois niveaux.
Les points de vie de chaque niveau sont dans `HP_SCALE` (`scripts/levels.gd`) : augmenter une
valeur rend le niveau plus dur. Les tours ont chacune un rôle (archers : rapides et longue
portée mais faibles contre l'armure ; catapulte : zone et perce-armure ; piquiers : mêlée qui
ralentit ; alchimiste : poison qui ignore l'armure) et aucune ne gagne seule toute la campagne.

Depuis l'arbre de compétences, le joueur de référence ne joue qu'avec les tours débloquées au
niveau mesuré, et achète des compétences avec les étoiles qu'un bon joueur aurait à ce moment
(2,5 par niveau terminé). Avec ces réglages il gagne les 30 niveaux, souvent en perdant des vies
dans les chapitres 2 et 3, et perd une partie des niveaux dès que les ennemis ont +10 à +50 %
de points de vie : un joueur qui n'investit pas ses étoiles devra recommencer certains niveaux.
