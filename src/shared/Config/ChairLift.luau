--!strict
-- ChairLift (Config) : réglages du télésiège 4 places animé (kit MET_KitChair_* du lot H, DEC-099) : noms des modèles par apparence, géométrie du câble, espacement des sièges, places assises, distances de détail, embarquement des joueurs. Propriétaire : lead-luau-developer.
-- Valeurs d'AFFICHAGE et de géométrie seulement : la vitesse de jeu vient de Config/EconomyAlpha.Chair (SpeedMps) par
-- Utilities/VisitorRules.ChairRideSeconds (LiftService publie la vitesse réelle de la ligne, attribut ChairSpeed).
-- Repères du kit (docs/reports/import-kit-chair-2026-12-09.md, « Contrat avec le code ») : câbles à ±5 studs, câble à
-- 9,70 studs dans les gares et à 20 studs sur les pylônes, pince 8,50 studs au-dessus du repose-pieds (GripDrop),
-- places Seat_1..4 à (±2,85 / ±0,95 ; 1,90 ; -0,10), embarquement Board (5 ; 1 ; -0,5) en gare aval, débarquement
-- Unload (5 ; 1 ; -1) en gare amont, regard +X.

export type ChairLiftConfig = {
	AssetsFolder: string,
	-- Apparence (LookRules : 1 = blocs, 2 = bois, 3 = réaliste) -> nom du modèle dans MET_Assets.<AssetsFolder>.
	Seats: { [number]: string },
	StationsBottom: { [number]: string },
	StationsTop: { [number]: string },
	Pylons: { [number]: string },
	CableOffset: number, -- studs : demi-écart des câbles (= rayon des poulies)
	StationCableHeight: number, -- studs au-dessus du sol des gares
	PylonCableHeight: number, -- studs au-dessus du sol des pylônes
	GripDrop: number, -- studs : pince -> repose-pieds (pivot du siège)
	SeatSpacing: number, -- studs entre deux sièges (cible ; arrondi pour boucler juste)
	BoardAlong: number, -- studs après le début de la montée (repère Board)
	UnloadAlong: number, -- studs après la fin de la montée (repère Unload, dans le virage de la poulie amont)
	SpeedRange: { min: number, max: number }, -- studs/s : bornes de la vitesse publiée (sécurité d'affichage)
	SeatPlaces: { Vector3 }, -- places Seat_1..4 (repère du pivot du siège)
	-- Garde-corps (siège réaliste) : ouvert en gare, fermé sur la ligne.
	BarOpenDeg: number,
	BarStationStuds: number, -- zone « gare » autour de chaque poulie (studs, en plus du demi-tour)
	BarRampStuds: number,
	-- Détail par distance de la caméra (budget PS5) : proche = chaque image ; moyen = MidHz par seconde ; au-delà de
	-- FarStuds : siège retiré du monde. Ligne entière ignorée si la caméra est à plus de FarStuds de tous ses appuis.
	NearStuds: number,
	FarStuds: number,
	MidHz: number,
	ShadowStuds: number, -- ombre portée seulement en deçà
	BoltCount: number, -- boulons tournants posés sur chaque poulie (rotation visible)
	-- Joueurs (ChairRideService / ChairRideController).
	BoardRadius: number, -- studs (plan) autour du point d'embarquement : le client demande à monter
	BoardDwell: number, -- s immobile dans la zone avant la demande
	BoardReach: number, -- studs : contrôle du serveur (personnage <-> point d'embarquement)
	BoardLead: number, -- s : le siège attribué arrive au plus tôt après ce délai
	RideGrace: number, -- s : l'attribution est retirée par le serveur après l'arrivée + ce délai
	PlayerPlaces: { number }, -- ordre des places données aux joueurs (les visiteurs prennent les autres)
	RootAboveSeat: number, -- studs : racine du personnage assis au-dessus de la place (à régler en Play)
	UnloadStep: number, -- studs : pas latéral au débarquement (regard +X de la gare amont)
	-- SEC-A (QA du 2026-12-11) : le serveur vérifie que la racine suit son siège (Utilities/ChairFollowRules).
	FollowCheckSeconds: number, -- s entre deux contrôles
	FollowStartSeconds: number, -- s après l'attribution avant le 1er contrôle (positions en route, marche à la place)
	FollowReach: number, -- studs : écart toléré entre la racine et la cible assise
	FollowLagSeconds: number, -- s de cibles passées acceptées (latence d'un client honnête)
	FollowLagStep: number, -- s entre deux cibles passées examinées
	FollowMisses: number, -- contrôles ratés parmi les FollowWindow derniers avant de retirer l'attribution
	FollowWindow: number, -- QA du lot 8a37d72 (S2-2) : fenêtre glissante des ratés (contrôles), au lieu de « de suite »
	-- Après un décrochage (QA du 2026-12-11, SEC-A1 et SEC-A2).
	OffSeatBoardCooldown: number, -- s : Board refusé ("Cooldown") après un décrochage (SEC-A2)
	OffSeatRepivotDelay: number, -- s entre deux contrôles de la position après le retour à l'embarquement (SEC-A1)
	OffSeatRepivotTries: number, -- contrôles au plus (PivotTo refait à chacun si la racine n'y est pas)
	OffSeatRepivotStuds: number, -- studs : au-delà, la racine n'est pas au point d'embarquement (siège, en l'air)
	-- SEC-A4 / SEC-A5 (QA du lot 161f876) : décrochage NON compté pour l'expulsion (ChairFollowRules.Stall).
	OffSeatStationStuds: number, -- studs : racine encore à moins de cette distance du point où il a demandé à monter
	OffSeatFrozenStuds: number, -- studs : racine immobile (au plus cette distance) entre les 2 derniers contrôles ratés
	OffSeatFrozenLookback: number, -- s de cibles passées où la racine immobile doit se trouver (gel sur la ligne)
}

local ChairLift: ChairLiftConfig = table.freeze({
	AssetsFolder = "KitChair",
	Seats = table.freeze({
		[1] = "MET_KitChair_Seat_A_Look1",
		[2] = "MET_KitChair_Seat_A_Look2",
		[3] = "MET_KitChair_Seat_A",
	}),
	StationsBottom = table.freeze({
		[1] = "MET_KitChair_StationBottom_A_Look1",
		[2] = "MET_KitChair_StationBottom_A_Look2",
		[3] = "MET_KitChair_StationBottom_A",
	}),
	StationsTop = table.freeze({
		[1] = "MET_KitChair_StationTop_A_Look1",
		[2] = "MET_KitChair_StationTop_A_Look2",
		[3] = "MET_KitChair_StationTop_A",
	}),
	Pylons = table.freeze({
		[1] = "MET_KitChair_Pylon_A_Look1",
		[2] = "MET_KitChair_Pylon_A_Look2",
		[3] = "MET_KitChair_Pylon_A",
	}),
	CableOffset = 5,
	StationCableHeight = 9.7,
	PylonCableHeight = 20,
	GripDrop = 8.5,
	SeatSpacing = 40,
	BoardAlong = 0.5,
	UnloadAlong = 1,
	SpeedRange = table.freeze({ min = 4, max = 30 }),
	SeatPlaces = table.freeze({
		Vector3.new(-2.85, 1.9, -0.1),
		Vector3.new(-0.95, 1.9, -0.1),
		Vector3.new(0.95, 1.9, -0.1),
		Vector3.new(2.85, 1.9, -0.1),
	}),
	BarOpenDeg = 100,
	BarStationStuds = 10,
	BarRampStuds = 8,
	NearStuds = 320,
	FarStuds = 750,
	MidHz = 4,
	ShadowStuds = 160,
	BoltCount = 8,
	BoardRadius = 4,
	BoardDwell = 0.4,
	BoardReach = 9,
	BoardLead = 1,
	RideGrace = 3,
	PlayerPlaces = table.freeze({ 4, 3, 2, 1 }),
	RootAboveSeat = 1.6,
	UnloadStep = 4,
	FollowCheckSeconds = 1,
	FollowStartSeconds = 1,
	FollowReach = 12,
	FollowLagSeconds = 2,
	FollowLagStep = 0.25,
	FollowMisses = 2,
	FollowWindow = 5,
	OffSeatBoardCooldown = 10,
	OffSeatRepivotDelay = 0.5,
	OffSeatRepivotTries = 3,
	OffSeatRepivotStuds = 6,
	OffSeatStationStuds = 9,
	OffSeatFrozenStuds = 1,
	OffSeatFrozenLookback = 12,
})

assert(ChairLift.SeatSpacing > 0 and ChairLift.CableOffset > 0, "[Config.ChairLift] géométrie")
assert(#ChairLift.SeatPlaces == 4 and #ChairLift.PlayerPlaces == 4, "[Config.ChairLift] 4 places")
assert(ChairLift.NearStuds < ChairLift.FarStuds and ChairLift.MidHz > 0, "[Config.ChairLift] détail")
assert(
	ChairLift.FollowCheckSeconds > 0
		and ChairLift.FollowStartSeconds >= 0
		and ChairLift.FollowReach > ChairLift.BoardRadius * 2
		and ChairLift.FollowLagSeconds >= 0
		and ChairLift.FollowLagStep > 0
		and ChairLift.FollowMisses >= 2
		and ChairLift.FollowWindow >= ChairLift.FollowMisses,
	"[Config.ChairLift] suivi du siège : écart > zone d'attente du client, au moins 2 ratés dans une fenêtre >= 2"
)
assert(
	ChairLift.OffSeatBoardCooldown >= 0
		and ChairLift.OffSeatRepivotDelay > 0
		and ChairLift.OffSeatRepivotTries >= 1
		and ChairLift.OffSeatRepivotStuds > 0,
	"[Config.ChairLift] après un décrochage : attente avant de réembarquer, contrôles de la position"
)
-- Un gel honnête est décroché au plus FollowLagSeconds + FollowMisses × FollowCheckSeconds après que son siège a
-- quitté la portée de la position gelée, QUELLE QUE SOIT la vitesse de la ligne (relecture QA du lot 8a37d72 :
-- l'ancien minimum, > FollowLagSeconds, laissait passer une valeur qui compte chaque gel). Les cibles passées examinées
-- doivent couvrir cette durée plus un pas ; 64 cibles au plus (ChairFollowRules.Gap). Spec : ChairFollow.spec.
assert(
	ChairLift.OffSeatStationStuds > 0
		and ChairLift.OffSeatStationStuds < ChairLift.FollowReach
		and ChairLift.OffSeatFrozenStuds > 0
		and ChairLift.OffSeatFrozenLookback >= ChairLift.FollowLagSeconds + ChairLift.FollowMisses * ChairLift.FollowCheckSeconds + ChairLift.FollowLagStep
		and ChairLift.OffSeatFrozenLookback / ChairLift.FollowLagStep <= 64,
	"[Config.ChairLift] décrochage non compté : gare < écart toléré, cibles passées >= FollowLag + FollowMisses "
		.. "contrôles + un pas, 64 pas au plus"
)

return ChairLift
