--!strict
-- Customize.spec : tests de la construction plus fine (palette de 3 couleurs par objet, refus hors palette, +10 beauté une fois par lieu personnalisé, aperçu de beauté de pose, rotation au cran et continue au degré, sauvegarde des couleurs et du degré). Propriétaire : lead-luau-developer.
-- Critères GDD v1.3 §10.8 : n° 10 (rotation continue au degré enregistrée, couleurs sauvegardées), 13 (sauvegarde
-- v6 : couleurs, degré, garage, neige relus à l'identique), 15 (couleur hors palette refusée, degré hors bornes
-- refusé). Règles pures (CustomizeRules, BeautyRules, ConstructionRules, StationCodec).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeautyRules = require(ReplicatedStorage.Shared.Utilities.BeautyRules)
local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local Customization = require(ReplicatedStorage.Shared.Config.Customization)
local CustomizeRules = require(ReplicatedStorage.Shared.Utilities.CustomizeRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local ZONE: BuildGeometry.Zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }

local function context(overrides: { [string]: any }?): ConstructionRules.PlacementContext
	local ctx: { [string]: any } = { zones = { ZONE }, buildings = {}, stationOpen = true, balance = 18_000 }
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

return function(test: TestKit.TestFn)
	-- ===== Palette =====

	test("palette : 8 couleurs du kit, 3 emplacements, décor tourné de 45° (B6)", function()
		Equal(#Customization.Palette, 8)
		Equal(CustomizeRules.PaletteSize, 8)
		Equal(Customization.Palette[1].id, "WoodDark", "ordre sauvegardé : ne jamais réordonner")
		Equal(Customization.Palette[8].id, "GlacierBlue")
		Equal(CustomizeRules.Slots, 3)
		Equal(Limits.ColorSlots, 3)
		Equal(Customization.DecorStepCrans, 3, "45° = 3 crans de 15°")
		Nil((Customization :: any).FineStepDegrees, "plus de rotation fine (CONSTRUCTION_ENCADREE §4.5)")
		Equal(Economy.Beauty.CustomColorPoints, 10)
		True(#Customization.Palette <= Limits.SchemaMaxColor, "palette dans le format sauvegardé")
	end)

	test("DEC-166 : couleurs des bâtiments désactivées (drapeau Features.BuildingColors)", function()
		Equal(Features.BuildingColors, false, "DEC-166 : choix des couleurs désactivé pour la sortie")
		Equal(CustomizeRules.ColorsEnabled(), false, "R3 / C ne fait rien (UiController.Customize)")
		Equal(CustomizeRules.ColorsOffered("TBar"), false, "bouton tactile « Couleurs » caché (HudController)")
		Equal(CustomizeRules.ColorsOffered("Lift"), false)
		-- Drapeau allumé : l'ancien comportement revient (objet recolorable seulement, "Lift" lu comme "TBar").
		True(CustomizeRules.ColorsEnabled(true))
		Equal(CustomizeRules.ColorsOffered("TBar", true), true)
		Equal(CustomizeRules.ColorsOffered("Lift", true), true, "téléski visé lu comme TBar")
		Equal(CustomizeRules.ColorsOffered("Cafe", true), true)
		Equal(CustomizeRules.ColorsOffered("NotAKind", true), false)
		Equal(CustomizeRules.ColorsOffered("TBar", false), false)
		Equal(CustomizeRules.ColorsOffered(nil, true), false)
	end)

	test("critère 15 : couleur hors palette refusée (BuildPaint), 0 = couleur d'origine acceptée", function()
		True(CustomizeRules.IsValidColors(0, 0, 0))
		True(CustomizeRules.IsValidColors(1, 8, 4))
		local bad: { { any } } = {
			{ 9, 0, 0 },
			{ 0, -1, 0 },
			{ 0, 0, 1.5 },
			{ 0 / 0, 0, 0 },
			{ math.huge, 0, 0 },
			{ "1", 0, 0 },
			{ 0, 0, nil },
			{ Limits.SchemaMaxColor, 0, 0 },
		}
		for index, args in bad do
			Equal(CustomizeRules.IsValidColors(args[1], args[2], args[3]), false, `cas {index}`)
		end
		local remote = Network.Remotes.BuildPaint
		assert(remote, "Remote BuildPaint")
		Equal(remote.direction, "ToServer")
		True(remote.rateLimit ~= nil, "débit limité")
	end)

	test("objets recolorables : location, café, banc, lampadaire, garage, téléski ; pas les sapins", function()
		for _, kind in { "Rental", "Cafe", "Bench", "Lamp", "Groomer", "TBar" } do
			True(CustomizeRules.CanRecolor(kind), kind)
		end
		for _, kind in { "Tree", "FirSmall", "WelcomeArch", "Slope", "", 42 } :: { any } do
			Equal(CustomizeRules.CanRecolor(kind), false, tostring(kind))
		end
	end)

	test("touche personnelle : au moins une couleur de la palette ; valeur relue hors palette ignorée", function()
		Equal(CustomizeRules.IsCustomized(nil), false)
		Equal(CustomizeRules.IsCustomized({ 0, 0, 0 }), false)
		True(CustomizeRules.IsCustomized({ 0, 0, 3 }))
		Equal(CustomizeRules.IsCustomized({ Limits.SchemaMaxColor, 0, 0 }), false, "hors palette = couleur d'origine")
		Nil(CustomizeRules.ColorOf(0))
		Nil(CustomizeRules.ColorOf(9))
		local red = CustomizeRules.ColorOf(3)
		assert(red, "rouge signal")
		Equal(red:ToHex():upper(), "C8282E")
		local original = Color3.new(0.5, 0.5, 0.5)
		Equal(CustomizeRules.DisplayColor({ 0, 3, 0 }, 1, original), original)
		Equal(CustomizeRules.DisplayColor({ 0, 3, 0 }, 2, original), red)
		Equal(CustomizeRules.DisplayColor(nil, 2, original), original)
	end)

	test("attribut Colors « c1,c2,c3 » : écriture et lecture méfiante", function()
		Equal(CustomizeRules.ColorsText({ 1, 0, 8 }), "1,0,8")
		Equal(CustomizeRules.ColorsText(nil), "0,0,0")
		local parsed = CustomizeRules.ParseColors("1,0,8")
		Equal(parsed[1], 1)
		Equal(parsed[2], 0)
		Equal(parsed[3], 8)
		for _, garbage in { "x,y,z", "1.5,2,3", "-1,2,3", 42, string.rep("1,", 40) } :: { any } do
			local values = CustomizeRules.ParseColors(garbage)
			Equal(#values, 3, tostring(garbage))
			True(CustomizeRules.IsValidColors(values[1], values[2], math.min(values[3], 8)), tostring(garbage))
		end
		True(CustomizeRules.Equal({ 1, 2, 3 }, { 1, 2, 3 }))
		Equal(CustomizeRules.Equal({ 1, 2, 3 }, { 1, 2, 0 }), false)
		True(CustomizeRules.Equal(nil, { 0, 0, 0 }))
		Equal(CustomizeRules.SlotOfName("Roof_Primary"), 1)
		Equal(CustomizeRules.SlotOfName("Door_Secondary"), 2)
		Equal(CustomizeRules.SlotOfName("Trim_Accent"), 3)
		Nil(CustomizeRules.SlotOfName("_Primary"))
		Nil(CustomizeRules.SlotOfName("Wall"))
	end)

	test(
		"entrées phase 3 : Customize (Build, R3 / C), ToggleStationPanel (Explore, croix haut / N), sans doublon",
		function()
			local found: { [string]: string } = {}
			for _, context in InputActions.Contexts do
				-- Aucune touche liée deux fois dans un même contexte (un appui = une seule action).
				local seen: { [string]: string } = {}
				for _, action in context.actions do
					found[action.name] = context.name
					for _, binding in action.bindings do
						for _, field in { "key", "up", "down", "left", "right" } do
							local key = (binding :: any)[field]
							if key ~= nil then
								local id = `{binding.device}:{key}`
								Nil(seen[id], `{context.name} : {id} lié à {seen[id]} et {action.name}`)
								seen[id] = action.name
							end
						end
					end
				end
			end
			Equal(found.Customize, "Build")
			Equal(found.ToggleStationPanel, "Explore")
			local function keys(name: string): { [string]: boolean }
				local result: { [string]: boolean } = {}
				for _, context in InputActions.Contexts do
					for _, action in context.actions do
						if action.name == name then
							for _, binding in action.bindings do
								result[`{binding.device}:{binding.key}`] = true
							end
						end
					end
				end
				return result
			end
			local customize, panel = keys("Customize"), keys("ToggleStationPanel")
			True(customize["Gamepad:ButtonR3"] and customize["KeyboardMouse:C"], "R3 / C")
			True(panel["Gamepad:DPadUp"] and panel["KeyboardMouse:N"], "croix haut / N")
			-- Touches à éviter (position différente en AZERTY) : A, Q, Z, W, M ; Tab est pris par Roblox.
			for _, avoided in { "A", "Q", "Z", "W", "M", "Tab" } do
				Nil(customize[`KeyboardMouse:{avoided}`])
				Nil(panel[`KeyboardMouse:{avoided}`])
			end
		end
	)

	test(
		"entrées de l'histoire : ToggleJournal (Explore, croix gauche / J), HeritageAction (contexte Heritage)",
		function()
			local contextOf: { [string]: InputActions.ContextSpec } = {}
			local actionContext: { [string]: string } = {}
			local bindings: { [string]: { [string]: boolean } } = {}
			for _, context in InputActions.Contexts do
				contextOf[context.name] = context
				for _, action in context.actions do
					actionContext[action.name] = context.name
					local set: { [string]: boolean } = {}
					for _, binding in action.bindings do
						set[`{binding.device}:{binding.key}`] = true
					end
					bindings[action.name] = set
				end
			end
			Equal(actionContext.ToggleJournal, "Explore")
			Equal(actionContext.HeritageAction, "Heritage")
			True(
				bindings.ToggleJournal["Gamepad:DPadLeft"] and bindings.ToggleJournal["KeyboardMouse:J"],
				"croix gauche / J"
			)
			True(
				bindings.HeritageAction["Gamepad:ButtonX"] and bindings.HeritageAction["KeyboardMouse:E"],
				"Carré / E"
			)
			local heritage = contextOf.Heritage
			assert(heritage, "contexte Heritage attendu")
			Equal(heritage.priority, 1500)
			Equal(heritage.sink, true, "Carré / E ne lancent pas aussi GroomerStart")
			Equal(heritage.enabledAtStart, false, "actif seulement près d'un vestige")
			Equal(heritage.studioOnly, false)
			True(heritage.priority > contextOf.Explore.priority and heritage.priority < contextOf.Build.priority)
			-- Le Sink couvre exactement les touches de GroomerStart (même action en exploration).
			for key in bindings.GroomerStart do
				True(bindings.HeritageAction[key], `GroomerStart {key} non retenu par le contexte Heritage`)
			end
			-- 2026-12-10 (test PS5) : Carré ne fait plus sortir la dameuse (départ par « Ma station » > Tableau).
			Nil(bindings.GroomerStart["Gamepad:ButtonX"], "Carré ne lance plus la dameuse")
			-- La croix gauche est SelectPrev en construction (contexte Build prioritaire) : journal en exploration seulement.
			True(bindings.SelectPrev["Gamepad:DPadLeft"])
			for _, avoided in { "A", "Q", "Z", "W", "M", "Tab" } do
				Nil(bindings.ToggleJournal[`KeyboardMouse:{avoided}`])
			end
		end
	)

	-- ===== Beauté : +10 une fois par lieu =====

	test("+10 beauté au lieu dont le bâtiment a au moins une couleur changée, une seule fois par lieu", function()
		local plain = BeautyRules.PlaceBeauty({ "Bench" }, false)
		Equal(BeautyRules.PlaceBeauty({ "Bench" }, true), plain + 10)
		local anchors: { BeautyRules.PlaceAnchor } = {
			{ place = "Rental", position = Vector2.new(0, -60), customized = true },
			{ place = "Rental", position = Vector2.new(4, -60), customized = true }, -- même lieu : une seule fois
			{ place = "Cafe", position = Vector2.new(120, -60), customized = false },
		}
		local result = BeautyRules.Compute({}, anchors)
		Equal(result.places.Rental, 10)
		Equal(result.places.Cafe, 0, "l'autre lieu n'en profite pas")
		Equal(result.places.Base, 0, "lieu absent")
		-- Couleurs relues des objets posés (Gather) : location recolorée, café d'origine, gare aval recolorée.
		local decorations, gathered = BeautyRules.Gather({
			{ kind = "Rental", x = 0, z = -60, colors = { 0, 2, 0 } },
			{ kind = "Cafe", x = 120, z = -60, colors = { 0, 0, 0 } },
			{ kind = "Bench", x = 10, z = -60 },
			{ kind = "Groomer", x = -100, z = -60, colors = { 1, 1, 1 } },
		}, { position = Vector2.new(0, 100), colors = { 3, 0, 0 } })
		Equal(#decorations, 1, "le garage n'est ni un lieu ni une décoration")
		Equal(#gathered, 3)
		local computed = BeautyRules.Compute(decorations, gathered)
		Equal(computed.places.Base, 10, "gare aval recolorée")
		Equal(computed.places.Rental, BeautyRules.PlaceBeauty({ "Bench" }, true))
		Equal(computed.places.Cafe, 0)
	end)

	test("aperçu de pose : « +N Beauté (lieu) » près d'un lieu, « Hors des lieux : 0 » ailleurs", function()
		local placed = { { kind = "Rental", x = 0, z = -60, colors = { 0, 0, 0 } } }
		local radius = BeautyRules.RadiusStuds()
		local applies, place, gain = BeautyRules.PlacementPreview(placed, nil, "Bench", 10, -60)
		True(applies)
		Equal(place, "Rental")
		Equal(gain, BeautyRules.PlaceBeauty({ "Bench" }, false))
		True(gain > 0)
		local farApplies, farPlace, farGain = BeautyRules.PlacementPreview(placed, nil, "Bench", radius + 50, -60)
		True(farApplies)
		Nil(farPlace, "hors des lieux")
		Equal(farGain, 0)
		local notDecor, nilPlace, zero = BeautyRules.PlacementPreview(placed, nil, "Cafe", 10, -60)
		Equal(notDecor, false, "un café n'est pas une décoration")
		Nil(nilPlace)
		Equal(zero, 0)
		local groomerApplies = BeautyRules.PlacementPreview(placed, nil, "Groomer", 10, -60)
		Equal(groomerApplies, false)
	end)

	-- ===== Rotation =====

	test("B6 : L1 / R1 = 45° pour un décor, cran hors grille ramené au cran de 45° voisin", function()
		Equal(CustomizeRules.DecorRotate(0, 1), 3)
		Equal(CustomizeRules.DecorRotate(0, -1), 21)
		Equal(CustomizeRules.DecorRotate(21, 1), 0)
		Equal(CustomizeRules.DecorRotate(4, 1), 6, "cran 4 (60°) -> 90°")
		Equal(CustomizeRules.DecorRotate(4, -1), 3, "cran 4 (60°) -> 45°")
		Equal(CustomizeRules.DecorRotate(3, -1), 0)
		Equal(CustomizeRules.DecorRotate(0 / 0, 1), 3, "NaN = cran 0")
		for rot = 0, Limits.RotationSteps - 1 do
			Equal(CustomizeRules.IsDecorRot(rot), rot % 3 == 0, `cran {rot}`)
			True(CustomizeRules.IsDecorRot(CustomizeRules.DecorRotate(rot, 1)), `après R1 depuis {rot}`)
			True(CustomizeRules.IsDecorRot(CustomizeRules.DecorRotate(rot, -1)), `après L1 depuis {rot}`)
		end
		for _, bad in { -3, 24, 1.5, 0 / 0, "3" } :: { any } do
			Equal(CustomizeRules.IsDecorRot(bad), false, tostring(bad))
		end
	end)

	test("orientation au degré (objets d'avant B6) : décomposition et cran fractionnaire inchangés", function()
		-- Toute orientation entière est atteignable et se décompose en (cran, degrés ajoutés).
		for degrees = 0, 359 do
			local rot, fine = CustomizeRules.Split(degrees)
			True(rot >= 0 and rot <= 23 and fine >= 0 and fine <= Limits.FineRotationMax, `{degrees}°`)
			Equal(CustomizeRules.Degrees(rot, fine), degrees)
			Near(BuildGeometry.YawOf(CustomizeRules.Turn(rot, fine)), math.rad(degrees), 1e-9, `{degrees}° en radians`)
		end
		Equal(CustomizeRules.Degrees(3, nil), 45, "fineRot absent = 0")
	end)

	test("critère 15 : degré ajouté hors bornes refusé à la pose (Invalid), 0..14 accepté", function()
		for _, bad in { 15, -1, 1.5, 0 / 0, "3" } :: { any } do
			True(not CustomizeRules.IsFineRot(bad), tostring(bad))
			local ok, refusal = ConstructionRules.CheckPlacement(context(), "Rental", 0, -60, 0, bad)
			Equal(ok, false, tostring(bad))
			Equal(refusal, "Invalid", tostring(bad))
		end
		True(CustomizeRules.IsFineRot(nil), "intention d'avant la tranche B")
		for _, fine in { 0, 7, 14 } do
			local ok, refusal = ConstructionRules.CheckPlacement(context(), "Rental", 0, -60, 3, fine)
			True(ok, `fineRot {fine} : {tostring(refusal)}`)
		end
	end)

	test("orientation au degré prise en compte pour le chevauchement (emprise tournée de 14°)", function()
		local spec = ConstructionRules.GetSpec("Bench")
		assert(spec, "banc")
		Equal(spec.footprint, Vector2.new(6, 3), "géométrie du test (banc 6 x 3)")
		-- Deux bancs à 0,2 stud l'un de l'autre : libres à 0°, l'emprise du second tournée de 14° (cran 0 + 14°)
		-- touche le premier (3 cos 14° + 1,5 sin 14° ≈ 3,27 > 3,2).
		local first = { id = 1, kind = "Bench", x = 0, z = -60, rot = 0 }
		local straight, straightRefusal =
			ConstructionRules.CheckPlacement(context({ buildings = { first } }), "Bench", 6.2, -60, 0, 0)
		True(straight, `bancs alignés côte à côte : {tostring(straightRefusal)}`)
		local turned, refusal =
			ConstructionRules.CheckPlacement(context({ buildings = { first } }), "Bench", 6.2, -60, 0, 14)
		Equal(turned, false, "14° : l'emprise tournée chevauche")
		Equal(refusal, "Overlap")
		Equal(ConstructionRules.FindOverlap({ first }, "Bench", Vector2.new(6.2, -60), CustomizeRules.Turn(0, 14)), 1)
	end)

	-- ===== Critère 13 : sauvegarde =====

	test("critère 13 : couleurs, degré, garage, couleurs du téléski et neige relus à l'identique", function()
		local station: Station.StationData = {
			nextId = 5,
			buildings = {
				{
					id = 1,
					kind = "Groomer",
					x = -100,
					z = -60,
					rot = 5,
					level = 1,
					paid = 12_000,
					gifted = false,
					colors = { 3, 6, 8 },
					fineRot = 9,
				},
				{
					id = 2,
					kind = "Bench",
					x = 10,
					z = -60,
					rot = 23,
					level = 1,
					paid = 500,
					gifted = false,
					colors = { 0, 0, 1 },
					fineRot = 14,
				},
			},
			slopes = {
				{
					id = 3,
					width = 16,
					paid = 6_500,
					points = { Vector2.new(0, 0), Vector2.new(20, -100), Vector2.new(40, -200) },
					snow = { 100, 99.5, 37.5, 0.5, 60 },
				},
			},
			lifts = {
				{
					id = 4,
					kind = "TBar",
					bottom = Vector2.new(40, -200),
					top = Vector2.new(0, 0),
					level = 1,
					paid = 25_000,
					colors = { 8, 0, 2 },
				},
			},
		}
		local encoded, dropped = StationCodec.Encode(station)
		Equal(dropped, 0)
		local decoded, decodeDropped = StationCodec.Decode(encoded)
		Equal(decodeDropped, 0)
		Equal(#decoded.buildings, 2)
		local garage = decoded.buildings[1]
		Equal(garage.kind, "Groomer")
		Equal(garage.paid, 12_000, "remboursement intact")
		Equal(garage.rot, 5)
		Equal(garage.fineRot, 9)
		Equal(CustomizeRules.Degrees(garage.rot, garage.fineRot), 84)
		True(CustomizeRules.Equal(garage.colors, { 3, 6, 8 }))
		local bench = decoded.buildings[2]
		Equal(CustomizeRules.Degrees(bench.rot, bench.fineRot), 359)
		True(CustomizeRules.Equal(bench.colors, { 0, 0, 1 }))
		True(CustomizeRules.Equal(decoded.lifts[1].colors, { 8, 0, 2 }))
		local snow = decoded.slopes[1].snow :: { number }
		Equal(#snow, 5)
		for index, value in { 100, 99.5, 37.5, 0.5, 60 } do
			True(math.abs(snow[index] - value) <= 1, `tronçon {index} à 1 point près`)
			Equal(snow[index], value, `tronçon {index} exact (demi-points)`)
		end
	end)
end
