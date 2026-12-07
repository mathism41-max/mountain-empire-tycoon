--!strict
-- Customization : construction plus fine de la phase 3 (palette alpine, objets recolorables, rotation fine continue). Propriétaire : lead-luau-developer (structure) ; valeurs : game-economy-designer (GDD v1.3 §10.4, §10.6).
-- Table gelée en profondeur, lue par le serveur (ConstructionService, LiftService : décision) et par le client
-- (BuildController : rotation continue ; interface : nuancier). Règles pures : Utilities/CustomizeRules.
--
-- - Palette : les 8 couleurs du kit (Art Bible §20). Indice sauvegardé 1..8 (0 = couleur d'origine). L'ORDRE est
--   SAUVEGARDÉ (StationCodec : colors) : ne jamais réordonner ni retirer une couleur ; en ajouter une seulement à la fin.
-- - Recolorables : genres dont les 3 emplacements (principal, secondaire, accent) peuvent changer (GDD §10.4 : location,
--   café, gares du téléski, garage et dameuse, banc, lampadaire ; pas les sapins). Liste exacte des pièces : Art + Lead
--   (convention : attribut MET_ColorSlot = 1..3 sur la pièce, ou suffixe de nom _Primary / _Secondary / _Accent).
-- - Rotation (B6, DEC-048, DEC-051, CONSTRUCTION_ENCADREE §4.5) : plus de rotation fine ni continue. Les bâtiments
--   prennent l'orientation de leur emplacement ; le petit décor tourne de DecorStepCrans crans de 15° (45°) par appui
--   sur L1 / R1. Les `fineRot` déjà sauvegardés sont relus et affichés tels quels, jamais posés à nouveau.

export type PaletteColor = {
	id: string, -- identifiant stable (textes de l'interface : Strings, ui-ux)
	hex: string, -- couleur sans « # »
}

export type CustomizationConfig = {
	Palette: { PaletteColor },
	ColorSlots: number, -- = Limits.ColorSlots
	Recolorable: { [string]: boolean }, -- BuildingKind ou genre de téléski sauvegardé ("TBar")
	DecorStepCrans: number, -- B6 : crans de 15° par appui sur L1 / R1 en pose de décor (3 = 45°)
}

local Limits = require(script.Parent.Limits)

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local Customization: CustomizationConfig = deepFreeze({
	Palette = {
		{ id = "WoodDark", hex = "6B4528" }, -- bois sombre
		{ id = "WoodLight", hex = "8A5A34" }, -- bois clair
		{ id = "SignalRed", hex = "C8282E" }, -- rouge signal
		{ id = "Cream", hex = "EDE3CF" }, -- crème
		{ id = "Render", hex = "ECE6DA" }, -- enduit
		{ id = "Slate", hex = "3B3F46" }, -- ardoise
		{ id = "FirGreen", hex = "1F3B2D" }, -- vert sapin
		{ id = "GlacierBlue", hex = "2F6FD6" }, -- bleu glacier
	},
	ColorSlots = Limits.ColorSlots,
	Recolorable = {
		Rental = true,
		Cafe = true,
		Bench = true,
		Lamp = true,
		Groomer = true, -- garage et dameuse (mêmes 3 emplacements)
		PhotoSpot = true, -- B6 : petits commerces (socle, auvent, enseigne)
		SkiLockers = true,
		MulledWineStand = true,
		KidsSledRun = true,
		TBar = true, -- gares du téléski
		Chair = true, -- alpha, lot 2 : gares du télésiège (mêmes emplacements que le téléski)
	},
	DecorStepCrans = 3,
} :: CustomizationConfig)

do
	assert(#Customization.Palette >= 1, "[Config.Customization] Palette vide")
	assert(
		#Customization.Palette <= Limits.SchemaMaxColor,
		"[Config.Customization] Palette plus grande que le format sauvegardé (Limits.SchemaMaxColor)"
	)
	local seen: { [string]: boolean } = {}
	for index, color in Customization.Palette do
		assert(not seen[color.id], `[Config.Customization] Couleur en double : {color.id}`)
		seen[color.id] = true
		assert(
			string.match(color.hex, "^%x%x%x%x%x%x$") ~= nil,
			`[Config.Customization] Couleur {index} : hex invalide`
		)
	end
	assert(Customization.ColorSlots == 3, "[Config.Customization] 3 emplacements (principal, secondaire, accent)")
	assert(
		Customization.DecorStepCrans >= 1 and Limits.RotationSteps % Customization.DecorStepCrans == 0,
		"[Config.Customization] DecorStepCrans doit diviser Limits.RotationSteps"
	)
	assert(Limits.FineRotationMax == 14, "[Config.Customization] Limits.FineRotationMax = 14 (crans de 15°)")
end

return Customization
