# QA : les 21 tests unitaires en échec (2026-12-09)

Agent : qa-engineer. Statut de la preuve : **exécuté dans Studio** (journal de Studio lu sur disque), aucune nouvelle exécution.

## Source de la liste (preuve)

Pas de supposition : la liste vient du journal de Studio, qui garde la sortie de `RunAll` (lignes `warn`).

- Fichier : `%LOCALAPPDATA%\Roblox\logs\0.750.0.7502041_20261209T065003Z_Studio_52E78_last.log`
- Dernière exécution : `2026-12-09T22:17:47Z` (23:17 heure de Mathis) : `[UnitTests] 132 spec(s) : 1502 réussi(s), 21 échoué(s)`.
- Les 21 échecs sont **les mêmes** à chaque exécution depuis `19:56:23Z` (9 exécutions). L'exécution précédente (`15:42:27Z`) ne comptait qu'un échec (Wildlife, corrigé depuis). Entre les deux, aucun lancement des tests.
- Ce qui s'est passé : les commits COFFRES_V7 1.1 et 1.2 (`6e81e05`, `2202bba`, vers 18:50) ont changé le sac, l'album, les noms, le schéma et le catalogue sans relancer les tests. Trois specs (`StationModels`, `SaveV21`, `VisitorHit`) ont été créées après 15:42Z et **n'ont jamais été vertes** : elles ont échoué dès leur 1re exécution.

Pour relire la liste plus tard sans Studio (Git Bash) :
```
grep -o "UnitTests\] ÉCHEC.*" "$LOCALAPPDATA"/Roblox/logs/*Studio*_last.log | tail -40
```

## Résumé

| Groupe | Échecs | Verdict |
|---|---|---|
| A. Version du schéma attendue 19 ou 21, obtenue 23 | 5 | test à corriger |
| B. 48 objets peuvent devenir diamant, le format en garde 40 | 3 | **code à corriger** (Lead) + mesure du budget |
| C. Sac passé de 5 à 6 places (COFFRES_V7 §9) | 4 | test à corriger |
| D. Doublon de potion sans étoile (règle v7) | 1 | test à corriger |
| E. 33 objets du catalogue v7 sans nom affiché | 1 | **code à corriger** (ui-ux) + test |
| F. Album 17 pages -> 24 ; 8 noms de catégorie manquants | 1 | test + **code** (ui-ux) |
| G. Collection vide 208 octets (limite du test : 160) | 1 | test à corriger |
| H. Format `dk` (caractères nuls de fin retirés) et pire cas v21 | 2 | test à corriger ; **mesure** pour le pire cas |
| I. Arche `Arch_01` du plan 5 sur le point fixe LanternCarvings | 1 | **donnée à corriger** (Art + Lead) |
| J. Visiteurs touchés : flottant 32 bits, chute verticale manquée | 2 | 1 test + **1 vrai défaut** (Lead) |

Total : 21. Il y a **5 vrais défauts** (B, E, F pour les noms, I, J2) et 16 tests restés en retard sur des changements voulus.

## Détail

### A. Version du schéma (5 échecs) : test à corriger

| Spec : test | Ligne | Message |
|---|---|---|
| PlayerData : « migration v1 -> v2… » | 85 | attendu 19, obtenu 23 |
| PlayerData : « migration v2 -> v3… » | 439 | attendu 19, obtenu 23 |
| Settings : « migration v3 -> v4… » | 407 | attendu 19, obtenu 23 |
| Spots : « migration v9 -> v10… » | 549 | attendu 19, obtenu 23 |
| SaveV19 : « versions par paires… » | 70 | attendu 21, obtenu 23 |

Cause : le catalogue v7 (`2202bba`) a ajouté la paire v23 / v24 (`Types/PlayerData.luau:76-78`). Une ancienne sauvegarde migre maintenant jusqu'à 23 (24 avec la courbe B). C'est voulu. `Spots.spec:550` et `SaveV21.spec:76` ont déjà été mis à jour, pas ces cinq lignes.

