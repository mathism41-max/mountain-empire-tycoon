--!strict
-- RarityFx.spec : DEC-149 / DEC-150 (créateur, 2026-12-11) : échelle d'effets par rareté (Config/RarityFx, Utilities/RarityFxRules) : palier de chaque rareté, effets croissants, plan selon la distance, le réglage d'effets et « réduire les mouvements », budget de particules par objet, objets les plus proches, liseré, aurore et pulsation ; skins de la traînée de Steve (Config/SteveLegacy.Trails). Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua` et `rojo build`
-- seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Rarities = require(Shared.Config.Rarities)
local RarityFx = require(Shared.Config.RarityFx)
local RarityFxRules = require(Shared.Utilities.RarityFxRules)
local SteveLegacy = require(Shared.Config.SteveLegacy)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function hasTexture(tier: RarityFx.Tier, texture: string): boolean
	for _, p in tier.particles do
		if p.texture == texture then
			return true
		end
	end
	return false
end

local function ctx(distance: number, level: string?, reduced: boolean?): RarityFxRules.Context
	return { distance = distance, level = level or "Full", reducedMotion = reduced == true }
end

return function(test: TestKit.TestFn)
	test("Paliers : Commun, Limitée et inconnues sans effet ; Rare à Divin avec effet", function()
		True(not RarityFxRules.HasFx("Common"), "Commun")
		True(not RarityFxRules.HasFx("Limited"), "Limitée (effet à définir)")
		True(not RarityFxRules.HasFx(nil), "nil")
		True(not RarityFxRules.HasFx("Dragon"), "inconnue")
		for _, id in { "Rare", "Epic", "Legendary", "Mythic", "Divine" } do
			True(RarityFxRules.HasFx(id), id)
			True(RarityFx.Tiers[id].outline ~= nil, `liseré {id} (planches DEC-150)`)
		end
		Equal(#RarityFxRules.Tier("Common").particles, 0)
	end)

	test("Échelle DEC-149 : éclat, pulsation, étincelles, braises + traînée, aurore", function()
		local rare, epic, legendary = RarityFx.Tiers.Rare, RarityFx.Tiers.Epic, RarityFx.Tiers.Legendary
		local mythic, divine = RarityFx.Tiers.Mythic, RarityFx.Tiers.Divine
		True(hasTexture(rare, "FrostSparkle") and rare.pulse == nil, "Rare : léger éclat, sans pulsation")
		True(
			epic.pulse ~= nil and hasTexture(epic, "VioletWisp"),
			"Épique : lueur qui pulse, volutes (textures du 2026-12-11)"
		)
		True(hasTexture(legendary, "FrostSparkle") and legendary.pulse ~= nil, "Légendaire : étincelles dorées")
		True(hasTexture(mythic, "FireworkSpark") and hasTexture(mythic, "Flame"), "Mythique : braises et flammes")
		True(hasTexture(mythic, "Smoke") and mythic.trail ~= nil, "Mythique : fumée et traînée")
		True(divine.aurora ~= nil and divine.trail ~= nil, "Divin : aurore et traînée")
		True((divine.outline :: RarityFx.Outline).cycle, "Divin : couleur qui change")
		True(not (mythic.outline :: RarityFx.Outline).cycle, "seul le Divin change de couleur")
		True(rare.trail == nil and epic.trail == nil and legendary.trail == nil, "traînée dès Mythique")
		True(rare.aurora == nil and mythic.aurora == nil, "aurore : Divin seulement")
	end)

	test("Échelle croissante : plus de particules et de couches à chaque rang (2 pointes, 2 talons)", function()
		local previous = -1
		for _, id in { "Rare", "Epic", "Legendary", "Mythic" } do
			local tier = RarityFx.Tiers[id]
			local alive = RarityFxRules.Alive(tier, 2, 2)
			True(alive > previous, `{id} au-dessus du rang précédent ({alive})`)
			previous = alive
		end
		True(RarityFxRules.Rank("Divine") > RarityFxRules.Rank("Mythic"), "ordre de Config/Rarities")
		Equal(RarityFxRules.Rank("Nope"), 0)
	end)

	test("Budget : jamais plus de MaxAlivePerObject particules vivantes par objet", function()
		Equal(RarityFx.MaxAlivePerObject, 20, "Art Bible §55.3")
		for id, tier in RarityFx.Tiers do
			for _, factor in { 1, 3 } do
				for _, anchors in { 1, 2, 4 } do
					local total = 0
					for _, p in tier.particles do
						local count = anchors
						local rate = RarityFxRules.Rate(p.rate, factor, tier, anchors, anchors)
						total += rate * p.lifeMax * count
					end
					-- Arrondi des taux au 1/10 : marge d'une particule.
					True(total <= RarityFx.MaxAlivePerObject + 1, `{id} ×{factor} {anchors} repères : {total}`)
				end
			end
		end
		Equal(RarityFxRules.BudgetFactor(RarityFx.Tiers.Rare, 1, 1), 1, "Rare : sous le budget")
		True(RarityFxRules.BudgetFactor(RarityFx.Tiers.Mythic, 2, 2, 3) < 1, "traînée rapide : taux ramenés")
		Equal(RarityFxRules.Rate(2, 0, RarityFx.Tiers.Rare, 1, 1), 0, "facteur 0")
		Equal(RarityFxRules.Rate(2, 0 / 0, RarityFx.Tiers.Rare, 1, 1), 0, "NaN")
		Equal(RarityFxRules.Rate(0.7, 1, RarityFx.Tiers.Rare, 2, 0), 0.7, "Rare plein : taux de la Config")
	end)

	test("Plan : distance, effets réduits ou coupés, « réduire les mouvements »", function()
		local near = RarityFxRules.Plan(ctx(10))
		Equal(near.particles, 1)
		True(near.animate and near.light and near.outline and near.extras, "proche : tout")
		local mid = RarityFxRules.Plan(ctx(RarityFx.ParticleStuds + 1))
		Equal(mid.particles, 0, "particules coupées au-delà de ParticleStuds")
		True(mid.animate, "animation gardée jusqu'à AnimateStuds")
		local far = RarityFxRules.Plan(ctx(RarityFx.AnimateStuds + 1))
		True(not far.animate and far.outline and far.extras, "figé au-delà de AnimateStuds, liseré gardé")
		local gone = RarityFxRules.Plan(ctx(RarityFx.DrawStuds + 1))
		True(not gone.outline and not gone.light and not gone.extras, "rien au-delà de DrawStuds")
		Equal(RarityFxRules.Plan(ctx(10, "Reduced")).particles, RarityFx.ReducedFactor, "effets réduits")
		local off = RarityFxRules.Plan(ctx(10, "Off"))
		True(off.particles == 0 and not off.light and not off.outline and not off.animate, "effets coupés")
		local calm = RarityFxRules.Plan(ctx(10, "Full", true))
		Equal(calm.particles, 0, "réduire les mouvements : aucune particule")
		True(not calm.animate, "réduire les mouvements : rien ne bouge")
		True(calm.outline and calm.extras, "réduire les mouvements : liseré et traînée gardés")
		Equal(RarityFxRules.Plan(ctx(0 / 0)).outline, false, "distance invalide = loin")
		local slots = RarityFxRules.Plan({ distance = 5, level = "Full", reducedMotion = false, particleSlot = false })
		Equal(slots.particles, 0, "hors des objets les plus proches")
		local noOutline =
			RarityFxRules.Plan({ distance = 5, level = "Full", reducedMotion = false, outlineSlot = false })
		Equal(noOutline.outline, false, "hors des MaxHighlights")
	end)

	test("Ranks : les plus proches, objet du joueur local d'abord, portée", function()
		local active = RarityFxRules.Ranks({ 50, 10, 30, 70 }, nil, 2, 80)
		True(active[2] and active[3], "les 2 plus proches")
		True(not active[1] and not active[4], "les autres non")
		local mine = RarityFxRules.Ranks({ 50, 10, 30, 70 }, { [4] = true }, 2, 80)
		True(mine[4] and mine[2] and not mine[3], "objet du joueur local en premier")
		local reach = RarityFxRules.Ranks({ 10, 200, 0 / 0 }, nil, 5, 80)
		True(reach[1] and not reach[2] and not reach[3], "portée et NaN")
		local tie = RarityFxRules.Ranks({ 10, 10, 10 }, nil, 2, 80)
		True(tie[1] and tie[2] and not tie[3], "égalité : ordre stable")
		True(RarityFx.MaxParticleObjects == 6, "Art Bible §55.3 : 6 émetteurs actifs")
		True(RarityFx.MaxHighlights <= 20, "Highlight : 31 au plus dans le moteur")
	end)

	test("Pulsation et aurore", function()
		Near(RarityFxRules.Pulse(0, 2), 0, 1e-9, "creux au départ")
		Near(RarityFxRules.Pulse(1, 2), 1, 1e-9, "sommet à mi-période")
		Near(RarityFxRules.Pulse(2, 2), 0, 1e-9, "boucle")
		Equal(RarityFxRules.Pulse(1, 0), 0.5, "période nulle")
		Equal(RarityFxRules.Pulse(0 / 0, 2), 0.5, "NaN")
		local keys = RarityFx.AuroraColors
		local period = 8
		True(RarityFxRules.AuroraColor(0, period) == keys[1], "départ = 1re clé")
		local a = RarityFxRules.AuroraColor(1, period)
		local b = RarityFxRules.AuroraColor(3, period)
		True(a ~= b, "la couleur change")
		local loop = RarityFxRules.AuroraColor(period, period)
		Near(loop.R, keys[1].R, 1e-6, "boucle sans saut")
		Equal(RarityFxRules.AuroraColor(0 / 0, period), keys[1], "NaN")
		local flow = RarityFxRules.AuroraKeys(0, 5, period)
		Equal(#flow, 5)
		local shifted = RarityFxRules.AuroraKeys(1, 5, period)
		True(flow[1] ~= shifted[1], "le ruban coule (décalé dans le temps)")
		local ribbon = RarityFxRules.AuroraKeys(0, 3, period, RarityFx.RibbonColors)
		Equal(ribbon[1], RarityFx.RibbonColors[1], "rubans : couleurs vert d'eau, violet, rose")
	end)

	test("Liseré : pulsation des transparences, Divin qui suit la teinte", function()
		local epic = RarityFx.Tiers.Epic
		local outline = epic.outline :: RarityFx.Outline
		local _, _, edgeLow = RarityFxRules.OutlineLook(outline, epic.pulse, 0, nil)
		local _, _, edgeHigh = RarityFxRules.OutlineLook(outline, epic.pulse, 1, nil)
		True(edgeLow > edgeHigh, "le liseré s'estompe au creux")
		local rare = RarityFx.Tiers.Rare
		local _, _, _, fill = RarityFxRules.OutlineLook(rare.outline :: RarityFx.Outline, nil, 0.5, nil)
		Equal(fill, 1, "Rare : aucun voile")
		local divine = RarityFx.Tiers.Divine
		local hue = Color3.fromRGB(10, 200, 150)
		local edgeColor, fillColor =
			RarityFxRules.OutlineLook(divine.outline :: RarityFx.Outline, divine.pulse, 0.5, hue)
		True(edgeColor == hue and fillColor == hue, "Divin : arêtes et voile = teinte du moment")
	end)

	test("Traînée de Steve : un skin par rareté donnée, accents de l'échelle", function()
		for _, entry in SteveLegacy.Items do
			if entry.object == "SteveTrail" then
				local skin = SteveLegacy.Trails[entry.rarity :: string]
				True(skin ~= nil, `skin {entry.id}`)
				True(skin.width > 0 and skin.lifetime > 0 and #skin.colors >= 2, `valeurs {entry.id}`)
				True(skin.accent and RarityFxRules.HasFx(entry.rarity), `particules dès Épique {entry.id}`)
			end
		end
		Equal(#SteveLegacy.Trails.Divine.colors, 7, "Divin : 7 clés de l'aurore (fiche HS-2)")
		True(SteveLegacy.Assets.Cabin.folder == "Heritage", "cabine : MET_Assets.Heritage")
		True(SteveLegacy.Assets.SkiSkins.name == "MET_SkiSkins_Steve", "skins : MET_Assets.Skis.MET_SkiSkins_Steve")
		True(#Rarities.List >= 6, "raretés")
	end)

	-- QA 2026-12-11 (relecture RarityFx) : budget PS5 demandé (6 objets à particules, 8 liserés, 80 / 160 studs, 15 Hz).
	-- Une baisse de qualité se décide (Studio Director, Art Bible §55.3) : ce test la rend visible.
	test("Budget PS5 : 6 objets à particules, 8 liserés, 80 et 160 studs, pas commun à 15 Hz", function()
		Equal(RarityFx.MaxParticleObjects, 6)
		Equal(RarityFx.MaxHighlights, 8)
		Equal(RarityFx.ParticleStuds, 80)
		Equal(RarityFx.DrawStuds, 160)
		True(
			RarityFx.ParticleStuds <= RarityFx.AnimateStuds and RarityFx.AnimateStuds <= RarityFx.DrawStuds,
			"portées"
		)
		Equal(RarityFx.UpdateHz, 15)
		local nine = { 1, 2, 3, 4, 5, 6, 7, 8, 9 }
		local slots = RarityFxRules.Ranks(nine)
		local count = 0
		for _ in slots do
			count += 1
		end
		Equal(count, 6, "réglages par défaut : 6 objets à particules sur 9 proches")
	end)
end
