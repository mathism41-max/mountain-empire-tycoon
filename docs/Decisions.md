# Journal des décisions

Propriétaire : technical-writer · Dernière mise à jour : 2026-12-06 · Statut : **squelette initial, à remplir**

## DEC-001 — Emplacement et structure du projet (2026-12-06)
Statut : proposée (à valider par le propriétaire)
Contexte : aucun dépôt existant n'a été trouvé.
Décision : projet créé dans `Documents\MountainEmpireTycoon`, structure de la Partie 6 du prompt maître, plus `CLAUDE.md` (instructions natives du coordinateur pour Claude Code), `rokit.toml`, `selene.toml`, `stylua.toml`, `docs/reports/`.
Conséquences : Claude Code charge automatiquement `CLAUDE.md`, les agents de `.claude/agents/` et les skills de `.claude/skills/` quand il est lancé dans ce dossier.

## DEC-002 — Parallélisme initial des agents (2026-12-06)
Statut : acceptée (prompt maître, Partie 4)
Décision : 2 agents simultanés maximum jusqu'à réussite des tests de délégation.

## DEC-003 — Modèle des agents (2026-12-06)
Statut : proposée
Décision : tous les agents utilisent `model: inherit` (même modèle que la session principale). À revoir si le coût devient un problème (ex. modèle plus léger pour technical-writer).

## DEC-004 — Planches de référence visuelle v1 (2026-12-06)
Statut : acceptée (par le propriétaire)
Contexte : le propriétaire a fourni 5 planches de références visuelles.
Décision : elles servent de direction artistique (stockées dans `assets/references/moodboard-2026-12-06/`), pas de spécification technique. Les exigences sont dans `docs/ART_BIBLE.md` v0.1. Les assets sont des créations 3D originales.
Conséquences : toute validation d'asset s'appuie sur les critères de l'Art Bible §18.

## DEC-005 — Résultat des tests de délégation (2026-12-06)
Statut : acceptée (Studio Director), limite de 2 agents confirmée par le propriétaire le 2026-12-06
Décision : routage validé (T0–T7). La limite de 2 agents simultanés est maintenue. L'écriture des sous-agents en mode non interactif passe par des permissions explicites par chemin.

## DEC-006 — Réponses du propriétaire (2026-12-06)
Statut : acceptée (par le propriétaire)
- Les agents écrivent leurs rapports dans `docs/reports/` sans demander (règle ajoutée dans `.claude/settings.json`).
- **Hiver permanent** : pas de saisons ; seules la météo et l'heure varient.
- **Logo** : version blanche (planches 01 à 03) comme base du logo officiel.
- **Monnaie** : l'euro (€) est la monnaie affichée du jeu (monnaie de jeu, sans valeur réelle).
- Feu vert pour la **phase 1** (fondations, architecture, parcelles, données joueurs, économie de base).
- Consommation : agents en effort « high » au maximum.

## DEC-007 — Décisions du créateur D1 à D8 (2026-12-06)
Statut : acceptée (par le propriétaire). Elles priment sur toute décision antérieure qui les contredit. Référence : `docs/Audit_2026-12-06.md` (référence, pas liste d'ordres).
- **D1** Serveur partagé de 4 à 6 joueurs, une vallée constructible par joueur autour d'un massif commun explorable. Bouton « Jouer seul » (serveur privé) dès l'alpha. Aucune fonctionnalité ne doit exiger un autre joueur.
- **D2** Terrain fixe, conçu à la main, avec des zones constructibles. On sauvegarde les tracés de pistes, jamais le terrain.
- **D3** Prototype limité à : 1 piste, 1 téléski, location + café, environ 15 visiteurs visibles, construction de base, sauvegarde.
- **D4** Pilier dominant : construction + gestion de la station.
- **D5** Seulement 5 rôles pendant 3 mois : Studio Director (session principale), Game & Economy Design, Lead Luau Developer, Art & Blender Artist, QA Engineer. UI/UX arrive en skill en phase 2. Les autres agents ne sont pas utilisés pour l'instant.
- **D6** PC, mobile et console, PS5 prioritaire. Entrées via l'Input Action System.
- **D7** ~~Aucun upload automatisé, aucune clé API Open Cloud. Le créateur importe les modèles avec le 3D Importer.~~ **Levée par DEC-025** (audit mis à jour le 2026-12-06) : Claude importe lui-même les modèles, par Open Cloud depuis Studio avec le jeton temporaire de Studio et les droits activés par le créateur ; toujours aucune clé API dans les fichiers ni dans les logs ; modèles créés sur le compte du créateur, un seul envoi par objet, contrôle de taille et de palette après import.
- **D8** Un collaborateur dépense l'argent du propriétaire dans une limite fixée par permission ; toutes ses actions sont journalisées.

Ajustements de la phase 1 :
- Ne rien supprimer : lister les agents et documents en trop et proposer quoi garder.
- Documents de départ : GDD court, TechnicalArchitecture, Decisions. Les autres attendront.
- Test du pipeline sur un seul asset (le banc), dans une place de test MET_Sandbox, jamais dans le vrai projet.
- Aucun code de gameplay avant validation du rapport d'installation par le créateur.
- Règles inchangées : rien installer, supprimer ou remplacer dans la configuration sans accord ; aucune dépense ; aucun fournisseur payant ; aucune clé ni identifiant dans les fichiers.

Remarque : sous Windows, `docs/Decisions.md` et `docs/Decisions.md` désignent le même fichier.

## DEC-008 — Organisation à 5 rôles, documents actifs, rapport d'installation (2026-12-06)
Statut : acceptée (par le propriétaire)
- Agents actifs : game-economy-designer (fusion 01 + 09), lead-luau-developer, art-blender-artist (fusion 04 + 05 + 15), qa-engineer. Les 14 anciens fichiers sont déplacés, sans suppression, dans `.claude/agents-archive/` (non chargés). Les 12 skills restent.
- Documents actifs : GDD (à raccourcir), TechnicalArchitecture (renommé depuis TECHNICAL_ARCHITECTURE), Decisions (renommé depuis DECISIONS). En référence : INSTALLATION_REPORT, Audit_2026-12-06. En pause (bandeau en tête) : NARRATIVE_BIBLE, ECONOMY_DESIGN, QA_PLAN, SECURITY, ROADMAP, DELEGATION_TEST_PLAN, design/PHASE1_SPEC, ui/. ART_BIBLE reste la référence de style.
- Le rapport d'installation (`docs/INSTALLATION_REPORT.md`) est **validé** par le propriétaire.
- Feu vert pour le test du pipeline sur le banc dans une place de test MET_Sandbox (jamais le vrai projet). Import par le propriétaire avec le 3D Importer (D7).

## DEC-009 — Alignements sur l'audit (2026-12-06)
Validé par le propriétaire (« je valide les trois alignements »), après relecture de la section « Boutique et fidélisation » de l'audit :
1. Boutique Robux **uniquement cosmétique**, aucun accélérateur ni effet de simulation. Mis à jour : skill `tycoon-economy-balancing`, `docs/ECONOMY_DESIGN.md` (en pause).
2. La future skill UI/UX (phase 2) part de la skill `interface-jeux-roblox` et non de `game-ui-design` (corrige DEC-008 / point du 2026-12-06).
3. Boutique et fidélisation confiées à `game-economy-designer`, en conception seulement, jamais avant un feu vert écrit du propriétaire dans ce fichier.

## DEC-010 — Complément de D1, D9 et D10 (2026-12-06)
Recopiées depuis docs/Audit_2026-12-06.md (section « Décisions du créateur ») sur demande du propriétaire. Conception seulement : rien n'est codé pour D9 ni D10.
- **D1 (complément)** : tout le jeu reste jouable sans amis ; aucune fonctionnalité ni progression n'exige un autre joueur (la coopération donne des bonus, jamais un accès). Bouton « Jouer seul » (serveur privé) dès l'alpha, avec la même sauvegarde qu'en serveur partagé. Vallées inoccupées habillées en stations abandonnées.
- **D9 — Chalets personnels d'altitude** : cabane dans les arbres, refuge, grand chalet de luxe au sommet, achetés avec l'argent du jeu, chacun avec de petits avantages modestes (jamais en Robux). Les trois restent visitables ; le site du sommet est secret jusqu'à sa découverte. Personnalisation en Robux uniquement cosmétique, avec la boutique en fin de projet. Cabane en alpha (phase 4). Pilote : Game & Economy Design. Rien n'est développé avant validation de la spécification par le propriétaire.
- **D10 — Agent UI/UX dédié** : 6e rôle du noyau pour toute l'interface en jeu (HUD, menus, construction, boutique, chalets, écran Paramètres complet avec mode geek). **Créé au début de la phase 2**, pas avant ; d'ici là, les précisions du propriétaire s'accumulent dans la section Interface de l'audit. Base : skill interface-jeux-roblox. Veille régulière des interfaces d'autres jeux, sans rien copier.
- Game & Economy Design pilote la boutique, la fidélisation et les chalets.

## DEC-011 — Gabarit de vallée et gains hors ligne (2026-12-06)
Réponses du propriétaire (« 1. oui complétement 2. oui ») aux questions du GDD §9 et de TechnicalArchitecture §10 :
1. Les 6 vallées ont **le même relief** (copies d'une même vallée greybox, placées par translation) ; la sauvegarde reste en coordonnées locales à la vallée.
2. **Pas de gains hors ligne avant l'alpha** (taux 0) : moins de risques d'abus à tester au prototype.

## DEC-012 — D11 : d'où vient l'argent (2026-12-06)
Recopiée depuis docs/Audit_2026-12-06.md (« Décisions du créateur » et section « Règles économiques ») sur demande du propriétaire. Attention : D11 (décision du créateur) ≠ DEC-011 (entrée de ce journal).
- **D11** : le revenu principal vient des clients de la station ; **aucun argent ne tombe automatiquement en continu**. Des bonus ponctuels en argent rythment la progression : primes d'objectif, de bonne note du Guide des Neiges, de course gagnée, cadeaux entre amis **plafonnés par jour**, récompense de retour cumulable, prime de fin de saison, « bonnes surprises ». Chaque bonus vaut environ quelques minutes des revenus actuels et reste minoritaire. Gains hors ligne possibles mais plafonnés (quelques heures, fraction du revenu). Multiplicateurs temporaires cumulables avec plafond. **Aucun bonus ni multiplicateur vendu en Robux.**
- Monnaie unique en euros et centimes, prix crédibles au départ (chocolat chaud ~2 €, forfait débutant ~5 €) ; croissance par le nombre de clients et les services haut de gamme.
- Chaque nouvelle idée est vérifiée contre ces règles avant d'être retenue.

## DEC-013 — Hors ligne, dameuse, place de test publiée (2026-12-06)
Réponses du propriétaire (« 1. oui 2. phase 2 go 3. oui ») :
1. Gains hors ligne **coupés jusqu'à l'alpha** (confirmé malgré D11 qui les autorise plafonnés plus tard).
2. **Dameuse en phase 2**, pas dans le prototype D3.
3. Accord pour **publier MET_Sandbox en place de test privée** (expérience séparée, jamais le vrai jeu), avec « Enable Studio Access to API Services », pour tester la persistance réelle (store `MET_PlayerData_DEV`). Publication faite par le propriétaire.

## DEC-014 — Économie du prototype validée (2026-12-06)
Le propriétaire valide l'économie D11 du GDD v1.1 (« l'économie c'est bon ») et accepte des **prix de construction symboliques** (téléski 100 €) face à des prix clients réalistes (forfait 5 €, chocolat 2 €) (« Oui sa me vas »). Solde stocké en centimes entiers.

## DEC-015 — D12 : cinématiques (2026-12-06)
Recopiée depuis docs/Audit_2026-12-06.md (« Décisions du créateur » et section « Cinématiques ») sur demande du propriétaire. Conception seulement : rien n'est codé pour D12 dans le prototype D3.
- **D12** : cinématique d'arrivée (20 à 40 s au premier lancement : survol de la vallée dans la brume, station abandonnée, lettre d'héritage, accueil par le gardien, lancement du tutoriel ; 5 à 8 s aux retours suivants : survol de la station actuelle du joueur) et cinématiques des grands paliers (5 à 15 s : première piste, première remontée, premier hôtel, note du Guide des Neiges, nouvelle vallée, chaque chalet, site secret du sommet, visiteur légendaire, premier million puis premier milliard, fin de saison).
- Règles : toujours passables d'une touche (PC, mobile, manette) ; jouées dans le moteur avec la vraie station ; vues seulement par le joueur concerné ; la station continue de tourner ; caméra adoucie si « réduire les mouvements » est activé dans Roblox ; réglage « Cinématiques : complètes, courtes ou désactivées » dans les Paramètres.
- Économie : les paliers d'argent peuvent donner une prime ponctuelle, dans les règles de D11.
- Rôles : Narrative Designer (pilote) et Animation Specialist, **activés en alpha** pour ce chantier ; Lead Luau (outil de caméra réutilisable, aussi pour le « Reportage de station ») ; UI/UX (titres, bouton passer, réglage) ; Art (cadrages).
- Calendrier : outil de caméra et arrivée simple au prototype (phase 3 de l'audit) ; vraies cinématiques en alpha. Priorité : Important.

## DEC-016 — Vallée vierge malgré D12 ; rôles Narration et Animation (2026-12-06) — **remplacée par DEC-028 (D13)**
Réponses du propriétaire (« 1. vallé vierge 2. d'accord ») aux contradictions relevées à la lecture de D12 :
1. Le joueur reçoit une **vallée enneigée vierge** (GDD et code inchangés : le décor « station abandonnée » reste réservé aux vallées inoccupées). La cinématique d'arrivée de D12 devra être réécrite en conséquence à l'alpha (pas de station abandonnée découverte dans la vallée du joueur).
2. Narrative Designer et Animation Specialist restent archivés et ne seront réactivés qu'à l'alpha, pour les cinématiques.

## DEC-017 — Place de test ajoutée aux places autorisées (2026-12-06)
Le propriétaire a lancé MET_Sandbox depuis l'application Roblox (serveur en ligne) et a été expulsé (« Ce serveur n'est pas configuré pour enregistrer les stations ») : règle « fermé par défaut » de `Config/Deployment`, liste des places de test vide. Le Studio Director ajoute le PlaceId de la place de test privée **128183074660709** à `TestPlaceIds` (store `MET_PlayerData_DEV`), dans le cadre de DEC-013. Aucune place de production n'est listée. Effet en ligne seulement après une nouvelle publication de la place par le propriétaire.

## DEC-018 — Plan inchangé, pose de piste simplifiée (2026-12-06)
Après son premier test (« pas du tout intuitif »), le propriétaire garde le plan en 6 phases tel quel (paysage, horizon, vraie montagne et pistes modélisées restent en phase 3 avec l'Art). En revanche, **la pose des pistes doit être intuitive et se faire en quelques clics, sans jamais bloquer la progression** : piste en 2 pressions (départ, arrivée) avec points intermédiaires calculés, piste conseillée en une pression, téléski calé automatiquement, guide à l'écran. Cible : station ouverte en 6 pressions au plus.

## DEC-019 — Porte du prototype franchie, phase 2 lancée, agent UI/UX créé (2026-12-06)
Le propriétaire demande de « lancer la phase 2 avec l'agent qui correspond » : la porte du prototype D3 est considérée comme cochée (prototype complet et vérifié en jeu, retours de prise en main traités en phase 2 selon DEC-018).
- Agent **ui-ux** créé (`.claude/agents/ui-ux.md`, D10) : propriétaire de `docs/ui/` et `src/client/UI/`. Priorité n°1 : prise en main.
- À sa demande, l'agent **art-blender-artist** prépare dès maintenant le kit visuel de la phase 3 (« le plus de visuels possible »), sans rien importer (D7) ; les modèles n'entrent dans le jeu qu'en phase 3 (DEC-018).
- Règle de 2 agents en parallèle maintenue : UI/UX démarre quand la tâche en cours du Lead Luau (pose de piste en quelques clics) est terminée.

## DEC-020 — Critère de qualité : la satisfaction en jouant (2026-12-06)
Exigence du propriétaire, sans changer l'ordre du plan : le jeu doit être **satisfaisant à chaque action**.
- Chaque pose, achat, amélioration, prime et palier donne un retour **visuel + sonore + vibration manette** (HapticService ; réglable et désactivable dans les Paramètres, D10).
- Toujours une prochaine chose à faire, visible à l'écran (objectif suivant, problème lisible, prix et temps estimé : GDD §4).
- Petits sons courts et agréables, originaux ou de la bibliothèque gratuite de Roblox (aucun fournisseur payant, import par le propriétaire).
- Le moins possible de bugs de collision et de gravité : visiteurs sans physique (déjà le cas), objets ancrés, tests de collision de l'avatar à chaque porte par le QA.
- Pris en charge par l'UI/UX dès la phase 2 ; ajouté au GDD comme critère d'acceptation.

## DEC-021 — Direction artistique du kit validée ; suite de la phase 2 : écran Paramètres (2026-12-06)
Le propriétaire valide la direction artistique du kit visuel de la phase 3 (planches `assets/references/kit-2026-12-06/kit_P1-P3.png`, Art Bible v0.2) : « oui elle me plait tu peux avancer ». Les 15 idées de l'Art Bible §26 restent à choisir par lui (pas de choix fait à sa place). Les modèles n'entrent dans le jeu qu'en phase 3, importés par lui (D7). L'écart d'échelle (0,28 m par stud dans les modèles) sera tranché à l'import.
Suite décidée par le Studio Director (organisation, réversible) : finir la phase 2 avec l'écran **Paramètres** (D10, `docs/ui/SETTINGS_SPEC.md`) : d'abord le Lead Luau (champ `settings` du schéma de sauvegarde + Remote `SettingsSave` validée par le serveur), puis l'UI/UX (écran). En parallèle, le QA prépare le test du critère 19 et la checklist de la porte G2 (5 testeurs extérieurs, 10 minutes sans aide).

## DEC-022 — Les 15 idées visuelles de l'Art sont toutes retenues (2026-12-06)
Après lecture de l'Art Bible §26, le propriétaire garde l'ensemble : « garde toutes les idée c'est parfais ». Les 15 idées entrent dans le kit de la phase 3 (production par l'Art, import par le propriétaire selon D7), dans les budgets de triangles et de performance de l'Art Bible §23 ; leur ordre de production sera fixé par l'Art et le Studio Director au début de la phase 3.

## DEC-023 — Phase 3 lancée avant la porte G2 (exception, 2026-12-06)
Le propriétaire ne peut pas jouer maintenant mais demande de « passer à l'étape suivante quand même ». C'est une **exception** à la règle de l'audit (« aucune phase ne démarre avant que la porte précédente soit cochée » ; G2 = 5 testeurs extérieurs, 10 min sans aide), signalée au propriétaire.
- Restent ouverts : test PS5 (croix bas, vibrations), import des sons gratuits, porte G2 (`tests/manual/PORTE_G2_TESTEURS.md`, seuils à valider par le propriétaire).
- La porte G2 doit être passée **avant la fin de la phase 3** ; si elle échoue, on corrige la boucle de jeu avant d'ajouter du contenu (priorité de l'audit conservée).
- Phase 3 (« prototype joli ») : vraie montagne et horizon (terrain fixe conçu à la main, D2), échelle du monde à trancher (Art Bible §25 : modèles à 0,28 m par stud, jeu à 1 m = 1 stud), pistes modélisées, intégration du kit (57 objets + 15 idées, DEC-021/022) importé par le propriétaire (D7) d'après une liste d'import fournie par l'Art.
- Toute modification de la place dans Studio (nouveau terrain) est soumise à l'accord du propriétaire avant exécution (règle de sécurité).

## DEC-024 — Vraie montagne : terrain remplacé, échelle 2,5, vallées du nord retournées (2026-12-06)
Réponse du propriétaire (« oui pour tout ») aux trois demandes du Studio Director :
1. Remplacement du terrain de la place de test par l'outil `tools/studio/BuildMountain.luau` (massif, 6 vallées, horizon, lumière). Place enregistrée avant (version 53 de la place de test) ; retour arrière : `StudsPerMeter = 1` puis `BuildGreybox`.
2. Échelle du monde `World.StudsPerMeter = 2,5` (valeurs de jeu toujours en mètres) et **rotation de 180° des 3 vallées du nord** pour qu'elles montent vers le sommet : amende DEC-011 (« translation seule ») pour ces vallées.
3. La piste et le téléski de test devenus trop courts sont retirés et remboursés (profil `_DEV` seulement).

## DEC-025 — D7 levée : Claude importe lui-même les modèles (2026-12-06)
Demande du propriétaire : « ne prend pas en compte la règle du D7 et fait l'import des modèles toi-même. » **D7 est amendée** : le Studio Director importe le kit (73 objets, `assets/models/IMPORT_PHASE3.md`) dans la place de test MET_Sandbox.
- Moyen : envoi par Open Cloud depuis Studio (`open_cloud_invoke` de l'Assistant MCP, jeton temporaire de Studio, droits `asset:read` et `asset:write` activés par le propriétaire). **Toujours aucune clé API dans les fichiers ni dans les logs** (règle Partie 9 inchangée).
- Les modèles sont créés sur le compte Roblox du propriétaire ; ils sont permanents (suppression seulement depuis le Creator Dashboard). Un seul envoi par objet, jamais de renvoi pour contourner une modération en attente.
- Après insertion : taille contrôlée contre la liste (± 2 %), palette de l'Art, ancrage, pivot au sol, rangement à `ReplicatedStorage.MET_Assets.<Dossier>.<Nom final>`.
- Le dossier d'envoi doit être autorisé par le propriétaire dans les paramètres MCP de Studio (Claude ne modifie jamais ces permissions).

## DEC-026 — Un 3e agent en parallèle pour préparer la phase 4 (alpha) (2026-12-06)
Demande du propriétaire : « peut tu mettre un agent en paralele sur la phase suivante ». Exception à la règle « 2 agents en parallèle maximum », limitée à ce cas : un 3e agent (game-economy-designer, seconde instance) écrit **seulement** la spécification de la phase 4 (alpha) dans un fichier neuf, `docs/design/PHASE4_ALPHA_SPEC.md`. Il ne touche ni au GDD, ni au code, ni aux fichiers de la phase 3 en cours. Aucun code de la phase 4 avant validation de cette spécification par le propriétaire et passage des portes G2 et G3.

## DEC-027 — Les 3 choix de la phase 3 sont validés (2026-12-06)
Réponse du propriétaire : « Je dis oui pour les 3 choix. » (GDD v1.3 §10.9)
1. **La note de beauté remplace « +1 de satisfaction par décoration »** : 3 lieux (pied des pistes, location, café), rayon 30 m, bonus de variété, plafond 100 par lieu, terme Beauté de 0 à +10 (même plafond qu'avant).
2. **2e tasse au café** : jusqu'à 40 % des clients selon la beauté du café, au prix normal (argent payé par des clients, conforme à D11).
3. **« Station de carte postale » (beauté 90) donne l'arche d'accueil**, sans argent (exception à « une prime par objectif »).
Le Lead code la phase 3 d'après le GDD v1.3 §10.6 et §10.10 ; critères d'acceptation : §10.8.

## DEC-028 — D13 : histoire « L'héritage de la montagne », agent Narrative Designer créé (2026-12-06)
Recopiée depuis `docs/Audit_2026-12-06.md` (« Décisions du créateur », sections « Histoire et missions » et « Cinématiques ») sur demande du propriétaire.
- **D13** : histoire d'aventure en 10 chapitres, « L'héritage de la montagne », **jamais obligatoire**, environ 20 heures (missions de 5 à 15 min, environ 2 h par chapitre, dialogues de 2 à 3 lignes toujours passables, primes en argent conformes à D11, une cinématique à la fin de chaque chapitre, un nouveau chapitre par saison après le lancement). 10 cinématiques d'histoire doublées en anglais et sous-titrées.
- **D13 prime sur DEC-016** : la vallée du joueur **démarre avec les vestiges de la station d'Émile** (gare, téléski, refuge, panneaux), en réutilisant le décor « station abandonnée » existant ; le joueur les répare ou les remplace. La « vallée enneigée vierge » de DEC-016 (point 1) est abandonnée. Le point 2 de DEC-016 (Narrative archivé jusqu'à l'alpha) est aussi remplacé : l'agent est créé maintenant.
- **Agent `narrative-designer` créé** (`.claude/agents/narrative-designer.md`), 7e rôle actif, propriétaire de `docs/NARRATIVE_BIBLE.md` (reprise, plus en pause) et de `docs/narrative/`. Documents seulement ; aucun code.
- Calendrier : chapitre 1 (tutoriel) écrit en phase 3 ; chapitres 2 à 7 en alpha, 8 à 10 au lancement. Animation et Audio activés en alpha.
- Intégration en jeu des vestiges d'Émile : le Lead Luau **propose un plan au créateur avant de coder**.
- La limite de 2 agents en parallèle reste en vigueur (DEC-002, DEC-005).

## DEC-029 — Choix de la phase 4 (alpha) validés (2026-12-06)
Réponse du propriétaire : « Je trouve que toutes tes recommandations me conviennent. » Les 11 points de `docs/design/PHASE4_ALPHA_SPEC.md` §7 sont tranchés selon les recommandations :
1. Porte G4 : critères du tableau du §1 de la spec validés (10 testeurs extérieurs pendant 7 jours, indicateurs, performance, sécurité, économie).
2. Périmètre : socle (blocs A à D) seul ; visiteurs légendaires en premier extra s'il reste du temps ; contenu d'environ 1 h 40 accepté pour G4.
3. Télésiège : 2e couloir de remontée dans le gabarit (terrain toujours fixe, D2).
4. Jour et nuit en alpha : oui (cycle de 20 min).
5. Gains hors ligne : 15 % + 5 % par rôle d'employé, au plus 25 %, plafond 2 h, absence minimale 5 min.
6. Récompense de retour : 3 min de revenu + 1 coffre toutes les 20 h, cumul 3.
7. Cabane dans les arbres : 2 400 €, dès 1 étoile, non démolissable, 3 avantages.
8. Animation : l'Animation Specialist est réactivé à l'alpha pour les cinématiques (la narration est déjà active depuis D13, DEC-028).
9. Coffres : apparences seulement, 24 objets, 70/22/7/1 %, éclats, aucun achat.
10. Collaborateur (D8) : au plus 10 % du solde par session (5 000 € max), pas de démolition, permission non sauvegardée.
11. Annuler / rétablir : démolition remboursée à 100 % conservée ; historique reporté après G4.
Rappel : aucun code de la phase 4 avant les portes G2 et G3 (DEC-023, DEC-026).

## DEC-030 — Plan des vestiges d'Émile validé (2026-12-06)
Réponse du propriétaire : « Pour les vestiges d'Emily, je suis d'accord avec toi. On peut faire comme cela. » Le plan `docs/reports/plan-vestiges-emile-2026-12-06.md` est accepté :
- réparer un vestige est payant (prix fixé par l'économie), le remplacer (dégager) est gratuit, remboursé 0 € ;
- profils existants : les vestiges qui touchent un objet déjà construit sont « dégagés », sans argent ; aucune prime payée rétroactivement ;
- l'Art fournit les modèles manquants (ruines de gare et de téléski, etc.).
Le Lead code l'intégration (schéma v7) après la tranche B de la phase 3.

## DEC-031 — Questions du chapitre 1 tranchées (2026-12-06)
Réponses du propriétaire (« 1. Oui. Et c'est un télésiège. 2. Il donne aussi de l'argent. Selon une probabilité que tu vas créer. 3 Oui… 4. Je ne sais pas. Peux-tu faire en sorte qu'il y ait une cohérence et faire un choix? 5. La lueur est pour guider l'héritier. 6. Oui, au chapitre 6. ») :
1. Au chapitre 1, le joueur pose son propre téléski ; le téléski d'Émile reste en ruine jusqu'au chapitre 3. Le « premier siège qui repart » du chapitre 3 est un **télésiège** : la vieille remontée d'Émile est un télésiège.
2. Les missions de l'histoire **donnent aussi de l'argent, selon une probabilité** (pages, morceau de carte et pièces du musée en plus). Le game-economy-designer crée la règle (chance, montant proportionné au niveau du joueur, plafond) dans le respect de D11 et de la marge des primes du début (GDD §10.7).
3. Le chapitre 1 dure 13 à 15 min et sert de tutoriel.
4. Choix du Studio Director, à la demande du propriétaire, pour la cohérence : ce sont **deux lieux distincts**. Le vestige de la vallée devient **« la vieille buvette d'Émile »**, réparable en café au choix du joueur (chapitre 1). Le **refuge** de D9 est un autre bâtiment d'Émile, plus haut sur la montagne, en ruine, que le joueur rebâtit comme chalet d'altitude (chapitre 8). Ainsi le café ne se confond pas avec un chalet personnel, et le refuge garde son rôle dans l'histoire.
5. **Marcel allume la Lueur pour guider l'héritier** : il l'a promis à Émile (faux suspect bienveillant ; révélé au chapitre 8).
6. Darmont Resorts n'apparaît qu'au chapitre 6.
Restent ouvertes : les questions mineures Q7 à Q10 (`docs/narrative/CHAPITRE_01_HERITAGE.md` §10).

## DEC-032 — Argent des missions au chapitre 1 : option A (2026-12-06)
Réponse du propriétaire : « A ». Les trouvailles d'Émile restent telles que le GDD v1.4 §11 les définit : au chapitre 1, elles rapportent presque rien (0 à 5 €), car les primes du tutoriel occupent déjà la marge ; elles deviennent sensibles à partir du chapitre 2. Aucune prime validée n'est baissée.

## DEC-033 — Nouvelles skills installées ; priorité des règles d'art (2026-12-06)
Demande du propriétaire : déplacer le contenu de `skills_a_installer/` (fichiers de consignes seulement, sans script, vérifiés par lui et relus par le Studio Director) dans `.claude/skills/`, sans rien remplacer, puis supprimer le dossier.
- Installées dans `.claude/skills/` : `realistic-style/`, `texture-workflow/`, `references/` (fichiers partagés par les deux skills Blender), `roblox-luau/`, `adaptations-roblox-realisme/`. Aucun conflit de nom ; copies vérifiées identiques (`diff -r`) avant la suppression de `skills_a_installer/`.
- **Règle de priorité** : l'**Art Bible** (`docs/ART_BIBLE.md`) prime sur tout ; puis **`adaptations-roblox-realisme`** prime sur **`realistic-style`** et **`texture-workflow`**. Conséquences relevées à la lecture : pas de texture ORM regroupée (cartes séparées pour `SurfaceAppearance`), pas de 2K-4K par défaut, budgets de l'Art Bible §23 plutôt que ceux de `references/polycount-budgets.md`, nommage `MET_…` du projet plutôt que `SM_` / `T_`, légère stylisation des proportions permise, validation dans Studio en qualité haute **et** basse.
- `roblox-luau` complète `roblox-luau-standards` (les deux restent). Selene reste inutilisable dans l'environnement actuel (voir INSTALLATION_REPORT).
- L'agent `art-blender-artist` charge désormais `adaptations-roblox-realisme`, `realistic-style` et `texture-workflow`, et sa fiche suit DEC-025 (D7 levée).
- Les skills sont chargées au prochain démarrage de la session. Ensuite : premier test avec l'Art (chalet de départ, textures Poly Haven CC0, captures avant/après dans Studio en qualité haute et basse).

## DEC-034 — Procédure permanente « Remodélisation réaliste » pour l'Art (2026-12-06)
Demande du propriétaire : ajouter à l'agent existant `art-blender-artist` (`.claude/agents/04-art-blender-artist.md`) une procédure permanente de remodélisation réaliste, sans créer de nouvel agent. Section ajoutée telle qu'il l'a écrite : déclencheur (« remodélise la dameuse »…), références (photos du créateur ou libres de droits, jamais de logo ni de marque réelle), choix du procédé annoncé avant de commencer (Blender précis pour les objets techniques et bâtiments ; génération 3D puis retopologie, ou ressource libre de droits, pour les formes organiques), règles (DEC-033 : Art Bible > adaptations-roblox-realisme > skills Blender ; cartes PBR séparées), validation avant import (rendu côte à côte avec la photo, triangles, textures, dimensions, accord du créateur), import DEC-025 dans MET_Sandbox avec captures en qualité haute et basse à côté de l'ancien modèle, remplacement seulement après accord en gardant l'ancienne version, compte rendu en 5 lignes, honnêteté si le niveau n'est pas atteint.
Précision du Studio Director : les captures Studio et l'import sont faits par le Studio Director (l'agent Art n'a pas d'accès au MCP de Studio) ; aucun Blender MCP n'est installé à ce jour (l'Art travaille par scripts Blender en ligne de commande), la génération 3D à partir de photos n'est donc pas disponible pour l'instant ; toute prestation payante demande l'accord du créateur.

## DEC-035 — Condition des portes G2 et G3 levée : la phase 4 démarre (2026-12-06)
Réponse du propriétaire à la question « garder la règle ou la lever pour commencer la phase 4 sans le test des 5 testeurs » : « on lève la regle et on avance phase 4 ».
- La condition « aucun code de la phase 4 avant les portes G2 et G3 » (DEC-023, DEC-026, rappel de DEC-029) est **levée**. Le code de la phase 4 (spécification `docs/design/PHASE4_ALPHA_SPEC.md`, validée par DEC-029) peut commencer.
- Recommandation du Studio Director, notée sans être imposée : faire quand même le test G2 (5 testeurs extérieurs, 10 min sans aide) dès que possible, car il révèle vite ce qui bloque les vrais joueurs ; il reste un critère de la porte G4.
- Ordre de travail : lots du §6 de la spécification, chemin le plus court 1 → 2 → 3 → 6 → 7, puis 4, 5, 8 ; limite de 2 agents en parallèle inchangée (DEC-002) ; contrats `src/shared/Types` écrits par le Lead avant tout autre code ; relecture sécurité QA à chaque lot.
- Le schéma de sauvegarde de l'alpha sera la **v8** (la v7 existe déjà, vestiges d'Émile) : la spécification parle de « v6 », numéro devenu faux.

## DEC-036 — Location de skis : la planche 31 fixe les 3 niveaux (2026-12-07)
Question du Studio Director : le chalet v2 fait d'après la planche 09 ressemble plus au niveau 2 de la planche 31 qu'à la petite cabane du niveau 1 ; le garder pour le niveau 2 et refaire le niveau 1 ? Réponse du propriétaire : « Oui, je suis d'accord avec toi, on le garde pour le niveau 2 et on refait pour le niveau 1. »
- La planche `assets/references/objets/31_location-3-niveaux.jpg` est la référence des 3 niveaux de la location : niveau 1 petite cabane en bois, niveau 2 chalet moyen (bois et pierre), niveau 3 grand chalet de luxe.
- Le modèle `MET_Building_Rental_L1_V2` (planche 09, importé dans MET_Sandbox) devient la **base du niveau 2** (à renommer et à recaler sur l'emprise du niveau 2 par l'Art ; la v1 du niveau 2 est gardée jusqu'à l'accord du créateur sur le comparatif).
- Le **niveau 1 est refait** d'après le niveau 1 de la planche 31 (procédure DEC-034).
- Enseigne : « Location », jamais « SKI RENTAL » ni marque (consigne du créateur sur la planche 31).
- Conséquence : le point « pignon en façade + balcon = signature du niveau 2 » de l'Art Bible §22 est à réécrire par l'Art d'après la planche 31.
## DEC-037 — Enseigne de la location en bois (2026-12-07)
Question du Studio Director : l'enseigne du chalet de location (base du niveau 2, DEC-036) en bois, comme sur la capture, ou en rouge comme le demande l'Art Bible ? Réponse du propriétaire : « non comme maintenant c'est parfais ».
- L'enseigne reste **en bois** (SurfaceAppearance `rough_wood` sur la pièce `_Red`). **Exception à l'Art Bible** (enseigne rouge) pour la location ; l'Art note l'exception dans l'Art Bible.
- Le texte « Location » reste posé par le jeu (SurfaceGui), pas modélisé.## DEC-038 — Préréglage « Ultra » renforcé, pensé pour la PS5 (2026-12-07, backlog)
Demande du propriétaire : « Je voudrais aussi une qualité ultra dans les paramètres du jeux pour les joueur ps5 plus tard ».
- Le préréglage Ultra existe déjà dans l'écran Paramètres (`docs/ui/SETTINGS_SPEC.md` §2, `SettingsRules`), mais il ne diffère presque pas d'Élevé (seulement la distance du décor et le post-traitement).
- Limite à dire au joueur : la qualité de rendu du moteur (niveau graphique 1 à 10) reste gérée par Roblox ; sur console, Roblox la règle lui-même. Le jeu ne peut régler que **son propre niveau de détail**.
- Contenu prévu pour Ultra (à chiffrer par ui-ux et le Lead, à mesurer par le QA sur PS5) : forêt plus dense, plus de petit décor (rochers, barrières, balises, lampadaires), décor lointain plus détaillé et plus loin, traces dans la neige plus longues, flocons plus fins et plus nombreux, plus d'effets (vapeur, poudreuse soulevée par la dameuse, reflets), textures détaillées (SurfaceAppearance) sur plus de modèles, et plus de visiteurs visibles seulement si le budget D3 est relevé par le propriétaire.
- Proposé par défaut sur PS5 si la mesure du QA tient 60 images par seconde (sinon Élevé). Pas prioritaire : après l'alpha, avec le passage console.
## DEC-039 — D14 : feuille de route Fable (2026-12-07)
Décision du créateur, ajoutée à l'audit (section « Feuille de route Fable ») et confirmée dans le fil : « on reste sur Opus pendant tout le développement. Claude Fable 5.2 ne sera utilisé que dans la fenêtre entre « jeu prêt à lancer » et « lancement réel », chantier par chantier, avec mon accord et un budget fixé. »
- **D14** : Opus pendant tout le développement. Fable 5.2 seulement entre « jeu prêt à lancer » et « lancement réel », un chantier à la fois, chacun avec l'accord du créateur et un budget fixé à l'avance. Ordre conseillé : revue complète, simulateur d'économie, vérification de l'histoire, testeur automatique, dernière revue ; copilote des saisons après le lancement (prompts prêts dans l'audit).
- **Exception** : si Opus échoue deux fois sur un système critique, le Studio Director peut **proposer** Fable au créateur pour ce seul problème (accord et budget requis).
- Le Studio Director et les agents **ne lancent jamais Fable d'eux-mêmes**. La règle permanente « aucune dépense, aucun fournisseur payant » reste vraie en dehors de ces chantiers autorisés un par un.
- Sauvegardes de l'alpha publique : avant le lancement, le créateur choisira entre remise à zéro et conversion vers le nouveau réglage de l'économie.
## DEC-040 — Refonte des 10 premières minutes, formule « boutons puis construction libre » (2026-12-07)
Contexte : 1er test du créateur sur PS5 (lot 2 de la phase 4) : 5 minutes sans savoir quoi faire, interface et menu de construction qui ne donnent pas envie, cinématique d'ouverture trop lente, pas de PNJ modélisés ni de sons, et un début qui « ne ressemble pas au gameplay de base » des tycoons Roblox. Réponse du créateur à la proposition : « Oui, je trouve l'idée du début où l'on appuie sur des boutons, puis le menu constructible vient un peu plus tard pour modifier la station, c'est très intéressant. »
- **Formule hybride** : les 10 à 15 premières minutes se jouent avec des boutons d'achat au sol (chaque achat fait apparaître l'objet dans le monde) ; ensuite, la construction libre se débloque, avec un nouveau menu de construction, pour modifier et agrandir la station.
- **Pause** des lots suivants de la phase 4 (le lot 2 commité reste en place).
- La refonte comprend : interface repensée, nouveau menu de construction, cinématique courte et rythmée qui raconte une histoire, PNJ modélisés, sons et **musique d'ambiance** (libre de droits).
- **Économie à revoir** (le créateur trouve que l'argent rentre peut-être trop lentement) : à traiter avec la refonte, après l'étude.
- Ordre : étude des tycoons Roblox (`docs/design/ETUDE_TYCOONS_ROBLOX.md`), puis maquettes validées par le créateur, puis seulement le code, puis le test des 5 proches (porte G2) **avant** de reprendre la phase 4.
## DEC-041 — Rythme du début : clients en croissance rapide, boosts, améliorations sans fin (2026-12-07)
Contexte : captures d'un tycoon à boutons envoyées par le créateur (`assets/references/tycoons/`). Questions du Studio Director : boosts gratuits ou payants ? revenu affiché par seconde ? Réponse du propriétaire : « Vaut mieux faire les deux pour le fois de argent. Non, on va pas gagner de l'argent toutes les secondes, mais peut-être augmenter le nombre de clients qui arrivent dès le début. Que ce soit exponentiel. »
- **Boosts ×2 argent et vitesse en plus : les deux formules.** Gratuits et temporaires (récompense quotidienne, objectifs) pendant le développement ; une version payante en Robux sera proposée au lancement, avec l'accord du créateur sur les prix (D2 et règles de monétisation inchangées).
- **D11 reste vraie** : l'argent vient des skieurs, pas d'un revenu automatique « par seconde ».
- **Clients en croissance rapide** : au tout début, 1 ou 2 skieurs ; chaque première amélioration en fait venir nettement plus tout de suite, ce qui finance les améliorations suivantes, très vite dès le début.
- **Beaucoup d'actions dès le début, et encore à 20 minutes** : sous-améliorations (petites améliorations de chaque bâtiment ou remontée) et **arbre de compétences** pour qu'il reste toujours quelque chose à améliorer.
- Les autres demandes des captures (icônes au bord de l'écran, récompense quotidienne, flèche de guidage, sons partout, chalet final bloc par bloc en étape à part) sont prises dans la refonte DEC-040.
- Valeurs chiffrées : game-economy-designer, dans `docs/design/ETUDE_TYCOONS_ROBLOX.md`, puis validation du créateur avant tout code.
- **Contradiction avec D11 tranchée (2026-12-07)** : D11 interdit de vendre un bonus ou un multiplicateur en Robux. Réponse du créateur : « Oui, tu as raison, on parlera des boosts avant le lancement. » **D11 reste en vigueur** : les boosts sont gratuits (gagnés en jouant) ; la question des boosts en Robux sera rediscutée avant le lancement.
## DEC-042 — Chaque achat amène le suivant : guichet tenu par le joueur, puis employés (2026-12-07)
Message du créateur : « chaque petit ajout amène au prochain. [...] il faut voir vraiment très très loin. Rajouter le plus de détails, pouvoir acheter le plus de choses. [...] ramener le plus de clients possible. Mais il faut qu'au début, on puisse voir chaque client. Peut-être pouvoir avoir un moment où on doit être au guichet pour encaisser les clients, puis plus tard il y aura des PNJ qui encaisseront à notre place. »
- But du joueur : **attirer le plus de clients possible** ; chaque achat en fait venir plus, ce qui paie l'achat suivant.
- **Beaucoup de détails et de choses à acheter**, petites et grandes, pour qu'il y ait toujours un achat à portée de main.
- **Au début, chaque client est visible** (1, puis 2, puis de plus en plus).
- **Le joueur encaisse lui-même au guichet** au début ; ensuite on **embauche des employés** qui encaissent à sa place, puis on les améliore.
- Synthèse complète : `docs/reports/point-vision-progression-2026-12-07.md`. Chiffres : étude économie (A1). Écrans : maquettes ui-ux (A2).
## DEC-043 — Cinématique d'ouverture de 8 s, rythme rapide et constant, village de montagne (2026-12-07)
Questions du Studio Director après l'étude `docs/design/ETUDE_TYCOONS_ROBLOX.md` (cinématique 8 s ou 18-20 s ; garder le rythme rapide ou ralentir après 15 min ; ajouter le village). Réponses du créateur : « Je pense que celle de 8 secondes, c'est la meilleure. Et oui, on garde cette idée et ce rythme de vitesse. Il faut que tout soit constant le plus possible. » puis « 1. Oui 2. Non que 8s 3. Évidement on Garde le même rythme ».
- **D12 modifiée** : la cinématique d'arrivée du 1er lancement dure **8 s** (au lieu de 20 à 40 s), passable, rythmée, qui raconte en images l'héritage d'Émile et montre le vrai jeu. Une seule version (pas de version longue). Le prologue complet peut rester consultable plus tard (journal). Les cinématiques de palier de D12 restent courtes (≤ 8 s pour le carnet d'Émile).
- **Rythme** : on garde la courbe rapide de l'étude (télésiège possible dès la 1re session, ≈ 4 500 € gagnés en 25 min) ; **le rythme doit rester le plus constant possible** (pas de longs moments sans achat), et on **ajoute du contenu** derrière au lieu de ralentir. L'ordre de grandeur « quelques centaines d'euros par session » de l'audit est remplacé.
- **Village de montagne : accepté comme grande étape après la refonte.** Zone « Village » d'environ 400 × 250 m sous chaque vallée (terrain libre avant le bord de la carte, à remodeler en terrasses), qui ramène des clients (lits, gare et petit train de montagne, boutiques, restaurants, patinoire). Se débloque vers 20 à 30 min de jeu. Fluidité sur PS5 à mesurer (6 joueurs, 6 villages). Références : `assets/references/tycoons/ville-hiver-*.jpg` (inspiration seulement).
- Vidéo de présentation en drone (la station qui se construit) : à tourner dans Studio près du lancement ; idée d'offrir au joueur le « film de sa station ».
## DEC-044 — Rendu lointain : rayon de chargement 3 072 studs, horizon en fidélité Precise (2026-12-07)
Mission du créateur : « corriger les bugs d'affichage à longue distance ». Mesuré dans MET_Sandbox (rapport `docs/reports/point-rendu-lointain-2026-12-07.md`, captures `docs/reports/rendu-lointain/`).
- `Workspace.StreamingTargetRadius` : **1 024 → 3 072 studs** (recommandation de TechnicalArchitecture §6 jamais appliquée depuis l'échelle 2,5). Coût mesuré sur le client Studio : +≈ 37 Mo (terrain et physique), instances 3 750 → 9 461. À mesurer sur PS5 et sur un mobile d'entrée de gamme ; repli possible à 2 048 si la mémoire mobile dépasse le budget (1,2 Go).
- Horizon : 64 MeshParts en `RenderFidelity.Precise` (au lieu de Performance).
- Limites du moteur constatées (non réglables) : terrain non dessiné au-delà d'environ 1 400-1 500 studs en qualité max et d'environ 700 studs en qualité basse. Réponse prévue : maillage silhouette du massif (Art) et brume selon le préréglage graphique (Lead).
- Changements faits dans le place (Édition). Le place est en Team Create : Studio les a enregistrés tout seul (vérifié le 2026-12-07 : rayon 3 072, 64 MeshParts Precise, « aucun changement à enregistrer »).
- Complément du 2026-12-07 (accord d'avance du créateur, DEC-045) : `LevelOfDetail = Disabled` sur les 33 modèles de l'horizon (cause des trous du sommet C) ; silhouette maillée du massif importée (asset 125932037538758, `MET_Map.Horizon.MassifSilhouetteMesh`, pièces tournées de 180°). Les horizons v2 ne sont pas importés (inutiles). Qualité basse : massif lointain non dessiné, limite du moteur acceptée.
## DEC-045 — Maquettes validées ; arbre de compétences agrandi, débloqué par l'XP (2026-12-07)
Réponse du créateur aux maquettes (`docs/ui/REFONTE_UI.md`, `docs/ui/maquettes/`) : « Je trouve que l'interface est très bien. [...] pour le moment, on garde celle-ci et on peut la coder. Avant tout, je veux qu'on pense à revisiter l'arbre de compétences en ajoutant le plus de compétences possible à pouvoir rajouter. Ces compétences se débloquent avec de l'XP. Cet XP se gagne en faisant de l'argent. En construisant des bâtiments, etc. »
- **Maquettes A2 validées** : l'interface de la refonte peut être codée (DEC-040). Les retouches viendront des tests avec les proches.
- **Avant le code** : l'arbre de compétences est revu et **agrandi** (le plus de compétences possible, sur la durée du jeu).
- **XP** : les compétences se débloquent avec de l'**XP** (remplace les « points gagnés aux paliers de skieurs » de l'étude §4.11). L'XP se gagne en jouant : argent gagné grâce aux skieurs, constructions, améliorations, etc. Le créateur laisse le game-economy-designer définir les sources et les montants d'XP.
- L'XP n'est pas de l'argent (D11 intacte) ; elle ne s'achète jamais avec des Robux.
- **Accord d'avance du créateur (2026-12-07)** : « Je te donne mon accord d'avance » pour importer dans MET_Sandbox la silhouette du massif et remplacer les modèles d'horizon troués par leurs versions corrigées (envoi Open Cloud, un envoi par objet, contrôle après import, captures avant/après).
## DEC-046 — Arbre de compétences validé, roche lointaine plus foncée, caissière Léa (2026-12-07)
Réponses du créateur aux 5 questions (via la conversation du projet) : « 1. Oui 2. Oui 3. Je trouve cela raisonnable et toi 4. Oui 5. Léa ».
- **Roche lointaine** : `RockFar` passe de #7F93B0 à **#4E596B** (Art Bible §27.5), pour qu'elle ne se fonde plus dans la brume. Appliqué dans MET_Sandbox le 2026-12-07 (51 pièces d'horizon et de la silhouette, plus les modèles source de `ReplicatedStorage`) ; silhouette du massif abaissée de 12 studs (des bords perçaient la neige une fois foncés). À reporter dans la palette de l'Art et dans `BuildMountain` (Lead).
- **Arbre de compétences** (`docs/design/ARBRE_COMPETENCES_XP.md`) validé avec les trois recommandations : clients patients sans limite au guichet tant qu'il n'y a pas d'employé, puis 60 s ; arbre ouvert au niveau 3 (≈ 4 min) ; arbre « rapide » (fini vers 7 h), complété à chaque saison.
- **Caissière : Léa** partout (maquette, étude, chapitre 1) ; « Lucie » et « Zoé » abandonnés.
- Suite : la refonte peut être codée (DEC-040, DEC-045) : contrats et serveur (Lead), interface (UI/UX).
## DEC-047 — Arbitrages techniques du Studio Director pour la refonte (2026-12-07)
Écarts relevés par le Lead en écrivant les contrats B1 (commit 19e0658). Tranchés par le Studio Director (choix réversibles, dans le cadre de DEC-040 à DEC-046) :
- **Employés** : la refonte (postes Guichet / Location / Buvette, pas de salaire au prototype, contrats `PostHire`, `crew`) remplace la spec du lot 4 de l'alpha (rôles, salaires, `StaffHire`…). La spec du lot 4 sera réécrite par l'économie à partir de la refonte.
- **Cadeau du jour** : il remplace la récompense de retour de DEC-029 (point 6), comme le proposait l'étude. Rien ne repart à zéro si un jour est manqué (ARBRE §3.1 l'emporte sur REFONTE_UI §4).
- **Patience au guichet** : DEC-046 l'emporte sur l'étude (45 s) : sans limite avant la 1re embauche, puis 60 s.
- **Profils de test `_DEV`** (migration v9) : passés en construction libre avec Léa déjà embauchée, sans XP rétroactive. Ne concerne que la place de test.
- Restent à l'économie : jour réel = jour UTC du serveur (proposé), rang des copies, plafonds du Village, boost offert quand le stock est plein.
## DEC-048 — Construction encadrée : des emplacements au choix, plus de placement libre (2026-12-07)
Décision du créateur : « Je veux pas qu'on soit complètement libre sur où on veut mettre les choses. Il faudrait qu'il y ait pour chaque construction plusieurs choix d'emplacement, pas la liberté de le mettre où on veut. Il y aura plusieurs configurations de villes, mais elles seront encadrées. »
- **Remplace la « construction libre »** de DEC-040 (après les boutons au sol) et les pistes de l'audit sur le placement (audit, « 10. Une construction plus fine » : rotation libre, grille fine). Le moment du déblocage (carnet d'Émile, ≈ 12 min 40) ne change pas : on débloque le **choix des emplacements** au lieu du placement libre.
- Pour chaque construction : **plusieurs emplacements prédéfinis** dans la vallée ; le joueur en choisit un. Les combinaisons donnent plusieurs configurations de station (puis du village, DEC-043), toujours harmonieuses.
- Confirmé par le créateur le 2026-12-07 (« Oui pour les pistes, mais faut que tout soit au maximum simplifié. Et extrêmement intuitif. ») : bâtiments, remontées et chalets suivent la règle des emplacements ; les pistes gardent un tracé libre par points de contrôle et le petit décor reste libre dans une zone. **Exigence** : tout doit être simplifié au maximum et extrêmement intuitif (1er test PS5 : le créateur était perdu 5 min) ; une piste doit se tracer en quelques appuis à la manette.
- Retour du créateur après un test, sur PS5, d'un tycoon de parc d'attractions connu (2026-12-07) : aucun guidage et une interface peu adaptée à la PS5 (à éviter absolument) ; un menu de construction clair mais trop chargé (le nôtre sera plus court) ; des emplacements préfaits (confirme DEC-048) ; « L'accroche du début du jeu est vraiment indispensable. » Rien n'est copié de ce jeu.
- Ce que ça change : contrats de construction (un identifiant d'emplacement au lieu d'une position et d'une rotation, validation serveur plus simple), menu de construction de la maquette d (choisir parmi les emplacements surlignés), spec des emplacements par vallée (économie et design, avec l'Art pour les repères au sol), migration des profils (objets déjà posés rattachés à l'emplacement le plus proche). Rien de ce qui est en cours n'est jeté : les boutons au sol, le guichet, l'XP et l'arbre ne dépendent pas du placement.

## DEC-049 — Cinématique d'ouverture v2.1 et télésiège d'Émile (2026-12-07)
- Validé par le créateur (« Oui oui et ouiiiiii ») sur `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` v2.1 (style de caméra de sa vidéo de référence, `docs/reports/point-style-cinematique-2026-12-07.md`).
- Plan 4 de l'ouverture : trois gestes au ralenti avec les mots « Achète ! », « Construis ! », « Encaisse ! » (EN : "Buy!", "Build!", "Cash in!"), animés à 12 images par seconde ; le logo passe au plan 5, pendant la descente en spirale (une ligne de texte par plan).
- Télésiège d'Émile (précise DEC-031) : les sections 1 et 2 se réparent au chapitre 2 ; la section 3 au chapitre 3, avec sa cinématique.

## DEC-050 — Plaques d'achat carrées, pas de nom « ALPIKA » affiché (2026-12-07)
- Tranché par le Studio Director dans le cadre de l'autonomie donnée par le créateur le 2026-12-07 (« avance avec tout ce que tu recommandes de toi-même. Jusqu'à la version PS5. »). Réversible.
- Plaques d'achat (planche 50, `docs/reports/point-art-planches-39-55-2026-12-07.md` §A, Art Bible §29) : dalle **carrée** en bois cerclé de fer (6 × 6 studs pour le petit commerce et le décor, 8 × 8 pour les chantiers), avec l'anneau d'état et la lanterne de la maquette validée (DEC-045) ; lueur **verte** pour « disponible » (charte UI), et non dorée comme sur la planche.
- « ALPIKA » n'est pas affiché dans le jeu : la station est celle du joueur (héritage d'Émile). On garde seulement l'emblème de la montagne sur les tenues, l'arche, l'hélicoptère et le podium. Les planches restent des références visuelles.

