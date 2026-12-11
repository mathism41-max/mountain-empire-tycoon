# Sortie allégée (DEC-161) : 40 objets, 6 produits, pass de saison plus tard

Version 1.0 · Dernière mise à jour : 2026-12-11 · Propriétaire : game-economy-designer · Relecteur : lead-luau-developer (drapeaux et Config, §6).
Demande : DEC-161 (créateur, 2026-12-11 13:25 UTC). **Statut : PROPOSITION.** Aucune valeur de `src/` n'est modifiée ; rien n'est supprimé (tout est désactivé et gardé pour les mises à jour).
Simulateur nouveau : `py -3 -I -X utf8 tools/validation/economy_sortie_allegee_sim.py [-v]`, **exécuté localement le 2026-12-11 : « TOUS LES CONTRÔLES PASSENT (19/19) »**. Les modèles et textures cités viennent des fiches `docs/reports/import-*` et de `assets/` ; rien n'a été ouvert dans Studio (« Studio » = importé d'après la fiche d'import).

---

## 0. En bref

1. **40 objets tirables** (7 Communs, 8 Rares, 8 Épiques, 8 Légendaires, 5 Mythiques, 4 Divins) + le lagopède offert au 1er cadeau. **34 viennent de la liste de 65 (DEC-156) ; 6 sont des entrées** déjà modélisées (modèle et carte faits) : la liste de 65 n'avait pas assez d'objets finis en haut de gamme une fois les familles retirées. Le **lance-boules** (Épique, Légendaire, Mythique, Divin) est la seule famille complète. **31 objets passent « en mise à jour »**, les **3 Limited** aussi.
2. **6 produits Robux** : Pionnier 99, VIP 199, Argent ×2 399, coffre du sommet 49, sommet ×5 199, clé de glace 249. **Le sommet l'emporte sur l'aurore** (§2). Le pass de saison (299) n'est pas vendu à la sortie.
3. **Économie** : chances par rareté, prix, pitié et argent **ne changent pas**. Ce qui change : chaque objet est environ 1,6 fois plus fréquent, et la collection de 40 se termine en **17,5 semaines** (régulier) au lieu de 38,6. Il faut donc **une 1re mise à jour de contenu avant la semaine 12** (la saison 1, vers la semaine 2 à 4, convient). Hors cibles : la garde de DEC-120 (§5.3).
4. **Code évité** (estimation non mesurée tirée de `COLLECTION_LANCEMENT.md` §2 et §4) : environ **27 j de code** (14,8 j des 31 objets + 5 j du système de glisse + 7,75 j des Limited), 9 j d'Art, 6,6 j de Son, 3,25 j d'Animation. À ajouter : les 6 entrées, environ 4 j de code (mon estimation, 0,5 à 1 j chacune, aucune source).

---

## 1. La collection de lancement : 40 objets

Règle de choix : un objet est gardé s'il a **déjà un modèle, une texture ou une carte** (colonne « Fini »), si sa capacité est **codée ou simple**, et si sa **famille** ne force pas un système neuf (glisse, motoneige). Un objet « Studio » = modèle importé d'après sa fiche ; « FBX + carte » = exporté et rendu, pas encore importé (« oui » du créateur requis, DEC-025).

### 1.1 Gardés (40)

