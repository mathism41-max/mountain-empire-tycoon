# Écran — HUD du prototype (phase 2)

Propriétaire : ui-ux · Relecteur : lead-luau-developer · Version 0.2 · 2026-12-06
Remplace la v0.1 (HUD de l'ancienne phase 1, mise en pause par DEC-008). Charte : `STYLE_GUIDE.md`. Retours d'action : `GAME_FEEL.md`.
**2026-12-09 (DEC-076)** : nouveaux emplacements et style « Carnet de Steve » du HUD (Paramètres à côté des boutons de Roblox, argent, réputation et niveau en haut au centre, colonne de médaillons à gauche) : voir `STYLE_CARNET_EMILE.md` §4, qui prime sur ce document.
**Phase 3** (2026-12-06) : panneau de la station, catalogue défilant, nuancier et écran de la dameuse sont des modules de l'ui-ux à brancher dans le HUD : voir `PHASE3_UI.md` (§6 : branchements à faire par le Lead).
**Histoire et vestiges** (2026-12-07) : ligne de mission sous le solde, journal, trouvailles, invites des vestiges : voir `PHASE3_UI_HISTOIRE.md` (§7 : branchements à faire par le Lead).
Code actuel : `src/client/Controllers/HudController.luau` (propriété du Lead Luau, **non modifié** par l'UI/UX ; les changements ci-dessous sont des propositions). Contrat : `src/shared/Types/ClientContract.luau` (attributs `Cents`, `CurrentObjective`, `ObjectivesCompleted`, `StationOpen`, `Stars`, `Reputation`, `IncomePerMinute`, `VisitorCount`, `GiftsPending`, `DataState`).

## 1. Objectif
En un coup d'œil, à 2-3 m d'une télé : **combien j'ai, quoi faire maintenant, est-ce que ça marche**. Le décor reste la vedette.

## 2. Ce qui existe (§8 quater à sexies de TechnicalArchitecture, statut « généré », vu en jeu par le propriétaire)
| Zone | Élément | Contenu |
|---|---|---|
| Haut gauche (34 × 21 %) | Panneau du solde | Solde (« 180,00 € »), variation (« -71,60 € », 2,5 s), objectif + prime, état de la station, ligne « ★☆☆ · Réputation 61 · 37,00 €/min · 21 skieurs » |
| Haut centre | Message | Succès / refus / info, 3,5 s |
| Bas centre | Ligne du guide | Étape suivante avec l'icône du bouton (tant que la station n'est pas ouverte), « Impossible : … » en rouge sur refus |
| Bas centre (78 × 24 %) | Barre de construction | Catalogue (Piste, Téléski, Location, Café, décorations) avec prix, verrou, « Offert » ; aides de touches |
| Bas centre | Aide d'exploration | « Triangle : construire » |
| Centre | Réticule | Manette et tactile en construction |
| Droite | Boutons tactiles | Poser, pivoter, démolir, améliorer, avancé, quitter |
Marges : `CoreUISafeInsets` + 3 % par bord.

## 3. Maquette cible (télévision 16:9, manette)
```
+------------------------------------------------------------------------+
| (menu Roblox)                                                          |
|  +---------------------------+        +---------------------------+    |
|  | 1 250,00 €        +5,00 € |        | Piste bleue de 316 m      |    |
|  | ★★☆  Réputation 61        |        | tracée : -71,60 €         |    |
|  | 37,00 €/min · 21 skieurs  |        +---------------------------+    |
|  +---------------------------+                                         |
|  | > Construis le café       |  <- carte d'objectif : quoi, combien,  |
|  |   100,00 € · encore 2 min |     dans combien de temps (GDD §4)     |
|  |   prime 30,00 €           |                                         |
|  +---------------------------+                                         |
|                                 (+)  réticule                          |
|                                                                        |
|         [X] Pose le départ en haut du couloir bleu · [R1] conseillée   |
|   +--------------------------------------------------------------+     |
|   | [L1] < Piste  Téléski  Location  Café  Sapin  Banc  > [R1]   |     |
|   |        dès 55 €  100 €   45 €   100 €   3 €    5 €           |     |
|   +--------------------------------------------------------------+     |
+------------------------------------------------------------------------+
```
Changements proposés au Lead (classés) :
1. **Carte d'objectif séparée** sous le solde, avec le **prix, ce qui manque et le temps estimé** (« encore 2 min » = manque ÷ revenu par minute, arrondi ; « prêt ! » en Sapin clair quand le solde suffit) : exigé par GDD §4 et DEC-020 (« toujours une prochaine chose à faire »).
2. **Retours d'action** branchés (`GAME_FEEL.md` §6) : pop du solde à chaque prime, de la ligne d'étoiles à chaque étoile, secousse du message de refus.
3. **Contrastes** : panneaux à transparence 0,1 au lieu de 0,2, texte secondaire `#C9D6EA`, rouge de texte `#FF9A93` (`STYLE_GUIDE.md` §2 : à 0,2, le rouge actuel tombe à 2,8:1).
4. **Marge TV 5 %** quand la manette est l'entrée principale (3 % sinon) ; textes plancher 18 en référence 720 (actuellement 14).
5. **Police Builder Sans** à la place de Gotham, au fil des retouches.

### Défauts vus en jeu (rapport `docs/reports/point-phase2-priseenmain-2026-12-06.md`) : corrections proposées au Lead
6. **Flèches affichées « +/+ »** : les glyphes ← → ↑ ↓ (et ◀ ▶ ↺ ↻) manquent dans la police. `Strings.Touch` est corrigé (ASCII : « < Pivoter », « Pivoter > », « < », « > »). Pour les aides de touches, `InputController` (tables `KEY_LABELS` et `GAMEPAD_LABELS`) doit prendre les noms de `Strings.KeyNames` (« Flèche gauche », « Flèches gauche / droite »…), et de préférence l'icône `GetImageForKeyCode` pour la croix directionnelle. Les étoiles ★ ☆ s'affichent correctement (capture `phase2-guide-3.jpg`).
7. **« , » affiché pour M sur AZERTY** : `keyLabel` utilise déjà `GetStringForKeyCode`. Les `KeyCode` de Roblox désignent la **position physique QWERTY** : sur AZERTY, `KeyCode.M` est la touche « , », donc l'affichage est exact (le joueur doit bien presser « , »). C'est le choix de la touche qui gêne : lier `ToggleAdvanced` à une lettre placée au même endroit en AZERTY et en QWERTY (proposition : **V**, « vue avancée » ; à éviter : A, Q, Z, W, M). Q / E (pivoter) s'affichent « A / E » sur AZERTY : exact et pratique, à garder.
8. **« Vise le sol de ta vallée. » alors qu'une action conseillée est prête** : dans `refreshBuild`, la branche `not status.hasTarget` doit passer **après** les cas « téléski conseillé » (`status.liftSuggested`), « tracé prêt » (`status.routeReady`) et « station ouverte, rien à poser » ; dans ces cas, afficher l'action conseillée (même texte que la ligne du guide) ou rien. Ce message ne s'affiche que si la pose en cours a réellement besoin d'un point visé. Aucune correction possible dans `Strings` seul.
9. `guideKey` en tactile cite `Strings.Touch[action]`, alors que le texte du bouton change selon le contexte (« Conseillé », « Valider ») : citer le texte réellement affiché sur le bouton.

## 4. Données et règles
- Lecture seule des attributs du joueur ; aucune Remote envoyée par le HUD ; valeurs mal typées ignorées.
- Montants par `Format.Money` ; textes dans `src/client/UI/Strings.luau`.
- Un seul message à la fois (le plus récent remplace) ; refus 3,5 s minimum.
- Jamais la couleur seule : refus = contour rouge + « Impossible : » ; étoiles = ★/☆ + nombre ; station = mot « ouverte / fermée ».

## 5. Navigation manette
Exploration : Triangle ouvre la construction. Construction : L1 / R1 ou croix gauche / droite pour choisir, Croix pour poser, Rond pour quitter, Carré maintenu pour démolir, croix haut pour améliorer, croix bas pour le mode avancé, sticks pour la vue. Aucun élément sélectionnable dans le HUD lui-même (pas de `SelectedObject` volé au jeu).

## 6. Limites de longueur (Strings)
| Texte | Max | Exemple |
|---|---|---|
| Ligne du guide | 80 | « Pose le départ en haut du couloir bleu (Croix) · piste conseillée en 1 pression : R1 » (88 : à raccourcir, proposition « Pose le départ en haut du couloir bleu · conseillée : R1 ») |
| Message | 60 | « Piste bleue de 316 m tracée : -71,60 € » |
| Objectif | 40 | « Construis le café » |
| Texte flottant | 12 | « -71,60 € », « Offert », « Niv. 2 » |

## 7. Vérification
Non vérifié en jeu par l'UI/UX. À faire par le Studio Director : simulateur d'appareils (téléphone paysage, tablette, console 1080p), puis PS5 à 2-3 m (lisibilité de chaque ligne), puis « Réduire les mouvements ».

## 8. Une seule chose modale (2026-12-09, 2e test PS5 « chevauchements »)
Constat (Play du 2026-12-09, capture `docs/reports/play-bon-retour-carnet-2026-12-09.jpg`) : le message « Tu peux revoir ces conseils… » (carrousel passé) restait derrière la carte « Bon retour ! » et dépassait au-dessus d'elle.
Règle appliquée (`UI/Refonte`, `UI/Notices`) :
1. Une fenêtre modale qui s'ouvre seule (carrousel, carte de retour, cadeau du jour) **attend** que le message du haut et la réplique de Marcel aient fini leur temps (`Notices.Showing`).
2. Pendant qu'elle va s'ouvrir (joueur libre et carrousel ou carte de retour en attente) ou qu'une fenêtre est ouverte, **aucun message ni réplique nouveau ne commence** : ils attendent dans la file et passent après la fermeture (cartes : déjà bloquées pendant une fenêtre).
3. Une fenêtre ouverte par le joueur pendant un message : le message s'efface et **repart en file avec son temps restant** (`Notices.Hold`), il revient à la fermeture.
4. Ordre au démarrage : séquence au démarrage (avertissement « flashs » à la 1re partie, écran de chargement, puis pour un joueur qui revient sa station en direct et « Jouer » ; voir `DEMARRAGE.md`, 2026-12-10) → cinématique (bannière en carte si désactivée) → carrousel → message « carrousel passé » mis en attente → carte « Bon retour ! » / « Pendant ton absence » → message → cadeau du jour → répliques de Marcel.
Limites connues : un **retour immédiat** d'une action faite dans une fenêtre (boost activé, refus dans le cadeau du jour) s'affiche encore en haut, derrière le voile ; une carte de la file (trouvaille, Guide) déjà à l'écran quand le joueur ouvre lui-même une fenêtre finit son temps derrière elle. Proposition : couche de messages au-dessus des fenêtres (DisplayOrder 16) réservée aux retours immédiats.

## 3e essai du créateur (2026-12-10)
- Petites notifications « comme sur un téléphone » en haut à droite pour les messages d'information (cadence, groupes, paliers, niveaux, réussites) : `UI/PhoneNotice`, détail dans `PRISE_EN_MAIN_ULTRA.md` §2.6 point 6. La grande carte du centre-haut ne garde que refus, objectifs et histoire.
- Gains flottants (« +5,00 € », « +1 XP ») sous les bandeaux du haut : §2.6 point 1.
- Pas d'invite « Améliorer » pendant le Réveil : §2.6 point 2.

## 9. 4e essai du créateur sur PS5 (2026-12-10)
Demandes : « l'argent est beaucoup trop petit, centré au milieu ; réputation et niveaux en haut à droite » ; « la grande quête au milieu de l'écran est beaucoup trop grande : interface presque libre, le minimum d'informations » ; « diminuer un peu les bulles au-dessus des plaques » ; « la carte n'a pas de touche ». Statut : **généré** (stylua, rojo build, check_top_locals), non vu en jeu.
Repère : pixels de référence 1280 × 720 (× 1,5 sur une télé 1080p) ; console = sans barre de Roblox (Paramètres à 64, 36).

### 9.1 Haut de l'écran (`UI/CarnetRules.TopRow`, `UI/CarnetTheme.Sizes`, `UI/RefonteHud`)
| Élément | Avant | Après |
|---|---|---|
| Argent | plaque 212 × 44 dans un groupe centré de 3 plaques (console : x 356 à 568) ; chiffres plafonnés à **26 px écran** (piège UIScale : à la télé ils ne grandissaient pas) | **seul au centre**, plaque **320 × 60** (console : x 480 à 800, y 38 ; PC : y 4), chiffres **40** = jusqu'à **60 px** à 1080p (`UI/TextCaps` sur les plaques) ; skieurs en petit dans le cartouche dessous (18) ; « +3 » à droite du cartouche (plus dessous) |
| Réputation | 196 × 44 à droite de l'argent, au centre | **bord droit** de la zone sûre (console : x 1020 à 1216, y 46) et dans la barre de Roblox (`TopbarInset`) |
| Niveau | 140 × 44 à droite de la réputation | **juste à gauche de la réputation** (x 868 à 1008) : il apparaît plus tard sans rien pousser |
| Écran étroit, Taille d'interface 200 % | plaques qui débordaient (`overflow`) | réputation et niveau sur une **2e rangée** sous l'argent, alignés à droite (`stacked`) |
| Planche du Réveil + prochain achat | planche **600 × 56** (titre 24, barre 170 × 16, carnet cadenassé) + bandeau **360 × 40** 64 px plus bas | **une ligne fine de 32** sous l'argent (écart 6), largeur selon le texte (~430) : lanterne, « Réveil », « 12 / 43 », barre 72 × 8, trait, icône + « Téléski · 20 € » (prêt = encre verte, prix toujours écrit) ; papier clair, bord de cuir 1,5 ; textes **18** (27 px à 1080p, plancher 18 px écran) |
| Objectif long (sommet, histoire) | panneau 520 × 64 | même ligne fine (icône, titre or, barre, détail), jamais avec le Réveil |
| Message (carte du centre-haut) | 112 sous le haut de la planche | **44** sous le haut de la ligne fine (toujours sous les bandeaux visibles, `OneCueRules.ClearTop`) |
Rien ne chevauche : Paramètres en haut à gauche (inchangé), colonne gauche sous la bande, colonne des boosts et Vitesse ×2 à droite à partir de 220 (sous le bloc réputation / niveau : bas à 106 sur console), barre de Roblox évitée (bord droit borné par `TopbarInset`).

### 9.2 Petites notifications (`UI/PhoneNotice`, `OneCueRules.PhoneRoom`)
La pile reste en haut à droite et passe **sous réputation et niveau** (`avoid`, déjà en place : console haut ≈ 114 au lieu de 8 ; PC ≈ 31). Nouveau : `below` = tuiles et étiquettes des boosts ; une 2e notification n'entre que si elle tient au-dessus (hauteur prévue 60 + écart 8), sinon elle attend ; une réponse immédiate remplace la plus ancienne.

### 9.3 Bulles au-dessus des plaques (`UI/PadGuide`)
Panneau 240 × 96 de référence à l'échelle de l'écran **× 0,75**, plancher 0,75 (rien ne rétrécit sur un petit écran) : 1080p **360 × 144 → 270 × 108 px** (-25 %). Prix (36 px), nom et état (18 px) gardent leur taille (plafonds en pixels écran) : toujours lisibles. Flèche de bord et chevron inchangés.

### 9.4 Touche de la Carte (`Config/InputActions` ToggleMap, `Controllers/UiController`, propriété du Lead : modifiés à la demande du Studio Director, **à relire par le Lead**)
- **Manette : R3** (clic du stick droit). Seul bouton libre pour les joueurs en exploration : croix ×4 (Ma station, Paramètres, Quêtes, Cadeaux), Triangle, Carré, Croix, L1 (vitesse ×2), R2 (objets), L2 (sac), R1 (boules de neige), Rond (motoneige) pris ou réservés ; L3 laissé libre exprès (DEC-071 : clics involontaires en courant, `Movement.spec`) ; Options et pavé tactile (`ButtonSelect`) réservés à Roblox. R3 = « vue d'ensemble » ; en construction, le contexte Build garde R3 (nuancier). La même touche referme la Carte ; ouverture comme la croix (exploration, hors gel ; manette : rien d'autre ne s'ouvre pendant une fenêtre).
- **Clavier : M** (`KeyCode.M`) **et la touche M de l'AZERTY** (`KeyCode.Semicolon` : les `KeyCode` sont des positions QWERTY ; sur AZERTY, `M` seul serait la touche « , »). Le médaillon affiche « M » et le glyphe R3.
- **Conflit connu, créateur seulement** : le menu admin (`AdminMenu`, compte du créateur) est aussi sur R3 : les deux s'ouvrent. Proposition au Lead : menu admin sur R3 maintenu 1 s ou F6 seul (à trancher avec le créateur).

### 9.5 À vérifier en Play (Studio Director)
1. Console 1080p et PC 1920 × 1080 : mesurer `AbsolutePosition` / `AbsoluteSize` de `MET_CarnetHud.Root.Money`, `.Reputation`, `.Level`, `MET_RefonteHud.Root.Board`, `MET_PhoneNotice.Root.Stack`, des tuiles de boosts : aucun chevauchement ; chiffre de l'argent ≥ 54 px.
2. Taille d'interface 150 % et 200 %, téléphone paysage : 2e rangée à droite, rien sous la barre de Roblox.
3. Réveil : la ligne s'allonge et se raccourcit avec le prochain achat, le message passe dessous ; « Réduire les mouvements » inchangé.
4. Bulles des plaques : lisibles à 2-3 m, prix entier.
5. R3 / M / touche M de l'AZERTY ouvrent et ferment la Carte ; R3 en construction = nuancier seulement.

## 10. Boutique : cadeau du jour et coffres (2026-12-10, soirée de test, décision du créateur)
Constat : le menu des coffres (`UI/ChestPicker`) n'avait aucun point d'entrée ; le coffre « Pine » de Marcel (~18 min) et l'achat de coffres en euros du jeu étaient inaccessibles. Décision du créateur : **pas de bouton « Coffres » dédié** ; la case 1 de la colonne gauche devient « Boutique ». Statut : **généré** (stylua, rojo build des deux projets, check_top_locals), non vu en jeu.
- **Médaillon « BOUTIQUE »** (`UI/RefonteHud`, clé `Gift` inchangée) : même place, même touche (croix droite / R, action `ToggleRewards`), icône d'échoppe dessinée dans le style du carnet (`UI/Icons` `Boutique` -> dessin `Shop` : auvent brique et crème, comptoir de bois, pièce de laiton ; en attendant une image de l'Art). Pastille = cadeau prêt (1) + coffres en réserve (`RefonteHud.SetChests`). Respiration du 1er cadeau inchangée ; petit « pop » quand un coffre entre en réserve (`Feedback`, rien avec « Réduire les mouvements »).
- **Menu à onglets** (`UI/ShopTabs`) : intercalaires de papier « Cadeau du jour · Coffres » (`MenuKit.PaperTab`, 150 × 52 au plus) à la place de l'enseigne, au centre du bord haut des fenêtres `UI/DailyGift` (onglet 1, avec les boosts Fête et Vitesse) et `UI/ChestPicker` (onglet 2 : réserve, ouverture, achat). Changer d'onglet ferme une fenêtre et ouvre l'autre (même principe que Quêtes / Du jour). Manette : **L1 / R1** (glyphes de part et d'autre) ; clavier, souris, tactile : l'intercalaire. Rond ferme ; R (clavier) ferme l'un ou l'autre onglet. L'onglet « Coffres » n'existe que si le serveur a envoyé `ChestState` (`ChestPicker.IsOn`, Features.Chests) ; seul, « Cadeau du jour » sert de titre.
- **Nouveau coffre en réserve** (Marcel, quête) : 6 s après (le temps de la réplique de Marcel), message « Coffre en réserve » selon l'appareil (« Croix droite (Boutique), puis R1 : onglet Coffres », « Touche R (Boutique), puis l'onglet Coffres », « Touche Boutique, puis l'onglet Coffres »), 90 s au moins entre deux.
- **Tuile de la Fête retirée** (colonne droite, au-dessus de Vitesse ×2 : cotillon + « Jour N ») : la Fête se lance depuis la Boutique, onglet Cadeau du jour, ligne « Fête ×2 · Utiliser » (déjà présente). La Vitesse et la Vitesse ×2 du début gardent leur case (`HudLayout.BoostY(2)`) : la case 1 reste vide. Le contour doré de l'argent pendant la Fête est gardé.
- Aucune modification de `Config/InputActions` ni des contrôleurs (Lead).

