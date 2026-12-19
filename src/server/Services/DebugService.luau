--!strict
-- DebugService : outil de playtest réservé à Studio (BindableFunction ServerScriptService.MET_Debug). Propriétaire : lead-luau-developer.
-- Inactif hors Studio : rien n'est créé si RunService:IsStudio() est faux.
-- Une BindableFunction (et non un require) parce que la barre de commande et execute_luau tournent dans un
-- autre contexte Luau que les scripts du jeu : un require y donnerait une AUTRE copie des services.
-- ServerScriptService n'est pas répliqué : aucun client ne voit ni n'appelle cet objet.
-- Les commandes passent par le MÊME chemin que le jeu : EconomyService.Credit / TryDebit (raison "Debug",
-- refusée hors Studio) et ObjectiveService.Complete (prime réelle, une seule fois).
--
-- Usage (contexte Server, partie lancée) : local D = game:GetService("ServerScriptService").MET_Debug
--   D:Invoke("Help")                              -> liste des commandes
--   D:Invoke("Players")                           -> { { name, userId, dataState, cents, currentObjective, ... } }
--   D:Invoke("GetProfile", cible?)                -> { ok, storeName, sessionId, data = profil codé (forme disque) }
--   D:Invoke("Cents", cible?)                     -> { ok, cents, text = "10,00 €", attribute }
--   D:Invoke("Credit", centimes, cible?)          -> EconomyService.Credit(..., "Debug") ; { ok, before, after }
--   D:Invoke("Debit", centimes, cible?)           -> EconomyService.TryDebit(..., "Debug") ; { ok, before, after }
--   D:Invoke("CompleteObjective", id, cible?)     -> ObjectiveService.Complete ; { ok, refusal, before, after }
--   D:Invoke("Objectives", cible?)                -> liste ordonnée { id, reward, done, completedAt } + current
--   D:Invoke("Save", cible?)                      -> { ok, storeName } (PlayerDataService.SaveAsync, yield)
--   D:Invoke("Rejections") / D:Invoke("Anomalies") / D:Invoke("StoreName")
-- Jalon 3 (construction) :
--   D:Invoke("Valley", cible?)                     -> vallée du joueur : index, état, origine, zones, spawn
--   D:Invoke("Valleys")                            -> état des 6 vallées
--   D:Invoke("ForceOpen", on?, cible?)             -> ouverture forcée de la station (Studio ; on = true par défaut)
--   D:Invoke("Place", kind, x, z, rot, cible?)     -> ConstructionService.Place (mêmes contrôles que BuildPlace)
--   D:Invoke("PlaceLegacy", kind, x, z, rot, cible?) -> idem SANS zone d'apparition ni contrôle d'avatar (critère
--                                                    19c : reproduit une station sauvegardée avant la règle, QA C7/C8)
--   D:Invoke("Remove", id, cible?)                 -> ConstructionService.Remove (remboursement réel)
--   D:Invoke("Buildings", cible?)                  -> bâtiments sauvegardés + modèles présents dans Station
--   D:Invoke("Footings", cible?)                   -> bâtiments (Building_*, Plate_*, maisons, gare et buvette) dont le BAS est à plus de
--                                                    0,5 stud du terrain (fondations comprises) : nom, écart, colonnes, position ; lecture seule
--   D:Invoke("PlaceAtSpot", kind, spotId, cible?)  -> B6 : ConstructionService.PlaceAtSpot (mêmes contrôles que BuildAtSpot)
--   D:Invoke("MoveToSpot", id, spotId, cible?)     -> B6 : ConstructionService.Move (gratuit, mêmes contrôles que BuildMove)
--   D:Invoke("PadsUntil", padId|n?, cible?)        -> B6 : achète en série les boutons au sol du Réveil, dans l'ordre du
--                                                    parcours (Config), jusqu'au bouton donné (inclus), n boutons, ou
--                                                    (sans argument) jusqu'au carnet d'Émile (FreeBuildUnlocked) ;
--                                                    crédite juste ce qui manque (raison "Debug") ; sans portée
-- Jalon 4 (piste, téléski, ouverture) :
--   D:Invoke("Slope", x1, z1, x2, z2, x3, z3, ..., cible?) -> SlopeService.Place (points locaux, du haut vers le bas)
--   D:Invoke("Slope", { x1, z1, ... }, cible?)     -> idem avec un tableau plat
--   D:Invoke("SlopeRemove", cible?)                -> SlopeService.Remove de SA piste (remboursement réel)
--   D:Invoke("Lift", bx, bz, tx, tz, genre?, cible?) -> LiftService.Place (gare aval puis gare amont) ; genre "TBar"
--                                                    (défaut) | "Chair" (alpha, lot 2 : télésiège)
--   D:Invoke("LiftRemove", genre?, cible?)         -> LiftService.Remove de SA première remontée (du genre donné)
--   D:Invoke("Station", cible?)                    -> ouverture, piste et téléski (métriques), écarts de liaison
-- Jalon 5 (visiteurs, revenus, réputation, améliorations) :
--   D:Invoke("Visitors", cible?)                   -> état agrégé de la simulation (étapes, files, réputation, €/min ;
--                                                    DEC-162 : welcome, counterSpend, padSeconds)
--   D:Invoke("VisitorsReset", cible?)              -> repart d'un état vide (réputation et étoiles conservées)
--   D:Invoke("VisitorsStep", n, cible?)            -> n pas simulés immédiats (1..3600), bilan exact (déterministe)
--   D:Invoke("TimeScale", n?)                      -> n pas simulés par seconde réelle (0 = pause .. 20 ; sans n : valeur en cours)
--   D:Invoke("Upgrade", id, cible?)                -> ConstructionService.UpgradeAny (même chemin que BuildUpgrade)
--   D:Invoke("Reputation", valeur?, cible?)        -> fixe la réputation (0..100) ; sans valeur : lecture
-- Phase 2 (écran Paramètres) :
--   D:Invoke("Settings", cible?)                   -> réglages enregistrés (forme lisible), attribut Settings,
--                                                    taille compacte en octets ; lecture seule
-- Phase 3 (cinématiques, D12) :
--   D:Invoke("Cinematics", cible?)                 -> cinématiques déjà vues (profil) et attribut CinematicsSeen
--   D:Invoke("CinematicsForget", cible?)           -> oublie les cinématiques vues (CinematicService) : l'arrivée du
--                                                    premier lancement rejoue au prochain chargement (Studio)
-- Phase 3, tranche A (beauté, neige, notes, repère offert) :
--   D:Invoke("Beauty", cible?)                     -> beauté calculée par le serveur : lieux, station, décorations
--                                                    comptées par lieu, attributs, terme Beauté, part de 2e tasse
--   D:Invoke("Snow", cible?)                       -> neige de la piste des visiteurs (tronçons, moyenne, état,
--                                                    terme Neige), notes de service et globale
--   D:Invoke("SetSnow", qualité, cible?)           -> toute la neige de la piste à qualité 0..100 (Studio ; teste le
--                                                    terme Neige et l'objectif « Dame ta piste » avant la dameuse)
-- Phase 3, tranche B (dameuse, construction plus fine) :
--   D:Invoke("PlaceFine", kind, x, z, rot, fineRot, cible?) -> ConstructionService.Place au degré (fineRot 0..14)
--   D:Invoke("Paint", id, c1, c2, c3, cible?)      -> couleurs (0..8) d'un bâtiment ou du téléski, par la VRAIE Remote
--                                                    BuildPaint (Net.DebugDispatch : débit, validation, handler)
--   D:Invoke("Groomer", cible?)                    -> passage en cours (phase, avancement, tronçons, accélérateur,
--                                                    avatar ancré), dernier passage (raison, durée mesurée), neige ;
--                                                    DEC-085 : machine (vitesse, sortie, régulateur, enchaînement),
--                                                    pistes de la session (leg / legs), groomLoss (§8.1 : recette
--                                                    perdue pendant un damage, fenêtre fermée 60 s après la reprise)
--   D:Invoke("GroomerStart", cible?)               -> « Damer la piste » par la VRAIE Remote GroomerStart
--   D:Invoke("GroomerHold", secondes, cible?)      -> accélérateur maintenu n s par la VRAIE Remote GroomerDrive
--                                                    (une intention toutes les 0,2 s, puis relâché)
--   D:Invoke("GroomerExit", cible?)                -> sortie par la VRAIE Remote GroomerExit
--   D:Invoke("GroomerNight", s?, remontées?, cible?) -> 2026-12-09 : nuit forcée (>= 150 s devant soi), remontées
--                                                    laissées en marche (défaut, Studio), départ par la VRAIE Remote,
--                                                    accélérateur maintenu s secondes si s > 0 ; mesures dans `motion`
--   D:Invoke("Snowmobile", cible?)                 -> motoneige (DEC-097 point 12) : drapeau, dérogation, niveau,
--                                                    balade en cours (vitesse, effet, pas max), dernière balade
--   D:Invoke("SnowmobileOn", on?, cible?)          -> Studio : dérogation du joueur (drapeau et déblocage ignorés)
--   D:Invoke("SnowmobileStart" | "SnowmobileExit", cible?) -> par les VRAIES Remotes
--   D:Invoke("SnowmobileDrive", gâchette, direction, s, cible?) -> intentions par la VRAIE Remote pendant s secondes
--   D:Invoke("SnowmobileStats", bonus, "Passenger,Climb", cible?) -> QA M3 : données de glisse imposées (bonus 0..0,25 ;
--                                                    capacités séparées par des virgules) ; bonus nil = celles de
--                                                    l'objet équipé (collection)
--   D:Invoke("SnowmobileBoard", conducteur, cible?) -> QA M3 : la cible monte derrière ce conducteur (UserId ou nom),
--                                                    par la VRAIE Remote SnowmobileBoard
--   D:Invoke("SnowmobileSeat", ouverte, cible?)    -> le conducteur ouvre ou ferme sa place (VRAIE Remote)
--   D:Invoke("SnowmobileSkin", id?, cible?)        -> Studio : habillage imposé au PROCHAIN départ (SnowmobFlames,
--                                                    SnowmobChrome, SnowmobEmber, SnowmobileAurora, SnowmobPioneer… ;
--                                                    nil = profil)
--   D:Invoke("SnowmobileAbility", cible?)          -> capacité de l'habillage (élan, klaxon) par la VRAIE Remote
--   D:Invoke("SnowmobileEquip", id?, cible?)       -> écran des habillages : choix SAUVEGARDÉ par la VRAIE Remote
--                                                    SnowmobileSkinEquip ("Origin", SnowmobFlames… ; nil = automatique)
--   D:Invoke("Snowballs", cible?)                  -> QA m12 : boules de neige (drapeau, dérogation, zone, refus comptés)
--   D:Invoke("SnowballsOn", on?, cible?)           -> Studio : dérogation du joueur (drapeau Snowballs ignoré)
--   Collection v6 (B8 à B10, DEC-097 point 30) : ChestsOn, BagOn, RenownOn, Collection, GiveChests, GiveItem, Shards,
--   ChestPity, ChestRig, ChestOpen, Serials, SerialsOffline, SerialRetry : voir Services/CollectionDebug.
--   Classements (lot G6) : LeaderboardsOn, Leaderboards, LeaderboardsWrite, LeaderboardsRead : voir
--   Services/LeaderboardService (Studio + store _DEV ou mémoire).
--   Modèles de station (DEC-098) : ModelsOn, Models, ModelAdopt, DecorSet, DecorClear, DecorAuto : voir
--   Services/StationModelDebug.
-- DEC-099 (animation) : ChairRide, ChairBoard (Services/ChairRideService) ; CompanionsOn, Companion
--   (Services/CompanionService).
--   D:Invoke("RaceSim", on?, cible?)               -> QA M2 : course simulée (RaceService.DebugSetRacing, Studio) :
--                                                    motoneige rangée, boules bloquées pour ce coureur seulement (m9)
--   Passage complet (critère 3) : SetSnow 0 ; GroomerStart ; GroomerHold 70 ; attendre ~65 s ; Groomer
--   (lastRun.completedAfter ≈ 62,7 s pour 316 m ; Snow : tous les tronçons à 100). Garage : 2 étoiles
--   (Reputation 80 si besoin), Place Groomer x z rot.
-- Vestiges d'Émile et histoire (GDD v1.4 §11, schéma v7) :
--   D:Invoke("HeritageCinematic", { skipAt = 3, slowAudio = true, aspect = "4:3", short = false, anims = false }, cible?)
--                                                  -> joue « L'héritage d'Émile » sans la quête (rien n'est écrit) ;
--                                                    { real = true } : chemin réel (déjà vu + sauvegarde, puis ordre)
--                                                    { standIn = true } : copie locale du téléski restauré sur la
--                                                    ligne fixe (nouveau début, avant l'accord du téléski)
--   D:Invoke("HeritagePrepare", cible?)            -> préchargement (étape 2 de la quête)
--   D:Invoke("HeritageBolt", cible?)               -> U1 : dernier boulon serré par la VRAIE Remote (Net.DebugDispatch) :
--                                                    téléski restauré, lanternes, cinématique (plaque TBar6 requise)
--   D:Invoke("RepairLift", cible?)                 -> DEC-145 (Studio) : réparation du téléski SANS contrôle de distance
--                                                    (nouveau début : après le café) : cinématique, puis téléski accordé
--   D:Invoke("HeritageBoltReset", cible?)          -> U1 : oublie « Heritage » vu (le bouton revient si TBar6 est payée ;
--                                                    le téléski repasse non restauré au prochain rafraîchissement)
--   D:Invoke("NextAction", cible?)                 -> U1 : calcule et pose l'action conseillée de la carte « Bon retour »
--                                                    (même sans absence) ; renvoie « genre|identifiant|prix »
--   D:Invoke("HintsReset", cible?)                 -> U1 : oublie les aides du projecteur vues (Hint*) ; effet au
--                                                    prochain rejoin (le client garde l'état de la session)
--   D:Invoke("HeritageProbe", cible?)              -> mesure RMS des 2 morceaux (sortie du client, ≈ 65 s)
--   D:Invoke("Heritage", cible?)                   -> état de chaque vestige (Ruin / Repaired + objet / Cleared),
--                                                    attribut Heritage, modèles présents, position du personnage
--   D:Invoke("HeritageRepair", id, cible?)         -> « Réparer » par la VRAIE Remote HeritageRepair (Net.DebugDispatch)
--   D:Invoke("HeritageClear", id, cible?)          -> « Dégager » par la VRAIE Remote HeritageClear (portée vérifiée)
--   D:Invoke("HeritageSet", id, "Ruin"|"Cleared", cible?) -> force l'état d'un vestige (Studio, sans portée)
--   D:Invoke("HeritageReset", cible?)              -> tous les vestiges en ruine (puis revalidation)
--   D:Invoke("LookSet", clé, version, cible?)      -> DEC-057 (Studio) : version d'apparence forcée d'un genre de décor
--                                                    ("Bench"...) ou d'une installation fixe ("WelcomeSign"), sans prix
--                                                    ni plaque (UpgradeService.DebugSetLook). DEC-058 : plus de clé PNJ
--                                                    ("Visitors", "StaffTickets" -> refus "Invalid")
-- Grand chalet du sommet (DEC-059, lot 1) :
--   D:Invoke("Summit", cible?)                     -> `gc` décodé (découvert, site, blocs, plaques visibles, soirée),
--                                                    sentier ouvert, secondes ouvertes, indice, distance à la pierre
--   D:Invoke("SummitDiscover", cible?)             -> découverte forcée (Studio, sans sentier ni pierre)
--   D:Invoke("SummitBlocks", n, site?, cible?)     -> pose les n premiers blocs SANS débit (Studio ; site 1 = A) ;
--                                                     DONNE L'XP RÉELLE d'un nouvel objet par nouveau bloc (record)
--   D:Invoke("SummitBlocksNoXp", n, site?, cible?) -> idem, SANS XP (records alignés comme au chargement)
--   D:Invoke("SummitVip", cible?)                  -> hôte de la suite VIP tout de suite (bloc Suite requis) : crédit
--                                                     "Customer" RÉEL (argent du profil de test), compteur remis à 0
--   D:Invoke("SummitReset", cible?)                -> grand chalet SEUL remis à zéro (gc = 0, apparition « Base »)
--   D:Invoke("SummitHint", cible?)                 -> réplique de Marcel envoyée tout de suite (Studio)
--   D:Invoke("EarlyMoments", arg?, cible?)        -> U1 : état des 2 moments ; arg nombre = secondes de jeu ajoutées
--                                                  (session, Studio : 1080 -> coffre, 1260 -> navette) ; "reset" = bits effacés
--   D:Invoke("SummitTrail", "on"|"off", cible?)    -> sentier ouvert sans le télésiège d'Émile (Studio)
--   D:Invoke("SummitOpenSeconds", s, cible?)       -> secondes « sentier ouvert » de la session (indice à 1 200 s)
--   D:Invoke("SummitBuy" | "SummitTravel" | "SummitMove" | "SummitParty" | "SpawnChoose", args..., cible?)
--                                                  -> VRAIE Remote (Net.DebugDispatch : débit, validation, contrôles)
--   Chalets 2 et 3 de l'après-chalet (DEC-092, AfterChaletService ; profil jamais remis à zéro) :
--   D:Invoke("AfterChalet", cible?)                -> `ac` décodé (morceaux, styles, plaques, poteaux, modèles posés)
--   D:Invoke("AfterChaletPieces", chalet, n, cible?) -> n premiers morceaux de "Refuge" | "Lake" SANS débit ni XP
--                                                  (Studio ; le Refuge est complété avant le Lac)
--   D:Invoke("AfterChaletReset", cible?)           -> chalets 2 et 3 SEULS remis à zéro (ac = 0)
--   D:Invoke("AfterChaletBuy", chalet, n, cible?)  -> VRAIE Remote PadBuy("<chalet>_<n>") (débit, distance, ordre)
--   D:Invoke("AfterChaletStyle", chalet, side, style, cible?) -> VRAIE Remote ChaletStyle (débit si achat)
--   D:Invoke("Village", cible?)                    -> `vg` décodé (ouvert, plaques, plaques visibles, sites, effets)
--   D:Invoke("VillageOpen", cible?)                -> village ouvert sans les 1 000 clients (Studio)
--   D:Invoke("VillageBuyAll", n?, site?, cible?)   -> pose les n premières plaques (25 par défaut) SANS débit NI XP
--   D:Invoke("VillageReset", cible?)               -> village SEUL remis à zéro (vg = 0 et vl = 0 ; profil intact)
--   D:Invoke("VillageLots", n?, cible?)            -> DEC-068 : pose les n premiers lotissements (0..6, 6 par défaut) SANS
--                                                     débit NI XP, village complet posé d'abord s'il ne l'est pas (Studio)
--   D:Invoke("VillageLotBuy", n, cible?)           -> DEC-068 : achat RÉEL du lotissement n (« Village_Lot<n> », débit, XP)
--   D:Invoke("VillageLevels", n?, cible?)          -> DEC-087 (QA m10) : pose les n premières plaques de niveau des commerces
--                                                     (0..12, 12 par défaut) SANS débit NI XP, village complet d'abord
--                                                     (VillageService.SetLevelsForDebug ; Studio ET store _DEV)
--   D:Invoke("Welcomed", n?, cible?)               -> QA m10 : fixe stats.skiersWelcomed à n (sans n : lecture) pour les
--                                                     plaques « N-ième client » (Studio ET store _DEV ; aucun argent)
--   D:Invoke("VillageBuy", n, site?, cible?)       -> achat RÉEL de la plaque n (PadService.BuyForDebug : débit, XP,
--                                                    tous les contrôles sauf la distance)
--   D:Invoke("VillageMove", bâtiment, site, cible?) -> VRAIE Remote VillageMove (bâtiment 1..5 : Station, Rink,
--                                                    Resto, Inn, Igloo)
-- Lot V1-2 (école de ski, objectif 3e piste, DEC-066) :
--   D:Invoke("V1", cible?)                         -> `v1` décodé, étapes et site par bâtiment, plaques visibles (état,
--                                                    condition), environnement de l'école, primes versées, élèves
--   D:Invoke("V1Steps", "School", n, site?, cible?) -> pose les n premières étapes SANS débit NI XP (site 1 = A, 2 = B,
--                                                    3 = C ; bâtiments : School, AltBar, Treehouse, Hotel, SchoolL2, HotelL2 : l'agrandissement suit le site de son
--                                                    bâtiment de base, qui doit être posé et fini avant)
--   D:Invoke("V1Reset", cible?)                    -> `v1` = 0 (plaques V1 seulement ; primes déjà versées gardées)
--   D:Invoke("V1Night", jour?, cible?)             -> lot V1-4 : paie la nuit de l'hôtel TOUT DE SUITE (hôtel fini, station
--                                                    ouverte, une seule paie par `jour` ; sans jour : un jour neuf)
--   D:Invoke("V1Buy", "V1_School1_A", cible?)      -> achat RÉEL (PadService.BuyForDebug : débit, XP, prime, tous les
--                                                    contrôles sauf la distance)
-- Lot V1-3 bis (coffre de la cabane et chocolat d'Émile) :
--   D:Invoke("Chest", cible?)                      -> cabane finie ?, coffre (places), jour du chocolat, prêt ?, dans la cabane ?
--   D:Invoke("ChestStore", id, cible?)             -> VRAIE Remote DecorStore (cabane finie, décoration de la station)
--   D:Invoke("ChestRestore", place, x, z, cran, cible?) -> VRAIE Remote DecorRestore (repose GRATUITE, x et z locaux)
--   D:Invoke("Chocolate", "now"|"reset", cible?)   -> "now" : donne le chocolat (Vitesse x2 de 5 min) sans présence ;
--                                                    "reset" : le chocolat d'aujourd'hui redevient disponible
-- Lot V1-5 (« Jouer seul », téléportation ; refusée proprement dans Studio) :
--   D:Invoke("Solo", cible?)                       -> état de SoloService (serveur privé ?, demande en cours, délais)
--   D:Invoke("SoloPlay", cible?)                   -> VRAIE Remote SoloPlay (Studio : refus lisible « Studio »)
--   D:Invoke("PublicJoin", cible?)                 -> VRAIE Remote PublicJoin (idem)
-- Lot V1-G (Guide des Neiges simple, DEC-067) :
--   D:Invoke("Guide", cible?)                      -> horloge (note, meilleur, compte, visite en cours, rattrapage),
--                                                    dernière note de la session, APERÇU de la note de l'état actuel
--   D:Invoke("GuideVisit", cible?)                 -> commence une visite tout de suite (3 min ouvertes)
--   D:Invoke("GuideEnd", cible?)                   -> termine la visite tout de suite : note, flocons et prime RÉELS
--   D:Invoke("GuideSkip", secondes, cible?)        -> avance l'horloge de n secondes OUVERTES (rien station fermée)
--   D:Invoke("GuideSet", f?, b?, n?, cible?)       -> fixe note, meilleur niveau, secondes avant visite (aucune prime)
--   D:Invoke("GuideMission", "on"|"off"|"auto", cible?) -> mission 4.2 forcée ouverte / fermée / rendue à l'histoire
-- Lot V1-1 (gains hors ligne, DEC-066) :
--   D:Invoke("Offline", cible?)                    -> `away` en mémoire, référence courante, règlement du chargement,
--                                                    aperçu (SANS versement) pour 4 min, 1 h, 3 h ; `v1` décodé
--   D:Invoke("RenownDryRun", cible?)              -> courbe B (DEC-093) : SIMULE la bascule EconomyRenown.Enabled = true
--                                                    sur le profil chargé, EN LECTURE SEULE (rien n'est écrit, ni en
--                                                    mémoire ni dans le DataStore) : migration v17 -> v18 (avant/après,
--                                                    t équivalent, facteur, prix payés), palier, 2e passage
--                                                    (idempotence), restauration par la copie, tailles JSON ; refusé
--                                                    hors store "_DEV" ou en mémoire (PlayerDataService.CanResetProfile)
--   D:Invoke("RenownJson")                          -> courbe B : aller-retour JSONEncode / JSONDecode de 9e15, 2^53 - 1 et
--                                                    du plus gros cumul de la table ; tostring ; Format.MoneyShort
--   D:Invoke("OfflineSimulate", secondes, cible?)  -> règlement RÉEL d'une absence simulée (crédit "Offline", Notice,
--                                                    attributs) : l'argent reste dans le profil DEV après "Save"
--   D:Invoke("Story", cible?)                      -> missions, trouvailles, anti-malchance, souvenirs, secondes
--                                                    ouvertes, revenu récent (fenêtre), plafond D11
--   D:Invoke("StoryComplete", mission, cible?)     -> réussit une mission comme en jeu (trouvaille tirée et versée)
--   D:Invoke("StoryAck", id?, cible?)              -> accusé de cinématique par la VRAIE Remote CinematicSeen
--                                                    (défaut "FirstGlow" : sans effet si la 1.3 n'est pas ouverte)
--   D:Invoke("StoryReset", cible?)                 -> histoire vide, secondes ouvertes à 0 (Studio)
-- Skis du joueur (DEC-089 point 3, DEC-090) :
--   D:Invoke("Skis", on?, cible?)                  -> donne (on = true, défaut) ou retire le don de debug des skis
--                                                    (en mémoire, Studio) ; un don rejoue la scène (Remote SkisGift).
--                                                    Possession réelle : "StoryComplete", "Ch02M3"
--   D:Invoke("SkisState", cible?)                  -> possession, mode, plafond, sol lu par le serveur, attributs,
--                                                    WalkSpeed et anomalies du contrôle de vitesse
--   D:Invoke("SkisFeel", reset?, cible?)           -> DEC-094 : sauts vus par le serveur, plus grande hauteur au-dessus
--                                                    du dernier appui, envols trop hauts (limite), anomalies de vitesse
--                                                    et de hauteur ; reset = true remet les compteurs à zéro. Mesures
--                                                    du client (rotation max, inclinaison max, sauts, animations) :
--                                                    attributs locaux SkiFeel* du Player (Explorer en vue Client)
-- Alpha, lot 1 (socle technique : schéma v8, cycle jour / nuit, verrou, Remotes de l'alpha) :
--   D:Invoke("Alpha", cible?)                      -> champs v8 du profil (forme disque), taille JSON du profil
--   D:Invoke("DayCycle")                           -> état du cycle (jour, phase, secondes restantes, heure), attributs
--   D:Invoke("DayCycleSkip", secondes)             -> décale l'horloge du cycle (Studio ; 0 = heure réelle)
--   D:Invoke("SessionRelease")                     -> libération du verrou par MessagingService (activée ?, compteurs)
--   D:Invoke("AlphaGate", nom?, args..., cible?)   -> refus "Unavailable" : compteurs ; avec un nom, appelle la VRAIE
--                                                    Remote (Net.DebugDispatch : débit, validation, refus)
-- Alpha, lot 2 (domaine agrandi) :
--   D:Invoke("Domain", cible?)                     -> pistes et remontées valides, déblocages (refus de la prochaine
--                                                    piste, du téléski, du télésiège et condition manquante), lignes
--                                                    de ski, attractivité, forfait, plafond de visiteurs, files
-- Avant le premier test du propriétaire :
--   D:Invoke("ResetProfile", cible?)              -> profil NEUF (PlayerDataService.ResetAllForDebug : tout le profil,
--                                                    temps de jeu, sessions, réglages et accueil compris ; 10 € versés
--                                                    une fois (Economy.StartingBalance), station vide, objectifs
--                                                    vides, réputation 40, 0 étoile, 0 cadeau, visiteurs vidés,
--                                                    vestiges en ruine, histoire vide),
--                                                    modèles détruits, sauvegarde ; refusé si le store n'est ni
--                                                    "_DEV" ni en mémoire (PlayerDataService.CanResetProfile)
-- Nouveau début (lot 1, DEC-137) :
--   D:Invoke("NewStart", on?, reset?, cible?)      -> Studio ET store _DEV : allume (true) ou éteint (false) le nouveau
--                                                    début POUR LA SESSION (attribut ReplicatedStorage MET_NewStart, jamais
--                                                    sauvegardé ; Features.NewStart inchangé) ; Spawn des vallées, guichet,
--                                                    panneau, vestiges et décors de l'arbre reposés ; reset = true : profil
--                                                    NEUF d'abord (comme ResetProfile) puis réapparition ; nil : lecture.
--                                                    reset = true REFUSÉ hors profil d'essai (TrialProfileRules) : le
--                                                    vrai profil player_<UserId> n'est jamais effacé par cette commande.
--                                                    Depuis le 2026-12-11 (Features.NewStart allumé), « false » éteint
--                                                    vraiment pour la session (ancien début, ancien profil)
-- Profil d'essai (2026-12-11, Utilities/TrialProfileRules) :
--   D:Invoke("TrialProfile", on?, cible?)          -> Studio ET store _DEV ou mémoire. true : repère trialmode_<UserId>
--                                                    allumé (nouvel essai), déconnexion ; au Play suivant, profil NEUF sur
--                                                    la clé trial_<UserId>_<n> (player_<UserId> ni lu ni écrit, session
--                                                    nil). false : repère éteint, déconnexion si essai ; au Play suivant,
--                                                    vrai profil. nil : lecture (essai ?, clé chargée)
-- Mesure de la base, achat par achat (2026-12-14, Services/MeasureDebug ; Studio ET profil d'essai seulement) :
--   D:Invoke("MeasureBase", liste, opts?, cible?) -> rejoue la liste d'achats (table de clés de Types/Mult, ou TEXTE CSV
--                                                    collé tel quel : docs/design/trajectoire_A_25min.csv) par les VRAIS
--                                                    chemins du serveur (UpgradeService, ConstructionService, LiftService
--                                                    .PlaceOnLine, CrewService, PadService.BuyForDebug pour V1/GC/AC/VIL/
--                                                    VLV/LOT, PadsUntil pour CARNET) en créditant le prix manquant
--                                                    ("Debug"), puis VisitorsStep (opts.steps = 600 pas de chauffe,
--                                                    opts.window = 120 pas mesurés, TimeScale 0 pendant la mesure) ;
--                                                    { rows = { { key, ok, refusal, base, factor, shown, … } }, csv } et
--                                                    une ligne « [Measure] » CSV par achat. Hors échelle dans la même liste :
--                                                    "PADS:<bouton|n|Notebook>", "SLOPE:x1,z1,…", "OBJ:<id>", "STEP:<n>" ;
--                                                    "Slope2" -> "Skipped" (à tracer avant : "Slope"). Refusé si la session
--                                                    n'est pas un profil d'essai (TrialProfileRules) : player_<UserId>
--                                                    n'est jamais écrit.
--   Avec des coordonnées en vararg, un nombre IMPAIR d'arguments numériques veut dire que le dernier est un UserId.
-- cible (TOUJOURS en dernier) : UserId (number), nom (string), Player, ou nil = premier joueur présent.
-- Montants en CENTIMES entiers (18000 = 180,00 €). Chaque réponse est une table { ok: boolean, error: string?, ... } ;
-- aucune erreur n'est levée vers l'appelant.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local ClientContract = require(ReplicatedStorage.Shared.Types.ClientContract)
local Footings = require(ReplicatedStorage.Shared.Utilities.Footings)
local VillageConfig = require(ReplicatedStorage.Shared.Config.Village)
local DomainRules = require(ReplicatedStorage.Shared.Utilities.DomainRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Format = require(ReplicatedStorage.Shared.Utilities.Format)
local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local HeritageRules = require(ReplicatedStorage.Shared.Utilities.HeritageRules)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local Net = require(ReplicatedStorage.Shared.Net)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)

local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local World = require(ReplicatedStorage.Shared.Config.World)

local StationRules = require(ReplicatedStorage.Shared.Utilities.StationRules)
local BeautyRules = require(ReplicatedStorage.Shared.Utilities.BeautyRules)
local SnowRules = require(ReplicatedStorage.Shared.Utilities.SnowRules)
local PadRules = require(ReplicatedStorage.Shared.Utilities.PadRules)
local SpotlightRules = require(ReplicatedStorage.Shared.Utilities.SpotlightRules)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local OfflineRules = require(ReplicatedStorage.Shared.Utilities.OfflineRules)
local V1Save = require(ReplicatedStorage.Shared.Utilities.V1Save)

local AfterChaletService = require(script.Parent.AfterChaletService)
local AlphaGateService = require(script.Parent.AlphaGateService)
local BeautyService = require(script.Parent.BeautyService)
local CinematicService = require(script.Parent.CinematicService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local DailyGiftService = require(script.Parent.DailyGiftService)
local HeritageCinematic = require(script.Parent.HeritageCinematic)
local NextActionService = require(script.Parent.NextActionService)
local ConstructionService = require(script.Parent.ConstructionService)
local DayCycleService = require(script.Parent.DayCycleService)
local EconomyService = require(script.Parent.EconomyService)
local GroomerService = require(script.Parent.GroomerService)
local HeritageService = require(script.Parent.HeritageService)
local LiftService = require(script.Parent.LiftService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SettingsService = require(script.Parent.SettingsService)
local SlopeService = require(script.Parent.SlopeService)
local StationService = require(script.Parent.StationService)
local StoryService = require(script.Parent.StoryService)
local ValleyService = require(script.Parent.ValleyService)
local VisitorService = require(script.Parent.VisitorService)
local ProgressService = require(script.Parent.ProgressService)
local PadService = require(script.Parent.PadService)
local UpgradeService = require(script.Parent.UpgradeService)
local SummitService = require(script.Parent.SummitService)
local EarlyMomentService = require(script.Parent.EarlyMomentService)
local VillageService = require(script.Parent.VillageService)
local V1Service = require(script.Parent.V1Service)
local OfflineService = require(script.Parent.OfflineService)
local SoloService = require(script.Parent.SoloService)
local TreehouseService = require(script.Parent.TreehouseService)
local GuideService = require(script.Parent.GuideService)
local GuideSeenService = require(script.Parent.GuideSeenService)
local SignatureService = require(script.Parent.SignatureService)
local SkillVisualService = require(script.Parent.SkillVisualService)
local CounterService = require(script.Parent.CounterService)
local HandsOnService = require(script.Parent.HandsOnService)
local ObjectivesBookService = require(script.Parent.ObjectivesBookService)
local NewStartService = require(script.Parent.NewStartService)
local FeatureGate = require(script.Parent.FeatureGate)
local HandsOnOpeningRules = require(ReplicatedStorage.Shared.Utilities.HandsOnOpeningRules)
local NewStartLayout = require(ReplicatedStorage.Shared.Utilities.NewStartLayout)
local TrialProfileRules = require(ReplicatedStorage.Shared.Utilities.TrialProfileRules)
local MovementService = require(script.Parent.MovementService)
local SkiService = require(script.Parent.SkiService)
local SnowmobileService = require(script.Parent.SnowmobileService)
local SnowballService = require(script.Parent.SnowballService)
local CollectionDebug = require(script.Parent.CollectionDebug)
local MeasureDebug = require(script.Parent.MeasureDebug)
local QuestService = require(script.Parent.QuestService)
local LeaderboardService = require(script.Parent.LeaderboardService)
local StationModelDebug = require(script.Parent.StationModelDebug)
local EveningService = require(script.Parent.EveningService)
local ItemsV7Service = require(script.Parent.ItemsV7Service)
local VisitorHitService = require(script.Parent.VisitorHitService)
local WornV7Service = require(script.Parent.WornV7Service)
local ChairRideService = require(script.Parent.ChairRideService)
local CompanionService = require(script.Parent.CompanionService)
local RaceService = require(script.Parent.RaceService)
local RepairLiftService = require(script.Parent.RepairLiftService)
local RegionPolicyService = require(script.Parent.RegionPolicyService)
local RobuxShopService = require(script.Parent.RobuxShopService)
local TelemetryService = require(script.Parent.TelemetryService)
-- DEC-148 (A1, A7, A8) : notifications, groupe Roblox, tests A/B.
local CommunityService = require(script.Parent.CommunityService)
local ExperimentService = require(script.Parent.ExperimentService)
local LookRules = require(ReplicatedStorage.Shared.Utilities.LookRules)
local EconomyRenown = require(ReplicatedStorage.Shared.Config.EconomyRenown)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local RenownTier = require(ReplicatedStorage.Shared.Utilities.RenownTier)
local Renown = require(ReplicatedStorage.Shared.Types.Renown)

local BINDABLE_NAME = "MET_Debug"

local ATTR = ClientContract.PlayerAttributes

-- Réponses : tables simples (copiées par la BindableFunction). `any` : formes différentes selon la commande.
type Reply = { [string]: any }

local DebugService = {}

local function resolvePlayer(target: unknown): Player?
	if target == nil then
		return Players:GetPlayers()[1]
	end
	if typeof(target) == "number" then
		return Players:GetPlayerByUserId(target)
	end
	if typeof(target) == "string" then
		local found = Players:FindFirstChild(target)
		return if found and found:IsA("Player") then found else nil
	end
	if typeof(target) == "Instance" and target:IsA("Player") then
		return target
	end
	return nil
end

local function noPlayer(target: unknown): Reply
	return { ok = false, error = `joueur introuvable : {tostring(target)}` }
end

local function balanceOf(player: Player): number?
	return EconomyService.GetBalance(player)
end

local COMMANDS: { [string]: (...unknown) -> Reply } = {}

COMMANDS.Help = function(): Reply
	return {
		ok = true,
		commands = {
			"Help",
			"Players",
			"GetProfile [cible]",
			"Cents [cible]",
			"Credit <centimes> [cible]",
			"Debit <centimes> [cible]",
			"CompleteObjective <id> [cible]",
			"Objectives [cible]",
			"Save [cible]",
			"Rejections",
			"Anomalies",
			"PlayEvents",
			"SkillVisuals [cible]",
			"SignatureReset [cible]",
			"RenownDryRun [cible]  (courbe B : bascule simulée en lecture seule, store _DEV)",
			"RenownJson  (courbe B : aller-retour JSON des grands montants)",
			"StoreName",
			"Valley [cible]",
			"Valleys",
			"ForceOpen [true|false] [cible]",
			"Place <kind> <x> <z> <rot> [cible]",
			"PlaceLegacy <kind> <x> <z> <rot> [cible] (sans zone d'apparition ni avatar : ancienne sauvegarde)",
			"Remove <id> [cible]",
			"Buildings [cible]",
			"Footings [cible]  (bâtiments dont le bas flotte à plus de 0,5 stud du terrain)",
			"Slope <x1> <z1> <x2> <z2> <x3> <z3> ... [cible]  (ou Slope {x1, z1, ...} [cible])",
			"SlopeRemove [cible]",
			"Lift <bx> <bz> <tx> <tz> [cible]",
			"LiftRemove [cible]",
			"Station [cible]",
			"Visitors [cible]",
			"VisitorsReset [cible]",
			"VisitorsStep <n> [cible]",
			"TimeScale [n]",
			"Upgrade <id> [cible]",
			"Reputation [valeur] [cible]",
			"Settings [cible]",
			"Cinematics [cible]",
			"CinematicsForget [cible] [id] (id seul : n'oublie que cette cinématique)",
			"Beauty [cible]",
			"Snow [cible]",
			"SetSnow <qualité 0..100> [cible]",
			"PlaceFine <kind> <x> <z> <rot> <fineRot 0..14> [cible]",
			"Paint <id> <c1> <c2> <c3> [cible]  (0 = couleur d'origine, 1..8 = palette)",
			"Groomer [cible]",
			"GroomerStart [cible]",
			"GroomerHold <secondes> [cible]",
			"GroomerExit [cible]",
			"GroomerNight [secondesAccélérateur] [remontéesEnMarche=true] [cible]",
			"Snowmobile [cible]",
			"SnowmobileOn [true|false] [cible]  (Studio : drapeau et déblocage ignorés pour ce joueur)",
			"SnowmobileStart [cible]  (VRAIE Remote)",
			"SnowmobileDrive <gâchette -1..1> <direction -1..1> <secondes> [cible]  (VRAIE Remote)",
			"SnowmobileExit [cible]  (VRAIE Remote)",
			'SnowmobileStats <bonus|nil> <"Passenger,Climb"> [cible]  (Studio : données de glisse imposées)',
			"SnowmobileBoard <conducteur> [cible]  (VRAIE Remote)",
			"SnowmobileSeat <true|false> [cible]  (VRAIE Remote)",
			"SnowmobileSkin <id|nil> [cible]  (Studio : habillage imposé au prochain départ)",
			"SnowmobileAbility [cible]  (VRAIE Remote : élan des flammes et de la braise, klaxon de la chromée)",
			"SnowmobileEquip <Origin|id|nil> [cible]  (VRAIE Remote : habillage choisi, sauvegardé, prochain départ)",
			"Snowballs [cible]",
			"SnowballsOn [true|false] [cible]  (Studio : drapeau Snowballs ignoré pour ce joueur)",
			"RaceSim [true|false] [cible]  (Studio : course simulée, égalité et boules bloquées)",
			'HeritageCinematic { skipAt = 1..6, slowAudio = true, aspect = "4:3" | "16:9" | "19.5:9", short = true, anims = true, standIn = true, real = true } [cible]',
			"HeritagePrepare [cible]",
			"HeritageBolt [cible]  (VRAIE Remote : réparation jouée, U1)",
			"RepairLift [cible]  (Studio, DEC-145 : réparation du téléski sans distance -> cinématique -> téléski)",
			"HeritageBoltReset [cible]  (Studio : oublie « Heritage » vu)",
			"NextAction [cible]  (U1 : action conseillée de la carte Bon retour)",
			"HintsReset [cible]  (U1 : oublie les aides du projecteur, effet au rejoin)",
			"HeritageProbe [cible]",
			"Heritage [cible]",
			"HeritageRepair <id> [cible]",
			"HeritageClear <id> [cible]",
			"HeritageSet <id> <Ruin|Cleared> [cible]",
			"HeritageReset [cible]",
			"LookSet <clé> <version 1..3> [cible]",
			"Summit [cible]",
			"SummitDiscover [cible]",
			"SummitBlocks <n 0..11> [site 1|2] [cible]  (donne l'XP réelle des nouveaux blocs)",
			"SummitBlocksNoXp <n 0..11> [site 1|2] [cible]  (sans XP)",
			"SummitVip [cible]  (crédit Customer réel)",
			"SummitReset [cible]",
			"SummitHint [cible]",
			"EarlyMoments [secondes de jeu en plus | reset] [cible]  (U1 : coffre de Marcel, navette ; Studio)",
			"SummitTrail <on|off> [cible]",
			"SummitOpenSeconds <secondes> [cible]",
			"SummitBuy <bloc 1..11> <site 1|2> [cible]",
			"SummitTravel <Up|Down> [cible]",
			"SummitMove <site 1|2> [cible]",
			"SummitParty [cible]",
			"SpawnChoose <Base|Summit|Chalet> [cible]",
			"AfterChalet [cible]",
			"AfterChaletPieces <Refuge|Lake> <n> [cible]  (sans débit ni XP)",
			"AfterChaletReset [cible]  (chalets 2 et 3 seuls)",
			"AfterChaletBuy <Refuge|Lake> <n> [cible]  (vraie Remote PadBuy, distance comprise)",
			"AfterChaletStyle <Refuge|Lake> <Ext|Int> <1..3> [cible]  (vraie Remote ChaletStyle)",
			"Village [cible]",
			"VillageOpen [cible]",
			"VillageBuyAll [n 0..25 = 25] [site 1|2] [cible]  (sans débit ni XP)",
			"VillageReset [cible]  (village seul, profil intact)",
			"VillageLots [n 0..6 = 6] [cible]  (DEC-068 : sans débit ni XP, village complet d'abord)",
			"VillageLotBuy <n 1..6> [cible]  (DEC-068 : débit et XP réels, dans l'ordre)",
			"VillageLevels [n 0..12 = 12] [cible]  (DEC-087 : niveaux des commerces sans débit ni XP, store _DEV)",
			"Welcomed [n] [cible]  (clients accueillis : lecture, ou fixés à n ; store _DEV)",
			"VillageBuy <n 1..25> [site 1|2] [cible]  (débit et XP réels)",
			"VillageMove <bâtiment 1..5> <site 1|2> [cible]",
			"Chest [cible]  (cabane : coffre, jour du chocolat, présence)",
			"ChestStore <id> [cible]  (VRAIE Remote DecorStore)",
			"ChestRestore <place> <x> <z> <cran> [cible]  (VRAIE Remote DecorRestore, gratuit)",
			"Chocolate <now|reset> [cible]  (chocolat d'Émile : Vitesse x2 de 5 min)",
			"Solo [cible]  (état de « Jouer seul »)",
			"SoloPlay [cible]  (VRAIE Remote SoloPlay : refusée dans Studio)",
			"PublicJoin [cible]  (VRAIE Remote PublicJoin : refusée dans Studio)",
			"Offline [cible]  (lecture seule, aperçus sans versement)",
			"OfflineSimulate <secondes> [cible]  (versement RÉEL dans le profil)",
			"Guide [cible]  (Guide des Neiges : horloge, note en cours, aperçu de la note, sans rien changer)",
			"GuideVisit [cible]  (commence une visite maintenant)",
			"GuideEnd [cible]  (termine la visite maintenant : note et prime RÉELLES)",
			"GuideSkip <secondes ouvertes> [cible]",
			"GuideSet <flocons|nil> [meilleur|nil] [secondes avant visite|nil] [cible]  (aucune prime)",
			"GuideMission <on|off|auto> [cible]  (mission 4.2 forcée pour le rattrapage)",
			"Story [cible]",
			"StoryComplete <mission> [cible]",
			"StoryAck [id = FirstGlow] [cible]",
			"StoryReset [cible]",
			"Skis [on = true] [cible]  (don de debug des skis d'Émile, en mémoire ; rejoue la scène)",
			"SkisState [cible]",
			"SkisFeel [reset = false] [cible]  (sauts et hauteur vus par le serveur ; client : attributs SkiFeel*)",
			"Alpha [cible]",
			"DayCycle",
			"DayCycleSkip <secondes>",
			"SessionRelease",
			"AlphaGate [nom] [arguments...] [cible]",
			"ResetProfile [cible]",
			"NewStart [true|false|nil] [reset=false] [cible]  (Studio + store _DEV : nouveau début pour la session ; reset = profil neuf, profil d'essai seulement)",
			"TrialProfile [true|false|numéro|nil] [cible]  (Studio + store _DEV : essai neuf, ou ancien essai retrouvé par son numéro, au Play suivant ; vrai profil jamais touché)",
			"Refonte [cible]",
			"Level <n> [cible]",
			"ServeTicket [n] [cible]",
			"PlaceAtSpot <kind> <spotId> [cible]",
			"MoveToSpot <id> <spotId> [cible]",
			"PadsUntil [padId|n = Notebook] [cible]  (boutons du Réveil en série, crédit automatique)",
		},
	}
end

COMMANDS.Players = function(): Reply
	local list = {}
	for _, player in Players:GetPlayers() do
		table.insert(list, {
			name = player.Name,
			userId = player.UserId,
			dataState = player:GetAttribute(ATTR.DataState),
			cents = player:GetAttribute(ATTR.Cents),
			currentObjective = player:GetAttribute(ATTR.CurrentObjective),
			objectivesCompleted = player:GetAttribute(ATTR.ObjectivesCompleted),
			valleyIndex = ValleyService.GetValleyIndex(player),
			stationOpen = StationService.IsOpen(player),
			reputation = player:GetAttribute(ATTR.Reputation),
			stars = player:GetAttribute(ATTR.Stars),
			giftsPending = player:GetAttribute(ATTR.GiftsPending),
		})
	end
	return { ok = true, players = list }
end

COMMANDS.GetProfile = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local encoded = PlayerData.Encode(profile.Data)
	return {
		ok = true,
		storeName = PlayerDataService.GetStoreName(),
		userId = profile.UserId,
		sessionId = profile.SessionId,
		data = encoded,
	}
end

COMMANDS.Cents = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local cents = balanceOf(player)
	if cents == nil then
		return { ok = false, error = "profil non chargé" }
	end
	return { ok = true, cents = cents, text = Format.Money(cents), attribute = player:GetAttribute(ATTR.Cents) }
end

COMMANDS.Credit = function(amount: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	-- Montant transmis tel quel : la validation (entier > 0) est celle d'EconomyService.
	local ok = EconomyService.Credit(player, amount :: any, "Debug")
	local after = balanceOf(player)
	return { ok = ok, before = before, after = after, text = if after then Format.Money(after) else nil }
end

COMMANDS.Debit = function(amount: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok = EconomyService.TryDebit(player, amount :: any, "Debug")
	local after = balanceOf(player)
	return { ok = ok, before = before, after = after, text = if after then Format.Money(after) else nil }
end

COMMANDS.CompleteObjective = function(objectiveId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal = ObjectiveService.Complete(player, objectiveId)
	local after = balanceOf(player)
	return {
		ok = ok,
		refusal = refusal, -- "NotLoaded" | "Unknown" | "AlreadyCompleted" | "PaymentFailed" | nil
		objective = objectiveId,
		before = before,
		after = after,
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
		objectivesCompleted = player:GetAttribute(ATTR.ObjectivesCompleted),
	}
end

COMMANDS.Objectives = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local completed = ObjectiveService.GetCompleted(player)
	if completed == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local list = {}
	for index, objective in Economy.Objectives do
		table.insert(list, {
			order = index,
			id = objective.id,
			reward = objective.reward,
			rewardText = Format.Money(objective.reward),
			done = completed[objective.id] ~= nil,
			completedAt = completed[objective.id],
		})
	end
	return { ok = true, current = ObjectiveService.GetCurrent(player), objectives = list, saved = completed }
end

COMMANDS.Save = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return { ok = PlayerDataService.SaveAsync(player), storeName = PlayerDataService.GetStoreName() }
end

COMMANDS.Rejections = function(): Reply
	return { ok = true, rejections = Net.GetRejections() }
end

COMMANDS.Anomalies = function(): Reply
	return {
		ok = true,
		playerData = PlayerDataService.GetAnomalies(),
		economy = EconomyService.GetAnomalies(),
		construction = ConstructionService.GetAnomalies(),
		slope = SlopeService.GetAnomalies(),
		lift = LiftService.GetAnomalies(),
		visitor = VisitorService.GetAnomalies(),
		-- QA m8 (2026-12-09) : refus de la Remote SignatureUse ("<geste>:<refus>") et états gardés au départ (M1).
		signature = SignatureService.GetRefusals(),
		signatureCarried = SignatureService.CarriedCount(),
		signatureArrivalGuards = SignatureService.ArrivalGuardCount(), -- QA M4 : arrivées avec recharges posées
		movement = MovementService.GetAnomalies(), -- lot des skis : contrôle de la vitesse réelle
	}
end

-- Lot G1 (DEC-089) : événements de jeu comptés depuis le démarrage (Services/PlayEvents) et état actif (faux tant que
-- les drapeaux Quests et Legends sont éteints ou leur Config provisoire). Vérifie en Play que chaque service émet.
COMMANDS.PlayEvents = function(): Reply
	return { ok = true, active = PlayEvents.IsActive(), counts = PlayEvents.GetCounts() }
end

-- Arbre v2 (2026-12-09) : objets visibles de l'arbre d'un joueur (posés, modèles de l'Art, provisoires, reconstructions).
COMMANDS.SkillVisuals = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return { ok = true, skillVisuals = SkillVisualService.GetDebug(player) }
end

-- QA M4 (2026-12-09) : en Studio, relancer Play moins de 8 min après l'arrêt pose la recharge de la cloche (garde
-- d'arrivée). Remet cloche et levier du joueur à « prêts » (Studio seulement, aucun argent, rien de sauvegardé).
COMMANDS.SignatureReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return { ok = SignatureService.ResetForDebug(player) }
end

-- ===== Jalon 3 : vallées et construction =====

local function describeValley(index: number): Reply
	local origin = ValleyService.GetOriginCFrame(index)
	local spawn = ValleyService.GetSpawnCFrame(index)
	local owner = ValleyService.GetOwner(index)
	local station = ValleyService.GetStationFolder(index)
	return {
		index = index,
		state = ValleyService.GetState(index),
		owner = if owner then owner.Name else nil,
		origin = if origin then tostring(origin.Position) else nil,
		spawn = if spawn then tostring(spawn.Position) else nil,
		zones = {
			Building = #ValleyService.GetZones(index, "Building"),
			Slope = #ValleyService.GetZones(index, "Slope"),
			Lift = #ValleyService.GetZones(index, "Lift"),
		},
		stationChildren = if station then #station:GetChildren() else nil,
	}
end

COMMANDS.Valley = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil then
		return { ok = false, error = "aucune vallée attribuée", mapError = ValleyService.GetMapError() }
	end
	local reply = describeValley(index)
	reply.ok = true
	reply.occupiedByPlayer = ValleyService.IsOccupiedBy(player)
	return reply
end

COMMANDS.Valleys = function(): Reply
	local list = {}
	for index = 1, World.ValleyCount do
		if ValleyService.GetState(index) ~= nil then
			table.insert(list, describeValley(index))
		end
	end
	return { ok = ValleyService.GetMapError() == nil, mapError = ValleyService.GetMapError(), valleys = list }
end

-- ForceOpen(on?, cible?) : `on` booléen facultatif (true par défaut) ; sinon le premier argument est la cible.
COMMANDS.ForceOpen = function(first: unknown, second: unknown): Reply
	local on = true
	local target = first
	if typeof(first) == "boolean" then
		on = first
		target = second
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local ok = StationService.SetForceOpen(player, on)
	return { ok = ok, open = StationService.IsOpen(player), forced = StationService.IsForced(player) }
end

local function placeCommand(
	legacy: boolean,
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown,
	target: unknown,
	fineRot: unknown?
): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local function call(): (boolean, string?, Station.BuildingRecord?, number?, { string }?)
		if legacy then
			local okLegacy, refusalLegacy, recordLegacy, costLegacy =
				ConstructionService.PlaceLegacyForDebug(player, kind, x, z, rot)
			return okLegacy, refusalLegacy, recordLegacy, costLegacy, nil
		end
		return ConstructionService.Place(player, kind, x, z, rot, fineRot)
	end
	local ok, refusal, record, cost, cleared = call()
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		id = if record then record.id else nil,
		x = if record then record.x else nil,
		z = if record then record.z else nil,
		rot = if record then record.rot else nil,
		fineRot = if record then record.fineRot else nil,
		cost = cost,
		costText = if cost then Format.Money(cost) else nil,
		heritageCleared = cleared,
		before = before,
		after = after,
		text = if after then Format.Money(after) else nil,
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
	}
end

COMMANDS.Place = function(kind: unknown, x: unknown, z: unknown, rot: unknown, target: unknown): Reply
	return placeCommand(false, kind, x, z, rot, target)
end

COMMANDS.PlaceAtSpot = function(kind: unknown, spotId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal, record, cost = ConstructionService.PlaceAtSpot(player, kind, spotId)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		id = if record then record.id else nil,
		spot = if record then record.spot else nil,
		x = if record then record.x else nil,
		z = if record then record.z else nil,
		rot = if record then record.rot else nil,
		cost = cost,
		costText = if cost then Format.Money(cost) else nil,
		before = before,
		after = after,
	}
end

COMMANDS.MoveToSpot = function(id: unknown, spotId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal, record = ConstructionService.Move(player, id, spotId)
	return {
		ok = ok,
		error = refusal,
		id = if record then record.id else nil,
		spot = if record then record.spot else nil,
		x = if record then record.x else nil,
		z = if record then record.z else nil,
		rot = if record then record.rot else nil,
		before = before,
		after = balanceOf(player),
	}
end

COMMANDS.PlaceLegacy = function(kind: unknown, x: unknown, z: unknown, rot: unknown, target: unknown): Reply
	return placeCommand(true, kind, x, z, rot, target)
end

COMMANDS.PlaceFine = function(
	kind: unknown,
	x: unknown,
	z: unknown,
	rot: unknown,
	fineRot: unknown,
	target: unknown
): Reply
	return placeCommand(false, kind, x, z, rot, target, fineRot)
end

COMMANDS.Remove = function(id: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal, refund, record = ConstructionService.Remove(player, id)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		kind = if record then record.kind else nil,
		refund = refund,
		refundText = if refund then Format.Money(refund) else nil,
		before = before,
		after = after,
		text = if after then Format.Money(after) else nil,
	}
end

COMMANDS.Buildings = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local buildings = ConstructionService.GetBuildings(player)
	if buildings == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local list = {}
	for _, record in buildings do
		table.insert(list, {
			id = record.id,
			kind = record.kind,
			x = record.x,
			z = record.z,
			rot = record.rot,
			level = record.level,
			paid = record.paid,
			gifted = record.gifted,
			refund = ConstructionRules.RefundFor(record),
		})
	end
	local index = ValleyService.GetValleyIndex(player)
	local station = if index then ValleyService.GetStationFolder(index) else nil
	return {
		ok = true,
		valley = index,
		count = #list,
		models = if station then #station:GetChildren() else nil,
		stationOpen = StationService.IsOpen(player),
		buildings = list,
	}
end

-- Retour PS5 du 2026-12-08 : bâtiments dont le bas flotte au-dessus du terrain (écart mesuré par Footings.Measure, donc
-- APRÈS les colonnes de fondation automatiques). Lecture seule.
local function footingModels(index: number): { Model }
	local station = ValleyService.GetStationFolder(index)
	local found: { Model } = {}
	if station == nil then
		return found
	end
	local function scan(root: Instance, depth: number)
		for _, child in root:GetChildren() do
			if child:IsA("Model") then
				local name = child.Name
				if
					CollectionService:HasTag(child, Footings.Tag)
					or string.sub(name, 1, 9) == "Building_"
					or string.sub(name, 1, 6) == "Plate_"
					or string.sub(name, 1, 6) == "House_"
				then
					table.insert(found, child)
				end
			elseif child:IsA("Folder") and depth < 2 then
				scan(child, depth + 1)
			end
		end
	end
	scan(station, 0)
	local valleyModel = station.Parent
	local village = if valleyModel then valleyModel:FindFirstChild(VillageConfig.FolderName) else nil
	if village then
		scan(village, 0) -- maisons du village (Valley_<i>/Village/Houses)
	end
	return found
end

COMMANDS.Footings = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil then
		return { ok = false, error = "pas de vallée" }
	end
	local over: { Reply } = {}
	local lines: { string } = {}
	local fine, suspended, columns = 0, 0, 0
	for _, model in footingModels(index) do
		-- DEC-068 : un arbre se mesure sous le tronc (le bas de ses branches surplombe la pente aval par nature).
		local report = if Footings.IsTree(model) then Footings.MeasureTrunk(model) else Footings.Measure(model)
		if not report.analysed then
			continue
		end
		local parts = model:GetAttribute(Footings.PartsAttribute)
		columns += if typeof(parts) == "number" then parts else 0
		if report.lifted then
			suspended += 1
		elseif report.gap > Footings.ReportGap then
			local at = report.worst or model:GetPivot().Position
			local gap = math.round(report.gap * 10) / 10
			table.insert(over, {
				name = model.Name,
				gap = gap,
				columns = if typeof(parts) == "number" then parts else 0,
				x = math.round(at.X),
				y = math.round(at.Y),
				z = math.round(at.Z),
			})
			table.insert(
				lines,
				`{model.Name} : écart {gap} studs vers ({math.round(at.X)}, {math.round(at.Y)}, {math.round(at.Z)})`
			)
		else
			fine += 1
		end
	end
	return {
		ok = true,
		threshold = Footings.ReportGap,
		floating = #over,
		fine = fine,
		suspended = suspended, -- pièces volontairement hors sol (étages, toits) : non mesurées
		columns = columns,
		over = over,
		lines = lines,
	}
end

-- ===== Jalon 4 : piste, téléski, ouverture =====

local function round1(value: number?): number?
	return if value then math.round(value * 10) / 10 else nil
end

-- Sépare des arguments « coordonnées puis cible ». Un premier argument table = tableau plat de coordonnées.
-- Sinon : tous les nombres en tête ; s'ils sont en nombre impair, le dernier est la cible (UserId) ; un
-- argument non numérique qui suit est la cible.
local function splitCoordinates(...: unknown): ({ number }, unknown)
	local args = table.pack(...)
	if typeof(args[1]) == "table" then
		return args[1] :: { number }, args[2]
	end
	local numbers: { number } = {}
	local index = 1
	while index <= args.n and typeof(args[index]) == "number" do
		table.insert(numbers, args[index] :: number)
		index += 1
	end
	local target = args[index]
	if target == nil and #numbers % 2 == 1 then
		target = table.remove(numbers)
	end
	return numbers, target
end

COMMANDS.Slope = function(...: unknown): Reply
	local flat, target = splitCoordinates(...)
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal, record, cost, metrics = SlopeService.Place(player, flat)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		id = if record then record.id else nil,
		cost = cost,
		costText = if cost then Format.Money(cost) else nil,
		lengthMeters = round1(if metrics then metrics.lengthMeters else nil),
		averageGradientPercent = round1(if metrics then metrics.averageGradient * 100 else nil),
		maxGradientPercent = round1(if metrics then metrics.maxGradient * 100 else nil),
		difficulty = if metrics then metrics.difficulty else nil,
		descending = if metrics then metrics.descending else nil,
		before = before,
		after = after,
		text = if after then Format.Money(after) else nil,
		stationOpen = StationService.IsOpen(player),
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
	}
end

COMMANDS.SlopeRemove = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local slopes = SlopeService.Describe(player)
	if slopes == nil or #slopes == 0 then
		return { ok = false, error = "aucune piste" }
	end
	local before = balanceOf(player)
	local ok, refusal, refund = SlopeService.Remove(player, slopes[1].id)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		id = slopes[1].id,
		refund = refund,
		refundText = if refund then Format.Money(refund) else nil,
		before = before,
		after = after,
		stationOpen = StationService.IsOpen(player),
	}
end

COMMANDS.Lift = function(...: unknown): Reply
	-- Lot 2 : un genre ("TBar" | "Chair") peut suivre les 4 coordonnées, avant la cible.
	local args = table.pack(...)
	local kind: unknown = nil
	local rest: { unknown } = {}
	local count = 0
	for index = 1, args.n do
		local value = args[index]
		if kind == nil and typeof(value) == "string" and Station.LiftKinds[value] then
			kind = value
		else
			count += 1
			rest[count] = value
		end
	end
	local coords, target = splitCoordinates(table.unpack(rest, 1, count))
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal, record, cost, metrics =
		LiftService.Place(player, coords[1], coords[2], coords[3], coords[4], kind)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		id = if record then record.id else nil,
		kind = if record then record.kind else kind,
		bottom = if metrics then tostring(metrics.bottom) else nil,
		top = if metrics then tostring(metrics.top) else nil,
		swapped = if metrics then metrics.swapped else nil,
		lengthMeters = round1(if metrics then metrics.lengthMeters else nil),
		riseMeters = round1(if metrics then metrics.riseMeters else nil),
		pylons = if metrics then #metrics.pylons else nil,
		cost = cost,
		costText = if cost then Format.Money(cost) else nil,
		before = before,
		after = after,
		text = if after then Format.Money(after) else nil,
		stationOpen = StationService.IsOpen(player),
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
	}
end

COMMANDS.LiftRemove = function(kindOrTarget: unknown, maybeTarget: unknown): Reply
	-- Lot 2 : genre optionnel en premier ("TBar" | "Chair").
	local kind = if typeof(kindOrTarget) == "string" and Station.LiftKinds[kindOrTarget] then kindOrTarget else nil
	local target = if kind then maybeTarget else kindOrTarget
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local lifts = LiftService.Describe(player)
	local chosen: LiftService.LiftSummary? = nil
	for _, lift in lifts or {} do
		if kind == nil or lift.kind == kind then
			chosen = lift
			break
		end
	end
	if chosen == nil then
		return { ok = false, error = "aucune remontée" .. (if kind then ` de genre {kind}` else "") }
	end
	local before = balanceOf(player)
	local ok, refusal, refund = LiftService.Remove(player, chosen.id)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		id = chosen.id,
		kind = chosen.kind,
		refund = refund,
		refundText = if refund then Format.Money(refund) else nil,
		before = before,
		after = after,
		stationOpen = StationService.IsOpen(player),
	}
end

COMMANDS.Station = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local slopes = SlopeService.Describe(player)
	local lifts = LiftService.Describe(player)
	if slopes == nil or lifts == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local slopeList, liftList = {}, {}
	for _, slope in slopes do
		local points = {}
		for _, point in slope.points do
			table.insert(points, `({point.X}, {point.Y})`)
		end
		table.insert(slopeList, {
			id = slope.id,
			points = table.concat(points, " "),
			paid = slope.paid,
			lengthMeters = round1(slope.lengthMeters),
			averageGradientPercent = round1(if slope.averageGradient then slope.averageGradient * 100 else nil),
			difficulty = slope.difficulty,
			hasModel = slope.hasModel,
		})
	end
	for _, lift in lifts do
		table.insert(liftList, {
			id = lift.id,
			kind = lift.kind,
			bottom = tostring(lift.bottom),
			top = tostring(lift.top),
			level = lift.level,
			paid = lift.paid,
			lengthMeters = round1(lift.lengthMeters),
			riseMeters = round1(lift.riseMeters),
			pylons = lift.pylons,
			hasModel = lift.hasModel,
		})
	end
	-- Écarts de liaison (studs, à comparer à StationRules.ReachStuds) de la première piste au premier téléski.
	local startGap: number?, endGap: number? = nil, nil
	if #slopes > 0 and #lifts > 0 then
		startGap, endGap = StationRules.LinkGaps(slopes[1].points, { bottom = lifts[1].bottom, top = lifts[1].top })
	end
	return {
		ok = true,
		open = StationService.IsOpen(player),
		forced = StationService.IsForced(player),
		attribute = player:GetAttribute(ATTR.StationOpen),
		reach = StationRules.ReachStuds,
		startGap = round1(startGap),
		endGap = round1(endGap),
		slopes = slopeList,
		lifts = liftList,
		character = tostring(ValleyService.GetCharacterLocal(player)),
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
	}
end

-- ===== Jalon 5 : visiteurs, réputation, améliorations =====

COMMANDS.Visitors = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local state = VisitorService.GetDebugState(player)
	if state == nil then
		return { ok = false, error = "profil non chargé" }
	end
	state.ok = true
	state.open = StationService.IsOpen(player)
	state.text = Format.Money(state.cents)
	return state
end

-- Refonte B2 : état de la refonte (lecture seule) : phase, boutons, XP, ❄, employés, pastilles, boosts, cadeau, guichet.
COMMANDS.Refonte = function(target: unknown): Reply
	local player = resolvePlayer(target)
	local profile = if player then PlayerDataService.GetProfile(player) else nil
	if player == nil or profile == nil then
		return noPlayer(target)
	end
	local data = profile.Data
	local attr = function(name: string): any
		return player:GetAttribute(name)
	end
	return {
		ok = true,
		phase = attr("Phase"),
		padsVisible = attr("PadsVisible"),
		padsBought = attr("PadsBought"),
		padsTotal = attr("PadsTotal"),
		servedByHand = data.onboarding.servedByHand,
		level = data.progress.level,
		xp = `{data.progress.xp} / {attr("XpNeeded")}`,
		skillPoints = attr("SkillPoints"),
		skills = attr("Skills"),
		crew = attr("Crew"),
		upgrades = data.upgrades,
		boosts = attr("BoostStock"),
		partyEndsAt = attr("PartyEndsAt"),
		dailyNextDay = attr("DailyNextDay"),
		dailyReadyAt = attr("DailyReadyAt"),
		refCentsPerMin = data.daily.refCentsPerMin,
		arrivalsPerMinute = attr("ArrivalsPerMinute"),
		skiersPresent = attr("SkiersPresent"),
		counter = VisitorService.GetCounterView(player),
		records = data.progress.records,
	}
end

-- Refonte B2 (Studio) : niveau forcé (XP du niveau à 0) pour tester l'arbre.
COMMANDS.Level = function(level: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return { ok = ProgressService.SetLevelForDebug(player, level), level = ProgressService.GetLevel(player) }
end

-- Refonte B2 (Studio) : le joueur encaisse n clients (1 à 50) SANS contrôle de distance au tapis (mêmes effets que
-- CounterServe : prix du serveur, crédit "Customer", XP ClientManual, compteur servedByHand, nouveau début : clients
-- comptés après le café -> cinématique au 2e, événement TicketServedByHand). Sans cadence de 2,5 s.
COMMANDS.ServeTicket = function(count: unknown, target: unknown): Reply
	if count ~= nil and typeof(count) ~= "number" and target == nil then
		count, target = nil, count
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if not RunService:IsStudio() then
		return { ok = false, error = "Studio seulement" }
	end
	local n = if typeof(count) == "number" and count == count then math.clamp(math.floor(count), 1, 50) else 1
	local served, cents = 0, 0
	for _ = 1, n do
		local paid = VisitorService.ServeTicket(player)
		if paid == nil then
			break
		end
		served += 1
		cents += paid
		ProgressService.AwardFixed(player, "ClientManual")
		PadService.CountServedByHand(player)
		NewStartService.OnServedByHand(player) -- Play du 2026-12-11 : oublié ici, la cinématique n'en tenait pas compte
		PlayEvents.Emit(player, "TicketServedByHand")
	end
	local view = VisitorService.GetCounterView(player)
	return {
		ok = true,
		served = served,
		cents = cents,
		waiting = if view then view.queue else nil, -- clients encore dans la file du guichet
		newStart = NewStartService.GetDebug(player),
	}
end

-- B6 (Studio) : boutons au sol du Réveil achetés en série (PadService.BuyForDebug : mêmes effets que PadBuy, sans
-- portée), dans l'ordre du parcours, en créditant ce qui manque. Arrêt : bouton demandé acheté, n achats, carnet
-- d'Émile (phase FreeBuild), refus, ou bouton bloqué par une condition (Stars2 : « Reputation 80 » puis relancer).
-- Les effets visibles (cinématique du carnet, plaques d'emplacement) arrivent au client comme en jeu.
COMMANDS.PadsUntil = function(goal: unknown, target: unknown): Reply
	if goal ~= nil and target == nil and typeof(goal) == "string" and PadRules.Spec(goal) == nil then
		goal, target = nil, goal -- un seul argument qui n'est pas un bouton : c'est la cible
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if not RunService:IsStudio() then
		return { ok = false, error = "Studio seulement" }
	end
	local untilId: string? = if typeof(goal) == "string" then goal else nil
	local count: number? = if typeof(goal) == "number" and goal == goal
		then math.clamp(math.floor(goal), 1, 200)
		else nil
	if typeof(goal) == "string" and PadRules.Spec(goal) == nil then
		return { ok = false, error = `bouton inconnu : {goal}` }
	end
	local bought: { string } = {}
	local credited = 0
	local stop = "Notebook"
	for _ = 1, 200 do
		if count ~= nil and #bought >= count then
			stop = "Count"
			break
		end
		local spec, why = PadService.NextForDebug(player)
		if spec == nil then
			stop = why or "None"
			break
		end
		local balance = balanceOf(player) or 0
		if balance < spec.price then
			local missing = spec.price - balance
			if not EconomyService.Credit(player, missing, "Debug") then
				stop = "CreditRefused"
				break
			end
			credited += missing
		end
		local ok, refusal = PadService.BuyForDebug(player, spec.id)
		if not ok then
			stop = `{spec.id} : {tostring(refusal)}`
			break
		end
		table.insert(bought, spec.id)
		if untilId ~= nil and spec.id == untilId then
			stop = "Reached"
			break
		end
		if spec.effect == "Notebook" then
			stop = "Notebook"
			break
		end
	end
	local reached = (untilId == nil and count == nil and stop == "Notebook")
		or (untilId ~= nil and stop == "Reached")
		or (count ~= nil and stop == "Count")
	return {
		ok = reached,
		error = if reached then nil else `arrêt : {stop}`,
		stop = stop,
		bought = bought,
		boughtCount = #bought,
		credited = credited,
		creditedText = Format.Money(credited),
		phase = player:GetAttribute(ATTR.Phase),
		padsVisible = player:GetAttribute(ATTR.PadsVisible),
		cents = balanceOf(player),
	}
end

-- Lot 2 : domaine agrandi (lecture seule).
COMMANDS.Domain = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local station = profile.Data.station
	local tbars, chairs = DomainRules.CountKinds(station.lifts)
	local function done(id: string): boolean
		return ObjectiveService.IsCompleted(player, id)
	end
	local slopeRefusal, slopeNeed = DomainRules.SlopeRefusal(#station.slopes, chairs, done)
	local tbarRefusal, tbarNeed = DomainRules.LiftRefusal("TBar", #station.slopes, tbars, chairs)
	local chairRefusal, chairNeed = DomainRules.LiftRefusal("Chair", #station.slopes, tbars, chairs)
	local domain = VisitorService.GetDomain(player)
	-- Copies d'affichage (noms distincts des listes de la station : tests/integration/check_field_ownership.py).
	local slopeRows, liftRows = {}, {}
	local lines: { [string]: string } = {}
	if domain then
		for _, slope in domain.slopes do
			table.insert(
				slopeRows,
				{ id = slope.id, lengthMeters = round1(slope.lengthMeters), color = slope.difficulty }
			)
		end
		for _, lift in domain.lifts do
			table.insert(
				liftRows,
				{ id = lift.id, kind = lift.kind, level = lift.level, lengthMeters = round1(lift.lengthMeters) }
			)
		end
		local computed = DomainRules.Lines(domain)
		local tbarLine, chairLine = computed.tbar, computed.chair
		if tbarLine then
			lines.tbar = `téléski #{tbarLine.lift.id} -> piste #{tbarLine.slope.id}`
		end
		if chairLine then
			lines.chair = `télésiège #{chairLine.lift.id} -> piste #{chairLine.slope.id}`
		end
	end
	local visitors = VisitorService.GetDebugState(player)
	return {
		ok = true,
		alpha = DomainRules.Enabled(),
		saved = { slopes = #station.slopes, tbars = tbars, chairs = chairs, foreign = station.foreign ~= nil },
		validSlopes = slopeRows,
		validLifts = liftRows,
		nextSlope = { refusal = slopeRefusal, need = slopeNeed },
		nextTBar = { refusal = tbarRefusal, need = tbarNeed },
		nextChair = { refusal = chairRefusal, need = chairNeed },
		lines = lines,
		operatingLifts = if domain then DomainRules.OperatingLifts(domain) else 0,
		attractiveness = if domain then DomainRules.Attractiveness(domain) else 1,
		passPrice = if domain then DomainRules.PassPrice(DomainRules.OperatingLifts(domain)) else nil,
		maxSimulated = DomainRules.MaxSimulated(),
		attributes = {
			LiftPassPrice = player:GetAttribute(ATTR.LiftPassPrice),
			Attractiveness = player:GetAttribute(ATTR.Attractiveness),
			OperatingLifts = player:GetAttribute(ATTR.OperatingLifts),
		},
		visitors = if visitors then visitors.visitors else nil,
		liftQueue = if visitors then visitors.liftQueue else nil,
		chairQueue = if visitors then visitors.chairQueue else nil,
		stages = if visitors then visitors.stages else nil,
		open = StationService.IsOpen(player),
	}
end

COMMANDS.VisitorsReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return { ok = VisitorService.DebugReset(player) }
end

COMMANDS.VisitorsStep = function(steps: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local report = VisitorService.DebugStep(player, steps)
	if report == nil then
		return { ok = false, error = "entier de 1 à 3600 attendu, station ouverte avec piste et téléski (Studio)" }
	end
	local after = balanceOf(player)
	local reply: Reply = table.clone(report :: any)
	reply.ok = true
	reply.centsText = Format.Money(report.earned)
	reply.before = before
	reply.after = after
	reply.state = VisitorService.GetDebugState(player)
	return reply
end

COMMANDS.TimeScale = function(value: unknown): Reply
	if value == nil then
		return { ok = true, timeScale = VisitorService.GetTimeScale() }
	end
	local ok, current = VisitorService.SetTimeScale(value)
	return { ok = ok, timeScale = current, error = if ok then nil else "entier de 0 (pause) à 20 attendu (Studio)" }
end

COMMANDS.Upgrade = function(id: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local ok, refusal, cost, kind, level = ConstructionService.UpgradeAny(player, id)
	local after = balanceOf(player)
	return {
		ok = ok,
		error = refusal,
		kind = kind,
		level = level,
		cost = cost,
		costText = if cost then Format.Money(cost) else nil,
		before = before,
		after = after,
		text = if after then Format.Money(after) else nil,
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
	}
end

COMMANDS.Reputation = function(value: unknown, target: unknown): Reply
	-- Un seul argument non numérique : c'est la cible (lecture).
	if value ~= nil and typeof(value) ~= "number" and target == nil then
		value, target = nil, value
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local ok = true
	if value ~= nil then
		ok = VisitorService.SetReputation(player, value)
	end
	return {
		ok = ok,
		error = if ok then nil else "nombre attendu (Studio, profil chargé)",
		reputation = player:GetAttribute(ATTR.Reputation),
		stars = player:GetAttribute(ATTR.Stars),
		giftsPending = player:GetAttribute(ATTR.GiftsPending),
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
		cents = balanceOf(player),
	}
end

-- ===== Remise à zéro du profil (Studio, store _DEV ou en mémoire) =====

-- Chaque champ est remis à neuf par SON service propriétaire (règle E2-05) : DebugService n'écrit rien dans le
-- profil. Ordre : station d'abord (sans remboursement ; la station se ferme), puis objectifs, argent, réputation
-- et visiteurs, ouverture forcée retirée ; tout dans le même pas synchrone (aucune seconde de simulation ne
-- s'intercale), puis une sauvegarde (yield). Compteurs de session (temps de jeu, sessions, dates) conservés.
COMMANDS.ResetProfile = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local storeName = PlayerDataService.GetStoreName()
	if not RunService:IsStudio() or not PlayerDataService.CanResetProfile() then
		return { ok = false, error = `refusé : store "{storeName}" (seulement Studio, store _DEV ou en mémoire)` }
	end
	if PlayerDataService.GetProfile(player) == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local before = balanceOf(player)
	-- 2026-12-10 : profil entièrement NEUF d'abord (temps de jeu, sessions, réglages, accueil : sinon l'accueil était
	-- déjà fini après 10 min de jeu cumulé), puis chaque service remet son état en mémoire et ses champs.
	local fresh = PlayerDataService.ResetAllForDebug(player)
	local steps: { [string]: boolean } = {
		profile = fresh,
		slopes = SlopeService.ResetProfileForDebug(player),
		lifts = LiftService.ResetProfileForDebug(player),
		buildings = ConstructionService.ResetProfileForDebug(player),
		objectives = ObjectiveService.ResetProfileForDebug(player),
		economy = EconomyService.ResetProfileForDebug(player),
		visitors = VisitorService.ResetProfileForDebug(player),
		cinematics = CinematicService.ResetProfileForDebug(player),
		heritage = HeritageService.ResetProfileForDebug(player),
		story = StoryService.ResetProfileForDebug(player),
		alpha = PlayerDataService.ResetAlphaForDebug(player),
		refonte = PlayerDataService.ResetRefonteForDebug(player), -- relancer Play ensuite (attributs de la refonte)
	}
	local allDone = true
	for _, done in steps do
		allDone = allDone and done
	end
	if StationService.IsForced(player) then
		StationService.SetForceOpen(player, false)
	else
		StationService.Refresh(player)
	end
	local saved = PlayerDataService.SaveAsync(player)
	local profile = PlayerDataService.GetProfile(player)
	local index = ValleyService.GetValleyIndex(player)
	local station = if index then ValleyService.GetStationFolder(index) else nil
	local after = balanceOf(player)
	print(
		`[Debug] Studio : profil de {player.UserId} remis à neuf (store {storeName}) : `
			.. `{if allDone then "complet" else "INCOMPLET"}, sauvegarde {if saved then "faite" else "échouée"}`
	)
	return {
		ok = allDone and saved,
		trial = PlayerDataService.GetTrialInfo(player),
		error = if not allDone
			then "remise à zéro incomplète (voir steps)"
			elseif not saved then "sauvegarde échouée (voir la sortie)"
			else nil,
		storeName = storeName,
		steps = steps,
		saved = saved,
		before = before,
		cents = after,
		text = if after then Format.Money(after) else nil,
		startingBalanceGranted = if profile then profile.Data.startingBalanceGranted else nil,
		objectivesCompleted = player:GetAttribute(ATTR.ObjectivesCompleted),
		currentObjective = player:GetAttribute(ATTR.CurrentObjective),
		reputation = player:GetAttribute(ATTR.Reputation),
		stars = player:GetAttribute(ATTR.Stars),
		giftsPending = player:GetAttribute(ATTR.GiftsPending),
		buildings = if profile then #profile.Data.station.buildings else nil,
		slopes = if profile then #profile.Data.station.slopes else nil,
		lifts = if profile then #profile.Data.station.lifts else nil,
		models = if station then #station:GetChildren() else nil,
		stationOpen = StationService.IsOpen(player),
		visitors = VisitorService.GetDebugState(player),
	}
end

-- ===== Nouveau début (lot 1, DEC-137) =====

-- Studio ET store de test seulement (comme ResetProfile) ; la dérogation vaut pour la session (attribut répliqué de
-- ReplicatedStorage, lu par Utilities/NewStartLayout ; ignoré hors Studio). Features.NewStart n'est jamais modifié.
COMMANDS.NewStart = function(on: unknown, reset: unknown, target: unknown): Reply
	local storeName = PlayerDataService.GetStoreName()
	if on == nil then
		local player = resolvePlayer(target)
		return {
			ok = true,
			on = NewStartLayout.IsOn(),
			attribute = ReplicatedStorage:GetAttribute(NewStartLayout.Attribute),
			storeName = storeName,
			spawn = NewStartLayout.Spawn(),
			session = if player then NewStartService.GetDebug(player) else nil,
		}
	end
	if typeof(on) ~= "boolean" then
		return { ok = false, error = "NewStart <true|false|nil> [reset] [cible]" }
	end
	if not RunService:IsStudio() or not PlayerDataService.CanResetProfile() then
		return { ok = false, error = `refusé : store "{storeName}" (seulement Studio, store _DEV ou en mémoire)` }
	end
	if reset == true then
		-- 2026-12-11 : le reset effaçait le vrai profil DEV du créateur ; il n'agit plus que sur un profil d'essai.
		local resetTarget = resolvePlayer(target)
		if resetTarget == nil then
			return noPlayer(target)
		end
		local allowed, refusal = TrialProfileRules.CheckNewStartReset(PlayerDataService.TrialContext(resetTarget))
		if not allowed then
			return { ok = false, error = refusal, trial = PlayerDataService.GetTrialInfo(resetTarget) }
		end
	end
	-- 2026-12-11 : booléen dans les deux sens (Features.NewStart est allumé : « NewStart false » rend l'ancien début).
	ReplicatedStorage:SetAttribute(NewStartLayout.Attribute, on)
	ValleyService.ApplyLayout()
	local player = resolvePlayer(target)
	local resetReply: Reply? = nil
	if player and reset == true then
		resetReply = COMMANDS.ResetProfile(player)
	end
	local rebuilt: { [string]: boolean } = {}
	if player then
		NewStartService.ResetForDebug(player)
		rebuilt.counter = CounterService.Rebuild(player)
		rebuilt.heritage = HeritageService.RebuildModelsForDebug(player)
		rebuilt.plaza = NewStartService.RebuildPlaza(player) -- lot 2 : quai, abri, grand sapin, feu
		rebuilt.v1 = V1Service.RebuildForDebug(player) -- lot 11 : chalet dans l'arbre et clairière
		SkillVisualService.Refresh(player)
		if reset == true then
			task.spawn(function()
				player:LoadCharacter() -- réapparition : nouvelle apparition (20 ; -98), face à l'arche
			end)
		end
	end
	print(`[Debug] Studio : nouveau début {if on then "ALLUMÉ" else "éteint"} pour la session (store {storeName})`)
	return {
		ok = resetReply == nil or resetReply.ok == true,
		on = NewStartLayout.IsOn(),
		storeName = storeName,
		spawn = NewStartLayout.Spawn(),
		rebuilt = rebuilt,
		reset = if resetReply then { ok = resetReply.ok, error = resetReply.error } else nil,
	}
end

-- ===== Profil d'essai (2026-12-11, Utilities/TrialProfileRules) =====

-- Studio ET store _DEV ou mémoire. Le changement de profil se fait AU CHARGEMENT (PlayerDataService) : la commande écrit
-- le repère puis déconnecte ; relancer Play.
COMMANDS.TrialProfile = function(on: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if on == nil then
		local info = PlayerDataService.GetTrialInfo(player)
		info.ok = true
		return info
	end
	local reopen: number? = if typeof(on) == "number" then on else nil
	if typeof(on) ~= "boolean" and reopen == nil then
		return { ok = false, error = "TrialProfile <true|false|numéro|nil> [cible]" }
	end
	local wasTrial = PlayerDataService.IsTrial(player)
	local done, err = PlayerDataService.SetTrialForDebug(player, reopen ~= nil or on == true, reopen)
	if not done then
		return { ok = false, error = err, trial = wasTrial }
	end
	local kicked = reopen ~= nil or on == true or wasTrial
	return {
		ok = true,
		on = reopen ~= nil or on == true,
		kicked = kicked,
		text = if kicked
			then "déconnecté : arrête Play puis relance-le (" .. (if reopen ~= nil
				then `essai n° {reopen} retrouvé)`
				elseif on then "profil d'essai neuf)"
				else "vrai profil)")
			else "déjà sur le vrai profil",
		realKey = TrialProfileRules.RealKey(player.UserId),
	}
end

-- ===== Réglages du joueur (phase 2) =====

-- Lecture seule : aucun réglage n'est modifiable depuis MET_Debug (passer par la Remote SettingsSave du client).
COMMANDS.Settings = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local settings = SettingsService.Get(player)
	if settings == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local encoded = SettingsRules.Encode(settings)
	return {
		ok = true,
		settings = settings,
		attribute = player:GetAttribute(ATTR.Settings),
		encoded = encoded,
		encodedBytes = SettingsRules.EncodedSize(encoded),
	}
end

-- ===== Cinématiques (phase 3) =====

COMMANDS.Cinematics = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	return {
		ok = true,
		seen = table.clone(profile.Data.cinematicsSeen),
		attribute = player:GetAttribute(ATTR.CinematicsSeen),
	}
end

COMMANDS.CinematicsForget = function(target: unknown, id: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = CinematicService.ResetProfileForDebug(player, if typeof(id) == "string" then id else nil)
	return {
		ok = done,
		error = if done then nil else "profil non chargé ou hors Studio",
		attribute = player:GetAttribute(ATTR.CinematicsSeen),
		note = "rejoindre la partie (ou relancer le test) pour revoir l'arrivée du premier lancement",
	}
end

-- « L'héritage d'Émile » (DEC-109) sans la quête : rien n'est écrit (ni « déjà vu », ni sauvegarde). Le nom
-- « Heritage » est déjà pris par l'état des vestiges : d'où « HeritageCinematic ».
COMMANDS.HeritageCinematic = function(options: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local raw = if typeof(options) == "table" then options :: { [string]: any } else {}
	if raw.real == true then
		-- Chemin réel (après la réparation) : « déjà vu » écrit et sauvegardé AVANT l'ordre (force : même déjà vue).
		local played = HeritageCinematic.Play(player, true)
		return { ok = played, note = "chemin réel : « déjà vu » écrit et sauvegardé avant l'ordre" }
	end
	local sent = HeritageCinematic.DebugPlay(player, raw)
	return {
		ok = sent,
		options = raw,
		note = "voir la sortie : lignes « [Heritage] » (départ, plans, écart image/son, cadre, fin)",
	}
end

-- U1 (DEC-110 technique 1) : dernier boulon serré par la VRAIE chaîne (seau, validation, HeritageCinematic.Repair).
COMMANDS.HeritageBolt = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local accepted, reason = Net.DebugDispatch(Network.Names.HeritageBolt, player)
	return {
		ok = accepted,
		reason = reason,
		pending = player:GetAttribute(ATTR.HeritageBoltPending),
		refusals = HeritageCinematic.GetRefusals(),
		note = "lanternes puis cinématique ; refus éventuel dans `refusals` (NotPending : plaque TBar6 non payée ou déjà fait)",
	}
end

-- DEC-145 (Studio) : réparation du téléski en essai, sans aller à la gare aval (même chaîne que HeritageBolt après
-- le contrôle de distance : « Heritage » vu, sauvegarde, cinématique ; nouveau début : téléski accordé à la fin).
COMMANDS.RepairLift = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if not RunService:IsStudio() then
		return { ok = false, error = "Studio seulement" }
	end
	local profile = PlayerDataService.GetProfile(player)
	local pads = if profile then (profile.Data :: any).onboarding.pads else {}
	local started, refusal = HeritageCinematic.RepairForDebug(player)
	return {
		ok = started,
		error = if started
			then nil
			else `refus : {tostring(refusal)} (nouveau début : acheter CafeCrepes d'abord ; téléski pas encore accordé ; « L'héritage » pas encore vue)`,
		newStart = NewStartLayout.IsOn(),
		cafe = pads.CafeCrepes ~= nil,
		granted = pads.OpenTBar ~= nil,
		heritageSeen = CinematicService.HasSeen(player, "Heritage"),
		note = 'lanternes puis cinématique ; téléski accordé à la fin (accusé du client) : relire Invoke("NewStart")',
	}
end

COMMANDS.HeritageBoltReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local ok = CinematicService.ResetProfileForDebug(player, "Heritage")
	HeritageCinematic.OnRepairPadBought(player)
	LiftService.RefreshHeritage(player)
	return { ok = ok, pending = player:GetAttribute(ATTR.HeritageBoltPending) }
end

-- U1 lot 3 (DEC-111 point 18) : action conseillée, calculée même sans absence (la carte de la session est déjà passée :
-- la voir avec SimulateAbsence puis rejoin, ou lire `next`).
COMMANDS.NextAction = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local text = NextActionService.Publish(player, true)
	return { ok = text ~= nil, next = text or "(rien à conseiller)" }
end

-- U1 lot 2 (DEC-108) : oublie les aides du projecteur déjà vues (Config/Cinematics.SeenIds « Hint* »).
COMMANDS.HintsReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local cleared = {}
	for _, spec in SpotlightRules.Notions do
		if CinematicService.ResetProfileForDebug(player, spec.id) then
			table.insert(cleared, spec.id)
		end
	end
	-- DEC-157 point 5 : guides vus du champ `guides` (Services/GuideSeenService), oubliés aussi.
	local guides = GuideSeenService.ResetForDebug(player)
	return { ok = true, cleared = cleared, guides = guides, note = "effet au prochain rejoin" }
end

COMMANDS.HeritagePrepare = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	HeritageCinematic.Prepare(player)
	return { ok = true }
end

COMMANDS.HeritageProbe = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return {
		ok = HeritageCinematic.DebugProbe(player),
		note = "≈ 65 s : lignes « [HeritageProbe] » dans la sortie (RMS toutes les 0,05 s, attaques, par seconde)",
	}
end

-- ===== Phase 3, tranche A : beauté, neige, notes =====

COMMANDS.Beauty = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local result = BeautyService.Recompute(player)
	if result == nil then
		return { ok = false, error = "profil non chargé" }
	end
	return {
		ok = true,
		station = result.station,
		places = table.clone(result.places),
		assigned = table.clone(result.assigned),
		beautyTerm = BeautyRules.BeautyTerm(result.station),
		secondCupShare = BeautyRules.SecondCupShare(result.places.Cafe or 0),
		radiusStuds = BeautyRules.RadiusStuds(),
		attributes = {
			StationBeauty = player:GetAttribute(ATTR.StationBeauty),
			BeautyBase = player:GetAttribute(ATTR.BeautyBase),
			BeautyRental = player:GetAttribute(ATTR.BeautyRental),
			BeautyCafe = player:GetAttribute(ATTR.BeautyCafe),
			LandmarkGifts = player:GetAttribute(ATTR.LandmarkGifts),
		},
	}
end

COMMANDS.Snow = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local id, length, snow = SlopeService.GetMainSlope(player)
	local mean = SnowRules.Mean(snow)
	return {
		ok = id ~= nil,
		error = if id then nil else "aucune piste valide",
		slopeId = id,
		lengthMeters = length,
		sections = snow,
		mean = mean,
		state = SnowRules.StateOf(mean),
		snowTerm = SnowRules.SnowTerm(mean),
		attribute = player:GetAttribute(ATTR.SnowQuality),
		serviceNote = player:GetAttribute(ATTR.ServiceNote),
		globalNote = player:GetAttribute(ATTR.GlobalNote),
	}
end

COMMANDS.SetSnow = function(quality: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = SlopeService.SetSnowForDebug(player, quality)
	local reply = COMMANDS.Snow(player)
	reply.ok = done
	reply.error = if done then nil else "qualité 0..100 attendue, piste valide, Studio"
	reply.currentObjective = player:GetAttribute(ATTR.CurrentObjective)
	return reply
end

-- ===== Phase 3, tranche B : couleurs et dameuse =====

COMMANDS.Paint = function(id: unknown, c1: unknown, c2: unknown, c3: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.BuildPaint, player, id, c1, c2, c3)
	local colors: { number }? = nil
	for _, record in ConstructionService.GetBuildings(player) or {} do
		if record.id == id then
			colors = record.colors
		end
	end
	if colors == nil then
		for _, lift in LiftService.Describe(player) or {} do
			if lift.id == id then
				colors = lift.colors
			end
		end
	end
	local beauty = BeautyService.Recompute(player)
	return {
		ok = dispatched,
		error = why,
		note = "réponse ActionResult envoyée au client (refus éventuel : palette, genre, identifiant)",
		colors = if colors then table.clone(colors) else nil,
		beautyPlaces = if beauty then table.clone(beauty.places) else nil,
	}
end

local function groomerReply(player: Player, dispatched: boolean?, why: string?): Reply
	local reply: Reply = GroomerService.GetDebugState(player)
	reply.ok = if dispatched == nil then true else dispatched
	reply.error = why
	reply.groomerState = player:GetAttribute(ATTR.GroomerState)
	reply.groomerProgress = player:GetAttribute(ATTR.GroomerProgress)
	local _, _, snow = SlopeService.GetMainSlope(player)
	reply.snow = table.clone(snow)
	reply.snowMean = SnowRules.Mean(snow)
	reply.currentObjective = player:GetAttribute(ATTR.CurrentObjective)
	-- DEC-085 (spec §8.1) : recette perdue pendant les damages (dernière fenêtre : loss, share d'un cycle, lost).
	reply.groomLoss = VisitorService.GetGroomLoss(player)
	return reply
end

COMMANDS.Groomer = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return groomerReply(player, nil, nil)
end

COMMANDS.GroomerStart = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.GroomerStart, player)
	local reply = groomerReply(player, dispatched, why)
	if dispatched and not reply.driving then
		reply.ok = false
		reply.error = "départ refusé (ActionResult GroomerStart : NoGroomer, NoSlope, Busy, Maintenance, Invalid…)"
	end
	return reply
end

COMMANDS.GroomerHold = function(seconds: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if not GroomerService.IsDriving(player) then
		return { ok = false, error = "aucun passage en cours (GroomerStart d'abord)" }
	end
	local started = GroomerService.DebugHold(player, seconds)
	local reply = groomerReply(player, started, if started then nil else "secondes > 0 attendues (Studio)")
	return reply
end

COMMANDS.GroomerExit = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.GroomerExit, player)
	return groomerReply(player, dispatched, why)
end

-- 2026-12-09 (procédure des 3 points du créateur : téléportations, pivot, PNJ traversés) : force la NUIT avec au moins
-- GROOMER_NIGHT_MIN secondes devant soi (DayCycleService.SkipPhaseForAdmin, une ou deux fois), laisse les remontées
-- en marche si `keepLifts` (skieurs sur la piste pendant le damage : Studio seulement), puis « Damer la piste » par la
-- VRAIE Remote GroomerStart. `holdSeconds` > 0 : accélérateur maintenu par la vraie Remote (sinon : R2 / Z à la main).
local GROOMER_NIGHT_MIN = 150

COMMANDS.GroomerNight = function(holdSeconds: unknown, keepLifts: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local state = DayCycleService.GetState()
	for _ = 1, 2 do
		if state.phase == "Night" and state.secondsLeft >= GROOMER_NIGHT_MIN then
			break
		end
		state = DayCycleService.SkipPhaseForAdmin()
	end
	if state.phase ~= "Night" then
		return { ok = false, error = `nuit impossible à forcer (phase {state.phase})` }
	end
	GroomerService.SetDebugKeepLifts(player, keepLifts ~= false)
	local dispatched: boolean, why: string? = true, nil
	if not GroomerService.IsDriving(player) then
		dispatched, why = Net.DebugDispatch(Network.Names.GroomerStart, player)
	end
	local reply = groomerReply(player, dispatched, why)
	if dispatched and not reply.driving then
		reply.ok = false
		reply.error = "départ refusé (ActionResult GroomerStart : NoGroomer, NoSlope, Busy, Maintenance, Invalid…)"
		return reply
	end
	if typeof(holdSeconds) == "number" and holdSeconds > 0 then
		reply.holding = GroomerService.DebugHold(player, holdSeconds)
	end
	reply.nightSecondsLeft = math.floor(state.secondsLeft)
	reply.note = "mesures : Groomer (motion), attributs Diag* du modèle Groomer_<id>, attributs locaux GroomerClient* "
		.. "/ GroomerNpc* du joueur (client), ligne « [Groomer] Bilan client » à la fin"
	return reply
end

-- ===== Motoneige du joueur (DEC-097 point 12 ; SnowmobileService, éteinte tant que Features.Snowmobile = false) =====
-- Studio : « SnowmobileOn » pose la dérogation du joueur (drapeau et déblocage ignorés pour LUI seulement), puis les
-- autres commandes passent par les VRAIES Remotes (Net.DebugDispatch : débit, validation, handler).

local function snowmobileReply(player: Player, dispatched: boolean?, why: string?): Reply
	local reply: Reply = SnowmobileService.GetDebugState(player)
	reply.ok = if dispatched == nil then true else dispatched
	reply.error = why
	reply.state = player:GetAttribute(ATTR.SnowmobileState)
	return reply
end

COMMANDS.Snowmobile = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return snowmobileReply(player, nil, nil)
end

COMMANDS.SnowmobileOn = function(on: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = SnowmobileService.SetDebugOverride(player, on ~= false)
	return snowmobileReply(player, done, if done then nil else "Studio seulement")
end

COMMANDS.SnowmobileStart = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.SnowmobileStart, player)
	return snowmobileReply(player, dispatched, why)
end

COMMANDS.SnowmobileDrive = function(throttle: unknown, steer: unknown, seconds: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local started = SnowmobileService.DebugDrive(player, throttle, steer, seconds)
	return snowmobileReply(player, started, if started then nil else "gâchette et direction -1..1, secondes > 0")
end

COMMANDS.SnowmobileExit = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.SnowmobileExit, player)
	return snowmobileReply(player, dispatched, why)
end

-- QA M3 : données de glisse imposées (Studio). `bonus` nil : retour à l'objet équipé dans la collection.
COMMANDS.SnowmobileStats = function(bonus: unknown, abilities: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if bonus == nil then
		SnowmobileService.SetRideStats(player, nil)
		return snowmobileReply(player, true, nil)
	end
	if typeof(bonus) ~= "number" then
		return snowmobileReply(player, false, "bonus : nombre (0,25 = +25 %) ou nil")
	end
	local list: { string } = {}
	if typeof(abilities) == "string" then
		for name in string.gmatch(abilities, "[^,%s]+") do
			table.insert(list, name)
		end
	end
	SnowmobileService.SetRideStats(player, { speedBonus = bonus, abilities = list })
	return snowmobileReply(player, true, nil)
end

-- QA M3 : la cible monte derrière `driver` par la VRAIE Remote (débit, schéma, amitié : acceptée en Studio).
COMMANDS.SnowmobileBoard = function(driver: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local driverPlayer = resolvePlayer(driver)
	if driverPlayer == nil then
		return noPlayer(driver)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.SnowmobileBoard, player, driverPlayer.UserId)
	return snowmobileReply(player, dispatched, why)
end

COMMANDS.SnowmobileSeat = function(open: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.SnowmobileSeat, player, open ~= false)
	return snowmobileReply(player, dispatched, why)
end

-- 2026-12-11 (exception du créateur à DEC-161) : habillage imposé au prochain départ (Studio, rien n'est sauvegardé).
COMMANDS.SnowmobileSkin = function(skinId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = SnowmobileService.SetDebugSkin(player, skinId)
	return snowmobileReply(player, done, if done then nil else "Studio + id de Config/Snowmobile.Skins (ou nil)")
end

-- 2026-12-11 : écran des habillages, choix SAUVEGARDÉ par la VRAIE Remote (seau, schéma, possession lue dans le profil).
-- "nil" (texte) vaut nil : retour au choix automatique.
COMMANDS.SnowmobileEquip = function(skinId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local id = if skinId == "nil" then nil else skinId
	local dispatched, why = Net.DebugDispatch(Network.Names.SnowmobileSkinEquip, player, id)
	return snowmobileReply(player, dispatched, why)
end

COMMANDS.SnowmobileAbility = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.SnowmobileAbility, player)
	return snowmobileReply(player, dispatched, why)
end

-- ===== Boules de neige (SnowballService, éteintes tant que Features.Snowballs = false ; QA m12) =====

COMMANDS.Snowballs = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local reply: Reply = SnowballService.GetDebugState(player)
	reply.ok = true
	return reply
end

COMMANDS.SnowballsOn = function(on: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = SnowballService.SetDebugOverride(player, on ~= false)
	local reply: Reply = SnowballService.GetDebugState(player)
	reply.ok = done
	reply.error = if done then nil else "Studio seulement"
	return reply
end

-- QA M2 : course simulée (Studio) : même chemin que RaceService.BeginRun / EndRun, drapeau Races ignoré.
COMMANDS.RaceSim = function(on: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = RaceService.DebugSetRacing(player, on ~= false)
	return {
		ok = done,
		error = if done then nil else "Studio seulement",
		racing = RaceService.IsRacing(player),
		snowmobile = SnowmobileService.GetDebugState(player).racing,
		snowballBlock = SnowballService.ThrowBlock(player),
	}
end

-- ===== Vestiges d'Émile et histoire =====

local function heritageReply(player: Player): Reply
	local states = HeritageService.GetStates(player)
	if states == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local list = {}
	for _, id in Heritage.Order do
		local state, objectId = HeritageRules.StateOf(states, id)
		table.insert(list, { id = id, state = state, objectId = objectId })
	end
	local index = ValleyService.GetValleyIndex(player)
	local station = if index then ValleyService.GetStationFolder(index) else nil
	local folder = if station then station:FindFirstChild(Heritage.FolderName) else nil
	local models = {}
	if folder then
		for _, child in folder:GetChildren() do
			table.insert(models, child.Name)
		end
		table.sort(models)
	end
	local at = ValleyService.GetCharacterLocal(player)
	return {
		ok = true,
		vestiges = list,
		attribute = player:GetAttribute(ATTR.Heritage),
		models = models,
		character = if at then { x = round1(at.X), z = round1(at.Y) } else nil,
		cents = balanceOf(player),
	}
end

COMMANDS.Heritage = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return heritageReply(player)
end

local function heritageDispatch(name: string, id: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local dispatched, why = Net.DebugDispatch(name, player, id)
	local reply = heritageReply(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	reply.before = before
	reply.note = "réponse au client : ActionResult (refus éventuel : NotOwner, TooFar, Cap, Funds, Locked, Invalid)"
	return reply
end

COMMANDS.HeritageRepair = function(id: unknown, target: unknown): Reply
	return heritageDispatch(Network.Names.HeritageRepair, id, target)
end

COMMANDS.HeritageClear = function(id: unknown, target: unknown): Reply
	return heritageDispatch(Network.Names.HeritageClear, id, target)
end

COMMANDS.HeritageSet = function(id: unknown, state: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = HeritageService.SetStateForDebug(player, id, state)
	local reply = heritageReply(player)
	reply.ok = done
	reply.error = if done
		then nil
		else "identifiant inconnu, état autre que Ruin / Cleared, vestige réparé ou hors Studio"
	return reply
end

COMMANDS.HeritageReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = HeritageService.ResetProfileForDebug(player)
	local reply = heritageReply(player)
	reply.ok = done
	reply.error = if done then nil else "refusé (Studio, store _DEV ou en mémoire seulement)"
	return reply
end

-- DEC-057 : version d'apparence forcée (Studio) d'un genre de décor ou d'une installation fixe ; un genre de décor :
-- tous ses exemplaires refaits ; beauté recalculée. DEC-058 : les PNJ n'ont plus de version (clés refusées).
COMMANDS.LookSet = function(key: unknown, version: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(key) ~= "string" or typeof(version) ~= "number" then
		return { ok = false, error = "usage : LookSet <clé> <version 1..3> [cible]" }
	end
	local done, refusal = UpgradeService.DebugSetLook(player, key, version)
	if not done then
		return { ok = false, error = refusal }
	end
	local refreshed = 0
	local lookTarget = LookRules.Target(key)
	local profile = PlayerDataService.GetProfile(player)
	if lookTarget and lookTarget.scope == "Genre" and profile then
		for _, object in LookRules.ObjectsOf(profile.Data.station) do
			if table.find(lookTarget.kinds or {}, object.kind) ~= nil then
				ConstructionService.RefreshLook(player, object.id)
				refreshed += 1
			end
		end
	end
	pcall(BeautyService.Recompute, player)
	return {
		ok = true,
		key = key,
		version = version,
		refreshed = refreshed,
	}
end

local function storyReply(player: Player): Reply
	local snapshot = StoryService.GetSnapshot(player)
	if snapshot == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local reply: Reply = { ok = true, cents = balanceOf(player) }
	for key, value in snapshot do
		reply[key] = value
	end
	reply.attributes = {
		missions = player:GetAttribute(ATTR.StoryMissions),
		finds = player:GetAttribute(ATTR.StoryFinds),
		souvenirs = player:GetAttribute(ATTR.StorySouvenirs),
		chapter = player:GetAttribute(ATTR.StoryChapter),
	}
	return reply
end

-- ===== Grand chalet du sommet (DEC-059, lot 1) =====

local function summitReply(player: Player, done: boolean?, why: string?): Reply
	local reply = SummitService.GetDebugState(player)
	if done ~= nil then
		reply.ok = reply.ok and done
		reply.error = if done then reply.error else (why or "refusé")
	end
	return reply
end

COMMANDS.Summit = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return summitReply(player)
end

COMMANDS.SummitDiscover = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return summitReply(
		player,
		SummitService.DiscoverForDebug(player),
		"déjà découvert, pas de vallée ou hors Studio"
	)
end

local function summitBlocks(n: unknown, site: unknown, target: unknown, noXp: boolean): Reply
	if target == nil and site ~= nil and site ~= 1 and site ~= 2 then
		site, target = nil, site -- deux arguments dont le second n'est pas un site : c'est la cible
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(n) ~= "number" then
		local name = if noXp then "SummitBlocksNoXp" else "SummitBlocks"
		return { ok = false, error = `usage : {name} <n 0..11> [site 1|2] [cible]` }
	end
	local chosen: number? = if site == 2 then 2 else 1
	local reply =
		summitReply(player, SummitService.SetBlocksForDebug(player, n, chosen, noXp), "hors Studio ou profil absent")
	reply.xp = if noXp then "aucune (records alignés)" else "XP réelle d'un nouvel objet par nouveau bloc"
	return reply
end

-- ATTENTION : donne l'XP RÉELLE (record « Summit ») des blocs nouveaux ; SummitBlocksNoXp pour l'éviter.
COMMANDS.SummitBlocks = function(n: unknown, site: unknown, target: unknown): Reply
	return summitBlocks(n, site, target, false)
end

COMMANDS.SummitBlocksNoXp = function(n: unknown, site: unknown, target: unknown): Reply
	return summitBlocks(n, site, target, true)
end

COMMANDS.SummitVip = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local cents = SummitService.VipForDebug(player)
	local reply = summitReply(player, cents ~= nil, "hors Studio, pas de vallée ou bloc Suite absent")
	reply.credited = cents
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.SummitReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return summitReply(player, SummitService.ResetForDebug(player), "hors Studio ou profil absent")
end

COMMANDS.EarlyMoments = function(arg: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if arg == "reset" and not EarlyMomentService.ResetForDebug(player) then
		return { ok = false, error = "hors Studio ou store de production" }
	elseif typeof(arg) == "number" and not EarlyMomentService.SetPlayOffsetForDebug(player, arg) then
		return { ok = false, error = "hors Studio" }
	end
	return EarlyMomentService.GetDebugState(player) or { ok = false, error = "profil non chargé" }
end

COMMANDS.SummitHint = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return summitReply(player, SummitService.HintForDebug(player), "hors Studio ou pas de vallée")
end

COMMANDS.SummitTrail = function(on: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local value = on == true or on == "on" or on == 1
	return summitReply(player, SummitService.ForceTrailForDebug(player, value), "hors Studio ou pas de vallée")
end

COMMANDS.SummitOpenSeconds = function(seconds: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(seconds) ~= "number" then
		return { ok = false, error = "usage : SummitOpenSeconds <secondes> [cible]" }
	end
	return summitReply(player, SummitService.SetOpenSecondsForDebug(player, seconds), "hors Studio ou pas de vallée")
end

-- Intention par la VRAIE Remote (débit, schéma, contrôles du serveur) ; le résultat part en ActionResult au client.
local function summitDispatch(name: string, args: { unknown }, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local dispatched, why = Net.DebugDispatch(name, player, table.unpack(args))
	local reply = summitReply(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.SummitBuy = function(block: unknown, site: unknown, target: unknown): Reply
	return summitDispatch(Network.Names.SummitBuy, { block, site }, target)
end

COMMANDS.SummitTravel = function(dir: unknown, target: unknown): Reply
	return summitDispatch(Network.Names.SummitTravel, { dir }, target)
end

COMMANDS.SummitMove = function(site: unknown, target: unknown): Reply
	return summitDispatch(Network.Names.SummitMove, { site }, target)
end

COMMANDS.SummitParty = function(target: unknown): Reply
	return summitDispatch(Network.Names.SummitParty, {}, target)
end

COMMANDS.SpawnChoose = function(choice: unknown, target: unknown): Reply
	return summitDispatch(Network.Names.SpawnChoose, { choice }, target)
end

-- ===== Chalets 2 et 3 de l'après-chalet (DEC-092) =====
-- Jamais de remise à zéro du profil : AfterChaletReset ne touche que `ac`.

local function afterReply(player: Player, done: boolean?, why: string?): Reply
	local reply = AfterChaletService.GetDebugState(player)
	if done ~= nil then
		reply.ok = reply.ok and done
		reply.error = if done then reply.error else (why or "refusé")
	end
	return reply
end

COMMANDS.AfterChalet = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return afterReply(player)
end

COMMANDS.AfterChaletPieces = function(chalet: unknown, n: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if (chalet ~= "Refuge" and chalet ~= "Lake") or typeof(n) ~= "number" then
		return { ok = false, error = "usage : AfterChaletPieces <Refuge|Lake> <n> [cible]" }
	end
	return afterReply(player, AfterChaletService.SetPiecesForDebug(player, chalet, n), "hors Studio ou profil absent")
end

COMMANDS.AfterChaletReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return afterReply(player, AfterChaletService.ResetForDebug(player), "hors Studio ou profil absent")
end

-- Intention par la VRAIE Remote (débit, schéma, contrôles du serveur) ; le résultat part en ActionResult au client.
local function afterDispatch(name: string, args: { unknown }, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local dispatched, why = Net.DebugDispatch(name, player, table.unpack(args))
	local reply = afterReply(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.AfterChaletBuy = function(chalet: unknown, n: unknown, target: unknown): Reply
	if typeof(chalet) ~= "string" or typeof(n) ~= "number" then
		return { ok = false, error = "usage : AfterChaletBuy <Refuge|Lake> <n> [cible]" }
	end
	return afterDispatch(Network.Names.PadBuy, { `{chalet}_{n}` }, target)
end

COMMANDS.AfterChaletStyle = function(chalet: unknown, side: unknown, style: unknown, target: unknown): Reply
	return afterDispatch(Network.Names.ChaletStyle, { chalet, side, style }, target)
end

-- ===== Village de montagne (DEC-062, lot 1) =====
-- Jamais de remise à zéro du profil : VillageReset ne touche que `vg`.

local function villageReply(player: Player, done: boolean?, why: string?): Reply
	local reply = VillageService.GetDebugState(player)
	if done ~= nil then
		reply.ok = reply.ok and done
		reply.error = if done then reply.error else (why or "refusé")
	end
	return reply
end

COMMANDS.Village = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return villageReply(player)
end

COMMANDS.VillageOpen = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return villageReply(player, VillageService.OpenForDebug(player), "déjà ouvert, profil absent ou hors Studio")
end

COMMANDS.VillageBuyAll = function(n: unknown, site: unknown, target: unknown): Reply
	if target == nil and site ~= nil and site ~= 1 and site ~= 2 then
		site, target = nil, site -- le second argument n'est pas un site : c'est la cible
	end
	if target == nil and site == nil and n ~= nil and typeof(n) ~= "number" then
		n, target = nil, n -- un seul argument qui n'est pas un nombre : c'est la cible
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local count = if typeof(n) == "number" then n else 25
	local chosen: number? = if site == 2 then 2 else 1
	local reply =
		villageReply(player, VillageService.SetPlatesForDebug(player, count, chosen), "hors Studio ou profil absent")
	reply.xp = "aucune (plaques posées sans débit ni XP)"
	return reply
end

COMMANDS.VillageReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return villageReply(player, VillageService.ResetForDebug(player), "hors Studio ou profil absent")
end

COMMANDS.VillageLots = function(n: unknown, target: unknown): Reply
	if target == nil and n ~= nil and typeof(n) ~= "number" then
		n, target = nil, n -- un seul argument qui n'est pas un nombre : c'est la cible
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local count = if typeof(n) == "number" then n else 6
	local reply = villageReply(player, VillageService.SetLotsForDebug(player, count), "hors Studio ou profil absent")
	reply.xp = "aucune (lotissements posés sans débit ni XP)"
	return reply
end

-- DEC-087 (relecture QA m10) : niveaux 2 et 3 des commerces posés dans l'ordre de la Config, sans débit ni XP.
COMMANDS.VillageLevels = function(n: unknown, target: unknown): Reply
	if target == nil and n ~= nil and typeof(n) ~= "number" then
		n, target = nil, n -- un seul argument qui n'est pas un nombre : c'est la cible
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local count = if typeof(n) == "number" then n else 12
	if count ~= count or count < 0 or count > 12 or count ~= math.floor(count) then
		return { ok = false, error = "usage : VillageLevels [n 0..12] [cible]" }
	end
	local reply = villageReply(
		player,
		VillageService.SetLevelsForDebug(player, count),
		"hors Studio, store ni _DEV ni en mémoire, ou profil absent"
	)
	reply.levels = player:GetAttribute(ClientContract.PlayerAttributes.VillageLevels)
	reply.beautyVillage = player:GetAttribute(ClientContract.PlayerAttributes.BeautyVillage)
	reply.tierVillage = player:GetAttribute(ClientContract.PlayerAttributes.BeautyTierVillage)
	reply.xp = "aucune (plaques de niveau posées sans débit ni XP)"
	return reply
end

-- Relecture QA m10 : clients accueillis (stats.skiersWelcomed) lus, ou fixés à n (VisitorService, seul écrivain).
COMMANDS.Welcomed = function(n: unknown, target: unknown): Reply
	if target == nil and n ~= nil and typeof(n) ~= "number" then
		n, target = nil, n
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil absent" }
	end
	local before = profile.Data.stats.skiersWelcomed
	local ok = true
	if n ~= nil then
		ok = VisitorService.SetWelcomedForDebug(player, n)
	end
	return {
		ok = ok,
		error = if ok then nil else "entier 0..2^31-1 attendu (Studio, store _DEV ou en mémoire, profil chargé)",
		before = before,
		welcomed = profile.Data.stats.skiersWelcomed,
	}
end

COMMANDS.VillageLotBuy = function(n: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(n) ~= "number" or n ~= math.floor(n) or n < 1 or n > 6 then
		return { ok = false, error = "usage : VillageLotBuy <n 1..6> [cible]" }
	end
	local before = balanceOf(player)
	local padId = `Village_Lot{n}`
	local bought, refusal, price = PadService.BuyForDebug(player, padId)
	local reply = villageReply(player, bought, tostring(refusal))
	reply.padId = padId
	reply.price = price
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.VillageBuy = function(n: unknown, site: unknown, target: unknown): Reply
	if target == nil and site ~= nil and site ~= 1 and site ~= 2 then
		site, target = nil, site
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(n) ~= "number" or n ~= math.floor(n) or n < 1 or n > 25 then
		return { ok = false, error = "usage : VillageBuy <n 1..25> [site 1|2] [cible]" }
	end
	local before = balanceOf(player)
	local padId = `Village_{n}_{if site == 2 then "B" else "A"}`
	local bought, refusal, price = PadService.BuyForDebug(player, padId)
	local reply = villageReply(player, bought, tostring(refusal))
	reply.padId = padId
	reply.price = price
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.VillageMove = function(building: unknown, site: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.VillageMove, player, building, site)
	local reply = villageReply(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	return reply
end

-- ===== Contenu V1, lot V1-2 (école de ski) =====

local function v1Reply(player: Player, done: boolean?, why: string?): Reply
	local reply = V1Service.GetDebugState(player)
	if done ~= nil then
		reply.ok = reply.ok and done
		reply.error = if done then reply.error else (why or "refusé")
	end
	return reply
end

COMMANDS.V1 = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return v1Reply(player)
end

COMMANDS.V1Steps = function(building: unknown, n: unknown, site: unknown, target: unknown): Reply
	if target == nil and site ~= nil and typeof(site) ~= "number" then
		site, target = nil, site
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(building) ~= "string" or typeof(n) ~= "number" then
		return { ok = false, error = "usage : V1Steps <bâtiment> <n> [site 1|2|3] [cible]" }
	end
	local chosen = if typeof(site) == "number" then site else 1
	local reply = v1Reply(
		player,
		V1Service.SetStepsForDebug(player, building, n, chosen),
		"bâtiment inconnu, hors Studio ou profil absent"
	)
	reply.xp = "aucune (étapes posées sans débit ni XP)"
	return reply
end

COMMANDS.V1Reset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return v1Reply(player, V1Service.ResetForDebug(player), "hors Studio ou profil absent")
end

-- ===== Contenu V1, lot V1-3 bis (coffre de la cabane, chocolat d'Émile) =====

COMMANDS.Chest = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return TreehouseService.GetDebugState(player)
end

COMMANDS.ChestStore = function(id: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.DecorStore, player, id)
	local reply = TreehouseService.GetDebugState(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	return reply
end

COMMANDS.ChestRestore = function(slot: unknown, x: unknown, z: unknown, rot: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.DecorRestore, player, slot, x, z, rot)
	local reply = TreehouseService.GetDebugState(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	return reply
end

COMMANDS.Chocolate = function(action: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local reply: Reply
	if action == "reset" then
		local done = V1Service.ResetChocolateForDebug(player)
		reply = TreehouseService.GetDebugState(player)
		reply.reset = done
	elseif action == "now" then
		local given, endsAt = TreehouseService.ClaimChocolateForDebug(player)
		reply = TreehouseService.GetDebugState(player)
		reply.given = given
		reply.endsAt = endsAt
	else
		reply = { ok = false, error = 'usage : Chocolate "now"|"reset" [cible]' }
	end
	return reply
end

-- ===== Contenu V1, lot V1-5 (« Jouer seul ») =====

COMMANDS.Solo = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return SoloService.GetDebugState(player)
end

COMMANDS.SoloPlay = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.SoloPlay, player)
	local reply = SoloService.GetDebugState(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	return reply
end

COMMANDS.PublicJoin = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local dispatched, why = Net.DebugDispatch(Network.Names.PublicJoin, player)
	local reply = SoloService.GetDebugState(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	return reply
end

COMMANDS.V1Night = function(day: unknown, target: unknown): Reply
	if target == nil and day ~= nil and typeof(day) ~= "number" then
		day, target = nil, day
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local paid = V1Service.HotelNightForDebug(player, if typeof(day) == "number" then day else nil)
	local reply = v1Reply(player)
	reply.paidCents = paid
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.V1Buy = function(padId: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(padId) ~= "string" then
		return { ok = false, error = "usage : V1Buy <V1_<plaque>_<A|B>> [cible]" }
	end
	local before = balanceOf(player)
	local bought, refusal, price = PadService.BuyForDebug(player, padId)
	local reply = v1Reply(player, bought, tostring(refusal))
	reply.padId = padId
	reply.price = price
	reply.before = before
	reply.after = balanceOf(player)
	return reply
end

COMMANDS.Story = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return storyReply(player)
end

COMMANDS.StoryComplete = function(mission: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local done, why = StoryService.CompleteForDebug(player, mission)
	local reply = storyReply(player)
	reply.ok = done
	reply.error = why
	reply.before = before
	return reply
end

-- Skis du joueur : don de debug (en mémoire, Studio) ; la possession réelle vient de la mission 2.3.
COMMANDS.Skis = function(first: unknown, second: unknown): Reply
	local on = true
	local target = first
	if typeof(first) == "boolean" then
		on = first
		target = second
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local ok = SkiService.GrantForDebug(player, on)
	return { ok = ok, skis = SkiService.GetDebug(player) }
end

COMMANDS.SkisState = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return {
		ok = true,
		skis = SkiService.GetDebug(player),
		walkSpeed = if humanoid then humanoid.WalkSpeed else nil,
		anomalies = MovementService.GetAnomalies(),
	}
end

-- DEC-094 : sensations du ski, côté serveur (sauts, hauteur au-dessus du dernier appui) ; le client publie le reste.
COMMANDS.SkisFeel = function(first: unknown, second: unknown): Reply
	local reset = false
	local target = first
	if typeof(first) == "boolean" then
		reset = first
		target = second
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return {
		ok = true,
		feel = SkiService.GetFeelDebug(player, reset),
		anomalies = MovementService.GetAnomalies(),
		skiAnomalies = SkiService.GetAnomalies(),
		reset = reset,
		note = "client : attributs locaux SkiFeelYawRateMax (°/s, <= 270), SkiFeelLeanMax (°, <= 20), SkiFeelJumps, "
			.. "SkiFeelLandings, SkiFeelAnims, SkiFeelFxActive du Player (Explorer, vue Client)",
	}
end

COMMANDS.StoryAck = function(id: unknown, target: unknown): Reply
	local ackId: unknown = if id == nil then "FirstGlow" else id
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local dispatched, why = Net.DebugDispatch(Network.Names.CinematicSeen, player, ackId)
	local reply = storyReply(player)
	reply.dispatched = dispatched
	reply.dispatchError = why
	reply.before = before
	return reply
end

COMMANDS.StoryReset = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local done = StoryService.ResetProfileForDebug(player)
	local reply = storyReply(player)
	reply.ok = done
	reply.error = if done then nil else "refusé (Studio, store _DEV ou en mémoire seulement)"
	return reply
end

-- ===== Lot V1-G : Guide des Neiges simple (DEC-067) =====

local function guideReply(player: Player, done: boolean?, why: string?): Reply
	local state = GuideService.GetDebugState(player)
	if state == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local input, score = GuideService.PreviewScore(player)
	local reply: Reply = {
		ok = if done == nil then true else done,
		error = if done == false then (why or "refusé") else nil,
		state = state,
		previewInput = input,
		previewScore = score,
		attributes = {
			Flakes = player:GetAttribute(ATTR.Flakes),
			BestFlakes = player:GetAttribute(ATTR.BestFlakes),
			GuideVisitLeft = player:GetAttribute(ATTR.GuideVisitLeft),
			GuideVisitUntil = player:GetAttribute(ATTR.GuideVisitUntil),
			GuideScore = player:GetAttribute(ATTR.GuideScore),
			GuideCriteria = player:GetAttribute(ATTR.GuideCriteria),
			GuideLowest = player:GetAttribute(ATTR.GuideLowest),
			Attractiveness = player:GetAttribute(ATTR.Attractiveness),
		},
		cents = balanceOf(player),
	}
	return reply
end

COMMANDS.Guide = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return guideReply(player)
end

COMMANDS.GuideVisit = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	return guideReply(player, GuideService.ForceVisitForDebug(player), "hors Studio ou profil absent")
end

COMMANDS.GuideEnd = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local before = balanceOf(player)
	local reply = guideReply(player, GuideService.EndVisitForDebug(player), "hors Studio ou profil absent")
	reply.before = before
	return reply
end

COMMANDS.GuideSkip = function(seconds: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(seconds) ~= "number" or seconds ~= seconds or seconds <= 0 then
		return { ok = false, error = "usage : GuideSkip <secondes ouvertes > 0> [cible]" }
	end
	local before = balanceOf(player)
	local event = GuideService.SkipForDebug(player, seconds)
	local reply = guideReply(player, event ~= nil, "hors Studio ou profil absent")
	reply.event = event
	reply.before = before
	return reply
end

COMMANDS.GuideSet = function(flakes: unknown, best: unknown, nextVisitIn: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local function numberOrNil(value: unknown): number?
		return if typeof(value) == "number" and value == value then value else nil
	end
	return guideReply(
		player,
		GuideService.SetForDebug(player, numberOrNil(flakes), numberOrNil(best), numberOrNil(nextVisitIn)),
		"hors Studio ou profil absent"
	)
end

COMMANDS.GuideMission = function(mode: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local value: boolean? = nil
	if mode == "on" then
		value = true
	elseif mode == "off" then
		value = false
	elseif mode ~= "auto" then
		return { ok = false, error = "usage : GuideMission <on|off|auto> [cible]" }
	end
	return guideReply(player, GuideService.SetMissionForDebug(player, value), "hors Studio ou profil absent")
end

-- ===== Lot V1-1 : gains hors ligne (DEC-066) =====

COMMANDS.Offline = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local data = profile.Data
	-- Même règle qu'OfflineService.settle (DEC-107 J) : durée max, plafond du palier (courbe B), rien avant le carnet.
	local maxSeconds = OfflineRules.MaxSecondsFor(data)
	local creditCap = OfflineRules.CreditCapFor(data, CustomerSpend.Permanent(player))
	local eligible = OfflineRules.EligibleFor(data)
	local previews: { [string]: number } = {}
	for label, seconds in { ["4 min"] = 240, ["1 h"] = 3600, ["3 h"] = 3 * 3600, ["8 h"] = 8 * 3600 } do
		local away = table.clone(data.away)
		away.departedAt = os.time() - seconds
		away.wasOpen = true
		away.teleport = false
		local refCap = RenownTier.OfflineRefCap(data)
		previews[label] = (OfflineRules.Settle(away, os.time(), maxSeconds, nil, refCap, creditCap, eligible)).cents
	end
	return {
		ok = true,
		away = table.clone(data.away),
		reference = OfflineService.GetReference(player),
		maxSeconds = maxSeconds,
		creditCap = creditCap,
		eligible = eligible,
		ratePct = OfflineRules.RatePct(data.away.roles),
		lastSettlement = OfflineService.GetLastSettlement(player),
		previewCents = previews,
		attributes = {
			cents = player:GetAttribute(ATTR.OfflineIncomeCents),
			minutes = player:GetAttribute(ATTR.OfflineIncomeMinutes),
		},
		v1 = V1Save.Decode(data.v1),
	}
end

COMMANDS.OfflineSimulate = function(seconds: unknown, target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	if typeof(seconds) ~= "number" or seconds ~= seconds or seconds < 0 then
		return { ok = false, error = "secondes : nombre >= 0 attendu" }
	end
	local before = EconomyService.GetBalance(player)
	local settlement = OfflineService.SimulateAbsenceForDebug(player, seconds)
	return {
		ok = settlement ~= nil,
		error = if settlement then nil else "profil non chargé, session non réglée ou hors Studio",
		settlement = settlement,
		before = before,
		after = EconomyService.GetBalance(player),
		note = "argent RÉEL : il reste dans le profil DEV (sauvegarde PS5 du créateur) après Save",
	}
end

-- ===== Alpha, lot 1 (socle technique) =====

-- Lecture seule : champs v8 tels qu'ils partent sur disque, et taille JSON du profil complet (budget < 16 Ko).
COMMANDS.Alpha = function(target: unknown): Reply
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local encoded = PlayerData.Encode(profile.Data)
	local okJson, json = pcall(function()
		return HttpService:JSONEncode(encoded)
	end)
	local fields: { [string]: any } = {}
	for _, field in
		{ "domain", "staff", "away", "returnReward", "chalet", "collection", "discoveries", "guide", "social" }
	do
		fields[field] = (encoded :: any)[field]
	end
	return {
		ok = true,
		schemaVersion = profile.Data.schemaVersion,
		fields = fields,
		jsonBytes = if okJson then #json else nil,
		budgetBytes = 24 * 1024, -- DEC-065
	}
end

COMMANDS.DayCycle = function(): Reply
	local state = DayCycleService.GetState()
	local attributes: { [string]: any } = {}
	for _, name in ClientContract.WorldAttributes do
		attributes[name] = Workspace:GetAttribute(name)
	end
	return {
		ok = true,
		dayIndex = state.dayIndex,
		phase = state.phase,
		secondsIntoPhase = state.secondsIntoPhase,
		secondsLeft = state.secondsLeft,
		progress = math.round(state.progress * 1000) / 1000,
		clockTime = math.round(state.clockTime * 100) / 100,
		offset = DayCycleService.GetOffset(),
		arrivalFactorNoLights = DayCycleService.ArrivalFactor(false),
		attributes = attributes,
	}
end

COMMANDS.DayCycleSkip = function(seconds: unknown): Reply
	if typeof(seconds) ~= "number" then
		return {
			ok = false,
			error = "secondes attendues (ex. 900 = passer à la nuit depuis l'aube ; 0 = heure réelle)",
		}
	end
	local done = DayCycleService.SetOffsetForDebug(seconds)
	local reply = COMMANDS.DayCycle()
	reply.ok = done
	reply.error = if done then nil else "refusé (Studio seulement, |décalage| <= 30 jours)"
	return reply
end

COMMANDS.SessionRelease = function(): Reply
	local stats = PlayerDataService.GetReleaseStats()
	stats.ok = true
	stats.note = "désactivée en Studio (JobId vide) : à vérifier sur la place de test publiée, deux serveurs"
	return stats
end

-- Sans nom : compteurs de refus. Avec un nom de Remote de l'alpha : appel par la VRAIE chaîne (débit, validation,
-- gestionnaire de refus) ; la réponse ActionResult part au client (error = "Unavailable").
COMMANDS.AlphaGate = function(name: unknown, ...: unknown): Reply
	if name == nil then
		return { ok = true, refusals = AlphaGateService.GetRefusals(), rejections = Net.GetRejections() }
	end
	if typeof(name) ~= "string" or not AlphaGateService.IsGated(name) then
		return { ok = false, error = `Remote de l'alpha non bloquée ou inconnue : {tostring(name)}` }
	end
	local args = table.pack(...)
	local player: Player? = nil
	-- Dernier argument : cible si c'est un joueur, un nom de joueur présent ou un UserId présent.
	local last = if args.n > 0 then args[args.n] else nil
	local candidate = if last ~= nil then resolvePlayer(last) else nil
	if candidate ~= nil and (typeof(last) ~= "number" or Players:GetPlayerByUserId(last :: number) ~= nil) then
		player = candidate
		args.n -= 1
	else
		player = resolvePlayer(nil)
	end
	if player == nil then
		return noPlayer(nil)
	end
	local dispatched, why = Net.DebugDispatch(name, player, table.unpack(args, 1, args.n))
	return {
		ok = true,
		dispatched = dispatched,
		dispatchError = why,
		refusals = AlphaGateService.GetRefusals()[name] or 0,
		note = 'réponse au client : ActionResult { ok = false, error = "Unavailable" } si admise',
	}
end

COMMANDS.StoreName = function(): Reply
	return { ok = true, storeName = PlayerDataService.GetStoreName() }
end

-- ===== Courbe B (DEC-093) : simulation de la bascule, LECTURE SEULE =====

-- Égalité profonde (tables sans cycle) : chemin de la première différence, nil si égales.
local function firstDiff(a: unknown, b: unknown, path: string): string?
	if typeof(a) ~= typeof(b) then
		return `{path} : {typeof(a)} ~= {typeof(b)}`
	end
	if typeof(a) ~= "table" then
		return if a == b then nil else `{path} : {tostring(a)} ~= {tostring(b)}`
	end
	for key, value in a :: any do
		local found = firstDiff(value, (b :: any)[key], `{path}.{tostring(key)}`)
		if found then
			return found
		end
	end
	for key in b :: any do
		if (a :: any)[key] == nil then
			return `{path}.{tostring(key)} : absent ~= présent`
		end
	end
	return nil
end

local function moneyLine(cents: number): string
	return `{Format.MoneyShort(cents)} ({string.format("%d", cents)} c)`
end

-- Prix payés de la station codée : { genre#id = paid } (comparaison avant / après).
local function paidOf(station: any): { [string]: number }
	local out: { [string]: number } = {}
	if typeof(station) ~= "table" then
		return out
	end
	for key, index in { b = 7, s = 3, l = 8 } do
		for _, entry in station[key] or {} do
			if typeof(entry) == "table" and typeof(entry[index]) == "number" then
				local kind = if key == "s" then "Slope" else tostring(entry[2])
				out[`{kind}#{tostring(entry[1])}`] = entry[index]
			end
		end
	end
	return out
end

COMMANDS.RenownDryRun = function(target: unknown): Reply
	if not PlayerDataService.CanResetProfile() then
		return {
			ok = false,
			error = "refusé : seulement en Studio avec le store _DEV ou en mémoire (jamais en production)",
		}
	end
	local player = resolvePlayer(target)
	if player == nil then
		return noPlayer(target)
	end
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local now = os.time()
	-- Copie de la forme disque ACTUELLE : le profil vivant n'est jamais touché.
	local original = PlayerData.DeepCopy((PlayerData.Encode(profile.Data)))
	if Renown.IsCurveB(original.schemaVersion) then
		local restored = RenownRules.Restore(PlayerData.DeepCopy(original) :: any)
		return {
			ok = true,
			note = "profil déjà dans la courbe B (v18, v20, v22 ou v24) : seule la restauration est simulée",
			restoredVersion = if restored then restored.schemaVersion else nil,
			restoredCents = if restored then restored.cents else nil,
		}
	end
	local migrated, err, dropped, corrections =
		PlayerData.MigrateTo(PlayerData.DeepCopy(original), now, PlayerData.CATALOG_CURVE_B_SCHEMA_VERSION)
	if migrated == nil then
		return { ok = false, error = `migration refusée : {tostring(err)}` }
	end
	local encoded18 = PlayerData.Encode(migrated)
	-- Idempotence (TC-CB-02) : relire le profil migré ne change rien.
	local again = PlayerData.MigrateTo(PlayerData.DeepCopy(encoded18), now, PlayerData.CATALOG_CURVE_B_SCHEMA_VERSION)
	local againDiff = if again then firstDiff(PlayerData.Encode(again), encoded18, "v18") else "relecture refusée"
	-- Restauration (TC-CB-09) : copie rn.b -> forme v17 ; argent identique à l'original, prix payés jamais au-dessus.
	local restored = RenownRules.Restore(PlayerData.DeepCopy(encoded18) :: any)
	local restoredOk = restored ~= nil
		and restored.schemaVersion == original.schemaVersion
		and restored.cents == original.cents
		and restored.stats.totalEarned == original.stats.totalEarned
		and restored.stats.customerEarned == original.stats.customerEarned
		and restored.stats.bonusEarned == original.stats.bonusEarned
	local paidBefore, paidAfter = paidOf(original.station), paidOf(encoded18.station)
	local paidRestored = if restored then paidOf(restored.station) else {}
	local paidLines: { string } = {}
	local paidAbove = 0
	for key, before in paidBefore do
		local after = paidAfter[key] or 0
		local back = paidRestored[key] or 0
		if back > before then
			paidAbove += 1
		end
		if after ~= before then
			table.insert(paidLines, `{key} : {Format.MoneyShort(before)} -> {Format.MoneyShort(after)} (retour {back})`)
		end
	end
	table.sort(paidLines)
	local rn = migrated.rn :: any
	local backup = rn.backup
	local minutes = RenownRules.MigrationPoint(original.stats.totalEarned or 0)
	local info = RenownTier.Compute(migrated)
	local fixedFields: { string } = {}
	for _, fix in corrections do
		table.insert(fixedFields, fix.field)
	end
	local size17 = #HttpService:JSONEncode(original)
	local size18 = #HttpService:JSONEncode(encoded18)
	return {
		ok = true,
		storeName = PlayerDataService.GetStoreName(),
		written = false,
		before = {
			version = original.schemaVersion,
			cents = moneyLine(original.cents),
			totalEarned = moneyLine(original.stats.totalEarned),
			customerEarned = moneyLine(original.stats.customerEarned),
			bonusEarned = moneyLine(original.stats.bonusEarned),
		},
		after = {
			version = migrated.schemaVersion,
			cents = moneyLine(migrated.cents),
			totalEarnedEuros = migrated.stats.totalEarned,
			customerEarnedEuros = migrated.stats.customerEarned,
			bonusEarnedEuros = migrated.stats.bonusEarned,
			rest = { rn.rest.total, rn.rest.customer, rn.rest.bonus },
			totalEarnedCents = moneyLine(RenownRules.EarnedCents(migrated, "totalEarned")),
		},
		equivalentMinutes = math.floor(minutes * 10) / 10,
		factor = if backup then backup.factor else nil,
		tier = info.tier,
		tierName = (EconomyRenown.Tiers[info.tier + 1] or {}).name,
		renown = info.renown,
		quarterPct = info.quarterPct,
		revenueFactor = info.factor,
		paidChanged = paidLines,
		paidRestoredAboveOriginal = paidAbove,
		idempotent = againDiff == nil,
		idempotenceDiff = againDiff,
		restoredMatches = restoredOk,
		droppedOnMigration = dropped,
		corrections = fixedFields,
		jsonBytesV17 = size17,
		jsonBytesV18 = size18,
		jsonBytesRn = #HttpService:JSONEncode(encoded18.rn),
	}
end

COMMANDS.RenownJson = function(): Reply
	local values = {
		maxCents = 9_000_000_000_000_000,
		maxSafe = RenownRules.MaxSafe,
		bigCumul = 1_529_094_697_571_622,
		biggestPrice = 8_280_000_000_000,
	}
	local results = {}
	local allOk = true
	for name, value in values do
		local json = HttpService:JSONEncode({ v = value })
		local back = HttpService:JSONDecode(json).v
		local same = back == value and math.floor(back) == back
		allOk = allOk and same
		results[name] = {
			json = json,
			exact = same,
			tostring = tostring(value),
			format = string.format("%d", value),
			short = Format.MoneyShort(value),
		}
	end
	return { ok = allOk, results = results }
end

-- Collection v6 : commandes de Services/CollectionDebug (et leurs lignes d'aide, ajoutées à la suite de « Help »).
CollectionDebug.Register(COMMANDS, resolvePlayer, noPlayer)
-- Modèles de station (DEC-098) : commandes de Services/StationModelDebug.
StationModelDebug.Register(COMMANDS, resolvePlayer, noPlayer)
-- DEC-099 (animation) : télésiège animé (ChairRide, ChairBoard) et compagnons (CompanionsOn, Companion).
ChairRideService.Register(COMMANDS, resolvePlayer, noPlayer)
CompanionService.Register(COMMANDS, resolvePlayer, noPlayer)
-- Coffres v7 (ItemsV7On, Potion, AuroraReset, ItemsV7) et soirs (EveningsOn, Evening ; DEC-105).
ItemsV7Service.Register(COMMANDS, resolvePlayer, noPlayer)
EveningService.Register(COMMANDS, resolvePlayer, noPlayer)
-- Coffres v7, suite : visiteurs touchés (VisitorHits), auras et impacts portés (Aura, Impact).
VisitorHitService.Register(COMMANDS, resolvePlayer, noPlayer)
WornV7Service.Register(COMMANDS, resolvePlayer, noPlayer)
-- DEC-107 G et E : journal des événements d'analyse (Analytics…) et PolicyService des coffres payants (Policy…).
TelemetryService.Register(COMMANDS, resolvePlayer, noPlayer)
RegionPolicyService.Register(COMMANDS, resolvePlayer, noPlayer)
-- Boutique Robux du lancement (DEC-118) : RobuxShopOn, RobuxShop, RobuxReceipt, RobuxPass, RobuxPackReset.
RobuxShopService.Register(COMMANDS, resolvePlayer, noPlayer)
-- Relecture QA du 2026-12-11 (SAV-02, TP-2) : panne DataStore simulée (SaveFail) et état de la sauvegarde (SaveHealth).
PlayerDataService.Register(COMMANDS, resolvePlayer, noPlayer)
-- Relecture QA du 2026-12-11 (S3-29) : série, jour et heure du cadeau du jour (DailySet), état (Daily).
DailyGiftService.Register(COMMANDS, resolvePlayer, noPlayer)
-- Lot G5 : quêtes du jour et de la semaine (QuestsOn, Quests, QuestsRewind, QuestEvent).
QuestService.RegisterDebug(COMMANDS, resolvePlayer, noPlayer)
-- Lot G6 : classements mondiaux (LeaderboardsOn, Leaderboards, LeaderboardsWrite, LeaderboardsRead).
LeaderboardService.RegisterDebug(COMMANDS, resolvePlayer, noPlayer)
-- DEC-148 : notifications et groupe (Community, CommunityTest, CommunityPoll), tests A/B (Experiments).
CommunityService.Register(COMMANDS, resolvePlayer, noPlayer)
ExperimentService.Register(COMMANDS, resolvePlayer, noPlayer)
-- 2026-12-14 : mesure de la base, achat par achat (MeasureBase ; Studio et profil d'essai seulement).
MeasureDebug.Register(COMMANDS, resolvePlayer, noPlayer)
-- 2026-12-17 : nouvelle boucle du début, lot 1 (HandsOnStart, HandsOnPress ; Studio et store de test).
HandsOnService.Register(COMMANDS, resolvePlayer, noPlayer)
-- 2026-12-18 : réparation du téléski du début, cadres de caméra réglés à l'œil (RepairView).
RepairLiftService.Register(COMMANDS, resolvePlayer, noPlayer)
-- 2026-12-18 : plan large de l'ouverture (« La station de Marcel… »), figé et réglé À L'ŒIL comme « HandsOnView ».
--   HandsOnStation(true) puis HandsOnOpening() : la scène s'arrête sur le plan large ; false : elle continue ;
--   HandsOnStation("Réglage", nombre) : change le cadre aussitôt ; "Reset" : Config ; () : valeurs à recopier dans
--   Config/HandsOnOpening.StationView.
local STATION_VIEW_HELP =
	'HandsOnStation true|false | "Reset" | "<réglage>", nombre | (rien) [cible]  (Studio : fige le plan large de l\'ouverture, à lancer avant « HandsOnOpening » ; studs depuis le centre de la place, x à droite, y en haut, z vers l\'entrée ; réglages : FromX, FromY, FromZ (départ), ToX, ToY, ToZ (arrivée), LookX, LookY, LookZ (point regardé), Fov, HoldAt (instant figé, s) ; sans argument : valeurs à recopier dans la Config)'
COMMANDS.HandsOnStation = function(what: unknown, value: unknown, target: unknown): Reply
	-- La cible suit « true|false » et « Reset » directement, ou le nombre d'un réglage.
	local tuning = typeof(what) == "string" and what ~= "Reset"
	local who = if tuning then target else (if value ~= nil then value else target)
	local player = resolvePlayer(who)
	if player == nil then
		return noPlayer(who)
	end
	if not FeatureGate.OverridesAllowed() then
		return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
	end
	if typeof(what) == "boolean" then
		player:SetAttribute(HandsOnOpeningRules.HoldAttribute, if what then true else nil)
	elseif what == "Reset" then
		for _, key in HandsOnOpeningRules.ViewKeys do
			player:SetAttribute(HandsOnOpeningRules.ViewAttribute(key), nil)
		end
	elseif what ~= nil then
		if
			typeof(what) ~= "string"
			or HandsOnOpeningRules.ViewValue(what, nil) == nil
			or typeof(value) ~= "number"
			or value ~= value
		then
			return {
				ok = false,
				error = 'Attendu : true|false, "Reset", ou un réglage et un nombre',
				keys = HandsOnOpeningRules.ViewKeys,
			}
		end
		player:SetAttribute(HandsOnOpeningRules.ViewAttribute(what), HandsOnOpeningRules.ViewValue(what, value))
	end
	local lines: { string } = {}
	for _, key in HandsOnOpeningRules.ViewKeys do
		local current = HandsOnOpeningRules.ViewValue(key, player:GetAttribute(HandsOnOpeningRules.ViewAttribute(key)))
		local changed = current ~= HandsOnOpeningRules.ViewValue(key, nil)
		table.insert(lines, `{key} = {current},{if changed then "  -- réglé" else ""}`)
	end
	print("[HandsOnStation] cadre du plan large :\n\t" .. table.concat(lines, "\n\t"))
	return { ok = true, hold = player:GetAttribute(HandsOnOpeningRules.HoldAttribute) == true, lines = lines }
end
-- 2026-12-17 : menu Objectifs en chapitres (ObjectivesBook ; Studio et store de test).
ObjectivesBookService.Register(COMMANDS, resolvePlayer, noPlayer)
do
	local help = COMMANDS.Help
	COMMANDS.Help = function(...: unknown): Reply
		local reply = help(...)
		if typeof(reply.commands) == "table" then
			for _, line in HandsOnService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in RepairLiftService.Help do
				table.insert(reply.commands, line)
			end
			table.insert(reply.commands, STATION_VIEW_HELP)
			for _, line in ObjectivesBookService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in CollectionDebug.Help do
				table.insert(reply.commands, line)
			end
			for _, line in StationModelDebug.Help do
				table.insert(reply.commands, line)
			end
			for _, line in ChairRideService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in CompanionService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in ItemsV7Service.Help do
				table.insert(reply.commands, line)
			end
			for _, line in EveningService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in VisitorHitService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in WornV7Service.Help do
				table.insert(reply.commands, line)
			end
			for _, line in TelemetryService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in RegionPolicyService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in RobuxShopService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in PlayerDataService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in DailyGiftService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in QuestService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in LeaderboardService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in CommunityService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in ExperimentService.Help do
				table.insert(reply.commands, line)
			end
			for _, line in MeasureDebug.Help do
				table.insert(reply.commands, line)
			end
		end
		return reply
	end
end

function DebugService.Init()
	if not RunService:IsStudio() then
		return
	end
	local existing = ServerScriptService:FindFirstChild(BINDABLE_NAME)
	if existing then
		existing:Destroy()
	end
	local bindable = Instance.new("BindableFunction")
	bindable.Name = BINDABLE_NAME
	bindable.OnInvoke = function(command: unknown, ...: unknown): Reply
		local handler = if typeof(command) == "string" then COMMANDS[command] else nil
		if handler == nil then
			return { ok = false, error = `commande inconnue : {tostring(command)} (essayer "Help")` }
		end
		local ok, result = pcall(handler, ...)
		if not ok then
			return { ok = false, error = tostring(result) }
		end
		return result
	end
	bindable.Parent = ServerScriptService
	print(`[Debug] Studio : outil de playtest prêt (ServerScriptService.{BINDABLE_NAME}, commande "Help")`)
end

return DebugService
