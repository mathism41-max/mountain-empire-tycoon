# Proposition de catalogue des objets de collection (54 de coffre + 4 Limited) — 2026-12-09

Agent : art-blender-artist (agent Art permanent, DEC-088). **Proposition** : le catalogue officiel (`Config/EconomyShop.Items`, fichier de `docs/design/`) n'est pas dans le périmètre de l'Art ; le Studio Director le transmet au game-economy-designer et au Lead.

Sources : `docs/design/ECONOMIE_BOUTIQUE_V2.md` v2 (branche `prototype-d3`, §2.1, §2.9, §3.3 : **54 objets de coffre, 9 par catégorie**, Commun 20, Rare 12, Épique 9, Légendaire 6, Mythique 4, Divin 3 ; **4 Limited** la 1re année, 2 à Noël et 2 au carnaval, jamais en coffre) ; `Types/Chest.CatalogItem` (`id`, `rarity`, `category`, `base`) ; `Utilities/AlphaSave.IsCatalogId` (≤ 16 caractères, `^%a[%w_]*$`, **sauvegardé : jamais renommer après le lancement**) ; `Types/Station.BuildingKind`, `Config/EconomyVillage` (plaques), `Config/Customization` ; Art Bible §47 (traitement des raretés).

## 1. Règles suivies

- **DEC-087 / D11** : chaque objet est l'**apparence d'un objet gratuit** (`base`) et en garde exactement les effets, la place et l'emprise. Un décor de coffre a **la même emprise** que son objet gratuit (pose et règles de placement inchangées).
- **Plus rare = plus de détails et de matières**, pas plus de lumières (Art Bible §47.3) : Commun = autre bois ou autre couleur de la palette ; Rare = un accessoire en plus ; Épique = fer forgé, sculpture ; Légendaire = dorures et lanterne ; Mythique = forme unique ; Divin = forme unique + une pièce animée « arc-en-ciel doré ». Les Limited sont en **noir caméléon brillant**.
- Aucun nom de marque, aucun logo (DEC-050) ; seul l'emblème de la montagne est permis sur les drapeaux. Pas d'activité absente du lancement (pas de snowboard, parapente, pêche). Pas de croix de secours (emblème protégé) sur les tenues.
- Les personnages de l'histoire gardent un look unique (PLAN_ULTRA point 8) : aucune tenue « d'Émile », « de Léa » ou « de Marcel ».

## 2. Répartition (contrôle des totaux)

| Catégorie (`CatalogCategory`) | Commun | Rare | Épique | Légendaire | Mythique | Divin | Total |
|---|---|---|---|---|---|---|---|
| `Decor` | 4 | 2 | 1 | 1 | 1 | 0 | 9 |
| `Facade` | 3 | 2 | 2 | 1 | 0 | 1 | 9 |
| `Outfit` | 3 | 2 | 2 | 1 | 1 | 0 | 9 |
| `Skis` | 3 | 2 | 1 | 1 | 1 | 1 | 9 |
| `Effect` | 3 | 2 | 2 | 1 | 1 | 0 | 9 |
| `Sign` | 4 | 2 | 1 | 1 | 0 | 1 | 9 |
| **Total** | **20** | **12** | **9** | **6** | **4** | **3** | **54** |

Les 3 Divins sont dans les catégories où une pièce animée se voit bien et coûte peu (façade de la gare, skis, portique).

## 3. Catalogue des 54 objets de coffre

Colonne « Base » : identifiant de l'objet gratuit. **Existant** = déjà dans le code (`BuildingKind` ou plaque de `Config/EconomyVillage`) ; **à créer** = l'objet gratuit existe dans le jeu ou l'histoire mais n'a pas encore d'identifiant de collection (à définir par le Lead, voir §5). Colonne « Production » : **réemploi** = pièce déjà modélisée dans le dépôt (recoloration ou assemblage), **nouveau** = à modéliser ; triangles visés.

### 3.1 Décor (`Decor`)

