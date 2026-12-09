--!strict
-- Evenings (Config) : soirs orangés et soirs violets (DEC-105, validée ; docs/design/SOIREES.md §5). Valeurs : game-economy-designer ; module : lead-luau-developer.
-- Lu par Utilities/EveningRules (tirage, fenêtre, bonus) et Services/EveningService. Drapeau : Config/Features.Evenings.
--
-- Fenêtre : heure du cycle de Config/EconomyAlpha.DayCycle (FromClock 16,75 h -> ToClock 19,5 h, ≈ 181 s par cycle).
-- Tirage : déterministe par numéro de cycle (période de DaySeconds + NightSeconds depuis DayCycle.AnchorOffset),
-- sel PurpleSalt ; 1 violet sur PurpleOneIn en moyenne, jamais deux de suite, au plus PurpleMaxOrangeRun orangés
-- d'affilée. Les cycles sont rejoués depuis SeedCycle (état neutre) : même ciel sur tous les serveurs, rien à sauvegarder.
-- Changer PurpleSalt ou SeedCycle change TOUT le calendrier des soirs (aucune donnée de joueur touchée).

export type EveningBonus = {
	LuckPct: number, -- chance de variantes (givré, diamant), dans le plafond ×2,25 (EconomyShop.Surprises.VariantLuckCap)
	SpendPct: number, -- dépense des clients (recette « Customer », facteur TEMPORAIRE de la garde earnRate)
	TipMult: number, -- pourboire (boule de neige) ; plafonds de EconomyShop.Tip inchangés
	LegendCall: boolean, -- visiteur légendaire appelé au début du soir (si le dernier date de LegendMinGapSeconds)
}

export type EveningsConfig = {
	FromClock: number,
	ToClock: number,
	PurpleOneIn: number,
	PurpleMaxOrangeRun: number,
	PurpleNeverTwice: boolean,
	PurpleSalt: string,
	SeedCycle: number, -- 1er cycle rejoué (état neutre) ; ≈ 2026-12-01 avec AnchorOffset = 0
	MaxReplayCycles: number, -- garde : au-delà, le calendrier repart d'un point plus récent (voir EveningRules)
	AnnounceSeconds: number, -- annonce du soir violet (« Le ciel rosit… ») avant son début
	LegendMinGapSeconds: number,
	PurpleSeenGoal: number, -- souvenir d'album « Vu 10 soirs violets » (cosmétique)
	Orange: EveningBonus,
	Purple: EveningBonus,
	-- Éclairage (client, DEC-104 compatible) : teintes cibles fondues sur FadeSeconds, jamais de saut.
	Light: {
		FadeSeconds: number,
		OrangeTint: Color3,
		PurpleTint: Color3,
		OrangeSky: Color3, -- planches 124 à 132 (ciel du couchant)
		PurpleSky: Color3,
		TintStrength: number, -- 0..1 : part de la teinte dans ColorCorrection (réduite de moitié avec « réduire les mouvements »)
	},
}

local Evenings: EveningsConfig = table.freeze({
	FromClock = 16.75,
	ToClock = 19.5,
	PurpleOneIn = 6,
	PurpleMaxOrangeRun = 8,
	PurpleNeverTwice = true,
	PurpleSalt = "MET_PurpleEvening_v1",
	SeedCycle = 1_496_736, -- floor(1 796 083 200 / 1 200) : 2026-12-01 00:00 UTC
	MaxReplayCycles = 200_000, -- ≈ 7,6 ans de cycles de 20 min
	AnnounceSeconds = 60,
	LegendMinGapSeconds = 600,
	PurpleSeenGoal = 10,
	Orange = table.freeze({ LuckPct = 25, SpendPct = 10, TipMult = 1.5, LegendCall = false }),
	Purple = table.freeze({ LuckPct = 75, SpendPct = 20, TipMult = 2.0, LegendCall = true }),
	Light = table.freeze({
		FadeSeconds = 25,
		OrangeTint = Color3.fromRGB(255, 214, 170),
		PurpleTint = Color3.fromRGB(226, 196, 255),
		OrangeSky = Color3.fromRGB(255, 168, 112),
		PurpleSky = Color3.fromRGB(196, 140, 230),
		TintStrength = 0.35,
	}),
})

return Evenings
