# The Return of the Dark Age

Jeu tower defense original sur le thème du Moyen Âge, développé avec **Godot 4** (GDScript).
Les armées du Seigneur des Ténèbres marchent sur votre château : construisez des tours
le long du chemin et tenez 10 vagues.

![Capture d'écran](docs/capture.png)

## Lancer le jeu

1. Installer [Godot 4.3](https://godotengine.org/download) ou plus récent (version standard, pas .NET).
2. Ouvrir Godot, cliquer sur **Importer** et choisir le fichier `project.godot` de ce dossier.
3. Appuyer sur **F5** (ou le bouton ▶) pour jouer.

## Comment jouer

La page d'accueil propose **Jouer**, **Tutoriel** (8 étapes guidées : choisir, poser et améliorer une tour,
lancer une vague…) et le réglage du volume, mémorisé d'une partie à l'autre.

| Action | Souris | Clavier |
| --- | --- | --- |
| Choisir une tour à construire | bouton du panneau de droite | `1`, `2`, `3`, `4` |
| Poser la tour | clic gauche sur une case d'herbe libre | |
| Poser plusieurs tours d'affilée | `Maj` + clic gauche | |
| Sélectionner une tour | clic gauche sur la tour | |
| Améliorer / vendre la tour sélectionnée | boutons du panneau | `U` / `Suppr` |
| Annuler | clic droit | `Échap` |
| Lancer la vague suivante | bouton « Lancer la vague » | `Espace` |
| Vitesse x1 / x2 / x3, pause | boutons en bas du panneau | |
| Régler le volume de la musique | curseur « Musique » (accueil et panneau) | |
| Couper / remettre la musique | | `M` |

Chaque ennemi tué rapporte de l'or, et chaque vague repoussée donne un bonus.
Un ennemi qui atteint le château coûte des vies (davantage pour les béliers et le boss).
La revente rend 70 % de l'or investi dans la tour.

### Tours (3 niveaux chacune)

- **Tour d'archers** (70 or) : tirs rapides à longue portée, faible contre les armures.
- **Catapulte** (120 or) : lente, dégâts de zone, perce une grande partie de l'armure.
- **Piquiers** (90 or) : courte portée, frappent tous les ennemis proches et les ralentissent.
- **Alchimiste** (100 or) : fioles de poison en petite zone, dégâts continus qui ignorent l'armure.

### Ennemis

Pillards, hommes d'armes, éclaireurs (rapides), chevaliers noirs (très blindés),
béliers (énormes points de vie) et, à la dernière vague, le Seigneur des Ténèbres.

L'armée des Ténèbres est animée (course, marche, chute) : squelettes du pack
[KayKit Skeletons](https://kaylousberg.itch.io/kaykit-skeletons) de Kay Lousberg pour les pillards,
hommes d'armes, éclaireurs et le Seigneur (mage squelette géant), et
[chevalier animé de Quaternius](https://quaternius.itch.io/lowpoly-animated-knight), assombri,
pour les chevaliers noirs (tous deux CC0).

## Organisation du code

- `scripts/game_data.gd` : **tout l'équilibrage** (prix, dégâts, ennemis, vagues, tracé du chemin).
  C'est le fichier à modifier pour ajuster la difficulté.
- `scripts/main.gd` : carte, or, vies, vagues, construction et ciblage.
- `scripts/tower.gd`, `scripts/enemy.gd`, `scripts/projectile.gd`, `scripts/effect.gd` : objets du jeu.
- `scripts/hud.gd` : interface, page d'accueil, volume, écrans de victoire et de défaite.
- `scripts/tutorial.gd` : tutoriel guidé ; `scripts/settings.gd` : réglages sauvegardés.
- `scripts/map_builder.gd` : construction 3D de la carte (route, forêts, collines, château, camp ennemi).
- `scripts/models.gd` : chargement des modèles Kenney (`assets/models/td` et `assets/models/castle`).
- `scripts/ambient.gd` : animations de décor (feux de camp et fumée).
- `scripts/mesh_kit.gd` : petites formes en code (soldats, piquiers, ombres sous les unités).
- `tests/simulate.gd` : test automatique qui joue des parties entières sans affichage.

## Graphismes

Jeu en **3D low-poly** vu de trois quarts, avec les packs gratuits
[Kenney Tower Defense Kit](https://kenney.nl/assets/tower-defense-kit),
[Kenney Castle Kit](https://kenney.nl/assets/castle-kit) et
[Kenney Mini Forest](https://kenney.nl/assets/mini-forest) (licence CC0, domaine public,
voir `assets/models/LICENSE-*.txt`). Les modèles utilisent des couleurs unies, sans texture :
l'image reste nette quelle que soit la résolution. La caméra plonge assez pour que les tours,
volontairement basses, ne cachent jamais le chemin.

Le décor suit quelques règles de mise en scène : une forêt dense encadre le plateau (avec des
clairières), le premier plan reste bas, de petites scènes racontent quelque chose (camp des
Ténèbres, bûcherons, champ de tir, mare, cabane de guet, éperon rocheux) et de larges clairières
restent libres le long du chemin pour construire. Les petits détails posés sur l'herbe
disparaissent quand on construit une tour à leur place.

## Musique

La musique d'ambiance (`assets/audio/ambiance.ogg`) est une composition originale entièrement
synthétisée par `tools/compose_music.py` (luth, flûte, cordes, bourdon, tambour), sans échantillon
externe. Pour la régénérer après avoir modifié la partition :

```
python3 tools/compose_music.py assets/audio/ambiance.ogg
```

## Tests

```
godot --headless --fixed-fps 60 --path . -s tests/simulate.gd
```

Le test vérifie la construction, l'amélioration et la revente, qu'une partie sans tour est perdue,
et qu'un joueur automatique simple gagne les 10 vagues.
