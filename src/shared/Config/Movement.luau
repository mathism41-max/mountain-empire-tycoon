--!strict
-- Movement (Config) : vitesses de déplacement de l'avatar à pied (marche, course), détection de la course sans bouton, montée douce de la vitesse et vitesse ×2 du début (DEC-061, DEC-071 point 3). Propriétaire : lead-luau-developer.
--
-- DEC-061 (2026-12-07, réglages réversibles) : marche 16 -> 20 ; boost Vitesse ×2
-- (Config/EconomyProgression.Boosts.Speed.Multiplier : 40 pendant le boost, la course n'ajoute rien).
-- DEC-071 point 3 (2026-12-09, lot U0-A) : PAS de bouton pour courir. Manette et tactile : stick (ou joystick tactile)
-- poussé au maximum (amplitude >= RunStartMagnitude) ; clavier : déplacement maintenu KeyboardRunDelay s. Course
-- = marche + 60 % (32). Vitesse ×2 du début : gratuite, activable à volonté tant que l'outil `EarlySpeedUntil` n'est
-- pas débloqué (nil = toujours disponible ; DEC-090 : les skis du chapitre 2 ne le retirent pas, il reste à pied hors de
-- la neige jusqu'à la motoneige).
-- Lot des skis (DEC-089 point 3, DEC-090, ECONOMIE_BOUTIQUE_V2 §8, SCENE_CH02_SKIS_D_EMILE §4) : bloc `Skis` lu par
-- Utilities/SkiRules (glisse, mode, plafonds), Services/SkiService (possession, plafond du sol, modèle porté),
-- Services/MovementService (vitesse sur skis) et Controllers/SkiController (glisse côté client). Bloc `SpeedCheck` :
-- contrôle serveur de la vitesse réelle du personnage (MovementService, SkiRules.SpeedVerdict).
-- Lu par Utilities/MovementRules (vitesse effective, course voulue, rampe), Services/MovementService (seul écrivain
-- de Humanoid.WalkSpeed côté serveur), Controllers/MovementController (intention de course),
-- Controllers/SpeedController (vitesse ×2 du début) et Controllers/BuildController (repli quand la marche est rendue
-- après un gel). Unités : studs par seconde ; durées en secondes ; amplitudes 0..1.

export type MovementConfig = {
	BaseWalkSpeed: number, -- marche de base (DEC-061 : 20 ; Roblox par défaut : 16)
	SprintSpeed: number, -- course (DEC-071 : marche + 60 % = 32), à pied seulement ; ignorée pendant un ×2
	SprintSendInterval: number, -- écart minimal entre deux intentions SprintSet envoyées par le client (le seau
	-- serveur de Types/Network est plus large : un client honnête n'est jamais rejeté)
	-- DEC-071 : course sans bouton.
	RunStartMagnitude: number, -- manette / tactile : amplitude du stick qui fait courir (0,9)
	RunStopMagnitude: number, -- manette / tactile : sous cette amplitude, on repasse à la marche (hystérésis : 0,8)
	KeyboardRunDelay: number, -- clavier : déplacement maintenu ce temps avant de courir (0,6 s)
	MoveDeadzone: number, -- amplitude sous laquelle le personnage est considéré à l'arrêt
	SpeedRampPerSecond: number, -- montée / descente douce de la vitesse (studs/s par seconde ; 20 -> 32 en 1/3 s)
	SpeedRampStep: number, -- pas de la rampe côté serveur (s) : une écriture de WalkSpeed par pas, seulement en transition
	-- DEC-071 : vitesse ×2 du début.
	EarlySpeedUntil: string?, -- outil de déplacement qui retire le ×2 du début (nil : toujours disponible ; "Skis" plus tard)
	EarlySpeedSendInterval: number, -- écart minimal entre deux demandes EarlySpeedSet du client (seau serveur 4, 2 / s)
	-- Lot G1 (DEC-089 point 3, ECONOMIE_BOUTIQUE_V2 §8) : skis du joueur, offerts par Marcel à la fin du chapitre 2.
	Skis: SkisConfig,
	-- Lot des skis : contrôle serveur de la vitesse réelle (déplacement horizontal mesuré sur une fenêtre).
	SpeedCheck: SpeedCheckConfig,
}

export type SkisConfig = {
	FlatSpeed: number, -- sur le plat, sans pas de patineur (36)
	CruiseSpeed: number, -- croisière en descente (55)
	MaxSpeedGentle: number, -- maximum sur piste verte ou bleue (70)
	MaxSpeedSteep: number, -- maximum sur piste rouge ou noire (80)
	CarryWalkSpeed: number, -- montée raide : skis à l'épaule, marche (20)
	CarryRunSpeed: number, -- montée raide : skis à l'épaule, course (32)
	-- DEC-090 (tranché) : vrai = la vitesse ×2 du début reste à pied hors de la neige (rues du village, intérieurs)
	-- après les skis ; faux = les skis retirent le ×2 partout (DEC-071).
	KeepEarlySpeedOnFoot: boolean,
	-- ===== Lot des skis (réglages de sensation : PROPOSÉS par le Lead, à valider en Play) =====
	GrantMission: string, -- mission dont la réussite donne les skis (SCENE_CH02_SKIS_D_EMILE §2 : "Ch02M3")
	MaxSpeedOffPiste: number, -- maximum sur la neige hors des pistes (proposition : croisière, 55)
	CruiseGrade: number, -- pente (fraction) où la croisière est atteinte (0,15 = début des bleues)
	SteepGrade: number, -- pente où le maximum de la piste est atteint (0,40 = début des noires)
	PushAccel: number, -- studs/s² : accélération du joueur qui pousse (pas de patineur)
	GravityAccel: number, -- studs/s² par unité de pente : la pente accélère
	Drag: number, -- studs/s² : ralentissement naturel au-dessus de la vitesse visée (replat, virage, plafond plus bas)
	GlideDecel: number, -- studs/s² : stick relâché, chasse-neige doux jusqu'à l'arrêt
	BrakeDecel: number, -- studs/s² : stick tiré à l'opposé de la glisse (freinage franc)
	BrakeDot: number, -- produit scalaire glisse·stick sous lequel on freine (-0,5 : plus de 120° d'écart)
	PivotSpeed: number, -- studs/s : sous cette vitesse, on pivote d'un coup vers le stick (pas de freinage)
	TurnRateSlow: number, -- rad/s : virage à basse vitesse
	TurnRateFast: number, -- rad/s : virage au maximum de la piste
	CarryGradeOn: number, -- montée plus raide que cette pente (fraction) et lent : skis à l'épaule
	CarryGradeOff: number, -- on rechausse quand la montée devient plus douce que cette pente (hystérésis)
	CarryMaxSpeed: number, -- studs/s : on ne passe à l'épaule que sous cette vitesse
	SnowEnterSeconds: number, -- temps sur la neige avant de chausser (évite le clignotement aux bords)
	SnowLeaveSeconds: number, -- temps hors neige avant de déchausser
	ProbeDepth: number, -- studs sous les pieds : profondeur du rayon qui lit le sol
	WearSendInterval: number, -- s : écart minimal entre deux intentions SkisWear du client
	ServerSampleSeconds: number, -- s : le serveur relit le sol des joueurs sur skis (plafond de la piste)
	OwnershipCheckSeconds: number, -- s : le serveur relit la possession (mission réussie au rattrapage du chargement)
	-- Scène du chapitre 2 (SCENE_CH02_SKIS_D_EMILE §3 et §5), en mètres (World.MetersToStuds) et secondes :
	PlantedDistanceMeters: number, -- skis plantés à 3 m du joueur
	PromptSeconds: number, -- invite ignorée : les skis plantés disparaissent après 30 s
	PromptLeaveMeters: number, -- … ou à 20 m des skis
	PromptReachMeters: number, -- portée de l'invite « Chausser » (Carré / E / toucher)
	-- Robustesse de la scène (SkiRules.GiftStep, réglages du Lead) :
	GiftWaitingSeconds: number, -- don reçu hors de la neige depuis ce temps : signal GiftWaiting (une fois)
	GiftWearAfterSeconds: number, -- plantation impossible pendant ce temps prêt cumulé : skis chaussés directement
	-- Pilotage de la vitesse réelle sur skis (LinearVelocity du client, plan horizontal ; SkiRules.DriveVelocity) :
	DriveAccel: number, -- studs/s² : force maximale de la contrainte = masse × DriveAccel (domine la marche du Humanoid)
	DriveSlack: number, -- studs/s : glisse ramenée à la vitesse réelle + cette marge (mur) ; seuil du diagnostic
}

-- SEC-01 (audit anti-triche du 2026-12-11, docs/reports/security-remotes-fable-2026-12-11.md) : règles pures
-- Utilities/SpeedGuardRules ; MovementService applique.
export type SpeedCheckConfig = {
	Enabled: boolean,
	WindowSeconds: number, -- fenêtre de mesure du déplacement
	Tolerance: number, -- marge multiplicative sur la plus haute WalkSpeed écrite par le serveur pendant la fenêtre
	SlackStuds: number, -- marge fixe par fenêtre (tapis roulant, poussée d'un autre joueur, latence)
	-- SEC-01 point 3 : budget d'excès CUMULÉ (remplace les « Strikes » fenêtres de suite) : somme des durées des fenêtres
	-- en excès sur les BudgetWindowSeconds dernières secondes ; à OverBudgetSeconds, personnage ramené.
	OverBudgetSeconds: number,
	BudgetWindowSeconds: number,
	-- Rattrapage après un gel du réseau : la marge non utilisée d'une fenêtre est gardée, au plus CarrySeconds de
	-- déplacement permis (un client honnête qui « saute » après un gel n'est pas en faute ; la vitesse MOYENNE reste
	-- bornée).
	CarrySeconds: number,
	TeleportStuds: number, -- saut plus grand en une fenêtre (au-delà de la marge) = téléportation non annoncée
	-- SEC-01 point 2 : téléportation NON annoncée par le serveur (NoteTeleport) : retour forcé. Drapeau gardé ACTIVÉ ;
	-- à couper ici seulement si un faux positif est prouvé (gel réseau plus long que CarrySeconds).
	PullOnJump: boolean,
	-- SEC-01 point 4 : montée mesurée aussi (vol). Permis par fenêtre : vitesse permise × Tolerance × ClimbFactor ×
	-- durée + SlackStuds (pente raide, tremplin), plus une réserve de montée non utilisée d'au plus JumpRiseStuds (un
	-- saut) + ClimbCarrySeconds de montée permise ; la descente n'est jamais limitée.
	MeasureClimb: boolean,
	ClimbFactor: number,
	JumpRiseStuds: number,
	ClimbCarrySeconds: number,
	-- SEC-01 point 5 : expulsion après KickAfterPulls retours forcés en KickWindowSeconds (un recalage pendant
	-- PullSettleSeconds après un retour, le temps que le client reçoive sa position, ne compte pas).
	KickEnabled: boolean,
	KickAfterPulls: number,
	KickWindowSeconds: number,
	PullSettleSeconds: number,
	-- SEC-A4 (QA du lot 161f876) : après un retour forcé d'une balade (NoteForcedReturn : décroché du télésiège), le 1er
	-- retour du contrôle de vitesse dans ce délai est pardonné (ramené et recalé, NON compté) : c'est le saut d'un client
	-- qui reprend après un gel du réseau, déjà puni (ou excusé) par le décrochage.
	ReturnPardonSeconds: number,
	-- QA du lot 8a37d72 (S3-2) : le pardon ne vaut que pour un verdict "Jump" (la reprise après un gel est toujours un
	-- saut), au plus ReturnPardonMax pardons par KickWindowSeconds ; au-delà, le retour est compté.
	ReturnPardonMax: number,
	-- QA du lot 8a37d72 (S2-1, S2-2) : MovementService.WaitPositionTrusted attend au plus ce délai qu'une position
	-- redevienne fiable (fin d'un délai, mesure de fin de délai faite) avant qu'une action contrôlée par la distance
	-- soit refusée. Couvre l'arrivée du télésiège (attribution retirée, puis RideGraceSeconds, puis une mesure).
	TrustWaitSeconds: number,
	-- SEC-01 points 1-2 : délais sans contrôle (base reprise à chaque mesure) après une téléportation du serveur
	-- (NoteTeleport), la fin d'une balade connue du serveur (SetRideExempt off) et l'apparition du personnage.
	TeleportGraceSeconds: number,
	RideGraceSeconds: number,
	SpawnGraceSeconds: number,
}

local Movement: MovementConfig = table.freeze({
	BaseWalkSpeed = 20,
	SprintSpeed = 32,
	SprintSendInterval = 0.25,
	RunStartMagnitude = 0.9,
	RunStopMagnitude = 0.8,
	KeyboardRunDelay = 0.6,
	MoveDeadzone = 0.05,
	SpeedRampPerSecond = 36,
	SpeedRampStep = 0.05,
	EarlySpeedUntil = nil,
	EarlySpeedSendInterval = 0.5,
	-- 15/12 (Play du créateur : « le ski reste très lent ») : vitesses ×1,5 (36/55/70/80/55 -> 50/80/100/120/80) ;
	-- avant, la course à pied avec Vitesse ×2 (64) dépassait la croisière à skis (55).
	Skis = table.freeze({
		FlatSpeed = 50,
		CruiseSpeed = 80,
		MaxSpeedGentle = 100,
		MaxSpeedSteep = 120,
		CarryWalkSpeed = 20,
		CarryRunSpeed = 32,
		KeepEarlySpeedOnFoot = true, -- DEC-090
		GrantMission = "Ch02M3",
		MaxSpeedOffPiste = 80,
		CruiseGrade = 0.15,
		SteepGrade = 0.40,
		PushAccel = 20,
		GravityAccel = 90,
		Drag = 10,
		GlideDecel = 9,
		BrakeDecel = 45,
		BrakeDot = -0.5,
		PivotSpeed = 6,
		TurnRateSlow = math.rad(360),
		TurnRateFast = math.rad(110),
		CarryGradeOn = 0.30,
		CarryGradeOff = 0.18,
		CarryMaxSpeed = 4,
		SnowEnterSeconds = 0.15,
		SnowLeaveSeconds = 0.3,
		ProbeDepth = 6,
		WearSendInterval = 0.25,
		ServerSampleSeconds = 0.25,
		OwnershipCheckSeconds = 5,
		PlantedDistanceMeters = 3,
		PromptSeconds = 30,
		PromptLeaveMeters = 20,
		PromptReachMeters = 4,
		GiftWaitingSeconds = 1,
		GiftWearAfterSeconds = 2,
		DriveAccel = 2000,
		DriveSlack = 10,
	}),
	SpeedCheck = table.freeze({
		Enabled = true,
		WindowSeconds = 0.5,
		Tolerance = 1.35,
		SlackStuds = 4,
		-- SEC-01 (2026-12-11) : remplace Strikes = 6 (3 s d'excès DE SUITE, contourné par 2,5 s d'excès + 0,5 s normale).
		OverBudgetSeconds = 2.5,
		BudgetWindowSeconds = 10,
		CarrySeconds = 3,
		TeleportStuds = 180, -- 15/12 : 120 -> 180 avec les skis à 120 studs/s (même rapport 1,5)
		PullOnJump = true,
		MeasureClimb = true,
		ClimbFactor = 2, -- montée soutenue jusqu'à 2 × la marge à plat (pente de 70° en marchant, 60° en courant)
		JumpRiseStuds = 12, -- saut Roblox par défaut 7,2 studs, saut sur skis 4,5 (Config/SkiFeel)
		ClimbCarrySeconds = 1,
		KickEnabled = true,
		KickAfterPulls = 5,
		KickWindowSeconds = 300,
		-- QA 2026-12-11 (qa-sauvegarde-sec01-2026-12-11, SEC-B) : 1 -> 3. Avec 1 s, un client honnête dont l'aller-retour
		-- dépasse 1 s envoie encore sa position d'avant le retour : 2e retour compté, expulsion en 3 incidents au lieu de 5.
		-- Sans gain pour un tricheur : pendant le recalage, tout excès est ramené à la même position.
		PullSettleSeconds = 3,
		ReturnPardonSeconds = 30,
		-- 5 : les 5 gels de 10 s en 5 min de ChairFollow.spec (pire cas honnête simulé) restent tous pardonnés.
		ReturnPardonMax = 5,
		TrustWaitSeconds = 6,
		TeleportGraceSeconds = 2,
		RideGraceSeconds = 2,
		SpawnGraceSeconds = 3,
	}),
})

assert(Movement.BaseWalkSpeed > 0, "[Config.Movement] BaseWalkSpeed > 0")
assert(Movement.SprintSpeed >= Movement.BaseWalkSpeed, "[Config.Movement] la course ne ralentit pas")
assert(Movement.SprintSendInterval > 0, "[Config.Movement] SprintSendInterval > 0")
assert(
	Movement.RunStopMagnitude > Movement.MoveDeadzone
		and Movement.RunStopMagnitude <= Movement.RunStartMagnitude
		and Movement.RunStartMagnitude <= 1,
	"[Config.Movement] seuils de course : zone morte < arrêt <= départ <= 1"
)
assert(Movement.KeyboardRunDelay >= 0, "[Config.Movement] KeyboardRunDelay >= 0")
assert(Movement.SpeedRampPerSecond > 0 and Movement.SpeedRampStep > 0, "[Config.Movement] rampe > 0")
assert(Movement.EarlySpeedSendInterval > 0, "[Config.Movement] EarlySpeedSendInterval > 0")
assert(
	Movement.Skis.FlatSpeed > 0
		and Movement.Skis.CruiseSpeed >= Movement.Skis.FlatSpeed
		and Movement.Skis.MaxSpeedGentle >= Movement.Skis.CruiseSpeed
		and Movement.Skis.MaxSpeedSteep >= Movement.Skis.MaxSpeedGentle,
	"[Config.Movement] skis : plat <= croisière <= maximum vert/bleu <= maximum rouge/noir"
)
assert(
	Movement.Skis.MaxSpeedOffPiste >= Movement.Skis.FlatSpeed
		and Movement.Skis.MaxSpeedOffPiste <= Movement.Skis.MaxSpeedSteep,
	"[Config.Movement] skis : hors piste entre le plat et le maximum"
)
assert(
	Movement.Skis.CruiseGrade > 0 and Movement.Skis.SteepGrade > Movement.Skis.CruiseGrade,
	"[Config.Movement] skis : 0 < pente de croisière < pente du maximum"
)
assert(
	Movement.Skis.CarryGradeOn > Movement.Skis.CarryGradeOff and Movement.Skis.CarryGradeOff > 0,
	"[Config.Movement] skis : hystérésis de la montée à l'épaule"
)
assert(
	Movement.Skis.BrakeDecel > Movement.Skis.GlideDecel and Movement.Skis.GlideDecel > 0 and Movement.Skis.Drag > 0,
	"[Config.Movement] skis : freinage > chasse-neige > 0"
)
assert(
	Movement.Skis.GiftWaitingSeconds > 0
		and Movement.Skis.GiftWearAfterSeconds > 0
		and Movement.Skis.GiftWearAfterSeconds < Movement.Skis.PromptSeconds,
	"[Config.Movement] skis : délais de la scène du don > 0 (chaussage direct avant la fin de l'invite)"
)
assert(
	Movement.Skis.DriveAccel > Movement.Skis.BrakeDecel
		and Movement.Skis.DriveSlack > 0
		and Movement.Skis.DriveSlack < Movement.Skis.FlatSpeed,
	"[Config.Movement] skis : contrainte plus forte que le freinage, 0 < marge < plat"
)
assert(
	Movement.SpeedCheck.Tolerance >= 1
		and Movement.SpeedCheck.WindowSeconds > 0
		and Movement.SpeedCheck.TeleportStuds > Movement.Skis.MaxSpeedSteep * Movement.SpeedCheck.WindowSeconds * 2,
	"[Config.Movement] contrôle de vitesse : téléportation bien au-delà du maximum sur skis"
)
assert(
	Movement.SpeedCheck.OverBudgetSeconds > Movement.SpeedCheck.WindowSeconds
		and Movement.SpeedCheck.BudgetWindowSeconds > Movement.SpeedCheck.OverBudgetSeconds
		and Movement.SpeedCheck.CarrySeconds >= 0
		and Movement.SpeedCheck.ClimbFactor >= 1
		and Movement.SpeedCheck.JumpRiseStuds > 0
		and Movement.SpeedCheck.ClimbCarrySeconds >= 0,
	"[Config.Movement] contrôle de vitesse : une fenêtre isolée ne ramène personne, budget < fenêtre du budget"
)
assert(
	Movement.SpeedCheck.KickAfterPulls >= 2
		and Movement.SpeedCheck.KickWindowSeconds > 0
		and Movement.SpeedCheck.PullSettleSeconds >= 0
		and Movement.SpeedCheck.ReturnPardonSeconds > Movement.SpeedCheck.TeleportGraceSeconds
		and Movement.SpeedCheck.TeleportGraceSeconds > 0
		and Movement.SpeedCheck.RideGraceSeconds > 0
		and Movement.SpeedCheck.SpawnGraceSeconds > 0,
	"[Config.Movement] contrôle de vitesse : expulsion et délais"
)
assert(
	Movement.SpeedCheck.ReturnPardonMax >= 1
		and Movement.SpeedCheck.TrustWaitSeconds
			>= math.max(
				Movement.SpeedCheck.SpawnGraceSeconds,
				Movement.SpeedCheck.TeleportGraceSeconds,
				Movement.SpeedCheck.RideGraceSeconds
			) + 2 * Movement.SpeedCheck.WindowSeconds,
	"[Config.Movement] pardons par fenêtre >= 1 ; attente d'une position fiable > délais + une mesure"
)

return Movement
