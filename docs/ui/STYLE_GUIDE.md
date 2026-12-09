# Charte d'interface — Mountain Empire Tycoon

Propriétaire : ui-ux · Relecteurs : art-blender-artist (charte), lead-luau-developer (code) · Version 0.2 · 2026-12-06
Statut : **proposition, à valider avec l'Art puis par le propriétaire** (DEC-009, D10). Remplace la v0.1 mise en pause par DEC-008.
**2026-12-09 (DEC-076)** : le créateur a choisi le style « Carnet de Steve » pour toutes les interfaces : voir `STYLE_CARNET_EMILE.md`. Cette charte « Nuit de chalet » reste valable pour les écrans pas encore migrés (ordre de migration : `STYLE_CARNET_EMILE.md` §7) ; ses règles d'accessibilité, de zone sûre et de manette restent.
Base : skill `interface-jeux-roblox` (manette PS5 d'abord), **avec une charte propre à Mountain Empire** (aucune couleur, police ni forme reprise d'un autre jeu). Style de référence : `docs/ART_BIBLE.md` §1, §2, §15.

## 1. Idée directrice : « Nuit de chalet »
Le décor est la vedette : neige froide et bleutée. L'interface reprend le **contraste signature** de l'Art Bible : panneaux **bleu nuit translucides** (le froid) et accents **chauds de lanterne** (le bois, les fenêtres éclairées). Peu d'éléments permanents, coins arrondis, icônes blanches, textes courts lisibles à 2-3 m.
1. **Manette PS5 d'abord**, puis PC, puis mobile. Tout se fait à la croix, aux boutons et aux sticks.
2. **Jamais la couleur seule** : couleur + icône ou symbole + mot (refus : contour rouge + « Impossible : … »).
3. **Toujours une prochaine chose à faire** à l'écran (DEC-018, DEC-020).
4. **L'interface affiche, le serveur décide** : aucun calcul d'argent dans `src/client/UI`.

## 2. Palette (`UI.Theme`, à créer)
| Nom | Valeur | Usage |
|---|---|---|
| Nuit | `#1B2A4E`, transparence **0,1** (panneaux avec texte), 0,2 au plus (décor) | Fond de tous les panneaux |
| Nuit profonde | `#0E1830` | Contour des textes flottants, ombres, fond des fenêtres modales (transparence 0,1) |
| Neige | `#F4F7FB` | Texte principal, icônes |
| Givre | `#C9D6EA` | Texte secondaire, éléments inactifs |
| Lanterne | `#FFB65C` | **Sélection manette** (contour), ligne d'état de la station, accent chaud |
| Or | `#FFC857` | Récompenses, étoiles, primes |
| Sapin clair | `#6EE09A` | Gains, validation, « Station ouverte » |
| Signal | `#FF9A93` (texte) / `#FF6B6B` (contours) / `#C8282E` (fonds) | Refus, danger |
| Glacier | `#8FD3FF` | Informations, aperçu de construction, guide |
| Pistes | Verte `#2FA84F` ● · Bleue `#2F6FD6` ■ · Rouge `#D63A3A` ▲ · Noire `#1A1A1A` ◆ (contour Neige) | Toujours avec le symbole et le mot |