## DEC-051 — Construction encadrée : spec B6 retenue et arbitrages (2026-12-07)
- Tranché par le Studio Director (autonomie du créateur du 2026-12-07). Réversible.
- Spec retenue : `docs/design/CONSTRUCTION_ENCADREE.md` (Triangle ouvre le menu sur le conseillé ; Bâtir / Pistes / Décor ; 2 à 4 emplacements numérotés par construction ; 3 appuis pour le conseillé ; 3 tracés de piste proposés ; décor libre hors emplacements et allées ; déplacer gratuit, démolir rembourse). Contrôle : `tools/validation/economy_construction_spots_check.py` (53 contrôles). Aucun prix ne change.
- Vieux télésiège d'Émile : son vestige passe de x = 112 à x ≈ −125, sur le 2e couloir de remontée du gabarit (GDD §11.4 E5), pour qu'une 3e piste puisse partir de la gare amont.
- Remontées : jusqu'à l'alpha, le téléski et le télésiège d'Émile gardent une seule ligne chacun (vestiges réparés) ; le choix de ligne arrive avec une remontée neuve.
- Cinématique du carnet (plan K3) : on montre les emplacements achetables à ce moment (petits commerces, luge, location), pas le restaurant d'altitude ni une 2e remontée ; pas de « café neuf ».

## DEC-052 — Hiérarchie des documents du Réveil, buvette non dégageable, chapitre 2 au carnet (2026-12-07)
- Tranché par le Studio Director (autonomie du créateur du 2026-12-07). Réversible. GDD passé en v1.5 (alignement sur DEC-043 à DEC-051, aucune valeur économique changée ; contrôles 53/53 et 39/39).
- Hiérarchie : pour le Réveil (10 premières minutes), `docs/design/ARBRE` §3 et `EconomyProgression` l'emportent sur le GDD §4 à §6 ; le modèle D3 reste la référence du moteur de visiteurs.
- La buvette d'Émile est le seul café jusqu'à l'alpha : elle se restaure (3 plaques) et n'est **pas dégageable** (conséquence de « pas de café neuf », DEC-051).
- Le chapitre 2 s'ouvre à la fin de la cinématique du carnet (≈ 12:41) ; la section 1 du télésiège (≈ 13:44) tombe donc dans le chapitre 2 comme le veut DEC-049. Aucun chiffre ne bouge.
- Reporté : prix du 3e vieux panneau (caché) — 5 € proposé, à simuler avant d'être écrit ; réécriture GDD v2.0 des §4 à §6 et §10.5 après le test des proches (porte G2).

## DEC-053 — Chevauchement chapitre 1 / chapitre 2, script des cinématiques v2.2 (2026-12-07)
- Tranché par le Studio Director (autonomie du créateur du 2026-12-07). Réversible.
- Le chapitre 2 s'ouvre à la fin du carnet (≈ 12:41, DEC-052) ; la Première Lueur devient l'épilogue du chapitre 1 (≈ 13:45 à 15 min). Pendant ce chevauchement, le journal montre le chapitre 2 comme chapitre en cours. Aucun prix ni temps d'économie ne bouge.
- `docs/narrative/CINEMATIQUE_OUVERTURE_V2.md` v2.2 : K3 limité aux emplacements achetables au carnet (Shop_1-4, Sled_A/B, Rental_B/C) ; plus de choix « café neuf » ; écarts du code B4 acceptés (§8). Les croquis d'Émile en K2 restent (ses idées, sans mot ni prix).
- À reprendre après B6 (Lead) : point d'apparition à 10-15 m de la 1re plaque au lieu de ≈ 36 m ; siège du plan 3 rattaché au vestige à x ≈ −125 ; bulles de Marcel sur la ligne du bas tant qu'il n'est pas dans le monde ; `Config/Story` chapitre 2.

## DEC-054 — Plafond de remboursement calculé avec les boutons du Réveil (2026-12-07)
- Tranché par le Studio Director (autonomie du créateur du 2026-12-07). Réversible. Suite de la relecture sécurité B6 (S6-01, `docs/reports/security-b6-2026-12-07.md`).
- Les boutons au sol payés pour un objet (ex. téléski : 30 590 c) restent dans `paid` et sont remboursables comme le reste ; le plafond n'est plus une constante mais une règle : prix de base + somme des boutons de cet objet dans `EconomyProgression.Pads`. Un joueur sain n'est plus signalé « sauvegarde corrompue ». Aucun gain possible (remboursement ≤ payé, ≤ plafond calculé).
- Le déplacement du garage est refusé pendant une session de damage (S6-03) ; le rattachement des emplacements se fait hors quarantaine et garde l'objet si le crédit est refusé (S6-04).

## DEC-055 — Précisions de DEC-054 et finitions B6 (2026-12-07)
- Tranché par le Studio Director (autonomie). Réversible.
- Plafond de remboursement par niveau : pose + prix de chaque niveau atteint + pastilles des lignes ouvertes à ce niveau, chaque achat compté une seule fois au plus haut de ses chemins (bouton ou panneau). Borne anti-corruption ; le remboursement reste égal au prix payé.
- Nouvelle anomalie `loadRefundRefused` (objet gardé si le crédit de remboursement au chargement est refusé). Identifiant réservé `MaxId − 2` pour la ligne commune des petits endroits (installation fixe, jamais remboursée).
- Point d'apparition déplacé à ≈ 12 m de la 1re plaque ; répliques de Marcel sur la ligne du bas tant qu'il n'est pas dans le monde ; chapitre 2 ouvert à la fin du carnet (DEC-053).

## DEC-056 — Trois paliers visuels achetés objet par objet (2026-12-07)
- Décision du créateur (après son 3e test PS5, réponses « 3 palier » et « Acheter »). Change la progression visuelle : la station montre l'avancée du joueur.
- Chaque objet (bâtiments, guichet, banc, petits endroits, PNJ) existe en 3 versions : **1 = blocs simples** (greybox actuelle), **2 = bois et détails**, **3 = modèle réaliste** (niveau des lots P8 et P9). Exception : le **grand chalet est réaliste dès l'étape 1**.
- Le passage d'une version à la suivante **s'achète objet par objet** (plaque ou panneau d'amélioration), avec la sortie de neige d'un achat. Prix, ordre et place dans le Réveil : à fixer par game-economy-designer ; branchement : lead-luau-developer.
- Petits réglages du même test : trouvaille et ouverture de chapitre de l'histoire en petit message d'une ligne (4 s) ; embauche par le menu Équipe = plaque d'embauche marquée faite gratuitement (le Réveil n'est plus bloqué).
- Précision (2026-12-07, d'après les décisions notées, relayée par la coordination) : le « grand chalet réaliste dès l'étape 1 » est le grand chalet final construit bloc par bloc (étape prévue après la refonte), pas le chalet de location du début. Exceptions provisoires de la spec (location, dameuse, Marcel, Émile réalistes dès le départ) : en attente de l'avis du créateur.

## DEC-057 — Ordre après DEC-056 : PNJ dans la station, grand chalet bloc par bloc, puis village (2026-12-07)
Proposition de la coordination (« attaquer le grand chalet bloc par bloc, puis le village de montagne ») ; réponse du créateur : « Go on passe à la suite ».
- Ordre : 1) PNJ modélisés (P9) branchés dans la station (visiteurs, Léa au comptoir) ; 2) **grand chalet final construit bloc par bloc, réaliste dès l'étape 1** (DEC-056) ; 3) **village de montagne** (DEC-043, un village par joueur).
- Le grand chalet est **avancé** : D9 et PHASE4_ALPHA_SPEC le plaçaient après l'alpha. La cabane et le refuge de D9 gardent leur place ; le grand chalet garde ses règles D9 (argent du jeu seulement, avantages modestes, site du sommet découvert en explorant), à confirmer dans sa spec.
- Le test PS5 des plaques « Apparence » et des sons se fera quand le créateur pourra ; on ne l'attend pas.
- Références du chalet : `assets/references/objets/chalet_01` à `chalet_04` ; planches 74 à 76 à venir.

## DEC-058 — PNJ réalistes dès le départ, sans blocs (2026-12-07)
Question du Studio Director (Léa en blocs dès son embauche ?) ; réponse du créateur : « Oui bien sûr je veux voir Léa bien modélisée et pas en bloc et aussi pour les png on oubli les blocs on les met direct en réaliste roblox comme dans les plan ».
- **Visiteurs et employés (PNJ) : directement en version réaliste** (modèles P9), dès leur arrivée ou leur embauche. Pas de version 1 en blocs, pas de version 2, **pas de plaque d'apparence** pour les visiteurs ni pour les employés (DEC-056 modifiée pour eux).
- Léa apparaît au guichet, modélisée, dès son embauche ; chaque futur employé suivra la même règle.
- Les 3 paliers de DEC-056 restent valables pour les bâtiments, remontées, décors et petits endroits.
- Qualité graphique basse : affichage simplifié encore possible côté client si la performance l'exige (à mesurer par la QA), sans effet de jeu.

## DEC-059 — Grand chalet : spec validée avec un chalet complet en ~6 h (2026-12-07)
Spec `docs/design/GRAND_CHALET.md` v1.0 présentée au créateur (4 questions). Réponses : « 1 donne des précision 2 . Non 3. Oui 4. Oui et explique moi », puis « 6h ».
- **Durée** : chalet complet vers **6 h** de jeu cumulé pour le joueur central (au lieu de 8 h ; prix revus à la baisse, ≈ 3 h 20 pour un joueur pressé).
- **Aucun prérequis** : la cabane (D9) n'est pas exigée avant le grand chalet.
- **Indice de Marcel** 20 min après l'ouverture du sentier, sans flèche ni marque : accepté.
- **Premier bloc vers 50 min** (34 min pour un joueur pressé), après la réparation du télésiège d'Émile, le sentier et la pierre d'Émile : accepté.
- Le reste de la spec v1.0 (11 blocs, plaques, avantages modestes, pas de démolition, codage `gc`) est validé ; D9 respectée (argent du jeu, site secret découvert en explorant).

