--!strict
-- Equip.spec : barre d'objets équipables (demande du créateur du 2026-12-09 : « déséquiper le ski », skis dans
-- l'inventaire du bas) : Config/Equipment, Utilities/EquipRules (places, choix, touches, choix automatique au gain,
-- visibilité, aide), règle de décision SkiRules.NextMode (choix du joueur vs automatique), contexte Equip de
-- Config/InputActions. Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. EquipController, UI/EquipBar et l'effet en jeu (marche sur la neige, WalkSpeed posée
-- par le serveur, son, bouffée de neige) se vérifient en Play. Écrite le 2026-12-09, NON exécutée à la livraison.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local EquipRules = require(Shared.Utilities.EquipRules)
local Equipment = require(Shared.Config.Equipment)
local InputActions = require(Shared.Config.InputActions)
local Movement = require(Shared.Config.Movement)
local SkiRules = require(Shared.Utilities.SkiRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local SKIS = Movement.Skis

local function modeInput(overrides: { [string]: any }): SkiRules.ModeInput
	local input: { [string]: any } = {
		owned = true,
		onFoot = true,
		held = false,
		snowSeconds = SKIS.SnowEnterSeconds + 1,
		offSnowSeconds = 0,
		grade = 0,
		moving = true,
		speed = 0,
	}
	for key, value in overrides do
		input[key] = value
	end
	return input :: any
end

local function ownsSet(set: { [string]: boolean }): (Equipment.ItemSpec) -> boolean
	return function(spec: Equipment.ItemSpec): boolean
		return spec.ownedAttribute == nil or set[spec.id] == true
	end
end

return function(test: TestKit.TestFn)
	-- ===== Règle de décision : choix du joueur vs automatique =====

	test("NextMode : mains libres choisies = à pied même sur la neige (le choix du joueur prime)", function()
		Equal(SkiRules.NextMode("Foot", modeInput({ wanted = false })), "Foot", "sur la neige, mains libres")
		Equal(SkiRules.NextMode("Skis", modeInput({ wanted = false })), "Foot", "déchaussé en pleine glisse")
		Equal(SkiRules.NextMode("Carry", modeInput({ wanted = false })), "Foot", "à l'épaule -> à pied")
		local steep = -(SKIS.CarryGradeOn + 0.05)
		Equal(SkiRules.NextMode("Foot", modeInput({ wanted = false, grade = steep })), "Foot", "montée raide")
		Equal(
			SkiRules.NextMode("Foot", modeInput({ wanted = false, snowSeconds = 1e6 })),
			"Foot",
			"jamais de chaussage automatique tant que les mains libres sont choisies"
		)
	end)

	test("NextMode : skis choisis (ou choix absent) = l'automatique décide, comme avant", function()
		for pass = 1, 2 do
			local choice: boolean? = if pass == 1 then true else nil -- skis choisis, puis choix absent
			Equal(SkiRules.NextMode("Foot", modeInput({ wanted = choice })), "Skis", "neige -> skis")
			Equal(
				SkiRules.NextMode("Foot", modeInput({ wanted = choice, snowSeconds = SKIS.SnowEnterSeconds / 2 })),
				"Foot",
				"trop tôt"
			)
			Equal(
				SkiRules.NextMode("Skis", modeInput({ wanted = choice, snowSeconds = 0, offSnowSeconds = 10 })),
				"Foot",
				"hors neige -> à pied"
			)
			local steep = -(SKIS.CarryGradeOn + 0.05)
			Equal(
				SkiRules.NextMode("Skis", modeInput({ wanted = choice, grade = steep, speed = 2 })),
				"Carry",
				"montée raide et lente -> épaule"
			)
		end
		-- Le choix ne contourne ni la possession, ni le contexte, ni l'invite du don.
		Equal(SkiRules.NextMode("Foot", modeInput({ wanted = true, owned = false })), "Foot", "sans skis")
		Equal(SkiRules.NextMode("Skis", modeInput({ wanted = true, onFoot = false })), "Foot", "menu, dameuse")
		Equal(SkiRules.NextMode("Foot", modeInput({ wanted = true, held = true })), "Foot", "skis plantés")
	end)

	test("NextMode : rechausser après les mains libres reprend aussitôt sur la neige", function()
		local mode = SkiRules.NextMode("Skis", modeInput({ wanted = false }))
		Equal(mode, "Foot")
		-- snowSeconds a continué de monter pendant la marche : les skis reviennent sans attendre.
		Equal(SkiRules.NextMode(mode, modeInput({ wanted = true })), "Skis")
	end)

	test('SkisWear : "Foot" est une intention valide partout (le serveur ne la voit pas comme une triche)', function()
		True(SkiRules.IsValidWearRequest("Foot"), "Foot accepté")
		True(SkiRules.IsValidWearRequest("Skis") and SkiRules.IsValidWearRequest("Carry"))
		True(not SkiRules.IsValidWearRequest("Fly") and not SkiRules.IsValidWearRequest(3), "schéma fermé")
	end)

	-- ===== Config/Equipment =====

	test(
		"Equipment : mains libres en place 1, identifiants uniques, skis liés à SkisOwned et choisis au gain",
		function()
			Equal(Equipment.Default, "Hand")
			Equal(Equipment.Items[1].id, "Hand")
			Nil(Equipment.Items[1].ownedAttribute, "mains libres toujours possédées")
			Equal(Equipment.MaxSlots, 6)
			True(#Equipment.Items <= Equipment.MaxSlots)
			local seen: { [string]: boolean } = {}
			local skis: Equipment.ItemSpec? = nil
			for _, spec in Equipment.Items do
				Nil(seen[spec.id], `{spec.id} en double`)
				seen[spec.id] = true
				True(typeof(spec.glyph) == "string" and spec.glyph ~= "", `{spec.id} : glyphe de repli`)
				if spec.id == "Skis" then
					skis = spec
				end
			end
			assert(skis, "objet Skis")
			Equal(skis.ownedAttribute, ClientContract.PlayerAttributes.SkisOwned)
			Equal(skis.equipOnGain, true)
			True(table.isfrozen(Equipment) and table.isfrozen(Equipment.Items))
		end
	)

	-- ===== EquipRules =====

	test("Slots : mains libres toujours, puis les objets possédés dans l'ordre, au plus MaxSlots", function()
		local none = EquipRules.Slots(Equipment.Items, ownsSet({}))
		Equal(#none, 1)
		Equal(none[1], "Hand")
		local withSkis = EquipRules.Slots(Equipment.Items, ownsSet({ Skis = true }))
		Equal(#withSkis, 2)
		Equal(withSkis[1], "Hand")
		Equal(withSkis[2], "Skis")
		-- Liste générique : d'autres objets s'ajoutent sans cas spécial, bornés au nombre de places.
		local many: { Equipment.ItemSpec } = {}
		for index = 1, 9 do
			table.insert(many, { id = `Item{index}`, glyph = "*", equipOnGain = false })
		end
		local capped = EquipRules.Slots(many, function(_spec: Equipment.ItemSpec)
			return true
		end, "Hand", 6)
		Equal(#capped, 6)
		Equal(capped[1], "Hand")
		Equal(capped[6], "Item5")
	end)

	test("AtIndex / IndexOf / Resolve / Next : bornes, boucle, objet perdu -> mains libres", function()
		local slots = { "Hand", "Skis" }
		Equal(EquipRules.AtIndex(slots, 2), "Skis")
		Nil(EquipRules.AtIndex(slots, 3), "place vide")
		Nil(EquipRules.AtIndex(slots, 0))
		Nil(EquipRules.AtIndex(slots, 1.5), "index non entier")
		Nil(EquipRules.AtIndex(slots, 0 / 0), "NaN")
		Nil(EquipRules.AtIndex(slots, "2"), "chaîne")
		Equal(EquipRules.IndexOf("Skis", slots), 2)
		Nil(EquipRules.IndexOf("Sled", slots))
		Equal(EquipRules.Resolve("Skis", slots), "Skis")
		Equal(EquipRules.Resolve("Skis", { "Hand" }), "Hand", "skis perdus -> mains libres")
		Equal(EquipRules.Resolve(nil, slots), "Hand")
		Equal(EquipRules.Next("Hand", slots, 1), "Skis")
		Equal(EquipRules.Next("Skis", slots, 1), "Hand", "boucle")
		Equal(EquipRules.Next("Hand", slots, -1), "Skis", "précédent en boucle")
		Equal(EquipRules.Next("Hand", { "Hand" }, 1), "Hand", "une seule place")
		Equal(EquipRules.Next("Sled", slots, 1), "Skis", "choix inconnu : depuis la place 1")
	end)

	test(
		"AfterOwnership : skis reçus -> choisis automatiquement ; perdus -> mains libres ; sinon choix gardé",
		function()
			local id, auto = EquipRules.AfterOwnership("Hand", { "Hand" }, { "Hand", "Skis" }, Equipment.Items)
			Equal(id, "Skis", "don du chapitre 2 (ou chargement) : skis chaussés comme avant")
			Equal(auto, true)
			id, auto = EquipRules.AfterOwnership("Skis", { "Hand", "Skis" }, { "Hand" }, Equipment.Items)
			Equal(id, "Hand", "skis retirés")
			Equal(auto, false)
			id, auto = EquipRules.AfterOwnership("Hand", { "Hand", "Skis" }, { "Hand", "Skis" }, Equipment.Items)
			Equal(id, "Hand", "mains libres choisies : rien ne les remplace sans gain")
			Equal(auto, false)
			-- Objet gagné sans equipOnGain : le choix reste.
			local items: { Equipment.ItemSpec } = {
				{ id = "Hand", glyph = "h", equipOnGain = false },
				{ id = "Lantern", glyph = "l", ownedAttribute = "X", equipOnGain = false },
			}
			id, auto = EquipRules.AfterOwnership("Hand", { "Hand" }, { "Hand", "Lantern" }, items)
			Equal(id, "Hand")
			Equal(auto, false)
		end
	)

	test(
		"CanSwitch (QA M1) : pas de changement d'objet en pleine glisse ; à pied, à l'épaule ou au pas : permis",
		function()
			local limit = Equipment.SwitchMaxSpeed
			True(
				limit > Movement.BaseWalkSpeed / 2 and limit <= Movement.BaseWalkSpeed,
				`seuil proche de la marche ({limit})`
			)
			True(EquipRules.CanSwitch("Skis", 0), "skis chaussés, à l'arrêt")
			True(EquipRules.CanSwitch("Skis", limit), "au seuil : permis")
			Equal(EquipRules.CanSwitch("Skis", limit + 0.01), false, "au-dessus du seuil : refusé")
			Equal(EquipRules.CanSwitch("Skis", 60), false, "pleine descente : R2 ne déchausse pas")
			Equal(EquipRules.CanSwitch("Skis", math.huge), false, "vitesse infinie : refusé")
			True(EquipRules.CanSwitch("Skis", 0 / 0), "vitesse illisible : la barre n'est jamais bloquée")
			True(EquipRules.CanSwitch("Foot", 60), "à pied (ou poussé) : permis")
			True(EquipRules.CanSwitch("Carry", 60), "skis à l'épaule : permis")
			True(EquipRules.CanSwitch(nil, 60), "mode inconnu : permis")
			True(EquipRules.CanSwitch("Skis", 30, 40), "seuil donné")
			Equal(EquipRules.CanSwitch("Skis", -30, 20), false, "vitesse négative : sa valeur absolue")
		end
	)

	test("BarVisible : au moins 2 places et joueur libre dehors", function()
		True(EquipRules.BarVisible({ "Hand", "Skis" }, true))
		True(not EquipRules.BarVisible({ "Hand", "Skis" }, false), "menu, construction, cinématique…")
		True(not EquipRules.BarVisible({ "Hand" }, true), "sans skis : pas de barre")
	end)

	test("Hint : « Déchausser » skis choisis, « Chausser » mains libres ; touche de la place visée", function()
		local slots = { "Hand", "Skis" }
		local target, verb = EquipRules.Hint("Skis", slots)
		Equal(target, "Skis")
		Equal(verb, "Unequip")
		target, verb = EquipRules.Hint("Hand", slots)
		Equal(target, "Skis")
		Equal(verb, "Equip")
		target = EquipRules.Hint("Hand", { "Hand" })
		Nil(target, "une seule place : pas d'aide")
		Equal(EquipRules.KeyboardKey(1), "One")
		Equal(EquipRules.KeyboardKey(6), "Six")
		Nil(EquipRules.KeyboardKey(7))
		Equal(EquipRules.KeyLabel(2), "2")
		Equal(EquipRules.KeyLabel(7), "")
		True(EquipRules.WantsSkis("Skis") and not EquipRules.WantsSkis("Hand") and not EquipRules.WantsSkis(nil))
	end)

	-- ===== Config/InputActions : contexte Equip =====

	test("InputActions : contexte Equip (R2, clavier 1 à 6), inactif au départ, sous le sac, sans conflit", function()
		local contexts: { [string]: InputActions.ContextSpec } = {}
		for _, context in InputActions.Contexts do
			contexts[context.name] = context
		end
		local equip, explore, bag = contexts.Equip, contexts.Explore, contexts.Bag
		assert(equip and explore and bag, "contextes Equip, Explore, Bag")
		Equal(equip.enabledAtStart, false)
		Equal(equip.studioOnly, false)
		Equal(equip.sink, false)
		True(equip.priority > explore.priority, "au-dessus d'Explore")
		True(equip.priority < bag.priority, "sous le sac (Sink : L2 + R2 et 1 à 5 lui restent)")
		local keys: { [string]: string } = {}
		for _, action in equip.actions do
			for _, binding in action.bindings do
				local id = `{binding.device}:{binding.key}`
				Nil(keys[id], `{id} lié deux fois`)
				keys[id] = action.name
			end
		end
		Equal(keys["Gamepad:ButtonR2"], "EquipNext")
		for index = 1, 6 do
			Equal(keys[`KeyboardMouse:{EquipRules.KeyboardKey(index)}`], `EquipSlot{index}`)
		end
		-- R2 et les chiffres ne déclenchent rien d'autre en exploration (Explore, Heritage, Interact).
		for _, name in { "Explore", "Heritage", "Interact" } do
			local context = contexts[name]
			if context then
				for _, action in context.actions do
					for _, binding in action.bindings do
						local id = `{binding.device}:{binding.key}`
						Nil(keys[id], `{name}.{action.name} utilise aussi {id}`)
					end
				end
			end
		end
	end)
end