### 10.1 À vérifier en Play (Studio Director)
1. Coffres allumés : croix droite / R / toucher « Boutique » -> Cadeau du jour avec les intercalaires ; R1 (ou L1, ou clic) -> Coffres sur la ligne en réserve (« Pine » après Marcel) ; Croix ouvre ; R1 revient au cadeau. Aucun chevauchement des intercalaires avec le bouton Fermer ni avec le haut de l'écran (mesurer `ShopTabs` dans `MET_RefonteDaily` et `MET_ChestPicker`, console 1080p et 200 %).
2. Pastille de la Boutique = 1 (cadeau) + n coffres ; elle baisse après une ouverture.
3. Coffres éteints : un seul intercalaire, pas de glyphes L1 / R1, L1 / R1 sans effet.
4. Plus de tuile Fête à droite ; Vitesse ×2 du début et boost Vitesse toujours à leur place.
5. Achat d'un coffre (onglet Coffres, ligne « Acheter · … € ») : refus « Il te manque … » et succès -> scène d'ouverture.

## 11. Test PS5 du créateur en partie neuve (2026-12-10, petits correctifs sûrs ; statut `généré`)
- **Une seule fenêtre à la fois (QA D2)** : `ChestPicker.CloseAll()` (Mes coffres, Dernières ouvertures, Détails, sans retour à l'écran d'origine) est appelé par `UI/Refonte` à l'ouverture de la Boutique, de Ma station, de la Carte, par les deux `closeWindows` (sommet, village) et au début d'une cinématique. `ChestHistory.Close()` appelé par un autre écran ne rouvre plus Mes coffres (Rond garde le retour). Ouvrir la Boutique, Ma station ou la Carte ferme aussi la fenêtre « Construire ici » (`SpotPads`), comme le faisaient déjà les autres listes.
- **Bouton « Serré ! » de la réparation du téléski** (`UI/RepairButton`) : l'état « Done » se cache tout seul après 1,2 s. Avant, il pouvait rester pendant et après la cinématique « L'héritage » quand la réponse du serveur arrivait avant le masquage du contrôleur (course dans `HeritageBoltController.finish`, zone du Lead).
- **Dialogues plus longs à l'écran** : répliques de Marcel (`Notices.Voice`, sans durée imposée) et des personnages des missions comme Firmin (`UI/StoryHud.sayLine`) : 2 s + longueur / 14 caractères par seconde, entre 5 et 10 s (avant : Marcel 4 à 7 s, Firmin 3,5 à 6 s). Une réplique de 90 caractères reste 8,4 s. C'est au moins l'exemple du créateur (0,06 s par caractère, 3,5 s au moins).
- **Dameuse sans Carré** (Lead, `6844d1c`) : à la manette, la ligne de la dameuse du panneau de la station dit « Damer la piste : Ma station, onglet Station » (avant : « : damer la piste », sans touche) ; l'invite « Damer la piste » devant le garage est cachée, et Carré reste à « Améliorer » le garage la nuit (`UpgradePanel.step`). Clavier (E), souris et tactile : inchangés.
- **PadGuide** : une erreur de `step()` est écrite avec sa pile (`xpcall`), au plus une ligne toutes les 10 s, avec le nombre d'erreurs tues entre-temps (empreintes absentes chez le créateur, cause inconnue).
- **Ordre d'importance du haut (créateur) : argent > skieurs > réputation > XP** : chiffres de l'argent 40 -> 48 (72 px à 1080p), même plaque 320 × 60 (une plaque plus large faisait passer réputation et niveau sur une 2e rangée sur PC 1080p avec la barre de Roblox) ; cartouche « 125 SKIEURS » 22 -> 32 de haut, texte 18 -> 26 (`Sizes.MoneyTabHeight`, `MoneyTabText`, `CarnetKit.Plate` options `tabHeight` / `tabText`) ; « +3 » à côté 64 × 30. La bande du haut descend de 10 px de référence ; tout ce qui est dessous suit (`layoutBand` lit les vraies positions). Réputation et XP inchangées.
- **Play du 2026-12-10 (fenêtre 1734 × 507)** : le chiffre de l'argent et « 16 SKIEURS » restaient petits (texte ajusté à la boîte sous l'UIScale de l'écran : environ 14 px dans une plaque de 31 px). Ils passent en taille FIXE de référence (`CarnetKit.FillText`) : la taille suit l'UIScale de l'écran, donc le texte occupe la même part de la plaque à 1080p, dans une petite fenêtre et sur téléphone. Il est réduit seulement si le montant est trop long (estimation par caractère, puis `TextFits` en secours). Plaque de l'argent 60 -> 68 de haut (même largeur), chiffre 52 (76 % de la plaque) ; cartouche des skieurs 34 de haut, texte 26.
- **Colonne gauche** : médaillons 64 -> 72 (`Sizes.ColumnMedallion`, +12,5 %) ; elle rétrécit toujours jusqu'à 48 si l'écran est bas (`CarnetRules.Column`). Paramètres garde 64 (console) ou la taille des boutons de Roblox (PC).
- **Répliques 15 % plus petites** : carte de Marcel (`MarcelLine`, `MessageCard` option `scale = 0.85`) et messages de la famille Story du haut (option `storyScale = 0.85` de la carte des messages). Jamais sous le plancher de 14 px écran (téléphone : taille normale).
- **Curseur virtuel de la manette** (rond sombre de Roblox) : le jeu ne l'allume jamais ; `Components.releaseGamepadCursor()` l'éteint s'il est allumé quand aucune fenêtre (`RefonteKit`) ni menu (`MenuController`) n'est ouvert (relu toutes les 0,2 s par la boucle de `UI/Refonte`).