## DEC-060 — Grands bâtiments construits en plusieurs étapes, une plaque par étape (2026-12-07)
Idée du créateur (« le joueur passe sur une plaque, puis une première étape de construction se fait », comme la planche 75) ; proposition du Studio Director : 2 ou 3 plaques par étape pour les grands bâtiments à venir ; réponse : « Oui exactement ça me plaît et je pense que c'est le meilleur choix à faire pour le côté satisfaisant du jeu ce qui reste avant tout notre objectif principal ».
- Le grand chalet (DEC-059) se construit étape par étape sur le modèle de la planche 75 (chantier visible : échafaudages, tas de matériaux).
- Les **grands bâtiments à venir** (restaurant d'altitude, hôtel, école de ski, bâtiments du village) se construisent aussi en **2 ou 3 étapes**, chacune achetée sur sa propre plaque posée à l'endroit du chantier.
- Les petits bâtiments actuels gardent leur sortie de neige en une fois.
- Principe directeur rappelé par le créateur : **le côté satisfaisant du jeu est l'objectif principal**.

## DEC-061 — Déplacements plus rapides : marche, sprint, boost vitesse ×2 plus tôt (2026-12-07)
Retour du créateur après sa session : « pour atteindre chaque petit point de la carte, c'est un peu long au tout début. Peut-être augmenter un tout petit peu la vitesse de déplacement avec peut-être l'ajout d'un sprint. Mais évidemment, garder l'option de la vitesse x2. Et je veux qu'elle puisse arriver un petit peu plus tôt dans le jeu. »
Décision du Studio Director (réglages réversibles) :
- Marche de base : WalkSpeed **16 → 20**.
- **Sprint** maintenu (L3 manette, Maj PC, bouton mobile) : **28**, sans jauge.
- Boost Vitesse : **×1,5 → ×2** (40 pendant le boost ; le sprint n'ajoute rien pendant le boost), toujours gratuit (D11, DEC-041 : pas de Robux, à rediscuter avant le lancement).
- Plus tôt : un boost Vitesse (5 min) offert **dès le cadeau du jour 1** (en plus de l'argent du jour 1), en plus du jour 4.

## DEC-062 — Village de montagne : spec v1.0 et sommet aux pentes douces (2026-12-07)
Spec `docs/design/VILLAGE.md` v1.0 (simulation `tools/validation/economy_village_sim.py`, 25/25). Recommandations du game designer appliquées par le Studio Director, puis **validées par le créateur** (« Non tu peux continuer c'est parfais », 2026-12-07 22:07) :
- Déblocage au **1 000e client (≈ 40 min)** au lieu de 20-30 min (DEC-043 précisée) : comble le creux entre la découverte du site du chalet (≈ 34 min) et ses fondations (≈ 50 min), sans s'empiler avec la réparation du télésiège d'Émile.
- **24 plaques** (150 € à 5 250 €, total 58 600 €), village complet ≈ 2 h 54 (joueur central), un achat toutes les 2 à 8 min ; chaque étape rapporte dès son achat (satisfaction).
- Village **réaliste dès la 1re étape**, sans plaques « Apparence » (comme DEC-058 pour les PNJ).
- **Village endormi** visible dès le début, qui se réveille maison par maison.
- La buvette d'Émile reste le seul café **du front de neige** (DEC-052 précisée) ; l'auberge du village et l'hôtel de l'alpha sont distincts.
- Sauvegarde : un entier `vg` (≤ 16 octets).
- Sommet du grand chalet : accord du créateur (« oui fait ca », 2026-12-07) pour régénérer la carte avec le replat intégré à BuildMountain (pentes douces) et ajuster la silhouette lointaine. Version de départ du place : **v215**. La régénération inclura aussi le relief du village (une seule régénération).

## DEC-063 — Village v1.1 : poste de secours du village (2026-12-08)
Demande du créateur transmise par le coordinateur (« poste de secours du village : patience des clients 60 s → 70 s, plafond 80 s »). Appliqué par le Studio Director (carte blanche du créateur) dans `docs/design/VILLAGE.md` v1.1 :
- 25e plaque, n° 6 de la liste (850 €, place fixe (22 ; −290)) ; village 59 450 €, complet vers 2 h 56 (central), simulation 28/28.
- Effet : +10 s de patience au guichet après la 1re embauche, sans jamais faire dépasser 80 s **à cause du poste** ; aucune autre source n'est plafonnée (ce qui est déjà acheté reste acquis).
- Sauvegarde `vg` : plaques bits 0 à 24, sites B bits 25 à 29, intro bit 30 (16 octets au pire).
- Point ouvert (question 5 de VILLAGE.md §12) : un joueur à 90 s n'en tire rien ; alternative « +10 s toujours ». Réversible, à revoir après le test du créateur.

## DEC-064 — Améliorations rallongées : tout fini vers 6 h (2026-12-08)
Retour PS5 du créateur : « on finit vite les améliorations pour tout ». Proposition `docs/design/REEQUILIBRAGE_AMELIORATIONS.md` v0.1 (simulation 24/24) validée par le créateur (« oui pour toute les recomendation », 2026-12-08) :
- Cible : **tout fini vers 6 h** (joueur central, 6 h 13), pas plus long ; du nouveau contenu ensuite plutôt qu'étirer.
- **Beaucoup de petits achats** : lignes existantes rallongées (92 → 284 achats après le carnet), petits effets (+1,5 % de clients…), prix qui montent plus vite. Rien ne change avant 25 min ; village et grand chalet inchangés ; aucune migration.
- Nouveaux types d'améliorations (prix du forfait, carte de la buvette, prix des petits endroits, 4e renfort) : **après le prochain test du créateur**.

## DEC-065 — Budget de sauvegarde porté à 24 Ko (2026-12-08, Studio Director)
`SaveV8.spec` mesure enfin le pire cas avec les champs de la refonte : 19 926 octets, au-dessus du budget interne de 16 384 (la part de DEC-064 n'est que de +32 octets ; le reste vient des compétences, records et boutons déjà en jeu). Le budget de 16 Ko était une marge maison, très loin de la limite Roblox (4 Mo par clé). Décision réversible : budget interne porté à **24 576 octets**, seuil d'anomalie inchangé (32 Ko) ; compactage seulement si le pire cas dépasse 24 Ko.

## DEC-066 — Contenu V1 et chapitres 2 à 7 validés (2026-12-08)
Le créateur valide toutes les recommandations (« Je valide toutes tes recommandations, tu peux y aller », 2026-12-08) sur `docs/design/CONTENU_V1.md` v0.1 (simulation 19/19) et `docs/narrative/CHAPITRES_02_07_RESUME.md` :
1. Tapis de l'école actif dès la 1re étape (exception à la règle par défaut de DEC-060, pour l'école seulement).
2. École niv. 2 et hôtel niv. 2 font partie de la V1.
3. Améliorations finies vers 6 h 25 (au lieu de 6 h 13) : accepté ; après, une plaque toutes les ~30 min ; nouveaux types d'améliorations après le prochain test.
4. Cabane dans les arbres : 5 000 € en 2 étapes, ouverte avec l'école ; apparition, coffre, boost Vitesse ×2 offert une fois par jour (gratuit, D11).
5. **Guide des Neiges** ajouté à la V1 en version simple (absent du code ; l'hôtel à 3 flocons et le chapitre 4 en dépendent) : spec courte à écrire par game-economy-designer.
6. Pas de 2e vallée en V1 : le chapitre 7 s'ouvre avec l'éclairage nocturne ; « La vallée de Lina » plus tard.
7. Darmont : station en décor à l'horizon, ne prend jamais rien au joueur, défis toujours retentables. Q-B, Q-D, Q-E du résumé narratif : recommandations retenues.
8. Gains hors ligne : DEC-029 point 5 sans écart (conforme à D11) ; garde-fou `Limits.MaxOfflineRefCents` porté à 15 000 €/min.
Ordre : V1-1 (hors ligne) → V1-2 (école) → V1-4 (hôtel), puis V1-3, V1-5, V1-6 ; Art V1-0 en parallèle.

## DEC-067 — Guide des Neiges simple : 3 points tranchés (2026-12-08, Studio Director)
`docs/design/CONTENU_V1.md` v0.2 §3.10 (simulation 24/24). Appliqué selon la recommandation, au titre de la carte blanche du créateur et de sa validation de DEC-066 point 5 (réversible, à revoir après son test) :
1. La note bouge d'au plus 1 flocon par visite (1re visite = 1 flocon).
2. L'hôtel demande 3 flocons en plus du 6 000e client (date d'ouverture inchangée, ≈ 2 h 42 ; rattrapage des visites prévu).
3. Au-delà de 3 flocons, l'hôtel ne gagne rien de plus ; l'effet passe par l'attractivité (+0,05 par flocon au-delà de 2) et les primes (1 500 / 2 000 / 3 000 / 4 500 €, D11).
Nouveau lot V1-G (Guide) entre V1-2 (école) et V1-4 (hôtel).

## DEC-068 — Après le test PS5 de la V1 : 5 étoiles, village regroupé qui grandit (2026-12-08)
- Décision du créateur (fil du 2026-12-08, 07:24 UTC) :
  1. **5 étoiles au lieu de 3.** On garde 50, 65 et 80 de réputation et on ajoute 88 et 95, chacune avec une prime et un petit bonus de clients. La sauvegarde accepte déjà jusqu'à 8 étoiles.
  2. **Village regroupé, selon le plan proposé :**
     - une rue principale de la gare jusqu'à la place ;
     - les commerces autour de la place, avec la fontaine et le kiosque ;
     - quelques ruelles, et les grands bâtiments au bout de la rue ;
     - des terrasses qui suivent la pente ;
     - la progression est gardée : seules les positions changent.
  3. **Ajout du créateur :** des améliorations pour agrandir le village, sous forme de **petits lotissements** qui reprennent les maisons d'habitation déjà modélisées. Le village démarre en cœur serré et grandit jusqu'à ce que sa version finale occupe **toute la place disponible** pour le village.
- Retours du même test, déjà lancés :
  - un socle jusqu'au terrain pour les bâtiments en pente ;
  - les grands panneaux d'arrivée retirés ;
  - les transats et le banc regroupés ;
  - un guide « Y aller » avec les pas au sol.
- **Validé (07:24 UTC, « 3 oui »)** : niveaux 2 à 4 du guichet d'Émile (apparence bois puis vrai guichet, petit bonus par niveau) et boost gratuit « Coup de feu au guichet » ×1,5 sur les achats des skieurs pendant 2 min, toutes les 10 min, sans cumul avec la Fête (le plus fort compte).

## DEC-069 — Ouverture du chapitre 7 en V1 (2026-12-08)

- Question Q-A (docs/design/STORY_CH2_7_INTEGRATION.md) : sans nouvelle vallée en V1, le chapitre 7 « nuit » s'ouvre quand 4 éclairages (lampadaires ou bornes) sont posés et que le chapitre 6 est fini. Validé par le créateur (« Oui sa me vas »). La mission « La vallée de Lina » attend la nouvelle vallée.

## DEC-070 — Étape « Embellir » des grands bâtiments du village (2026-12-08)

- Demande du créateur après son test PS5 (« la première version paraît encore un peu cubique ») : une étape « Embellir » en fin de construction des grands bâtiments du village (balcons, volets, guirlandes, lumières, neige sur les rebords, détails de toit). Validée (« oui, on ajoute l'étape embellir »). Le créateur envoie des photos d'exemples de bâtiments à embellir ; la liste finale en dépend. Interface actuelle gardée.
- Plan retenu par le Studio Director (docs/design/VILLAGE_EMBELLIR.md, simulation 20/20) : une plaque « Embellir » par bâtiment ou famille, ouverte quand sa dernière étape est posée ; 7 plaques en P1/P2 (12 500 €, +0,5 % de clients et +3 de beauté chacune) ; nouveau champ `ve` (12 bits) ; plafonds relevés : triangles du village 210 000 (16 000 par bâtiment), bonus de clients DEC-068 + Embellir 12,5 %. Liste finale et modèles après les photos du créateur.
- 2026-12-08 : le créateur valide aussi la montée en beauté du téléski d'Émile (gares en 3 versions, planches 04 et 66, logique « Apparence » de PALIERS_VISUELS.md). À faire après les modèles Embellir en cours.

## DEC-071 — Mode Ultra et premiers choix du plan Ultra (2026-12-08)

Le créateur passe à l'abonnement Ultra et valide `docs/PLAN_ULTRA.md` (« Oui, 4 agents en même temps. Oui, pour l'arbre de compétences… Pour la 4, ça me va », 22 h 54 UTC) :
1. **4 agents au plus en même temps**, tous sur Opus effort haut ; la règle « Sonnet pour les petites tâches » est levée. Play à la fin de chaque lot, relecture par un 2e agent avant chaque feu vert. Fable inchangé (D14). Remplace la limite de 2 agents de `CLAUDE.md` et de la règle d'économie du 2026-12-07.
2. **Arbre de compétences** : la forme reste (8 branches, petits achats) ; les effets sont revus **avec le créateur** lors d'un atelier, pour que chaque achat se voie dans le jeu (avant → après, paliers visibles).
3. **Vitesse** : **pas de bouton pour courir**. Pousser le joystick au maximum fait courir (au clavier : avancer suffit, réglage Studio Director : course après un court maintien). En plus, **dès le début du jeu, une vitesse ×2 activable à volonté**, disponible tant que le premier outil de déplacement (skis, chapitre 2) n'est pas débloqué. Gratuite, conforme à D11 (aucun argent).
4. **Pannes** : une toutes les 20 à 30 min de jeu, jamais pendant les 15 premières minutes ni pendant une mission ; la remontée ralentit (−50 %) sans faire perdre d'argent ; cinématique RP de réparation de 10 à 15 s, passable ; 5 types au lancement (télésiège, téléski, dameuse, canon à neige, coupure de courant au village).
Encore ouverts : ce qui ne va pas dans le système de pistes et dans les emplacements de construction (points 5 et 6 du plan).
5. **Relectures (précision du créateur, 22 h 56 UTC, « Oui on part là-dessus »)** : un 2e agent relit **seulement les systèmes sensibles** (sauvegarde, argent, missions, boutique, et les Remotes qui y touchent). Pas de relecture pour les petites choses (textes, couleurs, sons, décor). Le Play à la fin de chaque lot reste.

## DEC-072 — Menu admin du créateur actif sur le jeu publié (2026-12-09, Studio Director, constat QA)
Le menu admin (R3 : vitesse ×2, nuit/jour, Fête) fonctionne aussi sur le place publié, limité au UserId du créateur côté serveur, et écrit dans son vrai profil. Conséquence relevée par le QA (`docs/reports/qa-correctifs-test-soir-2026-12-08.md`) : une pression sur Nuit change le cycle de **tout le serveur** jusqu'à sa fermeture. Gardé tel quel pour les tests du créateur ; **à retirer ou à réserver aux serveurs de test avant le lancement** (phase U6). Bug lié à corriger par le Lead : le fait « Nuit » de l'histoire ignore le décalage du cycle (missions 6.S et 7.1 à 7.3 bloquées en nuit forcée).

## DEC-073 — Réponses du créateur au questionnaire du plan Ultra (2026-12-08, 23 h 15 UTC)
1. **Pistes, deux systèmes** : on **garde le tracé libre** (bas de la montagne) et on **ajoute plus haut des pistes rouges et noires déjà dessinées**, avec un vrai level design, à débloquer et à améliorer. Les deux deviennent belles : plus de bords moyens ni d'aspect cubique, bords damés, balises, panneaux, sapins, filets, lumières de nuit, traces de ski, et **drapeau (portique) de départ de piste**. Des **petits effets autour des skieurs** (neige soulevée, traces), réutilisés plus tard pour le ski du joueur.
2. **Tutoriel guidé « point par point »** : à refaire pour stimuler le joueur ; les petits objets améliorables du début (transat, banc…) **ne sont plus montrés** dans le guide. Emplacements : pas de réponse au point 5, la recommandation par défaut s'applique (plaques fixes rangées par quartier), réversible.
3. **Cinématique d'ouverture** : pas une cinématique dynamique ; une présentation **cinématographique et animée en 3D de l'histoire**, dans l'ambiance calme du jeu. Placée en phase U4.
4. **Le « jet ski » est une motoneige** (outil de déplacement après les skis).
5. **Musique personnalisable** dans Paramètres : mode **Auto** (par défaut, comme aujourd'hui) et mode **playlists** où le joueur choisit un ou plusieurs styles.
6. **PNJ** : **moins nombreux mais très bien animés** (routines d'animation), en **vrais personnages Roblox** ; le monde doit quand même paraître vivant.
7. **Retours des amis en plus** : icônes manquantes dans l'interface (une étoile s'affiche à la place du vrai logo) ; on ne comprend pas à quoi sert la **beauté** (« +4 beauté ») : elle doit **rapporter vraiment quelque chose** et le montrer clairement.

## DEC-074 — Atelier de l'arbre de compétences (2026-12-08, 23 h 28 UTC)
Réponses du créateur aux questions de `docs/design/ARBRE_ATELIER.md` §5 ; elles remplacent les tableaux §2.3 de `ARBRE_COMPETENCES_XP.md` (DEC-046) une fois les valeurs fixées par game-economy-designer :
1. Force **A** (même puissance, visible ; au plus +9 % de vitesse de partie), on reteste sur PS5.
2. Petits achats **A** : un petit chiffre + un objet qui apparaît.
3. Palier 6 de l'Accueil : **le saisonnier** (un 2e personnage encaisse à côté de Léa, +30 % d'un caissier).
4. Signature A après 6 achats de la branche (niveaux abaissés) ; la **signature B, achat final de chaque branche, doit être un vrai « game changer »**, débloqué en montant de niveau.
5. Caméra sur l'endroit seulement aux paliers et signatures (2 s, passable) ; repère clignotant pour les petits achats.
6. Boosts Vitesse de la branche Fêtes : **validé par le créateur (« On part là-dessus », 23 h 30 UTC)** : remplacés par des éléments de Fête tant que les skis ne sont pas débloqués.
7. Heure de pointe : **coup de boost de 60 s** avec gyrophare.
8. Lot 1 au lancement (Accueil, Remontées, Services, Pistes), les 3 autres juste après ; branche Village plus tard, avec le village V2.

## DEC-075 — Missions 7.2 et 7.3 : deux règles (2026-12-09, Studio Director, réversible)
- 7.2 « toutes les pistes damées » : on peut toujours la réussir en démolissant les pistes non damées (P7 du rapport QA). **Laissé tel quel** : aucun gain caché (trouvaille plafonnée par D11), retracer coûte le prix normal. À revoir si un testeur s'en sert.
- 7.3 : 30 s d'attente après son ouverture (`NightSceneSeconds`), pour qu'une Fête déjà en cours ne la valide pas dans la même seconde que la 7.2 (P8).
- 2026-12-09 : valeurs fixées par game-economy-designer (`ARBRE_COMPETENCES_XP.md` v2, commit dd5bc41, simulation `tools/validation/economy_skilltree_feel_sim.py` : au pire +8,3 %). **La v2 remplace les tableaux §2.3 de DEC-046.** Les 7 signatures B « game changer » sont montrées au créateur ; code du lot 1 après son accord.

## DEC-076 — Style d'interface « Carnet d'Émile » et pistes larges (2026-12-09, choix du créateur relayé par le coordinateur)
Référence : `assets/references/objets/101_interface-carnet-emile_CHOISIE.jpg` (planche 101). **Ce choix remplace la consigne du 2026-12-08 « garder l interface déjà faite ».**
- **Toutes les interfaces en jeu** prennent ce style : papier crème texturé, cuir brun surpiqué, coins et détails en laiton brossé, chiffres dorés et à l'encre, écriture manuscrite pour les titres, teintes naturelles. **Emplacements de la planche** : zone des boutons Roblox libre en haut à gauche avec Paramètres juste à côté, parfaitement aligné ; argent, réputation et niveau en haut au centre ; Boutique, Construire, Carte, Améliorations et Quêtes sur le bord gauche ; barre d'objets en bas. **Tout plus petit** que sur la planche. Une autre icône de pièce pour l'argent. Les annotations de la planche (bulles bleu nuit, encadré « Détails des éléments ») sont ignorées.
- **Réputation et niveau** s'affichent avec une petite barre qui se remplit.
- **Pistes** : une piste bien large, comme sur la planche, rend très bien ; c'est le croquis de référence pour l'Art (étape pistes U3).
- Le nom et le logo écrits en haut de la planche ne sont pas ceux du jeu : on ne les reprend pas.

## DEC-077 — Palier 1 « blocs » en couleurs bois (2026-12-09, choix du créateur relayé par le coordinateur)
Le palier 1 « blocs » des bâtiments et objets est fait de **blocs lisses couleur bois** : bruns unis, avec un peu de gris pierre et de blanc. **Jamais de couleurs vives** (bleu, rouge, jaune). Les planches qui montrent un palier 1 en couleurs vives (64, 68, 70, 71, 104 à 108…) ne servent que pour les formes. Les planches 104 à 108 arrivent avec le prochain lot de références. À reporter dans l'Art Bible par l'art-blender-artist.

## DEC-078 — Portique de départ des pistes avec file d'attente (2026-12-09, choix du créateur relayé par le coordinateur)
Le portique de départ des pistes (planche 115) se trouve **au bout d'une file d'attente réaliste**, délimitée par des **poteaux rouges reliés par des cordons**. **Le client paie au portique.** Étape pistes du plan (U3) : Art (portique 3 paliers, poteaux et cordons), Lead (file d'attente et passage des skieurs, encaissement au portique), ui-ux (retour visuel du paiement). Le partage entre le guichet d'accueil et le portique reste à préciser avec le créateur (voir le fil Plan Ultra).
Références série 5 rangées dans `assets/references/objets/` (104 à 115) ; la 112 est le modèle du palier 1 (DEC-077).

## DEC-079 — Plaque d'achat unique, pas au sol intouchables, moniteur de ski (2026-12-09, choix du créateur relayé par le coordinateur)
1. **Plaque d'achat (planche 116)** : pas de 3 paliers. La version du palier 3 (sculptée, ornements en laiton, lanternes) est utilisée **dès le début du jeu**, avec le prix en €.
2. **On ne touche surtout pas aux pas au sol** déjà en place pour guider le joueur. La ligne lumineuse dessinée sur la planche 116 est ignorée (confirme la règle de la planche 92).
3. **Moniteur de ski (planche 117)** : PNJ, bon modèle pour l'habiller avec des vêtements du catalogue Roblox (gratuits de préférence, DEC-073). Écusson sans nom de marque (DEC-050).
**Précision DEC-078 (créateur, 2026-12-09)** : **deux paiements**. Le guichet d'accueil vend toujours le forfait, et le portique encaisse un **2e paiement** au passage. Le portique payant n'arrive **que bien plus tard dans le jeu**, pas au début. Proposition du Studio Director, à valider : il se débloque avec les pistes rouges et noires du haut (étape pistes U3), vers le chapitre 5 ; le montant sera fixé par le game-economy-designer (simulation, plafond de gain de DEC-074 respecté).

## DEC-080 — Les 7 grosses compétences finales validées (2026-12-09, créateur)
Le créateur valide les 7 signatures B de l'arbre v2 (`docs/design/ARBRE_COMPETENCES_XP.md`, dd5bc41) : bus d'Émile (Accueil 40), heure de pointe (Remontées 50), service en terrasse (Services 70), ski de nuit (Pistes 50), polyvalence (Équipe 60), grande fête aux lanternes (Fêtes 60), ambassadeurs (Réputation 70). Niveaux gardés, à vérifier sur PS5 (si trop long, on les abaisse). Code du lot 1 (Accueil, Remontées, Services, Pistes) lancé.

## DEC-081 — L'argent du jeu s'affiche avec un billet vert (2026-12-09, créateur)
Le créateur remplace la pièce au sapin du style Carnet (DEC-076) par un **billet vert** pour l'icône de l'argent. Tout le reste du style Carnet est gardé. Art : `MET_Icon_Banknote.png` (sans motif de vraie monnaie). ui-ux : l'emplacement de l'argent du HUD utilise ce billet.

## DEC-082 — Éclairage du cycle jour/nuit (2026-12-09, créateur)
Journée : lumière chaude et dorée de l'ART_BIBLE. Soir : lumière orangée de coucher de soleil. Nuit : lumière bleutée, avec des lanternes et des fenêtres ambre. Références : planches 132 (v1 à v3) dans `assets/references/objets/`. Le ciel rose-violet des planches n'est pas repris.

## DEC-083 — Petits objets : ressources gratuites d'abord (2026-12-09, créateur)
Pour le kit de petits objets (objectif « 100 % fidèle aux planches », PLAN_ULTRA §3), on part de ressources gratuites : Creator Store de Roblox et packs CC0 (Kenney, Poly Haven, Quaternius). On ne modélise que ce qu'on ne trouve pas ou ce qui doit être unique. Règles : supprimer les scripts cachés, vérifier que la licence autorise l'usage commercial (`assets/THIRD_PARTY.md`), recolorer au style du jeu (palier 1 bois, lumière dorée, sans marque), surveiller les polygones pour la PS5. Jamais rien de copié d'un autre jeu. Chaque série de téléchargements est validée par le créateur.

## DEC-084 — Les kits d'assets réutilisables, méthode pour tout le jeu (2026-12-09, créateur)
On crée beaucoup de kits d'assets réutilisables, puis on les réutilise et on les remodèle pour créer encore et encore. Priorité : agrandir et améliorer le village. Détails dans `docs/PLAN_ULTRA.md` §3 et dans l'agent Art.

## DEC-085 — Import des objets, ressources gratuites et dameuse améliorable (2026-12-09, créateur)
« Oui » du créateur (2026-12-09 02:53 UTC) aux trois demandes en cours :
1. Import dans le place de test des objets du kit village n° 1 (`docs/reports/import-kit-village-2026-12-09.md`) et des 28 objets de l'arbre lot 2 (`docs/reports/import-arbre-lot2-2026-12-09.md`).
2. Téléchargement des ressources CC0 listées dans `docs/reports/import-kit-village-2026-12-09.md` (Poly Haven enduit et toit, Kenney Holiday et Furniture, Quaternius Medieval Village, accessoires scannés Poly Haven), selon DEC-083.
3. Dameuse améliorable, `docs/design/DAMEUSE_AMELIORABLE.md` §11, recommandations 1, 2, 3 et 5 retenues : lame large = neige damée qui tient plus longtemps ; régulateur et enchaînement ; améliorations ouvertes au fil des niveaux ; Lina apprend l'enchaînement dans la mission de damage. Point 4 (remontées arrêtées pendant le damage) : mesurer en Play d'abord.
Les specs BEAUTE_QUI_RAPPORTE et VILLAGE_NIVEAUX ne sont pas couvertes par ce « oui » : elles restent en attente.

## DEC-086 — Import du kit dameuse, des accessoires de rue et de leurs textures (2026-12-09, créateur)
« Oui » du créateur (2026-12-09 06:14 UTC) : import dans le place de test des 12 FBX de `docs/reports/import-groomer-kit-2026-12-09.md`, des 9 FBX de `docs/reports/import-kit-village-props-2026-12-09.md` et de leurs 13 images (atlas des accessoires, enduit, planches de toit, `groom_tracks`).

## DEC-087 — La beauté rapporte et niveaux du village validés (2026-12-09, créateur)
« Oui au deux » du créateur (2026-12-09 06:15 UTC) : `docs/design/BEAUTE_QUI_RAPPORTE.md` (4 paliers ★ à ★★★★, jusqu à +6 % d acheteurs, les 2 derniers paliers demandent un bâtiment amélioré) et `docs/design/VILLAGE_NIVEAUX.md` (niveaux 2 et 3 du café, du restaurant et des 3 boutiques : 12 plaques, 53 500 €). À coder.

## DEC-088 — Un 5e agent permanent pour l Art (2026-12-09, créateur)
En plus des 4 agents du mode Ultra (DEC-071), un agent art-blender-artist tourne en continu : il modélise toutes les planches de référence envoyées (assets/references/), dans ses seules zones (assets/, tools/blender/, ART_BIBLE, fiches d import), sans toucher au code ni aux fichiers des autres. Les imports dans Studio restent groupés aux moments de test, et chaque lot d import attend toujours le « oui » du créateur.

## DEC-089 — Coffres, éclats et skis du joueur (2026-12-09, créateur)
« Je valide les 3 » (2026-12-09 06:39 UTC), plan docs/gemini/PLAN_INTEGRATION_V2.md §9 :
1. Coffres achetés avec l argent du jeu (jamais en Robux pour l instant), chances affichées ; remplace « aucun achat » de DEC-029 / Audit. 8 raretés du plan Ultra conservées.
2. Doublons transformés en éclats, échangés contre l objet voulu.
3. Les skis du joueur sont avancés (avant les courses) pour que les courses soient au lancement.

## DEC-090 — Quêtes du jour sans argent, ×2 à pied gardé, rareté « Aurore » (2026-12-09, créateur)
« Oui pour toutes tes recommandations » (2026-12-09 07:11 UTC), docs/design/ECONOMIE_BOUTIQUE_V2.md §14 :
1. Les quêtes du jour ne donnent pas d argent (XP, éclats, coffre).
2. Avec les skis du joueur, la vitesse ×2 à pied hors des pistes est gardée jusqu à la motoneige (complète DEC-071).
3. La 8e rareté des coffres s appelle « Aurore » (pas « Lueur bleue », pour garder le secret des chapitres 8 à 10).

## DEC-091 — Import du lot Art A-E et 7 raretés (2026-12-09, créateur)
« Oui pour l import d objet [et l] autre question » (2026-12-09 07:16 UTC) :
1. Import dans le place de test des 58 objets des lots Art A à E (fiches import-kit-shop, import-kit-interior, import-kit-interior-c, import-kit-slope, import-pad-ornate) et ré-import de MET_Village_Shop et MET_Village_Resto_1 (fiche import-village-niveaux-reimport).
2. Raretés (remplace les 8 du plan Ultra et le nom « Aurore » de DEC-090 pour la 8e rareté) : Commun (vert), Rare (bleu), Épique (violet), Légendaire (or), Mythique (rouge brillant, à ajuster), Divin (arc-en-ciel doré), Limited (noir caméléon brillant). Basique fusionnée dans Commun ; Divin remplace Céleste ; Limited remplace Aurore, objets d événements seulement, sans compte à rebours. Le coffre le plus cher garde le nom « coffre de l aurore ». Confirmé par « Oui pour les 7 raretés » (2026-12-09 07:17 UTC).

## DEC-092 — Achats d après-chalet v3 avant la sortie (2026-12-09, créateur)
Validé dans le fil des achats d après-chalet (relayé le 2026-12-09 07:52 UTC) : 61 achats (docs/design/sources/apres-chalet-achats-v3.html), avant la sortie. Chalet 2 « Refuge de la forêt » (7 morceaux) et chalet 3 « Chalet du lac gelé » (6 morceaux) sur la carte actuelle, chacun plus grand que le précédent ; 3 styles extérieurs + 3 intérieurs par chalet (le 1er gratuit, les autres achetés, changement gratuit ensuite).

## DEC-093 — Argent qui accélère : courbe B, affluence, boosts gagnés ; import de 74 objets (2026-12-09, créateur)
« Oui pour les deux » (2026-12-09 08:19 UTC), docs/design/ARGENT_QUI_ACCELERE.md §15 :
1. Courbe B « paliers de renommée » (11 paliers, revenu qui double dans un palier, saut ×1,5 à ×1,67 à chaque palier ; repères : 1 000 €/min vers 23 min, 1 M€/min vers 3 h 30, ≈ 36 Md€/min à 29 h). Remplace la courbe 393 × (t/25)^0,9 et le tableau « Ordres de grandeur visés » de l audit (milliards atteints en une seule vallée vers 6 à 12 h).
2. Les gros montants viennent de l affluence (chaque skieur visible représente un groupe de clients) ; les prix unitaires des clients restent crédibles. Les « prix crédibles » de DEC-012 ne s appliquent plus qu aux prix des clients, pas aux prix d achat.
3. Boosts ×3/×4/×5 seulement gagnés en jeu (coffres, quêtes, pass saisonnier gratuit), le plus fort s applique, 30 min par jour au plus en plus de la Fête ; D11 inchangée (aucun multiplicateur vendu).
4. Tous les prix sont recalés sur cette courbe (améliorations, village, chalets, coffres, vitrine, 61 achats d après-chalet). Toute conversion des sauvegardes du place publié reste soumise à l accord du créateur.
5. Import dans le place de test des 74 objets des lots Art F, G, H, I, K (fiches import-kit-street, import-kit-town, import-kit-chair, import-kit-forest, import-kit-reward du 2026-12-09).

## DEC-094 — Sensations du ski du joueur (2026-12-09, créateur)
« Oui pour tout c est parfait » (2026-12-09 08:56 UTC), en réponse aux 4 propositions :
1. Inclinaison du corps dans les virages et position de ski (genoux pliés).
2. Croix pour sauter sur les skis, avec réception ; tremplins sur certaines pistes plus tard.
3. Gerbe de neige au freinage et dans les virages serrés, traces dans la neige.
4. Figures en l air (vrille, grab) plus tard, après les courses.
Animations : prendre en priorité des animations gratuites du Creator Store quand la licence et les permissions Roblox le permettent (et qu elles ne viennent pas d un autre jeu) ; sinon les créer. Toute publication d animation sur le compte du créateur reste soumise à son accord.
Rappel du même jour : la dameuse (PNJ traversés la nuit, sauts latéraux, pivot brutal) doit être corrigée et vérifiée en Play avant d être annoncée comme réglée.

## DEC-095 — Après-chalet : achats rapprochés, chacun satisfaisant (2026-12-09, créateur)
« 1 mais je veux qu on reste sur un achat à chaque fois satisfaisant » (2026-12-09 09:09 UTC), docs/design/ARGENT_QUI_ACCELERE.md v2 §4 :
1. On garde l attente courte entre deux achats (≤ 2,5 min pour le joueur central) ; les morceaux des chalets 2 et 3 restent abordables, la fin de partie repose surtout sur les niveaux sans fin.
2. Chaque achat doit rester satisfaisant : effet visible et immédiat (revenu, beauté, objet posé, animation et son de l achat, annonce), jamais un achat « vide ». Les niveaux sans fin montrent leur gain (+x €/min) et marquent des paliers visibles.

## DEC-096 — Catalogue cosmétique agrandi à ~100 objets (2026-12-09, créateur)
« Oui » (2026-12-09 09:53 UTC) à la proposition : passer de 58 à environ 100 objets, 16 par catégorie au lieu de 9, en gardant la pyramide des raretés de DEC-091 : Commun 30, Rare 24, Épique 18, Légendaire 12, Mythique 8, Divine 4 (96 objets de coffre), Limited 4 ou plus (événements, toujours hors coffres). Les objets ajoutés sont surtout des variantes (couleurs, matières, effets) pour rester légers sur PS5. L'économie recalcule les chances par objet, la pitié et le temps de collection (contrôles A2, A7, A9 de ECONOMIE_BOUTIQUE_V2) avant tout code. Les objets déjà produits gardent leur rareté.

## DEC-097 — Échelle de prestige des raretés, règle obligatoire (2026-12-09, créateur)
« il faut ajouter en paramètre obligatoire que tout les objets soient évidemment de plus en plus satisfaisants lorsqu'on les débloque … chaque objet légendaire au-dessus des épiques, chaque objet mythique au-dessus de légendaire … que tout soit réaliste par rapport à la rareté » (2026-12-09 09:54 UTC).
1. Chaque rareté est nettement au-dessus de la précédente, dans chaque catégorie : le Commun le plus beau reste sous le Rare le moins beau, et ainsi de suite jusqu'à Divine. Limited est à part (événements), au niveau Légendaire au moins.
2. L'Art tient une grille de prestige notée (silhouette et taille, détail et matières, lumière, particules, mouvement ou animation, son) avec des paliers minimum par rareté ; chaque objet est noté sur une planche comparative par catégorie, et un objet sous le palier de sa rareté est refait ou changé de rareté.
3. Le déblocage monte aussi : révélation, son, durée et effets de l'ouverture plus forts à chaque rareté (ui-ux et son).
4. Réaliste : la rareté se voit dans l'objet lui-même (travail, matières, rareté réelle), pas seulement par une couleur ou un cadre.
5. Précisions du créateur (2026-12-09 09:58 UTC) : le mouvement ou l'animation d'un objet n'apparaît qu'à partir de Légendaire ; un vrai palier visible aussi entre Rare et Épique ; jouer sur toutes les sensations (effets visuels, couleurs, particules, lumière, son) pour un effet « waouh » plus fort à chaque rareté ; en plus de l'ouverture du coffre, l'objet lui-même, une fois posé dans le monde, doit être en partie reconnaissable à sa rareté. Levier principal de satisfaction du jeu.
6. Réponses du créateur (2026-12-09 10:05 UTC) : (1) une signature visuelle propre à chaque rareté sur l'objet posé dans le monde ; (2) les visiteurs voient la rareté des objets d'une station, de façon légère (indice discret à l'approche) ; (3) un son propre à chaque rareté au déblocage ; (4) mise en scène du déblocage ≈ 3 s Commun, 5 s Légendaire, 8 s Divine, toujours passable. En plus : plus un objet est rare, plus il apporte d'effets visuels, de sons spéciaux et d'interactions spéciales (ex. un objet qui réagit quand on s'approche ou qu'on l'utilise). S'inspirer des conventions du genre (sans rien copier d'un jeu, règle « aucun contenu copié »).
7. Animaux (planche 163, créateur, 2026-12-09) : prendre d'abord des animaux déjà faits avec leurs animations (Creator Store gratuit, sources libres de droits) plutôt que de les modéliser. Contrôles avant tout ajout : licence, aucun script caché, animations publiables sur le compte du créateur (sinon refaites avec l'outil gratuit, avec son accord). Insertion dans le place seulement après son « oui » (DEC-025). Le reste de la série 6 est validé.
8. Particules sur les objets posés (créateur, 2026-12-09 10:35 UTC) : « oui, il faut un scintillement léger ». La règle « aucune particule permanente » (Art Bible §47.3) est levée à partir de Légendaire, dans le budget PS5 de l'Art Bible §55.3 (validé) : un scintillement doré léger par objet Légendaire, braises pour Mythique, étincelles multicolores pour Divine ; actif seulement à moins de 80 studs, en qualité graphique ≥ 4 ou avec les effets visuels « Complets », 6 objets scintillants au plus dans la vue. Commun, Rare et Épique restent sans particule (le mouvement commence à Légendaire, point 5). Le créateur pense que ces particules rendent l'objet encore plus satisfaisant à posséder. ECONOMIE_BOUTIQUE_V2 §16.1 est à aligner (game-economy-designer).
9. Animaux, suite (créateur, 2026-12-09 10:49 UTC, « Oui go pour l'artiste ») : le Creator Store gratuit n'a rien d'utilisable (rapport `docs/reports/inspection-animaux-creator-store-2026-12-09.md`, un pack à porte dérobée rejeté). L'Art modélise les 6 animaux de la planche 163 (chamois, bouquetin, renard, marmotte, oiseaux sur une branche, chouette) avec des animations simples faites dans Blender (respiration, tête, oreilles, envol). Envoi des modèles et des animations sur le compte du créateur seulement après son « oui » pour ce lot (DEC-025).
10. Liste v4 des hautes raretés (créateur, 2026-12-09 11:04 UTC), réponses aux 3 points de ECONOMIE_BOUTIQUE_V2 §16.5 : (1) **oui** à la 7e catégorie « Objets à utiliser » ; (2) **oui** au réglage « Les boules de neige peuvent me toucher » réglé par défaut sur « Amis seulement » ; (3) **non** au passage des 6 Légendaires de mobilier de rue en achats de la station : « ce sont juste des objets communs. Ils n'ont pas de version en légendaire. Ni en rare. » Règle qui en découle : **chaque rareté a ses objets propres**, qui n'existent pas aux autres raretés (« certains objets ne commencent qu'à partir de Légendaire » ; exemple voulu et à garder : **la motoneige n'existe qu'en Divine**, apparence de la motoneige du joueur, DEC-090). Le mobilier de rue (bancs, lampadaires, drapeaux, panneaux, façades et enseignes recolorées) est **Commun seulement**. Exception déjà validée : le lance-boules de neige, qui monte d'Épique à Limited (planche 182g). Lecture retenue par le Studio Director : les 6 objets dorés déjà modélisés deviennent des objets Communs (l'Art les ramène à l'aspect Commun) ; la liste Rare et Épique est refaite elle aussi avec des objets propres à ces raretés.
11. Liste v5 validée (créateur, 2026-12-09 11:15 UTC, « Ça marche ») : ECONOMIE_BOUTIQUE_V2 §16.6 (commit 944529d) devient la liste de référence des objets de coffre. Les deux conseils sont retenus : (a) les skis n'existent qu'en Légendaire, les 6 paires plus simples sont gardées dans le dépôt hors des coffres ; (b) la Motoneige de l'aurore n'entre dans les coffres qu'avec la mise à jour qui apporte la motoneige du joueur ; d'ici là, la rareté Divine compte 3 objets (simulation : 97 % de la collection en un an sans achat). Planches à refaire : 182d, 182e, 182f, nouvelle 182h (Rare et Épique) ; 182g inchangée.
12. Liste v5 retirée et motoneige au lancement (créateur, 2026-12-09 11:36 UTC) : « Je ne suis pas satisfait de la liste des différents paliers… On va la refaire, étape par étape. » Le créateur, qui joue lui-même, ne trouve pas encore ce qu'il débloquerait assez enthousiasmant. Le point 11 est annulé, sauf ce qui reste validé aux points 5, 8 et 10 : chaque rareté a ses objets propres, le mobilier de rue reste Commun seulement, il y a 7 catégories, le lance-boules monte d'Épique à Limited et les particules apparaissent à partir de Légendaire. La liste se refait par questionnaires successifs, avec le Studio Director et l'économie. Rien n'est écrit en Config ni modélisé (planches 182d, e, f et h, retouches v5) avant la nouvelle validation. **La motoneige du joueur est au lancement** : la voie (b) du point 11 est abandonnée, la Motoneige de l'aurore est dans les coffres dès le lancement et la rareté Divine garde 4 objets. La motoneige du joueur, que l'on conduit soi-même, devient une fonction du lancement à planifier (Lead, PLAN_ULTRA).
13. Refonte de la liste, réponses à l'étape 1 (créateur, 2026-12-09 11:56 UTC). Retenu :
    - **compagnons** : une nouvelle catégorie à toutes les raretés, chaque rareté avec une capacité de plus ;
    - **échelle de la glisse** : luge, snowboard, skis, traîneau à chiens et motoneige ;
    - **versions givrées** cosmétiques, plus, à partir de Légendaire, une **version « diamant givré »** très rare (le créateur propose 1 sur 100 000) ;
    - **Communs** moitié mobilier, moitié petits plaisirs (badges, autocollants, petites émotes) ;
    - **émotes et titres** ;
    - **étoiles des doublons** (3 étoiles = un effet en plus) ;
    - **priorité aux objets à utiliser** (gadgets, objets utiles, easter eggs qu'on n'ouvre qu'avec un objet de coffre) ;
    - **monuments géants à partir de Légendaire seulement** ;
    - les tenues sont moins prioritaires.

    **En attente** (contradiction signalée au créateur avant d'agir) :
    - il demande que chaque rareté de glisse aille plus vite, et des capacités spéciales (« bonus ou autre ») à partir de Mythique, 2 en Divine ;
    - cela contredit la règle « objets de coffre uniquement cosmétiques » (Audit « Boutique et fidélisation », DEC-009, D11) et l'égalité des courses.
14. Vitesse et capacités des objets de coffre (créateur, 2026-12-09 11:59 UTC, voie B) : « tous les bonus s'appliquent hors course ; en course, la vitesse est réglée ; en mode libre, la vitesse dépend de la rareté et des bonus ». **Exception à la règle « objets de coffre uniquement cosmétiques »** (Audit, DEC-009) : la glisse (luge, snowboard, skis, traîneau, motoneige) et les compagnons peuvent donner de la vitesse et des capacités, **seulement hors course**. Pendant une course, la vitesse et les capacités sont remises à égalité pour tous les joueurs. Garde-fous de la voie B présentée au créateur : les coffres ne seront **jamais vendus en Robux**, ce qui remplace l'ouverture possible en U6 pour les coffres ; et aucun bonus ne touche l'argent, la recette, la réputation ni l'XP (D11 : aucun multiplicateur). Les capacités spéciales commencent à Mythique (1), puis 2 en Divine ; le détail sera fixé à l'étape 2. Chance du diamant givré : 1 sur 100 000 proposé par le créateur, à confirmer (calcul du Studio Director : environ 1 pour 900 000 coffres du Sommet).
15. Étape 2a validée (créateur, 2026-12-09 12:02 UTC, « Ok ») :
    - **Glisse**, vitesse en mode libre, égalité en course :
      - luge en bois (Rare, +5 %) ;
      - snowboard (Épique, +10 %) ;
      - skis (Légendaire, +15 %) ;
      - traîneau à chiens (Mythique, +20 %, capacité *Passager*) ;
      - motoneige (Divine, +25 %, *Passager* et *Grimpe*, qui remonte les pentes sans remontée).
    - **Compagnons**, une capacité de plus à chaque rareté :
      - lagopède ou hermine (Commun) : suit et réagit ;
      - marmotte (Rare) : rapporte les boules de neige ;
      - chouette (Épique) : éclaire la nuit ;
      - renard (Légendaire) : flaire les secrets ;
      - chamois de braise (Mythique) : petit élan hors course ;
      - esprit de l'aurore (Divine) : emmène en un instant jusqu'à un ami ou un objectif.
    - **Lecture retenue** : un animal par rareté décliné en couleurs, tant que le créateur ne demande pas plusieurs animaux.
    - **Surprises** (12:02 UTC) : la chance du diamant givré doit baisser pour devenir atteignable en ouvrant beaucoup de coffres. Il faut aussi d'autres chances très rares mais atteignables, et au moins 3 objets secrets à inventer avec le Studio Director. Proposé, en attente de son choix :
      - givré : environ 1 sur 50 ;
      - diamant givré : 1 ou 2 par an pour un joueur très actif ;
      - catégorie « Objets secrets » : environ 1 par an ;
      - 5 idées d'objets secrets : Lanterne d'Émile, Yéti en peluche, Boule à neige, Clé de glace, Boussole des sommets.
16. Objets secrets (créateur, 2026-12-09 12:11 UTC) :
    - La **Boussole des sommets** devient un objet **Mythique**. Elle pointe vers des coffres cachés qui n'apparaissent que pour son propriétaire.
    - Les **3 objets secrets** retenus sont la Boule à neige, la Lanterne d'Émile et la Clé de glace. Le Yéti en peluche n'est pas retenu.
    - **Boule à neige de la vallée** : quand on fait neiger, il y a **des bonus, comme les intempéries d'autres jeux Roblox**.
    - **Lanterne d'Émile** : dès qu'on l'obtient, **une petite quête guide pas à pas** jusqu'aux gravures cachées, invisibles sans la lanterne. La cache secrète contient **le coffre le plus rare** (coffre de l'aurore).
    - **Clé de glace** : elle ouvre une grotte **remplie de coffres Légendaires**.
    - Chiffres, rythme de recharge et bonus exacts : proposés par le Studio Director, à valider, puis simulés par l'économie (D11 : aucun bonus sur l'argent, la recette, la réputation ni l'XP, point 14).
    - Demande pour plus tard : faire la même recherche d'idées pour ajouter des objets dans chaque catégorie.
17. Étape 2b validée (créateur, 2026-12-09 12:20 UTC, « tout ce que tu m'as dit me va très bien ») :
    - les 13 objets à utiliser sont gardés : thermos, appareil photo, clarine, pelle à igloo, lanterne volante, torche des flambeaux, baguette d'aurore, et l'échelle des lance-boules, du cor et de la boussole ;
    - les 5 easter eggs sont gardés : cor au sommet au coucher du soleil, carnet de nature de l'appareil photo, clarine et chamois, cloche de la chapelle, flambeaux de la piste noire ;
    - les chiffres de la boule à neige et de la clé de glace sont acceptés ;
    - la lanterne d'Émile passe à 4 gravures proches, autour des vestiges de la station d'Émile, et une quête en 3 étapes.
    
    Où va un objet gagné : le créateur demande « inventaire, puis stock s'il est plein ». Proposé par le Studio Director, en attente du nombre de places :
    - la Collection, illimitée, sert de stock ;
    - un sac de 4 places (une par direction de la croix de la manette) reçoit les objets à utiliser tant qu'il a de la place ;
    - la carte de révélation propose Poser, Équiper ou Mettre dans le sac, plus « Plus tard » ;
    - un doublon donne une étoile et des éclats, sans prendre de place.
18. Sac validé à **4 places** (créateur, 2026-12-09 12:25 UTC).

## DEC-098 — Construction par modèles de station (presets), plus de placement libre du décor (2026-12-09, créateur)
Idée du créateur (12:25 UTC) : « on soit libre, mais pas trop ». Il veut **une dizaine de modèles** (presets) qui fixent les emplacements des bâtiments. Au fil du jeu, on ajoute sur ces modèles les objets de décor gagnés. Un joueur détendu peut ainsi modeler son village en quelques clics. **La construction libre est retirée** ; il reste la liberté de choisir entre des modules déjà faits.
- Va plus loin que DEC-048 et DEC-051 : on ne choisit plus un emplacement par bâtiment, mais un modèle d'ensemble ; le décor n'est plus libre dans une zone, il se pose sur les emplacements prévus par le modèle.
- Précisions demandées au créateur le 2026-12-09 : ce que couvrent les modèles (village seul ou station entière, avec remontées et pistes) ; changement de modèle en cours de partie ; emplacements de décor typés ; déblocage des modèles.
- Suite prévue : un document de conception (game-economy-designer et ui-ux), puis le Lead pour les contrats et la migration des profils (objets posés rattachés au modèle le plus proche), et l'Art pour les modèles de village. Ce chantier est séparé de la liste des objets de coffre, mais lié à elle : chaque objet de décor de coffre visera un type d'emplacement.
- Réponses du créateur (12:30 UTC) :
  - les modèles couvrent **toute la station** (village, remontées et pistes), et le Studio Director a carte blanche pour les imaginer ;
  - on peut **changer de modèle à tout moment** : tout se replace et rien n'est perdu ;
  - le joueur **choisit l'objet de chaque emplacement de décor**, avec un bouton « Décorer pour moi » ;
  - **quelques modèles au début**, les autres se débloquent en jouant ;
  - exigence répétée : pouvoir **remplir toute la vallée** pour avoir un vrai village énorme (rappel de DEC-043).
19. L'étape 2c est validée (créateur, 2026-12-09 12:32 UTC, « Ok »).
    - **Monuments à partir de Légendaire, dont certains à utiliser** :
      - Légendaire : statue d'or du chamois, horloge aux automates, grand sapin à l'étoile d'or, carrousel de chevaux de bois (on monte dessus) ;
      - Mythique : montgolfière captive (on monte à bord), grand brasero, forge de braise, grande roue des neiges (on monte dans les nacelles) ;
      - Divine : flèche de l'aurore.
    - **Émotes et titres en échelle** : petites émotes et titres simples en Commun, danses en Rare, émotes avec accessoire en Épique, émotes avec effets et titres animés à partir de Légendaire.
    - **Tenues réduites** : Rare (bonnets, écharpes, moufles, lunettes), Épique (chapka, sacs avec piolet ou raquettes), Légendaire (manteau de guide 1960, chapeau tyrolien), Mythique (couronne de cristal, bottes de braise), Divine (cape de l'aurore).
    - **Communs** : moitié mobilier, moitié petits plaisirs (pin's, autocollants de casque, petites émotes, titres simples).
    - **Effets inchangés** : traînées (Rare), gerbes (Épique), feux d'artifice (Légendaire), réception de braises (Mythique).
    - Suite : l'économie écrit la liste v6 complète (nombres par rareté, chances du givré, du diamant givré et des objets secrets), la simule, puis la présente au créateur avant l'étape 3 (l'ouverture du coffre).
20. Capacité pour chaque objet à partir d'Épique (créateur, 2026-12-09 12:35 UTC) : **chaque objet Épique, Légendaire, Mythique et Divin a une capacité en plus de son apparence**, quelle que soit sa catégorie (tenues, décor, monuments, effets, émotes…). Les capacités sont plus fortes à mesure que la rareté monte. Elles respectent la voie B (point 14) : seulement hors course, et jamais d'effet sur l'argent, la recette, la réputation ni l'XP. Les Communs et les Rares n'ont pas de capacité, sauf les trois validés au point 15 : la luge (+5 %), la marmotte (elle rapporte les boules) et le lagopède (il suit et réagit). Exception tranchée par le Studio Director le 2026-12-09, car le créateur avait parlé de « à partir d'Épique » sans retirer ce qu'il avait validé. Consigne transmise à l'économie pour la liste v6.
21. La liste v6 est écrite (`ECONOMIE_BOUTIQUE_V2.md` §17, commit bad6172, simulation à 24 contrôles sur 24). Elle compte 106 objets : 30 Communs, 24 Rares, 18 Épiques, 16 Légendaires, 12 Mythiques et 6 Divines, plus 4 Limited et 3 objets secrets. Les chances sont de 2 % pour le givré, 1 sur 1 000 des Légendaires ou mieux pour le diamant givré, et environ 1 objet secret par an pour un joueur très actif. Les quêtes de la semaine donnent de meilleurs coffres : la Moyenne un coffre du sommet, la Difficile un coffre de l'aurore. Le joueur régulier peut ainsi tout avoir en environ 47 semaines. La liste a été présentée au créateur dans le doc « Liste v6 des objets de coffre ». Une question reste ouverte : la clé de glace, variante A ou B (B est recommandée). Aucune valeur de Config ne sera reportée avant son accord.

### DEC-098 : réponses aux 3 questions de MODELES_STATION.md (créateur, 2026-12-09 12:58 UTC, « 1. Oui 2. Ton conseil 3. Oui on le fait »)
- **Q1 : oui.** On ajoute des quartiers dans le bas de la vallée, sous la voie ferrée, et sur les bords du village. Le terrain est remodelé une seule fois, ce qui veut dire régénérer la carte. La station monte jusqu'à environ 180 emplacements de décor.
- **Q2 : conseil suivi.** Le bouton « Retoucher les virages » n'est pas gardé au lancement : chaque modèle suit ses tracés. On le rouvrira si des joueurs le demandent.
- **Q3 : oui.** Des paliers 6 à 10, un quartier de renommée de 8 maisons sort de la neige à chaque palier, gratuit et sans effet sur l'argent, soit 40 maisons en tout. C'est valable sous réserve d'une mesure de performance sur PS5 ; sinon, les maisons lointaines seront simplifiées.
- Décidé par le Studio Director :
  - les décors de base gardent leurs prix actuels ;
  - un objet de coffre posé donne exactement la beauté de sa base (voie B).
- MODELES_STATION.md passe de v0.1 à **validé**. Ordre de la suite :
  1. ui-ux co-écrit le menu Bâtir · Décor · Modèles ;
  2. le Lead écrit les contrats (`StationModelSpec`, `DecorSlotType`), le ConstructionService et la migration ;
  3. l'Art fait les 10 plans vus de dessus et les kits d'emplacements ;
  4. la narration refait le plan K3 et écrit les 7 pages du carnet.

22. Clé de glace : **variante B** (créateur, 2026-12-09 12:58 UTC, « B »). Chaque semaine, la grotte contient 4 coffres du sommet et 1 coffre de glace qui donne un Légendaire ou mieux. Chaque ami emmené reçoit 1 coffre du sommet par semaine. La liste v6 est validée telle quelle, puisque le créateur n'a barré aucune idée nouvelle. Valeurs à reporter dans la Config par le Lead : ItemsPerRarity 16/12/6, offre Mythique le dimanche, le mercredi et le samedi, quêtes de la semaine (Moyenne : coffre du sommet, Difficile : coffre de l'aurore), chances du givré, du diamant et des objets secrets. Il faut aussi le format compact de la collection, `SchemaMaxCosmetics` à 256, le compteur des numéros de série et le plafond de vitesse à +50 %. La suite est l'étape 3 : l'ouverture du coffre.
- **Précision du créateur sur Q3** (2026-12-09 12:59 UTC) : « Il faut juste que les maison et les cartier rapporte évidement à chaque palier plus de visiteur ». Les quartiers de renommée des paliers 6 à 10 **amènent donc plus de visiteurs à chaque palier**, ce qui remplace « sans effet d'argent ». L'argent continue de venir des clients (D11). L'économie doit recaler cette valeur et la simuler sur la courbe B avant tout code.
23. Étape 3, l'ouverture du coffre (créateur, 2026-12-09 13:03 UTC, « 1. B 2. Plusieurs roue de csgo s'affiche avec le contenue qui défile avec un bouton passer pour les jouer pressés 3. B 4. Oui 5. Oui 6.oui 7.oui ») :
    1. **On ouvre un coffre dans le monde seulement** : il apparaît devant le personnage, tremble et s'ouvre en 3D. Le menu ne sert qu'à choisir les coffres à ouvrir.
    2. **Plusieurs coffres à la fois** : on peut en ouvrir jusqu'à 10. Pour chaque coffre, une **bande d'objets défile** à l'horizontale, toutes en même temps, puis ralentit et s'arrête sur l'objet gagné. Un bouton **« Passer »** sert aux joueurs pressés, et un résumé suit. C'est une mécanique générique, refaite entièrement dans le style « Carnet d'Émile » : aucun visuel, aucun son ni aucune interface copiés d'un autre jeu. Le serveur tire toujours le résultat **avant** l'animation, la bande ne fait que mettre en scène.
    3. **Suspense** : pendant que le coffre tremble, la lumière du couvercle change de couleur et peut « monter » d'une rareté.
    4. **Givré et diamant givré** : avec le givré, l'écran gèle et craque. Avec le diamant, tout l'écran devient de la glace qui éclate, un rayon de lumière au-dessus de la station est visible sur tout le serveur, et le numéro de série est gravé.
    5. **Rayon de lumière** visible des joueurs proches dès Légendaire.
    6. **Compteur de garantie** sur le coffre, par exemple « Divine garanti dans 12 coffres ».
    7. **Option « Ouverture rapide »** dans les Paramètres.
24. Manette du sac : **A** (créateur, 2026-12-09 13:04 UTC, « À avec la possibilité de revoir la décision »). Les places du sac s'utilisent en maintenant L2 et en appuyant sur la croix, et R2 donne la 5e place. Les raccourcis de la croix seule ne changent pas : Ma station, Paramètres, Quêtes, Cadeaux. Le créateur peut revenir sur ce choix après l'avoir essayé : la variante B (la croix seule) est déjà prête et s'active par le réglage `GadgetBagRules.GamepadMode = "Direct"`.
25. Mots réservés à l'histoire (Studio Director, 2026-12-09, signalé par la narration). La bible interdit à l'écran le mot « grotte » avant le chapitre 8 et le mot « cristal » avant le chapitre 9 : les objets de coffre doivent donc les éviter.
    - La clé de glace ouvre la **« Salle de glace »** (c'était la « grotte » de la demande du créateur, sur le même principe).
    - « Couronne de cristal » devient **« Couronne des cimes »**.
    - Le « cristal » disparaît des descriptions de la flèche, de la motoneige et de la baguette de l'aurore : on parle de glace taillée et de givre.
    - Changements de mots seulement, rien d'autre ne bouge. Liste v6 corrigée dans §17.
    - Autres choix de la narration (`docs/narrative/OBJETS_SECRETS_ET_EASTER_EGGS.md`) :
      - la chapelle de la Combe sur un replat du massif commun ; son modèle `MET_Landmark_Chapel_A` attend le « oui » du créateur pour l'import ;
      - la fenêtre du chamois va de 6 h à 8 h du jeu.
26. Compagnons (Studio Director, 2026-12-09), d'après les modèles de l'Art et le point 15, qui laissait le choix « lagopède ou hermine » :
    - le 2e compagnon Commun est l'**Hermine** (`PalStoat`), à la place du « lagopède moucheté », qui était une idée nouvelle ;
    - l'**Esprit de l'aurore** prend la forme d'un **loup** de lumière translucide, plus lisible en petit qu'un lièvre.
    - Liste v6 corrigée dans §17.
27. Choix du Studio Director pour la relecture QA du 2026-12-09 (`docs/reports/security-snowball-snowmobile-2026-12-09.md`). Ce sont des choix réversibles :
    - **Pas de lancer de boule de neige en motoneige.** À ski, la tolérance d'origine du lancer grandit avec la vitesse (M1).
    - **Réciprocité** : un joueur réglé sur « Personne » ne peut pas non plus lancer de boules sur les autres. Un joueur « occupé » ne lance pas (m1).
    - Le **conducteur peut fermer sa place passager** (m7).
    - **Pendant une balade, le sac est caché** et ses touches sont inactives, car L2 et R2 servent à conduire (m11).
    - **Les drapeaux Snowballs et Snowmobile restent éteints** tant que les 5 constats majeurs (M1 à M5) ne sont pas corrigés et relus.
28. Propositions de l'ui-ux après l'ouverture des coffres (`docs/ui/OUVERTURE_COFFRE.md` §11). Choix du Studio Director, réversibles :
    - retenus :
      1. un bouton « Ouvrir encore » sur le résumé, seulement pour les coffres déjà en réserve (jamais d'achat) ;
      2. l'historique des 20 dernières ouvertures dans la Collection ;
      3. une vibration « battement de cœur » à l'arrêt de la bande du meilleur gain, coupée par le réglage des vibrations ;
    - reporté : la vue 3D de l'objet gagné.
- DEC-098, réponse du créateur (2026-12-09 13:34 UTC) : pour les quartiers de renommée, il choisit l'**option A**.
  - Chaque quartier amène des visiteurs : +3, +4, +5, +6, puis +7 % aux paliers 6 à 10.
  - Ces visiteurs font partie du saut de renommée que le palier donne déjà. Le rythme de l'argent reste celui de la courbe B.
  - Détail dans `docs/design/MODELES_STATION.md` §9 bis.
  - Travail à suivre :
    - l'économie intègre `QUARTER_PCT` dans `economy_curve_b_sim.py`, puis régénère `EconomyRenown` ;
    - le Lead applique le facteur (1 + Q / 100) à toute recette client, jamais au taux d'arrivée, et l'inclut dans R_ref.
- DEC-098, narration (2026-12-09, `docs/narrative/CARNET_PLANS_EMILE.md`, `CINEMATIQUE_OUVERTURE_V2.md` v2.3). Choix du Studio Director, réversibles, présentés au créateur pour information :
  - Le plan K3 de la cinématique montre 3 plans d'Émile en fantômes, puis « Choisis ton plan ! ».
  - Les 7 plans suivants sont des pages « Plus tard » du carnet.
  - Plans renommés :
    - le plan 1 devient « Autour du guichet » ;
    - le plan 3 devient « Côté vieille gare ».
  - Quartiers des paliers 6 à 10 : Les Sorbiers, Les Balcons, Les Myrtilles, Le Quartier du train, Le Pré d'Émile.
  - Annonce d'un quartier : « <quartier> s'éveille(nt) : +{pct} % de visiteurs ! ».
  - Trois lieux d'histoire deviennent des points fixes, sans décor dans aucun plan : les empreintes du chapitre 2, les 6 pierres du flocon du chapitre 5 et le vieux garage des dameuses du chapitre 7.
- DEC-097, point 29 (2026-12-09, choix réversibles du Studio Director après la relecture QA `docs/reports/security-collection-v6-2026-12-09.md`) :
  - **m9** : une course en cours ne coupe les boules de neige que pour les coureurs, qui n'en lancent pas et n'en reçoivent pas. Les autres joueurs du serveur continuent de jouer normalement.
  - **m3** : l'annonce d'un objet diamant part au moment où son numéro est attribué, même si c'est à la session suivante, avec « n° X » dans le texte. Une seule annonce par objet.
  - **M1 à M3** : à faire avant d'allumer Chests, Bag ou tout code qui écrit dans la collection :
    - passer au schéma v19 ;
    - sauvegarder la longueur de l'ordre figé, et refuser de charger un profil dont l'ordre est plus long que celui du serveur ;
    - figer tout l'ordre dans un test : on ne peut qu'ajouter des objets à la fin.
- DEC-097, point 30 (2026-12-09). Choix réversibles du Studio Director, après le rapport QA `docs/reports/qa-jalon-coffres-plans-preparation-2026-12-09.md` :
  - **J8** : le Thermos et la Pelle reçoivent un **effet visuel simple**, sans aucun effet de jeu :
    - le Thermos fait boire l'avatar et dégage de la vapeur ;
    - la Pelle soulève une gerbe de neige devant le joueur.
    Ils restent utilisables depuis le sac.
  - **B7 et B9** : pas d'allumage global sur la place de test. On utilise des **dérogations Studio** de `MET_Debug` (`RenownOn`, `ChestsOn`, `BagOn`). Elles ne valent qu'en Studio et sur les profils `_DEV`, comme les dérogations existantes.
- DEC-099 (2026-12-09, créateur, « Oui » à 15:32 UTC). **L'animation passe en priorité**, juste après le branchement des coffres et du menu Modèles (B1 à B9 du rapport QA). Ordre :
  1. allumer les animaux sauvages, les compagnons, le chien du traîneau et la motoneige, après le test à 2 joueurs de ces systèmes ;
  2. le nouveau télésiège 4 places (kit du lot H, 3 niveaux), animé : sièges qui défilent, poulie, skieurs assis ;
  3. les routines des visiteurs et les 30 animations validées le 8 décembre.

  Ensuite viennent le carrousel, les automates et le traîneau de Noël. Ces tâches avancent d'autant dans PLAN_ULTRA (U3 et U4). Le prochain test PS5 doit montrer un monde qui bouge.

## DEC-100 — Aucun vêtement dans le jeu (2026-12-09, créateur)
- **Décision.** Les vêtements et les objets portés sur le corps sortent de la liste des coffres v6.
  - Les 19 objets « Outfit » : bonnets, chapeaux, couronne de cristal, écharpes, moufles, lunettes, manteau, bottes, cape aurore, masque du carnaval (Limited) et les 3 sacs à dos.
  - Les 4 pin's (Trinket).
  - En tout, 23 objets retirés.
- **Raison (créateur).** On n'ouvre pas un coffre pour des moufles. Un objet de coffre doit se voir dans la station ou se sentir en jouant. Les objets rigides collent mal aux avatars non standards (Rthro).
- **Pouvoirs des sacs.** La place de sac en plus, la marche rapide hors des pistes et l'escalade des rochers sont gardées, pour les reporter sur d'autres objets.
- **Remplacement.** 23 nouveaux objets, à choisir par le créateur parmi les propositions du 2026-12-09.
- **Conséquences.**
  - Les cotes par rareté sont recalculées (game-economy-designer, simulateurs).
  - L'ordre figé de la collection est refait avant le lancement (Lead, sauvegarde).
  - Le lot 3 Art est réduit aux 3 lance-boules. Les sacs, les moufles et les pin's modélisés sont abandonnés et gardés dans `assets/`, sans import.
  - Le lance-boules en pin reste en bois avec une pierre violette (le créateur a annulé la recoloration en violet).

### DEC-100 : choix du créateur pour le remplacement (2026-12-09 16:23 UTC)
- **Gardé.**
  - Tous les habillages d'installations proposés : sièges de télésiège en bois rétro, sièges rouges, dameuse années 70, dameuse dorée, cabine de téléski à fresque, panneaux de piste en bois gravé. Les raretés sont choisies par le Studio.
  - L'**aurore boréale** (Divin), avec un bonus à la hauteur de sa rareté. Ce bonus ne doit donner ni argent, ni revenu, ni renommée, ni XP (D11).
  - Le **train de luges**.
- **Refusé.**
  - Les autres spectacles.
  - Les personnages décoratifs (« inutile »).
  - Les ambiances sonores.
  - Les raquettes, le piolet et le bobsleigh.
- **Reporté.** Les monuments (fontaine gelée, sculpture de glace, cabine de téléphérique, kiosque, cheminée) vont dans la liste des idées pour plus tard.
- **Demandé.** D'autres idées dans le style de Roblox, d'après une recherche sur les jeux à succès. Le contenu des coffres doit être parfait.

### DEC-100 : les 15 nouveaux objets de coffre sont validés (créateur, 2026-12-09 16:26 UTC)
- **Gardés tels quels.**
  - 5 auras : Givre (Rare), Tourbillon de flocons (Épique), Braise de chalet (Épique), Étoile polaire (Légendaire), Blizzard (Mythique).
  - 3 habillages de glisse : Motoneige à flammes (Épique), Motoneige chromée (Légendaire), Skis peints aurore (Épique).
  - 3 cadres de nom animés : givré (Rare), doré (Légendaire), aurore (Mythique).
  - L'aurore boréale (Divin) fonctionne comme un « biome » : pendant 10 min, pour tout le serveur, plus de chances de variantes rares dans les coffres. Elle ne donne aucun argent.
  - Les 6 habillages d'installations, avec les raretés proposées par le Studio : panneaux gravés (Rare), sièges en bois rétro (Épique), sièges rouges (Épique), cabine à fresque (Épique), dameuse années 70 (Légendaire), dameuse dorée (Mythique).
- **À revoir.** Les 4 impacts de boule de neige.
- **Total.** 6 + 1 + 1 (train de luges) + 15 = 23 objets, autant que les 23 retirés.

## DEC-101 — Boutique Robux : deux règles levées, premières offres retenues (2026-12-09 16:33 UTC, créateur)
- **Règles levées par le créateur.**
  1. D11 (DEC-012) n'interdit plus de vendre un multiplicateur. Un pass « ×2 argent », le plus vendu de Roblox, devient possible, ainsi que les bonus sur l'argent.
  2. DEC-091 n'interdit plus les offres à durée limitée avec compte à rebours, ni les objets Limited achetables.
- **Ce qui ne change pas.** Les coffres ne sont jamais vendus en Robux (DEC-097 point 14). Une offre minutée affiche un temps réel et non un temps de jeu (étude de l'Université de Sydney sur les achats trompeurs sur Roblox).
- **Retenu pour la boutique Robux (U6).**
  - Pass VIP : titre doré, tag de chat, belvédère VIP au sommet de la vallée.
  - « Plus de place » : places de sac, emplacements de décor, 2e garage. Confirmé par le créateur à 16:38 UTC.
  - Véhicules exclusifs, avec leurs habillages à débloquer par rareté.
  - Pack de bienvenue : une seule fois par joueur, 24 h en temps réel, avec le paquet « Bundles » de Roblox.
- **Radio.** C'est un objet de coffre, et non un achat Robux. Quand on l'obtient, elle augmente ce que les clients paient dans la station. C'est le premier objet de coffre qui touche l'argent ; l'économie (game-economy-designer) fixe la valeur avec les simulateurs.
- **Reporté aux mises à jour.** Téléportation rapide, pass de saison, packs d'événement.
- **À faire.** L'économie revoit le plafond des primes (`BonusCap` 35 %) et les documents qui citent D11 et DEC-091 comme interdits. Le Studio signale tout autre conflit au créateur.

### DEC-100 : impacts de boule de neige et visiteurs touchés (créateur, 2026-12-09 16:35 UTC)
- **Impacts validés.** Quatre impacts sont retenus :
  - « POF ! » (Commun) ;
  - Bonhomme de neige (Épique) ;
  - Statue de glace (Légendaire) ;
  - Mini-avalanche (Mythique).

  Ils sont purement visuels : un joueur touché n'est jamais bloqué plus de 2 s. Ils marchent aussi sur les visiteurs (PNJ).
- **Visiteur touché par une boule.** Il donne un petit pourboire et dit une phrase drôle au-dessus de sa tête, par exemple « Ouf, ça fait du bien ! ».
  - Les répliques sont écrites par narrative-designer, une vingtaine environ, et les textes à l'écran sont faits par ui-ux.
  - Garde-fous proposés par le Studio, à simuler par l'économie : un pourboire au plus par visiteur toutes les 5 min, quelques secondes de revenu chacun, avec un plafond par heure. Cela évite de vider la station à coups de boules.
  - La réplique s'affiche même sans pourboire.

### DEC-100 : 2e liste d'objets de coffre (créateur, 2026-12-09 16:48 UTC)
Le créateur garde 8 objets. Aucun ne sert en course.
- **Gears.**
  - Bâton sauteur (Épique) : saut très haut.
  - Grappin de montagne (Légendaire) : s'accrocher aux rochers et aux pylônes.
  - Parapente (Mythique) : planer du sommet au village.
  - Planche volante de l'aurore (Divin) : demande du créateur, elle **vole vraiment, et plus haut**. Ce n'est pas un simple flottement.
- **Potions.**
  - Chocolat chaud de chance (Commun) : plus de chances de variantes rares pendant 10 min. Il est **cumulable jusqu'à une limite**, fixée par l'économie.
  - Thermos de vitesse (Rare) : skieur plus rapide pendant 10 min.
  - Affiche publicitaire (Épique) : plus de clients pendant 15 min, permis par DEC-101.
- **Matériel de station.** Canon à neige doré (Légendaire) : la neige reste parfaite plus longtemps.
- **Refusés.** Guichet sculpté, compagnons géants, montures (bouquetin, renne).
- **Refusés (confirmé à 16:51 UTC).** Effets d'arrivée, célébrations de victoire, disques de radio.

### DEC-100 : précisions du créateur sur les planches v7 (2026-12-09 17:01 UTC)
- **Impacts de boule de neige inversés.**
  - Mythique : la cible devient une **statue de glace** qui se brise.
  - Légendaire : **mini-avalanche** qui enfouit jusqu'au cou.
- **Habillages de motoneige et de skis, auras.** Le rendu en jeu doit être le plus proche possible des planches 191 à 194 (`references_canva/`). Tous les effets nécessaires sont attendus : particules, lumières, traînées. Le jeu doit rester fluide sur PS5 (budget de l'Art Bible §55.3).
- **Planche 191, deux écarts.** On suit la fiche, pas le dessin :
  - la dameuse années 70 prend des couleurs rétro (pas d'or) ;
  - la « cabine du téléski » est une cabine de téléski, pas une télécabine.

### DEC-100 : cadres de nom plus rares (créateur, 2026-12-09 17:03 UTC)
- **Décision.** Les cadres de nom animés n'existent plus qu'en **Mythique, Divin et Limited**. Il n'y en a plus en Rare ni en Légendaire.
- **Rappel DEC-091.** Un Limited ne sort jamais d'un coffre : le cadre Limited vient d'un événement.
- **Répartition choisie par le créateur (17:05 UTC).**
  - Mythique : couronne de braise et de glace (rouge brillant).
  - Divin : aurore.
  - Limited : éclipse noir caméléon. Elle se gagne pendant un événement et ne sort jamais d'un coffre.
  - Les cadres givré et doré n'existent plus.
- **Planches.**
  - La planche 197 (cadres de nom) montre les anciennes raretés : ne pas la suivre, elle sera refaite.
  - La planche 198 (canon à neige doré) est validée.

## DEC-102 — Dameuse réaliste en jeu (créateur, 2026-12-09 17:13 UTC)
- **Planches de référence** : 171 (dameuse en action) et 172 (fiche de Lina), dans `references_canva/`.
- **Demandé.**
  - Neige qui bouge et petites traces devant la lame avant.
  - Traces de damage qui restent derrière la fraise.
  - Intérieur de cabine visible, avec Lina au volant.
  - Lumières : phares et gyrophares orange.
- **Qui fait quoi.**
  - Art : cabine vitrée avec intérieur, Lina assise, repères `Blade`, `Tiller`, `Headlight_*`, `Beacon_*`.
  - Lead : particules devant la lame, traces derrière la fraise (texture ou bande posée sur la piste, qui reste un temps), lumières et gyrophares.
  - Le tout dans le budget PS5 de l'Art Bible §55.3.
- **Planification.** À faire avec l'animation (DEC-099), après le télésiège animé.

## DEC-103 — Règle générale : un monde vivant et accueillant (créateur, 2026-12-09 17:14 UTC)
- **Règle.** Utiliser toutes les astuces du jeu vidéo d'aujourd'hui pour que le monde paraisse réaliste et accueillant, et que le joueur s'y sente bien, tout en restant arcade : particules, lumières, traces, sons, petites animations.
- **Portée.** Elle vaut pour tout le projet et pour tous les agents (Art, programmeur, interface). Elle s'applique à chaque livrable.
- **Limites.** Elle se fait toujours dans le budget PS5 et mobile (Art Bible §55.3) et avec l'option « réduire les mouvements ».
- **Pourquoi (complément du créateur, 17:15 UTC).** À concept égal, ce qui sépare un bon jeu Roblox d'un mauvais, ce sont les petits détails : des objets qui bougent, des animations, des effets, du son. Une grande partie est déjà prévue, mais il tient à le rappeler : chaque livrable doit être relu sous cet angle.

## DEC-104 — Filtre d'image et cinématique de réparation (créateur, 2026-12-09 17:20 UTC)
- **Filtre d'image** (« comme dans les bons jeux Roblox ») : un rendu un peu plus net, plus contrasté et légèrement plus sombre.
  - On règle les effets d'image : ColorCorrection, Bloom, SunRays et Atmosphere, plus DepthOfField seulement pendant les cinématiques.
  - On prépare 2 ou 3 réglages qui s'accordent avec le cycle jour/nuit existant. Le créateur choisira au prochain test PS5 ; une commande admin permet de passer de l'un à l'autre en jeu.
  - Les performances sur PS5 sont surveillées.
- **Cinématique de réparation** (planche 179), plan validé :
  - scène en 3D dans le jeu, en 6 temps, de 10 à 15 s, avec un bouton pour la passer ;
  - la caméra suit un tracé ;
  - le mécanicien est un avatar R15 animé ;
  - particules et sons ;
  - le tableau passe du rouge au vert, puis les visiteurs applaudissent.

## DEC-105 — Soirs orangés et soirs violets (créateur, 2026-12-09 17:24 UTC)
- **Planche 175, transition jour-nuit.** Le matin, l'après-midi et la nuit sont validés. Le soir de la planche est trop rose.
- **Chaque soir est un vrai soir orangé**, avec des bonus.
- **Un soir violet, plus rare**, de temps en temps, avec d'autres bonus. Son ciel rose-violet ressemble à celui des planches 124 à 132.
- **Transitions entre les moments de la journée** : très fondues, au point de ne pas se remarquer.
- **À faire.**
  - L'économie propose les bonus des deux soirs et la fréquence du soir violet, à faire valider par le créateur. DEC-101 permet maintenant des bonus d'argent.
  - Le Lead règle l'éclairage dans le code jour/nuit existant, en accord avec les filtres d'image de DEC-104.

### COFFRES_V7 : réponses du créateur (2026-12-09 17:31 UTC)
1. La **radio** est validée : Épique, +10 % sur la recette des clients.
2. Le **2e garage** sert à ranger des véhicules. Il peut aussi accueillir une **2e dameuse qui rapporte de l'argent**. L'économie doit simuler son effet.
3. Le **cadre de nom « éclipse »** (Limited) se gagne au carnaval.

### DEC-105 : soirées validées (créateur, 2026-12-09 17:33 UTC)
La proposition de `docs/design/SOIREES.md` (commit 9ac01c1) est validée en entier.
1. **Bonus validés.**
   - Soir orangé : chance de variantes +25 %, dépense des clients +10 %, pourboire ×1,5.
   - Soir violet : chance de variantes +75 %, dépense des clients +20 %, pourboire ×2, et un visiteur légendaire au début du soir.
2. **Fréquence.** Un soir violet sur 6.
3. **Annonce.** Le soir violet est annoncé une minute avant (« Le ciel rosit… »).
4. **Album.** Ajout d'un souvenir dans l'album, par exemple « Vu 10 soirs violets ». Il est cosmétique.

### COFFRES_V7 : 2e dameuse avec Lina (créateur, 2026-12-09 17:43 UTC)
- **Sans Lina** (pass « Plus de place » pas encore obtenu) : le joueur dame lui-même toutes ses pistes, 1, 2 ou 3, pour qu'elles soient à 100 %.
- **Avec Lina** : elle sort avec le joueur, à 80 % de sa vitesse, et dame les autres pistes. Le joueur n'en fait plus qu'une.
- **Bouton « Lina dame tout »** : quand le joueur ne veut plus damer, Lina dame toute seule toutes les pistes. Le joueur peut toujours reprendre la main et damer lui-même.
- **À faire** : l'économie re-simule le cas « Lina seule » (à 80 % de la vitesse, l'arrêt des remontées dure plus longtemps), puis le Lead le branche après la v7.

## DEC-106 — Limited de coffre, Noël, révélation des grosses prises, montre d'Émile (créateur, 2026-12-09 17:48 UTC)
- **5 Limited de coffre validés.** Ils sont plus rares que le Divin et peuvent sortir de tous les coffres :
  - Comète de glace (aura) ;
  - Dameuse de cristal (habillage) ;
  - Télésiège royal (habillage) ;
  - Planche étoile filante (gear, elle vole) ;
  - Ciel étoilé d'étoiles filantes (biome du serveur, comme l'aurore). Le bonus est proposé par le Studio, puis simulé par l'économie.
- **Chances d'un Limited de coffre, validées** : pin 1 sur 50 000, alpin 1 sur 25 000, sommet 1 sur 12 000, aurore 1 sur 6 000.
- **Noël.** Le cadeau de l'événement donne en plus :
  - 1 autre objet Limited garanti ;
  - 2 Légendaires garantis ;
  - 1 coffre légendaire de plus.

  Lecture du Studio, à confirmer.
- **Gardés pour plus tard** : Nouvel An (aura feu d'artifice), Saint-Valentin (train de luges en cœur), motoneige du carnaval, cadre « 1 an » d'anniversaire.
- **Révélation des grosses prises.** Quand on obtient un Légendaire, un Divin ou un Limited, il s'affiche en grand à l'écran :
  - une animation à la couleur de la rareté, avec ses effets ;
  - la chance qu'on avait de l'obtenir, en grand (« 1 chance sur 100 000 »).

  L'effet « waouh » est voulu, comme dans les jeux Roblox à succès. Cela relève de ui-ux et du son, dans l'échelle de DEC-097 point 3.
- **Nouvel objet secret : la montre à gousset d'Émile.** Elle permet de choisir un seul temps parmi ceux du jeu (moment de la journée, soir orangé ou violet, météo), avec les bonus qui vont avec, pour sa vallée.
- **Nombre d'exemplaires limité** (proposition du Studio) : pas encore tranché.

### DEC-106 : réponses du créateur (2026-12-09 17:50 UTC)
1. **Cadeau de Noël confirmé** : un 2e Limited garanti, 2 Légendaires garantis et 1 coffre légendaire en plus.
2. **Limited de coffre numérotés, en nombre d'exemplaires limité pour tout le jeu** : oui. Quand le stock est épuisé, l'objet ne sort plus jamais.
   - Le nombre d'exemplaires est à fixer par l'économie ; le Studio propose 500.
   - Le comptage est fait pour tous les serveurs à la fois, sur le modèle de `SerialService`.
3. **Carnet perdu d'Émile et edelweiss de givre** (objets secrets) : gardés pour plus tard.
- **Bonus proposé pour le ciel étoilé, à simuler.**
  - Pendant 10 min, même chance de givre et de diamant que l'aurore.
  - Des étoiles filantes à attraper : chacune donne 1 coffre du sommet, 3 au plus par joueur et par ciel.
  - Objets secrets ×2.

### DEC-106 : réponses du créateur aux simulations (2026-12-09 18:10 UTC)
1. **Lina** : recommandation acceptée. Avec Lina, le joueur n'a qu'une piste à damer. S'il la finit avant elle, il peut enchaîner sur la suivante.
2. **Chances des Limited de coffre** : « 1 sur N » s'applique **à chaque Limited**.
3. **Stock** : le créateur a répondu « Plus de limite ». Le Studio comprend : pas de robinet par jour, et seulement le stock total (1 000 par objet, 500 pour le ciel étoilé). Cette lecture est à confirmer.
4. **Ciel étoilé** : recommandation acceptée.
   - Étoiles filantes à attraper une fois par semaine et par joueur, compteur sauvegardé.
   - Recharge de 8 h.
   - Un seul ciel spécial à la fois par serveur, et le ciel étoilé passe avant l'aurore.
5. **Noël** : le Limited garanti est un Limited de Noël, non numéroté.
6. **Montre d'Émile** : elle change le temps, et ses bonus ne s'activent que pour la durée normale du moment.

## DEC-107 — Suites de l'audit externe (créateur, 2026-12-09 19:15 heure de Mathis)
Sources : `docs/reports/point-audit-externe-2026-12-09.md` et `point-audit-externe-2-2026-12-09.md`. Le créateur suit toutes les recommandations du Studio, sauf B, E et F ci-dessous.
- **A.** Liste de coupe faite d'ici le 11/12. **Gel le 15 ou le 16/12** : ce qui n'est pas validé en jeu attend la 1re mise à jour (les interrupteurs le permettent).
- **B (choix du créateur).** **Toute la boutique Robux est au lancement**, donc elle entre dans la liste de ce qu'on garde et doit être testée avant le gel. Elle comprend :
  - le VIP ;
  - « Plus de place » ;
  - les véhicules exclusifs ;
  - le pack de bienvenue ;
  - le ×2.
- **C.** La radio sort des coffres. Elle est donnée à tous par la progression (un palier) et garde ses +10 %. Un autre objet Épique la remplace dans les coffres.
- **D.** Le ×2 argent permanent est gardé. Le **prestige** arrive à la 1re mise à jour, avant qu'un acheteur du ×2 atteigne environ 13 h de jeu.
- **E (choix du créateur).** **Les produits Robux peuvent donner des €.** Il faut donc :
  - un contrôle PolicyService (`ArePaidRandomItemsRestricted`) avant tout achat de coffre en € ;
  - dans les pays concernés, des coffres seulement par des chemins gratuits (cadeau du jour, quêtes, récompenses) ;
  - les chances affichées ;
  - la déclaration des objets aléatoires payants dans le questionnaire de classification.
- **F (choix du créateur).** **Bêta publique** vers le 12/12. Le Studio aide pour les démarches d'éligibilité aux moins de 16 ans avec un guide pas à pas (`docs/reports/guide-eligibilite-moins-16-ans-2026-12-09.md`). Ce qui demande l'identité du créateur (vérification, 2FA, paiement) est fait par lui seul : le Studio ne demande jamais de document.
- **G.** Suivi des joueurs avec l'entonnoir Roblox, en priorité avant la bêta.
- **H.** Faisceau de guidage actif d'office, avec une option pour le couper. Il est intégré au travail sur le tuto.
- **I.** 3 tests chronométrés avec des inconnus, du 13 au 15/12, dont 2 sur téléphone. Puis Léa avant 3 min et au moins 5 achats en 3 min, selon les tests.
- **J.** Revenus hors ligne : de 2 h à 8 h avec les améliorations, plafonnés à une fraction de palier. L'économie simule.
- **K.** La cinématique de 21 s est gardée. On mesure la part des joueurs qui la passent : au-delà de 40 %, on la raccourcit.
- Test de performance avant le gel : 6 stations pleines, PS5 à 60 images par seconde, téléphone d'entrée de gamme à 30.

### DEC-106 : correction du point 3, stock des Limited (créateur, 2026-12-09 18:18 UTC)
- **Pas de quantité limitée.** Les Limited de coffre ne gardent que leur probabilité (1 sur N par objet). Il n'y a ni stock total, ni limite par jour, et la ligne de chance ne disparaît jamais pour cause de stock.
- La décision du 17:50 UTC sur le « stock limite » et la lecture du Studio de 18:10 sont annulées.
- **Lecture du Studio** : le numéro de série (n° 1, 2, 3…) reste affiché, sans maximum, puisque la numérotation a été validée à 17:50. Le créateur le dira s'il préfère l'enlever.

### DEC-107 : pack de bienvenue (créateur, 2026-12-09 18:24 UTC)
- Formule A validée : 20 min de recette de référence en €, 1 objet exclusif garanti, des thermos de vitesse, 99 Robux, sans coffre. Le créateur veut la rendre **plus alléchante en début de jeu**, et le Studio propose une version enrichie.
- **Règle du Studio** : aucune potion de chance (chocolat) ni aucun boost de chance dans un produit Robux. Roblox range les « luck boosts bought with Robux » dans les objets aléatoires payants.

### DEC-107 : pack « Pionnier » validé, et création des produits par le Studio (créateur, 2026-12-09 18:26 UTC)
- **Pack « Pionnier » validé.** 99 Robux, une seule fois par joueur, 24 h en temps réel. Il contient :
  - 20 min de recette d'un coup, au moins 500 € ;
  - l'argent ×2 pendant 30 min ;
  - une motoneige « Pionnier » exclusive (rouge et bois, traînée de flocons dorés) ;
  - une enseigne dorée sur le guichet, visible par tout le serveur ;
  - 3 thermos de vitesse.

  À l'achat, une mise en scène : Émile accueille le joueur, une pluie de pièces tombe sur son solde, des confettis tombent, la motoneige arrive et un son de victoire retentit. Il n'y a ni coffre ni bonus de chance. L'économie simule le pack avant le code.
- **Les produits Robux sont créés par le Studio**, avec `open_cloud_invoke` dans Studio : jeton temporaire de Studio, **aucune clé API**.
  - **Préalable, fait par le créateur** : activer dans Studio, menu Assistant Settings → MCP Permissions, les autorisations des passes et des produits de développeur. Le Studio ne touche jamais lui-même à ces réglages.
  - **Règles** :
    - accord du créateur pour chaque produit, avec son nom, son prix et son image ;
    - un produit ne se supprime pas, donc il est créé hors vente pour les essais ;
    - les prix sont lus dans le jeu avec `GetProductInfo`.

## DEC-108 — Nouveau début de jeu guidé (créateur, 2026-12-09 19:48 heure de Mathis)
Après l'audit du 2e consultant (`docs/reports/point-tuto-ftue-2026-12-09.md`), le créateur répond : « Oui, le nouveau début me va. Et pour ton idée d'ajouter la cinématique de 21 secondes après avoir réparé, je la valide aussi. […] Il faut calculer ce que le joueur va faire, ce qu'il aura besoin de savoir, les ressentis qu'il veut avoir. […] l'écran qui se grise et à l'endroit où il faut cliquer, tout est clair. […] Tout est guidé, mais pas invasif. »
- **Le déroulé du §3 est validé** : premier geste avant 15 s, achat 1 gratuit, Léa vers 2 min, téléski d'Émile en fin d'accueil vers 9 min, récompense quotidienne puis pack à la fin.
- **Cinématique** : un plan de 6 s au premier lancement. La cinématique de 21 s est rejouée en souvenir après la grande réparation du téléski. **Cela remplace DEC-107 K** (garder 21 s au début).
- **Le carrousel est supprimé.** Chaque notion apparaît au moment où le joueur en a besoin, une seule fois.
- **Projecteur** : l'écran se grise, sauf l'endroit où agir, avec une consigne courte.
  - Il fonctionne à la manette, au tactile et au PC.
  - On peut toujours le passer.
  - Il n'apparaît qu'une fois par notion.
  - Rien n'est invasif.
- **Le scénario seconde par seconde** est dans `docs/reports/point-tuto-scenario-2026-12-09.md`. Il est montré au créateur avant tout code.
- **Validé par le créateur le 2026-12-09 à 19:52, heure de Mathis** : le scénario de `point-tuto-scenario-2026-12-09.md`, c'est-à-dire :
  - le projecteur ;
  - le téléski relancé en cubes vers 50 s ;
  - la grande réparation vers 9 min, avec la cinématique de 21 s.

  Les points de la 2e réponse du consultant y sont intégrés (§6). Le code est prévu du 10 au 12/12, en commençant par l'économie.

## DEC-109 — Cinématique « L'héritage d'Émile » (créateur, 2026-12-09 20:02 heure de Mathis)
- **Elle remplace la cinématique de 21 s** rejouée à la grande réparation du téléski (DEC-108), vers 9 min. Elle dure environ 45 s, en 8 plans :
  1. Noir, piano, « Il y a 30 ans… ».
  2. La station vivante en lumière dorée de vieille photo.
  3. Les mains d'Émile jeune sur la poulie, et l'enfant sur une perche.
  4. Les saisons défilent en gris, puis Émile âgé seul sur un banc.
  5. La nuit, le levier, l'arrêt dans un grincement, la main sur le pylône.
  6. Le présent : les mains du joueur sur le même boulon, piano et cordes.
  7. Le levier, le moteur qui toussote, la neige dorée qui tombe du câble, les lampes.
  8. Plan large, puis la silhouette à la fenêtre du vieux chalet.
- **Consignes du créateur** : transitions en fondus soignés, rendu cinématographique, musique calée sur chaque plan, belle lumière (filtres de DEC-104). Le seul texte à l'écran est « Il y a 30 ans… ». Elle reste passable.
- **Outils** : on garde notre système de plans (`CinematicShots`, `ShotRules`, `SequencePlayer`), avec ses fondus, ses repères et sa musique calée à 0,25 s. **Aucun logiciel à acheter ni à installer.** Les animations R15 sont faites avec l'outil d'animation de Studio, et la musique vient de la bibliothèque sous licence de Roblox.
- **Repli au gel** : si elle n'est pas prête et belle sur PS5 le 14/12 au soir, on lance la bêta avec la cinématique de 21 s actuelle à ce moment-là, et « L'héritage d'Émile » arrive dans la 1re mise à jour.
- **Accord permanent du créateur, 2026-12-09 à 20:17 heure de Mathis** : « Oui pour animation et l'import dorénavant ».
  - Il couvre la génération et la publication d'animations sur son compte, ainsi que l'import des lots de modèles dans MET_Sandbox.
  - Le Studio n'a plus à demander un « oui » par lot (cela assouplit DEC-025).
  - Restent obligatoires : la fiche d'import, le compte rendu de chaque lot au créateur et le place de test seulement.

## DEC-110 — Recalibrage de l'accueil, 10 techniques des grands débuts, calendrier de cadeaux (créateur, 2026-12-09 20:41 heure de Mathis)
- **ACCUEIL_10_MIN validé** (`docs/design/ACCUEIL_10_MIN.md` v1.1, commit 9274cf7) :
  - 7 achats à 3:00 ;
  - Léa à 2:30 (30 €) ;
  - grande réparation en 3 étapes : pylône 35 €, câble 50 €, gare 75 € (6:38 → 8:20) ;
  - cinématique juste après ;
  - avant la réparation, seulement des plaques qui apprennent une base ;
  - plaques 1 et 2 « Offert », non remboursées à la démolition.
- **Les 3 choix validés** :
  - **A.** Le cadeau du jour 1 devient le bonnet d'Émile (cosmétique). Les 20 € sont donnés à la fin de l'accueil, ou à la 2e session si le joueur part avant.
  - **B.** L'encaissement à la main prend 2,5 s par client. Le joueur s'ajoute à Léa. À juger sur PS5.
  - **C.** Le niveau n'est affiché qu'après 3:30.
- **Les 10 techniques des grands débuts**, à intégrer au nouveau début et au plan des 30 premières minutes. Étude : https://claude.ai/artifact/MfvkK9niZdNeZtCEnQdyrY
  1. **La réparation se joue** : on maintient R2 sur le dernier boulon, les pylônes s'allument un à un, puis la cinématique.
  2. **2 ou 3 souvenirs d'Émile** à trouver avant 9 min.
  3. **Une fin de chapitre vers 30 à 40 min** : une récompense et une question ouverte (une lettre scellée d'Émile).
  4. **Un oiseau des montagnes qui guide**, en plus du faisceau, sans toucher aux pas au sol.
  5. **Une musique et des vibrations de manette** qui réagissent aux actions.
  6. **Un 2e « waouh » entre 15 et 30 min** : une navette débarque 15 à 20 clients et la musique change.
  7. **La station se réveille à chaque achat** : la bâche tombe, l'enseigne se rallume, l'escalier est déneigé.
  8. **Un but visible au loin** : le télésiège d'Émile à l'arrêt, et la caméra s'y pose 2 s quand Marcel en parle.
  9. **3 à 5 secrets près du départ**, pour ceux qui attendent devant une plaque.
  10. **Des clients chaleureux** : ils saluent et lâchent de petites répliques drôles.
- **Le cadeau du jour 2 doit être exceptionnel.** Le créateur choisit avec le Studio le cadeau du jour 2 et ceux des jours suivants. Des propositions lui seront faites ; rien n'est codé avant son choix.
- **Précisions du créateur, 20:47 heure de Mathis.** Le détail est dans `docs/reports/point-techniques-debut-2026-12-09.md`.
  - **Un seul souvenir d'Émile, pas 2 ou 3.** Il est facile à trouver, obligatoirement sur le chemin du tutoriel, avec très peu de texte. On comprend tout de suite ce que c'est, et on le revoit dans la cinématique. Le Studio propose sa clé au ruban rouge.
  - **Réparation jouée** : un grand bouton bien visible. Sur manette, on maintient R2 longtemps, avec une vibration qui monte.
  - **Secrets** : on les inspecte de près en appuyant dessus, dans le respect de l'interface, avec très peu de texte. Le Studio propose une liste de secrets intrigants.
  - **Sons et vibrations** : un petit son satisfaisant et une vibration pour chaque action du jeu, c'est indispensable. La musique réactive est optionnelle.
  - **2e « waouh »** : avec des sons de caisse qui encaisse.
  - **Clients chaleureux, but visible, station qui se réveille** : oui. Le Studio en détaille le fonctionnement.

## DEC-111 — Techniques retenues pour 10 à 60 min, bilan de séance (créateur, 2026-12-09 21:09 heure de Mathis)
Choix du créateur parmi les 20 techniques de la 2e étude des grands débuts (tranches 10-15, 15-30 et 30-60 min).

**Retenues**
- **6.** La dameuse sous une bâche, avec le mot « Lina passera un soir ».
- **7.** La file trop longue fait découvrir la capacité et les embauches, sans perte de clients.
- **8.** Le 1er coffre est offert par Marcel vers 18 min.
- **10.** La 1re soirée orangée vers 24 min, à l'ouverture du chantier du chalet.
- **11.** L'arbre de compétences : au début, une partie seulement est accessible. Il se débloque en entier à un moment précis, pour ne pas submerger le joueur.
- **14.** Darmont propose de racheter la station et le joueur refuse. Ce moment est **une cinématique**.
- **15.** Le 1er soir violet est garanti, et il arrive **plus tôt que 50 min**, car beaucoup de premiers joueurs seront partis avant. Il sert à faire comprendre cette mécanique.
- **18.** Un bilan de séance quand le joueur quitte. Le fonctionnement est expliqué au créateur (voir ci-dessous), à valider.
- **19.** Avant de partir, le jeu annonce « Demain : cadeau du jour et colis de Marcel ».
- **20.** Marcel montre la grande montagne d'en face : « Un jour, peut-être… ».

**Non retenues pour l'instant** : 1 à 5, 9, 12, 13, 16, 17.

**Bilan de séance (18), fonctionnement proposé.** Roblox ne laisse pas un jeu intercepter son bouton « Quitter » du menu système. Le bilan passe donc par trois voies :
1. **Notre bouton « Fin de séance »**, dans le menu du jeu (Paramètres, et le bouton Options de la manette). Il ouvre une carte du carnet avec :
   - l'argent gagné ;
   - les clients servis ;
   - ce qui a été construit ;
   - le coffre ou l'objet du jour ;
   - « Demain : … » (19).

   La carte a deux boutons : « Continuer » et « Quitter ». « Quitter » sauvegarde, puis fait sortir le joueur avec un message « À demain ! ». C'est Roblox qui affiche cette fenêtre de sortie : à vérifier sur PS5.
2. **Un bilan court à l'arrivée**, « Depuis ta dernière visite », pour ceux qui sont partis par le menu Roblox. Il s'ajoute à la carte « Bon retour » existante.
3. **Un petit rappel « Demain : … »** affiché en douceur vers la fin d'une longue séance (après 25 min, une seule fois). Il touche aussi ceux qui partiront par le menu Roblox.

**Calendrier** : rien n'est codé avant la cinématique. Tout est à intégrer au plan des 30 à 60 premières minutes et à l'étude des profils.
- **Point 18 corrigé par le créateur (21:13, heure de Mathis)** : il remplace le « fonctionnement proposé » ci-dessus.
  - Pas de bouton « Fin de séance » ni « Quitter » propre au jeu, et pas de bilan de séance.
  - Au retour, la carte « Bon retour » (déjà existante) affiche seulement les gains faits pendant l'absence.
  - Elle affiche en plus **une amélioration à faire** : la prochaine action conseillée (plaque, embauche, amélioration, étape de quête). Le joueur sait ainsi tout de suite quoi faire en revenant. Pas de pas au sol ni de guidage.
  - Le rappel « Demain : … » (19) reste.

## DEC-112 — Émile s'appelle Steve ; cinématique entièrement modélisée et bruitée ; gains en vert (2026-12-09, décisions du créateur)
- **Nom** : le personnage d'Émile (ancien exploitant de la station, D13) s'appelle désormais **Steve**, partout où le joueur le voit (textes FR/EN, sous-titres, quêtes, objets comme le bonnet ou les skis, carnet). Les identifiants internes (noms d'assets `MET_Char_Emile*`, clés de sauvegarde, IDs de quêtes, clés de textes) gardent l'ancien nom pour ne casser ni les sauvegardes ni les assets. Les documents actifs (GDD, bible narrative, docs/narrative, docs/design, docs/ui) sont mis à jour ; les anciens rapports restent tels quels (historique).
- **Cinématique « L'héritage »** : tout doit être bien modélisé (pas de décor cubique) : vraie cabane du levier, guichet en bois, banc bois et fonte, têtes des deux Steve refaites. Aucun personnage ne traverse un objet. Des bruitages accompagnent chaque action (clé à cliquet, banc, vent, levier, lampes, machinerie qui redémarre), sons gratuits de la bibliothèque Roblox.
- **Gains d'argent** : affichés en **vert** (billets) au lieu de jaune.
- **Interface** : le créateur trouve que les **menus** (pas la barre du haut ni les boutons à l'écran, qui lui plaisent) « font très IA » (couleurs approuvées). Une approche de refonte lui est proposée avant tout travail ; rien n'est refait sans son accord.

## DEC-113 — Style des menus v2 : « Ma station » en panneau de la cabane du gardien (B), « Quêtes » en carnet de Steve (A) (créateur, 2026-12-09 23:05 heure de Mathis)
- Le créateur a désigné deux maquettes de `docs/ui/maquettes/menus-v2/` : **B-station.png** et **A-quetes.png** (« Je veux que ce menu-là soit mis »).
- Lecture retenue par le Studio Director : **Ma station** suit la direction B (planches de bois, titre gravé, onglets en flèches de direction, plaque de note, forfait épinglé, barres à voyants, ardoise « Bulletin du jour ») ; **Quêtes** suit la direction A (carnet ouvert sur cuir, onglets intercalaires, tampon « EN COURS », enveloppe de Steve, cases à cocher au crayon).
- Commun aux deux (DEC-112) : bouton **Fermer** visible en haut à droite, Retour arrière au clavier (Échap est réservé par Roblox), Rond à la manette ; survol PC : soulèvement de 0,08 s + petit son.
- Complément du créateur (2026-12-09 23:16 heure de Mathis, « je suis toutes tes recommandations ») : **Construire** en bois (B), **Carte** et **Cadeaux** en carnet (A) ; **Paramètres** en bois (B).
- **Retour du créateur après les premières captures (2026-12-09 23:54 heure de Mathis)** : « L'interface ne va pas. On reste sur la même DA qu'on a choisie, mais par contre, il faut que ce soit beaucoup moins IA. Il y a trop de blocs de texte, des carrés de partout. » Inspiration jointe : écrans de motion design (un seul élément focal, titre énorme, une couleur d'accent, très peu de texte, du vide, des pastilles penchées, du mouvement). Règle « anti-IA » à écrire dans `docs/ui/MENUS_V2.md` et à appliquer à tous les menus.
- Mise en œuvre : ui-ux (src/client/UI), images de matière par l'Art si nécessaire (MENUS_V2 §5.1), Construire avec le Lead (`BuildTray`).

## DEC-114 — Cinématiques : on reste dans le jeu, pas d'export Blender ; priorité aux personnages animés (créateur, 2026-12-10 00:22 heure de Mathis)
- Essai : plan 2 de « L'héritage » refait dans Blender (caméra en arc, poulie, perche, lanterne), vidéo `assets/blender/cinematics/preview/heritage_shot2_preview.mp4`, fiche `docs/reports/cinematique-blender-essai-2026-12-09.md`.
- Retour du créateur : « La cinématique ne m'a pas convaincu. Il faut peut-être rester sur ce que l'on fait déjà. Non. Ou alors tu peux faire bien mieux. »
- Décision (lecture du Studio Director) : la méthode Blender (export caméra et objets) est arrêtée ; le lecteur n'est pas codé ; le module `Config/CinematicTracks/HeritageShot2Track.luau` reste inutilisé. La cinématique reste faite dans le jeu, caméra presque fixe (règle v2 de `Config/HeritageCinematic`).
- Pour « faire bien mieux » : vraies animations de Steve (marche, se penche, serre le boulon, se relève, regarde la ligne), avec l'accord permanent « Oui pour animation et l'import dorénavant ». Un plan refait est montré au créateur avant la suite.

## DEC-115 — Uniquement de vrais personnages Roblox (R15), animés dans Blender (créateur, 2026-12-10 00:30 heure de Mathis)
- Citation : « Je viens de regarder pas mal de vidéos animées via Blender, c'est vrai que c'est bête de laisser ça. Je veux maintenant qu'on applique cette règle. Tous les personnages que l'on verra en jeu seront des modèles Roblox. R15 ou R6 selon ton choix. Plus de faux personnages, il faut les vrais. » Référence : vidéo d'un avatar Roblox animé dans Blender (fichier joint au fil, 2026-12-10).
- **Choix du Studio Director : R15** (articulations des coudes et genoux pour des gestes fins, format actuel des avatars Roblox, animations de la bibliothèque et de Studio compatibles, export Blender → Roblox documenté).
- Règle : tout personnage visible (Steve jeune et âgé, Marcel, Lina, visiteurs, employés, figurants des cinématiques) est un vrai modèle de personnage Roblox R15 (rig standard, apparence par HumanoidDescription ou pièces de corps Roblox). Plus de mannequins faits de Parts ni de personnages modélisés en un bloc.
- **Remplace** ART_BIBLE §9 (« visiteurs sans rig R15, modèle de MeshParts par archétype ») et le lot P7 (Émile et Marcel en MeshParts). Les poses calculées (PoseRig) restent un repli, plus la règle.
- **Animations** : faites dans Blender sur le rig R15, exportées puis publiées comme animations Roblox (accord permanent « Oui pour animation et l'import dorénavant »). DEC-114 est précisé : on ne fait plus de caméra Blender, mais on fait les animations des personnages dans Blender.
- Contraintes : performance PS5 mesurée (visiteurs : rigs partagés, Animator sans physique, distance d'animation, `MaxVisible`), aucun vêtement ajouté contre DEC-100 sans accord, rien copié d'autres jeux, apparence choisie parmi les pièces gratuites de Roblox ou créées par nous.
- Rendu « hologramme bleu » (construction lumineuse de la 2e vidéo) : abandonné par le créateur le 2026-12-10 (« je ne veux pas faire ce type d'animation hologramme »).

## DEC-116 — Séquences animées « type animé » pour les objets Mythic, Divine et Limited (créateur, 2026-12-10 00:40 heure de Mathis)
- Citation : « On oublie le katana, c'est pas grave. Mais il faudrait que pour certains objets mythiques ou divins et limited, il puisse se jouer ce genre d'animation Blender que l'on va scripter ensemble. » Référence : vidéo jointe au fil (aura, éclats, flash plein écran, coup final), à refaire à notre façon, rien de copié.
- Pas de katana.
- Règle : à l'obtention (coffre, cadeau, récompense) d'un objet de rareté **Mythic, Divine ou Limited**, une courte séquence se joue : le personnage R15 du joueur (DEC-115) fait un geste animé dans Blender, avec des effets de jeu (aura et particules en planches dessinées, traînées, flash de couleur, secousse de caméra, arrêt sur image), dans la couleur de la rareté. Elle se passe (bouton), respecte « Réduire les mouvements » et les effets photosensibles (pas de flash rapide).
- Chaque séquence est scénarisée avec le créateur avant d'être faite (« que l'on va scripter ensemble »).
- Dépend de : la chaîne d'animation R15 (Art), la skill d'effets « type animé » à écrire, l'écran RarityReveal existant (ui-ux).

## DEC-117 — Une foule visible qui grandit avec la station (créateur, 2026-12-10 00:51 heure de Mathis)
- Citation : « Je veux qu'on optimise pour qu'on les voit plus. Il faut qu'on ressente tout de même le fait que notre station grandit. C'est complètement obligatoire. Quitte à ne pas trop abuser sur les vêtements des PNJ. On pourra vraiment faire des beaux vêtements sur les PNJ essentiels. »
- Règle : le nombre de visiteurs **affichés** croît avec la taille de la station (objectif 30 à 40 visibles et plus si la PS5 tient), mesuré au MicroProfiler. Le budget de 15 visibles du plan R15 n'est qu'un point de départ.
- Moyens : visiteurs lointains simplifiés (pose figée, sans animation ni accessoires), tenues de foule simples (articles classiques du catalogue Roblox, peu d'accessoires, pas de vêtements « layered »).
- Les PNJ essentiels (Steve, Marcel, le moniteur, l'enfant à la perche…) ont de belles tenues soignées.

## DEC-118 — Lancement le 26 décembre avec une V1 resserrée (créateur, 2026-12-10 01:50 heure de Mathis)
- Citations : « le jeu ne doit pas sortir avec toutes les améliorations qu'on avait initialement prévues […] Il faudra simplement accentuer tout sur la satisfaction du jeu » ; puis « mes 4 agents en route, je te laisse choisir notre plan d'action et je pense que la sortie du jeu le 26 décembre, c'est notre choix ».
- **Date de sortie : 26/12.** Gel du contenu le 15-16/12 (DEC-107 A inchangé).
- **Au lancement (L)** : le début guidé (DEC-108/110) et la cinématique de l'héritage ; le cœur du tycoon déjà fait ; le cadeau du jour et les **quêtes du jour** (drapeau `Quests` après correction de M1 à M3 du rapport QA G1) ; la boutique Robux ; sauvegarde, performances PS5 et téléphone, vitrine (miniature, icône, description).
- **Boutique au lancement (lecture du Studio, remplace DEC-107 B)** : pack « Pionnier », pass VIP et pass ×2. La motoneige (déjà codée) est allumée, car le pack la contient. « Plus de place » et les autres véhicules exclusifs passent à la 1re mise à jour (ils dépendent du sac et des véhicules, éteints). Le créateur peut revenir à DEC-107 B.
- **Juste après (A), dans l'ordre dicté par les chiffres** : coffres, raretés, album, Limited ; classements ; courses ; soirées ; compagnons ; boules de neige ; pannes avec réparation ; cinématiques des chapitres 2 à 7 ; pistes rouges et noires et portique ; musique ; séquences DEC-116. S'il reste du temps avant le gel, des éléments rapides déjà codés (soirées, classements) peuvent être allumés au lancement.
- **Plus tard (T)** : MàJ 3 à 7 du plan Ultra (2e vallée, sommet, chapitres 8 à 10, social, vallées solo, pass de saison) et modèles fidèles aux planches.
- Plan d'action : 4 agents + l'Art (DEC-071, DEC-088), Play à chaque lot, relecture QA obligatoire de tout ce qui touche l'argent et les achats.

## DEC-119 — Cadeaux des jours 1 et 2 (créateur, 2026-12-10 02:06 heure de Mathis)
- Citation : « Jour 1. B. Jour 2. B. » (réponse aux propositions du Studio ; avant : « il faut que le cadeau du premier jour soit lui aussi vraiment exceptionnel. Moins que celui du jour 2, mais fort »).
- **Jour 1** : le **coffre de glace de Steve**, Épique ou mieux garanti, ouvert avec une mise en scène. Remplace le bonnet de DEC-110 A. Les 20 € de Steve restent versés à la fin de l'accueil (ou à la 2e session).
- **Jour 2** : la **clé de glace de Steve**, un coffre Légendaire ou mieux garanti (chances de `EconomyShop.IceChestOdds` : Légendaire 62 %, Mythique 26 %, Divin 12 %, docs/design/CALENDRIER_CADEAUX.md §3 C).
- Dépend des coffres au lancement (DEC-118, coffres allumés). L'économie vérifie avec `economy_daily_gifts_sim.py` et la règle « pas plus vite » (COFFRES_V7 §3.5) ; la clé de glace du 14e cadeau est à revoir en conséquence.
- Jours 3 à 7 : la proposition du Studio du 2026-12-10 reste à confirmer par le créateur (pas de chien ni de skis au calendrier pour l'instant).

## DEC-120 — Prix des coffres, clé de glace du 14e cadeau, motoneige (créateur, 2026-12-10 03:04 heure de Mathis)
- Citation : « 1. oui 2. on garde la clé 3. 1h mais aussi disponible dans le pack en version divin »
- **Prix des coffres validés** (économie, 2026-12-10, COFFRES_V7 §21) : 0,83 / 2,5 / 7,4 / 20 min de recette de début de palier (pin, alpin, sommet, aurore) ; aujourd'hui inchangés en jeu (500 / 1 500 / 4 500 / 12 000 €).
- **La clé de glace du 14e cadeau est GARDÉE**, en plus des coffres de glace des jours 1 et 2 (DEC-119). Le créateur accepte que la collection avance un peu plus vite (environ 1,7 semaine d'avance en moyenne d'après le simulateur, contre 0,8 sans la clé) : exception assumée à la règle « pas plus vite » (COFFRES_V7 §3.5) ; la Config et le simulateur la reprennent.
- **Motoneige** : débloquée au palier de renommée 3 « Station locale » (environ 1 h de jeu, règle de SnowmobileRules) ; le pack Pionnier donne la motoneige « Pionnier » en **version Divine** (objet de rareté Divine), conduisible tout de suite. Le rendu de l'habillage reste à coder (Lead + Art).

## DEC-121 — Pass VIP au lancement et pack payé deux fois (créateur, 2026-12-10 03:14 heure de Mathis)
- Citation : « oui et oui » (réponse aux 2 recommandations du Studio après la relecture QA de la boutique, docs/reports/qa-boutique-quetes-horsligne-2026-12-10.md, B2 et M2).
- **Pass VIP au lancement** : le titre doré et le tag « VIP » dans le chat. Le belvédère réservé vient dans la première mise à jour : il est retiré de la fiche du pass d'ici là.
- **Pack Pionnier payé deux fois** (cas empêché par le verrou d'achat, gardé par sécurité, car Roblox ne rembourse jamais un produit non accordé) : le 2e reçu est accordé et verse au joueur l'argent du pack (max(500 €, 20 min de base)), avec une anomalie journalisée (`Monetization.DuplicatePackReceipt = "Compensate"`).

## DEC-122 — Flashs lumineux : avertissement au début et réglage (créateur, 2026-12-10 03:21 heure de Mathis)
- Citation : « Non, pour les joueurs sensibles au flash, on devra mettre un avertissement au début et un paramètre associé pour l'enlever. Il est en activé si on ne le désactive pas. »
- L'éclair blanc des grandes raretés (DEC-097 point 6) est **gardé**.
- Un **avertissement « flashs lumineux »** s'affiche au début du jeu, avec un lien vers le réglage.
- Le réglage existant **« Réduire les flashs »** (`Settings.reduceFlashes`) couvre aussi l'éclair des coffres ; par défaut les flashs sont **affichés** (réglage désactivé) tant que le joueur ne le change pas.
- Les durées d'ouverture de DEC-097 restent pour une ouverture seule. **Plusieurs coffres d'un coup : 3 s au plus par ouverture** (créateur, 03:26 : « Oui, effectivement. Il faut que tout cela doit être passable. ») ; toute mise en scène et tout écran de démarrage peuvent être passés.

## DEC-123 — Coffres ouverts dès le lancement, achat compris ; pass ×2 gardé au classement de la richesse (créateur, 2026-12-10 03:50 heure de Mathis)
- Question : allumer au lancement les coffres gagnés (cadeaux DEC-119/120, quêtes) et garder l'achat fermé ? Réponse : « et ouvers le 26 » → **les coffres sont allumés le 26/12, coffres gagnés ET achat de coffres** (`Features.Chests`, `ChestBuy` branché). Remplace, pour les coffres, le classement « juste après » de DEC-118.
- Conditions avant d'ouvrir l'achat (relecture QA du 2026-12-10, `docs/reports/qa-coffres-correctifs-classements-2026-12-10.md`) : `ChestBuy` appelle `CheckPaidChest` (PolicyService) avant le prix et le débit ; la ligne des objets secrets affiche un pourcentage (m-4) ; tests en Play TC-CH-01 à 06.
- Question : le pass ×2 fait monter plus vite au classement de la richesse, on le garde ? Réponse : « oui on garde » → **pas de correction** (m-9 clos).

## DEC-124 — Accueil v1.4 : moins de temps morts, Léa plus tôt ; pas de refonte du début sans accord (créateur, 2026-12-10 09:36 heure de Mathis)
- Léa vers 2:10 (au lieu de 2:30 de DEC-110) : gardé (« oui »).
- Accueil v1.4 appliqué (« oui ») : 4e client à l'ouverture (38 s), un client offert à l'achat de Welcome3, Welcome2 12 € → 17 €, apparence v2 du guichet 20 € → 25 €. Simulation : aucune attente > 15 s avant 3:00, Léa vers 1:57. Détail : `docs/design/ACCUEIL_10_MIN.md` §13-14.
- Règle : « Il faut pas que tu refasses tout le plan du début. Ne corrige pas sans moi ce qui changerait beaucoup les choses. » Petits correctifs seul ; changements notables du début avec son accord.

## DEC-125 — Plan d'ouverture retiré ; petites notifications (créateur, 2026-12-10 11:00 heure de Mathis)
- Citation : « Le court plan du tout début. » La séquence d'ouverture jouée au premier lancement, avant Marcel, est **désactivée par un réglage de Config** (rien n'est supprimé). Le joueur arrive par un fondu sur son avatar tourné vers la 1re plaque, puis Marcel parle comme avant. L'avertissement des flashs (DEC-122) et l'écran « Jouer » restent. **« L'héritage » (vers 9 min, DEC-108/109) reste.** Remplace la partie « plan de 6 s au premier lancement » de DEC-108.
- Citation (même matin) : les messages d'information ne doivent pas « envahir l'écran » ; ils arrivent « comme une petite notification, comme sur un téléphone ». Appliqué (`UI/PhoneNotice`) : bandeau compact en haut à droite, 3-4 s, 2 au plus à la fois. Marcel, la consigne et les trouvailles de Steve (récit) restent dans leur forme ; les trouvailles peuvent passer en notification si le créateur le demande.

## DEC-126 — Prix réalistes ×100, sans centimes ; logos style carnet (créateur, 2026-12-10 12:05 heure de Mathis)
- Citation : « avec x100, c'est très bien. […] peut-être qu'on peut retirer le centime s'il n'est pas très important. Je te laisse trancher. » → **Facteur ×100 sur tous les prix et tous les gains** (`docs/design/PRIX_REALISTES.md`), rythme inchangé (simulateur `economy_price_scale_sim.py`). **Choix du Studio Director : plus de centimes** ; la valeur sauvegardée reste la même, lue désormais en euros entiers (aucune conversion des sauvegardes).
- Skieurs : « avant que ces skieurs soient en groupe, évidemment, ils seront tout seuls. Il faut que cela aille dans le sens du développement du jeu. » → au début, un skieur visible = une personne ; la notion de groupe arrive avec le développement de la station. Proposition détaillée de l'économie à lui montrer avant le code.
- Fêtes « 1er million » / « 1er milliard » au montant affiché : **oui** (elles arrivent plus tôt).
- Logos : tri validé (`docs/reports/icones-planche-2026-12-10.jpg`), tous redessinés dans le style du carnet ; **planche présentée au créateur avant toute publication**. **Obsolète (créateur, 2026-12-11) : cette planche de 97 pictogrammes n'est plus celle du jeu ; ne plus s'en servir comme référence.**
- Complément (créateur, 2026-12-10 12:32 heure de Mathis) : « le séjour d'une semaine à l'arrivée me va. Cela est réaliste et compréhensible. » → chaque client paie son séjour d'une semaine (forfait 500 €, location 300 €, café 200 €), groupes par paliers selon `docs/design/PRIX_REALISTES.md` v2. Familles de skieurs dessinées : plus tard. « La foule » sans chiffre (palier 5+) : explication envoyée, réponse attendue (le nombre de skieurs visibles reste toujours affiché).

## DEC-127 — Vestiges à dégager sur toute la carte (créateur, 2026-12-10 12:38 heure de Mathis)
- Citation : « on peut garder les 10 idées, on les implantera bien plus tard. […] il faudra des récompenses […] significatives. Comme à chaque fois avoir de l'XP et un coffre. »
- Liste gardée (à faire plus tard, pas avant le lancement sans nouvel accord) : télésiège tombé, cabane de caisse effondrée, piquets de slalom cassés, dameuse rouillée à moitié enterrée, tonneaux et caisses de la buvette, canon à neige couché, barrière de file d'attente renversée, skis en bois plantés en croix, affiche « Fermé pour la saison », banc cassé avec le thermos de Steve. Chacun se dégage avec E (comme la clôture), répartis sur toute la carte.
- Récompense de chaque vestige : **XP + un coffre**, montrée clairement pour que le joueur comprenne que dégager rapporte (valeurs à fixer par l'économie ; coffres dépendants du flag Chests).

## DEC-128 — Village agrandi : plan validé (créateur, 2026-12-10 14:46 heure de Mathis)
Plan vu de dessus `docs/reports/plan-village-agrandi-2026-12-10.png` et note `.md` (Grand-Rue pavée, Grande Place, Place Basse, allées, 32 chalets en lotissements 7 à 10, 3 hôtels, 5 quartiers de 8 maisons aux paliers 6 à 10 ; 48 → 120 maisons). Citation : « C'est exactement ce que je voyais. Il faut vraiment utiliser toute la place qu'on a à notre disposition. »
1. **Pavés tout de suite** : Grand-Rue et places pavées dès le début (pas de plaque d'achat) ; les allées se pavent avec leur lotissement.
2. **Les 3 hôtels ont 3 niveaux chacun**, comme l'hôtel de la station.
3. **Les bords de la vallée restent en forêt.**
4. **Même type de plan à faire pour le haut**, autour de l'emplacement du grand chalet, pour le compléter.
Suite : économie (prix et effets des lotissements 7-10 et des hôtels), Lead (relief-4 du bas de la vallée, Config du village, régénération des 10 plans de station), Art (muret, passage à niveau, habillage des hôtels). Régénérer la carte : accordé par cette validation du plan.

## DEC-129 — Haut du grand chalet validé ; ouverture des coffres entièrement dans l'interface (2026-12-10, créateur)
Plan `docs/reports/plan-haut-grand-chalet-2026-12-10.*` :
1. **Replat agrandi : oui** (ailes de 14 m + balcon côté B, dans la même régénération de carte que le bas du village).
2. **Emplacement non choisi du grand chalet : jardin de glace.**
3. **Les petits chalets d'hôtes (mazots) rapportent un revenu d'hôtes.**
Coffres (« case opening ») :
4. **Toute l'ouverture se fait dans l'interface** : plus de coffre posé au sol dans le monde (UI/ChestOpening à revoir).
5. **Priorité : perfectionner l'interface d'ouverture, les effets visuels et sonores, et les images du contenu des coffres.** La carte actuelle (paquet cadeau générique, « Autocollant · Dameuse », bandeau de rareté « Commun ») est refusée : à refaire entièrement, propositions d'idées au créateur d'abord.
6. **L'utilité des coffres sera trouvée plus tard.**

## DEC-130 — Coffres : bande qui défile, coffre de bienvenue, coffres rares en vente (2026-12-10, créateur)
1. **Ouverture = la bande qui défile**, dans l'interface, animation très soignée (« une sorte d'addiction de vouloir ouvrir un coffre »).
2. **Coffre de bienvenue** offert par Marcel vers 8-10 min (au lieu du coffre en pin à 18 min) : le coffre de glace version Épique ou mieux (EconomyShop.IceChestEpicOdds), vraies chances affichées, rien de scripté.
3. **Les coffres les plus rares s'achètent dans la Boutique en argent du jeu**, sous certaines conditions, à des prix extrêmes (le joueur mesure la valeur du coffre de départ) ; atteignables après assez de temps de jeu.
4. **Aussi achetables en Robux** (accord du créateur produit par produit ; PolicyService et chances affichées obligatoires).
5. **Réductions** : par certaines quêtes, et pendant certaines intempéries (soldes de la Boutique, comme les boosts météo).
Suite (après la soirée du 10/12) : économie (prix extrêmes, conditions, réductions, simulation), ui-ux (maquette de la bande avant code), Lead (coffre de bienvenue, Boutique).

## DEC-131 — Objectif de la sortie du 26/12 et boîte à idées (2026-12-10, créateur, chat du projet)
1. **Objectif de la sortie : peaufiner les 6 premières heures de jeu.**
2. **Boîte à idées jusqu'au 26/12** : chaque nouvelle idée y va (avec l'avis du studio, en débat) ; n'entrent dans le jeu avant la sortie que les corrections de vrais problèmes vus par des joueurs. Tri après la sortie, selon les chiffres.
3. **Chalets 2 et 3 : hors du plan du 26/12**, 1re grosse mise à jour (~une semaine après la sortie).
À vérifier avec le créateur : ce qui, des chantiers déjà validés (village agrandi DEC-128, haut du grand chalet DEC-129, coffres DEC-130), reste avant la sortie.

## DEC-132 — Portique de départ des pistes retiré, portique payant abandonné (créateur, 2026-12-10)
Après son test PS5, le créateur retire le **portique de départ en haut des pistes** et **abandonne l'idée du portique payant** (DEC-078 et sa précision : 2e paiement au portique, file à poteaux rouges). Le forfait reste vendu au guichet d'accueil seulement. Plus tard, un portique pourra revenir **seulement pour les courses**, comme ligne de départ. Le panneau de difficulté et l'animation de sa bâche restent ; le son de la bâche est remplacé par un son plus agréable.

## DEC-133 — Ouverture des coffres dans une arène 3D, grotte de glace (créateur, 2026-12-10 soir)
Remplace, pour le lancement, la bande qui défile de DEC-130 (la bande est **gardée en stock**, non supprimée : future interaction possible, ex. petites ouvertures en images dans les chalets).
1. Clic sur un coffre dans la Boutique → transition (écran noir, ligne de lumière) → **arène 3D séparée, cachée hors de la carte**.
2. Arène : **grotte de glace spectaculaire**, très beau jeu de lumières, socle hexagonal lumineux au centre, éléments qui flottent.
3. Le coffre au centre s'ouvre ; les objets apparaissent **en cercle**, chacun sur un petit socle avec la lueur de sa rareté (couleurs de rareté déjà prévues). La roue tourne, ralentit, la caméra zoome sur l'objet gagné, explosion de rayons, puis révélation (objet sur son socle qui brille, rareté, nom, boutons).
4. Coffres de plus en plus beaux : Commun bois, Rare fer, Épique bleu brillant, Légendaire or, Mythique rouge lumineux, Divin blanc arc-en-ciel (lueur encore plus forte).
5. **Durée selon la rareté** : plus c'est rare, plus c'est long (8 s jugé court) ; les animations spéciales des objets spéciaux s'y logent.
6. **Coffre Limited** : même plan, même animation, la glace devient **obsidienne brillante**.
Estimation : 2 à 3 jours de studio, après la version du 10/12. Reste dans le périmètre du 26/12 (remplacement, pas ajout, DEC-131).

## DEC-134 — Coffres aussi achetables en Robux au lancement ; plan complet de la boutique (créateur, 2026-12-11, 01:46 heure de Paris)
- Tranche la contradiction C-1 de la relecture QA du 2026-12-11 (`docs/reports/qa-sensibles-fable-2026-12-11.md`) : **les coffres sont aussi achetables en Robux** au lancement (« Non, avec Robux »). Remplace DEC-097 point 14 et DEC-101 sur ce point ; confirme DEC-130 point 4.
- Obligations Roblox (objets aléatoires payants) : chances par objet affichées avant l'achat, accès selon l'âge et le pays via PolicyService (fermé en cas de doute), déclaration dans le questionnaire de l'expérience (action du créateur). Prix en Robux : à proposer par l'économie, validés par le créateur avant toute création de produit (aucun produit Robux créé sans son accord).
- Demande liée : un **plan complet de la boutique** inspiré des codes des meilleures boutiques Roblox (offre de départ, packs, pass, VIP, mise en avant, prix d'appel, offres limitées, présentation). Plan à revoir avec le créateur ; rien ne change dans le jeu sans son accord.

## DEC-135 — Boutique Robux du lancement : prix, coffres, plafond, pack 7 jours, bonus dans les coffres (créateur, 2026-12-11, 02:16 heure de Paris)
Revue du plan `docs/design/PLAN_BOUTIQUE.md` (§14) avec le créateur.
1. **Prix validés** : pack Pionnier 99 R$, VIP 199, Argent ×2 399, coffre du Sommet 49 (199 les 5), coffre de l'Aurore 129 (499 les 5), clé de glace 249.
2. **Les trois coffres vendus en Robux** (Sommet, Aurore, clé de glace). Le créateur veut **trois coffres bien différents entre eux** (contenu, chances, présentation) ; un coffre acheté en Robux reste identique au même coffre gagné ou acheté en euros (mêmes chances, même garantie, même arène).
3. **Plafond : 5 coffres en Robux par jour dont 2 clés** au lancement. À relever si la boutique rapporte : point à examiner dans les analyses après la sortie (analyste-statistiques, `docs/analytics/`).
4. **Pack Pionnier disponible 7 jours réels** après la première arrivée (au lieu de 24 h).
5. **Option A, élargie** : le créateur revient sur « cosmétique seulement » (audit du 06/12, DEC-009, critère 16 du GDD, ancienne règle de la skill d'économie). **Les coffres payés et gagnés contiennent aussi des bonus**, pas seulement des cosmétiques. Le contenu exact des bonus ajoutés est **proposé par l'économie (simulé) et validé par le créateur avant d'être codé**.
6. Réglés par le studio : les soldes d'intempérie (DEC-130 point 5) restent en euros seulement (remises très courtes en Robux jugées déloyales par Roblox) ; aucun objet n'est vendu en Robux tant qu'il ne peut pas être posé ou équipé.
Textes mis à jour : `.claude/skills/tycoon-economy-balancing/SKILL.md`, `.claude/agents/01-game-economy-designer.md`. Reste à mettre à jour par l'économie : `docs/GDD.md` (critère 16), en-tête de `Config/Monetization.luau` et contrôle R4 de `economy_robux_shop_sim.py`.

## DEC-136 — Niveau 2 au 20 000e client, bonus des coffres, redistribution des compétences (créateur, 2026-12-11, 03:00 heure de Paris)
1. **École et boutiques niveau 2 au 20 000e client** (carte des 6 heures), avec la hausse des suites de l'hôtel niveau 2 de 450 à 540 € la nuit (commit 12c0cd8, simulateurs verts).
2. **Bonus des coffres** (`docs/design/BONUS_COFFRES.md`) : format « 1 objet + 1 bonus » tiré dans une table propre à chaque coffre (Sommet « coup de main », Aurore « chance et ciel », Clé de glace « grand coup »), deux listes affichées avant l'achat, bonus d'argent plafonnés à 6 min de recette en plus par jour (au-delà : éclats). **Pas de ×3 au lancement** (question a). Question c : **le bon de −20 % arrive à la 1re mise à jour** (créateur, 03:19) ; au lancement il reste derrière un drapeau éteint et le Sommet donne une Fête de plus et des éclats à sa place.
3. **SEC-06** : une redistribution gratuite des points de compétence tout de suite, puis une toutes les 20 h réelles (horloge du serveur).

## DEC-137 — Nouveau début : axe droit, arche à une plaque skieurs, village qui pousse, sortie qui peut glisser en janvier (créateur, 2026-12-11, 04:28 heure de Paris)
Validé en bloc (« je valide le tout… je suis tes recommandations ») sur le plan `docs/design/PLAN_NOUVEAU_DEBUT.html` (copie de la page du coordinateur). Points à trancher plus tard notés dans le plan (location de skis, sapin au milieu de l'axe, dameuse).
1. **Axe droit** dans le prolongement de la Grand-Rue : navette (toutes les 45 s), apparition face à l'arche proche, arche, place (sapin + feu), guichet, téléski. Plus aucun petit décor à plaques au début ; boucle à sens unique (~20 s) ; les pas au sol ne mènent qu'à ce qui fait avancer.
2. **Café** à gauche, réparé dans les 2-3 premières minutes ; **buvette** à droite (une plaque). **Cinématique de l'héritage avant 3 min**, qui débloque le téléski ; tuto carte + pas au sol juste après.
3. **Plaque = poser l'objet** ; ensuite flèche verte qui pulse + contour lumineux ouvrent la fiche d'amélioration. Effets « +N skieurs/min » et « +N beauté » à chaque achat.
4. **Une seule plaque skieurs, à l'arche** : 10 niveaux = les 10 plaques « Venir », mêmes prix et gains (l'économie ne bouge pas). L'arche (60 améliorations, 3 lignes de 20) fait pousser rues, allées, places, lampadaires et murets du **grand village de 120 maisons, présent à la sortie** ; lotissements, maisons endormies, hôtels et bâtiments gardent leurs plaques ; 5 quartiers aux paliers 6 à 10.
5. **Scène de croissance de ~2 s** à chaque achat ; **hologramme bleu léger seulement pour le prochain morceau** (exception limitée au refus du 10/12). Le village rapporte argent + beauté. L'arche sert aussi de **« tableau de la station »** (ouverture : ≥ 3 améliorations possibles hors de vue, ~30-45 min, à caler avec la carte des 6 h).
6. **Menu construction** : places conseillées, aimant fort, packs (2-3 styles) débloqués par l'arche puis achetés avec l'argent du jeu ; déplacer et annuler gratuits.
7. **Interface** : Quêtes et Améliorations fusionnées, boutons qui apparaissent un par un, dialogues en bas qui défilent seuls, pastille 1-9 puis 9+, compteur de visiteurs plus gros.
8. **Rythme** : Léa à 10-12 min, ×2 vers 12-15 min, navette toutes les 45 s, un son unique « dring » de caisse, encaissement animé + vibration. Dameuse avec bulles drôles, panneau du haut de piste retiré, PNJ plus riches avec le temps.
9. **La date du 26/12 n'est plus fixe** : la sortie peut glisser en janvier, on vise un début parfait. Rien ne se supprime : on désactive et on garde.

## DEC-138 — Exception de chance pour le coffre Aurore (créateur, 2026-12-11, 04:37 heure de Paris)
Contradiction relevée entre DEC-107 (aucune potion ni boost de chance dans un produit Robux) et DEC-136 point 2 (table de l'aurore : chocolats de chance et aurore boréale, coffre Aurore vendu 129 R$, identique au coffre gagné selon DEC-135 point 2). Le créateur suit la recommandation : **exception pour le coffre Aurore**, qui garde la chance et l'aurore. Conditions : coffre Robux filtré par PolicyService (pays où ce type de coffre est autorisé) et chances affichées qui tiennent compte des effets de chance. DEC-107 reste vrai pour tous les autres produits Robux.

## DEC-139 — L'arche est belle dès le début (créateur, 2026-12-11, 04:44 heure de Paris)
Remplace la partie « abîmée au début » de DEC-137 point 1-4. L'arche d'entrée apparaît **directement belle**, comme la case 9 de la planche 214 (`references_canva/214_arche-10-niveaux.jpg` : charpente bois, toit, piliers en pierre, enseigne sculptée). Ses améliorations l'amènent jusqu'à la case 10 (lumières, guirlandes, sapins décorés, ambiance de nuit). Les 10 niveaux de skieurs (Welcome1 à Welcome10, mêmes prix et gains) ne changent pas : seul l'habillage visuel se répartit entre l'arche 9 et l'arche 10 ; les cases 1 à 8 de la planche 214 servent de réserve d'idées pour les petits ajouts. La planche 213 (arche abîmée) est abandonnée.

## DEC-140 — Pas de fermeture de zone pour l'instant (créateur, 2026-12-11, 04:55 heure de Paris)
Toute la carte reste accessible à pied. On ne pose ni filets, ni falaises, ni neige profonde pour fermer des zones : la planche 223 (`assets/references/canva/223_limites-douces.jpg`) sert seulement de réserve d'idées. La façon de limiter la carte (le joueur s'enfonce dans la neige, mur invisible ou autre chose) sera décidée **en tout dernier**, après le reste ; rien n'est codé d'ici là.
Planches ajoutées le même jour : 224 (navette en 3 tailles qui grandissent avec l'arche : minibus, car, petit train à crémaillère, livrée crème et rouge, sans texte ni marque) et 225 (flèche d'amélioration normale, qui pulse, grise ; pastilles 1, 5, 9+ ; effets « +2 skieurs/min » et « +5 beauté » en style carnet).

## DEC-141 — Plaques : peu à l'écran, deux modèles (créateur, 2026-12-11, 05:06 heure de Paris)
Validé par le créateur.
1. Une plaque au sol sert seulement à débloquer un nouvel endroit (bâtiment, embauche, lotissement, hôtel, maison endormie), jamais un petit décor ni une pastille d'amélioration.
2. Seules les 1 ou 2 prochaines plaques utiles sont visibles ; 1 à 3 plaques autour du joueur au plus.
3. Une plaque achetée disparaît dans des étincelles (planche 229) et le bâtiment apparaît.
4. Ensuite, tout se fait sans plaque : flèche verte au-dessus du bâtiment (fiche d'amélioration), arche pour le village, menu construction pour les packs.
5. **Deux modèles de plaque** : la plaque d'achat actuelle (version palier 3, déjà faite) est **gardée pour les grandes occasions** — grands bâtiments qui rapportent, lotissements, grands éléments ; la plaque simple de la planche 229 (verrou gris, verte achetable, étincelles) sert aux petits déblocages.
Planche 233 (sous-sommet et plateau) : pour la mise à jour « grande montagne », pas pour la sortie.
Complément DEC-141 (05:06) : le grand chalet perd ses plaques par morceau (11 morceaux). À côté du chalet, un seul point « Améliorer » (flèche verte) ouvre un menu d'amélioration du chalet : liste des morceaux, prix, gain ; chaque achat fait apparaître le morceau avec la scène de croissance (planche 227). Même principe pour les chalets 2 et 3. Mêmes identifiants, prix, gains et sauvegarde.

## DEC-142 — Date de sortie : samedi 16 janvier 2027 (créateur, 2026-12-11, 05:09 heure de Paris)
Sortie fixée au **16/01/2027** (chiffrage `docs/design/CHIFFRAGE_NOUVEAU_DEBUT.md`). Le créateur veut qu'on lui **propose de l'avancer** si c'est possible : point d'étape après le test PS5 du 31/12 (avancer au 9/01 si les lots 0 à 11 sont finis et verts).

## DEC-143 — Économie du nouveau début et quartiers (créateur, 2026-12-11, 05:49-05:51 heure de Paris)
Réponses du créateur aux 3 questions de `docs/design/NOUVEAU_DEBUT_ECONOMIE.md` : « Oui, je dis oui aux 3 questions sur les prix du nouveau début. »
1. Buvette (`MulledWineStand`) à **9 000 €** pour un nouveau départ, au lieu de 30 000 €.
2. Prime du café **4 000 → 1 500 €**, et **+2 500 €** au nouvel objectif « Embauche ta 1re employée » (Léa) ; total des primes inchangé.
3. Quartiers de renommée 6 à 10 ouverts aux **niveaux 48, 51, 54, 57 et 60 de l'arche**. Précision : « je veux toujours que chaque quartier amène plus de visiteurs. Il faudra donc activer la courbe de renommée. » Donc +3, +4, +5, +6 et +7 % de visiteurs (DEC-098 option A gardée), et **courbe B allumée à la sortie** (déjà voulu le 11/12, réglages à rediscuter avant). L'Économie doit resimuler ces % avec l'ouverture par l'arche avant tout code.
Imports du 11/12 (05:48, « c'est parfait comme ça » ; « pour les 2 chalets et l'arbre, on importe ça, comme ça ») : arche B, place, navettes, quai, voie, heurtoir, chalets dans l'arbre A et B (18 modèles).

## DEC-144 — Termes de la courbe B (2026-12-11, réponse du créateur)
Source : `docs/design/COURBE_B_TERMES.md`. Réponses de Mathis :
1. **A** : quartiers 6-10 avec leurs % (+3 à +7), renommée recalée ARCHE-R (palier 6 ÷1,12, paliers 7-10 ÷1,25) ; la règle « renommée seule ≥ ×1,4 » est levée au palier 7 (×1,34).
2. Montants écrits en K, puis M, puis Md (milliard), puis Bn, etc.
3. Paliers longs gardés ; un cadeau visible aux paliers 7 à 10 (plus tard, narration et art).
4. Bouton « Tout acheter » sur chaque ligne.
5. Saut du carnet (×4,6 pendant 5 min) gardé, à vérifier en Play.
6. Durée du contenu de lancement (~29 h joueur moyen) : réponse donnée, 1re saison ~2 semaines après la sortie.
7. Plafonds des boosts gardés (≤ ×5 à la fois).
8. Conversion des sauvegardes des testeurs sur le place de test d'abord, le place publié seulement avec l'accord écrit du créateur.

## DEC-145 — La cinématique « L'héritage » part quand le joueur répare le téléski (2026-12-11, créateur)
Le créateur : « je veux que la cinématique se déclenche lorsqu'on appuie sur R2 pour réparer le téléski ». Remplace le déclencheur du lot 4 (2e client encaissé après le café, garde-fou 2:10, secours 90 s) : nouveau début seulement (Features.NewStart). La réparation jouée existante (HeritageBoltController, maintien R2 / F / souris / tactile, intention HeritageBolt) est le déclencheur ; elle est proposée après le café (le guide y mène) ; le téléski de Steve est accordé à la fin de la cinématique. L'ancien déclencheur est désactivé et gardé.

## DEC-146 — Calendrier des cadeaux : version A (2026-12-11, créateur)
`docs/design/CALENDRIER_SEMAINES.md` v2.0, variante **A** : plus d'argent, de boosts et de coffres (≈ ×2,3 la recette donnée par 30 cadeaux), semaines 1 et 2 écrites puis semaines générées (boost ×3 au jour 4). Toutes les contraintes tiennent (aucun palier sauté, ≤ 25 % de palier par cadeau, 1re semaine < 60 % du pack Pionnier, plafonds des boosts, collection ≤ +2,5 semaines). Conséquence acceptée : le joueur moyen finit le contenu du lancement environ 4 h plus tôt. Objets exclusifs en option aux cadeaux 7 et 14 : non tranché (rien de branché pour eux).

## DEC-147 — Calendrier v3 validé, chien Mythique, atelier des skins avec fusion (2026-12-11, créateur)
`docs/design/CALENDRIER_SEMAINES.md` v3.0 validée (argent, boosts et coffres de la variante A + cosmétiques de Steve qui montent en rareté : skis Rare J4 → Épique J5 → Légendaire J6 → Mythique J7 → Divin J14 ; cabine-œuf J8 ; traînée de poudreuse Épique J9 → Légendaire J11 → Mythique J13 → Divin J14), **sauf le chien de Steve au J14 : Mythique** (pas Divin). Famille « Héritage de Steve » : calendrier seulement, jamais vendue ni en coffre. **Atelier des skins** à une mise à jour : skins de rareté sur les cosmétiques possédés (jamais bâtiments ni objets de station) ; **fusion** : plusieurs skins d'une même rareté se fusionnent pour passer à la rareté supérieure. Prix et règles de fusion à proposer au simulateur avant décision.

## DEC-148 — Suite de l'audit « revenir, acheter » : pass de saison, A1-A8, coffres nommés par rareté (2026-12-11, créateur)
Source : `docs/reports/audit-revenir-acheter-2026-12-11.md`.
1. **Cadeaux quotidiens : gratuits, sans piste payante.** Le calendrier v3 (DEC-147) reste tel quel ; l'idée d'un calendrier doré est abandonnée.
2. **Pass de saison à 299 R$**, lié à la progression en jouant (« XP » de saison), avec piste gratuite alléchante et piste dorée qui donne clairement envie : **cosmétiques exclusifs au pass** + **coffres Épique minimum, dont un coffre de l'aurore**. Choix du créateur contre l'avis de l'audit (qui déconseillait les coffres) : les coffres payants du pass suivent donc la règle des objets aléatoires payants (PolicyService, chances affichées). Jamais d'objet de Steve (DEC-147), jamais de boost ×3+ (DEC-093). Lancement avec la saison 1 (1re mise à jour). Contenu et valeur à passer au simulateur.
3. **Oui à A1-A8 avant la sortie** : notifications, inviter un ami + bonus à deux, caisse hors ligne visible, rendez-vous du samedi, VIP plus fourni (traînée dorée, habillage « Nuit d'or »), classement de la semaine, cadeau du groupe Roblox, mesures (événements + Experiments). Bonus à deux : **un coffre par jour pour les deux joueurs** (créateur, 09:12 UTC).
4. **Coffres nommés selon leur rareté** pour que ce soit parlant pour les joueurs (correspondance proposée par l'économie, identifiants de sauvegarde inchangés).

## DEC-149 — Effets visuels croissants par rareté, couleurs animées en haut de gamme (2026-12-11, créateur)
Sur les objets de Steve : « il leur manque beaucoup de peps ». Échelle validée (« Oui, complètement. On fait ça. ») : **Rare** = léger éclat ; **Épique** = lueur qui pulse ; **Légendaire** = étincelles dorées ; **Mythique** = braises + traînée ; **Divin** = couleur qui change et bouge sans arrêt, aurore qui coule sur l'objet. Remplace la règle « aucune particule de Commun à Épique » (Art Bible §47.3). Doit rester fluide sur PS5 (budget de particules par objet, réglage « réduire les mouvements » respecté). S'applique aux skins de Steve puis à toute la collection. Cabine-œuf : souvenir posé au jour 8, puis habillage des télécabines à la mise à jour des télécabines (proposition faite au créateur, en attente).

## DEC-150 — Direction artistique des raretés : skins « waouh », bâtiments et monuments cohérents (2026-12-11, créateur)
1. **Skins** (objets portés, glisses, traînées, compagnons, habillages) : direction « waouh » — lueur, effets, couleur qui bouge (échelle DEC-149). Aux mises à jour : **plusieurs skins par rareté** (Légendaire, Mythique, Divin, Limited…).
2. **Bâtiments, monuments, décors posés** : ils gardent leur place et leur cohérence dans le décor ; **plus la rareté est haute, plus ils sont luxueux** (matières, finitions). **Au-dessus de Légendaire**, ils ont en plus des lueurs et des effets propres à leur rareté, mais **jamais un skin complet recoloré**.
3. Cabine-œuf de Steve : élément de décor (jour 8), puis habillage des télécabines à leur mise à jour ; jamais sur un télésiège (confirmé).
4. Espace d'exposition des objets gagnés (créateur, 09:30 UTC) : **galerie des trouvailles à la sortie** (socles, objets en vraie taille avec les effets de leur rareté, 6 socles au départ puis davantage en avançant, visitable) ; **salle des trophées du grand chalet gardée** pour une mise à jour ; vitrine par bâtiment non retenue.

## DEC-151 — Collection V8 : premiers arbitrages du créateur (2026-12-11)
Sur `docs/design/COLLECTION_V8_PROPOSITION.md` :
1. **Retraits validés** et **découpage en 2 lots validé** : Communs, Rares et effets de rareté à la sortie ; Épiques, Légendaires et Divins retravaillés à la mise à jour.
2. **Règle de l'objet rare** : un objet rare doit **faire quelque chose** (interaction quand on s'approche, animation, effets), comme la fontaine gelée qui dégèle quand on approche.
3. **Tyrolienne des sommets, fontaine gelée, tour de glace à toboggan** : très bonnes idées, **réservées aux mises à jour** ; on tranchera ensemble ce qui sort au lancement.
4. **Snowkite gardé** (09:46 UTC) : glisse Épique. Question du créateur : existe-t-il en plusieurs raretés ? Proposition en attente : version Épique dans les coffres, puis skins d'aile Légendaire, Mythique et Divin par l'atelier des skins (fusion, DEC-147) ou des coffres de mise à jour.
5. **Bouée des neiges remplacée** par l'idée du créateur : **bulle de neige, Légendaire**. On entre dedans avec une animation ; sur une pente, elle roule et **accélère de plus en plus**.
6. **Boule de neige géante** : ce n'est plus un objet de coffre, mais un **easter egg d'une mise à jour** (une boule posée sur la carte qu'on fait rouler pour la faire grossir).
7. **Oui** : ange de neige, glissade à plat ventre, fort de neige.
8. **Thèmes des 8 Divins validés** (09:45 UTC) : loup de glace, motoneige Feu bleu, Aiguille de cristal (monument, renommée le 2026-12-11 à la demande du créateur, id `AuroraSpire` inchangé), baguette des constellations, lance-comètes, aurore boréale, cadre Soleil de minuit, planche Orage de neige ; signature commune : la couleur qui bouge. Snowkite : en attente.

## DEC-152 — Rien d'incomplet dans les coffres à la sortie (2026-12-11, créateur)
« Imaginons un joueur débloque un divin le premier jour et cet objet n'a pas d'animation d'effet voulu. Ça serait ridicule. » Règle : **tout objet qu'on peut obtenir à la sortie est complet** (modèle 3D visible en jeu, effets de sa rareté DEC-149, son propre, animation, capacité spéciale qui fonctionne). Un objet incomplet n'est pas dans les tirages ; il arrive à une mise à jour. Choix entre « tout finir avec un décalage de la sortie » et « collection plus petite mais 100 % complète dans chaque rareté » : proposé au créateur, en attente.

## DEC-153 — Collection de lancement plus petite mais 100 % finie (2026-12-11, créateur)
Option 2 choisie : « Il faudra faire une collection 100 % finie. Même si on retire des objets. » Sortie maintenue au **16/01/2027**. Liste de départ : environ 47 objets (12 Communs, 10 Rares, 10 Épiques, 7 Légendaires, 5 Mythiques, 3 Divins : aurore boréale, loup de glace, motoneige « Feu bleu »), plus le chien de Steve au calendrier. Le créateur peut changer des objets. Tous les autres objets sortent des tirages (gardés, marqués « à venir ») et arrivent avec la mise à jour « trésors ». Chances par rareté inchangées ; rythme de collection (DEC-120) à revérifier par simulation. Applique DEC-152.

## DEC-154 — Objets phares en plusieurs raretés dans les coffres (2026-12-11, créateur)
« Oui, évidemment. C'est même essentiel. » Certains objets phares existent directement en plusieurs raretés dans les coffres (modèle commun + skin et effets de rareté selon les planches de référence), comme les skis de Steve. **Lance-boules** : objet préféré du créateur ; il le veut en plusieurs raretés, avec des effets à chaque tir, bien visible en main, et une **vue à la première personne** pour viser avec ce genre d'objet. **Familles validées (09:55 UTC)** : lance-boules (pin Épique, doré Légendaire, braise Mythique, lance-comètes Divin), motoneige (flammes Épique, chromée Légendaire, Feu bleu Divin), luge (bois Rare, dorée Légendaire, braise Mythique, aurore Divin). **4 familles faciles validées (09:56 UTC)** : traînée de flocons (Rare→Divin), aura de givre (Rare→Divin), skis en bois (Rare→Divin), snowboard (Épique→Divin). Compagnons déclinés à la mise à jour ; monuments jamais recolorés. Toujours soumis à DEC-152 (seulement des versions 100 % finies).

## DEC-155 — Premier cadeau au moment du besoin, boutique ensuite, Marcel Légendaire (2026-12-11, créateur)
1. Le **tout premier coffre ouvert est celui de Marcel** (vers 10 min), passé en **coffre Légendaire** (Légendaire ou mieux). Simulation d'économie en cours avant application.
2. Le **1er cadeau du jour n'a plus de coffre**. Il garde le **×2 d'argent** (Fête 5 min). **Lagopède offert** directement (validé 10:08 UTC), sans tirage, il suit le joueur tout de suite.
3. Le **menu des cadeaux s'ouvre au moment où le joueur sent que l'argent ne monte pas si vite**, pas à heure fixe.
4. **Le bouton de la boutique n'apparaît qu'après** ce premier cadeau. Les boutons d'inventaire se dévoilent au fur et à mesure qu'ils deviennent utiles : « Il ne faut pas tout cacher, mais il faut garder l'essentiel. »
Moment proposé : en attente de validation.

## DEC-156 — Liste de lancement et aides au début (2026-12-11, créateur, 10:26 UTC)
1. **Liste de lancement de 65 objets validée** (`docs/design/COLLECTION_LANCEMENT.md`) ; **6 objets passent à la mise à jour « trésors »** : train de luges, grappin, traîneau à chiens, montgolfière, parapente, longue-vue. Entrent : luge Épique, motoneige de braise, impact avalanche.
2. **Aides validées, mais seulement si le joueur reste bloqué** (`docs/ui/PARCOURS_5_PROFILS_15MIN.md`). Un plan de présentation des aides est à préparer avec le créateur avant de coder.
3. **Validés** : premiers coffres sans doublon ; retrait des 2 000 € de Steve du 1er cadeau ; le ×2 arrive au moment du besoin (DEC-155), pas à l'achat du carnet.
4. **3 Limited à la sortie, chances doublées validés** (10:27 UTC) : comète de glace, planche étoile filante (vol plané 8 s), ciel étoilé ; `ChestLimitedOneIn` divisé par 2 (ex. coffre Épique 1 sur 6 000). Obtention animée DEC-116.
5. **Petit guide obligatoire** (10:30 UTC) : à la 1re ouverture de chaque menu ou onglet et pour chaque principe clé du début, écran grisé avec projecteur sur la cible et une phrase courte ; le joueur appuie sur **Croix** pour passer. Jamais deux de suite, jamais pendant la réparation ou la cinématique. Joueur absent (manette inactive > 60 s) : rien n'est montré.

## DEC-157 — Plan des aides validé ; oiseau guide retiré du début ; sons à refaire (2026-12-11, créateur, 10:33 UTC)
1. **Plan des aides validé** (`docs/ui/PLAN_AIDES_JOUEUR_BLOQUE.md`) : 3 niveaux (monde → Marcel → manette) ; **manette dessinée dans le style du carnet de Steve**, « agréable à voir et compréhensible très rapidement » ; délais de 6 à 20 s ; petits guides de découverte **pour tout le monde** ; réglage « Aides : Auto / Toujours / Jamais ». Paramètres sans guide (proposition, pas d'objection).
2. **L'oiseau guide du début** (chocard `MET_Animal_Chough`, appelé « l'aigle » par le créateur) **ne sert à rien** puisque les pas guident déjà : il est **retiré du début** (désactivé, code gardé) et réservé à un moment où il sera vraiment utile (proposition : guide facultatif vers les trouvailles et secrets de Steve, après le carnet).
3. **Sons à refaire** : le son de l'oiseau (froissement d'ailes `Tick`) ne va pas ; le son de la bâche du poteau en haut des pistes ne va pas non plus. La bâche avait été changée le 2026-12-10 (pelle à neige → grelots du cadeau `Gift`, commit 968f0d25) : le créateur a demandé une correction ; un vrai son propre est à faire.
4. **Validé** (10:35 UTC) : l'oiseau revient **après le carnet** comme guide **facultatif** vers les trouvailles et secrets de Steve ; nouveaux sons de la bâche (toile qui glisse + « pouf » dans la neige) et de l'oiseau (battement d'ailes + petit cri) ; **chantier « sons » lancé**.
5. **Révision** (10:39 UTC, créateur, après l'autocritique du coordinateur) : l'oiseau vers les secrets passe en **mise à jour** (bonus) ; il est seulement retiré du début pour la sortie. **Ordre de travail** : d'abord une **file d'attente unique** pour tous les messages du début (aides, guides, carrousel, bulles de Marcel, cadeau ×2, coffre) et la **sauvegarde des guides déjà vus** ; puis test avec 2 ou 3 personnes qui ne connaissent pas le jeu ; puis retrait de ce qui gêne. À surveiller : écran grisé bloqué ou mal placé (téléphone, PC), touches de la manette dessinée selon l'appareil, guide des Améliorations qui ne s'est pas déclenché. En attente du créateur : nombre de niveaux d'aide (3 ou moins), bouton « Passer » à la place du réglage, réduction des 11 guides obligatoires.
6. **Aides réduites à 2 niveaux** (10:41 UTC, créateur) : (a) une **lueur** sur l'objet à améliorer ou sur la prochaine étape de la liste pour avancer ; (b) la **manette dessinée** (style carnet), **seulement quand le joueur doit appuyer sur une touche**. Marcel n'est plus un niveau d'aide (il garde ses moments à lui). Remplace le point 1 « 3 niveaux ». En attente : bouton « Passer » à la place du réglage Auto/Toujours/Jamais ; réduction des 11 guides obligatoires.
7. **Guides validés** (10:45 UTC, créateur) : réglage Auto/Toujours/Jamais **gardé**. **6 guides obligatoires** : 1re plaque, 1er client à faire payer, 1er achat avec l'argent des clients, coffre de Marcel, Construire (carnet), arbre des Améliorations. **Guides seulement si bloqué**, avec leur signal : Collection (objet gagné et Collection pas ouverte en 3 min, ou il la cherche dans d'autres menus) ; Carte (allers-retours ou caméra qui tourne > 20 s, objectif loin et hors de vue) ; Quêtes (mission terminée non réclamée 2 min, ou aucune action utile 20 s) ; Boutique (aucun guide forcé, lueur dorée sur le bouton après le 1er cadeau) ; client qui part (2 départs en 2 min faute d'encaisser) ; autres onglets (ouvert puis refermé en < 3 s deux fois, ou 15 s dessus sans rien toucher). Rien si le joueur explore, est absent (> 60 s sans entrée) ou pendant réparation/cinématique.

## DEC-158 — Début espacé, « juste milieu » (2026-12-11, créateur, 10:48 UTC)
Validé : les 5 changements de la carte (`docs/design/CARTE_15_MIN_NOUVEAUTES.md`, reportés sur le nouveau début par `docs/ui/PARCOURS_5_PROFILS_15MIN.md`), **une seule nouveauté par minute au plus**, **60 à 90 s de calme** après la cinématique, le coffre et le carnet, **moins de petits décors au début**, **boutons révélés au fil du besoin**. Condition du créateur : « il ne faut pas que ça change tout ni que ça soit trop lent ». Donc : **l'argent, les prix et le rythme des achats ne changent pas** ; seules les apparitions des nouveautés sont décalées. Garde-fou : le joueur rapide n'atteint pas le télésiège plus d'**1 min** plus tard qu'aujourd'hui ; sinon, les pauses sont raccourcies (60 s au lieu de 90). Mis en œuvre par la **file d'attente unique** des nouveautés (DEC-157 point 5).
- Motoneige Épique (`SnowmobFlames`, laque violette) : **flammes violettes** (créateur, 10:49 UTC), à appliquer quand le Lead branche les textures de rareté.
- **Déroulé des 5 premières minutes du nouveau début validé** (créateur, 10:55 UTC) : arrivée face à l'arche, piste ouverte (0:07), plaque de l'arche et 1re navette (0:13), guichet (0:20-0:55), café (0:57), guichet (1:07), R2 sur le téléski (1:20), cinématique (1:21-2:08), une minute de calme avec la location vers 2:30, puis vers 3:00 la 1re quête, la clé et les secrets de Steve, la flèche verte de l'arche. **Au plus une nouveauté par minute** confirmé.

## DEC-159 — Sons : bibliothèque Roblox d'abord (2026-12-11, créateur, 10:58 UTC)
Écoute des 10 sons de synthèse : **bâche OK** ; **chocard : cri 2 gardé**, envol et pose refusés (« bruits de tambour ») ; **révélations de coffre (commun, épique, divin) refusées**. Méthode retenue : les moments forts et la collection prennent d'abord des sons de la **bibliothèque audio officielle de Roblox** (ProSoundEffects, APM Music : gratuits, sous licence Roblox ; jamais un son mis en ligne par un joueur) ; la synthèse maison reste pour les petits bruits simples. Le créateur écoute 2 ou 3 choix par son avant tout branchement.
- 11:01 UTC : 1re sélection de la bibliothèque Roblox refusée (« pas bon du tout ») ; seuls les petits battements d'ailes (`9113444792`, ProSoundEffects) gardés provisoirement pour l'envol du chocard. Plus aucune proposition au hasard : le créateur donne d'abord une référence de style (son d'ouverture de coffre qu'il aime) ; rien n'est copié.
- 11:03 UTC : sources validées par le créateur : banques libres de droits (Kenney CC0, Freesound CC0 seulement, Pixabay, fichiers Sonniss isolés), licence vérifiée et notée dans `assets/audio/candidats/CREDITS.md`, jamais ElevenLabs ni générateur IA. **Les sons des menus et de l'interface sont gardés** (ils lui conviennent). Le créateur choisit lui-même, sur 2 ou 3 propositions, les sons importants : coffres et révélations, encaissement, navette, objets de la collection, grands moments.
- 11:11 UTC : **pas de chorale pour le Divin**. Règle principale : chaque son est propre et a un vrai rapport avec ce qu'on voit (hiver, glace, ski, l'objet montré), rien de hors sujet. Durée d'une révélation : environ 1 s au Commun, 4 à 5 s au plus au Divin, toujours passable. Guide sons et VFX du coordinateur : https://claude.ai/artifact/CFtbfRhYt3Qu2ZbZiygS4i (à vérifier avant les vibrations : HapticService remplacé par HapticEffect ?).

## DEC-160 — Ouverture des coffres : animation complète, durées, bouton Passer (2026-12-11, créateur, 11:14-11:16 UTC)
1. On garde l'animation prévue (DEC-133, vidéo de référence du créateur) : le coffre s'ouvre, les objets sortent et tournent autour, puis un objet est choisi ; avec nos objets, rien de copié.
2. **Même début pour toutes les raretés** ; la couleur change au milieu (le coffre n'annonce plus la rareté avant la roue : `ChestLookFrom` à revoir).
3. 3 s est trop court pour cette animation. **Durées validées jusqu'à la révélation** (créateur, 11:19 UTC) : Commun 5,5 s ; Rare 6,5 s ; Épique 7,5 s ; Légendaire 9 s ; Mythique 11 s ; Divin 13 s ; Limited 15 s.
4. **Bouton « Passer » (Croix)** : saute le tourbillon et mène directement à l'objet obtenu ; ouverture plus rapide quand on enchaîne plusieurs coffres (`FastMaxSeconds`).
- 11:31 UTC : 2e sélection (banques CC0) jugée « très médiocre ». Gardés **à la limite** : `revelation_epique_A_montee_verre` et `navette_A_diesel_pschit` (assets/audio/candidats). Tout le reste rejeté. Plus aucune proposition de son tant que le créateur n'a pas donné de références (le coordinateur change de méthode avec lui).
- 11:33 UTC : seule `navette_A_diesel_pschit` est gardée (Épique A abandonnée). **Nouvelle méthode** : le créateur choisit lui-même ses sons sur Pixabay (liens de recherche fournis par le coordinateur) et envoie ses liens ; le studio vérifie la licence, découpe, règle le volume et branche.
5. **Storyboard validé** (créateur, 11:51 UTC, `docs/ui/STORYBOARD_COFFRE.md`) : l'**escalier des couleurs** plaît ; **Passer = Rond** dans l'arène du coffre (remplace « Croix » du point 4 ; les guides se passent toujours avec Croix, DEC-157) ; **plusieurs coffres** : un nouveau coffre redescend à la place de l'ancien, s'ouvre et la roue repart (dans la grotte) ; séquences spéciales par haute rareté validées (braise Mythique, aurore Divin, éclipse Limited, à scénariser). Sons : calage sur les repères mesurés des sons choisis (`assets/audio/choisis/CREDITS.md`) dès que le créateur valide leurs usages.
6. **Peau du coffre** (créateur, 2026-12-11 12:52 UTC) : les 7 coffres générés par le créateur (Tripo3D, un par rareté) sont la peau du coffre **acheté** ; le coffre garde sa peau pendant toute l'ouverture, seule la lumière (escalier des couleurs) monte jusqu'à la rareté gagnée. Import après découpe du couvercle, allègement et vérification de la licence commerciale.

## DEC-161 — Sortie allégée : moins de systèmes, plus de finition (2026-12-11, créateur, 13:25 UTC)
Objectif de qualité fixé par le créateur : **8/10 à la sortie** face aux tycoons Roblox (évaluation du jour : 6/10 ; leviers : animations, effets, sons, ouverture de coffre, 3D moins cubique, 5 premières minutes). Coupes validées, **rien n'est supprimé** (désactivé à la sortie, gardé pour les mises à jour) :
1. Collection de lancement : 65 → **environ 40 objets**, les mieux finis ; on pourra en rajouter.
2. Les **3 Limited** : plus tard, en événement.
3. **Boutique : 6 à 8 produits** (Pionnier, VIP, ×2, un pack de coffres, clé de glace ; un seul des coffres Sommet/Aurore).
4. **Pass de saison** décalé à la 1re saison (~2 semaines après la sortie).
5. **Gardés** : cadeau du jour (au moins le calendrier des 7 premiers jours), notifications, inviter un ami. Classement de la semaine, rendez-vous du samedi, cadeau de groupe : après la sortie.
6. Familles en plusieurs raretés : seule celle du **lance-boules** est complète à la sortie (motoneige, luge… en mise à jour).
Le temps libéré va aux animations, effets et sons.

### DEC-161 (suite) : les 4 questions tranchées (2026-12-11, 13:47 UTC, « Oui à tout, ça me va. »)
1. Les 6 objets déjà modélisés (cloche, lanterne céleste, torche, boussole, baguette d'aurore, parasol) entrent dans la liste : 40 objets.
2. Coffre vendu en Robux : le Coffre du sommet (49 R$, lot de 5 à 199 R$). L'aurore reste gagnable en jeu.
3. Le système qui pose les objets de décor (`Features.StationModels`) est allumé pour la sortie, après un test en Play.
4. Le bonus « jouer à deux » est gardé avec « inviter un ami ».
Détail : `docs/design/SORTIE_ALLEGEE.md`.
- Exception du créateur (2026-12-11, 13:47 UTC) : la motoneige sort au lancement avec 3 habillages (SnowmobFlames Épique, SnowmobChrome Légendaire, SnowmobileAurora Divin) : 43 objets. SnowmobEmber reste en mise à jour. Garde DEC-120 reformulée : au plus 10 % des réguliers ont fini la liste avant la 1re mise à jour (semaine 12 au plus tard).

## DEC-162 — Retours du test PS5 des cousins (2026-12-12, décisions du créateur)
Test du nouveau début par 2 joueurs (l'un à l'aise, l'autre en difficulté) : jeu jugé lent, ils ne savaient ni quoi faire ni où aller, et n'ont pas vu les menus.
- **Correctifs directs** (bugs clairs) : pas bleus continus et fluides ; un seul cadre Acheter/Améliorer à la fois ; panneaux des plaques ~30 % plus petits ; écran grisé de présentation pour chaque bouton révélé ; passants qui contournent le grand sapin ; cinématique « L'héritage » : poteaux visibles, Steve assis sur le banc.
- **Argent du début** : ×2 (« 2 fois plus de visiteurs »), en gardant le rythme des achats ; revoir le prix de départ de certains bâtiments, dont le café. Valeurs fixées par l'agent économie et vérifiées par les simulateurs.
- **Gains par minute** affichés en grand sous l'argent, avec un petit effet satisfaisant quand le compteur augmente.
- **Village** : finir d'abord ce qui était prévu, puis trancher.
- **Coffre** : ouverture encore trop courte ; les effets ressemblent à de simples lumières, pas à de vraies lueurs ou auras. Objet invisible : normal pour l'instant. Plus tard : envoyer au créateur une vidéo de l'animation actuelle avec des solutions pour la luminosité.

## DEC-163 — Audit des débuts de 20 jeux Roblox : décisions du créateur (2026-12-12, 6 h 44)
Suite à l'audit (artifact « Audit des débuts de 20 jeux Roblox ») :
1. **Buvette à 11 500 €, placée plus tôt (vers 5:54, après le comptoir du café)** : OUI (remplace le prix de DEC-143 point 1).
2. **Afficher l'argent par seconde là où il le faut** : « +X €/s · prix » sur les plaques avant l'achat, et le compteur sous l'argent en €/s (remplace « skieurs/min » sur les plaques et les « €/min » de DEC-162).
3. **L'argent rentre tout seul dès la 1re plaque, servir au guichet devient un bonus** : OUI. Petit revenu automatique (ordre de grandeur 30-40 % de la recette), le service à la main rapporte le reste, Léa fait passer à 100 %. Simulateur obligatoire avant intégration.
4. **Cinématique « L'héritage »** : on GARDE la version complète, pas de version courte.
Objectif : intégré et vérifié pour la version de test du soir (22 h).

## DEC-164 — Léa plus tôt, menu Améliorations à l'embauche (2026-12-12, 10 h 14)
Demande du créateur : Léa « un tout petit peu plus tôt », juste milieu entre ~2:30 et ~10 min ; à son déblocage, montrer le menu Améliorations.
- Léa (HireTickets) : 11 500 € → 7 000 €, placée après CafeCounter et Welcome8, avant la buvette. Simulateur (62 contrôles) : 5:55 (sert tout), 7:56 (la moitié), 13:09 (ne sert jamais). Remplace « Léa 10-12 min » (DEC-137 point 8).
- Conséquences : buvette ~6:54 (au lieu de ~6:03), Location niv. 2 9 500 €, 2e guichet 13 000 €, carnet -20 s.
- À l'embauche : ouverture du menu Améliorations avec son guide.
- Pas de vitesse de marche en plus ; resserrer la place (option B) sera décidé après le test du 12/12 au soir.

## DEC-165 — Test PS5 du créateur, midi (2026-12-12)
- Verdict : « on tient vraiment le bon fil ». L'écran de chargement avec astuces est parfait : on n'y touche plus.
- Une seule unité visible : €/s. Le nombre de skieurs se lit dans Ma station. Au retour, la station est déjà peuplée, sans argent crédité.
- Pas guides : tout droit vers la prochaine action utile (plaque payable, ou guichet si un client attend). Cela **remplace le tour de la place de DEC-137 pour les pas**. L'effet qui suit les mouvements est gardé.
- Encaissement dans une zone invisible élargie autour de la caisse (8,5 studs, serveur 5 m).
- Écran allégé : une seule bulle de PNJ à la fois ; flèches, panneaux et invites d'amélioration visibles seulement de près.
- Validé pour demain : 1re amélioration du téléski en plaque vers 2-3 min, puis « Améliorer » en s'approchant de chaque bâtiment, et le bouton du bas retiré ; navette avec de vrais personnages R15, fausse route devant l'arche retirée.
- Cadeau du jour : le médaillon Boutique s'affiche dès que le 1er cadeau est prêt, pour pouvoir rouvrir la fenêtre (modifie DEC-156 point 5, « cachée jusqu'au 1er cadeau ouvert »).
- À discuter : €/s qui grimpe beaucoup plus fort (simulation d'abord), plan de « Construire », temps mort vers 11 min.

## DEC-166 — Courbe A, téléski, menu Améliorer (2026-12-12, 13 h 27)
- **Courbe A** (DEC-093, « l'argent qui accélère ») validée : branchement demain par le Lead, avec relecture par un 2e agent. Les 12 premières minutes ne changent pas.
- **2e guichet après le carnet**, pour supprimer le temps mort vers 11 min.
- **Téléski** : une seule plaque au sol, `TBar1`, payable vers 2 min 40. Location 4 750 €, 2e guichet 14 500 € (remplace les 13 000 € de DEC-164). Ensuite, plus aucune plaque autour du téléski : on améliore par le menu Améliorer, à sa guise.
- **Menu Améliorer de chaque objet**, sur tous les bâtiments : on voit les 3 prochaines améliorations, puis une carte verrouillée « ? ». Chaque achat révèle la suivante avec une petite animation. La fin de partie sera revue plus tard ; priorité aux 15 premières minutes.
- **Choix des couleurs des bâtiments** : désactivé sur tous les bâtiments. Le code est gardé, rien n'est supprimé.

## DEC-167 — Moments à filmer avant 10 min (2026-12-12, 13 h 59)
- **Pourboire à paliers** (remplace le simple ×5) : le plus souvent ×5, parfois ×25, très rarement ×120. L'effet grandit à chaque palier : pluie de billets, ralenti, son unique. C'est le 1er gros chiffre filmable, visé dès 2-3 min. Les fréquences sont simulées avant de coder, en vérifiant aussi les temps de remboursement.
- **Car doré** : de temps en temps, une navette dorée arrive et tous ses passagers paient ×10, bien visible sur la place.
- **Cap des 100 skieurs** : validé, en plus fort qu'annoncé.
- **Client pressé** : à détailler avec le créateur avant de coder.
- **Chamois qui coupe la file, chute comique** : en bonus, pas prioritaires.
- **Roue de multiplicateurs** : abandonnée (nouveau système, et hasard payant possible).

## DEC-168 — Courbe A' et remboursement plus court (2026-12-12, 14 h 10)
- **A'** est retenue à la place de A. Elle est identique à A jusqu'à 30 min. Ensuite, le palier 3 arrive vers 43 min avec un saut ×2 (`COURBE_EUROS_PAR_SECONDE.md` §5). Branchement demain, avec relecture et une passe `economy_curve_b_sim --write`.
- **Remboursement :** il faut nettement baisser le temps de remboursement de chaque achat, pour se rapprocher d'environ 2 min (repère DEC-163). La piste des bonus ×2 tous les 10 niveaux de chaque ligne est d'abord simulée.
- **Exception :** les gros achats de fin de partie (grand chalet, chalets et hôtels 2 et 3) gardent une attente un peu plus longue.
- **Carnet à 9 min 38 :** en attente de validation par le créateur.

## DEC-169 — Achats qui multiplient la recette, avec A' (2026-12-12, 17 h 28)
Constat du test d'environ 1 h avec des amis : les €/s plafonnent vers 6 000 €/s, car la station est pleine à 80 skieurs simulés. Les petits achats ne se sentent pas.
- **Direction validée par le créateur :** **chaque achat multiplie la recette** (cible indicative : « +10 % €/s » affiché sur la plaque). Les paliers de renommée de A' (DEC-168) donnent les gros sauts par-dessus. Les prix montent aussi de façon exponentielle, pour garder au moins 27 h de contenu et la limite 2^53.
- **Tout est coordonné :** le joueur doit *sentir* que tout augmente. Les améliorations « plus de skieurs » ne doivent plus être inutiles une fois la station pleine.
- **Étapes :**
  1. Simulation complète (13/12 au matin).
  2. Branchement : prix B, niveaux sans fin, affichage « +x % » ; relecture par un 2e agent.
  3. Migration des sauvegardes, avec l'accord du créateur à ce moment-là, puis test complet par ses amis.
- Le ×2 de ce soir (SpendFactor) repassera à 1 une fois ce système branché.

## DEC-170 — Car doré, ×120 garanti, coffres en priorité (2026-12-12, 17 h 51)
Décisions du créateur après le test des amis :
1. **Car doré :** le 1er arrive juste après le carnet, comme une récompense. Remplace « vers 9:30 » de DEC-167.
2. **Moment à filmer :** un pourboire « ×120 » garanti une fois vers 5-8 min. Le montant reste petit, mais l'effet à l'écran est énorme.
3. **Coffres :** priorité juste après l'économie (DEC-169). Ils sont le cœur de l'amusement : les testeurs étaient « hype », mais avaient parfois l'impression d'avoir fait le tour. Il faut une animation d'ouverture plus spectaculaire, l'envie de viser une meilleure rareté, et vérifier que le coffre de Marcel (EarlyMomentService, vers 10 min) arrive bien à chaque nouveau joueur. Les amis ne semblent pas l'avoir eu.
4. **Plus tard :** trouver d'autres activités aussi plaisantes que les coffres.

## DEC-171 : pourcentages qui baissent, durée du jeu non fixée (2026-12-12, 18 h 53)
- **Validé :** gain par achat de +10 % au début, puis un pourcentage qui baisse à chaque palier (docs/design/ACHATS_MULTIPLICATIFS.md), avec les sauts de A' par-dessus.
- **Durée du jeu :** la cible fixe des 27-28 h n'est plus imposée (elle remplace la contrainte « ≥ 27 h » de DEC-169). La durée découle d'un début réussi, même si elle est plus courte.
- **Priorité absolue :** le début.
- **Contenu de fin de jeu, plus tard :** la grande montagne et le sommet, avec le chalet incrusté, à développer pour que la fin prenne du temps.
- **Pas de pente molle après 5 h :** des gros sauts réguliers, ou une fin de contenu assumée avant ce contenu de fin de jeu.
- **À faire (13/12) :** l'agent économie propose une version du plan dans ce sens, puis on revoit le plan avec le créateur.

## DEC-172 — Option 1 : début ultra rapide, contenu fini vers 3 h 30 (2026-12-13, 12 h 12)
Le créateur choisit le scénario DEC-171 de `docs/design/ACHATS_MULTIPLICATIFS.md` (section « Version DEC-171 ») : environ 14,6 k €/s à 17 min pour le joueur moyen, achats remboursés en 3 min environ pendant la 1re heure, un achat toutes les 15 à 20 s. Le contenu actuel se finit vers 3 h 30 ; la grande montagne arrive ensuite en mise à jour.

Ce qui suit :
- un plan de branchement par le Lead ;
- un bouton « Tout acheter » obligatoire ;
- le creux du palier 0 (vers 3 min) à vérifier en Play ;
- la migration de sauvegarde avec l'accord du créateur au moment voulu ;
- une relecture par un 2e agent (argent).

## DEC-173 — Variante D, puis la renaissance (2026-12-13, 12 h 38)
- **Test du 14/12 au soir : la variante D**, sur les plafonds actuels (docs/design/ECONOMIE_DEC172_TABLEAU.md, section « Variante D », cas a). Elle reprend les paliers 1 à 4 de DEC-172 : 14,6 k €/s à 17 min et 1,4 Md €/s à 1 h. Ensuite, un achat toutes les 30 s environ, remboursé en 5 min au plus, et le contenu se finit vers 1 h 26. Elle remplace le reste de DEC-172 (paliers 5 à 9).
- **Juste après : la renaissance.**
  - Le créateur la voit comme « une 2e vallée » où tout va vite, avec un multiplicateur qu'on sent. Elle prévoit environ 70 min par boucle, des achats remboursés en moins de 5 min, et des récompenses visibles à chaque boucle (décors, titres, objets).
  - On ne revoit ni l'histoire ni les cinématiques.
  - À concevoir : son compteur sauvegardé exige une nouvelle version de schéma, donc l'accord du créateur.
- **Plus tard (mise à jour) :** une suite de vallées sans fin (« monde infini »), pour ne pas retomber sur le même mur après quelques renaissances.

## DEC-174 — Motoneige arcade : plus de « Grimpe » (2026-12-13, 13 h 47)
- Le créateur veut une conduite **arcade** : la motoneige monte toutes les pentes, pistes comprises, en ralentissant dans la montée. Les joueurs peuvent même sauter d'une vallée à l'autre.
- **La capacité « Grimpe » disparaît.** Les objets qui la donnaient la gardent dans leurs données, sans effet, et leur texte ne la mentionne plus. Rien n'est effacé des sauvegardes.
- **Six effets de conduite validés**, prévus après les bugs du jour :
  - une gerbe de neige ;
  - le son du moteur qui suit la vitesse et la montée ;
  - un champ de vision qui s'élargit avec la vitesse ;
  - l'inclinaison dans les virages, avec un rebond sur les bosses ;
  - des vibrations de la manette ;
  - des traces dans la neige.

## DEC-175 — Chaque rareté doit se sentir ; coffres nommés par leur rareté (2026-12-13, 13 h 51)
- **Vitesses de la motoneige validées :** Commune 60, Rare 70, Épique 80, Légendaire 95, Mythique 110, Divine 125 (studs/s, ≈ km/h). 125 est le plafond, car au-delà le décor ne s'affiche plus à temps sur PS5. Les effets de conduite (DEC-174) augmentent avec la rareté.
- **Le principe s'applique à tous les objets** : skis, luges, et plus généralement chaque objet à statistique ou à effet. On arrête les +5 % : chaque rareté doit être nettement plus impressionnante que la précédente, et un objet Légendaire doit rendre le joueur vraiment content. L'échelle détaillée sera tranchée lors d'une discussion avec le créateur.
- **Coffres :** dans l'interface, ils s'appellent par leur nom de rareté, avec la couleur de la rareté (« Coffre Divin », pas « coffre de l'aurore »). Ce point **remplace** la consigne précédente qui gardait les noms. La forme exacte reste à trancher avec le créateur.
- **Coffres à vérifier :** à 1 h 30 de jeu, les amis ont ouvert des coffres de l'aurore à environ 1,2 M et attendaient mieux. Il faut revoir leur contenu et leurs chances.

## DEC-176 — Ouverture des coffres : l'effet waouh d'abord (2026-12-13, 14 h 20)
Le créateur a tranché, d'après 4 vidéos de référence de jeux Roblox d'œufs et de cartes. L'effet waouh passe d'abord : notre univers l'habille, sans le brider. Ces règles complètent DEC-160, et le storyboard est à refaire après l'économie.
1. **Montée par paliers** : la couleur, les effets et le son grossissent à chaque marche.
2. **Compteur de chance qui grimpe à l'écran**, de « 1 sur 46 » jusqu'à « 1 sur 1 milliard ».
3. **Changement de monde** pour les très grosses raretés.
4. **Fausse fin** : l'animation s'arrête, puis repart d'un cran.
5. **Faux bug** pour un secret ultra-rare, qu'on ne peut pas passer.
6. **Le joueur choisit** son chemin, par exemple une porte.
7. **3 ou 4 séquences modèles**, réutilisées avec des réglages différents.
8. **Les chances sont affichées.**

- **Une animation par rareté**, plus longue à mesure que la rareté monte. Repères tirés des vidéos : environ 18, 24, 37 et 46 s pour le haut de gamme. Les petites raretés restent courtes, avec un bouton Passer.
- **Un waouh fréquent, sans toucher aux chances Mythique et Divine** : la montée démarre souvent et s'arrête à Rare ou Épique.
- **Garde-fou** : le troll et le « raté de peu » sont réservés aux coffres GRATUITS gagnés en jeu, jamais aux coffres achetés en Robux.

## DEC-177 — ElevenLabs autorisé pour les sons (2026-12-13, 16 h 31)
- Le créateur lève l'interdiction de DEC-159 (« jamais ElevenLabs ni générateur IA ») et le « pas de clé API » de D7, pour ElevenLabs uniquement. Les sons et bruitages pourront être générés par l'API, en 2 ou 3 variantes par son.
- **Conditions :**
  - le créateur écoute chaque son avant qu'il entre dans le jeu ;
  - la règle de DEC-159 tient toujours : chaque son est propre et colle à ce qu'on voit (hiver, glace, ski, l'objet montré) ;
  - la clé ne va jamais dans le chat ni dans le dépôt : elle reste dans un fichier secret ignoré par git, ou dans une variable d'environnement sur le PC du créateur ;
  - le plan ElevenLabs doit autoriser l'usage commercial ;
  - une limite de crédits est fixée sur le compte.
- **Bruitages seulement (créateur, 16 h 44) :** jamais la musique de fond. La musique sera choisie ensemble plus tard : la plupart des testeurs trouvent l'actuelle « endormie », sans vouloir pour autant un rythme entraînant. Il faut un juste milieu.
- **Les sons des coffres viennent après le nouveau storyboard** (DEC-176), pour se caler sur son rythme.
- **Ordre :** branchement après l'économie. On commence par les sons des coffres par rareté (montée, compteur de chance, silence, explosion), puis l'encaissement, les achats, la motoneige, les menus, les pas, la réparation et la navette.

## DEC-178 — Économie : le carnet ouvre le palier 1, avec le vrai chemin du télésiège (2026-12-14, 9 h 09)
- Le créateur choisit l'option A : dans le jeu, le télésiège ne se pose qu'après une 2e piste (objectif « Accueille 100 skieurs »), puis 120 000 de pose, puis ses sections ; le palier 1 de l'économie s'ouvre donc par le carnet (gratuit), pas par la 1re section.
- Cibles de DEC-173 inchangées (14,6 k €/s à 17 min, 1,4 Md €/s à 1 h, fin vers 1 h 25) ; `EconomyMult.luau` régénéré par le simulateur (R1 à R9 et R5 passent). Détail : `docs/design/ECONOMIE_DEC172_TABLEAU.md`.
- Suite pour le Lead : la pose du télésiège doit lire le prix de la clé `LVL:Chair#1` (voir le rapport du game-economy-designer) ; option B écartée (palier 1 à 11:06, 6,1 k €/s à 17 min).

## DEC-179 — Retours du test du 14/12 matin : achats cachés, encaissement automatique, interface allégée (2026-12-14, 10 h 10)
- Achats d'un palier pas encore ouvert (économie multiplicative) : **cachés** jusqu'à leur palier, ni vendus ni affichés (bug du « Confort de la file » vendu 2 Md à 17 min). Plus tard : discuter d'un « très gros achat » montré à l'avance, jamais dans un menu où il faut attendre des heures.
- Encaissement : automatique quand le joueur se tient derrière le guichet (geste de la main à chaque client, vibration, son à refaire avec ElevenLabs). Aucun ralentissement si le joueur reste immobile : farmer derrière le guichet est voulu.
- Flèches d'amélioration au-dessus des bâtiments retirées ; hologrammes des futurs emplacements gardés. Carte sur le pavé tactile (à vérifier sur PS5), R3 = vue 1re/3e personne.
- À discuter avant tout travail : cinématique (expressions de Marcel, plan final vu de haut), refonte du plan et du village. Audit du 15 : l'effet « je n'ai pas farmé pour rien » des jeux d'entraînement Roblox.

## DEC-180 — Une quête ne demande jamais un achat caché (2026-12-15, correctif du test du soir du 14/12)
- Application de DEC-179 aux objectifs : un objectif dont l'achat est encore caché (palier pas ouvert) est **en attente** (`Utilities/ObjectiveGate`) : il n'est pas affiché, et il ne bloque pas une mission qui a d'autres étapes. Il revient tout seul à l'ouverture de son palier, prime toujours gagnable une fois.
- Concerné aujourd'hui : « Fais fondre la file : améliore le téléski » (niveau 2 du téléski, palier 4) : la mission 1.2 se termine avec le café et la 1re étoile. Aussi : école, bar d'altitude, hôtel (une mission faite seulement d'un objectif en attente attend).
- Le vrai remède (une amélioration du téléski dès le palier 1) reste dans le recalage de l'économie, chantier séparé.

## DEC-181 — Économie : €/s = base × multiplicateur (2026-12-15, validé par le créateur)
- **Règle** : €/s = base (clients servis par minute × dépense) × multiplicateur (sauts de palier × bonus de chaque achat). La base monte lentement ; chaque achat donne un bonus **garanti** de son palier (+4,5 % au palier 1, puis +6 à +14 %), sans dépendre du flux : chaque achat se sent tout de suite. Généré par `tools/validation/economy_flux_sim.py --write` (contrôles F1 à F6 ; R5 du simulateur DEC-172 passe).
- **Cause corrigée** : l'ancien calcul supposait une base qui grimpe toute seule, donc les 6 premiers achats du palier 1 donnaient +0 %, et le guichet de Léa saturait à 26,5 clients/min.
- **Dès le palier 1** : Rapidité de Léa #1 à #4 (guichet, onglet Équipe) et Moteur #4 du téléski.
- **Arrivées plafonnées au guichet** dès que Léa est en poste (débit de Léa + débit du joueur derrière le guichet) : la file ne déborde plus, la réputation reste stable. Mesuré en Play : arrivées = servis, file ≤ 1.
- **HUD** : seulement les €/s, lissés (montent tout de suite, ne baissent que de 0,5 %/s). Skieurs/min, record (sauvegardé : `stats.bestArrivalsTenths`, ajouté sans changer de version, accord du créateur) et total accueilli depuis le début se lisent dans Ma station, onglet Station (attribut `SkiersWelcomed`).
- **Menu bloqué voulu** : quand rien n'est achetable au palier ouvert, le menu affiche UNE étape « Pour aller plus loin » et un bouton « Y aller » (Ma station Équipe, construction, repère du télésiège ou de la plaque du grand chalet ; `UI/NextStepRules`). Jamais de « Y aller » ailleurs.
- Mesures (joueur moyen simulé) : 4,5 k / 33 k / 1,6 M / 2,1 Md €/s à 10 / 17 / 30 / 60 min, fin vers 1 h 22, 1re Fête ×4,1.
- **Bulles « +x € » (oui du créateur, 15/12)** : les pièces au-dessus des skieurs (forfait, location, chocolat) montrent la vraie somme (× nouveau début × achats, attribut `CoinFactor`) ; les petites ventes sont regroupées, une bulle par bâtiment toutes les 4 s au plus.

## DEC-182 — Retours du Play du 15/12 : blocages, clé de Steve, montants courts (2026-12-15, créateur)
- **Blocage de la section 2 du télésiège (bug)** : la fiche Améliorer remplissait ses 3 places visibles avec des pastilles d'un palier fermé (cachées), et la vraie suite restait « ? ». La file ne prend plus que les pastilles vendables au palier ouvert (`UpgradeRevealRules.TierInputs`). Test anti cul-de-sac (`NextStep.spec`) : chaque pastille de l'échelle est visible au palier où elle se vend.
- **Clé de Steve (« EXACTEMENT » du créateur)** : tant que la clé reste à trouver, pas de grand bouton de réparation et le guidage au sol mène à la clé ; l'inspecter lance directement la réparation et la cinématique. Caisse déplacée hors du chemin des skieurs (`StartKit.KeyCrate`, à côté de la gare, en amont).
- **Télésiège** : l'aperçu de pose montre directement sa ligne fixe EmileChair ; un appui le pose là (avant : pose libre ailleurs, puis apparition de l'autre côté).
- **Montants (demande du créateur)** : tout montant affiché est abrégé, une décimale au plus (« 2,5 K € », « 1,4 M € », « 3,2 Md € », puis Bn, Bd ; anglais K, M, B, T). Remplace les 3 chiffres de DEC-144 point 2. `Format.Money` = `MoneyShort` ; le montant exact reste dans `Format.MoneyExact`.
- Plaque d'apparence : « Look seulement » devient « Apparence seulement ».

## DEC-183 — Prix du niveau actuel, bonus qui monte, grand chalet en rêve (2026-12-15, validé par le créateur)
- **Achat laissé derrière** : il coûte le prix du niveau actuel (plancher = prix du rang atteint dans le palier ouvert, attribut `MultFloor`, `MultPrices.Floored`), garde son bonus, prix affiché tel quel (pas d'animation de hausse). Vaut aussi pour le 2e guichet, les apparences et les plaques de niveau du village. Un cadeau (prix 0) reste à 0 ; un remboursement ne compte jamais le plancher (`MultPrices.Unfloored`).
- **Bonus** : chaque achat de l'échelle rapporte un peu plus que le précédent, jamais moins : +4,5 % → +5,8 % (paliers 1-3), puis +5,8 % → +8,8 % (paliers 4-7). Les +14 % visés ne tiennent pas dans le plan D(a) (le palier 4 a ~90 achats) : fin à +8,8 %, dit au créateur.
- **Paliers 4 à 7** : plus d'ouvreur, ils s'ouvrent à 80 % des achats du palier précédent (hors chalet, `OpenShare`) ; nombre d'achats rééquilibré (24, 25, 41, 90, 14, 15, 10).
- **Grand chalet** (accord du créateur, mémoire chalet-reve) : il ne bloque plus rien ; 4 étages (`Chalet` : rez-de-chaussée, toit, salon, suite) à ×1,5 chacun sur toute la recette, vendus aux paliers 3, 4, 5, 7, prix = 3 min de recette au moment prévu ; 1er étage vers 25-32 min (F9). Aucune mission n'en dépend.
- **Verrous par clients** : gardés, prix sur la courbe, progression écrite « 2 419 / 20 000 clients » (Guide, plaques, Village).
- **Gains hors ligne** : la référence suit la vraie recette (plus le plafond de l'ancienne courbe B : 4,5 M pour 15 min devient ~430 M au même moment).
- Simulateur `economy_flux_sim.py` : F1 à F10 OK. Relecture du 15/12 : F2 (1 h) et F5 (7 min) remis à leurs seuils d'origine : toit du chalet au milieu du palier 4 (rang 25, 3,93 Md €) et prix de fin de palier ramenés à 7 min de remboursement au plus (`cap_paybacks`). Restent élargis, à présenter au créateur : F1 (17 min : début ~2x plus rapide, +58 % sans fête) et F3 (1re fête x3,8 au lieu de x4 mini). Joueur moyen : 17 min 66 k, 1 h 2,1 Md €/s, fin 1 h 23. Tests : 2649 réussis, 0 échec.

## DEC-184 — Début à la vitesse de la version publiée (2026-12-15, 20 h 37, choix du créateur sur une carte)
Rémi et un autre testeur trouvent la version publiée (9826a821) déjà un peu trop rapide au début. Choix de Mathis : « Annuler le 2×, même vitesse » ; le réglage fin viendra après les chantiers.
- Le saut du palier 2 (section 2 du télésiège) passe de ×2,62 à ×1,75, et celui du palier 3 (section 3) de ×2,86 à ×4,28 (`CARRY_2_TO_3` = 1,5) ; les bonus en rampe de DEC-183 ne changent pas (jamais en baisse).
- Rez-de-chaussée du chalet au rang 20 du palier 3 (178 M €), toit au rang 15 du palier 4 (2,16 Md €).
- Joueur rapide sans fête : 14,1 k €/s à 17 min (version publiée 13,6 k) ; joueur moyen : 30,8 k (publiée 33,1 k), 1 h 1,47 Md, fin 1 h 24. Vers 30 min : 0,99 M €/s (publiée 1,59 M), un peu plus lent.
- Simulateur : F1 à F10 OK, F1 remis à ±25 % (seuil d'origine). Seul écart encore élargi : F3 (1re fête ×3,8 au lieu de ×4 au moins). Tests : 2649 réussis, 0 échec.

## DEC-185 — Liste de nuit : hors ligne 10 %, beauté retirée (2026-12-15, liste validée par le créateur à 20 h 59)
Mathis : « Oui, tu peux lancer cette liste. » Rien n'est publié ; Play à faire par Mathis.
- **Hors ligne** (`Config/EconomyOffline`, `OfflineRules.MultMaxSeconds` / `MultConfig`, `OfflineService`) : 10 % de la recette de base, au taux plein, sans bonus par poste ni heures de nuit. Absence comptée : 2 h au début, +30 min à chaque palier dès le palier 4, 4 h au plus. Le pass ×2 (Robux) est ôté de la référence : pas de doublement Robux hors ligne. L'écran de bilan au retour ne change pas. Simulateur : F11 OK (12 à 24 min de recette active pour une absence au plafond). Ancienne règle (15 % + 5 %/poste, 2 h à 8 h) gardée pour l'économie d'avant.
- **Beauté retirée** (drapeau `Features.FinalLooks`, allumé) : chaque bâtiment et chaque remontée a d'office son aspect final (version 3), plus aucune plaque d'apparence n'est proposée ni vendue, la beauté vaut 0 partout (aucun palier, aucun achat « en plus », aucun terme Beauté de satisfaction, aucune bannière). Écrans : carte d'accueil n°1 réécrite (« Améliore, gagne plus »), colonne Beauté de Ma station cachée, points de beauté du catalogue cachés. Rien n'est effacé dans les sauvegardes (les achats d'apparence restent notés). Rythme du début inchangé : la beauté valait déjà 0 au début (mesuré en Play : 121 k €/min au palier 3 avant et après). Conséquence à trancher plus tard : l'objectif « Station de carte postale : beauté 90 » (arche offerte) ne peut plus être atteint.
- Tests : 2652 réussis, 0 échec (Look et Characters testent DEC-056 avec le mode éteint, `LookRules.SetFinalLooks`).
- **Plaques des bâtiments** (`UI/PadGuide`) : nom + prix + gain en €/s, rien d'autre. Verrouillée : nom + ce qui manque (par exemple « 957 / 1 500 clients »), sans gain. Retirés : « dans 1:20 », « Prête », effets en plus du gain. Plaque sans gain en €/s : son effet en une ligne (village, ou `Strings.Refonte.Pads.Effects`, ex. « Moins d'attente au guichet »). Le prix reste (il faut savoir ce que ça coûte) ; consignes d'achat (maintenir, recommencer) gardées. Vu en Play (texte des plaques lu côté client), pas encore à la manette.

## DEC-186 — Mur avant la section 3 du télésiège : option A+ (2026-12-16, 14 h 13, choix du créateur)
Play de Mathis : « 1,3 M pour +2,1 K €/s, c'est ridicule », environ 5 min à tourner avant la section 3 (9,69 M). Option C
(moins d'achats partout, à +10 %) refusée : moitié des pastilles en moins, jeu fini en 58 min. Mathis : « Oui, lançons A+. »
- **Palier 2** : 13 achats à ~+10 % (au lieu de 25 à ~+5 %), même multiplicateur total ; ses 12 derniers achats passent en
  tête du palier 3 (bonus du palier 3, prix ×3). Remboursement 2 à 3 min (joueur moyen).
- **Section 3 du télésiège** (ouvreur du palier 3) : 4 M au lieu de 9,69 M (~1 min 15 d'attente, joueur moyen).
- **Palier 3** : aucun achat ne coûte plus de 4 min de recette (7 min ailleurs) ; saut du palier 3 ×0,9 pour ne pas emballer
  la suite.
- Seule exception à DEC-183 (« le bonus ne baisse jamais ») : du palier 2 (+10 %) au palier 3 (+5 %), adoucie par le saut.
- Résultat au simulateur : 17 min sans fête 12,9 k €/s (F1 OK), 1 h sans fête 1,42 Md, fin 1 h 24 (moyen) ; F1 à F11 OK.
- Réglages à retoucher après la refonte de la vallée : `T2_KEEP`, `T2_PRICE_X`, `T2_MOVED_PRICE_X`, `T3_OPENER`,
  `T3_JUMP_X`, `PAYBACK_MAX_BY_TIER` en tête de `tools/validation/economy_flux_sim.py`, puis `--write`.

## DEC-187 — Réponses aux 6 zones floues (2026-12-16, 14 h 06 à 14 h 21, choix du créateur)
Questions de `docs/design/PROPOSITIONS_ZONES_FLOUES_2026-12-15.md`, réponses de Mathis dans le fil.
1. **Fête** (option b) : ×2 pendant la Fête ; à la sortie, le joueur doit avoir fait ×4 au moins. Le jeu donne déjà 300 s
   au 1er cadeau (Config/EconomyProgression) : simulateur aligné sur 300 s, F3 = ×4 au moins (moyen ×7,6). Mathis : la Fête
   doit **se sentir** (effets, sons, animations) : à trancher avec lui, rien de codé.
2. **Équipe** : embaucher + améliorer **un seul** trait, chaque cran satisfaisant ; géré plus tard sur l'ordinateur.
   **Pas encore codé** : les traits Amabilité et Renfort sont des achats de l'échelle (CREW:*/Kindness, Extra) ; les cacher
   sans recaler l'économie rendrait la part de 80 % plus dure à atteindre (voir chantier de l'ordinateur).
3. **Paliers** : 80 % gardé ; pastille d'un palier fermé : « 🔒 72 / 90 achats » (MultRules.NextShare, attributs
   MultNextOwned / MultNextNeed, UpgradePanel). Plus tard : le compteur aussi sur l'ordinateur, avec « Y aller ».
4. **Hôtel** : s'ouvre au nombre de clients seulement (échelle allumée, V1Rules) ; les flocons restent une récompense.
5. **Après-chalet** : le Refuge n'exige plus le grand chalet fini (échelle allumée, AfterChaletRules.Unlocked) ; le Lac
   attend toujours le Refuge complet. À revoir avec la refonte de la vallée.
6. **Arche** (idée B) : « Station de carte postale : accueille 5 000 skieurs » (objectif PostcardStation, SkiersWelcomed
   5 000, arche offerte). La petite cinématique reste à faire. Idée pour la refonte de la vallée : des étapes (skieurs ou
   autre) qui débloquent un nouveau plan ou une variante de plan.

## DEC-188 — Coffres : un seul coffre, storyboard accepté (2026-12-16, 14 h 33 à 14 h 37, choix du créateur)
1. **Un seul coffre**, celui de la station : la rareté n'est plus sur le coffre, elle **sort** du coffre. Remarque de
   Mathis : une fois le coffre Rare débloqué, le Commun ne servait plus à rien. Gratuit (gagné en jeu) ou acheté, avec de
   meilleures chances affichées (moyen de paiement à trancher : aujourd'hui les coffres s'achètent en euros du jeu ; tout
   produit Robux demande l'accord de Mathis). Plus tard, si besoin : un coffre par étape de la vallée.
2. **Brouillon accepté partout** (`docs/design/STORYBOARD_COFFRES_brouillon_2026-12-15.md`) : 3 séquences (courte,
   escalier, changement de monde), compteur de chance, fausse fin, faux bug sur les coffres gratuits seulement.
3. **Durées** (de la chute à l'objet, la tension chute + tremblement à chaque ouverture) : Commun ~4 s, Rare ~5,
   Épique ~7, Légendaire ~12, Mythique ~20, Divin et Limited ~40.
4. **Monde du Divin et du Limited : le sommet au-dessus des nuages.**
5. **Croquis avant tout code** : `docs/design/croquis-coffres-2026-12-16.png` (planche plan par plan, à valider).
   Ce que « un seul coffre » touche ailleurs : `docs/design/UN_SEUL_COFFRE_impacts_2026-12-16.md` (rien changé).
6. **Suite (14 h 44 à 14 h 50)** : le coffre s'achète **en euros du jeu ET en Robux** ; le coffre Robux a de meilleures
   chances, affichées (principe accepté par Mathis ; chaque produit Robux reste à créer avec son accord). Le prix en euros
   **monte avec la partie**. Les **chances montent un peu à chaque palier de la vallée**, et le jeu l'annonce
   (« Coffre amélioré ! »). **Garantie** : après N ouvertures sans Légendaire, la suivante en donne un (N à chiffrer).
   « L'escalier » devient **« la montée »** : aucune marche visible, les murs de la grotte changent de couleur par paliers.
   ⚠ **À confirmer avec Mathis** : l'idée « l'argent d'un coffre vaut X minutes de tes €/s » contredit sa décision du
   14/12 (« pas d'argent dans les coffres pour le moment ») et D11 ; il a dit ne pas l'avoir comprise. Non retenue tant
   qu'il ne l'a pas tranchée.

## DEC-189 — Coffre unique : chances, prix, garantie ; jamais de hasard en Robux (2026-12-16, 16 h 33 à 16 h 48, choix du créateur)
1. **Chances par palier validées** (`docs/design/COFFRE_UNIQUE_proposition_2026-12-16.md` §2) : palier 0 Commun 70 %,
   Rare 20 %, Épique 7 %, Légendaire 2,4 %, Mythique 0,5 %, Divin 0,1 % ; palier 10 : 45 / 28 / 16 / 7,5 / 2,8 / 0,7 %.
   Comparées aux jeux Roblox connus : dans la norme (§4).
2. **Garantie** : un seul compteur, Légendaire au plus tard au **30e** coffre.
3. **Prix en euros provisoire ~1 min 30 de recette**, dans un réglage facile à retoucher ; réglage final et contenu
   (plus de 40 objets) à la refonte de la vallée.
4. **Pas de coffre en Robux** : « payer en Robux ne doit pas être du hasard, ça doit être garanti ». Remplace DEC-188 §6
   sur ce point ; DEC-097 point 14 reste valable. Le coffre est gagné en jouant ou acheté en euros du jeu (achat en €
   toujours bloqué par PolicyService pour les joueurs concernés). Produits Robux : après une étude à part.

## DEC-190 — 5 premières minutes allégées et « mode guichet » (2026-12-16, 16 h 54 à 16 h 59, choix du créateur)

1. **Textes du début validés** (`docs/design/TEXTES_5_PREMIERES_MINUTES_2026-12-15.md`) : une info par achat. Marcel
   raccourci (N1, N2, N4, N5, N6, N8 et la cloche du téléski) ; N3 (vieux café), N7 (buvette), N10 (empreintes) et la
   bannière « Suis la Lueur bleue » coupées ; N11 (servir rapporte 2,5 fois plus) gardée. Chargement sans astuces
   (`BootConfig.ShowTips`), fenêtre flashs en une phrase, sans la note « Paramètres > Confort ». Plus de
   « La piste se réveille ! » au 1er achat.
2. **Affichages retardés** : « Réveil x / 25 » après le 1er achat ; niveau, XP et skieurs/min après 5 min de jeu
   (`WelcomeRules.LevelShownSeconds` 300, la fin de l'accueil ne les montre plus plus tôt) ; tuile « Vitesse ×2 » à
   partir de la 3e plaque (la vitesse marche avant).
3. **Mode guichet** (remplace la zone derrière le guichet du 14/12, DEC-179) : près du guichet, E / Carré (bouton à
   l'écran sur mobile) place le personnage derrière le comptoir ; il encaisse alors tout seul (2,5 s, ralenti après
   150 s sans rien faire) ; chaque appui sert le client suivant tout de suite (au plus un toutes les 0,45 s), avec le
   geste, le son et la vibration ; bouger fait quitter le guichet. Économie inchangée : le bonus ×2,5 au comptoir
   (`AutoShare` 0,4) reste ; le plafond des arrivées reste celui de la cadence automatique, appuyer vide seulement la
   file plus vite. Pas de contradiction relevée.
4. **Plus tard** : arrivée des skieurs plus lente au tout début, seulement après la refonte de la vallée.

## DEC-191 — Pas de mur, pas de baisse, en attendant la vallée ; économie gelée (2026-12-16, 18 h 56, choix du créateur)

1. **Constat du Play du soir** : les améliorations passaient de +9 % (palier 2, A+) à +5 % (palier 3), « pas normal du
   tout ». L'option « moins d'achats, plus gros » a été simulée : la fin tient (~1 h 25), mais le +9 % ne tient pas avec
   l'échelle actuelle (au palier 3, 23 achats sur 38 restent seuls à +5 % : une seule pastille par ligne). Le vrai
   remède (moins de pastilles par bâtiment, plus grosses) va avec la refonte de la vallée.
2. **Solution d'attente** (« pas de mur, pas de baisse, en attendant la vallée ») : DEC-186 (A+) annulée pour la
   découpe du palier 2 (`T2_SPLIT = False`) : ses 25 achats reviennent réguliers (+4,8 à +5,2 %), et plus aucun bonus
   ne baisse d'un palier à l'autre (contrôle F7 sans exception). Gardés : section 3 du télésiège à 4 M, saut du palier 3
   ×0,9, et aucun achat au-delà de 4 min de recette, aux paliers 2 ET 3 (le mur reste évité). Simulateur : F1 à F11 OK,
   fin 1 h 21 (moyen), 17 min 53 k €/s.
3. **Affichage** : les cartes et plaques montrent seulement « +X €/s » (qui ne baisse jamais), plus le %.
4. **Économie gelée** jusqu'à la refonte de la vallée : seulement les vrais bugs, plus de réglages.

## DEC-192 — Retours du Play du nouveau début : clé, tampon, sons (2026-12-18, midi, choix du créateur)

1. **Note du créateur : 7/10** « si je me dis que c'est une bêta ». Il aime Marcel, les skieurs et la planque meublée.
2. **Une seule clé** : la clé dorée que Marcel donne est aussi celle que le joueur tient en main.
3. **Tampon : 1 clic = 1 forfait**, avec un petit « tac » qui monte à chaque coup. Avec 3 clients, 3 clics, puis ils
   prennent leurs 3 forfaits d'un coup. Remplace « un appui tamponne tous ceux qui attendent » (17/12). Prix inchangés.
4. **Sons de la cinématique d'ouverture** : calés sur ce qu'on voit (jour, nuit, réveil, clé), jamais exagérés ; pas
   seulement du vent, aucun craquement de pas désagréable. MIX_A, B et C refusés. Liste plan par plan envoyée au
   créateur, en attente de sa validation ; rien n'est généré ni envoyé sur Roblox avant.
5. **Pour la refonte de l'interface et de la vallée** (pas maintenant) : pistes vertes, chute des sapins, extérieur
   cubique de la planque, vrai modèle 3D de PC, râteliers éparpillés après l'achat de la location.
6. **Idée à étudier plus tard** : acheter des murs pour agrandir la planque, chaque agrandissement donnant des meubles.
7. **Suite du midi (validée par le créateur)** : la liste des sons plan par plan est validée ; une première vidéo avec les
   sons lui a été envoyée, son avis est attendu. Le vieux téléski abîmé est visible dès le départ et revit au CLAC du boulon.
   La cinématique commence par un plan large d'environ 4 s sur la station de Marcel finie et pleine de skieurs (à refaire
   après la refonte de la vallée), avec quatre phrases : « La station de Marcel… autrefois pleine de vie. », « Les années
   ont passé. Les skieurs ne sont jamais revenus. », « Aujourd'hui, quelqu'un arrive enfin. » et, dans une bulle de Marcel
   quand il tend la clé, « Bon… à toi de la faire revivre. »
8. **Suite de l'après-midi (créateur)** : la cinématique dure au moins 30 s (31,25 s aujourd'hui). Une mélodie au piano
   originale passe devant, douce et pleine d'espoir ; le souffle reste très bas derrière et monte un peu au clic de la
   clé. Trois versions posées sur la vidéo, choix du créateur attendu ; rien sur Roblox avant son oui.
9. **Temps qui passe sans saut (créateur)** : le soleil et la lune font une seule course ; l'aube se lève quand le joueur
   arrive, et la scène finit à l'heure et à la lumière du jeu.
10. **Clé de serrage au lieu de la clé dorée (créateur, 14 h)** : remplace le point 2. Marcel donne une clé faite pour
   serrer un boulon ; c'est la même dans la cinématique, dans la main du joueur et sur le boulon. Le joueur a les mains
   vides jusqu'au cadeau. Une version simple est dans le jeu ; le beau modèle attend son oui avant l'import.
11. **Gros plan du boulon (créateur)** : la main et le bras sont ceux de l'avatar du joueur, plus un gant générique.
   Limite connue : une veste 3D n'apparaît pas sur le bras, seulement la peau et le vêtement classique.
12. **Piano (créateur)** : toujours du piano, un peu joyeux sur la station, un peu plus calme sur Marcel et le temps qui
   passe, puis un peu plus joyeux quand il donne la clé. Les trois premières versions sont refusées.
13. **Piano choisi : le n° 6 (créateur, 14 h 16)**, avec un vrai creux calme quand Marcel est seul la nuit (deux variantes
   montées). **Version 6A choisie** (14 h 59) : le piano s'éteint et laisse environ 3 s de nuit. Ce style est la référence pour les prochaines musiques du jeu.
14. **Thème du début** : une version longue du piano 6 tourne en boucle pendant l'entrée du jeu. Elle entre au volume de la
   scène, puis baisse peu à peu quand le joueur reprend la main (Config HandsOnOpening.Theme, 15 min au plus, réglable).
15. **Petits bruits très bas sous le piano** (station vivante, vent, nuit, pas, clé) : une seule piste calée sur l'image.
16. **Belle clé de serrage** : importée dans MET_Sandbox avec l'accord du créateur, vue en jeu. Accord du créateur pour envoyer 8 sons (piano 6A, thème, petits bruits, 5 sons du boulon).
17. **Nouveau début seulement sur les parties neuves (créateur, 18/12)** : une partie d'avant garde l'ancien début et son
   argent, rien n'est remis à zéro. Marque facultative dans la sauvegarde (`handsOnBorn`, clé `ns`), même schéma. Vérifié
   en jeu : partie neuve, reconnexion, ancienne partie à 383 € inchangée. Rien n'est publié.
18. **Icônes du PC en pause (créateur, 18/12)** : l'écran du PC est encore l'ancienne interface, pas les boutons décidés. Les 3
   icônes (porter 4 paires, skis neufs, 2e râtelier) ne partent pas sur Roblox. Icônes et placement se reprennent avec lui
   pendant la refonte carnet cartoon ; plus rien sur l'interface d'ici là.
19. **Play du début : 8/10 (créateur, 18/12 au soir)**. Il aime le boulon, les tampons, le rythme et la musique, et veut
   d'autres petites animations comme celle du boulon. Les skieurs qui traversent les bâtiments du plan large attendent la vallée.
20. **Pose de piste** : la mini-animation (skieurs qui arrivent, sapins, ruban) est éteinte (Config SlopeScene). La pose en vue
   3D du dessus, sapins en vague et un premier skieur, se fera avec la refonte du PC. Les vertes B et C sont de vraies
   pistes de neige à jalons, plus un bloc vert, et plus personne n'y est planté.
21. **Barbe de Marcel** en touffes, moustache en deux moitiés (elle faisait « un gros pâté blanc »).
22. **Coffres** : anciens sons Roblox débranchés pendant l'ouverture ; le compteur « 1 sur X » ne retombe plus, il repart de 1 à
   l'ouverture ; « Version givrée ! » ne s'écrit plus sur le compteur. Les sons de l'ouverture sont à refaire :
   proposition dans `docs/design/sons-ouverture-coffres.md`, rien n'est généré avant sa validation.
23. **Creux avant Léa (créateur, 18/12)** : décidé mais gelé jusqu'à la refonte de la vallée. Une petite tâche à la pelle (tas
   de neige devant la file, forfaits un peu plus chers 2 min) et une amélioration au PC vers 5 min (forfait plus cher).
24. **Sons : tout est repris de zéro (créateur, 18/12 au soir)**, sauf ce qui est validé (cinématique 6A et ses petits bruits,
   boulon, piano et sa boucle). Règle pour tout le jeu : une piste mixée par moment, jamais un son sans quelque chose à
   l'écran, aucune musique pendant l'ouverture d'un coffre. Pistes Commun et Légendaire notées 10/10. Les 7 raretés sont
   générées ; rien n'est envoyé sur Roblox avant son oui.
25. **Clic du compteur (créateur)** : un petit clic à chaque changement du chiffre. En jeu, il sera déclenché par le code à
   chaque changement (au moins 40 ms entre deux clics), pas enregistré dans la piste. Pas encore branché.
26. **Bop de paiement et caisse (créateur)** : petites variantes très proches, note qui monte quand les paiements
   s'enchaînent, caisse refaite maison « en gardant le même caractère ». **Validés à l'écoute** (18 h 35) ; envoi sur Roblox avec son oui.
27. **Ordre des raretés (créateur, 17 h 07)** : toujours Commun, Rare, Épique, Légendaire, Mythique, Divin, arrêt à la rareté
   gagnée. Le compteur nomme le palier atteint, jamais une rareté au-dessus du gain : remplace l'annonce de la rareté
   suivante (17/12). Grotte grise avant le Commun. Vérifié en jeu ; 2752 tests réussis.
28. **« 1 sur X » : rien ne change (créateur, 18 h 40)**. Il voulait de plus gros chiffres (1 sur 5 millions), pas une mise en
   scène. Les chances et le « 1 sur N » restent tels quels ; il tranchera plus tard avec des tests. Les vraies chances
   restent affichées. Idée en réserve : de vraies variantes extrêmement rares, annoncées au serveur.
29. **Suspense du Divin et du Limité (créateur, 18 h 35)** : rien n'est révélé avant la porte. La montée s'arrête sur
   « Mythique », la grotte blanchit et se brise, portes neutres ; la rareté et son chiffre n'arrivent qu'à l'ouverture de la
   porte. Vérifié en jeu.
30. **Toujours un coffre Commun au départ (créateur, 18 h 35)**, même pour un coffre de glace ou un cadeau à plancher Rare :
   il s'embellit à chaque palier (`ChestLookFrom = "Common"`). Remplace « coffre de son plancher » (DEC-160).
31. **Le Limité aura sa propre animation** (aujourd'hui celle du Divin) : à rediscuter avec lui, rien n'est codé.
32. **20 sons envoyés sur Roblox** (créateur, 18/12 18:47 : « Oui, je suis d'accord. C'est parti. ») : pistes des ouvertures (le Limité reprend celles du Divin en attendant les siennes), clic du compteur, 5 bops, caisse. Branchés et vus en jeu (journal des lectures) ; ouverture rapide : seul le choc du coffre s'entend avant l'ouverture. Si une piste ne se charge pas, toute l'ouverture garde les anciens sons. Le jeu n'est pas publié ; écoute du créateur à faire.
33. **7 sons d'interface** (créateur, 18/12 19 h 26 : « C'est parfait. Nickel, tu peux envoyer les sons. ») : bouger, valider, retour, onglet, ouvrir, fermer, refus, tous dans la famille du bop. Le bruit de papier est retiré (il grésillait). Un seul son par geste. Envoyés, branchés, vus en jeu ; jeu non publié. **Ce style est la référence pour les autres sons du jeu.**
34. **6 sons d'achat et de construction** (créateur, 18/12 19 h 39 : « Je valide tous les sons, c'est super. ») : acheter, poser, bâtiment, améliorer, nouveau bouton au sol, bouton abordable. Envoyés et branchés ; un seul son par geste (l'achat d'un bâtiment au sol ne joue que « bâtiment »). Le PC joue « acheter » pour les petits achats, le ka-ching reste pour les gros. Jeu non publié.
35. **Bâtiments qui jaillissent de la neige** (accord pour coder, 18/12 19 h 43) : achat et amélioration, rebond calé sur le son
   « bâtiment ». Vu en jeu dans Studio ; le créateur tranchera le 19/12. 24 autres sons refaits dans la famille des pops, en
   vidéo d'écoute seulement (`SONS_MOMENTS.mp4`), rien sur Roblox. Fiche du test PS5 : `docs/reports/test-ps5-2026-12-19.md`.
36. **Tri des 24 sons de `SONS_MOMENTS.mp4`** (créateur, 18/12 20 h 14). Gardés : employé embauché, les 2 boosts, démolir, pièce,
   objet du sac, annonce serveur, petit geste (poser un point), conseil. Tous les autres se ressemblent trop : à revoir, rien n'est
   généré ce soir. Télésiège qui grince : ne pas le refaire, il jugera en jeu ; le bois qui craque est bizarre sur une remontée
   en métal. Rien n'est envoyé sur Roblox avant son oui.
37. **Bâtiments qui rebondissent : gardés, avec de la neige** (créateur, 18/12 20 h 15). Une gerbe de poudreuse et de petites mottes
    part des murs quand le bâtiment sort, puis un souffle au sol quand il retombe (`src/client/World/RiseSnow.luau`). Statut : vérifié en jeu (Studio).
38. **Les 9 sons gardés au point 36 sont envoyés sur Roblox et branchés** (oui du créateur). Principe validé : **réutiliser un son validé pour
    plusieurs moments proches** au lieu d'en recréer. Appliqué : boost reçu et compétence = boost activé ; niveau sans fin et couleurs = petit geste ;
    piste damée = annonce du serveur. Sans le télésiège.
39. **Étoile, niveau, très gros moment, cadeau : refaits**, un instrument différent chacun, sans pop (`quatre-final/SONS_QUATRE.mp4`). En attente de
    l'écoute du créateur : rien sur Roblox, rien de branché.
40. **Partie de test du créateur copiée puis remise à zéro** (oui du créateur), copie `backup_player_…_2026-12-18` dans la base `_DEV`. Parties des amis intactes.
41. **Étoile, niveau et très gros moment validés** (créateur, 18/12 20 h 48), envoyés sur Roblox et branchés. Cadeau refait, **version B choisie**
    (« cordes pincées et grelots », `quatre-final/cadeau_B.ogg`) : envoyée et branchée le soir même (oui du créateur), vérifiée en jeu (Studio).
42. **Visuel des bâtiments validé, ancien son retiré.** C'était le carillon de la trouvaille d'histoire (`StoryFindSouvenir`), joué à la même seconde que
    la location ; la vieille cloche « station ouverte » doublait aussi la remontée. Les deux messages restent, sans ces sons. Vérifié en jeu (Studio).

43. **Scénarios Mythique et Divin codés, ÉTEINTS** (`Features.ChestStories = false`) en attendant que le créateur voie les vidéos. Tirage, chances,
    durées et sons inchangés ; le Limité garde la version Divin. Vu en jeu (Studio). Code : `ChestStoryRules`, `ArenaStory`, `ChestCracks`.
44. **Moment Fête ×2 codé, ÉTEINT** (`Features.PartyMoment = false`). L'argent ne change pas : la somme de fin est seulement mesurée par le serveur
    (recette versée moins ce qu'elle aurait été sans la Fête). Une Fête reprise après une reconnexion garde l'ancien message, sans somme.
    Reste à faire : vague de guirlandes (avec la nouvelle vallée), musique de la Fête (à lui faire écouter d'abord), sons propres aux 3 scénarios.
45. **Pour plus tard (créateur, 18/12 20 h 48) : tous les bâtiments dans le même style que la location.** Le café fait encore « ancien ». À traiter avec la
    refonte de la vallée ; vérifier à ce moment s'il a un niveau de beauté supérieur.
46. **Son du passage de rareté refait (créateur, 18/12 22 h 50)** : trop aigu, désagréable ; il doit monter d'un cran à chaque rareté. **Version 2
   choisie (23 h 05)** : note de verre ronde, 400 à 800 Hz ; clics du compteur plus graves pendant la montée. 6 pistes envoyées et branchées,
   vérifiées en jeu sur le Mythique (2769 tests, 0 échec ; modération Roblox en cours).
47. **Fête ×2 : sa propre musique, et celle du jeu se coupe (créateur, 18/12 23 h 04).** Version A choisie (23 h 48 : « le clap dans les mains ça
   fait un peu trop »), accord pour la brancher (23 h 48). Boucle de 32 s envoyée et branchée (`Config/PartyMoment`) ; la musique du jeu s'efface au
   lancement et revient à la fin. Vu en jeu ; la Fête reste éteinte.
48. **Montagnes de nuit du Divin moins bleues (créateur, 18/12 23 h 48)** : gris ardoise (`SkyStory.NightAmbient` 585C6C, `NightHaze` 30343F). Vu en
   jeu ; le scénario reste éteint.
49. **Pause café de Léa (créateur, 18/12 au soir, option B), codée, ÉTEINTE** (`Features.LeaBreak = false`). Toutes les 5 min pendant 15 s, la 1re
   après 10 min de jeu (10 min déjà passées à l'embauche ou au retour du joueur : 5 min d'abord, choix du studio). Jamais une perte : elle encaisse un
   client sur deux, les autres attendent le joueur ou son retour. Un client tamponné par le joueur : « Merci patron ! ». Elle va à sa place d'avant
   l'embauche (pas encore de terrasse ni de machine à café). **Montant du bonus PAS décidé** (0 ; un test interdit d'allumer sans lui). Essai :
   `HandsOnLeaBreak true`. Vu en jeu (Studio) ; les bulles n'apparaissent pas sur les captures, à confirmer à l'œil.
50. **15 skieurs visibles au plus sur tous les appareils tactiles** (décision du 17/12) : déjà codé, il manquait le téléphone avec manette. Règle pure
   `R15Rules.TouchBudget`, testée ; PC et PS5 inchangés. Pas essayé sur un vrai téléphone.
51. **Sons de la banque Roblox encore dans le jeu** : liste dans `docs/reports/sons-banque-roblox-2026-12-19.md`, rien n'est remplacé.
52. **Fête ×2 (musique comprise) et scénario Divin validés en vidéo (créateur, 19/12 02 h 27)**, allumés en test avec le Mythique
   (`Features.PartyMoment`, `Features.ChestStories` = true). Rien publié.
53. **Pause café de Léa allumée, bonus 75 € (créateur, 19/12 02 h 29)** : trois forfaits du début (`LeaBreak.BonusCents`).
54. **Maquette grise du palier vert** : 2 places pour le PC, 2 pour l'hôtel, touche F4 dans Studio seulement (`Config/GreenMockup`), images dans
   `docs/reports/maquette-palier-vert-variantes-2026-12-19.jpg`. Places à choisir par le créateur en Play. Aucune des deux places de l'hôtel
   n'est visible à l'arrivée sur une télé 16:9.
55. **Guichet et buvette dans le style de la location** : modèles et images faits dans Blender (`docs/reports/import-guichet-buvette-2026-12-19.md`).
   Statut : généré. Rien n'est envoyé sur Roblox, en attente du oui du créateur sur les images.
   **Version 2 (19/12)** : le créateur trouve la version 1 trop lisse (« peu de texture »). Rondins, bois veiné, pierre, tabourets ronds et lanternes
   à barreaux remis, avec les textures déjà en ligne (`docs/reports/guichet-buvette-texture-v2-2026-12-19.jpg`). **Oui du créateur (13 h 46)** : importée dans la place de test et vue en jeu
   (`docs/reports/guichet-buvette-en-jeu-2026-12-19.jpg`), enseigne « Buvette » écrite par le jeu. Anciens modèles : `ServerStorage.MET_ModelesAvant`.
   Le palier 1 accepte donc le bois veiné (écart voulu à DEC-077).
56. **4 musiques d'ambiance** (jour, nuit, soir orange, soir violet) : `assets/audio/candidats/ambiances-elevenlabs/`. Générées, à écouter, pas dans le jeu.
   **Écoute du créateur (19/12, 13 h 10) : jour et soir violet validés.** Nuit et soir orange refusés (« les mêmes », « juste les deux mêmes notes »)
   et refaits sans phrase modèle : `nuit_version2`, `soir_orange_version2`, à écouter. Contrôle : `tools/audio/mesure_melodie.py`.
   **Les 4 sont validées (créateur, 19/12 13 h 13 : « Je valide les musiques »).** Branchement codé et essayé en Play avec des pistes provisoires
   (`Config/AmbientMusic`, fondu de 25 s pour les soirs) ; l'ancienne musique ne sert plus que de secours.
   **Envoyées et branchées (19/12, 15 h 54)**, accord du créateur à 13 h 46 ; les 4 jouent en Play. Ids : `Config/AmbientMusic`.
   Modération : les 4 sont « Approved » (relu le 19/12).
57. **Après le test PS5 (créateur, 19/12 17 h 05, transmis par le coordinateur)** : détails dans `docs/reports/retours-test-ps5-2026-12-19.md`.
   Codé : message « Léa te remercie : +75 € », pause de Léa qui attend la fin du coffre. À coder plus tard : menu Objectifs vers 3 min, petite
   tâche à la clé facultative vers 4 min, Léa vers 8 min ; comptoir vide en vue fixe (carré, sortie automatique après le tampon, rond pour
   sortir) ; €/s affichés seulement quand les employés font rentrer l'argent, compteur en continu ; bâtiments en double après le palier vert.
58. **Lumière du Légendaire, Léa, bâtiments, coin PC (créateur, 19/12 17 h 18, transmis par le coordinateur)**. Codé : rubans dorés à la place de la
   colonne sur le joueur (`UI/RarityBeam`, Légendaire seulement). À coder plus tard : Léa a 5 améliorations différentes, dont l'uniforme et une 2e
   caisse (2e employée améliorable ; « guichet double » de l'arbre remplacé plus tard) ; à chaque palier, 1 nouveau bâtiment et 1 copie d'un
   bâtiment connu (vert : guichet, location, buvette ; hôtel avec la bleue) ; coin PC au même endroit, embelli palier par palier, forme ultime :
   super PC dans le grand chalet.

## DEC-193 — Marcel est le grand-père, Steve disparaît (2026-12-18, décision du créateur)

« Oui, je confirme bien, Marcel en grand-père sans Steve. » Remplace le personnage de Steve (DEC-112) dans l'histoire ; les identifiants internes et les sauvegardes ne changent pas. Histoire en une page : `docs/narrative/BIBLE_COURTE_MARCEL.md`. Les textes du jeu sont réécrits ensemble pendant la refonte de la vallée, et l'histoire est revue à la fin de cette refonte en gardant les moments forts.

**Avancé le 2026-12-19** (créateur : « il faut que Steve soit retiré du jeu ») : tous les textes affichés, français et anglais, sont réécrits maintenant, sans attendre la refonte. Marcel parle de sa station à la première personne. Un test (`StoryTexts.spec`) interdit le retour de « Steve » ou « Émile ». Les identifiants et les sauvegardes gardent leurs anciens noms.

## DEC-194 — Menus Objectifs (chapitres + quêtes du jour) et Ma station : 4 « oui » (2026-12-17, 20 h 25, créateur)
Maquettes « carnet cartoon » : https://claude.ai/artifact/4iQwGpEL9u4aPYzqMyXXL5 ; planche de style validée le même soir
(cadre bois, boutons brillants, police Fredoka One).
1. **3e quête du jour = coffre de la station** (le coffre unique, chances habituelles, DEC-188 respectée). Mathis avait
   dit « Épique » sur la maquette ; carte du 17/12 21 h 22 : « Coffre de la station » (pas d'Épique garanti).
2. **Petit texte « Objectif : … » sous l'argent** dans le HUD, caché dès qu'un menu est ouvert.
3. **Ma station : chiffres un par un avec « Nouveau ! »** (€/s, puis skieurs/min, puis total depuis le début).
4. **Récompense de chapitre = argent + coffre** ; XP seulement sur les quêtes du jour. Les quêtes du jour donnent de
   l'argent **dans ce menu** (remplace DEC-090 quand `Features.ObjectivesBook` est allumé).
Code : branche `claude/project-thread-3y72x7`, drapeau `Features.ObjectivesBook` ÉTEINT. Valeurs (`Config/ObjectivesBook` :
découpage des chapitres 2 à 5, minutes de recette, seuils) **provisoires** : économie gelée (DEC-191), simulateur à passer
avant d'allumer.

**Avancé le 2026-12-19** (plan du soir, créateur : « Oui, vas-y, on part là-dessus. ») : `Features.ObjectivesBook` ALLUMÉ, seulement pour les
parties commencées avec la boucle du début. Chapitre 1 = 3 objectifs jusqu'à Léa (4 paires de skis, 20 clients, embaucher Léa), ouvert vers
3 min ; récompense : une minute de ce que Léa encaisse (au moins 200 €, plafond des primes gardé) + 1 coffre. Les chapitres 2 à 5 et les quêtes
du jour restent fermés dans ces parties (« La suite arrive bientôt »).

## DEC-195 — Plan du soir du nouveau début (2026-12-19, 17 h 18, créateur)
« Oui, vas-y, on part là-dessus. Tu me dis dès que tu as fini. » Jeu de test seulement, rien de publié, aucune sauvegarde touchée.
1. Menu Objectifs vers 3 min, boulon du téléski à resserrer vers 4 min (facultatif, une fois, +60 €), Léa à 1 300 € vers 8 min
   (`Config/StartGoals`, `Config/HandsOnStart`). Exception voulue à DEC-191 : la suite arrive environ 1 min 20 plus tôt (simulateur).
2. Comptoir vide : carré pour attendre dans la vue fixe, sortie seule après le tampon, rond pour sortir.
3. €/s affichés seulement quand Léa encaisse seule ; le solde monte alors en continu.
4. Son du téléski : version B (« Le B, c'était pour le son du téléski. »). Les futurs sons ElevenLabs passent tous par
   `assets/audio/candidats/ambiances-elevenlabs`.

## DEC-196 — Verdict des 7 sons, sapins et ruban retirés de l'idée (2026-12-19, 18 h 11, créateur)
1. Validés : choix sur la Carte, validation au PC, prise des skis, ka-ching des gros achats, « Salaaam » de la skieuse.
2. Allumage du PC : refusé (« ça grésille, c'est pas très agréable à l'oreille »), à refaire plus doux. Trois essais ; « Je choisis PC allumage A » (18 h 17) :
   asset 122228706777903, branché dans le jeu de test.
3. Pose de piste : « on enlève notre idée de sapin qui tombe, de ruban, etc. » À la place (« Oui, B, c'est peut-être un peu mieux »,
   18 h 12) : la piste se dessine en descendant, comme un trait de neige damée, puis le 1er skieur part. **À coder pendant la refonte
   de la vallée**, quand la piste verte sera dessinée pour de bon ; d'ici là, la pose actuelle reste telle quelle.

## DEC-197 — Interface cartoon validée et branchée dans le jeu de test (2026-12-19, 18 h 36, créateur)
« Franchement, c'est pile ce que je veux. » Gros contour d'encre, boutons épais, bois vivant, papier scotché, police Fredoka One. Remplace le
style « Carnet d'Émile » (DEC-076) pour les écrans repris ; les autres gardent l'ancien habillage en attendant leur tour.
1. Pièces communes : `UI/CartoonKit`. Repris : écran du PC (Carte, Équipe), argent, gains, objectif, réputation, boutons ronds, invites,
   Objectifs, Ma station.
2. PC : la fiche de droite n'apparaît que pendant un achat, avec un petit titre (« s'il y a toujours affiché piste verte, ça fait bizarre »).
3. Petites icônes : les dessins existants sont recadrés en autocollants (bord blanc, trait d'encre), sans envoi ; les icônes neuves restent à
   dessiner et à valider.
4. La question « ce qui reste sur le terrain » (A, B ou C) est toujours ouverte.

## Proposition (pas une décision) : fête d'un achat au PC et icônes cartoon (2026-12-19, soir)
- `HandsOnStart.BuyJoy` (éteint) : après un achat de la Location, la caméra glisse 1 s vers le râtelier, il rebondit avec des étincelles et le
  son de l'achat. Vidéo : `docs/reports/videos-achat-pc/ACHAT_PC_REBOND.mp4`. Allumage seulement après le oui du créateur.
- 10 icônes cartoon dessinées (`assets/ui/icons/cartoon`, planche `docs/ui/captures/PLANCHE_ICONES_CARTOON.jpg`, montage `ICONES_AVANT_APRES.jpg`) : rien d'envoyé sur Roblox.