| id | Nom proposé | Rareté | Base | Description | Production |
|---|---|---|---|---|---|
| `BenchBirch` | Banc de bouleau | Common | `Bench` (existant) | banc de lattes claires, pieds sombres | réemploi du banc, recolorié (≈ 300) |
| `LampLantern` | Lanterne basse | Common | `Lamp` (existant) | lampadaire bas à lanterne hexagonale | réemploi `MET_KitStreet_Lamp_Low` (lot F) |
| `FirRibbon` | Petit sapin enrubanné | Common | `FirSmall` (existant) | petit sapin à nœuds rouges | réemploi du sapin + 6 nœuds (≈ +150) |
| `SnowmanScarf` | Bonhomme tricoté | Common | `Snowman` (existant) | écharpe et bonnet tricotés, balai | réemploi + accessoires (≈ +200) |
| `BenchCastIron` | Banc de fonte | Rare | `Bench` | banc à pieds de fonte ouvragés | réemploi `MET_KitStreet_Bench_Cast` (lot F) |
| `LampDouble` | Lampadaire double | Rare | `Lamp` | lampadaire à deux lanternes | réemploi `MET_KitStreet_Lamp_Double` (lot F) |
| `DeckchairPlaid` | Transat au plaid | Epic | `Deckchair` (existant) | transat de bois sculpté, plaid écossais, coussin | nouveau (≈ 600) |
| `FirGoldStar` | Sapin à l'étoile d'or | Legendary | `FirLarge` (existant) | grand sapin, étoile et boules dorées, guirlande `_Light` | réemploi du sapin + ornements (≈ +700) |
| `SnowmanKing` | Roi des neiges | Mythic | `Snowman` | bonhomme couronné, cape rouge, sceptre de glace | nouveau, forme unique (≈ 1 200) |

### 3.2 Façades (`Facade`)
Une façade est un **habillage** du bâtiment gratuit (volets, auvent, balcons, rives, enseigne, toit) posé sur la même emprise : pièces du kit village n° 1 (§35) et des lots F et G, sans changer le volume ni les repères (`StoreyBase`, `Sign`).

| id | Nom proposé | Rareté | Base | Description | Production |
|---|---|---|---|---|---|
| `RentalShutRed` | Location aux volets rouges | Common | `Rental` (existant) | volets rouges à cœur découpé | réemploi volets du kit, recolorés |
| `CafeAwnStripe` | Café à l'auvent rayé | Common | `Cafe` (existant) | auvent rayé crème et vert sapin | réemploi auvent rayé (boulangerie, lot A) |
| `ShopShutBlue` | Boutique bleu glacier | Common | `Shop1` (existant, plaque) | volets et porte bleu glacier | réemploi, recoloration (palette `GlacierBlue`) |
| `RentalCarved` | Location aux balcons sculptés | Rare | `Rental` | balcons à balustres découpés | réemploi `MET_KitIn_Railing_Carved_8` (lot C) |
| `InnFlowerBox` | Auberge fleurie d'hiver | Rare | `Inn1` (existant, plaque) | jardinières de houx, rideaux | réemploi `Planter_Long` (lot F) + rideaux (≈ +400) |
| `CafeAlpine` | Café à ferme apparente | Epic | `Cafe` | pignon à ferme apparente, rives sculptées | nouveau habillage de pignon (≈ 1 500) |
| `GroomerHangar` | Garage en bois brûlé | Epic | `Groomer` (existant) | bardage sombre, portes à chevrons, lanternes | nouveau habillage (≈ 1 500) |
| `RestoChalet` | Restaurant du grand chalet | Legendary | `Resto1` (existant, plaque) | fresque peinte sous le toit, enseigne dorée, lanternes | nouveau (≈ 2 500) |
| `StationAurora` | Gare de l'aurore | Divine | `Station1` (existant, plaque) | verrière, liserés `_Aurora` animés (arc-en-ciel doré) | nouveau (≈ 3 000), 1 pièce animée |

### 3.3 Tenues (`Outfit`)
Base commune `PlayerOutfit` (**à créer** : tenue de départ du joueur, sans effet). Production proposée : **accessoires rigides** (bonnet, écharpe, chapeau : MeshPart sur les Attachments de la tête et du cou, faisables dans Blender) et **vêtements classiques** (images Shirt / Pants 585 × 559) pour les vestes. Les vêtements superposés (layered clothing, cages) sont écartés au lancement (coût et risque). Le joueur garde son avatar Roblox : la tenue s'ajoute par-dessus et se retire.

