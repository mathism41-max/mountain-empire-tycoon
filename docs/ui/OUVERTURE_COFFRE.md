# Ouverture des coffres (DEC-097 point 23, étape 3)

Statut : **généré** le 2026-12-09 (ui-ux). Rien n'est vu en Play. Tout est **éteint** tant que le serveur n'est pas branché (§12) : aucun écran ne s'ouvre sans un appel du Lead.
Code (`src/client/UI/`) : `ChestOpeningRules` (règles pures, testées), `ChestOpening` (coffre dans le monde, orchestration), `ChestStrips` (bandes et résumé), `ChestPicker` (menu de choix), `FrostScreen` (givré, diamant givré), `RarityBeam` (rayon de lumière), retouches de `RarityReveal`, `Refonte` (initialisation), `SettingsScreen` (réglage), `Strings` (`Chest`, `Settings.Rows.fastOpen`), `FeedbackSounds` (7 sons provisoires). Tests : `tests/unit/ChestOpening.spec.luau` (écrits, **non exécutés**).
Sources : DEC-097 points 17 à 23, `RARITY_REVEAL.md`, `SAC_ET_REVELATION.md`, ECONOMIE_BOUTIQUE_V2 §2.4 (pitié), §2.8 (honnêteté), §17 (liste v6, chances).

## 1. Principe et honnêteté
- Le **serveur tire tout avant l'animation** ; le client met en scène des résultats connus.
- **Lumière du couvercle** : elle part d'une rareté au plus 3 crans sous le résultat (jamais sous la rareté la plus basse du coffre) et monte **d'un cran à la fois**, à des instants tirés au hasard. Elle ne dépasse **jamais** la vraie rareté, ne redescend jamais, et finit **toujours** dessus avant l'ouverture (test « lumière du couvercle »).
- **Bandes** : toutes les cartes de remplissage sont tirées selon les **vraies chances** du coffre, sans retouche des voisines. La bande s'arrête **au milieu** de l'objet gagné (± 18 % de sa largeur), jamais au bord d'une carte : aucun « presque gagné ».
- **Compteur de garantie** : ligne neutre, sans « plus que », sans point d'exclamation, sans clignotement, jamais à côté d'un bouton d'achat.

