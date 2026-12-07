# Passation : fin du grand chalet, départ du village (2026-12-07)

Résumé court pour démarrer le village dans un fil neuf (règle d'économie du créateur du 2026-12-07).

## État
- Grand chalet du sommet (DEC-059 et suivantes) : code lots 1 et 2, interface, cinématique de découverte, suite VIP, longue-vue, soirée. Commits 99799a5, becef4b, 57425e4, 65e6df6.
- Carte en **relief-3** (0c1b3c4, place v228) : replat réglable par vallée (`Sculpt.PlateauHeights`, 97,6 m partout, choisi par `tools/studio/choose_plateau_heights.py`), rampe identique dans les 6 vallées (162,73 m, 18,1 %), talus du sommet ≤ 73° (81° en relief-2), terrasses du village (−22, −10, 0 m), Grand-Rue ≤ 12,8 %, tranchée ferroviaire arrêtée aux façades des portails (x = ±185 m) avec crête ≥ 13 m derrière. Régénérée avec `BuildMountain` en mode `RELIEF_ONLY`. Le serveur ne modèle plus rien au démarrage (log « Replat intégré à la carte (relief-3) »). Conséquence : le sommet du massif passe de 357 à 324 m.
- Silhouette lointaine régénérée sur relief-3 (asset 74027642597071, attribut `ReliefVersion = relief-3`) : le masque client ne cache plus rien. Ancienne silhouette sauvegardée dans `ServerStorage.MET_Backup` (à supprimer avec l'accord du créateur).
- Portail de tunnel du village importé (asset 116039524445648, `MET_Assets.Village`), pas encore posé.
- Tests : 43 specs, 592/592 en Play (RunAll), aucune erreur client.
- Sauvegarde : schéma v11 (champ `gc`), pire cas 15 451 octets sur 16 384 (marge 933). Le village est estimé à environ +16 octets.
- Multijoueur vérifié en Studio : une vallée, une sauvegarde et une histoire par joueur.

## Décisions à connaître
- DEC-062 : village de montagne v1.0 validé par le créateur (`docs/design/VILLAGE.md`, simulation `tools/validation/economy_village_sim.py` 25/25).
- Le sommet aux pentes douces est validé (départ du place en v215).
- Hauteur de replat propre à chaque vallée : appliquée (recommandation du Studio Director, carte blanche), avec la règle d'équité (même rampe, mêmes distances). L'équité limite le choix à 94,4–97,6 m ; l'option « parois ≤ 50° » aurait ramené le sommet du massif à 208 m (non retenue).

## Fichiers clés
- Serveur : `src/server/Services/SummitService.luau`, `ValleyService.luau` (`FindViewValleyAt`, `GetFreeSpawnCFrame`).
- Client : `src/client/Controllers/SummitController.luau`, `DistantViewController.luau`, `src/client/UI/SummitUi.luau`, `SummitView.luau`.
- Partagé : `src/shared/Config/Summit.luau`, `EconomySummit.luau`, `ValleyTemplate.luau` (table `Sculpt`), `Utilities/SummitRules`, `SummitGeometry`, `SilhouetteRules` (`VillageZones`).
- Outils : `tools/studio/BuildMountain.luau` (`RELIEF_ONLY`), `check_relief_sync.py`, `check_relief_footprints.py`, `tools/blender/massif_relief.py` (miroir de l'Art).
- Doc : `docs/TechnicalArchitecture.md` §8 octovicies « Relief intégré à la carte », `docs/ui/GRAND_CHALET_UI.md`.

## Pièges
- Rojo synchronise le dossier principal : un agent qui code doit travailler dans un worktree, sinon Studio charge du code à moitié écrit.
- `MET_Debug` : utiliser `SummitBlocksNoXp` (et non `SummitBlocks`), puis `SummitReset` après chaque test ; ne jamais remettre à zéro le profil DEV (sauvegarde PS5 du créateur).
- Studio : Roblox limite le nombre d'enregistrements (erreur 429) ; réessayer plus tard.

## Village : prochaines étapes
1. Lead : `VillageService`, champ de sauvegarde `vg`, commande `VillageMove`, pose des portails (creuser d'abord le terrain avec `FillBlock Air` sur `CarveCenter`/`CarveSize`), marche de 18 m à masquer par les murs en aile, train masqué 24 studs derrière la façade.
2. Art : modèles du village (bâtiments des terrasses, gare, portails).
3. ui-ux : interface du village. Narrative : textes. QA : revue et tests.
4. Design : corriger VILLAGE.md §2.2 (phrase sur la crête d'environ 15 m) d'après relief-3.