## 12. Sous-titres façon cinéma et invite au-dessus de l'objet (2026-12-10, demandes du créateur après son test PS5 ; statut `généré`)
Détail, maquettes et liste de vérification en Play : `docs/ui/SOUS_TITRES_ET_INVITES.md`.
- **Répliques** (Marcel, Steve, Firmin, clients des missions) : bande sombre semi-transparente en bas au centre, nom en petit onglet de cuir au-dessus (`UI/SubtitleBar`), au-dessus de l'invite du bas, de la barre d'objets et du bouton de réparation ; durée inchangée (2 s + longueur / 14, 5 à 10 s). Les répliques des missions quittent la carte du haut.
- **Invite d'action** (« [Carré] Acheter · 20 € », Encaisser, Construire ici, cloche, levier, Améliorer, vestiges) : au-dessus de l'objet (`UI/WorldPrompt`, `BillboardGui`), glyphe selon `PreferredInput` ; **une seule invite** (celle que Carré / E déclenche) ; en bas de l'écran seulement si elle ne tient pas sans rien toucher. Les panneaux de prix des plaques s'effacent derrière elle.

## 13. Bandeau « Sauvegarde en attente » (2026-12-11, relecture QA SAV-02 ; statut `généré`)
Détail : `docs/ui/SAUVEGARDE_EN_ATTENTE.md`. Onglet de cuir dans la rangée du haut, entre Paramètres et l'argent (`UI/SaveBanner`, attribut Player `SavePending`) : « Sauvegarde en attente / Tout est gardé, on réessaie. », puis « Sauvegardé ! » 2,5 s. Rien de sélectionnable, `DisplayOrder` 8 (sous les annonces et les fenêtres), caché pendant une cinématique.

