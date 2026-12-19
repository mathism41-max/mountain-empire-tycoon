--!strict
-- RunAll : exécute toutes les specs "<Nom>.spec" de ce dossier et affiche le bilan dans la sortie Studio. Propriétaire : lead-luau-developer.
-- Usage (barre de commande Studio, place construite depuis test.project.json) :
--   require(game.ServerStorage.UnitTests.RunAll)()
-- Renvoie true si tous les tests passent ET si toutes les specs attendues sont présentes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NewStartLayout =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local TestKit = require(script.Parent.TestKit)

-- Nouveau début ALLUMÉ par défaut (Config/Features.NewStart, 2026-12-11) : les specs écrites avant l'allumage testent
-- l'ANCIEN début (drapeau éteint quand elles ont été écrites). Plutôt que de les effacer, le drapeau est forcé à false
-- (NewStartLayout.SetTestOverride) pendant leur chargement et leur exécution, puis rendu à la règle normale.
-- NewStart.spec part de la même base et force lui-même true (ou la règle normale) dans ses tests (`with`, qui rend la
-- dérogation précédente).
-- Attention : la dérogation est celle du module partagé ; pendant RunAll, le jeu en cours voit aussi l'ancien début.
-- Lancer RunAll dans un Play séparé de celui où l'on teste le début.

-- Exécute `spec` avec l'ancien début forcé, puis rend TOUJOURS la règle normale (même en cas d'erreur).
local function withOldStart(spec: TestKit.Spec): TestKit.Spec
	return function(test: TestKit.TestFn)
		NewStartLayout.SetTestOverride(false)
		local ok, err = pcall(spec, test)
		NewStartLayout.SetTestOverride(nil)
		if not ok then
			error(err, 0)
		end
	end
end

