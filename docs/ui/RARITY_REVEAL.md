# Déblocage d'un objet selon sa rareté (DEC-097)

Statut : **généré** le 2026-12-09 (ui-ux). Code : `src/client/UI/RarityRevealRules.luau` (règles pures), `src/client/UI/RarityReveal.luau` (affichage), sons provisoires dans `FeedbackSounds`, tests `tests/unit/RarityReveal.spec.luau` (écrits, **pas encore exécutés** : Studio). `stylua --check` et `rojo build` passent. Rien n'est vu en Play : aucun écran d'ouverture de coffre n'existe encore (lot G3).

Sources : DEC-097 points 1 à 6 (`docs/Decisions.md`), Art Bible §55-56 (grille de prestige, signature dans le monde), Config/Rarities (noms, ordre, couleurs), DEC-076 (carnet de Steve).

## 1. Principe

- Le serveur tire l'objet **avant** l'animation (Types/Chest). Le client met en scène le résultat, rien d'autre.
- Chaque rareté est **nettement au-dessus** de la précédente sur **chaque** canal : durée, lumière, particules, voile, son, vibration, taille de l'objet, titre (contrôlé par le test « échelle »).
- **Vrai palier entre Rare et Épique** : l'Épique ajoute d'un coup le faisceau de lumière, les rayons qui tournent, l'éclair, la montée sonore et la secousse d'écran (5 nouveautés, test : au moins 3, et un saut d'intensité plus grand que Commun → Rare).
- **Mouvement de l'objet seulement dès Légendaire** (DEC-097 point 5) : il flotte et se balance ; en dessous, il est posé, immobile.
- **Toujours passable** dès 0,35 s (l'appui qui a ouvert le coffre ne passe rien) : Croix, clic, toucher, Espace ou Rond sautent à la carte finale, qui attend « Super ! » (Croix) ou Rond. Les sons de la rareté jouent même si l'on passe.
- **Jamais la couleur seule** : nom de la rareté écrit sur un ruban de cuir, losanges de rang (◆◆◆◇◇◇), titre crié dès Légendaire (« LÉGENDAIRE ! »), « Nouveau ! » ou « Déjà dans ta collection : +12 éclats », « Garanti ! » (pitié).
- **Limited** : à part (événements), au niveau Légendaire au moins, couleur caméléon qui tourne, son propre, losange unique « ◆ » et « ÉDITION LIMITÉE ! ».

## 2. Échelle (valeurs de départ, à régler en Play)

| | Commun | Rare | **Épique** | Légendaire | Mythique | Divin | Limitée |
|---|---|---|---|---|---|---|---|
| Durée (s) | **3,0** | 3,5 | 4,4 | **5,0** | 6,5 | **8,0** | 6,0 |
| Anticipation : coffre qui tremble (s · coups) | 0,6 · 1 | 0,8 · 2 | 1,3 · 3 | 1,5 · 4 | 2,0 · 5 | 2,8 · 6 | 1,8 · 4 |
| Étincelles de l'éclatement | 10 | 18 | 36 | 56 | 80 | 120 | 64 |
| Pluie d'or pendant la révélation | — | — | — | 24 | 40 | 64 | 32 |
| Ondes de choc | — | 1 | 2 | 2 | 3 | 4 | 3 |
| Faisceau vertical | — | — | **oui** | oui | oui | oui | oui |
| Rayons tournants (nombre · °/s) | — | — | **6 · 20** | 10 · 28 | 14 · 34 | 18 · 40 | 12 · 30 |
| Éclair blanc (opacité) | — | — | **0,35** | 0,5 | 0,6 | 0,7 | 0,55 |
| Secousse d'écran (px) | — | — | **3** | 4 | 5 | 6 | 4 |
| Voile sombre (transparence ; plus bas = plus solennel) | 0,62 | 0,56 | 0,42 | 0,34 | 0,24 | 0,14 | 0,26 |
| Teinte de la rareté (opacité au centre) | 0,06 | 0,12 | 0,28 | 0,36 | 0,45 | 0,55 | 0,40 |
| Couleur | fixe | fixe | fixe | fixe | fixe | **arc-en-ciel doré** | **caméléon** |
| Objet : taille · mouvement | 1,00 · non | 1,05 · non | 1,12 · non | 1,20 · **oui** | 1,28 · oui | 1,36 · oui | 1,24 · oui |
| Titre (px) | 30 | 34 | 42 | 52 + crié | 60 + crié | 68 + crié | 56 + crié |
| Son (§4) · volume | grelots · 0,55 | arpège · 0,65 | verre + **montée** · 0,75 | fanfare + montée · 0,85 | fanfare grave + cloche · 0,92 | carillon + cloche · 1 | scintillement grave + cloche · 0,9 |
| Vibration | 1 petite | 2 petites | 2 fortes | 3 qui montent | 4 qui montent | battement de cœur (5) | 3 mêlées |

Temps forts : **anticipation** (le voile et la teinte montent, le coffre tremble, la montée sonore dès Épique) → **éclatement** (éclair, étincelles, ondes, son de la rareté, vibration, secousse) → **révélation** (carte de l'objet qui grandit, rayons, faisceau, pluie d'or) → **carte** (boutons).

## 3. Réglages respectés

| Réglage | Effet |
|---|---|
| Réduire les mouvements (Roblox) | ni secousse, ni coffre qui tremble, ni rayons qui tournent, ni ondes, objet immobile, couleur fixe ; la durée, les sons et la lumière restent |
| Effets visuels : Réduits | étincelles et pluie divisées par 2, pas d'éclair |
| Effets visuels : Désactivés | ni étincelles, ni pluie, ni rayons, ni faisceau, ni éclair ; le son et la carte restent |
| Confort : moins de flashs | pas d'éclair, étincelles divisées par 2 |
| Confort : pas de secousses | pas de secousse d'écran |
| Cinématiques courtes (D12) | temps forts raccourcis de 40 %, jamais sous 2 s |
| Sons, volumes, vibrations | ceux des Paramètres (`Feedback.PlayTone`, `Feedback.PlayPulses`) ; rien pendant une cinématique |

## 4. Sons (DEC-097 point 6 : un son propre à chaque rareté)

**Provisoires** (aucun envoi, sons déjà dans le jeu, à une hauteur différente) : Commun = grelots, Rare = arpège de cloches, Épique = carillon de verre grave, montée = souffle qui monte, Légendaire = fanfare de cloches, Mythique = la même plus grave, Divin = carillon montant + souffle, cloche grave en couche finale (Mythique et plus), Limitée = scintillement grave. **Non écoutés.**

**Demande au créateur (8 sons originaux ou de la bibliothèque gratuite de Roblox, aucun son d'un autre jeu)** :
1. Commun : petit « tchac » de bois + grelot, 0,6 s.
2. Rare : trois notes de cloche qui montent, 0,8 s.
3. Épique : accord de verre + souffle, 1,2 s (doit sonner « au-dessus », c'est le palier).
4. Montée : souffle qui monte en 1,3 à 2,8 s (étirable).
5. Légendaire : petite fanfare de cuivres et cloches, 1,5 s.
6. Mythique : fanfare grave + timbale, 2 s.
7. Divin : chœur doux + carillon, 2,5 s.
8. Limitée : scintillement métallique qui change de couleur (glissando), 1,8 s.

## 5. Dans le monde (DEC-097 points 4 à 6) : aligné sur l'Art Bible §55.6

La référence est l'**Art Bible §55.6** (réponses du créateur) ; ui-ux n'ajoute que ce qui touche l'interface et le son :
- **Regard des visiteurs** (léger) : Commun à Épique rien ; Légendaire, 1 visiteur sur 5 à moins de 15 studs tourne la tête 1 à 2 s ; Mythique, il s'arrête aussi 2 s et parfois un **pictogramme d'étoile** style carnet (1 s, sans texte) ; Divine et Limited, 1 sur 3 prend une photo, pictogramme à la couleur de la rareté. Au plus 3 réactions à la fois dans la vue, aucune au-delà de 40 studs, au plus une par objet et par minute (ajout ui-ux, pour ne pas lasser). Le pictogramme : BillboardGui de taille fixe à l'écran, papier + étoile `GoldInk`, coupé si « Réduire les mouvements » (le regard reste).
- **Interactions** (axe I de l'Art) : Légendaire et Mythique réagissent à l'approche (12 studs), Divine aussi à l'usage ; liste des 12 Légendaires dans l'Art Bible.
- **Son de pose par rareté** (même famille que les sons du §4, joué une fois quand on pose ou équipe l'objet) : tapotement de bois → bois + clochette → cloche de fer forgé → carillon doré 3 notes → carillon grave + braise → harpe et cloches → cloche de cristal à l'envers (Limitée). Ambiance à 20 studs dès Légendaire. **7 sons de plus à demander** (en plus des 8 du §4), même règle : originaux ou bibliothèque gratuite de Roblox.
- Rien de cela n'est dans `src/client/UI` : c'est du code de contrôleur (VisitorController, objets posés, son spatial) **à faire par le Lead** avec les modèles de l'Art. L'interface fournit seulement le pictogramme et les noms de sons (`FeedbackSounds`).

## 6. Branchement (lot coffres G3, Lead)

```lua
RarityReveal.Play({
	rarity = draw.rarity, -- identifiant de Config/Rarities
	name = nomAffichéDeLObjet,
	icon = cléIcons, -- ou image = "rbxassetid://…"
	duplicate = draw.duplicate, shards = draw.shards, pity = draw.pity,
	canPlace = estUnDecor,
}, { onPlace = function() --[[ intention « poser maintenant » (U10) ]] end, onClosed = function() end })
```
**Carte v2 (2026-12-09)** : boutons Poser maintenant / Équiper / Mettre dans le sac + Plus tard, doublons à étoiles, givré, diamant givré, objet secret : champs et rappels en plus décrits dans `docs/ui/SAC_ET_REVELATION.md` §2 (`category`, `stars`, `starAdded`, `variant`, `serial`, `secret`, `bagFull`, `id` ; `onEquip`, `onBag(slot?)`). Sans ces rappels, la carte reste celle d'avant.
**Ouverture des coffres (2026-12-09, DEC-097 point 23 ; 2026-12-10 : plus de scène dans le monde, un seul coffre passe d'abord par une bande `UI/ChestStrips`, voir OUVERTURE_COFFRE §2)** : un coffre s'ouvre par `UI/ChestOpening`, qui appelle `RarityReveal.Play` avec `fromChest = true` (la révélation commence à l'éclatement, sans coffre dessiné) et `fast = true` en « Ouverture rapide ». Givré et diamant givré ajoutent l'effet d'écran `UI/FrostScreen` et la gravure du numéro. Voir `docs/ui/OUVERTURE_COFFRE.md`.
Déjà initialisé par `UI/Refonte` ; plusieurs déblocages d'affilée passent en file. `Refonte.IsWindowOpen()` et le blocage du HUD comptent le déblocage comme une fenêtre ; les messages attendent qu'il soit fermé.

## 7. Cas à vérifier en Play (Studio Director)

1. Barre de commande Studio, en Play : `require(game.Players.LocalPlayer.PlayerScripts.Client.UI.RarityReveal).Play({ rarity = "Epic", name = "Test" })` pour chaque rareté (Common, Rare, Epic, Legendary, Mythic, Divine, Limited) : durée ressentie ≈ 3 / 3,5 / 4,4 / 5 / 6,5 / 8 / 6 s ; le saut Rare → Épique se voit ; l'objet ne bouge qu'à partir de Légendaire.
2. Manette : Croix passe, Croix ferme ; Rond passe puis ferme ; après la fermeture, la sélection revient où elle était.
3. Réduire les mouvements, Effets visuels Désactivés, Confort : §3.
4. Deux appels d'affilée : le second attend la fermeture du premier.
5. Corrigé après le Play du 2026-12-09 (fenêtre 1734 × 514) : colonne centrée sur l'écran (titre, carte, boutons 28 px sous la carte agrandie), réduite pour tenir dans la zone sûre ; un seul couple d'écrans (un 2e exemplaire du module, barre de commande, transmet au premier par « PlayRequest », rien n'est construit côté serveur) ; attente des autres fenêtres (carte « Bon retour », carrousel, cadeau, Ma station, menu, cinématique). À revérifier : 16:9, 21:9, fenêtre basse, téléphone portrait ; ouvrir pendant la carte « Bon retour » : le déblocage part après sa fermeture.
6. Lisibilité à 2-3 m : nom de la rareté sur le ruban, losanges, titre crié ; texte jamais coupé à 80 / 100 / 120 % de Taille de l'interface.
