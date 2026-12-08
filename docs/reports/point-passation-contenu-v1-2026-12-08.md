# Passation : contenu V1 (mise à jour 2026-12-08, 05:45 UTC)

Ce document est à lire en premier si le fil s'arrête. Il s'appuie sur la spec `docs/design/CONTENU_V1.md` (v0.2) et sur les décisions DEC-066 (V1 validée) et DEC-067 (Guide des Neiges).

## Fait (commité sur prototype-d3)
- V1-1, gains hors ligne + carte de retour : 384a35c et 0ac0af3. Le schéma de sauvegarde passe en v13 : l'ancien place publié refuse le profil DEV tant que Mathis n'a pas republié.
- V1-2, école de ski (code 5669929, interface f15aa49, emplacements a81229c et 0eccac4).
- V1-G, Guide des Neiges côté serveur : c91f389. La mission 4.2 n'est pas branchée, il faut d'abord coder le chapitre 4.
- Art V1 : 14 modèles envoyés et importés dans MET_Sandbox, place v249 (IDs dans `import-v1-studio-2026-12-08.md`).
- Contrôles du village : les enseignes V1 sont acceptées (4240df6).
- Narratif : chapitres 2 à 7 (b09445a).

## En cours
- Fait depuis : écrans du Guide (586ee3e) et jalon Play réussi (5e541c3 : tous les tests passent, Guide vu à l'écran ; profil DEV remis à 0 flocon, VillageOpen oublié, sauvegardé). Gains hors ligne : « NoReference » en Studio (référence pas encore mesurée) → à vérifier sur une vraie session.
- Fait : V1-4 hôtel (f87e7f5), V1-3 bar + cabane (66e21a8), leurs textes (ca5d2f8), Economy.spec (b899445). Play : 710/710, hôtel fini vu en jeu sans grue, profil DEV remis (V1Reset, VillageOpen oublié, Save).
- En cours (Lead, Sonnet) : V1-3 bis (coffre DecorStore/DecorRestore, chocolat d'Émile) puis V1-5 « Jouer seul ». Ensuite : ui-ux textes, Play, V1-6 (choisir l'emplacement des niveaux 2 soi-même, autonomie), QA.

## Reste, dans l'ordre
1. Test Play au jalon :
   - RunAll, avec V1Guide.spec et V1School.spec ;
   - MET_Debug : V1, V1Buy, Guide / GuideVisit / GuideEnd, OfflineSimulate.
   - Attention : le profil DEV est la sauvegarde PS5 de Mathis. Faire ensuite CinematicsForget VillageOpen puis Save, et annuler les flocons et l'argent de test (V1Reset, GuideSet 0 0).
2. V1-4 hôtel :
   - plaques, nuits via `SnowGuideRules.HotelNightCents` et `GuideService.HotelOccupancy` ;
   - cacher la grue et les `*_Worksite_*` à l'étape 3.
3. V1-3 bar d'altitude et cabane dans les arbres.
4. V1-5 « Jouer seul » (`OfflineService.MarkTeleport` est prêt). Il faut que Mathis publie.
5. V1-6 niveaux 2 : l'emplacement de l'école niv. 2 et de l'hôtel niv. 2 reste à décider (l'emprise est pleine).
6. Relecture QA :
   - 4 signalements check_field_ownership déjà présents ;
   - recalibrer la garde earnRate (700 €/min) ;
   - les décors du front de neige sont à 72 % (le minimum est 70 %).
7. Chapitres : recaler leur rythme sur la V1, puis coder le chapitre 4 (`GuideService.SetMissionProbe`).

## Pratique
- Rojo :
  - lancer `rojo serve <scratchpad>/dev.project.json --port 34872` ;
  - le projet dev ajoute ServerStorage.DevTools (tools/studio) et UnitTests (tests/unit) ;
  - Mathis doit cliquer Connect après chaque redémarrage.
- Fichiers temporaires pour Studio : passer par un dossier `src/shared/_Tmp*` synchronisé, puis le supprimer.
- Économie (limite de Mathis presque atteinte) : 1 agent à la fois, Sonnet pour les petites tâches, un commit après chaque lot.
