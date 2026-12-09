--!strict
-- HeritageBolt.spec : réparation JOUÉE du téléski de Steve (U1, DEC-110 technique 1 ; Utilities/HeritageBoltRules) : maintien de 3 s par crans, retombée quand on lâche, vibration qui monte, lanternes une à une dans une durée bornée, offre (bouton / repère / rien), Remote HeritageBolt sans argument (catalogue, seau), contexte d'entrée Repair (R2 / F, Sink, au-dessus du sac et de la barre d'objets, sous la construction). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HeritageBoltRules = require(Shared.Utilities.HeritageBoltRules)
local InputActions = require(Shared.Config.InputActions)
local Network = require(Shared.Types.Network)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil
local T = HeritageBoltRules.Tuning

local function run(
	hold: HeritageBoltRules.Hold,
	held: boolean,
	seconds: number,
	dt: number
): (HeritageBoltRules.Hold, { number })
	local crossed: { number } = {}
	local elapsed = 0
	local state = hold
	while elapsed < seconds - 1e-9 do
		local step = math.min(dt, seconds - elapsed)
		local nextState, notch = HeritageBoltRules.Step(state, held, step)
		state = nextState
		if notch then
			table.insert(crossed, notch)
		end
		elapsed += step
	end
	return state, crossed
end