-- Specs attendues (jalons 1-5 D3, phases 2 et 3, vestiges et histoire du chapitre 1, alpha, refonte B1, passe PS5 P5) : une spec absente (fichier non synchronisé, renommé) compte comme un échec.
local EXPECTED_SPECS = {
	"AfterChalet.spec",
	"AlphaSocle.spec",
	"PartyMoment.spec", -- 2026-12-18 : moment Fête ×2, scénarios Mythique et Divin
	"RiseRules.spec", -- 2026-12-18 : sortie de neige des bâtiments achetés
	"AutoServe.spec", -- 2026-12-14 : DEC-179, encaissement automatique (zone, cadence, 5 s après 150 s immobile)
	"AntiCheat.spec", -- 2026-12-11 : audit anti-triche des Remotes (SEC-02 Coup de feu, SEC-03 inondation, SEC-04 arguments, SEC-07)
	"Analytics.spec", -- 2026-12-09 : DEC-107 G (entonnoir, départs, argent, budget, boutique), E (PolicyService), C (radio)
	"Arrival.spec", -- 2026-12-09 : arrivée sans caméra volante (chargement de la station, fondu, titre, neige)
	"Assist.spec", -- 2026-12-10 : Paramètres > Aides (Revoir les aides, HintsReplay), file pleine du téléski
	"ArbreV2.spec",
	"ArbreV2Qa.spec",
	"ArbreV2Ui.spec",
	"B6Fixes.spec",
	"BagRules.spec", -- 2026-12-09 : sac de la collection v6 (intentions, rangement, utilisation, annonces, touches)
	"Beauty.spec",
	"BeautyTiers.spec",
	"BeautyTierUi.spec",
	"BootSequence.spec",
	"BuildGeometry.spec",
	"BuildTray.spec",
	"CalmScreen1212.spec", -- 2026-12-12 midi (ui-ux) : casiers vus de près seulement (12 studs), une seule bulle de visiteur à la fois, 8 s entre deux, aucune pendant une réplique ou un écran grisé
	"CapabilityRules.spec", -- 2026-12-09 : voie B (plafonds +50 %, égalité en course, garde de vitesse, aucun effet sur l'argent)
	"Carnet1.spec",
	"CatalogOrder.spec", -- 2026-12-09 : instantané de l'ordre figé du catalogue, ajout à la fin seulement (QA v6 M3)
	"CatalogRemap.spec", -- 2026-12-09 : migration du catalogue v6 -> v7 (schéma v23 / v24, objets retirés en éclats, `dk`, album)
	"Characters.spec",
	"ChimneySmoke.spec", -- 2026-12-11 : fumée des bâtiments sans repère (point estimé) et des maisons du village
	"Cinematic.spec",
	"CinematicLoading.spec",
	"CinematicV2.spec",
	"Collision.spec",
	"ChestOpening.spec", -- 2026-12-09 : ouverture des coffres (DEC-097 point 23, ui-ux) : lumière, bandes, résumé, garantie
	"ChestBonus.spec", -- 2026-12-11 : DEC-136 point 2, bonus des coffres (tables = sim, afficher = tirer, plafond du jour)
	"ChestDraw.spec", -- 2026-12-09 : tirage v6 (givré, diamant, secrets, étoiles, pitié, coffre de glace, offre Mythique)
	"FirstChests.spec", -- 2026-12-11 : DEC-156, premiers coffres sans doublon (écran = tirage), Limited du lancement
	"GiftMoment.spec", -- 2026-12-11 : DEC-155, 1er cadeau au moment du besoin, lagopède offert
	"LaunchPool.spec", -- 2026-12-11 : DEC-156, liste de lancement (65 objets) et LaunchPoolComplete
	"ChestOdds.spec", -- 2026-12-10 : chances par objet (total 100, plancher Épique, pitié, chocolat, Limited, PolicyService)
	"ChestOddsUi.spec", -- 2026-12-10 : fenêtre « Détails » des coffres (DEC-118 : chances par objet, garantie, chocolat, restreint), textes ×2 et VIP
	"ChestLaunchUi.spec", -- 2026-12-10 : achat de coffres (DEC-123 : prix, solde insuffisant, en cours, restreint), secret en %, délai « Détails », coffre de glace
	"ChestOpen.spec", -- 2026-12-09 : ouverture de 1 à 10 coffres gagnés (réserve, plafond des éclats, sac, historique, ChestOpenKind)
	"CollectionSave.spec", -- 2026-12-09 : format compact de la collection v6 (bits, migration, décodage défensif)
	"ConsumableView.spec", -- 2026-12-11 : QA-B3, vue client des potions, aurore et radio (refus = serveur)
	"CollectionV6.spec", -- 2026-12-09 : catalogue v7 (115 + 4 + 3 objets, 18 catégories), capacités, album à 24 pages, impacts, potions
	"Construction.spec",
	"CourbeB.spec", -- 2026-12-09 : branchement de la courbe B (DEC-093), TC-CB-01 à 10, règles pures
	"Customize.spec",
	"DayCycle.spec",
	"DebutModels.spec", -- 2026-12-10 : modèles du début branchés (gares du téléski palier 1, guichet niveau 1, panneau v1)
	"OneCue.spec", -- 2026-12-10 : une seule consigne à la fois (Marcel, bandeau, messages)
	"HudTv.spec", -- 2026-12-10 : 4e essai PS5 (argent au centre et plus grand, ligne fine du Réveil, touche de la Carte)
	"Evenings.spec", -- 2026-12-09 : soirs orangés et violets (DEC-105) : fenêtre, tirage déterministe, annonce, bonus, garde earnRate
	"DailyParty.spec", -- 2026-12-10 soir : cadeau du jour 1 = Fête de 300 s à l'ouverture, glace aux 2e et 3e cadeaux
	"DailyGiftUi.spec", -- 2026-12-10 soir : aperçu du 1er cadeau (montant de Steve + Fête 5 min, « démarre tout de suite »)
	"DailyCalendar.spec", -- DEC-146 : calendrier variante A (cadeaux 1-14, semaine générée, boosts <= ×5, versement unique, migration) ; DEC-147 : v3
	"Retention.spec", -- 2026-12-11 : DEC-148 A1 A3 A6 A7 A8 (notifications, caisse, semaine, groupe, tests A/B)
	"SteveLegacy.spec", -- DEC-147 : « Héritage de Steve » (skins des cadeaux, remise unique, rangs, skin porté, sauvegarde, hors coffres et produits)
	"RaritySkins.spec", -- 2026-12-11 : habillages de rareté des glisses (65 images Approved : Config, pose, repli)
	"RarityFx.spec", -- DEC-149 / DEC-150 : échelle d'effets par rareté (paliers, plan, budget, plus proches, liseré, aurore, traînée de Steve)
	"SubtitlesPrompts.spec", -- 2026-12-10 soir : sous-titres façon cinéma et invite au-dessus de l'objet (ui-ux)
	"DayLighting.spec",
	"DistantView.spec",
	"Domain.spec",
	"Economy.spec",
	"Equip.spec", -- 2026-12-09 : barre d'objets équipables (mains libres / skis), choix du joueur vs automatique
	"Footings.spec",
	"Forest.spec",
	"GadgetBag.spec", -- 2026-12-09 : sac, carte de révélation v2, annonces, réglage des boules (DEC-097, ui-ux)
	"ItemsV7.spec", -- 2026-12-09 : potions, aurore, radio, affiche, pourboire (COFFRES_V7 §4, §5, §7, §8)
	"Groomer.spec",
	"GroomerUpgrades.spec", -- DEC-085 : dameuse améliorable
	"GroomerUi.spec", -- DEC-085 : interface de la dameuse améliorable (ui-ux)
	"GroomerMotion.spec", -- 2026-12-09 : mouvement continu, figurants qui s'écartent
	"SpawnView.spec", -- 2026-12-09 : caméra dégagée à l'apparition (cabane)
	"Guard.spec",
	"Guichet1208.spec",
	"Guide.spec",
	"Heritage.spec",
	"HeritageCinematic.spec", -- 2026-12-09 : « L'héritage d'Émile » (DEC-109), règles pures et données
	"LaunchMinors.spec", -- 2026-12-10 : mineurs de l'audit « prêt au lancement » (m5 commandes admin)
	"LaunchShopUi.spec", -- 2026-12-10 : vues boutique Robux, celebration du pack, quetes du jour (DEC-118)
	"Leaderboard.spec", -- 2026-12-10 : lot G6, classements mondiaux (Utilities/LeaderboardRules)
	"LeaBreak.spec", -- 2026-12-19 : pause café de Léa (éteinte)
	"GreenMockup.spec", -- 2026-12-19 : maquette grise du palier vert (Studio, éteinte)
	"LeaUpgrade.spec", -- 2026-12-12 (ui-ux) : DEC-164, menu Améliorations et son guide à l'embauche de Léa
	"LightingQa.spec",
	"LiveContracts.spec",
	"LoadingVeil.spec", -- 2026-12-10 : voile de chargement plein écran du démarrage (ReplicatedFirst, quand le lever)
	"Look.spec",
	"ModuleNames.spec", -- 2026-12-09 : aucun module nommé comme un membre d'Instance (Config/Capabilities -> ItemCapabilities)
	"MoneyFormat.spec", -- 2026-12-10 : DEC-126, euros entiers (Format, Config/MoneyDisplay), bornes 0 à 2^53 - 1
	"Motion.spec",
	"Mountain.spec",
	"Movement.spec",
	"NewStart.spec", -- 2026-12-11 : lot 0 du nouveau début (drapeau allumé le soir, contrat Types/NewStart, identifiants de l'arche)
	"NewsPage.spec", -- 2026-12-10 : page « Nouveautés » (nouveau, bientôt, secrets ; décision du créateur), invite « Il te manque »
	"Notices.spec",
	"OpeningOff.spec", -- 2026-12-10 : ouverture du premier lancement retirée (Cinematics.OpeningEnabled, ChooseArrival)
	"PadP5.spec",
	"Palier1Bois.spec", -- 2026-12-10 : palier 1 « bois » de l'Art (tapis, canon, location, ligne du téléski)
	"PadPlaces.spec",
	"PlayFixes1208.spec",
	"PlayerData.spec",
	"PlayTest1211.spec", -- 2026-12-12 : test PS5 de 2 joueurs (pas bleus continus, une seule invite, boutons présentés, sapin contourné)
	"PlayTest1212Midi.spec", -- 2026-12-12 midi : avertissement lisible (temps vu), pas guides sans V (cible payable gardée, tracé droit), zone d'encaissement élargie
	"PriseEnMain.spec",
	"PurchaseJoy.spec", -- 2026-12-09 : retours d'achat (DEC-095, ui-ux)
	"Quest.spec", -- 2026-12-10 : quêtes du jour et de la semaine (lot G5 ; QA G1 M1, M2, M3, m2 ; réclamation automatique)
	"RarityReveal.spec", -- 2026-12-09 : déblocage par rareté (DEC-097, ui-ux)
	"Reequilibrage.spec",
	"Refonte.spec",
	"RefonteB2.spec",
	"Relief.spec",
	"Respec.spec", -- 2026-12-11 : DEC-136 point 3 (SEC-06), 1 redistribution des ❄ toutes les 20 h réelles
	"RigHold.spec", -- 2026-12-10 : test PS5 de « L'héritage » : accessoires soudés au corps, clé tenue dans la paume, Steve en R15
	"RenownQuarters.spec", -- 2026-12-09 : quartiers de renommée, option A (MODELES_STATION §8.1, tests (a) à (e))
	"RobuxShop.spec", -- 2026-12-10 : boutique Robux (DEC-118) : reçus idempotents, pack 24 h, ×2 du pack, pass ×2, budget
	"SaveV6.spec",
	"SaveV7.spec",
	"SaveV8.spec",
	"SerialRules.spec", -- 2026-12-09 : numéros de série des diamants givrés (collection v6, point 4)
	"SaveV9.spec",
	"SecondCounter166.spec", -- 2026-12-12 : DEC-166, plaque du 2e guichet posée et achetable après le carnet (seule)
	"SaveV19.spec", -- 2026-12-09 : schéma v19 (versions par paires, refus d'un serveur plus ancien, longueur de l'ordre figé, historique)
	"SceneEarnings.spec", -- 2026-12-12 : DEC-163, argent pendant « L'héritage », bilan de la scène, réparation après 2 achats
	"GainFx.spec", -- 2026-12-12 : effet sur chaque gain (pieces qui volent, regroupement, plafond, mouvements reduits)
	"Settings.spec",
	"ShuttleR15.spec", -- 2026-12-12 midi (DEC-165) : passagers de la navette en vrais R15 (apparence des prochains visiteurs, sortie, marche, relais), chaussée du quai cachée
	"SkillVisuals.spec",
	"Skis.spec", -- DEC-089 point 3, DEC-090 : skis du joueur
	"SpeedGuard.spec", -- 2026-12-11 : SEC-01, contrôle de vitesse (budget cumulé, montée, saut non annoncé, expulsion)
	"SkiFeel.spec", -- DEC-094 : sensations du ski (rotation, inclinaison, saut, gerbe)
	"Snow.spec",
	"Snowball.spec", -- 2026-12-09 : boules de neige (§16.5.6), service prêt mais éteint
	"Snowmobile.spec", -- 2026-12-09 : motoneige du joueur (DEC-097 point 12), service prêt mais éteint
	"SnowmobileObstacle.spec", -- 2026-12-12 : obstacles de la motoneige sur de vraies pièces (plaque d'apparition, marche franchissable)
	"SnowmobileFx.spec", -- 2026-12-11 : habillages 3D, effets, sons muets et capacités de la motoneige (exception à DEC-161)
	"SnowmobileSkins.spec", -- 2026-12-11 : écran des habillages (règle d'équipement, Remote SnowmobileSkinEquip, sous-clé ms)
	"Spots.spec",
	"Streaming.spec", -- 2026-12-11 : correctifs du chargement (audit perf-chargement : C-01 à C-06, C-14, C-16)
	"StationCodec.spec",
	"Story.spec",
	"StoryChapters.spec",
	"Summit.spec",
	"SummitLot2.spec",
	"TBarPad165.spec", -- 2026-12-12 : DEC-165/166, une seule plaque au sol pour le téléski (TBar1, « Téléski +25 % »), menu Améliorer ensuite
	"Track.spec",
	"U0BFixes.spec",
	"U0CFixes.spec",
	"U0Guichet.spec",
	"U0Speed.spec",
	"U0Story.spec",
	"U1Ui2.spec",
	"UpgradeReveal166.spec", -- 2026-12-12 : DEC-166, améliorations dévoilées du menu Améliorer (3 visibles, carte « ? », ui-ux)
	"UpgradeHintRules.spec", -- 2026-12-11 : flèche verte du nouveau début, lot 3 (UI/UpgradeHintRules, demande ui-ux)
	"UpgradeSteps1208.spec",
	"V1BarCabin.spec",
	"V1Chest.spec",
	"V1Guide.spec",
	"V1Hotel.spec",
	"V1Level2.spec",
	"V1Offline.spec",
	"V1School.spec",
	"V1Solo.spec",
	"Village.spec",
	"VillageArt.spec",
	"VillageLevels.spec",
	"VillageLots.spec",
	"Visitor.spec",
	"VisitorHit.spec", -- 2026-12-09 : coffres v7, visiteurs touchés (serveur), thermos, auras et impacts (DEC-097)
	"Wildlife.spec", -- 2026-12-09 : animaux sauvages animés du décor, éteints
	-- Point 6 du Studio Director (2026-12-09) : specs de l'interface ui-ux (modèles, plans, noms, motoneige, histoire) et
	-- des modèles de station (types et plans, sauvegarde v21 / v22, Remotes).
	"BuildMenu.spec",
	"CollectionNames.spec",
	"PlanThumbs.spec",
	"PlanUnlockPage.spec",
	"SaveV21.spec",
	"SnowmobileUi.spec",
	"StationModelRequests.spec",
	"StationModels.spec",
	"StoryTexts.spec",
	-- Points 6.5 à 6.8 (2026-12-09) : décors visibles et quartiers, ligne du télésiège d'Émile (mission 2.1).
	"ChairLine.spec",
	"StationDecor.spec",
	-- DEC-099 (2026-12-09) : télésiège animé (cycle des sièges, embarquement), compagnons, routines des visiteurs.
	"ChairCycle.spec",
	"ChairFollow.spec", -- 2026-12-11 : SEC-A, suivi du siège du télésiège (exemption retirée si le joueur décroche)
	"Companions.spec",
	"VisitorMotion.spec",
	-- DEC-102 (2026-12-09) : dameuse réaliste (neige devant la lame, traces, phares, gyrophares, son).
	"GroomerFx.spec",
	-- DEC-104 (2026-12-09) : filtres d'image à choisir au test PS5.
	"ImageGrade.spec",
	-- DEC-103 (2026-12-09) : petits détails du télésiège (bouffée, grincement, gestes de la file).
	"LiftLife.spec",
	-- 2026-12-09 (retour du créateur sur « L'héritage ») : téléski de Steve restauré et persistant.
	"HeritageLift.spec",
	-- DEC-113 (2026-12-09, ui-ux) : menus v2 (Fermer, onglets, voyants, survol, aides, carnet des quêtes).
	"MenusV2.spec",
	"MenuBlur.spec", -- 2026-12-11 (ui-ux) : léger flou partagé derrière les menus (UI/MenuBlurRules)
	"QuestBook.spec", -- 2026-12-11 (ui-ux) : page « Du jour » du journal, bandeau des soirs, Fête offerte au carnet
	"PotionsUi.spec", -- 2026-12-11 (ui-ux) : écrans des objets à lancer (UI/PotionsRules, 12 refus, bandeau de l'aurore)
	-- U1 (2026-12-09, DEC-108, DEC-110, DEC-111) : réparation jouée, projecteur, prochaine action de « Bon retour ».
	"HeritageBolt.spec",
	"Spotlight.spec",
	-- 2026-12-11 (DEC-157 point 5, DEC-158) : file unique des nouveautés du début, guides vus sauvegardés.
	"NoveltyQueue.spec",
	"NewStartUi.spec", -- 2026-12-11 : tour de la place, répliques N1-N10 de Marcel, interface bouton par bouton
	"GuideSeen.spec",
	"HandsOnShapes.spec", -- 2026-12-17 : 2 formes de la 1re piste verte (interrupteur HandsOnShapes, Remote HandsOnShape)
	"HandsOnSave.spec", -- 2026-12-17 : achats du début sauvegardés (champ facultatif `handsOn` / `ho`)
	"HandsOnTrack.spec", -- 2026-12-17 : storyboard du début (téléski court, couloir, 1er skieur, planque du PC)
	"RepairLift.spec", -- 2026-12-18 : réparation du téléski du début (décor abîmé, 3 appuis, cadres, lampes)
	"HandsOnGuide.spec", -- 2026-12-17 : pas au sol de la boucle du début (1re fois de chaque action, pas qui reviennent)
	"HandsOnOpening.spec", -- 2026-12-17 : ouverture « Marcel sur son banc » (séquence, quand la jouer, horloge, neige, clé)
	"BuyAll.spec", -- 2026-12-11 : DEC-144 point 4, « Tout acheter » par ligne (UpgradeRules.PlanBuyAll, Remote StepBuyAll)
	"TrialProfile.spec", -- 2026-12-11 : profil d'essai de Studio, le reset du nouveau début refuse le vrai profil
	"NextAction.spec",
	"Welcome.spec",
	"EarlyMoments.spec", -- 2026-12-10 : U1, coffre de bienvenue de Marcel vers 10 min (DEC-111 n° 8, DEC-130 §2) et navette « waouh » (DEC-110 n° 6)
	-- U1 (2026-12-10, DEC-110 §1, §4, §5) : kit du début (réveil de la station, clé de Steve, secrets, oiseau guide).
	"StartKit.spec",
	-- DEC-115 (2026-12-10) : vrais personnages Roblox R15 (visiteurs d'abord).
	"CharacterRigs.spec",
	"R15Clips.spec", -- 2026-12-10 : animations R15 de l'Art branchées (priorités, repli, Ski/Queue, gestes de Marcel, Steve après le boulon)
	-- 3e Play du 2026-12-10 : caméra arrêtée devant les modèles de l'Art, tapis du guichet recalé.
	"CameraShell.spec",
	-- DEC-133 (2026-12-10 soir) : arène 3D d'ouverture des coffres (durées par rareté, roue, cercle, leurres, mouvements).
	"ChestArena.spec",
	"ChestExactOdds.spec", -- 2026-12-17 : vrais chiffres de l'objet exact (compteur = fenêtre « ? »)
	-- Lot Lead 2 « monde vivant » (2026-12-10, DEC-103) : traces de pas et de skis, neige des sapins, fumée des cheminées.
	"SnowLife.spec",
	-- Monde vivant 2 (2026-12-10, DEC-103) : chamois de la crête, enfant au forfait (cadence rare, exclusions).
	"LivingWorld2.spec",
	-- 2026-12-10 (ui-ux) : carte du forfait de l'enfant (UI/KidPassCardRules) ; icônes « Carnet de Steve » (UI/Icons).
	-- Ajoutées à la liste attendue le 2026-12-11 (proposition QA de ui-ux) : déjà lancées par RunAll, désormais
	-- comptées comme un échec si elles disparaissent.
	"KidPassCard.spec",
	"IconsCarnet.spec",
	"IncomeLine.spec", -- 2026-12-12 : DEC-162, gains par minute sous l'argent (UI/IncomeLineRules, demande ui-ux)
	"AutoShare.spec", -- 2026-12-12 : DEC-163, part automatique au guichet, file plafonnée avant Léa, conseil N11 de Marcel
	-- Relecture QA de la sauvegarde du 2026-12-11 : verrou de session (SAV-05), panne DataStore (SAV-02), trace d'un
	-- profil réécrit (SAV-04), champ non fini (SAV-07).
	"SessionLock.spec",
	"SaveBanner.spec", -- 2026-12-11 : bandeau « sauvegarde en attente » (ui-ux)
	"StartupLoad.spec", -- 2026-12-11 : chargement du début de 20 à 25 s (phases, barre, durée, relais du voile)
	"WarmStart.spec", -- 2026-12-12 : retour sur sa station peuplée (VisitorRules.WarmStart), nouveau profil vide, aucun crédit
	"PlayTest1212.spec", -- 2026-12-12 : test PS5 du créateur (files hors du guichet, point photo, cadeau, Marcel N9)
	"MultRules.spec", -- 2026-12-13 : DEC-172 / DEC-173 lot 1, achats qui multiplient la recette (règles pures, drapeau éteint)
	"MultIncome.spec", -- 2026-12-13 : DEC-172 / DEC-173 lot 2, recette et gardes × facteur ; éteint = calculs d'avant
	"MultPrices.spec", -- 2026-12-13 : DEC-172 / DEC-173 lot 3, prix de l'échelle par clé, remboursements, 65e pastille
	"StationBuyAll.spec", -- 2026-12-13 : DEC-172 §4 lot 4, « Tout acheter » de la station (UpgradeRules.PlanStation)
	"MultDisplay.spec", -- 2026-12-13 : DEC-172 lot 5, UI/MultDisplayRules (Scaled, PercentText, KeyForPad)
	"NextStep.spec", -- 2026-12-15 : DEC-181, « Pour aller plus loin » d'un menu bloqué (UI/NextStepRules)
	"MultNoDrop.spec", -- 2026-12-14 : test PS5, aucun achat ne baisse le facteur ni la base du guichet ; fin de Fête
	"OfflineMult.spec", -- 2026-12-15 (DEC-185) : hors ligne 10 %, 2 h puis 4 h au plus
	"Audit1712.spec", -- 2026-12-17 (audit Fable, points A et B) : coffre jamais au prix minimum au retour, référence hors ligne relue intacte
	"MultTierLock.spec", -- 2026-12-14 : option A cachée, clé d'un palier fermé ni vendue ni affichée
	"PS5Lot1412.spec", -- 2026-12-14 : €/s affichés sans Fête, trouvaille de Steve, Fête offerte, catalogue Bâtir
	"MeasureKeys.spec", -- 2026-12-14 : liste d'achats de MET_Debug « MeasureBase » (clés, inventaire du simulateur, CSV collé)
	"ObjectiveGate.spec", -- 2026-12-15 : une quête ne demande jamais un achat caché (objectif en attente)
	"ObjectivesBook.spec", -- 2026-12-17 : menu Objectifs en chapitres (réclamation, repères, argent en direct, Ma station)
	"StartGoals.spec", -- 2026-12-19 : objectifs jusqu'à Léa, boulon facultatif, vue au comptoir vide, solde en continu
	"ObjectivesBookUi.spec", -- 2026-12-17 (ui-ux) : carnet Objectifs | Ma station, ligne « Objectif : » du HUD
}

return function(): boolean
	local specs: { { name: string, spec: TestKit.Spec } } = {}
	local children = script.Parent:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)
	for _, child in children do
		if child:IsA("ModuleScript") and child.Name:sub(-5) == ".spec" then
			NewStartLayout.SetTestOverride(false)
			local ok, spec = pcall(require, child)
			NewStartLayout.SetTestOverride(nil)
			if ok and typeof(spec) == "function" then
				local run = spec :: TestKit.Spec
				table.insert(specs, { name = child.Name, spec = withOldStart(run) })
			else
				warn(`[UnitTests] Spec illisible {child.Name} : {spec}`)
				table.insert(specs, {
					name = child.Name,
					spec = function(test: TestKit.TestFn)
						test("chargement", function()
							error(tostring(spec))
						end)
					end,
				})
			end
		end
	end

	local missing = 0
	for _, expected in EXPECTED_SPECS do
		if script.Parent:FindFirstChild(expected) == nil then
			missing += 1
			warn(`[UnitTests] ÉCHEC spec attendue absente : {expected}`)
		end
	end

	local result = TestKit.Run(specs)
	for _, failure in result.failures do
		warn(`[UnitTests] ÉCHEC {failure}`)
	end
	print(
		`[UnitTests] {#specs} spec(s) : {result.passed} réussi(s), {result.failed} échoué(s)`
			.. (if missing > 0 then `, {missing} spec(s) attendue(s) absente(s)` else "")
	)
	return result.failed == 0 and missing == 0
end
