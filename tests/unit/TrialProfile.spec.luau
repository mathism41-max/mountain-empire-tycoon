--!strict
-- TrialProfile.spec : profil d'essai de Studio (MET_Debug « TrialProfile ») et règle « le reset du nouveau début refuse le vrai profil » (Utilities/TrialProfileRules, 2026-12-11). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TrialProfileRules = require(ReplicatedStorage.Shared.Utilities.TrialProfileRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local USER = 12118595570
local NOW = 1_800_000_000

local function ctx(overrides: { [string]: any }?): TrialProfileRules.Context
	local base: { [string]: any } = { isStudio = true, storeAllowed = true, loaded = true, trial = true, userId = USER }
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

local function startsWith(text: string, prefix: string): boolean
	return text:sub(1, #prefix) == prefix
end

return function(test: TestKit.TestFn)
	test("le reset du nouveau début REFUSE le vrai profil (essai inactif)", function()
		local allowed, refusal = TrialProfileRules.CheckNewStartReset(ctx({ trial = false }))
		Equal(allowed, false)
		True(refusal ~= nil, "message d'erreur clair")
		local message = refusal :: string
		True(message:find("player_12118595570", 1, true) ~= nil, "nomme la clé protégée")
		True(message:find("TrialProfile", 1, true) ~= nil, "dit quoi faire")
	end)

	test("le reset du nouveau début est permis sur un profil d'essai (Studio, store de test)", function()
		local allowed, refusal = TrialProfileRules.CheckNewStartReset(ctx())
		Equal(allowed, true)
		Nil(refusal)
	end)

	test("refus hors Studio, hors store de test ou profil non chargé, même en essai", function()
		local cases: { { [string]: any } } = { { isStudio = false }, { storeAllowed = false }, { loaded = false } }
		for _, overrides in cases do
			local allowed, refusal = TrialProfileRules.CheckNewStartReset(ctx(overrides))
			Equal(allowed, false)
			True(refusal ~= nil)
			local switch = TrialProfileRules.CheckSwitch(ctx(overrides))
			Equal(switch, false, "TrialProfile refusé aussi")
		end
		-- Vrai profil hors Studio : refus pour la raison « Studio » d'abord.
		local _, refusal = TrialProfileRules.CheckNewStartReset(ctx({ trial = false, isStudio = false }))
		Equal(refusal, "refusé : Studio seulement")
	end)

	test("les clés d'essai et le repère ne touchent jamais la clé du vrai profil", function()
		Equal(TrialProfileRules.RealKey(USER), "player_12118595570")
		Equal(TrialProfileRules.TrialKey(USER, 3), "trial_12118595570_3")
		Equal(TrialProfileRules.MarkerKey(USER), "trialmode_12118595570")
		True(not startsWith(TrialProfileRules.TrialKey(USER, 1), "player_"))
		True(not startsWith(TrialProfileRules.MarkerKey(USER), "player_"))
		True(TrialProfileRules.TrialKey(USER, 1) ~= TrialProfileRules.TrialKey(USER, 2), "chaque essai a sa clé")
	end)

	test(
		"clé chargée : repère allumé -> essai, sinon vrai profil ; jamais hors Studio ni hors store de test",
		function()
			local on = { on = true, n = 4, at = NOW }
			local key, trial = TrialProfileRules.LoadKey(USER, on, true, true)
			Equal(key, "trial_12118595570_4")
			Equal(trial, true)
			key, trial = TrialProfileRules.LoadKey(USER, on, false, true)
			Equal(key, "player_12118595570", "place publiée : repère ignoré")
			Equal(trial, false)
			key, trial = TrialProfileRules.LoadKey(USER, on, true, false)
			Equal(key, "player_12118595570", "store de production : repère ignoré")
			Equal(trial, false)
			local off: { any } =
				{ false, {}, { on = false, n = 4 }, "on", { on = true, n = 0 }, { on = true, n = 0 / 0 } }
			key, trial = TrialProfileRules.LoadKey(USER, nil, true, true)
			Equal(trial, false, "aucun repère")
			for _, value in off do
				key, trial = TrialProfileRules.LoadKey(USER, value, true, true)
				Equal(key, "player_12118595570")
				Equal(trial, false)
			end
		end
	)

	test("repère : allumer ouvre toujours un essai NEUF, éteindre garde le numéro", function()
		local first = TrialProfileRules.NextMarker(nil, true, NOW)
		Equal(first.on, true)
		Equal(first.n, 1)
		Equal(first.at, NOW)
		local again = TrialProfileRules.NextMarker(first, true, NOW + 5)
		Equal(again.n, 2, "relancer un essai = clé jamais utilisée")
		local off = TrialProfileRules.NextMarker(again, false, NOW + 9)
		Equal(off.on, false)
		Equal(off.n, 2)
		Equal(off.at, NOW + 9)
		Equal(
			TrialProfileRules.NextMarker(off, true, NOW).n,
			3,
			"pas de réutilisation après un retour au vrai profil"
		)
		Equal(TrialProfileRules.NextMarker({ n = -7, on = true }, true, NOW).n, 1, "repère abîmé : repart de 1")
		Equal(TrialProfileRules.NextMarker({ n = TrialProfileRules.MaxGeneration }, true, NOW).n, 1, "numéro borné")
		Equal(TrialProfileRules.ParseMarker({ on = true, n = 2.5 }).on, false, "numéro non entier : éteint")
	end)

	test("repère : retrouver un ancien essai, puis le suivant reste neuf (2026-12-18)", function()
		local back = TrialProfileRules.ReopenMarker({ on = true, n = 175, at = 1 }, 173, NOW) :: any
		Equal(back.on, true)
		Equal(back.n, 173)
		Equal(back.top, 175, "plus grand numéro gardé")
		Equal((TrialProfileRules.LoadKey(42, back, true, true)), TrialProfileRules.TrialKey(42, 173))
		Equal(TrialProfileRules.NextMarker(back, true, NOW).n, 176, "jamais une clé déjà utilisée")
		local off = TrialProfileRules.NextMarker(back, false, NOW)
		Equal(TrialProfileRules.NextMarker(off, true, NOW).n, 176, "même après un retour au vrai profil")
		Equal(TrialProfileRules.ReopenMarker(back, 175, NOW) ~= nil, true, "le plus récent aussi")
		Equal(TrialProfileRules.ReopenMarker(back, 176, NOW), nil, "jamais ouvert : refusé")
		Equal(TrialProfileRules.ReopenMarker(back, 0, NOW), nil)
		Equal(TrialProfileRules.ReopenMarker(back, 1.5, NOW), nil)
	end)
end
