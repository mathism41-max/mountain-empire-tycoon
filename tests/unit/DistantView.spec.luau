--!strict
-- DistantView.spec : tests du rendu lointain côté client (Config/DistantView, Utilities/DistantViewRules : brume selon le préréglage et le niveau Roblox, bandes de relèvement du ruban ; tag du ruban posé par TrackModels). Propriétaire : lead-luau-developer.
-- docs/TechnicalArchitecture.md §8 nonies (rendu lointain). Les valeurs de brume elles-mêmes se calibrent en jeu ;
-- ici : ordre, bornes, correspondance avec SETTINGS_SPEC §2, règle du minimum, hystérésis.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DistantView = require(ReplicatedStorage.Shared.Config.DistantView)
local DistantViewRules = require(ReplicatedStorage.Shared.Utilities.DistantViewRules)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local TestKit = require(script.Parent.TestKit)
local TrackModels = require(ReplicatedStorage.Shared.Utilities.TrackModels)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, True = TestKit.Equal, TestKit.True

local E = SettingsRules.Enums
local D = E.Distance

local function withPreset(preset: number): SettingsRules.Settings
	local settings = SettingsRules.Defaults()
	settings.preset = preset
	return settings
end

return function(test: TestKit.TestFn)
	test("Config gelée : 4 profils de plus en plus clairs, valeurs dans les bornes", function()
		True(table.isfrozen(DistantView), "Config gelée")
		True(table.isfrozen(DistantView.Profiles), "profils gelés")
		Equal(#DistantView.Profiles, 4)
		local names = { "Short", "Medium", "Long", "Max" }
		for index, profile in DistantView.Profiles do
			Equal(profile.Name, names[index], `profil {index}`)
			True(profile.Density >= 0 and profile.Density <= 1, `{profile.Name} Density`)
			True(profile.Offset >= 0 and profile.Offset <= 1, `{profile.Name} Offset`)
			True(profile.Haze >= 0 and profile.Haze <= 10, `{profile.Name} Haze`)
			True(profile.Glare >= 0 and profile.Glare <= 10, `{profile.Name} Glare`)
			if index > 1 then
				local before = DistantView.Profiles[index - 1]
				True(profile.Density < before.Density, `{profile.Name} moins dense que {before.Name}`)
				True(profile.Offset < before.Offset, `{profile.Name} Offset plus bas que {before.Name}`)
				True(profile.Haze < before.Haze, `{profile.Name} moins de voile que {before.Name}`)
			end
		end
		Equal(DistantView.Profiles[D.Short + 1].Name, "Short", "indice = niveau + 1")
		Equal(DistantView.Profiles[D.Max + 1].Name, "Max")
	end)

	test("niveau Roblox -> niveau du moteur : correspondance de SETTINGS_SPEC §2, Automatique = Moyen", function()
		for quality = 1, 10 do
			local graphics = SettingsRules.PresetGraphics(
				DistantViewRules.SuggestedPreset(quality),
				SettingsRules.Defaults().graphics
			)
			True(graphics ~= nil, `préréglage conseillé au niveau {quality}`)
			Equal(DistantViewRules.EngineLevel(quality), (graphics :: any).distance, `niveau {quality}`)
		end
		Equal(DistantViewRules.EngineLevel(1), D.Short)
		Equal(DistantViewRules.EngineLevel(3), D.Short)
		Equal(DistantViewRules.EngineLevel(4), D.Medium)
		Equal(DistantViewRules.EngineLevel(7), D.Long)
		Equal(DistantViewRules.EngineLevel(10), D.Max)
		Equal(DistantView.AutomaticLevel, D.Medium, "Automatique : valeur prudente intermédiaire")
		Equal(DistantViewRules.EngineLevel(nil), D.Medium)
		Equal(DistantViewRules.EngineLevel(0), D.Medium, "0 = Automatique")
		Equal(DistantViewRules.EngineLevel(0 / 0), D.Medium, "NaN")
		Equal(DistantViewRules.EngineLevel(math.huge), D.Medium, "infini")
		Equal(DistantViewRules.EngineLevel(42), D.Max, "borné à 10")
		Equal(DistantViewRules.SuggestedPreset(nil), E.Preset.Medium)
	end)

	test("niveau des réglages : préréglage, proposé, Personnalisé, Mode performance", function()
		Equal(DistantViewRules.SettingsLevel(withPreset(E.Preset.Low), 10), D.Short, "Bas")
		Equal(DistantViewRules.SettingsLevel(withPreset(E.Preset.Medium), 10), D.Medium, "Moyen")
		Equal(DistantViewRules.SettingsLevel(withPreset(E.Preset.High), 10), D.Long, "Élevé")
		Equal(DistantViewRules.SettingsLevel(withPreset(E.Preset.Ultra), 10), D.Max, "Ultra")
		local proposed = SettingsRules.Defaults()
		Equal(proposed.preset, E.Preset.Proposed)
		Equal(DistantViewRules.SettingsLevel(proposed, 2), D.Short, "proposé, Roblox 2")
		Equal(DistantViewRules.SettingsLevel(proposed, 8), D.Long, "proposé, Roblox 8")
		Equal(DistantViewRules.SettingsLevel(proposed, nil), D.Medium, "proposé, Automatique")
		local custom = withPreset(E.Preset.Custom)
		custom.graphics.distance = D.Max
		Equal(DistantViewRules.SettingsLevel(custom, 10), D.Max, "Personnalisé : décor lointain du joueur")
		local perf = withPreset(E.Preset.Ultra)
		perf.perf = true
		Equal(DistantViewRules.SettingsLevel(perf, 10), D.Short, "Mode performance = Bas")
	end)

	test("brume appliquée = le plus bas des deux : jamais plus claire que ce que le moteur dessine", function()
		Equal(DistantViewRules.AtmosphereLevel(withPreset(E.Preset.Ultra), 2), D.Short, "Ultra, Roblox 2 -> Bas")
		Equal(DistantViewRules.AtmosphereLevel(withPreset(E.Preset.Ultra), nil), D.Medium, "Ultra, Automatique")
		Equal(DistantViewRules.AtmosphereLevel(withPreset(E.Preset.Ultra), 10), D.Max, "Ultra, Roblox 10")
		Equal(DistantViewRules.AtmosphereLevel(withPreset(E.Preset.Low), 10), D.Short, "Bas, Roblox 10")
		Equal(DistantViewRules.AtmosphereLevel(withPreset(E.Preset.High), 8), D.Long, "Élevé, Roblox 8")
		local custom = withPreset(E.Preset.Custom)
		custom.graphics.distance = D.Max
		Equal(DistantViewRules.AtmosphereLevel(custom, 7), D.Long, "Personnalisé Max, Roblox 7")
		local perf = withPreset(E.Preset.High)
		perf.perf = true
		Equal(DistantViewRules.AtmosphereLevel(perf, 10), D.Short, "Mode performance")
		Equal(DistantViewRules.AtmosphereLevel(SettingsRules.Defaults(), nil), D.Medium, "défauts, Automatique")
		Equal(DistantViewRules.Profile(DistantViewRules.AtmosphereLevel(SettingsRules.Defaults(), 1)).Name, "Short")
	end)

	test("profil borné : niveau hors bornes ou NaN", function()
		Equal(DistantViewRules.Profile(-1).Name, "Short")
		Equal(DistantViewRules.Profile(9).Name, "Max")
		Equal(DistantViewRules.Profile(0 / 0).Name, "Short")
		Equal(DistantViewRules.Profile(D.Long).Name, "Long")
	end)

	test("ruban : bandes de distance, hystérésis à la descente, entrées absurdes", function()
		local bands = DistantView.RibbonBands
		Equal(bands[1].FromDistance, 0, "première bande à 0 stud")
		Equal(bands[1].Lift, 0, "aucun relèvement près de la caméra")
		for index = 2, #bands do
			True(bands[index].FromDistance > bands[index - 1].FromDistance, `bande {index} plus loin`)
			True(bands[index].Lift > bands[index - 1].Lift, `bande {index} plus relevée`)
		end
		True(bands[2].FromDistance >= 200, "rien ne bouge dans les 200 premiers studs (visée, construction)")
		True(bands[#bands].Lift <= 4, "relèvement borné")
		True(DistantView.RibbonHysteresis < bands[2].FromDistance - bands[1].FromDistance, "hystérésis < écart")
		Equal(DistantViewRules.RibbonBand(0), 1)
		Equal(DistantViewRules.RibbonBand(249), 1)
		Equal(DistantViewRules.RibbonBand(250), 2)
		Equal(DistantViewRules.RibbonBand(600), 3)
		Equal(DistantViewRules.RibbonBand(5000), 4)
		Equal(DistantViewRules.RibbonBand(530, 3), 3, "reste relevé dans la marge")
		Equal(DistantViewRules.RibbonBand(510, 3), 2, "redescend sous la marge")
		Equal(DistantViewRules.RibbonBand(600, 4), 3, "loin sous la marge")
		Equal(DistantViewRules.RibbonBand(900, 2), 4, "monte sans attendre")
		Equal(DistantViewRules.RibbonBand(100, 9), 1, "bande courante inconnue ignorée")
		Equal(DistantViewRules.RibbonBand(0 / 0, 3), 1, "NaN")
		Equal(DistantViewRules.RibbonBand(-5), 1, "négatif")
		Equal(DistantViewRules.RibbonLift(1), 0)
		Equal(DistantViewRules.RibbonLift(4), bands[4].Lift)
		Equal(DistantViewRules.RibbonLift(99), 0, "bande inconnue : aucun relèvement")
	end)

	test("TrackModels.CreateSlope : bandes et bourrelets tagués, rien d'autre", function()
		local points = { Vector2.new(0, 0), Vector2.new(0, 300) }
		local samples: { Vector2 } = {}
		local heights: { number } = {}
		for k = 0, 10 do
			table.insert(samples, Vector2.new(0, 30 * k))
			table.insert(heights, 100 - 3 * k)
		end
		local model = TrackModels.CreateSlope(CFrame.identity, {
			samples = samples,
			heights = heights,
			points = points,
			pointHeights = { 100, 70 },
			difficulty = "Blue",
			width = World.SlopeMinWidth,
		})
		local strips, berms, others = 0, 0, 0
		for _, descendant in model:GetDescendants() do
			if CollectionService:HasTag(descendant, DistantView.RibbonTag) then
				if descendant.Name:sub(1, 6) == "Strip_" then
					strips += 1
				elseif descendant.Name == "Berm" then
					berms += 1
				else
					others += 1
				end
			end
		end
		True(strips >= 1, "bandes taguées")
		Equal(berms, 2 * strips, "deux bourrelets par bande")
		Equal(others, 0, "jalons, portiques, panneaux non tagués")
		model:Destroy()
	end)
end