| Rareté | Objet | Fini | Ce qu'il reste à faire (par le Lead, sauf mention) |
|---|---|---|---|
| Commun | `PalStoat` hermine | Studio, 4 animations | suivi déjà codé (drapeau Companions) |
| Commun | `PotionLuckCocoa` chocolat de chance | FBX + carte, geste de boisson prêt | capacité codée (ItemsV7) |
| Commun | `ImpactPof` | rien à modéliser | rendu `WornFx` (0,25 j) ; va avec le lance-boules |
| Commun | `ArchLantern` lanterne d'arche | Studio (lot 1) + carte | pose (StationModels) |
| Commun | `BenchCastIron` banc en fonte | Studio | pose |
| Commun | `DeckchairPlaid` transat | Studio (lot 2) + carte | pose |
| Commun | `ParasolStripe` parasol (**entrée**) | Studio (lot 1) + carte | pose |
| Rare | `PalMarmot` marmotte | Studio + animations | « rapporte » non codé : sinon elle suit seulement |
| Rare | `PalMarmotBeanie` marmotte à bonnet | FBX du bonnet + carte | — |
| Rare | `TrailFlakes` traînée de flocons | effet seul, textures FX approuvées | `LegacyTrailFx` réutilisable |
| Rare | `TrailBlueMist` brume bleue | effet seul, textures FX | idem |
| Rare | `AuraFrost` aura de givre | rendu codé (`WornFx`), texture `FrostLace` | Remote d'équipement |
| Rare | `GadgetShovel` pelle | FBX + carte | gerbe codée |
| Rare | `PotionSpeed` thermos de vitesse | FBX + carte | codée ; **aussi dans le pack Pionnier (3 thermos)** |
| Rare | `SnowmanSkier` bonhomme skieur | Studio (lot 1) + carte | pose + réaction |
| Épique | `PalOwlSnowy` chouette des neiges | Studio, 5 animations | « éclaire la nuit » (1 j) |
| Épique | `PalOwlLantern` chouette à lanterne | FBX + carte | — |
| Épique | `LauncherPine` lance-boules en pin | FBX du kit (lot 3) | Snowballs, visée 1re personne |
| Épique | `GearPogo` bâton sauteur | FBX + carte | saut (1 j) |
| Épique | `GadgetCamera` appareil photo | FBX + carte | mode photo (1,5 j) |
| Épique | `IglooLantern` igloo lanterne | Studio (lot 2) + carte | pose + abri |
| Épique | `SprayIce` gerbe de glace | effet seul, texture `SnowSpray` | trace de glace (1 j) |
| Épique | `GadgetCowbell` cloche (**entrée**) | FBX + carte | capacité « appel » (comme le cor) |
| Légendaire | `PalFoxGold` renard doré | Studio, 4 animations | « flaire » (1,5 j) |
| Légendaire | `LauncherGold` lance-boules doré | FBX du kit (lot 3) | famille lance-boules |
| Légendaire | `Carousel` carrousel | Studio (lot 2) + carte | pose + places |
| Légendaire | `StatueChamois` statue de chamois | Studio (lot 2) + carte | pose + animation (DEC-151) |
| Légendaire | `FireGolden` feux d'artifice dorés | effet seul, texture `FireworkSpark` | geste (0,25 j d'animation) |
| Légendaire | `ImpactAvalanche` | rendu déjà codé (`WornFx`) | — |
| Légendaire | `SkisGoldLeaf` skis feuille d'or | modèle Studio, textures `WoodLegendary` (+ métal, rugosité) approuvées | habillage de skis ; **seule** représentante de la famille skis |
| Légendaire | `GadgetSkyLantern` lanterne céleste (**entrée**) | FBX + carte | balise (cap `Beacon`) |
| Mythique | `PalChamoisEmber` chamois de braise | Studio, animations | élan (0,75 j) |
| Mythique | `LauncherEmber` lance-boules de braise | FBX du kit M2 | famille lance-boules |
| Mythique | `ImpactIceStatue` | rendu codé (`WornFx`) | séquence propre (DEC-116) |
| Mythique | `GadgetTorch` torche (**entrée**) | FBX + carte | lumière (cap `Torch`) |
| Mythique | `GadgetCompass` boussole (**entrée**) | FBX + carte | « trouver 3 secrets » : dépend du système des secrets |
| Divin | `SkyAurora` aurore boréale | capacité codée (`AuroraBiome`) | la lanterne n'a pas de modèle (0,75 j d'Art) |
| Divin | `PalAuroraSpirit` loup de glace | Studio, animations | téléportation (1,5 j), thème glace à refaire |
| Divin | `LauncherAurora` lance-comètes | FBX du kit M2 | famille lance-boules |
| Divin | `GadgetAuroraWand` baguette de l'aurore (**entrée**) | FBX + carte | pont de lumière |

