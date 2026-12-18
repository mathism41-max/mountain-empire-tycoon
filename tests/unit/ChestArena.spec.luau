--!strict
-- ChestArena.spec : arène 3D d'ouverture des coffres (DEC-133 ; mise en scène DEC-188 et DEC-189, storyboard accepté du 2026-12-15, croquis du 2026-12-16) : durées de la chute à l'objet (4 / 5 / 7 / 12 / 20 / 40 / 40 s), même début pour toutes les raretés, 3 séquences (A courte, B avec fausse fin, C sommet et portes), paliers de couleur jamais au-dessus de la rareté gagnée (couleurs des raretés du jeu, au plus 2,5 changements par seconde), lumière qui monte, compteur « 1 sur X » qui grimpe jusqu'à la vraie chance de l'objet, portes (choix sans effet sur l'objet, ouverture automatique après 6 s), faux bug coupé hors coffre gratuit et sans « Passer », version enchaînée d'un lot, « Passer », mouvements réduits (fondus), vibrations, emplacements des sons, gros plan (objet seul), et ce qui reste du socle : look, coffre du genre acheté, peau du coffre (balayage, cadrage, brillance, teintes), médaillon, écrans gardés. Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/ChestArenaRules, Config/ChestArena, Config/ChestArenaMotion) : aucun service. Réécrite le
-- 2026-12-16 (DEC-188), NON exécutée à la livraison (aucun runner Luau hors Studio) : RunAll en Play.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ChestArena = require(Shared.Config.ChestArena)
local ChestArenaMotion = require(Shared.Config.ChestArenaMotion)
local ChestArenaRules = require(Shared.Utilities.ChestArenaRules)
local ChestRules = require(Shared.Utilities.ChestRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local EconomyShop = require(Shared.Config.EconomyShop)
local ReasonGate = require(Shared.Utilities.ReasonGate)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near, Nil = TestKit.Equal, TestKit.True, TestKit.Near, TestKit.Nil

local R = ChestArenaRules
local INF = math.huge
local CHEST_RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }
local ALL = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" }
-- DEC-188 point 3 : de la chute du coffre à l'objet montré (secondes).
local DURATION = { Common = 6, Rare = 8, Epic = 11, Legendary = 16, Mythic = 24, Divine = 40, Limited = 40 }
local SEQUENCE = { Common = "A", Rare = "A", Epic = "A", Legendary = "B", Mythic = "B", Divine = "C", Limited = "C" }
local FRAME = 1 / 60

local function sameColor(a: Color3, b: Color3, label: string)
	True(math.abs(a.R - b.R) < 1e-3 and math.abs(a.G - b.G) < 1e-3 and math.abs(a.B - b.B) < 1e-3, label)
end

