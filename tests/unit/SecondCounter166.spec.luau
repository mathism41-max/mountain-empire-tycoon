--!strict
-- SecondCounter166.spec : DEC-166 (Play du 2026-12-12) : après l'achat du carnet (phase "FreeBuild"), la plaque du 2e guichet (SecondCounter, juste après Notebook dans Config/EconomyNewStart.Order) est la SEULE plaque posée et achetable (NewStartProgression.TailPad / CanBuy, PadService.publish) ; une fois achetée, plus aucune. Les plaques d'après le carnet (AfterNotebook) et les pastilles coupées restent refusées. Propriétaire : lead-luau-developer.
-- Aucune valeur copiée : ordre et prix relus dans la Config. Écrite le 2026-12-12, NON exécutée à la livraison (pas
-- d'exécuteur Luau hors de Studio) : `stylua --check` et `rojo build` seulement. À lancer dans Studio :
-- require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyNewStart = require(Shared.Config.EconomyNewStart)
local Refonte = require(Shared.Types.Refonte)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local PadRules = require(Shared.Utilities.PadRules)

local TestKit = require(script.Parent.TestKit)

local Equal, Nil, True = TestKit.Equal, TestKit.Nil, TestKit.True

type PadSpec = Refonte.PadSpec

local PAD = "SecondCounter"
local STARS = 99 -- aucune condition d'étoiles ne bloque ici

local function onboarding(phase: string, pads: { [string]: number }): any
	return { phase = phase, pads = pads, servedByHand = 0 }
end

-- Parcours du nouveau début mené jusqu'au carnet compris (première plaque de chaque voie, comme le joueur).
local function padsThroughNotebook(cfg: any): { [string]: number }
	local pads: { [string]: number } = {}
	for _ = 1, 300 do
		local visible = PadRules.Visible(onboarding("Awakening", pads), cfg)
		local nextPad: PadSpec? = visible.Work or visible.Small
		if nextPad == nil then
			break
		end
		pads[nextPad.id] = 1
		if nextPad.effect == "Notebook" then
			break
		end
	end
	return pads
end

local function shownIds(state: any, cfg: any): string
	local ids: { string } = {}
	for _, shown in PadRules.Shown(state, cfg) do
		table.insert(ids, shown.spec.id)
	end
	return table.concat(ids, ",")
end

return function(test: TestKit.TestFn)
	test("DEC-166 : SecondCounter est la seule plaque de l'ordre après le carnet", function()
		local at = table.find(EconomyNewStart.Order, "Notebook")
		True(at ~= nil, "Notebook dans EconomyNewStart.Order")
		Equal(EconomyNewStart.Order[(at or 0) + 1], PAD, "SecondCounter juste après le carnet")
		Equal(table.concat(NewStartProgression.TailPads, ","), PAD, "NewStartProgression.TailPads")
		True(NewStartProgression.IsTailPad(PAD, true), "IsTailPad")
		Equal(NewStartProgression.IsTailPad(PAD, false), false, "drapeau éteint : règle d'aujourd'hui")
		Equal(NewStartProgression.IsTailPad("Garage", true), false, "Garage (AfterNotebook) : pas une plaque")
	end)

	test(
		"après le carnet (FreeBuild) : SecondCounter seule plaque visible et achetable, au prix de la Config",
		function()
			local cfg = NewStartProgression.Config(true)
			local pads = padsThroughNotebook(cfg)
			True(pads.Notebook ~= nil, "parcours mené jusqu'au carnet")
			Nil(pads[PAD], "2e guichet pas encore acheté")
			local state = onboarding("FreeBuild", pads) -- PadService : setOnboarding({ phase = "FreeBuild" }) au carnet
			-- Le Réveil est fini : aucune plaque du Réveil (comme aujourd'hui) ...
			Equal(PadRules.IsActive(state, cfg), false, "Réveil fini")
			Equal(shownIds(state, cfg), "", "PadRules.Shown vide")
			-- ... sauf la plaque d'après le carnet (PadService.publish la pose et l'écrit dans PadsVisible).
			local tail = NewStartProgression.TailPad(state, true)
			Equal(if tail then tail.id else nil, PAD, "TailPad : SecondCounter")
			Equal(PadRules.VisibleAttribute({ Work = tail }), `{PAD},`, "attribut PadsVisible")
			if tail then
				Equal(tail.price, EconomyNewStart.PadPrices.SecondCounter, "prix de pose du nouveau départ (Config)")
				Equal(tail.effect, "Renfort", "effet Renfort (CrewService.Train, comme avant DEC-166)")
			end
			local ok, refusal, spec = NewStartProgression.CanBuy(PAD, state, STARS, true)
			True(ok, `SecondCounter achetable : {tostring(refusal)}`)
			Equal(if spec then spec.id else nil, PAD, "fiche rendue")
			-- Rien d'autre : plaques d'après le carnet, pastilles coupées, carnet déjà pris.
			for _, id in EconomyNewStart.AfterNotebook do
				local okOther = NewStartProgression.CanBuy(id, state, STARS, true)
				Equal(okOther, false, `{id} refusée après le carnet`)
			end
			for _, other in cfg.Pads do
				if other.id ~= PAD and pads[other.id] == nil then
					local okOther = NewStartProgression.CanBuy(other.id, state, STARS, true)
					Equal(okOther, false, `{other.id} refusée après le carnet`)
				end
			end
			local okNotebook, why = NewStartProgression.CanBuy("Notebook", state, STARS, true)
			Equal(okNotebook, false, "carnet déjà acheté")
			Equal(why, "Phase", "refus d'aujourd'hui inchangé")
		end
	)

	test("SecondCounter achetée : plus aucune plaque", function()
		local cfg = NewStartProgression.Config(true)
		local pads = padsThroughNotebook(cfg)
		pads[PAD] = 2
		local state = onboarding("FreeBuild", pads)
		Nil(NewStartProgression.TailPad(state, true), "TailPad vide")
		Equal(shownIds(state, cfg), "", "PadRules.Shown vide")
		local ok, refusal = NewStartProgression.CanBuy(PAD, state, STARS, true)
		Equal(ok, false, "pas de second achat")
		Equal(refusal, "Owned", "refus Owned")
		for _, other in cfg.Pads do
			if pads[other.id] == nil then
				Equal(NewStartProgression.CanBuy(other.id, state, STARS, true), false, `{other.id} refusée`)
			end
		end
	end)

	test("avant le carnet ou drapeau éteint : règle d'aujourd'hui", function()
		local cfg = NewStartProgression.Config(true)
		local pads = padsThroughNotebook(cfg)
		-- Pendant le Réveil, PadRules.Shown pose déjà les plaques : TailPad ne double rien.
		Nil(NewStartProgression.TailPad(onboarding("Awakening", pads), true), "Réveil en cours : nil")
		-- Réveil fini sans carnet (ancien profil, autre chemin) : rien.
		local noNotebook = table.clone(pads)
		noNotebook.Notebook = nil
		Nil(NewStartProgression.TailPad(onboarding("FreeBuild", noNotebook), true), "sans carnet : nil")
		-- Drapeau éteint : Config d'aujourd'hui, refus "Phase" comme avant.
		local state = onboarding("FreeBuild", pads)
		Nil(NewStartProgression.TailPad(state, false), "drapeau éteint : nil")
		local ok, refusal = NewStartProgression.CanBuy(PAD, state, STARS, false)
		local okOld, refusalOld = PadRules.CanBuy(PAD, state, STARS, NewStartProgression.Config(false))
		Equal(ok, okOld, "drapeau éteint : même réponse que PadRules.CanBuy")
		Equal(refusal, refusalOld, "drapeau éteint : même refus")
	end)
end
