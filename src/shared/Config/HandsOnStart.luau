--!strict
-- HandsOnStart (Config) : valeurs de la « nouvelle boucle du début », lots 1 et 2 (clients au guichet : tampon, skis, argent ; file et traitement groupé ; accords du créateur du 2026-12-17). Propriétaire : lead-luau-developer (valeurs d'argent : game-economy-designer).
--
-- PROVISOIRE : toutes ces valeurs (25 €, 35 €, 20 s, distances) seront recalées sur l'économie validée du 15/12
-- (DEC-191 : économie gelée). Rien ici n'est lu tant que Features.HandsOnStart est éteint (et aucune dérogation Studio).
-- Lu par Utilities/HandsOnRules (règles pures), Services/HandsOnService et Controllers/HandsOnController.

export type HandsOnStartConfig = {
	Provisional: boolean,
	-- Argent, en unités entières du jeu (Config/MoneyDisplay.UnitsPerEuro = 1 : 25 = « 25 € »).
	StampCents: number, -- payé au coup de tampon (forfait)
	SkisCents: number, -- payé quand le joueur donne la paire de skis
	-- Cadence : une arrivée toutes les ArrivalSeconds ; 1 client, puis GroupSize à la fois après GroupAfterSeconds.
	ArrivalSeconds: number,
	GroupAfterSeconds: number, -- durée de boucle à partir de laquelle les clients arrivent par groupes
	GroupSize: number, -- clients par arrivée, une fois ce délai passé
	-- File devant le guichet : QueueMax places, par rangs de QueueColumns ; pleine, les arrivées attendent.
	QueueMax: number,
	QueueColumns: number,
	QueueSideMeters: number, -- écart entre deux voisins d'un rang
	QueueBackMeters: number, -- écart entre deux rangs
	-- Portée : paires de skis que le joueur porte à la fois (un achat au PC l'augmentera plus tard, CarryPairsMax).
	CarryPairs: number,
	CarryPairsMax: number,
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
	-- Lot 3, ordre décidé par le créateur le 17/12 : le joueur répare le téléski (boulon), le PC s'allume, il y pose
	-- la 1re piste verte, OFFERTE (« Cadeau de Marcel »), par le chemin serveur de la plaque SlopePad ; seulement
	-- alors le 1er client arrive. Un client rapporte StampCents + SkisCents, sans multiplicateur.
	SlopePad: string, -- plaque du Réveil dont l'achat du PC reprend le chemin (PadService)
	SlopePriceCents: number, -- prix de la 1re piste verte au PC : 0 = offerte
	AfterSlopeArrivalSeconds: number, -- 1er client : ce délai après la pose de la piste (la mini-cinématique passe)
	PcReachStuds: number, -- portée autour du PC
	PcSideMeters: number, -- place du PC : à cette distance du tapis, du côté de la location…
	PcBackMeters: number, -- … et d'autant en arrière du tapis (côté joueur)
	LeaveSlopeMaxMeters: number, -- piste ouverte : les clients partent vers elle, sur cette distance au plus
	-- Objectifs de l'ancien début validés SANS prime tant que l'interrupteur est allumé pour le joueur (l'achat au PC
	-- coûte son prix, rien d'autre) : marqués réussis pour toujours, jamais payés ensuite.
	UnpaidObjectives: { string },
	-- Personnage du client (gabarit nommé de Config/CharacterRigs.Named) ; absent : pas de corps, le jeu continue.
	CustomerRig: string,
}

local Config: HandsOnStartConfig = table.freeze({
	Provisional = true,
	StampCents = 25,
	SkisCents = 35,
	ArrivalSeconds = 20,
	GroupAfterSeconds = 240,
	GroupSize = 2,
	QueueMax = 6,
	QueueColumns = 2,
	QueueSideMeters = 2.4,
	QueueBackMeters = 2.2,
	CarryPairs = 2,
	CarryPairsMax = 4,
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
	SlopePad = "OpenSlope",
	SlopePriceCents = 0,
	AfterSlopeArrivalSeconds = 6,
	PcReachStuds = 7,
	PcSideMeters = 6,
	PcBackMeters = 6,
	LeaveSlopeMaxMeters = 20,
	UnpaidObjectives = table.freeze({ "TraceSlope", "OpenStation" }),
	CustomerRig = "Staff",
})

local function positiveInteger(value: number): boolean
	return value > 0 and value == math.floor(value)
end

assert(positiveInteger(Config.StampCents), "[Config.HandsOnStart] StampCents invalide")
assert(positiveInteger(Config.SkisCents), "[Config.HandsOnStart] SkisCents invalide")
assert(Config.ArrivalSeconds > 0 and Config.FirstArrivalSeconds >= 0, "[Config.HandsOnStart] cadence invalide")
assert(Config.WalkInSeconds > 0 and Config.WalkOutSeconds > 0, "[Config.HandsOnStart] marches invalides")
assert(positiveInteger(Config.GroupSize) and Config.GroupAfterSeconds >= 0, "[Config.HandsOnStart] groupes invalides")
assert(positiveInteger(Config.QueueMax) and positiveInteger(Config.QueueColumns), "[Config.HandsOnStart] file invalide")
assert(Config.GroupSize <= Config.QueueMax, "[Config.HandsOnStart] groupe plus grand que la file")
assert(Config.QueueSideMeters > 0 and Config.QueueBackMeters > 0, "[Config.HandsOnStart] écarts de file invalides")
assert(
	positiveInteger(Config.CarryPairs) and Config.CarryPairsMax >= Config.CarryPairs,
	"[Config.HandsOnStart] portée invalide"
)
assert(
	Config.SlopePriceCents >= 0 and Config.SlopePriceCents == math.floor(Config.SlopePriceCents),
	"[Config.HandsOnStart] SlopePriceCents invalide (entier, 0 = offerte)"
)
assert(Config.AfterSlopeArrivalSeconds >= 0, "[Config.HandsOnStart] AfterSlopeArrivalSeconds invalide")
assert(Config.PcReachStuds > 0 and Config.LeaveSlopeMaxMeters > 0, "[Config.HandsOnStart] PC invalide")
assert(Config.PressMinSeconds > 0, "[Config.HandsOnStart] PressMinSeconds invalide")
assert(Config.CounterReachStuds > 0 and Config.RackReachStuds > 0, "[Config.HandsOnStart] portées invalides")

return Config
