--!strict
-- V1 (types) : contrats du contenu de la V1 (DEC-066, docs/design/CONTENU_V1.md) : plaques sauvegardées dans l'entier `v1` du profil, gains hors ligne et leur carte de retour. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Écrit au lot V1-1, AVANT le code des lots V1-2 à V1-6.
-- Codage de `v1` : Utilities/V1Save. Gains hors ligne : Utilities/OfflineRules et OfflineService. Valeurs :
-- Config/EconomyAlpha.V1 et Config/EconomyAlpha.Offline.
--
-- Règles communes : montants en CENTIMES entiers (D11) ; horodatages = os.time() du SERVEUR ; identifiants
-- SAUVEGARDÉS (rang du bit) : ne jamais réordonner V1_PLATES.

-- ===== Plaques de la V1 (CONTENU_V1 §3.2 à §3.6, §3.9) =====

-- Une plaque = une étape d'un bâtiment (DEC-060). Rang dans V1_PLATES = bit 0..13 de `v1`.
export type V1PlateId =
	"School1" -- école : terrain des débutants et tapis
	| "School2" -- école : chalet de l'école
	| "School3" -- école : enseigne, moniteurs, 1er cours
	| "AltBar1" -- bar d'altitude : terrasse et comptoir
	| "AltBar2" -- bar d'altitude : chalet, poêle, ouverture
	| "Treehouse1" -- cabane : plateforme et échelle
	| "Treehouse2" -- cabane : cabane, toit et lanterne
	| "Hotel1" -- hôtel : fondations et rez
	| "Hotel2" -- hôtel : étages et balcons
	| "Hotel3" -- hôtel : toit, enseigne, 1re nuit
	| "SchoolL2_1" -- école niv. 2 : 2e tapis et jardin des neiges
	| "SchoolL2_2" -- école niv. 2 : club des moniteurs
	| "HotelL2_1" -- hôtel niv. 2 : aile des suites
	| "HotelL2_2" -- hôtel niv. 2 : spa et salon panoramique

-- Bâtiment par étapes de la V1 (clé de Config/EconomyAlpha.V1).
export type V1Building = "School" | "AltBar" | "Treehouse" | "Hotel" | "SchoolL2" | "HotelL2"

-- État décodé de `v1` (Utilities/V1Save.Decode).
export type V1State = {
	plates: number, -- masque des 14 plaques (bit n-1 = V1_PLATES[n])
	schoolSiteB: boolean, -- bit 14 : école sur School_B (sinon School_A)
	hotelSiteB: boolean, -- bit 15 : hôtel sur Hotel_B (sinon Hotel_A)
	barSite: number, -- bits 16-17 : 0 = AltBar_A, 1 = AltBar_B, 2 = AltBar_C
	treehouseSite: number, -- bits 18-19 : 0 = Treehouse_A, 1 = Treehouse_B, 2 = Treehouse_C
	spawnTreehouse: boolean, -- bit 20 : apparition à la cabane (cabane achevée seulement)
	chocolateDay: number, -- bits 21-36 : jour UTC du dernier chocolat d'Émile (0 = jamais ; lot V1-3 bis)
}

-- ===== Gains hors ligne (CONTENU_V1 §3.7, PHASE4 B1, DEC-066 point 8) =====

-- Issue d'un règlement au chargement (OfflineRules.Settle). "Paid" seulement verse de l'argent.
export type OfflineOutcome =
	"Paid"
	| "None" -- rien à verser : déjà versé (horodatage consommé) ou profil sans départ connu
	| "Teleport" -- départ par « Jouer seul » / retour public : ce n'est pas une absence
	| "Closed" -- station fermée au départ
	| "Future" -- date de départ dans le futur (horloge incohérente) : 0 €, aucune erreur
	| "TooShort" -- absence de moins de Offline.MinAbsenceSeconds (5 min)
	| "NoReference" -- aucun revenu de référence (jamais 60 s de station ouverte)
	| "Awakening" -- DEC-107 J : profil encore dans le Réveil (avant le carnet) : rien, le Réveil reprend où il en était