local function contiguous(tl: any, label: string)
	local clock = tl.phases[1].start
	for index, span in tl.phases do
		Near(span.start, clock, 1e-9, `{label} : phase {index} ({span.phase}) contiguë`)
		True(span.duration >= 0, `{label} : durée >= 0 ({span.phase})`)
		clock += span.duration
	end
	Equal(tl.phases[#tl.phases].phase, "Reveal", `{label} : la révélation est la dernière phase`)
end

local function hasPhase(tl: any, phase: string): boolean
	for _, span in tl.phases do
		if span.phase == phase then
			return true
		end
	end
	return false
end

local function request(rarity: string, extra: { [string]: any }?): any
	local r: { [string]: any } = { winner = { rarity = rarity }, kind = "Pine" }
	if extra then
		for key, value in extra do
			r[key] = value
		end
	end
	return r
end

return function(test: TestKit.TestFn)
	test("Config : durées de DEC-188 de la chute à l'objet, horaire pour chaque rareté, Épique violet", function()
		Equal(ChestArena.RarityGlow.Epic, Color3.fromRGB(150, 80, 200), "Épique = #9650C8")
		True(ChestArena.HiddenOrigin.Position.Magnitude > 10_000, "arène loin de la carte")
		for _, rarity in ALL do
			Equal(ChestArena.Durations[rarity], DURATION[rarity], `{rarity} : durée de DEC-188`)
			local tl = R.Timeline(rarity)
			Near(tl.revealAt - tl.trunk.dropStart, DURATION[rarity], 1e-9, `{rarity} : objet montré après la chute`)
			Equal(tl.sequence, SEQUENCE[rarity], `{rarity} : séquence {SEQUENCE[rarity]}`)
			Equal(tl.mode, "Full")
			contiguous(tl, rarity)
			print(
				string.format(
					"[ChestArena.spec] %s : séquence %s, paliers %d, fausse fin %s, sommet %s, ouverture %.2f, objet %.2f s",
					rarity,
					tl.sequence,
					#tl.paliers,
					if tl.falseEnd < INF then string.format("%.2f", tl.falseEnd) else "-",
					if tl.summitAt < INF then string.format("%.2f", tl.summitAt) else "-",
					tl.openAt,
					tl.revealAt
				)
			)
		end
		local previous = 0
		for _, rarity in ALL do
			True(DURATION[rarity] >= previous, `{rarity} : plus rare, plus long (ou égal)`)
			previous = DURATION[rarity]
		end
	end)

	test(
		"même début pour toutes les raretés : chute, tension, tremblements ; rien ne fuit avant le 1er palier",
		function()
			local ref = R.Timeline("Common")
			local first = ref.tensionEnd
			True(first > ref.trunk.impact, "le 1er palier vient après la chute et la tension")
			Near(first - ref.trunk.dropStart, 2.5, 1e-9, "croquis : tension jusqu'à 2,5 s")
			local function early(tl: any): string
				local out = {}
				for _, ev in R.Events(tl) do
					if ev.at < first then
						table.insert(out, string.format("%s@%.3f", ev.name, ev.at))
					end
				end
				return table.concat(out, ",")
			end
			local refEvents = early(ref)
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				Near(tl.tensionEnd, first, 1e-9, `{rarity} : 1er palier au même instant`)
				Equal(tl.paliers[1].rarity, "Common", `{rarity} : 1er palier Commun`)
				Equal(early(tl), refEvents, `{rarity} : mêmes repères avant le 1er palier`)
				for k = 0, math.floor(first / FRAME) do
					local t = k * FRAME
					local a = R.TrunkPose(ref.trunk, t)
					local b = R.TrunkPose(tl.trunk, t)
					True(
						a.py == b.py and a.rz == b.rz and a.lid == b.lid,
						`{rarity} : même pose du coffre à {string.format("%.2f", t)} s`
					)
					Equal(R.PhaseAt(tl, t).phase, R.PhaseAt(ref, t).phase, `{rarity} : même phase à {t}`)
				end
				-- Le son de l'objet ne part jamais avant que la rareté soit connue à l'écran.
				True(tl.sound.startAt >= tl.climbEnd - 1e-9, `{rarity} : son de l'objet après le dernier palier`)
				Near(
					tl.sound.startAt + tl.sound.impact - tl.sound.timePosition,
					tl.openAt,
					1e-9,
					"impact sur l'ouverture"
				)
			end
		end
	)

	test("séquences : A courte, B fausse fin (~1 s), C la grotte se brise, sommet, portes", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			if tl.sequence == "A" then
				True(#tl.paliers <= 3, `{rarity} : la montée s'arrête tôt`)
				Equal(tl.falseEnd, INF, `{rarity} : pas de fausse fin`)
				Equal(tl.summitAt, INF, `{rarity} : reste dans la grotte`)
				True(not hasPhase(tl, "FalseEnd") and not hasPhase(tl, "Summit"), `{rarity} : phases A`)
			else
				local pause = tl.falseEndUntil - tl.falseEnd
				True(pause >= 1 - 1e-9 and pause <= 1.5 + 1e-9, `{rarity} : tout s'arrête ~1 s ({pause})`)
				Near(tl.falseEndUntil, tl.paliers[#tl.paliers].start, 1e-9, `{rarity} : repart d'un cran`)
				True(tl.falseEnd > tl.paliers[#tl.paliers - 1].start, `{rarity} : fausse fin après l'avant-dernier`)
				True(hasPhase(tl, "FalseEnd") and hasPhase(tl, "Surge"), `{rarity} : phases B`)
			end
			if tl.sequence == "C" then
				True(
					tl.climbEnd < tl.shatterAt
						and tl.shatterAt < tl.summitAt
						and tl.summitAt < tl.doorsAt
						and tl.doorsAt < tl.doorPick
						and tl.doorPick < tl.openAt,
					`{rarity} : brise, sommet, portes, ouverture`
				)
				Near(tl.doorPick - tl.doorsAt, ChestArena.Doors.autoSeconds, 1e-9, `{rarity} : porte seule après 6 s`)
				Equal(tl.trunk.lid, INF, `{rarity} : le coffre reste fermé (c'est la porte qui s'ouvre)`)
				for _, phase in { "Shatter", "Summit", "Doors" } do
					True(hasPhase(tl, phase), `{rarity} : phase {phase}`)
				end
			else
				Equal(tl.shatterAt, INF)
				Equal(tl.doorsAt, INF)
				Near(tl.trunk.lid, tl.openAt, 1e-9, `{rarity} : le couvercle saute à l'ouverture`)
			end
		end
	end)

	test(
		"paliers : du Commun à la rareté gagnée, jamais au-dessus, ≤ 2,5 changements de couleur par seconde",
		function()
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				local paliers = tl.paliers
				Equal(paliers[#paliers].rarity, rarity, `{rarity} : le dernier palier est la rareté gagnée`)
				for index, p in paliers do
					True(R.Rank(p.rarity) <= R.Rank(rarity), `{rarity} : palier {p.rarity} jamais au-dessus`)
					if index > 1 then
						True(R.Rank(p.rarity) > R.Rank(paliers[index - 1].rarity), `{rarity} : paliers montants`)
						True(
							p.start - paliers[index - 1].start >= ChestArena.ClimbLight.minGap - 1e-9,
							`{rarity} : paliers espacés de 0,4 s au moins`
						)
					end
				end
			end
			local limited = R.Timeline("Limited")
			for _, p in limited.paliers do
				True(p.rarity ~= "Divine", "Limited : saute le Divin")
			end
			-- Lot : Commun puis directement la rareté gagnée.
			local chain = R.ChainTimeline("Mythic", true)
			Equal(#chain.paliers, 2)
			Equal(chain.paliers[2].rarity, "Mythic")
			Equal(#R.ChainTimeline("Common", true).paliers, 1, "lot Commun : un palier")
		end
	)

	test("couleurs : blanc de glace avant le 1er palier, puis la couleur de la rareté du palier qui domine", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			sameColor(R.PalierColor(tl, tl.tensionEnd - 0.01, 0, false, true), ChestArena.Neutral, `{rarity} : glace`)
			for index, p in tl.paliers do
				local settled = p.start + ChestArena.ClimbLight.softBlend + 0.01
				local nextStart = if tl.paliers[index + 1] then tl.paliers[index + 1].start else INF
				if settled < nextStart and p.secret ~= true then -- palier secret : testé à part
					local expected = R.CycleColor(p.rarity, 0, true)
					sameColor(R.PalierColor(tl, settled, 0, false, true), expected, `{rarity} : palier {p.rarity}`)
					sameColor(
						R.PalierColor(tl, settled, 0, true, true),
						expected,
						`{rarity} : palier {p.rarity} (doux)`
					)
					True(R.TintLevel(tl, settled) > 0, `{rarity} : la couleur gagne l'écran`)
				end
			end
		end
		sameColor(R.CycleColor("Rare", 0), ChestArena.RarityGlow.Rare, "Rare : bleu du jeu")
		-- Réduire les flashs : passage plus lent (jamais un changement sec).
		local tl = R.Timeline("Epic")
		local p = tl.paliers[2]
		local _, quick = R.PalierAt(tl, p.start + ChestArena.ClimbLight.blend)
		local _, slow = R.PalierAt(tl, p.start + ChestArena.ClimbLight.blend, true)
		Near(quick, 1, 1e-6, "normal : passage court")
		True(slow < 1, "Réduire les flashs : fondu lent")
	end)

	test(
		"lumière : sombre pendant la tension, plus forte à chaque palier ; souffle retenu ; fausse fin presque noire",
		function()
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				Near(R.LightLevel(tl, tl.tensionEnd - 0.05), ChestArena.ClimbLight.dark, 1e-9, `{rarity} : noir autour`)
				local previous = R.LightLevel(tl, tl.tensionEnd - 0.05)
				for _, p in tl.paliers do
					local level = R.LightLevel(tl, p.start + ChestArena.ClimbLight.blend + 0.01)
					True(level > previous, `{rarity} : plus de lumière au palier {p.rarity}`)
					previous = level
					if p.hold > 0 then
						True(R.DimLevel(tl, p.start - 0.01) > 0.2, `{rarity} : souffle retenu avant {p.rarity}`)
					end
				end
				Equal(R.DimLevel(tl, tl.tensionEnd + 0.01), 0, `{rarity} : pas de baisse au 1er palier`)
				if tl.falseEnd < INF then
					local mid = (tl.falseEnd + tl.falseEndUntil) / 2
					True(
						R.DimLevel(tl, mid) >= ChestArena.ClimbLight.falseEndDim * 0.95,
						`{rarity} : fausse fin sombre`
					)
					Equal(R.DimLevel(tl, tl.falseEndUntil + 0.01), 0, `{rarity} : ça repart d'un coup`)
					True(R.DimLevel(tl, tl.falseEndUntil + 0.01, true) > 0, `{rarity} : Réduire les flashs : en fondu`)
					True(
						R.LightLevel(tl, tl.openAt - 0.01) >= R.LightLevel(tl, tl.climbEnd + 0.2),
						`{rarity} : la lumière monte jusqu'à l'ouverture (bornée à 1)`
					)
					if rarity == "Legendary" or rarity == "Mythic" then
						True(
							R.LightLevel(tl, tl.openAt - 0.01) > R.LightLevel(tl, tl.climbEnd + 0.2) + 0.1,
							`{rarity} : la lumière monte vraiment`
						)
					end
				end
			end
			-- Petits sauts du coffre aux paliers ; rien si mouvements réduits.
			local tl = R.Timeline("Mythic")
			True(R.ChestLift(tl, tl.paliers[3].start + 0.15) > 0, "petit saut au palier")
			Equal(R.ChestLift(tl, tl.paliers[3].start + 0.15, true), 0, "mouvements réduits : immobile")
		end
	)

	test(
		"compteur « 1 sur X » : caché au début, grimpe à chaque palier, finit sur la vraie chance de l'objet",
		function()
			for _, rarity in ALL do
				local req = request(rarity)
				local tl = R.Timeline(rarity)
				local values = R.CounterValues(tl, req)
				Equal(#values.paliers, #tl.paliers, `{rarity} : une valeur par palier`)
				for index = 2, #values.paliers do
					True(values.paliers[index] >= values.paliers[index - 1], `{rarity} : jamais en baisse`)
				end
				Near(values.final, R.ItemOneIn(req) :: number, 1e-6, `{rarity} : vraie chance de l'objet`)
				Equal(
					R.CounterAt(tl, tl.tensionEnd - 0.01, values).visible,
					false,
					`{rarity} : rien avant le 1er palier`
				)
				local previous = 0
				for k = 0, math.floor(tl.revealAt / 0.05) do
					local t = tl.tensionEnd + k * 0.05
					if t > tl.revealAt then
						break
					end
					local state = R.CounterAt(tl, t, values)
					if state.climbing ~= nil then
						-- 2026-12-18 : le compteur nomme le palier atteint, jamais une rareté au-dessus de celle gagnée.
						Equal(state.climbing, state.rarity, `{rarity} : le texte nomme la couleur à l'écran`)
						True(R.Rank(state.climbing) <= R.Rank(rarity), `{rarity} : jamais mieux que l'objet`)
						True(state.value >= previous - 1e-6, `{rarity} : grimpe ({string.format("%.2f", t)} s)`)
						previous = state.value
					end
					True(R.Rank(state.rarity) <= R.Rank(rarity), `{rarity} : couleur jamais au-dessus`)
				end
				local final = R.CounterAt(tl, tl.revealAt, values)
				True(final.visible and final.final, `{rarity} : visible et final à la révélation`)
				Near(final.value, values.final, 1e-9, `{rarity} : vraie chance affichée`)
				Nil(final.climbing, `{rarity} : à la fin, la chance de l'objet seule`)
				-- Ordre complet : Commun, Rare, Épique... un cran à la fois, jusqu'à la rareté gagnée (Limited : son propre cran).
				for index, palier in tl.paliers do
					if palier.rarity ~= "Limited" then
						Equal(R.Rank(palier.rarity), index, `{rarity} : palier {index} dans l'ordre`)
					end
				end
				Equal(tl.paliers[#tl.paliers].rarity, rarity, `{rarity} : la montée s'arrête sur l'objet`)
				Equal(R.CounterLabel(final), R.FormatOneIn(values.final), `{rarity} : texte final « 1 sur N »`)
				if tl.sequence == "C" then
					Equal(R.CounterAt(tl, tl.summitAt + 1, values).visible, false, `{rarity} : caché au sommet`)
				end
			end
			-- Chances affichées du coffre unique (palier de la vallée, DEC-189) : 1 sur total / poids.
			local odds = ChestRules.TierOdds(0) :: any
			local total = 0
			for _, w in odds do
				total += w
			end
			Near(R.RarityOneIn(odds, "Rare") :: number, total / odds.Rare, 1e-9, "Rare : 1 sur total / poids")
			Nil(R.RarityOneIn(odds, "Limited"), "rareté absente : rien")
			Near(
				R.ItemOneIn(request("Rare")) :: number,
				(total / odds.Rare) * R.DrawableCount("Rare"),
				1e-6,
				"objet : chance de la rareté × objets tirables"
			)
			Near(
				R.ItemOneIn(request("Limited")) :: number,
				EconomyShop.ChestLimitedOneIn.Pine,
				1e-9,
				"Limited : chance du genre"
			)
			Equal(
				R.ItemOneIn(request("Epic", { oneIn = 123456 })),
				123456,
				"chance donnée par le serveur : prioritaire"
			)
			Near(
				R.CounterValues(R.Timeline("Epic"), request("Epic", { oneIn = 123456 })).final,
				123456,
				1e-9,
				"compteur : chance du serveur"
			)
			-- Palier de la vallée : les chances d'un Légendaire montent (1 sur X baisse).
			local low = R.ItemOneIn(request("Legendary", { tier = 0 })) :: number
			local high = R.ItemOneIn(request("Legendary", { tier = EconomyShop.SingleChest.LastTier })) :: number
			True(high <= low, `palier 10 : Légendaire plus facile ({high} <= {low})`)
		end
	)

	test("compteur : aucune chute (2026-12-18) : il grimpe, finit avant l'ouverture, puis repart de 1", function()
		for _, rarity in { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" } do
			for name, tl in
				{
					complet = R.Timeline(rarity),
					rapide = R.ChainTimeline(rarity, true),
					passer = R.SkipTimeline(rarity),
				} :: { [string]: any }
			do
				for _, variant in { "", "Frost" } do
					local req = if variant == ""
						then request(rarity)
						else request(rarity, { variant = variant, oneIn = 500000 })
					local values = R.CounterValues(tl, req)
					local from = if tl.sequence == "C" and tl.mode == "Full" then tl.riseEnd else tl.openAt
					local where = `{rarity} {name} {variant}`
					Near(R.CounterAt(tl, from, values).value, 1, 1e-6, `{where} : repart de 1 quand l'objet sort`)
					if from > 0 then
						local before = R.CounterAt(tl, from - 1e-4, values)
						Near(
							before.value,
							values.paliers[#values.paliers],
							1e-3,
							`{where} : montée finie avant l'ouverture`
						)
					end
					local previous, opened = 0, false
					for i = 0, math.ceil(tl.revealAt * 60) do
						local t = i / 60
						if not opened and t >= from then
							opened, previous = true, 0
						end
						local value = R.CounterAt(tl, t, values).value
						True(value >= previous - 1e-6, `{where} : jamais en baisse ({string.format("%.2f", t)} s)`)
						previous = value
					end
				end
			end
		end
	end)

	test("Divin et Limité : rien n'est révélé avant l'ouverture de la porte (2026-12-18)", function()
		for _, rarity in { "Divine", "Limited" } do
			local tl = R.Timeline(rarity)
			local values = R.CounterValues(tl, request(rarity))
			local secretValue = values.paliers[#values.paliers]
			for i = 0, math.ceil(tl.openAt * 30) - 1 do
				local t = i / 30
				local where = `{rarity} ({string.format("%.2f", t)} s)`
				local shown = R.ShownRarity(tl, (R.PalierAt(tl, t)), t)
				True(shown ~= rarity, `{where} : rareté jamais montrée`)
				local state = R.CounterAt(tl, t, values)
				True(state.rarity ~= rarity and state.climbing ~= rarity, `{where} : jamais nommée`)
				True(state.value < secretValue, `{where} : chiffre jamais montré`)
			end
			for _, ev in R.Events(tl) do
				True(ev.at >= tl.openAt or ev.rarity ~= rarity, `{rarity} : repère {ev.name} neutre`)
			end
			sameColor(R.PalierColor(tl, tl.summitAt, 0, false, true), ChestArena.Neutral, `{rarity} : sommet neutre`)
			sameColor(
				R.PalierColor(tl, tl.openAt - 0.01, 0, false, true),
				ChestArena.Neutral,
				`{rarity} : portes neutres`
			)
			sameColor(
				R.PalierColor(tl, tl.revealAt, 0, false, true),
				R.CycleColor(rarity, 0, true),
				`{rarity} : vraie couleur après la porte`
			)
			Equal(R.CounterAt(tl, tl.revealAt, values).rarity, rarity, `{rarity} : nommée à la fin`)
		end
	end)

	test("pistes mixées : le bon morceau au bon instant, sans trou (2026-12-18)", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			local c = tl.sequence == "C"
			local set = ChestArena.Tracks[rarity]
			True(set ~= nil and (set.summit ~= nil) == c, `{rarity} : morceaux`)
			local first = if c then tl.shatterAt else tl.openAt
			local part, at = R.TrackAt(tl, 0)
			Equal(part, "climb", `{rarity} : la montée part à l'appui`)
			Near(at, 0, 1e-9, `{rarity} : depuis le début`)
			Equal((R.TrackAt(tl, first - 0.01)), "climb", `{rarity} : montée jusqu'au bout`)
			local nextPart, nextAt = R.TrackAt(tl, first)
			Equal(nextPart, if c then "summit" else "open", `{rarity} : morceau suivant`)
			Near(nextAt, 0, 1e-9, `{rarity} : depuis son début`)
			if c then
				local door, doorAt = R.TrackAt(tl, tl.doorPick)
				Equal(door, "open", `{rarity} : porte`)
				Near(doorAt, 0, 1e-9, `{rarity} : piste de la porte au choix`)
			end
			-- Passer, lot : l'ouverture seule, l'impact sur l'image.
			for name, short in { passer = R.SkipTimeline(rarity), lot = R.ChainTimeline(rarity, true) } :: any do
				if short.openAt > 0 then
					Equal((R.TrackAt(short, short.openAt - 0.01)), nil, `{rarity} {name} : rien avant`)
				end
				local open, openAt = R.TrackAt(short, short.openAt)
				Equal(open, "open", `{rarity} {name} : ouverture`)
				Near(openAt, if c then tl.openAt - tl.doorPick else 0, 1e-9, `{rarity} {name} : impact calé`)
			end
		end
	end)

	test("compteur : texte lisible « 1 sur 1 234 »", function()
		Equal(R.FormatOneIn(1.43), "1 sur 1", "nombres ronds (17/12)")
		Equal(R.FormatOneIn(4.6), "1 sur 5", "arrondi")
		Equal(
			R.CounterLabel({ value = 1000, rarity = "Mythic", visible = true, final = false, climbing = "Mythic" }),
			"Mythique : 1 sur 1 000",
			"montée : palier atteint"
		)
		Equal(R.FormatOneIn(2), "1 sur 2", "entier sans décimale")
		Equal(R.FormatOneIn(9.96), "1 sur 10")
		Equal(R.FormatOneIn(46), "1 sur 46")
		Equal(R.FormatOneIn(2000), "1 sur 2 000")
		Equal(R.FormatOneIn(1234.4), "1 sur 1 234")
		Equal(R.FormatOneIn(25000), "1 sur 25 000")
		Equal(R.FormatOneIn(1234567), "1 sur 1 234 567")
		Equal(R.FormatOneIn(0.2), "1 sur 1", "jamais sous 1")
		Equal(R.FormatOneIn(INF), ChestArena.Texts.OneInUnknown, "infini : inconnu")
		Equal(R.FormatOneIn(0 / 0), ChestArena.Texts.OneInUnknown, "NaN : inconnu")
	end)

	test(
		"portes : choix pendant 6 s, porte seule ensuite, voisines bornées, le choix ne change pas l'objet",
		function()
			local count = ChestArena.Doors.count
			True(count >= 2 and count <= 3, "2 ou 3 portes")
			for seed = 1, 50 do
				local door = R.AutoDoor(seed, count)
				True(door >= 1 and door <= count, "porte automatique valide")
				Equal(R.AutoDoor(seed, count), door, "déterministe (même graine)")
			end
			Equal(R.StepDoor(1, -1, 3), 1, "bornée à gauche")
			Equal(R.StepDoor(3, 1, 3), 3, "bornée à droite")
			Equal(R.StepDoor(2, 1, 3), 3)
			Equal(R.StepDoor(2, -1, 3), 1)
			for _, rarity in { "Divine", "Limited" } do
				local tl = R.Timeline(rarity)
				local ready = tl.doorsAt + ChestArena.Summit.doorRise
				True(not R.CanPickDoor(tl, ready - 0.01), `{rarity} : pas avant que les portes soient sorties`)
				True(R.CanPickDoor(tl, ready + 0.01), `{rarity} : choix possible`)
				True(not R.CanPickDoor(tl, tl.doorPick), `{rarity} : trop tard (porte seule)`)
				Equal(R.DoorJump(tl, ready - 0.01), 0, "choix impossible : rien ne saute")
				local t = ready + 1
				Near(
					t + R.DoorJump(tl, t),
					tl.doorPick,
					1e-9,
					`{rarity} : un choix rapide saute à l'ouverture prévue`
				)
				-- Le déroulé ne dépend d'aucune porte : la rareté finale est celle du serveur.
				Equal(tl.paliers[#tl.paliers].rarity, rarity)
			end
			Equal(R.Timeline("Epic").doorsAt, INF, "A : aucune porte")
			Equal(R.CanPickDoor(R.Timeline("Epic"), 5), false)
		end
	)

	test(
		"faux bug : coupé tant que le serveur ne marque pas le coffre gratuit ; jamais de « Passer » pendant",
		function()
			Equal(ChestArena.FakeBug.enabled, false, "coupé (le résultat du serveur ne dit pas « gratuit »)")
			for seed = 1, 200 do
				Equal(R.ShouldBug(request("Epic"), seed), false, "coffre payant : jamais")
				Equal(R.ShouldBug(request("Epic", { free = true }), seed), false, "coupé : jamais, même gratuit")
			end
			True(R.ShouldBug(request("Epic"), 1, true), "essai Studio : forcé")
			for _, rarity in ALL do
				local tl = R.BugTimeline(rarity)
				Equal(tl.mode, "Bug")
				contiguous(tl, `{rarity} bug`)
				True(
					tl.trunk.impact < tl.bugAt and tl.bugAt < tl.blackAt and tl.blackAt < tl.openAt,
					`{rarity} : ordre`
				)
				Near(tl.blackAt - tl.bugAt, ChestArena.FakeBug.freeze, 1e-9, `{rarity} : image figée`)
				Near(tl.openAt - tl.blackAt, ChestArena.FakeBug.black, 1e-9, `{rarity} : noir`)
				True(hasPhase(tl, "Glitch") and hasPhase(tl, "Blackout"), `{rarity} : phases du faux bug`)
				Equal(tl.paliers[1].rarity, rarity, `{rarity} : la couleur gagnée éclate d'un coup`)
				for _, ev in R.Events(tl) do
					if ev.name == "Rattle" then
						True(ev.at < tl.bugAt, `{rarity} : aucun tremblement dans l'image figée`)
					end
				end
				local state = {
					t = tl.bugAt + 0.5,
					first = true,
					revealed = false,
					revealedFor = 0,
					more = false,
					mode = tl.mode,
					locked = true,
				}
				Equal(R.SkipAction(state :: any), "Ignore", `{rarity} : « Passer » ignoré pendant le faux bug`)
				Equal(
					R.CounterAt(tl, tl.bugAt + 0.5, R.CounterValues(tl, request(rarity))).visible,
					false,
					"compteur caché"
				)
			end
		end
	)

	test("« Passer » dès 1,5 s ; lot : objet lisible 1,2 s ; dernier coffre : fermeture", function()
		Equal(ChestArena.Skip.availableAt, 1.5)
		local function action(
			t: number,
			first: boolean,
			revealed: boolean,
			revealedFor: number,
			more: boolean,
			mode: any
		)
			return R.SkipAction({
				t = t,
				first = first,
				revealed = revealed,
				revealedFor = revealedFor,
				more = more,
				mode = mode,
			})
		end
		Equal(action(0.2, true, false, 0, false, "Full"), "Ignore", "l'appui qui ouvre ne passe rien")
		Equal(action(1.49, true, false, 0, false, "Full"), "Ignore", "pas avant 1,5 s")
		Equal(action(1.5, true, false, 0, false, "Full"), "Fade", "dès 1,5 s")
		Equal(action(20, true, false, 0, false, "Full"), "Fade", "pendant les portes aussi")
		Equal(action(1.0, true, false, 0, true, "Chain"), "Ignore", "lot : pas avant 1,5 s non plus")
		Equal(action(0.3, false, false, 0, true, "Chain"), "Fade", "lot : coffres suivants, passer tout de suite")
		Equal(action(5, true, false, 0, false, "Skip"), "Ignore", "déjà en fin : rien")
		Equal(action(3, false, true, 0.5, true, "Chain"), "Ignore", "lot : l'objet reste lisible 1,2 s")
		Equal(action(3, false, true, 1.2, true, "Chain"), "Next", "lot : coffre suivant après 1,2 s")
		Equal(action(3, false, true, 0.1, false, "Chain"), "Close", "dernier coffre : fermeture (résumé)")
		Equal(action(9, true, true, 0.1, false, "Full"), "Close", "coffre seul : fermeture")
		for _, rarity in ALL do
			local skip = R.SkipTimeline(rarity)
			contiguous(skip, `{rarity} passer`)
			True(ChestArena.Skip.fade + skip.revealAt < 0.6, `{rarity} : objet < 0,6 s`)
			local chain = R.ChainTimeline(rarity, true)
			contiguous(chain, `{rarity} lot`)
			Near(chain.revealAt, ChestArena.Chain.reveal, 1e-9, `{rarity} : lot, objet à 2,5 s`)
			True(chain.revealAt + ChestArena.Chain.hold <= ChestArena.FastMaxSeconds + 1e-9, `{rarity} : lot ≤ 3,7 s`)
			local fast = R.Timeline(rarity, { fast = true })
			Equal(fast.mode, "Chain", `{rarity} : ouverture rapide = version enchaînée`)
			Equal(R.Timeline(rarity, { short = true }).mode, "Chain", `{rarity} : cinématiques courtes`)
			local nextChest = R.ChainTimeline(rarity, false)
			True(nextChest.trunk.swap > 0, `{rarity} : le coffre suivant redescend`)
		end
	end)

	test("repères : triés, un par palier, fausse fin, brise, portes, ouverture et objet une seule fois", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			local events = R.Events(tl)
			local counts: { [string]: number } = {}
			local previous = -INF
			for _, ev in events do
				True(ev.at >= previous, `{rarity} : repères triés`)
				previous = ev.at
				counts[ev.name] = (counts[ev.name] or 0) + 1
			end
			Equal(counts.Palier, #tl.paliers, `{rarity} : un repère par palier`)
			Equal(counts.Open, 1)
			Equal(counts.Reveal, 1)
			Equal(counts.Impact, 1)
			Equal(counts.Rattle, #tl.trunk.rattles, `{rarity} : tous les tremblements`)
			Equal(counts.FalseEnd ~= nil, tl.sequence ~= "A", `{rarity} : fausse fin selon la séquence`)
			Equal(counts.Shatter ~= nil, tl.sequence == "C", `{rarity} : brise selon la séquence`)
			Equal(counts.DoorAuto ~= nil, tl.sequence == "C", `{rarity} : porte automatique selon la séquence`)
		end
		local span, alpha = R.PhaseAt(R.Timeline("Epic"), 0)
		Equal(span.phase, "Enter")
		Near(alpha, 0, 1e-9)
		local tl = R.Timeline("Legendary")
		Equal(R.PhaseAt(tl, (tl.falseEnd + tl.falseEndUntil) / 2).phase, "FalseEnd")
		Equal(R.PhaseAt(tl, tl.revealAt + 50).phase, "Reveal")
		Equal(R.SpanOf(tl, "Climb") ~= nil, true)
	end)

	test("Réduire les mouvements : fondus au noir aux changements de plan, rien ailleurs", function()
		local fade = ChestArena.ReducedCut.fade
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			for k = 0, 100 do
				Equal(R.ReducedVeil(tl, k * 0.4, false), 0, `{rarity} : complet, aucun voile`)
			end
			local cuts = { tl.openAt }
			if tl.doorsAt < INF then
				table.insert(cuts, tl.doorsAt)
			end
			for _, at in cuts do
				Near(R.ReducedVeil(tl, at, true), 1, 1e-9, `{rarity} réduit : noir au changement de plan ({at} s)`)
				Equal(R.ReducedVeil(tl, at - fade - 0.01, true), 0, `{rarity} réduit : clair avant`)
				Equal(R.ReducedVeil(tl, at + fade + 0.01, true), 0, `{rarity} réduit : clair après`)
				True(R.ReducedVeil(tl, at - fade / 2, true) > 0, `{rarity} réduit : fondu, pas une coupe`)
			end
			Near(R.ReducedVeil(tl, tl.revealAt, true), 0, 1e-9, `{rarity} réduit : objet lisible, sans voile`)
		end
		local pose = R.TrunkPose(R.Timeline("Epic").trunk, R.Timeline("Epic").trunk.rattles[3] + 0.05, true)
		Equal(pose.rz, 0, "mouvements réduits : aucun tremblement")
	end)

	test("vibrations recalées sur la durée réelle des plans ; une par palier, plus forte au rang", function()
		for _, key in { "Surge", "Shatter" } do
			local spec = ChestArena.HapticRamps[key]
			local ramp = R.HapticRamp(key, 1.5)
			local expected = math.clamp(1.5, spec.minSeconds, spec.maxSeconds)
			Equal(#ramp, math.max(1, math.floor(expected * 10 + 0.5)), `{key} : une impulsion par 100 ms`)
			Near(ramp[1].intensity, spec.from, 1e-9)
			Near(ramp[#ramp].intensity, spec.to, 1e-9)
		end
		Equal(#R.HapticRamp("Inconnue", 1), 0, "rampe inconnue : rien")
		Equal(#R.HapticRamp("Surge", 0 / 0), math.floor(ChestArena.HapticRamps.Surge.minSeconds * 10 + 0.5), "NaN")
		for _, key in { "Palier", "Restart", "DoorPick", "DoorMove", "SummitWave", "BugBlack", "Impact" } do
			True(ChestArena.Haptics[key] ~= nil, `vibration {key}`)
		end
		local divine = ChestArena.BurstHaptic.Divine[1].intensity
		True(divine >= ChestArena.BurstHaptic.Common[1].intensity, "ouverture : plus forte pour les plus rares")
	end)

	test("sons : 6 emplacements, vides = silence, chaque moment relié ; aucun son provisoire", function()
		for _, name in { "Ice", "Tick", "Drop", "Whoosh", "Lid", "Ding" } do
			local slot = ChestArena.SoundSlots[name]
			True(slot ~= nil, `emplacement {name}`)
			True(typeof(slot.id) == "string", `emplacement {name} : identifiant (vide permis)`)
		end
		local used: { [string]: boolean } = {}
		for key, spec in ChestArena.Sounds do
			Equal(spec.tone, "", `{key} : aucun son provisoire de l'interface`)
			local slotName = spec.slot
			if slotName then
				used[slotName] = true
				local slot = ChestArena.SoundSlots[slotName]
				local expected = if spec.id ~= "" then spec.id else slot.id
				Equal(R.SoundId(key), expected, `{key} : fichier de son emplacement`)
			elseif spec.id == "" then
				Equal(R.SoundId(key), "", `{key} : silence`)
			end
		end
		for name in ChestArena.SoundSlots do
			True(used[name] == true, `emplacement {name} utilisé par au moins un moment`)
		end
		Equal(R.SoundId("Inconnu"), "", "moment inconnu : silence")
		for _, key in { "WhooshIn", "IceCrack", "ChestDrop", "LidBurst", "CounterTick", "Palier", "DoorPick" } do
			True(ChestArena.Sounds[key].slot ~= nil, `{key} : relié à un emplacement`)
		end
	end)

	test("gros plan : l'objet SEUL, au-dessus du coffre ouvert qui sort du cadre, ≈ 1/3 de la hauteur", function()
		local c = ChestArena.Camera
		local spot = ChestArena.Markers.ChestSpot
		local toward = ChestArena.Markers.CameraZoom.Position
		local half = math.tan(math.rad(c.heroFov) / 2)
		local measured = {
			Common = { 4.95, 4.00, 3.58, 4.04 },
			Rare = { 5.20, 4.23, 3.67, 4.19 },
			Epic = { 5.75, 4.65, 4.08, 4.53 },
			Legendary = { 6.16, 5.27, 4.25, 4.83 },
			Mythic = { 7.26, 5.74, 5.16, 5.26 },
			Divine = { 8.44, 6.39, 4.54, 5.72 },
			Limited = { 6.84, 6.08, 4.75, 5.65 },
		}
		for _, rarity in ALL do
			local m = measured[rarity]
			local metrics: any = {
				size = Vector3.new(m[1], m[2], m[3]),
				reach = 0,
				top = m[2] + 2.5,
				bottom = 0,
				back = m[4],
				scale = 1,
			}
			local item = R.HeroPoint(spot, metrics)
			True(item.Y > spot.Position.Y + metrics.top, `{rarity} : objet au-dessus du couvercle ouvert`)
			local eye = R.HeroEye(item, toward, c.heroDistance, c.heroBelow)
			True(eye.Y < item.Y, `{rarity} : légère contre-plongée`)
			local frame = R.RevealFrame(eye, item, c.heroFov)
			local rel = frame:PointToObjectSpace(item)
			Near((rel.Y / -rel.Z) / (2 * half), ChestArena.Reveal.AboveCenter, 0.01, `{rarity} : un peu au-dessus`)
			local lid = frame:PointToObjectSpace(spot:PointToWorldSpace(Vector3.new(0, metrics.top, 0)))
			True(lid.Y / -lid.Z < -half, `{rarity} : le coffre sort du cadre (objet seul)`)
			local dist = (eye - item).Magnitude
			local share = R.RevealItemSize(dist, c.heroFov) / (2 * dist * half)
			True(share >= 0.3 and share <= 0.4, `{rarity} : objet ≈ 1/3 de la hauteur ({share})`)
		end
		local tl = R.Timeline("Epic")
		Equal(R.RiseAt(tl, tl.openAt - 0.01), 0, "l'objet sort à l'ouverture")
		Near(R.RiseAt(tl, tl.riseEnd), 1, 1e-9, "à sa place avant d'être nommé")
		True(tl.riseEnd <= tl.revealAt, "monté avant la révélation")
	end)

	test(
		"coffre du genre acheté (DEC-160 point 2) : jamais la rareté gagnée ; grotte en glace au départ",
		function()
			local epic = { winner = { rarity = "Epic" }, kind = "Pine" }
			Equal(R.ChestRarity(epic :: any, "Winner"), "Epic", "ancien réglage : rareté de l'objet gagné")
			Equal(R.ChestRarity(epic :: any), "Common", "genre : pin = bois (réglage Kind par défaut)")
			Equal(
				R.ChestRarity({ winner = { rarity = "Epic" }, kind = "Glow", ice = "Legendary" } :: any, "Kind"),
				"Legendary",
				"coffre de glace : son plancher"
			)
			Equal(
				R.ChestRarity({ winner = { rarity = "Rare" }, chestRarity = "Mythic" } :: any, "Kind"),
				"Mythic",
				"demandé"
			)
			for _, rarity in ALL do
				for kind, expected in ChestArena.KindChest do
					Equal(
						R.ChestRarity({ winner = { rarity = rarity }, kind = kind } :: any, "Kind"),
						expected,
						`{kind} gagne {rarity} : même coffre quelle que soit la rareté gagnée`
					)
				end
				Equal(R.ChestRarity({ winner = { rarity = rarity } } :: any), ChestArena.KindChestDefault, "sans genre")
			end
			Equal(R.Look({ winner = { rarity = "Epic" } } :: any, "Epic"), "Ice")
			Equal(R.Look({ winner = { rarity = "Epic" } } :: any, "Limited"), "Obsidian", "coffre Limited = obsidienne")
			Equal(R.Look({ winner = { rarity = "Limited" } } :: any, "Divine"), "Ice", "objet Limited : glace")
			Equal(R.Look({ winner = { rarity = "Limited" }, look = "Ice" } :: any, "Limited"), "Ice", "demandé")
		end
	)

	test("éclairage de la grotte retenu (pas d'image blanche) ; sommet clair ; aucune brume dans la grotte", function()
		local light = ChestArena.Lighting
		True(light.ExposureCompensation <= 0, "exposition baissée")
		True(
			light.BloomThreshold >= 1.5 and light.BloomIntensity <= 0.35,
			"Bloom retenu (seuil haut, intensité basse)"
		)
		True(light.Ambient.R + light.Ambient.G + light.Ambient.B < 0.6, "ambiance sombre (noir autour)")
		True(light.RarityLightScale > 0 and light.RarityLightScale < 1, "lumières de rareté retenues")
		local neon = R.NeonColor(ChestArena.RarityGlow.Mythic)
		local base = ChestArena.RarityGlow.Mythic
		Near(neon.R / base.R, light.RarityNeonScale, 1e-6)
		True(neon.R < base.R, "Neon : même teinte, plus sombre")
		local c = ChestArena.ClimbLight
		True(c.tintMax < 0.6, "la couleur domine sans tout saturer")
		True(c.levelStart > c.dark and c.levelStep > 0, "chaque palier plus lumineux que la tension")
		True(c.softBlend > c.blend, "Réduire les flashs : passages plus lents")
		True(ChestArena.Sky.Brightness > light.Brightness, "sommet : plein jour")
		True(ChestArena.Sky.ClockTime > 6 and ChestArena.Sky.ClockTime < 18, "sommet : soleil levé")
	end)

	test(
		"brillance du coffre : visible dès la pose, plus forte à l'ouverture ; rien pendant la chute ni l'envol",
		function()
			local tr = R.Timeline("Epic").trunk
			local b = ChestArena.AuraBudget
			local before = R.AuraPhase(tr, tr.impact - 0.05)
			Equal(before.posed, 0, "en chute : rien")
			Equal(before.open, 0)
			local posed = R.AuraPhase(tr, tr.impact + b.settle + 0.01)
			Near(posed.posed, 1, 1e-9, "posé")
			Equal(posed.open, 0, "fermé")
			local open = R.AuraPhase(tr, tr.lid + b.openRamp + 0.01)
			Near(open.open, 1, 1e-9, "ouvert")
			local soft = R.AuraPhase(tr, tr.lid + b.openRamp, true)
			True(soft.open < 1, "Réduire les flashs : montée plus douce")
			local chain = R.ChainTimeline("Epic", false).trunk
			local flying = R.AuraPhase(chain, chain.swap * 0.5)
			Equal(flying.posed, 0, "lot : rien pendant l'envol")
			local skip = R.SkipTimeline("Epic").trunk
			Near(R.AuraPhase(skip, b.openRamp + 0.01).open, 1, 1e-9, "Passer : coffre ouvert tout de suite")
			Equal(R.AuraPhase(R.Timeline("Divine").trunk, 30).open, 0, "C : le coffre reste fermé")
		end
	)

	test("révélation : lumière d'appoint et pièces Neon assombries, montée douce dès l'ouverture", function()
		local tl = R.Timeline("Legendary")
		local light = ChestArena.RevealLight
		Equal(R.RevealLevel(tl, tl.openAt - 0.01), 0, "avant l'ouverture : rien")
		Equal(R.RevealLevel(tl, tl.openAt), 0, "départ à 0 (aucun saut)")
		local mid = R.RevealLevel(tl, tl.openAt + light.ramp / 2)
		True(mid > 0 and mid < 1, "montée progressive")
		Near(R.RevealLevel(tl, tl.openAt + light.ramp), 1, 1e-9, "plein après la montée")
		True(light.neonDim >= 0.4 and light.neonDim <= 0.5, "Neon assombri de 40 à 50 %")
		local green = Color3.fromRGB(96, 186, 96)
		Near(R.RevealDim(green, 1).G, green.G * (1 - light.neonDim), 1e-6, "assombri")
		Equal(R.RevealDim(green, 0), green, "hors révélation : couleur d'origine")
		True(light.brightness > 0 and light.brightness <= 2, "lumière d'appoint faible")
	end)

	test("look obsidienne : couleurs en texte hexadécimal (finition de l'Art) ou en Color3 (greybox)", function()
		Equal(R.LookColor("1A1622"), Color3.fromHex("1A1622"), "texte de la finition")
		Equal(R.LookColor("#9b5cff"), Color3.fromHex("9B5CFF"), "dièse et minuscules")
		local c = Color3.fromRGB(10, 20, 30)
		Equal(R.LookColor(c), c, "Color3 de la greybox")
		Nil(R.LookColor("1A16"), "trop court")
		Nil(R.LookColor("ZZZZZZ"), "pas hexadécimal")
		Nil(R.LookColor(0x1A1622), "nombre refusé")
		Nil(R.LookColor(nil), "absent")
		-- Pièce Shell de la grotte (fiche : Glass #1A1622, reflet 0,10 en obsidienne), telle que la finition la pose.
		local shell = R.LookFromAttributes("1A1622", "Glass", 0, 0.1)
		True(shell ~= nil, "Shell : look obsidienne lu depuis les attributs de l'Art")
		local s = shell :: ChestArenaRules.LookState
		Equal(s.color, Color3.fromHex("1A1622"))
		Equal(s.material, Enum.Material.Glass)
		Equal(s.transparency, 0)
		Equal(s.reflectance, 0.1)
		local drift = R.LookFromAttributes("2E2838", Enum.Material.Slate, nil, nil) :: ChestArenaRules.LookState
		Equal(drift.material, Enum.Material.Slate, "EnumItem accepté")
		Nil(drift.transparency, "transparence absente = inchangée")
		Nil(
			(R.LookFromAttributes("2E2838", "PasUneMatiere", 2, 0 / 0) :: ChestArenaRules.LookState).material,
			"matière inconnue"
		)
		Equal(
			(R.LookFromAttributes("2E2838", nil, 2, nil) :: ChestArenaRules.LookState).transparency,
			1,
			"bornée à 1"
		)
		Nil((R.LookFromAttributes("2E2838", nil, nil, 0 / 0) :: ChestArenaRules.LookState).reflectance, "NaN refusé")
		Nil(R.LookFromAttributes(nil, "Glass", 0, 0), "sans couleur : pas de look")
	end)

	test(
		"mouvements du coffre : chute depuis le haut, couvercle à 105° après l'ouverture, boucle de l'attente",
		function()
			for _, rarity in CHEST_RARITIES do
				local motion = R.MotionFor(rarity)
				local start = R.SampleClip(motion.land, 0)
				Near(start.py, motion.land.samples[1][3], 1e-9, `{rarity} : départ de la chute`)
				True(start.py > 6 and start.py < 9, `{rarity} : chute de 6,9 à 8,4 studs (fiche de l'Art)`)
				local landed = R.SampleClip(motion.land, motion.land.duration)
				Near(landed.py, 0, 1e-6, `{rarity} : posé`)
				local opened = R.SampleClip(motion.open, motion.open.duration + 1)
				Near(opened.lid, ChestArenaMotion.LidOpenDeg, 0.5, `{rarity} : couvercle ouvert`)
				local idle = motion.idle
				local last = idle.samples[#idle.samples][1]
				local a = R.SampleClip(idle, 0.4)
				local b = R.SampleClip(idle, last + 0.4)
				Near(a.py, b.py, 1e-9, `{rarity} : attente en boucle`)
				Equal(
					table.concat(R.EventsBetween(motion.open, -1, motion.open.duration), ","),
					"Rattle,LidBurst,LightOn,Land,Done",
					`{rarity} : événements de l'ouverture`
				)
			end
			-- Interpolation entre deux échantillons, et mouvements réduits (secousses retirées, couvercle gardé).
			local open = R.MotionFor("Epic").open
			local s1, s2 = open.samples[20], open.samples[21]
			local mid = R.SampleClip(open, (s1[1] + s2[1]) / 2)
			Near(mid.lid, (s1[8] + s2[8]) / 2, 1e-6)
			local reduced = R.SampleClip(open, s1[1], true)
			Equal(reduced.rz, 0)
			Equal(reduced.ry, 0)
			Near(reduced.lid, s1[8], 1e-9)
		end
	)

	test("particules : budget par rareté, réduites, coupées, plafonnées", function()
		Equal(R.ParticleCount("Mythic", 2, false), 0, "effets désactivés")
		True(R.ParticleCount("Mythic", 1, false) < R.ParticleCount("Mythic", 0, false), "effets réduits")
		True(R.ParticleCount("Mythic", 0, true) < R.ParticleCount("Mythic", 0, false), "mode performance")
		True(R.ParticleCount("Divine", 0, false) > R.ParticleCount("Common", 0, false), "plus rare, plus d'étincelles")
		for _, rarity in CHEST_RARITIES do
			True(R.ParticleCount(rarity, 0, false) <= ChestArena.Particles.maxBurst, `{rarity} plafonné`)
		end
	end)

	test("teintes : couleur fixe hors Divin et Limited ; cycle figé si mouvements réduits", function()
		Equal(R.CycleColor("Epic", 3), ChestArena.RarityGlow.Epic)
		local cycle = ChestArena.Cycles.Divine
		Equal(R.CycleColor("Divine", 1.7, true), cycle.colors[1])
		Equal(R.CycleColor("Divine", 0), cycle.colors[1])
		True(R.CycleColor("Divine", cycle.period / #cycle.colors / 2) ~= cycle.colors[1], "le cycle avance")
	end)

	test(
		"Révélation (Play du 2026-12-10) : objet gagné à taille raisonnable, un peu au-dessus du centre",
		function()
			local cfg = ChestArena.Reveal
			local fov = ChestArena.Fov.Zoom
			local half = math.tan(math.rad(fov) / 2)
			-- Repères de secours : caméra de zoom à ≈ 5 studs de l'objet du socle de devant.
			local eye = ChestArena.Markers.CameraZoom.Position
			local item = Vector3.new(0, 4.85, -10)
			local d = (item - eye).Magnitude
			local size = R.RevealItemSize(d, fov)
			Near(size / (2 * d * half), cfg.ScreenHeight, 1e-6, "part de la hauteur de l'image")
			True(size < ChestArena.ItemSize, `réduit ({size} < {ChestArena.ItemSize} studs)`)
			Equal(R.RevealItemSize(1000, fov), ChestArena.ItemSize, "jamais plus grand qu'au repos")
			Equal(R.RevealItemSize(0.01, fov), math.min(cfg.MinItemStuds, ChestArena.ItemSize), "taille minimale")
			Equal(R.RevealItemSize(0 / 0, fov), ChestArena.ItemSize, "NaN : taille de repos")
			Equal(R.RevealItemSize(d, 0), ChestArena.ItemSize, "champ nul : taille de repos")
			local frame = R.RevealFrame(eye, item, fov)
			Near((frame.Position - eye).Magnitude, 0, 1e-3, "la caméra reste au repère de l'Art")
			local rel = frame:PointToObjectSpace(item)
			True(rel.Z < 0, "objet devant la caméra")
			Near((rel.Y / -rel.Z) / (2 * half), cfg.AboveCenter, 0.01, "au-dessus du centre")
			Near(rel.X, 0, 1e-3, "centré en largeur")
			local top = (rel.Y / -rel.Z) / (2 * half) + cfg.ScreenHeight / 2
			True(top < 0.5, "entièrement dans l'image (haut)")
			local same = R.RevealFrame(eye, eye, fov)
			Near((same.Position - eye).Magnitude, 0, 1e-3, "objet sur l'œil : aucune erreur")
		end
	)
	test("ArenaLight (QA 2, S3-14) : écriture d'un effet du monde pendant la scène", function()
		Equal(ChestArenaRules.EffectWrite(false, false, false), "Write", "hors scène : écriture directe")
		Equal(ChestArenaRules.EffectWrite(false, true, false), "Write")
		Equal(
			ChestArenaRules.EffectWrite(true, true, false),
			"Record",
			"effet suivi : souhait noté (allumer OU éteindre)"
		)
		Equal(ChestArenaRules.EffectWrite(true, false, false), "SilenceRecord", "effet nouveau : éteint puis noté")
		Equal(ChestArenaRules.EffectWrite(true, true, true), "Write", "effet propre de l'arène : jamais touché")
	end)

	test(
		"QA S3-27 : invites coupées par raisons CUMULÉES ; rendues seulement quand la dernière raison tombe",
		function()
			local applied: { boolean } = {}
			local gate = ReasonGate.new(function(blocked: boolean)
				table.insert(applied, blocked)
			end)
			True(not gate:IsBlocked())
			True(gate:Set("ChestArena", true), "coupé")
			True(not gate:Set("Cinematic", true), "2e raison : rien ne change")
			True(not gate:Set("ChestArena", false), "l'arène finit : la cinématique garde les invites coupées")
			True(gate:IsBlocked())
			True(gate:Has("Cinematic") and not gate:Has("ChestArena"))
			True(gate:Set("Cinematic", false), "dernière raison levée : rendu")
			True(not gate:IsBlocked())
			Equal(#applied, 2, "un seul effet par changement")
			Equal(applied[1], true)
			Equal(applied[2], false)
			True(not gate:Set("", true), "raison vide ignorée")
			True(not gate:Set("ChestArena", false), "levée en double : sans effet")
			Equal(gate:Count(), 0)
		end
	)
	test("Planche du 2026-12-11 : médaillon de glace de repli, jamais le paquet cadeau générique", function()
		local known = { Sled = true, Bench = true, Gift = true }
		local function has(key: string?): boolean
			return key ~= nil and known[key] == true
		end
		local content, value = R.MedallionFace({ rarity = "Epic", image = "rbxassetid://1", icon = "Sled" }, has)
		Equal(content, "Image")
		Equal(value, "rbxassetid://1")
		content, value = R.MedallionFace({ rarity = "Epic", icon = "Sled" }, has)
		Equal(content, "Icon")
		Equal(value, "Sled")
		content, value = R.MedallionFace({ rarity = "Epic", icon = "Unknown", category = "Bench" }, has)
		Equal(content, "Icon", "catégorie connue")
		Equal(value, "Bench")
		content, value = R.MedallionFace({ rarity = "Epic", category = "Decor" }, has)
		Equal(content, "Core", "ni image ni icône connue : cœur de la rareté")
		Nil(value)
		content = R.MedallionFace({ rarity = "Epic", icon = "Gift" }, has)
		Equal(content, "Core", "jamais le paquet cadeau générique")
		content = R.MedallionFace({ rarity = "Epic", image = "" }, has)
		Equal(content, "Core", "image vide")
		Equal((R.MedallionFace(nil, has)), "Core", "objet absent")
		local m = ChestArena.Medallion
		True(m.diameter > 0 and m.diameter <= ChestArena.ItemSize, "médaillon plus petit que l'ancienne carte")
		True(m.tint > 0 and m.tint < 0.5, "glace teintée de la rareté, encore glace")
		True(m.core > 0 and m.core < m.diameter, "cœur dans le médaillon")
	end)

	test("Planche du 2026-12-11 : écrans gardés quand l'arène cache le HUD", function()
		for _, name in { "MET_ChestArenaOverlay", "MET_ChestArenaSkip", "MET_RarityReveal", "MET_RarityRevealVeil" } do
			True(table.find(ChestArena.HudKeep, name) ~= nil, `{name} gardé`)
		end
		for _, name in ChestArena.HudKeep do
			True(string.sub(name, 1, 4) == "MET_", `{name} : écran du jeu`)
			True(name ~= "MET_Hud", "le HUD n'est jamais gardé")
		end
	end)

	test(
		"DEC-160 point 6 : peau du coffre ACHETÉ (boutique, Marcel, cadeaux, défaut), jamais la rareté gagnée",
		function()
			Equal(ChestArena.Assets.RarityChests, "RarityChests", "MET_Assets.RarityChests.<Rareté>")
			local shop = { Pine = "Common", Alpine = "Rare", Summit = "Epic", Glow = "Legendary" }
			for kind, expected in shop do
				Equal(ChestArena.KindChest[kind], expected, `boutique : {kind} = {expected}`)
				for _, rarity in ALL do
					Equal(
						R.ChestRarity({ winner = { rarity = rarity }, kind = kind } :: any, "Kind"),
						expected,
						`{kind} gagne {rarity}`
					)
				end
			end
			-- Coffre de Marcel (EarlyMoments.Chest.IceFloor) et coffres de glace des cadeaux (FirstGiftIce) : leur plancher.
			local marcel = EarlyMoments.Chest.IceFloor
			Equal(
				R.ChestRarity({ winner = { rarity = "Divine" }, ice = marcel } :: any, "Kind"),
				marcel,
				"coffre de Marcel"
			)
			for n = 2, 3 do
				local floor = EconomyShop.FirstGiftIce[n]
				if floor then
					Equal(
						R.ChestRarity({ winner = { rarity = "Mythic" }, ice = floor } :: any, "Kind"),
						floor,
						`cadeau {n}`
					)
				end
			end
			Equal(R.ChestRarity({ winner = { rarity = "Divine" } } :: any), "Common", "sans coffre acheté : Commun")
			Equal(
				R.ChestRarity({ winner = { rarity = "Divine" }, kind = "Inconnu" } :: any, "Kind"),
				"Common",
				"genre inconnu"
			)
			Equal(ChestArena.KindChestDefault, "Common")
			-- 2026-12-18 (créateur) : réglage en vigueur, on commence toujours par un coffre Commun.
			for _, rarity in ALL do
				Equal(
					R.ChestRarity({ winner = { rarity = rarity }, kind = "Alpine", ice = marcel } :: any),
					"Common",
					`{rarity} : coffre Commun au départ`
				)
			end
		end
	)

	test("Coffres par rareté : balayage du couvercle (charnière, ouverture vers l'arrière)", function()
		-- Couvercle de 4 × 1 × 3 studs, charnière à (0 ; 3 ; 1,5), bord avant vers -Z : coins dans le repère de la charnière.
		local corners = {}
		for _, x in { -2, 2 } do
			for _, y in { 0, 1 } do
				for _, z in { -3, 0 } do
					table.insert(corners, Vector3.new(x, y, z))
				end
			end
		end
		local hinge = CFrame.new(0, 3, 1.5)
		local reach, top, bottom = R.LidSweep(hinge, corners, 90, 2)
		Near(top, 6, 1e-6, "à 90° le bord avant monte de 3 studs au-dessus de la charnière")
		Near(bottom, 3, 1e-6, "jamais sous la charnière jusqu'à 90°")
		Near(reach, math.sqrt(4 + 2.5 * 2.5), 1e-6, "le dessus du couvercle recule derrière la charnière")
		local r0 = R.LidSweep(hinge, corners, 0, 4)
		Near(r0, math.sqrt(4 + 1.5 * 1.5), 1e-6, "fermé : coin de la boîte")
		local far = R.LidSweep(hinge, corners, 115.5, 12)
		True(far > reach, "le dépassement de l'OutBack recule encore")
		local _, _, _, back = R.LidSweep(hinge, corners, 90, 2)
		Near(back, 2.5, 1e-6, "à 90° le dessus du couvercle passe 1 stud derrière la charnière")
		local none = R.LidSweep(hinge, {}, 105, 12)
		Equal(none, 0, "sans couvercle : rien")
	end)

	test(
		"Coffres par rareté : les 7 tailles mesurées tiennent sans réduction ; un coffre géant est réduit",
		function()
			-- Fiche docs/reports/import-coffres-rarete-2026-12-11.md : taille X × Y × Z et recul maximal du couvercle.
			local measured = {
				Common = { 4.95, 4.00, 3.58, 4.04 },
				Rare = { 5.20, 4.23, 3.67, 4.19 },
				Epic = { 5.75, 4.65, 4.08, 4.53 },
				Legendary = { 6.16, 5.27, 4.25, 4.83 },
				Mythic = { 7.26, 5.74, 5.16, 5.26 },
				Divine = { 8.44, 6.39, 4.54, 5.72 },
				Limited = { 6.84, 6.08, 4.75, 5.65 },
			}
			local fit = ChestArena.ChestFit
			for rarity, m in measured do
				local size = Vector3.new(m[1], m[2], m[3])
				-- Majorant : demi-largeur et recul maximal au même coin ; haut du couvercle ouvert ≈ haut fermé + 2,5.
				local reach = math.sqrt((m[1] / 2) ^ 2 + m[4] ^ 2)
				True(reach < fit.maxReach, `{rarity} : loin des socles ({reach})`)
				Equal(R.ChestFitScale(size, reach, m[2] + 2.5), 1, `{rarity} : taille de l'Art`)
			end
			-- Socles du cercle : rayon 10, socle de 3,0 × 2,6 studs (demi-diagonale ≈ 2).
			True(fit.maxReach <= ChestArena.RingRadius - math.sqrt(1.5 ^ 2 + 1.3 ^ 2), "marge des socles")
			local k = R.ChestFitScale(Vector3.new(14, 4, 4), 12, 6)
			True(k < 1 and k >= fit.minScale, "trop large : réduit, jamais sous minScale")
			Near(
				R.ChestFitScale(Vector3.new(4, 4, 4), 4, 20),
				math.max(fit.minScale, fit.maxTop / 20),
				1e-9,
				"trop haut"
			)
		end
	)

	test(
		"Coffres par rareté : CameraChest voit tout le coffre (socle au couvercle ouvert) en 16:9 et 1734 × 584",
		function()
			-- Play du 2026-12-11 : coffre qui remplissait l'image, bas de la caisse coupé. Fiche des 7 peaux :
			-- X × Y × Z, recul du couvercle ; haut du couvercle ouvert ≈ haut fermé + 2,5 (majorant).
			local measured = {
				Common = { 4.95, 4.00, 3.58, 4.04 },
				Rare = { 5.20, 4.23, 3.67, 4.19 },
				Epic = { 5.75, 4.65, 4.08, 4.53 },
				Legendary = { 6.16, 5.27, 4.25, 4.83 },
				Mythic = { 7.26, 5.74, 5.16, 5.26 },
				Divine = { 8.44, 6.39, 4.54, 5.72 },
				Limited = { 6.84, 6.08, 4.75, 5.65 },
			}
			local base = ChestArena.Markers.CameraChest
			local spot = ChestArena.Markers.ChestSpot
			local cam = ChestArena.Camera
			local tanV = math.tan(math.rad(cam.approachFov - cam.lidKick) / 2) -- champ le plus serré du plan
			local function metricsOf(m: { number }): any
				return {
					size = Vector3.new(m[1], m[2], m[3]),
					reach = 0,
					top = m[2] + 2.5,
					bottom = 0,
					back = m[4],
					scale = 1,
				}
			end
			local function worst(view: CFrame, metrics: any, aspect: number): number
				local lo, hi = R.ChestBounds(metrics)
				local w = 0
				for _, x in { lo.X, hi.X } do
					for _, y in { lo.Y, hi.Y } do
						for _, z in { lo.Z, hi.Z } do
							local p = view:PointToObjectSpace(spot:PointToWorldSpace(Vector3.new(x, y, z)))
							local depth = -p.Z
							True(depth > 0, "coin devant la caméra")
							w = math.max(w, math.abs(p.Y) / depth / tanV, math.abs(p.X) / depth / (tanV * aspect))
						end
					end
				end
				return w
			end
			local d0 = (base.Position - spot.Position).Magnitude
			local previous = 0
			for _, rarity in ALL do
				local metrics = metricsOf(measured[rarity])
				for _, aspect in { 16 / 9, 1734 / 584, 4 / 3 } do
					local view = R.ChestView(base, spot, metrics, aspect)
					local w = worst(view, metrics, aspect)
					True(
						w <= ChestArena.ChestFit.fill + 0.02,
						`{rarity} ({aspect}) : coffre entier dans le cadre ({w})`
					)
					True(w >= 0.5, `{rarity} ({aspect}) : coffre encore grand à l'image ({w})`)
					Near(view.LookVector:Dot(base.LookVector), 1, 1e-6, "même direction de visée")
					local d = (view.Position - spot.Position).Magnitude
					True(d >= d0 * 0.95, `{rarity} : jamais plus près que CameraChest`)
					True(d <= d0 + ChestArena.ChestFit.maxPull + 3, `{rarity} : recul borné`)
					True(view.Position.Z > -30 and view.Position.Y < 20, `{rarity} : caméra dans la grotte`)
				end
				-- Aucun format inconnu : cadré comme du 16:9.
				True(R.ChestView(base, spot, metrics, nil) == R.ChestView(base, spot, metrics, 16 / 9), "format absent")
				local d = (R.ChestView(base, spot, metrics, 16 / 9).Position - spot.Position).Magnitude
				if rarity == "Divine" then
					True(d >= previous, "Divin : le plus grand recul")
				end
				previous = math.max(previous, d)
			end
		end
	)
	test("Brillance : échelle par rareté (créateur), budget, réglages", function()
		local A = ChestArena.Aura
		for _, rarity in ALL do
			True(A[rarity] ~= nil, `brillance {rarity}`)
			Equal(A[rarity].layers[1].name, "Glint", `{rarity} : scintillement des ferrures`)
			Equal(A[rarity].layers[1].source, "Metal")
		end
		Nil(A.Common.glow, "Commun : pas d'aura")
		Nil(A.Rare.glow, "Rare : pas d'aura")
		Nil(A.Epic.glow, "Épique : étincelles seulement")
		True(#A.Epic.layers >= 2, "Épique : quelques étincelles")
		for _, rarity in { "Legendary", "Mythic", "Divine", "Limited" } do
			True(A[rarity].glow ~= nil, `{rarity} : aura`)
			True(#A[rarity].layers >= 2, `{rarity} : particules propres`)
		end
		local legendaryGlow = A.Legendary.glow :: any
		local mythicGlow = A.Mythic.glow :: any
		local limitedGlow = A.Limited.glow :: any
		True(mythicGlow.depth > legendaryGlow.depth, "Mythique : aura PULSÉE")
		True(A.Divine.rays ~= nil, "Divin : rayons doux")
		Nil(A.Legendary.rays, "rayons : Divin seulement")
		True(limitedGlow.outlineTransparency <= 0.2, "Limited : contour lumineux")
		True(limitedGlow.fill.R < 0.2 and limitedGlow.fill.G < 0.2, "Limited : aura sombre")
		local full = { posed = 1, open = 1 }
		for _, rarity in ALL do
			local spec = A[rarity]
			local function alive(rates: { number }): number
				local sum = 0
				for index, l in spec.layers do
					sum += rates[index] * (l.lifeMin + l.lifeMax) / 2
				end
				return sum
			end
			local rates = R.AuraRates(spec, full, 0, false, false)
			True(alive(rates) <= ChestArena.AuraBudget.maxAlive + 1e-9, `{rarity} : budget`)
			True(alive(R.AuraRates(spec, full, 1, false, false)) < alive(rates), `{rarity} : effets réduits`)
			True(alive(R.AuraRates(spec, full, 0, true, false)) < alive(rates), `{rarity} : qualité basse`)
			True(alive(R.AuraRates(spec, { posed = 1, open = 0 }, 0, false, false)) <= alive(rates), "posé <= ouvert")
			Equal(alive(R.AuraRates(spec, full, 2, false, false)), 0, `{rarity} : effets désactivés`)
			Equal(alive(R.AuraRates(spec, full, 0, false, true)), 0, `{rarity} : mouvements réduits`)
			Equal(alive(R.AuraRates(spec, { posed = 0, open = 0 }, 0, false, false)), 0, `{rarity} : en chute`)
		end
		-- Plafond : une couche démesurée est ramenée au budget.
		local huge = table.clone(A.Common.layers[1]) :: any
		huge.idle, huge.open = 500, 500
		local capped = R.AuraRates({ layers = { huge } } :: any, full, 0, false, false)
		Near(capped[1] * (huge.lifeMin + huge.lifeMax) / 2, ChestArena.AuraBudget.maxAlive, 1e-6, "plafonné")
	end)

	test(
		"Brillance : aura (Highlight) qui pulse doucement ; figée si mouvements réduits ; douce sans flashs",
		function()
			local g = ChestArena.Aura.Mythic.glow :: any
			local fill0, out0 = R.AuraGlow(g, { posed = 0, open = 0 }, 1)
			Equal(fill0, 1, "avant la pose : invisible")
			Equal(out0, 1)
			local idleFill, idleOut = R.AuraGlow(g, { posed = 1, open = 0 }, g.period / 2)
			local openFill, openOut = R.AuraGlow(g, { posed = 1, open = 1 }, g.period / 2)
			True(openOut < idleOut, "contour plus fort à l'ouverture")
			Equal(openFill, idleFill, "voile constant (les matières restent lisibles)")
			local function range(soft: boolean?, reduced: boolean?): number
				local lo, hi = math.huge, -math.huge
				for index = 0, 40 do
					local _, f = R.AuraGlow(g, { posed = 1, open = 1 }, g.period * index / 40, soft, reduced)
					lo, hi = math.min(lo, f), math.max(hi, f)
				end
				return hi - lo
			end
			True(range() > 0.02, "pulse")
			Near(range(false, true), 0, 1e-9, "mouvements réduits : fixe")
			True(range(true) < range(), "Réduire les flashs : pulsation plus faible")
			for _, rarity in { "Legendary", "Mythic", "Divine", "Limited" } do
				local spec = ChestArena.Aura[rarity].glow :: any
				local fill, outline = R.AuraGlow(spec, { posed = 1, open = 1 }, 0)
				True(fill >= 0 and fill <= 1 and outline >= 0 and outline <= 1, `{rarity} : transparences valides`)
				-- Play du 2026-12-11 (couleurs aplaties) : voile entre 0,85 et 0,92, jamais plus opaque.
				True(fill >= 0.85 and fill <= 0.95, `{rarity} : voile léger (le coffre reste lisible : {fill})`)
				for index = 0, 20 do
					local f = R.AuraGlow(spec, { posed = 1, open = 1 }, spec.period * index / 20)
					True(f >= spec.fillTransparency - 1e-9, `{rarity} : le voile ne dépasse jamais sa transparence`)
				end
			end
		end
	)

	test(
		"Peaux irisées (MET_ColorCycle) : nacre et caméléon lents, sans saut ; figées si mouvements réduits",
		function()
			for _, key in { "Divine", "Limited" } do
				local cycle = ChestArena.SkinCycles[key]
				True(cycle ~= nil, `cycle {key}`)
				sameColor(R.SkinCycleColor(key, 0) :: Color3, cycle.colors[1], `{key} : départ`)
				Equal(R.SkinCycleColor(key, 3.3, true), cycle.colors[1], `{key} : figé`)
				sameColor(
					R.SkinCycleColor(key, cycle.period / #cycle.colors) :: Color3,
					cycle.colors[2],
					`{key} : 2e couleur`
				)
				sameColor(R.SkinCycleColor(key, cycle.period) :: Color3, cycle.colors[1], `{key} : boucle`)
				local previous = R.SkinCycleColor(key, 0) :: Color3
				local worst = 0
				for index = 1, 600 do
					local c = R.SkinCycleColor(key, cycle.period * index / 600) :: Color3
					worst = math.max(
						worst,
						math.abs(c.R - previous.R),
						math.abs(c.G - previous.G),
						math.abs(c.B - previous.B)
					)
					previous = c
				end
				True(worst < 0.05, `{key} : aucun saut de couleur ({worst})`)
			end
			Nil(R.SkinCycleColor("Inconnu", 1), "clé inconnue : la pièce garde sa couleur")
			Nil(R.SkinCycleColor(nil, 1))
			True(
				R.SkinCycleColor("Divine", 1) ~= R.CycleColor("Divine", 1),
				"peau : nacre, pas l'arc-en-ciel de l'explosion"
			)
		end
	)
	test("storyboard : téléphone, l'objet gagné occupe environ un tiers de la hauteur de l'image", function()
		local h = ChestArena.Reveal.ScreenHeight
		True(h >= 0.3 and h <= 0.36, `objet à {h} de la hauteur (≈ 1/3)`)
	end)
end