Correctif proposé au Lead : ne plus écrire le nombre en dur.
- `PlayerData.spec.luau:85`, `:439`, `Settings.spec.luau:407` : `19,` -> `PlayerData.CURRENT_SCHEMA_VERSION,`, et ajouter `-> v21 -> v23` à la fin du texte de la chaîne.
- `Spots.spec.luau:549` : `Equal(migrated.schemaVersion, 19, …)` -> `Equal(migrated.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION, "v9 -> … -> v19 -> v21 -> v23")`.
- `SaveV19.spec.luau:70` : `if RenownRules.Enabled then 22 else 21` -> `if RenownRules.Enabled then 24 else 23`.

### B. Diamants : 48 objets éligibles, format limité à 40 (3 échecs) : code à corriger

| Spec : test | Ligne |
|---|---|
| CollectionV6 : « LiveChecks.Catalog : la Config réelle passe… » | 306 |
| LiveContracts : « coffres : 4 genres… (seul Provisional reste) » | 133 |
| Analytics : « radio : hors des coffres… longue-vue en laiton » | 471 |

Message : `Diamants : 48 objets peuvent devenir diamant, format limité à 40`.

Cause : **vrai défaut**, celui que le garde-fou m7 devait attraper (`security-collection-v6-2026-12-09.md` m7). Le catalogue v7 compte 48 objets de rang Légendaire ou plus (`EconomyShop.Surprises.DiamondMinRarity = "Legendary"`). `Limits.SchemaMaxDiamonds = 40` (`Config/Limits.luau:140`), et `CollectionSave.Encode` arrête d'écrire au 40e diamant (`CollectionSave.luau:316`). Un joueur qui aurait 41 diamants perdrait les suivants sans bruit à l'enregistrement. Le risque est très faible (1 chance sur 1 000 par objet), mais le contrat est faux.

Correctif proposé au Lead (propriétaire de `Config/Limits`) : `SchemaMaxDiamonds = 40` -> `64`. On relève seulement la limite : aucune sauvegarde n'est tronquée. Coût : 36 bits (6 caractères) par diamant, soit +144 octets au pire cas pour 24 diamants de plus. **À remesurer avant** avec `SaveV8.spec` (pire cas complet, budget DEC-065 de 24 576 octets), avec le pire cas v21 (groupe H). Mettre à jour `TechnicalArchitecture.md:1180` et `:1191` (« 40 diamants »). Aucun test à changer : les trois tests repasseront tels quels.

### C. Sac à 6 places (4 échecs) : test à corriger

| Spec : test | Ligne | Message |
|---|---|---|
| BagRules : « schéma des intentions : place 1..5… » | 29 | `BagUse(6)` : attendu false, obtenu true |
| BagRules : « rangement… 5e place… » | 61-63 | `LauncherPine,GadgetThermos,,,` contre `…,,,,` |
| BagRules : « attribut BagSlots : 5 champs… » | 95 | `GadgetThermos,,LauncherPine,,` contre `…,,,` |
| CollectionSave : « aller-retour complet… » | 106 | `…,SecretSnowGlobe` contre `…,SecretSnowGlobe,` |

Cause : changement voulu. COFFRES_V7 §9 (`docs/design/COFFRES_V7.md:450`, `:622`, `:655`) donne 4 places de base, +1 avec le pass, +1 avec le train de luges, plafond 6. `CollectionSave.BagSlotsMax = 6`, d'où `BagRules.MaxSlots = 6`. Les tests ont été mis à jour pour la 5e place verrouillée, mais pas pour le 6e champ.