export type OfflineSettlement = {
	outcome: OfflineOutcome,
	cents: number, -- centimes versés (0 sauf "Paid")
	seconds: number, -- absence COMPTÉE (bornée par OfflineRules.MaxSecondsFor : 2 h à 8 h, DEC-107 J)
	absenceSeconds: number, -- absence réelle (0 si inconnue ou future)
	ratePct: number, -- taux en points de pourcentage (15 + 5 par poste, au plus 25)
	capped: boolean, -- DEC-107 J : crédit réduit au plafond du palier (« coffre du veilleur plein », texte : ui-ux)
}

-- CONTRAT pour ui-ux (carte « Pendant ton absence, tes skieurs ont rapporté X € », son de caisse) :
-- Remote "Notice" (Types/Network, serveur -> client, RemoteEvent fiable, affichage seulement), UN argument de forme
-- Types/Alpha.Notice restreinte à :
--   { kind = "OfflineIncome", cents = <centimes versés, entier > 0>, minutes = <absence comptée, minutes entières> }
-- Envoyée au plus UNE fois par session, juste après le chargement du profil (avant DataState = "Loaded" : Roblox garde
-- l'événement en file jusqu'à la connexion du premier écouteur client de "Notice"). Jamais envoyée pour 0 €.
-- Repli (carte montrée après une cinématique, ou écouteur branché tard) : attributs Player OfflineIncomeCents et
-- OfflineIncomeMinutes (ClientContract.PlayerAttributes), posés en même temps, 0 sinon ; lecture seule. Le client ne
-- répond rien (aucune Remote de réclamation : R3).
export type OfflineIncomeNotice = { kind: "OfflineIncome", cents: number, minutes: number }

-- ===== Plaques par étapes de la V1 (lot V1-2, moteur commun : Utilities/V1Rules, Services/V1Service) =====

-- Identifiant d'une plaque V1 (Remote PadBuy existante, aucune Remote en plus) : « V1_<V1PlateId>_<A|B|C> »
-- (ex. "V1_School1_A", "V1_SchoolL2_1_B"). Le site (A, B, C) n'est choisi qu'à la 1re étape ; les suivantes sont
-- posées sur le site retenu. Modèles : Station/Pad_V1_<…> (mêmes attributs ClientContract.PadAttributes que les autres
-- plaques ; Icon = bâtiment ; State "Locked" + Condition avant le déblocage, voir V1Condition).
export type V1PadId = string

-- Condition affichée sur une plaque grise (PadAttributes.Condition) : "Clients<n>" (n-ième client accueilli, ex.
-- "Clients1500"), ou "Needs<condition>" (ex. "NeedsChairlift", "NeedsSchoolOpen"). "" : plaque ouverte. Textes : ui-ux.
export type V1Condition = string

-- Contexte d'un achat ou de l'affichage (lu par le serveur dans le profil : jamais fourni par le client).
export type V1Context = {
	skiersWelcomed: number, -- stats.skiersWelcomed
	chairlift: boolean, -- un télésiège est posé (profil : station.lifts)
	cents: number, -- solde
	guideBest: number?, -- lot V1-G : meilleur niveau du Guide des Neiges (guide.best ; nil = 0), condition "GuideFlakes<n>"
}

-- Plaque visible (V1Rules.Visible) : une par site possible à la 1re étape, une seule (site retenu) ensuite.
export type V1VisiblePlate = {
	padId: V1PadId,
	plate: V1PlateId,
	building: V1Building,
	step: number,
	site: number, -- 1 = A, 2 = B, 3 = C
	price: number, -- centimes (Config/EconomyAlpha.V1)
	state: "Open" | "Locked",
	condition: V1Condition,
}

