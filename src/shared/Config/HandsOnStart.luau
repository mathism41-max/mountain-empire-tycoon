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
	-- Lot 4 : Léa (décisions du créateur du 17/12). Un compteur de clients servis en entier la DÉBLOQUE (jamais
	-- affiché en chiffres) ; on l'EMBAUCHE au PC (gros achat) ; embauchée, elle tamponne seule et il vient plus de
	-- monde ; UN seul trait s'améliore (sa vitesse), LeaLevels fois, chaque niveau × LeaTrainFactor.
	LeaUnlockServed: number, -- clients servis en entier par le joueur avant « Léa veut travailler ici ! »
	LeaHireCents: number, -- prix de l'embauche au PC (sera recalé au lot 5 ; visé : vers 7 à 8 min de jeu)
	LeaTrainCents: number, -- prix du 1er niveau de son trait
	LeaTrainFactor: number, -- chaque niveau suivant coûte × ce facteur (arrondi à l'entier)
	LeaLevels: number, -- niveaux du trait
	LeaStampSeconds: number, -- elle tamponne un client ce délai après son arrivée à la fenêtre (niveau 0)
	LeaStampStepSeconds: number, -- chaque niveau raccourcit ce délai d'autant
	LeaGroupSize: number, -- Léa embauchée : clients par arrivée (toutes les ArrivalSeconds)
	LeaPost: string, -- poste de l'équipe existante (champ `crew`, CrewService)
	LeaTrait: string, -- LE trait utilisé, parmi ceux de l'équipe existante
	LeaWaitSideMeters: number, -- débloquée, pas embauchée : elle attend à cette distance du tapis, côté opposé au PC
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
	UnpaidObjectives = table.freeze({ "TraceSlope", "OpenStation", "HireFirst" }),
	LeaUnlockServed = 20,
	LeaHireCents = 1_800,
	LeaTrainCents = 2_500,
	LeaTrainFactor = 1.8,
	LeaLevels = 5,
	LeaStampSeconds = 2.5,
	LeaStampStepSeconds = 0.3,
	LeaGroupSize = 3,
	LeaPost = "Tickets",
	LeaTrait = "Speed",
	LeaWaitSideMeters = 5,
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
assert(positiveInteger(Config.LeaUnlockServed), "[Config.HandsOnStart] LeaUnlockServed invalide")
assert(positiveInteger(Config.LeaHireCents), "[Config.HandsOnStart] LeaHireCents invalide")
assert(
	positiveInteger(Config.LeaTrainCents) and Config.LeaTrainFactor >= 1,
	"[Config.HandsOnStart] prix du trait invalides"
)
assert(positiveInteger(Config.LeaLevels), "[Config.HandsOnStart] LeaLevels invalide")
assert(
	Config.LeaStampSeconds - Config.LeaLevels * Config.LeaStampStepSeconds > 0,
	"[Config.HandsOnStart] cadence de Léa nulle ou négative au dernier niveau"
)
assert(
	positiveInteger(Config.LeaGroupSize) and Config.LeaGroupSize <= Config.QueueMax,
	"[Config.HandsOnStart] LeaGroupSize invalide"
)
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
