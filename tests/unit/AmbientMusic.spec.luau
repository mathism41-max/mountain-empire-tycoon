--!strict
-- AmbientMusic.spec : choix de la musique d'ambiance (Utilities/AmbientMusicRules, Config/AmbientMusic). Règles pures. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AmbientMusic = require(Shared.Config.AmbientMusic)
local AmbientMusicRules = require(Shared.Utilities.AmbientMusicRules)
local Evenings = require(Shared.Config.Evenings)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil
local Pick, Fade = AmbientMusicRules.Pick, AmbientMusicRules.Fade

return function(test: TestKit.TestFn)
	test("Ambiance : le soir passe avant le jour et la nuit", function()
		local all = { Day = true, Night = true, Orange = true, Purple = true }
		Equal(Pick("", "Day", all), "Day")
		Equal(Pick("", "Night", all), "Night")
		Equal(Pick("Orange", "Day", all), "Orange")
		Equal(Pick("Orange", "Night", all), "Orange")
		Equal(Pick("Purple", "Night", all), "Purple")
		Equal(Pick(nil, nil, all), "Day", "attributs absents")
	end)

	test("Ambiance : un soir sans piste garde la musique du moment", function()
		Equal(Pick("Orange", "Day", { Purple = true } :: any), "Day")
		Equal(Pick("Purple", "Night", {} :: any), "Night")
	end)

	test("Ambiance : fondu du soir comme la lumière, fondu habituel sinon", function()
		Equal(AmbientMusic.EveningFade, Evenings.Light.FadeSeconds)
		Equal(Fade("Day", "Orange"), AmbientMusic.EveningFade)
		Equal(Fade("Purple", "Night"), AmbientMusic.EveningFade)
		Nil(Fade("Day", "Night"))
		Nil(Fade("Start", "Day"))
	end)

	test("Ambiance : chaque musique envoyée a son propre fichier", function()
		local seen: { [string]: boolean } = {}
		for _, id in AmbientMusic.Ids :: any do
			if id ~= "" then
				True(string.match(id, "^rbxassetid://%d+$") ~= nil, id)
				True(not seen[id], "même fichier deux fois")
				seen[id] = true
			end
		end
	end)
end
