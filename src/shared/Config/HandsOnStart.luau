--!strict
-- HandsOnStart (Config) : valeurs de la « nouvelle boucle du début », lots 1 et 2 (clients au guichet : tampon, skis, argent ; file et traitement groupé ; accords du créateur du 2026-12-17). Propriétaire : lead-luau-developer (valeurs d'argent : game-economy-designer).
--
-- PROVISOIRE : toutes ces valeurs (25 €, 35 €, 20 s, distances) seront recalées sur l'économie validée du 15/12
-- (DEC-191 : économie gelée). Rien ici n'est lu tant que Features.HandsOnStart est éteint (et aucune dérogation Studio).
-- Lu par Utilities/HandsOnRules (règles pures), Services/HandsOnService et Controllers/HandsOnController.

-- Point de service : décalage par rapport au CENTRE DU GUICHET (mètres ; `side` > 0 = du côté OPPOSÉ à la location,
-- `back` > 0 = derrière le comptoir, côté employé ; `back` < 0 = devant le comptoir, côté clients).
export type ServicePoint = { sideMeters: number, backMeters: number }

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
	CounterReachStuds: number, -- autour du point « tampon » (StampPoint), DERRIÈRE le comptoir seulement
	GiveReachStuds: number, -- autour du point « remise des skis » (GivePoint) : le groupe de clients qui attendent
	GiveSlotMeters: number, -- écart entre deux clients qui attendent leurs skis
	GiveLeaveMeters: number, -- servi, le client longe le bout du comptoir sur cette distance avant d'aller vers la piste
	TrayInsetStuds: number, -- le forfait est posé à cette distance du bord du plateau, côté employé
	ApproachSeconds: number, -- à l'appui, le joueur est amené contre le comptoir (ou tourné vers le client) en ce temps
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
	LeaHireCents: number, -- prix de l'embauche au PC (lot 5 ; visé : vers 7 à 8 min de jeu)
	LeaTrainPrices: { number }, -- prix de chaque niveau de son trait (LeaLevels prix)
	LeaLevels: number, -- niveaux du trait
	LeaForfaitStepCents: number, -- chaque niveau : le forfait rapporte autant de plus (avant les multiplicateurs)
	LeaStampSeconds: number, -- elle tamponne un client ce délai après son arrivée à la fenêtre (à tous les niveaux)
	LeaGroupSize: number, -- Léa embauchée : clients par arrivée (toutes les ArrivalSeconds)
	LeaPost: string, -- poste de l'équipe existante (champ `crew`, CrewService)
	LeaTrait: string, -- LE trait utilisé, parmi ceux de l'équipe existante
	LeaWaitSideMeters: number, -- débloquée, pas embauchée : elle attend à cette distance du tapis, côté opposé au PC
	-- Lot 5 : les prix du début (note du Studio Director du 17/12, rejoués par
	-- tools/validation/economy_handson_start_sim.py, qui vérifie que ces valeurs sont celles de sa proposition).
	-- Tout s'achète au PC, dans l'ORDRE de ShopOrder (chaque achat débloque le suivant), puis Léa (qui garde en plus
	-- sa condition des LeaUnlockServed clients), puis la verte C après GreenCAfterLeaLevel niveau(x) de Léa.
	-- Arrondi : chaque part (forfait, skis) est arrondie à l'entier le plus proche, par client.
	ShopOrder: { string },
	GreenBCents: number, -- 2e piste verte (B)
	GreenBFactor: number, -- chaque client paie × ce facteur (forfait et skis)
	Carry4Cents: number, -- porter CarryPairsMax paires
	NewSkisCents: number, -- skis neufs au râtelier
	NewSkisFactor: number, -- la part « skis » × ce facteur
	Rack2Cents: number, -- 2e râtelier, près du guichet
	Rack2SideMeters: number, -- sa place : à cette distance du point de remise des skis, du côté de la location…
	Rack2BackMeters: number, -- … et d'autant plus loin du comptoir (côté clients)
	GreenCCents: number, -- 3e piste verte (C)
	GreenCFactor: number, -- chaque client paie encore × ce facteur
	GreenCAfterLeaLevel: number, -- proposée à partir de ce niveau du trait de Léa
	-- Tracés PROVISOIRES des vertes B et C (mètres du plan de la vallée, du haut vers le bas) : un ruban au sol et un
	-- trait sur la Carte, en session ; la vraie piste en 3D viendra dans un lot suivant.
	GreenBPath: { Vector2 },
	GreenCPath: { Vector2 },
	-- Personnage du client (gabarit nommé de Config/CharacterRigs.Named) ; absent : pas de corps, le jeu continue.
	CustomerRig: string,
	LeaRig: string,
	-- ===== Passe de finition « servir un client » (2026-12-17) : RENDU seulement, aucune règle d'argent. =====
	-- Les DEUX points du service, nommés et lus à UN seul endroit (HandsOnRules.Places : `stamp` et `give`). Demande
	-- du créateur du 17/12 : le geste est une vraie tâche. On tamponne AU COMPTOIR (côté employé, contre le plateau) ;
	-- on remet les skis AUX CLIENTS, devant le comptoir du côté du râtelier, face à face, jamais par-dessus le guichet.
	-- Un futur guichet à deux côtés les déplacera ICI.
	StampPoint: ServicePoint, -- où le joueur se tient pour tamponner (le forfait est posé sur le plateau, devant lui)
	GivePoint: ServicePoint, -- centre du groupe de clients qui attendent leurs skis
	-- Vrais modèles déjà dans le jeu (chemins sous ReplicatedStorage.MET_Assets), copiés à l'exécution ; absent :
	-- ancien objet provisoire + un avertissement dans le journal.
	Models: {
		Rack: string, -- râtelier garni
		Skis: string, -- paire de skis de location (tenue en main, remise au client)
		SkisDrop: { string }, -- pièces de ce modèle retirées de la copie (fin du nom) : tas de neige, boîte de repère
		SkisDropNames: { string }, -- idem, par nom exact : pièce de collision, repères, dossier des collisions
		SkisHeldScale: number, -- taille de la paire tenue en main (1 = celle du modèle)
		SkisHeldYawDegrees: number, -- la paire tourne d'autant autour de sa longueur : le PLAT des skis vers la caméra de dos
		Pass: string, -- forfait tenu pendant le coup de tampon
	},
	-- Animations (identifiants publiés ; 0 = pas encore publiée : le geste est joué par le code, jamais rien).
	Animations: { [string]: number },
	PlayerHandoverSpeed: number, -- vitesse de lecture de Staff_TicketHandover sur le joueur (clip de 2,5 s)
	-- Sons du paiement : un « pop » par client, en rafale décalée, un peu plus aigu à chaque fois.
	PopGapSeconds: number,
	PopMax: number, -- pops au plus par paiement
	PopPitchStep: number,
	KachingMinCents: number, -- « ka-ching » : achats du PC à partir de ce prix (embauche de Léa comprise)
	ImpatientSeconds: number, -- un client qui attend plus longtemps tape du pied
	StampSeconds: number, -- durée du geste « coup de tampon » joué par le code
	GiveSeconds: number, -- durée du geste « remise des skis » joué par le code
	HappySeconds: number, -- durée de la joie du client
	PassScale: number, -- taille du forfait tenu (× la taille du gabarit importé)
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
	CounterReachStuds = 8,
	GiveReachStuds = 9,
	GiveSlotMeters = 1.3,
	GiveLeaveMeters = 7,
	TrayInsetStuds = 0.3,
	ApproachSeconds = 0.25,
	RackReachStuds = 10,
	CustomerFrontMeters = 1.6, -- au comptoir (4,5 avant le 17/12 : ils se tenaient loin du guichet)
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
	LeaHireCents = 2_200,
	LeaTrainPrices = table.freeze({ 920, 1_500, 1_900, 2_100, 2_400 }),
	LeaLevels = 5,
	LeaForfaitStepCents = 10,
	LeaStampSeconds = 2.5,
	LeaGroupSize = 3,
	LeaPost = "Tickets",
	LeaTrait = "Speed",
	LeaWaitSideMeters = 5,
	ShopOrder = table.freeze({ "GreenB", "Carry4", "NewSkis", "Rack2" }),
	GreenBCents = 180,
	GreenBFactor = 1.5,
	Carry4Cents = 250,
	NewSkisCents = 290,
	NewSkisFactor = 1.4,
	Rack2Cents = 360,
	Rack2SideMeters = 0, -- juste derrière les clients qui attendent leurs skis (17/12 : la remise se fait devant)
	Rack2BackMeters = 3.2,
	GreenCCents = 1_200,
	GreenCFactor = 1.35,
	GreenCAfterLeaLevel = 1,
	GreenBPath = table.freeze({ Vector2.new(70, 270), Vector2.new(78, 170), Vector2.new(52, 80), Vector2.new(20, 16) }),
	GreenCPath = table.freeze({
		Vector2.new(-80, 280),
		Vector2.new(-96, 180),
		Vector2.new(-66, 90),
		Vector2.new(-14, 16),
	}),
	CustomerRig = "Staff",
	LeaRig = "Lea", -- gabarit nommé de Léa (Config/CharacterRigs.Named), celui du guichet
	-- Modèle du guichet (MET_Building_Counter_L1) : plateau de 0,1 à 1,6 stud devant son centre, employé derrière.
	StampPoint = table.freeze({ sideMeters = -1.2, backMeters = 0.36 }),
	GivePoint = table.freeze({ sideMeters = -5.5, backMeters = -3 }),
	Models = table.freeze({
		Rack = "Decor/MET_Decor_SkiRack_A",
		-- Paire rouge assortie avec ses bâtons (kit ski de l'Art) : sobre, lisible, 5 studs de haut. Pas
		-- Catalog/MET_Skis_Retro_Kit (lanières et laiton SANS les planches), ni Skis/MET_Skis_Steve_Aurora (surcouche
		-- de rareté Divine, sans planches non plus).
		Skis = "KitSki/MET_KitSki_SkisPlanted_B",
		SkisDrop = table.freeze({ "_Snow", "_Anchor" }),
		SkisDropNames = table.freeze({ "Skis", "Markers", "Colliders" }),
		SkisHeldScale = 1,
		-- Dans le modèle, le plat des skis regarde sur le côté (axe X) : vus de dos, deux traits. Un quart de tour.
		SkisHeldYawDegrees = 90,
		Pass = "Characters/MET_Prop_SkiPass_A",
	}),
	Animations = table.freeze({
		-- Staff_TicketHandover (déjà publiée, 81708244646528) tend le forfait de la main DROITE : or le tampon est dans la
		-- main droite (version de l'Art, Player_StampPass). 0 : pas jouée ; le geste par code reste.
		PlayerHandover = 0,
		PlayerStamp = 0, -- Player_StampPass (Art, aperçu seulement) : remplace PlayerHandover une fois publiée
		PlayerCarry = 0, -- Player_CarrySkis
		PlayerGive = 0, -- Player_GiveSkis
		CustomerHappy = 0, -- Customer_HappyThumb
		CustomerTapFoot = 0, -- Customer_TapFoot
	}),
	PlayerHandoverSpeed = 1.8,
	PopGapSeconds = 0.08,
	PopMax = 6,
	PopPitchStep = 0.05,
	KachingMinCents = 2_200, -- = LeaHireCents (contrôlé plus bas)
	ImpatientSeconds = 8,
	StampSeconds = 0.9,
	GiveSeconds = 0.8,
	HappySeconds = 1.2,
	PassScale = 2.2,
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
assert(positiveInteger(Config.LeaLevels), "[Config.HandsOnStart] LeaLevels invalide")
assert(#Config.LeaTrainPrices == Config.LeaLevels, "[Config.HandsOnStart] un prix par niveau du trait de Léa")
for _, price in Config.LeaTrainPrices do
	assert(positiveInteger(price), "[Config.HandsOnStart] prix du trait invalide")
end
assert(positiveInteger(Config.LeaForfaitStepCents), "[Config.HandsOnStart] LeaForfaitStepCents invalide")
assert(Config.LeaStampSeconds > 0, "[Config.HandsOnStart] LeaStampSeconds invalide")
for _, id in Config.ShopOrder do
	assert(positiveInteger((Config :: any)[`{id}Cents`]), `[Config.HandsOnStart] prix de {id} invalide`)
end
assert(
	positiveInteger(Config.GreenCCents) and Config.GreenBFactor >= 1 and Config.GreenCFactor >= 1,
	"[Config.HandsOnStart] pistes B et C invalides"
)
assert(Config.NewSkisFactor >= 1, "[Config.HandsOnStart] NewSkisFactor invalide")
assert(
	Config.GreenCAfterLeaLevel >= 0 and Config.GreenCAfterLeaLevel <= Config.LeaLevels,
	"[Config.HandsOnStart] GreenCAfterLeaLevel invalide"
)
assert(#Config.GreenBPath >= 2 and #Config.GreenCPath >= 2, "[Config.HandsOnStart] tracés B et C invalides")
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
assert(Config.Models.SkisHeldScale > 0, "[Config.HandsOnStart] SkisHeldScale invalide")
assert(Config.GiveReachStuds > 0 and Config.GiveSlotMeters > 0, "[Config.HandsOnStart] remise des skis invalide")
assert(Config.StampPoint.backMeters > 0, "[Config.HandsOnStart] StampPoint : derrière le comptoir")
assert(Config.GivePoint.backMeters < 0, "[Config.HandsOnStart] GivePoint : devant le comptoir, côté clients")
assert(Config.KachingMinCents == Config.LeaHireCents, "[Config.HandsOnStart] ka-ching : à partir du prix de Léa")
assert(
	Config.PopGapSeconds > 0 and positiveInteger(Config.PopMax) and Config.PopPitchStep >= 0,
	"[Config.HandsOnStart] rafale de pops invalide"
)
assert(Config.ImpatientSeconds > 0, "[Config.HandsOnStart] ImpatientSeconds invalide")
assert(
	Config.StampSeconds > 0 and Config.GiveSeconds > 0 and Config.HappySeconds > 0,
	"[Config.HandsOnStart] durées des gestes invalides"
)
assert(Config.PlayerHandoverSpeed > 0 and Config.PassScale > 0, "[Config.HandsOnStart] réglages du tampon invalides")
for name, id in Config.Animations do
	assert(id >= 0 and id == math.floor(id), `[Config.HandsOnStart] animation {name} : identifiant invalide`)
end

return Config