| id | Nom proposé | Rareté | Description | Production |
|---|---|---|---|---|
| `BeaniePompom` | Bonnet à pompon | Common | bonnet rouge à pompon | accessoire (≈ 300) |
| `ScarfStripe` | Écharpe rayée | Common | écharpe rayée crème et vert sapin | accessoire (≈ 250) |
| `JacketRed` | Veste rouge de la station | Common | veste de ski rouge, emblème de la montagne | Shirt + Pants |
| `JacketNight` | Doudoune nuit | Rare | doudoune matelassée bleu nuit | Shirt + Pants |
| `SweaterNordic` | Pull à flocons | Rare | pull jacquard à flocons | Shirt |
| `CoatPisteur` | Veste de pisteur | Epic | veste orange à bandes réfléchissantes (sans croix) | Shirt + Pants + brassard |
| `HatFur` | Chapka | Epic | chapka à rabats en fausse fourrure | accessoire (≈ 600) |
| `CoatLoden` | Manteau de guide 1960 | Legendary | manteau de loden vert à boutons de corne, bâton en bois | Shirt + Pants + accessoire |
| `SuitAurora` | Combinaison aurore | Mythic | combinaison nuit à reflets vert-violet | Shirt + Pants + col lumineux |

### 3.4 Skis (`Skis`)
Base commune `PlayerSkis` (**à créer** : skis offerts par Marcel à la fin du chapitre 2, ECONOMIE_BOUTIQUE_V2 §8). Même vitesse pour tous (§2.1). Un seul modèle de ski (≈ 400 triangles la paire) ; les variantes changent la **texture du dessus** (image 512 × 128) et parfois une pièce (spatule, fixations).

| id | Nom proposé | Rareté | Description | Production |
|---|---|---|---|---|
| `SkisOak` | Skis de chêne | Common | bois verni | texture |
| `SkisRedStripe` | Skis à bande rouge | Common | blanc, bande rouge | texture |
| `SkisFir` | Skis sapin | Common | vert sapin, motif de sapins | texture |
| `SkisGlacier` | Skis glacier | Rare | dégradé bleu glacier | texture |
| `SkisRetro1960` | Skis de 1960 | Rare | bois, lanières de cuir, spatule haute | texture + spatule et fixations (≈ +200) |
| `SkisCarbon` | Skis carbone | Epic | tissage noir, filet doré | texture |
| `SkisGoldLeaf` | Skis à la feuille d'or | Legendary | gravure dorée, fixations dorées | texture + fixations |
| `SkisEmber` | Skis braise | Mythic | laque rouge brillant à veines de braise | texture + liseré Neon sous la semelle |
| `SkisAurora` | Skis de l'aurore | Divine | liseré `_Aurora` animé (arc-en-ciel doré) | texture + 1 pièce animée |

### 3.5 Effets (`Effect`)
Bases : `SkiTrail` (**à créer** : la trace de neige normale des skis du joueur), `StreetLights` (existant, plaque « éclairage » du village), `PartyFire` (**à créer** : feu d'artifice de la Fête). Un effet de coffre remplace la couleur ou la forme des particules, jamais leur nombre maximal (budget PS5 : mêmes taux que l'effet gratuit).

| id | Nom proposé | Rareté | Base | Description | Production |
|---|---|---|---|---|---|
| `TrailSnowPuff` | Poudreuse | Common | `SkiTrail` | gerbe de poudreuse plus ronde | texture de particule |
| `TrailSparkle` | Paillettes de givre | Common | `SkiTrail` | petites paillettes blanches | texture de particule |
| `LightsWarm` | Guirlandes chaudes | Common | `StreetLights` | ampoules chaudes #FFB65C | réemploi `village_kit.garland` |
| `LightsIcicle` | Guirlandes de glaçons | Rare | `StreetLights` | glaçons lumineux bleu pâle | nouvelle pièce de guirlande (≈ 300) |
| `TrailFlakes` | Traîne de flocons | Rare | `SkiTrail` | flocons à 6 branches | texture de particule (flocon du lot K) |
| `PartyLanterns` | Lanternes de fête | Epic | `PartyFire` | lanternes de papier qui montent | texture + ParticleEmitter |
| `TrailGoldDust` | Poussière d'or | Epic | `SkiTrail` | poussière dorée | texture de particule |
| `FireGolden` | Feu d'artifice doré | Legendary | `PartyFire` | pluie d'or en saule | textures de particules |
| `TrailAurora` | Ruban d'aurore | Mythic | `SkiTrail` | Trail vert-violet derrière les skis | Trail + texture |

### 3.6 Enseignes et drapeaux (`Sign`)
Bases : `FlagPole`, `WelcomeArch` (existants), `PisteSign` (**à créer** : panneaux de piste `MET_Sign_Piste_*`), `StartGate` (**à créer** : portique de départ `MET_KitSlope_StartGate_A`). Les textes restent des SurfaceGui (DEC-050).

