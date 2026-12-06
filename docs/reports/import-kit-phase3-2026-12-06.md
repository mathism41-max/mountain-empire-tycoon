# Import du kit de la phase 3 (2026-12-06)

Fait par le Studio Director à la demande du propriétaire (DEC-025, D7 levée). Statut : **importé dans Studio** (place de test MET_Sandbox, version 66), pas encore vérifié en jeu.

## Méthode
- Envoi de chaque `.fbx` par Open Cloud depuis Studio (`open_cloud_invoke`, jeton temporaire de Studio, droits `asset:read` et `asset:write`, dossier `assets\models` autorisé par le propriétaire). Aucune clé API.
- Insertion (`insert_asset`), puis `tools/studio/FinishImport.luau` : lien de paquet retiré (copie locale), angle d'insertion annulé, **demi-tour** (les façades arrivaient côté +Z), mise à l'échelle sur la hauteur (facteur mesuré 3,57 : le FBX arrive à 1 m = 1 stud), palette de l'Art (`ApplyPalette`, copie exacte de `tools/blender/apply_palette_studio.luau`), ancrage, pivot au sol au centre, rangement à `ReplicatedStorage.MET_Assets.<Dossier>.<Nom>`.
- Contrôle final : 73/73 présents, tailles à ± 2 % de la liste, aucune pièce non ancrée, aucun lien de paquet, aucune clé de palette inconnue. Le tapis d'embarquement (0,14 stud de haut) a été recalé sur sa largeur.
- Capture des façades : `docs/reports/img/phase3-kit-importe-facades.jpg`.

## Limites
- 73 modèles créés sur le compte Roblox du propriétaire, permanents (suppression seulement depuis le Creator Dashboard). Tous approuvés par la modération à l'envoi.
- Le sens des façades a été vérifié à l'œil sur les bâtiments, la remontée et les panneaux ; pas objet par objet pour le décor symétrique.

## Identifiants

