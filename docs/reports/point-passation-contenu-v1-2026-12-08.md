# Passation : contenu V1 (mise à jour 2026-12-08, 05:45 UTC)

Ce document est à lire en premier si le fil s'arrête. Il s'appuie sur la spec `docs/design/CONTENU_V1.md` (v0.2) et sur les décisions DEC-066 (V1 validée) et DEC-067 (Guide des Neiges).

## Fait (commité sur prototype-d3)
- V1-1, gains hors ligne + carte de retour : 384a35c et 0ac0af3. Le schéma de sauvegarde passe en v13 : l'ancien place publié refuse le profil DEV tant que Mathis n'a pas republié.
- V1-2, école de ski (code 5669929, interface f15aa49, emplacements a81229c et 0eccac4).
- V1-G, Guide des Neiges côté serveur : c91f389. La mission 4.2 n'est pas branchée, il faut d'abord coder le chapitre 4.
- Art V1 : 14 modèles envoyés et importés dans MET_Sandbox, place v249 (IDs dans `import-v1-studio-2026-12-08.md`).
- Contrôles du village : les enseignes V1 sont acceptées (4240df6).
- Narratif : chapitres 2 à 7 (b09445a).

## Fait ensuite (2026-12-08 matin)
- V1-3 bis coffre + chocolat (a719e60), V1-5 « Jouer seul » (81badb2), leurs écrans (b53e0a6), coffre branché dans BuildController (191962c).
- V1-6 niveaux 2 en annexes (7c7efd5 ; annexe de School_B en recul, déborde de 1,6 m sur la bande plate du village, accepté), textes (cb28fdc).
- Play final : 56 fichiers de tests, tous OK (après tolérance float dans V1Level2.spec) ; carte « Bon retour » des gains hors ligne vue ; annexes en boîtes grises posées. Profil DEV remis (V1Reset, VillageOpen oublié, Save). Chaque Play verse ~600 € de gains hors ligne réels au profil DEV (comportement normal).

## Reste (2026-12-08 matin)
- Mathis : publier MET_Sandbox puis suivre tests/manual/V1_JOUER_SEUL.md (le place publié refuse le profil v13 tant qu'il n'est pas republié).
- Art : 4 modèles d'annexe (tailles dans le rapport V1-6 : école 40×28 studs, hôtel 48×36 studs), plaque du Guide à l'entrée.
- QA : relecture sécurité (IssueHotelPayer, IssueGuidePayer, SpawnChoose, DecorStore/Restore, SoloPlay), Play du coffre et du chocolat.
- Chapitre 4 (mission 4.2) et recalage des chapitres ; V1-7 mesures en jeu.

## Ancienne liste (pour mémoire)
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

## Retours PS5 de la V1 (DEC-068) : test Play final (2026-12-08, Studio Director)

