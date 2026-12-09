# Série 6 des planches Gemini : doublons et manques par rapport à l'inventaire Art — 2026-12-09

Auteur : art-blender-artist (pour le Studio Director). Statut : **comparaison de documents**, rien de généré ni d'importé.
Sources comparées : le prompt de la série 6 (n° 109 et 137 à 190, copie du Studio Director), les FBX réels de `assets/models/`
(≈ 560 fichiers, liste relue le 2026-12-09), les fiches `docs/reports/import-*.md`, l'Art Bible (§35 à §56) et
`docs/design/ECONOMIE_BOUTIQUE_V2.md` §16 (DEC-096, DEC-097).

Légende : **déjà** = modélisé, la planche sert seulement de contrôle ou d'idées ; **en partie** = une partie existe, la planche
reste utile pour le reste (indiqué) ; **manque** = rien de modélisé ; **hors 3D** = planche pour l'interface, la lumière ou
l'histoire (ui-ux, Lead, narrative), pas un modèle Art.

## 1. Statut par numéro

| N° | Planche | Statut | Ce qui existe (fichiers) | Ce que la planche apporterait |
|---|---|---|---|---|
| 109 | Patinoire, 3 paliers | en partie | `village/rink_1`, `rink_2` (cabane), `characters/skater_kid_a/b/c` | palier 1 en blocs bois, palissade, guirlandes |
| 137 | Lac et cascade gelés | en partie | `chalet_lac/lake_01…06` (ponton, cabanes), `kit_forest/cliff_*`, `cliffs/cliff_a/b` | **cascade de glace** (manque), bancs du bord |
| 138 | Vue d'ensemble (carte) | hors 3D | — | carte illustrée : ui-ux ou carte du carnet |
| 139 | Arbre de compétences | hors 3D | — | ui-ux |
| 140 | Réputation et niveau | hors 3D | — | ui-ux |
| 141 | Boosts posés dans le monde | manque | (coffre lumineux `kit_reward/chest_glow` seulement) | sablier doré, liasse de billets verts |
| 142 | PNJ en 3 versions | en partie | `characters/npc_*` (10), `char_beanie`, `char_goggles`, `char_helmet` | règle des 3 versions pour les clients |
| 143 | Kit murs de chalet | déjà | `kit_village/wall_{wood,plaster,stone,look1}_*`, `corner_*`, `plinth_*`, `storey_w20/w24` | seul manque : **mur en rondins** en pièce de kit (existe en bloc dans `chalet_refuge/refuge_02_logwalls`) |
| 144 | Kit toits | en partie | `kit_village/roof_s16_*`, `roof_s24_*`, `roof_look1_*`, `gable_*`, `roof_leanto_8`, `veranda_roof_4` | **ardoise**, **tavaillons**, **lucarne**, rangée de stalactites |
| 145 | Kit fenêtres et volets | en partie | `kit_village/window_a`, `window_shop`, `shutters_a`, `flowerbox` | 4 fenêtres de plus, volets à cœur, volets peints |
| 146 | Kit portes | en partie | `kit_village/door_plank`, `door_glazed`, `kit_town/door_double`, `awning_8` | porte de grange, auvents de porte |
| 147 | Kit balcons | déjà | `kit_village/balcony_8`, `railing_4/8`, `stairs_wood`, `deck_*`, `stilt_10`, `veranda_*`, `kit_interior/railing_carved_8` | — |
| 148 | Cheminées et détails de toit | en partie | `kit_village/chimney_stone`, `chimney_stove`, `kit_town/belfry` | 3 tailles, girouette, paratonnerre (panneau solaire : à éviter, hors style 1960) |
| 149 | Décoration « Embellir » | en partie | `kit_village/garland_8`, `lamp_wall`, `flowerbox`, `village/*_trim`, `catalog/decor_firsmall_ribbon` | couronnes de Noël, bougies aux fenêtres, neige des rebords |
| 150 | 6 maisons avec le même kit | déjà | `kit_village/house_a`, `house_a_look1`, `house_b`, `house_c`, `kit_town/house_d`, `house_e` | contrôle seulement |
| 151 | Kit enseignes de commerces | en partie | `kit_village/sign_hanging`, `sign_board`, `sign_lit`, `kit_shop/signornate_a` | **jeu de 7 symboles** (pain, fromage, tasse, lit, ski, cadeau, croix) |
| 152 | Vitrines et étals | déjà | `village/shop_vitrine_{cheese,ski,souvenirs}`, `kit_shop/*` (étal, étagères, présentoirs, tourniquet) | chariot de marché couvert |
| 153 | Lotissement qui s'agrandit | en partie | toutes les pièces existent (kits village et ville) | plan de pose en 3 étapes (Lead et Studio, pas un modèle) |
| 154 | Place du village agrandie | déjà | `village/fountain`, `tree`, `bandstand`, `streetlamp`, `decor/bench`, `buildings/mulled_wine`, `tree/crepe_stand` | contrôle seulement |
| 155 | Mobilier extérieur | déjà | `decor/bench`, `deckchair`, `parasol`, `trash_bin`, `ski_rack`, `kit_street/bench_cast`, `bin_wood`, `kit_village/table_terrace` | table de pique-nique ; **porte-snowboards hors lancement** (§16.1) |
| 156 | Barrières et files d'attente | déjà | `lift/queue_*`, `kit_slope/queuepost_red`, `queuerope_4/8`, `kit_reward/barrier_8`, `decor/safety_net`, `snow_fence_*`, `kit_village/fence_*` | — |
| 157 | Panneaux de piste | en partie | `signage/sign_piste_*` (4), `signpost`, `avalanche_sign`, `piste_marker` | **plan des pistes sur pied** |
| 158 | Neige et glace | en partie | `decor/snowman`, `village/igloo`, `catalog/decor_snowman_knit` | tas de neige, blocs de glace, pelles, 2 bonshommes de plus |
| 159 | Matériel de station | déjà | `kit_village_props/*` (caisses, tonneau, seau, chariot, luge), `tree/parts_crates`, `oil_drum` | palettes, chariot à bagages |
| 160 | Chemins | en partie | `kit_street/path_*`, `curb_snow_8`, `steps_stone_5`, `bridge_stone`, `tree/packed_snow`, `pads/pad_footprint` | **petit pont de bois**, marches en rondins |
| 161 | Végétation d'hiver | en partie | `vegetation/fir_*` (6), `kit_forest/bush_*`, `log_fallen`, `stump_split`, `nature/stump_*` | **mélèzes**, très grands sapins, herbes sèches |
| 162 | Rochers et falaises | déjà | `kit_forest/rock_*` (9), `cliff_*`, `spur_a`, `nature/rock_*`, `horizon/*` | grotte |
| 163 | Animaux de décor | manque | (chiens de traîneau seulement, `animals/sled_dog_*`) | chamois, bouquetin, renard, marmotte, oiseaux, chouette |
| 164 | Bar d'altitude, 3 paliers | déjà | `v1/altbar_1`, `altbar_2` | contrôle |
| 165 | Cabane dans les arbres | déjà | `v1/treehouse_1`, `treehouse_2` | contrôle |
| 166 | Snowpark, 3 paliers | manque | — | tout ; **attention** : vérifier qu'il n'introduit pas le snowboard (hors lancement, §16.1) |
| 167 | Gare du petit train | déjà | `village/station_1/2/3`, `train_loco`, `train_car` | contrôle |
| 168 | Hôtel, 3 variantes | en partie | `v1/hotel_1/2/3`, `hotel_l2_*`, `village/inn_1/2/3` | variantes tirées d'un même kit pour la ville |
| 169 | Café et boutique, 3 niveaux | en partie | `buildings/cafe_l1`, `cafe_l2`, `village/cafe`, `cafe_trim`, `village/shop` | boutique niveaux 2 et 3 |
| 170 | Télésiège animé (détail) | déjà | `kit_chair/*` (12), `lift/*` | l'animation est du code |
| 171 | Dameuse en action | déjà | `vehicles/groomer`, `groomer_kit/*`, `tree/groom_tracks` | Lina manque (n° 172) |
| 172 | Lina, conductrice de dameuse | manque | — (personnage du chapitre 7, Bible narrative) | fiche de personnage complète |
| 173 | Effets de satisfaction | en partie | `textures/fx/MET_FX_FireworkSpark`, `GoldDust`, `GlowHalo`, `SnowPuff` | billets qui volent, poussière de construction |
| 174 | Météo, 4 temps | hors 3D | — | lumière et météo (Lead et Art lumière) |
| 175 | Transition jour-nuit | hors 3D | — | idem |
| 176 | PNJ en activité | en partie | `characters/npc_*`, `tree/cocoa_table`, `photo_tripod` | poses et animations (code) |
| 177 | Enfants et familles | en partie | `characters/npc_child`, `skater_kid_*`, `decor/sled_plastic`, `sled_wood` | poussette-luge, file de l'école de ski |
| 178 | Véhicules de la station | en partie | `vehicles/groomer`, `tree/minibus`, `shuttle_bus`, `delivery_truck`, `emile_bus` | **motoneige, quad à chenilles, chasse-neige** |
| 179 | Cinématique de réparation | en partie | `kit_story/motor_rusty`, `pulley_bent`, cinématique P7 | storyboard (narrative) |
| 180 | Récompenses de quête | en partie | `kit_reward/trophy_*`, `trophytable_a`, `podium_a`, coffres | statue en or, fanion de récompense |
| 181 | Coffres, 7 raretés | en partie | `kit_reward/chest_pine`, `chest_alpine`, `chest_glow`, `chest_summit` (4) | coffres **Mythique, Divine, Limited** ; contrôle de l'échelle des 4 existants |
| 182 | Objets Communs et Rares | déjà | `catalog/*` (lots Commun et Rare, §44 et §52) | contrôle ; les 22 ajouts de §16.3 restent à faire |
| 182b | Objets Épiques | déjà, **à relever** | `catalog/*` (lot Épique, §54) | utile : les 8 Épiques sont sous leur palier (Art Bible §55.4) |
| 182c | Objets Légendaires | déjà | 12 Légendaires, `catalog/*` (§56) | contrôle et idées d'aura dans le monde |
| 182d | Objets Mythiques et Divins | manque | — | **voir §2 : demander les objets nommés** |
| 182e | Objets Limited | manque | — | liste Limited pas encore écrite (économie) |
| 183 | Carrousel de début | hors 3D | — | ui-ux |
| 184 | Classement des joueurs | en partie | `kit_town/notice_board` | panneau à 10 lignes et médailles |
| 185 | Course de ski | déjà | `kit_slope/startgate_a`, `slalomgate_a`, `bannerarch_a`, `signage/finish_arch`, `kit_reward/podium_a`, `timer_a` | dossards (accessoire d'avatar) |
| 186 | Compagnons | manque | — | plus tard (mise à jour) |
| 187 | Nouveaux déplacements | manque | (relais raquettes `chalet_refuge/refuge_05_snowshoerelay`) | plus tard |
| 188 | Grande montagne | en partie | `horizon/peak_*`, `massif_silhouette`, `far_range_*`, `mountain_curtain_*` | chalets incrustés, téléphérique géant |
| 188b | Chalet 2 « Refuge de la forêt » | déjà | `chalet_refuge/*` (10, Art Bible §51, §53) | contrôle de l'intérieur |
| 188c | Chalet 3 « Chalet du lac gelé » | déjà | `chalet_lac/*` (11, §51) | contrôle de l'intérieur |
| 189 | Chalet personnalisable | en partie | `chalet_refuge/refuge_style_*`, `chalet_lac/lake_style_*` | 3 décorations du grand chalet du sommet |
| 190 | Mini-jeux | manque | — | **pêche sur glace hors lancement** (§16.1) : à retirer ou à garder pour plus tard |

Bilan sur 61 planches : **20 déjà** (dont 182b à relever), **26 en partie**, **9 manque**, **6 hors 3D**. Les planches les plus utiles
pour l'Art (vrais manques ou gros compléments) : 163, 144, 145, 151, 181, 182d, 178, 161, 137, 141.
Les planches 143, 147, 150, 152, 154, 156, 164, 165, 167, 170, 185, 188b et 188c font **doublon** : à passer en fin de liste
ou à supprimer si le quota de Gemini est limité.

## 2. Besoins de l'Art absents de la série 6

1. **Mythiques nommés (8, DEC-096)** : `SnowmanKing`, `SuitAurora`, `SkisEmber`, `TrailAurora` (catalogue d'origine) et
   `LampIceCrystal`, `CafeClockTower`, `CrownRockCrystal`, `ArchIce` (§16.3). La planche 182d demande « 6 objets mythiques
   au hasard » : elle ne servira pas à modéliser ces 8. Proposition : remplacer 182d par **une planche par catégorie avec ces
   objets nommés**.
2. **Divins nommés (4)** : `StationAurora`, `SkisAurora`, `GateAurora`, `FireAurora` (pièce `_Aurora` animée, arc-en-ciel doré).
3. **Limited** : aucune liste d'objets (182e reste générique) ; à demander au game-economy-designer avant la planche.
4. **Signature de rareté dans le monde (DEC-097 points 5 et 6)** : aucune planche ne montre **le même objet posé dans la rue
   en 7 raretés** (lampadaire ou banc), avec la réaction des visiteurs, l'interaction à l'approche et la lueur par rareté.
   C'est la planche qui fixerait l'échelle pour tout le catalogue. Proposition : nouveau n° **181b**.
5. **Corrections des 13 objets sous le palier** (Art Bible §55.5) : la 182b peut servir si elle montre la « petite lueur
   discrète » sur un transat, une enseigne de piste et des skis ; à préciser dans le message à Gemini.
6. **Écart de liste Légendaire** : §16.3 nomme `SleighBench`, `RentalMaster`, `LanternStaff`, `SkisSilverWolf`,
   `LightsGoldLamp`, `FlagGoldBanner`. L'Art a produit `LampCrown`, `InnGoldSign`, `HatTyrol` (+ bâton `GuideStaff`),
   `SkisIvoryGold`, `LightsGolden`, `FlagGold`, livrés le 2026-12-09 avant que la liste §16.3 soit connue. Trois sont
   proches : `GuideStaff` ≈ `LanternStaff`, `LightsGolden` ≈ `LightsGoldLamp`, `FlagGold` ≈ `FlagGoldBanner`. **À trancher** :
   garder les noms de l'Art, ou faire les trois autres (`SleighBench`, `RentalMaster`, `SkisSilverWolf`).
7. **Contradiction à signaler** : §16.1 interdit toute « particule permanente pour un objet posé » ; la 182c demande des
   « particules qui flottent autour » et une « aura dorée ». L'Art propose le scintillement `Glint` (Art Bible §55.3), un
   émetteur par objet, de près seulement : il faut l'accord du créateur.
8. **Activités hors lancement** dans la série : 155 (porte-snowboards), 166 (snowpark, si c'est pour le snowboard), 190 (pêche
   sur glace). À retirer du message à Gemini, ou à garder seulement comme idées pour plus tard.
