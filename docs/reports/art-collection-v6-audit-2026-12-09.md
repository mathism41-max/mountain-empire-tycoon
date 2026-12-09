# Audit des modèles de la collection v6 (2026-12-09)

Agent Art (DEC-088). Sources : `src/shared/Config/Catalog.luau` (113 objets, ordre `ORDER`), noms de `src/client/UI/Strings.luau`, descriptions de `docs/design/ECONOMIE_BOUTIQUE_V2.md` §17.4, fichiers de `assets/models/` et fiches d'import de `docs/reports/`.

Statuts : **existe déjà** (chemin dans `assets/` ou nom dans `MET_Assets`) ; **à adapter** (un maillage existant sert de base) ; **à modéliser** ; **pas de modèle** (image, texte, animation ou particules). « Importé » renvoie à une fiche d'import validée ; rien de ce qui est noté « non importé » n'a été vérifié en jeu. Les 12 objets du lot 1 gardent leur statut d'origine, avec la mention « Lot 1 livré ».

| # | Id | Nom | Catégorie | Rareté | Emplacement | Statut | Source, remarque |
|---|---|---|---|---|---|---|---|
| 1 | `PalPtarmigan` | Lagopède des neiges | Compagnon | Commun | Companion | existe déjà | `assets/models/companions/ptarmigan.fbx`, `MET_Assets.Companions` (importé, v378). |
| 2 | `PalStoat` | Hermine | Compagnon | Commun | Companion | existe déjà | `assets/models/companions/ermine.fbx`, `MET_Assets.Companions` (importé, v378). |
| 3 | `BenchCastIron` | Banc de fonte | Décor | Commun | Bench | existe déjà | `assets/models/kit_street/bench_cast.fbx`, `MET_KitStreet_Bench_Cast` (importé, v347), 7 × 3,72 × 2,53 : tient dans 7 × 4 × 5. |
| 4 | `LampCrown` | Lampadaire à couronne | Décor | Commun | Lamp | à adapter | Depuis `assets/models/catalog/decor_lampcrown.fbx` (Légendaire v5), ramené à l'aspect Commun. **Lot 1 livré** : `assets/models/collection/lampcrown.fbx` (exécuté localement, non importé). |
| 5 | `PathLightLantern` | Borne-lanterne | Décor | Commun | PathLight | à modéliser | Base de comparaison `assets/models/decor/bollard_light.fbx`. **Lot 1 livré** : `assets/models/collection/pathlightlantern.fbx` (exécuté localement, non importé). |
| 6 | `LightsGolden` | Guirlandes d'étoiles | Décor | Commun | Garland | à adapter | Depuis `assets/models/catalog/decor_garland_star.fbx`, étoiles en laiton sans scintillement. **Lot 1 livré** : `assets/models/collection/lightsgolden.fbx` (exécuté localement, non importé). |
| 7 | `DeckchairPlaid` | Transat au plaid | Décor | Commun | Deckchair | à adapter | `assets/models/catalog/decor_deckchair_plaid.fbx` (V1 importé, v358, 2,32 × 2,88 × 4,24) ; prestige 5 au-dessus du palier Commun (1 à 3) : simplifier le plaid (une matière, sans frange). **Lot 2 livré** : `assets/models/collection/deckchairplaid.fbx` (exécuté localement, non importé). |
| 8 | `ParasolStripe` | Parasol à rayures | Décor | Commun | Parasol | à modéliser | Base de comparaison `assets/models/decor/parasol.fbx`. **Lot 1 livré** : `assets/models/collection/parasolstripe.fbx` (exécuté localement, non importé). |
| 9 | `FlagGold` | Drapeau brodé | Décor | Commun | Flag | à adapter | Depuis `assets/models/catalog/decor_flagpole_goldtop.fbx`, broderie crème au lieu de l'or. **Lot 1 livré** : `assets/models/collection/flaggold.fbx` (exécuté localement, non importé). |
| 10 | `ArchLantern` | Arche aux lanternes | Décor | Commun | Arch | à adapter | Depuis `assets/models/catalog/landmark_welcomearch_lantern.fbx`, lanternes sans lumière. **Lot 1 livré** : `assets/models/collection/archlantern.fbx` (exécuté localement, non importé). |
| 11 | `SkiRackPainted` | Râtelier aux skis peints | Décor | Commun | SmallDecor | à modéliser | Base de comparaison `assets/models/decor/ski_rack.fbx`. **Lot 1 livré** : `assets/models/collection/skirackpainted.fbx` (exécuté localement, non importé). |
| 12 | `FirRibbon` | Sapin enrubanné | Décor | Commun | Fir | existe déjà | `assets/models/catalog/decor_firsmall_ribbon.fbx` (5,77 × 10,96 × 6,01, tient dans 9 × 9 × 18), **non importé**. |
| 13 | `RentalShutRed` | Location aux volets rouges | Façade | Commun | Facade | à adapter | Volets rouges sur la Location : recoloration des volets existants dans la finition Studio (aucun FBX) ; un habillage FBX seulement si les volets ne sont pas des MeshParts séparées. **Lot 2 livré** : habillage FBX (la Location n'a pas de volets) : `assets/models/collection/rentalshutred_l1.fbx` et `rentalshutred_l2.fbx` (exécuté localement, non importé). |
| 14 | `CafeAwnStripe` | Café à l'auvent rayé | Façade | Commun | Facade | existe déjà | `assets/models/kit_village/awning_8.fbx`, `MET_KitV_Awning_8` (importé) : pose et couleurs des rayures à régler sur le café. |
| 15 | `RestoChalet` | Restaurant à la fresque | Façade | Commun | Facade | à adapter | Depuis `assets/models/catalog/facade_restochalet.fbx` (Légendaire v5), fresque peinte sans or. **Lot 1 livré** : `assets/models/collection/restochalet.fbx` (exécuté localement, non importé). |
| 16 | `InnGoldSign` | Auberge à l'enseigne | Façade | Commun | Facade | à adapter | Depuis `assets/models/catalog/facade_inngoldsign.fbx` (Légendaire v5), enseigne de bois sur potence de fer. **Lot 1 livré** : `assets/models/collection/inngoldsign.fbx` (exécuté localement, non importé). |
| 17 | `PinFlake` | Pin's flocon | Pin's | Commun | Badge | à modéliser | Un seul maillage de pin's partagé par les 4 pin's ; motif **en relief**, aucune image. **Lot 3 livré** : kit `assets/models/collection/pinkit.fbx` → `MET_Collection_PinFlake` (318 triangles) (exécuté localement, non importé). |
| 18 | `PinChamois` | Pin's chamois | Pin's | Commun | Badge | à modéliser | Même maillage que PinFlake, chamois en relief. **Lot 3 livré** : kit `pinkit.fbx` → `MET_Collection_PinChamois` (258 triangles) (exécuté localement, non importé). |
| 19 | `PinChairlift` | Pin's du télésiège d'Émile | Pin's | Commun | Badge | à modéliser | Même maillage que PinFlake, télésiège d'Émile en relief, sans marque. **Lot 3 livré** : kit `pinkit.fbx` → `MET_Collection_PinChairlift` (246 triangles) (exécuté localement, non importé). |
| 20 | `PinEdelweiss` | Pin's edelweiss | Pin's | Commun | Badge | à modéliser | Même maillage que PinFlake, edelweiss en relief. **Lot 3 livré** : kit `pinkit.fbx` → `MET_Collection_PinEdelweiss` (322 triangles) (exécuté localement, non importé). |
| 21 | `StickerPeak` | Autocollant « Sommet » | Autocollant | Commun | Badge | pas de modèle | Image seule (Decal posé sur le badge ou le sac). |
| 22 | `StickerGroomer` | Autocollant « Dameuse » | Autocollant | Commun | Badge | pas de modèle | Image seule, dameuse sans marque. |
| 23 | `StickerCocoa` | Autocollant « Chocolat chaud » | Autocollant | Commun | Badge | pas de modèle | Image seule. |
| 24 | `StickerHeart` | Autocollant « Cœur des neiges » | Autocollant | Commun | Badge | pas de modèle | Image seule. |
| 25 | `EmoteWave` | Salut de la moufle | Émote | Commun | Emote | pas de modèle | Animation. |
| 26 | `EmoteThumb` | Pouce levé | Émote | Commun | Emote | pas de modèle | Animation. |
| 27 | `EmoteRubHands` | Se frotter les mains | Émote | Commun | Emote | pas de modèle | Animation. |
| 28 | `TitleSunday` | « Skieur du dimanche » | Titre | Commun | Title | pas de modèle | Texte. |
| 29 | `TitleMarmot` | « Ami des marmottes » | Titre | Commun | Title | pas de modèle | Texte. |
| 30 | `TitleCocoa` | « Buveur de chocolat » | Titre | Commun | Title | pas de modèle | Texte. |
| 31 | `PalMarmot` | Marmotte | Compagnon | Rare | Companion | existe déjà | `assets/models/companions/marmot.fbx`, `MET_Assets.Companions` (importé, v378). |
| 32 | `PalMarmotBeanie` | Marmotte au bonnet tricoté | Compagnon | Rare | Companion | à adapter | `marmot.fbx` + petit bonnet tricoté (réduction de `assets/models/catalog/acc_beaniepompom.fbx`) en MeshPart de laine. |
| 33 | `RideSledWood` | Luge en bois | Glisse | Rare | Ride | existe déjà | `assets/models/glisse/luge_a.fbx`, `MET_Glisse_Luge_A` (importé, v378). |
| 34 | `RideSledRed` | Luge à patins rouges | Glisse | Rare | Ride | à adapter | `luge_a.fbx` : patins recolorés en rouge dans la finition (même maillage). |
| 35 | `BeaniePompom` | Bonnet à pompon | Tenue | Rare | Head | existe déjà | `assets/models/catalog/acc_beaniepompom.fbx` (1,53 × 1,29 × 1,53), **non importé**. |
| 36 | `BeanieNordic` | Bonnet à flocons | Tenue | Rare | Head | à adapter | Maillage de BeaniePompom + image à flocons. |
| 37 | `BeanieEarflap` | Bonnet à oreillettes | Tenue | Rare | Head | à modéliser | Bonnet à oreillettes et cordons (laine). |
| 38 | `ScarfStripe` | Écharpe rayée | Tenue | Rare | Neck | existe déjà | `assets/models/catalog/acc_scarfstripe.fbx` (1,66 × 0,45 × 1,78), **non importé**. |
| 39 | `ScarfTartan` | Écharpe écossaise | Tenue | Rare | Neck | à adapter | Maillage de ScarfStripe + image tartan (motif inventé). |
| 40 | `MittensKnit` | Moufles à flocon | Tenue | Rare | Hands | à modéliser | Paire de moufles (2 accessoires de main), laine avec flocon **en relief** (aucune image). **Lot 3 livré** : kit `assets/models/collection/mittenskit.fbx` → `MET_Collection_MittensKnit` (1 072 triangles) (exécuté localement, non importé). |
| 41 | `MittensLeather` | Moufles de cuir fourrées | Tenue | Rare | Hands | à adapter | Depuis MittensKnit : matière cuir + revers de fourrure. **Lot 3 livré** : kit `mittenskit.fbx` → `MET_Collection_MittensLeather` (856 triangles) (exécuté localement, non importé). |
| 42 | `GogglesRetro` | Lunettes de glacier | Tenue | Rare | Face | à modéliser | Lunettes de glacier (verres ronds, œillères de cuir). |
| 43 | `GogglesAmber` | Lunettes ambrées | Tenue | Rare | Face | à adapter | `assets/models/characters/char_goggles.fbx` : verres ambrés. |
| 44 | `TrailFlakes` | Traîne de flocons | Effet | Rare | Effect | pas de modèle | Particules. |
| 45 | `TrailBlueMist` | Brume bleutée | Effet | Rare | Effect | pas de modèle | Particules. |
| 46 | `TrailStars` | Traîne d'étoiles | Effet | Rare | Effect | pas de modèle | Particules. |
| 47 | `DanceChamois` | Danse du chamois | Danse | Rare | Emote | pas de modèle | Animation. |
| 48 | `DanceWaltz` | Valse des moufles | Danse | Rare | Emote | pas de modèle | Animation. |
| 49 | `DanceJig` | Gigue du bûcheron | Danse | Rare | Emote | pas de modèle | Animation. |
| 50 | `GadgetThermos` | Thermos | Gadget | Rare | Instant | à adapter | `assets/models/tree/tea_thermos.fbx`, `MET_Tree_TeaThermos` (importé, v324, 2 × 4,98 × 2) : version tenue en main, environ 1,2 stud. |
| 51 | `GadgetShovel` | Pelle à igloo | Gadget | Rare | Instant | à modéliser | Pelle à igloo (manche bois, pelle métal) ; le petit mur de neige peut reprendre `assets/models/decor/packed_snow.fbx`. |
| 52 | `SnowmanSkier` | Bonhomme skieur | Décor | Rare | Snowman | à modéliser | Base de comparaison `assets/models/decor/snowman.fbx`. **Lot 1 livré** : `assets/models/collection/snowmanskier.fbx` (exécuté localement, non importé). |
| 53 | `SnowmanFamily` | Famille de bonshommes | Décor | Rare | Snowman | à modéliser | Trois bonshommes, laine rouge et crème. **Lot 1 livré** : `assets/models/collection/snowmanfamily.fbx` (exécuté localement, non importé). |
| 54 | `BigFirWool` | Grand sapin aux nœuds de laine | Décor | Rare | BigFir | à modéliser | Base de comparaison `assets/models/vegetation/fir_l.fbx`. **Lot 1 livré** : `assets/models/collection/bigfirwool.fbx` (exécuté localement, non importé). |
| 55 | `PalOwlSnowy` | Chouette harfang | Compagnon | Épique | Companion | existe déjà | `assets/models/companions/owl.fbx`, `MET_Assets.Companions` (importé, v378). |
| 56 | `PalOwlLantern` | Chouette à la lanterne | Compagnon | Épique | Companion | à adapter | `owl.fbx` + lanterne de laiton tenue (réduction de `assets/models/kit_story/lanternbrass.fbx`), sans PointLight. |
| 57 | `RideBoardPine` | Snowboard de pin | Glisse | Épique | Ride | existe déjà | `assets/models/glisse/snowboard_a.fbx`, `MET_Glisse_Snowboard_A` (importé, v378). |
| 58 | `RideBoardCarved` | Snowboard gravé | Glisse | Épique | Ride | à adapter | `snowboard_a.fbx` + image gravée sur le dessus. |
| 59 | `HatFur` | Chapka | Tenue | Épique | Head | existe déjà | `assets/models/catalog/acc_hatfur.fbx`, `MET_Acc_HatFur` (importé, v358). |
| 60 | `PackGuide` | Sac de guide | Tenue | Épique | Back | à modéliser | Un sac à dos commun aux 3 sacs + corde de guide. **Lot 3 livré** : kit `assets/models/collection/packkit.fbx` → `MET_Collection_PackGuide` (1 048 triangles) (exécuté localement, non importé). |
| 61 | `PackSnowshoe` | Sac aux raquettes | Tenue | Épique | Back | à modéliser | Sac commun + paire de raquettes. **Lot 3 livré** : kit `packkit.fbx` → `MET_Collection_PackSnowshoe` (1 196 triangles) (exécuté localement, non importé). |
| 62 | `PackIceAxe` | Sac au piolet | Tenue | Épique | Back | à modéliser | Sac commun + piolet. **Lot 3 livré** : kit `packkit.fbx` → `MET_Collection_PackIceAxe` (766 triangles) (exécuté localement, non importé). |
| 63 | `SprayIce` | Gerbe de glace | Effet | Épique | Effect | pas de modèle | Particules. |
| 64 | `SprayStars` | Gerbe d'étoiles | Effet | Épique | Effect | pas de modèle | Particules. |
| 65 | `EmoteCocoa` | Chocolat partagé | Émote | Épique | Emote | pas de modèle | Animation ; la tasse peut reprendre une tasse des kits existants. |
| 66 | `EmoteSnowman` | Bonhomme express | Émote | Épique | Emote | pas de modèle | Animation ; le repère posé peut reprendre `assets/models/decor/snowman.fbx`. |
| 67 | `GadgetCamera` | Appareil photo | Gadget | Épique | Instant | à adapter | `assets/models/tree/photo_tripod.fbx`, `MET_Tree_PhotoTripod` (importé, v324) : appareil seul, tenu en main. |
| 68 | `GadgetCowbell` | Clarine | Gadget | Épique | Instant | à adapter | `assets/models/kit_shop/cowbells_8.fbx`, `MET_KitShop_CowBells_8` (importé, v340) : une seule clarine avec sa courroie. |
| 69 | `LauncherPine` | Lance-boules en pin | Gadget | Épique | Hold | à modéliser | Lance-boules en pin : maillage de base des 5 lance-boules (4 matières : pin, fer, fer forgé, pierre). **Lot 3 livré** : kit `assets/models/collection/launcherkit.fbx` → `MET_Collection_LauncherPine` (1 276 triangles) (exécuté localement, non importé). |
| 70 | `IglooLantern` | Igloo aux lanternes | Décor | Épique | Igloo | à adapter | `assets/models/decor/garden_igloo_a.fbx`, `MET_Decor_GardenIgloo_A` (importé, v384, 7,69 × 5,9 × 10,06) + lanternes, lueur Neon, aucune PointLight. **Lot 2 livré** : `assets/models/collection/igloolantern.fbx` (exécuté localement, non importé). |
| 71 | `IglooForged` | Igloo à la porte forgée | Décor | Épique | Igloo | à adapter | `garden_igloo_a.fbx` + porte en fer forgé. **Lot 2 livré** : `assets/models/collection/iglooforged.fbx` (exécuté localement, non importé). |
| 72 | `BigFirLantern` | Grand sapin aux lanternes | Décor | Épique | BigFir | à adapter | Silhouette de BigFirWool (lot 1) + lanternes de fer, lueur Neon. **Lot 2 livré** : `assets/models/collection/bigfirlantern.fbx` (exécuté localement, non importé). |
| 73 | `PalFoxGold` | Renard au collier d'or | Compagnon | Légendaire | Companion | existe déjà | `assets/models/companions/fox.fbx`, `MET_Assets.Companions` (importé, v378). |
| 74 | `SkisGoldLeaf` | Skis à la feuille d'or | Glisse | Légendaire | Ride | existe déjà | `assets/models/catalog/skis_gold_kit.fbx`, **non importé**. |
| 75 | `SkisIvoryGold` | Skis ivoire et or | Glisse | Légendaire | Ride | existe déjà | `skis_gold_kit.fbx` + image ivoire et or, **non importé**. |
| 76 | `StatueChamois` | Statue d'or du chamois | Monument | Légendaire | Monument | à modéliser | Statue d'or du chamois sur socle de pierre (forme organique : à évaluer, voir limites). **Lot 2 livré** : `assets/models/collection/statuechamois.fbx` (silhouette stylisée, voir limites de la fiche) (exécuté localement, non importé). |
| 77 | `ClockAutomaton` | Horloge aux automates | Monument | Légendaire | Monument | à modéliser | Horloge aux automates ; le cadran peut reprendre `assets/models/kit_town/clock_face.fbx`. **Lot 2 livré** : `assets/models/collection/clockautomaton.fbx` (exécuté localement, non importé). |
| 78 | `FirGoldStar` | Grand sapin à l'étoile d'or | Monument | Légendaire | Monument | existe déjà | `assets/models/catalog/decor_firgoldstar.fbx` (14,41 × 31,17 × 14,62, tient dans 24 × 24 × 40), **non importé**. |
| 79 | `Carousel` | Carrousel de chevaux de bois | Monument | Légendaire | Monument | à modéliser | Carrousel de chevaux de bois (6 places). **Lot 2 livré** : `assets/models/collection/carousel.fbx` (exécuté localement, non importé). |
| 80 | `CoatLoden` | Manteau de guide 1960 | Tenue | Légendaire | Body | existe déjà | Bâton `assets/models/catalog/acc_guidestaff.fbx` (non importé) ; le manteau est un vêtement 2D (Shirt/Pants), sans maillage. |
| 81 | `HatTyrol` | Chapeau tyrolien à l'edelweiss d'or | Tenue | Légendaire | Head | existe déjà | `assets/models/catalog/acc_hattyrol.fbx`, **non importé**. |
| 82 | `FireGolden` | Feu d'artifice doré | Effet | Légendaire | Effect | pas de modèle | Particules. |
| 83 | `FireGoldComet` | Feu des comètes d'or | Effet | Légendaire | Effect | pas de modèle | Particules. |
| 84 | `EmoteGoldRain` | Pluie d'or | Émote | Légendaire | Emote | pas de modèle | Animation et particules. |
| 85 | `TitleKeeper` | « Gardien de la vallée » | Titre | Légendaire | Title | pas de modèle | Texte. |
| 86 | `GadgetSkyLantern` | Lanterne volante | Gadget | Légendaire | Instant | à modéliser | Lanterne volante de papier (lueur Neon). |
| 87 | `HornGold` | Cor des Alpes doré | Gadget | Légendaire | Instant | à modéliser | Cor des Alpes (long tube bois, pavillon et bagues d'or). |
| 88 | `LauncherGold` | Lance-boules doré | Gadget | Légendaire | Hold | à adapter | Depuis LauncherPine : matières or et laiton (recoloration du kit, aucun nouvel envoi). **Lot 3 livré** : kit `launcherkit.fbx` → `MET_Collection_LauncherGold` (1 276 triangles) (exécuté localement, non importé). |
| 89 | `PalChamoisEmber` | Chamois de braise | Compagnon | Mythique | Companion | existe déjà | `assets/models/companions/ember_chamois.fbx`, `MET_Assets.Companions` (importé, v378). |
| 90 | `RideDogSled` | Traîneau à chiens | Glisse | Mythique | Ride | existe déjà | `assets/models/glisse/dogsled_a.fbx`, `MET_Glisse_DogSled_A` (importé, v378). |
| 91 | `Montgolfiere` | Montgolfière captive | Monument | Mythique | Monument | à modéliser | Montgolfière captive (enveloppe, nacelle, amarres). |
| 92 | `BrazierSummit` | Grand brasero | Monument | Mythique | Monument | à modéliser | Grand brasero de pierre et fer. |
| 93 | `ForgeEmber` | Forge de braise | Monument | Mythique | Monument | à modéliser | Forge de braise (enclume, foyer, soufflet). |
| 94 | `SnowWheel` | Grande roue des neiges | Monument | Mythique | Monument | à modéliser | Grande roue des neiges (6 nacelles). |
| 95 | `CrownRockCrystal` | Couronne des cimes | Tenue | Mythique | Head | à modéliser | Couronne des cimes. |
| 96 | `BootsEmber` | Bottes de braise | Tenue | Mythique | Feet | à modéliser | Paire de bottes de braise. |
| 97 | `LandEmber` | Réception de braises | Effet | Mythique | Effect | pas de modèle | Particules. |
| 98 | `GadgetTorch` | Torche des flambeaux | Gadget | Mythique | Hold | à adapter | `assets/models/kit_slope/torch_a.fbx`, `MET_KitSlope_Torch_A` (1,84 × 7,3 × 1,84) raccourcie à une torche tenue (environ 3 studs). |
| 99 | `GadgetCompass` | Boussole des sommets | Gadget | Mythique | Instant | à modéliser | Boussole de laiton. |
| 100 | `LauncherEmber` | Lance-boules de braise | Gadget | Mythique | Hold | à adapter | Depuis LauncherPine : matières braise. Lot 4 : variante du kit `launcherkit.fbx` (recoloration, aucun nouvel envoi). |
| 101 | `PalAuroraSpirit` | Esprit de l'aurore | Compagnon | Divin | Companion | existe déjà | `assets/models/companions/aurora_wolf.fbx`, `MET_Assets.Companions` (importé, v378). |
| 102 | `SnowmobileAurora` | Motoneige de l'aurore | Glisse | Divin | Ride | à adapter | `assets/models/vehicles/snowmobile.fbx`, `MET_Vehicle_Snowmobile` (importé, v370) : carénage aux couleurs de l'aurore. |
| 103 | `AuroraSpire` | Flèche de l'aurore | Monument | Divin | Monument | à modéliser | Flèche de l'aurore. |
| 104 | `CapeAurora` | Cape de l'aurore | Tenue | Divin | Back | à modéliser | Cape (maillage souple, une matière). |
| 105 | `GadgetAuroraWand` | Baguette d'aurore | Gadget | Divin | Instant | à modéliser | Baguette d'aurore. |
| 106 | `LauncherAurora` | Lance-boules de l'aurore | Gadget | Divin | Hold | à adapter | Depuis LauncherPine : matières aurore. Lot 4 : ailes, auréole et pièce `_Aurora` en plus (nouveau groupe du kit). |
| 107 | `LtdNoelLauncher` | Lance-boules de la nuit de Noël | Gadget | Limited | Hold | à adapter | Depuis LauncherPine : fer noirci irisé, étoile de cristal, houx rouge et vert. **Lot 3 livré** : kit `launcherkit.fbx` (groupe `Noel`) → `MET_Collection_LtdNoelLauncher` (1 748 triangles) (exécuté localement, non importé). |
| 108 | `LtdNoelSleigh` | Traîneau de la nuit de Noël | Monument | Limited | Monument | à modéliser | Traîneau de la nuit de Noël (4 places). **Lot 2 livré** : `assets/models/collection/ltdnoelsleigh.fbx` (exécuté localement, non importé). |
| 109 | `LtdCarnivalMask` | Masque du carnaval | Tenue | Limited | Face | à modéliser | Masque du carnaval. |
| 110 | `LtdCarnivalFloat` | Char du carnaval | Monument | Limited | Monument | à modéliser | Char du carnaval (4 places). |
| 111 | `SecretLantern` | Lanterne d'Émile | Secret | Divin | Hold | à adapter | `assets/models/kit_story/lanternbrass.fbx`, `MET_Story_LanternBrass` (0,72 × 1,47 × 0,72), **non importé** : version tenue. |
| 112 | `SecretSnowGlobe` | Boule à neige de la vallée | Secret | Divin | Instant | à modéliser | Boule à neige de la vallée. |
| 113 | `SecretIceKey` | Clé de glace | Secret | Divin | Instant | à modéliser | Clé de glace. |

## Totaux par statut

| Statut | Objets | Livrés au lot 1 | Livrés au lot 2 | Livrés au lot 3 | Reste à faire |
|---|---|---|---|---|---|
| existe déjà | 21 | 0 | 0 | 0 | — |
| à adapter | 29 | 6 | 5 | 3 | 15 |
| à modéliser | 38 | 6 | 4 | 9 | 19 |
| pas de modèle | 25 | 0 | 0 | 0 | — |
| **Total** | **113** | **12** | **9** | **12** | **34** |

Parmi les « existe déjà », 8 ne sont pas encore importés : `FirRibbon`, `BeaniePompom`, `ScarfStripe`, `SkisGoldLeaf`, `SkisIvoryGold`, `FirGoldStar`, `CoatLoden`, `HatTyrol`.

## Ordre de production

1. **Décors posés sur les emplacements des plans d'Émile** (15 restants après le lot 1) : `DeckchairPlaid` (à adapter), `RentalShutRed` (à adapter), `IglooLantern` (à adapter), `IglooForged` (à adapter), `BigFirLantern` (à adapter), `StatueChamois` (à modéliser), `ClockAutomaton` (à modéliser), `Carousel` (à modéliser), `Montgolfiere` (à modéliser), `BrazierSummit` (à modéliser), `ForgeEmber` (à modéliser), `SnowWheel` (à modéliser), `AuroraSpire` (à modéliser), `LtdNoelSleigh` (à modéliser), `LtdCarnivalFloat` (à modéliser).
   - Lot 2 : Commun et Épique « à adapter » (DeckchairPlaid, RentalShutRed, IglooLantern, IglooForged, BigFirLantern), à bas coût car les maillages existent.
   - Lot 3 : **LtdNoelSleigh en premier** (objet limité de Noël, à livrer avant le 25 décembre), puis les Monuments Légendaires (StatueChamois, ClockAutomaton, Carousel).
   - Lots 4 et 5 : Monuments Mythiques (Montgolfiere, BrazierSummit, ForgeEmber, SnowWheel), puis AuroraSpire et LtdCarnivalFloat.
   - En parallèle, à faire importer : FirRibbon et FirGoldStar (existent, non importés).
2. **Petits plaisirs** (4) : `PinFlake` (à modéliser), `PinChamois` (à modéliser), `PinChairlift` (à modéliser), `PinEdelweiss` (à modéliser) : un seul maillage de pin's + 4 images ; les 4 autocollants sont des images seules (à confier à l'UI/UX ou à l'Art en 2D).
3. **Le reste** (36) : `PalMarmotBeanie` (à adapter), `RideSledRed` (à adapter), `BeanieNordic` (à adapter), `BeanieEarflap` (à modéliser), `ScarfTartan` (à adapter), `MittensKnit` (à modéliser), `MittensLeather` (à adapter), `GogglesRetro` (à modéliser), `GogglesAmber` (à adapter), `GadgetThermos` (à adapter), `GadgetShovel` (à modéliser), `PalOwlLantern` (à adapter), `RideBoardCarved` (à adapter), `PackGuide` (à modéliser), `PackSnowshoe` (à modéliser), `PackIceAxe` (à modéliser), `GadgetCamera` (à adapter), `GadgetCowbell` (à adapter), `LauncherPine` (à modéliser), `GadgetSkyLantern` (à modéliser), `HornGold` (à modéliser), `LauncherGold` (à adapter), `CrownRockCrystal` (à modéliser), `BootsEmber` (à modéliser), `GadgetTorch` (à adapter), `GadgetCompass` (à modéliser), `LauncherEmber` (à adapter), `SnowmobileAurora` (à adapter), `CapeAurora` (à modéliser), `GadgetAuroraWand` (à modéliser), `LauncherAurora` (à adapter), `LtdNoelLauncher` (à adapter), `LtdCarnivalMask` (à modéliser), `SecretLantern` (à adapter), `SecretSnowGlobe` (à modéliser), `SecretIceKey` (à modéliser).
   - Ordre conseillé : maillages de base partagés d'abord (LauncherPine pour les 5 lance-boules, sac commun pour les 3 sacs, MittensKnit pour les 2 paires de moufles), puis les variantes par recoloration ou image.
   - Date : LtdNoelLauncher dépend de LauncherPine ; les deux sont à livrer avant le 25 décembre, avec LtdNoelSleigh.
   - **Lot 3 (2026-12-09, livré, exécuté localement)** : 12 objets en **4 kits** (`launcherkit.fbx`, `packkit.fbx`, `mittenskit.fbx`, `pinkit.fbx`) : LauncherPine, LtdNoelLauncher, LauncherGold ; PackGuide, PackSnowshoe, PackIceAxe ; MittensKnit, MittensLeather ; PinFlake, PinChamois, PinChairlift, PinEdelweiss. La finition `tools/blender/finish_collection_lot3_studio.luau` clone chaque kit en objets de la collection (mêmes MeshId). Fiche `docs/reports/import-collection-lot3-2026-12-09.md`. Aucune image nouvelle.
   - **Lot 4 proposé** : LauncherEmber (variante du kit, recoloration), LauncherAurora (ailes et pièce `_Aurora` : groupe en plus), puis l'ordre du reste (PalMarmotBeanie, RideSledRed, BeanieNordic, BeanieEarflap, ScarfTartan, GogglesRetro, GogglesAmber, GadgetThermos, GadgetShovel…) et les monuments Mythiques (Montgolfiere, BrazierSummit, ForgeEmber, SnowWheel).

## Limites

- Statut des fichiers lus sur disque seulement ; aucune vérification dans Studio. Les numéros de version d'import (v324 à v384) viennent des fiches d'import.
- StatueChamois et les autres formes organiques (chamois, chevaux du carrousel) sont difficiles en modélisation procédurale : prévoir un rendu de contrôle exigeant, et le dire si le niveau n'est pas atteint.
- Les objets « pas de modèle » (émotes, danses, particules, titres, images) relèvent d'autres agents (animation, effets, UI/UX).