-- École de ski (CONTENU_V1 §3.2, DEC-066 point 1 : effet dès l'étape 1), calculée par le SERVEUR à partir de `v1`
-- (V1Rules.SchoolEnv) et lue par la simulation (Types/Visitor.StationEnv.school). nil : aucune école.
-- Règle des élèves : à chaque client encaissé, part `share` ; un élève de plus si le tapis a de la place (au plus
-- `studentsPerMinute` sur toute fenêtre de 60 s). L'élève paie comme les autres + `lessonCents` × Fête, puis skie sur
-- le terrain des débutants (ni téléski ni télésiège). Détail : Utilities/VisitorRules.
export type SchoolEnv = {
	studentsPerMinute: number, -- capacité du tapis (8, 14, 18 ; niv. 2 : 27, 36)
	share: number, -- part des clients encaissés qui prennent un cours (0,10 ; 0,15 ; 0,20…)
	lessonCents: number, -- prix du cours (0 avant l'étape 3, puis 650)
}

-- Hôtel (lot V1-4, CONTENU_V1 §3.5, DEC-067 point 3), calculé par le SERVEUR à partir de `v1` (V1Rules.HotelEnv) :
-- nil tant que Hotel3 n'est pas acheté. `blocks` : chambres du niveau 1 puis, si le niveau 2 est fini, ses suites.
-- Nuit payée à chaque aube (V1Service, raison de crédit "Customer", station ouverte seulement) =
-- Σ chambres × occupation(flocons de la note en cours) × prix de la nuit (SnowGuideRules.HotelNightCents) ; ses clients
-- skient aussi : taux d'arrivée × (1 + arrivalsPct / 100) (VisitorRules.VillageArrivalFactor).
export type HotelBlock = { rooms: number, nightCents: number }
export type HotelEnv = {
	blocks: { HotelBlock },
	arrivalsPct: number, -- % de clients en plus (4 ; 7 avec les suites du niveau 2)
}

-- Bar d'altitude (lot V1-3, CONTENU_V1 §3.3), calculé par le SERVEUR (V1Rules.AltBarEnv) : nil tant que AltBar2 n'est
-- pas acheté. À l'arrivée en haut du télésiège, une part `chairShare` des skieurs achète un vin chaud ou une soupe
-- (`priceCents`, × Fête), au même encaissement que les autres recettes (journal « Customer »). Aucun revenu par seconde.
export type AltBarEnv = {
	chairShare: number, -- part des skieurs du télésiège qui achètent (0,25)
	priceCents: number, -- 450
}

-- CONTRAT pour ui-ux (lecture seule, aucune Remote en plus) :
-- - Attribut Player `V1State` (number) = entier `v1` du profil (Utilities/V1Save.Decode) : plaques et sites.
-- - Attribut Player `SchoolStudents` (number) : élèves passés au tapis pendant les 60 dernières secondes simulées.
-- - Attribut Player `ThirdSlopeGoal` (string) : "" (pas encore de télésiège), "Open" (télésiège posé, objectif « Trace
--   une 3e piste depuis le télésiège » à montrer), "Done" (prime versée). Prime : objectif "ThirdSlope" de
--   Config/Economy.Objectives (ObjectiveService, attribut ObjectivesDone).
-- - ProgressEvent { kind = "V1Plate", building, step, plate, count } après chaque achat payé ; { kind = "PadsChanged" }.
-- - Prime « Ouvre ton école de ski » : objectif "OpenSkiSchool" (versé par V1Service à l'achat de School3).
-- - Bar d'altitude (lot V1-3) : prime « Ouvre le bar d'altitude » = objectif "OpenAltBar" (1 400 €, à l'achat de AltBar2) ;
--   ProgressEvent V1Plate (building = "AltBar"). Conditions de la plaque grise : "Clients4000", puis "NeedsChairlift".
--   Noms : Strings.V1.Short / Full (AltBar1, AltBar2), Buildings.AltBar, Opened.AltBar, enseigne Village.Signs.AltBar2.
-- - Cabane dans les arbres (lot V1-3) : 2 plaques (Treehouse1, Treehouse2), aucune prime, aucun revenu. Conditions de la
--   plaque grise : "NeedsSchoolOpen" (visible dès la 1re étape de l'école). Noms : Short / Full (Treehouse1..2),
--   Buildings.Treehouse, Opened.Treehouse. Apparition à la cabane : Remote existante SpawnChoose("Chalet") (acceptée
--   quand la cabane est finie, refusée "Locked" sinon) ; attribut Player SpawnChoice = "Chalet" tant que le bit est posé.
-- - Hôtel (lot V1-4) : prime « Ouvre ton hôtel » = objectif "OpenHotel" (6 000 €, à l'achat de Hotel3) ; ProgressEvent
--   { kind = "HotelNight", cents, rooms, occupancy, flakes } à chaque nuit payée (cents > 0 : « Hôtel : +2 754 € »,
--   son de caisse, pièces ; jamais envoyé station fermée) ; ProgressEvent V1Plate (building = "Hotel", step = 3, count =
--   3) à l'ouverture : cinématique « Premier hôtel » (8 s, texte du narrateur). Conditions de la plaque grise :
--   "Clients6000", puis "NeedsGuideFlakes3". Noms de plaque : Strings.V1.Short / Full (Hotel1..3), Buildings.Hotel,
--   Opened.Hotel, enseigne Strings.Village.Signs.Hotel3.
-- - Coffre de la cabane (lot V1-3 bis, TreehouseService ; cabane FINIE exigée) : Remotes EXISTANTES DecorStore(id) et
--   DecorRestore(place, x, z, cran, degrés?) (x, z locaux à la vallée comme BuildPlace) ; réponse ActionResult { action =
--   "DecorStore" | "DecorRestore", ok, error?, id?, kind?, slot?, stored? } ; refus : "Locked" (cabane pas finie), "Cap"
--   (20 places pleines), "Invalid" (pas une décoration de sa station / place vide), puis ceux d'une pose normale
--   (OutOfZone, Overlap, OnSpot, OnAlley, SpawnArea, OnAvatar, TooSteep, Cap, Maintenance). Aucun argent : prix payé gardé
--   dans le coffre, repose gratuite. Attribut Player `ChestContents` (string : genres rangés séparés par « , », ordre des
--   places ; "" = vide) pour afficher le coffre et choisir la place à reposer.
-- - Chocolat d'Émile (lot V1-3 bis) : attribut Player `ChocolateReady` (boolean : cabane finie et chocolat du jour pas encore
--   reçu) ; ProgressEvent { kind = "Chocolate", seconds = 300, endsAt } quand il est donné en entrant dans la cabane
--   (Vitesse x2 de 5 min : attribut SpeedEndsAt, ProgressEvent BoostEnded à la fin). Gratuit, une fois par jour UTC.
-- - « Jouer seul » (lot V1-5, SoloService) : Remotes EXISTANTES SoloPlay() et PublicJoin() (sans argument, 1 par minute).
--   Réponse ActionResult { action = "SoloPlay" | "PublicJoin", ok, error?, reason? } : ok = true et reason = "Starting"
--   (le joueur part dans quelques secondes) ; sinon `reason` (clé de texte) : "Studio", "Unpublished", "NotLoaded",
--   "AlreadySolo", "AlreadyPublic", "Busy", "Cooldown" (refus immédiats) puis, plus tard, "ReserveFailed", "SaveFailed",
--   "TeleportFailed" (départ échoué, le joueur reste). Attribut Player `ServerKind` ("Public" | "Solo") : « Jouer seul »
--   sur un serveur public, « Rejoindre un serveur public » sur un serveur réservé.

-- - Agrandissements de fin de V1 (lot V1-6, CONTENU_V1 §3.6 ; aucune Remote, aucun octet de sauvegarde en plus : les 4
--   plaques SchoolL2_1, SchoolL2_2, HotelL2_1, HotelL2_2 sont déjà les bits 10 à 13 de `v1`) : plaques « V1_SchoolL2_<1|2>_<A|B> »
--   et « V1_HotelL2_<1|2>_<A|B> », TOUJOURS sur le site déjà retenu du bâtiment de base (une seule plaque, jamais de choix),
--   visibles seulement quand l'école / l'hôtel est commencé ; Icon = "School" / "Hotel" ; aucune prime ; ProgressEvent
--   V1Plate { building = "SchoolL2" | "HotelL2", step 1..2, count } après chaque achat. Conditions de la plaque grise :
--   école niv. 2 : "Clients30000", puis "NeedsHotelOpen", puis "NeedsSchoolOpen" (école pas finie) ; hôtel niv. 2 : "Clients40000",
--   puis "NeedsSchoolL2Done" (puis "NeedsHotelOpen"). Effet de l'école niv. 2 dès l'étape 1 (20 élèves/min, cours 10 €), puis 22 et 12,50 €
--   à l'étape 2 (SchoolEnv, lu dans Config/EconomyAlpha) ; effet de l'hôtel niv. 2 seulement à l'étape 2 : +20 suites, +7 650 € par
--   aube (nuit payée = ProgressEvent HotelNight, rooms = 44), +7 % d'arrivées au total. Annexes posées à côté du bâtiment fini
--   (Config/V1Look.annex) : Station/V1/Plate_<plaque>, pièces School/MET_School_Annex_1 et _2, Hotel/MET_Hotel_Annex_1 et _2.
--   Textes à écrire par ui-ux : Strings.V1.Short / Full / Journal des 4 plaques ; Strings.V1.Buildings.SchoolL2 / HotelL2 ; Strings.V1.Opened.SchoolL2 /
--   HotelL2 (dernière étape) ; Strings.V1.Effect : école niv. 2 (Students / StudentsLesson avec n = 27 puis 36, prix du cours 10 puis
--   12 €) et suites (+7 650 € par aube, +20 suites) ; conditions NeedsHotelOpen, NeedsSchoolL2Done (refus « Locked »).

-- ===== Guide des Neiges, version simple (lot V1-G, DEC-066 point 5, DEC-067 ; CONTENU_V1 v0.2 §3.10) =====
-- Règles PURES : Utilities/SnowGuideRules ; serveur : Services/GuideService ; valeurs : Config/EconomyAlpha.Guide.
-- Sauvegarde : champ `guide` du schéma v8 (Types/Alpha.GuideData : flakes, best, nextVisitIn ; boostLeft et boostPct
-- restent à 0), AUCUN octet de plus. Détail des critères : mémoire de session seulement.

-- Critère de la note (5 critères sur 20, ordre d'affichage).
export type GuideCriterion = "Slopes" | "Lifts" | "Welcome" | "Food" | "Beauty"

-- Grandeurs lues par le SERVEUR à la fin d'une visite (jamais fournies par le client).
export type GuideInput = {
	snowQuality: number, -- attribut SnowQuality (0..100)
	slopes: number, -- pistes valides reliées à une remontée (DomainRules.CountedSlopes)
	wait: number, -- 1er nombre de ServiceDetail (critère Attente 0..100)
	welcome: number, -- 2e nombre de ServiceDetail (critère Accueil 0..100)
	food: number, -- 3e nombre de ServiceDetail (critère Restauration 0..100)
	schoolSteps: number, -- étapes de l'école achetées d'affilée (0..3, `v1`)
	altBarOpen: boolean, -- bar d'altitude ouvert (plaque AltBar2 de `v1`)
	beauty: number, -- beauté de la station (BeautyService, village compris, 0..100)
	slopeNote: number?, -- arbre v2 (PIS) : points ajoutés au critère Pistes (0..5, SkillTreeRules ; nil = 0)
}

-- Note détaillée : chaque critère 0..20 (arrondi au plus proche, demi vers le haut), score = somme (0..100).
export type GuideScore = {
	slopes: number,
	lifts: number,
	welcome: number,
	food: number,
	beauty: number,
	score: number,
	computed: number, -- flocons calculés sur le score (1..5), AVANT la règle « au plus ±1 par visite »
	lowest: GuideCriterion, -- critère le plus bas (conseil de Marcel, carte de 4 s) ; égalité : ordre ci-dessus
}

-- Horloge du Guide (session) : `flakes`, `best`, `nextVisitIn` sont ceux du profil ; `visitLeft` est en mémoire
-- (une visite interrompue recommence entièrement à la session suivante). nextVisitIn = 0 avec flakes = 0 : 1re visite
-- pas encore programmée ; pendant une visite, nextVisitIn vaut 1 dans le profil (la visite repart à la reconnexion).
export type GuideClock = {
	flakes: number,
	best: number,
	nextVisitIn: number,
	visitLeft: number, -- secondes de station ouverte restantes de la visite en cours (0 : aucune)
}

-- Contexte d'une seconde (serveur) : station ouverte, clients accueillis, mission 4.2 ouverte, tirage injecté.
export type GuideTickContext = {
	open: boolean,
	skiersWelcomed: number,
	missionOpen: boolean, -- mission 4.2 « Deux flocons » ouverte (StoryService, chapitre 4 ; false tant qu'il n'existe pas)
	draw: (min: number, max: number) -> number, -- entier dans [min, max] (Random du serveur ; fixe en test)
}

-- Événement d'une seconde (SnowGuideRules.Tick).
export type GuideTickEvent = "None" | "Scheduled" | "CaughtUp" | "VisitStarted" | "VisitDone"

-- Résultat d'une visite terminée (SnowGuideRules.Conclude).
export type GuideOutcome = {
	previous: number, -- note avant la visite (0 = 1re visite)
	flakes: number, -- nouvelle note (1..5)
	best: number, -- meilleur niveau après la visite
	bestRaised: boolean, -- le meilleur niveau a monté (palier D12 « Nouvelle note du Guide des Neiges »)
	rewardCents: number, -- prime due (niveaux atteints pour la 1re fois), 0 sinon
	nextVisitIn: number, -- secondes ouvertes avant la visite suivante (25 min ± 5)
}

-- CONTRAT pour ui-ux (lecture seule ; AUCUNE Remote client -> serveur : rien ne déclenche une visite ni ne fixe une
-- note depuis le client) :
-- - Attributs Player (ClientContract.PlayerAttributes), posés au chargement puis seulement s'ils changent :
--     Flakes (number 0..5 : note en cours, 0 = jamais visité), BestFlakes (number 0..5),
--     GuideVisitLeft (number : secondes de station ouverte restantes de la visite en cours, 0 = aucune visite ;
--       ligne discrète du HUD « Le Guide des Neiges est dans ta station » tant que > 0 ; ne bouge pas station fermée),
--     GuideVisitUntil (number : workspace:GetServerTimeNow() estimé de la fin de visite, 0 = aucune ; recalé après une
--       fermeture), GuideScore (number 0..100 : dernière note de la session, 0 avant),
--     GuideCriteria (string « pistes,remontees,accueil,restauration,beaute » en entiers 0..20 de la dernière note de
--       la session, "" avant), GuideLowest (string : GuideCriterion le plus bas de la dernière note, "" avant).
-- - Remote "Notice" (serveur -> client, fiable) à la FIN de chaque visite : Types/Alpha.Notice restreinte à
--     { kind = "GuideVisit", flakes, previous, best, bestRaised, cents (prime versée, 0 sinon), score, criteria,
--       lowest } ; bestRaised = true -> palier D12 (8 s) ; sinon carte de 4 s « Le Guide des Neiges : N flocons ».
-- - L'attractivité du Guide est déjà comprise dans l'attribut Attractiveness (+0,05 par flocon au-delà de 2).
export type GuideVisitNotice = {
	kind: "GuideVisit",
	flakes: number,
	previous: number,
	best: number,
	bestRaised: boolean,
	cents: number,
	score: number,
	criteria: string,
	lowest: string,
}

-- ===== Listes fermées =====

local V1_PLATES: { V1PlateId } = table.freeze({
	"School1",
	"School2",
	"School3",
	"AltBar1",
	"AltBar2",
	"Treehouse1",
	"Treehouse2",
	"Hotel1",
	"Hotel2",
	"Hotel3",
	"SchoolL2_1",
	"SchoolL2_2",
	"HotelL2_1",
	"HotelL2_2",
} :: { V1PlateId })

-- Bâtiment et rang d'étape de chaque plaque (même ordre que V1_PLATES).
local PLATE_BUILDING: { [string]: V1Building } = table.freeze({
	School1 = "School",
	School2 = "School",
	School3 = "School",
	AltBar1 = "AltBar",
	AltBar2 = "AltBar",
	Treehouse1 = "Treehouse",
	Treehouse2 = "Treehouse",
	Hotel1 = "Hotel",
	Hotel2 = "Hotel",
	Hotel3 = "Hotel",
	SchoolL2_1 = "SchoolL2",
	SchoolL2_2 = "SchoolL2",
	HotelL2_1 = "HotelL2",
	HotelL2_2 = "HotelL2",
} :: { [string]: V1Building })

local PLATE_STEP: { [string]: number } = table.freeze({
	School1 = 1,
	School2 = 2,
	School3 = 3,
	AltBar1 = 1,
	AltBar2 = 2,
	Treehouse1 = 1,
	Treehouse2 = 2,
	Hotel1 = 1,
	Hotel2 = 2,
	Hotel3 = 3,
	SchoolL2_1 = 1,
	SchoolL2_2 = 2,
	HotelL2_1 = 1,
	HotelL2_2 = 2,
})

-- Critères du Guide dans l'ordre d'affichage (et de l'attribut GuideCriteria).
local GUIDE_CRITERIA: { GuideCriterion } =
	table.freeze({ "Slopes", "Lifts", "Welcome", "Food", "Beauty" } :: { GuideCriterion })

return table.freeze({
	Plates = V1_PLATES,
	PlateBuilding = PLATE_BUILDING,
	PlateStep = PLATE_STEP,
	GuideCriteria = GUIDE_CRITERIA,
})