Contrastes calculés (formule WCAG, non mesurés en jeu) sur le panneau Nuit à transparence 0,1 posé devant la neige `#F4F7FB` : Neige 9,8:1, Givre 7,2:1, Lanterne 6,1:1, Or 6,8:1, Sapin clair 6,4:1, Glacier 6,5:1, Signal texte 5,2:1. Plancher visé : 4,5:1. **À transparence 0,2 (HUD actuel), Signal `#FF6B6B` tombe à 2,8:1 et l'ancien Givre `#A9B8D0` à 3,8:1** : d'où ces corrections, à reporter dans `HudController` (Lead).
**Mode daltonien** : les couleurs de pistes changent selon le type choisi (valeurs à fixer avec l'Art), les symboles ● ■ ▲ ◆ restent toujours affichés.

## 3. Typographie
- **Builder Sans** (police de Roblox, aucun import) : Bold pour montants, titres et boutons ; Medium pour le texte courant. `Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)`. Le HUD actuel utilise Gotham : à migrer au fil des écrans.
- **Montserrat ExtraBold** (police Roblox) réservée aux grands titres (écran titre, cinématiques, paliers).
- Tailles de référence pour 1280 × 720 (mises à l'échelle par `UIScale`) : titre 40, sous-titre 30, texte 24, petit texte 20. **Plancher 18** (lisible à 2-3 m sur télé 1080p). `TextScaled` + `UITextSizeConstraint` partout ; `GuiService.PreferredTextSize` agrandit ces valeurs.
- Montants : toujours `Format.Money` → « 1 250,00 € ». Gains « +5,00 € » en Sapin clair, débits « -71,60 € » en Neige (un achat est une bonne nouvelle, pas une perte).

## 4. Formes, tailles, mouvement
- Coins : `UICorner` 12 % de la hauteur pour les petits éléments, 16 px équivalents pour les panneaux.
- Mise en page **en tailles relatives** (Scale) dessinée en 1280 × 720, puis `UIScale` global : facteur `min(largeur / 1280, hauteur / 720)`, × 1,1 quand la manette est l'entrée principale sur grand écran (`GuiService:IsTenFootInterface` est dépréciée : détection à confirmer avec le Lead).
- Cibles : boutons tactiles ≥ 48 × 48 px réels ; boutons manette ≥ 64 px de haut en référence 720.
- Sélection manette : contour Lanterne 3 px (`UIStroke`) + agrandissement 5 % ; jamais seulement un changement de couleur de fond.
- Mouvement : apparitions 0,15-0,2 s (Quad Out) ; « pop » de retour d'action (`GAME_FEEL.md`) ; aucune animation en boucle sur le HUD. **Réduire les mouvements** (Roblox) : apparition directe, ni pop ni secousse.

## 5. Zone sûre télévision
- `ScreenGui.ScreenInsets = CoreUISafeInsets` (déjà fait par le HUD) **plus** une marge de 5 % par bord quand la manette est l'entrée principale (3 % sinon) : rien d'essentiel au-delà.
- Coin haut gauche laissé libre près du bouton du menu Roblox ; pas de fenêtre de chat sur console.
- Rien d'essentiel tout en bas sur mobile (joystick, saut) : la barre de construction reste au-dessus.

## 6. Icônes de boutons
| Appareil | Affichage | Source |
|---|---|---|
| Manette PS5 / Xbox | Icône officielle du bouton + nom en clair au début (« Croix », « R1 ») | `UserInputService:GetImageForKeyCode` (via `InputController.GetKeyImage`) ; repli : nom du bouton |
| Clavier-souris | Touche dessinée : carré arrondi Neige 2 px, lettre en Builder Sans Bold (« B », « Clic ») | Interface du jeu |
| Tactile | Aucune icône de touche : le bouton à l'écran porte le mot (« Valider », « Conseillé ») | Interface du jeu |

Noms PS5 en français : Croix, Rond, Carré, Triangle, L1, R1, L2, R2, croix directionnelle (haut, bas, gauche, droite), stick gauche, stick droit. Aides complètes au début (guide et 3 premières sessions), puis icônes seules selon le réglage « Aides de touches ».

## 7. États standard
| État | Traitement |
|---|---|
| Chargement | « Chargement… », jamais de valeur inventée |
| Succès | Message bref + retour d'action (`GAME_FEEL.md`) |
| Refus | Contour Signal + « Impossible : » + la raison et quoi faire ; secousse légère |
| Récompense | Or + pop + son (prime, étoile, cadeau) |
| Vide | Une phrase qui dit quoi faire (« Rien à améliorer ici : vise ta location, ton café ou ton téléski. ») |

## 8. À valider
- Avec l'Art (art-blender-artist) : palette (Lanterne et Or proches : à distinguer davantage ?), symboles de pistes, couleurs du mode daltonien, icônes blanches du futur menu latéral (Art Bible §15).
- Par le propriétaire : nom et esprit de la charte, polices.