return function(test: TestKit.TestFn)
	test("HeritageBolt : maintien de 3 s, 6 crans dans l'ordre, puis plein et figé", function()
		local start = HeritageBoltRules.NewHold()
		Equal(start.progress, 0)
		Equal(start.done, false)
		local half, crossedHalf = run(start, true, T.HoldSeconds / 2 + 0.01, 1 / 60)
		Near(half.progress, 0.5, 0.01, "moitié à 1,5 s")
		Equal(#crossedHalf, 3, "3 crans à mi-course")
		Equal(half.done, false)
		local full, crossed = run(half, true, T.HoldSeconds / 2 + 0.05, 1 / 60)
		True(full.done, "plein")
		Equal(full.progress, 1)
		Equal(#crossed, 3, "les 3 derniers crans")
		Equal(crossed[3], T.Notches, "dernier cran = Notches")
		local after, again = HeritageBoltRules.Step(full, false, 1)
		Equal(after, full, "plein : l'état ne bouge plus (lâcher ne fait rien)")
		Nil(again)
	end)

	test("HeritageBolt : lâcher fait redescendre doucement, sans « clac » ; rien n'est perdu", function()
		local half = run(HeritageBoltRules.NewHold(), true, T.HoldSeconds / 2, 0.1)
		local down, crossed = run(half, false, 0.3, 0.1)
		Near(down.progress, half.progress - 0.3 / T.ReleaseSeconds, 1e-6, "redescend de 0,2 en 0,3 s")
		Equal(#crossed, 0, "aucun cran en descendant")
		local empty = run(down, false, 5, 0.1)
		Equal(empty.progress, 0, "vide au plus bas")
		Equal(empty.notch, 0)
		-- On recommence : les crans repassent.
		local _, again = run(empty, true, 1.05, 0.1)
		Equal(#again, 2, "2 crans en 1 s")
	end)

	test("HeritageBolt : pas de temps borné et défensif (NaN, négatif, image très lente)", function()
		local start = HeritageBoltRules.NewHold()
		Equal(HeritageBoltRules.Step(start, true, 0 / 0).progress, 0, "NaN : 0")
		Equal(HeritageBoltRules.Step(start, true, -1).progress, 0, "négatif : 0")
		Equal(HeritageBoltRules.Step(start, true, math.huge).progress, 0, "infini : 0")
		Near(HeritageBoltRules.Step(start, true, 10).progress, T.MaxStep / T.HoldSeconds, 1e-9, "borné à MaxStep")
	end)

	test("HeritageBolt : vibration qui monte, notes qui montent", function()
		Equal(HeritageBoltRules.Rumble(0), 0)
		Equal(HeritageBoltRules.Rumble(0 / 0), 0)
		Near(HeritageBoltRules.Rumble(1), T.RumbleMax, 1e-9)
		local previous = 0
		for i = 1, 10 do
			local value = HeritageBoltRules.Rumble(i / 10)
			True(value > previous, `croissante à {i / 10}`)
			True(value >= T.RumbleMin and value <= T.RumbleMax, "bornée")
			previous = value
		end
		True(HeritageBoltRules.NotchPitch(6) > HeritageBoltRules.NotchPitch(1), "crans : plus aigu en montant")
		True(HeritageBoltRules.LampPitch(5) > HeritageBoltRules.LampPitch(1), "lanternes : gamme montante")
		True(HeritageBoltRules.LampPitch(99) <= 2, "hauteur bornée (Feedback 0,5..2)")
		True(HeritageBoltRules.NotchPitch(99) <= 2, "crans : hauteur bornée")
	end)

	test("HeritageBolt : lanternes une à une, durée bornée, défensif", function()
		local times, total = HeritageBoltRules.LampTimes(5)
		Equal(#times, 5)
		Near(times[1], T.LampFirstDelay, 1e-9, "1re lanterne")
		Near(times[2] - times[1], T.LampStep, 1e-9, "pas")
		Near(total, times[5] + T.LampTail, 1e-9, "total")
		local many, longTotal = HeritageBoltRules.LampTimes(40)
		Equal(#many, T.MaxLamps, "borné à MaxLamps")
		True(longTotal <= T.MaxLampSeconds + 1e-9, "durée bornée")
		for i = 2, #many do
			True(many[i] > many[i - 1], "strictement croissant")
		end
		local none, shortTotal = HeritageBoltRules.LampTimes(0)
		Equal(#none, 0)
		Near(shortTotal, T.LampFirstDelay + T.LampTail, 1e-9)
		Equal(#(HeritageBoltRules.LampTimes(0 / 0)), 0, "NaN : aucune")
		Equal(#(HeritageBoltRules.LampTimes(-3)), 0, "négatif : aucune")
	end)

	test("HeritageBolt : offre (bouton près de la gare, repère plus loin, rien sinon)", function()
		Equal(HeritageBoltRules.Offer(true, true, 10), "Button")
		Equal(HeritageBoltRules.Offer(true, true, T.ButtonDistance), "Button")
		Equal(HeritageBoltRules.Offer(true, true, T.ButtonDistance + 1), "Marker")
		Nil(HeritageBoltRules.Offer(true, true, T.MarkerDistance + 1), "trop loin")
		Nil(HeritageBoltRules.Offer(false, true, 5), "pas en attente")
		Nil(HeritageBoltRules.Offer(true, false, 5), "joueur occupé")
		Nil(HeritageBoltRules.Offer(true, true, nil), "distance inconnue")
		Nil(HeritageBoltRules.Offer(true, true, 0 / 0), "NaN")
	end)

	test("HeritageBolt : Remote sans argument, rare, déclarée ToServer", function()
		True(HeritageBoltRules.ValidBoltArgs(), "aucun argument")
		True(not HeritageBoltRules.ValidBoltArgs(nil), "nil explicite refusé")
		True(not HeritageBoltRules.ValidBoltArgs(1), "un nombre refusé")
		True(not HeritageBoltRules.ValidBoltArgs("TBar6"), "un identifiant refusé")
		local spec = Network.Remotes.HeritageBolt
		assert(spec, "HeritageBolt au catalogue")
		Equal(spec.direction, "ToServer")
		Equal(spec.kind, "RemoteEvent")
		local limit = spec.rateLimit
		assert(limit, "seau obligatoire")
		True(limit.capacity <= 1 and limit.refillPerSecond <= 0.2, "très rare")
		Equal(Network.Names.HeritageBolt, "HeritageBolt")
	end)

	test(
		"HeritageBolt : contexte Repair (R2 / F, Sink, entre le sac et la construction, inactif au départ)",
		function()
			local contexts: { [string]: InputActions.ContextSpec } = {}
			for _, context in InputActions.Contexts do
				contexts[context.name] = context
			end
			local repair, bag, equip, build, interact =
				contexts.Repair, contexts.Bag, contexts.Equip, contexts.Build, contexts.Interact
			assert(repair and bag and equip and build and interact, "contextes")
			Equal(repair.enabledAtStart, false)
			Equal(repair.sink, true)
			Equal(repair.studioOnly, false)
			True(repair.priority > bag.priority, "au-dessus du sac (L2 + R2)")
			True(repair.priority > equip.priority, "au-dessus de la barre d'objets (R2 = EquipNext)")
			True(repair.priority > interact.priority, "au-dessus d'Interact")
			True(repair.priority < build.priority, "sous la construction")
			local keys: { [string]: string } = {}
			for _, action in repair.actions do
				for _, binding in action.bindings do
					keys[`{binding.device}:{binding.key}`] = action.name
				end
			end
			Equal(keys["Gamepad:ButtonR2"], "RepairHold")
			Equal(keys["KeyboardMouse:F"], "RepairHold")
			-- F n'est pris par aucun contexte actif en exploration (Explore, Equip, Heritage, Interact, BagHold, Bag).
			for _, name in { "Explore", "Equip", "Heritage", "Interact", "BagHold", "Bag" } do
				local context = contexts[name]
				if context then
					for _, action in context.actions do
						for _, binding in action.bindings do
							True(
								not (binding.device == "KeyboardMouse" and binding.key == "F"),
								`{name}.{action.name} utilise aussi F`
							)
						end
					end
				end
			end
		end
	)
end
