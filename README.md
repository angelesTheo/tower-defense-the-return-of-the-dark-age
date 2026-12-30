# The Return of the Dark Age

Jeu tower defense original sur le thème du Moyen Âge, développé avec **Godot 4.8** (GDScript).
Les armées du Seigneur des Ténèbres marchent sur votre château : construisez des tours
le long du chemin et repoussez-les au fil d'une campagne de **10 chapitres et 100 niveaux**,
chacun avec son histoire, sa carte, ses vagues et sa musique.

![Niveau 45, dans les Cols de Givre](docs/capture.png)

![Niveau 15, dans les Marches d'Automne](docs/capture_automne.png)

**En bref** : 100 niveaux, 8 tours à 3 niveaux chacune, 80 compétences, 29 types d'ennemis,
10 généraux, 9 boss, 300 étoiles et 49 succès à obtenir, une musique différente par niveau.

**Sommaire** : [Lancer le jeu](#lancer-le-jeu) · [Comment jouer](#comment-jouer) · [Créer ses niveaux](#créer-ses-niveaux) ·
[Étoiles et succès](#étoiles-et-succès) · [Organisation du code](#organisation-du-code) · [Graphismes](#graphismes) ·
[Musique](#musique) · [Bruitages](#bruitages) · [Outils et extensions](#outils-et-extensions) ·
[Version Windows](#version-windows-exe) · [Mettre en ligne](#mettre-en-ligne-itchio) · [Tests](#tests) ·
[Équilibrage](#équilibrage)

## Lancer le jeu

**Pour jouer sous Windows**, sans rien installer : ouvrir `TheReturnOfTheDarkAge.exe`, en gardant à côté les
deux fichiers `.dll` livrés avec lui (voir [Version Windows](#version-windows-exe) pour le fabriquer).

**Pour ouvrir le projet dans Godot** :

1. Installer [Godot 4.8](https://godotengine.org/download) ou plus récent (version standard, pas .NET).
2. Ouvrir Godot, cliquer sur **Importer** et choisir le fichier `project.godot` de ce dossier.
3. Appuyer sur **F5** (ou le bouton ▶) pour jouer.

## Comment jouer

En jeu, la carte occupe tout l'écran. **En bas au milieu**, les tours à construire (celles à venir sont
verrouillées, avec le niveau où elles arrivent) ; à gauche, la fiche de la tour choisie ; à droite, la
prochaine vague. **En haut**, l'or, les vies et la vague, la vie des généraux et des boss, la vitesse et la pause.

La page d'accueil propose **Jouer** (carte de la campagne), **Mes niveaux** (créer et partager ses propres niveaux), **Tutoriel** (8 étapes guidées : choisir, poser et améliorer une tour,
lancer une vague…) et le réglage du volume, mémorisé d'une partie à l'autre.

| Action | Souris | Clavier |
| --- | --- | --- |
| Choisir une tour à construire | case de la barre, en bas au milieu | `1` à `8` |
| Poser la tour | clic gauche sur une case d'herbe libre | |
| Poser plusieurs tours d'affilée | `Maj` + clic gauche | |
| Sélectionner une tour | clic gauche sur la tour | |
| Améliorer / vendre la tour sélectionnée | boutons de sa fiche, en bas à gauche | `U` / `Suppr` |
| Changer la cible de la tour sélectionnée (le plus avancé, le plus fort, le plus faible) | bouton « Cible » | `C` |
| Annuler | clic droit | `Échap` |
| Pause : reprendre, recommencer, carte des niveaux, menu principal | bouton « Pause » | `Échap` ou `P` |
| Lancer la vague suivante | bouton « Lancer la vague », en bas à droite | `Espace` |
| Vitesse x1 / x2 / x3 (gardée au niveau suivant) | bouton en haut à droite | |
| Régler le volume de la musique et des bruitages | curseurs « Musique » et « Effets » (accueil et pause) | |
| Régler la qualité des graphismes (basse, moyenne, haute) | bouton « Graphismes » (accueil et pause) | |
| Couper / remettre le son | | `M` |

Les vagues partent aussi toutes seules : 30 s de préparation avant la première, puis 20 s entre deux
vagues, avec un décompte à l'écran pendant les 5 dernières secondes (arrêté pendant le tutoriel).
La vitesse x2 ou x3 n'accélère pas cette attente, seulement les combats.

### Règles de base

- Chaque ennemi tué rapporte de l'or (moins par tête à partir du chapitre 2, où ils arrivent en armées), et chaque vague repoussée donne un bonus qui augmente
  de vague en vague. Un niveau compte de 6 à 13 vagues.
- On commence chaque niveau avec 20 vies. Un ennemi qui atteint le château en coûte de 1 à 10
  selon son type (5 pour un bélier, 6 pour un général, 8 ou 10 pour un boss) ; à zéro, la partie est perdue.
- En bas à droite, la **prochaine vague** : le nombre d'ennemis de chaque type et un indice sur le plus
  redoutable (ou le pouvoir du chef qui la mène), sans dire quelle tour construire.
- Quand une tour est sélectionnée, sa fiche montre ce que l'amélioration change (« Dégâts : 11 → 17 »).
- La revente rend 70 % de l'or investi dans la tour.
- Après une défaite, l'écran de fin nomme les ennemis qui sont passés et donne un indice sur le plus
  dangereux, là encore sans nommer de tour (`scripts/defeat_tips.gd`).

### Campagne

| Chapitre | Lieu | Ambiance |
| --- | --- | --- |
| 1 | La Forêt de Brumeval | forêt verte, ciel clair |
| 2 | Les Marches d'Automne | feuillages roux, lumière dorée |
| 3 | Les Terres de Cendre | arbres morts, ciel violet |
| 4 | Les Marais de Morteval | eaux sombres, roseaux, maisons sur pilotis, brume verte |
| 5 | Les Cols de Givre | neige, sapins, rivières gelées, ciel pâle |
| 6 | La Côte des Naufrageurs | herbe dorée, anses turquoise, barques, phares |
| 7 | Les Ruines de l'Ancien Royaume | herbe sèche, colonnes et statues, lumière chaude |
| 8 | Le Cimetière des Rois | nuit bleutée, tombes, mausolées |
| 9 | Les Plaines Brûlées | terre calcinée, camps de guerre, machines brisées, ciel de feu |
| 10 | La Citadelle des Ténèbres | obsidienne, cristaux noirs, ciel pourpre |

Chaque chapitre compte 10 niveaux. Un **général** ennemi mène la dernière vague du 5e, et un **boss**
celle du 10e (voir [Généraux et boss](#généraux-et-boss)). La carte de la campagne montre 3 chapitres
par page. Un court récit précède chaque niveau, et une introduction et une conclusion encadrent
chaque chapitre. Un niveau s'ouvre quand le précédent est gagné ; la progression est
sauvegardée (`user://progression.cfg`). Après une victoire : **Niveau suivant**, **Rejouer** ou
**Carte des niveaux**.

### Level design

Les 30 premières cartes sont dessinées à la main (`LAYOUTS` dans `scripts/levels.gd`), en s'inspirant des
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

Les cartes 31 à 100 sont proposées par `tools/level_design/autogen.py`, qui applique les mêmes
règles (entrées à gauche, en haut ou en bas, jamais de chemin collé à un autre ni le long du bord,
virages et cases à tours entre deux passages, fourches ou deuxième porte du château, rivières
franchies par des ponts droits, lacs à l'écart) puis note des milliers d'essais et garde le
meilleur ; les tracés retenus sont dans `maps.py`. Le nombre d'entrées monte d'un chapitre à
l'autre (une ou deux dans les marais, trois dans la citadelle).

Chaque carte a aussi **son propre décor**, lié à son récit : moulin à vent dont les ailes tournent,
village, champs, verger, abbaye, cimetière, foire, forge, ruines, engins de siège, cristaux,
obsidienne, maisons sur pilotis, roseaux, bois mort, campements, barques et pontons, phares,
colonnades, statues, mausolées, camps de guerre et machines brisées… Le château s'oriente toujours face à l'arrivée du chemin, sa porte dans l'axe de la route (il déborde alors d'une demi-case, où l'on ne peut pas bâtir), et le camp ennemi se place
à l'entrée principale.

Les outils de conception sont dans `tools/level_design/` : `maps.py` (tracés), `check.py`
(vérifie chaque carte et l'affiche en ASCII) et `gen.py` (place le décor et écrit le bloc
`LAYOUTS` à recopier dans `levels.gd`). À lancer depuis ce dossier : `python3 gen.py`.

### Tours (3 niveaux chacune)

On commence avec les seuls piquiers ; chaque nouvelle tour arrive avec l'ennemi qui la rend
nécessaire. Le récit du niveau l'annonce, une fiche l'explique avant la première vague, et sa
case est encadrée d'or dans la barre. Seul le niveau joué compte : rejouer le niveau 2 se
fait toujours avec les seuls piquiers (sauf en mode admin).

- **Piquiers** (90 or, dès le niveau 1) : courte portée, frappent tous les ennemis proches et les ralentissent.
- **Tour d'archers** (70 or, niveau 3, avec les éclaireurs rapides) : tirs rapides à longue portée, faible contre les armures.
- **Catapulte** (125 or, niveau 6, avec les chevaliers noirs) : lente, dégâts de zone, perce une grande partie de l'armure.
- **Alchimiste** (100 or, niveau 8, avec les béliers) : fioles de poison en petite zone, dégâts continus qui ignorent l'armure. Le poison ronge aussi 40 à 70 % de l'armure : toutes les autres tours frappent plus fort. Vise d'abord les ennemis pas encore empoisonnés. Seul, il tue lentement : à associer à d'autres tours.
- **Tour de mage** (130 or, niveau 33, avec les spectres) : éclair magique qui rebondit d'ennemi en ennemi (2 à 4 rebonds, chacun un peu plus faible) ; seule à blesser pleinement les spectres.
- **Bombarde** (160 or, niveau 43, avec les tours de siège) : canon lent, très gros dégâts sur une cible et éclats autour.
- **Trébuchet** (180 or, niveau 53, avec les nécromanciens) : très longue portée, vise en priorité les nécromanciens, puis l'ennemi le plus résistant.
- **Étendard de guerre** (110 or, niveau 63, avec les champions) : ne tire pas ; les tours proches font 20 à 40 % de dégâts en plus et percent mieux l'armure (seul le meilleur étendard compte).

Chaque tour qui tire a sa cible au choix : l'ennemi le plus avancé (par défaut), le plus fort (par
défaut pour le trébuchet) ou le plus faible.

### Arbre de compétences

L'écran **Compétences** (carte de la campagne) propose 10 compétences passives par tour, sur
4 paliers (portée, dégâts, cadence, prix, ralentissement, critiques, double tir, étourdissement,
corrosion, contagion du poison…). Elles s'achètent avec les étoiles gagnées : chaque arbre coûte
22 étoiles, soit 176 pour les huit, sur 300 possibles. Certaines demandent une compétence
précédente. **Réinitialiser** rend toutes les étoiles, gratuitement, pour essayer un autre
assortiment. Les compétences d'une tour restent visibles mais verrouillées tant qu'elle n'est
pas débloquée. Liste et effets : `scripts/skills.gd`.

### Mode admin (pour tester)

Bouton **Admin** en bas à droite de l'accueil, mot de passe `12345`. Il ouvre les 100 niveaux et
les huit tours, ajoute 99 étoiles pour les compétences, et donne deux raccourcis en partie :
`G` pour +1000 pièces d'or, `V` pour gagner le niveau tout de suite. Il reste actif d'une
partie à l'autre jusqu'à ce qu'on le désactive au même endroit ; la vraie progression n'est pas
modifiée : victoires, étoiles et succès ne sont pas enregistrés tant qu'il est actif.

### Ennemis

L'armée des Ténèbres compte neuf sortes de soldats et de machines : pillards, hommes d'armes, éclaireurs
(rapides, niveau 3), chevaliers noirs (très blindés, niveau 6), béliers (énormes points de vie, niveau 8), puis :

- **spectres** (niveau 33) : les armes ordinaires ne leur font que 25 % de dégâts, le poison aussi ;
- **tours de siège** (niveau 43) : énormes et lentes, très blindées, elles libèrent 4 hommes d'armes en tombant ;
- **nécromanciens** (niveau 53) : relèvent 2 pillards toutes les 4 secondes tant qu'ils vivent ;
- **champions** (niveau 63) : armure lourde dorée, il faut percer.

Vingt **monstres** s'y ajoutent, deux nouveaux par chapitre, tirés du lieu et de son histoire. Ils prennent la
place d'une partie des soldats, à force égale (`scripts/casting.gd`) : ils changent la façon de se défendre.

| Chapitre | Monstres | Particularité |
| --- | --- | --- |
| 1 | Loup des brumes, Sanglier maudit | rapide et en meute ; charge par à-coups |
| 2 | Épouvantail maudit, Tambour de guerre | se relève une fois ; fait presser le pas à ses voisins |
| 3 | Brûlé, Garde des anciens rois | insensible au poison ; pare les six premiers coups |
| 4 | Feu follet, Bourbeux | vole, seule la magie le blesse vraiment ; se reforme, sauf empoisonné |
| 5 | Pillard gelé, Ours des neiges | ne ralentit jamais ; enragé quand il est blessé |
| 6 | Noyé, Crabe géant | craint peu le poison ; carapace très épaisse |
| 7 | Gargouille, Statue vivante | vole au-dessus des lames ; énorme armure, rien ne la ralentit |
| 8 | Goule, Porteur de cercueil | court plus vite blessée ; libère trois goules |
| 9 | Cavalier noir, Pavoisier | charge au galop ; abrite ses voisins derrière son grand bouclier |
| 10 | Garde d'obsidienne, Acolyte noir | la magie glisse sur lui ; soigne ses voisins |

![Les 20 monstres et leur chapitre](docs/monstres.jpg)

### Généraux et boss

Chaque chef a son modèle, son nom, sa barre de vie en haut de l'écran et un pouvoir, annoncé à son arrivée.

| Niveau | Général | Pouvoir | Niveau | Boss | Pouvoir |
| --- | --- | --- | --- | --- | --- |
| 5 | Grimoald, gardien des Pierres | bouclier de runes | 10 | Malgrave le nécromancien | relève les morts |
| 15 | Roderic le Faucon | appelle ses éclaireurs | 20 | Malgrave le Relevé | se relève une fois |
| 25 | Aldemar, capitaine de la garde | mur de boucliers | 30 | Seigneur des Ténèbres | éteint deux tours |
| 35 | Le Passeur | fait franchir la brume à ses voisins | 40 | La Reine des Brumes | rend ses voisins insaisissables |
| 45 | Skarn, seigneur du gel | gèle une tour | 50 | Vorgrim le Briseur | arrive dans une tour de siège qui bombarde les vôtres |
| 55 | Morgane la contrebandière | vole de l'or, rendu à sa mort | 60 | L'Amiral Noyé | appelle ses noyés et les soigne |
| 65 | Le légat Octave | sonne la charge | 70 | Le Champion-Roi | appelle et protège ses champions |
| 75 | La Pleureuse | son cri fait taire les tours proches | 80 | Le Fossoyeur | ouvre des tombes devant lui |
| 85 | Harduin le Rouge | charge, rien ne le ralentit | 90 | Le Héraut de la Fin | son cor fige les tours et presse ses troupes |
| 95 | Le connétable | la magie glisse sur lui, appelle sa garde | 100 | Le Seigneur renaissant | revient avec ses deux ombres |

Une tour gelée, éteinte ou ensevelie porte un cadenas et ne tire plus pendant quelques secondes, puis elle est
à l'abri un moment : jamais bloquée deux fois de suite. Au niveau 97, les ombres de quatre boss vaincus (la
Reine des Brumes, Vorgrim, l'Amiral Noyé et le Champion-Roi) reviennent ensemble.

![Les 10 généraux et leur niveau](docs/generaux.jpg)

![Les boss et leur niveau](docs/boss.jpg)

## Créer ses niveaux

Accueil > **Mes niveaux** > **Créer un niveau** ouvre l'éditeur, directement sur la carte 3D.

![Éditeur de niveaux](docs/editeur.png)

| Outil | Utilisation |
| --- | --- |
| Château | À poser en premier. Cliquer ailleurs le déplace : les routes s'y raccordent. |
| Route | Cliquer sur un bord (gauche, haut ou bas), puis de virage en virage jusqu'au château, ou glisser. Finir sur une autre route la rejoint. Jusqu'à 4 routes. |
| Rivière | D'un bord à un autre ; un pont se crée là où elle croise une route tout droit. |
| Lac | Cliquer, ou glisser pour l'agrandir. |
| Objets | Ouvre le catalogue : les 197 objets 3D du jeu et 30 scènes toutes faites. Glisser en pose plusieurs. |
| Déplacer | Prend un objet, une scène ou le château pour le poser ailleurs. |
| Gomme | Retire ce qui est visé. |

- La carte de départ est **entièrement vide** : ni château, ni route, ni arbre, ni vague.
- Un objet se tourne (molette ou `R`), change de taille et de hauteur, s'aligne sur les cases ou
  s'empile sur un autre. Il se pose aussi autour du plateau. Un gros objet empêche de bâtir sur sa
  case ; une plante ou des cailloux disparaissent quand on y construit. 500 objets au plus.
- **Paysage** : un des 10 de la campagne, avec sa lumière et sa musique.
- **Vagues** : jusqu'à 20 vagues de 6 groupes (type d'ennemi, généraux et boss compris, nombre, route suivie). **Remplir**
  reprend les vagues, l'or et la résistance d'un niveau de la campagne, adaptés à la carte dessinée.
- **Réglages** : nom de l'auteur, récit, musique (les 100 de la campagne), forêt automatique autour de la
  carte, or, vies, résistance des ennemis et tours permises.
- `Ctrl+Z` / `Ctrl+Y` annulent et rétablissent ; clic droit ou `Échap` abandonne un tracé en cours.
- Tout est enregistré à chaque modification (un fichier par niveau dans `user://niveaux/`).
- **Partager** donne un code à envoyer ; l'autre joueur le colle avec **Coller un code**.

Un niveau de joueur a ses propres étoiles, remises à zéro quand on le modifie. Il ne compte ni pour
les étoiles de la campagne, ni pour les succès ; les compétences achetées y restent actives.

## Organisation du code

- `scripts/skills.gd` : arbre de compétences (80 compétences) et niveau de déblocage des tours.
- `scripts/achievements.gd` : étoiles, succès, statistiques et mode admin.
- `scripts/game_data.gd` : équilibrage des tours (prix, dégâts).
- `scripts/bestiary.gd` : **tous les ennemis** : points de vie, particularités, pouvoirs et indices ;
  `scripts/powers.gd` : les pouvoirs des généraux et des boss.
- `scripts/casting.gd` : quels monstres peuplent chaque chapitre, et quel chef mène quel niveau.
- `scripts/levels.gd` : **la campagne** : chapitres, histoire de chaque niveau, cartes dessinées
  (chemins, rivières, lacs, décor), vagues (graine fixe, identiques à chaque partie), or, progression.
- `scripts/custom_levels.gd` : niveaux des joueurs (format, règles de dessin, fichiers, codes de partage).
- `scripts/level_editor.gd`, `scripts/level_editor_forms.gd` : éditeur de niveaux (carte ; vagues et réglages).
- `scripts/level_editor_catalog.gd`, `scripts/props.gd` : catalogue des objets à poser.
- `scripts/my_levels.gd` : écran « Mes niveaux ».
- `scripts/battle_hud.gd` : interface pendant la partie (or, vies, tours à construire, fiche d'une tour,
  prochaine vague) ; `scripts/chief_bars.gd` : vie et annonce des chefs ; `scripts/tower_text.gd` : statistiques.
- `scripts/defeat_tips.gd` : indices de l'écran de défaite ; `scripts/star_row.gd` : rangée d'étoiles.
- `scripts/ui_skin.gd` : habillage de l'interface (couleurs, cadres d'ardoise, boutons, icônes) ;
  `scripts/tower_button.gd` : case d'une tour dans la barre du bas.
- `scripts/qualite.gd` : qualité graphique en trois crans, et baisse automatique si l'ordinateur peine.
- `scripts/sortie.gd` : ferme le jeu proprement (Godot 4.8 se fige en quittant pendant un premier chargement).
- `scripts/sfx.gd` : bruitages des tours, facultatifs (limite de cadence, variation de hauteur, fondu).
- `scripts/main.gd` : carte, or, vies, vagues, construction et ciblage.
- `scripts/tower.gd`, `scripts/enemy.gd`, `scripts/projectile.gd`, `scripts/effect.gd` : objets du jeu ;
  `scripts/mesh_kit.gd` : formes simples construites par le code.
- `scripts/hud.gd` : les menus : page d'accueil, carte des niveaux, compétences, succès, récits, pause,
  volume, musique, écrans de victoire et de défaite.
- `scripts/tutorial.gd` : tutoriel guidé ; `scripts/settings.gd` : réglages sauvegardés.
- `scripts/map_builder.gd` : construction 3D de la carte (rivières, forêts, château, camp ennemi).
- `scripts/decor/` : `paysages.gd` (couleurs et lumière des 10 paysages), `terrain.gd` (sol, route
  dallée, falaises en gradins, eau), `vegetation.gd` (herbe, fleurs, arbres), `scenes.gd` (hameau, moulin,
  champs, camps de guerre…).
- `scripts/tower_look.gd` : apparence et gestes des tours ; `scripts/enemy_look.gd` : ceux des ennemis ; `scripts/figurine.gd` : personnage animé.
- `scripts/reperes.gd` : case visée et portée tracées au sol.
- `scripts/models.gd` : chargement des modèles et de leurs matières.
- `scripts/debris.gd`, `scripts/efx.gd`, `scripts/villagers/` : débris physiques, effets Effekseer, villageois.
- `scripts/ambient.gd` : feux de camp, torches et fumée.
- `assets/matieres/` : textures peintes et shaders (sol, matières, herbe, feuillage, eau, personnages…).
- `tests/simulate.gd` : test automatique qui joue des parties entières sans affichage.
- `tests/skills_test.gd` : vérifie l'arbre de compétences, les nouvelles tours et ennemis, et l'interface.
- `tests/monsters_test.gd` : vérifie les monstres, les généraux, les boss et leurs pouvoirs.
- `tests/editor_test.gd` : vérifie l'éditeur, l'enregistrement et le partage des niveaux de joueurs.
- `tests/graphismes_test.gd` : vérifie que modèles, gestes et icônes existent, et que le sol est plat où l'on bâtit.
- `tests/extensions_test.gd` : vérifie les débris, les villageois et les effets.
- `tests/sortie_test.gd` : vérifie que le jeu se ferme sans se figer.
- `tests/campaign.gd` : le joueur de référence (`tests/smart_bot.gd`) joue les 100 niveaux (vérifie l'équilibrage).
- `tests/human_campaign.gd` : des joueurs simulés au comportement humain (`tests/human_bot.gd`) jouent la campagne.
- `tests/stars.gd` : vérifie que les 3 étoiles sont accessibles, niveau par niveau
  (mode d'emploi en tête du fichier).
- `tools/` : outils de fabrication (graphismes, cartes, musique, bruitages, captures, bilan des tests).
- `.claude/skills/` : guides de développement pour l'assistant Claude ; ils ne font pas partie du jeu.

## Graphismes

Jeu en **3D low-poly peinte**, vu de trois quarts. La direction artistique s'inspire des jeux de
colonie médiévaux comme *Going Medieval* : terrain en gradins de terre, chemins de dalles, maisons de
bois, de torchis et de chaume, soleil bas et chaud, ombres douces. **Aucun fichier de ce jeu n'est
utilisé** : les textures, les modèles et les personnages ont été créés pour celui-ci.

- **Matières** : 25 textures peintes par calcul (planches, moellons, chaume, tuiles, terre, herbe,
  neige…), rangées dans une seule planche. Tout le décor partage le même matériau, ce qui l'accorde
  et l'allège. Les textures restent nettes même en gros plan (512 pixels pour 40 cm à 1,60 m).
- **Modèles** : tours, château, village, machines de guerre, arbres et rochers sont construits par des
  scripts Python. Les 196 objets des packs Kenney ([Tower Defense Kit](https://kenney.nl/assets/tower-defense-kit),
  [Castle Kit](https://kenney.nl/assets/castle-kit), [Mini Forest](https://kenney.nl/assets/mini-forest), CC0,
  voir `assets/models/LICENSE-*.txt`), toujours proposés dans l'éditeur de niveaux, ont été habillés des
  mêmes matières.
- **Personnages** : 65 modèles, bêtes et chefs compris, et 55 gestes. Les mouvements partent de la
  [Universal Animation Library](https://quaternius.itch.io/universal-animation-library) de Quaternius (CC0),
  adaptés aux armes du jeu. Leurs poses sont rangées dans une texture que lit le shader : une armée
  entière s'anime sans charger le processeur.
- **Lisibilité** : la caméra plonge et les tours restent basses, pour ne jamais cacher le chemin. Les
  têtes, les armes et les boucliers sont un peu plus gros que nature, les soldats du royaume sont en
  bleu, l'armée des Ténèbres en rouge, en os et en fer noir. Les monstres tranchent sur leur décor : corps
  sombres sur la neige, peau vive dans la nuit du cimetière.
- **Interface** : ardoise et boutons bleu pétrole dessinés en code (nets à toutes les tailles), portraits des
  tours photographiés dans le jeu (`tools/portraits_tours.gd`), et icônes de
  [game-icons.net](https://game-icons.net) par Lorc, Delapouite et contributeurs
  ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/), **à créditer** : c'est fait sur la page d'accueil).
- **Polices** (licence SIL Open Font License, dans `assets/fonts/`) : **Pirata One** pour les titres, une
  gothique épaisse, et **Alegreya** (demi-gras) pour le texte, une écriture de livre ancien lisible en petit.

Le décor suit quelques règles de mise en scène : une forêt dense encadre le plateau, le premier plan
reste bas, de petites scènes racontent quelque chose (camp des Ténèbres, bûcherons, champ de tir,
mare, cabane de guet) et de larges clairières restent libres le long du chemin pour construire. Les
petits détails posés sur l'herbe disparaissent quand on construit une tour à leur place. Chaque chapitre
a ses couleurs, sa lumière, ses arbres et son eau : tout est réglé dans `scripts/decor/paysages.gd`.

### Refaire ou retoucher les graphismes

Les outils sont dans `tools/graphismes/` et demandent Python 3.13, avec
`pip install numpy scipy pillow bpy` (`bpy` est le module de Blender : il calcule les creux sombres).

| Script | Ce qu'il fabrique |
| --- | --- |
| `matieres.py`, `feuilles.py` | les textures (`assets/matieres/`) |
| `nature.py` | arbres, buissons, rochers |
| `tours.py`, `chateau.py`, `village.py`, `guerre.py`, `decor.py` | bâtiments, machines, objets |
| `gestes.py` et `betes.py`, puis `gestes.gd` | les gestes des personnages (demande la bibliothèque de Quaternius) et des bêtes |
| `personnages.py`, `monstres.py`, `menagerie.py`, `chefs.py` | soldats et villageois, monstres, bêtes, généraux et boss |
| `habiller.py` | les modèles Kenney avec les matières du jeu |
| `interface.py` | le grain des panneaux, les icônes, et l'image d'ouverture (à partir d'une photo du niveau 1) |
| `effets.py` puis `tools/bake_effects.gd` | braises, étincelles et éclats d'or (demande l'outil [Effekseer](https://github.com/effekseer/Effekseer/releases)) |

Chacun accepte des noms pour ne refaire qu'une partie : `python tools/graphismes/tours.py archer_1`.
Pour juger le résultat, `tools/capture.gd` photographie n'importe quel niveau (options en tête du fichier).

### Qualité graphique et performances

Le jeu utilise le rendu **Forward+** de Godot (Vulkan). Sur un ordinateur qui n'en est pas capable, Godot
passe tout seul à Direct3D 12 puis à OpenGL, avec le même décor et des effets un peu plus simples.

| Qualité | Bords | Ombres | Creux et halos | Herbe |
| --- | --- | --- | --- | --- |
| Haute | MSAA 4x | 4096, très douces | oui | 100 % |
| Moyenne | MSAA 2x | 3072, douces | oui | 70 % |
| Basse | FXAA, 3D calculée à 85 % puis affinée (FSR) | 2048, bord franc | non | 40 % |

Tant que le joueur n'a rien choisi, le jeu commence en qualité haute et baisse d'un cran s'il affiche
moins de 38 images par seconde. Le réglage est gardé d'une partie à l'autre.

Le décor ne bouge pas : une fois la carte construite, `MapBuilder._batch_static` regroupe toutes
les copies d'un même modèle dans un seul `MultiMesh`. Dans la dernière vague du jeu, avec 51 ennemis à
l'écran et 16 tours, une image demande environ 210 appels de dessin et 700 000 triangles, ombres comprises,
et la logique de la partie coûte moins de 1 ms. Chaque niveau charge d'avance ses types d'ennemis
(`main._preload_enemies`) : leur première apparition ne fige pas le jeu. Au tout premier lancement, la
préparation des shaders peut prendre quelques secondes de plus.

## Musique

La musique d'ambiance (`assets/audio/ambiance.ogg`) est une composition originale entièrement
synthétisée par `tools/compose_music.py` (luth, flûte, cordes, bourdon, tambour), sans échantillon
externe. Pour la régénérer après avoir modifié la partition :

```
python3 tools/compose_music.py assets/audio/ambiance.ogg
```

Chaque niveau a aussi sa propre boucle (`assets/audio/niveau_01.ogg` à `niveau_100.ogg`), composée
par `tools/compose_levels.py` : tonalité, mode, tempo, accords, mélodie et instrument soliste
(flûte, vièle, chalumeau, cor) changent d'un niveau à l'autre, avec une couleur par chapitre
(modes clairs en forêt, tambourin en automne, phrygien et tambours de guerre sur les Terres de
Cendre, vièle entraînante sur la côte, rythme martial sur les Plaines Brûlées…). Le niveau du boss
est plus rapide et plus percussif. L'accueil et la carte gardent la musique d'ambiance.

```
python3 tools/compose_levels.py assets/audio
```

## Bruitages

Chaque tour a ses sons d'attaque, tirés du **Sonniss #GameAudioGDC Bundle 2026** (libre de droits,
usage commercial sans attribution obligatoire) : tir à l'arc et impact de la flèche, coup de bois de
la catapulte et fracas du rocher, élan puis impact sourd des piquiers (avec un frottement d'étoffe du pack
[Kenney RPG Audio](https://kenney.nl/assets/rpg-audio), CC0), fiole lancée puis liquide qui
éclate pour l'alchimiste. Les tours suivantes n'ont pas encore de sons à elles : le mage reprend
l'impact de la flèche, la bombarde et le trébuchet ceux de la catapulte. Les ennemis, les généraux et les boss
n'ont pas encore de bruitages à eux. `tools/prepare_sfx.py` extrait le bon passage de chaque fichier source,
ajoute des fondus, égalise le volume et écrit des `.ogg` mono légers dans `assets/audio/sfx/`.
En jeu, chaque son est coupé en fondu après 0,7 s, limité en cadence, et réglable avec le curseur
« Effets ».

```
python3 tools/prepare_sfx.py <dossier contenant Sonniss.com-GDC2026-GameAudioBundle>
```

## Étoiles et succès

Chaque niveau gagné rapporte des étoiles : **3** sans perdre une seule vie, **2** en gardant au
moins la moitié des vies, **1** sinon. Sur les 39 niveaux les plus durs, les 3 étoiles acceptent quelques
vies perdues (de 2 à 8, voir `THREE_STARS_LIVES` dans `scripts/levels.gd`) ; le but est affiché avant le niveau. La meilleure note est gardée et affichée sur la carte de
la campagne (300 étoiles en tout). 49 **succès** récompensent les étoiles, l'avancée dans la
campagne, les ennemis abattus (béliers, loups, gargouilles, chaque général, chaque boss…), les tours construites,
améliorées ou revendues, l'or gagné, et quelques défis (gagner avec 4 tours au plus, avec un seul
type de tour, avec une seule vie, lancer les vagues en avance…). Un bandeau annonce chaque succès
obtenu, et l'écran « Succès » (accueil et carte) montre l'avancement de chacun. Le tout est
sauvegardé avec la progression (`scripts/achievements.gd`, `user://progression.cfg`).

## Outils et extensions

| Outil | Rôle dans le projet |
|---|---|
| [Godot 4.8](https://godotengine.org) | moteur du jeu |
| Jolt Physics (dans Godot) | débris qui volent et rebondissent : pierres, planches des béliers (`scripts/debris.gd`) |
| Recast (dans Godot) | trajets des villageois autour des tours, de l'eau et du décor (`scripts/villagers/`) |
| meshoptimizer (dans Godot) | allège les modèles 3D à l'import (option `generate_lods`, active sur tous les modèles) |
| [LimboAI 1.8.1](https://github.com/limbonaut/limboai) (MIT) | comportement des villageois : se promener, fuir, se cacher |
| [Effekseer 1.80.5.1](https://github.com/effekseer/EffekseerForGodot4) (MIT) | foudre du mage, impacts, amélioration d'une tour (`scripts/efx.gd`, effets créés pour le jeu) |
| [Material Maker 1.8](https://github.com/RodZill4/material-maker) (MIT) | motif de l'eau des lacs (`tools/material_maker/eau.ptex`) |
| [Blender](https://www.blender.org) (module Python `bpy`, GPL, hors du jeu) | creux sombres des modèles (`tools/graphismes/forge.py`) |
| [godot-mcp 0.1.1](https://github.com/Coding-Solo/godot-mcp) (MIT) | laisse Claude Code lancer le jeu et lire ses erreurs (`.mcp.json`, hors du jeu) |

Écartés : **Terrain3D** (la caméra ne voit jamais l'horizon, et la version 1.0.2 affiche des erreurs
avec Godot 4.8) et **Voxel Tools** (terrain à creuser, sans usage ici, et pas de version navigateur annoncée).

- `addons/` ne contient que les fichiers Windows, Linux et navigateur (64 bits). Pour macOS ou un
  téléphone, reprendre les paquets complets.
- Le module d'éditeur d'Effekseer n'est pas installé : son import fait planter Godot 4.8. Après avoir
  modifié un `.efkefc`, lancer `godot --path . -s tools/bake_effects.gd` pour recréer les `.res`.
- Ces ajouts sont décoratifs : ils ne changent ni les dégâts, ni les trajets des ennemis, ni les tirages au sort.

## Version Windows (.exe)

Le préréglage d'export **Windows** crée un `.exe`, qui se lance sans installer Godot. Les deux fichiers
`.dll` créés à côté (LimboAI et Effekseer) doivent rester dans le même dossier que lui.
Dans Godot : *Éditeur > Gérer les modèles d'exportation* (une fois), puis *Projet > Exporter… >
Windows > Exporter le projet*. En ligne de commande, après avoir créé le dossier `export/windows/` :

```
godot --headless --path . --export-release "Windows" export/windows/TheReturnOfTheDarkAge.exe
```

Le fichier n'est pas signé : au premier lancement, Windows peut afficher un avertissement
(*Informations complémentaires*, puis *Exécuter quand même*).

## Mettre en ligne (itch.io)

La version Windows est la version principale du jeu. La version navigateur n'a pas été essayée depuis la refonte
des graphismes : elle utilise le rendu OpenGL, plus simple, et reste à vérifier avant une mise en ligne.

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
godot --headless --fixed-fps 60 --path . -s tests/skills_test.gd
```

Vérifie l'arbre de compétences (environ 740 contrôles) : données (10 compétences par tour,
prérequis valides, descriptions conformes aux effets, chaque compétence a un effet réel),
règles d'achat (étoiles, prérequis, tours verrouillées, réinitialisation, mode admin),
sauvegarde sur disque, et effets en partie (prix, portée, ralentissement, critique,
étourdissement et immunité, volée, poison, corrosion, contagion, onde de choc), ainsi que les
nouvelles tours et ennemis (spectres et dégâts magiques, rebonds de l'éclair, étendard,
cible prioritaire du trébuchet, morts relevés par le nécromancien, soldats de la tour de siège).

```
godot --headless --fixed-fps 60 --path . -s tests/monsters_test.gd
```

Vérifie les monstres et les chefs (environ 4 500 contrôles) : fiches complètes, place de chacun dans les
100 niveaux, particularités (vol, charge, garde, soin, retour à la vie…), pouvoirs, tours bloquées puis
libérées, barre de vie des chefs et succès.

```
godot --headless --fixed-fps 60 --path . -s tests/editor_test.gd
```

Vérifie les niveaux de joueurs : les 100 cartes de la campagne respectent les règles de l'éditeur,
le château se déplace partout sans casser une route, un niveau relu (fichier ou code) est identique,
un code abîmé est refusé, une carte se crée de A à Z depuis une carte vide, tous les modèles 3D du jeu
sont au catalogue et se posent, chaque outil de l'éditeur fonctionne, et le niveau d'exemple est gagnable
sans rien changer à la campagne.

```
godot --headless --fixed-fps 60 --path . -s tests/extensions_test.gd
```

Vérifie les débris, les villageois et le chargement des effets.

```
godot --headless --fixed-fps 60 --path . -s tests/graphismes_test.gd
```

Vérifie les graphismes sans écran (environ 390 contrôles) : chaque ennemi, tour, soldat et villageois a son
modèle et ses gestes, chaque bouton son icône, le réglage de qualité est gardé, et le sol est plat sous les
cases à bâtir et la route dans les 10 paysages.

```
godot --headless --path . -s tests/sortie_test.gd
```

Vérifie que le jeu se ferme même si des matières sont encore en préparation pour la carte graphique.

```
godot --headless --fixed-fps 60 --path . -s tests/campaign.gd -- 0 99 4
```

Le joueur de référence (`tests/smart_bot.gd`) joue les niveaux 1 à 100 (vitesse x4) et doit tous
les gagner, en essayant jusqu'à huit stratégies (dépenser vite ou économiser, se passer de
certaines tours) : perdre avec la première est normal. À chaque instant il compare toutes les constructions et améliorations possibles et
choisit la plus rentable (dégâts utiles contre les prochaines vagues × part du chemin couverte ÷
prix), ou dépense tout de suite. Arguments en plus : `-- premier dernier vitesse pv types série`, où `pv` multiplie
les points de vie des ennemis et `types` limite les tours (`archer`, `catapult,poison`…, ou
`simple` pour l'ancien joueur à plan fixe, `all` pour toutes) et `série` change les tirages au hasard.

### Joueurs simulés au comportement humain

```
godot --headless --fixed-fps 60 --path . -s tests/human_campaign.gd -- moyen 0 0 99 10 resultats/moyen_0.jsonl
python3 tools/human_report.py resultats/*.jsonl
```

Arguments : profil (`debutant`, `moyen`, `habitue`), numéro du joueur, premier et dernier niveau,
essais par niveau, fichier de résultats. Le joueur de référence sait si un niveau est *gagnable* ;
ces joueurs-là (`tests/human_bot.gd`) montrent comment un humain le *vit* : ils cliquent avec une
souris simulée, mettent du temps à décider, comparent quelques cases à l'œil, cliquent parfois à
côté, ne connaissent pas les vagues à venir, gagnent et dépensent leurs propres étoiles, et
corrigent leur défense après une défaite. Au 3e échec, ils vont regagner une étoile sur un
niveau déjà terminé avant de réessayer. Leurs réglages sont des hypothèses, pas des mesures
sur de vrais joueurs : les écarts entre niveaux sont plus sûrs que les pourcentages eux-mêmes.
`tools/human_report.py` résume les parties et signale les murs, les pics de difficulté et les
niveaux sans danger.

### Style du code

Le code suit le guide de style GDScript de Godot (ordre des déclarations, noms, retraits),
vérifié par [gdlint](https://github.com/Scony/godot-gdscript-toolkit) avec les réglages de
`.gdlintrc` :

```
pip install "gdtoolkit==4.*"
gdlint scripts tests tools
```

## Équilibrage

Le but : rater, changer de stratégie, puis gagner. La difficulté se règle par mesure, avec les
joueurs simulés au comportement humain. À partir du chapitre 2, le jeu est volontairement **dur** :
un bon joueur (profil `habitue`) gagne environ quatre niveaux sur dix au premier essai et a besoin
d'un peu plus de trois essais en moyenne ; il lui arrive de rester bloqué après huit essais. Ces
niveaux opposent de vraies armées (`crowd_waves` dans `scripts/levels.gd`) : `CROWD` multiplie
chaque type d'ennemi, `crowd_size` fixe le nombre minimal d'ennemis d'une vague (de 12 environ à 40
ou plus à la dernière), et `CROWD_GOLD` règle l'or qu'elles rapportent. Pour alléger tous ces niveaux d'un coup, baisser
`CROWD` et `crowd_size` ou augmenter `CROWD_GOLD`. Les niveaux 1 à 3
restent accueillants, un niveau sur trois est un peu plus facile et le dernier de chaque chapitre
plus dur. Le joueur de référence vérifie que tout est gagnable. Les points de vie de chaque niveau
sont dans `HP_SCALE` (`scripts/levels.gd`) : augmenter une valeur rend le niveau plus dur, la baisser l'allège. Chaque
tour a son rôle, et il faut les associer.

Les monstres, les généraux et les boss gardent cette difficulté. Pour chaque niveau, on a mesuré avant et après
leur arrivée par combien multiplier la vie des ennemis avant que le joueur de référence ne perde, puis
corrigé `HP_SCALE` du même rapport ; les niveaux où il perdait des vies de plus ont été repris un par un.
Sur 19 niveaux à général ou boss, les joueurs `habitue` en gagnent un sur trois du premier coup, comme avant.

Le joueur de référence ne joue qu'avec les tours débloquées au niveau mesuré, et achète des
compétences avec les étoiles qu'un bon joueur aurait à ce moment (2,5 par niveau terminé). Un joueur
qui n'investit pas ses étoiles devra donc recommencer davantage de niveaux.
