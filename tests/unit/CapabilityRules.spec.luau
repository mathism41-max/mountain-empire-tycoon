--!strict
-- CapabilityRules.spec : voie B de la collection v6 (Utilities/CapabilityRules ; DEC-097 points 14, 15, 20 ; ECONOMIE_BOUTIQUE_V2 §17.8) : échelle de la glisse, plafond cumulé +50 %, vitesse à pied +50 % sans cumul avec le x2 du début, égalité en course, une capacité par genre, garde de vitesse, et PREUVE qu'aucune capacité ne touche l'argent, l'XP ni la réputation. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local CapabilityRules = require(ReplicatedStorage.Shared.Utilities.CapabilityRules)
local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local Chest = require(ReplicatedStorage.Shared.Types.Chest)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Near = TestKit.Equal, TestKit.True, TestKit.Near

-- Mots interdits dans un nom de capacité, d'avantage ou de champ (argent, recette, XP, réputation, récompense).
local FORBIDDEN =
	{ "money", "cash", "coin", "cent", "euro", "income", "revenue", "xp", "reputation", "reward", "price" }

-- Compare segment par segment (camelCase, chiffres, « _ ») : un segment qui COMMENCE par un mot interdit est refusé
-- (« CentsBonus », « XpGain »), mais un mot qui le contient au milieu ne l'est pas (« SecretScent » ≠ « cent »).
local function forbidden(name: string): string?
	local spaced = string.gsub(name, "(%l)(%u)", "%1 %2")
	spaced = string.gsub(spaced, "(%u)(%u%l)", "%1 %2")
	for token in string.gmatch(string.lower(spaced), "%a+") do
		for _, word in FORBIDDEN do
			if string.sub(token, 1, #word) == word then
				return word
			end
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	test("glisse : échelle du point 15 lue dans le catalogue (+5 / +10 / +15 / +20 %)", function()
		Equal(CapabilityRules.RideItemPct("RideSledWood"), 5)
		Equal(CapabilityRules.RideItemPct("RideBoardPine"), 10)
		Equal(CapabilityRules.RideItemPct("SkisGoldLeaf"), 15)
		Equal(CapabilityRules.RideItemPct("RideDogSled"), 20)
		Equal(CapabilityRules.RideItemPct("PalStoat"), 0, "un compagnon n'est pas une glisse")
		Equal(CapabilityRules.RideItemPct(nil), 0)
		Equal(CapabilityRules.RideItemPct("Inconnu"), 0)
		for _, entry in Catalog.Items do
			if entry.category == "Ride" and entry.capability and entry.capability.kind == "RideSpeed" then
				Equal(
					CapabilityRules.RideItemPct(entry.id),
					ItemCapabilities.RideSpeedPct[entry.rarity],
					`{entry.id} : échelle de sa rareté`
				)
			end
		end
	end)

	test("cumul hors course plafonné à +50 % ; en course : 0", function()
		local all = { rideItem = "RideDogSled", globePct = 10, forgePct = 10, momentumPct = 20 }
		Equal(CapabilityRules.RideBonusPct(all, false), ItemCapabilities.RideCapPct, "20 + 10 + 10 + 20 = 60 -> 50")
		Equal(CapabilityRules.RideBonusPct({ rideItem = "SkisGoldLeaf", globePct = 10 }, false), 25)
		Equal(CapabilityRules.RideBonusPct(all, true), 0, "course : égalité")
		Equal(CapabilityRules.RideBonusPct({ globePct = 0 / 0, forgePct = -30, momentumPct = math.huge }, false), 0)
		Near(CapabilityRules.AllowedSpeed(60, CapabilityRules.RideBonusPct(all, false)), 90, 1e-9)
		True(
			CapabilityRules.AllowedSpeed(80, ItemCapabilities.RideCapPct) <= 120,
			"120 studs/s au plus sur rouge et noire"
		)
	end)

	test("à pied : bottes + raquettes au plus +50 % ; x2 du début : le plus fort, jamais cumulé", function()
		Near(CapabilityRules.WalkMultiplier({ bootsPct = 25 }, false), 1.25, 1e-9)
		Near(CapabilityRules.WalkMultiplier({ bootsPct = 25, snowshoesPct = 25 }, false), 1.5, 1e-9)
		Near(CapabilityRules.WalkMultiplier({ bootsPct = 40, snowshoesPct = 40 }, false), 1.5, 1e-9, "plafond")
		Near(CapabilityRules.WalkMultiplier({ bootsPct = 25, earlyMultiplier = 2 }, false), 2, 1e-9, "pas 2,5")
		Near(CapabilityRules.WalkMultiplier({ bootsPct = 25, snowshoesPct = 25 }, true), 1, 1e-9, "course")
		Near(CapabilityRules.WalkMultiplier({ earlyMultiplier = 0 / 0 }, false), 1, 1e-9)
	end)

	test("capacités actives : objets possédés et équipés, aucune en course", function()
		local owned = { PalFoxGold = true, AuraFlurry = true, SkisGoldLeaf = true }
		local equip = { Companion = "PalFoxGold", Aura = "AuraFlurry", Ride = "SkisGoldLeaf", Title = "LampCrown" }
		local active = CapabilityRules.Active(equip, owned, false)
		True(active.SecretScent ~= nil, "renard doré")
		True(active.WalkSpeed ~= nil, "aura de bourrasque (v7)")
		True(active.RideSpeed ~= nil, "skis")
		local count = 0
		for _ in active do
			count += 1
		end
		Equal(count, 3, "objet non possédé ignoré")
		Equal(next(CapabilityRules.Active(equip, owned, true)), nil, "course : aucune capacité")
		Equal(next(CapabilityRules.Active(equip, {}, false)), nil, "rien de possédé : rien")
	end)

	test("garde de vitesse : 3 pas suspects d'affilée -> signalement ; un pas normal remet à zéro", function()
		local guard = CapabilityRules.NewGuard()
		local verdict
		guard, verdict = CapabilityRules.GuardStep(guard, 90 * 1.2, 90)
		Equal(verdict, "Ok", "dans la marge de 25 %")
		guard, verdict = CapabilityRules.GuardStep(guard, 200, 90)
		Equal(verdict, "Suspect")
		guard, verdict = CapabilityRules.GuardStep(guard, 200, 90)
		Equal(verdict, "Suspect")
		guard, verdict = CapabilityRules.GuardStep(guard, 60, 90)
		Equal(verdict, "Ok")
		Equal(guard.strikes, 0)
		for _ = 1, ItemCapabilities.SpeedGuardStrikes - 1 do
			guard, verdict = CapabilityRules.GuardStep(guard, 200, 90)
			Equal(verdict, "Suspect")
		end
		guard, verdict = CapabilityRules.GuardStep(guard, 200, 90)
		Equal(verdict, "Flag")
		Equal(guard.strikes, 0, "remis à zéro après le signalement")
		local same, ignored = CapabilityRules.GuardStep(guard, 0 / 0, 90)
		Equal(ignored, "Ok")
		Equal(same, guard, "mesure invalide ignorée")
		-- QA m8 : mesure infinie ou au-delà de 4 × le plafond : signalement immédiat ; négative : ignorée.
		local _, infinite = CapabilityRules.GuardStep(CapabilityRules.NewGuard(), math.huge, 90)
		Equal(infinite, "Flag", "vitesse infinie")
		local _, jump =
			CapabilityRules.GuardStep(CapabilityRules.NewGuard(), 90 * CapabilityRules.SpeedAbsoluteFactor + 1, 90)
		Equal(jump, "Flag", "téléportation mesurée")
		local _, negative = CapabilityRules.GuardStep(CapabilityRules.NewGuard(), -5, 90)
		Equal(negative, "Ok")
	end)

	test("PREUVE : aucune capacité ne touche l'argent, l'XP ni la réputation", function()
		-- 1. Champs d'une capacité : liste fermée, uniquement vitesse, portée, durée, recharge, nombre et avantages.
		local allowedFields = {
			kind = true,
			tier = true,
			speedPct = true,
			effectPct = true,
			range = true,
			cooldown = true,
			duration = true,
			count = true,
			perks = true,
		}
		local entries = {}
		for _, entry in Catalog.Items do
			table.insert(entries, entry)
		end
		for _, entry in Catalog.Secrets do
			table.insert(entries, entry)
		end
		for _, entry in entries do
			local capability = entry.capability
			if capability then
				for field in capability :: any do
					True(allowedFields[field] == true, `{entry.id} : champ {field}`)
				end
				True(Chest.Capabilities[capability.kind] == true, `{entry.id} : genre connu`)
				Equal(forbidden(capability.kind), nil, `{entry.id} : genre {capability.kind}`)
				for _, perk in capability.perks or {} do
					Equal(forbidden(perk), nil, `{entry.id} : avantage {perk}`)
				end
			end
		end
		-- 2. Genres de capacités : aucun nom d'argent, d'XP ni de réputation.
		for _, kind in Chest.CapabilityList do
			Equal(forbidden(kind), nil, `genre {kind}`)
		end
		-- 3. Config/ItemCapabilities : seulement des pourcentages de vitesse et des marges de contrôle.
		for field in ItemCapabilities :: any do
			Equal(forbidden(field), nil, `Config.ItemCapabilities.{field}`)
		end
		-- 4. CapabilityRules : API fermée, chaque résultat est une vitesse, une capacité ou l'état de la garde.
		local api = {
			RideItemPct = true,
			RideStatsOf = true, -- QA M3 : données de glisse (vitesse, capacités) de l'objet équipé et possédé
			RideBonusPct = true,
			WalkMultiplier = true,
			AllowedSpeed = true,
			Active = true,
			NewGuard = true,
			GuardStep = true,
			SpeedAbsoluteFactor = true, -- QA m8 : constantes de la garde (nombres, aucun effet de jeu)
			MinGuardStep = true,
		}
		for name in CapabilityRules :: any do
			True(api[name] == true, `CapabilityRules.{name} : fonction attendue`)
		end
		local guard = CapabilityRules.NewGuard()
		for field in guard :: any do
			Equal(field, "strikes")
		end
		-- 5. Une étoile ne renforce jamais une capacité : CapabilityRules ne lit ni étoiles ni givré (aucun paramètre),
		-- et le bonus d'un objet est le même avec ou sans étoiles.
		Equal(CapabilityRules.RideItemPct("SkisGoldLeaf"), ItemCapabilities.RideSpeedPct.Legendary)
	end)
end
