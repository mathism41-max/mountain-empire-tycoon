--!strict
-- EconomySummit (Config) : grand chalet du sommet (DEC-057, DEC-059, DEC-060 ; docs/design/GRAND_CHALET.md v1.1 §7.1) : les 11 blocs (ordre, prix, gros œuvre, prérequis, avantage), plaques, découverte, indice de Marcel, trajets, avantages. Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer.
--
-- Unités : CENTIMES entiers, secondes, studs. Contrôle des valeurs : tools/validation/economy_grand_chalet_sim.py
-- (25 contrôles) après TOUT changement de prix ou d'avantage. Contrôles de forme au chargement (ci-dessous) :
-- identifiants uniques, prix entiers > 0 et strictement croissants dans l'ordre, prérequis vers des blocs ANTÉRIEURS,
-- 1er bloc sans prérequis, au plus 11 blocs (11 bits de la sauvegarde `gc`, Utilities/SummitRules).
-- L'ORDRE de `Blocks` est l'index SAUVEGARDÉ (bit 0 à 10 de `gc`) : ne jamais réordonner, ne jamais retirer un bloc
-- (on peut seulement en ajouter à la fin, dans la limite des 11 bits).
-- Géométrie (emplacements, plaques, sentier, pierre d'Émile, relief) : Config/Summit.

-- Avantage débloqué par un bloc (§5.1). "Visit" + "Spawn" : le chalet se visite, point d'apparition « Sommet » ;
-- "Spyglass" : longue-vue du belvédère (client) ; "Party" : soirée au salon ; "Complete" : chalet achevé (plafond hors
-- ligne, échafaudages retirés) ; "Vip" : suite louée. nil : rien en jeu.
export type SummitPerk = "Spawn" | "Spyglass" | "Party" | "Complete" | "Vip"

export type SummitBlockSpec = {
	id: string, -- identifiant stable (plaque « Summit_<id>_<A|B> », modèle de l'Art, textes)
	price: number, -- CENTIMES
	spine: boolean, -- gros œuvre (le « tronc », dans l'ordre) ; false : aménagement
	requires: { string }, -- blocs à posséder avant (identifiants de blocs ANTÉRIEURS)
	perk: SummitPerk?,
}

export type SummitPartyConfig = { ReputationBonus: number, DurationSeconds: number, ReputationCap: number }
-- Suite VIP (§5.1, §7.3 ; lot 2) : un hôte toutes les EverySeconds de station OUVERTE (session seulement, jamais hors
-- ligne), payé RefMinutes du revenu de référence = moyenne des RefSamples derniers relevés (un toutes les
-- SampleSeconds) de l'attribut serveur IncomePerMinute, borné par Limits.MaxOfflineRefCents. Hôte visible GuestSeconds.
export type SummitVipConfig = {
	EverySeconds: number,
	RefMinutes: number,
	SampleSeconds: number,
	RefSamples: number,
	GuestSeconds: number,
}
-- Longue-vue du belvédère (§5.1, client seul) : zoom ×Zoom, TransitionSeconds pour entrer et sortir, utilisable à
-- ReachStuds (à plat) de la longue-vue ; survol automatique de ±YawSpan / 2 degrés en SweepSeconds (aller-retour).
export type SummitSpyglassConfig = {
	Zoom: number,
	TransitionSeconds: number,
	ReachStuds: number,
	YawSpan: number,
	PitchDegrees: number,
	SweepSeconds: number,
}

export type EconomySummitConfig = {
	Blocks: { SummitBlockSpec },
	MaxVisiblePlates: number,
	GateLiftKind: string, -- genre de remontée dont les sections ouvrent le sentier (télésiège d'Émile)
	GateLine: string, -- ligne d'amélioration de ces sections (Config/EconomyProgression.Upgrades.Chair)
	GateSections: number, -- sections réparées qui ouvrent le portillon
	DiscoverRadiusStuds: number, -- distance À PLAT personnage -> pierre d'Émile
	DiscoverHeightStuds: number, -- écart de hauteur toléré (le personnage est sur le replat, pas dessous)
	DiscoverPollSeconds: number, -- cadence du contrôle serveur
	HintAfterSeconds: number, -- secondes de jeu (session) sentier ouvert, site non découvert, avant la réplique de Marcel
	PlateReachStuds: number, -- personnage -> centre de la plaque (3D)
	TravelFadeSeconds: number, -- fondu du trajet « Y aller » / « Redescendre » (client) ; le serveur déplace à mi-fondu
	TravelCooldownSeconds: number,
	Party: SummitPartyConfig, -- une soirée par jour UTC
	Vip: SummitVipConfig, -- temps de station ouverte, jamais hors ligne (2e lot)
	Spyglass: SummitSpyglassConfig, -- longue-vue du belvédère (bloc Terrace, client seul)
	-- Cinématiques de palier (découverte, chalet achevé : 8 s, DEC-043) jouées chez le client : pendant ce temps après
	-- l'événement, le SERVEUR refuse achats, trajets et déplacement du chalet ("Busy"). Le serveur ne sait pas si le
	-- client a passé la cinématique : la fenêtre est fixe (au pire CinematicLockSeconds d'attente après un passage).
	CinematicLockSeconds: number,
	OfflineExtraSeconds: number, -- ajouté à EconomyAlpha.Offline.MaxSeconds quand le chalet est achevé
	XpPct: number, -- information : chaque bloc paie l'XP d'un nouvel objet (source "Build" de la Config, record)
}

local EconomySummit: EconomySummitConfig = {
	Blocks = {
		{ id = "Found", price = 300_000, spine = true, requires = {} },
		{ id = "Frame", price = 900_000, spine = true, requires = { "Found" } },
		{ id = "Ground", price = 1_200_000, spine = true, requires = { "Frame" }, perk = "Spawn" },
		{ id = "Terrace", price = 1_600_000, spine = false, requires = { "Ground" }, perk = "Spyglass" },
		{ id = "Floors", price = 2_000_000, spine = true, requires = { "Ground" } },
		{ id = "Roof", price = 2_400_000, spine = true, requires = { "Floors" } },
		{ id = "Spa", price = 2_700_000, spine = false, requires = { "Terrace", "Roof" } },
		{ id = "Chimneys", price = 3_000_000, spine = true, requires = { "Roof" } },
		{ id = "Lounge", price = 3_400_000, spine = false, requires = { "Chimneys" }, perk = "Party" },
		{ id = "Glass", price = 3_800_000, spine = true, requires = { "Chimneys" }, perk = "Complete" },
		{ id = "Suite", price = 4_200_000, spine = false, requires = { "Lounge", "Glass" }, perk = "Vip" },
	},
	MaxVisiblePlates = 2,
	GateLiftKind = "Chair",
	GateLine = "Sections",
	GateSections = 3,
	DiscoverRadiusStuds = 15,
	DiscoverHeightStuds = 14,
	DiscoverPollSeconds = 1,
	HintAfterSeconds = 20 * 60,
	PlateReachStuds = 12,
	TravelFadeSeconds = 1,
	TravelCooldownSeconds = 10,
	Party = { ReputationBonus = 3, DurationSeconds = 60, ReputationCap = 100 },
	Vip = { EverySeconds = 40 * 60, RefMinutes = 1, SampleSeconds = 60, RefSamples = 10, GuestSeconds = 180 },
	Spyglass = { Zoom = 3, TransitionSeconds = 1, ReachStuds = 8, YawSpan = 70, PitchDegrees = -10, SweepSeconds = 24 },
	CinematicLockSeconds = 8.5,
	OfflineExtraSeconds = 30 * 60,
	XpPct = 0.15,
}

-- ===== Contrôles de forme (au chargement) =====
local MAX_BLOCKS = 11 -- bits 0 à 10 de `gc`
local blocks = EconomySummit.Blocks
assert(#blocks >= 1 and #blocks <= MAX_BLOCKS, "[Config.EconomySummit] 1 à 11 blocs")
local seen: { [string]: number } = {}
local previousPrice = 0
for index, block in blocks do
	assert(
		typeof(block.id) == "string" and string.match(block.id, "^%a%w*$") ~= nil,
		`[Config.EconomySummit] id #{index}`
	)
	assert(#block.id <= 12, `[Config.EconomySummit] id trop long : {block.id}`)
	assert(seen[block.id] == nil, `[Config.EconomySummit] id en double : {block.id}`)
	assert(
		typeof(block.price) == "number" and block.price > 0 and block.price == math.floor(block.price),
		`[Config.EconomySummit] prix entier > 0 : {block.id}`
	)
	assert(block.price > previousPrice, `[Config.EconomySummit] prix croissants dans l'ordre : {block.id}`)
	for _, required in block.requires do
		assert(seen[required] ~= nil, `[Config.EconomySummit] {block.id} requiert un bloc antérieur : {required}`)
	end
	seen[block.id] = index
	previousPrice = block.price
end
assert(#blocks[1].requires == 0, "[Config.EconomySummit] le 1er bloc n'a aucun prérequis")
assert(blocks[1].spine, "[Config.EconomySummit] le 1er bloc est du gros œuvre (il choisit le site)")
assert(EconomySummit.MaxVisiblePlates == 2, "[Config.EconomySummit] 2 plaques au plus (gros œuvre + aménagement)")
assert(EconomySummit.GateSections >= 1, "[Config.EconomySummit] GateSections >= 1")
assert(EconomySummit.DiscoverRadiusStuds > 0 and EconomySummit.PlateReachStuds > 0, "[Config.EconomySummit] portées")
assert(EconomySummit.TravelCooldownSeconds >= EconomySummit.TravelFadeSeconds, "[Config.EconomySummit] délai >= fondu")
assert(
	EconomySummit.Party.ReputationBonus > 0 and EconomySummit.Party.ReputationCap <= 100,
	"[Config.EconomySummit] soirée : bonus > 0, plafond <= 100"
)

for _, block in blocks do
	table.freeze(block.requires)
	table.freeze(block)
end
table.freeze(blocks)
table.freeze(EconomySummit.Party)
assert(
	EconomySummit.Vip.EverySeconds > 0
		and EconomySummit.Vip.SampleSeconds > 0
		and EconomySummit.Vip.RefSamples >= 1
		and EconomySummit.Vip.RefMinutes > 0,
	"[Config.EconomySummit] suite VIP : durées > 0, au moins 1 relevé"
)
assert(
	EconomySummit.Spyglass.Zoom >= 1 and EconomySummit.Spyglass.TransitionSeconds > 0,
	"[Config.EconomySummit] longue-vue : zoom >= 1, transition > 0"
)
assert(EconomySummit.CinematicLockSeconds >= 0, "[Config.EconomySummit] CinematicLockSeconds >= 0")
table.freeze(EconomySummit.Vip)
table.freeze(EconomySummit.Spyglass)

return table.freeze(EconomySummit)