## 2. Ouverture dans le monde (1 coffre, ou le coffre d'un lot) : RETIRÉE le 2026-12-10
> **Mise à jour du 2026-12-10 (ui-ux, DEC-129 §4 : toute l'ouverture dans l'interface ; version de test du soir).** Plus de coffre qui sort de la neige, plus de caméra, plus de plaque dans le monde. **Toutes** les ouvertures (coffre acheté, coffre en réserve, coffre de glace du cadeau du jour, coffre de bienvenue de Marcel, « Ouvrir encore ») passent par les bandes (§4) :
> - **1 coffre** : une seule bande, centrée, agrandie (× 1,4, bornée par la zone sûre), titre « Ouverture du coffre » ; défilement, tics, ralentissement, arrêt, cartouche et son de la rareté ; 0,7 s après l'arrêt (ou tout de suite avec « Passer »), la bande se ferme et la **révélation** (`RarityReveal`, `fromChest = true` : titre « MYTHIQUE ! », teinte, rayon `RarityBeam` dès Limité, boutons de carte) prend la suite. Pas de « Ouvrir encore » pour un seul coffre (comme avant).
> - **2 à 10 coffres** : inchangé (§4 et résumé).
> - **Titre** : coffre de glace = « Coffre de glace · Épique ou mieux » au-dessus des bandes ; sinon la **ligne de garantie** s'écrit sous les bandes (neutre, §7). Petit grincement du couvercle au départ.
> - Blocages inchangés (course, cinématique, construction, dameuse, motoneige, fenêtre, en l'air, trop vite). Le tableau ci-dessous et le §3 décrivent l'ancienne scène, gardée pour mémoire ; la refonte complète suit la maquette `docs/ui/maquettes/ouverture-coffre-bande-2026-12-10.md`.

| Temps | Ce qu'on voit | Ce qu'on entend |
|---|---|---|
| 0 → 0,45 s | le coffre sort de la neige à 7 studs devant le personnage, face avant vers lui ; la caméra glisse pour cadrer le joueur et le coffre (le personnage ne bouge pas) | toc feutré à l'arrivée ; montée sonore dès Épique |
| tremblement (0,6 s Commun → 2,8 s Divine, l'anticipation de RARITY_REVEAL) | le coffre tremble de plus en plus ; la fente lumineuse du couvercle prend une couleur, puis **monte** d'une rareté, parfois plusieurs fois | « ding » plus aigu à chaque montée, petite vibration |
| 0,35 s | le couvercle bascule sur sa charnière, éclat de lumière | grincement du bois |
| ensuite | 1 coffre : la révélation (`RarityReveal`) commence **à l'éclatement** ; lot : les bandes | sons de la rareté |

- Le coffre reste en fond pendant la révélation ou les bandes, puis redescend dans la neige ; caméra et commandes sont rendues.
- Coffre d'un lot : cartouche de laiton « × 10 » et lumière qui monte jusqu'à la **meilleure** rareté du lot.
- **Plaque** au-dessus du coffre (papier bordé de cuir, en studs, rétrécit avec la distance) : compteur de garantie (§7).
- **Passer** : Croix, Rond, Espace, bouton « Passer » (tactile, souris) dès 0,35 s : le couvercle s'ouvre tout de suite.
- **Caméra** : seulement si elle est libre (mode Custom) ; coupe franche si « Réduire les mouvements ».
- **Jamais** pendant une course, une cinématique, la construction, la dameuse, une balade en motoneige ou une fenêtre ouverte ; ni en l'air ou lancé à plus de 24 studs/s. Le lot attend, un message l'explique une fois (« Pas pendant une course : ton coffre t'attend. »), puis il s'ouvre dès que c'est libre.

## 3. Montée de la lumière : exemple
Coffre du sommet (Commun à Divine), résultat Mythique : la lumière peut partir de Mythique (30 %), Légendaire (40 %), Épique (20 %) ou Rare (10 %), puis monter d'un cran à chaque tranche de 30 à 90 % du tremblement. Un Commun d'un coffre en pin : une seule couleur.

## 4. Ouverture multiple (2 à 10 coffres)
```
              Ouverture de 6 coffres
 ┌cuir──────────────────────────────┐
 │[◆][◆][◆][◆][▼][◆][◆][◆][◆]       │  Rare ◆◆◇◇◇◇
 │[◆][◆][◆][◆][▼][◆][◆][◆][◆]       │  ❄ Épique ◆◆◆◇◇◇
 │ … une bande par coffre            │
 └───────────────────────────────────┘
                                         [◯ Passer]
```
- Une bande de **papier crème** dans un **cuir surpiqué** par coffre, toutes ensemble, les unes sous les autres ; **repère de laiton** en haut et en bas du centre. Cartes : papier teinté de la couleur de rareté, liseré de la même couleur, **losanges de rang** (« ◆◆◆◇◇◇ », ou « ◆3 » quand la carte est petite) ; image d'objet si le Lead fournit une réserve d'images par rareté (`SetPool`).
- Départ rapide, **ralentissement continu**, arrêt net (aucun rebond, aucun recul). La bande n° i s'arrête 0,22 s après la précédente (3,2 s pour la 1re ; 10 bandes : 5,2 s). À l'arrêt : la carte gagnée se retourne (icône de l'objet, cadre épais, petit saut), son nom de rareté s'inscrit à droite sur un cartouche, son de la rareté (plus doux), vibration dès Épique ; « ? » pour un objet secret.
- Tic de bois quand les cartes passent sous le repère (30 par seconde au plus, toutes bandes).
- **Passer** (Rond, Croix sur le bouton choisi, Espace, Retour arrière, Échap si Roblox la laisse passer, bouton tactile) : directement au **résumé**.
- **Performance PS5** : 9 cartes visibles au plus par bande ; **11 cadres réutilisés** par bande, construits une seule fois pour 10 bandes (110 cadres) ; à chaque image, une seule position écrite par bande ; le contenu d'un cadre n'est réécrit que quand une carte passe le repère ; l'icône de l'objet gagné n'est construite qu'à l'arrêt.
- Taille : 2 bandes = cartes de 124 px de haut ; 10 bandes = 39 px (référence 720p ; 58 px sur une télé 1080p). Lisible par la couleur et le rang ; le **résumé** donne tout en clair.

### Résumé
- Titre « Tes trouvailles · 10 objets ». À gauche, la grille des autres gains (3 colonnes, du moins bon au meilleur) : icône, nom, rareté + losanges, « Nouveau » ou « +1 ★ · +25 éclats », ❄ / ◆. À droite, **le meilleur en dernier et en grand** : titre crié dès Légendaire, carte, ruban de rareté, cartouche givré / diamant (numéro gravé), « Le plus beau · Nouveau », et **ses boutons de carte** (Poser maintenant / Équiper / Mettre dans le sac + Plus tard, mêmes règles que `SAC_ET_REVELATION.md` §2). « Tout est rangé dans ta Collection. »
- Ordre : objet secret > rang > diamant givré > givré > nouveau > doublon ; égalité : ordre des coffres.
- Son, vibration, effet de givre et rayon **une seule fois**, pour le meilleur gain.
- Manette : bouton principal choisi (actif après 0,4 s), Rond = Plus tard.

## 5. Givré et diamant givré (`FrostScreen`)
| | Givré | Diamant givré |
|---|---|---|
| Glace | gagne les **bords** de l'écran (0,45 s) | couvre **tout l'écran** (0,6 s) |
| Craquements | 3 fissures blanches depuis un point d'impact, craquement | 7 fissures |
| Fin | la glace fond (0,6 s) | la glace **éclate** : éclair blanc doux, 28 éclats qui tombent, son d'éclatement |
| Après | — | le **numéro de série se grave** sur la carte, caractère par caractère (0,9 s) |
- Une seule couche par-dessus tout, rien d'interactif. Passer efface la glace en 0,2 s et grave le numéro d'un coup.
- Le **rayon au-dessus de la station visible sur tout le serveur** est envoyé par le Lead à tous les clients (§6) ; ce client ne l'invente pas.

## 6. Rayon de lumière (dès Légendaire, `RarityBeam`)
| | Légendaire | Mythique | Divine | Diamant givré (station) |
|---|---|---|---|---|
| Hauteur (studs) | 140 | 180 | 240 | 420 |
| Largeur | 2,5 | 3,5 | 4,5 | 8 |
| Durée | 4 s | 5 s | 6 s | 10 s |
| Visible jusqu'à | 220 studs | 280 | 360 | tout le serveur |
| Couleur | or | rouge | arc-en-ciel doré qui tourne | blanc glacier |
- Deux faisceaux superposés (couleur + cœur blanc) qui font face à la caméra, fondus vers le haut, une lumière au pied. Il s'élargit en 0,35 s, respire doucement, s'efface en 1 s.
- Le rayon suit le joueur (attaché à son personnage, aucune mise à jour par image). **4 rayons au plus** à la fois sur un client (le plus ancien part, jamais un rayon de diamant).
- Le joueur qui ouvre voit le sien au moment de l'ouverture (`ChestOpening`, `ChestStrips`). Les **autres** le voient quand le serveur le leur annonce.
- Réglages : Effets visuels Désactivés = rayon moitié moins large, sans lumière ni respiration ; Réduire les mouvements = ni respiration ni couleur qui tourne ; moins de flashs = apparition en 0,8 s.

## 7. Compteur de garantie et menu de choix (`ChestPicker`)
- Texte : « Divin garanti dans 12 coffres », « Mythique ou mieux garanti dans 7 coffres », « Divin garanti au prochain coffre ». Chiffres : règles de pitié de `Config/EconomyShop.Chests` et compteurs du joueur. Sur le coffre : la garantie la plus haute ; dans le menu : la plus haute sur la ligne, toutes dans le cadre des chances.
- **Menu de choix** (fenêtre du carnet « Mes coffres ») : une ligne par genre de coffre **en réserve** (nom, « 3 en réserve », garantie, nombre ◀ 3 ▶, cartouche « Ouvrir 3 »). À droite, **les chances du coffre choisi** (total 100 %, « 0,45 % » à la française, givré, diamant et objet secret si le serveur les donne) : affichées avant l'ouverture (§2.8).
- Manette : haut / bas = coffre, gauche / droite = nombre (1 à 10, borné par la réserve), Croix = ouvrir, Rond = fermer. Clavier : flèches, clic, Retour arrière. Tactile : flèches ◀ ▶ de 44 px, toucher la ligne.
- Avant d'envoyer : mêmes blocages que §2 ; si bloqué, la raison s'écrit, la fenêtre reste ouverte. Sinon la fenêtre se ferme et l'intention part (Lead).
- Vide : « Aucun coffre en réserve. Les quêtes et le cadeau du jour en donnent. »

## 8. « Ouverture rapide » (Paramètres > Cinématiques, Oui / **Non**)
- (2026-12-10) 1 coffre : la bande en 1,3 s, puis la révélation en plan court. 2 à 10 : les bandes en 1,3 s, décalage 0,06 s, puis le résumé.
- Ligne cachée tant que la sauvegarde des réglages n'a pas le champ `chests.fastOpen` (Lead).

## 9. Confort (comme RARITY_REVEAL §3)
| Réglage | Effet |
|---|---|
| Réduire les mouvements | coffre qui ne tremble pas, apparaît sans monter de la neige, caméra en coupe franche ; bandes **sans défilement** (chaque bande apparaît arrêtée sur son objet, l'une après l'autre) ; pas d'éclats de glace (fondu), numéro affiché d'un coup ; rayon fixe |
| Effets visuels Réduits / Désactivés | moins d'éclats / ni fissures ni éclats, glace réduite aux bords ; rayon fin sans lumière |
| Moins de flashs | pas d'éclair à l'éclatement de la glace ; lumière du couvercle en fondu ; rayon qui apparaît lentement |
| Cinématiques courtes | bandes 2,2 s ; glace 40 % plus courte ; révélation courte |
| Sons, vibrations | par `UI/Feedback` (réglages du joueur) ; rien pendant une cinématique |

## 10. Sons (provisoires, déjà dans le jeu, hauteur différente ; non écoutés)
Arrivée du coffre (toc feutré), montée de la lumière (ding), couvercle (bois), tic des bandes, arrêt d'une bande (tampon), craquement de glace, éclatement. **7 sons à demander au créateur** (originaux ou bibliothèque gratuite de Roblox) : coffre qui se pose dans la neige 0,4 s ; montée de la lumière (note de cloche, 3 hauteurs) 0,3 s ; couvercle de bois et ferrures 0,6 s ; tic de bois très court 0,05 s ; tampon sur papier 0,2 s ; craquement de glace 0,5 s ; glace qui éclate en morceaux 1 s.

## 11. Veille (genre « coffres à ouvrir ») : ajouts proposés, classés (aucune copie)
Observé dans les jeux à coffres et à cartes (Roblox et consoles) : suspense avant l'ouverture, bandes ou cartes qui défilent, bouton pour aller vite, résumé des gains, compteur de garantie visible, chances consultables.
1. **Fait** : passer à tout moment, résumé trié, compteur de garantie, chances affichées, ouverture rapide.
2. **Fait (DEC-097 point 28.1, généré)** : « Ouvrir encore » sur le résumé, sous la grille à gauche (« Ouvrir encore 5 »), même coffre, même nombre, borné par la réserve **relue au résumé** (`ChestPicker.Stock`) ; réserve vide : pas de bouton, jamais d'achat. Une pression (Croix sur le bouton ; manette : gauche depuis les boutons de la carte). Même chemin et mêmes blocages que « Ouvrir » du menu (`ChestPicker.Request`). Ouverture multiple seulement (le résumé n'existe qu'à partir de 2 coffres).
3. **Fait (point 28.2, généré)** : historique des 20 dernières ouvertures (`UI/ChestHistory`), lecture seule : objet, rareté en mot + losanges, ❄ / ◆, coffre, « il y a 3 h ». Ouvert depuis « Mes coffres » (Triangle, clic, toucher), qu'il remplace à l'écran ; Rond revient au menu. La Collection l'ouvrira par `ChestHistory.Open()` quand elle existera. Données : §12 point 9.
4. **Fait (point 28.3, généré)** : battement de cœur (deux coups, 0,55 puis 0,85) à **l'arrêt** de la bande qui porte le meilleur gain du lot, s'il est Épique ou mieux (ou secret) ; jamais pendant le défilement, rien si on passe ; coupé par le réglage Vibrations (`UI/Feedback`).
5. **Plus tard** : vue 3D de l'objet gagné dans la carte (ViewportFrame), quand les modèles de l'Art seront prêts.

## 12. Branchements à faire par le Lead (rien n'est écrit hors de `src/client/UI`)
1. **Modèle du coffre** : `ReplicatedStorage.MET_Assets.Chests.<Pine|Alpine|Summit|Glow>` (Model, `PrimaryPart` = « Base », face avant = -Z, pièce ou modèle « Lid », `Attachment` « Hinge » sur l'arête arrière (axe X), pièce(s) « Glow » (Neon, la fente lumineuse), `PointLight` « LidLight » facultative). Sans modèle : coffre provisoire en pièces simples.
2. **Remote d'ouverture multiple** : intention `ChestOpenKind(kind, count)` (1 à 10, borné par la réserve) depuis `ChestPicker.SetHandler(function(kind, count) … end)` ; le serveur tire les `count` résultats d'un coup (pitié par coffre, dans l'ordre), puis appelle côté client `ChestOpening.Play({ kind, results, pityCounters }, callbacks)`.
3. **Données de chaque résultat** (`results[i]`) : `rarity`, `name` (affiché), `icon` ou `image`, `id`, `category`, `duplicate`, `shards`, `stars`, `starAdded`, `pity`, `variant` (« Frost » / « DiamondFrost »), `serial`, `secret`, `bagFull`. Rappels : `onPlace(i)`, `onEquip(i)`, `onBag(i, slot?)`, `onClosed()`.
4. **Rayon** : Remote serveur → clients proches (rayon §6) quand un joueur obtient Légendaire ou mieux : `RarityBeam.Show(joueur, rareté, false, délai)` avec délai ≈ durée de la scène du monde (`ChestOpeningRules.WorldPlan(rareté).total`, 0 en ouverture rapide) ; **sans** le joueur lui-même (il voit déjà le sien). Diamant givré : à **tous** les clients, joueur compris, `RarityBeam.Show(positionAuDessusDeLaStation, rareté, true, délai)`, plus l'annonce existante (`ServerBanner`).
5. **Compteur de pitié** : `pityCounters` du genre (champ v16 `chestPity`, avant l'ouverture) dans `Play`, et `ChestPicker.SetData({ stock = { Pine = n, … }, pity = { Pine = { … }, … }, frost = 0.02, diamond = 0.001, secretOneIn = { Pine = 13000, … } })` à chaque changement ; `ChestPicker.Open()` depuis le menu ou la Collection.
6. **Réglage** : champ `chests.fastOpen` (booléen, défaut `false`) dans `Utilities/SettingsRules` (nouveau format), puis `ChestOpening.SetPreferences({ fast = …, short = cinematics == Courtes })` au chargement et à chaque changement.
7. **Facultatif** : `lockControls(on)` dans les dépendances de `ChestOpening` (Refonte) pour geler les déplacements pendant la scène ; `ChestOpening.SetPool({ [rareté] = { "rbxassetid://…" } })` pour des images sur les cartes de remplissage.
8. **Tests** : `ChestOpening.spec` ajouté à `EXPECTED_SPECS` (`tests/unit/RunAll.luau`).
9. **Historique (DEC-097 point 28.2), contrat demandé au Lead** :
   - profil : champ `chestHistory`, liste circulaire de **20** entrées au plus (la plus ancienne sort), écrite par le serveur à chaque ouverture, dans l'ordre des coffres du lot ; migration : liste vide ;
   - entrée : `{ at: number (os.time() du serveur), kind: ChestKind, rarity: string, name: string, icon: string?, variant: "Frost" | "DiamondFrost"?, serial: number?, secret: boolean?, duplicate: boolean? }` (type `ChestOpeningRules.HistoryEntry` ; à recopier dans `Types/Chest` par le Lead) ; objet secret : le serveur envoie le nom que le joueur a le droit de voir ;
   - client : `ChestHistory.SetData(liste)` au chargement et après chaque ouverture (même Remote que `ChestPicker.SetData`, ou un champ `history` dans ses données). Aucune intention envoyée par cet écran.
10. **« Ouvrir encore »** : rien à brancher de plus que `ChestPicker.SetHandler` et `ChestPicker.SetData` (réserve à jour avant l'affichage du résumé : le serveur décompte la réserve avant d'envoyer les résultats).

## 13. Contrôles en Play (Studio Director)
1. Barre de commande (client) : `local O = require(game.Players.LocalPlayer.PlayerScripts.Client.UI.ChestOpening) ; O.Play({ kind = "Summit", results = { { rarity = "Mythic", name = "Essai" } }, pityCounters = { 3, 18 } })` : (2026-12-10) une seule bande agrandie, titre « Ouverture du coffre », ligne de garantie dessous, arrêt sur une carte Mythique, puis révélation « MYTHIQUE ! » et rayon. Même appel avec `ice = "Epic"` : titre « Coffre de glace · Épique ou mieux », pas de ligne de garantie.
2. Même appel avec 10 résultats variés (dont `variant = "DiamondFrost", serial = 12` sur un Légendaire) : bandes, arrêts décalés, résumé (meilleur à droite), glace qui éclate, gravure, rayon.
3. Passer à chaque étape (manette, clavier, tactile). Réduire les mouvements, Effets visuels Désactivés, Taille de l'interface 80 / 100 / 120 %, fenêtre basse et 21:9 : rien de coupé.
4. Pendant une course (`RaceTrack` non vide) : rien ne s'ouvre, message, ouverture à l'arrivée.
5. Mesure de coût : MicroProfiler pendant 10 bandes (objectif < 1 ms de script client par image).

## 14. Arène 3D d'un seul coffre (DEC-133, ui-ux, 2026-12-10 soir)
Statut : **généré** (stylua, rojo build ; tests écrits, non exécutés ; aucun Play). Les bandes restent pour 2 à 10 coffres et en secours.

**Déroulé (1 coffre)** : `ChestOpening.start` -> `arena.Play(ArenaRequest, ArenaOptions)` (`ChestOpeningRules.ArenaRequest` / `ArenaOptions` : objet tiré par le serveur ; objet secret sans image ni nom sur le socle ; `revealSound = false`, `holdAtReveal = true` ; « Réduire les secousses » compte comme « Réduire les mouvements », comme les cinématiques). Plus de grincement `ChestCreak` au départ (l'arène a ses sons).
1. **Pendant la scène** : textes flottants et retours de jeu coupés tout de suite (`Feedback.SetSceneMode` : événements « Effects » ignorés ; sons d'interface, `PlayTone` et `PlayPulses` gardés) ; autres déblocages en attente (`RarityReveal.SetHold`) ; HUD, interface de Roblox et messages non vitaux cachés **sous l'écran noir** (premier `PhaseChanged` de l'arène, au plus tard après `Transition.blackIn`) par `Cinematic/Heritage/UiHider.Begin(ChestOpeningRules.ArenaKeep)` : restent l'écran noir (29), « Passer » (30), la révélation (30, 31), la glace des objets givrés, le choix de la place du sac.
2. **Passer** (`UI/ChestArenaSkip`, écran `MET_ChestArenaSkip`, 30) : bouton en bas à droite dans la zone sûre (« ◯ Passer », « Espace : passer », « Passer » selon l'appareil), ~~Croix,~~ Rond, Espace, Entrée -> `arena.Skip()` (**Rond seulement à la manette depuis DEC-160 point 5, voir §15**). Garde 0,35 s (l'appui qui a ouvert ne passe rien ; le bouton apparaît à ce moment), 0,25 s entre deux appuis. Rien n'est sélectionné à la manette pendant la scène (pas de double appel). Échap reste au menu de Roblox.
3. **Révélation** (`handle.Revealed`) : « Passer » caché, puis `RarityReveal.Play(item, …)` avec `item.inArena = true` (`RarityRevealRules.ForArena`) : ni voile, ni teinte, ni éclair, ni rayons, ni étincelles par-dessus la scène ; titre crié en haut de la zone sûre ; **carte compacte sans image** (l'objet est sur son socle 3D), à 85 %, et boutons en bas ; 220 px de référence gardés libres au milieu ; carte 0,5 s après l'éclatement ; son de la rareté, vibrations, glace des objets givrés gardés. La révélation de l'arène passe devant la file et n'attend aucune fenêtre. Fermer la carte (Plus tard, Rond, Poser, Équiper, Sac) -> `arena.Close()`.
4. **Fin** (`handle.Finished`, écran noir complet) : tout est rendu (HUD, Roblox, messages, retours, déblocages en attente, sélection manette d'avant) ; l'action de la carte (Poser maintenant, Équiper, Sac) part **à ce moment-là**, caméra et contrôles rendus (sinon la construction se battrait avec la caméra de l'arène) ; rayon `RarityBeam` dès Limité au retour dans le monde (après `Transition.out`) ; lot suivant.
5. **Secours** (jamais bloqué) : arène non injectée, refus de `Play` ou résultat invalide -> les bandes ; arène finie sans révélation (erreur) -> la révélation seule (`fromChest`), puis fin ; carte de révélation impossible -> l'arène se ferme ; aucun `Finished` après `RevealHoldMax + 90` s -> tout est rendu et la file reprend.

**Branchement** : `ChestOpening.SetArena(arena)`, appelé par `ChestController.Start` (une ligne ajoutée par l'ui-ux, signalée au Lead) avec `Controllers/ChestArenaController`. Tests : `ChestOpening.spec` (« arène 3D »), `RarityReveal.spec` (« arène des coffres »).

**Contrôles en Play** (Studio Director) :
1. Ouvrir UN coffre (Boutique, manette) : écran noir et ligne, HUD disparu sous le noir (argent, +XP, boutons, barre d'objets, chat Roblox), aucun « +€ » ni « +XP » pendant la scène (laisser des visiteurs payer), « ◯ Passer » en bas à droite ; à la révélation : titre en haut, objet 3D visible au milieu, carte compacte et boutons en bas ; Rond -> fondu au noir, HUD revenu, rayon de lumière si Limité ou mieux. Mesurer `AbsolutePosition` de `MET_RarityReveal.Root.Center.Stage.Card` et `Shout` en 1920 × 1080, 1280 × 720 et Taille de l'interface 120 % : rien ne couvre l'objet 3D.
2. Rond tôt (≤ 0,3 s) : rien ; Rond ensuite : saut à la révélation ; la Croix ne passe plus rien ; sur la carte d'un coffre seul : Croix = bouton principal (actif après 0,4 s), Rond = Plus tard. Clavier : Espace ; souris : bouton ; tactile (Device Simulator) : bouton « Passer » ≥ 44 px.
3. « Poser maintenant » sur un objet de décor : la construction s'ouvre APRÈS le retour de la caméra (pas de caméra qui saute). Sac plein : le choix de la place s'affiche par-dessus.
4. Lot de 3 coffres : voir §15 (arène, puis résumé). `ChestOpening.SetArena(nil)` puis un coffre : une bande (secours).
5. Réduire les mouvements (Roblox), Réduire les flashs, Effets visuels Désactivés, Cinématiques courtes, Ouverture rapide : options reçues par l'arène (`ChestArenaController.GetDebug()`).
6. Pendant la scène, un déblocage de mission ou un message : il attend la fin et s'affiche ensuite.
7. **Étiquettes du monde** (correctif du Play du 2026-12-10 soir, `UI/WorldLabels`) : près d'une plaque à vendre, d'un guichet et d'un vestige, ouvrir UN coffre : aucun prix de plaque, aucune bulle, aucune flèche ni médaille par-dessus la grotte ; carte de l'objet de l'arène visible ; au retour, tout est revenu. Règle : étiquettes du Workspace allumées et `AlwaysOnTop`, hors du modèle `MET_ChestArena` (`ChestOpeningRules.HideWorldLabel`), cachées sous l'écran noir ; une étiquette rallumée par son module pendant la scène est recoupée ; seules celles cachées par nous et encore éteintes reviennent. L'invite flottante est suspendue pendant la scène (`WorldPrompt.SetSuppressed`).

## 15. Lots dans l'arène, « Passer » au Rond, son unique (DEC-160 point 5, ui-ux, 2026-12-11)
Statut : **généré** (stylua sur copie LF, `rojo build` ; tests `ChestOpening.spec` mis à jour, non exécutés ; aucun Play). Le créateur teste ce soir.

1. **« Passer » = Rond seulement** à la manette (`ChestOpeningRules.ArenaSkipKey` : `ButtonA` retiré ; Espace et Entrée au clavier gardés ; bouton « ◯ Passer » à l'écran, déjà au Rond). Les guides se passent toujours avec la Croix (DEC-157, rien touché).
2. **Lot de 2 à 10 coffres** : `ChestOpeningRules.UseArena(count, true)` vrai de 1 à 10 -> `ChestArenaController.PlayBatch(ArenaRequests(...))` (une demande par coffre, dans l'ordre : l'index de `ChestRevealed(n)` est celui des résultats ; un seul résultat invalide : les bandes). On reste dans la grotte, le coffre suivant redescend à la place de l'ancien.
3. **Carte à l'instant exact de la révélation** : `Revealed` (un coffre) ou `ChestRevealed(n)` (lot) -> `RarityReveal.Play` dans le même appel (aucun délai ; la carte apparaît à l'éclatement, `fromChest`). Un coffre : comme avant (titre en haut, carte compacte et boutons en bas). **Lot** : `item.chain = true` : carte d'information sans bouton et sans « Passer » propre (Rond et Espace restent à `ChestArenaSkip`, qui passe au coffre suivant) ; la carte suivante remplace la précédente sans clignotement (`Play` puis `Close(true)`), et la carte est retirée `Chain.hold + 0,6 s` après sa révélation. Au dernier coffre, le bouton devient « ◯ Continuer » (`Strings.Chest.ContinueHint`, `ChestArenaSkip.SetDone`) et mène à la sortie.
4. **Résumé de fin de lot** : à `Finished`, `ChestStrips.Play({ summaryOnly = true })` : le résumé seul (grille des autres gains, meilleur en grand, Poser / Équiper / Sac, Ouvrir encore), **sans bandes, sans son, sans vibration, sans givre ni rayon** (l'arène et ses cartes les ont déjà donnés ; le rayon `RarityBeam` du meilleur gain dès Limité est lancé par `ChestOpening` au retour dans le monde). Garde de 0,4 s sur les touches de fermeture du résumé (les Rond qui passaient les coffres ne le ferment pas). Arène interrompue avant le premier coffre : les bandes complètes, comme avant. Arène interrompue plus tard : le résumé (rien de perdu).
5. **Un seul son** : `RarityReveal.doBurst` ne joue plus `Reveal<Rareté>` ni la cloche quand `item.inArena` (l'arène les joue, calés sur l'explosion) ; le son du givre (`variantSound`), les vibrations et la glace restent. `ArenaOptions.revealSound = true` (valeur par défaut du contrat ; non lue par le contrôleur aujourd'hui).
6. **Bandes gardées** : le code de `UI/ChestStrips` et de l'ouverture par bandes est intact (secours : arène absente, `PlayBatch` absent, demande refusée ou invalide). Réglage : `ChestOpeningRules.StripsForBatch` (faux par défaut ; vrai = bandes pour 2 à 10 coffres, comme avant DEC-160).

**Contrôles en Play** (Studio Director, pas fait) :
1. Un coffre : Rond saute le tourbillon puis ferme ; la Croix ne passe rien ; le son de la rareté ne passe qu'UNE fois (explosion), y compris Mythique et plus (cloche).
2. Lot de 3 (« Ouvrir × 3 » depuis le menu des coffres) : la carte du coffre 1 apparaît au même instant que l'objet ; la carte 2 remplace la 1 sans clignotement ; « ◯ Continuer » au 3e ; puis le résumé avec les boutons du meilleur gain (aucun son en double, pas de glace rejouée).
3. Lot de 10 : Rond répété passe coffre après coffre sans bloquer ; l'écran « Passer » ne disparaît jamais en cours de lot ; HUD rendu à la fin.
4. Réduire les mouvements, Ouverture rapide, Cinématiques courtes : lot sans erreur dans la sortie. `ChestOpening.SetArena(nil)` : bandes pour tout (secours).
5. Objet givré / diamant givré / secret dans un lot : carte (« ??? » puis nom), givre de la carte, résumé avec le numéro gravé.
