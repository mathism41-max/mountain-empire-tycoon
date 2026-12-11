# Audit des bugs visuels de chargement (2026-12-11)

Auteur : lead-luau-developer (audit demandé par le créateur, fichier placé dans la zone `perf-*` du QA sur consigne du Studio Director).
Branche `prototype-d3`, référence `82c30ff`. Les numéros de ligne sont ceux de cette référence.
Méthode : **lecture du code et des documents seulement**. Rien n'a été modifié dans `src/` ni dans `default.project.json`. Studio et Blender n'ont pas été lancés (RAM du PC). Statut de tout ce rapport : **lu, non exécuté**. Chaque chiffre de coût marqué « hypothèse » reste à mesurer.
Plateformes : PS5 d'abord, puis téléphone (2 à 3 Go de RAM).

## 1. Résumé pour le créateur

Le jeu charge la carte par morceaux (« streaming ») : seul ce qui est près du joueur est envoyé, le reste arrive ensuite. C'est ce mécanisme qui donne les décors qui apparaissent d'un coup, les objets en retard et les PNJ mal placés.

Ce qui est déjà solide : le voile de chargement du démarrage, l'attente de ta station avant de l'ouvrir, le chargement le long des cinématiques, les sapins, les cheminées et les vitres de nuit. L'équipe a déjà corrigé plusieurs cas, et aucun script du client n'attend un objet sans limite de temps.

Ce qui reste à corriger, du plus gênant au moins gênant :

1. **Les réglages de chargement ne sont écrits nulle part dans le projet** : ils vivent seulement dans le place. Le rayon est très grand (3 072 studs) pour garder la montagne visible. Sur PS5 ça passe. Sur un téléphone, la mémoire n'a jamais été mesurée : c'est le risque numéro un.
2. **Quand le voile se lève, la forêt et le décor lointain ne sont pas encore tous arrivés** : on attend ta station, pas la montagne autour. D'où les sapins et bâtiments qui « poussent » pendant quelques secondes.
3. **Des skieurs peuvent être dessinés sous la neige ou en l'air** quand le terrain de la piste n'est pas encore chargé : la mauvaise hauteur est gardée en mémoire.
4. **Le voyage vers le sommet** déplace le joueur sans demander le chargement de l'arrivée (fondu d'une seconde seulement).
5. **Les personnages (visiteurs, Marcel, Steve) ne sont pas préchargés** : seuls leurs gestes le sont. Ils peuvent apparaître gris, puis se colorer.
6. **Les maisons des quartiers** sont créées toutes dans la même image et changent de version d'un coup.

Proposition : d'abord mesurer sur un vrai téléphone et corriger les points 3 à 5 (une journée de Lead), puis adoucir les apparitions (fondus courts, étalés, les plus proches d'abord), puis essayer **SLIM**, le nouveau système de Roblox qui garde le décor lointain visible sans grand rayon. SLIM est en bêta et demande ton accord (réglages du place).

Compte : **1 S1 (téléphone, à confirmer par mesure), 5 S2, 11 S3**. Une section à part traite l'« Avatar Joint Upgrade » du 18 février 2027 : 5 modules à adapter avant cette date.

## 2. État des lieux

### 2.1 Réglages de streaming

| Réglage | Valeur notée | Source | Remarque |
|---|---|---|---|
| `StreamingEnabled` | activé | place MET_Sandbox (`docs/TechnicalArchitecture.md:161`) | absent de `default.project.json` (aucune propriété de Workspace) |
| `StreamingTargetRadius` | 3 072 | `tools/studio/BuildMountain.luau:89`, `:2270-2272`, DEC-044 | rayon gonflé pour voir le massif ; repli prévu à 2 048 |
| `StreamingMinRadius` | 64 | `TechnicalArchitecture.md:161` | très petit pour la caméra de construction et les téléports |
| `StreamingIntegrityMode` | `PauseOutsideLoadedArea` | idem | aucun code ne gère l'écran « jeu en pause » |
| `StreamOutBehavior` | `Opportunistic` | idem | décharge au-delà du rayon, et plus tôt si la mémoire manque |
| `ModelStreamingBehavior`, `EnableSLIMAvatars` | inconnus | place | à lire dans Studio (test T1) |

