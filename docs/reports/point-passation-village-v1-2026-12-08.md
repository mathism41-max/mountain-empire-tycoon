# Passation : village terminé, cap sur la V1 (2026-12-08, Studio Director)

Point de départ du prochain fil. Branche `prototype-d3`, dernier commit de code c01697f (+ ce document). Place MET_Sandbox v232 (modèles du village rangés). **646/646 tests en Play.** Feu vert Alt+P donné ; le créateur testera plus tard et demande de passer à la suite (objectif : une vraie V1, test entre amis repoussé).

## Fait dans ce fil
- **Village de montagne** (VILLAGE.md v1.1, DEC-062, DEC-063) : code lots 1 à 3, interface, cinématiques, 27 modèles importés et finis (`docs/reports/import-village-studio-2026-12-08.md`), détails branchés (horloge, sapin la nuit, patineurs, échafaudages, igloos).
- **Correctifs du test PS5** : dameuse la nuit seulement + remontées en pause pendant le passage, usure de la neige ÷ 8, bug de la navette (« maximum pour aujourd'hui »), son de l'argent seulement à l'encaissement manuel, « Revoir l'arrivée dans la vallée » dans Paramètres.
- **Cinématiques** : décor gardé chargé pendant le vol (StreamKeeper) ; paliers qui attendent le monde prêt ; rattrapage de l'ouverture du village si non vue.
- **Rééquilibrage des améliorations** (DEC-064) : 92 → 284 achats, tout fini vers 6 h 13 ; interface des longues lignes (StepBar), téléski niv. 3 et 4.
- **DEC-065** : budget de sauvegarde 24 Ko (pire cas réel 19 926 octets).

## Pièges connus
- Rojo dev : `rojo serve` du `dev.project.json` (copie dans un scratchpad), port 34872. Supprimer un fichier synchronisé peut faire planter Rojo ; le créateur clique Connect.
- Profil DEV = sauvegarde PS5 du créateur. Tout Play en Studio rejoue la cinématique d'ouverture du village et la marque vue : avant d'arrêter, `MET_Debug:Invoke("CinematicsForget", nom, "VillageOpen")` puis `Save` (tant que le créateur ne l'a pas vue sur PS5).
- `require` depuis execute_luau donne une autre instance des modules : passer par `MET_Debug:Invoke`.

## Restes (petits, à caser)
- Sons du train (sifflet, roulement, freins, cloche), musique du kiosque : ids vides (silence).
- Economy : +1 de satisfaction du téléski niv. 2 (écrit, jamais appliqué) ; ARBRE_COMPETENCES_XP §3.4-3.5 ; relire le commit 3e7d5cf (outils de validation modifiés par le Lead) ; `economy_sim.py` en échec (« ElementOrder introuvable »).
- Lead : `Format.Steps` (plus utilisé), test pur de `StepBar.Layout`, refus « Daytime » local dans GroomerController.
- ui-ux : afficher l'effet de la prochaine pastille d'employé (textes TraitHelp prêts).
- QA : relecture de `CinematicSeen` élargi (VillageOpen), du refus « Locked » de `LiftService.Upgrade`, mémoire PS5 pendant les cinématiques, lisibilité TV des pastilles.
- Art : convention d'orientation des repères `Scaffold_*`.

## Prochain chantier recommandé : le contenu de la V1 (alpha)
La simulation du rééquilibrage montre que le contenu actuel ne porte que ~50 % de la courbe de recettes à 3 h : la V1 a besoin du contenu prévu pour l'alpha. Ordre proposé :
1. **game-economy-designer** : spec « contenu V1 » chiffrée et ordonnée (2e piste, école de ski, hôtel, bar d'altitude, cabane dans les arbres, gains hors ligne, « Jouer seul »), à valider par le créateur avant tout code.
2. **narrative-designer** en parallèle : chapitres 2 à 7 alignés sur ce contenu.
3. Puis Lead / ui-ux / Art lot par lot, Play aux jalons, 2 agents au plus.