Correctif proposé au Lead :
- `BagRules.spec.luau:25` : titre « place 1..6 » ; `:27` ajouter `True(BagRules.IsUseRequest(6))` ; `:28` `{ 0, 6, …}` -> `{ 0, 7, …}`.
- `:63` -> `"LauncherPine,GadgetThermos,,,,"`.
- `:95-97` -> `"GadgetThermos,,LauncherPine,,,"` (3 fois) ; `:99` -> `",,GadgetThermos,,,"` ; titre « 6 champs ».
- Le tableau du sac de `:59` et `:72` peut garder 5 entrées (la lecture complète).
- `CollectionSave.spec.luau:106` -> `"LauncherPine,,GadgetCompass,,SecretSnowGlobe,"`.
- Mieux : construire l'attendu à partir de `BagRules.MaxSlots` (`string.rep(",", MaxSlots - n)`) pour que le prochain changement ne casse rien.

### D. ChestDraw, doublons et étoiles (1 échec) : test à corriger

`ChestDraw.spec:207` : « doublons : une étoile (3 au plus) ET les éclats… », attendu 3, obtenu 2.

Cause : depuis la v7, une potion en double ne prend jamais d'étoile (`ChestRules.luau:273-281`, COFFRES_V7). La fixture `allOwned(2)` (`:45-54`) donne 2 étoiles à **tous** les objets, potions comprises. Quand le coffre du sommet tire une potion, on obtient `stars = 2` et `starAdded = false`. Le code est juste. La fixture décrit un état impossible.

Correctif proposé : dans `allOwned`, ne pas mettre d'étoiles aux potions (`if stars > 0 and not ChestRules.IsPotion(entry.id) then`). Dans les deux boucles (`:203-216`), traiter le cas potion à part : `if ChestRules.IsPotion(draw.item) then Equal(draw.starAdded, false) ; continue end`. Cela vérifie aussi la règle « jamais d'étoile pour une potion », qui n'a pas de test ici.

### E. Noms des objets du catalogue v7 (1 échec) : code à corriger (ui-ux) + test

`CollectionNames.spec:45` : « chaque objet du catalogue v6 a un nom affiché… », message `ImpactPof nommé : attendu true, obtenu false`.

Cause : **vrai défaut**. 33 objets de `Config/Catalog.Order` (123 places) n'ont aucun nom dans `UI/Strings.Collection.Items`. C'est le cas dans le commit HEAD et dans la copie de travail en cours d'ui-ux. Le joueur verrait l'identifiant technique (« ImpactPof ») dans l'album, le sac et les cartes de révélation. Les objets sans nom : ImpactPof, PotionLuckCocoa, SignCarvedWood, AuraFrost, PotionSpeed, ChairWoodRetro, ChairRed, TBarFresco, AuraFlurry, AuraHearth, SnowmobFlames, SkisAuroraPaint, ImpactSnowman, RadioVintage, PosterAdvert, GearPogo, Groomer70s, AuraPolarStar, SnowmobChrome, ImpactAvalanche, RideSledTrain, GearGrapple, SnowCannonGold, GroomerGold, AuraBlizzard, FrameEmberIce, ImpactIceStatue, GearParaglider, SkyAurora, FrameAurora, GearAuroraBoard, LtdFrameEclipse, SpyglassBrass. Les noms français sont dans `COFFRES_V7.md` §1 (par exemple « Impact « POF ! » », « Longue-vue en laiton »).

Correctif :
- ui-ux : ajouter les 33 noms dans `Strings.Collection.Items` (40 caractères au plus) ; commentaire `:4094` « liste v6 (106 + 4 + 3) » -> v7.
- Lead (test) : `CollectionNames.spec.luau:53` `Equal(#Catalog.Order, 113, "106 + 4 + 3 objets")` -> `123`, texte « catalogue v7 », titre du test « v7 ».

### F. Album à 24 pages (1 échec) : test à corriger + code (ui-ux)

`GadgetBag.spec:354` : « libellés : … 17 pages d'album (liste v6)… », attendu 17, obtenu 24.