**Plan B** : si une entrée n'est pas finie au gel, on la retire sans la remplacer (34 objets au minimum, tous issus du pool de 65). `LiveChecks.LaunchPoolComplete` décide (modèle, son, effet de rareté, capacité).
**Risque 1 (à trancher)** : 8 objets posés (`ArchLantern`, `BenchCastIron`, `DeckchairPlaid`, `ParasolStripe`, `SnowmanSkier`, `IglooLantern`, `Carousel`, `StatueChamois`) demandent `Features.StationModels` allumé (2,5 j de code). Sinon ils sortent : il reste 32 objets, et il faut des remplaçants non posés.
**Risque 2** : `GadgetCompass` demande le système des objets secrets ; s'il n'est pas prêt, la boussole sort sans remplaçant (4 Mythiques).

### 1.2 En mise à jour (31 objets du pool de 65, 3 Limited, 1 offert)

| Groupe | Objets | Raison en une ligne |
|---|---|---|
| Motoneige (4) | `SnowmobFlames`, `SnowmobChrome`, `SnowmobEmber`, `SnowmobileAurora` | DEC-161 : famille en mise à jour ; elles s'ouvrent au palier 3 (environ 1 h) ; le **pack Pionnier garde sa motoneige** (`SnowmobPioneer`, service à laisser allumé) |
| Luge (5) | `RideSledWood`, `RideSledEpic`, `RideSledGold`, `RideSledEmber`, `RideSledAurora` | demandent le système de glisse (5 j, rien de codé) |
| Planche (4) | `RideBoardPine`, `BoardLegend`, `BoardMyth`, `BoardDiv` | même système de glisse |
| Skis (4) | `SkisWoodRare`, `SkisWoodEpic`, `SkisWoodMyth`, `SkisWoodDiv` | variantes de famille ; une seule rareté par famille à la sortie |
| Traînées (4) | `TrailFlakesEpic`, `TrailFlakesLeg`, `TrailFlakesMyth`, `TrailFlakesDiv` | idem |
| Auras (4) | `AuraFrostEpic`, `AuraFrostLeg`, `AuraFrostMyth`, `AuraFrostDiv` | idem |
| Sans modèle ni animation (6) | `PalTit`, `EmoteSnowAngel`, `EmoteBellySlide`, `DanceChamois`, `SnowFort`, `SnowTarget` | rien de modélisé (mésange, forts) ou animations R15 non publiées |
| Limited de coffre (3) | `LtdCometIce`, `LtdBoardStar`, `LtdSkyStars` | DEC-161 point 2 : événement plus tard |
| Offert (1) | `PalPtarmigan` lagopède | reste offert au 1er cadeau, jamais tiré (inchangé) |

Les 4 Limited d'événement (Noël, carnaval) restent dans `Catalog.Items`, intacts. Les objets retirés gardent leur rang, leur bit de sauvegarde et leur fiche (`Catalog.Order`, `ById`).

### 1.3 Répartition par rareté

| Rareté | v7 | DEC-156 (65) | **DEC-161 (40)** | Familles |
|---|---|---|---|---|
| Commun | 28 | 11 | **7** | — |
| Rare | 18 | 11 | **8** | traînée, aura (Rare seulement) |
| Épique | 25 | 13 | **8** | lance-boules |
| Légendaire | 21 | 12 | **8** | lance-boules, skis |
| Mythique | 15 | 9 | **5** | lance-boules |
| Divin | 8 | 9 | **4** | lance-boules |

Le Divin passe de 9 à 4 : c'est voulu, car 5 des 9 Divins du pool étaient des variantes de familles. Un Divin précis tombe 1 fois sur 80 coffres de l'aurore (1 sur 180 avant) : à surveiller, il ne doit pas devenir banal.

---

## 2. Boutique Robux : 6 produits

