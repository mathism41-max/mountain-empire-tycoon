# Coffres v7 : liste des objets, chances, aurore, potions, radio, pourboire, passes et ordre figé

Propriétaire : game-economy-designer · Relecteurs : lead-luau-developer (Config, sauvegarde), qa-engineer (argent, sauvegarde) · Dernière mise à jour : 2026-12-10 (§21 prix définitifs des coffres, §22 portée des ×2) · Statut : **proposition simulée**, `tools/validation/economy_chest_v7_sim.py` → « TOUS LES CONTRÔLES PASSENT (28/28) », exécuté localement le 2026-12-09 ; 2e dameuse et Lina (§9.1) : `tools/validation/economy_groomer2_sim.py` → « TOUS LES CONTRÔLES PASSENT (8/8) » ; Limited de coffre, ciel étoilé, Noël (§3.7, §4.1, §3.8) : `tools/validation/economy_limited_sim.py` → « TOUS LES CONTRÔLES PASSENT (10/10) » ; pack « Pionnier », radio en progression, budget des multiplicateurs, hors ligne, m3 et m4 (§17 à §20) : `tools/validation/economy_robux_shop_sim.py` → « TOUS LES CONTRÔLES PASSENT (25/25) ». Réponses du créateur du 2026-12-09 17:31 UTC intégrées (radio validée, cadre « éclipse » au carnaval, 2e garage avec 2e dameuse), puis 17:43 (Lina), DEC-106 et ses réponses (17:48, 17:50, 18:10 UTC, correction de 18:18 UTC : Limited sans stock), DEC-107 (C radio en progression, J hors ligne, pack « Pionnier » de 18:26 UTC, précisions du Studio). **Rien n'est écrit en Config** : les valeurs sont à reporter par le Lead (§13).

Cadre : DEC-100 (aucun vêtement ; 23 objets retirés ; 23 remplaçants ; impacts de boule de neige ; visiteur touché ; 2e liste de 8 objets ; impacts inversés ; cadres de nom : choix final), DEC-101 (D11 et DEC-091 levées ; radio en coffre ; boutique Robux U6 ; coffres jamais en Robux), DEC-097 (échelle de prestige, voie B, liste v6), DEC-091 (Limited jamais en coffre). Remplace la liste v6 de `ECONOMIE_BOUTIQUE_V2.md` §17 pour la composition du catalogue ; toutes les autres règles de §2, §3 et §17 restent valables sauf mention contraire ici.

---

## 0. En bref

- **115 objets de coffre** (v6 : 106) : **Commun 28, Rare 18, Épique 25, Légendaire 21, Mythique 15, Divine 8**. Hors coffres : **4 Limited d'événement** et **3 objets secrets**. Dans tous les coffres, très rares : **5 Limited numérotés** (DEC-106, §3.7). Ordre figé : **127 places** (v6 : 113).
- Retirés : les 19 « Outfit » (dont le masque du carnaval, Limited) et les 4 pin's. Ajoutés : les 23 remplaçants, la **radio** (Épique, proposée), les 8 objets de la 2e liste, les 2 cadres de nom de coffre (Mythique, Divine) ; le cadre « éclipse » est un Limited.
- **Chances par rareté et pitié inchangées.** Seule la chance d'un objet précis change (tableau §3).
- **Vitrine refaite** pour tenir les 28 jours : 2 Commun, 1 Rare, 1 Épique, **1 Légendaire à -25 % et 1 Mythique à -25 % chaque jour** (écart maximal 25 jours). Divine et Limited jamais en vitrine.
- **Collection** : pour garder « tout en un an » au joueur régulier qui n'achète rien, le **cadeau du jour 5 donne un coffre de l'aurore** au lieu d'un alpin (aucun argent). Régulier : 169 parties sur 200 ont tout en un an, médiane semaine 47 (v6 : 168, semaine 47).
- **Aurore boréale (Divine)** : 10 min pour tout le serveur ; **givré ×2 (4 %), diamant ×2 (1 sur 500 des Légendaires ou mieux)** ; recharge **4 h** par propriétaire ; **une aurore à la fois par serveur, puis 20 min de ciel calme**.
- **Chocolat chaud de chance** : +25 % de chance de variantes par tasse, 10 min, **2 tasses au plus** ; toutes les sources s'additionnent, **plafond ×2,25** (givré 4,5 %, diamant 1 sur 444 au plus).
- **Radio** : **+10 %** sur ce que paient les clients. **Sortie des coffres (DEC-107 C)** : donnée à tous au **palier 3 « Station locale »** (≈ 1 h). Dans les coffres, la **longue-vue en laiton** (Épique, Décor, sans argent) la remplace (§20). Hors primes : `BonusCap` 35 % gardé, la radio n'y entre pas.
- **Affiche publicitaire** : +20 % de clients pendant 15 min (recette « Customer ») ; effet moyen +0,35 % même pour le très actif.
- **Pourboire du visiteur touché** : **4 s de R_ref** (≈ 6 s de recette réelle), 1 par visiteur toutes les 5 min, **12 par fenêtre de 60 min (sauvegardée)** et **6 par minute** ; un mitrailleur gagne au plus 2 % de sa recette.
- **Pass « Plus de place »** : sac **+1 place** (5), décor **+20 emplacements**, **2e garage** de rangement et d'exposition (6 véhicules).
- **Limited de coffre (DEC-106)** : 1 sur 50 000 (pin) à 1 sur 6 000 (aurore) **par objet**, tirés par **un seul nombre uniforme** (5 lignes disjointes, exactement 1 sur N chacune) ; **ni stock, ni robinet** (correction du créateur, 18:18 UTC) ; numéro de série affiché, **sans maximum**.
- **Ciel étoilé** (Limited, biome du serveur) : 10 min, givré et diamant comme l'aurore (même source, jamais les deux), objets secrets ×2, **3 étoiles filantes (3 coffres du sommet) par joueur et par ciel, 1 ciel à étoiles par semaine et par joueur** ; recharge **8 h** ; un seul biome à la fois par serveur.
- **Noël** : 2 Légendaires et 1 coffre « Légendaire ou mieux » en plus : +3 % des Légendaires ou mieux de l'année du régulier.
- **Pass « ×2 argent »** (simulé, aucun prix) : chaque palier arrive **2 fois plus tôt** après le Réveil ; le contenu du lancement prévu pour 29 h se finit en **≈ 14 h 40** (13 h 23 avec la radio en progression, **12 h 40** avec Lina : échéance du prestige, §18).
- **Pack « Pionnier »** (§17) : 20 min de recette **de base** (au moins 500 €) + ×2 pendant 30 min de jeu + 3 thermos ; **offert à partir du carnet** ; avance le contenu de 40 à 50 min ; jamais de palier sauté. Propriétaire du pass ×2 : les 30 min de ×2 deviennent 30 min de recette de base en € ; pass acheté pendant le ×2 du pack : les minutes restantes deviennent des € au prorata.
- **Budget des multiplicateurs** (§18) : permanents (pass ×2 × radio × VIP) **≤ ×2,20, plein** ; temporaires : un seul du groupe Fête / ×2 du pack / boost gagné (≤ ×5) × affiche × soir (≤ ×1,44), **≤ ×7,2**.
- **Hors ligne** (§19) : 2 h au lancement → **8 h** (6 niveaux du « Veilleur de nuit » + chalets) ; taux plein les 2 premières heures, **÷ 5 ensuite** ; **plafond : 25 % des recettes du palier** ; rien avant le carnet.

---

## 1. Catalogue v7

### 1.1 Nombres

