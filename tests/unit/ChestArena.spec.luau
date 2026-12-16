--!strict
-- ChestArena.spec : arène 3D d'ouverture des coffres (DEC-133, DEC-160 : storyboard validé) : durées jusqu'à l'objet (8 à 15 s, storyboard du 2026-12-11 : plus d'étages pour les plus rares, présentation ou séquence spéciale), même début pour toutes les raretés (rien ne fuit avant 3,6 s, son compris), escalier des couleurs sans fausse marche, son d'explosion calé sur son impact mesuré, roue en 3 parties qui s'arrête pile sur l'objet gagné, version enchaînée d'un lot (objet à 2,5 s, lisible 1,2 s), mouvements réduits (fondus), « Passer » (dès 1,5 s, objet < 0,6 s), vibrations recalées, emplacements des 6 sons, un flash blanc doux au plus, pose procédurale du coffre, vol des objets, ralenti, caméra (plongée, CameraHero de repli), cercle, leurres, coffre et look, éclair, particules, teintes, peau du coffre acheté (DEC-160 point 6 : boutique, Marcel, cadeaux, balayage du couvercle, cadrage) et sa brillance (échelle par rareté, budget, réglages, teintes irisées). Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/ChestArenaRules, Config/ChestArena, Config/ChestArenaMotion) : aucun service. Réécrite le
-- 2026-12-11 (DEC-160), NON exécutée à la livraison (aucun runner Luau hors Studio) : RunAll en Play.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ChestArena = require(Shared.Config.ChestArena)
local ChestArenaMotion = require(Shared.Config.ChestArenaMotion)
local ChestArenaRules = require(Shared.Utilities.ChestArenaRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local EconomyShop = require(Shared.Config.EconomyShop)
local Rarities = require(Shared.Config.Rarities)
local ReasonGate = require(Shared.Utilities.ReasonGate)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near, Nil = TestKit.Equal, TestKit.True, TestKit.Near, TestKit.Nil

local R = ChestArenaRules
local TAU = 2 * math.pi
local CHEST_RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }
local ALL = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" }
-- Durées voulues par le créateur (storyboard du 2026-12-11, mise à jour de 22 h 52), de l'appui à l'objet montré
-- (nom, rareté, boutons). Limited : la cinématique de référence, inchangée.
local VALIDATED = { Common = 8, Rare = 9, Epic = 10, Legendary = 11.5, Mythic = 13, Divine = 14.5, Limited = 15 }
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
	Near(tl.total, clock, 1e-9, `{label} : total = fin de la révélation`)
end