| # | Produit | Prix | Statut à la sortie |
|---|---|---|---|
| 1 | Pack Pionnier (une fois, 7 jours réels) | 99 R$ | **vendu** |
| 2 | Pass VIP (titre doré, tag ; traînée dorée et « Nuit d'or » si prêts) | 199 R$ | **vendu** |
| 3 | Pass Argent ×2 | 399 R$ | **vendu** |
| 4 | Coffre du sommet | 49 R$ | **vendu** |
| 5 | Coffre du sommet ×5 (« Meilleure affaire », −19 %) | 199 R$ | **vendu** |
| 6 | Clé de glace (Légendaire ou mieux) | 249 R$ | **vendu** |

**Pourquoi le sommet et pas l'aurore.** (a) **Prix d'entrée** 49 R$ : le 1er achat d'un public jeune doit être petit (panier pack + VIP + 1 sommet = 347 R$, sous les 400 d'un paquet de Robux, contrôle D3). (b) **Divin** : 3 des 4 Divins ont du travail restant (lanterne, thème glace, baguette) ; l'aurore (5 % de Divin, garantie au 30e coffre) est le coffre qui les promet. Sur le sommet (0,8 % de Divin, Mythique garanti au 40e), la garantie coûte au pire 1 592 R$ (≈ 20 €), contre 2 994 R$ (≈ 37 €) à l'aurore. (c) **Les Limited**, 1 sur 3 000 dans l'aurore, sortent : la contradiction C-F du plan boutique disparaît. (d) **Lisibilité** : une seule ligne de lot, donc un seul tampon « Meilleure affaire » vrai (−19 %, 2,89 R$ par minute de valeur contre 3,56 pour le sommet seul et 3,48 pour la clé, contrôle D4). (e) Avec 4 Divins, l'aurore ×5 rendrait un Divin précis accessible pour environ 8 000 R$ (≈ 100 €), contre 18 000 avec 9 : trop proche d'un « pay to complete ».
**Le coffre de l'aurore reste gagnable** (cadeaux des jours 5 et 7, quêtes) et **achetable en euros du jeu** ; seule sa vente en Robux passe en mise à jour.

| Passe en mise à jour | Quand |
|---|---|
| Coffre de l'aurore et ×5 (129 / 499 R$) | mise à jour 1, quand les Divins sont finis (au moins 8) |
| Pass de saison 1 (299 R$) | saison 1, environ 2 semaines après la sortie (§3) |
| « Plus de place » (299), habillages exclusifs (149), cadeau du premier achat, offre de la semaine, onglet « À la une », kiosque, onglet « Style » | selon `PLAN_BOUTIQUE.md` §3.5, après la sortie |

Garde de DEC-134 inchangée : PolicyService avant tout coffre payant, chances par objet affichées, plafond 5 coffres Robux par jour dont 2 clés (645 R$ au plus par jour, contrôle D6 ; la garantie du sommet demande 8 jours de plafond).

---

## 3. Pass de saison : ce qui est caché à la sortie

Aucun code du pass n'existe aujourd'hui (aucune clé `Season` dans `src/shared/Config`, hors courbes de renommée) : il suffit de **ne rien ajouter** avant la saison 1. Concrètement, à la sortie :

| À cacher ou ne pas créer | Détail |
|---|---|
| Produit | pas d'`Offers.Season` dans `Config/Monetization`, aucun pass créé chez Roblox |
| Onglet et écrans | l'onglet « Pass » ne montre que VIP, ×2 et le pack ; pas d'onglet « Saison », pas de piste, pas de barre de niveaux |
| Progression | pas d'« XP de saison » dans la sauvegarde ni dans le HUD (les quêtes gardent leurs récompenses actuelles) |
| Textes | aucune mention « saison 1 », « bientôt », compte à rebours ou verrou « pass requis » dans le jeu ou la description ; pas de « presque » |
| Contenu | les 9 cosmétiques exclusifs, la lanterne de la saison 1 et le renard polaire ne sont ni modélisés ni importés pour la sortie |
| Coffres de la piste | restent des coffres normaux ; aucun nouveau flux de coffres gratuits avant la saison (la garde de DEC-120, §5.3) |

`PASS_SAISON.md` reste valable tel quel pour la saison 1 ; ses chiffres de valeur (6,6 fois le prix) et les contrôles S1 à S5 passent (`economy_robux_prices_sim` section S, `economy_season_pass_sim` 12/12).

---

## 4. Retour du joueur

