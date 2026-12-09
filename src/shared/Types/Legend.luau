--!strict
-- Legend (types) : contrats des visiteurs légendaires (« clients VIP ») et de l'Album des légendes (30 bits) (lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Casting : docs/narrative/CLIENTS_VIP_V2.md (V01 à V15). Valeurs : Config/Legends (mécanique et
-- quantités PROVISOIRES, à fixer par le game-economy-designer). Service prévu : Services/LegendService (drapeau
-- Config/Features.Legends). Les demandes lisent les événements de Services/PlayEvents (comme les quêtes).
--
-- Règles (rappel, CLIENTS_VIP_V2 §1 et §2) :
-- - Un visiteur légendaire est UN CLIENT (D11) : il dépense dans la station ouverte ; rien hors ligne, aucune prime
--   tombée du ciel. Jamais de colère, de perte d'argent ni de note qui baisse.
-- - Un seul à la fois dans la vallée ; jamais pendant une cinématique ni dans les 25 premières minutes ; un visiteur
--   pas encore rencontré passe avant un visiteur déjà venu ; demande toujours réalisable pendant la visite.
-- - Arrivée, demande et départ décidés par le SERVEUR ; aucune Remote client -> serveur (s'approcher et parler est un
--   affichage local).

-- Identifiant neutre (SAUVEGARDÉ : bit de l'album) : "V01".."V15". L'ordre de Config/Legends.List donne le bit.
export type LegendId = string

export type LegendRarity = "Remarkable" | "Rare" | "Epic" | "Legendary"

-- Demande vérifiée par le serveur pendant la visite (CLIENTS_VIP_V2 §3).
export type LegendAsk =
	"Chocolates" -- n chocolats servis (événement ChocolateServed)
	| "Beauty" -- beauté de la station au palier n (BeautyService)
	| "LiftQueue" -- file du téléski <= n pendant AskSeconds de suite (longueur de file : à ajouter)
	| "Rentals" -- n locations (RentalServed)
	| "VillageSales" -- n achats au village (VillageSale)
	| "Decor" -- n décorations posées et gardées (DecorPlaced)
	| "NightLights" -- au moins n éclairages posés ET nuit tombée (StoryFacts Lights, Night)
	| "SchoolPupils" -- n élèves (SchoolPupil)
	| "PlazaVisit" -- le joueur entre dans la zone de la place du village (position lue par le serveur)
	| "SmoothSnow" -- une piste à la neige n ou plus (StoryFacts MaxSnow)
	| "TopSnow" -- une piste du haut (U3) à la neige n ou plus ; avant U3 : la plus longue piste du joueur
	| "CalmCounter" -- personne ne quitte la file du guichet fâché pendant AskSeconds de suite
	| "PartyOn" -- une Fête en cours pendant la visite (StoryFacts Party)
	| "HotelVisit" -- le joueur entre dans la zone de l'hôtel
	| "BelvedereVisit" -- le joueur entre dans la zone du belvédère du grand chalet

-- Condition d'arrivée (CLIENTS_VIP_V2 §2 et « Vient si »), lue par le serveur.
export type LegendArrival =
	"VillageOpen" -- village ouvert (1 000e client)
	| "VillageBeauty1" -- village ouvert et beauté au palier ★
	| "VillageFood" -- village ouvert et café ou restaurant construit
	| "GuideNoted" -- 1re note du Guide des Neiges
	| "School" -- école, étape 1 posée
	| "PlazaDecor" -- grand sapin illuminé ou kiosque au village
	| "Hotel" -- hôtel fini
	| "HotelAid" -- hôtel fini et poste de secours du village
	| "Hotel2Stars5" -- hôtel niv. 2 et 5 étoiles
	| "SummitChalet" -- grand chalet fini

-- Fiche (Config/Legends.List). askCount : le {n} de la demande (0 = PROVISOIRE, « à fixer » par l'économie) ;
-- arrivesAt : moment préféré ("Any", "Evening", "Dawn").
export type LegendSpec = {
	id: LegendId,
	rarity: LegendRarity,
	arrival: LegendArrival,
	ask: LegendAsk,
	askCount: number,
	arrivesAt: "Any" | "Evening" | "Dawn",
}

-- Champ v16 `legends` (propriétaire prévu : LegendService) : un entier 0..2^30 - 1. Bit i - 1 = visiteur i venu ;
-- bit 15 + i - 1 = demande du visiteur i exaucée (tampon doré). Exaucé implique venu (assainissement).
export type LegendAlbum = number

-- Visite en cours (mémoire du serveur seulement, jamais sauvegardée : une visite interrompue est simplement perdue,
-- le visiteur reviendra).
export type LegendVisit = {
	id: LegendId,
	startedAt: number,
	endsAt: number,
	progress: number,
	target: number,
}

local RARITY_LIST: { LegendRarity } = table.freeze({ "Remarkable", "Rare", "Epic", "Legendary" } :: { LegendRarity })
local RARITIES: { [string]: boolean } = table.freeze({ Remarkable = true, Rare = true, Epic = true, Legendary = true })
local ASKS: { [string]: boolean } = table.freeze({
	Chocolates = true,
	Beauty = true,
	LiftQueue = true,
	Rentals = true,
	VillageSales = true,
	Decor = true,
	NightLights = true,
	SchoolPupils = true,
	PlazaVisit = true,
	SmoothSnow = true,
	TopSnow = true,
	CalmCounter = true,
	PartyOn = true,
	HotelVisit = true,
	BelvedereVisit = true,
})
local ARRIVALS: { [string]: boolean } = table.freeze({
	VillageOpen = true,
	VillageBeauty1 = true,
	VillageFood = true,
	GuideNoted = true,
	School = true,
	PlazaDecor = true,
	Hotel = true,
	HotelAid = true,
	Hotel2Stars5 = true,
	SummitChalet = true,
})
local MAX_LEGENDS = 15 -- bits de l'album : 15 « venu » + 15 « exaucé » (DEC-065, CLIENTS_VIP_V2 §5)

return table.freeze({
	RarityList = RARITY_LIST,
	Rarities = RARITIES,
	Asks = ASKS,
	Arrivals = ARRIVALS,
	MaxLegends = MAX_LEGENDS,
})
