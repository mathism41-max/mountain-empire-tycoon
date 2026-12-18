--!strict
-- HandsOnGuide.spec : pas au sol de la boucle du début (décision du créateur du 17/12, Utilities/HandsOnGuide) : étapes possibles et leur ordre, la 1re fois de chaque action passe devant, mémo des actions apprises (session + déduit de la sauvegarde existante), pas qui reviennent (délai sans avancer, éloignement) et repartent à l'arrivée. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HandsOnGuide = require(Shared.Utilities.HandsOnGuide)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local G = HandsOnGuide
local CFG = HandsOnStart.Guide

local function view(overrides: { [string]: any }): HandsOnGuide.View
	local base: { [string]: any } = {
		stage = "Customers",
		stamp = 0,
		skis = 0,
		carrying = 0,
		carryMax = 2,
		hireReady = false,
		shopReady = false,
	}
	for key, value in overrides do
		base[key] = value
	end
	return (base :: any) :: HandsOnGuide.View
end

local function joined(list: { string }): string
	return table.concat(list, ",")
end

return function(test: TestKit.TestFn)
	test("HandsOnGuide : Config des pas (délai, éloignement, arrivée)", function()
		True(CFG.RemindIdleSeconds > 0, "délai > 0")
		True(CFG.ArriveStuds > 0 and CFG.RemindFarStuds > CFG.ArriveStuds, "0 < arrivée < éloignement")
	end)

	test("HandsOnGuide : étapes possibles selon l'étape du début et la file", function()
		Equal(
			joined(G.Available(view({ stage = "Repair", stamp = 3 }))),
			"",
			"réparation : guidage du boulon existant"
		)
		Equal(joined(G.Available(view({ stage = "Pc" }))), "Slope", "PC allumé, pas de piste : la poser")
		Equal(joined(G.Available(view({ stage = "Pc", hireReady = true, shopReady = true }))), "Slope")
		Equal(joined(G.Available(view({}))), "", "piste ouverte, personne : rien")
		Equal(joined(G.Available(view({ stamp = 2 }))), "Stamp")
		Equal(joined(G.Available(view({ skis = 1 }))), "Take", "un client attend ses skis, mains vides")
		Equal(joined(G.Available(view({ skis = 1, carrying = 1 }))), "Give", "assez de paires : les donner")
		Equal(joined(G.Available(view({ skis = 3, carrying = 1 }))), "Give,Take", "il en manque, portée libre")
		Equal(joined(G.Available(view({ skis = 3, carrying = 2 }))), "Give", "portée pleine : pas de râtelier")
		Equal(
			joined(G.Available(view({ stamp = 1, skis = 2, carrying = 1, hireReady = true, shopReady = true }))),
			"Stamp,Give,Take,Hire,Shop",
			"ordre de priorité"
		)
		-- Lot de tampons commencé (18/12, 1 appui = 1 forfait) : les pas restent au comptoir jusqu'au dernier coup.
		local midLot = G.Available(view({ stamp = 1, lotLeft = 1, skis = 2, shopReady = true }))
		Equal(joined(midLot), "Stamp")
		Equal(G.Pick(midLot, { Stamp = true }), "Stamp", "même si l'action est déjà apprise")
		-- Valeurs illisibles : comptées 0, jamais d'erreur.
		Equal(joined(G.Available(view({ stamp = 0 / 0, skis = math.huge, carrying = -1 }))), "")
	end)

	test("HandsOnGuide : la 1re fois de chaque action passe devant ; tout appris -> la 1re possible", function()
		local available = G.Available(view({ stamp = 1, skis = 1, carrying = 0, shopReady = true }))
		Equal(G.Pick(available, {}), "Stamp")
		Equal(G.Pick(available, { Stamp = true }), "Take")
		Equal(G.Pick(available, { Stamp = true, Take = true }), "Shop", "achat pas encore appris : guidé une fois")
		Equal(G.Pick(available, { Stamp = true, Take = true, Shop = true }), "Stamp", "tout appris : priorité")
		Nil(G.Pick({}, {}), "rien de possible")
	end)

	test("HandsOnGuide : mémo des actions apprises (session et sauvegarde existante)", function()
		local fresh = G.Derive({ slopeOpen = false, servedByHand = 0, shopSteps = 0, leaHired = false })
		Equal(G.List(fresh), "", "profil neuf : rien d'appris")
		local back = G.Derive({ slopeOpen = true, servedByHand = 4, shopSteps = 2, leaHired = true })
		Equal(G.List(back), "Slope,Stamp,Give,Take,Hire,Shop", "profil qui revient : tout se déduit")
		Equal(G.List(G.Derive({ slopeOpen = true, servedByHand = 0 / 0, shopSteps = -3, leaHired = false })), "Slope")
		local learned = G.Learn({}, "Stamp")
		Equal(G.List(learned), "Stamp")
		True(G.Learn(learned, "Stamp") == learned, "déjà appris : même table")
		True(G.Learn(learned, nil) == learned, "rien : même table")
		Equal(G.List(G.Merge(learned, { Slope = true, Give = false })), "Slope,Stamp")
		-- Appuis réussis et demandes d'équipe -> étapes.
		Equal(G.ForOutcome("Stamp", nil), "Stamp")
		Equal(G.ForOutcome("Take", nil), "Take")
		Equal(G.ForOutcome("Give", nil), "Give")
		Equal(G.ForOutcome("Buy", "GreenSlope"), "Slope")
		Equal(G.ForOutcome("Buy", "Carry4"), "Shop")
		Nil(G.ForOutcome("None", nil), "refus : rien d'appris")
		Equal(G.ForTeam("Hire"), "Hire")
		Equal(G.ForTeam("Train"), "Shop")
		Nil(G.ForTeam("Fire"))
	end)

	test("HandsOnGuide : pas montrés la 1re fois, cachés une fois appris", function()
		local track = G.NewTrack(0)
		True(not track.showing and track.goal == nil)
		track = G.Step(track, "Stamp", false, 100, 1)
		True(track.showing, "pas encore appris : pas montrés, même loin")
		Equal(track.goal, "Stamp")
		track = G.Step(track, "Stamp", false, 2, 2)
		True(track.showing, "pas appris, tout près : toujours montrés (UI/PadGuide les efface à 3 m)")
		-- Il tamponne : appris, le délai repart.
		track = G.Progress(track, 3)
		track = G.Step(track, "Stamp", true, 2, 3.1)
		True(not track.showing, "appris : plus de pas")
		local same = G.Step(track, "Stamp", true, 2, 3.2)
		True(same == track, "rien ne change : même table")
		track = G.Step(track, nil, true, nil, 4)
		True(not track.showing and track.goal == nil, "plus d'étape : rien")
	end)

	test("HandsOnGuide : les pas reviennent (délai sans avancer, éloignement) et repartent à l'arrivée", function()
		local idle, far, arrive = CFG.RemindIdleSeconds, CFG.RemindFarStuds, CFG.ArriveStuds
		local near = arrive + 1 -- à portée de vue, pas arrivé
		-- Délai : rien avant, pas montrés à partir de RemindIdleSeconds sans avancer.
		local track = G.Step(G.NewTrack(0), "Take", true, near, 10)
		True(not track.showing, "étape apprise qui commence : pas cachés")
		True(not G.Step(track, "Take", true, near, 10 + idle - 0.1).showing, "juste avant le délai")
		track = G.Step(track, "Take", true, near, 10 + idle)
		True(track.showing, "délai atteint : les pas reviennent")
		track = G.Step(track, "Take", true, far + 50, 10 + idle + 1)
		True(track.showing, "ils restent tant qu'il n'est pas arrivé")
		track = G.Step(track, "Take", true, arrive, 10 + idle + 2)
		True(not track.showing, "arrivé (ArriveStuds) : pas effacés")
		Equal(track.since, 10 + idle + 2, "le délai repart de l'arrivée")
		True(not G.Step(track, "Take", true, near, 10 + idle + 3).showing, "pas de retour aussitôt après l'arrivée")
		-- Une action réussie remet le délai à zéro.
		local acted = G.Progress(G.Step(G.NewTrack(0), "Give", true, near, 0), idle - 1)
		True(not G.Step(acted, "Give", true, near, idle + 1).showing, "il vient d'agir : pas de rappel")
		True(G.Step(acted, "Give", true, near, 2 * idle).showing, "délai compté depuis sa dernière action")
		-- Éloignement : pas aussitôt.
		local start = G.Step(G.NewTrack(0), "Stamp", true, near, 0)
		True(not G.Step(start, "Stamp", true, far, 1).showing, "à RemindFarStuds tout juste : pas encore")
		True(G.Step(start, "Stamp", true, far + 0.5, 1).showing, "au-delà : les pas reviennent")
		-- Position inconnue : seul le délai compte.
		True(not G.Step(start, "Stamp", true, nil, 1).showing)
		True(G.Step(start, "Stamp", true, nil, idle).showing)
		True(not G.Step(start, "Stamp", true, 0 / 0, 1).showing, "distance NaN : ignorée")
		-- Nouvelle étape : le délai repart, ce qui était montré ne l'est plus (sauf si elle est nouvelle).
		local reminded = G.Step(start, "Stamp", true, far + 1, 1)
		True(reminded.showing)
		local changed = G.Step(reminded, "Give", true, near, 2)
		True(not changed.showing and changed.since == 2, "étape apprise suivante : délai neuf, pas cachés")
		True(G.Step(reminded, "Hire", false, near, 2).showing, "étape nouvelle : pas montrés")
	end)
end
