--!strict
-- Companions.spec : DEC-099 point 2 : compagnons derrière l'interrupteur Features.Companions (éteint par défaut), objet équipé -> modèle, choix de debug, allures avec hystérésis, vitesse de lecture, place derrière le joueur, suivi, détail par distance. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CompanionRules = require(ReplicatedStorage.Shared.Utilities.CompanionRules)
local Companions = require(ReplicatedStorage.Shared.Config.Companions)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("Interrupteur éteint par défaut", function()
		Equal(Features.Companions, false, "Features.Companions reste éteint (dérogation Studio seulement)")
	end)

	test("Config : chaque objet et chaque choix de debug mènent à un modèle", function()
		for item, key in Companions.Items do
			True(Companions.Models[key] ~= nil, `objet {item}`)
		end
		for _, key in Companions.DebugChoices do
			True(Companions.Models[key] ~= nil, `choix {key}`)
		end
		for key, spec in Companions.Models do
			True(spec.walkStuds > 0 and spec.runStuds > spec.walkStuds, `vitesses {key}`)
		end
		True(Companions.Models.Ptarmigan.flyer and Companions.Models.Owl.flyer, "oiseaux qui volent")
		True(not Companions.Models.Fox.flyer and not Companions.Models.SledDog.flyer, "à pied")
		Equal(Companions.Models.SledDog.folder, "Glisse")
		True(Companions.AnimateStuds < Companions.ShowStuds, "animé < montré")
	end)

	test("Published : objet équipé, choix de debug prioritaire, inconnus ignorés", function()
		Equal(CompanionRules.ModelForItem("PalFoxGold"), "Fox")
		Equal(CompanionRules.ModelForItem("PalMarmotBeanie"), "Marmot")
		Nil(CompanionRules.ModelForItem("Inconnu"))
		Nil(CompanionRules.ModelForItem(42))
		Equal(CompanionRules.Published("PalOwlSnowy", nil), "Owl")
		Equal(CompanionRules.Published("PalOwlSnowy", "SledDog"), "SledDog", "debug prioritaire")
		Equal(CompanionRules.Published("PalOwlSnowy", "Dragon"), "Owl", "choix inconnu ignoré")
		Nil(CompanionRules.Published(nil, nil))
	end)

	test("Gait : seuils et hystérésis", function()
		Equal(CompanionRules.Gait(0, false, nil), "Idle")
		Equal(CompanionRules.Gait(0 / 0, false, nil), "Idle", "NaN")
		Equal(CompanionRules.Gait(Companions.WalkFrom * 2, false, "Idle"), "Walk")
		Equal(CompanionRules.Gait(Companions.RunFrom * 1.3, false, "Walk"), "Run")
		-- Juste au-dessus du seuil de course : reste au pas si l'on marchait, reste en course si l'on courait.
		local edge = Companions.RunFrom * 1.05
		Equal(CompanionRules.Gait(edge, false, "Walk"), "Walk", "hystérésis montante")
		Equal(CompanionRules.Gait(edge, false, "Run"), "Run", "hystérésis descendante")
		Equal(CompanionRules.Gait(Companions.FlyFrom * 1.3, true, "Run"), "Fly", "oiseau rapide")
		Equal(CompanionRules.Gait(Companions.FlyFrom * 1.3, false, "Run"), "Run", "quadrupède rapide")
	end)

	test("PlaybackSpeed : bornée, 1 au repos et en vol", function()
		local fox = Companions.Models.Fox
		Near(CompanionRules.PlaybackSpeed("Walk", fox.walkStuds, fox), 1, 1e-6)
		Near(CompanionRules.PlaybackSpeed("Run", fox.runStuds * 10, fox), 2.5, 1e-6, "plafond")
		Near(CompanionRules.PlaybackSpeed("Walk", 0, fox), 0.5, 1e-6, "plancher")
		Equal(CompanionRules.PlaybackSpeed("Idle", 50, fox), 1)
		Equal(CompanionRules.PlaybackSpeed("Fly", 50, fox), 1)
	end)

	test("FollowPoint, Step, Detail", function()
		local owner = CFrame.lookAt(Vector3.new(10, 5, 10), Vector3.new(10, 5, 0)) -- regarde vers -Z
		local point = CompanionRules.FollowPoint(owner, 1)
		Near(point.Z, 10 + Companions.FollowOffset.Z, 1e-6, "derrière")
		Near(point.X, 10 + Companions.FollowOffset.X, 1e-6, "à droite")
		local other = CompanionRules.FollowPoint(owner, 2)
		Near(other.X, 10 - Companions.FollowOffset.X, 1e-6, "2e place à gauche")
		local start = Vector3.new(0, 0, 0)
		local near = CompanionRules.Step(start, Vector3.new(10, 0, 0), 0.1)
		True(near.X > 0 and near.X < 10, "rattrape en douceur")
		Equal(
			CompanionRules.Step(start, Vector3.new(Companions.TeleportStuds + 1, 0, 0), 0.1).X,
			Companions.TeleportStuds + 1
		)
		Equal(CompanionRules.Step(start, Vector3.new(10, 0, 0), -1), start, "dt négatif : immobile")
		Equal(CompanionRules.Detail(0), "Animate")
		Equal(CompanionRules.Detail(Companions.AnimateStuds + 1), "Still")
		Equal(CompanionRules.Detail(Companions.ShowStuds + 1), "Hidden")
		Equal(CompanionRules.Detail(0 / 0), "Hidden")
	end)

	-- DEC-147 (2026-12-11) : chien de Steve compagnon, Sit au repos, Joy à l'ouverture d'un cadeau.
	test("Chien de Steve : modèle, priorité debug > chien porté > objet équipé", function()
		local dog = Companions.Models.SteveDog
		True(dog ~= nil, "modèle SteveDog")
		Equal(dog.folder, "Companions")
		Equal(dog.model, "MET_Companion_SteveDog")
		Equal(dog.rarity, "Mythic", "DEC-147 : chien Mythique")
		Equal(Companions.LegacyDog.Mythic, "SteveDog")
		Equal(CompanionRules.ModelForLegacyDog("Mythic"), "SteveDog")
		Nil(CompanionRules.ModelForLegacyDog(""), "aucun chien porté")
		Nil(CompanionRules.ModelForLegacyDog("Divine"), "rareté sans chien")
		Nil(CompanionRules.ModelForLegacyDog(42), "type invalide")
		Equal(CompanionRules.Published("PalOwlSnowy", nil, "Mythic"), "SteveDog", "chien porté avant l'objet équipé")
		Equal(CompanionRules.Published("PalOwlSnowy", "Fox", "Mythic"), "Fox", "debug prioritaire")
		Equal(CompanionRules.Published("PalOwlSnowy", nil, ""), "Owl", "chien retiré : objet équipé")
		Equal(CompanionRules.Published(nil, nil, "Mythic"), "SteveDog")
		Nil(CompanionRules.Published(nil, nil, nil))
	end)

	test("RestPose : Sit après SitAfterSeconds d'arrêt, seulement avec la piste", function()
		local wait = Companions.SitAfterSeconds
		Equal(wait, 6, "6 s d'arrêt (commande du 2026-12-11)")
		Equal(CompanionRules.RestPose("Walk", 100, true), "Move")
		Equal(CompanionRules.RestPose("Idle", wait - 0.1, true), "Idle")
		Equal(CompanionRules.RestPose("Idle", wait, true), "Sit")
		Equal(CompanionRules.RestPose("Idle", wait + 10, false), "Idle", "sans piste Sit")
		Equal(CompanionRules.RestPose("Idle", 0 / 0, true), "Idle", "NaN")
	end)

	test("ShouldJoy : la série monte, jamais au chargement ni à la remise à zéro, délai entre deux", function()
		True(CompanionRules.ShouldJoy(3, 4, 100, nil), "cadeau ouvert")
		True(not CompanionRules.ShouldJoy(nil, 4, 100, nil), "premier chargement")
		True(not CompanionRules.ShouldJoy(4, 4, 100, nil), "inchangée")
		True(not CompanionRules.ShouldJoy(4, 0, 100, nil), "remise à zéro")
		True(not CompanionRules.ShouldJoy("3", 4, 100, nil), "type invalide")
		True(not CompanionRules.ShouldJoy(3, 4, 100, 100 - Companions.JoyCooldown / 2), "trop tôt")
		True(CompanionRules.ShouldJoy(3, 4, 100, 100 - Companions.JoyCooldown), "délai écoulé")
	end)
end
