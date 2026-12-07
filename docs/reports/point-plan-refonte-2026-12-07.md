# Plan de la refonte des 10 premières minutes (DEC-040, DEC-041)

Préparé par le Studio Director le 2026-12-07, à la demande du créateur : « Je te laisse organiser tout cela pour les différents agents prévus et organiser les tâches selon mon projet. »

Règles qui s'appliquent : 2 agents au plus en même temps ; aucun code de la refonte avant que le créateur valide les maquettes ; rien installé, aucune dépense, aucune clé dans les fichiers ; sons et musique libres de droits seulement (bibliothèque gratuite de Roblox ou sources CC0), rien copié d'un autre jeu.

## Étape A : études et maquettes (aucun code)

| N° | Tâche | Agent | Dépend de | Livrable | État |
|---|---|---|---|---|---|
| A1 | Étude des tycoons et nouvelle économie : skieurs de plus en plus nombreux, boutons au sol, sous-améliorations, arbre de compétences, boosts, récompense quotidienne, chiffres minute par minute sur 25 min | game-economy-designer | — | `docs/design/ETUDE_TYCOONS_ROBLOX.md` | en cours |
| A2 | Maquettes de l'interface : icônes au bord de l'écran, récompense quotidienne, flèche de guidage, boosts, bouton d'achat au sol, nouveau menu de construction (structure), liste des sons | ui-ux | — (les chiffres d'A1 s'ajoutent ensuite) | `docs/ui/REFONTE_UI.md` + `docs/ui/maquettes/refonte.html` | lancé |
| A3 | Nouvelle cinématique d'ouverture : courte, rythmée, qui raconte le début de l'histoire d'Émile et montre le vrai jeu ; planche image par image | narrative-designer | A1 (pour finir sur le 1er bouton) | `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` | après A1 |
| A4 | PNJ modélisés (skieurs, moniteur, Marcel) : planche de style et budget de triangles, sans modèle tant que ce n'est pas validé | art-blender-artist | A2 (style) | fiche dans `docs/ART_BIBLE.md` | après A2 |
| A5 | Musique d'ambiance et sons : choix dans la bibliothèque gratuite de Roblox, liste écoutable | Studio Director | A2 (liste des sons) | `docs/ui/SONS_ET_MUSIQUE.md` | après A2 |

**Validation du créateur** : je lui montre l'économie (A1), puis les maquettes (A2), la cinématique (A3) et le style des PNJ (A4). Rien n'est codé avant son accord.

## Étape B : code (après validation)

| N° | Tâche | Agent |
|---|---|---|
| B1 | Contrats (types) des boutons au sol, sous-améliorations, arbre, boosts, récompense quotidienne | lead-luau-developer |
| B2 | Serveur : boutons au sol, nouvelle courbe de skieurs, sous-améliorations, arbre, boosts, récompense quotidienne, sauvegarde | lead-luau-developer |
| B3 | Interface : HUD à icônes, flèche de guidage, écrans récompense et boosts, nouveau menu de construction | ui-ux |
| B4 | Cinématique, sons, musique, PNJ dans le jeu | lead-luau-developer + art-blender-artist |
| B5 | Tests, sécurité (boosts, récompense quotidienne), performance avec beaucoup de skieurs | qa-engineer |
| B6 | **Construction encadrée (DEC-048)** : spec des emplacements au choix par construction et par vallée (économie + Art pour les repères), contrats et serveur par emplacement (Lead), menu « choisir un emplacement » (ui-ux), migration des objets déjà posés | game-economy-designer, lead-luau-developer, ui-ux, art-blender-artist |

## Étape C : tests

- Test du créateur sur la PS5 (10 premières minutes).
- Test des 5 proches (porte G2, `tests/manual/PORTE_G2_TESTEURS.md`, à mettre à jour), **avant** de reprendre la phase 4.

## Étape D : plus tard (étape à part)

- Grand chalet final construit bloc par bloc et meuble par meuble (murs, sols, canapés…).
- Version Robux des boosts au lancement : prix à valider par le créateur.