| Lot | Nom final | Dossier | Asset ID |
|---|---|---|---|
| 1 | MET_Lift_StationBottom_A | Lift | 125381847726291 |
| 1 | MET_Lift_StationTop_A | Lift | 132537433977863 |
| 1 | MET_Lift_Pylon_A | Lift | 132649249341291 |
| 1 | MET_Lift_TBar_Extended | Lift | 82857751839631 |
| 1 | MET_Lift_TBar_Retracted | Lift | 84975183802014 |
| 2 | MET_Building_Rental_L1 | Buildings | 125251188883310 |
| 2 | MET_Building_Rental_L2 | Buildings | 79679771754229 |
| 2 | MET_Building_Cafe_L1 | Buildings | 100223409089928 |
| 2 | MET_Building_Cafe_L2 | Buildings | 127766456914989 |
| 2 | MET_Building_TicketBooth_A | Buildings | 89849887590315 |
| 3 | MET_Sign_Marker_A | Signage | 111822531262848 |
| 3 | MET_Sign_Pennant_A | Signage | 134025318785284 |
| 3 | MET_Sign_Piste_Green | Signage | 118627524222253 |
| 3 | MET_Sign_Piste_Blue | Signage | 118242972946569 |
| 3 | MET_Sign_Piste_Red | Signage | 74563840382296 |
| 3 | MET_Sign_Piste_Black | Signage | 119189861258702 |
| 3 | MET_Sign_StartGate_A | Signage | 98298805826560 |
| 3 | MET_Sign_FinishArch_A | Signage | 101118257046768 |
| 4 | MET_Tree_Fir_S | Vegetation | 129142318755132 |
| 4 | MET_Tree_Fir_M | Vegetation | 93173860335556 |
| 4 | MET_Tree_Fir_L | Vegetation | 73746317393747 |
| 4 | MET_Decor_Bench_A | Decor | 136637497129083 |
| 4 | MET_Decor_Lamp_A | Decor | 80887676503475 |
| 5 | MET_Horizon_Peak_A | Horizon | 122240422921716 |
| 5 | MET_Horizon_Peak_B | Horizon | 73620368635954 |
| 5 | MET_Horizon_Peak_C | Horizon | 136138415562170 |
| 5 | MET_Horizon_Peak_D | Horizon | 126368018910797 |
| 5 | MET_Horizon_Peak_E | Horizon | 92403729533007 |
| 6 | MET_Horizon_Curtain_A | Horizon | 130365452527191 |
| 6 | MET_Horizon_Curtain_B | Horizon | 75587520304973 |
| 6 | MET_Horizon_FarRange_A | Horizon | 124708659069593 |
| 6 | MET_Horizon_FarRange_B | Horizon | 107518489498904 |
| 6 | MET_Nature_Cliff_A | Cliffs | 71721841483538 |
| 6 | MET_Nature_Cliff_B | Cliffs | 135398375410087 |
| 7 | MET_Sign_FinishFence_A | Signage | 73215531343588 |
| 7 | MET_Decor_SafetyNet_A | Decor | 97817962690573 |
| 7 | MET_Lift_PylonPad_A | Lift | 92931545144911 |
| 7 | MET_Decor_SnowFenceMesh_A | Decor | 83611787655368 |
| 7 | MET_Decor_SnowFenceWood_A | Decor | 122926115319529 |
| 7 | MET_Sign_Stakes_A | Signage | 134733697186573 |
| 7 | MET_Sign_SlalomGate_A | Signage | 114424048592104 |
| 7 | MET_Sign_Directions_A | Signage | 126432152558856 |
| 8 | MET_Landmark_WelcomeArch_A | Landmarks | 133723144465388 |
| 8 | MET_Lift_QueueBarrier_A | Lift | 136723319134683 |
| 8 | MET_Lift_QueueGate_A | Lift | 119715556567988 |
| 8 | MET_Lift_QueueMat_A | Lift | 100287985814426 |
| 8 | MET_Building_PatrolHut_A | Buildings | 83330958550579 |
| 8 | MET_Decor_FlagPole_A | Decor | 74094065336295 |
| 9 | MET_Landmark_Chapel_A | Landmarks | 140495137126377 |
| 9 | MET_Landmark_Watchtower_A | Landmarks | 98125521502119 |
| 9 | MET_Landmark_Cairn_A | Landmarks | 102033359497934 |
| 9 | MET_Equip_WeatherStation_A | Equipment | 98306682501001 |
| 9 | MET_Sign_Avalanche_A | Signage | 127343109718621 |
| 9 | MET_Tree_FirTreeline_A | Vegetation | 73612423165561 |
| 10 | MET_Nature_Rock_A | Nature | 93037449295039 |
| 10 | MET_Nature_Rock_B | Nature | 113074191456850 |
| 10 | MET_Nature_Rock_C | Nature | 71720860024421 |
| 10 | MET_Nature_Rock_D | Nature | 81155351503374 |
| 10 | MET_Nature_Rock_E | Nature | 101358403682801 |
| 10 | MET_Nature_Stump_A | Nature | 101921961843157 |
| 10 | MET_Nature_Stump_B | Nature | 134130750938926 |
| 10 | MET_Tree_FirSnow_A | Vegetation | 112703411401887 |
| 11 | MET_Tree_FirSnow_B | Vegetation | 134691282434655 |
| 11 | MET_Decor_Parasol_A | Decor | 130534823661128 |
| 11 | MET_Decor_Deckchair_A | Decor | 110911244288534 |
| 11 | MET_Decor_TrashBin_A | Decor | 77240428915827 |
| 11 | MET_Decor_SkiRack_A | Decor | 139916648416482 |
| 11 | MET_Decor_BollardLight_A | Decor | 112875263102158 |
| 11 | MET_Decor_Woodpile_A | Decor | 95003076155292 |
| 11 | MET_Decor_Snowman_A | Decor | 133663496636524 |
| 12 | MET_Decor_SledWood_A | Decor | 111811276267561 |
| 12 | MET_Decor_SledPlastic_A | Decor | 119465612985304 |
| 12 | MET_Equip_SnowCannon_A | Equipment | 128607641297859 |
