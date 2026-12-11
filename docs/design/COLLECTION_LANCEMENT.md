# Collection de lancement : revue complète, objet par objet (sortie du 16/01/2027)

> **DEC-161 (2026-12-11) : sortie allégée.** Ce document reste la référence de la liste de 65 (DEC-156), mais **la sortie n'en garde qu'environ 40** : 34 de ces 65 objets + 6 entrées déjà modélisées, le lance-boules étant la seule famille complète ; les 3 Limited de coffre (§6) passent en événement plus tard ; le système de glisse (luges, planches) et la motoneige de coffre passent en mise à jour. Liste, raisons, chiffres et drapeaux : `docs/design/SORTIE_ALLEGEE.md`. Rien n'est supprimé du catalogue.

Propriétaire : game-economy-designer · Relecteurs : Studio Director, lead-luau-developer (Catalog, LaunchPool, sauvegarde), art-blender-artist (charges) · Dernière mise à jour : 2026-12-11 · Statut : **proposition**. Aucune Config, aucun modèle, aucun son n'est modifié.

Cadre : DEC-152 (rien d'incomplet dans les coffres), DEC-153 (collection plus petite mais 100 % finie), DEC-154 (familles en plusieurs raretés : lance-boules, motoneige, luge, puis skis, planche, traînée de flocons, aura de givre, validées le 11/12), DEC-155 (Marcel Légendaire, 1er cadeau = ×2 + lagopède), DEC-106 (Limited de coffre), DEC-116 (obtention animée), DEC-120 (garde-fou de 2,5 semaines), DEC-147 (Héritage de Steve : jamais en coffre), DEC-149 et DEC-150 (effets par rareté).
Sources de l'état réel : fiches `docs/reports/import-*` (collection, compagnons, glisse, animaux), `docs/reports/inventaire-objets-2026-12-11.md`, recherche dans `src/` (lecture seule) le 2026-12-11. Rien n'a été ouvert dans Studio : « Studio » veut dire « importé d'après la fiche d'import ».
Simulateur : `tools/validation/economy_collection_launch_sim.py` (nouveau, exécuté localement le 2026-12-11 : **TOUS LES CONTRÔLES PASSENT (25/25)**).

---

## 0. En bref (pour le créateur)

1. **La liste validée (69 objets, 7 familles) ne tient pas au 16/01** : environ 87 jours de code pour au plus 72 disponibles, même avec 3 agents de code. **Je propose une liste de 65 objets** : 6 objets lourds ou décevants sortent (train de luges, grappin, traîneau à chiens, montgolfière, parapente, longue-vue), 3 entrent (luge Épique, motoneige de braise, impact avalanche). Le lagopède sort aussi des tirages, puisqu'il est **offert** à tout le monde au 1er cadeau.
2. Effectifs proposés : **11 Communs, 11 Rares, 13 Épiques, 12 Légendaires, 9 Mythiques, 9 Divins**. Les chances par rareté ne changent pas.
3. **Rythme de collection** : un joueur régulier finit la liste de lancement en **38 semaines** en moyenne, contre 47 pour l'ancienne collection. C'est 9 semaines plus tôt que le garde-fou de DEC-120 (2,5 semaines). **Mais personne ne la finit avant la mise à jour « trésors »** si elle arrive avant la semaine 32 : à 6 semaines, 0 joueur sur 200. Je recommande donc **de ne rien changer** et d'annoncer les trésors avant l'été. Si tu veux tenir DEC-120 à la lettre, l'atelier passe de 4 à 6 doublons pendant le lancement (§8.3).
4. **Limited dès la sortie** : 3 objets (comète de glace, planche étoile filante, ciel étoilé), **2 fois plus fréquents** qu'aujourd'hui. Un joueur régulier a 2,7 % de chances d'en avoir un le 1er mois. Un joueur sur 5 en voit un tomber sur son serveur le 1er mois.
5. **Premiers coffres (DEC-155)** : rien ne bouge sur l'argent ni sur les 29 h. La règle « chaque cadeau mieux que la veille » tient. Un doublon reste possible entre les 3 premiers coffres rares (8 % des joueurs) : je propose que ces 3 coffres tirent **seulement des objets pas encore possédés**. La cagnotte de Steve (2 000 €) vaut 3 secondes de recette : je propose de la retirer.
6. **Ce qui doit être fait en premier** : le système d'équipement, l'arène en 3D avec un son par objet, les effets de rareté, le filtre « LaunchPool », puis le système de glisse (luges et planches). Sans eux, aucun objet n'est « fini ».

---

## 1. Ce qui manque à tous les objets (systèmes communs)

Aucun objet n'est complet aujourd'hui. Ces systèmes manquent à tous, ou à une famille entière (code, en jours d'agent, estimation non mesurée) :

| Système | Pourquoi | Code (j) | Objets touchés |
|---|---|---|---|
| Équipement (Remote + menu) | Aucune Remote d'équipement n'existe (`Types/Network`) : on ne peut rien équiper | 3 | tous les objets portés |
| Arène en 3D + son propre par objet | L'arène montre une image ; aucun son propre (`FeedbackSounds` provisoires) | 2 | tous |
| Effets de rareté sur la collection | `RarityFx` existe (Steve) : brancher les « hôtes » par type (compagnon, glisse, objet en main, traînée, aura) | 2,5 | Rare à Divin |
| Drapeaux à allumer et durcir (Play) : Companions, Bag, ItemsV7, Snowballs, Snowmobile | Tous éteints dans `Config/Features` | 6 | compagnons, objets du sac, lance-boules, impacts, motoneiges |
| Pose des objets posés | `StationDecorService` existe, `StationModels` éteint | 2,5 | 7 objets posés |
| **Système de glisse** (s'asseoir, poser l'avatar, vitesse, sortir, vu des autres) | Rien n'est codé pour la luge ni la planche (seule la motoneige a un service) | 5 | 5 luges, 4 planches |
| Vue à la 1re personne pour viser (DEC-154) | demandé par le créateur | 1,5 | 4 lance-boules |
| `LaunchPool` (§9) | retirer les objets non finis des tirages | 1 | tous |
| Emplacement `PlayArea` | fort et cible | 1 | 2 Communs |
| **Total** | | **24,5** | |

Autres manques transverses :
- **Sons** : aucun son propre n'existe. Il en faut un par objet (65), plus 3 Limited. Aucun agent n'a le son dans son périmètre (voir §10). L'envoi sur Roblox est une action manuelle du créateur.
- **Animations R15** : chaîne Blender (DEC-115) ; la publication est une action manuelle du créateur (DEC-025).
- **Imports** : 14 FBX de la liste ne sont pas dans Studio. Chaque lot attend le « oui » du créateur (DEC-025).

---

## 2. Objet par objet : état réel, ce qui manque, ce que ressent le joueur

Légende :
- **État** : *Studio* = importé dans MET_Sandbox (fiche d'import) ; *FBX* = exporté, pas importé ; *rien* = pas de modèle ; *codé* = capacité présente dans `src/` (drapeau éteint) ; *non codé*.
- **Manque** : Art / Code / Son / Anim, en jours d'agent.
- « * » = identifiant **neuf** à ajouter à la fin de `Catalog.Order` (§9).
- Aucun objet n'a de son propre : la colonne Son est donc toujours à faire.
- **Risque** : *faible* = fait plaisir ; *moyen* = peut laisser indifférent ; **fort** = peut décevoir. Pour chaque risque, la colonne dit comment le relever.

### 2.1 Commun (11 tirables) : « un peu de plaisir »

| id | Objet | État réel | Manque A / C / S / An | Ce que ressent le joueur | Risque et parade |
|---|---|---|---|---|---|
| `PalPtarmigan` | Lagopède | Studio, 5 animations publiées ; suivi codé | 0 / 0,5 / 0,15 / 0,25 | « Mon 1er compagnon, offert, il me suit tout de suite. » | **Offert au 1er cadeau (DEC-155)** : il sort des tirages, sinon chaque coffre afficherait un objet que tout le monde a déjà. |
| `PalStoat` | Hermine | Studio, 4 animations ; suivi codé | 0 / 0,5 / 0,15 / 0,25 | « Une petite hermine blanche trottine derrière moi. » | faible |
| `PalTit`* | Mésange sur l'épaule | rien (mésanges de décor en FBX, `MET_Animal_Birds`) | 1 / 1 / 0,15 / 0,5 | « Un oiseau sur mon épaule, et tout le monde le voit. » | faible ; risque technique : la pose sur l'épaule R15 |
| `EmoteSnowAngel`* | Ange de neige | rien | 0 / 0,5 / 0,15 / 0,5 | « Mon empreinte d'ange reste dans la neige. » | faible |
| `EmoteBellySlide`* | Glissade à plat ventre | rien | 0 / 1 / 0,15 / 0,5 | « Drôle, je la refais tout de suite. » | faible |
| `SnowFort`* | Fort de neige | rien | 0,5 / 0,5 / 0,15 / 0 | « Un abri pour mes batailles de boules. » | moyen : sans Snowballs allumé, il ne sert à rien |
| `SnowTarget`* | Cible | rien | 0,5 / 1 / 0,15 / 0 | « DING ! Mon score du jour s'affiche. » | moyen : même dépendance ; il se joue aussi seul (D1) |
| `PotionLuckCocoa` | Chocolat de chance | FBX ; capacité codée (`ItemsV7Service`, `ConsumableUse`) ; geste `Drink_Cocoa` prêt (.rbxm) | 0,1 / 0,5 / 0,15 / 0 | « Une tasse qui augmente ma chance de givré. » | moyen : l'effet ne se voit pas. Parade : moustache de chocolat et vapeur en trèfle, visibles par tous |
| `ImpactPof` | Impact « Pof » | rien à modéliser ; absent de `WornFx` | 0 / 0,25 / 0,15 / 0 | « Pof ! Un petit nuage quand je touche. » | faible |
| `ArchLantern` | Lanterne d'arche | Studio (lot 1) | 0 / 0,25 / 0,15 / 0 | « Ma lanterne tinte quand je passe dessous. » | moyen : objet posé. Parade : le carillon |
| `BenchCastIron` | Banc en fonte | Studio (`MET_KitStreet_Bench_Cast`) | 0 / 0,5 / 0,15 / 0 | « Je m'assois, la neige tombe du dossier. » | moyen (« un banc ») : l'interaction le relève |
| `DeckchairPlaid` | Transat | Studio (lot 2) | 0 / 0,5 / 0,15 / 0,25 | « Je m'allonge au soleil d'hiver. » | faible |

### 2.2 Rare (11) : « un peu de plaisir »

| id | Objet | État réel | Manque A / C / S / An | Ce que ressent le joueur | Risque et parade |
|---|---|---|---|---|---|
| `PalMarmot` | Marmotte | Studio + animations ; « rapporte » non codé | 0,25 / 1 / 0,15 / 0 | « Elle me rapporte une pomme de pin, un flocon doré… » | faible |
| `PalMarmotBeanie` | Marmotte à bonnet | FBX du bonnet | 0,1 / 0,25 / 0,15 / 0 | « La même, avec un bonnet. » | moyen (doublon déguisé). Parade : elle remet son bonnet quand elle s'arrête |
| `RideSledWood` | Luge en bois (famille luge) | Studio (`MET_Glisse_Luge_A`) ; aucune glisse codée | 0 / 1 / 0,15 / 0,25 | « Je descends en luge ! » | faible ; dépend du système de glisse |
| `SkisWoodRare`* | Skis en bois Rare (famille skis) | rien (habillage : code `SkiSkin` de Steve réutilisable) | 0,25 / 0,25 / 0,15 / 0 | « Mes skis ont un liseré bleu glacier. » | **conflit DEC-147** : les skis de Steve sont dans le calendrier seulement. Les skis de coffre doivent avoir une autre base (kit `skis_retro_kit.fbx`) et d'autres motifs |
| `TrailFlakes` | Traînée de flocons (famille traînée) | rien à modéliser ; `LegacyTrailFx` réutilisable | 0 / 0,5 / 0,15 / 0 | « Des flocons derrière moi. » | faible ; elle doit rester distincte de la traînée de poudreuse de Steve (DEC-147) |
| `TrailBlueMist` | Brume bleue | idem | 0 / 0,5 / 0,15 / 0 | « Une brume bleue me suit. » | faible |
| `AuraFrost` | Aura de givre (famille aura) | rendu codé (`WornFx`) | 0 / 0,25 / 0,15 / 0 | « Un anneau de givre à mes pieds. » | faible |
| `GadgetShovel` | Pelle | FBX ; gerbe codée (`GadgetEffectService`) | 0,1 / 0,5 / 0,15 / 0,25 | « Un mur de neige en une seconde, il arrête les boules. » | faible |
| `PotionSpeed` | Thermos de vitesse | FBX ; capacité codée | 0,1 / 0,25 / 0,15 / 0 | « Je file plus vite pendant 10 min. » | faible |
| `SnowmanSkier` | Bonhomme skieur | Studio (lot 1) | 0 / 0,5 / 0,15 / 0 | « Son écharpe se tourne vers moi. » | moyen (posé) : la réaction le relève |
| `DanceChamois` | Danse du chamois | rien | 0 / 0,25 / 0,3 / 1 | « Une danse drôle à montrer aux amis. » | moyen : tout repose sur la qualité de l'animation (Play obligatoire) |

### 2.3 Épique (13) : « ne doit jamais décevoir »

| id | Objet | État réel | Manque A / C / S / An | Ce que ressent le joueur | Risque et parade |
|---|---|---|---|---|---|
| `PalOwlSnowy` | Chouette des neiges | Studio + 5 animations ; « éclaire la nuit » non codé | 0 / 1 / 0,15 / 0 | « Elle éclaire la neige autour de moi la nuit. » | faible |
| `PalOwlLantern` | Chouette à lanterne | FBX de la lanterne | 0,1 / 0,25 / 0,15 / 0 | « Sa lanterne se balance, on la voit de loin. » | moyen (2 chouettes). Parade : lanterne animée et lueur qui pulse |
| `RideBoardPine` | Planche en pin (famille planche) | Studio (`MET_Glisse_Snowboard_A`) | 0 / 1 / 0,15 / 0,5 | « Je passe en snowboard ! » | faible ; dépend du système de glisse |
| `SkisWoodEpic`* | Skis Épiques | rien | 0,25 / 0,25 / 0,15 / 0 | « Skis violets qui pulsent. » | moyen : trop proche du Rare. Parade : bulles violettes et arêtes néon (planche `skis-bois.jpg`) |
| `TrailFlakesEpic`* | Traînée Épique | rien | 0 / 0,3 / 0,15 / 0 | « Ma traînée pulse en violet. » | moyen : même parade |
| `AuraFrostEpic`* | Aura Épique | rien | 0 / 0,3 / 0,15 / 0 | « Mon anneau de givre pulse en violet. » | moyen : même parade |
| `RideSledEpic`* | Luge Épique (**ajout**) | rien (skin de `Luge_A`) | 0,25 / 0,25 / 0,15 / 0 | « Une luge violette qui brille. » | faible ; elle complète la famille |
| `SprayIce` | Gerbe de glace | rien à modéliser ; non codé | 0 / 1 / 0,15 / 0 | « Ma carre laisse une trace de glace qui tinte. » | moyen (discret). Parade : trace de 5 s et tintement |
| `IglooLantern` | Igloo lanterne | Studio (lot 2) ; « abri » non codé | 0 / 1,5 / 0,15 / 0 | « Un igloo où on entre à 4, fenêtres allumées. » | moyen : objet posé, dépend de `StationModels` |
| `SnowmobFlames` | Motoneige flammes (famille) | FBX de l'habillage ; motoneige codée ; élan non codé | 0,1 / 0,75 / 0,15 / 0 | « Ma motoneige crache des flammes. » | **fort** : la motoneige s'ouvre au palier 3 (environ 1 h). Tirée au coffre de bienvenue, elle est inutilisable. Parade (§10, Q3) : posséder un habillage débloque la motoneige |
| `GadgetCamera` | Appareil photo | FBX ; mode photo non codé | 0,1 / 1,5 / 0,15 / 0,25 | « Une photo sort et tombe en voletant. » | moyen : la parade est déjà dans la fiche |
| `LauncherPine` | Lance-boules en pin (famille) | FBX du kit (lot 3), pas importé ; boules codées | 0,25 / 1 / 0,15 / 0,25 | « Mon 1er lance-boules, et je vise à la 1re personne ! » | faible (objet préféré du créateur) |
| `GearPogo` | Bâton sauteur | FBX ; saut non codé | 0,1 / 1 / 0,15 / 0,5 | « Je saute partout, onde de neige à chaque rebond. » | faible |

### 2.4 Légendaire (12)

| id | Objet | État réel | Manque A / C / S / An | Ce que ressent le joueur | Risque et parade |
|---|---|---|---|---|---|
| `PalFoxGold` | Renard doré | Studio + 4 animations ; « flaire » non codé | 0 / 1,5 / 0,15 / 0 | « Un renard doré qui flaire les secrets. » | faible |
| `SkisGoldLeaf` | Skis feuille d'or (Légendaire de la famille skis) | FBX du kit doré, pas importé | 0,25 / 0,5 / 0,15 / 0 | « Des skis gainés d'or. » | faible |
| `BoardLegend`* | Planche Légendaire | rien | 0,25 / 0,25 / 0,15 / 0 | « Planche dorée, étincelles. » | faible |
| `TrailFlakesLeg`* | Traînée Légendaire | rien | 0 / 0,3 / 0,15 / 0 | « Des étincelles dorées derrière moi. » | faible |
| `AuraFrostLeg`* | Aura Légendaire | rien | 0 / 0,3 / 0,15 / 0 | « Anneau d'or et étoiles. » | faible |
| `RideSledGold`* | Luge dorée | rien (skin de `Luge_A`) | 0,25 / 0,25 / 0,15 / 0 | « Ma luge brille d'or. » | faible |
| `LauncherGold` | Lance-boules doré | FBX du kit (lot 3) | 0,1 / 0,5 / 0,15 / 0 | « 3 boules d'un coup, dorées. » | faible |
| `SnowmobChrome` | Motoneige chromée | recoloration par le code ; « appel » non codé | 0 / 0,75 / 0,15 / 0 | « Ma motoneige en chrome. » | **fort** (palier 3) : même parade que la flammes |
| `Carousel` | Carrousel | Studio (lot 2) ; places non codées | 0 / 1,5 / 0,3 / 0 | « Un manège qui tourne en musique, 6 places. » | moyen : objet posé, dépend de `StationModels` |
| `StatueChamois` | Statue de chamois | Studio (lot 2) ; point d'apparition non codé | 0 / 1 / 0,15 / 0 | « Ma statue s'anime quand j'approche. » | moyen (« une statue »). Parade : elle tourne la tête et scintille (règle DEC-151) |
| `FireGolden` | Feux d'artifice dorés | rien à modéliser ; non codé | 0 / 1 / 0,15 / 0,25 | « Un feu d'artifice dans la main. » | faible |
| `ImpactAvalanche` | Impact avalanche (**ajout**) | rendu codé (`WornFx`) | 0 / 0,25 / 0,15 / 0 | « La cible est enfouie jusqu'au cou. » | moyen : il ne se voit qu'en bataille. Parade : démonstration dans l'arène |

### 2.5 Mythique (9)

| id | Objet | État réel | Manque A / C / S / An | Ce que ressent le joueur | Risque et parade |
|---|---|---|---|---|---|
| `PalChamoisEmber` | Chamois de braise | Studio + animations ; élan non codé | 0 / 0,75 / 0,15 / 0 | « Un chamois en braises qui bondit avec moi. » | faible |
| `LauncherEmber` | Lance-boules de braise | FBX du kit (M2) | 0,25 / 0,5 / 0,15 / 0 | « Mes boules laissent des braises. » | faible |
| `RideSledEmber`* | Luge de braise | rien | 0,25 / 0,25 / 0,15 / 0 | « Ma luge laisse des braises. » | faible |
| `SkisWoodMyth`* | Skis Mythiques | rien | 0,25 / 0,25 / 0,15 / 0 | « Bois brûlé, fissures de lave. » | faible |
| `BoardMyth`* | Planche Mythique | rien | 0,25 / 0,25 / 0,15 / 0 | idem | faible |
| `TrailFlakesMyth`* | Traînée Mythique | rien | 0 / 0,3 / 0,15 / 0 | « Une traînée de braises. » | faible |
| `AuraFrostMyth`* | Aura Mythique | rien | 0 / 0,3 / 0,15 / 0 | « Des flammes à mes pieds. » | faible |
| `SnowmobEmber`* | Motoneige de braise (**ajout**) | rien (habillage) | 0,25 / 0,5 / 0,15 / 0 | « Ma motoneige en lave. » | **fort** (palier 3) : même parade |
| `ImpactIceStatue` | Impact statue de glace | rendu codé (`WornFx`) | 0 / 0,25 / 0,15 / 0 | « La cible gèle puis se brise. » | **fort** pour un Mythique : il ne se voit qu'en touchant quelqu'un. Parade : séquence DEC-116 à l'obtention, démonstration en boucle dans l'arène et dans la galerie |

À noter : **6 Mythiques sur 9 sont des variantes de familles**. Chacune doit garder sa propre « signature » (braises propres à l'objet), sinon on aura l'impression que « Mythique = repeint ».

### 2.6 Divin (9)

| id | Objet | État réel | Manque A / C / S / An | Ce que ressent le joueur | Risque et parade |
|---|---|---|---|---|---|
| `SkyAurora` | Aurore boréale | capacité codée (`AuroraBiome`) ; la lanterne n'a pas de modèle | 0,75 / 0,5 / 0,3 / 0 | « Tout le serveur sous MON aurore. » | faible |
| `PalAuroraSpirit` | Loup de glace | Studio + animations (loup) ; téléportation non codée ; thème glace à refaire (DEC-151) | 1 / 1,5 / 0,3 / 0,25 | « Un loup de givre qui hurle quand je me téléporte. » | faible |
| `SnowmobileAurora` | Motoneige « Feu bleu » | FBX de l'habillage ; thème à refaire | 1 / 0,75 / 0,3 / 0 | « Des flammes bleues qui lèchent la neige. » | **fort** (palier 3) : même parade |
| `LauncherAurora` | Lance-comètes | FBX du kit (M2) ; thème comète | 0,5 / 0,75 / 0,3 / 0 | « Chaque boule devient une comète. » | faible |
| `RideSledAurora`* | Luge d'aurore | rien | 0,4 / 0,4 / 0,3 / 0 | « Ma luge change de couleur sans arrêt. » | moyen |
| `SkisWoodDiv`* | Skis Divins | rien | 0,4 / 0,4 / 0,3 / 0 | « Ivoire nacré, rubans d'aurore. » | moyen |
| `BoardDiv`* | Planche Divine | rien | 0,4 / 0,4 / 0,3 / 0 | idem | moyen |
| `TrailFlakesDiv`* | Traînée Divine | rien | 0 / 0,4 / 0,3 / 0 | « Une traînée d'aurore. » | moyen |
| `AuraFrostDiv`* | Aura Divine | rien | 0 / 0,4 / 0,3 / 0 | « Rubans d'aurore autour de moi. » | moyen |

**Risque principal de la liste** : 5 Divins sur 9 sont des variantes de familles. Un Divin précis sort environ 1 fois sur 180 coffres de l'aurore (5 % ÷ 9) : il ne doit jamais ressembler à « un skin de plus ». Parades :
- la séquence DEC-116 pour chaque Divin ;
- un son propre, plus long ;
- l'annonce au serveur ;
- la couleur qui coule (DEC-149).

Si ce n'est pas assez fort au Play, on peut garder les variantes Divines de la traînée et de l'aura pour les trésors. On passe alors à 7 Divins, et la collection va un peu plus vite (à resimuler).

---

## 3. Revue : ce qui sort, ce qui entre

| Sort de la liste validée | Rareté | Pourquoi | Où il va |
|---|---|---|---|
| `RideSledTrain` (train de luges) | Légendaire | Capacité lourde (convoi de 3 joueurs, +1 place de sac), environ 3 j ; demande d'autres joueurs (D1) | trésors |
| `GearGrapple` (grappin) | Légendaire | Physique et garde anti-triche, environ 2,5 j | trésors |
| `RideDogSled` (traîneau à chiens) | Mythique | Attelage de 4 chiens animés et passager, environ 3 j | trésors |
| `Montgolfiere` | Mythique | Vol à 4 joueurs pendant 2 min, environ 3,5 j | trésors |
| `GearParaglider` (parapente) | Mythique | Vol, garde du serveur, environ 2,5 j | trésors |
| `SpyglassBrass` (longue-vue) | Épique | Capacité peu sensible (« point de rendez-vous ») : un Épique qui risque de décevoir | trésors |
| `PalPtarmigan` (lagopède) | Commun | **Offert** au 1er cadeau (DEC-155) : il reste dans la collection, mais hors des tirages | cadeau |

| Entre | Rareté | Pourquoi |
|---|---|---|
| `RideSledEpic`* (luge Épique) | Épique | Complète la famille luge (Rare → Divin), skin et effets seulement |
| `SnowmobEmber`* (motoneige de braise) | Mythique | Complète la famille motoneige (Épique → Divin), skin et effets seulement |
| `ImpactAvalanche` | Légendaire | Presque fini : le rendu est déjà codé dans `Config/WornFx` |

**Remplaçants de secours** (presque finis, si un objet prend du retard) :
- `ImpactSnowman` (Épique) : il manque seulement son entrée dans `WornFx` ;
- `AuraBlizzard` (Mythique) : rendu codé, capacité « saut » non codée ;
- `PosterAdvert` (Épique) : potion codée (affiche), FBX existant. Elle touche l'argent : resimulation obligatoire.

Les **7 familles validées** restent entières :

| Famille | Rare | Épique | Légendaire | Mythique | Divin |
|---|---|---|---|---|---|
| Lance-boules | – | pin | doré | braise | comètes |
| Motoneige | – | flammes | chromée | braise* | Feu bleu |
| Luge | bois | Épique* | dorée* | braise* | aurore* |
| Skis | bois* | Épique* | feuille d'or | Mythique* | Divin* |
| Planche | – | pin | Légendaire* | Mythique* | Divine* |
| Traînée de flocons | flocons | * | * | * | * |
| Aura de givre | givre | * | * | * | * |

Chaque variante garde **son propre identifiant**. Elle a le même modèle de base, et son skin et ses effets viennent des planches `docs/reports/raretes-reference-2026-12-11/`.

Capacité proposée par famille (une échelle par rareté, jamais d'argent) :
- glisses : vitesse hors course de `RIDE_SPEED` (+5, +10, +15, +20, +25 %), sous le plafond de +50 % de `CapabilityRules` ;
- lance-boules : portée et nombre de boules (déjà dans `Catalog`) ;
- traînées et auras : longueur de la trace (30, 60, 90 et 120 s, d'Épique à Divin), sans vitesse.

---

## 4. Chiffrage total (jours d'agent, estimation non mesurée)

| Bloc | Art | Code | Son | Anim |
|---|---|---|---|---|
| Objets de la liste proposée (65 + lagopède) | 10,7 | 39,4 | 11,6 | 5,75 |
| Systèmes communs (§1) | 1,5 (cartes 512 manquantes) | 24,5 | – | – |
| Limited (§6), séquence DEC-116 comprise | 2,5 | 7,75 | 0,9 | (dans l'Art) |
| **Total liste proposée** | **14,7** | **≈ 72** | **12,5** | **5,75** |
| Pour comparer : liste validée (69) | 14,9 | ≈ 87 | 13,1 | 7,25 |

Hors de ce chiffrage :
- QA : environ 6 j (sécurité de la Remote d'équipement, performances PS5 avec 6 joueurs équipés, chances affichées) ;
- Plays : 1 par vague, environ 30 min (Studio Director) ;
- galerie des trouvailles (chantier à part, DEC-150).

**Capacité** du 14/12 au 12/01 (gel de la liste) : environ 24 jours utiles par agent, avec 20 % de marge pour les fêtes et la limite hebdomadaire.
- **3 agents de code : 72 j.** La liste proposée tient, **sans aucune marge**.
- **2 agents de code : 48 j.** Seul le socle (vagues 1 et 2) tient.
- **Art** : environ 34 j sur la période (10 h par jour), moins 17 j pour le nouveau début. Il reste environ 17 j, pour un besoin de 20 j : il manque environ 3 j. Si l'Art ne suit pas, ce sont les variantes de familles qui attendent.
- **Son** : 12,5 j de création originale. Variante possible : partir de la bibliothèque audio sous licence de Roblox, déjà utilisée pour la navette (`EarlyMoments`), avec une couche courte propre à chaque objet, pour environ 4 j.
- **Plafond d'agents (DEC-071)** : 4 agents en parallèle + l'Art. Le nouveau début occupe déjà 2 Leads et un 3e ou 4e agent jusqu'au 30/12. Trois agents de collection **dépassent le plafond** : c'est au créateur de décider (§10, Q1).

---

## 5. Planning (ordre de travail ; ce qui n'est pas fini le 12/01 sort des tirages, sans risque, par `LaunchPool`)

| Période | Code (2 à 3 agents) | Art (permanent) | Fin de période |
|---|---|---|---|
| **Vague 1** : 14/12 – 23/12 | Équipement, arène en 3D et sons, `RarityFx` sur la collection, `LaunchPool`, drapeaux Companions, Bag et ItemsV7. Compagnons (8, dont le lagopède offert), potions, traînées et auras (familles), pelle, aurore boréale, comète de glace (Limited) | mésange, objets rapportés par la marmotte, lanterne de l'aurore, thème glace du loup, imports des FBX (« oui ») | **Play 1** (23/12) : équiper, voir en 3D, entendre, 2 clients |
| **Vague 2** : 24/12 – 3/01 | Système de glisse, Snowballs, vue à la 1re personne, Snowmobile. Familles luge, planche, skis, lance-boules et motoneige, impacts, fort, cible, `PlayArea` | skins des familles (textures par rareté), thèmes Feu bleu et comètes | **Play 2** (3/01), puis test PS5 du créateur (jalon du 8/01) |
| **Vague 3** : 4/01 – 12/01 | Pose des objets posés, 7 objets posés, 3 émotes, feux d'artifice, appareil photo, pogo, gerbe de glace, planche étoile filante et ciel étoilé (Limited), séquence DEC-116 | animations R15 (émotes, gestes DEC-116), dernières cartes | **Play 3** (12/01), gel de la liste |
| 13/01 – 15/01 | correctifs seulement | – | QA : chances affichées = tirage, performances PS5 ; sortie le 16/01 |

**Ordre de retrait si on prend du retard** (le premier de la liste sort en premier) :
1. ciel étoilé (Limited) ;
2. appareil photo ;
3. igloo ;
4. carrousel ;
5. statue ;
6. émotes ;
7. le reste de la vague 3.

Avec **2 agents**, toute la vague 3 sort : il reste le **socle de 51 objets** (6 / 9 / 9 / 9 / 9 / 9).

Les animations R15 et les sons demandent un envoi manuel du créateur. Il faut les grouper : un envoi par vague.

---

## 6. Limited dès la sortie

**Proposition** : 3 des 5 Limited de DEC-106, ceux qui se voient le plus et coûtent le moins.

| id proposé | Objet | Pourquoi | À produire |
|---|---|---|---|
| `LtdCometIce` | Comète de glace (aura) | La famille aura existe ; effet « caméléon » de la Limited | Code 0,75 · Son 0,3 |
| `LtdBoardShootingStar` | Planche étoile filante | Base de la famille planche + skin Limited. « Elle vole » : je propose un **vol plané de 8 s** (recharge 60 s, hors course), plus simple qu'un vrai vol | Art 0,5 · Code 1,5 · Son 0,3 |
| `LtdSkyStars` | Ciel étoilé (biome du serveur) | Tout le serveur le voit. Règles DEC-106 : étoiles filantes à attraper, 1 coffre du sommet chacune, 3 au plus par ciel, une fois par semaine, sauvegardé ; un seul ciel à la fois | Art 0,5 · Code 2,5 · Son 0,3 (1er à retirer si retard) |
| commun aux 3 | Obtention animée DEC-116 (geste R15 + effets), numéro de série, groupe « Limited numérotés » dans la fenêtre des chances | | Art 1,5 · Code 3 |

Les 2 autres Limited de DEC-106 attendent les trésors : la dameuse de cristal (habillage de dameuse) et le télésiège royal (siège complet à modéliser).

**Taux** : aujourd'hui, `ChestLimitedOneIn` vaut 1 sur 50 000 (pin), 25 000 (alpin), 12 000 (sommet), 6 000 (aurore) **par Limited**. Simulation (`economy_collection_launch_sim.py`, §D, 1er mois) :

| N divisé par | Pin / alpin / sommet / aurore | En avoir un, 1er mois : peu actif / régulier / très actif | En voir un tomber sur son serveur (régulier, 1er mois) | Un Divin précis est … fois plus fréquent |
|---|---|---|---|---|
| 1 (aujourd'hui) | 50 000 / 25 000 / 12 000 / 6 000 | 0,44 % / 1,35 % / 12,8 % | 10 % | 33 |
| **2 (proposé)** | **25 000 / 12 500 / 6 000 / 3 000** | **0,88 % / 2,69 % / 24 %** | **18 %** | **17** |
| 3 (au plus) | 16 666 / 8 333 / 4 000 / 2 000 | 1,31 % / 4,01 % / 33,8 % | 26 % | 11 (limite : 10) |

- **Hypothèses** à remplacer par les chiffres de l'analyste : 6 joueurs par serveur ; 60 % de peu actifs, 30 % de réguliers, 10 % de très actifs ; 2, 7 et 14 h de jeu par semaine.
- **Contrôles** : un Limited précis reste au moins 10 fois plus rare qu'un Divin précis (L1, 17 fois). Le très actif n'a pas les 3 en un mois (0,09 de chaque). Les chances affichées font exactement 100 %.
- **Règles Roblox** :
  - avant l'achat d'un coffre en euros ou en Robux, `PolicyService:GetPolicyInfoForPlayerAsync()` ; si `ArePaidRandomItemsRestricted`, l'achat est masqué (DEC-107 E) ;
  - les Limited sont affichés « 1 sur N » avec leur pourcentage, dans la même table que le tirage (`ChestRules.Odds`), avec la mention « Chances arrondies » ;
  - une ligne disparaît quand le joueur possède déjà ce Limited (jamais de 2e numéro) ;
  - aucun stock (DEC-106, 18:18 UTC).

---

## 7. Premiers coffres (DEC-155)

Proposition de Config pour le Lead (**non appliquée**) :
- `EarlyMoments.Chest.IceFloor = "Legendary"` ;
- 1er cadeau de la 1re semaine (`EconomyProgression.Daily`) : sans coffre, Fête ×2 de 5 min, **lagopède offert** (nouveau champ, comme la radio de `Catalog.Rewards`) ;
- `FirstEverDay1Cents` : **0 (recommandé)** ou 2 000.

Simulation (§E du simulateur, Marcel compté le même jour que le 1er cadeau : cas le plus fort) :

| Point | Résultat |
|---|---|
| Argent sur 30 cadeaux (5 profils) | 307,2 → 310,0 min de recette (+0,9 %). Le pin n'avait aucun argent attendu ; Marcel passe de la table « aurore » à la table « clé » (+2,85 min) |
| Fin du contenu (29 h) | **inchangée** (écart de 0,00 min) ; aucun palier sauté ; pire palier raccourci : 20 % (départ rapide), sous 25 % |
| DEC-120 (liste v7, comme J8) | avance +2,04 → **+2,18 semaines**, sous 2,5 |
| « Chaque cadeau mieux que la veille » | 1er : ×2 + lagopède ; 2e : Épique ou mieux ; 3e : Légendaire ou mieux. La valeur moyenne monte (195 < 317 éclats par doublon) |
| Cagnotte de Steve | 2 000 € affichés (DEC-126) = **3 s de recette** à 13:30 (41 800 €/min), à côté de +209 000 € pour le ×2. **Je propose de la retirer** : elle paraît dérisoire. Steve peut la mentionner dans son mot à la place |
| Doublons | Marcel et le 3e cadeau : 4,1 % ; Marcel et le 2e : 2,2 % ; au moins un doublon parmi les 3 premiers coffres rares : **8,2 %** des joueurs avec la liste de lancement (5,0 % avec la v7) |

**Règle proposée : « premiers coffres sans doublon »**. Le coffre de Marcel et les coffres des 2e et 3e cadeaux tirent seulement parmi les objets **non possédés** de la rareté tirée. Les chances affichées sont calculées sur cette même liste, et la ligne d'en-tête l'annonce : « Objets déjà possédés retirés ». Ce sont des coffres gratuits, donc PolicyService ne s'applique pas, mais l'affichage reste exact. À coder dans `ChestRules` (Lead).

À noter : le 2e cadeau (Épique ou mieux) arrive après le coffre Légendaire de Marcel. Il reste meilleur que le 1er cadeau, mais pas que le coffre de Marcel. Ce n'est pas une règle cassée : Marcel n'est pas un cadeau.

---

## 8. Rythme de collection (simulation)

Commande : `py -3 -I -X utf8 tools/validation/economy_collection_launch_sim.py`, exécutée localement le 2026-12-11.
- Joueur régulier, calendrier v3 (DEC-147), 200 parties.
- Même moteur que `economy_calendar_weeks_sim` : le contrôle K0 donne exactement la même moyenne (45,89 semaines).
- Référence de DEC-120 : 47,44 semaines (liste v7, sans les coffres en plus des cadeaux).

### 8.1 Liste de lancement seule

| Liste | Effectifs C/R/É/L/M/D | Fin moyenne (sem.) | p10 | Possédé sem. 1 / 8 | Avance DEC-120 |
|---|---|---|---|---|---|
| référence v7 | 28/18/25/21/15/8 | 45,9 | 39 | 17 % / 60 % | +1,5 |
| DEC-153 (47) | 12/10/10/7/5/3 | 14,1 | 10 | 36 % / 85 % | **+33,3** |
| DEC-153 + 154 (54) | 12/10/10/10/7/5 | 22,7 | 18 | 31 % / 78 % | +24,7 |
| validée (69) | 12/11/13/13/11/9 | 41,1 | 35 | 25 % / 65 % | +6,3 |
| **proposée (65)** | **11/11/13/12/9/9** | **38,6** | **32** | **26 % / 68 %** | **+8,8** |
| socle (51) | 6/9/9/9/9/9 | 37,6 | 32 | 29 % / 67 % | +9,9 |

**Ce qui fixe la durée, ce sont les Divins** : les familles portent les Divins de 3 à 9, et c'est ce qui sauve le rythme. Avec 3 Divins, la collection était finie en 14 semaines. Retirer des Communs ou des Rares ne change presque rien (socle : −1 semaine).

### 8.2 Avec la mise à jour « trésors »

À la semaine U, le catalogue complet entre dans les tirages et à l'atelier : 135 objets (v8 + les 20 nouveaux identifiants), dont 13 Divins.
- Pour U = 2, 4, 6 et 8 : **0 joueur sur 200** a fini la liste de lancement avant les trésors.
- Le joueur garde ses éclats : environ 1 400 à U = 6.
- La collection complète prend 68 à 69 semaines, soit **21 semaines plus lente** que la référence. G2 tient (aucune avance).
- Il faut que les trésors arrivent **avant la semaine 32** (10 % des réguliers ont fini la liste proposée à la semaine 32).

**Alerte pour la mise à jour « trésors »** : avec 13 Divins, un régulier ne finit plus la collection en un an (p90 : 76 semaines). La règle « tout en un an » de COFFRES_V7 ne tiendrait plus. Les effectifs des trésors sont à resimuler à ce moment-là.

### 8.3 Si le créateur veut DEC-120 à la lettre (option B, non recommandée)

Les chances par rareté ne changent pas. Seul le prix de l'atelier change, **pendant le lancement seulement** : c'est le levier « doublons convertis en éclats ».

| Liste | Atelier = 4 doublons (aujourd'hui) | 5 | 6 | 8 |
|---|---|---|---|---|
| validée | +6,3 | **+1,8** | −2,1 | −7,6 |
| proposée | +8,8 | +4,9 | **+1,3** | −4,9 |

Avec la liste proposée, il faudrait `CraftShards` = 6 doublons (Commun 30, Rare 150, Épique 360, Légendaire 900, Mythique 2 400, Divin 6 000), puis retour à 4 avec les trésors.
- Je ne le recommande pas : l'atelier devient 50 % plus cher, alors que personne ne finit avant les trésors (§8.2).
- Garde à mettre à la place : **la mise à jour « trésors » avant la semaine 30**.

---

## 9. Retirer des tirages sans perdre les identifiants : `LaunchPool`

Proposition pour le Lead (`Config/Catalog`, forme du Lead ; liste : créateur ; valeurs : économie) :

1. **`Catalog.LaunchPool : { string }`** : la liste des identifiants **tirables**. Un objet de `Catalog.Items` qui n'est pas dans la liste est « à venir ». Il garde son rang dans `Order`, son bit de sauvegarde et sa fiche `ById`. Drapeau `Features.LaunchPool = true` à la sortie. À la mise à jour « trésors », on élargit la liste ou on éteint le drapeau.
2. **Un seul endroit qui filtre** : `ChestRules.Odds` construit la table à partir des objets du pool. Le nombre `n(r)` d'objets par rareté est **compté dans le pool**, jamais pris dans une constante, et la même table sert à l'affichage et au tirage (règle Roblox). Le pool filtre aussi : la vitrine, l'atelier, la fenêtre « Détails » des chances, les coffres de glace et le choix des cadeaux. `EconomyShop.ItemsPerRarity` devient égal aux effectifs du pool (contrôle LiveChecks).
3. **Objet à venir** : il n'est ni tiré, ni en vitrine, ni à l'atelier. Il n'apparaît pas dans les chances. Dans l'album, il peut s'afficher en silhouette « Arrive avec les trésors », comme une annonce honnête et jamais comme un « presque gagné ». Un objet à venir déjà possédé (aucun profil réel aujourd'hui : drapeaux éteints) **reste possédé**.
4. **« 100 % fini » contrôlé** : un `LiveChecks.LaunchPoolComplete` vérifie, pour chaque objet du pool :
   - modèle présent dans `MET_Assets` (ou hôte d'effet pour les traînées et auras) ;
   - identifiant de son non vide ;
   - animations présentes pour les émotes et les gestes ;
   - hôte `RarityFx` connu ;
   - capacité enregistrée par un service.

   Un objet incomplet fait **échouer le contrôle**, jamais le jeu : le Lead le retire du pool.
5. **Identifiants neufs** à ajouter **à la fin** de `Order` (jamais réutiliser un rang), 16 caractères au plus :
   - mésange, émotes et jeux de neige : `PalTit`, `EmoteSnowAngel`, `EmoteBellySlide`, `SnowFort`, `SnowTarget` ;
   - luges : `RideSledEpic`, `RideSledGold`, `RideSledEmber`, `RideSledAurora` ;
   - motoneige : `SnowmobEmber` ;
   - skis : `SkisWoodRare`, `SkisWoodEpic`, `SkisWoodMyth`, `SkisWoodDiv` ;
   - planches : `BoardLegend`, `BoardMyth`, `BoardDiv` ;
   - traînées : `TrailFlakesEpic`, `TrailFlakesLeg`, `TrailFlakesMyth`, `TrailFlakesDiv` ;
   - auras : `AuraFrostEpic`, `AuraFrostLeg`, `AuraFrostMyth`, `AuraFrostDiv` ;
   - Limited : `LtdCometIce`, `LtdBoardShootingStar`, `LtdSkyStars`.

   Au total, 28 rangs (125 à 152). Les rangs 125 à 151 de COLLECTION_V8_PROPOSITION étaient une proposition : ils sont à renuméroter. Le pire cas de sauvegarde est à refaire par le Lead (budget de 24 576 octets).

Valeurs de Config proposées (pour le Lead, **après** l'accord du créateur) :
- `EconomyShop.ChestLimitedIds = { "LtdCometIce", "LtdBoardShootingStar", "LtdSkyStars" }` ;
- `ChestLimitedOneIn = { Pine = 25_000, Alpine = 12_500, Summit = 6_000, Glow = 3_000 }` ;
- `ItemsPerRarity = 11 / 11 / 13 / 12 / 9 / 9` ;
- `EarlyMoments.Chest.IceFloor = "Legendary"` ;
- 1er cadeau du §7.

**Simulateurs à mettre à jour dans le même lot** (sinon ils passent au rouge, c'est voulu) :
- `economy_chest_launch_sim.py` : K6 (115 objets) et tables D (5 Limited) ;
- `economy_chest_v7_sim.py` : effectifs ;
- `economy_limited_sim.py` : N et 3 Limited ;
- `economy_daily_gifts_sim.py` : J1 (cadeau 1) et J3 (`WELCOME_CHEST_FLOOR`) ;
- `economy_calendar_weeks_sim.py` : K1 (cadeau 1) ;
- `economy_collection_launch_sim.py` : K1 contre le pool ;
- `CHANCES_PAR_OBJET.md` : tables.

---

## 10. Questions pour le créateur

1. **Q1. Agents** : la liste proposée demande 3 agents de code jusqu'au 12/01, en plus du nouveau début. Cela dépasse le plafond de 4 (DEC-071). On relève le plafond, ou on sort avec le socle (51 objets) et la vague 3 arrive dans les premières semaines ?
2. **Q2. Revue** : d'accord pour sortir les 6 objets (train de luges, grappin, traîneau à chiens, montgolfière, parapente, longue-vue) et ajouter la luge Épique, la motoneige de braise et l'impact avalanche ?
3. **Q3. Motoneige** : 4 habillages sont tirables dès le coffre de bienvenue, alors que la motoneige s'ouvre au palier 3 (environ 1 h, DEC-120). Proposition : **posséder un habillage débloque la motoneige tout de suite**, comme le pack Pionnier. Sinon, ces 4 objets risquent de décevoir.
4. **Q4. Skis et traînée** : les skis de Steve (R → Divin) et sa traînée de poudreuse sont des cadeaux du calendrier, jamais en coffre (DEC-147). Les familles « skis » et « traînée de flocons » des coffres doivent avoir une autre base et un autre motif. D'accord ?
5. **Q5. Limited** : comète de glace, planche étoile filante (vol plané de 8 s) et ciel étoilé, avec N divisé par 2 (1 sur 3 000 dans le coffre de l'aurore) ?
6. **Q6. Premiers coffres** : d'accord pour la règle « sans doublon » des 3 premiers coffres rares, et pour retirer la cagnotte de Steve ?
7. **Q7. Date des trésors** : avant la semaine 30 (environ mi-août), au lieu de toucher à l'atelier ?
8. **Q8. Sons** : 68 sons originaux, ou une base tirée de la bibliothèque sous licence de Roblox avec une couche propre à chaque objet ? Dans les deux cas, il faut désigner qui les fait (aucun agent n'a le son).
9. **Q9. Objets posés** : `StationModels` est-il allumé à la sortie ? Sinon, les 7 objets posés de la vague 3 sortent des tirages ou passent par la galerie.

---

## 11. Critères d'acceptation (quand la proposition sera validée)

- [ ] Chaque objet du pool passe `LiveChecks.LaunchPoolComplete` : modèle, effets de rareté, son, animation, capacité.
- [ ] 1 000 000 de tirages simulés par `ChestRules.Draw` (spec) ne donnent aucun objet hors du pool ; les chances affichées sont égales à celles du tirage et font 100 %.
- [ ] `ItemsPerRarity` = effectifs du pool (contrôle K1 de `economy_collection_launch_sim.py`) ; tous les simulateurs `economy*.py` sont verts dans le même commit.
- [ ] Un profil qui possède un objet « à venir » le garde après chargement, et ne le tire jamais.
- [ ] Le coffre de Marcel et les coffres des 2e et 3e cadeaux ne donnent jamais un objet déjà possédé (spec, 10 000 profils) ; leur fenêtre de chances affiche « Objets déjà possédés retirés ».
- [ ] Un Limited tiré joue la séquence DEC-116, que l'on peut passer, avec « Réduire les mouvements » respecté et sans flash rapide (DEC-122).
- [ ] Achat de coffre masqué quand `ArePaidRandomItemsRestricted` est vrai (test en Studio avec une politique simulée).
- [ ] Play à 2 clients : le 2e joueur voit le compagnon, la glisse, la traînée, l'aura, le lance-boules et l'objet posé du 1er.
- [ ] Aucun objet du pool ne change le solde, la recette, la renommée ni l'XP (10 min avec et sans chaque objet, recettes identiques).
- [ ] Performances PS5 : 6 joueurs équipés (compagnon, traînée, aura, glisse) dans une même vue, à 60 images par seconde (QA).