| id | Nom proposé | Rareté | Base | Description | Production |
|---|---|---|---|---|---|
| `FlagFir` | Drapeau sapin | Common | `FlagPole` (existant) | toile vert sapin, sapin blanc | texture de toile |
| `FlagSnowflake` | Drapeau flocon | Common | `FlagPole` | toile bleu glacier, flocon blanc | texture de toile |
| `FlagMountain` | Drapeau de la montagne | Common | `FlagPole` | emblème de la montagne (sans nom) | texture de toile |
| `PisteSignWood` | Panneaux de bois gravé | Common | `PisteSign` | panneaux de piste en planches gravées | réemploi + recoloration |
| `ArchGarland` | Arche enguirlandée | Rare | `WelcomeArch` (existant) | guirlande de sapin et rubans rouges | réemploi arche + guirlande (≈ +500) |
| `GateBanners` | Portique à bannières | Rare | `StartGate` | 2 bannières sur mât de part et d'autre | réemploi `MET_KitSlope_BannerPole_A` (lot D) |
| `PisteSignIron` | Panneaux de fer forgé | Epic | `PisteSign` | cadres à volutes de fer | nouveau (≈ 500 par panneau) |
| `ArchLantern` | Arche aux lanternes | Legendary | `WelcomeArch` | piliers de pierre à lanternes, linteau doré (planche 53) | nouveau (≈ 3 000) |
| `GateAurora` | Portique de l'aurore | Divine | `StartGate` | rubans `_Aurora` animés, flocon de cristal | réemploi du portique + pièces (≈ +800), 1 pièce animée |

## 4. Les 4 Limited (événements, jamais en coffre ni en vitrine)
Rangés dans une catégorie (§2.1) mais hors des pages d'album. Style **noir caméléon brillant** (Art Bible §47.2 et §47.3). Préfixe `Ltd` pour les reconnaître dans la Config et les journaux.

| id | Nom proposé | Événement | Catégorie | Base | Description |
|---|---|---|---|---|---|
| `LtdNoelLantern` | Lanterne de la nuit de Noël | Noël | `Decor` | `Lamp` | lampadaire de fer noirci à reflets irisés, étoile de cristal |
| `LtdNoelSkis` | Skis de la nuit de Noël | Noël | `Skis` | `PlayerSkis` | skis noirs irisés à flocons d'argent |
| `LtdCarnivalMask` | Masque du carnaval | Carnaval | `Outfit` | `PlayerOutfit` | demi-masque noir irisé à plumes (accessoire) |
| `LtdCarnivalFlag` | Drapeau du carnaval | Carnaval | `Sign` | `FlagPole` | toile à losanges noirs irisés et grelots |

## 5. Points pour le Lead et l'économie
1. **Bases à créer** (6) : `PlayerOutfit`, `PlayerSkis`, `SkiTrail`, `PartyFire`, `PisteSign`, `StartGate`. Ce ne sont pas des `BuildingKind` : il faut une liste de bases de collection (identifiants publiés) pour que `CatalogItem.base` les accepte. À trancher par le Lead (structure) ; aucun effet de jeu.
2. **Façades** : la base est un bâtiment (`Rental`, `Cafe`, `Groomer`) ou une plaque du village (`Shop1`, `Inn1`, `Resto1`, `Station1`). Une façade s'applique au bâtiment à tous ses niveaux ; si le Lead préfère une base par niveau, il faut en tenir compte avant de geler les identifiants.
3. **Objets exclusifs** (hors catalogue, ECONOMIE §2.1) : le trophée d'or de course existe (`MET_KitReward_Trophy_Gold`, lot K) ; souvenirs des visiteurs légendaires et objets de fin de chapitre restent à concevoir.
4. **Charge de production** (estimation de l'Art) : 17 objets en réemploi ou recoloration de pièces du dépôt, 20 surtout en textures (9 skis dont 4 avec une petite pièce, 5 traces, 3 drapeaux, 3 vestes en images), 17 à modéliser (dont la gare Divine, 4 accessoires et vêtements de tenue, 3 effets de fête). Les 3 Divins ont chacun une seule pièce animée `_Aurora`. Ordre conseillé : d'abord les Communs et les Rares (ils sortent le plus souvent), puis un objet par rareté haute pour les écrans d'ouverture.
5. **Identifiants** : tous ≤ 16 caractères et conformes à `IsCatalogId` ; ils deviennent définitifs à la première sauvegarde publiée.
