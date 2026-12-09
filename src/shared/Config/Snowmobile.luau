--!strict
-- Snowmobile (Config) : motoneige que le joueur conduit (vitesses, pentes, virage, intentions, places, zone de conduite, déblocage PROVISOIRE). Propriétaire : lead-luau-developer (forme et anti-triche) ; déblocage et vitesses de jeu : game-economy-designer.
--
-- Décisions : DEC-097 point 12 (au lancement), 14 (voie B : bonus hors course, égalité en course), 15 (motoneige
-- Divine +25 %, Passager et Grimpe). Contrats : Types/Ride. Règles : Utilities/SnowmobileRules. Service :
-- Services/SnowmobileService (ÉTEINT tant que Config/Features.Snowmobile = false).
-- Unités : STUDS et secondes (comme Config/Movement : marche 20, skis 55 à 80 studs/s). Distances locales au plan de
-- la vallée ; zone de conduite en MÈTRES (comme Config/ValleyTemplate).
--
-- ⚠ PROVISOIRE : `Unlock` (niveau du joueur où la motoneige se débloque : moment pas encore fixé par le créateur) et
-- les valeurs de conduite (vitesse, pentes, virage : à régler en Play sur PS5). Unlock.Provisional = true tant que le
-- Studio Director et l'économie ne l'ont pas validé.

export type UnlockConfig = {
	Level: number, -- niveau du joueur (attribut Level, ProgressService) à partir duquel la motoneige est disponible
	Provisional: boolean,
}

export type AreaRect = { min: Vector2, max: Vector2 } -- mètres, repère local de la vallée

