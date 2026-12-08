# Import du village dans Studio (2026-12-08, Studio Director)

Statut : **importé dans Studio**, vu en Play (village complet posé par `VillageBuyAll`, train en route). Place sauvegardée v232.

## Ce qui a été fait
- 27 FBX envoyés par Open Cloud (type Model, créateur 12118595570), tous « Approved ».
- `insert_asset` dans `Workspace.MET_ImportStaging`, puis `FinishImport` (dossier `Village`) : tailles mesurées conformes (écart ≤ 0,01 stud), staging vide.
- Les 17 scripts `tools/blender/finish_village_*_studio.luau` exécutés avec tous les modèles sélectionnés : SurfaceAppearance, Parts de collision, repères et attributs posés (journal Studio : 27 modèles finis, aucune erreur).
- Play : 623/623 tests (45 specs), village ouvert sur le profil DEV puis `VillageReset`.

## Identifiants des assets
| Modèle | Asset |
|---|---|
| Station_1 / 2 / 3 | 70949826849540 / 118498030501205 / 105971940434977 |
| Train_Loco / Train_Car | 98607113529304 / 130160656822580 |
| Gate | 92325885568147 |
| Shop / Vitrine Souvenirs / Ski / Cheese | 112222850776581 / 117774584013707 / 80523985281916 / 124745510868399 |
| Lodge / HouseSleeping | 76446219200812 / 136459664652366 |
| Cafe / Rescue / Fountain | 89839182300378 / 137820267081258 / 79729844433609 |
| Rink_1 / Rink_2 | 110740964516385 / 105336395399274 |
| Tree | 135486411461185 |
| Resto_1 / Resto_2 | 99039387663208 / 89461653778834 |
| Inn_1 / 2 / 3 | 77482910016483 / 72140040503220 / 130916502658685 |
| Bandstand / StreetLamp | 123512985595617 / 71067709196215 |
| Igloo / IceBar | 123871098606862 / 92055766874900 |

## Constats
- La cinématique d'ouverture du village n'a pas joué au chargement du profil (événement reçu avant que le personnage et la vallée soient prêts) : confié au Lead avec un rattrapage si elle n'a pas été vue.
- Repères des modèles (horloge, guirlandes, croix, patins, échafaudages, musique du kiosque) pas encore utilisés par le code : confié au Lead.
- Sons du train toujours vides (silence).
