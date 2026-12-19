--!strict
-- StartKit (Config) : modèles, places et lignes du kit du début guidé (DEC-110 ; fiches docs/reports/import-debut-{souvenir,reveil,secrets,oiseau}-2026-12-09.md) : clé de Steve, bâche du panneau de départ, enseigne, escalier enneigé, 3 secrets, chocard guide. Propriétaire : lead-luau-developer (lignes affichées : à reprendre dans UI/Strings par ui-ux, relues par le narrative designer).
--
-- Places PROVISOIRES, à vérifier en Play (captures depuis le chemin du tutoriel) : elles se règlent ici seulement.
-- Repères (`from`) :
-- - "Lift" : repère de la ligne du téléski de Steve (Utilities/HeritageLiftRules.FrameOf : x = à droite vu depuis
--   l'aval, z = vers l'amont), STUDS, depuis la gare aval (téléski du joueur s'il existe, sinon ligne conseillée du
--   gabarit, PadPlaces.TemplateLiftLine) ;
-- - "Spawn" / "WelcomeSign" : décalage en STUDS dans le repère de ValleyTemplate.Spawn / Spots.WelcomeSign (cran 0 :
--   façade vers -Z ; les plaques « Venir » sont devant, côté -Z) ;
-- - le calendrier se pose sur le flanc +X du guichet (modèle Station/Counter_Tickets), le flocon gravé sur le pylône
--   Pylon_1 du téléski de Steve (modèle Lift_<id>), quand ils existent.
-- `yaw` en degrés autour de la verticale (un modèle regarde -Z à 0).

export type Place = { from: "Lift" | "Spawn" | "WelcomeSign", x: number, z: number, yaw: number }

