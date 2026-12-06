> **EN PAUSE depuis le 2026-12-06 (DEC-008)** : document gardé tel quel, plus mis à jour. Les décisions D1 à D8 de `docs/Decisions.md` priment sur son contenu.

# Écran — HUD de la phase 1

Propriétaire : ui-ux-designer · Version 0.1 · 2026-12-06
Code : `src/client/Controllers/HudController.luau` (données → texte) et `src/client/UI/HudView.luau` (affichage).
Spécification : `docs/design/PHASE1_SPEC.md` §5 · Contrat : `docs/TechnicalArchitecture.md` §8, `src/shared/Types/ClientContract.luau`.

## Objectif
Montrer en un coup d'œil combien le joueur possède et combien sa station rapporte, et lui répondre à chaque achat.

## Données affichées (lecture seule)
| Donnée | Source | Affichage |
|---|---|---|
| État du chargement | attribut `DataState` | « Chargement… » tant que ≠ `"Loaded"` |
| Solde | attribut `Euros` | `12 450 €` |
| Revenu | attribut `IncomePerMinute` | `+1 075 €/min`, bref éclat vert quand il augmente |
| Gain hors ligne | attributs `OfflineEarnings`, `OfflineSeconds` | carte de bienvenue, une fois par session, si > 0 |
| Résultat d'achat | Remote `EconomyFeedback` | toast |

Toutes les valeurs reçues sont vérifiées (type `number` fini, champs présents) ; un message mal formé est ignoré.

## Actions
Aucune action envoyée au serveur en phase 1 (l'achat passe par l'invite de proximité). Seule action locale : fermer la carte de bienvenue.

## Maquette (téléphone paysage)
```
+--------------------------------------------------------------+
| [menu Roblox]        +----------------------+                |
|                      |       12 450 €       |  <- panneau     |
|                      |    +1 075 €/min      |     bleu nuit   |
|                      +----------------------+                |
|                      |▌-600 €               |  <- toast       |
|                      |▌Guichet des forfaits…|     (succès)    |
|                      +----------------------+                |
|                      |▌Il manque 200 €      |  <- toast       |
|                      |▌Disponible dans ≈ 1 m|     (refus)     |
|              +------------------------------+                |
|              |         Bon retour !         |  <- carte       |
|              | Pendant ton absence, ta      |     (contour or)|
|              | station a gagné 3 120 €.     |                 |
|              | Absence prise en compte : 2 h|                 |
|              |        [  Continuer  ]       |                 |
|              +------------------------------+                |
| (joystick)                                       (saut)      |
+--------------------------------------------------------------+
```
Le panneau et les toasts sont en haut au centre, dans la zone sûre (`CoreUISafeInsets`), loin du joystick et du bouton de saut. La carte est centrée, sans voile : la caméra et le déplacement restent utilisables.

## États
| État | Panneau | Toasts | Carte |
|---|---|---|---|
| Chargement | « Chargement… » / « Ta station se prépare » | — | — |
| Chargé | solde + revenu | à la demande | si gain hors ligne > 0 |
| Erreur de chargement | le serveur renvoie le joueur (message Roblox) ; aucun état UI | — | — |
| Remote indisponible | solde et revenu fonctionnent, pas de toasts (`warn` en console) | — | — |

Toasts : 3 au maximum (le plus ancien disparaît), le plus récent en haut. Succès 3 s, refus 4,5 s. Carte : fermeture par bouton, B (manette) ou automatiquement après 15 s.

## Navigation manette
Rien de sélectionnable hors de la carte. Quand la carte s'ouvre et que la dernière entrée est une manette, « Continuer » reçoit la sélection ; A valide, B ferme. La sélection est rendue à la fermeture.

## Limites de longueur des textes (pour le narrative-designer)
Mesurées en caractères, espaces et montants compris (`src/client/UI/Strings.luau`).
| Texte | Max | Actuel |
|---|---|---|
| Chargement (ligne solde) | 14 | « Chargement… » |
| Chargement (ligne revenu) | 28 | « Ta station se prépare » |
| Titre de toast | 24 | « Il manque 200 € » |
| Détail de toast | 48 | « Guichet des forfaits : niveau 1 », « Disponible dans ≈ 1 min 26 s » |
| Titre de carte | 24 | « Bon retour ! » |
| Corps de carte | 90 | « Pendant ton absence, ta station a gagné {montant}. » |
| Note de carte | 40 | « Absence prise en compte : {durée} » |
| Bouton | 12 | « Continuer » |
Les noms d'éléments viennent de `Config.Economy` (`DisplayName`) : au plus 22 caractères pour tenir dans le détail d'un toast.

## Hors périmètre de cette version
Ligne d'objectif du tutoriel (attend ProgressionService), texte flottant au-dessus de l'élément acheté (le toast « -150 € » le remplace pour l'instant), boutons Construire et Menu (phase 2).

## Vérification
Non testé dans Studio à ce jour. À faire : Device Simulator (téléphone paysage type iPhone 14, tablette, console 1080p), puis test manette (B ferme la carte), puis option « Réduire les animations ».