Carte : ±2 176 × ±2 944 studs. Depuis une vallée de coin, les vallées opposées sont au-delà de 3 072 studs : il y a donc des sorties et des retours de streaming **même sur PS5**. Sur téléphone, le moteur réduit le rayon selon la mémoire : sorties et retours fréquents.

`ModelStreamingMode` posé par le code :
- `Atomic` : bâtiments (`ConstructionService.luau:267`), village, contenu V1, sommet, chalets, décors, dameuse, motoneige, figurants fixes R15 (`CharacterRigService.luau:405`), sapins (`BuildMountain.luau:1364`, un Model par sapin, jusqu'à 3 500).
- `Persistent` : zones (`BuildMountain.luau:1540`), horizon (`:2233`, `LevelOfDetail = Disabled`).
- `PersistentPerPlayer` : vestiges de Steve pour leur propriétaire (`HeritageService.luau:137-141`).
- **Défaut (pièce par pièce)** : plaques (`PadService.luau:226`, `:250`), pistes et remontées (`TrackModels` via SlopeService et LiftService), comptoirs (CounterService), objets de l'arbre (SkillVisualService).
- Crête des chamois, animaux, enfant au forfait, visiteurs, maisons de quartier, sièges du télésiège : **copies locales du client**, donc hors streaming (c'est le code qui doit les ranger au loin).

`RequestStreamAroundAsync` : présent à l'arrivée (`Cinematic/ArrivalLoader.luau:37-47`), avant et pendant les cinématiques (`CinematicController.luau:526-552`, `Cinematic/StreamKeeper.luau:85`, `Heritage/Prestream.luau:28`) et en mode construction (`BuildController.luau:1321-1328`). **Absent** pour le voyage au sommet et pour tous les `PivotTo` du serveur.

### 2.2 Ce qui est déjà bien
- Voile dès la première image (`src/first/LoadingVeil.client.luau`), jamais bloqué (20 s au plus).
- Arrivée : station attendue et préchargée derrière le voile, avec délai max (`ArrivalLoader`, `ArrivalRules`).
- Tous les `WaitForChild` sur le monde ont un délai (`BuildController.luau:804-812`, `TreeSnowController`, `ChimneySmokeController`, `QuarterController`). Les contrôleurs lisent le repère des vallées par attribut (`OriginCFrame`), pas par la pièce `Origin`.
- Sapins : file d'indexation bornée en temps, arrivée et départ suivis (`TreeSnowController.luau:115-203`).
- Vitres et lumières : « sommeil » pendant le streaming (`Utilities/NightGlow.luau`, `VillageLifeController.luau:1101-1129`), corrections de la revue QA du 2026-12-09 présentes.
- Télésiège, files de visiteurs : calculés depuis des attributs, pas depuis des pièces.

## 3. Risques

Gravité : S1 = peut bloquer ou faire quitter le jeu ; S2 = vu souvent, gêne nette ; S3 = mineur ou rare. Effort : temps du Lead, tests unitaires compris, hors Play.

### S1

**C-01 — Réglages de streaming non versionnés, rayon gonflé, mémoire téléphone jamais mesurée (S1 sur téléphone, à confirmer ; S3 sur PS5)**
- Où : `default.project.json` (rien sur Workspace), `tools/studio/BuildMountain.luau:89` et `:2270-2272`, `docs/TechnicalArchitecture.md:161`.
- Constat : une seule mesure existe (PC, une vallée : 9 461 instances, +37 Mo en passant de 1 024 à 3 072). Rien avec 6 stations, rien sur PS5, rien sur téléphone. Un outil ou une main dans Studio peut changer ces valeurs sans que personne le voie.
- Scénario PS5 : serveur plein, 6 stations et villages. Le rayon couvre presque toute la carte : tout est chargé, la mémoire tient sans doute (hypothèse), mais le nombre d'instances et de triangles n'est borné par rien.
- Scénario téléphone : même serveur. La mémoire monte, le moteur réduit le rayon et décharge. Tous les risques S2 et S3 ci-dessous deviennent visibles ; au pire l'application est fermée par le système (hypothèse, non mesuré).
- Correctif : (1) mesurer (tests T1 et T8) ; (2) garde-fou : en Studio, le serveur lit les 6 propriétés sous `pcall` et écrit une ligne `[Streaming]` avec un avertissement si elles diffèrent des valeurs attendues (nouvelle table de `Config/World`) ; (3) décider du rayon après mesure (2 048, repli de DEC-044) ; (4) pilote SLIM (§5).
- Effort : 1 h (garde-fou) + mesures QA 2 h + pilote SLIM 0,5 jour.

### S2

**C-02 — Apparitions après la levée du voile : forêt et décor lointain non attendus**
- Où : `CinematicController.luau:1255-1267` (2 points demandés : l'avatar et 200 studs devant, `Config/Cinematics.luau:249`) ; `ArrivalLoader.luau:58-71` (seuls les Models du dossier `Station` comptent) ; `LoadingVeilRules.luau:50-51` (préchargement : 220 studs, 600 pièces) ; `Config/Cinematics.luau:245` (6 s au plus).
- Scénario PS5 : retour dans une grande station. Le voile se lève, la station est là, mais les sapins (un Model `Atomic` chacun), le haut des pistes et les stations des voisins arrivent par paquets pendant plusieurs secondes.
- Scénario téléphone : pareil en plus long (réseau), avec des maillages gris avant leurs textures.
- Correctif : (a) `arrivalFocus` : ajouter 6 à 8 points dans le champ de la caméra, à 400 et 800 studs, plus le haut de la première piste ; (b) nouvelle condition de `ArrivalRules.LoadStatus` : nombre de sapins présents à moins de 600 studs stable 1 s, dans le même délai max (8 s PS5, 10 s téléphone) ; (c) brume plus dense au lever du voile, éclaircie en 3 à 4 s (`DistantViewRules`) : les arrivées lointaines se font dans la brume ; (d) fondu des arrivées tardives proches (§4).
- Effort : 5 h.

**C-03 — Visiteurs sous le terrain ou en l'air : hauteur fausse gardée en cache**
- Où : `VisitorController.luau:935-936`. Si le rayon ne touche pas le terrain (pas encore chargé), la hauteur de l'`Origin` est utilisée **et mise en cache** ; le cache n'est vidé qu'au changement de vallée ou à saturation (`:922`).
- Scénario PS5 : arrivée dans sa station, le premier instantané des visiteurs arrive avant le terrain du haut de la piste. Les skieurs de ce tronçon glissent à la mauvaise hauteur pendant toute la session (tous passent par les mêmes cases).
- Scénario téléphone : rayon réduit, le cas se répète à chaque zone déchargée puis rechargée.
- Correctif : ne jamais mettre un échec en cache ; figurant rangé tant que le sol manque (nouvel essai à l'instantané suivant). Test : règle pure « échec = pas de cache ».
- Effort : 1 h.

**C-04 — Voyage au sommet (et autres téléports serveur) sans préchargement de l'arrivée**
- Où : `SummitService.luau:1006-1021` (`PivotTo` à mi-fondu), `Config/EconomySummit.luau:94` (fondu de 1 s). Le replat est à environ 1 300 studs. Même schéma : `ValleyService.luau:322-339` (réapparition), `GroomerService.luau:425-455`, `SnowmobileService.luau:391` (motoneige, éteinte aujourd'hui).
- Scénario PS5 : en général sans effet (replat dans le rayon), sauf après un long séjour dans une autre vallée.
- Scénario téléphone : rayon réduit, le replat n'est pas chargé. Le fondu se rouvre sur le vide, le chalet arrive pièce par pièce, ou l'écran « jeu en pause » de Roblox s'affiche (`PauseOutsideLoadedArea`, rayon min 64).
- Correctif : au serveur, `player:RequestStreamAroundAsync(destination.Position, 3)` sous `pcall` avant le `PivotTo` ; côté client, noir tenu jusqu'à un accusé (attribut local) ou 3 s. Une fonction commune `TeleportWithStream` pour tous les téléports de plus de 300 studs (carte, « Y aller », retour de cinématique).
- Effort : 2 h.

**C-05 — Personnages R15 non préchargés : corps gris, puis textures ; bascule blocs → R15**
- Où : `Characters/R15Rig.luau:316` (seules les animations passent par `PreloadAsync`) ; gabarits dans `ReplicatedStorage` (8 apparences avec chemise et pantalon, plus Marcel, Steve, l'inspecteur) ; `VisitorController.luau:1283` (R15 dès que `Count > 0`, sinon ancien corps).
- Scénario PS5 : premiers visiteurs après l'ouverture : corps sans vêtements une fraction de seconde. Sur un serveur neuf (« Jouer seul »), les gabarits sont encore en construction : les visiteurs commencent en blocs puis changent de corps.
- Scénario téléphone : textures en retard de plusieurs secondes.
- Correctif : `PreloadAsync` des gabarits pendant le voile (3 s au plus, non bloquant) ; un figurant n'est montré qu'une fois son gabarit préchargé ; au démarrage, attendre `Count > 0` au plus 5 s avant de montrer la foule.
- Effort : 1,5 h.

**C-06 — Maisons des quartiers : créées d'un coup, bascule sèche, jamais rangées**
- Où : `QuarterController.luau:216-275` (tous les clones d'une vallée dans la même image, jusqu'à 40 maisons × 6 vallées), `:167-198` (échange proche / lointain instantané vers 150 studs), aucune distance de rangement.
- Scénario PS5 : à-coup à l'arrivée des attributs, puis maisons qui changent de forme sous les yeux en motoneige.
- Scénario téléphone : environ 2 400 instances locales toujours présentes (hypothèse : 240 maisons × 10), que le streaming ne décharge pas.
- Correctif : file d'apparition commune (§4), fondu croisé 0,3 s à la bascule, rangement au-delà de 1 500 studs.
- Effort : 3 h.

### S3

| Id | Où | Problème et scénario | Correctif | Effort |
|---|---|---|---|---|
| C-07 | `DistantViewController.luau:138-151`, `:124-136` | Ruban des pistes : une pièce relevée qui sort du streaming est oubliée sans être remise à plat ; à son retour, sa forme relevée devient la forme de base, puis elle est relevée encore. Piste de plus en plus épaisse au loin (PS5 : vallées opposées ; téléphone : souvent). **À vérifier** : dépend de la survie des propriétés locales pendant le streaming (T6). | Remettre à plat sous `pcall` avant d'oublier ; forme de base lue dans des attributs posés par le serveur. | 0,5 h |
| C-08 | `DistantViewController.luau:233`, `:201` | Silhouette du massif : pièces lues une seule fois. Sans effet tant que l'horizon est `Persistent` ; casserait si l'horizon passe en SLIM ou `Atomic`. | Relire si le nombre de pièces change. | 0,5 h |
| C-09 | `UI/PadGuide.luau:420-437`, `PadService.luau:226`, `:250` | Plaques non `Atomic` : si l'anneau n'est pas arrivé à la première lecture, il n'est plus jamais cherché (pas de vert « achetable », pas de lanterne). Plaques du sommet et du village surtout. | `Atomic` sur les plaques (serveur, 2 lignes) et nouvelle recherche tant que l'anneau manque. | 0,5 h |
| C-10 | `TrackModels` (SlopeService, LiftService), CounterService, SkillVisualService | Modèles envoyés pièce par pièce : pylône sans câble, comptoir sans lampe. | `Atomic` pour gares, pylônes, comptoirs, objets de l'arbre ; pas pour les rubans de piste (jusqu'à 320 pièces). | 1 h |
| C-11 | `WildlifeController.luau:224-258`, `ChamoisController.luau:613-647` | Animaux posés et retirés d'un coup (320 / 380 studs) ; crête des chamois posée d'un coup à 420 studs (les chamois, eux, ont un fondu). | Fondu de 0,4 s à la pose et au retrait. | 1 h |
| C-12 | `LightingController.luau:425`, `SchoolController.luau:566`, `VillageDetailsController.luau:343`, `VillageLifeController.luau:1162` | 4 parcours complets de chaque vallée et 4 écoutes `DescendantAdded` par vallée : chaque pièce qui arrive est traitée 4 fois. À-coup au démarrage et aux retours de streaming, surtout sur téléphone (hypothèse : 50 à 150 ms). | Un seul observateur par vallée qui distribue par nom ou par tag, par tranches de 3 ms. | 3 h |
| C-13 | `TreeSnowController.luau:352-357`, `ChimneySmokeController.luau:209` | Sapin déchargé pendant son tremblement : neige pas remise à sa place (même réserve que C-07). Une connexion `ChildAdded` de plus à chaque retour d'un bâtiment. | Remise à l'origine même hors du monde ; connexion gardée et coupée. | 0,5 h |
| C-14 | `Types/StationModels.luau:352`, `StationDecorService.luau:205` | La limite de 2 000 instances par station n'est comptée que pour les décors ; le dossier `Station` entier n'est jamais mesuré. | Compteur `MET_Debug` et attribut de vallée ; alerte au-delà de 2 000. | 1 h |
| C-15 | `ReplicatedStorage.MET_Assets` (place) | Tout ce dossier est envoyé à chaque client à l'entrée, sans streaming : mémoire et temps d'entrée sur téléphone. Taille inconnue. | Mesurer, puis déplacer en `ServerStorage` ce que seul le serveur copie. | 2 à 4 h après mesure |
| C-16 | `LoadingVeilRules.luau:47`, `Config/Cinematics.luau:245` | Délais identiques sur tous les appareils : sur téléphone en réseau lent, le voile se lève sur un monde incomplet. | Délai d'arrivée plus long sur tactile (10 s) et texte « Encore un instant… ». | 1 h |
| C-17 | aucun code | Écran « jeu en pause » de Roblox jamais géré. Acceptable une fois C-04 fait. | Rien, ou rayon min porté à 128 après mesure. | — |

## 4. Apparitions et fondus : proposition

Un seul module client, `Utilities/AppearQueue` (nom proposé), pour tout ce que le client crée (maisons de quartier, animaux, crête, figurants, détails du village) et pour les arrivées tardives proches.

- **Budget par image**, mesuré avec `os.clock()` : 2 ms sur PS5 (image de 16,6 ms), 3 ms sur téléphone (image de 33 ms). Le travail restant passe à l'image suivante.
- **Priorité** : le plus proche de la caméra d'abord, file retriée toutes les 0,25 s ; ce qui est hors du champ de la caméra ou à plus de 600 studs est montré sans fondu (la brume le couvre).
- **Création** : clone sous un dossier détaché, puis un seul rattachement (mesure de la skill : 12,3 ms contre 0,6 ms pour 1 657 pièces).
- **Fondu** : `LocalTransparencyModifier` de 1 à 0 en 0,3 s (jamais `Transparency`, qui écraserait l'aspect du serveur). Au plus 150 pièces en fondu à la fois sur téléphone ; au-delà, affichage direct.
- **« Réduire les mouvements »** : fondu gardé (0,15 s), aucune montée ni rebond.
- **Bascule proche / lointain** : fondu croisé de 0,3 s, avec l'hystérésis déjà en place.

## 5. LOD, lointain et SLIM

- `DistantViewController` fait aujourd'hui trois choses : brume selon le préréglage et la qualité Roblox, ruban des pistes relevé de loin (`:153-175`), masquage local de la silhouette près des replats (`:286-324`). Il ne gère ni les bâtiments ni la forêt.
- LOD faits à la main : maisons de quartier (2 versions), figurants (animés à moins de 140 studs, 12 au plus ; skis cachés au-delà de 160 ; rangés au-delà de 650, `Config/CharacterRigs.luau:636-647`), sièges du télésiège (320 / 750 studs), animaux.
- **Où SLIM aiderait** (doc lue le 2026-12-11) : la forêt (jusqu'à 3 500 Models statiques) et les décors des vallées libres. SLIM garde un maillage simplifié visible quand le modèle est déchargé : on pourrait revenir à un rayon de 1 024 à 1 536. À regrouper par mailles (un Model SLIM pour 30 à 60 sapins) : décision Art + Lead, et `TreeSnowController` devra descendre d'un niveau.
- **Où SLIM ne convient pas** : tout modèle modifié en cours de partie. Chez nous : bâtiments (vitres peintes la nuit), plaques (anneau coloré), rubans de piste (relevés), village (étapes qui sortent de la neige), tout modèle avec Humanoid ou animation. L'horizon est `Persistent` : pas concerné.
- **SLIM pour les avatars** (`Workspace.EnableSLIMAvatars`) : les PNJ en sont exclus, et les avatars modifiés après leur chargement aussi (skis, tenues). Avec 6 joueurs par serveur, gain faible : à laisser par défaut.
- **Réserves** : bêta ; place publié et Team Create obligatoires ; sur une plateforme non prise en charge, un modèle SLIM retombe en `Disabled` (invisible une fois déchargé). **Ne pas réduire le rayon avant d'avoir vu SLIM marcher sur PS5 et sur téléphone.** Tout changement de réglage du place demande l'accord du créateur.

## 6. Préchargement

| Quoi | Aujourd'hui | Proposition |
|---|---|---|
| Station du joueur (maillages, textures) | oui (`ArrivalLoader.luau:72-83`) | garder |
| Décors à 220 studs | oui, 600 pièces, 4 s (`LoadingVeil.client.luau:242-274`) | garder ; 300 pièces sur téléphone |
| Animations R15, enfant, cinématiques | oui (`R15Rig.luau:316`, `KidPassController.luau:390`, `Heritage/AnimationBank.luau:72`) | garder |
| Sons d'interface | oui (`UI/Feedback.luau:1212`) | garder |
| Gabarits R15 (corps, vêtements) | **non** | ajouter (C-05) |
| Modèles copiés par le client près du départ (siège du télésiège, plaques, empreintes) | non | ajouter, par petits lots |

**À ne pas précharger sur téléphone** : le dossier `MET_Assets` entier ; les stations des autres joueurs ; l'arène des coffres et les accessoires des cinématiques avant leur lancement ; les musiques autres que celle en cours ; les maisons de quartier lointaines. Règle : `PreloadAsync` toujours borné (300 instances, 4 s) et jamais bloquant.

## 7. Mémoire (téléphone 2 à 3 Go)

- Budget du projet : 800 Mo visés (`TechnicalArchitecture.md:157`), 1,2 Go au plus (skill de performance). **Aucune mesure sur téléphone à ce jour.**
- Instances : 6 stations × 2 000 + forêt (3 500 sapins × 3 à 4 instances) + décors + copies locales : de l'ordre de 25 000 à 35 000 dans le monde (hypothèse). Au rayon 3 072, un téléphone tente de presque tout charger.
- Textures 1 024 : un jeu de 3 cartes (couleur, normales, rugosité) pèse environ 3 à 4 Mo compressé et jusqu'à 16 Mo non compressé (hypothèse, ordre de grandeur). Compter les jeux uniques ; viser 20 au plus à l'écran sur téléphone, et 512 pour les petits objets.
- À mesurer (T8) : F9 → Memory sur un vrai téléphone, lignes `GraphicsTexture`, `GraphicsMeshParts`, `Instances`, `TerrainVoxels`, après 20 min et un tour des 6 vallées.

## 8. Plan d'action ordonné

| Ordre | Action | Qui | Effort |
|---|---|---|---|
| 1 | T1 et T8 : lire les réglages du place, mesurer PS5 et téléphone | QA + créateur (appareils) | 2 h |
| 2 | C-03 visiteurs, C-05 gabarits R15, C-04 téléports | Lead | 4,5 h |
| 3 | C-01 garde-fou `[Streaming]`, C-14 compteur d'instances | Lead | 2 h |
| 4 | C-02 arrivée élargie et brume de lever de voile | Lead (+ ui-ux pour le texte) | 5 h |
| 5 | `AppearQueue` puis C-06 et C-11 | Lead | 5 h |
| 6 | Lot S3 : C-07, C-09, C-10, C-13, C-16 | Lead | 3,5 h |
| 7 | C-12 observateur unique par vallée | Lead | 3 h |
| 8 | Pilote SLIM sur la forêt (copie de test, accord du créateur), puis décision sur le rayon | Art + Lead + QA | 0,5 jour |
| 9 | Avatar Joint Upgrade (§10), avant le 18 février 2027 | Lead | 1 jour |

Les lots 2 à 4 touchent l'arrivée et les téléports : Play à la fin de chaque lot, relecture QA.

## 9. Tests Play à faire dans Studio

Modifier un réglage du place (rayon, SLIM) demande l'accord du créateur ; le faire sur une copie de test.

- **T1 — Réglages** : barre de commandes, afficher `StreamingEnabled`, `StreamingTargetRadius`, `StreamingMinRadius`, `StreamingIntegrityMode`, `StreamOutBehavior`, `ModelStreamingBehavior`, `EnableSLIMAvatars`, et le `ModelStreamingMode` de `MET_Map.Horizon`, `Zones`, d'un sapin. Noter dans `TechnicalArchitecture.md` §6.
- **T2 — Sorties forcées** : copie de test, rayon cible 256, min 64. Parcourir station → village → sommet → autre vallée → retour. Regarder : plaques (anneau, lanterne), invites, traces de pas, neige des sapins (`LifeTrees*`), fumées, chamois, enfant, file des visiteurs, vitres de nuit. Aucune erreur dans la sortie.
- **T3 — Appareils** : émulateur de Studio, téléphone bas de gamme puis TV 1080p à la manette, qualité graphique 1, 3 puis 10. Relever les lignes `[LoadingVeil]` et `[Arrival]` (durée, `Ready` / `Settled` / `Timeout`).
- **T4 — Réseau** : simulateur réseau (skill `rbx-network-simulator`) : 300 ms, 2 % de pertes, débit bas. Refaire T3 : le voile se lève-t-il sur un monde complet ? Remettre à zéro ensuite.
- **T5 — Visiteurs (C-03)** : rayon 256, station avec une piste longue, rejoindre et regarder le haut de la piste dans les 10 premières secondes. Attendu aujourd'hui : skieurs à la mauvaise hauteur.
- **T6 — Ruban (C-07)** : rayon 512, s'éloigner d'une piste jusqu'à sa disparition, revenir, 3 fois. Comparer l'épaisseur et l'attribut `RibbonLifted`. Tranche la question « une propriété locale survit-elle au streaming ? ».
- **T7 — Sommet (C-04)** : rayon 512, voyage vers le sommet puis retour, 5 fois. Écran « jeu en pause » ? Chalet en morceaux ?
- **T8 — Mémoire** : sur un vrai téléphone et sur PS5 (place de test publié), F9 → Memory au départ, après 20 min, après le tour des 6 vallées. Nombre d'instances par station : `#station:GetDescendants()`.
- **T9 — À-coups** : MicroProfiler à l'arrivée des maisons de quartier, à la pose de la crête, au premier groupe de visiteurs.
- **T10 — SLIM** : sur la copie, 20 sapins regroupés dans un Model en SLIM, rayon 512 ; menu des visualisations, teinte `TranscoderStatus` puis `DataModelState` ; même essai sur PS5 et téléphone.
- **T11 — Deux joueurs** : « Serveur et clients », 2 clients dans deux vallées opposées : ce que chacun voit de la station de l'autre.

Rappel : l'émulateur d'appareils ne simule ni la mémoire ni le processeur d'un téléphone. T8 doit se faire sur un vrai appareil.

## 10. Avatar Joint Upgrade (18 février 2027)

Règle : les avatars R15 passent aux `AnimationConstraint`. Écrire `C0`, `C1`, `Part0` ou `Part1` d'une articulation d'avatar provoque une erreur. Une pose se pose par `joint.Transform`, dans un handler client `PreSimulation`, sauf si `Animator.EvaluationThrottled`. Les rigs Motor6D enregistrés et le R6 ne changent pas.

Source du changement chez nous : `CharacterRigService.luau:119` et `:125` créent les gabarits R15 depuis une `HumanoidDescription`. Après la date, ces gabarits arriveront avec des `AnimationConstraint`, et toutes les copies du client avec eux (visiteurs, Marcel, Steve, inspecteur, enfant, figurants fixes).

| Module | Touché ? | Ce qui casse | À changer |
|---|---|---|---|
| `Characters/R15Rig.luau` | **oui** | `:463-467` et `:599-602` : articulations cherchées par `IsA("Motor6D")` → liste vide ; `Freeze` (`:929-932`) ne remet plus la pose au repos (bras resté levé) et l'écrit hors `PreSimulation` ; `:457-460` lit `hip.Part0` et `hip.C0` → hauteur d'assise par défaut. | Chercher par la propriété `Transform` (comme `SkiFeelController.luau:252-263`) ; hanche lue par les `Attachment` de la contrainte ; remise au repos faite en `PreSimulation`. |
| `Cinematic/MarcelPose.luau` | **oui** | `:42-49` et `:83-88` ne trouvent plus les articulations ; `:101-106` lit `C0` / `C1` ; `:117-133` écrit `Transform` depuis la boucle de rendu des cinématiques (`CinematicController.luau:914`). | Articulations par nom et propriété `Transform` ; chaîne calculée par les `Attachment` ; écriture en `PreSimulation`. |
| `Controllers/KidPassController.luau` | **oui** | Champs typés `Motor6D` (`:136-140`), pris dans le rig R15 ; pose écrite en `PreSimulation` (`:1390`, bon schéma) mais avec un secours en `Heartbeat` (`:1399`). | Type élargi ; retirer le secours `Heartbeat` ; tester `EvaluationThrottled`. La soudure main → forfait (`:529-530`, `:659`, `:669`) est un `Weld` créé par le code : pas concernée. |
| `Cinematic/Heritage/PoseRig.luau` | **à vérifier** | A déjà prévu le cas : remplace chaque `AnimationConstraint` par un `Motor6D` neuf sur la copie (`:61-75`, écrit `Part0`, `Part1`, `C0`, `C1`) ; `Transform` écrit depuis la boucle de rendu (`:185-186`). | Vérifier que ce remplacement reste permis ; sinon poser `Transform` sur les contraintes, en `PreSimulation`. |
| `Controllers/SkiFeelController.luau` | presque prêt | Déjà écrit pour les deux classes, en `PreSimulation` (`:645`). Aucun test de `EvaluationThrottled` dans tout `src/`. | Ajouter ce test. |
| `Services/CharacterRigService.luau` | source | Skis soudés par un `Weld` neuf (`:333-334`) : permis. | Contrôle après la date : classe des articulations des gabarits, ligne dans la sortie. |
| `Characters/VisitorExtras.luau` | non | Aucune écriture d'articulation trouvée. | Rien. |
| `Utilities/RigAccessories.luau`, `StaffOutfits.luau`, `SkiModels.luau` | non | Écrivent `Part0` / `Part1` / `C0` / `C1` sur des `Weld` qu'ils créent, pas sur les articulations de l'avatar. | Rien ; à revoir en Play. |
| `Controllers/VisitorController.luau` (`:309`, `:336`, `:482`, `:661`, `:784`) | non | `C0` de soudures des anciens corps (blocs, modèles de l'Art), pas des R15. | Rien. |
| `Controllers/ChamoisController.luau` (`:337-346`), `WildlifeController` | non | Rigs Motor6D enregistrés (animaux), hors du changement. | Rien. |

Essai conseillé avant la date : activer l'option d'essai de Roblox si Studio la propose (nom à confirmer dans la doc), puis rejouer l'ouverture, le carnet (Marcel), « L'héritage », l'enfant au forfait, une file de télésiège (visiteurs assis) et le ski du joueur. Effort total estimé : 1 jour de Lead, Play compris.

## 11. Limites de cet audit

- Aucun Play, aucune mesure : les coûts et les scénarios sont déduits du code. Les points marqués « à vérifier » ou « hypothèse » doivent passer par les tests du §9.
- Les réglages du place (Workspace, `MET_Map`, `MET_Assets`) ne sont pas dans le dépôt : ils sont cités d'après les documents et les outils, pas lus dans Studio.
- Comportement du moteur non confirmé : survie des propriétés modifiées localement pendant un aller-retour de streaming (C-07, C-13) ; prise en charge de SLIM sur PS5 et téléphone ; SLIM sur des modèles créés par le serveur en cours de partie.
- Les cinématiques (`src/client/Cinematic/`) et l'arène des coffres n'ont été relues que pour le chargement et les articulations.
