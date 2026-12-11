--!strict
-- ChestArena.spec : arène 3D d'ouverture des coffres (DEC-133) : durées par rareté (plus rare = plus long, Commun > 8 s), versions rapide (3 s au plus, DEC-122), courte et mouvements réduits, angle d'arrêt de la roue, place devant la caméra, ordre du cercle, leurres d'après les chances affichées, coffre et look, mouvements du coffre, éclair, particules, teintes. Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/ChestArenaRules, Config/ChestArena, Config/ChestArenaMotion) : aucun service. Écrite le
-- 2026-12-10, NON exécutée à la livraison (aucun runner Luau hors Studio).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ChestArena = require(Shared.Config.ChestArena)
local ChestArenaMotion = require(Shared.Config.ChestArenaMotion)
local ChestArenaRules = require(Shared.Utilities.ChestArenaRules)
local EconomyShop = require(Shared.Config.EconomyShop)
local Rarities = require(Shared.Config.Rarities)
local ReasonGate = require(Shared.Utilities.ReasonGate)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near, Nil = TestKit.Equal, TestKit.True, TestKit.Near, TestKit.Nil

local R = ChestArenaRules
local TAU = 2 * math.pi
local CHEST_RARITIES = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }

local function contiguous(tl: any, label: string)
	local clock = 0
	for index, span in tl.phases do
		Near(span.start, clock, 1e-9, `{label} : phase {index} ({span.phase}) contiguë`)
		True(span.duration >= 0, `{label} : durée >= 0 ({span.phase})`)
		clock += span.duration
	end
	Equal(tl.phases[#tl.phases].phase, "Reveal", `{label} : la révélation est la dernière phase`)
	Near(tl.total, clock, 1e-9, `{label} : total = fin de la révélation`)
end

return function(test: TestKit.TestFn)
	test("Config : 8 socles, Épique violet #9650C8, arène loin de la carte, durées pour chaque rareté", function()
		Equal(ChestArena.SlotCount, 8)
		Equal(ChestArena.RarityGlow.Epic:ToHex():upper(), "9650C8")
		True(ChestArena.HiddenOrigin.Position.Magnitude > 10_000, "position cachée hors de la carte")
		for _, spec in Rarities.List do
			True(ChestArena.Timings[spec.id] ~= nil, `durées {spec.id}`)
			True(ChestArenaMotion.ByRarity[spec.id] ~= nil, `mouvements {spec.id}`)
		end
		True(
			ChestArena.RarityGlow.Limited ~= Rarities.List[#Rarities.List].color,
			"lueur Limited visible (pas le noir)"
		)
	end)

	test("durées : plus c'est rare, plus c'est long ; Commun au-delà de 8 s ; Limited = Divin", function()
		local previous = 0
		for _, rarity in CHEST_RARITIES do
			local tl = R.Timeline(rarity)
			contiguous(tl, rarity)
			True(tl.revealAt > previous, `{rarity} plus long que la rareté d'avant ({tl.revealAt} > {previous})`)
			previous = tl.revealAt
		end
		True(R.Timeline("Common").revealAt > 8, "Commun > 8 s (8 s jugé court)")
		Near(R.Timeline("Limited").revealAt, R.Timeline("Divine").revealAt, 1e-9, "Limited = Divin")
		Equal(R.Timeline("Inconnue").rarity, "Common", "rareté inconnue : Commun")
	end)

	test(
		"version rapide (lot, DEC-122) : 3 s au plus révélation comprise, mouvements accélérés, pas d'animation spéciale",
		function()
			for _, rarity in CHEST_RARITIES do
				local tl = R.Timeline(rarity, { fast = true, special = 3 })
				contiguous(tl, `{rarity} rapide`)
				True(tl.total <= ChestArena.FastMaxSeconds + 1e-6, `{rarity} rapide : {tl.total} s <= 3 s`)
				True(tl.clipSpeed >= 1, `{rarity} rapide : mouvements au moins à vitesse normale`)
				Equal(R.SpanOf(tl, "Special"), nil, `{rarity} rapide : pas de phase spéciale`)
				True(tl.turns >= 1, `{rarity} rapide : la roue tourne encore`)
			end
		end
	)

	test("mouvements réduits : roue immobile, ≈ 4 s ; version courte plus brève que la complète", function()
		for _, rarity in CHEST_RARITIES do
			local reduced = R.Timeline(rarity, { reduced = true })
			contiguous(reduced, `{rarity} réduit`)
			Equal(reduced.turns, 0, `{rarity} réduit : pas de tour de roue`)
			True(reduced.revealAt < 5, `{rarity} réduit : {reduced.revealAt} s < 5 s`)
			local short = R.Timeline(rarity, { short = true })
			True(short.revealAt < R.Timeline(rarity).revealAt, `{rarity} court < complet`)
		end
	end)

	test("animation spéciale : logée après les rayons, bornée par SpecialMaxSeconds", function()
		local tl = R.Timeline("Mythic", { special = 99 })
		local special = R.SpanOf(tl, "Special")
		True(special ~= nil, "phase spéciale présente")
		Near((special :: any).duration, ChestArena.SpecialMaxSeconds, 1e-9)
		local burst = R.SpanOf(tl, "Burst") :: any
		Near((special :: any).start, burst.start + burst.duration, 1e-9, "juste après les rayons")
		Equal(R.SpanOf(R.Timeline("Mythic", { special = 0 }), "Special"), nil, "absente à 0")
	end)

	test("phase à l'instant t : bornes et avancement", function()
		local tl = R.Timeline("Epic")
		local span, alpha = R.PhaseAt(tl, 0)
		Equal(span.phase, "Enter")
		Near(alpha, 0, 1e-9)
		local open = R.SpanOf(tl, "Open") :: any
		span, alpha = R.PhaseAt(tl, open.start + open.duration / 2)
		Equal(span.phase, "Open")
		Near(alpha, 0.5, 1e-6)
		span, alpha = R.PhaseAt(tl, tl.total + 10)
		Equal(span.phase, "Reveal")
		Near(alpha, 1, 1e-9)
	end)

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
			True(commonShare > 0.75 and commonShare < 0.95, `part de Communs {commonShare} proche de 86 %`)
		end
	)

	test("coffre posé et look de la grotte", function()
		local epic = { winner = { rarity = "Epic" }, kind = "Pine" }
		Equal(R.ChestRarity(epic :: any, "Winner"), "Epic", "rareté de l'objet gagné")
		Equal(R.ChestRarity(epic :: any, "Kind"), "Common", "genre : pin = bois")
		Equal(
			R.ChestRarity({ winner = { rarity = "Epic" }, kind = "Glow", ice = "Legendary" } :: any, "Kind"),
			"Legendary"
		)
		Equal(
			R.ChestRarity({ winner = { rarity = "Rare" }, chestRarity = "Mythic" } :: any, "Kind"),
			"Mythic",
			"demandé"
		)
		Equal(R.Look({ winner = { rarity = "Epic" } } :: any, "Epic"), "Ice")
		Equal(R.Look({ winner = { rarity = "Epic" } } :: any, "Limited"), "Obsidian", "coffre Limited = obsidienne")
		Equal(R.Look({ winner = { rarity = "Limited" } } :: any, "Divine"), "Obsidian", "objet Limited = obsidienne")
		Equal(R.Look({ winner = { rarity = "Limited" }, look = "Ice" } :: any, "Limited"), "Ice", "demandé")
	end)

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
end
