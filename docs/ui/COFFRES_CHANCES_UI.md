# Coffres du lancement : fenêtre « Détails » des chances et mises en scène par rareté

Version 1.0 · 2026-12-10 · Propriétaire : ui-ux · Relecteur : lead-luau-developer.
Statut : **généré** (stylua et rojo build passent ; spec non exécutée ; rien n'est vérifié en jeu).
Cadre : DEC-118 (coffres au lancement), DEC-097 (échelle de prestige), DEC-121 (VIP sans belvédère au lancement), règles de Roblox vérifiées (`docs/gemini/RELECTURE_COFFRES_LANCEMENT.md` §1), méthode chiffrée `docs/design/CHANCES_PAR_OBJET.md`, portée des ×2 `docs/design/COFFRES_V7.md` §22.

## 1. Fenêtre « Détails » (`src/client/UI/ChestOddsView.luau`, règles `ChestOddsRules.luau`)

**Objectif** : avant tout achat ou ouverture, montrer chaque issue possible avec sa chance, comme Roblox le demande pour un objet aléatoire payant, dans un écran lisible à 2-3 m.

**Accès** :
- menu des coffres (`ChestPicker`) : bouton portant le mot **« Détails »** (pas un (i)), sous le panneau des chances ; Carré à la manette, clic, toucher. La fenêtre remplace le menu à l'écran ; Rond y revient, sur le même coffre ;
- toute vitrine qui montre des coffres : `ChestOddsView.Open(view, { kind, onBuy, buyText, onBack })` (aucune vitrine de coffres n'existe encore dans le client : à brancher par le Lead quand elle arrivera).

**Maquette** (référence 1280 × 720, fenêtre 760 × 590) :
```
+--------------- [ Contenu et chances ] ---------------+
|                  Coffre alpin                        |
| Garanti : Épique ou mieux au plus tard au 10e coffre |   <- encre dorée
|   (encore 4)                                         |
| Où tu en es : 6 / 10                                 |
| Chocolat de chance actif : chances mises à jour      |   <- encre verte
| 2 tasses : +50 % de chances de variantes (...)       |
| +--------------------------------------------------+ |
| |▌Commun ◆◇◇◇◇◇ · 54,989 %                          | |   <- en-tête de groupe (sélectionnable)
| |▌Chance de chaque objet ci-dessous : 1,9639 %      | |
| | ▏Banc de pin                                      | |   <- un objet par ligne
| | ▏Lanterne · déjà possédé → 5 éclats               | |
| | ...                                               | |
| |▌Limitée ◆ · 0,02 %                                | |
| | ▏Comète de glace · 1 sur 25 000                   | |
| |▌Variantes de l'objet tiré                         | |
| | Givré : 3 %  ·  Diamant givré : 0,15 % ...         | |
| +--------------------------------------------------+ |
|  Chances arrondies : le total affiché peut ne pas    |
|  faire exactement 100 %.                             |
| [ Acheter · 1 500 € ]                 (Rond) Fermer  |   <- ou le message du joueur restreint
|   Haut / bas : défiler · ◀ ▶ : rareté · Rond : fermer |
+------------------------------------------------------+
```

**Données** : contrat du serveur (Lead, ne pas changer côté UI), `pct` en pourcentage 0..100 :
`OddsView = { kind, total, rounded, rarities = { { rarity, pct, items = { { id, pct, owned, shards? } } } }, pity = { opens, threshold, guarantee, pctNext? }?, luck = { cups, bonusPct }?, restricted }`.
Le client ne recalcule aucune chance (afficher = tirer, CHANCES_PAR_OBJET §2.2). `ChestOddsRules.Sanitize` écarte une entrée mal formée, une chance nulle (pas une issue) et les doublons d'objet.
Interprétations faites par ui-ux (à confirmer par le Lead) : `opens` = coffres ouverts depuis la dernière garantie, `threshold` = N (garantie au N-ième), `guarantee` = rareté plancher (« ou mieux » sauf si c'est la plus haute du coffre), `pctNext` = chance d'avoir la rareté garantie (ou mieux) à la prochaine ouverture ; `bonusPct` = bonus de chance de variantes en pour cent (+25 par tasse).

**Règles d'affichage** (testées par `tests/unit/ChestOddsUi.spec.luau`) :
- **Pourcentages** : 4 décimales au-delà du 1er chiffre non nul (4 dès 1 %), zéros de fin retirés, virgule, espace insécable avant « % » : 3,0714 % ; 0,05 % ; 0,0021 % ; 0,0083333 %. **Jamais « 0 % » pour une chance non nulle** (sous 1e-10 % : « < 0,0000000001 % »). Anglais : « 3.0714% ».
- **Groupes** dans l'ordre de `Config/Rarities` (mot + losanges + barre de couleur : jamais la couleur seule). Si tous les objets d'un groupe ont la même chance, elle est écrite une fois en tête : « Chance de chaque objet ci-dessous : X % » ; sinon chaque ligne porte la sienne.
- **Doublon** : « déjà possédé → N éclats » (encre dorée), ou « déjà possédé » si le serveur ne donne pas de nombre. **Limited** : « 1 sur 25 000 » sur sa ligne.
- **Garantie** : « Garanti : Épique ou mieux au plus tard au 10e coffre (encore 4) » + « Où tu en es : 6 / 10 » ; à la dernière ouverture : « Garantie active : cette ouverture donne au moins un objet Épique ». Ton neutre : aucun point d'exclamation, aucun « plus que ».
- **Chocolat** : « Chocolat de chance actif : chances mises à jour » + « 2 tasses : +50 % de chances de variantes (givré, diamant) ». Mise à jour **en direct** (`ChestOddsView.Update` / `ChestPicker.SetOdds`), sans rouvrir la fenêtre.
- **Variantes** et **objet secret** (« En plus de l'objet : objet secret, 1 sur 9 300, soit 0,010753 % », hors des 100 % ; pourcentage ajouté le 2026-12-10, QA m-4) : lignes passées par l'appelant (`notes`), venues de `ChestPicker.SetData` (frost, diamond, secretOneIn).
- **Mention d'arrondi** dès que `rounded` : « Chances arrondies : le total affiché peut ne pas faire exactement 100 %. »
- **Joueur restreint** (`restricted`) : le bouton d'achat est remplacé par « Ici, les coffres se gagnent avec les quêtes et les cadeaux. » Les chances restent affichées ; les coffres gagnés restent ouvrables dans le menu (sans bouton d'achat pour ce joueur ; achat en € : `COFFRES_ACHAT_UI.md`, DEC-123).

**États** : chargement (« Chargement des chances… », sélectionnable pour que la manette ait toujours quelque chose de choisi), vue illisible (« Chances indisponibles pour l'instant. Réessaie dans un moment. »), sans réponse après 5 s (QA m-8 : « Chances indisponibles pour le moment », repli sur les chances par rareté de la Config, aucun achat sur ce repli), normal, restreint, garantie active.

**Navigation** : manette : chaque ligne est sélectionnable (haut / bas, la liste suit), croix gauche / droite et L1 / R1 sautent d'une rareté à l'autre, Triangle achète (DEC-123, pastille Triangle sur le bouton), Rond ferme et rend la sélection à l'écran du dessous. Clavier : flèches gauche / droite, molette, Retour arrière. Souris et toucher : glisser, bouton « Fermer » (≥ 44 px). Sélection enfermée dans la fenêtre (`RefonteKit.Window`).

**Longueurs** : en-têtes et lignes tronquées en fin (« … ») plutôt que débordantes ; textes anglais ≈ +15 %. Taille : textes ≥ 18 px de référence.

**Performance** : ~125 lignes (catalogue v7) ; la liste est construite hors de l'arbre puis rattachée d'un coup ; un seul cadre de sélection partagé ; tout est détruit à la fermeture.

## 2. API pour le Lead Luau (branchement)

- `ChestPicker.SetOdds(view)` : chaque OddsView reçue du serveur (rangée par `view.kind`) ; met à jour le panneau du menu et la fenêtre « Détails » ouverte sur ce coffre.
- `ChestPicker.SetOddsRequest(fn)` : `fn(kind)` demande l'OddsView au serveur (appelée dans une tâche, une fois par genre à chaque ouverture du menu, et à chaque ouverture de « Détails ») ; la réponse revient par `SetOdds`. Rappeler `SetOdds` à chaque tasse bue ou finie, garantie qui avance, objet obtenu.
- `ChestPicker.OpenDetails(kind)` ; `ChestPicker.Open(kind?)` (sélectionne la ligne de ce coffre).
- `ChestOddsView.Open(view?, { kind, kindName?, notes?, onBack?, onBuy?, buyText?, english? })`, `Update(view, notes?)`, `Close()`, `IsOpen()`, `Kind()`.
- Démo : `require(game.Players.LocalPlayer.PlayerScripts.Client.UI.LaunchUiDemo)` puis `.Odds()`, `.OddsRestricted()`, `.OddsPicker()`, `.HideAll()`.

## 3. Mises en scène d'ouverture par rareté : pour le lot suivant (non codées)

**Pourquoi pas maintenant** : la demande « 3 s au plus, Passer dès la 1re image, pas de flash » (prompt Gemini, relecture §3) **contredit une décision du créateur** : DEC-097 point 6 (4) fixe ≈ 3 s Commun, 5 s Légendaire, 8 s Divine, toujours passable, et `RarityRevealRules` l'applique (durées 3 / 3,5 / 4,4 / 5 / 6,5 / 8 s, Limited 6 s ; éclair 0,35 à 0,7 dès Épique ; passable dès 0,35 s pour que l'appui qui ouvre ne passe pas la révélation), vérifié par `RarityReveal.spec`. Ce n'est donc pas un petit changement : **à trancher par le créateur** avant d'y toucher.

Ce qui est déjà conforme dans le système actuel : passable toujours, « Réduire les mouvements » (aucune secousse, rotation, rebond), réglages Effets visuels et « moins de flashs » qui coupent l'éclair, couleurs de `Config/Rarities`, son propre à chaque rareté, numéro de série des Limited (sans maximum, DEC-106).

**Proposition (idées Gemini reprises, couleurs de `Config/Rarities`)** à appliquer en surcouche du plan existant (`ChestOpeningRules.WorldPlan` pour le coffre dans le monde, `RarityRevealRules.Plan` pour la carte) :

| Rareté (couleur Config) | Durée si le créateur garde DEC-097 / si « 3 s au plus » | Ce qu'on voit | Son | Réduire les mouvements |
|---|---|---|---|---|
| Commun (vert 96,186,96) | 3,0 / 1,0 s | couvercle qui s'entrouvre, lueur verte douce (PointLight), aiguilles de pin et flocons qui montent lentement, objet sur un socle givré | loquet de bois, clochette de chalet | couvercle en fondu, lumière qui monte, objet immobile |
| Rare (bleu 70,130,220) | 3,5 / 1,4 s | givre bleu qui court sur les ferrures (Beam), brume glacée au sol, cristaux en spirale lente, caméra qui avance un peu (FOV −4) | craquement de glace, deux notes cristallines | caméra fixe, lueur et cristaux en fondu |
| Épique (violet 150,80,200) | 4,4 / 1,8 s | jointures violettes (PointLight + Beam), deux rubans qui s'enroulent calmement, étincelles en apesanteur | souffle froid, carillon de trois notes | halo uniforme qui s'intensifie, pas de rotation |
| Légendaire (or 226,176,60) | 5,0 / 2,2 s | coffre qui s'élève un peu, rayons dorés dans la brume, paillettes d'or, couronne de lumière (SpotLight) | corne alpine lointaine, accord de cordes | coffre au sol, rayons en fondu sur 1,2 s |
| Mythique (rouge 220,50,60) | 6,5 / 2,6 s | cercle de neige fondue rouge braise, braises lentes (Drag élevé), pilier rubis, objet qui descend dans un halo | grondement de neige tassée, gong, chœur chaud | caméra fixe, cercle et pilier en fondu, braises lentes seulement |
| Divin (or arc-en-ciel 240,200,90) | 8,0 / 3,0 s | aurore dorée et irisée au-dessus du coffre (Beams en ColorSequence), pluie lente d'étoiles dorées | cloches de cristal, harpe, sans saturation | voiles d'aurore immobiles qui changent lentement de teinte, aucune particule |
| Limitée (noir caméléon 20,20,24) | 6,0 / 3,0 s | décor un peu assombri (0,6 s, jamais brusque), monolithe aux reflets vert-violet-bleu, plaque gravée « N° {numéro} » en relief lumineux, poussière stellaire sombre | demi-seconde de silence, horlogerie, timbre profond | objet et plaque en fondu, pas d'assombrissement brusque |

Points communs : **aucun flash blanc** dans la nouvelle version (l'éclair actuel devient une montée de lumière de la couleur de la rareté, ≤ 0,3 s) ; budget PS5 et mobile de l'Art Bible §55.3 (une PointLight et deux Beams au plus par ouverture, particules divisées par deux en effets « Réduits ») ; les séquences « type animé » des Mythic, Divine et Limited (DEC-116) restent pour après le lancement.

**Question au créateur** (à porter par le Studio Director) : pour le lancement, garder l'échelle DEC-097 (3 → 8 s, plus satisfaisante, passable dès 0,35 s) ou passer à « 3 s au plus » (plus rapide en ouverture répétée) ? Recommandation ui-ux : **garder DEC-097** pour une ouverture seule, et utiliser les durées courtes de la 2e colonne seulement pour « Ouverture rapide » et les ouvertures par lot (déjà en bandes), ce qui ne contredit rien ; supprimer l'éclair blanc dans les deux cas.

## 4. Veille (sans rien copier) : ajouts proposés, classés

1. Total par rareté visible d'un coup d'œil dans l'en-tête (fait).
2. « 1 sur N » à côté des très petites chances (fait pour les Limited ; à étendre aux secrets si le QA le demande, CHANCES_PAR_OBJET §6.4).
3. Filtre « objets que je n'ai pas » dans « Détails » (lot suivant, petit).
4. Petite icône de l'objet sur chaque ligne quand les icônes de la collection seront envoyées (lot suivant).
5. Historique des ouvertures accessible depuis « Détails » (Triangle) pour la confiance (lot suivant).

## Ajout du 2026-12-10 (ui-ux)
Refus « Unavailable » de `ChestOddsRequest` (coffres éteints côté serveur) : `UI/Refonte` le route vers `ChestOddsView.ServerOff()`, qui affiche « Les coffres arrivent bientôt. » (`Strings.Odds.Off`, anglais « Chests are coming soon. ») au lieu d'attendre le délai ; le repli par rareté n'est alors pas montré. Ton neutre de la fenêtre gardé (pas de « ! »). Statut : **généré**.
