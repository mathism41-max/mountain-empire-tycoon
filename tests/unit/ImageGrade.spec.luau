--!strict
-- ImageGrade.spec : DEC-104 (filtres d'image) : « Actuel » par défaut et neutre, réglages plus sombres et plus contrastés, filtre posé par-dessus l'éclairage jour / nuit sans modifier l'original, brume filtrée bornée, choix par nom et en boucle. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DayLightingRules = require(ReplicatedStorage.Shared.Utilities.DayLightingRules)
local DistantViewRules = require(ReplicatedStorage.Shared.Utilities.DistantViewRules)
local ImageGrade = require(ReplicatedStorage.Shared.Config.ImageGrade)
local ImageGradeRules = require(ReplicatedStorage.Shared.Utilities.ImageGradeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("Config : 2 ou 3 réglages en plus d'« Actuel », défaut inchangé", function()
		local count = #ImageGrade.Presets
		True(count >= 3 and count <= 4, "Actuel + 2 ou 3 réglages")
		Equal(
			ImageGrade.Presets[ImageGrade.Default].Name,
			"Actuel",
			"le rendu actuel reste jusqu'au choix du créateur"
		)
		True(ImageGradeRules.IsNeutral(ImageGrade.Presets[ImageGrade.Default]), "Actuel ne change rien")
		local names: { [string]: boolean } = {}
		for index, preset in ImageGrade.Presets do
			True(names[preset.Name] == nil, `nom unique {preset.Name}`)
			names[preset.Name] = true
			if index ~= ImageGrade.Default then
				True(not ImageGradeRules.IsNeutral(preset), `{preset.Name} change le rendu`)
				True(preset.Exposure < 0, `{preset.Name} un peu plus sombre`)
				True(preset.Contrast > 0, `{preset.Name} plus contrasté`)
				True(preset.HazeScale < 1, `{preset.Name} moins de voile (plus net)`)
				True(preset.Contrast <= 0.3 and preset.Exposure >= -0.5, `{preset.Name} reste léger`)
			end
		end
		True(table.isfrozen(ImageGrade) and table.isfrozen(ImageGrade.Presets), "gelée")
	end)

	test("Index, FindByName, Next : bornés, en boucle", function()
		Equal(ImageGradeRules.Index(1), 1)
		Equal(ImageGradeRules.Index(0), ImageGrade.Default, "trop petit")
		Equal(ImageGradeRules.Index(99), ImageGrade.Default, "trop grand")
		Equal(ImageGradeRules.Index(1.5), ImageGrade.Default, "non entier")
		Equal(ImageGradeRules.Index(0 / 0), ImageGrade.Default, "NaN")
		Equal(ImageGradeRules.Index("2"), ImageGrade.Default, "texte")
		Equal(ImageGradeRules.FindByName("Actuel"), 1)
		Nil(ImageGradeRules.FindByName("Inconnu"))
		Nil(ImageGradeRules.FindByName(42))
		local count = #ImageGrade.Presets
		Equal(ImageGradeRules.Next(count), 1, "retour au premier")
		local index = 1
		for _ = 1, count do
			index = ImageGradeRules.Next(index)
		end
		Equal(index, 1, "un tour complet")
	end)

	test("Grade : Actuel rend l'éclairage d'origine, à toute heure", function()
		local neutral = ImageGradeRules.Preset(ImageGrade.Default)
		for hour = 0, 23 do
			local look = DayLightingRules.Sample(hour)
			Equal(ImageGradeRules.Grade(look, neutral), look, `heure {hour}`)
		end
	end)

	test("Grade : par-dessus le cycle, sans modifier l'original", function()
		for index, preset in ImageGrade.Presets do
			if index ~= ImageGrade.Default then
				for _, hour in { 3, 8, 13, 18.5, 21 } do
					local look = DayLightingRules.Sample(hour)
					local before = look.Exposure
					local graded = ImageGradeRules.Grade(look, preset)
					Near(look.Exposure, before, 1e-9, "original intact")
					Near(graded.Exposure, before + preset.Exposure, 1e-6, `{preset.Name} exposition à {hour} h`)
					Equal(graded.Sun, look.Sun, "soleil du cycle")
					Equal(graded.Tint, look.Tint, "teinte du cycle (soir orangé gardé)")
					Equal(graded.Ambient, look.Ambient)
					Equal(graded.Stars, look.Stars)
					True(graded.BloomIntensity >= 0 and graded.BloomThreshold >= 0, "Bloom valide")
					True(graded.SunRays >= 0 and graded.SunRays <= 1, "rayons bornés")
					local d0, d1 = look.FogDecay, graded.FogDecay
					True(d1.R <= d0.R + 1e-6 and d1.G <= d0.G + 1e-6 and d1.B <= d0.B + 1e-6, "Decay plus sombre")
				end
			end
		end
	end)

	test("GradeAtmosphere : brume bornée, Actuel inchangé", function()
		local profile = DistantViewRules.Profile(2)
		Equal(ImageGradeRules.GradeAtmosphere(profile, ImageGradeRules.Preset(ImageGrade.Default)), profile)
		for _, preset in ImageGrade.Presets do
			local graded = ImageGradeRules.GradeAtmosphere(profile, preset)
			True(graded.Density >= 0 and graded.Density <= 1, "Density 0..1")
			True(graded.Haze >= 0 and graded.Haze <= 10, "Haze 0..10")
			True(graded.Glare >= 0 and graded.Glare <= 10, "Glare 0..10")
			Equal(graded.Offset, profile.Offset, "Offset du profil")
		end
	end)

	test("Profondeur de champ : douce (cinématiques seulement)", function()
		local dof = ImageGrade.DepthOfField
		True(dof.FarIntensity > 0 and dof.FarIntensity <= 0.6, "flou lointain léger")
		True(dof.NearIntensity >= 0 and dof.NearIntensity <= 0.6)
		True(dof.FocusDistance > 0 and dof.InFocusRadius > 0)
	end)

	test("CinematicFocus : sujet net, plan large sans flou, fondu continu, bornes de l'API", function()
		local dof = ImageGrade.DepthOfField
		local close = ImageGradeRules.CinematicFocus(18)
		Near(close.focus, 18, 1e-6, "mise au point sur le sujet")
		True(close.radius >= dof.MinRadius, "zone nette minimale")
		Near(close.far, dof.FarIntensity, 1e-6, "plan serré : flou léger derrière")
		local wide = ImageGradeRules.CinematicFocus(500)
		Equal(wide.far, 0, "plan large : aucun flou lointain")
		Equal(wide.near, 0, "plan large : aucun flou proche")
		True(wide.focus <= 200 and wide.radius <= 50, "bornes de DepthOfFieldEffect")
		local edge = ImageGradeRules.CinematicFocus(dof.WideFrom)
		Equal(edge.far, 0, "à WideFrom : plus de flou")
		local before = ImageGradeRules.CinematicFocus(dof.WideFrom - dof.WideFade)
		Near(before.far, dof.FarIntensity, 1e-6, "flou entier avant le fondu")
		local mid = ImageGradeRules.CinematicFocus(dof.WideFrom - dof.WideFade / 2)
		True(mid.far > 0 and mid.far < dof.FarIntensity, "fondu entre les deux")
		for _, bad in { 0, -5, 0 / 0, math.huge, "x" :: any } do
			local none = ImageGradeRules.CinematicFocus(bad)
			Equal(none.far, 0, `distance invalide {tostring(bad)} : aucun flou`)
		end
	end)
end