| Élément | À la sortie | Clé existante | Commentaire |
|---|---|---|---|
| **Cadeau du jour**, 7 premiers jours | **gardé** | `EconomyProgression.Daily.FirstWeek` | jour 1 Fête ×2 + lagopède ; jours 4 à 7 : coffres + skis de Steve Rare à Mythique (DEC-147) ; les objets de Steve doivent être finis |
| Cadeaux des jours 8 et plus | gardés si les objets de Steve des jours 8 à 14 sont finis, sinon la semaine générée `Days` boucle | `Daily.SecondWeek`, `Daily.Days` | pas de clé de masquage : à ajouter si besoin (`Daily.LaunchVisibleDays`, nom proposé) |
| **Notifications** (A1) | **gardées** | `Features.Notifications` (aujourd'hui `false`), `Community.Notifications.MessageId` (vide) | à allumer après le Play QA P1 ; le texte est à créer dans le Creator Hub (action du créateur) |
| **Inviter un ami** (A2) | **gardé** | aucune clé (rien de codé) | bouton « Inviter » ouvrant la fenêtre Roblox ; bonus à deux = 1 coffre Commun par jour pour les deux (`PASS_SAISON.md` §7), jamais exigé pour jouer (D1) ; **bonus à confirmer** |
| Classement de la semaine (A6) | **après la sortie** | `Features.WeeklyLeaderboard` (aujourd'hui `true`, suit `Leaderboards = false`) | poser `false` explicitement |
| Rendez-vous du samedi (A4) | **après la sortie** | aucune (rien de codé) | ne pas créer |
| Cadeau de groupe (A7) | **après la sortie** | `Features.GroupGift = false`, `Community.Group.GroupId = 0` | rien à changer |
| Caisse hors ligne visible (A3), mesures (A8) | non tranchés par DEC-161 | `Features.OfflineBox`, `GiftAnalytics`, `Experiments` | recommandation : garder A3 et `GiftAnalytics` (peu de code, utile à l'analyste), `Experiments` éteint |

---

## 5. Impact sur l'économie

### 5.1 Ce qui ne bouge pas (simulé : TOUS LES CONTRÔLES PASSENT)

L'argent, les prix, les primes, la courbe B, la pitié (Divine au 30e coffre de l'aurore, Mythique au 40e du sommet, Épique au 10e de l'alpin…) et les chances **par rareté** ne sont pas touchés : seule la division « chance de la rareté ÷ nombre d'objets » change. Le pack, le ×2 et les budgets de multiplicateurs sont inchangés.

### 5.2 Ce qui bouge

| Mesure (régulier, calendrier v3, 200 parties) | v7 (115) | DEC-156 (65) | **DEC-161 (40)** |
|---|---|---|---|
| Collection finie, moyenne / médiane / p10 | 45,9 / 46 / 39 sem. | 38,6 / 38 / 32 | **17,5 / 17 / 13** |
| Part possédée semaine 1 / 2 / 4 / 8 | 17 / 30 / 43 / 60 % | 26 / 38 / 52 / 68 % | **38 / 52 / 68 / 82 %** |
| Un Épique précis, par coffre de l'aurore | — | 2,92 % | **4,75 %** |
| Un Légendaire précis, aurore | — | 2,17 % | **3,25 %** |
| Un Mythique précis, aurore | — | 1,22 % | **2,20 %** (1 sur 45) |
| Un Divin précis, aurore / sommet | — | 1 sur 180 / 1 sur 1 125 | **1 sur 80 / 1 sur 500** |
| Un Divin précis, clé de glace | — | — | 1 clé sur 34 |
| Aurore : coffres pour les 4 Divins (sans pitié) | — | 509 (9 Divins) | **167** |
| Doublon parmi les 3 premiers coffres rares, sans la règle | — | 8,2 % | **12,8 %** |

### 5.3 Hors des cibles (à signaler)

| # | Point | Chiffre | Proposition |
|---|---|---|---|
| H1 | **Garde de DEC-120** (avance de collection au plus 2,5 semaines sur la référence v7) | +29,9 sem. avec 40 objets seuls (+8,8 avec 65) | Elle n'a plus de sens sur une liste partielle : la **reformuler** en « au plus 10 % des réguliers ont fini la liste avant la 1re mise à jour » (contrôle B2) ; elle tient jusqu'à la semaine 12 (5 % finissent avant, U = 12) |
| H2 | Part possédée semaine 8 | 82 % (cible : au plus 85 %) | tient, mais la marge est de 3 points ; **la 1re tranche de contenu doit arriver avant la semaine 10** |
| H3 | **Premiers coffres sans doublon** | doublon possible 12,8 % (contre 8,2 %) | garder `EconomyShop.FirstChestsNoDuplicate = true` (déjà vrai) : désormais indispensable |
| H4 | Un Divin précis devient 2,25 fois plus fréquent | 1 sur 80 | acceptable ; à revoir si l'analyste montre que les Divins sortent trop souvent |
| H5 | `economy_limited_sim` L1b et L2 | déjà rouges avant ce lot (8/10) | non touchés ; le simulateur est gardé pour le retour des Limited |
| H6 | `economy_shop_v2_sim` K1 | déjà rouge avant ce lot (4 écarts) ; 5 écarts après application | à corriger par le Lead dans le même lot |

### 5.4 Simulateurs avant / après (exécutés le 2026-12-11 ; « après » = copie de la Config avec la proposition appliquée, hors dépôt)

| Simulateur | Avant (Config actuelle) | Après (proposition appliquée sur une copie) | À mettre à jour dans le même lot |
|---|---|---|---|
| `economy_sortie_allegee_sim` (nouveau) | 19/19 | — | — |
| `economy_collection_launch_sim` | 27/27 | 24/27 : **K1, K1c, K1d** rouges | oui (liste, effectifs, Limited) |
| `economy_chest_launch_sim` | 20/20 | 19/20 : **K6** rouge (65 objets codés en dur) | oui (effectifs) |
| `economy_robux_prices_sim` | 22/22 | 21/22 : **K4** rouge (3 Limited) | oui |
| `economy_shop_v2_sim` | 56/57 (K1 : 4 écarts) | 56/57 (K1 : 5 écarts) | oui |
| `economy_chest_v7_sim` | 28/28 | 28/28 | non |
| `economy_daily_gifts_sim`, `economy_calendar_weeks_sim` | 51/51, 18/18 | 51/51, 18/18 | non |
| `economy_robux_shop_sim`, `economy_season_pass_sim`, `economy_chest_bonus_sim` | 28/28, 12/12, 27/27 | idem | non |
| `economy_accel_sim` (courbe B, 2^53) | tous passent | non relancé sur la copie : il ne lit aucune des valeurs changées | non |
| `economy_limited_sim` | 8/10 (L1b, L2) | 8/10 (identique) | gardé pour plus tard |

Note : `economy_robux_prices_sim` lit encore les 9 produits de `PLAN_BOUTIQUE.md` (dont l'aurore et le pass de saison). Les contrôles de la boutique à 6 produits sont dans `economy_sortie_allegee_sim` (D1 à D6) ; le Lead ou l'économie les fusionnent dans `economy_robux_prices_sim` quand la boutique est codée.

---

## 6. Liste pour le Lead : désactiver sans rien supprimer

| # | Action | Fichier et clé | Valeur |
|---|---|---|---|
| 1 | Liste de lancement : 40 identifiants (§1.1) | `src/shared/Config/Catalog.luau`, `LAUNCH_POOL` | remplacer la liste ; **ne rien retirer de `Items` ni de `Order`** (rangs et sauvegarde inchangés) ; les 31 retirés deviennent « à venir » ; `Features.LaunchPool` reste `true` |
| 2 | Effectifs tirables | `src/shared/Config/EconomyShop.luau`, `ItemsPerRarity` | `Common = 7, Rare = 8, Epic = 8, Legendary = 8, Mythic = 5, Divine = 4` ; `Limited = 7` inchangé (les fiches restent) |
| 3 | 3 Limited de coffre | `EconomyShop.ChestLimitedIds` | `{}` (liste vide valide pour `LiveChecks` et `ChestRules.LimitedsLeft`) ; garder `ChestLimitedOneIn` tel quel pour le retour |
| 4 | Premiers coffres sans doublon | `EconomyShop.FirstChestsNoDuplicate` | rester à `true` |
| 5 | Vérification « 100 % fini » | `Utilities/LaunchPool.Complete`, `LiveChecks.LaunchPoolComplete` | doit passer pour les 40 ; un objet qui échoue est retiré du pool, jamais du jeu |
| 6 | Motoneige | `Features.Snowmobile` (aujourd'hui `false`) | le pack Pionnier contient `SnowmobPioneer` (DEC-118, DEC-120) : le service doit être allumé pour le pack, **sans** les 4 habillages de coffre |
| 7 | Boutique Robux | `Config/Monetization.Offers` (aujourd'hui Pack, Vip, X2) | ajouter seulement `Summit1`, `Summit5`, `IceKey1` quand les coffres Robux sont codés ; **ni `Glow1`, `Glow5` ni `Season`** ; `ReceiptHistoryMax` à 20 au moins avant les coffres (commentaire existant) |
| 8 | Pass de saison | rien | ne créer ni produit, ni champ de sauvegarde, ni onglet (§3) |
| 9 | Classement de la semaine | `Features.WeeklyLeaderboard` | `false` (explicite) ; `Features.Leaderboards = false` déjà |
| 10 | Cadeau de groupe | `Features.GroupGift = false`, `Community.Group.GroupId = 0` | déjà ainsi |
| 11 | Rendez-vous du samedi | — | rien n'est codé : ne rien créer |
| 12 | Notifications | `Features.Notifications`, `Community.Notifications.MessageId` | à allumer après le Play QA P1 et le texte du Creator Hub |
| 13 | Inviter un ami | nouvelle clé proposée `Features.InviteFriend` | à créer ; non bloquant pour jouer (D1) |
| 14 | Calendrier | `EconomyProgression.Daily.FirstWeek` | gardé ; jours 8+ voir §4 |
| 15 | Interface des chances et de l'album | `OddsView`, `ChestOddsView` (ui-ux) | pas de groupe « Limited numérotés » quand `ChestLimitedIds` est vide ; les 31 objets « à venir » n'apparaissent ni dans les chances ni à l'atelier (déjà le comportement de `LaunchPool`) ; **pas de silhouette « bientôt »** |
| 16 | Simulateurs | `tools/validation` | mettre à jour `economy_collection_launch_sim` (K1, K1c, K1d, K2), `economy_chest_launch_sim` (K6), `economy_robux_prices_sim` (K4), `economy_shop_v2_sim` (K1) **dans le même commit** (voir §5.4) |
| 17 | Textes | `docs/design/CHANCES_PAR_OBJET.md` | tables à refaire avec 7/8/8/8/5/4 |

Dépendances de code qui **restent** pour les 40 : Remote d'équipement (3 j), arène en 3D avec sons (2 j), hôtes `RarityFx` (2,5 j), drapeaux Companions, Bag, ItemsV7, Snowballs et vue 1re personne (1,5 j) pour le lance-boules, StationModels (2,5 j) pour les 8 objets posés. **Plus de système de glisse** (5 j retirés).

---

## 7. Questions pour le créateur

1. **Entrées hors liste** : d'accord pour les 6 entrées (parasol, cloche, lanterne céleste, torche, boussole, baguette de l'aurore), ou on sort avec 34 objets ?
2. **Objets posés** : `StationModels` est-il allumé à la sortie ? Sinon 8 objets sortent.
3. **Boutique** : coffre du sommet plutôt que l'aurore, d'accord ?
4. **Bonus à deux** (1 Coffre Commun par jour pour les deux) : à garder avec « inviter un ami » ?
5. **Garde de DEC-120** : d'accord pour la reformuler (§5.3, H1) ?
6. **Date de la 1re mise à jour de contenu** : avant la semaine 10 (marge de H2).

---

## 8. Critères d'acceptation (testables)

- [ ] `Catalog.LaunchPool` contient exactement les 40 identifiants du §1.1 ; `ItemsPerRarity` = 7 / 8 / 8 / 8 / 5 / 4 ; `LiveChecks.Catalog` passe.
- [ ] 1 000 000 de tirages simulés par `ChestRules.Draw` ne donnent aucun objet hors des 40, aucun Limited de coffre, jamais le lagopède ; chances affichées = chances du tirage, total 100 %.
- [ ] Aucun Limited de coffre dans la fenêtre des chances ; aucun objet « à venir » en vitrine, à l'atelier ou dans l'album.
- [ ] Un profil qui possède un objet retiré le garde après chargement.
- [ ] Boutique : exactement 6 produits Robux vendus ; aucun achat de l'aurore, aucun pass de saison ; panier pack + VIP + 1 sommet = 347 R$.
- [ ] Le Play à 2 clients montre le compagnon, l'aura, la traînée et le lance-boules du 1er joueur au 2e.
- [ ] `economy_sortie_allegee_sim.py` et les simulateurs de la liste du §5.4 sont verts dans le même commit.
