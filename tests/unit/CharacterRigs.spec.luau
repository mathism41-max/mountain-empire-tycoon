--!strict
-- CharacterRigs.spec : personnages Roblox R15 (DEC-115 ; Config/CharacterRigs, Utilities/R15Rules) : réglage et repli, apparences variées et stables, bornes de la HumanoidDescription, aucun vêtement (DEC-100), clips et replis, budget d'animation (distance, plafond), vitesse de marche, clés de pool. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterRigs = require(Shared.Config.CharacterRigs)
local R15Rules = require(Shared.Utilities.R15Rules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

return function(test: TestKit.TestFn)
	test("CharacterRigs : réglage R15 par défaut, repli sur l'ancien système sans gabarit", function()
		True(CharacterRigs.VisitorRigs == "R15" or CharacterRigs.VisitorRigs == "Legacy", "valeur connue")
		Equal(R15Rules.Enabled("R15", 3), true)
		Equal(R15Rules.Enabled("R15", 0), false, "aucun gabarit : ancien système")
		Equal(R15Rules.Enabled("Legacy", 8), false)
		Equal(R15Rules.Enabled("R15", 0 / 0), false)
		Equal(R15Rules.Enabled(nil, 8), false)
	end)

	test("CharacterRigs : apparences dans les bornes de Roblox, sans vêtement", function()
		True(#CharacterRigs.Appearances >= 4, "assez d'apparences pour une foule variée")
		for index, look in CharacterRigs.Appearances do
			True(look.height >= 0.9 and look.height <= 1.05, `{index} : hauteur`)
			True(look.width >= 0.7 and look.width <= 1, `{index} : largeur`)
			True(look.bodyType >= 0 and look.bodyType <= 1, `{index} : type de corps`)
			True(look.proportion >= 0 and look.proportion <= 1, `{index} : proportion`)
			for _, id in { look.head, look.torso, look.leftArm, look.rightArm, look.leftLeg, look.rightLeg } do
				True(id >= 0 and id % 1 == 0, `{index} : identifiant de pièce entier`)
			end
			-- DEC-100 : aucun champ de vêtement dans une apparence.
			local fields = look :: any
			True(
				fields.shirt == nil and fields.pants3d == nil and fields.accessories == nil,
				`{index} : aucun vêtement`
			)
		end
		-- deux apparences voisines ne portent pas la même veste
		local jackets: { [string]: boolean } = {}
		for _, look in CharacterRigs.Appearances do
			jackets[look.jacket:ToHex()] = true
		end
		local distinct = 0
		for _ in jackets do
			distinct += 1
		end
		Equal(distinct, #CharacterRigs.Appearances, "une veste par apparence")
	end)

	test("CharacterRigs : apparence stable par visiteur, bien répartie", function()
		local count = #CharacterRigs.Appearances
		local seen: { [number]: number } = {}
		for id = 1, 800 do
			local a = R15Rules.AppearanceOf(id, count)
			True(a >= 1 and a <= count and a % 1 == 0, "dans 1..count")
			Equal(R15Rules.AppearanceOf(id, count), a, "stable")
			seen[a] = (seen[a] or 0) + 1
		end
		for a = 1, count do
			True((seen[a] or 0) >= 800 / count / 2, `apparence {a} assez tirée ({seen[a] or 0})`)
		end
		local same = 0
		for id = 1, 200 do
			if R15Rules.AppearanceOf(id, count) == R15Rules.AppearanceOf(id + 1, count) then
				same += 1
			end
		end
		True(same < 60, `voisins rarement identiques ({same} / 200)`)
		Equal(R15Rules.AppearanceOf(5, 0), 1, "aucune apparence : 1")
		Equal(R15Rules.AppearanceOf(0 / 0, 4) >= 1, true, "identifiant invalide")
	end)

	test("CharacterRigs : clés de pool R15", function()
		Equal(R15Rules.Key(3), "R15:3")
		Equal(R15Rules.ParseKey("R15:3"), 3)
		Equal(R15Rules.ParseKey("R15:0"), nil)
		Equal(R15Rules.ParseKey("R15:1.5"), nil)
		Equal(R15Rules.ParseKey("Characters/MET_NPC_Skier_A"), nil, "modèle P9 : pas une clé R15")
		Equal(R15Rules.ParseKey("Blocks"), nil)
		Equal(R15Rules.ParseKey(42), nil)
	end)

	test("CharacterRigs : clip selon ce que fait le visiteur", function()
		local base = { seated = false, onSkis = false, walking = false, gesture = nil, queued = false }
		local function with(patch: { [string]: any }): R15Rules.ClipState
			local state = table.clone(base) :: any
			for key, value in patch do
				state[key] = value
			end
			return state
		end
		Equal(R15Rules.Clip(with({})), "Idle")
		Equal(R15Rules.Clip(with({ walking = true })), "Walk")
		Equal(R15Rules.Clip(with({ onSkis = true, walking = true })), "Ski", "sur les skis : glisse")
		Equal(R15Rules.Clip(with({ seated = true, onSkis = true })), "Sit", "assis sur le télésiège")
		Equal(R15Rules.Clip(with({ queued = true })), "Queue")
		Equal(R15Rules.Clip(with({ queued = true, gesture = "Wave" })), "Wave")
		Equal(R15Rules.Clip(with({ queued = true, gesture = "Rub" })), "Queue", "geste sans clip propre")
	end)

	test("CharacterRigs : repli d'un clip absent (Blender pas encore livré)", function()
		Equal(R15Rules.Resolve("Walk", { Walk = true, Idle = true }), "Walk")
		Equal(R15Rules.Resolve("Ski", { Idle = true }), "Idle", "glisse : attente en attendant Blender")
		Equal(R15Rules.Resolve("Queue", { Idle = true, Walk = true }), "Idle")
		Equal(R15Rules.Resolve("Sit", { Idle = true }), "Idle")
		Equal(R15Rules.Resolve("Walk", {}), nil, "aucune animation : pose de repos")
		for clip in CharacterRigs.Clips :: { [string]: string } do
			True(table.find({ "Idle", "Walk", "Sit", "Ski", "Wave", "Queue" }, clip) ~= nil, `clip connu {clip}`)
		end
	end)

	test("CharacterRigs : animation seulement près de la caméra, plafond respecté", function()
		local near = CharacterRigs.AnimateStuds - 1
		Equal(R15Rules.Animated(near, 0), true)
		Equal(R15Rules.Animated(CharacterRigs.AnimateStuds + 1, 0), false, "au loin : figé")
		Equal(R15Rules.Animated(near, CharacterRigs.MaxAnimated), false, "plafond atteint")
		Equal(R15Rules.Animated(near, CharacterRigs.MaxAnimated - 1), true)
		Equal(R15Rules.Animated(0 / 0, 0), false)
		Equal(R15Rules.Animated(-1, 0), false)
		True(CharacterRigs.MaxAnimated >= 1 and CharacterRigs.MaxAnimated <= 15, "≤ figurants visibles (D3)")
	end)

	test("CharacterRigs : vitesse du clip de marche bornée", function()
		Near(R15Rules.WalkSpeed(CharacterRigs.WalkClipSpeed), 1, 1e-9)
		Equal(R15Rules.WalkSpeed(0.1), 0.5)
		Equal(R15Rules.WalkSpeed(1000), 1.6)
		Equal(R15Rules.WalkSpeed(0 / 0), 1)
	end)
end