Cause : l'album v7 a 6 pages de rareté et 18 de catégorie, soit 24 (`EconomyShop.luau:290-318`, COFFRES_V7 §1.4). C'est voulu. **Mais** une fois la ligne 354 corrigée, la ligne 356-357 échouera aussi : `Strings.Collection.Categories` (`Strings.luau:4078-4091`) n'a pas de nom pour **8 catégories v7** (Impact, Skin, Aura, Frame, RideSkin, Potion, Gear, Equipment). `Strings.AlbumPageName` renverrait alors « c:Impact » à l'écran. C'est un vrai défaut, qui touche le joueur dès que l'album est allumé. Une exécution plus ancienne du jour s'arrêtait déjà à `:358` « page 16 (c:Title) ».

Correctif :
- ui-ux : ajouter les 8 noms de catégorie dans `Strings.Collection.Categories`. Les catégories `Outfit` et `Sign`, qui ne sont plus des pages, peuvent rester pour les anciens textes.
- Lead (test) : `:354` -> `Equal(#Shop.AlbumOrder, 24, "24 pages (liste v7 : 6 raretés + 18 catégories)")` ; titre « 24 pages d'album (liste v7) ». Les lignes `:360-361` restent vraies (10e = Glisse, 13e = Objets à utiliser).

### G. Collection vide 208 octets (1 échec) : test à corriger

`CollectionSave.spec:66` : « profil neuf… quelques octets », message `collection vide : 208 octets : attendu true`. La limite du test est de 160.

Cause : la v7 ajoute des champs écrits même vides (`au`, `pc`, `pa`, `tp`, `vp` : `CollectionSave.luau:365-369`). 48 octets de plus, c'est cohérent. Le budget global est contrôlé ailleurs (`SaveV8.spec`).

Correctif proposé : `:66` `bytes < 160` -> `bytes < 240`, avec un commentaire « v7 : au, pc, pa, tp, vp ». Ce n'est pas un affaiblissement : la limite suit le format décidé, et le vrai budget reste dans SaveV8.

### H. Modèles de station, sauvegarde v21 (2 échecs)

1. `SaveV21.spec:174` : « champs md / mu / dk / dr : aller-retour exact… », message `3 rangs × 3 caractères : attendu 9, obtenu 7`. **Test à corriger.** `CollectionSave.PackInts` retire les caractères nuls (« A ») de fin (`CollectionSave.luau:150-160`), et c'est le cas depuis `b5072ca`, avant l'écriture de ce test. Le 3e rang (objet 0, base 1) vaut 2 : il tient en 1 caractère et les 2 suivants sont retirés. Le test n'a jamais été vert. La ligne `:193` (`#trimmed.dk.Lamp, 3`) échouera ensuite pour la même raison (longueur réelle : 1).
   Correctif : `:174` -> `True(#encoded.dk.Bench <= 9, "3 rangs, 3 caractères au plus")` ; `:193` -> `True(#trimmed.dk.Lamp <= 3, "1 rang")`. L'exactitude reste prouvée par la relecture (`:175-188`).
2. `SaveV21.spec:239` : « pire cas des champs v21 (271 rangs…) », message `champs v21 : 1216 octets (S1 de l'économie : 937 estimés)`. La limite du test est de 1 200. **Mesure à refaire** (économiste + Lead). Le pire cas réel dépasse l'estimation S1 de 279 octets (`docs/design/MODELES_STATION*.md` : marge annoncée de 939 octets sur 24 576). Comme l'assertion échoue, le contrôle suivant (`total < BUDGET_BYTES`, `:243`) **n'a jamais tourné**. Le budget total avec les modèles n'est donc pas prouvé.
   Correctif : relever la limite à `1_300` (mesure + 7 %), relancer, et lire la ligne `[SaveV21] Pire cas…` et l'assertion de budget total. L'économiste met à jour le contrôle S1 de `tools/validation/economy_station_models_check.py` avec 1 216. Si le total dépasse 24 576 avec les 24 diamants de plus (groupe B), une décision est attendue.

### I. Plan 5 « FirHamlets » : arche sur un point fixe de l'histoire (1 échec) : donnée à corriger