export type SnowmobileConfig = {
	Unlock: UnlockConfig,
	AssetsFolder: string, -- ReplicatedStorage.<AssetsFolder>.<VehiclesFolder>.<ModelName>
	VehiclesFolder: string,
	ModelName: string,
	-- Conduite (studs/s, studs/s², pente = dénivelé / distance à plat)
	BaseSpeed: number, -- vitesse maximale en avant, sans bonus
	ReverseSpeed: number, -- marche arrière maximale
	Accel: number, -- accélération (gâchette à fond)
	Brake: number, -- freinage (gâchette arrière en roulant)
	Coast: number, -- ralentissement sans gâchette
	Gravity: number, -- effet de la pente : Gravity × sinus de la pente (ralentit en montée, pousse en descente)
	HardMaxSpeed: number, -- plafond absolu, bonus compris (jamais dépassé)
	MaxSpeedBonus: number, -- bonus de glisse maximal (Divine : +25 %, DEC-097 point 15)
	MaxClimbGrade: number, -- pente montante maximale SANS la capacité Grimpe (village : Grand-Rue <= 13 %)
	ClimbGrade: number, -- pente montante maximale AVEC Grimpe (pistes 26 %, flancs des crêtes)
	TurnRateDegrees: number, -- virage, stick à fond, à pleine vitesse de virage
	TurnFullSpeed: number, -- studs/s : au-dessous, le virage diminue (à l'arrêt, on ne tourne pas)
	ProbeStuds: number, -- distance de mesure de la pente devant et derrière (inclinaison du modèle)
	-- Intentions du client (comme la dameuse : GroomerRules.ThrottleHoldSeconds / ResendSeconds)
	IntentHoldSeconds: number, -- une intention tient au plus ce temps : un client muet s'arrête tout seul
	ResendSeconds: number, -- le client renvoie l'intention tenue à ce rythme
	MinSendSeconds: number, -- écart minimal entre deux envois provoqués par un changement
	MaxStepSeconds: number, -- un pas serveur n'avance jamais de plus que ce temps de conduite
	-- Obstacles : rayons horizontaux à cette hauteur au-dessus du sol, à ± ObstacleHalfWidth du centre
	-- (et au centre), plus une rangée basse à ObstacleLowHeight (bancs, barrières, murets : QA m4)
	ObstacleHeight: number,
	ObstacleLowHeight: number,
	ObstacleHalfWidth: number,
	HalfLength: number, -- studs : demi-longueur du modèle (attribut HalfLength de l'Art : 5,75)
	-- Places (repère du pivot du modèle ; pivot au sol, avant vers -Z) : repère `Seat` de l'Art, plus la hauteur du
	-- HumanoidRootPart d'un avatar assis (à vérifier en Play)
	DriverSeat: Vector3,
	PassengerSeat: Vector3,
	SeatRootLift: number,
	-- Monter, descendre, sortir
	SummonAhead: number, -- studs devant le joueur où la motoneige apparaît (jamais ailleurs : pas de téléportation)
	BoardDistance: number, -- studs : un passager monte s'il est à moins de cette distance de la motoneige
	-- QA M5 : écart de hauteur maximal entre les pieds du personnage et le sol de la vallée sous lui (départ) ou sous la
	-- motoneige (passager) ; au-delà (toit, rocher, saut), refus "Busy" : jamais de téléportation verticale.
	SummonMaxDrop: number,
	ExitSide: number, -- studs à gauche (conducteur) ou à droite (passager) où l'avatar est reposé
	ExitLift: number, -- studs au-dessus du sol
	MovedTolerance: number, -- studs : personnage déplacé d'au moins ça par un autre service = balade terminée ("Moved")
	SpeedPublishSeconds: number, -- s entre deux publications de l'attribut SnowmobileSpeed
	Areas: { AreaRect }, -- zone de conduite (union de rectangles, mètres) : gabarit de la vallée et village
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local Snowmobile: SnowmobileConfig = deepFreeze({
	Unlock = {
		Level = 8, -- PROVISOIRE (le moment du déblocage n'est pas fixé, DEC-097 point 12)
		Provisional = true,
	},
	AssetsFolder = "MET_Assets",
	VehiclesFolder = "Vehicles",
	ModelName = "MET_Vehicle_Snowmobile",
	BaseSpeed = 60,
	ReverseSpeed = 12,
	Accel = 30,
	Brake = 60,
	Coast = 12,
	Gravity = 50,
	HardMaxSpeed = 80,
	MaxSpeedBonus = 0.25,
	MaxClimbGrade = 0.15,
	ClimbGrade = 0.9,
	TurnRateDegrees = 100,
	TurnFullSpeed = 15,
	ProbeStuds = 6,
	IntentHoldSeconds = 0.5,
	ResendSeconds = 0.2,
	MinSendSeconds = 0.15,
	MaxStepSeconds = 0.25,
	ObstacleHeight = 2.5,
	ObstacleLowHeight = 0.8,
	ObstacleHalfWidth = 1.6,
	HalfLength = 5.75,
	DriverSeat = Vector3.new(0, 2.55, 0.8),
	PassengerSeat = Vector3.new(0, 2.75, 2.9),
	SeatRootLift = 1.6,
	SummonAhead = 7,
	BoardDistance = 14,
	SummonMaxDrop = 6,
	ExitSide = 4,
	ExitLift = 3,
	MovedTolerance = 12,
	SpeedPublishSeconds = 0.25,
	Areas = {
		{ min = Vector2.new(-200, -120), max = Vector2.new(200, 440) }, -- gabarit (Config/ValleyTemplate.BoundsMin/Max)
		{ min = Vector2.new(-190, -375), max = Vector2.new(190, -118) }, -- village (ValleyTemplate.Village), raccordé
	},
} :: SnowmobileConfig)

assert(Snowmobile.BaseSpeed * (1 + Snowmobile.MaxSpeedBonus) <= Snowmobile.HardMaxSpeed, "[Config.Snowmobile] plafond")
assert(Snowmobile.ClimbGrade > Snowmobile.MaxClimbGrade, "[Config.Snowmobile] Grimpe doit monter plus raide")
assert(
	Snowmobile.IntentHoldSeconds > Snowmobile.ResendSeconds,
	"[Config.Snowmobile] renvoi plus fréquent que la tenue"
)

return Snowmobile