return table.freeze({
	Assets = table.freeze({
		Key = "Story/MET_Story_SteveKey",
		Crate = "KitVillageProps/MET_Prop_Crate_A",
		Tarp = "Wake/MET_Wake_StartTarp",
		TarpFallen = "Wake/MET_Wake_StartTarp_Fallen",
		Sign = "Wake/MET_Wake_StationSign",
		Steps = "Wake/MET_Wake_SnowySteps",
		Snowman = "Secrets/MET_Secret_FreshSnowman",
		Calendar = "Secrets/MET_Secret_Calendar",
		Carving = "Secrets/MET_Secret_PylonCarving",
		Bird = "Animals/MET_Animal_Chough",
	}),
	-- Clé de Steve, sur une caisse à outils devant le moteur : à gauche de la ligne, en aval de la gare (la cabane du
	-- levier est en (-17 ; -5), les lanternes à droite), sur le chemin de la plaque « Ouvrir le téléski ».
	-- Test du 15/12 : déplacée hors du chemin des skieurs (ils arrivent par l'aval, file au pied de la gare) : à côté de
	-- la gare, côté gauche, un peu en amont, là où personne ne s'arrête.
	KeyCrate = table.freeze({ from = "Lift", x = -8, z = 10, yaw = 20 }) :: Place,
	-- Repli (§1) : clé jamais ramassée au moment de la grande réparation -> elle attend au même endroit (avant : au pied
	-- de la gare, en pleine file des skieurs).
	KeyFallback = table.freeze({ from = "Lift", x = -8, z = 10, yaw = 0 }) :: Place,
	CrateFallbackSize = Vector3.new(2.4, 2.2, 1.8), -- caisse en pièces simples si le modèle manque
	-- Enseigne de la station : portique derrière le panneau d'accueil (côté station), face vers les arrivants (-Z).
	Sign = table.freeze({ from = "WelcomeSign", x = 0, z = 16, yaw = 0 }) :: Place,
	-- Escalier de l'entrée : à côté du portique, le haut vers la station (+Z).
	Steps = table.freeze({ from = "WelcomeSign", x = 15, z = 18, yaw = 0 }) :: Place,
	-- Bâche tombée : décalage depuis le pied du panneau de départ (repère du panneau), côté aval.
	TarpFallenOffset = Vector3.new(1.6, 0, 2.2),
	-- Bâche qui glisse (StartKitController.playTarp) : attente puis glissade (s), comptées depuis l'achat vu.
	TarpHoldSeconds = 0.9,
	TarpSlideSeconds = 0.6,
	-- Coup d'œil caméra au haut de la piste à l'achat d'OpenSlope (décision du Studio Director, 2026-12-10 : le panneau
	-- reste en haut, pas de panneau au pied). Minutage : StartKitRules.GlanceTimeline (tests/unit/StartKit.spec).
	-- Caméra : à GlanceDistance studs du panneau côté aval, GlanceHeight au-dessus, visée GlanceAim au-dessus du pied.
	GlanceDistance = 18,
	GlanceHeight = 7,
	GlanceAim = 3.5,
	GlanceWindowSeconds = 4, -- coup d'œil seulement si le panneau est là dans ce délai après l'achat (sinon : rien)
	-- Apparition du PREMIER lancement (Play du Studio Director, 2026-12-10 : 232 studs, 10 à 12 s de neige vide jusqu'à
	-- la 1re plaque, invisible à l'écran) : tant que l'ouverture (« déjà vu » Arrival) n'est pas vue, le personnage
	-- apparaît à ArrivalSpawnStuds studs de la plaque de chantier courante, du côté du point d'apparition habituel,
	-- tourné vers elle (StartKitRules.ArrivalSpawnPoint ; ValleyService, PadService). Ensuite : Spawn habituel.
	ArrivalSpawnStuds = 28, -- ≤ 60 studs demandés : 1,4 s de marche (20 studs/s), plaque bien visible
	-- Secrets à moins de 60 studs du départ (§5).
	Snowman = table.freeze({ from = "Spawn", x = -34, z = 16, yaw = 160 }) :: Place,
	CalendarHeight = 4, -- studs au-dessus du sol, sur le flanc du guichet
	CarvingHeight = 3, -- studs au-dessus du sol, sur le 1er pylône
	-- Oiseau : posé à côté de la plaque à acheter (décalage en studs dans le repère de la plaque), ou sur la clé.
	BirdPerchOffset = Vector3.new(4.5, 0, 0),
	BirdArc = 7, -- studs : hauteur de l'arc du vol au-dessus du plus haut des deux points
	BirdWakeRadius = 220, -- studs : au-delà, l'oiseau n'est plus animé (économie)
	-- Nom écrit sur l'enseigne (DEC-050 : aucun texte modélisé).
	SignText = "STATION DE MARCEL",
	-- Décision du créateur (2026-12-10) : le portique est un vestige à retirer (Config/Heritage.Specs.StationSign) ;
	-- retiré, le panneau d'accueil (CounterService) affiche ce texte, « {name} » = DisplayName du joueur
	-- (StartKitRules.WelcomeText). Retour à la ligne : 2 lignes lisibles sur la planche. Texte à reprendre dans
	-- UI/Strings par ui-ux le jour où le serveur lit des textes traduits (le panneau est posé par le SERVEUR).
	WelcomeText = "Bienvenue dans la station de\n{name}",
	WelcomeTextNoName = "Bienvenue dans ta station",
	-- Retrait du portique vu pendant la session : bouffée de neige et son (StartKitController), puis il disparaît.
	SignRemoveSeconds = 0.6,
	-- Calendrier arrêté (§5 secret 2) : 1er du mois sous la colonne `CalendarFirstColumn` (1..7), jour entouré.
	-- PROVISOIRE : jour à confirmer par le narrative designer (date de la fermeture).
	CalendarDays = 31,
	CalendarFirstColumn = 4,
	CalendarDay = 14,
	-- Lignes d'inspection (une seule ligne, 6 mots au plus, ni « grotte » ni « cristal » : tests/unit/StartKit.spec).
	Lines = table.freeze({
		SteveKey = "La clé de Marcel.",
		SecretSnowman = "Il est tout frais…",
		SecretCalendar = "Ce soir.",
		SecretCarving = "Gravé au couteau. Vers le haut.",
		TarpGlance = "La piste se réveille !", -- coup d'œil au haut de la piste (OpenSlope)
	}),
	CalendarNote = "Ce soir.",
	PromptText = "Inspecter",
	CloseUpSeconds = 3,
})