`StationModels.spec:195` : « critère 20 : points fixes de l'histoire libres », message `FirHamlets : Arch_01 sur LanternCarvings (-0.879 m)`.

Cause : **vrai défaut de donnée**, présent depuis la création (`a7da1e1`). La spec n'a jamais été verte. `plan_05_FirHamlets.luau:276` place l'arche en (-138.74 ; -90.08). Le disque réservé « LanternCarvings » (`Config/StationModels.luau:214`) a pour centre (-158 ; -60) et une marge de 30 m. Distance : 35,72 m ; il faudrait au moins 36,60 m (marge + demi-diagonale de l'arche de 32 × 8 studs). Il manque 0,88 m.

Correctif proposé (Art pour le plan source, Lead pour la recopie) : écarter l'arche d'environ 1 m dans l'axe du point fixe, en (-138.20 ; -90.92), soit +0,54 en x et -0,84 en z. Vérifier qu'elle reste dans sa famille d'emplacement `E1`. Corriger le même point dans le plan de l'Art (`assets/plans/station_models/`) pour que la prochaine recopie ne le remette pas.

### J. Visiteurs touchés par une boule (2 échecs)

1. `VisitorHit.spec:48` : « VisitorPlaces : trajets… », message `attendu -8.8 ± 1e-09, obtenu -8.800000190734863`. **Test à corriger.** `Vector2` stocke des flottants 32 bits : une tolérance de 1e-9 est impossible à tenir. Le même test compare d'autres `Vector2` avec 1e-9 et ne passe que parce que leurs valeurs sont des entiers exacts.
   Correctif : `:48` `1e-9` -> `1e-5`, avec le commentaire « Vector2 = float32 ». Faire de même pour les autres `Near` sur une composante de `Vector2` dont la valeur n'est pas entière.
2. `VisitorHit.spec:84` : « VisitorHitRules.SegmentHit… », message `chute sur le visiteur : attendu true, obtenu false`. **Vrai défaut** (Lead). `VisitorHitRules.SegmentHit` (`Utilities/VisitorHitRules.luau:50-83`) ne teste la hauteur qu'à l'entrée dans le cercle et au point le plus proche. Pour un segment vertical (`a = 0`), les deux valent 0 : à y = 30, c'est au-dessus du visiteur, et le test de traversée compare deux fois la même valeur. Résultat : une boule qui tombe à pic **traverse** le visiteur. C'est la même chose dès qu'un segment presque vertical s'éloigne du centre.
   Correctif proposé : calculer aussi la sortie du cercle, `exit = if a > 1e-9 then math.min(1, closest + math.sqrt(r² - d2) / math.sqrt(a)) else 1`. Couper ensuite la droite y(t) sur [entry, exit] avec [low, high] : si `dy ≈ 0`, tester y ; sinon `t1, t2 = (low - from.Y)/dy, (high - from.Y)/dy`, puis `t = math.max(entry, math.min(t1, t2))`, touché si `t <= math.min(exit, math.max(t1, t2))`. Renvoyer `t`. Ce code remplace la boucle `{ entry, closest }` et le test de traversée. Il faut une 2e relecture : c'est un système de gameplay entre joueurs (D5). Impact aujourd'hui : faible, car `Features.ItemsV7` est éteint.

## Ce qui n'a pas pu être vérifié

- Aucun correctif n'est appliqué : tous ces fichiers appartiennent au Lead ou à ui-ux. Aucune nouvelle exécution en Studio.
- Après chaque correctif de test, d'autres assertions du même test, masquées par la 1re erreur, peuvent tomber. Les cas déjà connus sont signalés (H1 `:193`, F `:356`). Seule une nouvelle exécution de `require(game.ServerStorage.UnitTests.RunAll)()` validera le tout. La cible est `132 spec(s) : 1523 réussi(s), 0 échoué(s)` (le nombre de réussites pourra changer si des tests sont ajoutés).
