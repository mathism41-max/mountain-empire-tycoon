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
