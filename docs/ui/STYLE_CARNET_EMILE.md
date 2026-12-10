# Style d'interface « Carnet de Steve » (DEC-076)

Propriétaire : ui-ux · Relecteurs : art-blender-artist (matières, icônes), lead-luau-developer (code) · Version 0.3 · 2026-12-09
Référence : `assets/references/objets/101_interface-carnet-emile_CHOISIE.jpg` (planche 101, choisie par le créateur). **Remplace** la consigne « garder l'interface actuelle » et, écran par écran, la charte « Nuit de chalet » (`STYLE_GUIDE.md`). On ignore les annotations de la planche (bulles bleu nuit, encadré « Détails des éléments ») et le nom écrit en haut.
Statut du lot 1 : fusionné dans prototype-d3 et **vu en Play** (PC, 2026-12-09) ; correctifs 1b (colonne, Paramètres, chat, Or d'encre, billet vert) : **générés** (`stylua --check`, `rojo build`), pas encore vus en Play.

## 1. Intention
Un carnet de montagne tenu à la main : **papier crème texturé, cuir brun surpiqué, coins et détails en laiton brossé, chiffres à l'encre (et dorés sur le cuir), titres manuscrits, teintes naturelles**. Le décor reste la vedette : **tout est plus petit que sur la planche**, la zone centrale reste dégagée. Règles inchangées : manette PS5 d'abord, lisible à 2-3 m, zone sûre télé, jamais la couleur seule, aucune fonction perdue.

## 2. Couleurs (`src/client/UI/CarnetTheme.luau`)
| Jeton | Valeur | Usage |
|---|---|---|
| Paper / PaperLight / PaperShade / PaperEdge | `#F2E4C4` / `#FAF1DC` / `#E2CDA0` / `#C9AE7C` | Faces des plaques, cœur des médaillons, étiquettes (dégradé lumière → ombre) |
| Leather / LeatherLight / LeatherDark | `#6E4326` / `#8C5833` / `#45281A` | Bords des plaques, médaillons, cartouches |
| Stitch | `#EBD7A8` | Fil de la surpiqûre, texte crème sur le cuir |
| Brass / BrassLight / BrassDark | `#B8924A` / `#E6CC80` / `#7C5C26` | Coins, anneaux, rivets (dégradé en biais = laiton brossé) |
| Ink / InkSoft | `#2F2216` / `#5C4632` | Chiffres et titres / texte secondaire sur le papier |
| GoldInk | `#74500C` (assombri : `#8A5F0E` = 4,48:1, refusé par le test) | **Texte** doré sur le papier (étoiles gagnées, primes) ; l'or clair (Brass, Gold) reste pour les filets et le décor |
| Gold / GoldDeep | `#E8B840` / `#C08A22` | Doré sur le cuir, contour de la plaque d'argent pendant la Fête |
| ForestInk / RedInk / LockedInk | `#2F6B2A` / `#A3322A` / `#6B6255` | Gains / refus (toujours avec « Impossible : » + icône) / verrouillé (toujours avec cadenas + raison) |
| RepFill / LevelFill | `#D9A531` / `#4E8A3E` (+ teinte claire en dégradé) | Petite barre de réputation (or) / de niveau (vert sapin) |
| Selection | `#FFD27A`, 3 px + agrandissement 5 % | Sélection manette dans les fenêtres (lot 3) |

Contrastes calculés (WCAG, non mesurés en jeu ; vérifiés par `tests/unit/Carnet1.spec.luau`) : Encre sur Papier 12,2:1 ; Encre douce 7,0:1 ; Or d'encre 5,8:1 ; Vert d'encre 5,1:1 ; Rouge d'encre 5,5:1 ; Gris verrou 4,8:1 ; Fil sur Cuir 5,9:1 ; Or sur Cuir 4,6:1. **Le papier seul sur la neige ne se voit pas (1,2:1)** : tout élément de papier a un bord de cuir (Cuir sur neige 7,8:1).

## 3. Polices (gratuites, fournies par Roblox, aucun import)
| Rôle | Police | Pourquoi |
|---|---|---|
| Titres, étiquettes, cartouches (« écriture manuscrite ») | **Kalam Bold** (`rbxasset://fonts/families/Kalam.json`) ; repli : Patrick Hand | La plus proche d'une écriture à la main **qui reste lisible** à 2-3 m (Indie Flower et Permanent Marker sont trop fines ou trop grasses) |
| Chiffres (argent, réputation, niveau) | **Merriweather Bold** | Chiffres d'imprimerie « à l'encre », larges, très lisibles |
| Texte courant | Builder Sans Medium / Bold | Déjà partout, lisible ; étoiles ★ ☆ rendues |
Tailles (référence 1280 × 720, `UIScale`) : chiffres 26, étiquettes 18 (**plancher 18**), titres de fenêtre 30, texte 22. Étiquettes en capitales écrites dans `Strings.Carnet` (13 caractères au plus).

## 4. HUD (lot 1 codé)
> **4e essai du créateur sur PS5 (2026-12-10)** : l'argent est seul en haut au centre, plus grand (320 × 60, chiffres 40) ; réputation et niveau sont compacts en haut à droite ; la planche du Réveil et le prochain achat tiennent sur **une ligne fine** sous l'argent ; la Carte a sa touche (R3 / M). Détail et positions avant / après : `HUD.md` §9, qui prime sur le schéma ci-dessous.

### 4.1 Emplacements
```
+--------------------------------------------------------------------------------+
| [Roblox ≡ 💬](⚙)       [💵 1 250,00 €] [★ 61 ★★★☆☆] [NIV. 14]                 |
|           PARAMÈTRES     ( 21 SKIEURS )  (RÉPUTATION)  (120 / 300 XP)          |
|                              barre ▬▬▬▬     barre ▬▬▬                        [🎉] |
|   (🎁)                [ planche du Réveil / objectif : sous la bande ]   [👟] |
|  CADEAUX                         [ prochain achat ]                            |
|   (🔨🔒)                         [ message ]                                    |
| CONSTRUIRE                                                                     |
|   (🗺)                     zone de jeu dégagée                                 |
|   CARTE                                                                         |
|   (🌲)                                                                          |
| AMÉLIORATIONS                                                                   |
|   (📖)                                                                          |
|  QUÊTES                                                                         |
| [Guide des Neiges]          [Carré] Acheter · 20 €          (barre d'objets : lot 2) |
+--------------------------------------------------------------------------------+
```
- **Paramètres** : barre de Roblox présente (PC, mobile) : juste après la zone des boutons de Roblox (`GuiService.TopbarInset`, + 12 px réels), **même taille (44 px réels) et même milieu de ligne** que ces boutons, jamais à moins de 4 px réels du haut ; étiquette à l'échelle du médaillon, **dessous**. Sans barre (console, hauteur < 24 px) : médaillon de 64 px dans la zone sûre (64, 36).
- **Plaques du haut** (argent 212, réputation 196, niveau 140, écart 12, hauteur 44 ; cartouche de cuir de 22 qui passe sous la plaque) : centrées, alignées sur le milieu de Paramètres, jamais à gauche de son étiquette. Réputation : valeur, étoiles gagnées (DEC-068 : 5), **petite barre vers la prochaine étoile** (seuils 50, 65, 80, 88, 95 ; toutes les étoiles : pleine ; réputation sous le seuil acquis : vide). Niveau : « NIV. 14 », **petite barre d'XP**, cartouche « 120 / 300 XP » ; caché tant que le niveau vaut 0.
- **Colonne gauche** (corrigée après le Play du 2026-12-09) : médaillons ronds de **64 px** (disque de laiton, cuir à 84 %, cœur de papier à 60 % : rien ne dépasse du cadre), **étiquette toujours visible, SOUS le médaillon** (écart de 10 % du diamètre : la pastille de touche ne la touche plus), devant tout. Écart de 10 px entre les cases. Haut de la colonne : sous la bande du haut **et sous la fenêtre du chat de Roblox** (PC, mobile : `ChatWindowConfiguration.AbsolutePosition / AbsoluteSize`, sinon estimation prudente ; jamais sur console). Écran bas : l'écart descend à 4 px, puis le diamètre jusqu'à 48 px ; les étiquettes restent à 18 px. La ligne du Guide des Neiges passe à droite de la colonne, au-dessus de l'invite. Pastille = sceau de cire rouge ; glyphe de la touche en bas à droite ; cadenas en haut à gauche si verrouillé.
- Tout ce qui se posait en haut au centre (planche du Réveil, objectif du sommet ou de l'histoire, prochain achat, message, cartes de l'histoire et du Guide) **descend sous la bande du haut** (`RefonteHud.TopBandBottom` couvre maintenant la bande).

### 4.2 Correspondance de chaque élément du HUD actuel
| Élément actuel (`UI/RefonteHud`) | Nouvelle place | Lot |
|---|---|---|
| Solde (bas gauche, pièce d'or) | Plaque **argent** en haut au centre, **billet vert** (choix du créateur, 2026-12-09 ; clé `MoneyCoin` gardée) ; billets volants vers elle ; contour doré pendant la Fête | 1 ✔ |
| Skieurs présents (au-dessus du solde) | Cartouche sous l'argent « 21 SKIEURS », « +3 » dessous 2 s | 1 ✔ |
| Étoiles (haut droite) | Plaque **réputation** : valeur + ★★★☆☆ + barre + cartouche « RÉPUTATION » | 1 ✔ |
| Niveau + barre d'XP (haut droite) | Plaque **niveau** + barre + cartouche XP ; « +14 XP » et « Niveau 5 ! » inchangés | 1 ✔ |
| Paramètres (colonne gauche, croix bas / P) | **À côté des boutons de Roblox**, mêmes touches | 1 ✔ |
| Cadeau du jour (croix droite / R) | Case 1 de la colonne « **CADEAUX** » tant que la Boutique n'existe pas ; ensuite case « BOUTIQUE » avec un onglet Cadeaux | 1 ✔ |
| Construire (bas droite, Triangle / B, visible après le carnet) | Case 2 « **CONSTRUIRE** », visible dès le début, **verrouillée** avant le carnet de Steve (pression : « Construire s'ouvre avec le carnet de Steve : achète d'abord les boutons au sol. ») | 1 ✔ |
| — (n'existait pas) | Case 3 « **CARTE** » : ouvre Ma station sur l'onglet **Guide** (« Y aller ») en attendant une vraie carte ; pas de touche de manette | 1 ✔ |
| Ma station (croix haut / N) | Case 4 « **AMÉLIORATIONS** » (même fenêtre : Arbre, Équipe, Station, Guide, Chalet, Village) | 1 ✔ |
| Journal (croix gauche / J) | Case 5 « **QUÊTES** » (même journal) | 1 ✔ |
| Boosts Fête ×2 / Vitesse, Vitesse ×2 du début, Coup de feu (colonne droite) | Restent à droite (la colonne s'allège : étoiles et niveau sont partis) ; restylés en médaillons | 2 |
| Planche du Réveil, prochain achat, objectif long | Haut centre **sous la bande** (déjà fait au lot 1), restylés en papier | 2 |
| Message (carte `MessageCard`) | Sous la bande (fait), restylé en papier : fiche de papier opaque, bord de cuir, signet + anneau de la famille, titre en Kalam, texte à l'encre (refus en rouge d'encre) ; sert aussi aux répliques de Marcel et à la bannière des cinématiques | 2 ✔ |
| Invite « [Carré] Acheter · 20 € » | Bas centre, au-dessus de la barre d'objets | 2 |
| Guide des Neiges en visite | Bas gauche (fait), restylé | 2 |
| Barre d'objets (planche) + « STATION : OUVERTE » (bas droite) | À créer à partir du plateau de construction et de l'attribut `StationOpen` | 2 |

**Ce qui manque** : la **Boutique** n'existe pas (Robux : validation du créateur, D11 interdit de vendre bonus ou multiplicateurs) ; la **Carte** n'existe pas (l'onglet Guide la remplace) ; aucune touche de manette libre pour la Carte.

### 4.3 Touches
Croix droite / R : Cadeaux · Triangle / B : Construire · croix haut / N : Améliorations · croix gauche / J : Quêtes · croix bas / P : Paramètres · **R3 / M : Carte** (2026-12-10, `HUD.md` §9.4). Aucun élément du HUD n'est sélectionnable (touches directes, `SelectedObject` jamais volé au jeu).

## 5. Formes et tailles
Coins : plaque 8 px, papier 4, étiquettes 5 ; coins de laiton 10 × 10 avec rivet. Contours : cuir 2 px (`LeatherDark`), anneau de laiton = disque de laiton (8 % du diamètre) sous le cuir, surpiqûre provisoire = trait de 1 px couleur fil à 35 % de transparence, à 3 px du bord (un seul `UIStroke` par objet). Barres : 6 px, fond `PaperShade` cerclé d'encre. Zone sûre : 64 × 36 px de référence (5 %). Mouvement : barres en 0,3 s, pop au déverrouillage ; **Réduire les mouvements** : valeurs directes.

## 6. Images à demander à l'Art (et comment les poser)
Déjà livré (commit `ab176a8` de prototype-d3, **pas encore envoyé sur Roblox**) : 14 icônes (Gift, Journal, Station, Settings, Build, Party, Speed, Coin, Skier, Flake, Lock, Star, Notebook, Lantern) et le **médaillon vide** `MET_Icon_Medallion.png`.
**Pose dès que les `rbxassetid` arrivent** (Studio Director, envoi Open Cloud) : `image = "rbxassetid://…"` dans `src/client/UI/Icons.luau` pour chaque clé ; `MoneyCoin` (l'argent) reçoit l'id du **billet vert** `MET_Icon_Banknote.png` (à dessiner par l'Art ; d'ici là, rectangle vert arrondi dessiné en UI, `makeBanknote`) ; la pièce au sapin (`Coin`) reste pour les autres usages ; l'id du médaillon va dans `CarnetTheme.Assets.Medallion.image` : le médaillon devient l'image pleine taille, l'icône se pose dessus à **58 % du diamètre** (fiche de l'Art : 55 à 60 %), sans autre retouche d'écran.
À demander (classé) :
1. **Billet vert** `MET_Icon_Banknote.png` (argent du HUD, choix du créateur du 2026-12-09), puis **icônes Map** (carte pliée) et **Boutique** (panier), même procédé (`tools/blender/render_hud_icons.py`).
2. **Papier crème** 256 × 256 (bords nets, 9 parties, centre 24-232) → `Assets.Paper`.
3. **Cuir surpiqué** 256 × 256 (points de couture visibles, 9 parties, centre 20-236) → `Assets.Leather`.
4. **Coin de laiton** 64 × 64 (haut gauche, tourné pour les 3 autres) → `Assets.BrassCorner`.
5. **Étiquette de papier** 128 × 64 (9 parties) → `Assets.Tab`.
6. En option : icônes « Améliorations » (étoile + flèche, comme la planche) et « Quêtes » (parchemin) si le créateur préfère aux icônes Station (sapin) et Journal (livre) déjà livrées.

## 7. Ordre de migration et estimation (heures d'agent, Play du Studio Director en plus)
| Lot | Écrans | Heures |
|---|---|---|
| 1 ✔ | Thème, Paramètres, plaques du haut, colonne de médaillons | 5 |
| 2 (message ✔ 2026-12-09) | Reste du HUD : boosts, planche du Réveil, prochain achat, objectif, **message (`MessageCard` : fait)**, invite, Guide des Neiges, barre d'objets, état de la station | 6 |
| 3 (base + sous-améliorations ✔ 2026-12-09) | Fenêtre de base (**`CarnetKit.DressWindow`, `DressButton`, `DressKeyBadge`, `Cartouche`, `DressTrack`, `ButtonColors` : faits**, tirés du carrousel) → Cadeau du jour, Améliorations, **sous-améliorations (`UpgradePanel` : fait, pastilles `StepBar` palette "Carnet")** | 6 |
| 4 | Onglets de Ma station : Arbre, Équipe, Station, Guide, Chalet, Village | 8 |
| 5 (carte de retour ✔ 2026-12-09) | Histoire : journal, cartes, invites des vestiges, répliques de Marcel (carte `MessageCard` : faite), Guide des Neiges, **carte de retour (`OfflineCard` : faite)**, sous-titres | 7 |
| 6 | Paramètres (et mode geek) | 6 |
| 7 | Construction et panneaux au sol : plateau, catalogue, nuancier, dameuse, plaques et bulles ; **plaque d'achat au sol unique (DEC-079)**, **les pas au sol de guidage ne changent pas** | 10 |
| 8 (carrousel ✔ 2026-12-09) | Prise en main (carrousel : fenêtre, boutons, aides de touches, sélection, zone des mini-scènes en papier, tuiles café et téléski en cuir + papier, jauge, pastilles `StepBar` palette "Carnet", arbre ; **fait**), textes flottants, retrait de l'ancienne charte | 5 |
| — | Pose des textures et icônes de l'Art quand les ids arrivent | 2 |
| | **Total** | **≈ 55 h** (≈ 50 h restantes) |

### 7.1 Écrans encore en « Nuit de chalet » qui s'ouvrent dans les 10 premières minutes (relevé du 2026-12-09)
Classés par ordre d'apparition probable ; à migrer avec `CarnetKit.DressWindow` / `DressButton` / `Cartouche` (même procédé que la carte de retour).
1. `CinematicOverlay` : indice « Passer » et sous-titres de la cinématique d'arrivée (la bannière « Une lettre de Steve » est déjà en papier via `MessageCard`).
2. `RefonteHud` (lot 2) : planche du Réveil, prochain achat, invite « [Carré] Acheter · 20 € » (fond Nuit), boosts Fête / Vitesse.
3. `PadGuide` : prochain achat et flèche au bord de l'écran (les pas au sol ne changent pas).
4. `HeritagePrompt` : invite « Réparer / Dégager » près des vestiges, confirmation avant de dégager (buvette, mission 1.2).
5. `CounterPrompt` : bulle du premier client, file « +4 », invite « [Carré] Encaisser ».
6. `StoryHud` : ligne de la mission en cours et révélation des trouvailles de Steve (enveloppe).
7. `DailyGift` : fenêtre « Cadeau du jour » (7 jours) et boosts gratuits (fenêtre `RefonteKit.Window` : lot 3, la plus simple à suivre).
8. `SpotPads` : invite « [Carré] Construire ici » et fenêtre des objets de la famille (après le carnet).
9. `StoryJournal` (Quêtes, J) et `StationMenu` avec ses onglets (`SkillTreeView`, `CrewView`, `StationBoardView`, `GuideView`) : ouverts par la colonne de médaillons dès le début.
10. `SettingsScreen` (lot 6) : l'écran lui-même ; et `BuildTray` / `BuildCatalog` / `BuildWorld` (lot 7) dès que Construire s'ouvre.

**Avancement du 2026-12-09 (statut : généré, `stylua --check` et `rojo build` passent, pas encore vu en Play)** : n° 1 à 8 faits, n° 9 fait pour `StoryJournal` seulement.
- Nouvelle brique `CarnetKit.DressPanel(frame, edge?, thickness?)` : panneau existant (Nuit, bois, « Glow ») en papier opaque bordé de cuir (laiton pour ce qui invite à agir), un seul UIStroke. Règle pure `CarnetRules.DayCard` (cartes du cadeau du jour), testée par `Carnet1.spec`.
- `CinematicOverlay` : indice « ◯ Passer » en étiquette de cuir sombre au fil crème (bouton tactile pareil) ; sous-titres (lignes du bas, indice de touche) en encre couleur fil au contour de cuir, sous-titre du logo en laiton clair. La police des mots animés ne change pas (largeurs mesurées par `GetTextSize`, qui ne connaît que les `Enum.Font`).
- `PadGuide` : panneau de prix au-dessus des plaques en papier opaque, contour d'état (vert = prête, or foncé = maintien, laiton = trop chère, gris = verrouillée, toujours avec le mot et le cadenas) ; flèche de bord en médaillon de cuir à cœur de papier ; chevron or cerclé de cuir.
- Glyphes de manette posés sur le papier (`HeritagePrompt`, ligne de mission) : sur une pastille de cuir sombre (glyphes clairs illisibles sur le papier).
- ~~Reste : `StationMenu` et ses onglets, puis n° 10.~~

**Avancement du 2026-12-09, suite (statut : généré, `stylua --check`, `rojo build` et `check_top_locals` passent, pas encore vu en Play)** : **n° 9 et 10 faits** ; toute la liste du §7.1 est migrée.
- Procédé pour les gros écrans écrits en « Nuit de chalet » : `local C = CarnetTheme.FromNight` (mêmes clés que `Theme.Colors`, valeurs du carnet : Nuit → papier, Neige → encre, Lanterne → or d'encre, Bois → cuir, etc.) **et** `CarnetKit.DressLive(racine)`, qui habille ce qui existe et ce qui est créé ensuite (lignes reconstruites, cartes) : fond papier opaque, contour en cuir, encre choisie selon le fond **réel** (`CarnetRules.TextRole` / `InkFor` : encre claire sur cuir, encre sombre sur papier ; contraste ≥ 4,5:1). Nouvelle encre `BlueInk` (#245A86, 5,8:1 sur le papier) pour l'ancien bleu glacier ; onglets avec `CarnetKit.DressTab` (actif : cuir au fil crème).
- `StationMenu` : fenêtre `DressWindow`, onglets en cartouches, pastilles L1 / R1 en cuir ; nouvel onglet **Styles** (`ChaletStylesView`, 12 styles des chalets 2 et 3, QA M3). `SkillTreeView` : nœud acquis en or plein, liens acquis or foncé. `CrewView`, `StationBoardView`, `GuideView` : palette du carnet + habillage.
- `SettingsScreen` : panneau papier opaque bordé de cuir (plus de transparence préférée : le papier translucide sur la neige ne se lit pas), titre manuscrit, onglets en cartouches, ligne choisie en papier clair, aides de touches en cuir. L'aperçu « mode geek » garde son petit fond (lisible sur tout décor).
- `BuildTray` / `BuildCatalog` : plateau, bandeau, cases et bulle d'aperçu en papier et cuir, onglet actif en cuir, prix « trop cher » à l'encre rouge (toujours avec le mot). `BuildWorld` : pastilles et étiquettes au-dessus du sol en papier opaque bordé de cuir (choisie : laiton, ou papier clair cerclé d'or foncé) ; **les pièces Neon au sol ne changent pas** (contours, rubans, fantôme).

## 8. À venir
- **U3 (DEC-078)** : retour visuel du paiement au portique de départ des pistes (le client paie au portique, au bout de la file) : même style que les bulles de gain existantes (billet + « +x € »), **pas de nouvel écran**.

## 9. Propositions au Lead Luau (classées)
1. ~~`tests/unit/RunAll.luau` : ajouter `"Carnet1.spec"` à `EXPECTED_SPECS`~~ : fait par l'ui-ux avec l'accord du coordinateur (2026-12-09).
2. Triangle pendant le Réveil (`GuidedBuildController`) : afficher `Strings.Carnet.BuildLocked` (même texte que le médaillon verrouillé) au lieu de ne rien faire.
3. ~~Touche de manette pour la Carte~~ : faite le 2026-12-10 (R3 / M ; le pavé tactile `ButtonSelect` est réservé à Roblox) : `HUD.md` §9.4.
4. `Utilities/HudLayout` (lot 2) : remonter `BoostTop` maintenant que les étoiles et le niveau ont quitté la colonne droite (valeurs proposées au lot 2).

## 10. Cas à vérifier en Play (Studio Director)
1. PC 1080p : Paramètres collé à droite des boutons de Roblox, même taille, même ligne, **plus coupé en haut**, étiquette dessous (si l'écart paraît double, `RobloxGap` passe de 12 à 0) ; chat ouvert puis fermé : la colonne commence sous la fenêtre du chat (si `ChatWindowConfiguration` ne donne pas sa taille, l'estimation prudente s'applique : à vérifier).
2. Colonne : étiquettes sous les médaillons, pastilles de touche R / B / N / J qui ne les touchent pas, médaillons à la bonne taille face aux étiquettes ; fenêtre basse (1734 × 572) : la colonne tient.
3. PS5 sur la télé à 2-3 m : `TopbarInset` est-il vide (mode zone sûre attendu) ? Lisibilité des chiffres, des étiquettes (18 px) et des cartouches ; Kalam et Merriweather bien chargées ; ★ ☆ affichées.
4. Plaques : jamais sous les boutons de droite de Roblox ; « 1 234 567,00 € » tient (texte réduit).
5. Planche du Réveil, prochain achat, message, cartes de l'histoire et du Guide : sous la bande, sans chevauchement, à 80 / 100 / 120 % de Taille de l'interface.
6. Construire verrouillé (cadenas, raison à la pression) puis déverrouillé après le carnet (rebond + pastille) ; Carte ouvre Ma station sur Guide ; Cadeaux garde sa pastille.
7. Mobile (téléphone paysage) : colonne et joystick, Paramètres dans la barre de Roblox, étiquette lisible.
8. Fête : contour doré de la plaque d'argent ; billets volants qui arrivent sur le billet vert ; réputation qui monte : la barre avance ; niveau 0 : plaque cachée.
9. Réduire les mouvements : pas d'animation.
10. Ma station (tous les onglets, dont Styles), Paramètres (chaque onglet, ligne choisie, aides de touches), Construire (plateau, bandeau, catalogue, pastilles au sol) : aucun texte clair sur papier, aucun texte sombre sur cuir ; contours de sélection visibles ; rien de transparent qui laisse passer la neige derrière un texte.
11. Plaques des chalets 2 et 3 : « Refuge : murs », « Lac : verrière » (plus « Refuge_1 », QA M2).
10. Carrousel de prise en main (Paramètres › Interface › Revoir la prise en main) : plus aucun fond noir ; tuile du café (carte 1) et du téléski (carte 2) en cuir surpiqué + papier, icône inchangée ; pastilles, jauge, badge « Niv. 3 », nœuds de l'arbre lisibles sur le papier à 2-3 m ; sélection manette en contour Carnet.
11. Carte « Bon retour ! » (`MET_OfflineCard`, se reconnecter après quelques minutes hors ligne) : plus de bandeau rouge ni de fond bleu nuit ; enseigne de cuir au titre couleur fil, page de papier, coins de laiton, billet vert dans un médaillon, montant en vert d'encre, bouton « Super ! » vert clair à l'encre avec la pastille Croix en cuir (manette) ; Croix ferme, Rond ferme ; voile léger (le jeu reste visible).
12. Message « Tu peux revoir ces conseils : Paramètres › Interface. » (passer le carrousel) et tous les messages du haut, les répliques de Marcel, la bannière des cinématiques : fiche de papier opaque bordée de cuir, signet coloré à gauche, anneau de l'icône, texte à l'encre lisible à 2-3 m ; entrée et sortie inchangées ; refus en rouge d'encre avec l'icône Attention.
13. Sous-améliorations (Carré devant le téléski) : panneau à droite en cuir + papier, lignes en cartouches, **pastilles identiques au carrousel**, compteur « 12 / 20 » en or d'encre, bouton d'achat vert clair (possible) ou papier ombré (pas assez d'argent, 🔒, ✔), barre « Niveau n » or sur rail de papier, « Passer au niveau » en laiton ; Coup de feu (guichet), aide de la dameuse (garage), Déplacer et Couleurs lisibles ; sélection manette en contour Carnet ; L1 / R1 change de bâtiment.
14. Une seule chose modale (HUD.md §8) : passer le carrousel avec du revenu hors ligne en attente : le message « Tu peux revoir ces conseils… » n'apparaît **pas** derrière la carte « Bon retour ! » ; il vient après sa fermeture, puis le cadeau du jour s'ouvre après lui. Ouvrir le cadeau (croix droite) pendant un message : le message s'efface et revient à la fermeture.
15. Lot carnet du 2026-12-09 : cadeau du jour (7 cartes de papier, jour du jour cerclé d'or et soulevé, coche verte), indice « ◯ Passer » des cinématiques, planche du Réveil, prochain achat, invite « [Carré] Acheter · 20 € » (papier, bord de laiton, prix vert si prêt), panneaux de prix des plaques (lisibles sur la neige à 2-3 m), flèche de bord, invite des vestiges, bulle du guichet, ligne de mission, fenêtre « Construire ici », journal des Quêtes (onglets, étapes, lettre).
