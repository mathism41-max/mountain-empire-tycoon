--!strict
-- ItemCapabilities (Config) : bornes de la voie B (DEC-097 points 14, 15 et 20 ; ECONOMIE_BOUTIQUE_V2 §17.5 et §17.8) : échelle de vitesse de la glisse, plafonds cumulés hors course, garde de vitesse du serveur. Propriétaire : lead-luau-developer (forme) ; valeurs : décision du créateur et game-economy-designer.
-- Lu par Utilities/CapabilityRules (pur), Utilities/ItemV7Rules et Utilities/LiveChecks. Pas d'XP ni de réputation.
-- v7 (COFFRES_V7 §5, §1.3, §13) : potions (thermos, affiche), gears (bâton sauteur, grappin, parapente, planche volante)
-- et train de luges. Seule valeur liée aux clients : `Potions.AffluencePct` (affiche, DEC-101 : facteur sur la recette
-- « Customer », compté dans le boost actif de la garde earnRate) ; tests/unit/CapabilityRules.spec la connaît.

export type ItemCapabilitiesConfig = {
	-- Échelle validée de la glisse (point 15) : bonus de vitesse HORS COURSE en % par rareté d'objet de glisse.
	RideSpeedPct: { [string]: number },
	-- §17.8 règle 3 : glisse + boule à neige + affûtage + élan, au plus +50 % au total (hors course).
	RideCapPct: number,
	-- À pied : bottes, raquettes (hors piste), au plus +50 % ; le x2 du début (DEC-090) ne se cumule pas (le plus fort).
	WalkCapPct: number,
	-- Garde du serveur contre la triche : vitesse horizontale mesurée tolérée au-dessus du plafond autorisé
	-- (latence, pentes, sauts), en fraction. Au-delà : le pas est compté suspect (jamais une sanction automatique).
	SpeedGuardSlack: number,
	-- Nombre de pas suspects d'affilée avant de journaliser (et de ramener le personnage à la dernière position sûre).
	SpeedGuardStrikes: number,
	-- v7 : vitesse horizontale absolue hors course (studs/s), quel que soit le cumul (COFFRES_V7 §1.3 : 120 studs/s).
	MaxOffRaceSpeed: number,
	-- v7 (COFFRES_V7 §5.2, §5.3, §5.4) : potions. Durées en minutes, une seule potion de chaque genre active (le chocolat
	-- est réglé dans Config/EconomyShop.Surprises : 2 tasses). Boire de nouveau AJOUTE la durée, jusqu'au plafond.
	Potions: {
		SpeedPct: number, -- thermos : +10 % hors course (compté dans RideCapPct / WalkCapPct)
		SpeedMinutes: number,
		SpeedMaxMinutes: number,
		AffluencePct: number, -- affiche : ×1,20 sur la recette « Customer » (DEC-101)
		AffluenceMinutes: number,
		AffluenceMaxMinutes: number,
	},
	-- v7 (COFFRES_V7 §1.3) : gears, HORS COURSE seulement, jamais en cinématique, intérieur, zone de construction ni
	-- vallée fermée aux visites. Distances en studs, vitesses en studs/s, durées en secondes.
	Gears: {
		PogoJumpMult: number, -- bâton sauteur : saut ×3 (≈ 22 studs)
		PogoHeight: number,
		GrappleRange: number, -- grappin : rochers et pylônes balisés à 40 studs
		GrappleCooldown: number,
		GrappleSpeed: number,
		GlideMinDrop: number, -- parapente : décolle d'une pente avec au moins 30 studs de vide
		GlideMaxSeconds: number,
		GlideSpeed: number,
		GlideFallSpeed: number,
		BoardMaxHeight: number, -- planche volante : 150 studs au plus au-dessus du sol
		BoardSpeed: number,
		BoardSeconds: number,
		BoardCooldown: number,
		HeightSlack: number, -- marge de la garde de hauteur (studs)
	},
	-- v7 : train de luges (convoi : joueurs qui ACCEPTENT, accrochés derrière ; écart entre deux luges en studs).
	SledTrain: { ConvoyMax: number, Spacing: number },
}

local ItemCapabilities: ItemCapabilitiesConfig = table.freeze({
	RideSpeedPct = table.freeze({
		Rare = 5, -- luge
		Epic = 10, -- snowboard
		Legendary = 15, -- skis
		Mythic = 20, -- traîneau à chiens
		Divine = 25, -- motoneige de l'aurore
	}),
	RideCapPct = 50,
	WalkCapPct = 50,
	SpeedGuardSlack = 0.25,
	SpeedGuardStrikes = 3,
	MaxOffRaceSpeed = 120,
	Potions = table.freeze({
		SpeedPct = 10,
		SpeedMinutes = 10,
		SpeedMaxMinutes = 30,
		AffluencePct = 20,
		AffluenceMinutes = 15,
		AffluenceMaxMinutes = 30,
	}),
	Gears = table.freeze({
		PogoJumpMult = 3,
		PogoHeight = 22,
		GrappleRange = 40,
		GrappleCooldown = 3,
		GrappleSpeed = 70,
		GlideMinDrop = 30,
		GlideMaxSeconds = 60,
		GlideSpeed = 45,
		GlideFallSpeed = 6,
		BoardMaxHeight = 150,
		BoardSpeed = 60,
		BoardSeconds = 180,
		BoardCooldown = 60,
		HeightSlack = 10,
	}),
	SledTrain = table.freeze({ ConvoyMax = 3, Spacing = 6 }),
})

assert(
	ItemCapabilities.RideCapPct >= ItemCapabilities.RideSpeedPct.Divine,
	"[Config.ItemCapabilities] plafond sous la Divine"
)

return ItemCapabilities