- `RunAll` en Play : **59 specs, 777 réussis, 0 échoué** (commits 77addbf à 780fcc9).
- `MET_Debug Footings` : 0 bâtiment flottant (seuil 0,5 stud).
- Village complet + 6 lotissements posés (`VillageBuyAll`, `VillageLots 6`) : 25 plaques, 61 pièces, +6 % de clients. Les rangées de maisons des lotissements apparaissent (capture d'en haut). Vue rapprochée gênée par la carte « Bon retour ! ».
- Coup de feu au guichet par la vraie Remote `BoostActivate("Rush")` : RushEndsAt = +2 min, RushReadyAt = +12 min (10 min d'attente après la fin).
- HUD : 5 étoiles affichées (3 pleines sur le profil DEV).
- Profil DEV restauré exactement : `VillageLots 0`, `VillageReset`, `VillageBuyAll 8 1`, `VillageMove 1 2` → vg 1107296511, vl 0 (valeurs d'avant). VillageOpen non revue pendant ce Play. Save. Place enregistré (version 281).
- Statut : **vérifié en jeu** (Studio) pour les tests et le Rush ; **à revoir sur PS5** pour l'aspect du village regroupé, les plaques de lotissement et le HUD 5 étoiles.

## Fin de la V1 : coffre, annexes, chapitres 2 à 7 (2026-12-08, Studio Director)

- Coffre (M2) : la variante de collection suit la décoration rangée (2a22ae6). Les couleurs de peinture étaient déjà gardées. CosmeticApply n'a pas encore de gestionnaire serveur.
- Annexes niv. 2 école et hôtel : modèles (0d1ec2e), envoyés et importés dans Studio (c0aff85, place v287). Aspect en jeu non vu.
- Chapitres 2 à 7 : serveur (f751cb5, 33 missions, docs/design/STORY_CH2_7_INTEGRATION.md) et interface (c84330b, textes, HUD et journal par chapitre).
- Play : `RunAll` **60 specs, 792 réussis, 0 échoué**. `MET_Debug Story` sur le profil DEV : chapitre 2, Ch02M1 et Ch02M2 ouverts (vraie progression, gardée).
- **Rojo** : le serveur a planté pendant la session (fichier temporaire supprimé) puis a été relancé ; les sources client de Studio diffèrent de quelques octets de celles du disque (Strings, StoryHud, StoryJournal). **Avant de publier, Mathis clique Connect dans le plugin Rojo.**
- À faire ensuite : parcours complet `StoryComplete` Ch02M1 → Ch07M3 en Play (vérifier l'ordre des messages, le HUD, le journal) ; relecture narrative des textes adaptés ; valeurs `Tuning` et XP des 29 missions (économie) ; `MarcelLine.Say` (Lead) ; question Q-A (palier du chapitre 7) ; texte `Strings.Heritage.Locked.OldChairlift` (« chapitre 3 ») à corriger ; 7 cinématiques des chapitres non codées.

## Reprise (2026-12-08 10 h 40 UTC, limite hebdo à 98 %)

État : étape 1 des retours PS5 FAITE et vérifiée en Play (797/797, place v291, publiable) : bug d'affichage des pastilles (b86b14b), barrières d'arrivée retirées (d6b30de), journal et barre du village (5b6f0dd).
Ordre validé par le créateur (« étape par étape ») :
1. ✓ correctifs ci-dessus ;
2. Embellir (DEC-070, docs/design/VILLAGE_EMBELLIR.md) + poste de secours niv. 1→3 + patineurs de la patinoire : l'Art a été lancé (guichet niv. 2, buvette niv. 2, café, restaurant ; photos du créateur dans le dossier tool-results de la session). Vérifier `git log` : ce qui est commité par l'Art (FBX, fiches) ; puis envoi Open Cloud + FinishImport + finish_*.luau (même méthode que c0aff85), puis Lead : champ `ve`, plaques Embellir, niveaux du poste de secours, patineurs ; ui-ux : textes ;
3. montée en beauté du téléski d'Émile (planches 04 et 66, PALIERS_VISUELS.md) ;
4. ensuite seulement : niveaux et beauté du télésiège (planche 67), en attente d'accord.
Question ouverte : avancer Rink2 (chalet des patins, plaque 21/25) plus tôt dans l'ordre ? (patinoire « bloquée » en chantier, comportement voulu).
- Art de l'étape 2 FINI (généré, non importé) : Embellir cdaec67 (Resto_Trim, Cafe_Trim, Counter_Trim, Cafe_L2_Trim), poste de secours niv. 2-3 7e3616e (MET_Village_Rescue_2/3), patineurs da64f80 (MET_Char_SkaterKid_A/B/C). Fiches : docs/reports/import-village-embellir-, import-station-embellir-station-, import-village-rescue-levels-, import-characters-skaters-2026-12-08.md (branchements Lead détaillés dans le rapport de l'Art : clone au CFrame du bâtiment, guichet PivotTo sans rotation au niv. ≥ 2, Trim buvette seulement sur Cafe_L2, Rescue comme levelAssets avec d = 20, patineurs dans updateFigures). Prochaines actions : import Studio (4 fiches), économie (prix guichet/buvette Embellir, niveaux du secours), Lead, ui-ux, Play.
- BUG DE GUIDAGE signalé par le créateur (11 h 27 UTC) : mission 2.1 « Répare les sections 1 et 2 du télésiège d'Émile ». Le serveur compte les pastilles de la ligne « Sections » du 1er télésiège POSÉ (StoryFacts.chairSections, EconomySummit.GateLine), mais le texte (et Heritage.Locked.OldChairlift « chapitre 3 ») renvoie au vestige du 2e couloir, qui n'a aucun bouton. À corriger : texte du but (« Pose un télésiège avec le marteau, puis répare ses sections 1 et 2 dans son menu »), Montrer/guide vers le télésiège, et texte du vestige ; ou rendre le vestige réparable au chapitre 2.
- Bug texte : onglet Pistes du marteau, carte verrouillée « Bientôt : Chairlift » (identifiant anglais brut) ; et le joueur bloqué avec 2 pistes de même couleur ne sait pas qu'il doit en démolir une : ajouter une aide (« 2e piste d'une autre couleur pour le télésiège »).
- BUG BLOQUANT (priorité 1 à la reprise, signalé 11 h 36 UTC) : à la manette, impossible de démolir une piste. Triangle ouvre le plateau à onglets (contexte Tray, Sink sur Carré), Rond quitte toute la construction : le contexte Build (Carré maintenu = Remove) n'est jamais atteint. Le créateur a 2 pistes de même couleur, donc il est bloqué avant le télésiège (objectif SecondSlopeColor) et la mission 2.1. Correctifs : bouton « Démolir » sur la carte d'une piste existante dans l'onglet Pistes (Strings Demolish existe déjà), et/ou laisser valider SecondSlopeColor en recolorant / retraçant ; dépannage possible par MET_Debug sur son profil (avec son accord).

## Idées du créateur à faire plus tard (2026-12-08)

- Passage en vue première personne à l'intérieur des bâtiments (demande du créateur, 12 h 10 UTC).
- Télésiège posable à la manette : carte « Télésiège » dans l'onglet Pistes (commit ab2e99d), à vérifier en Play.
- BUG : messages à l'écran qui se chevauchent et texte coupé (créateur, 12 h 13 UTC) : file d'attente unique des messages + hauteur auto du texte (ui-ux).
- BUG (créateur, mission 7.3) : les skieurs de la Fête ne passent pas devant le guichet ; et le compte « gagner N skieurs » des missions repart de zéro à chaque reconnexion (7.3 corrigée en retirant le compte, commit 3c0290f ; à revoir pour les autres missions).