| Rareté | v6 | Retirés | Ajoutés | **v7** |
|---|---|---|---|---|
| Commun | 30 | 4 (pin's) | 2 | **28** |
| Rare | 24 | 9 (bonnets, écharpes, moufles, lunettes) | 3 | **18** |
| Épique | 18 | 4 (chapka, 3 sacs) | 11 | **25** |
| Légendaire | 16 | 2 (manteau, chapeau tyrolien) | 7 | **21** |
| Mythique | 12 | 2 (couronne, bottes) | 5 | **15** |
| Divine | 6 | 1 (cape) | 3 | **8** |
| **Objets de coffre** | **106** | **22** | **31** | **115** |
| Limited d'événement (hors coffres) | 4 | 1 (masque) | 1 (cadre éclipse) | **4** |
| Limited de coffre, numérotés (DEC-106) | – | – | 5 | **5** |
| Objets secrets | 3 | – | – | **3** |
| Objets de progression, hors coffres (DEC-107 C) | – | – | 1 (radio) | **1** |

**Pyramide de DEC-096 non tenue** : Rare (18) a moins d'objets qu'Épique (25) et Légendaire (21). Cela vient des raretés choisies par le créateur (habillages, auras, impacts, 2e liste). Ce n'est pas un problème de prestige : la chance d'un objet précis baisse bien d'une rareté à l'autre, de Commun à Mythique (contrôle W1b ; pour le joueur régulier, par semaine : Commun 0,401, Rare 0,132, Épique 0,072, Légendaire 0,045, Mythique 0,029). Divine (0,028) est au niveau de Mythique, comme en v6 (0,026 contre 0,027) : le coffre de l'aurore donne 5 % de Divine et la pitié la garantit au 30e. C'est un constat ancien, signalé. Recommandation pour les prochains ajouts : viser Rare et Commun.

### 1.2 Objets retirés et pouvoirs reportés (DEC-100 « Pouvoirs des sacs »)

| Pouvoir d'un objet retiré | Reporté sur |
|---|---|
| +1 place de sac (sac de guide) | **Train de luges** (luge de bagages accrochée) et pass « Plus de place » |
| +25 % à pied hors des pistes (sac aux raquettes) | **Aura Tourbillon de flocons** |
| Escalade des raccourcis rocheux balisés (sac au piolet) | **Aura Étoile polaire** |
| Vue claire dans la tempête (chapka) | **Aura Braise de chalet** |
| Sauts plus hauts +25 % (chapeau tyrolien) | **Aura Blizzard** |
| Vision des cimes (couronne) | **Cadre « couronne de braise et de glace »** |
| Amis qui suivent à ta vitesse (manteau de guide) | **Cadre « éclipse »** (Limited) |
| +25 % à pied partout (bottes de braise) | non reporté (le pied a déjà l'aura et le ×2 du début) |
| Vol plané (cape) | remplacé par le parapente et la planche volante |

### 1.3 Les 31 objets de coffre ajoutés et le Limited

Identifiants de travail (PascalCase, 16 caractères au plus). « Cible » : type d'emplacement (décor, `MODELES_STATION.md` annexe A) ou ce que l'objet habille. Les capacités respectent la voie B (DEC-097 points 14 et 20) : **hors course seulement**, et sans argent, XP ni réputation. Il y a 2 exceptions, la radio et l'affiche (DEC-101).

| Rareté | Nom affiché (travail) | id | Catégorie | Cible | Capacité proposée |
|---|---|---|---|---|---|
| Commun | Impact « POF ! » | `ImpactPof` | Impact | boule de neige | aucune (visuel, créateur) |
| Commun | Chocolat chaud de chance | `PotionLuckCocoa` | Potion | consommable | +25 % de variantes, 10 min (§5) |
| Rare | Panneaux de piste en bois gravé | `SignCarvedWood` | Habillage | panneaux de piste | aucune |
| Rare | Aura de givre | `AuraFrost` | Aura | aura | aucune |
| Rare | Thermos de vitesse | `PotionSpeed` | Potion | consommable | +10 % hors course, 10 min (§5) |
| Épique | Sièges en bois rétro | `ChairWoodRetro` | Habillage | télésiège | **Remontée à deux** : un ami à 10 studs monte sur ton siège |
| Épique | Sièges rouges | `ChairRed` | Habillage | télésiège | idem |
| Épique | Cabine de téléski à fresque | `TBarFresco` | Habillage | téléski | **Passage du pisteur** : toi seul embarques sans faire la file (les clients ne sont pas touchés) |
| Épique | Aura Tourbillon de flocons | `AuraFlurry` | Aura | aura | +25 % à pied hors des pistes |
| Épique | Aura Braise de chalet | `AuraHearth` | Aura | aura | vue claire dans la tempête |
| Épique | Motoneige à flammes | `SnowmobFlames` | Habillage de glisse | motoneige du joueur | **Démarrage en trombe** : +10 % pendant 3 s, recharge 30 s |
| Épique | Skis peints aurore | `SkisAuroraPaint` | Habillage de glisse | skis du joueur | **Trace d'aurore** : ta trace reste 60 s pour guider tes amis |
| Épique | Impact « Bonhomme de neige » | `ImpactSnowman` | Impact | boule de neige | aucune (visuel, créateur) |
| Épique | **Radio de la station** | `RadioVintage` | Décor | `SmallDecor` | **+10 % sur ce que paient les clients** (§7). **Sortie des coffres** (DEC-107 C) : donnée au palier 3 (§20) |
| Épique | **Longue-vue en laiton** (remplace la radio dans les coffres) | `SpyglassBrass` | Décor | `SmallDecor` | **Vigie** : quand un visiteur légendaire arrive dans ta vallée, une étoile le montre pendant 60 s (aucun argent) |
| Épique | Affiche publicitaire | `PosterAdvert` | Potion | consommable | +20 % de clients, 15 min (§5) |
| Épique | Bâton sauteur | `GearPogo` | Gear | sac | saut ×3 (≈ 22 studs), rebonds tant qu'on tient |
| Légendaire | Dameuse années 70 | `Groomer70s` | Habillage | dameuse | **Cabine à deux** : un ami monte avec toi (couleurs rétro, pas d'or : planche 191) |
| Légendaire | Aura Étoile polaire | `AuraPolarStar` | Aura | aura | escalade des raccourcis rocheux ; tes amis à 20 studs passent avec toi |
| Légendaire | Motoneige chromée | `SnowmobChrome` | Habillage de glisse | motoneige du joueur | **Klaxon d'appel** : tes amis du serveur voient où tu es pendant 15 s |
| Légendaire | Impact « Mini-avalanche » | `ImpactAvalanche` | Impact | boule de neige | aucune (visuel, créateur ; enfouit jusqu'au cou, 2 s au plus) |
| Légendaire | Train de luges | `RideSledTrain` | Glisse | glisse | +15 % hors course ; **Convoi** : 3 joueurs qui acceptent s'accrochent derrière ; **+1 place de sac** |
| Légendaire | Grappin de montagne | `GearGrapple` | Gear | sac | s'accroche aux rochers et pylônes balisés à 40 studs, recharge 3 s |
| Légendaire | Canon à neige doré | `SnowCannonGold` | Matériel de station | `SnowCannon` (nouveau type, 1 par piste) | la neige de sa piste s'use 40 % moins vite (§5) |
| Mythique | Dameuse dorée | `GroomerGold` | Habillage | dameuse | **Phares d'or** : la nuit, la piste qu'elle dame est éclairée pour tous ; 3 passagers |
| Mythique | Aura Blizzard | `AuraBlizzard` | Aura | aura | sauts +25 %, à pied et sur la glisse |
| Mythique | Cadre « couronne de braise et de glace » (rouge vif) | `FrameEmberIce` | Cadre de nom | cadre | vision des cimes : la nuit comme en plein jour, découvertes non trouvées à 60 studs |
| Mythique | Impact « Statue de glace » | `ImpactIceStatue` | Impact | boule de neige | aucune (visuel, créateur ; la cible se brise, 2 s au plus) |
| Mythique | Parapente | `GearParaglider` | Gear | sac | décolle d'une pente (≥ 30 studs de vide), plane 60 s au plus, 45 studs/s, chute 6 studs/s |
| Divine | Aurore boréale | `SkyAurora` | Objet à utiliser | sac | « biome » de 10 min pour le serveur (§4) |
| Divine | Cadre de nom aurore | `FrameAurora` | Cadre de nom | cadre | **Nom de renommée** : ton nom se voit de toute la vallée ; un ami peut te rejoindre en un instant (recharge 3 min) |
| Divine | Planche volante de l'aurore | `GearAuroraBoard` | Gear | sac | **vrai vol** : monter, descendre, 150 studs au plus au-dessus du sol, 60 studs/s, 3 min de vol, recharge 60 s |
| Limited | Cadre de nom « éclipse » (noir caméléon) | `LtdFrameEclipse` | Cadre de nom | cadre | amis qui te suivent à 20 studs vont à ta vitesse ; **gagné au carnaval** (choix du créateur, 2026-12-09) |

Règles communes :
- **Aucun de ces objets ne sert en course** (DEC-100, 2e liste). Les gears, les potions de vitesse, le grappin et la planche sont coupés au départ.
- Les gears ne vont jamais dans une cinématique, un intérieur, une zone de construction, ni la vallée d'un joueur qui refuse les visites. Le serveur garde la vitesse maximale autorisée (+50 % hors course, 120 studs/s).
- Pendant un vol (parapente, planche), la garde de vol du serveur est levée, mais seulement pour ce joueur et pendant la durée prévue.
- Un habillage d'installation change l'apparence et la capacité du joueur. Il ne change **jamais** la capacité de la remontée, la vitesse de la dameuse ni la satisfaction. Pas d'argent caché.
- Les impacts sont **purement visuels** (créateur, 16:35 UTC). Un joueur touché n'est jamais bloqué plus de 2 s. Ils marchent aussi sur les visiteurs.

### 1.4 Catégories et album
- Catégories v7 (18) : Compagnon, Glisse, Objet à utiliser, Monument, Décor, Façade, Effet, Émote, Titre, Petit plaisir (4 autocollants), **Impact, Habillage, Aura, Cadre de nom, Habillage de glisse, Potion, Gear, Matériel de station**. La catégorie « Tenue » disparaît.
- Album : 6 pages de rareté + 18 pages de catégorie = **24 pages** (≤ 30). Les bits des pages de catégorie sont réattribués : aucun profil réel n'en a.

### 1.5 Répartition par rareté et catégorie (contrôle W1)

| Rareté | Répartition |
|---|---|
| Commun 28 | Compagnon 2, Décor 10, Façade 4, Petit plaisir 4, Émote 3, Titre 3, Impact 1, Potion 1 |
| Rare 18 | Compagnon 2, Glisse 2, Effet 3, Émote 3, Objet à utiliser 2, Décor 3, Habillage 1, Aura 1, Potion 1 |
| Épique 25 | Compagnon 2, Glisse 2, Effet 2, Émote 2, Objet à utiliser 3, Décor 4, Habillage 3, Aura 2, Habillage de glisse 2, Impact 1, Potion 1, Gear 1 |
| Légendaire 21 | Compagnon 1, Glisse 3, Monument 4, Effet 2, Émote 1, Titre 1, Objet à utiliser 3, Habillage 1, Aura 1, Habillage de glisse 1, Impact 1, Gear 1, Matériel 1 |
| Mythique 15 | Compagnon 1, Glisse 1, Monument 4, Effet 1, Objet à utiliser 3, Habillage 1, Aura 1, Cadre 1, Impact 1, Gear 1 |
| Divine 8 | Compagnon 1, Glisse 1, Monument 1, Objet à utiliser 3, Gear 1, Cadre 1 |

---

## 2. Échelle de prestige (DEC-097) appliquée aux nouveaux objets

- **Impacts** : POF (Commun, dessin) → Bonhomme (Épique, artisan) → Mini-avalanche (Légendaire, mouvement) → Statue de glace qui se brise (Mythique, forme unique et éclats).
- **Gears** : bâton sauteur (Épique, saut) → grappin (Légendaire, déplacement guidé) → parapente (Mythique, longue distance) → planche volante (Divine, vrai vol, plus haut).
- **Potions** : chance (Commun, faible et plafonnée) → vitesse (Rare) → clients (Épique, effet d'argent).
- **Habillages de la dameuse** : années 70 (Légendaire, couleurs rétro) → dorée (Mythique, braises et phares).
- **Cadres de nom** : couronne de braise et de glace (Mythique) → aurore (Divine) ; éclipse (Limited, au niveau Légendaire au moins).
- Particules et mouvement seulement dès Légendaire (point 8). Rendu proche des planches 191 à 194 (créateur, 17:01 UTC), dans le budget PS5 de l'Art Bible §55.3.

---

## 3. Chances, pitié, collection, éclats

### 3.1 Chances par rareté (sur 10 000 ; inchangées)

| Coffre | Commun | Rare | Épique | Légendaire | Mythique | Divine |
|---|---|---|---|---|---|---|
| Pin | 8 600 | 1 100 | 250 | 45 | 5 | 0 |
| Alpin | 5 500 | 3 000 | 1 100 | 330 | 60 | 10 |
| Sommet | 1 500 | 4 000 | 3 000 | 1 100 | 320 | 80 |
| Aurore | 0 | 2 000 | 3 800 | 2 600 | 1 100 | 500 |

### 3.2 Chance d'un objet précis (v7, en %)

| Coffre | Commun (28) | Rare (18) | Épique (25) | Légendaire (21) | Mythique (15) | Divine (8) | Longue-vue (ex-radio) |
|---|---|---|---|---|---|---|---|
| Pin | 3,071 | 0,611 | 0,100 | 0,021 | 0,003 | – | 0,100 |
| Alpin | 1,964 | 1,667 | 0,440 | 0,157 | 0,040 | 0,013 | 0,440 |
| Sommet | 0,536 | 2,222 | 1,200 | 0,524 | 0,213 | 0,100 | 1,200 |
| Aurore | – | 1,111 | 1,520 | 1,238 | 0,733 | 0,625 | 1,520 |

### 3.3 Pitié (seuils inchangés ; taux réels, 200 000 tirages)
Pin : Épique 3,21 %, Légendaire 0,55 %, Mythique 0,07 %. Alpin : Épique 13,47 %, Légendaire 4,62 %, Mythique 0,86 %, Divine 0,13 %. Sommet : Légendaire 13,47 %, Mythique 4,49 %, Divine 1,13 %. Aurore : Légendaire 24,67 %, Mythique 12,93 %, Divine 7,04 %. La pitié porte sur une rareté, pas sur un objet. Le nombre d'objets ne la change donc pas.

### 3.4 Tout avoir en n'ouvrant qu'un type de coffre (400 parties, atelier compris)

| Coffre | Ouvertures v6 → v7 (médiane) | 9 sur 10 (v7) | Minutes de revenu à 10 h (courbe v2) v6 → v7 |
|---|---|---|---|
| Pin | 4 630 → 5 970 | 6 306 | 337 → 435 |
| Alpin | 1 261 → 1 641 | 1 847 | 276 → 359 |
| Sommet | 401 → 518 | 591 | 263 → 340 |
| Aurore | 146 → 190 | 215 | 255 → 332 |

### 3.5 Joueurs (200 parties, coffres gratuits ; le très actif achète 63 coffres de l'aurore par semaine)

| Profil | 4 sem. | 12 sem. | 52 sem. | Tout (médiane / 9 sur 10) | Tout en 1 an | Radio obtenue (médiane / 9 sur 10) |
|---|---|---|---|---|---|---|
| Régulier v6 | 43 % | 70 % | 100 % | sem. 47 / 54 | 168/200 | – |
| Régulier v7, calendrier v6 | 39 % | 63 % | 95 % | sem. 61 / 69 | **17/200** | sem. 8 / 34 |
| **Régulier v7, cadeau du jour 5 en aurore** | **40 %** | **66 %** | **100 %** | **sem. 47 / 54** | **169/200** | sem. 8 / 25 |
| Peu actif v7 (réglage) | 23 % | 45 % | 77 % | > 2 ans | 0/200 (v6 : 0) | sem. 18 / 70 |
| Très actif v7 | 100 % | 100 % | 100 % | sem. 3 / 4 | 200/200 | sem. 1 / 3 |

Colonne « Radio obtenue » : **périmée** depuis DEC-107 C (la radio est donnée au palier 3). La longue-vue a exactement les mêmes chances que la radio avait.

**Réglage retenu** : le **cadeau du jour 5 donne un coffre de l'aurore** au lieu d'un coffre alpin. Il s'ajoute à celui de la v6 (quête de la semaine Moyenne : sommet ; Difficile : aurore). Il ne donne aucun argent. Sans lui, la collection plus grande (115 objets, plus lourde en Épique et Légendaire) ferait passer le régulier de 168 à 17 parties sur 200 complètes en un an. Avec lui, on retrouve le rythme de la v6, sans aller plus vite (médiane semaine 47, contrôle W6b).

### 3.6 Éclats, étoiles, surprises (par an, moyenne de 200 parties)

| Profil | Ouvertures | Givrés | Diamants | Objets secrets | Objets à 3 étoiles | Éclats |
|---|---|---|---|---|---|---|
| Peu actif | 425 | 8,6 | 0,04 | 0,05 | 57 | 9 317 |
| Régulier | 898 | 18,0 | 0,06 | 0,10 | 95 | 33 386 |
| Très actif | 4 187 | 82,8 | 1,46 | 0,94 | 115 | 633 254 |

Éclats par doublon et coûts de l'atelier : inchangés (§2.5 de ECONOMIE_BOUTIQUE_V2). Givré 2 %, diamant 1 sur 1 000 des Légendaires ou mieux, secrets : inchangés (calage v6 tenu, contrôle W7).

---

### 3.7 Limited de coffre numérotés (DEC-106 ; DEC-091 levée par DEC-101 ; **sans stock** depuis la correction de 18:18 UTC)

| Identifiant (proposé) | Objet | Catégorie |
|---|---|---|
| `LtdCometIce` | Comète de glace | aura |
| `LtdGroomerCrystal` | Dameuse de cristal | habillage de dameuse |
| `LtdChairRoyal` | Télésiège royal | habillage de télésiège |
| `LtdBoardShootingStar` | Planche étoile filante (vole, mêmes limites que la planche de l'aurore) | gear |
| `LtdSkyStars` | Ciel étoilé d'étoiles filantes (biome du serveur, §4.1) | ciel |

**Chances (validées), 1 sur N PAR OBJET et par ouverture** (DEC-106, 18:10 UTC, point 2) : pin 1 sur 50 000, alpin 1 sur 25 000, sommet 1 sur 12 000, aurore 1 sur 6 000. L'un des 5 sort donc à 1 sur 10 000 (pin), 5 000 (alpin), 2 400 (sommet), 1 200 (aurore).

**Pas de quantité limitée** (correction du créateur, 18:18 UTC) : ni stock total, ni robinet par jour. La ligne de chance ne disparaît **jamais** pour cause de stock. Le stock (1 000 / 500), le robinet (stock / 365 par jour) et la relecture du stock toutes les 60 s de la version précédente sont **retirés**.

**Tirage** (serveur, proposé) : **un seul nombre uniforme** `u` dans [0, 1[, tiré avant la rareté.
- Si `u < m / N` (m = nombre de Limited que le joueur n'a pas encore), le joueur reçoit le Limited d'indice `floor(u × N)` de sa liste (lignes disjointes : chacun sort à **exactement** 1 sur N). Sinon, tirage normal de la rareté, avec les chances des raretés multipliées par (1 − m / N) pour que l'écran fasse 100 %.
- Écarté : 5 tirages successifs où le premier qui sort gagne. Le 5e Limited tomberait à 1 sur 6 004 au lieu de 6 000 (écart 0,07 %) : petit, mais les chances affichées ne seraient plus exactes.
- Le numéro de série vient du compteur commun à tous les serveurs (même modèle que `SerialService`, `UpdateAsync` sur `MET_Serials`, clé par objet). **Panne du DataStore** : tirage normal, jamais « rien » ; la ligne reste affichée (cas rare, écart à journaliser).
- Pitié inchangée : ni avancée ni remise à zéro.
- **Affichage des chances** : une ligne par Limited que le joueur n'a pas (« Dameuse de cristal : 1 sur 25 000 »). Elle disparaît **seulement** quand le joueur possède déjà l'objet (pas de doublon numéroté).
- **Numéro** : « n° 37 », **sans maximum** (lecture du Studio, 18:18 UTC ; le créateur peut demander de l'enlever). Sur 24 bits (comme le numéro d'un diamant), il tient **83 ans** même à 200 000 joueurs par mois (contrôle L2).
- **Pas de variante** : ni givré, ni diamant, ni étoile, ni éclats, ni atelier, ni vitrine, ni échange. Hors du compteur de collection (page « Limited » de l'album).
- **Révélation** (DEC-106) : « 1 chance sur 25 000 » et le numéro.

**Simulation** (`economy_limited_sim.py`, 60 parties par profil) :

| Profil (ouvertures par an) | Un Limited précis | L'un des 5 | Un Divin précis |
|---|---|---|---|
| Peu actif (309 pins, 62 alpins, 60 aurores) | 0,019 par an (1 tous les 53 ans) | 0,09 par an | 0,54 par an |
| Régulier (682 pins, 158 aurores, 57 sommets) | 0,045 par an (1 tous les 22 ans) | 0,23 par an | 1,47 par an |
| Très actif (3 434 aurores achetées) | 0,59 par an | 2,96 par an | 30,3 par an |

Un Limited précis est 29 à 51 fois plus rare qu'un Divin précis (contrôle L1).

| Joueurs par mois | Exemplaires d'un objet par jour | Par an, au plus | Numéro sur 24 bits épuisé en |
|---|---|---|---|
| 2 000 | 0,5 | 2 017 | 8 316 ans |
| 20 000 | 4,6 | 20 174 | 832 ans |
| 200 000 | 46,1 | 201 742 | 83 ans |

- **Vérification « 1 sur N par objet »** (contrôle L5) : 3 millions d'ouvertures du coffre de l'aurore avec le tirage proposé donnent 521, 535, 476, 516 et 495 exemplaires pour 500 attendus (écart maximal 1,6 écart-type). Contrôle L5b : les chances affichées font 100 % pour chaque coffre.
- **Conséquence du « sans stock »** : la rareté repose seulement sur la chance. Plus le jeu a de joueurs, plus il y a d'exemplaires (≈ 20 000 par objet et par an à 20 000 joueurs par mois). Le numéro reste un souvenir (« j'ai le n° 12 »), plus une rareté garantie.

### 3.8 Cadeau de Noël (DEC-106, réponse 1)
En plus du cadeau de l'événement : **2 Légendaires garantis** (tirés au hasard parmi les 21, doublon = éclats) et **1 coffre « Légendaire ou mieux »** (chances de la clé de glace : Légendaire 61,9 %, Mythique 26,2 %, Divine 11,9 % ; chances Limited de l'aurore). Une fois par an et par joueur.
- Effet (60 parties) : régulier +3 % de Légendaires ou mieux sur l'année, collection finie semaine 47 → 46 ; peu actif +14 % ; très actif +0 %. Aucun effet d'argent.
- **« 1 autre Limited garanti »** : un Limited de **Noël**, non numéroté (confirmé par le créateur, DEC-106, 18:10 UTC, point 5). S'il était un Limited de coffre, 10 000 joueurs de Noël en recevraient 6 fois plus en un jour que les coffres n'en donnent en un an (contrôle L4b).

## 4. Aurore boréale (`SkyAurora`, Divine)

**Piliers** : social (tout le serveur en profite), exploration. **Objectif joueur** : faire un événement pour le serveur et ouvrir ses coffres sous l'aurore.

| Règle | Valeur |
|---|---|
| Durée | **10 min** (horloge du serveur), ciel d'aurore visible par tous les joueurs du serveur |
| Effet | pour **tous** les coffres ouverts sur ce serveur pendant l'aurore : **givré ×2 (2 % → 4 %)**, **diamant ×2 (1 sur 1 000 → 1 sur 500 des Légendaires ou mieux)**. Les objets secrets, les raretés et la pitié ne changent pas. Aucun argent, aucune XP. |
| Recharge | **4 h** par propriétaire (horloge du serveur), une charge au plus, sauvegardée (`au`, ≈ 16 octets) |
| Plusieurs propriétaires sur le serveur | **une seule aurore à la fois**. Ensuite, le ciel reste **calme 20 min**, et aucune autre aurore ne peut partir. Un propriétaire qui essaie pendant ce temps voit « Le ciel se repose : encore X min » et **garde sa charge**. Une aurore dure donc au plus 33 % du temps d'un serveur. |
| Propriétaire qui part | l'aurore continue jusqu'à la fin |
| Moment du tirage | l'heure du **tirage par le serveur** compte, pas l'animation |
| Affichage | l'écran du coffre affiche les chances réelles : « Aurore boréale : givré 4 %, diamant 0,2 % des Légendaires ou mieux (encore 7 min) ». Ce sont les chances du tirage, sans message pressant. |
| Cumul | voir §5.1 (plafond ×2,25 avec le chocolat ; boule à neige non cumulée pour le givré) |

**Chances par coffre** pendant l'aurore (diamant) : pin 1 sur 100 000, alpin 1 sur 12 500, sommet 1 sur 3 333, aurore 1 sur 1 190.

**Simulation** (200 parties) :

| Joueur | Ouvre au hasard (aurore 33 % du temps) | Garde tous ses coffres pour l'aurore |
|---|---|---|
| Régulier (sans aurore : 18,0 givrés, 0,06 diamant) | 24,1 givrés et 0,12 diamant par an (1 tous les 8,5 ans) | 36,1 givrés, 0,18 diamant par an (1 tous les 5,6 ans) |
| Très actif (sans aurore : 82,8 givrés, 1,46 diamant) | 112,6 givrés et 1,98 diamant par an | 168,0 givrés, **2,92 diamants par an** (contrôle ≤ 3,5) |

Essais écartés : avec le diamant ×3, le très actif stratège aurait ≈ 4,4 diamants par an. Avec ×5, ≈ 7,3. Le diamant deviendrait alors une série, plus une histoire de serveur.

### 4.1 Ciel étoilé d'étoiles filantes (`LtdSkyStars`, Limited, au-dessus de l'aurore)

| Règle | Valeur |
|---|---|
| Durée | **10 min**, tout le serveur |
| Chance de variantes | **comme l'aurore** : givré ×2, diamant ×2. **Même source que l'aurore** : max(aurore, ciel) + chocolat, plafond ×2,25 |
| Objets secrets | **×2** pour tous les coffres ouverts sur le serveur pendant le ciel (seul bonus qui touche les secrets) |
| Étoiles filantes | à attraper dans le ciel de sa vallée ; **1 coffre du sommet** chacune, **3 au plus par joueur et par ciel** |
| Plafond des étoiles | **1 ciel à étoiles par semaine réelle et par joueur** (3 coffres du sommet), sauvegardé (semaine et compteur, ≈ 6 octets). Les ciels suivants de la semaine gardent leurs autres bonus. |
| Recharge | **8 h** par propriétaire (aurore : 4 h), une charge au plus, sauvegardée |
| Serveur | **un seul biome à la fois** (aurore OU ciel), puis **20 min de calme** pour les deux. Dans la file, le ciel passe avant l'aurore. Un propriétaire refusé garde sa charge. Au plus 33 % du temps sous un biome, comme avant. |

**Simulation** (60 parties, coffres des étoiles ouverts sous le ciel, pire cas) :

| Étoiles par semaine | Régulier : collection finie | Diamants par an | Secrets par an | Très actif : diamants par an |
|---|---|---|---|---|
| 0 (sans ciel) | semaine 47 | 0,05 | 0,08 | 1,52 |
| **3 (1 ciel par semaine, proposé)** | **semaine 38** | 0,18 (1 tous les 5,5 ans) | 0,13 | 1,72 |
| 6 (2 ciels par semaine) | semaine 30 | 0,17 | 0,25 | 1,90 |
| 21 (1 ciel par jour) | semaine 16 | 0,52 (1 tous les 1,9 an) | 0,52 | 2,22 |

- **Sans stock** (18:18 UTC), il y a ≈ 0,084 ciel par joueur et par an : après un an, un joueur en voit en moyenne **1,26 par jour**, quelle que soit l'audience (6 joueurs par serveur). **Presque tous atteignent le plafond** : d'où 1 ciel à étoiles par semaine (validé, 18:10 UTC). 1 par jour ou 2 par semaine accélèrent la collection du régulier de plus de 25 % (contrôle L3b).
- Sans plafond, un joueur qui change de serveur pour suivre les ciels aurait jusqu'à 84 coffres du sommet par semaine.
- Diamant : très actif 1,72 par an, sous le pire cas de l'aurore et du chocolat (3,3) ; régulier 1 tous les 5,5 ans.

---

## 5. Potions, gears, matériel de station

### 5.1 Chocolat chaud de chance (`PotionLuckCocoa`, Commun)
- **+25 % de chance de variantes** (givré et diamant) pendant **10 min** par tasse. On peut avoir **2 tasses actives au plus**, chacune avec son minuteur. Une 3e tasse est refusée (« Déjà 2 tasses »), et la tasse n'est pas perdue.
- **Cumul de toutes les sources** : elles s'additionnent, puis on applique un plafond.
  - givré = max(aurore +100 %, boule à neige +100 %) + chocolat ;
  - diamant = aurore +100 % + chocolat ;
  - **plafond ×2,25** : givré **4,5 %** au plus, diamant **1 sur 444** des Légendaires ou mieux au plus ;
  - les objets secrets ne sont jamais touchés.

| Situation | Givré | Diamant (Légendaire ou mieux) |
|---|---|---|
| 1 tasse | 2,5 % | 1 sur 800 |
| 2 tasses | 3,0 % | 1 sur 667 |
| Aurore seule | 4,0 % | 1 sur 500 |
| Aurore + 2 tasses (plafond) | 4,5 % | 1 sur 444 |
| Boule à neige + 2 tasses | 4,5 % | 1 sur 667 |

- **Pire cas simulé** : un joueur garde tous ses coffres pour l'aurore et boit 2 tasses à chaque ouverture.
  - Très actif : **3,33 diamants par an** (contrôle ≤ 4) et 188,5 givrés par an.
  - Régulier : **1 diamant tous les 5,2 ans** en espérance (1 tous les 5,4 ans au tirage simulé ; règle : au moins 5 ans).
- **Essais écartés** :
  - plafond ×2,5 : le régulier stratège aurait 1 diamant tous les 4,7 ans ;
  - 3 ou 4 tasses avec un plafond ×3 : le très actif stratège aurait ≈ 4,4 diamants par an.

### 5.2 Thermos de vitesse (`PotionSpeed`, Rare)
- **+10 %** de vitesse hors course pendant **10 min**.
- Un seul thermos actif à la fois. En boire un autre ajoute 10 min, jusqu'à 30 min au plus.
- Il compte dans le plafond **+50 % hors course**. Le pire cumul (glisse Divine, boule, forge, élan et thermos) fait +75 %, ramené à +50 %, soit 120 studs/s.
- En course : 0.

### 5.3 Affiche publicitaire (`PosterAdvert`, Épique) : effet d'argent (DEC-101)
- **+20 % de clients pendant 15 min**, appliqué comme un facteur **×1,2 sur la recette « Customer »**, comme pour les quartiers. Les visiteurs en plus sont un effet visuel que le Lead choisit.
- **Durée** : une seule affiche active à la fois. En poser une autre ajoute 15 min, jusqu'à 30 min au plus.
- **Cumul** : l'affiche se multiplie avec la radio, le pass ×2, la Fête et les boosts.
- **Valeur** : une affiche vaut **3 min de recette** en plus.
- **Fréquence** (coffres seulement) :

  | Profil | Affiches par an | Temps de jeu couvert | Recette en plus, en moyenne |
  |---|---|---|---|
  | Peu actif | 0,7 | 0,2 % | +0,04 % |
  | Régulier | 3,7 | 0,3 % | +0,05 % |
  | Très actif | 51 | 1,8 % | **+0,35 %** |

- **earnRate** : l'affiche compte comme le boost actif (`boost × 1,2` dans la formule de la garde), **pas** dans R_ref.
  - Pire rapport avec le pass ×2, la radio, le boost ×5 et l'affiche : **0,55**.

### 5.4 Doublons des potions (objets consommables)
- **Premier exemplaire** : il ouvre l'entrée de la collection (album) et donne **1 charge**.
- **Doublon** : il **s'empile en charges** (+1), jusqu'à **10 charges par potion**. Au-delà, le doublon donne ses éclats habituels (Commun 5, Rare 25, Épique 60).
- Une potion ne prend **jamais d'étoile**. Elle n'a **ni givré ni diamant** : le tirage du givré est sauté pour une potion. L'écran affiche « Givré : 2 % (hors potions) ».
- Charges et minuteurs actifs sont **sauvegardés**. On évite ainsi qu'un départ fasse perdre une potion bue, ou qu'un retour la relance.
  - `pc` : 3 entiers, ≈ 15 octets ;
  - `pa` : fins des effets actifs (`os.time()`), ≈ 40 octets.
- Utilisation : depuis la Collection, ou depuis une place du sac (la pile entière tient dans une place).
- La vitrine peut proposer le thermos (Rare) ou l'affiche (Épique). Un achat donne une charge, même si le joueur a déjà la potion. C'est une exception à « Déjà dans ta collection », valable seulement pour les potions.
- **Chocolat chaud de chance : jamais en vitrine ni à l'atelier** (DEC-107 E, §20.3). Les € s'achètent en Robux : vendre une chance contre des € serait un « luck boost » payant. Il vient seulement des coffres (les coffres payants sont déjà filtrés par PolicyService), des quêtes, du cadeau du jour et des événements.

### 5.5 Canon à neige doré (`SnowCannonGold`, Légendaire)
- Il se pose sur un nouvel emplacement **`SnowCannon`**, un par piste, au départ de la piste.
- La neige **de cette piste** s'use **40 % moins vite**.
- L'usure totale (arbre, largeur damée, canon) n'est **jamais réduite de plus de 60 %**.
- Effet d'argent : seulement par le terme Neige de la satisfaction (0 à +5), déjà atteignable en damant. Aucun nouveau canal d'argent n'est ouvert. **Effet non simulé : à mesurer en Play** (statut : proposé).

---

## 6. Vitrine (règle des 28 jours, §3.1 de ECONOMIE_BOUTIQUE_V2)

| Vitrine v7 (6 par jour) | Objets | Retour au plus tard |
|---|---|---|
| 2 Commun | 28 | 14 jours |
| 1 Rare (v6 : 2) | 18 | 18 jours |
| 1 Épique | 25 | 25 jours |
| 1 Légendaire à -25 % (chaque jour) | 21 | 21 jours |
| 1 Mythique à -25 % (chaque jour) | 15 | 15 jours |

- L'ancienne vitrine (une seule offre, Mythique 3 jours et Légendaire 4 jours) ferait revenir un objet en **38 jours**. Le meilleur partage de cette offre unique donne encore **39 jours**. Une seule offre ne suffit donc plus.
- **Prix inchangés** : Légendaire 15 000 € et Mythique 37 500 € avec la courbe v2, soit 33 et 82,5 min de référence à -25 %. Divine et Limited ne sont **jamais en vitrine** (contrôle W4).
- **Pour le Lead** :
  - `MythicOfferWeekdays` disparaît ;
  - `Shop.Slots` = 2 Commun, 1 Rare, 1 Épique, 1 offre Légendaire et 1 offre Mythique, chaque jour.

---

## 7. Radio (`RadioVintage`, Épique) et plafond des primes

### 7.1 Radio
- **Bonus** : les clients de la station paient **+10 %**. C'est un facteur ×1,10 sur toute recette « Customer », comme les quartiers (1 + Q / 100). Il ne touche **jamais** le taux d'arrivée.
- **Obtention (DEC-107 C, remplace la suite de ce paragraphe)** : la radio **sort des coffres, de la vitrine et de l'atelier**. Elle est **donnée à tous au palier 2 « Station du village »** (≈ 26,6 min pour le central ; `EconomyShop.Radio.GrantTier = 2`, valeur provisoire du Lead **confirmée**, §20). Elle garde son rang 69 dans l'ordre figé. Pas de doublon possible, donc ni étoile, ni givré, ni diamant.
- **Activation** : le bonus est actif **dès qu'on possède la radio**, posée ou non.
  - Posée sur un emplacement `SmallDecor`, elle joue de la musique. « Décorer pour moi » la pose en priorité près du guichet.
- **Pourquoi Épique** (texte d'avant DEC-107 C, gardé pour l'historique ; la radio n'est plus en vitrine ni en coffre) :
  - Épique est le palier où les objets prennent une capacité (DEC-097 point 20) ;
  - son aspect est celui d'un poste de radio TSF en bois avec un cadran à la lueur chaude ;
  - on peut l'obtenir sans chance : en vitrine **en 25 jours au plus** (7 500 €, 12,4 min de revenu à l'ouverture de la boutique) et à l'atelier (240 éclats) ;
  - pour le régulier, par les coffres gratuits seuls, elle arrive vers la **semaine 8** en médiane (9 sur 10 avant la semaine 25).
- **Effet sur le rythme avec le don au palier 2** (§20, `economy_robux_shop_sim.py`) : central 29 h 14 → **26 h 37** (-8,9 %), rapide 23 h 25 → **21 h 19**, prudent 38 h 56 → 35 h 27 ; pass ×2 **13 h 22** ; pass ×2 + Lina **12 h 39**.
- **Effet sur le rythme (ancienne simulation)**, dans le pire cas où la radio arrive dès 40 min :
  - fin du contenu du lancement : central 29 h → **26 h 25** (-8,9 %), rapide 23 h 12 → **21 h 08**, prudent 38 h 40 → 35 h 14 ;
  - le profil rapide garde sa place pour la 1re saison (≥ 20 h, contrôle W9) ;
  - la radio achetée en vitrine se rembourse en **124 min de jeu**.
- **Essais** :
  - +5 % : trop faible pour se voir ;
  - +15 % : la radio devient l'objet à avoir avant tout le reste (rapide à 20 h 15) ;
  - +25 % : un tirage chanceux vaut une saison en moins (rapide à 18 h 40).
- **Garde earnRate** : R_ref doit **compter la radio** (pire rapport 0,53, inchangé). Si on l'oubliait, le rapport monterait à 0,58 sans fausse alerte.

### 7.2 `BonusCap` (35 %) : **gardé tel quel**
- **Pourquoi le garder** : DEC-101 permet de vendre un multiplicateur, mais le pilier « construction + gestion » (D4) demande toujours que l'argent vienne surtout des clients servis. Le plafond protège ce principe pour les primes (trouvailles, cadeau du jour, quêtes, Guide, visiteurs, courses, pourboires).
- **Hors du plafond** : la radio, le pass ×2, l'affiche, la Fête, les boosts et les quartiers. Ce sont des multiplicateurs de la recette « Customer », pas des primes.
  - Ils comptent dans `customerEarned` et ne comptent pas dans `bonusEarned`.
  - La part des primes baisse donc un peu : 1 h par jour, 28,8 % → 26,2 % avec la radio et les affiches.
- **Primes et R_ref** : les primes se calculent en minutes de R_ref. R_ref compte les facteurs **permanents** (radio, pass ×2, quartiers), donc un joueur avec le pass reçoit aussi des primes doublées, comme un vrai « ×2 argent ». R_ref ne compte pas les facteurs **temporaires** (affiche, Fête, boosts).
- **Pourboires** : ils sont **dans** le plafond (raison `"Tip"`, comptée par `EconomyRules.CountsAsBonus`). Quand le plafond est atteint, la réplique s'affiche sans pourboire.

---

## 8. Pourboire du visiteur touché par une boule de neige

| Règle | Valeur |
|---|---|
| Montant | **4 s de R_ref**, arrondi vers le bas à 10 centimes, 0,10 € au moins. R_ref vaut 1,5 fois la recette réelle : un pourboire vaut donc ≈ 6 s de recette réelle. |
| Par visiteur | **1 pourboire au plus toutes les 5 min** (identifiant du visiteur, horloge du serveur) |
| Par joueur | **12 par fenêtre de 60 min**, ouverte au 1er pourboire, **sauvegardée** (`tp` = { début de la fenêtre, nombre }, ≈ 20 octets) ; et **6 par minute** au plus (session) |
| Qui paie | seulement les visiteurs de **sa propre station**. Toucher les visiteurs d'un autre joueur affiche la réplique, sans pourboire. |
| Jamais | pendant une course, une cinématique, ni quand le plafond `BonusCap` est atteint ; la réplique s'affiche toujours |
| Crédit | raison `"Tip"`, prime (`CountsAsBonus`), montant calculé par le serveur ; le client n'envoie que le coup touché |

**Mitrailleur simulé** (1 h, 40 boules par minute, 75 % touchent, file de 20 visiteurs qui tourne) :

| Cas | Pourboires par heure | Recette réelle en plus |
|---|---|---|
| **Règles retenues** | **12** | **1,2 min, soit 2,0 %** |
| Sans plafond par heure | 660 | 66 min (110 %) |
| Plafond non sauvegardé, le joueur sort et revient toutes les 2 min | 360 | 36 min (60 %) |

- **Le plafond par heure est indispensable et doit être sauvegardé.** Sinon, un joueur qui sort et revient remet son plafond à zéro.
- **Part des primes** (1 h par jour) : au plus 28,8 % → **30,2 %** pour un joueur qui mitraille pendant toute l'heure. C'est sous les 35 %.
- **earnRate** : pire rapport **0,55**, en comptant la pire minute (6 pourboires) en plus de l'arbre, du boost ×5, du nocturne, de l'Heure de pointe et de 3 min de primes.
  - Le plafond par minute sert à cela. Sans lui, 12 + 12 pourboires à cheval sur deux fenêtres donnaient 0,62.
  - Un pourboire vaut 0,067 R_ref, très loin de largeCredit (40 R_ref).
- **Mini-avalanche** : elle touche plusieurs visiteurs, et chaque visiteur compte dans le plafond.
- **À vérifier par le Lead** : `Snowball.LiftQueueSize` peut faire de la file un endroit sans boules. Si c'est le cas, le pourboire ne sera possible qu'en dehors de la file. Le choix du créateur (« toucher un visiteur ») reste respecté.

---

## 9. Pass « Plus de place » (U6, Robux ; quantités seulement, aucun prix)

| Élément | Sans le pass | Avec le pass | Remarque |
|---|---|---|---|
| Places de sac | 4 | **5** (la 5e place, sur R2, est libérée par le sac de guide retiré) | Le train de luges donne +1 (6e place, touche à choisir par ui-ux). **Plafond 6.** Sauvegarde `bg` : 6 places (+2 caractères). |
| Emplacements de décor | 180 (MODELES_STATION E8) | **200** (+20) | Un « jardin de la station » dans chacun des 10 modèles : 2 `Monument`, 2 `BigFir`, 2 `Igloo`, 14 petits (banc, lampadaire, sapin, guirlande, `SmallDecor`…). Sauvegarde `dk` : +60 octets au pire. **Beauté** : bornée à 100 par lieu et à 6 points d'achats par lieu (economy_beauty_sim). Les emplacements en plus font arriver les paliers plus tôt, sans jamais dépasser le plafond (+4 % de recette au plus, déjà atteignable sans le pass). |
| Garages | 1 | **2** | **Choix du créateur (2026-12-09 17:31 UTC)** : le 2e garage **range et expose 6 véhicules ou habillages** (motoneiges, dameuses habillées, train de luges ; changement d'habillage sur place, sans effet d'argent) **et peut accueillir une 2e dameuse qui rapporte de l'argent** (§9.1). |

### 9.1 2e dameuse (choix du créateur, simulée)

**Comment elle rapporte.** Aujourd'hui, damer arrête toutes les remontées du joueur (les files attendent) : la nuit de damage coûte de la recette (`DAMEUSE_AMELIORABLE` §8.1). La 2e dameuse sort **en même temps** que celle du joueur et prend les pistes qu'elle ne fait pas : la nuit de damage est plus courte, **les remontées repartent plus tôt**, la station perd moins de clients. C'est de la recette des clients récupérée, pas un bonus fixe.

| Règle proposée | Valeur |
|---|---|
| Conductrice | Lina (cabine de DEC-102), dameuse garée dans le 2e garage |
| Quand elle sort | avec la dameuse du joueur, ou seule avec le bouton « Lina dame tout » (choix du créateur, 17:43 UTC) |
| Vitesse | **80 %** de la vitesse de la dameuse du joueur (« Lina conduit prudemment ») |
| Améliorations | **les mêmes pastilles que la 1re** (vitesse, largeur, confort) : aucune 2e ligne à acheter |
| Choix des pistes | pistes triées comme `GroomerRules.PickSlope`, chacune donnée à la dameuse qui finira le plus tôt ; une piste n'est jamais damée deux fois la même nuit |
| Qualité du damage | la même (`Snow.Groomed`) |
| Bonus fixe en % | **aucun** (`SecondGroomerFlatPct = 0`) |
| Affichage | en fin de nuit : « Lina a damé 2 pistes : remontées rouvertes 1 min 10 plus tôt » (secondes gagnées, pas un montant inventé) |

**Lina (créateur, 2026-12-09 17:43 UTC).** Sans le pass, le joueur dame lui-même toutes ses pistes. Avec Lina, il en dame une et elle dame les autres, à 80 % de sa vitesse. Bouton **« Lina dame tout »** : elle dame seule toutes les pistes ; le joueur peut reprendre la main à tout moment. Simulation (`economy_groomer2_sim.py`, D1d), par rapport au joueur qui dame tout seul :

| Cas | Joueur seul | 1 piste sans enchaîner | **Règle validée : 1 piste + enchaînement** | « Lina dame tout » | Personne ne dame |
|---|---|---|---|---|---|
| 3 pistes, dameuse de base | 195 s, 0 | 149 s, +1,9 % | **130 s, +2,7 %** | 218 s, **-0,9 %** | 0 s, +6,6 % |
| 3 pistes, dameuse au maximum | 127 s, 0 | 99 s, +1,2 % | **86 s, +1,7 %** | 155 s, -1,2 % | 0 s, +3,7 % |
| 5 pistes, 3 h, dameuse de base | 340 s, 0 | 303 s, +1,6 % | **204 s, +5,7 %** | 376 s, -1,5 % | 0 s, +13,8 % |
| 5 pistes, dameuse et arbre au maximum | 213 s, 0 | 192 s, +0,9 % | **129 s, +3,5 %** | 260 s, -2,0 % | 0 s, +8,4 % |
| 5 pistes, dameuse au maximum, sans arbre | 251 s, 0 | 226 s, +1,0 % | **151 s, +4,1 %** | 308 s, -2,4 % | 0 s, +9,1 % |

(arrêt des remontées par nuit ; gain de recette, central)
- **Règle validée (DEC-106, 18:10 UTC, point 1)** : avec Lina, le joueur dame **une** piste ; s'il la finit avant elle, il **enchaîne** sur la suivante. Simulée piste par piste (`night_plan_chain`, contrôle D1f) : chaque piste restante va à celui des deux qui est libre le premier. Résultat : **+1,7 à +5,7 %**, arrêt de 86 à 204 s, exactement le partage équilibré. Sans enchaînement (1 piste seulement), le gain n'était que de +0,9 à +1,9 %.
- **« Lina dame tout »** : arrêt plus long (155 à 376 s), **-0,9 à -2,4 %** par rapport au joueur seul. C'est un confort payé en recette : damer soi-même rapporte toujours plus (contrôle D1d).
- **Constat du modèle existant, à mesurer** : si personne ne dame, les remontées ne s'arrêtent jamais et la station gagne +3,7 à +13,8 % (la neige ne vaut que 0,4 % de recette par point). Damer « coûte » donc de l'argent tant que l'arrêt fait perdre 50 % de la recette. Ce n'est pas propre à Lina : à mesurer en Play (`GroomerRules.LossMeter`) avant de régler la neige ou l'arrêt (`DAMEUSE_AMELIORABLE` §8.1).

**Gain (simulé, modèle de `economy_groomer_sim` : 50 % de la recette perdue pendant l'arrêt, bornes 0 et 100 %).**

| Cas | Arrêt des remontées par nuit (1 → 2 dameuses) | Gain de recette, central (haut) |
|---|---|---|
| Lancement, 3 pistes, 1 h, dameuse de base | 195 → 130 s | **+2,7 %** (5,4 %) |
| Lancement, 3 pistes, dameuse au maximum | 127 → 86 s | **+1,7 %** (3,5 %) |
| U3, 5 pistes, 3 h, dameuse de base + arbre | 340 → 204 s | **+5,7 %** (11,3 %) : pire cas |
| U3, 5 pistes, 5 à 8 h, dameuse et arbre au maximum | 213 → 129 s | **+3,5 %** (7,0 %) |
| U3, 5 pistes, 8 h, dameuse au maximum, sans arbre | 251 → 151 s | **+4,1 %** (8,3 %) |

- **De +1,7 à +5,7 % de recette, 3,8 % en moyenne des cas** ; le gain baisse quand le joueur améliore sa dameuse (elle ne remplace pas les pastilles, elle s'ajoute). Terme Neige : +0,00 (une seule dameuse damait déjà toutes les pistes, un passage commencé se termine).
- **Rythme** (courbe B pilotée par les achats, joueur central, pire cas +5,7 % dès la minute 0) : contenu de 29 h 14 → 27 h 40 ; avec la radio 26 h 38 → 25 h 13 ; **pass ×2 + radio 13 h 22 → 12 h 39** (borne haute 12 h 01). Avec la radio donnée au palier 2 : pass ×2 + Lina **12 h 39** (§18, échéance du prestige). Profil rapide, radio + 2e dameuse, sans pass : **20 h 02** (≥ 20 h).
- **Marge 2^53** : 59,00 h de contenu avec pass ×2 + radio, **inchangée** : la 2e dameuse récupère une recette perdue, la minute de pointe reste celle d'une station sans arrêt. Pour info, tout facteur permanent en plus du pass et de la radio doit rester sous ×1,54 pour garder 58 h.
- **earnRate** : 0,53 du seuil (pass ×2, radio, boost ×5, arbre, nocturne, pointe, primes) ; **aucune nouvelle entrée dans R_ref**. Si le Lead codait à la place un bonus fixe de +5,7 % sans le compter : 0,56 (pas de faux positif).
- **Ce qui a changé pendant la simulation** : Lina à pleine vitesse donnait +6,1 % au pire et faisait finir le rapide en 19 h 57 (< 20 h) : vitesse ramenée à 80 %. Le plafond du contrôle D1b (« ≤ 5 % », une estimation faite avant de simuler) est relevé à **6 %**, en le disant : le pire cas vient de la répartition des 5 pistes, pas de la vitesse de Lina.
- **Dépendance** : ce gain n'existe que tant que damer arrête **toutes** les remontées. Si le Lead change cette règle (par exemple n'arrêter que la remontée de la piste damée, piste de `DAMEUSE_AMELIORABLE` §8.1), la 2e dameuse ne rapporte presque plus rien : il faudra la re-simuler (bonus fixe « neige parfaite » de +3 à +4 % de recette « Customer », alors dans R_ref).

---

## 10. Pass « ×2 argent » (DEC-101, non commandé ; aucun prix Robux)

**Modèle** : un joueur suit le catalogue de la courbe B. Sa recette vaut multiplicateur × R(τ), où τ est l'heure visée de son dernier achat. Les avances viennent donc de ses achats (`progress_run`).

| Palier atteint | Sans pass | Pass ×2 | Pass ×2 + radio dès 40 min |
|---|---|---|---|
| 3 Station locale | 1 h 02 | 32 min | 32 min |
| 4 Station régionale | 2 h 03 | 1 h 03 | 1 h 01 |
| 5 Station réputée | 3 h 35 | 1 h 49 | 1 h 42 |
| 6 Station nationale | 5 h 06 | 2 h 34 | 2 h 24 |
| 7 Grande station | 7 h 08 | 3 h 35 | 3 h 19 |
| 8 Station internationale | 10 h 10 | 5 h 06 | 4 h 42 |
| 9 Station de légende | 16 h 12 | 8 h 07 | 7 h 27 |
| 10 Maître de la vallée | 21 h 13 | 10 h 38 | 9 h 44 |
| **Fin du contenu du lancement** | **29 h 14** | **14 h 38** | **13 h 22** |

- **Rythme des achats** :
  - sans pass : 30 à 56 achats par heure, 2,6 min au plus sans achat ;
  - avec le pass : 60 à 97 achats par heure, 1,3 min au plus sans achat.
- **Paliers 1 et 2** : le Réveil (≈ 12 min 41) est scénarisé. En réalité, il ne raccourcit pas ; le modèle le divise à tort.
- **Ce qu'il faut savoir avant de commander ce pass** :
  1. Il **divise par 2 la durée du contenu** pour l'acheteur : 29 h deviennent ≈ 14 h 40, et ≈ 11 h 40 pour un profil rapide. La 1re saison devra arriver plus tôt pour lui, sinon il atteint le plafond du contenu (la recette ne monte plus).
  2. Pour le **2^53**, avec le pass et la radio, la limite tombe à **59 h de contenu** (sans eux : 65 h). C'est encore au-dessus de la règle des 58 h (contrôle 5 de `economy_accel_sim`), mais la marge est presque nulle. Un 3e multiplicateur permanent la ferait passer dessous.
  3. **earnRate** : le Lead **doit** mettre le pass et la radio dans R_ref (pire rapport 0,53). Sans eux, le rapport monte à **1,16**, et la garde déclencherait de fausses alertes contre les acheteurs.
  4. Les primes, calculées en minutes de R_ref, doublent aussi. La part des primes et `BonusCap` ne bougent pas.
- **Le pass se cumule avec** : la radio, l'affiche, la Fête et les boosts (multiplication). Il ne compte pas dans `MaxMultiplier` (5), qui ne vise que les boosts gagnés.

---

## 11. Plan de reconstruction de l'ordre figé (pour le Lead)

**Pourquoi refaire l'ordre au lieu de l'allonger** : DEC-100 le demande (« L'ordre figé de la collection est refait avant le lancement »), et aucun joueur réel n'a de collection (`Features.Chests` éteint sur le jeu publié). L'instantané de `tests/unit/CatalogOrder.spec.luau` est remplacé **une seule fois**. Ensuite, la règle « ajout à la fin seulement » reprend.

### 11.1 Nouvel ordre (127 places) et correspondance

**Ordre réel du Lead (commit `a266955`, branche de travail, à faire foi)** : la radio garde son **rang 69** (récompense de progression, hors coffres) ; un objet provisoire `EpicPlaceholdV7` tient sa place d'Épique au **rang 123**, ajouté à la fin. **L'économie confirme** : `EpicPlaceholdV7` devient **`SpyglassBrass`** (longue-vue en laiton, Épique, Décor, `SmallDecor`, capacité « Vigie », §20.2), **au même rang 123** (aucun profil réel n'a le provisoire : drapeau éteint). Le tableau ci-dessous est la version du 2026-12-09 avant DEC-107 C ; les rangs à partir de 120 (Limited de coffre, secrets) sont à réaligner sur l'ordre réel du Lead, toujours par ajout à la fin.

Ordre : Commun, Rare, Épique, Légendaire, Mythique, Divine. Dans chaque rareté, les objets gardés gardent leur ordre d'avant, puis viennent les nouveaux. Ensuite : les Limited d'événement, les 5 Limited de coffre (DEC-106), puis les objets secrets. « Anc. » = place dans l'ordre v6 (113 places).

| Nouv. | Identifiant | Anc. | Nouv. | Identifiant | Anc. | Nouv. | Identifiant | Anc. |
|---|---|---|---|---|---|---|---|---|
| 1 | `PalPtarmigan` | 1 | 42 | `SnowmanFamily` | 53 | 83 | `GadgetSkyLantern` | 86 |
| 2 | `PalStoat` | 2 | 43 | `BigFirWool` | 54 | 84 | `HornGold` | 87 |
| 3 | `BenchCastIron` | 3 | 44 | `SignCarvedWood` | nouveau | 85 | `LauncherGold` | 88 |
| 4 | `LampCrown` | 4 | 45 | `AuraFrost` | nouveau | 86 | `Groomer70s` | nouveau |
| 5 | `PathLightLantern` | 5 | 46 | `PotionSpeed` | nouveau | 87 | `AuraPolarStar` | nouveau |
| 6 | `LightsGolden` | 6 | 47 | `PalOwlSnowy` | 55 | 88 | `SnowmobChrome` | nouveau |
| 7 | `DeckchairPlaid` | 7 | 48 | `PalOwlLantern` | 56 | 89 | `ImpactAvalanche` | nouveau |
| 8 | `ParasolStripe` | 8 | 49 | `RideBoardPine` | 57 | 90 | `RideSledTrain` | nouveau |
| 9 | `FlagGold` | 9 | 50 | `RideBoardCarved` | 58 | 91 | `GearGrapple` | nouveau |
| 10 | `ArchLantern` | 10 | 51 | `SprayIce` | 63 | 92 | `SnowCannonGold` | nouveau |
| 11 | `SkiRackPainted` | 11 | 52 | `SprayStars` | 64 | 93 | `PalChamoisEmber` | 89 |
| 12 | `FirRibbon` | 12 | 53 | `EmoteCocoa` | 65 | 94 | `RideDogSled` | 90 |
| 13 | `RentalShutRed` | 13 | 54 | `EmoteSnowman` | 66 | 95 | `Montgolfiere` | 91 |
| 14 | `CafeAwnStripe` | 14 | 55 | `GadgetCamera` | 67 | 96 | `BrazierSummit` | 92 |
| 15 | `RestoChalet` | 15 | 56 | `GadgetCowbell` | 68 | 97 | `ForgeEmber` | 93 |
| 16 | `InnGoldSign` | 16 | 57 | `LauncherPine` | 69 | 98 | `SnowWheel` | 94 |
| 17 | `StickerPeak` | 21 | 58 | `IglooLantern` | 70 | 99 | `LandEmber` | 97 |
| 18 | `StickerGroomer` | 22 | 59 | `IglooForged` | 71 | 100 | `GadgetTorch` | 98 |
| 19 | `StickerCocoa` | 23 | 60 | `BigFirLantern` | 72 | 101 | `GadgetCompass` | 99 |
| 20 | `StickerHeart` | 24 | 61 | `ChairWoodRetro` | nouveau | 102 | `LauncherEmber` | 100 |
| 21 | `EmoteWave` | 25 | 62 | `ChairRed` | nouveau | 103 | `GroomerGold` | nouveau |
| 22 | `EmoteThumb` | 26 | 63 | `TBarFresco` | nouveau | 104 | `AuraBlizzard` | nouveau |
| 23 | `EmoteRubHands` | 27 | 64 | `AuraFlurry` | nouveau | 105 | `FrameEmberIce` | nouveau |
| 24 | `TitleSunday` | 28 | 65 | `AuraHearth` | nouveau | 106 | `ImpactIceStatue` | nouveau |
| 25 | `TitleMarmot` | 29 | 66 | `SnowmobFlames` | nouveau | 107 | `GearParaglider` | nouveau |
| 26 | `TitleCocoa` | 30 | 67 | `SkisAuroraPaint` | nouveau | 108 | `PalAuroraSpirit` | 101 |
| 27 | `ImpactPof` | nouveau | 68 | `ImpactSnowman` | nouveau | 109 | `SnowmobileAurora` | 102 |
| 28 | `PotionLuckCocoa` | nouveau | 69 | `RadioVintage` | nouveau | 110 | `AuroraSpire` | 103 |
| 29 | `PalMarmot` | 31 | 70 | `PosterAdvert` | nouveau | 111 | `GadgetAuroraWand` | 105 |
| 30 | `PalMarmotBeanie` | 32 | 71 | `GearPogo` | nouveau | 112 | `LauncherAurora` | 106 |
| 31 | `RideSledWood` | 33 | 72 | `PalFoxGold` | 73 | 113 | `SkyAurora` | nouveau |
| 32 | `RideSledRed` | 34 | 73 | `SkisGoldLeaf` | 74 | 114 | `FrameAurora` | nouveau |
| 33 | `TrailFlakes` | 44 | 74 | `SkisIvoryGold` | 75 | 115 | `GearAuroraBoard` | nouveau |
| 34 | `TrailBlueMist` | 45 | 75 | `StatueChamois` | 76 | 116 | `LtdNoelLauncher` | 107 |
| 35 | `TrailStars` | 46 | 76 | `ClockAutomaton` | 77 | 117 | `LtdNoelSleigh` | 108 |
| 36 | `DanceChamois` | 47 | 77 | `FirGoldStar` | 78 | 118 | `LtdCarnivalFloat` | 110 |
| 37 | `DanceWaltz` | 48 | 78 | `Carousel` | 79 | 119 | `LtdFrameEclipse` | nouveau |
| 38 | `DanceJig` | 49 | 79 | `FireGolden` | 82 | 120 | `LtdCometIce` | nouveau |
| 39 | `GadgetThermos` | 50 | 80 | `FireGoldComet` | 83 | 121 | `LtdGroomerCrystal` | nouveau |
| 40 | `GadgetShovel` | 51 | 81 | `EmoteGoldRain` | 84 | 122 | `LtdChairRoyal` | nouveau |
| 41 | `SnowmanSkier` | 52 | 82 | `TitleKeeper` | 85 | 123 | `LtdBoardShootingStar` | nouveau |
|  |  |  |  |  |  | 124 | `LtdSkyStars` | nouveau |
|  |  |  |  |  |  | 125 | `SecretLantern` | 111 |
|  |  |  |  |  |  | 126 | `SecretSnowGlobe` | 112 |
|  |  |  |  |  |  | 127 | `SecretIceKey` | 113 |

**Retirés (23)** : 17 `PinFlake`, 18 `PinChamois`, 19 `PinChairlift`, 20 `PinEdelweiss`, 35 `BeaniePompom`, 36 `BeanieNordic`, 37 `BeanieEarflap`, 38 `ScarfStripe`, 39 `ScarfTartan`, 40 `MittensKnit`, 41 `MittensLeather`, 42 `GogglesRetro`, 43 `GogglesAmber`, 59 `HatFur`, 60 `PackGuide`, 61 `PackSnowshoe`, 62 `PackIceAxe`, 80 `CoatLoden`, 81 `HatTyrol`, 95 `CrownRockCrystal`, 96 `BootsEmber`, 104 `CapeAurora`, 109 `LtdCarnivalMask`.

### 11.2 Migration des sauvegardes (profils `_DEV` et de test seulement)
Une fonction pure `CatalogRemap.V6ToV7(oldIndex) -> newIndex?` (table générée depuis §11.1 ; `nil` = retiré). Elle s'applique à :
- **`collection.b`** (bits possédés), **`st`** (étoiles), **`fr`** (givré) : relire avec l'ancien ordre, réécrire avec le nouveau ;
- **`dm`** (place sur 12 bits + numéro de série) : remapper la place ;
- **`bg`** (sac) et **`eq`** (équipement) : remapper. Un objet retiré est vidé. Le sac passe à 6 places.
- **`dk`** (v21/v22, décors posés : bits 3 à 17 = place dans l'ordre, 0 = base sans coffre) : remapper l'objet. Un objet retiré devient **0** (la base reste, l'emplacement n'est jamais vidé).
- Liste `o` (identifiants hors de l'ordre) : inchangée.

**Objet retiré déjà possédé** : il est converti en éclats. Aucun joueur réel n'est concerné.
- Exemplaire possédé : le **coût de l'atelier** de sa rareté (Commun 20, Rare 100, Épique 240, Légendaire 600, Mythique 1 600, Divine 4 000). Le joueur peut ainsi fabriquer un objet de la même rareté.
- Étoiles : rien de plus, car leurs éclats ont déjà été donnés au doublon.
- Givré : +1 doublon de sa rareté en éclats.
- Diamant : +1 000 éclats, comme un diamant déjà possédé. Le numéro de série est retiré.
- Masque du carnaval (Limited) : aucun profil ne peut l'avoir, car aucun carnaval n'a eu lieu. S'il est trouvé, il est retiré, sans éclats (Limited sans valeur en éclats), avec une anomalie `removedLimited`.
- Chaque conversion est notée dans le journal d'anomalies (`catalogV7`), une fois par profil.

**Version de schéma** : monter d'une version (v22 → v23, ou la suivante libre chez le Lead) et sauvegarder la longueur d'ordre 127. Comme au point M2 de DEC-097 point 29, on refuse de charger un profil dont l'ordre est plus long que celui du serveur. La migration ne s'applique qu'aux profils de version < v23.

### 11.3 Specs et modules à mettre à jour (Lead, sauf mention)
- `Config/Catalog.luau` : ITEMS, SECRETS, ORDER v7 (§11.1), retrait de la catégorie `Outfit`.
- `Types/Chest` :
  - nouvelles catégories : `Impact`, `Skin`, `Aura`, `Frame`, `RideSkin`, `Potion`, `Gear`, `Equipment` ;
  - emplacements d'équipement `Aura`, `Frame`, `Impact` (retirer `Head`, `Neck`, `Hands`, `Face`, `Back`, `Body`, `Feet`) ;
  - `UseKind` `Consumable` ; type d'emplacement de décor `SnowCannon` ;
  - cibles d'habillage : `Chairlift`, `TBar`, `Groomer`, `PisteSigns`, `Snowmobile`, `Skis`.
- `Config/ItemCapabilities`, `CapabilityRules` et sa spec :
  - nouvelles capacités : `DuoRide`, `LiftPriority`, `ClientSpend`, `Convoy`, `PogoJump`, `Grapple`, `Paraglide`, `Flight`, `AuroraBiome`, `RenownBeacon`, `GoldBeams`, `SnowWear` ;
  - potions : `VariantLuck`, `SpeedBoost`, `Affluence` ;
  - `CapabilityRules.spec` refuse les mots d'argent : il faut **une exception explicite pour `ClientSpend` et `Affluence`** (DEC-101).
- `CollectionSave` :
  - `BagSize` lit `BagSlot` aussi dans les `perks` (train) et le pass ; `BagSlotsMax` passe à 6 ;
  - le tirage du givré est sauté pour les potions ;
  - nouveaux champs `au`, `pc`, `pa`, `tp`.
- Tests : `CatalogOrder.spec` (nouvel instantané de 127 places), `CollectionV6.spec` (devient v7 : 28/18/25/21/15/8, Limited 4), `CollectionSave.spec`, `CollectionNames.spec`, `SaveV8.spec` et `SaveV21.spec` (pire cas avec 122 places, sac de 6, `dk` +20 emplacements, nouveaux champs : ≈ +150 octets), `LiveChecks.Catalog`, `CapabilityRules.spec`.
- `Config/EconomyShop` (valeurs de l'économie) : §13.
- ui-ux : `UI/Strings` (noms, répliques des pourboires écrites par narrative-designer, textes de l'aurore et des potions), roue des cadres et des auras.
- Art : planche 197 (cadres) à refaire (braise et glace, aurore, éclipse) ; planches 191 à 194 et 198 validées.

---

## 12. Garde-fous
- Les chances affichées sont exactement celles du tirage, aurore, chocolat et boule compris, avec un total de 100 %. Le serveur tire **avant** l'animation.
- Aucun coffre n'est vendu en Robux (DEC-101, inchangé). Aucune issue « rien ».
- Le client envoie des intentions seulement : utiliser une potion, lancer l'aurore, toucher un visiteur. Le serveur calcule chaque montant.
- Toute recette en plus (radio, pass, affiche) passe par la recette « Customer » et entre dans R_ref ou dans le boost actif de la garde earnRate.

---

## 13. Valeurs pour la Config (à reporter par le Lead après accord du créateur)

| Valeur | Proposée | Où |
|---|---|---|
| `ItemsPerRarity` | Common 28, Rare 18, Epic 25, Legendary 21, Mythic 15, Divine 8, Limited 4 | `EconomyShop` |
| Vitrine | 2 Common, 1 Rare, 1 Epic, offre Legendary -25 % chaque jour, offre Mythic -25 % chaque jour (`MythicOfferWeekdays` retiré) | `EconomyShop.Shop` |
| Cadeau du jour | jour 5 : `Glow` (au lieu d'`Alpine`) ; jour 7 : `Glow` (inchangé) | `EconomyShop` / `EconomyProgression.Daily` |
| Aurore | `AuroraMinutes = 10`, `AuroraRechargeMinutes = 240`, `AuroraServerCalmMinutes = 20`, `AuroraFrostMult = 2`, `AuroraDiamondMult = 2` | `EconomyShop.Surprises` |
| Chance de variantes | `CocoaPct = 25`, `CocoaMinutes = 10`, `CocoaMaxCups = 2`, `VariantLuckCap = 2.25` | idem |
| Potions | `PotionStackMax = 10` ; thermos `SpeedPct = 10`, `Minutes = 10`, cumul 30 min ; affiche `AffluencePct = 20`, `Minutes = 15`, cumul 30 min | `ItemCapabilities` |
| Radio | `Radio.ClientPct = 10` (facteur sur **toute** recette « Customer », VIP du sommet et nuit d'hôtel comprises, m3 ; dans R_ref) ; **`Radio.GrantTier = 2` confirmé** (don à tous, DEC-107 C) ; hors coffres, vitrine et atelier | `EconomyShop.Radio` |
| Remplaçant de la radio dans les coffres | `EpicPlaceholdV7` → **`SpyglassBrass`** (rang 123, Épique, Décor, `SmallDecor`) ; capacité `LegendSpotter` (« Vigie » : étoile 60 s sur le visiteur légendaire qui arrive dans sa vallée) à la place de `MeetPoint` ; aucun argent | `Catalog`, `ItemCapabilities` ; Art (modèle), ui-ux (nom) |
| Chocolat de chance | **jamais en vitrine ni à l'atelier** (pool de la vitrine et de l'atelier sans `PotionLuckCocoa`) ; aucune chance dans un produit Robux | `EconomyShop.Shop` / atelier |
| Pourboire | `TipRefSeconds = 4`, `TipVisitorCooldown = 300`, `TipPerWindow = 12`, `TipWindowSeconds = 3600`, `TipPerMinute = 6`, `TipMinCents = 10`, raison `"Tip"` comptée en prime | `Economy` / `EconomyRules.CountsAsBonus` |
| Canon | `SnowCannonWearPct = 40`, `WearCutMaxPct = 60` | `Economy.Snow` |
| Sac | `BagSlotsMax = 6` (4 + pass + train) | `CollectionSave` |
| Pass « Plus de place » | sac +1, décor +20 emplacements, 2 garages | `Config/Monetization` (U6, quand le créateur le commandera) |
| 2e dameuse (§9.1) | `SecondGroomer = { SpeedFactor = 0.80, SameUpgrades = true, FlatPct = 0, Driver = "Lina" }` ; arrêt des remontées = tant qu'**une** dameuse est dehors (règle actuelle) ; **R_ref inchangé** | `Economy.Groomer` (forme : Lead) ; `MaxPerValley` 1 → 2 seulement avec le pass |
| Ordre figé | 127 places (§11.1), `SchemaMaxCosmetics` 256 inchangé | `Catalog` |
| Limited de coffre (§3.7) | `ChestLimitedOneIn = { Pine = 50000, Alpine = 25000, Summit = 12000, Glow = 6000 }` (**par objet**, un seul tirage uniforme, lignes disjointes) ; **aucun stock, aucun robinet, aucune relecture de stock** (`ChestLimitedStock`, `ChestLimitedReleaseDays`, `ChestLimitedStockRefreshSeconds` **retirés**) ; numéro sans maximum, 24 bits ; compteur commun `MET_Serials` (clé par objet, comme `SerialService`) | `EconomyShop` ; `Deployment.SerialStoreName` |
| Ciel étoilé (§4.1) | `SkyStarsMinutes = 10`, `SkyStarsRechargeMinutes = 480`, `SkyStarsFrostMult = 2`, `SkyStarsDiamondMult = 2` (même source que l'aurore), `SkyStarsSecretMult = 2`, `SkyStarsPerPlayer = 3` (1 coffre `Summit` chacune), `SkyStarsWeeklySkies = 1` (sauvegardé) ; biome unique par serveur, calme 20 min partagé avec l'aurore, ciel prioritaire | `EconomyShop.Surprises` |
| Noël (§3.8) | `ChristmasGift = { Legendary = 2, LegPlusChest = 1, EventLimited = 1 }` (Limited d'événement, jamais du stock numéroté) | futur bloc `Events.Christmas` |
| Lina (§9.1) | `SecondGroomer.SpeedFactor = 0.80`, `PlayerSlopes = 1`, **`PlayerChains = true`** (validé : le joueur qui finit sa piste avant Lina prend la suivante non commencée ; une piste n'est jamais damée deux fois), `LinaAlone = true` (bouton « Lina dame tout ») | `Economy.Groomer` |
| Pack « Pionnier » (§17) | `Pack = { RefMinutes = 20, MinCents = 50_000, BoostMult = 2, BoostPlayMinutes = 30, PassCompMinutes = 30, Thermos = 3, OfferFrom = "CARNET", WindowHours = 24 }` ; référence = R_ref **sans** pass ×2, VIP, soirs, potions ni boosts, divisée par `CAP_MARGIN` (1,5) ; raison réservée **`"Pack"`** (payeur réservé : ni largeCredit, ni earnRate, ni prime, hors du revenu de référence du cadeau du jour) ; le ×2 du pack entre dans le **groupe des temporaires** (le plus fort s'applique, les autres attendent) ; pass ×2 : 30 min de base en €, et minutes restantes en € au prorata si le pass est acheté pendant le ×2 | futur `Config/Monetization` (forme : Lead) |
| Budget des multiplicateurs (§18) | `PermanentBudget = 2.20` (pass ×2 × radio × VIP, VIP = 1) ; `TempGroup = { Party, PackBoost, EarnedBoost }` → `max(...) ≤ MaxMultiplier (5)` ; `TempSpendCap = 1.44` (affiche × soir) ; `SpendRules.Factor ≤ 2` inchangé | `EconomyProgression` / `EconomyRules` |
| Hors ligne (§19) | `Offline.FullRateSeconds = 7200` (taux 15 % + 5 % par poste, ≤ 25 %), `Offline.NightRateDivisor = 5` au-delà ; `Offline.MaxSeconds` = 2 h + **Veilleur de nuit** (6 niveaux : paliers 2, 3, 4, 5, 6, 7 ; +30, +30, +60, +60, +60, +60 min ; prix 9 500 €, 77 000 €, 611 000 €, 4,57 M€, 30,3 M€, 182 M€) + grand chalet 30 min + chalets 2 et 3 (15 min chacun) = **8 h** ; `Tiers[p].offlineCreditCapCents` = `{ 0, 448000, 5590000, 90800000, 1.12e9, 7.3e9, 6.49e10, 6.71e11, 1.26e13, 5.73e13, 3.12e14 }` (× facteurs permanents du joueur) ; **rien avant le carnet** | `EconomyAlpha.Offline`, `EconomyRenown.Tiers` (généré par `economy_curve_b_sim.py --write`) |
| Cadeau du jour (m4, §20.4) | revenu de référence **sans aucun facteur temporaire** (Fête, boosts, ×2 du pack, affiche, soir) : chaque recette « Customer » de la fenêtre est divisée par le facteur temporaire actif à son crédit | `DailyGiftService` (Lead) |

Contrôle Config ↔ simulation : `py -3 -I -X utf8 tools/validation/economy_chest_v7_sim.py --config` exige que `Config/Catalog.Order` soit l'ordre v7. Aujourd'hui : « ÉCHEC K » attendu, l'ordre v6 est en place. Le contrôle K1 de `economy_shop_v2_sim.py` lit encore les valeurs v3 de 96 objets, alors que la Config est en v6. Il échoue déjà avant ce lot (4 écarts : `ItemsPerRarity`, pages d'album, quêtes de la semaine Moyenne et Difficile). Il passera dans le contrôle K du simulateur v7 quand la Config v7 sera écrite.

---

## 14. Critères d'acceptation (testables)
- [ ] `Config/Catalog` compte 28/18/25/21/15/8 objets de coffre, 4 Limited d'événement et 5 Limited de coffre. `Catalog.Order` est exactement l'ordre du §11.1, et `economy_chest_v7_sim.py --config` passe.
- [ ] Un profil v6 de test avec les 113 objets, des étoiles, des givrés, 2 diamants, un sac plein et des décors posés (`dk`) est migré. Chaque objet gardé conserve sa possession, ses étoiles, son givré, son diamant et son numéro. Chaque objet retiré donne les éclats du §11.2. Aucun `dk` ne pointe vers un objet retiré.
- [ ] 100 000 ouvertures en Studio (graine fixe) :
  - sans bonus : givré 2 % ± 0,2 ;
  - sous l'aurore : 4 % ± 0,3 ;
  - aurore et 2 tasses : 4,5 % ± 0,3 ;
  - diamant au plafond : 1 sur 444 des Légendaires ou mieux (± 15 %) ;
  - jamais plus de ×2,25.
- [ ] Deux propriétaires d'aurore sur un serveur : la 2e aurore est refusée pendant l'aurore et pendant les 20 min qui suivent, et sa charge est gardée.
- [ ] Chocolat : une 3e tasse est refusée sans être consommée ; les minuteurs survivent à une reconnexion (`pa`).
- [ ] Potions : un doublon ajoute une charge jusqu'à 10, puis donne les éclats ; il n'y a jamais d'étoile, de givré ni de diamant sur une potion.
- [ ] Radio : avec la radio, la recette d'un client vaut ×1,10 (± 1 centime). Le taux d'arrivée ne change pas, et R_ref compte la radio.
- [ ] Affiche : ×1,20 sur la recette « Customer » pendant 15 min, 30 min au plus en cumul ; earnRate ne se déclenche pas.
- [ ] Pourboires :
  - en Play, 1 h de tirs sur la file de sa station donne 12 pourboires au plus, 6 au plus dans une même minute, 1 au plus par visiteur toutes les 5 min ;
  - après une reconnexion, le compteur de la fenêtre est conservé ;
  - les visiteurs d'un autre joueur ne paient jamais.
- [ ] Vitrine : sur 400 jours simulés en Studio, chaque objet Commun à Mythique revient en 25 jours au plus ; aucune Divine ni Limited n'y apparaît.
- [ ] Gears, thermos, train de luges et planche volante sont refusés pendant une course. La vitesse hors course mesurée ne dépasse jamais +50 %. La planche ne monte jamais à plus de 150 studs au-dessus du sol.
- [ ] Sauvegarde : le pire cas mesuré par `SaveV8.spec` et `SaveV21.spec`, avec 127 places, un sac de 6, 200 emplacements de décor et les champs `au`, `pc`, `pa` et `tp`, reste ≤ 24 576 octets.
- [ ] Limited de coffre : en Studio (compteur `_DEV`), 4 tirages forcés donnent les n° 1, 2, 3, 4 (aucun maximum, aucun refus de stock) ; un joueur qui possède l'objet ne le voit plus dans la liste ; aucune variante, aucun éclat ; DataStore coupé : tirage normal.
- [ ] « 1 sur N par objet » : 1 000 000 de tirages forcés en Studio (graine fixe, chances de l'aurore ×100 pour le test) : chaque Limited sort à 1/N ± 4 écarts-types ; la somme des chances affichées vaut 100 %.
- [ ] Radio : un profil neuf la reçoit au passage du palier 2, une seule fois (reconnexion comprise) ; elle n'apparaît dans aucun coffre, ni en vitrine, ni à l'atelier ; `SpyglassBrass` apparaît à sa place dans les chances Épiques.
- [ ] Chocolat : sur 400 jours simulés, la vitrine ne propose jamais `PotionLuckCocoa` ; l'atelier ne le fabrique pas.
- [ ] Pack (§17.5) et hors ligne (§19.5) : critères de leurs sections.
- [ ] Ciel étoilé : un ciel est refusé pendant une aurore et pendant les 20 min de calme (charge gardée) ; un joueur attrape 3 étoiles au plus par ciel, et le 2e ciel de la semaine ne lui donne aucune étoile (après reconnexion compris).
- [ ] Lina : « Lina dame tout » dame toutes les pistes sans le joueur ; le joueur peut reprendre la main ; sans le pass, le bouton n'existe pas.
- [ ] Lina, enchaînement : 5 pistes ; le joueur finit sa piste avant Lina et prend la suivante non commencée ; aucune piste n'est damée deux fois ; arrêt des remontées mesuré ≤ celui de la règle « 1 piste sans enchaîner ».

---

## 15. Questions pour le créateur

Réponses du 2026-12-09 17:31 UTC (`docs/Decisions.md`, « COFFRES_V7 : réponses du créateur ») : radio validée (Épique, +10 %) ; 2e garage = rangement **et** 2e dameuse qui rapporte (§9.1) ; cadre « éclipse » gagné au carnaval. 17:43 UTC : Lina sort avec le joueur ou seule. DEC-106 (17:50, 18:10, correction de 18:18 UTC) : Noël confirmé (Limited de Noël non numéroté) ; Lina, 1 piste + enchaînement ; 1 sur N **par objet** ; **pas de stock** ; ciel étoilé validé ; montre de Steve : bonus pendant la durée normale du moment. DEC-107 : radio en progression (C), hors ligne 2 h → 8 h (J), pack « Pionnier » validé.

Nouvelles questions :
1. **Pack, moment de l'offre** : l'offre apparaît au **carnet** (fin du Réveil, ≈ 12 min 41) et ses 7 jours (DEC-135) partent de là ? Un achat pendant le Réveil donnerait 500 € = 67 % des plaques du Réveil d'un coup (§17.2). Recommandation : **oui**.
2. **Pack, propriétaires du pass ×2** : les 30 min de ×2 deviennent **30 min de recette de base en €** (versées avec les 20 min : 50 min d'un coup) ? Recommandation : **oui** (même valeur que pour un non-propriétaire, jamais ×4).
3. **Hors ligne** : au-delà de 2 h, le taux est **divisé par 5** (« heures de nuit » : 8 h paient 48 min de recette au lieu de 30 aujourd'hui), et le crédit est plafonné à **25 % des recettes du palier** ? Sans la division, le joueur d'1 h par jour tirerait 67 % de ses gains du hors ligne (§19.3). Recommandation : **oui**.
4. **Hors ligne, chemin vers 8 h** : une ligne « Veilleur de nuit » de 6 niveaux (paliers 2 à 7), plus le grand chalet et les chalets 2 et 3 (§19.2) ? Recommandation : **oui**.
5. **Prestige** : avec la radio au palier 2, l'acheteur du pass ×2 qui a aussi Lina finit le contenu en **12 h 39** (pass seul : 13 h 22). L'échéance de DEC-107 D (« ≈ 13 h ») devient **12 h 30**. On la note ?
6. **Montre à gousset de Steve** : place à réserver après les rangs du Lead (123 = longue-vue) ; à simuler quand elle sera commandée.

À signaler en plus, sans question :
- la pyramide de DEC-096 n'est plus tenue (Rare 18 < Épique 25), mais le prestige par objet tient ;
- un objet Divine précis est aussi facile à obtenir qu'un Mythique précis pour le régulier, comme en v6 ;
- le pass ×2 divise par 2 la durée du contenu (§10) ;
- les impacts Épique, Légendaire et Mythique n'ont pas de capacité, alors que le point 20 en demande dès Épique : on applique le choix plus récent du créateur (« purement visuels ») ;
- **sans stock**, la rareté d'un Limited de coffre repose seulement sur la chance : ≈ 20 000 exemplaires d'un objet par an à 20 000 joueurs par mois (§3.7) ;
- **le budget des multiplicateurs permanents est plein** (×2,20) : un effet d'argent du VIP, ou tout autre facteur permanent, demanderait de repousser le prestige et de refaire la marge 2^53 (§18).

---

## 16. Simulation (exécutée localement le 2026-12-09)
- `py -3 -I -X utf8 tools/validation/economy_chest_v7_sim.py` → **« Résultat : TOUS LES CONTRÔLES PASSENT (28/28) »** (≈ 60 s, graines fixes). Il réutilise `economy_shop_v2_sim`, `economy_chest_v6_sim` et `economy_accel_sim` sans les modifier, et lit `Config/Catalog.luau` en lecture seule.
  - Contrôles : W0 (Config v6 lue), W1 et W1b (nombres, prestige), W2 et W2b (ordre, bits), W3 (chances), W4 et W4b (vitrine), W5 (collection achetée), W6 à W6c (profils), W7 (surprises), W8 à W8d (aurore, chocolat), W9 et W9b (radio), W10 à W10e (pourboires, affiche, thermos), W11 à W11c (pass ×2), W12 (« Plus de place »).
- `py -3 -I -X utf8 tools/validation/economy_groomer2_sim.py` → **« Résultat : TOUS LES CONTRÔLES PASSENT (8/8) »** (2e dameuse et Lina, §9.1 : D1 à D1e gain et cas de Lina, D2 rythme, D3 2^53, D4 earnRate).
- `py -3 -I -X utf8 tools/validation/economy_limited_sim.py` → **« Résultat : TOUS LES CONTRÔLES PASSENT (8/8) »** (L1 rareté, L2 stock, L3 ciel étoilé, L4 Noël ; ≈ 15 s). Le simulateur v7 compte maintenant 127 places (W2). Il réutilise `economy_groomer_sim`, `economy_chest_v7_sim` et `economy_accel_sim` sans les modifier. Hypothèse à mesurer en Play (`GroomerRules.LossMeter`) : 50 % de la recette perdue pendant l'arrêt des remontées.
- `py -3 -I -X utf8 tools/validation/economy_chest_v7_sim.py --config` → « ÉCHEC K » (attendu tant que la Config est en v6), 28/29.
- **Lot du 2026-12-09 soir (DEC-106 correction 18:18, DEC-107 C et J, pack)** :
  - `economy_robux_shop_sim.py` (nouveau) → **« Résultat : TOUS LES CONTRÔLES PASSENT (25/25) »** (R1 à R4 radio et chocolat, P1 à P8 pack, B1 à B6 budget, H1 à H5 hors ligne, Q1 m4 ; ≈ 10 s) ;
  - `economy_limited_sim.py` → 8/8 avant ; **10/10 après** (stock et robinet retirés ; L2 numéro sur 24 bits ; L5 et L5b « 1 sur N par objet ») ;
  - `economy_groomer2_sim.py` → 8/8 avant ; **9/9 après** (D1f : règle validée « 1 piste + enchaînement ») ;
  - avant et après, inchangés : `economy_accel_sim.py`, `economy_chest_v7_sim.py` (28/28), `economy_evenings_sim.py` (11/11), `economy_earnrate_guard_check.py`, et tous les autres `economy*.py` (§16, liste du rapport).
  - **Contrôle écrit pendant la simulation, en le disant** : H3 demandait d'abord « au plus 35 % des gains du hors ligne pour 1 h par jour ». Les règles **déjà validées** (2 h à 25 %) donnent elles-mêmes 36 %. H3 compare donc à ces règles (moins de 50 %, au plus +10 points). Essai écarté pendant la simulation : plafond de 50 % du palier (une nuit avançait de 74 % du palier 1, contrôle H1).
- Avant et après ce lot (Config inchangée) :
  - `economy_accel_sim.py` : « TOUS LES CONTRÔLES PASSENT » ;
  - `economy_chest_v6_sim.py` : 24/24 ;
  - `economy_earnrate_guard_check.py` : « TOUS LES CONTRÔLES PASSENT » ;
  - `economy_shop_v2_sim.py` : 56/57, échec K1 **antérieur à ce lot** (§13).
- Hypothèses à confirmer en Play ou par les mesures :
  - 63 coffres de l'aurore achetés par semaine pour le très actif ;
  - un joueur qui garde tous ses coffres pour l'aurore (pire cas) ;
  - la file de 20 visiteurs et la cadence de 40 boules par minute ;
  - l'effet du canon à neige (non simulé) ;
  - le modèle du pass ×2, qui ne compte pas le Réveil scénarisé.

---

## 17. Pack « Pionnier » (DEC-107, 18:26 UTC ; précisions du Studio, 19:28 et 19:35)

Simulateur : `tools/validation/economy_robux_shop_sim.py`, section P (contrôles P1 à P8). Joueur central, radio au palier 2, catalogue de la courbe B ; fin du contenu sans pack : **26 h 37**.

### 17.1 Contenu et règles (proposé, sur la base validée)

| Élément | Valeur | Règle |
|---|---|---|
| Prix | 99 Robux (validé) | lu avec `GetProductInfo`, jamais écrit en dur |
| Argent | **20 min de recette de base**, au moins **500 €** | base = R_ref **sans** pass ×2, VIP, soirs, potions, boosts ni ×2 du pack, divisée par `CAP_MARGIN` (1,5) ; la radio et les quartiers (gagnés) comptent. Un propriétaire du pass ×2 reçoit **20 min, jamais 40** |
| ×2 argent | **30 min de jeu en ligne** | entre dans le **groupe des temporaires** (Fête, boost gagné, ×2 du pack) : seul le plus fort s'applique, les autres **attendent** (règle de DEC-093 §3) ; le minuteur ne tourne qu'en ligne ; compté comme **boost actif** par earnRate |
| Thermos | 3 charges | vitesse de déplacement seulement (+10 % à pied et à ski) : **aucun effet d'argent** (contrôle P8) |
| Motoneige « Pionnier », enseigne dorée | exclusives **pour toujours** | jamais en coffre, pass de saison ni événement ; hors de l'ordre figé (liste `o`), aucun effet d'argent |
| Offre | **à partir du carnet** (fin du Réveil, ≈ 12 min 41), puis 7 jours réels (DEC-135, `os.time` du serveur) | si un achat arrive avant (boutique ouverte tôt), l'argent et le ×2 **attendent le carnet** : « Steve te remet ta prime à la fin de la visite » |
| Crédit | raison réservée **`"Pack"`** | payeur réservé (comme `"Offline"`) : ni largeCredit, ni earnRate, ni prime (hors `BonusCap`), jamais dans le revenu de référence du cadeau du jour |

**Pass ×2 et pack ne se multiplient jamais (contrôle P6).**
- Propriétaire du pass ×2 au moment de l'achat : les 30 min de ×2 deviennent **30 min de recette de base en €**, versées avec les 20 min (50 min d'un coup). Le pack vaut ainsi la même chose pour tous : 20 + 30 min de recette de base (contrôle P4).
- Pass ×2 acheté **pendant** le ×2 du pack : les minutes restantes deviennent autant de minutes de recette de base en €, au prorata (12 min restantes = 12 min de recette). Simulé : 29, 24, 12 et 1 min restantes → 29,0, 24,0, 12,0 et 1,0 min.

### 17.2 Simulation : moment de l'achat

| Achat (min de jeu) | Crédit | Ouvertures franchies d'un coup | Avance de τ | Palier le plus raccourci | Fin du contenu | Gain |
|---|---|---|---|---|---|---|
| 1 (immédiat, refusé) | 500 € (= 55 min) | 0 | 9 min | **67 % des plaques du Réveil achetées d'un coup** | 26 h 08 | 29 min |
| 1, 5 ou 15 (versé au carnet) | 7 253 € à 8 768 € | 0 | 11 min | palier 1 : 29 % de son temps (6,2 min) | 25 h 56 | 41 min |
| 30 | 36 380 € | 1 | 10 min | palier 2 : 35 % | 25 h 58 | 39 min |
| 60 | 550 000 € | 0 | 16,5 min | palier 3 : 36 % | 25 h 52 | 46 min |
| 120 | 4,72 M€ | 0 | 18 min | palier 4 : 44 % | 25 h 51 | 47 min |
| 240 | 64,9 M€ | 0 | 18 min | palier 5 : 65 % | 25 h 50 | 47 min |
| 600 | 13,7 Md€ | 0 | 22,5 min | palier 8 : 85 % | 25 h 48 | 49 min |
| 1 200 | 421 Md€ | 0 | 22,5 min | palier 10 : 89 % | 25 h 48 | 50 min |

- **Aucun palier sauté** (P1, P2) : le crédit fait franchir au plus **une** ouverture ; aucun palier n'est traversé en moins de 25 % de son temps ni en moins de 5 min. Le plus serré est le palier 1 (20 min, dont le Réveil), traversé en 6,2 min quand le pack arrive au carnet.
- **Alléchant mais borné** (P3) : le pack avance la fin du contenu de **39 à 50 min** (20 min d'argent + 30 min de ×2). Au début, c'est presque un palier en avance ; plus tard, environ 3 % du contenu.
- **Propriétaire du pass ×2** (P5) : 50 min de base d'un coup = 25 min de **sa** recette ; fin du contenu 13 h 22 → 12 h 59 à 13 h 14 ; jamais plus d'une ouverture franchie, aucun palier sous 56 % de son temps.
- **Minimum en €** : le plancher de 500 € ne joue qu'avant 4 min de jeu. Avec l'offre au carnet, 20 min de recette valent déjà ≈ 7 750 €. **Plancher gardé tel quel** (filet de sécurité) : aucun changement proposé.
- **Pourquoi l'offre au carnet** : achetés pendant le Réveil, les 500 € paient 67 % des 43 plaques d'un coup ; le tutoriel perd ses achats un par un et le test « ≥ 5 achats en 3 min » (DEC-107 I) n'a plus de sens.

### 17.3 Garde earnRate et budget
- ×2 du pack compté comme boost actif : pire rapport **0,52** du seuil. S'il était oublié : 0,72 (pas de faux positif, mais la marge baisse). Si pass et pack se multipliaient (interdit) et le pack était oublié : 0,57 (P7).
- Plus gros crédit du pack : 33,3 R_ref (propriétaire du pass), sous largeCredit (40 R_ref), mais la raison réservée `"Pack"` l'exclut de toute façon.
- Le ×2 du pack respecte le budget des temporaires (§18) : il ne s'ajoute jamais à la Fête ni à un boost gagné.

### 17.4 Ce qui reste hors simulation
- Le tirage des 30 min de ×2 suppose un joueur toujours en ligne ; le minuteur « en ligne seulement » le garantit.
- La mise en scène (Steve, pluie de pièces, confettis, motoneige, son) : ui-ux et Lead, aucun effet d'argent.

### 17.5 Critères d'acceptation (pack)
- [ ] Achat au carnet, puis reconnexion et changement de serveur : un seul crédit, égal à max(500 €, 20 × recette de base) ± 1 centime ; `PurchaseId` dans l'historique.
- [ ] Propriétaire du pass ×2 : crédit = 50 min de recette de base (jamais 40 + ×2) ; multiplicateur affiché et appliqué ×2, jamais ×4.
- [ ] Pass ×2 acheté après 18 min de ×2 du pack : crédit de 12 min de recette de base, ×2 du pack arrêté.
- [ ] Achat pendant le Réveil (forcé en Studio) : rien n'est crédité avant le carnet ; au carnet, l'argent et le ×2 arrivent.
- [ ] Boost gagné ×5 pendant le ×2 du pack : ×5 appliqué, le ×2 du pack attend et reprend à la fin, sans perdre de minutes.
- [ ] earnRate : 30 min de ×2 du pack à la recette maximale d'un profil `_DEV` ne déclenchent aucune alerte.
- [ ] Après 7 jours réels depuis le carnet, l'offre disparaît et ne revient jamais ; le pack ne s'achète jamais deux fois.

---

## 18. Budget des multiplicateurs (DEC-107, accepté)

Simulateur : section B (contrôles B1 à B6). La courbe B contient déjà les paliers, les quartiers et la beauté : le budget porte sur ce qui s'ajoute.

| Famille | Facteurs | Règle de cumul | Plafond |
|---|---|---|---|
| **Permanents** (dans R_ref) | pass ×2 (2), radio (1,10), VIP (**1**, aucun effet d'argent) | produit | **×2,20 : budget plein** |
| Recette récupérée (pas un facteur) | 2e dameuse avec Lina : ≤ +5,7 % | — | hors R_ref (§9.1) |
| **Temporaires, groupe** | Fête (2), ×2 du pack (2), boost gagné (3, 4 ou 5) | **le plus fort seulement**, les autres attendent | `MaxMultiplier` **×5** |
| **Temporaires, dépense** | affiche (1,20), soir (1,10 orangé, 1,20 violet) | produit | **×1,44** |
| Total temporaire | groupe × dépense | — | **×7,2** |

- **2^53** (B2) : avec ×2,20, le prix de 10 min de recette dépasse 2^53 à **59,00 h de contenu** (règle : ≥ 58 h). Un nouveau facteur permanent devrait rester sous ×1,54.
- **Échéance du prestige** (B3) : le plus gros acheteur (pass ×2, radio au palier 2, Lina) finit le contenu en **12 h 39** ; pass ×2 seul : 13 h 22. Le prestige doit sortir **avant 12 h 30 de jeu** d'un acheteur (DEC-107 D disait ≈ 13 h ; question §15.5).
- **earnRate** (B5) : au pire cumul (permanents dans R_ref, ×7,2 dans le boost actif, arbre, nuit, pointe, primes), **0,53** du seuil.
- **Borne du code** (B6) : `SpendRules.Factor` borne radio × affiche × soir à ×2 ; le réel vaut 1,10 × 1,44 = **1,584**.
- **Durées** : Fête 30 min par jour, boosts gagnés 30 min par jour, ×2 du pack 30 min une seule fois, affiche 30 min au plus par pose, soir 15 % du temps.
- **Règle pour la suite** : tout nouveau facteur d'argent (VIP, événement, pass de saison) se range dans une famille ; s'il est permanent, le budget est déjà plein : il faut d'abord repousser le prestige et refaire la marge 2^53.

---

## 19. Revenus hors ligne de 2 h à 8 h (DEC-107 J)

Simulateur : section H (contrôles H1 à H5).

### 19.1 Règles proposées
- **Taux** : 15 % + 5 % par poste embauché, 25 % au plus (DEC-029, DEC-066 : inchangé) pendant les **2 premières heures** ; **au-delà, le taux est divisé par 5** (« heures de nuit » : 3 à 5 %).
- **Référence** : recette de base sans aucun temporaire (règle QA m2 existante), avec les permanents (pass ×2, radio).
- **Plafond d'un crédit** : **25 % des recettes du palier en cours** (joueur central), multiplié par les facteurs permanents du joueur. Nouveau champ `Tiers[p].offlineCreditCapCents` (le plafond par minute `offlineRefCapCents` reste).
- **Rien avant le carnet** : le Réveil est un tutoriel de 12 min ; un joueur qui part pendant le Réveil le retrouve où il l'a laissé.
- Payeur réservé `"Offline"` inchangé (ni largeCredit, ni earnRate).

### 19.2 Chemin vers 8 h

| Palier | Source | Absence payée au plus | Prix |
|---|---|---|---|
| 0 et 1 | lancement | 2 h | — |
| 2 | Veilleur de nuit niv. 1 (+30 min) | 2 h 30 | 9 500 € |
| 3 | niv. 2 (+30 min) | 3 h | 77 000 € |
| 4 | niv. 3 (+1 h) | 4 h | 611 000 € |
| 5 | niv. 4 (+1 h) | 5 h | 4,57 M€ |
| 6 | niv. 5 (+1 h) | 6 h | 30,3 M€ |
| 7 | niv. 6 (+1 h) et grand chalet achevé (+30 min, existant) | 7 h 30 | 182 M€ |
| 8 | refuge de la forêt (+15 min, existant) | 7 h 45 | — |
| 9 | chalet du lac gelé (+15 min, existant) | **8 h** | — |

Le « Veilleur de nuit » est une ligne d'étapes : chaque niveau coûte **3 min de recette** au début de son palier (famille « étapes », 1,1 à 4 min). Le nom et l'objet (lanterne de Steve au guichet ?) sont à confirmer par narrative-designer et ui-ux.

### 19.3 Simulation

| Palier | Absence max | Minutes payées | Plafond (25 % du palier) | Absence payée avant le plafond (début / milieu / fin) | Avance max d'une nuit |
|---|---|---|---|---|---|
| 1 | 2 h | 30 | 4 480 € | 1,0 / 0,4 / 0,1 h | 10 min (49 % du palier) |
| 2 | 2 h 30 | 32 | 55 920 € | 1,2 / 0,6 / 0,2 h | 14 min (45 %) |
| 3 | 3 h | 33 | 908 444 € | 3,0 / 1,1 / 0,5 h | 25 min (41 %) |
| 4 | 4 h | 36 | 11,1 M€ | 4,0 / 1,7 / 0,7 h | 29 min (32 %) |
| 5 | 5 h | 39 | 73,0 M€ | 5,0 / 1,6 / 0,8 h | 32 min (36 %) |
| 6 | 6 h | 42 | 649 M€ | 6,0 / 2,8 / 1,1 h | 36 min (30 %) |
| 7 | 7 h 30 | 46 | 6,71 Md€ | 7,5 / 7,5 / 1,5 h | 41 min (23 %) |
| 8 | 7 h 45 | 47 | 125 Md€ | 7,8 / 7,8 / 6,0 h | 44 min (12 %) |
| 9 | 8 h | 48 | 573 Md€ | 8,0 / 8,0 / 7,9 h | 47 min (16 %) |
| 10 | 8 h | 48 | 3,11 Bn€ | 8,0 / 8,0 / 8,0 h | 49 min (10 %) |

- **Personne ne saute un palier en dormant** (H1) : une nuit fait franchir au plus une ouverture, et n'avance jamais de plus de 49 % d'un palier.
- **Les 8 h servent vraiment** (H2) : aux paliers 7 à 10, au milieu du palier, 7,5 h au moins sont payées avant le plafond. **Aux paliers 1 à 6, le plafond agit tôt** (paliers courts, recette qui monte vite) : les niveaux du Veilleur y servent surtout en début de palier. C'est le prix de la règle anti-saut ; l'écran de retour doit dire « coffre du veilleur plein » quand le plafond est atteint (ui-ux).
- **Jouer reste la source principale** (H3, D4) : part des gains venue du hors ligne.

| Temps de jeu par jour | Règles actuelles (2 h à 25 %) | Proposé (8 h) | Contenu fini en (actuel → proposé) |
|---|---|---|---|
| 30 min | 57 % | 63 % | 26,0 → 25,0 jours |
| 1 h | 36 % | 44 % | 17,7 → 16,3 jours |
| 2 h | 22 % | 30 % | 10,7 → 10,2 jours |

- **Essais écartés** (1 h par jour) : taux plein jusqu'à 8 h → 60 à 69 % des gains (le hors ligne domine) ; taux ÷ 2 → 52 à 57 % ; plafond de 50 % du palier → une nuit avance de 74 % du palier 1 (H1).
- Une nuit de 8 h paie **48 min** de recette (aujourd'hui : 30 min ; contrôle H5).
- Plus gros crédit possible (palier 10, pass ×2 + radio) : 6,85 Bn€, soit 7,6 % de `MaxCents` (9e15) (H4).

### 19.4 Hors simulation
- Les joueurs réels ne jouent pas un temps fixe par jour : la part du hors ligne est à mesurer après le lancement (analyste-statistiques, source « Offline » de l'entonnoir d'argent).

### 19.5 Critères d'acceptation (hors ligne)
- [ ] Absence simulée de 8 h (`OfflineSimulate`) au palier 9 avec 3 postes : crédit = 0,25 × 120 + 0,05 × 360 = 48 min de recette de base (± 1 centime), sous le plafond.
- [ ] Absence de 8 h au palier 3 avec Veilleur niv. 2 : seules 3 h comptent ; crédit ≤ `offlineCreditCapCents[3]` × facteurs permanents.
- [ ] Profil au palier 0 (Réveil) : aucun crédit hors ligne.
- [ ] Horodatage futur ou absent : aucun crédit ; durée bornée avant la multiplication (skill `tycoon-economy-balancing` §7).

---

## 20. Radio en progression, remplaçant, chocolat, arbitrages QA m3 et m4

### 20.1 Radio : palier 2 confirmé (DEC-107 C)
Le Lead la donne par défaut au **palier 2 « Station du village »** (`EconomyShop.Radio.GrantTier`, ≈ 26,6 min). Simulé (section R ; le modèle place le palier 2 à 30 min) :

| Palier du don | Central | Rapide | Prudent | Pass ×2 | Pass ×2 + Lina |
|---|---|---|---|---|---|
| sans radio | 29 h 14 | 23 h 25 | 38 h 56 | — | — |
| **2 (proposé, = Lead)** | **26 h 37 (-8,9 %)** | **21 h 19** | 35 h 27 | 13 h 22 | 12 h 39 |
| 3 | 26 h 40 | 21 h 22 | 35 h 31 | 13 h 23 | 12 h 40 |
| 4 | 26 h 46 | 21 h 26 | 35 h 38 | 13 h 26 | 12 h 43 |
| 5 | 26 h 54 | 21 h 33 | 35 h 49 | 13 h 30 | 12 h 47 |
| 7 | 27 h 13 | 21 h 48 | 36 h 15 | 13 h 40 | 12 h 56 |

- Entre les paliers 2 et 5, l'écart est de 17 min sur 26 h : le palier ne change presque rien à la durée. **Palier 2 retenu** : une satisfaction de plus dans la 1re session (rythme des satisfactions dès la phase 2), et c'est déjà le code du Lead.
- La radio raccourcit le contenu de **≈ 9 %** pour tout le monde (+10 % permanent). Le rapide garde sa place pour la 1re saison (21 h 19 ≥ 20 h, R1).

### 20.2 Remplaçant dans les coffres : longue-vue en laiton (`SpyglassBrass`)
- Épique, Décor, `SmallDecor`, **au rang 123** de l'ordre du Lead, à la place de `EpicPlaceholdV7` (même rareté, catégorie et emplacement ; aucun profil réel n'a le provisoire).
- Capacité **« Vigie »** (`LegendSpotter`) : quand un visiteur légendaire arrive dans ta vallée, une étoile le montre pendant 60 s. Piliers : exploration et gestion. **Aucun argent** (la prime d'un visiteur légendaire n'est payée qu'à la 1re demande exaucée).
- Chances par objet, pitié, collection : identiques à la radio dans les coffres (25 Épiques, contrôle W1 inchangé).
- Modèle : longue-vue en laiton sur trépied de bois (art-blender-artist) ; nom affiché : ui-ux.

### 20.3 Chocolat chaud de chance et argent achetable en Robux (DEC-107 E)
- **Règle** : le chocolat n'est **jamais vendu contre des €** : ni en vitrine, ni à l'atelier. Il vient des coffres (les coffres payants sont filtrés par PolicyService), des quêtes, du cadeau du jour et des événements. Aucun produit Robux ne donne de chance (règle du Studio du 18:24 UTC).
- Pourquoi pas « vente bloquée par PolicyService » : la règle serait différente selon le pays pour un objet de la vitrine, plus difficile à expliquer et à tester. Retirer le chocolat de la vitrine coûte peu : 1 objet sur 28 Communs, et la vitrine garde le thermos et l'affiche.
- Contrôle R4 du simulateur.

### 20.4 Points QA m3 et m4 (`security-chests-v7-evenings-2026-12-09.md`)
- **m3 : oui, partout.** Radio, affiche et soir s'appliquent à **toute** recette « Customer », VIP du sommet (`SummitService`) et nuit d'hôtel (`expected` d'`EconomyService`) comprises : on corrige le code, pas la spec.
  - Une seule règle pour le joueur : « les clients paient +10 % ».
  - La garde earnRate suppose déjà que toute la recette « Customer » est multipliée : aucun faux positif possible, aucun plafond nouveau.
  - L'écart de recette est faible et reste dans le budget du §18.
- **m4 : non, jamais de temporaire.** Le revenu de référence du cadeau du jour exclut **tous** les facteurs temporaires (Fête, boosts gagnés, ×2 du pack, affiche, soir), comme les primes du §7.2.
  - Sinon, un joueur qui ouvre son cadeau sous boost ×5, affiche et soir violet reçoit **×7,2**. Le cadeau deviendrait un calcul de moment, ce qui va contre « aucune attente artificielle ».
  - Mise en œuvre proposée : chaque recette « Customer » de la fenêtre est divisée par le facteur temporaire actif à son crédit (le serveur le connaît). On étend ainsi la règle « hors Fête » qui existe déjà.
  - Contrôle Q1. Test : cadeau ouvert sous boost ×5 et hors boost, même recette de base : même montant (± 1 centime).

---

## 21. Prix définitifs des 4 coffres achetés en € du jeu (2026-12-10, DEC-118)

Simulateur : `tools/validation/economy_chest_launch_sim.py`, section C (contrôles C1 à C6, K1 à K8), exécuté localement le 2026-12-10 : « TOUS LES CONTRÔLES PASSENT (20/20) ». `EconomyShop.Provisional` passe à **false**.

### 21.1 Ce qui clochait
Les minutes de §2.2 d'ECONOMIE_BOUTIQUE_V2 (pin 0,83, alpin 1,16, sommet 2,12, aurore 3,0) étaient ancrées **chacune à sa mise en vente** sur l'ancienne courbe (606 €/min pour le pin, ≈ 4 000 €/min pour l'aurore). Avec la courbe B, le prix d'un coffre = minutes × **même** début de palier (`ShopMinutes × Tiers[p].refStartCents`, §15 d'ECONOMIE_BOUTIQUE_V2). Les ancrages différents disparaissaient donc, et le rapport valeur / prix (valeur de vitrine de l'objet tiré) devenait :

| Coffre | Valeur (min de vitrine) | Valeur / prix, anciennes minutes | Valeur / prix, définitif |
|---|---|---|---|
| Pin | 1,67 | 2,01 | **2,01** |
| Alpin | 4,89 | 4,22 | **1,96** |
| Sommet | 13,75 | 6,49 | **1,86** |
| Aurore | 35,59 | **11,86** | **1,78** |

Avec les anciennes minutes, le coffre de l'aurore était 6 fois plus « rentable » que le pin, 10 aurores garantissaient un Mythique pour 30 min alors que la vitrine le vend 62 min, et les 20 min du pack « Pionnier » achetaient 6,7 coffres de l'aurore.

### 21.2 Prix retenus

| Coffre | Minutes (début du palier, même ancrage que la vitrine) | € sans la courbe B (palier 0, Config actuelle) | Courbe B, palier 2 · 4 · 7 · 10 | En minutes, du début à la fin d'un palier |
|---|---|---|---|---|
| Pin | **0,83** (inchangé) | **500 €** | 2 500 € · 170 000 € · 50 M€ · 15 Md€ | 0,83 → 0,1 à 0,4 |
| Alpin | **2,5** (avant 1,16) | **1 500 €** | 7 500 € · 500 000 € · 150 M€ · 45 Md€ | 2,5 → 0,4 à 1,25 |
| Sommet | **7,4** (avant 2,12) | **4 500 €** | 22 000 € · 1,5 M€ · 440 M€ · 130 Md€ | 7,4 → 1,1 à 3,7 |
| Aurore | **20** (avant 3,0) | **12 000 €** | 60 000 € · 4 M€ · 1,2 Md€ · 360 Md€ | 20 → 3 à 10 |

- **Rien ne change tant que la courbe B est éteinte** (`EconomyRenown.Enabled = false` aujourd'hui) : 0,83 / 2,5 / 7,4 / 20 min × 606 €/min redonnent exactement 500 / 1 500 / 4 500 / 12 000 € (contrôle C2). Seul `EconomyRenown.ShopMinutes.Chests` change (fichier régénéré par `economy_curve_b_sim.py --write`).
- **Pitié jamais moins chère que la vitrine** (C4) : 10 alpins = 25 min pour un Épique+ (vitrine 12,4) ; 10 sommets = 74 min pour un Légendaire+ (offre 24,8) ; 10 aurores = 200 min pour un Mythique+ (offre 61,9).
- **Pack « Pionnier »** (C6) : ses 20 min achètent 24 pins ou **1 coffre de l'aurore** au début d'un palier (avant : 6,7). Il ne devient pas un paquet de coffres.
- **Rythme** : le pin reste l'achat d'impulsion (0,83 min, famille « libre ») ; l'aurore devient un grand achat (20 min au début du palier, 3 à 10 min à la fin). Les coffres **gratuits** portent la collection (cadeau du jour, quêtes) : la règle « tout en un an sans rien acheter » (§3.5) ne dépend pas de ces prix.
- **Hypothèse à revoir** : « le très actif achète 63 coffres de l'aurore par semaine » (§3.5, §3.6) supposait 2 min par coffre. Avec la courbe B, il en achète plutôt une dizaine : sa collection finit plus tard que la semaine 3 (aucun risque pour la règle « pas plus vite »).
- **Inchangés** : objets secrets « 1 sur N par ouverture » et Limited de coffre (validés par le créateur), vitrine, éclats, atelier.

### 21.3 Pour le Lead
- `EconomyShop.Chests[k].price` : inchangé (palier 0).
- Avec la courbe B : prix = `sig2(EconomyRenown.ShopMinutes.Chests[k] × Tiers[palier].refStartCents)`, calculé par le serveur ; le client affiche le prix reçu.
- `EconomyShop.Provisional = false` : mettre à jour `tests/unit/LiveContracts.spec` (test « drapeaux du lot G1 » : Chests, Shop, Quests et Legends ne sont plus provisoires ; Races l'est encore).
- Avant tout achat de coffre en € : `PolicyService` (`ArePaidRandomItemsRestricted`), DEC-107 E.

## 22. Portée des deux ×2 : quel argent compte double (2026-12-10)

Simulateur : `economy_robux_shop_sim.py`, section X (X1 à X3) ; « TOUS LES CONTRÔLES PASSENT (28/28) ».

| Argent | Pass ×2 (permanent) | ×2 du pack (30 min de jeu) |
|---|---|---|
| Ce que paient les clients en continu (forfaits, guichet, café, location, cours, bar) | ×2 | ×2 |
| Recettes de clients versées en un seul crédit : nuit d'hôtel (à l'aube), hôte VIP du sommet (§23) | ×2 | ×1 |
| Primes en minutes de R_ref (quêtes de la semaine, visiteurs légendaires, courses, pourboires, Guide) | ×2 (R_ref compte le pass, §10 point 3) | ×1 |
| Cadeau du jour (recette de base, hors temporaires, §20.4 m4) | ×2 | ×1 |
| Hors ligne (recette de base avec les permanents, §19.1) | ×2 | ×1 |
| Crédit du pack (20 min de recette de base) | ×1 (jamais 40 min, §17.1) | ×1 |
| Montants fixes (20 € de Steve, planchers en €), remboursements | ×1 | ×1 |

- **Règle** : le pass est un facteur permanent : tout ce qui se calcule sur la recette du joueur double avec lui. Le ×2 du pack est un temporaire du groupe Fête / boost gagné : comme eux, il ne multiplie que ce que paient les clients (DEC-093 §3). Jamais ×4 (P6).
- **Texte d'interface proposé** (à valider par ui-ux ; remplace « Ton argent gagné compte double », un peu trop large pour les montants fixes) :
  - pass ×2 : « Tes clients paient ×2, pour toujours » + « Primes, cadeaux et gains hors ligne aussi » (EN : "Your customers pay ×2, forever" + "Bonuses, daily gifts and offline earnings too") ;
  - pack : « Clients ×2 pendant 30 min de jeu » au lieu de « Argent ×2 pendant 30 min » (EN : "Customers ×2 for 30 min of play").

## 23. Nuit d'hôtel et hôte VIP : quels facteurs (2026-12-11, allumage d'ItemsV7)

Point laissé ouvert par le Lead dans `CustomerSpend.ItemsFactor` (commit 4b96c37, m3) : les passes Robux y sont exclus. Arbitrage de l'économie, simulé dans la carte des 6 heures v2 (`CARTE_6_HEURES.md` §0) :

| Facteur | Nuit d'hôtel, hôte VIP | Pourquoi |
|---|---|---|
| Radio (+10 %, permanent) | **oui** (m3, §20.4) | « Les clients paient +10 % », une seule règle. |
| Pass ×2 (permanent) | **oui** (nouveau dans le code) | Le pass promet « Tes clients paient ×2, pour toujours » ; la nuit d'hôtel s'affiche comme un gain à part : un acheteur verrait qu'elle ne double pas. Les simulateurs du pass (`economy_robux_shop_sim.py`, 13 h 22) et la garde earnRate (R_ref compte le pass) supposent déjà toute la recette « Customer » doublée : aucun chiffre ne change. Pass VIP : facteur 1. |
| Affiche, soir (+20 % au plus, temporaires) | **oui** (m3) | Petit écart possible en plaçant l'affiche avant l'aube (au plus +20 % d'une nuit). Le soir ne tombe jamais à l'aube. |
| Fête, Coup de feu, boost gagné, ×2 du pack (×2, temporaires) | **non** (code actuel) | Un ×2 de 3 min sur un crédit qui vaut 20 min de chambres pousserait à lancer sa Fête juste avant l'aube : un calcul de moment, contraire à « aucune attente artificielle » (même raison que m4, §20.4). |

**Pour le Lead** : `ItemsFactor = SpendRules.Factor(radio, temporaire) × PassFactor(joueur)`. Petit détail : le temporaire y est aujourd'hui réduit par la limite ×2,40 quand une Fête tourne, alors que la Fête ne s'applique pas à ces crédits ; on peut prendre `SpendRules.CapTemporary(brut, 1)` pour eux (écart au plus +20 % d'une nuit, sans risque pour la garde).

Effet sur le rythme (carte v2, sans pass) : la part hôtel + VIP fait 3 à 7 % de la recette après l'hôtel ; m3 avance la fin du contenu d'1 min au plus. Avec le pass, rien ne change dans les simulateurs (déjà comptés ×2).

