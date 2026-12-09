--!strict
-- ItemCapabilities (Config) : bornes de la voie B (DEC-097 points 14, 15 et 20 ; ECONOMIE_BOUTIQUE_V2 §17.5 et §17.8) : échelle de vitesse de la glisse, plafonds cumulés hors course, garde de vitesse du serveur. Propriétaire : lead-luau-developer (forme) ; valeurs : décision du créateur et game-economy-designer.
-- Lu par Utilities/CapabilityRules (pur) et Utilities/LiveChecks. AUCUN effet sur l'argent, l'XP ni la réputation :
-- ce module ne contient que des pourcentages de vitesse et des marges de contrôle.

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
})

assert(
	ItemCapabilities.RideCapPct >= ItemCapabilities.RideSpeedPct.Divine,
	"[Config.ItemCapabilities] plafond sous la Divine"
)

return ItemCapabilities
