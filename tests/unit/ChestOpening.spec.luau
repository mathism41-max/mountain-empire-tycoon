--!strict
-- ChestOpening.spec : ouverture des coffres (DEC-097 point 23, docs/ui/OUVERTURE_COFFRE.md) : UI/ChestOpeningRules (lumière du couvercle qui ne dépasse jamais le résultat, bandes fidèles aux chances, arrêt au milieu de l'objet gagné, résumé avec le meilleur en dernier, givré et diamant givré, rayon dès Légendaire, compteur de garantie neutre, chances affichées, blocages) et libellés de UI/Strings. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local function uiFolder(): Instance?
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	if mapped then
		return mapped
	end
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	return if client then client:FindFirstChild("UI") else nil
end

local function clientModule(name: string): any
	local folder = uiFolder()
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		-- QA m-9 (2026-12-12) : le test ÉCHOUE au lieu de passer sans rien tester.
		error(`UI/{name} introuvable : mapper src/client/UI (ServerStorage.ClientUI) dans test.project.json`, 2)
	end
	return (require :: any)(found)
end

local CHEST_ORDER = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }

local function rankOf(id: string): number
	return table.find(CHEST_ORDER, id) or 0
end

local function chestSpec(kind: string): any
	for _, spec in EconomyShop.Chests do
		if spec.kind == kind then
			return spec
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	test("lot : 1 à 10 coffres, toujours des bandes, révélation pour un seul", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		Equal(Rules.MaxBatch, 10)
		Equal(Rules.ClampBatch(0), 1)
		Equal(Rules.ClampBatch(3.7), 3)
		Equal(Rules.ClampBatch(25), 10)
		Equal(Rules.ClampBatch(0 / 0), 1, "NaN")
		Equal(Rules.UseStrips(1), true, "un seul coffre : une bande aussi (2026-12-10)")
		Equal(Rules.UseStrips(2), true)
		Equal(Rules.UseStrips(10), true)
		Equal(Rules.AfterStrips(1), "Reveal")
		Equal(Rules.AfterStrips(0), "Reveal", "borné à 1")
		Equal(Rules.AfterStrips(2), "Summary")
		Equal(Rules.AfterStrips(10), "Summary")
	end)

	test("chances : tirage aux bornes des dix-millièmes", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		-- DEC-189 : Common 7000, Rare 2000, Epic 700, Legendary 240, Mythic 50, Divine 10
		local odds = chestSpec("Pine").odds
		Equal(Rules.DrawRarity(odds, 0), "Common")
		Equal(Rules.DrawRarity(odds, 0.6999), "Common")
		Equal(Rules.DrawRarity(odds, 0.7001), "Rare")
		Equal(Rules.DrawRarity(odds, 0.99995), "Divine")
		Equal(Rules.DrawRarity(odds, 1), "Divine", "roll 1 borné")
		Nil(Rules.DrawRarity(nil, 0.5))
		Nil(Rules.DrawRarity({}, 0.5))
		Equal(Rules.LidBase(odds), "Common")
		Equal(Rules.LidBase(chestSpec("Glow").odds), "Rare", "le coffre de l'aurore n'a pas de Commun")
		Equal(Rules.TopRarity(odds), "Divine")
		Equal(Rules.TopRarity(chestSpec("Glow").odds), "Divine")
	end)

	test(
		"lumière du couvercle : ne dépasse jamais le résultat, ne redescend jamais, finit dessus avant l'ouverture",
		function()
			local Rules = clientModule("ChestOpeningRules")
			if Rules == nil then
				return
			end
			for _, kind in Chest.ChestKindList do
				local odds = chestSpec(kind).odds
				local base = Rules.LidBase(odds)
				for _, final in CHEST_ORDER do
					if (odds[final] or 0) > 0 then
						for seed = 1, 200 do
							for _, fast in { false, true } do
								local shake = 2
								local steps = Rules.LidSteps(final, base, shake, Random.new(seed), fast)
								True(#steps >= 1, "au moins une couleur")
								Equal(steps[1].at, 0, "première couleur dès le début")
								Equal(steps[#steps].rarity, final, `{kind}/{final} : finit sur la vraie rareté`)
								True(#steps - 1 <= (if fast then 1 else 3), "montées bornées")
								True(
									rankOf(steps[1].rarity) >= rankOf(base),
									"jamais sous la rareté la plus basse du coffre"
								)
								for index = 2, #steps do
									Equal(
										rankOf(steps[index].rarity),
										rankOf(steps[index - 1].rarity) + 1,
										"une rareté à la fois"
									)
									True(steps[index].at > steps[index - 1].at, "dans l'ordre")
									True(steps[index].at < shake, "avant l'ouverture")
								end
								for _, s in steps do
									True(rankOf(s.rarity) <= rankOf(final), "jamais au-dessus du résultat")
								end
							end
						end
					end
				end
			end
			-- Un Commun d'un coffre en pin : une seule couleur, aucune montée.
			Equal(#Rules.LidSteps("Common", "Common", 1, Random.new(3)), 1)
			local steps = { { rarity = "Rare", at = 0 }, { rarity = "Epic", at = 1 } }
			Equal(Rules.LidRarityAt(steps, 0.5), "Rare")
			Equal(Rules.LidRarityAt(steps, 1), "Epic")
		end
	)

	test("coffre dans le monde : durées, ouverture rapide, mouvements réduits", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		local previous = 0
		for _, id in CHEST_ORDER do
			local plan = Rules.WorldPlan(id)
			Near(plan.total, plan.appear + plan.shake + plan.open, 1e-6, "total")
			True(plan.shake >= previous, `{id} : le coffre tremble au moins aussi longtemps qu'à la rareté d'avant`)
			previous = plan.shake
			local fast = Rules.WorldPlan(id, { fast = true })
			True(fast.total < plan.total or id == "Common", "ouverture rapide plus courte")
			True(fast.total <= 1.1, "ouverture rapide : une seconde au plus")
			local still = Rules.WorldPlan(id, { reducedMotion = true })
			Equal(still.chestShake, false, "réduire les mouvements : le coffre ne tremble pas")
			Equal(still.cameraTween, false, "réduire les mouvements : caméra en coupe franche")
			True(still.lightFade > 0, "la lumière change en douceur")
		end
	end)

	test("bandes : mise en page dans la zone sûre, 9 cartes visibles au plus, cadres réutilisés", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		for _, size in { Vector2.new(902, 528), Vector2.new(600, 400), Vector2.new(1500, 900) } do
			for count = 1, 10 do
				local l = Rules.StripLayout(count, size.X, size.Y)
				True(l.visible % 2 == 1, "nombre impair : l'objet gagné au centre")
				True(l.visible >= 5 and l.visible <= Rules.MaxVisible, "5 à 9 cartes visibles")
				Equal(l.slots, l.visible + 2, "deux cadres de réserve")
				Equal(l.pitch, l.cardW + 8)
				Equal(l.viewW, l.visible * l.pitch - 8)
				True(l.cardH >= 36, "carte lisible")
				if size.Y >= 10 * 44 + 54 then
					True(l.total <= size.Y, `{count} bandes tiennent en hauteur`)
				end
			end
		end
		True(Rules.StripLayout(2, 902, 528).pips, "2 bandes : losanges lisibles")
	end)

	test("bandes : arrêts décalés, ralentissement continu, résumé après la dernière", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		for count = 1, 10 do
			for _, options in { {}, { fast = true }, { short = true } } do
				local timing = Rules.StripTiming(count, options)
				True(timing.scroll, "défilement")
				for index = 2, count do
					True(
						Rules.StopAt(timing, index) > Rules.StopAt(timing, index - 1),
						"chaque bande s'arrête après la précédente"
					)
				end
				True(Rules.SummaryAt(timing, count) > Rules.StopAt(timing, count), "résumé après la dernière bande")
			end
			True(
				Rules.SummaryAt(Rules.StripTiming(count, { fast = true }), count)
					< Rules.SummaryAt(Rules.StripTiming(count), count),
				"ouverture rapide plus courte"
			)
			Equal(
				Rules.StripTiming(count, { reducedMotion = true }).scroll,
				false,
				"mouvements réduits : pas de défilement"
			)
		end
		local spin, distance = 3, 1000
		local last = -1
		for step = 0, 40 do
			local value = Rules.StripOffset(step * spin / 40, spin, distance)
			True(value >= last, "jamais en arrière")
			True(value <= distance + 1e-6, "jamais au-delà de l'arrêt (aucun rebond)")
			last = value
		end
		Equal(Rules.StripOffset(0, spin, distance), 0)
		Near(Rules.StripOffset(spin, spin, distance), distance, 1e-6)
		Near(Rules.StripOffset(spin + 5, spin, distance), distance, 1e-6)
		-- Ralentit : la 2e moitié du temps parcourt bien moins que la 1re.
		True(distance - Rules.StripOffset(spin / 2, spin, distance) < Rules.StripOffset(spin / 2, spin, distance) / 4)
		Equal(Rules.Crossed(0, 250, 100), 2)
		Equal(Rules.Crossed(250, 250, 100), 0)
	end)

	test(
		"bandes : l'objet gagné décidé par le serveur, remplissage fidèle aux chances, arrêt au milieu",
		function()
			local Rules = clientModule("ChestOpeningRules")
			if Rules == nil then
				return
			end
			local odds = chestSpec("Pine").odds
			local random = Random.new(42)
			local counts: { [string]: number } = {}
			local fillers = 0
			for _ = 1, 400 do
				local strip = Rules.StripCards(odds, "Mythic", random)
				Equal(#strip.cards, Rules.StripLength)
				Equal(strip.cards[strip.win], "Mythic", "objet gagné à sa place")
				True(strip.win <= #strip.cards - 4, "des cartes après l'objet gagné (fenêtre pleine à l'arrêt)")
				for index, rarity in strip.cards do
					True((odds[rarity] or 0) > 0, "uniquement des raretés du coffre")
					if index ~= strip.win then
						counts[rarity] = (counts[rarity] or 0) + 1
						fillers += 1
					end
				end
			end
			for rarity, value in odds do
				Near((counts[rarity] or 0) / fillers, value / 10_000, 0.02, `part de {rarity} dans le remplissage`)
			end
			-- Arrêt : le repère tombe dans le milieu de l'objet gagné (± 18 % de sa largeur), jamais au bord d'une carte.
			local l = Rules.StripLayout(4, 902, 528)
			local stopRandom = Random.new(7)
			for _ = 1, 200 do
				local offset = Rules.StopOffset(32, l.pitch, l.cardW, stopRandom)
				True(math.abs(offset - 31 * l.pitch) <= Rules.StopJitter * l.cardW + 1e-6, "au milieu de la carte")
				local center = Rules.Window(offset, l.pitch, l.slots)
				Equal(center, 32, "l'objet gagné est dans le cadre du centre")
			end
			for _, jitter in { -0.18, 0, 0.18 } do
				local center, shift = Rules.Window(31 * l.pitch + jitter * l.cardW, l.pitch, l.slots)
				Equal(center, 32)
				True(math.abs(shift) < l.pitch / 2, "décalage dans la demi-carte")
			end
		end
	)

	test("résumé : le meilleur en dernier (secret, rang, diamant, givré, nouveau)", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		local items = {
			{ rarity = "Rare" },
			{ rarity = "Legendary", variant = "DiamondFrost" },
			{ rarity = "Common" },
			{ rarity = "Legendary" },
			{ rarity = "Epic", variant = "Frost" },
			{ rarity = "Epic" },
		}
		local order = Rules.SummaryOrder(items)
		Equal(#order, #items)
		Equal(order[#order], 2, "diamant givré Légendaire en dernier")
		Equal(order[#order - 1], 4, "puis le Légendaire")
		Equal(order[1], 3, "le Commun d'abord")
		True(Rules.Score({ rarity = "Epic", variant = "Frost" }) > Rules.Score({ rarity = "Epic" }), "givré au-dessus")
		True(
			Rules.Score({ rarity = "Rare", secret = true })
				> Rules.Score({ rarity = "Divine", variant = "DiamondFrost" })
		)
		True(
			Rules.Score({ rarity = "Rare" }) > Rules.Score({ rarity = "Rare", duplicate = true }),
			"nouveau avant doublon"
		)
		local tie = Rules.SummaryOrder({ { rarity = "Rare" }, { rarity = "Rare" } })
		Equal(tie[1], 1)
		Equal(tie[2], 2, "égalité : ordre des coffres")
		Equal(Rules.BestRarity(items), "Legendary")
		Equal(Rules.BestFrost(items), 2)
		Equal(
			Rules.BestFrost({ { rarity = "Rare", variant = "DiamondFrost" } }),
			1,
			"diamant sous Légendaire = givré"
		)
		Equal(Rules.BestFrost({ { rarity = "Rare" } }), 0)
	end)

	test("résumé d'un lot (créateur, 2026-12-11) : TOUS les gains, le meilleur d'abord, grille lisible", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		local items = {
			{ rarity = "Rare" }, -- 1
			{ rarity = "Legendary", variant = "DiamondFrost" }, -- 2 : le meilleur
			{ rarity = "Common" }, -- 3
			{ rarity = "Legendary" }, -- 4
			{ rarity = "Rare", duplicate = true }, -- 5
			{ rarity = "Rare" }, -- 6
		}
		local display = Rules.SummaryDisplay(items)
		Equal(#display, #items, "tous les gains sont montrés")
		local seen: { [number]: boolean } = {}
		for _, index in display do
			True(seen[index] == nil, `gain {index} montré une seule fois`)
			seen[index] = true
		end
		local order = Rules.SummaryOrder(items)
		Equal(display[1], order[#order], "le meilleur d'abord (le même que sa grande carte)")
		Equal(display[1], 2)
		Equal(display[2], 4, "puis le Légendaire")
		Equal(display[3], 1, "Rares nouveaux dans l'ordre des coffres")
		Equal(display[4], 6)
		Equal(display[5], 5, "doublon après les nouveaux")
		Equal(display[6], 3, "le Commun en dernier")
		-- Égalité parfaite : le meilleur est celui de SummaryOrder (le dernier coffre), les autres dans l'ordre.
		local tie = Rules.SummaryDisplay({ { rarity = "Epic" }, { rarity = "Epic" }, { rarity = "Epic" } })
		Equal(tie[1], 3)
		Equal(tie[2], 1)
		Equal(tie[3], 2)
		Equal(#Rules.SummaryDisplay({}), 0, "aucun gain : rien")
		-- Grille : une ligne jusqu'à 5 gains, deux au-delà (10 gains : 5 × 2) ; jamais plus de 5 colonnes.
		for count = 1, 10 do
			local cols, rows = Rules.SummaryGrid(count)
			True(cols * rows >= count, `{count} gains : assez de cases`)
			True(cols <= 5 and rows <= 2, `{count} gains : {cols} × {rows}`)
			Equal(rows, if count <= 5 then 1 else 2)
		end
		local cols, rows = Rules.SummaryGrid(0 / 0)
		Equal(cols, 1)
		Equal(rows, 1)
	end)

	test("givré et diamant givré : écran qui gèle, glace qui éclate, réglages respectés, gravure", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		Nil(Rules.FrostPlan(0))
		local frost = Rules.FrostPlan(1)
		local diamond = Rules.FrostPlan(2)
		Equal(frost.shatter, false, "givré : la glace fond")
		True(frost.cover < 1, "givré : les bords de l'écran")
		Equal(frost.engraveAt, -1, "givré : pas de numéro")
		Equal(diamond.shatter, true, "diamant : la glace éclate")
		Equal(diamond.cover, 1, "diamant : tout l'écran")
		True(diamond.shards > 0 and diamond.cracks > frost.cracks)
		Near(diamond.engraveAt, diamond.total, 1e-6, "numéro gravé après l'éclatement")
		True(diamond.breakSound ~= nil and frost.breakSound == nil)
		local still = Rules.FrostPlan(2, { reducedMotion = true })
		Equal(still.shards, 0, "mouvements réduits : pas d'éclats qui volent")
		Equal(still.engrave, 0, "mouvements réduits : numéro affiché d'un coup")
		Equal(Rules.FrostPlan(2, { reduceFlashes = true }).flash, 0, "moins de flashs")
		local off = Rules.FrostPlan(2, { visualEffects = "Off" })
		Equal(off.shards, 0)
		Equal(off.cracks, 0)
		True(Rules.FrostPlan(2, { short = true }).total < diamond.total, "plus court")
		Equal(Rules.Engrave("N° 12", 0), "")
		Equal(Rules.Engrave("N° 12", 1), "N° 12")
		Equal(Rules.Engrave("N° 12", 0.5), "N°", "UTF-8 : « ° » n'est jamais coupé")
		Equal(Rules.Engrave("N° 12", 2), "N° 12")
	end)

	test("rayon de lumière : dès Légendaire, plus grand à chaque rareté, diamant sur tout le serveur", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		Nil(Rules.BeamSpec("Common"))
		Nil(Rules.BeamSpec("Rare"))
		Nil(Rules.BeamSpec("Epic"))
		local previous: any = nil
		for _, id in { "Legendary", "Mythic", "Divine" } do
			local spec = Rules.BeamSpec(id)
			True(spec ~= nil, `{id} : rayon`)
			True(spec.range < math.huge, "visible des joueurs proches seulement")
			if previous then
				True(spec.height > previous.height and spec.width > previous.width, `{id} : plus grand`)
				True(spec.seconds > previous.seconds and spec.range > previous.range, `{id} : plus long, plus loin`)
			end
			previous = spec
		end
		True(Rules.BeamSpec("Limited") ~= nil, "Limited : au niveau Légendaire")
		local diamond = Rules.BeamSpec("Epic", true)
		Equal(diamond.range, math.huge, "diamant : tout le serveur")
		True(diamond.height > previous.height)
		Equal(Rules.BeamSpec("Divine").rainbow, true)
		Equal(Rules.BeamSpec("Legendary").swirl, true, "Légendaire : rubans, pas de colonne")
		for _, id in { "Limited", "Mythic", "Divine" } do
			Equal(Rules.BeamSpec(id).swirl, false, `{id} : colonne`)
		end
		Equal(Rules.BeamSpec("Legendary", true).swirl, false, "diamant : grand rayon")
		local still = Rules.BeamSpec("Divine", false, { reducedMotion = true })
		Equal(still.pulse, false)
		Equal(still.rainbow, false)
		local off = Rules.BeamSpec("Legendary", false, { visualEffects = "Off" })
		Near(off.width, Rules.BeamSpec("Legendary").width / 2, 1e-6)
		Equal(off.light, false)
		True(Rules.BeamVisible(Rules.BeamSpec("Legendary"), 100))
		Equal(Rules.BeamVisible(Rules.BeamSpec("Legendary"), 10_000), false)
		Equal(Rules.MaxBeams, 4)
	end)

	test("compteur de garantie : ligne neutre, chiffres de la Config", function()
		local Rules = clientModule("ChestOpeningRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local glow = chestSpec("Glow") -- Mythic au 10e, Divine au 30e
		local lines = Rules.PityLines(glow.pity, { 3, 18 }, Rules.TopRarity(glow.odds))
		Equal(#lines, 2)
		Equal(lines[1].remaining, 7)
		Equal(lines[2].remaining, 12)
		local headline = Rules.PityHeadline(lines)
		Equal(headline.floor, "Divine")
		Equal(Rules.PityText(headline, Strings.Chest, Strings.Rarity), "Divin garanti dans 12 coffres")
		Equal(Rules.PityText(lines[1], Strings.Chest, Strings.Rarity), "Mythique ou mieux garanti dans 7 coffres")
		local soon = Rules.PityLines(glow.pity, { 9, 29 }, "Divine")
		Equal(Rules.PityText(soon[2], Strings.Chest, Strings.Rarity), "Divin garanti au prochain coffre")
		local fresh = Rules.PityLines(glow.pity, nil, "Divine")
		Equal(fresh[2].remaining, 30, "sans compteur : la règle entière")
		local over = Rules.PityLines(glow.pity, { 50, 50 }, "Divine")
		Equal(over[1].remaining, 1, "jamais moins d'un coffre")
		Equal(#Rules.PityLines(nil, nil), 0)
		-- Ton neutre (ECONOMIE_BOUTIQUE_V2 §2.8) : ni point d'exclamation, ni « plus que ».
		for _, key in { "PityIn", "PityNext", "OrBetter" } do
			local text = string.lower(Strings.Chest[key])
			Nil(string.find(text, "!", 1, true), `{key} sans point d'exclamation`)
			Nil(string.find(text, "plus que", 1, true), `{key} sans « plus que »`)
		end
		True(
			(utf8.len(Rules.PityText(lines[1], Strings.Chest, Strings.Rarity)) :: number) <= 44,
			"44 caractères au plus"
		)
	end)

	test("chances affichées : pourcentages à la française, total 100 % pour chaque coffre", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		Equal(Rules.Percent(8600), "86 %")
		Equal(Rules.Percent(45), "0,45 %")
		Equal(Rules.Percent(5), "0,05 %")
		Equal(Rules.Percent(50), "0,5 %")
		Equal(Rules.Percent(10_000), "100 %")
		Equal(Rules.Percent(0), "0 %")
		for _, kind in Chest.ChestKindList do
			local total = 0
			local previous = 0
			for _, line in Rules.OddsLines(chestSpec(kind).odds) do
				total += line.value
				True(rankOf(line.rarity) > previous, "ordre des raretés")
				previous = rankOf(line.rarity)
			end
			Equal(total, Chest.OddsTotal, `{kind} : 100 %`)
		end
	end)

	test("blocages : rien pendant une course, une cinématique, la construction, la dameuse", function()
		local Rules = clientModule("ChestOpeningRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		Nil(Rules.BlockReason({}))
		Nil(Rules.BlockReason({ speed = 10 }))
		Equal(Rules.BlockReason({ racing = true }), "Race")
		Equal(Rules.BlockReason({ cinematic = true, racing = true }), "Cinematic", "la cinématique d'abord")
		Equal(Rules.BlockReason({ building = true }), "Build")
		Equal(Rules.BlockReason({ groomer = true }), "Groomer")
		Equal(Rules.BlockReason({ window = true }), "Window")
		Equal(Rules.BlockReason({ noCharacter = true }), "NoCharacter")
		Equal(Rules.BlockReason({ airborne = true }), "Moving")
		Equal(Rules.BlockReason({ speed = Rules.MovingSpeed + 1 }), "Moving")
		Equal(Rules.BlockReason({ snowmobile = true }), "Snowmobile", "pas en motoneige (DEC-097 point 27)")
		Equal(Rules.BlockReason({ snowmobile = true, window = true }), "Snowmobile")
		for _, reason in { "Race", "Cinematic", "Build", "Groomer", "Snowmobile", "Window", "NoCharacter", "Moving" } do
			local text = Strings.Chest.Blocked[reason]
			True(typeof(text) == "string" and (utf8.len(text) :: number) <= 60, `message {reason}`)
		end
	end)

	test("libellés : genres de coffres, bouton Passer, réglage Ouverture rapide", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		for _, kind in Chest.ChestKindList do
			True(typeof(Strings.Chest.Kinds[kind]) == "string", `nom du {kind}`)
		end
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(typeof(Strings.Chest.SkipHint[device]) == "string", `Passer ({device})`)
			True(typeof(Strings.Chest.PickerHint[device]) == "string", `aide du menu ({device})`)
		end
		for _, key in { "Open", "Skip", "SummaryTitle" } do
			True((utf8.len(Strings.Chest[key]) :: number) <= 18, `bouton {key}`)
		end
		local row = Strings.Settings.Rows.fastOpen
		True(row ~= nil and typeof(row.label) == "string" and typeof(row.help) == "string", "ligne des Paramètres")
		local Sounds = clientModule("FeedbackSounds")
		local Rules = clientModule("ChestOpeningRules")
		if Sounds == nil or Rules == nil then
			return
		end
		for _, key in { "ChestThud", "ChestClimb", "ChestCreak", "ChestTick", "ChestStop", "IceCrack", "IceShatter" } do
			True(typeof(Sounds[key]) == "string" and Sounds[key] ~= "", `son {key} relié`)
		end
		True(typeof(Sounds[Rules.FrostPlan(2).breakSound]) == "string", "son de l'éclatement")
	end)

	-- DEC-097 point 28 (ui-ux, 2026-12-09).
	test("Ouvrir encore : coffres déjà en réserve seulement, même nombre au plus", function()
		local Rules = clientModule("ChestOpeningRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		Equal(Rules.AgainCount(5, 12), 5, "même nombre")
		Equal(Rules.AgainCount(5, 3), 3, "borné par la réserve")
		Equal(Rules.AgainCount(10, 40), 10)
		Equal(Rules.AgainCount(25, 40), Rules.MaxBatch, "jamais plus de 10")
		Equal(Rules.AgainCount(5, 0), 0, "réserve vide : pas de bouton (jamais d'achat)")
		Equal(Rules.AgainCount(5, -2), 0)
		Equal(Rules.AgainCount(0 / 0, 4), 0)
		Equal(Rules.AgainCount(nil, 4), 0)
		Equal(Rules.AgainCount(3, 0 / 0), 0)
		True((utf8.len(Strings.Chest.Again) :: number) <= 18, "bouton Ouvrir encore")
		True((utf8.len(Strings.Fill(Strings.Chest.AgainCount, { n = 10 })) :: number) <= 18, "Ouvrir encore 10")
		True(typeof(Strings.Chest.Blocked.Snowmobile) == "string", "raison motoneige")
	end)

	test("battement de cœur : à l'arrêt de la bande du meilleur gain, Épique ou mieux", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		Nil(Rules.HeartbeatIndex({ { rarity = "Epic" } }), "un seul coffre : la révélation, pas de bande")
		Nil(Rules.HeartbeatIndex({ { rarity = "Common" }, { rarity = "Rare" } }), "meilleur gain Rare : rien")
		Equal(Rules.HeartbeatIndex({ { rarity = "Common" }, { rarity = "Epic" }, { rarity = "Rare" } }), 2)
		Equal(
			Rules.HeartbeatIndex({ { rarity = "Legendary" }, { rarity = "Mythic" }, { rarity = "Legendary" } }),
			2,
			"le meilleur, pas le dernier"
		)
		Equal(Rules.HeartbeatIndex({ { rarity = "Common" }, { rarity = "Common", secret = true } }), 2, "objet secret")
		True(#Rules.Heartbeat == 2, "deux coups")
		for _, pulse in Rules.Heartbeat do
			True(pulse.intensity > 0 and pulse.intensity <= 1 and pulse.ms > 0, "impulsion valide")
		end
	end)

	test("historique : 20 dernières ouvertures, la plus récente d'abord, entrées invalides ignorées", function()
		local Rules = clientModule("ChestOpeningRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local raw = {}
		for i = 1, 25 do
			table.insert(raw, { at = 1000 + i, kind = "Pine", rarity = "Common", name = `Objet {i}` })
		end
		table.insert(raw, { at = 0 / 0, kind = "Pine", rarity = "Common", name = "NaN" })
		table.insert(raw, { at = 5000, kind = "Pine", rarity = "Rare" }) -- sans nom
		table.insert(raw, "pas une table")
		local list = Rules.History(raw)
		Equal(#list, Rules.HistoryMax, "20 au plus")
		Equal(list[1].name, "Objet 25", "la plus récente d'abord")
		Equal(list[20].name, "Objet 6")
		Equal(#Rules.History(nil), 0)
		local key, n = Rules.HistoryWhen(30)
		Equal(key, "Now")
		key, n = Rules.HistoryWhen(125)
		Equal(key, "Minutes")
		Equal(n, 2)
		key, n = Rules.HistoryWhen(3 * 3600 + 5)
		Equal(key, "Hours")
		Equal(n, 3)
		key, n = Rules.HistoryWhen(2 * 86400)
		Equal(key, "Days")
		Equal(n, 2)
		key = Rules.HistoryWhen(-40) -- horloge du client en avance
		Equal(key, "Now")
		for _, k in { "Now", "Minutes", "Hours", "Days" } do
			True(typeof(Strings.Chest.HistoryWhen[k]) == "string", `âge {k}`)
		end
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(typeof(Strings.Chest.HistoryHint[device]) == "string", `aide de l'historique ({device})`)
		end
	end)

	test("arène 3D (DEC-160) : 1 à 10 coffres, demande, options, touches, écrans gardés", function()
		local Rules = clientModule("ChestOpeningRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		-- 1 à 10 coffres et une arène branchée (DEC-160 point 5) ; sinon les bandes.
		Equal(Rules.UseArena(1, true), true)
		Equal(Rules.UseArena(1, false), false, "arène absente : bandes")
		Equal(Rules.StripsForBatch, false, "bandes désactivées pour les lots (réglage)")
		Equal(Rules.UseArena(2, true), true, "lot : l'arène (PlayBatch)")
		Equal(Rules.UseArena(10, true), true)
		Equal(Rules.UseArena(2, false), false, "lot sans arène : bandes")
		Equal(Rules.UseArena(0, true), false)
		Equal(Rules.UseArena(11, true), false, "plus de 10 : découpé en lots de 10 avant")
		-- Réglage remis à vrai : les bandes reprennent les lots (le code des bandes est gardé), pas le coffre seul.
		Equal(Rules.UseArena(3, true, true), false, "réglage StripsForBatch : bandes")
		Equal(Rules.UseArena(1, true, true), true, "un seul coffre : toujours l'arène")
		-- Lot : une demande par coffre, dans l'ordre (l'index de ChestRevealed est celui des résultats).
		local requests = Rules.ArenaRequests({
			{ id = "A", rarity = "Common", name = "Un" },
			{ id = "B", rarity = "Epic", name = "Deux" },
			{ id = "C", rarity = "Limited", name = "Trois" },
		}, "Summit", "Epic")
		True(requests ~= nil)
		Equal(#requests, 3)
		Equal(requests[2].winner.id, "B")
		Equal(requests[3].winner.rarity, "Limited")
		Equal(requests[1].kind, "Summit")
		Equal(requests[1].ice, "Epic")
		Nil(
			Rules.ArenaRequests({ { rarity = "Common", name = "Un" }, { rarity = "Epic" } }, "Summit", nil),
			"un résultat invalide : nil"
		)
		Nil(Rules.ArenaRequests({}, "Summit", nil), "lot vide")
		-- Demande : l'objet tiré par le serveur, tel quel.
		local request = Rules.ArenaRequest({
			id = "Lantern",
			rarity = "Legendary",
			name = "Lanterne",
			image = "rbxassetid://1",
			icon = "Gift",
			category = "Decor",
			duplicate = true,
		}, "Summit", nil)
		True(request ~= nil)
		Equal(request.winner.id, "Lantern")
		Equal(request.winner.rarity, "Legendary")
		Equal(request.winner.name, "Lanterne")
		Equal(request.winner.image, "rbxassetid://1")
		Equal(request.winner.category, "Decor")
		Equal(request.kind, "Summit")
		Nil(request.ice)
		Nil(request.winner.duplicate, "seuls les champs de Types/ChestArena.ArenaItem")
		-- Coffre de glace : plancher transmis (chances des leurres).
		Equal(Rules.ArenaRequest({ rarity = "Epic", name = "X" }, nil, "Epic").ice, "Epic")
		Nil(Rules.ArenaRequest({ rarity = "Epic", name = "X" }, "", "").kind, "chaîne vide : rien")
		-- Objet secret : rien sur le socle (la révélation garde « ??? »).
		local secret = Rules.ArenaRequest(
			{ id = "S1", rarity = "Mythic", name = "Secret", image = "rbxassetid://2", icon = "Star", secret = true },
			"Glow",
			nil
		)
		Nil(secret.winner.name)
		Nil(secret.winner.image)
		Nil(secret.winner.icon)
		Equal(secret.winner.rarity, "Mythic", "la rareté reste (couleur du socle)")
		-- Résultat invalide : nil (les bandes prennent le relais).
		Nil(Rules.ArenaRequest(nil, "Pine", nil))
		Nil(Rules.ArenaRequest({ rarity = "Epic" }, "Pine", nil), "sans nom")
		Nil(Rules.ArenaRequest({ name = "X" }, "Pine", nil), "sans rareté")
		-- Options : son joué par la révélation, scène tenue jusqu'à la fermeture de la carte, réglages du joueur.
		local o = Rules.ArenaOptions(nil)
		Equal(o.revealSound, true, "le son de révélation est celui de l'arène (RarityReveal ne le rejoue pas)")
		Equal(o.holdAtReveal, true)
		Equal(o.reducedMotion, false)
		Equal(o.visualEffects, 0)
		local full = Rules.ArenaOptions({
			reducedMotion = true,
			reduceFlashes = true,
			visualEffects = "Off",
			fast = true,
			short = true,
		})
		Equal(full.reducedMotion, true)
		Equal(full.reduceFlashes, true)
		Equal(full.visualEffects, 2)
		Equal(full.fast, true)
		Equal(full.short, true)
		Equal(Rules.ArenaOptions({ visualEffects = "Reduced" }).visualEffects, 1)
		Equal(Rules.ArenaOptions({ reduceShake = true }).reducedMotion, true, "comme les cinématiques")
		-- Touches (DEC-160 point 5) : Rond seulement à la manette (la Croix ne passe plus rien), Espace et Entrée au clavier ;
		-- Échap reste à Roblox ; Espace dans une zone de texte : rien.
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.ButtonA, false), false, "Croix : plus de « Passer »")
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.ButtonA, true), false)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.ButtonB, false), true)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.ButtonB, true), true)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.Space, false), true)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.Return, false), true)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.Space, true), false)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.Escape, false), false)
		Equal(Rules.ArenaSkipKey(Enum.KeyCode.ButtonX, false), false)
		True(Rules.ArenaSkipGuard > 0 and Rules.ArenaSkipGap > 0)
		-- Écrans gardés pendant la scène : écran noir, « Passer », révélation (couches 29 < 30).
		for _, name in { "MET_ChestArenaOverlay", "MET_ChestArenaSkip", "MET_RarityReveal", "MET_RarityRevealVeil" } do
			True(table.find(Rules.ArenaKeep, name) ~= nil, `{name} gardé`)
		end
		True(table.find(Rules.ArenaKeep, "MET_Feedback") == nil, "textes flottants cachés")
		True(string.find(Strings.Chest.SkipHint.Gamepad, "◯", 1, true) ~= nil, "manette : Rond")
		True(string.find(Strings.Chest.SkipHint.Gamepad, "Croix", 1, true) == nil, "manette : pas de Croix")
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(typeof(Strings.Chest.SkipHint[device]) == "string", `« Passer » ({device})`)
			True(typeof(Strings.Chest.ContinueHint[device]) == "string", `« Continuer » ({device})`)
		end
	end)

	-- Play du 2026-12-10 soir : étiquettes AlwaysOnTop du monde visibles dans l'arène (UI/WorldLabels).
	test("Arène : étiquettes AlwaysOnTop du monde cachées, sauf celles de l'arène", function()
		local Rules = clientModule("ChestOpeningRules")
		if Rules == nil then
			return
		end
		Equal(Rules.ArenaRootName, "MET_ChestArena", "nom du modèle de l'arène (ChestArena/ArenaScene)")
		local function hide(isLabel: boolean, enabled: boolean, onTop: boolean, inScene: boolean): boolean
			return Rules.HideWorldLabel({ isLabel = isLabel, enabled = enabled, alwaysOnTop = onTop, inScene = inScene })
		end
		True(hide(true, true, true, false), "prix d'une plaque, bulle d'un guichet")
		True(not hide(true, true, true, true), "carte de l'objet dans l'arène")
		True(not hide(true, true, false, false), "étiquette sans AlwaysOnTop : la grotte la cache")
		True(not hide(true, false, true, false), "déjà éteinte : rien à rendre")
		True(not hide(false, true, true, false), "pas une étiquette")
	end)
end
