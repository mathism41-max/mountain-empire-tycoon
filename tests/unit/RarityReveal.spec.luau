--!strict
-- RarityReveal.spec : échelle de prestige du déblocage par rareté (DEC-097 points 1, 3, 5 et 6 ; docs/ui/RARITY_REVEAL.md) : UI/RarityRevealRules (durées, montée stricte de chaque canal, palier Rare -> Épique, mouvement dès Légendaire, Limited au niveau Légendaire au moins, toujours passable, réglages d'accessibilité), noms de Strings.Rarity alignés sur Config/Rarities. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)() (après l'ajout de
-- "RarityReveal.spec" à EXPECTED_SPECS par le Lead).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Rarities = require(ReplicatedStorage.Shared.Config.Rarities)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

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

return function(test: TestKit.TestFn)
	test("raretés : la Config et l'échelle parlent des mêmes identifiants", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		local ids = Rules.Ids()
		Equal(#ids, #Rarities.List, "même nombre que Config/Rarities")
		for index, id in CHEST_ORDER do
			Equal(ids[index], id, `rang {index}`)
			Equal(Rules.Rank(id), index)
		end
		Equal(Rules.Rank("Limited"), 4, "Limited : rang de Légendaire")
		Equal(Rules.Rank("Inconnue"), 1, "inconnue : Commun")
		Equal(Rules.Rank(nil), 1)
		True(Rules.Known("Divine"))
		Equal(Rules.Known("Céleste"), false, "Céleste remplacée par Divine (DEC-091)")
	end)

	test("durées : ≈ 3 s Commun, 5 s Légendaire, 8 s Divine (DEC-097 point 6)", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		Near(Rules.Plan("Common").duration, 3, 0.25)
		Near(Rules.Plan("Legendary").duration, 5, 0.25)
		Near(Rules.Plan("Divine").duration, 8, 0.25)
		for _, id in Rules.Ids() do
			local plan = Rules.Plan(id)
			True(plan.skipAfter <= 0.5, `{id} : passable dès 0,5 s au plus`)
			True(plan.build + plan.burst < plan.duration, `{id} : la révélation a lieu avant la fin`)
			Equal(Rules.CanSkip(plan, 0), false, `{id} : l'appui d'ouverture ne passe rien`)
			True(Rules.CanSkip(plan, plan.skipAfter), `{id} : passable`)
		end
	end)

	test(
		"échelle : chaque rareté de coffre est au-dessus de la précédente sur chaque canal (DEC-097 point 1)",
		function()
			local Rules = clientModule("RarityRevealRules")
			if Rules == nil then
				return
			end
			local previous = nil
			for _, id in CHEST_ORDER do
				local plan = Rules.Plan(id)
				if previous then
					local p = previous
					True(plan.duration > p.duration, `{id} : durée`)
					True(plan.particles > p.particles, `{id} : particules`)
					True(plan.veil < p.veil, `{id} : voile plus solennel`)
					True(plan.tint > p.tint, `{id} : teinte`)
					True(plan.titleSize > p.titleSize, `{id} : titre`)
					True(plan.itemScale > p.itemScale, `{id} : taille de l'objet`)
					True(plan.soundVolume > p.soundVolume, `{id} : volume`)
					True(plan.chestShakes > p.chestShakes, `{id} : secousses du coffre`)
					True(plan.rays >= p.rays, `{id} : rayons`)
					True(Rules.Intensity(plan) > Rules.Intensity(p), `{id} : intensité totale`)
					True(plan.sound ~= p.sound, `{id} : son propre (DEC-097 point 6)`)
				end
				previous = plan
			end
		end
	)

	test("vrai palier entre Rare et Épique (DEC-097 point 5)", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		local rare, epic, common = Rules.Plan("Rare"), Rules.Plan("Epic"), Rules.Plan("Common")
		local news = 0
		news += if epic.beam and not rare.beam then 1 else 0
		news += if epic.rays > 0 and rare.rays == 0 then 1 else 0
		news += if epic.flash > 0 and rare.flash == 0 then 1 else 0
		news += if epic.riseSound ~= nil and rare.riseSound == nil then 1 else 0
		news += if epic.screenShake > 0 and rare.screenShake == 0 then 1 else 0
		True(news >= 3, `au moins 3 nouveautés à Épique (trouvées : {news})`)
		local jump = Rules.Intensity(epic) - Rules.Intensity(rare)
		True(jump > Rules.Intensity(rare) - Rules.Intensity(common), "le saut Rare -> Épique dépasse Commun -> Rare")
	end)

	test("mouvement de l'objet seulement à partir de Légendaire (DEC-097 point 5)", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		for _, id in CHEST_ORDER do
			Equal(Rules.Plan(id).itemMotion, Rules.Rank(id) >= 4, id)
		end
		True(Rules.Plan("Limited").itemMotion, "Limited bouge (au niveau Légendaire)")
		Equal(Rules.Plan("Legendary", { reducedMotion = true }).itemMotion, false, "Réduire les mouvements : immobile")
	end)

	test("Limited : à part, au niveau Légendaire au moins", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		local limited, legendary = Rules.Plan("Limited"), Rules.Plan("Legendary")
		True(limited.limited)
		True(Rules.Intensity(limited) >= Rules.Intensity(legendary), "intensité ≥ Légendaire")
		True(limited.duration >= legendary.duration)
		True(limited.rainbow, "caméléon : couleur qui tourne")
		Equal(Rules.Pips("Limited"), "◆")
		Equal(Rules.Pips("Epic"), "◆◆◆◇◇◇", "rang lisible sans la couleur")
	end)

	test("réglages : mouvements réduits, effets, flashs, secousses, cinématiques courtes", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		local still = Rules.Plan("Divine", { reducedMotion = true })
		Equal(still.screenShake, 0)
		Equal(still.chestShakes, 0)
		Equal(still.raySpeed, 0)
		Equal(still.shockwave, 0)
		local off = Rules.Plan("Divine", { visualEffects = "Off" })
		Equal(off.particles, 0)
		Equal(off.sparkleRain, 0)
		Equal(off.flash, 0)
		Equal(off.beam, false)
		True(off.sound ~= "", "le son reste (réglé à part)")
		local soft = Rules.Plan("Divine", { reduceFlashes = true })
		Equal(soft.flash, 0)
		Equal(soft.particles, Rules.Plan("Divine").particles // 2)
		Equal(Rules.Plan("Epic", { reduceShake = true }).screenShake, 0)
		local short = Rules.Plan("Divine", { short = true })
		True(short.duration < Rules.Plan("Divine").duration, "plus court")
		True(short.duration >= 2, "jamais sous 2 s")
		Equal(Rules.Plan("Common", { short = true }).duration >= 2, true)
	end)

	test("temps forts : anticipation, éclatement, révélation, carte", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		local plan = Rules.Plan("Epic")
		Equal(Rules.Phase(plan, 0), "Build")
		Equal(Rules.Phase(plan, plan.build), "Burst")
		Equal(Rules.Phase(plan, plan.build + plan.burst), "Reveal")
		Equal(Rules.Phase(plan, plan.duration), "Card")
		Equal(Rules.Phase(plan, 0 / 0), "Build", "NaN : début")
	end)

	test("noms et sons : Strings.Rarity et FeedbackSounds", function()
		local Rules = clientModule("RarityRevealRules")
		local Strings = clientModule("Strings")
		local Sounds = clientModule("FeedbackSounds")
		if Rules == nil or Strings == nil or Sounds == nil then
			return
		end
		for _, spec in Rarities.List do
			local name = Rules.Name(spec.id, Strings.Rarity)
			True(typeof(name) == "string" and name ~= "", spec.id)
			Equal(name, Strings.Rarity.Names[spec.id], `{spec.id} : nom de Strings`)
			True(utf8.len(name) ~= nil and (utf8.len(name) :: number) <= 12, `{spec.id} : 12 caractères au plus`)
			local plan = Rules.Plan(spec.id)
			True(typeof(Sounds[plan.sound]) == "string" and Sounds[plan.sound] ~= "", `{spec.id} : son relié`)
			if plan.titleShout then
				True(typeof(Strings.Rarity.Shout[spec.id]) == "string", `{spec.id} : titre crié`)
			end
		end
		Equal(Rules.Name("Inconnue", Strings.Rarity), Strings.Rarity.Names.Common, "repli : Commun")
		Equal(Rules.Name("Epic", nil), "Épique", "repli : nom de la Config")
	end)

	test("arène des coffres (DEC-133) : rien par-dessus la scène, carte vite, son et vibrations gardés", function()
		local Rules = clientModule("RarityRevealRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		for _, id in Rules.Ids() do
			local plan = Rules.Plan(id, nil, { variant = "Frost" })
			local arena = Rules.ForArena(plan)
			Equal(arena.flash, 0, `{id} : pas d'éclair`)
			Equal(arena.rays, 0, `{id} : pas de rayons`)
			Equal(arena.beam, false, `{id} : pas de faisceau`)
			Equal(arena.screenShake, 0, `{id} : pas de secousse`)
			Equal(arena.particles, 0, `{id} : pas d'étincelles`)
			Equal(arena.sparkleRain, 0)
			Equal(arena.shockwave, 0)
			Equal(arena.chestShakes, 0)
			Equal(arena.veil, 1, `{id} : pas de voile`)
			Equal(arena.tint, 0, `{id} : pas de teinte`)
			Equal(arena.itemMotion, false)
			Equal(arena.riseSound, nil)
			Equal(arena.itemScale, Rules.ArenaCardScale)
			True(arena.duration <= plan.build + plan.burst + Rules.ArenaReveal + 1e-9, `{id} : carte vite`)
			True(arena.duration <= plan.duration, `{id} : jamais plus long`)
			True(arena.skipAfter <= arena.duration)
			True(arena.nameAt <= arena.duration, `{id} : nom visible à la carte`)
			Equal(arena.sound, plan.sound, `{id} : son de la rareté gardé`)
			Equal(arena.extraSound, plan.extraSound)
			Equal(#arena.haptic, #plan.haptic, `{id} : vibrations gardées`)
			Equal(arena.frost, plan.frost, `{id} : glace du givré gardée`)
			Equal(arena.titleShout, true, `{id} : rareté écrite en gros dans l'arène (téléphone)`)
			True(typeof(Strings.Rarity.Shout[id]) == "string", `{id} : titre crié de l'arène`)
			Equal(arena.rarity, plan.rarity)
			True(plan ~= arena, "copie : le plan d'origine n'est pas modifié")
		end
		local plain = Rules.Plan("Divine")
		local before = plain.flash
		Rules.ForArena(plain)
		Equal(plain.flash, before, "plan d'origine intact")
		local secret = Rules.ForArena(Rules.Plan("Epic", nil, { secret = true }))
		True(secret.secret, "objet secret gardé")
		True(secret.nameAt <= secret.duration)
	end)
end
