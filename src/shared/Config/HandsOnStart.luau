--!strict
-- HandsOnStart (Config) : valeurs de la « nouvelle boucle du début », lot 1 (un client seul : tampon, skis, argent ; accord du créateur du 2026-12-17). Propriétaire : lead-luau-developer (valeurs d'argent : game-economy-designer).
--
-- PROVISOIRE : toutes ces valeurs (25 €, 35 €, 20 s, distances) seront recalées sur l'économie validée du 15/12
-- (DEC-191 : économie gelée). Rien ici n'est lu tant que Features.HandsOnStart est éteint (et aucune dérogation Studio).
-- Lu par Utilities/HandsOnRules (règles pures), Services/HandsOnService et Controllers/HandsOnController.

export type HandsOnStartConfig = {
	Provisional: boolean,
	-- Argent, en unités entières du jeu (Config/MoneyDisplay.UnitsPerEuro = 1 : 25 = « 25 € »).
	StampCents: number, -- payé au coup de tampon (forfait)
	SkisCents: number, -- payé quand le joueur donne la paire de skis
	-- Cadence : un client toutes les ArrivalSeconds, un seul à la fois (le suivant attend que la place soit libre).
	ArrivalSeconds: number,
	FirstArrivalSeconds: number, -- délai du tout premier client après l'allumage
	WalkInSeconds: number, -- marche d'arrivée jusqu'au guichet
	WalkOutSeconds: number, -- départ vers la piste
	PressMinSeconds: number, -- anti-répétition : deux appuis acceptés sont séparés d'au moins ce délai
	-- Portées (studs, à plat, position du personnage vue par le SERVEUR).
	CounterReachStuds: number, -- autour du tapis de service du guichet
	RackReachStuds: number, -- autour du râtelier
	-- Places (mètres du repère de la vallée, calculées à partir du guichet, du tapis et de la location du moment).
	CustomerFrontMeters: number, -- le client se tient à cette distance du centre du guichet, côté clients
	ArrivalBackMeters: number, -- il apparaît à cette distance plus loin, dans l'axe
	LeaveSideMeters: number, -- il contourne le guichet à cette distance de l'axe
	LeavePastMeters: number, -- puis s'éloigne d'autant au-delà du tapis, vers la piste
	RackFrontMeters: number, -- râtelier à cette distance du centre de la location, vers le guichet
	-- Personnage du client (gabarit nommé de Config/CharacterRigs.Named) ; absent : pas de corps, le jeu continue.
	CustomerRig: string,
}

local Config: HandsOnStartConfig = table.freeze({
	Provisional = true,
	StampCents = 25,
	SkisCents = 35,
	ArrivalSeconds = 20,
	FirstArrivalSeconds = 3,
	WalkInSeconds = 4,
	WalkOutSeconds = 5,
	PressMinSeconds = 0.3,
	CounterReachStuds = 12,
	RackReachStuds = 10,
	CustomerFrontMeters = 4.5,
	ArrivalBackMeters = 12,
	LeaveSideMeters = 8,
	LeavePastMeters = 12,
	RackFrontMeters = 7,
	CustomerRig = "Staff",
})

local function positiveInteger(value: number): boolean
	return value > 0 and value == math.floor(value)
end

assert(positiveInteger(Config.StampCents), "[Config.HandsOnStart] StampCents invalide")
assert(positiveInteger(Config.SkisCents), "[Config.HandsOnStart] SkisCents invalide")
assert(Config.ArrivalSeconds > 0 and Config.FirstArrivalSeconds >= 0, "[Config.HandsOnStart] cadence invalide")
assert(Config.WalkInSeconds > 0 and Config.WalkOutSeconds > 0, "[Config.HandsOnStart] marches invalides")
assert(Config.PressMinSeconds > 0, "[Config.HandsOnStart] PressMinSeconds invalide")
assert(Config.CounterReachStuds > 0 and Config.RackReachStuds > 0, "[Config.HandsOnStart] portées invalides")

return Config
