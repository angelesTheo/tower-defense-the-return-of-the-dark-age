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

| Action | Souris | Clavier |
| --- | --- | --- |
| Choisir une tour à construire | bouton du panneau de droite | `1`, `2`, `3` |
| Poser la tour | clic gauche sur une case d'herbe libre | |
| Poser plusieurs tours d'affilée | `Maj` + clic gauche | |
| Sélectionner une tour | clic gauche sur la tour | |
| Améliorer / vendre la tour sélectionnée | boutons du panneau | `U` / `Suppr` |
| Annuler | clic droit | `Échap` |
| Lancer la vague suivante | bouton « Lancer la vague » | `Espace` |
| Vitesse x1 / x2 / x3, pause | boutons en bas du panneau | |

Chaque ennemi tué rapporte de l'or, et chaque vague repoussée donne un bonus.
Un ennemi qui atteint le château coûte des vies (davantage pour les béliers et le boss).
La revente rend 70 % de l'or investi dans la tour.

### Tours (3 niveaux chacune)

- **Tour d'archers** (70 or) : tirs rapides à longue portée, faible contre les armures.
- **Catapulte** (120 or) : lente, dégâts de zone, perce une grande partie de l'armure.
- **Piquiers** (90 or) : courte portée, frappent tous les ennemis proches et les ralentissent.

### Ennemis

Pillards, hommes d'armes, éclaireurs (rapides), chevaliers noirs (très blindés),
béliers (énormes points de vie) et, à la dernière vague, le Seigneur des Ténèbres.

## Organisation du code

- `scripts/game_data.gd` : **tout l'équilibrage** (prix, dégâts, ennemis, vagues, tracé du chemin).
  C'est le fichier à modifier pour ajuster la difficulté.
- `scripts/main.gd` : carte, or, vies, vagues, construction et ciblage.
- `scripts/tower.gd`, `scripts/enemy.gd`, `scripts/projectile.gd`, `scripts/effect.gd` : objets du jeu.
- `scripts/hud.gd` : interface, écran titre, écrans de victoire et de défaite.
- `tests/simulate.gd` : test automatique qui joue des parties entières sans affichage.

- `scripts/sprites.gd` et `scripts/sprite_data.gd` : dessin des sprites et leurs points d'ancrage.
- `scripts/decor.gd` : maisons, arbres, moulin, château.
- `tools/prepare_assets.py` : recadre les sprites Kenney et régénère `sprite_data.gd`.

## Graphismes

Carte vue de dessus avec le pack gratuit [Kenney Medieval RTS](https://kenney.nl/assets/medieval-rts)
(licence CC0, domaine public, voir `assets/LICENSE-Kenney-Medieval-RTS.txt`).
Les images « Retina » (2x) sont dessinées à demi-taille : le rendu reste net,
même en plein écran sur un grand moniteur.

Pour régénérer les sprites après avoir décompressé le pack :

```
python3 tools/prepare_assets.py <dossier kenney_medieval-rts>
```

## Tests

```
godot --headless --fixed-fps 60 --path . -s tests/simulate.gd
```

Le test vérifie la construction, l'amélioration et la revente, qu'une partie sans tour est perdue,
et qu'un joueur automatique simple gagne les 10 vagues.