return function(test: TestKit.TestFn)
	test("Config : 8 socles, Épique violet #9650C8, arène loin de la carte, horaire pour chaque rareté", function()
		Equal(ChestArena.SlotCount, 8)
		Equal(ChestArena.RarityGlow.Epic:ToHex():upper(), "9650C8")
		True(ChestArena.HiddenOrigin.Position.Magnitude > 10_000, "position cachée hors de la carte")
		for _, spec in Rarities.List do
			True(ChestArena.Timings[spec.id] ~= nil, `horaire {spec.id}`)
			True(ChestArenaMotion.ByRarity[spec.id] ~= nil, `mouvements {spec.id}`)
			True(ChestArena.BurstSoundFor[spec.id] ~= nil, `son d'explosion {spec.id}`)
		end
		True(
			ChestArena.RarityGlow.Limited ~= Rarities.List[#Rarities.List].color,
			"lueur Limited visible (pas le noir)"
		)
		Equal(ChestArena.ChestLookFrom, "Kind", "DEC-160 point 2 : coffre du genre acheté")
	end)

	test(
		"storyboard du 2026-12-11 : objet montré à la durée voulue (± 0,05 s), plus rare = plus long, déroulé contigu",
		function()
			local previous = 0
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				contiguous(tl, rarity)
				Near(tl.revealAt, VALIDATED[rarity], 0.05, `{rarity} : objet à {VALIDATED[rarity]} s`)
				True(tl.revealAt > previous, `{rarity} plus long que la rareté d'avant`)
				previous = tl.revealAt
				Equal(tl.mode, "Full")
				True(tl.stopAt < tl.burstAt and tl.burstAt < tl.revealAt, `{rarity} : arrêt, explosion, objet`)
			end
			Equal(R.Timeline("Inconnue").rarity, "Common", "rareté inconnue : Commun")
		end
	)

	test(
		"même début (DEC-160 point 2) : rien ne trahit la rareté avant l'escalier (images, repères, son)",
		function()
			local ref = R.Timeline("Common")
			local refEvents = R.Events(ref, 8)
			local climb = ChestArena.Trunk.climb
			Near(climb, 3.6, 1e-9, "tronc commun : 0 à 3,6 s")
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				Equal(tl.trunk, ref.trunk, `{rarity} : même tronc commun`)
				Near(tl.climbStart, climb, 1e-9, `{rarity} : escalier à 3,6 s`)
				-- Mêmes phases jusqu'à l'escalier.
				for index = 1, 6 do
					Equal(tl.phases[index].phase, ref.phases[index].phase, `{rarity} : phase {index}`)
					Near(tl.phases[index].start, ref.phases[index].start, 1e-9, `{rarity} : début de phase {index}`)
				end
				-- Lumière neutre (blanc de glace) partout avant la 1re marche.
				for k = 0, 35 do
					local t = k * 0.1
					Equal(R.ClimbColor(tl, t, 0), ChestArena.Neutral, `{rarity} : neutre à {t} s`)
					Equal(R.DimLevel(tl, t), 0, `{rarity} : aucune baisse à {t} s`)
				end
				-- Mêmes repères (sons, vibrations) avant 3,6 s : en particulier, AUCUN son d'explosion.
				local events = R.Events(tl, 8)
				local a, b = {}, {}
				for _, ev in events do
					if ev.at < climb then
						table.insert(a, `{ev.name}@{string.format("%.3f", ev.at)}`)
					end
				end
				for _, ev in refEvents do
					if ev.at < climb then
						table.insert(b, `{ev.name}@{string.format("%.3f", ev.at)}`)
					end
				end
				Equal(table.concat(a, ","), table.concat(b, ","), `{rarity} : mêmes repères avant l'escalier`)
			end
		end
	)

	test(
		"escalier des couleurs : une marche par rareté atteinte, jamais de fausse marche, souffle retenu dès l'or",
		function()
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				local rank = R.Rank(rarity)
				Equal(#tl.steps, rank, `{rarity} : {rank} marches`)
				Equal(tl.steps[#tl.steps].rarity, rarity, `{rarity} : la dernière marche est la rareté gagnée`)
				for index, step in tl.steps do
					Equal(step.rarity, ChestArena.Steps[index].rarity, `{rarity} : marche {index} dans l'ordre`)
					if index >= 2 then
						local before = tl.steps[index - 1]
						True(step.start - before.start >= 0.4 - 1e-9, `{rarity} : au plus 2,5 changements par seconde`)
					end
					if index >= 4 then
						True(step.hold > 0, `{rarity} : souffle retenu avant la marche {index}`)
					else
						Equal(step.hold, 0, `{rarity} : pas de souffle avant la marche {index}`)
					end
				end
				-- Après la dernière marche : couleur de la rareté (hors teintes animées), plus aucune baisse.
				if ChestArena.Cycles[rarity] == nil then
					sameColor(
						R.ClimbColor(tl, tl.climbEnd + 0.5, 0),
						ChestArena.RarityGlow[rarity],
						`{rarity} : couleur finale`
					)
				end
				for k = 0, 40 do
					Equal(R.DimLevel(tl, tl.climbEnd + k * 0.1), 0, `{rarity} : pas de souffle qui ne mène à rien`)
				end
			end
			-- Souffles : -40 %, -60 % avant l'obsidienne ; « Réduire les flashs » : baisse douce.
			local limited = R.Timeline("Limited")
			Near(R.DimLevel(limited, 5.0), ChestArena.Climb.holdDim, 1e-9, "avant l'or")
			Near(R.DimLevel(limited, 7.6), ChestArena.Climb.longHoldDim, 1e-9, "avant l'obsidienne")
			True(R.DimLevel(limited, 7.6, true) <= ChestArena.Climb.reducedDim + 1e-9, "réduit : baisse douce")
		end
	)

	test(
		"son d'explosion : son impact mesuré tombe pile sur l'explosion, jamais avant que la rareté soit connue",
		function()
			for _, rarity in ALL do
				local tl = R.Timeline(rarity)
				local plan = tl.sound
				local spec = ChestArena.BurstSounds[plan.key]
				True(spec ~= nil, `{rarity} : son connu`)
				Near(plan.impact, spec.impact, 1e-9)
				-- Instant de l'impact dans la scène = départ + (impact - point de lecture).
				Near(
					plan.startAt + spec.impact - plan.timePosition,
					tl.burstAt,
					FRAME / 4,
					`{rarity} : impact = explosion`
				)
				True(plan.timePosition >= 0 and plan.timePosition <= spec.impact + 1e-9, `{rarity} : point de lecture`)
				True(plan.startAt >= R.KnownAt(tl.steps) - 1e-9, `{rarity} : le son ne trahit rien`)
			end
			-- Valeurs attendues (repères de CREDITS.md).
			local common = R.Timeline("Common").sound
			Equal(common.key, "Shimmering")
			Near(common.startAt, 6.4 - 1.51, 1e-6, "Commun : départ 1,51 s avant l'explosion (6,4 s)")
			Near(common.timePosition, 0, 1e-9, "Commun : lu depuis le début (sa marche finit à 4,0 s)")
			local mythic = R.Timeline("Mythic").sound
			Near(mythic.startAt, 9.1 - 0.49, 1e-6, "Mythique : boom à 0,49 s")
			Near(mythic.timePosition, 0, 1e-9)
			local limited = R.Timeline("Limited").sound
			Equal(limited.key, "EpicHybridLogo")
			Near(limited.startAt, 7.2, 1e-6, "Limited : départ au long souffle retenu")
			Near(limited.timePosition, 0.52, 1e-6, "Limited : impact 4,22 s à 10,9 s")
			local epic = R.Timeline("Epic").sound
			Near(epic.startAt, 7.8 - 1.03, 1e-6, "Épique : sommet à 1,03 s")
			-- Attaques mesurées repérées (petits éclats synchronisés), après le point de lecture.
			local hits = 0
			for _, ev in R.Events(R.Timeline("Mythic"), 8) do
				if ev.name == "SoundHit" then
					hits += 1
					True(ev.at > 9.1, "éclats du Magic Boom après le boom")
				end
			end
			Equal(hits, 6, "6 éclats du Magic Boom")
		end
	)

	test("roue en 3 parties : accélère, pleine vitesse, ralentit et s'arrête PILE sur l'objet gagné", function()
		for _, rarity in ALL do
			for _, chain in { false, true } do
				local tl = if chain then R.ChainTimeline(rarity, true) else R.Timeline(rarity)
				for winIndex = 1, 8 do
					for _, dir in { 1, -1 } do
						local profile = R.WheelProfile(tl, winIndex, 8, dir, 0)
						local label = `{rarity} {if chain then "lot" else "complet"} gagné={winIndex} sens={dir}`
						Equal(R.FrontSlot(R.WheelAngleAt(profile, tl.stopAt), 8), winIndex, `{label} : arrêt pile`)
						Equal(R.FrontSlot(R.WheelAngleAt(profile, tl.revealAt + 5), 8), winIndex, `{label} : reste`)
						Near(R.WheelAngleAt(profile, 0), 0, 1e-9, `{label} : immobile avant la roue`)
						Equal(R.WheelSpeedAt(profile, tl.stopAt), 0, `{label} : vitesse nulle à l'arrêt`)
						-- Toujours dans le même sens, sans à-coup.
						local previous = R.WheelAngleAt(profile, tl.trunk.wheel)
						local steps = 200
						local span = tl.stopAt - tl.trunk.wheel
						for k = 1, steps do
							local t = tl.trunk.wheel + span * k / steps
							local angle = R.WheelAngleAt(profile, t)
							True((angle - previous) * dir >= -1e-9, `{label} : sens constant`)
							True(
								math.abs(angle - previous) <= math.abs(profile.omega) * span / steps + 1e-6,
								`{label} : continu`
							)
							previous = angle
						end
						True(math.abs(profile.plan.totalAngle) >= TAU - 1e-9, `{label} : au moins un tour`)
					end
				end
			end
		end
		-- Mouvements réduits : roue immobile, déjà sur l'objet gagné.
		local reduced = R.Timeline("Epic", { reduced = true })
		local still = R.WheelProfile(reduced, 5, 8, 1, 0, true)
		Equal(still.omega, 0)
		Equal(R.FrontSlot(R.WheelAngleAt(still, 0), 8), 5, "réduit : objet gagné devant dès le début")
	end)

	test(
		"lot (DEC-160 point 5) : version rapide, objet lisible 1,2 s, le suivant redescend (Swap), un seul changement de couleur",
		function()
			for _, rarity in ALL do
				local first = R.ChainTimeline(rarity, true)
				local nextOne = R.ChainTimeline(rarity, false)
				for _, tl in { first, nextOne } do
					contiguous(tl, `{rarity} lot`)
					True(tl.total <= ChestArena.FastMaxSeconds + 1e-6, `{rarity} lot : {tl.total} s <= 3,7 s`)
					True(tl.revealAt <= 2.5 + 1e-9, `{rarity} lot : objet à 2,5 s au plus (version rapide)`)
					True(tl.total - tl.revealAt >= 1.2 - 1e-9, `{rarity} lot : objet lisible 1,2 s au moins`)
					Equal(tl.showcaseAt, tl.revealAt, `{rarity} lot : pas de présentation`)
					Equal(#tl.steps, 1, `{rarity} lot : une seule marche`)
					Equal(tl.steps[1].rarity, rarity)
					Equal(R.SpanOf(tl, "Special"), nil, `{rarity} lot : pas de séquence spéciale`)
					Equal(tl.slowmo, 0, `{rarity} lot : pas de ralenti`)
					Near(
						tl.sound.startAt + tl.sound.impact - tl.sound.timePosition,
						tl.burstAt,
						1e-6,
						`{rarity} lot : son calé`
					)
					True(tl.sound.startAt >= tl.climbStart - 1e-9, `{rarity} lot : son après la couleur`)
				end
				Equal(first.phases[1].phase, "Enter", `{rarity} : 1er coffre, écran noir raccourci`)
				Equal(nextOne.phases[1].phase, "Swap", `{rarity} : coffre suivant, il redescend`)
				True(nextOne.trunk.closeEnd <= nextOne.trunk.closeStart, `{rarity} : pas de noir entre deux coffres`)
				local fast = R.Timeline(rarity, { fast = true })
				Equal(fast.mode, "Chain", `{rarity} : ouverture rapide = version enchaînée`)
			end
			-- Cinématiques courtes : séquence spéciale raccourcie, seulement pour Mythique et plus.
			Equal(R.SpanOf(R.Timeline("Epic", { short = true }), "Special"), nil)
			local mythic = R.SpanOf(R.Timeline("Mythic", { short = true }), "Special") :: any
			True(mythic ~= nil, "Mythique court : séquence spéciale")
			Near(mythic.duration, ChestArena.Chain.shortSpecial, 1e-9)
		end
	)

	test(
		"mouvements réduits : ≈ 4 s, roue immobile, un seul fondu de couleur, sans ralenti ni séquence spéciale",
		function()
			for _, rarity in ALL do
				local tl = R.Timeline(rarity, { reduced = true })
				contiguous(tl, `{rarity} réduit`)
				Near(tl.revealAt, 4, 0.05, `{rarity} réduit : ≈ 4 s`)
				Equal(#tl.steps, 1)
				Equal(tl.slowmo, 0)
				Equal(R.SpanOf(tl, "Special"), nil)
				True(tl.reduced)
				Equal(tl.trunk.rattles[1], nil, `{rarity} réduit : pas de tremblement`)
			end
		end
	)

	test(
		"« Passer » (Rond) : objet montré moins de 0,6 s après l'appui, tout ce qui précède est déjà passé",
		function()
			for _, rarity in ALL do
				local tl = R.SkipTimeline(rarity)
				contiguous(tl, `{rarity} passer`)
				True(ChestArena.Skip.fade + tl.revealAt < 0.6, `{rarity} : objet < 0,6 s`)
				Equal(tl.phases[1].phase, "Burst")
				Equal(tl.slowmo, 0, "pas de ralenti")
				Equal(tl.special, 0, "pas de séquence spéciale")
				-- État final dès t = 0 : couleur gagnée, roue arrêtée, couvercle ouvert.
				if ChestArena.Cycles[rarity] == nil then
					sameColor(R.ClimbColor(tl, 0, 0), ChestArena.RarityGlow[rarity], `{rarity} : couleur gagnée`)
				end
				Near(R.TrunkPose(tl.trunk, 0).lid, ChestArenaMotion.LidOpenDeg, 0.5, `{rarity} : coffre ouvert`)
				-- Seuls les repères de la fin sont joués (aucun instant négatif n'est franchi depuis t = 0).
				for _, ev in R.Events(tl, 8) do
					if ev.at >= 0 then
						True(
							ev.name == "Burst"
								or ev.name == "BurstSound"
								or ev.name == "Reveal"
								or ev.name == "SoundHit",
							`{rarity} : repère inattendu après « Passer » : {ev.name}`
						)
					end
				end
				-- Son lu depuis son impact : il tombe sur l'explosion (t = 0).
				Near(tl.sound.startAt, 0, 1e-9)
				Near(tl.sound.timePosition, tl.sound.impact, 1e-9)
			end
		end
	)

	test("phase à l'instant t : bornes et avancement", function()
		local tl = R.Timeline("Epic")
		local span, alpha = R.PhaseAt(tl, 0)
		Equal(span.phase, "Enter")
		Near(alpha, 0, 1e-9)
		local open = R.SpanOf(tl, "Open") :: any
		span, alpha = R.PhaseAt(tl, open.start + open.duration / 2)
		Equal(span.phase, "Open")
		Near(alpha, 0.5, 1e-6)
		span = R.PhaseAt(tl, 4.0)
		Equal(span.phase, "Climb")
		span, alpha = R.PhaseAt(tl, tl.total + 10)
		Equal(span.phase, "Reveal")
		Near(alpha, 1, 1e-9)
		True(R.SpanOf(R.Timeline("Mythic"), "Special") ~= nil, "Mythique : séquence spéciale")
		Near((R.SpanOf(R.Timeline("Divine"), "Special") :: any).duration, 2.9, 1e-9, "Divin : 2,9 s")
		Near((R.SpanOf(R.Timeline("Limited"), "Special") :: any).duration, 2.8, 1e-9, "Limited : 2,8 s (référence)")
		Near((R.SpanOf(R.Timeline("Legendary"), "Special") :: any).duration, 2.0, 1e-9, "Légendaire : 2,0 s")
		Equal(R.SpanOf(R.Timeline("Epic"), "Special"), nil, "Épique : pas de séquence spéciale")
		True(R.SpanOf(R.Timeline("Epic"), "Showcase") ~= nil, "Épique : présentation")
		Equal(R.SpanOf(R.Timeline("Legendary"), "Showcase"), nil, "Légendaire : pas de présentation")
	end)

	test("repères : triés, tremblements, 8 objets posés, une marche par rareté, explosion, objet", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			local events = R.Events(tl, 8)
			local counts: { [string]: number } = {}
			local previous = -math.huge
			for _, ev in events do
				True(ev.at >= previous, `{rarity} : repères triés`)
				previous = ev.at
				counts[ev.name] = (counts[ev.name] or 0) + 1
			end
			Equal(counts.Rattle, 3, `{rarity} : 3 tremblements`)
			Equal(counts.ItemLand, 8, `{rarity} : 8 objets posés`)
			Equal(counts.Step, R.Rank(rarity), `{rarity} : marches`)
			Equal(counts.Burst, 1)
			Equal(counts.Reveal, 1)
			Equal(counts.SpecialHit or 0, if tl.special > 0 then 1 else 0, `{rarity} : coup final`)
			Equal(counts.Showcase or 0, if tl.showcaseAt < tl.revealAt then 1 else 0, `{rarity} : présentation`)
			Equal(counts.Implode or 0, if rarity == "Limited" then 1 else 0, `{rarity} : implosion du Limited`)
		end
		-- Les tremblements accélèrent (0,30 s puis 0,22 s d'écart).
		local r = ChestArena.Trunk.rattles
		True(r[3] - r[2] < r[2] - r[1], "tremblements de plus en plus rapprochés")
	end)

	test(
		"coffre (repli procédural) : chute, impact, couvercle à 105°, lot qui s'envole, réduit sans secousse",
		function()
			local tr = ChestArena.Trunk
			Near(R.TrunkPose(tr, 0.5).py, ChestArena.DropHeight, 1e-9, "hors champ avant la chute")
			Near(R.TrunkPose(tr, tr.impact - 1e-4).py, 0, 0.05, "posé à l'impact")
			Near(R.TrunkPose(tr, tr.lid - 0.01).lid, 0, 5, "fermé avant l'ouverture")
			Near(R.TrunkPose(tr, tr.lid + 0.6).lid, ChestArenaMotion.LidOpenDeg, 0.5, "ouvert")
			True(math.abs(R.TrunkPose(tr, tr.rattles[3] + 0.03).rz) > 0, "il tremble")
			for k = 0, 60 do
				local pose = R.TrunkPose(tr, k * 0.05, true)
				Equal(pose.rx, 0, "réduit : pas de roulis")
				Equal(pose.rz, 0, "réduit : pas de secousse")
			end
			local swap = ChestArena.Chain.next
			local leaving = R.TrunkPose(swap, swap.swap * 0.5)
			Near(leaving.lid, ChestArenaMotion.LidOpenDeg, 1e-9, "lot : l'ancien coffre part ouvert")
			True(leaving.py > 0, "lot : il s'envole")
			Near(R.TrunkPose(swap, swap.impact + 0.5).py, 0, 0.2, "lot : le suivant est posé")
		end
	)

	test("objets : sortent l'un après l'autre en arc, se posent avec un petit rebond", function()
		local tr = ChestArena.Trunk
		local stagger = ChestArena.Items.stagger
		local u, scale = R.ItemFlight(tr, 1, tr.itemsOut - 0.01, stagger)
		Nil(u, "pas encore sorti")
		u = R.ItemFlight(tr, 8, tr.itemsOut + 7 * stagger + 0.1, stagger)
		True(u ~= nil and (u :: number) < 1, "le 8e est en vol")
		local done = tr.itemsLand + 7 * stagger
		True(done <= tr.itemsDone + 1e-9, "le cercle est complet à temps")
		u, scale = R.ItemFlight(tr, 1, tr.itemsLand + ChestArena.Items.landBounce * 0.5, stagger)
		Equal(u, 1)
		True(scale > 1, "rebond (Back Out)")
		u, scale = R.ItemFlight(tr, 1, tr.itemsLand + 1, stagger)
		Near(scale, 1, 1e-9, "posé")
		local top = R.Arc(Vector3.zero, Vector3.new(10, 0, 0), 0.5, 4)
		Near(top.Y, 4, 1e-9, "sommet de l'arc")
	end)

	test("ralenti : 35 % juste après l'explosion, puis reprise ; jamais ailleurs", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			Equal(R.Slowmo(tl, tl.burstAt - 0.01), 1)
			Near(R.Slowmo(tl, tl.burstAt + tl.slowmo * 0.3), ChestArena.SlowmoScale, 1e-9, `{rarity} : 35 %`)
			Equal(R.Slowmo(tl, tl.burstAt + tl.slowmo + 0.01), 1, `{rarity} : reprise`)
			local previous = R.Slowmo(tl, tl.burstAt + tl.slowmo * 0.5)
			for k = 1, 20 do
				local v = R.Slowmo(tl, tl.burstAt + tl.slowmo * (0.5 + 0.5 * k / 20))
				True(v >= previous - 1e-9, `{rarity} : reprise douce`)
				previous = v
			end
		end
	end)

	test(
		"caméra : repli de CameraHero sous l'objet (contre-plongée), plongée en arc de la vue large à l'objet",
		function()
			local item = Vector3.new(0, 4.85, -10)
			local zoom = ChestArena.Markers.CameraZoom.Position
			local c = ChestArena.Camera
			local eye = R.HeroEye(item, zoom, c.heroDistance, c.heroBelow)
			Near(eye.Y, item.Y - c.heroBelow, 1e-4, "un peu sous l'objet")
			Near(Vector3.new(eye.X - item.X, 0, eye.Z - item.Z).Magnitude, c.heroDistance, 1e-4)
			True(eye.Z < item.Z, "du côté de la caméra de l'Art (-Z)")
			local from = ChestArena.Markers.CameraStart
			local aim = item
			Near((R.DiveFrame(from, eye, aim, 0, c.diveArc, c.diveRoll).Position - from.Position).Magnitude, 0, 1e-6)
			local arrived = R.DiveFrame(from, eye, aim, 1, c.diveArc, c.diveRoll)
			Near((arrived.Position - eye).Magnitude, 0, 1e-6, "arrivée à l'œil")
			local rel = arrived:PointToObjectSpace(aim)
			Near(rel.X, 0, 1e-4, "regarde l'objet")
			True(rel.Z < 0)
			local mid = R.DiveFrame(from, eye, aim, 0.5, c.diveArc, c.diveRoll)
			True(mid.Position.Y > from.Position:Lerp(eye, 0.5).Y, "en arc, pas en ligne droite")
			Equal(R.Shake(-1, 0.2, 1, 2), Vector3.zero, "secousse : rien avant")
			Equal(R.Shake(0.3, 0.2, 1, 2), Vector3.zero, "secousse : rien après")
		end
	)

	test("cercle : place 1 devant la caméra (-Z), sens de la fiche de l'Art", function()
		local first = R.SlotOffset(1, 8, 10)
		Near(first.X, 0, 1e-9)
		Near(first.Z, -10, 1e-9)
		local third = R.SlotOffset(3, 8, 10) -- 90° : côté -X (comme Slot_02 de la fiche, x < 0)
		Near(third.X, -10, 1e-9)
		Near(third.Z, 0, 1e-9)
		local art = R.SlotOffset(2, 10, 10) -- fiche : Slot_02 (-5,88 ; -8,09) pour 10 places
		Near(art.X, -5.878, 1e-3)
		Near(art.Z, -8.090, 1e-3)
		Equal(R.FrontSlot(0, 8), 1)
		Equal(R.FrontSlot(-R.SlotAngle(3, 8), 8), 3)
		Equal(R.FrontSlot(-R.SlotAngle(3, 8) + 0.1, 8), 3, "au plus proche")
	end)

	test("roue : s'arrête toujours sur l'objet gagné, nombre de tours et sens respectés", function()
		for _, count in { 8, 10, 12 } do
			for winIndex = 1, count do
				for _, turns in { 0, 2, 4 } do
					for _, dir in { 1, -1 } do
						for _, start in { 0, 1.3, -4.2 } do
							local plan = R.WheelPlan(winIndex, count, turns, dir, start)
							local stop = R.WheelAngle(plan, 1)
							local label = `N={count} gagné={winIndex} tours={turns} sens={dir} départ={start}`
							Equal(R.FrontSlot(stop, count), winIndex, label)
							local amount = math.abs(plan.totalAngle)
							True(amount >= TAU * turns - 1e-9 and amount < TAU * (turns + 1), `{label} : tours`)
							True(plan.totalAngle == 0 or (plan.totalAngle > 0) == (dir > 0), `{label} : sens`)
							Near(R.WheelAngle(plan, 0), start, 1e-9, `{label} : départ`)
						end
					end
				end
			end
		end
	end)

	test("roue : courbe douce (0 -> 1, croissante, ralentit à la fin)", function()
		Near(R.WheelEase(0), 0, 1e-12)
		Near(R.WheelEase(1), 1, 1e-12)
		local previous = -1
		for k = 0, 100 do
			local v = R.WheelEase(k / 100)
			True(v >= previous - 1e-12, `croissante à {k}`)
			previous = v
		end
		-- Dernier dixième : moins de 1 % du chemin (long ralenti), premier quart : plus d'un tiers.
		True(1 - R.WheelEase(0.9) < 0.01, "ralenti final")
		True(R.WheelEase(0.25) > 0.33, "élan")
	end)

	test(
		"ordre du cercle : 8 places, un seul gagnant (jamais devant au départ), déterministe, voisins de rareté différente",
		function()
			local winner = { id = "W", rarity = "Epic" }
			local decoys = {
				{ id = "a", rarity = "Common" },
				{ id = "b", rarity = "Common" },
				{ id = "c", rarity = "Common" },
				{ id = "d", rarity = "Common" },
				{ id = "e", rarity = "Rare" },
				{ id = "f", rarity = "Rare" },
				{ id = "g", rarity = "Rare" },
			}
			for seed = 1, 40 do
				local slots, winIndex = R.Layout(winner, decoys, 8, seed)
				Equal(#slots, 8)
				True(winIndex >= 2 and winIndex <= 8, `seed {seed} : gagnant entre 2 et 8`)
				local winners = 0
				for index, entry in slots do
					if entry.winner then
						winners += 1
						Equal(index, winIndex)
						Equal(entry.item.id, "W")
					end
				end
				Equal(winners, 1)
				-- Leurres seuls, dans l'ordre : 4 Communs et 3 Rares s'alternent.
				local previous: string? = nil
				for _, entry in slots do
					if not entry.winner then
						True(entry.item.rarity ~= previous, `seed {seed} : deux leurres voisins de même rareté`)
						previous = entry.item.rarity
					end
				end
				local again, againIndex = R.Layout(winner, decoys, 8, seed)
				Equal(againIndex, winIndex, "même graine, même place")
				for index = 1, 8 do
					Equal(again[index].item, slots[index].item, "même graine, même ordre")
				end
			end
			local alone = R.Layout(winner, {}, 8, 7)
			Equal(#alone, 8, "sans leurres : places complétées")
		end
	)

	test("leurres : chances affichées du coffre, sans répétition, jamais l'objet gagné, déterministes", function()
		local glow = R.OddsFor("Glow", nil) :: any
		True(glow ~= nil, "chances du coffre de l'aurore")
		local winnerId: string? = nil
		local pool = R.DecoyPool(glow, nil)
		for _, item in pool do
			True((glow[item.rarity] or 0) > 0, `rareté {item.rarity} absente des chances de l'aurore`)
			winnerId = winnerId or item.id
		end
		local withoutWinner = R.DecoyPool(glow, winnerId)
		Equal(#withoutWinner, #pool - 1, "l'objet gagné est retiré de la réserve")
		local picked = R.PickDecoys(withoutWinner, glow, 7, 12345)
		Equal(#picked, 7)
		local seen: { [string]: boolean } = {}
		for _, item in picked do
			True(item.id ~= winnerId, "jamais l'objet gagné")
			True(not seen[item.id :: string], "pas de répétition")
			seen[item.id :: string] = true
			True((glow[item.rarity] or 0) > 0, "rareté tirable")
		end
		local again = R.PickDecoys(withoutWinner, glow, 7, 12345)
		for index = 1, 7 do
			Equal(again[index].id, picked[index].id, "même graine, mêmes leurres")
		end
		local placeholders = R.PickDecoys({}, { Rare = 1 }, 3, 1)
		Equal(#placeholders, 3, "réserve vide : leurres sans identifiant")
		Equal(placeholders[1].rarity, "Rare")
		Equal(placeholders[1].id, nil)
		Equal(R.OddsFor(nil, "Epic"), EconomyShop.IceChestEpicOdds, "coffre de glace du 2e cadeau")
		Equal(R.OddsFor("Pine", "Legendary"), EconomyShop.IceChestOdds, "clé de glace")
		Equal(R.OddsFor("Inconnu", nil), nil)
	end)

	test(
		"leurres : sur beaucoup d'ouvertures, la répartition suit les chances du coffre de pin (pas de biais vers le rare)",
		function()
			local pine = R.OddsFor("Pine", nil) :: any
			local pool = R.DecoyPool(pine, nil)
			local counts: { [string]: number } = {}
			local total = 0
			for seed = 1, 100 do
				for _, item in R.PickDecoys(pool, pine, 7, seed) do
					counts[item.rarity] = (counts[item.rarity] or 0) + 1
					total += 1
				end
			end
			local commonShare = (counts.Common or 0) / total
			True(commonShare > 0.6 and commonShare < 0.8, `part de Communs {commonShare} proche de 70 % (DEC-189)`)
		end
	)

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
						R.ChestRarity({ winner = { rarity = rarity }, kind = kind } :: any),
						expected,
						`{kind} gagne {rarity} : même coffre quelle que soit la rareté gagnée`
					)
				end
				Equal(R.ChestRarity({ winner = { rarity = rarity } } :: any), ChestArena.KindChestDefault, "sans genre")
			end
			Equal(R.Look({ winner = { rarity = "Epic" } } :: any, "Epic"), "Ice")
			Equal(R.Look({ winner = { rarity = "Epic" } } :: any, "Limited"), "Obsidian", "coffre Limited = obsidienne")
			Equal(
				R.Look({ winner = { rarity = "Limited" } } :: any, "Divine"),
				"Ice",
				"objet Limited : glace au départ"
			)
			Equal(
				R.EndLook({ winner = { rarity = "Limited" } } :: any, "Divine"),
				"Obsidian",
				"obsidienne à la 7e marche"
			)
			Equal(R.EndLook({ winner = { rarity = "Epic" } } :: any, "Common"), "Ice")
			Equal(R.Look({ winner = { rarity = "Limited" }, look = "Ice" } :: any, "Limited"), "Ice", "demandé")
		end
	)

	-- Non-régression du 2026-12-10 (Play, MET_DebugArena "Legendary" puis "Limited") : la finition de l'Art écrit les
	-- couleurs du look en TEXTE hexadécimal (MET_Obsidian_Color = "1A1622", MET_ObsidianColor des lumières) ; l'arène ne
	-- lisait que des Color3, ne trouvait aucune pièce à basculer et restait en glace pour un Limited.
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

	test("éclair : une montée puis une descente ; Réduire les flashs = lent, bas, jamais blanc (DEC-122)", function()
		local normal = R.FlashProfile("Divine", false)
		local soft = R.FlashProfile("Divine", true)
		True(normal.white, "Divin : cœur blanc")
		Equal(soft.white, false)
		True(soft.peak < normal.peak and soft.rise > normal.rise, "réduit : plus bas, plus lent")
		Equal(R.FlashProfile("Rare", false).white, false, "Rare : pas de blanc")
		Near(R.FlashAt(normal, 0), 0, 1e-12)
		Near(R.FlashAt(normal, normal.rise), normal.peak, 1e-9)
		Near(R.FlashAt(normal, normal.rise + normal.fall + 0.01), 0, 1e-12)
		local previous = math.huge
		for k = 0, 20 do
			local v = R.FlashAt(normal, normal.rise + normal.fall * k / 20)
			True(v <= previous + 1e-12, "une seule descente (aucun clignotement)")
			previous = v
		end
	end)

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

	test("Planche du 2026-12-11 : éclairage retenu (pas d'image blanche), blanc seulement au flash", function()
		local light = ChestArena.Lighting
		True(light.ExposureCompensation <= 0, "exposition baissée")
		True(
			light.BloomThreshold >= 1.5 and light.BloomIntensity <= 0.35,
			"Bloom retenu (seuil haut, intensité basse)"
		)
		True(
			light.Ambient.R + light.Ambient.G + light.Ambient.B < 0.6,
			"ambiance sombre (la grotte garde son contraste)"
		)
		True(light.GradeContrast > 0.08 and light.GradeSaturation > 0.1, "contraste et saturation remontés")
		True(light.RarityLightScale > 0 and light.RarityLightScale < 1, "lumières de rareté retenues")
		True(light.ColumnOpacity <= 0.4, "colonne moins opaque")
		-- Neon : même teinte, luminance retenue.
		local neon = R.NeonColor(ChestArena.RarityGlow.Mythic)
		local base = ChestArena.RarityGlow.Mythic
		Near(neon.R / base.R, light.RarityNeonScale, 1e-6)
		Near(neon.G / base.G, light.RarityNeonScale, 1e-6)
		True(neon.R < base.R, "plus sombre")
		-- Lumière de rareté : part de Config, puis souffle retenu.
		Near(R.RarityLightLevel(3, 0), 3 * light.RarityLightScale, 1e-9)
		Near(R.RarityLightLevel(3, 0.4), 3 * light.RarityLightScale * 0.6, 1e-9)
		Equal(R.RarityLightLevel(3, 1), 0)
		Equal(R.RarityLightLevel(-1, 0), 0, "valeur négative : éteinte")
		-- Éclair : blanc seulement pendant whiteSeconds (quelques images), jamais avant l'explosion ni en Rare.
		local f = ChestArena.Flash
		True(f.whiteSeconds > 0 and f.whiteSeconds <= 0.15, "≤ 9 images à 60 i/s")
		local mythic = R.FlashProfile("Mythic", false)
		True(R.FlashWhite(mythic, 0), "blanc à l'impact")
		True(R.FlashWhite(mythic, f.whiteSeconds / 2))
		True(not R.FlashWhite(mythic, f.whiteSeconds + FRAME), "puis couleur de la rareté")
		True(not R.FlashWhite(mythic, -FRAME), "rien avant l'explosion")
		True(not R.FlashWhite(R.FlashProfile("Rare", false), 0), "Rare : jamais blanc")
		True(not R.FlashWhite(R.FlashProfile("Divine", true), 0), "Réduire les flashs : jamais blanc")
		for _, rarity in ALL do
			True(f.peak[rarity] <= 3.5, `{rarity} : pic de l'éclair retenu`)
		end
		True(f.specialHit <= 2, "coup final de la séquence spéciale retenu")
	end)

	test("Planche du 2026-12-11 : gros plan final (plongée visible, objet grand dans l'image)", function()
		local c = ChestArena.Camera
		local item = Vector3.new(0, 4.85, -10)
		local zoom = ChestArena.Markers.CameraZoom.Position
		local eye = R.HeroEye(item, zoom, c.heroDistance, c.heroBelow)
		True((eye - item).Magnitude < (zoom - item).Magnitude * 0.7, "œil bien plus près que le repère de zoom")
		True(c.diveFov < ChestArena.Fov.Start - 10, "le champ se resserre nettement pendant la plongée")
		local size = R.RevealItemSize((eye - item).Magnitude, c.diveFov)
		local visible = 2 * (eye - item).Magnitude * math.tan(math.rad(c.diveFov) / 2)
		True(size / visible >= 0.3, `objet ≥ 30 % de la hauteur de l'image ({size / visible})`)
		-- Repère CameraHero de l'Art trop loin : ramené au gros plan, même direction.
		local far = item + Vector3.new(0, -1, -12)
		local clamped = R.ClampEye(item, far, 3.35)
		Near((clamped - item).Magnitude, 3.35, 1e-4, "ramené à la distance du gros plan")
		Near((clamped - item).Unit:Dot((far - item).Unit), 1, 1e-6, "même direction")
		local near = item + Vector3.new(0, 0, -2)
		Equal(R.ClampEye(item, near, 3.35), near, "déjà assez près : inchangé")
		Equal(R.ClampEye(item, item, 3.35), item, "œil sur l'objet : aucune erreur")
		local nan = Vector3.new(0 / 0, 0, 0)
		local out = R.ClampEye(item, nan, 3.35)
		True(out.X ~= out.X, "NaN : œil inchangé (pas d'erreur)")
	end)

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
						R.ChestRarity({ winner = { rarity = rarity }, kind = kind } :: any),
						expected,
						`{kind} gagne {rarity}`
					)
				end
			end
			-- Coffre de Marcel (EarlyMoments.Chest.IceFloor) et coffres de glace des cadeaux (FirstGiftIce) : leur plancher.
			local marcel = EarlyMoments.Chest.IceFloor
			Equal(R.ChestRarity({ winner = { rarity = "Divine" }, ice = marcel } :: any), marcel, "coffre de Marcel")
			for n = 2, 3 do
				local floor = EconomyShop.FirstGiftIce[n]
				if floor then
					Equal(R.ChestRarity({ winner = { rarity = "Mythic" }, ice = floor } :: any), floor, `cadeau {n}`)
				end
			end
			Equal(R.ChestRarity({ winner = { rarity = "Divine" } } :: any), "Common", "sans coffre acheté : Commun")
			Equal(R.ChestRarity({ winner = { rarity = "Divine" }, kind = "Inconnu" } :: any), "Common", "genre inconnu")
			Equal(ChestArena.KindChestDefault, "Common")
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

	test("Gros plan (Play 2 du 2026-12-11) : objet en vedette, caisse entière sous lui, pour les 7 tailles", function()
		local measured = {
			Common = { 4.95, 4.00, 3.58, 4.04 },
			Rare = { 5.20, 4.23, 3.67, 4.19 },
			Epic = { 5.75, 4.65, 4.08, 4.53 },
			Legendary = { 6.16, 5.27, 4.25, 4.83 },
			Mythic = { 7.26, 5.74, 5.16, 5.26 },
			Divine = { 8.44, 6.39, 4.54, 5.72 },
			Limited = { 6.84, 6.08, 4.75, 5.65 },
		}
		local cfg = ChestArena.Reveal
		local c = ChestArena.Camera
		local spot = ChestArena.Markers.ChestSpot
		local toward = ChestArena.Markers.CameraZoom.Position
		local item = Vector3.new(0, 4.85 + ChestArena.Items.heroLift, -10)
		local half = math.tan(math.rad(c.diveFov) / 2)
		local distances: { [string]: number } = {}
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
			for _, aspect in { 16 / 9, 1734 / 584, 4 / 3 } do
				local d, below = R.HeroFit(item, toward, spot, metrics, c.diveFov, aspect)
				True(d >= c.heroDistance - 1e-9 and d <= cfg.MaxDistance + 1e-9, `{rarity} : distance bornée ({d})`)
				True(below >= 0 and below <= cfg.MaxBelow + 1e-9, `{rarity} : contre-plongée bornée ({below})`)
				local eye = R.HeroEye(item, toward, d, below)
				True(
					eye.Y >= spot.Position.Y + cfg.MinEyeAboveSpot - 1e-6,
					`{rarity} : œil au-dessus du pied du coffre`
				)
				local frame = R.RevealFrame(eye, item, c.diveFov)
				local spread = R.ChestSpread(frame, spot, metrics, c.diveFov, math.min(aspect, 16 / 9))
				True(
					spread <= cfg.ChestFill / 2 + 1e-6,
					`{rarity} ({aspect}) : caisse entière dans l'image ({spread})`
				)
				-- L'objet garde sa place et sa part de l'image (taille du médaillon suivant la distance).
				local rel = frame:PointToObjectSpace(item)
				Near(
					(rel.Y / -rel.Z) / (2 * half),
					cfg.AboveCenter,
					0.01,
					`{rarity} : objet un peu au-dessus du centre`
				)
				local dist = (eye - item).Magnitude
				local share = R.RevealItemSize(dist, c.diveFov) / (2 * dist * half)
				True(share >= 0.3, `{rarity} : objet ≥ 30 % de la hauteur ({share})`)
				-- Caisse SOUS l'objet : le haut de la caisse fermée passe sous le centre de l'objet.
				local lid = frame:PointToObjectSpace(spot:PointToWorldSpace(Vector3.new(0, m[2] * 0.62, -m[3] / 2)))
				True(lid.Y / -lid.Z < rel.Y / -rel.Z, `{rarity} : caisse sous l'objet`)
				distances[rarity] = d
			end
		end
		True(distances.Divine > distances.Common, "le plus grand coffre recule plus")
		-- Repli sans coffre mesurable : jamais d'erreur, valeurs de la planche au plus près.
		local tiny: any = { size = Vector3.new(1, 1, 1), reach = 0, top = 1, bottom = 0, back = 0.5, scale = 1 }
		local d0, b0 = R.HeroFit(item, toward, spot, tiny, c.diveFov, nil)
		Near(d0, c.heroDistance, 1e-9, "petit coffre : distance de la planche")
		True(b0 >= 0, "petit coffre : contre-plongée valide")
	end)

	test(
		"Révélation : lumière d'appoint et pièces Neon assombries, montée douce dès l'arrêt de la roue",
		function()
			local tl = R.Timeline("Legendary")
			local light = ChestArena.RevealLight
			Equal(R.RevealLevel(tl, tl.stopAt - 0.01), 0, "avant l'arrêt : rien")
			Equal(R.RevealLevel(tl, tl.stopAt), 0, "départ à 0 (aucun saut)")
			local mid = R.RevealLevel(tl, tl.stopAt + light.ramp / 2)
			True(mid > 0 and mid < 1, "montée progressive")
			Near(R.RevealLevel(tl, tl.stopAt + light.ramp), 1, 1e-9, "plein après la montée")
			Near(R.RevealLevel(tl, tl.revealAt + 5), 1, 1e-9)
			True(light.neonDim >= 0.4 and light.neonDim <= 0.5, "Neon assombri de 40 à 50 %")
			local green = Color3.fromRGB(96, 186, 96)
			local dark = R.RevealDim(green, 1)
			Near(dark.G, green.G * (1 - light.neonDim), 1e-6, "assombri")
			Equal(R.RevealDim(green, 0), green, "hors révélation : couleur d'origine")
			True(light.brightness > 0 and light.brightness <= 2, "lumière d'appoint faible")
			True(light.color.R >= light.color.B, "blanc chaud")
			True(light.lidDim > 0 and light.lidDim < 1, "lumière du lit baissée, pas éteinte")
			True((ChestArena.Aura.Legendary.fill or 1) > 1, "or profond : plus de lumière d'appoint")
			True((ChestArena.Aura.Divine.fill or 1) < 1, "nacre : moins de lumière d'appoint")
			local nacre = ChestArena.SkinOverrides.Nacre
			True(nacre ~= nil, "nacre du Divin remplacée dans l'arène")
			True(
				nacre.material ~= Enum.Material.Glass and nacre.material ~= Enum.Material.Neon,
				"nacre : ni verre ni néon"
			)
			True(nacre.reflectance <= 0.1 + 1e-9, "nacre : peu réfléchissante")
			-- C9BEDB : canal le plus clair 0,86 ; l'ancienne nacre EEE6F3 : 0,93 (brûlée en blanc avec le Bloom).
			True(math.max(nacre.color.R, nacre.color.G, nacre.color.B) < 0.9, "nacre : pastel, pas blanc")
			True(nacre.color ~= Color3.fromHex("EEE6F3"), "nacre : plus la teinte d'origine")
			-- Play 3 : Légendaire noir au gros plan (tout en Metal : aucun diffus dans la grotte sombre).
			local metals = {
				[Enum.Material.Metal] = true,
				[Enum.Material.Foil] = true,
				[Enum.Material.DiamondPlate] = true,
				[Enum.Material.CorrodedMetal] = true,
			}
			for _, key in { "GiltDeep", "Gilt" } do
				local o = ChestArena.SkinOverrides[key]
				True(o ~= nil, `{key} remplacé dans l'arène`)
				True(
					not metals[o.material] and o.material ~= Enum.Material.Neon,
					`{key} : matière éclairée par les lampes`
				)
				True(o.color.R > o.color.B and o.color.G > o.color.B, `{key} : reste doré`)
			end
			-- Mythique (rubis en verre) et Limited (obsidienne en verre) : même noircissement possible au gros plan.
			for _, key in { "Ruby", "RubyLight", "ObsidianDark" } do
				local o = ChestArena.SkinOverrides[key]
				True(o ~= nil, `{key} remplacé dans l'arène`)
				True(
					not metals[o.material] and o.material ~= Enum.Material.Glass and o.material ~= Enum.Material.Neon,
					`{key} : ni métal, ni verre, ni néon`
				)
				True(o.reflectance <= 0.15 + 1e-9, `{key} : peu réfléchissant`)
			end
			local ruby = ChestArena.SkinOverrides.Ruby
			True(ruby.color.R > ruby.color.G * 3 and ruby.color.R > ruby.color.B * 3, "rubis : reste rouge")
			True(ruby.color.R > Color3.fromHex("9B1426").R, "rubis : un peu plus clair que l'asset")
			local obsidian = ChestArena.SkinOverrides.ObsidianDark
			True(obsidian.color.B >= obsidian.color.G, "obsidienne : nuit violette")
			True(math.max(obsidian.color.R, obsidian.color.G, obsidian.color.B) > 0.2, "obsidienne : pas noire")
			for _, key in { "RubyGlow", "Violet", "Amethyst", "Prism" } do
				True(ChestArena.SkinOverrides[key] == nil, `liseré Neon {key} gardé`)
			end
		end
	)

	test("Brillance : visible dès la pose, plus forte à l'ouverture ; rien pendant la chute ni l'envol", function()
		local tr = ChestArena.Trunk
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
		local chain = ChestArena.Chain.next
		local flying = R.AuraPhase(chain, chain.swap * 0.5)
		Equal(flying.posed, 0, "lot : rien pendant l'envol")
		local skip = R.AuraPhase(R.SkipTimeline("Epic").trunk, 0)
		Equal(skip.open, 1, "Passer : coffre déjà ouvert")
	end)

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

	-- ===== Storyboard du 2026-12-11 (docs/design/STORYBOARD_OUVERTURE_COFFRE.md, mise à jour de 22 h 52) =====

	test("storyboard : durées mesurées par rareté (8 à 15 s), journal des instants clés", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			Near(tl.revealAt, VALIDATED[rarity], 1e-9, `{rarity} : objet montré à {VALIDATED[rarity]} s`)
			print(
				string.format(
					"[ChestArena.spec] %s : marches %d, fin de l'escalier %.2f, arrêt %.2f, explosion %.2f, "
						.. "présentation %.2f, spécial %.2f (%.2f s), objet %.2f s",
					rarity,
					#tl.steps,
					tl.climbEnd,
					tl.stopAt,
					tl.burstAt,
					tl.showcaseAt,
					tl.specialAt,
					tl.special,
					tl.revealAt
				)
			)
		end
		-- La cinématique Limited (référence de rythme aimée du créateur) ne change pas.
		local limited = R.Timeline("Limited")
		Near(limited.stopAt, 10.1, 1e-9)
		Near(limited.burstAt, 10.9, 1e-9)
		Near(limited.special, 2.8, 1e-9)
	end)

	test("storyboard : plus c'est rare, plus il y a d'étages ; jamais un plan vide rallongé", function()
		local previous = 0
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			local hasShowcase = tl.showcaseAt < tl.revealAt
			local hasSpecial = tl.special > 0
			True(
				hasShowcase ~= hasSpecial,
				`{rarity} : présentation OU séquence spéciale, jamais les deux ni aucune`
			)
			local floors = #tl.steps + (if hasShowcase then 1 else 0) + (if hasSpecial then 1 else 0)
			True(floors > previous, `{rarity} : {floors} étages, plus que la rareté d'avant`)
			previous = floors
			-- Spécial dès Légendaire (V3 « type animé » reportée : V1 « la plongée » pour toutes).
			Equal(hasSpecial, R.Rank(rarity) >= 4, `{rarity} : séquence spéciale dès Légendaire`)
			-- La roue ralentit longtemps mais tourne encore (tics) : jamais un arrêt sur image avant l'arrêt.
			local settle = tl.stopAt - tl.climbEnd
			True(settle >= 1.4 - 1e-9 and settle <= 2.0 + 1e-9, `{rarity} : la roue ralentit 1,4 à 2,0 s`)
			local profile = R.WheelProfile(tl, 1, 8, 1, 0)
			True(R.WheelSpeedAt(profile, tl.climbEnd + settle * 0.5) > 0, `{rarity} : la roue tourne encore`)
			local dive = tl.burstAt - tl.stopAt
			True(dive >= 0.8 - 1e-9 and dive <= 1.0 + 1e-9, `{rarity} : plongée de 0,8 à 1,0 s`)
			-- Fin : présentation de 0,4 à 1,8 s, ou un temps calme d'une seconde au plus avant le spécial.
			local after = tl.burstAt + tl.slowmo
			if hasShowcase then
				Near(tl.showcaseAt, after, 1e-9, `{rarity} : présentation dès la fin du ralenti`)
				local show = tl.revealAt - tl.showcaseAt
				True(show >= ChestArena.Showcase.minSeconds - 1e-9 and show <= 1.8, `{rarity} : présentation {show} s`)
			else
				True(tl.specialAt - after <= 1 + 1e-9, `{rarity} : temps calme d'une seconde au plus`)
			end
		end
	end)

	test("storyboard : « Passer » dès 1,5 s ; lot : objet lisible 1,2 s ; dernier coffre : fermeture", function()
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
		Equal(action(1.0, true, false, 0, true, "Chain"), "Ignore", "lot : pas avant 1,5 s non plus")
		Equal(action(0.3, false, false, 0, true, "Chain"), "Fade", "lot : coffres suivants, passer tout de suite")
		Equal(action(5, true, false, 0, false, "Skip"), "Ignore", "déjà en fin : rien")
		Equal(action(3, false, true, 0.5, true, "Chain"), "Ignore", "lot : l'objet reste lisible 1,2 s")
		Equal(action(3, false, true, 1.2, true, "Chain"), "Next", "lot : coffre suivant après 1,2 s")
		Equal(action(3, false, true, 0.1, false, "Chain"), "Close", "dernier coffre : fermeture (résumé)")
		Equal(action(9, true, true, 0.1, false, "Full"), "Close", "coffre seul : fermeture")
		-- « Passer » montre l'objet vite, pour toutes les raretés.
		for _, rarity in ALL do
			True(ChestArena.Skip.fade + R.SkipTimeline(rarity).revealAt < 0.6, `{rarity} : objet < 0,6 s`)
		end
	end)

	test("storyboard : Réduire les mouvements = fondus au noir aux changements de plan, rien ailleurs", function()
		local full = R.Timeline("Epic")
		for k = 0, 100 do
			Equal(R.ReducedVeil(full, k * 0.1), 0, "complet : aucun voile")
		end
		for _, rarity in ALL do
			local tl = R.Timeline(rarity, { reduced = true })
			local fade = ChestArena.ReducedCut.fade
			for _, at in { tl.trunk.itemsOut, tl.stopAt } do
				Near(R.ReducedVeil(tl, at), 1, 1e-9, `{rarity} réduit : noir au changement de plan ({at} s)`)
				Equal(R.ReducedVeil(tl, at - fade - 0.01), 0, `{rarity} réduit : clair avant`)
				Equal(R.ReducedVeil(tl, at + fade + 0.01), 0, `{rarity} réduit : clair après`)
				True(R.ReducedVeil(tl, at - fade / 2) > 0, `{rarity} réduit : fondu, pas une coupe`)
			end
			Near(R.ReducedVeil(tl, tl.revealAt), 0, 1e-9, `{rarity} réduit : objet lisible, sans voile`)
			Equal(tl.showcaseAt, tl.revealAt, `{rarity} réduit : pas de présentation (rien ne bouge)`)
		end
	end)

	test("storyboard : au plus UN flash blanc doux ; Réduire les flashs = jamais de blanc", function()
		for _, rarity in ALL do
			for _, soft in { false, true } do
				local tl = R.Timeline(rarity)
				local profile = R.FlashProfile(rarity, soft)
				local runs, inWhite = 0, false
				for k = 0, math.floor(tl.revealAt * 60) do
					local white = R.FlashWhite(profile, k / 60 - tl.burstAt)
					if white and not inWhite then
						runs += 1
					end
					inWhite = white
				end
				if soft then
					Equal(runs, 0, `{rarity} : Réduire les flashs, aucun blanc`)
				else
					True(runs <= 1, `{rarity} : un flash blanc au plus ({runs})`)
				end
			end
		end
		True(ChestArena.Flash.whiteSeconds <= 0.15, "flash blanc : quelques images seulement (doux)")
	end)

	test("storyboard : vibrations recalées sur la durée réelle des plans", function()
		for _, rarity in ALL do
			local tl = R.Timeline(rarity)
			local dive = R.HapticRamp("Dive", tl.burstAt - tl.stopAt - 0.08)
			local spec = ChestArena.HapticRamps.Dive
			local expected = math.clamp(tl.burstAt - tl.stopAt - 0.08, spec.minSeconds, spec.maxSeconds)
			Equal(#dive, math.max(1, math.floor(expected * 10 + 0.5)), `{rarity} : plongée, une impulsion par 100 ms`)
			Near(dive[1].intensity, spec.from, 1e-9)
			Near(dive[#dive].intensity, spec.to, 1e-9, `{rarity} : la rampe finit à l'explosion`)
			True(#dive * 0.1 <= tl.burstAt - tl.stopAt + 1e-9, `{rarity} : la rampe ne dépasse pas l'explosion`)
		end
		Equal(#R.HapticRamp("Inconnue", 1), 0, "rampe inconnue : rien")
		Equal(#R.HapticRamp("Dive", 0 / 0), math.floor(ChestArena.HapticRamps.Dive.minSeconds * 10 + 0.5), "NaN")
		True(ChestArena.Haptics.Showcase ~= nil, "présentation : petite vibration")
	end)

	test("storyboard : 6 emplacements de sons, vides = silence, chaque moment relié", function()
		for _, name in { "Ice", "Tick", "Drop", "Whoosh", "Lid", "Ding" } do
			local slot = ChestArena.SoundSlots[name]
			True(slot ~= nil, `emplacement {name}`)
			True(typeof(slot.id) == "string", `emplacement {name} : identifiant (vide permis)`)
		end
		local used: { [string]: boolean } = {}
		for key, spec in ChestArena.Sounds do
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
		for _, key in { "WhooshIn", "IceCrack", "ChestDrop", "LidBurst", "WheelTick", "ColorStep", "DiveWhoosh" } do
			True(ChestArena.Sounds[key].slot ~= nil, `{key} : relié à un emplacement`)
		end
	end)

	test("storyboard : téléphone, l'objet gagné occupe environ un tiers de la hauteur de l'image", function()
		local h = ChestArena.Reveal.ScreenHeight
		True(h >= 0.3 and h <= 0.36, `objet à {h} de la hauteur (≈ 1/3)`)
	end)
end
