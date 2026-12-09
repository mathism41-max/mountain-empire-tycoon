--!strict
-- AuroraRules : aurore boréale (SkyAurora, COFFRES_V7 §4), calcul PUR : départ permis, recharge du propriétaire (`au`, sauvegardée), une seule aurore par serveur puis ciel calme. Propriétaire : lead-luau-developer.
-- Valeurs : Config/EconomyShop.Surprises (AuroraMinutes 10, AuroraRechargeMinutes 240, AuroraServerCalmMinutes 20).
-- Effet : givré ×2 et diamant ×2 pour TOUS les coffres ouverts sur le serveur pendant l'aurore (ChestRules.LuckMultipliers,
-- plafond ×2,25). Aucun argent, aucune XP. Testé : tests/unit/ItemsV7.spec.

local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)

export type SkyState = { activeUntil: number, calmUntil: number, ownerUserId: number }
export type AuroraRefusal = "Recharging" | "Active" | "SkyResting"

local AuroraRules = {}

function AuroraRules.NewSky(): SkyState
	return { activeUntil = 0, calmUntil = 0, ownerUserId = 0 }
end

function AuroraRules.IsActive(sky: SkyState, now: number): boolean
	return now < sky.activeUntil
end

-- Peut-on lancer une aurore ? `ownerNext` : champ `au` du propriétaire (0 = charge prête). Renvoie aussi les secondes à
-- attendre (affichage « Le ciel se repose : encore X min »). Un refus ne dépense pas la charge.
function AuroraRules.CanStart(sky: SkyState, ownerNext: number, now: number): (boolean, AuroraRefusal?, number)
	if now < ownerNext then
		return false, "Recharging", math.ceil(ownerNext - now)
	end
	if now < sky.activeUntil then
		return false, "Active", math.ceil(sky.activeUntil - now)
	end
	if now < sky.calmUntil then
		return false, "SkyResting", math.ceil(sky.calmUntil - now)
	end
	return true, nil, 0
end

-- Départ : nouveau ciel (COPIE) et nouvelle valeur de `au` pour le propriétaire.
function AuroraRules.Start(ownerUserId: number, now: number): (SkyState, number)
	local S = EconomyShop.Surprises
	local activeUntil = now + S.AuroraMinutes * 60
	return {
		activeUntil = activeUntil,
		calmUntil = activeUntil + S.AuroraServerCalmMinutes * 60,
		ownerUserId = ownerUserId,
	},
		math.floor(now + S.AuroraRechargeMinutes * 60)
end

return table.freeze(AuroraRules)