## 14. Gains sous l'argent, par seconde (2026-12-12, DEC-162 puis DEC-163 ; statut `généré`)
Les joueurs n'avaient pas compris que le jeu consiste à faire monter ses gains. Décision du créateur : les afficher en grand sous l'argent, avec un petit effet quand ils montent (DEC-162) ; **par seconde**, comme les tycoons Roblox populaires (DEC-163, remplace « €/min »).
- **Où** : ligne de papier bordée de cuir, 280 × 40 (texte 30, 45 px à 1080p), centrée juste sous la plaque d'argent, à 6 px (`UI/IncomeLine`, enfant de la plaque ; le cartouche « 21 SKIEURS » est retiré, voir §16). Encre verte (gains verts, DEC-112). Toujours là, comme l'argent (pas dans `HudRevealRules`) : « 0 €/s » au début.
- **Valeur** : attribut serveur `IncomePerMinute` (somme des recettes clients des 60 dernières secondes simulées ; valeur « revenu X €/min » du journal MET_Debug), **divisée par 60** à l'affichage. Arrondi (`IncomeLineRules.RateAmount`) : sous 10 €/s, 1 décimale (« +2,4 €/s », « ,0 » retiré : « +2 €/s ») et jamais « 0 » pour un vrai gain (« +0,1 €/s » au minimum) ; à partir de 10 €/s, euros entiers, format court au-delà (« +14 €/s », « +12,4 K €/s »).
- **Hausse** (`UI/IncomeLineRules.Step`) : fêtée seulement quand la valeur dépasse le dernier sommet fêté d'au moins 0,1 €/s (6 €/min) ou 5 % (le plus grand), au plus une fois toutes les 2,5 s (les hausses entre deux s'additionnent). Effet : le chiffre défile (`Motion.CountUp`), rebond de 12 % (0,3 s, Back Out), « +Y €/s » qui monte de 10 px à droite et s'efface (1,2 s), éclat vert derrière (0,6 s), teinte verte qui s'éteint (0,8 s). Aucun son, aucune vibration.
- **Baisse ou petite hausse** : mise à jour discrète. Restée 20 s sous le sommet, la valeur devient le nouveau sommet (la remontée se fête de nouveau).
- **Badge « ×2 »** (coup de pouce de l'ouverture, DEC-162) : étiquette de cuir à chiffres dorés, en biais sur le coin droit du papier ; « ×1,8 »… quand il décroît (1 décimale), absente à ×1 ; petit « pop » à l'apparition (aucun en mouvements réduits). Le « +Y €/s » flottant part 34 px plus à droite quand le badge est là. Valeur : attribut joueur `WelcomeBoost`, lu **seulement si** `ClientContract.PlayerAttributes.WelcomeBoost` existe (le client n'a pas le profil pour appeler `NewStartRules.WelcomeBoostOf`) : à poser par le Lead (BoostService). Sans lui, pas de badge.
- **Plaques avant l'achat** (`UI/PadGuide`, DEC-163) : sous le prix, « +0,5 €/s » à l'encre verte, deux lignes serrées dans le même cadre 240 × 96 (prix 32, gain 22, nom et état 18). Valeur : `EconomyNewStart.PadIncomePerSecond[id]` (unités par seconde, fractions acceptées ; nouveau début allumé seulement). Table ou entrée absente, nulle ou invalide : pas de ligne de gain, prix seul (mise en page d'avant). Plaque verrouillée : gain en gris. Il n'y avait plus de « +N skieurs/min » sur les plaques.
- **Réduire les mouvements** (Roblox) ou Confort : valeur directe et fondu de la teinte verte seulement.
- **Place** : la planche du Réveil, les cartes de l'histoire et les notifications passent sous la ligne (`RefonteHud` la compte dans le bas de la bande du haut et dans `Covers`) ; écran étroit ou Taille d'interface 200 % : la 2e rangée réputation-niveau passe dessous (`CarnetRules.TopRow`). Le rebond agrandit le papier, jamais le cadre mesuré : rien ne saute dessous.
- **Limite connue** : au retour d'un joueur, la fenêtre de 60 s du serveur repart de zéro ; la première minute montre donc plusieurs petites hausses fêtées.
- Tests : `tests/unit/IncomeLine.spec.luau`.

### 14.6 Achats qui multiplient la recette (DEC-172, DEC-173 variante D(a), lot 5 de `docs/design/BRANCHEMENT_DEC172.md` ; statut `généré`, drapeau éteint)
Derrière `Features.MultiplicativeBuys` (éteint). **Drapeau éteint, rien ne change** : le serveur ne pose ni `MultTier` ni `MultFactor`, `MultDisplayRules.Scaled` rend la valeur reçue telle quelle et aucune ligne « +x % » n'apparaît.
- **€/s du HUD** (`UI/IncomeLine`) : `IncomePerMinute` ÷ 60 × `MultFactor` (attribut joueur ; `IncomePerMinute` est avant le facteur). Un achat qui change le facteur relance l'affichage (hausse fêtée comme au §14). Même valeur pour les « encore 18 s » (`RefonteView.Income`) et les pièces qui volent (`UI/GainFx`).
- **Carte d'amélioration** (`UI/UpgradePanel`, après le carnet seulement) : la ligne 1 dit « +X €/s · +x % » à la place de l'effet (« + skieurs »), le prix reste sur le bouton juste à droite. Le nom passe de 200 à 150 de large, l'effet de 134 à 184 (texte 18, réduit s'il est long). Clé `UP:<genre>/<ligne>#<n>` de la pastille suivante ; premier objet du genre seulement (MultRules ne compte que lui).
- **Plaque** (`UI/PadGuide`, après le carnet) : la ligne verte du gain sous le prix (mise en page serrée du §14) dit « +X €/s · +x % ». Plaques reconnues : V1, grand chalet, après-chalet, village, lotissements, niveaux des commerces (`MultDisplayRules.KeyForPad`). Les autres gardent leur panneau.
- **Calcul** (`UI/MultDisplayRules.Line`) : gain = € par seconde affichés × m (part ajoutée de la clé, `Gains[clé]`, ou `Jump − 1` pour un ouvreur), arrondi vers le bas (`MultRules.Gain`) ; « +x % » arrondi vers le bas, 1 décimale sous 10 %, entier au-delà, jamais « 0 ». Gain trop petit pour s'écrire : « +x % » seul. Montrée seulement si le bonus compte vraiment à l'achat : palier déjà ouvert, ou ouvreur du palier suivant.
- **Animation** (`UI/MultPop`, registre « Playful » de motion-design) : à l'achat d'une pastille, étiquette de cuir à chiffres dorés « +6,2 % » qui sort du bouton (échelle 0,6 → 1 en Back Out 0,25 s), monte de 18 px (Cubic Out 0,9 s) et s'efface (In Quad 0,3 s, à 0,6 s). Réduire les mouvements : fondu 0,15 s, 0,5 s visible, fondu 0,15 s. Aucun son de plus.
- **Prix lus comme le serveur** (lot 3) : niveau suivant du guichet (`UpgradeRules.FixtureLevelPrice`) et des autres objets (`LVL:<genre>#<n>`), journal (bloc du grand chalet, plaque et lotissement du village), onglet Village (cartes et détail) : `MultPrices.PriceOr` par les règles partagées (même prix drapeau éteint).
- **« Tout acheter (station) »** (DEC-172 §4, lot 4, `UI/UpgradePanel`) : bouton en tête de la fenêtre Améliorer, visible après le carnet et drapeau `Features.MultiplicativeBuys` allumé seulement (la fenêtre grandit de 52 ; drapeau éteint : ni bouton, ni maintien, Triangle agit à la pression comme avant). PC et mobile : clic ou toucher. Manette : Triangle maintenu 0,6 s, jauge de 12 points autour de la pastille Triangle (linéaire) ; « Réduire les mouvements » : texte « Garde Triangle appuyé… » à la place ; relâché avant : « Tout acheter » de la ligne (avant le carnet, Triangle agit à la pression comme avant). Une intention `StationBuyAll` sans argument, une réponse : un son, un message (« 37 améliorations achetées · 1,2 M € », suite « plus assez d'argent » ou « appuie encore »), une étiquette « +x % » (hausse de `MultFactor`). Refus : un texte par erreur (`Strings.Refonte.Upgrades.Station.Errors`).
- **2e objet du genre** (lot 5, point 1) : `CheckStep`, `PlanBuyAll` et le niveau suivant reçoivent `secondary = true` (prix d'avant, comme le serveur) ; pas de « +x % » sur cet objet.
- À voir en Play drapeau allumé : lisibilité de « +1,2 K €/s · +6,2 % » sur la carte (184 px) et sur la plaque (150 px, texte réduit), noms longs (« Améliorations communes ») à 150 px.

## 15. Pièces qui volent vers l'argent à chaque gain (2026-12-12, règle n° 9 de l'audit des débuts de 20 jeux, validée par le créateur ; statut `généré`)
- **Règle** : à chaque gain d'argent visible, le chiffre saute, un son se joue et des pièces volent vers la plaque d'argent. Module `UI/GainFx` (avec état), règles pures `UI/GainFxRules`, relais `RefonteHud.FlyCoin / CoinBurst / Explain / TrickleFrom / SetTrickleOrigin`.
- **Gros gain** (encaisser, prime d'objectif, prime de Léa, cadeau du jour, VIP du grand chalet, nuit d'hôtel, gains hors ligne, bilan de la cinématique) : volée de 3 à 6 pièces (3 sous 1 000 €, puis une de plus par facteur 10), départs décalés de 0,06 s, arcs et durées un peu différents ; à l'arrivée de la 1re pièce « +x € », son et rebond ; chaque pièce suivante refait rebondir la plaque, sans son. Son : pièce (« CoinLand ») quand la caisse a déjà sonné à l'appui (guichet), sinon caisse (« CoinRegister », le son « Serve » choisi par le créateur, plus doux).
- **Petits gains automatiques** (part du client à son arrivée DEC-163, Léa, café, buvette) : regroupés. Au plus une petite pièce toutes les 1,75 s, muette, sans message, depuis le guichet s'il est à l'écran (ou le lieu qui vient de vendre), sinon depuis le joueur. Le « +x € » cumulé au solde reste au plus toutes les 3 s, sans son. Le compteur €/s fait le reste.
- **Filet de sécurité** : une hausse du solde qu'aucune source n'explique dans les 0,5 s est « grosse » si elle vaut au moins 20 s de revenu et au moins 100 €, sinon « petite ». Quêtes de la semaine, pourboires, médailles, trouvailles, remboursements ont donc leur volée sans branchement un à un.
- **Plafond** : 12 pièces visibles au plus (réserve fixe créée à la demande puis réutilisée, aucune Instance par gain) ; la petite pièce laisse toujours la place d'une volée de 3.
- **Réduire les mouvements** (Roblox) ou Confort : aucune pièce, seulement la teinte verte et le chiffre au solde.
- **Cinématique** (HUD caché) : rien ; le bilan de fin de scène (`SceneEarningsController`) s'en charge.
- **Coffres** : ils ne donnent pas d'argent (éclats, objets) : rien à brancher.
- Tests : `tests/unit/GainFx.spec.luau`.

## 16. Une seule unité, €/s ; skieurs dans Ma station (2026-12-12, décision du créateur ; statut `généré`)
- **Règle** : le joueur ne voit plus aucun « €/min » ni « gains par minute ». Tout débit d'argent s'écrit en €/s avec l'arrondi du compteur (`IncomeLineRules.PerMinuteAmount` : valeur serveur par minute ÷ 60, puis `RateAmount`). Les débits d'autres choses (skieurs/min, clients/min, élèves/min) gardent leur unité.
- **Converti** : beauté qui rapporte (Ma station, onglet Station : titre « Beauté 87 · rapporte ≈ +0,2 €/s », ligne d'un lieu, détail ; `BeautyTierRules.Earn`) ; gain qui vole après un achat et résumé « Acheter tout » (`PurchaseJoyRules.Gain`, `BuyAll`) ; texte réservé de la part d'une ligne sans fin (`Strings.Joy.LineShare`).
- **Retiré (doublons du compteur €/s)** : étiquette « Recette : x » 2 s sous l'argent après un achat (`PurchaseJoy`, jamais alimentée par le serveur) ; revenu et skieurs de la ligne de l'ancien HUD `MET_Hud` (`Strings.StationLine` → « ★★☆☆☆ · Réputation 40 », signature inchangée pour `HudController`).
- **Skieurs** : plus de cartouche « N SKIEURS » ni de « +1 » sous l'argent (`CarnetKit.Plate` option `noTab` : cadre à la hauteur de la plaque). Avant le bouton Améliorations, on voit les skieurs dans le monde. Ensuite, le nombre se lit dans **Ma station, onglet Station**, en bas de la colonne de la note : « 21 skieurs dans ta station » (écriture du carnet, 24-26 px, crème ; `SkiersPresent`, sinon `VisitorCount` ; relu chaque seconde quand l'onglet est affiché ; visible station notée ou non).
- **Haut de l'écran** : argent, puis gains €/s (6 px dessous), puis la planche du Réveil (mesurée sous la ligne des gains, `RefonteHud.carnetBottom`). Écran étroit : réputation et niveau passent sous la ligne des gains (`CarnetRules.TopRow`, sans le cartouche).
- Tests : `IncomeLine.spec` (PerMinuteAmount, TopRow), `BeautyTierUi.spec`, `PurchaseJoy.spec`, `HudTv.spec`, `Carnet1.spec`.
