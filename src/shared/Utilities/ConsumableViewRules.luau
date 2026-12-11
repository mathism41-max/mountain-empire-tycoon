--!strict
-- ConsumableViewRules : vue client des objets à lancer (potions, aurore, radio) construite à partir des attributs publiés par le serveur, et contrôle local d'une demande avec les MÊMES règles que le serveur (PotionRules.Drink, AuroraRules.CanStart) ; calcul PUR. Propriétaire : lead-luau-developer.
-- Types : Types/Consumables. Utilisé par Controllers/ConsumablesController ; testé par tests/unit/ConsumableView.spec.
-- Affichage seulement : le serveur (Services/ItemsV7Service) revérifie tout et répond par ActionResult.

local AuroraRules = require(script.Parent.AuroraRules)
local CollectionSave = require(script.Parent.CollectionSave)
local Consumables = require(script.Parent.Parent.Types.Consumables)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local ItemCapabilities = require(script.Parent.Parent.Config.ItemCapabilities)
local PotionRules = require(script.Parent.PotionRules)

type ViewModel = Consumables.ViewModel
type PotionView = Consumables.PotionView
type TimerView = Consumables.TimerView
type Snapshot = Consumables.Snapshot
type Effect = "Cocoa" | "Speed" | "Poster"

local TIME_MAX = 2 ^ 31 - 1

local ConsumableViewRules = {}

-- Nombre entier >= 0 et fini (heure ou compteur publié), 0 sinon.
local function int(value: unknown): number
	if typeof(value) == "number" and value == value and value >= 0 and value <= TIME_MAX then
		return math.floor(value)
	end
	return 0
end

local function effectOf(id: string): Effect
	if id == PotionRules.CocoaId then
		return "Cocoa"
	elseif id == PotionRules.SpeedId then
		return "Speed"
	end
	return "Poster"
end

-- (durée d'une charge, durée maximale) en secondes.
local function durations(effect: Effect): (number, number)
	local P = ItemCapabilities.Potions
	if effect == "Cocoa" then
		local cup = EconomyShop.Surprises.CocoaMinutes * 60
		return cup, cup
	elseif effect == "Speed" then
		return P.SpeedMinutes * 60, P.SpeedMaxMinutes * 60
	end
	return P.AffluenceMinutes * 60, P.AffluenceMaxMinutes * 60
end

-- « a|b|c » (ordre CollectionSave.PotionIds) -> charges par potion (bornées au format).
function ConsumableViewRules.DecodeCharges(raw: unknown): { [string]: number }
	local out: { [string]: number } = {}
	local parts = if typeof(raw) == "string" then string.split(raw, "|") else {}
	for index, id in CollectionSave.PotionIds do
		local n = tonumber(parts[index])
		out[id] = if n then math.clamp(int(n), 0, CollectionSave.Limits.PotionChargesMax) else 0
	end
	return out
end

-- Fins des effets (CocoaEnds « e1|e2 », SpeedPotionEnds, PosterEnds).
function ConsumableViewRules.DecodeEnds(cocoa: unknown, speed: unknown, poster: unknown): CollectionSave.PotionEnds
	local parts = if typeof(cocoa) == "string" then string.split(cocoa, "|") else {}
	return {
		cocoa1 = int(tonumber(parts[1])),
		cocoa2 = int(tonumber(parts[2])),
		speed = int(speed),
		poster = int(poster),
	}
end

local function emptyAurora(): Consumables.AuroraView
	return {
		owned = false,
		gift = false,
		rechargeEndsAt = 0,
		skyActive = false,
		skyEndsAt = 0,
		calmUntil = 0,
		ownerName = "",
		canLaunch = false,
		blocked = "Unavailable",
		waitSeconds = 0,
	}
end

-- Vue complète à l'heure serveur `now`.
function ConsumableViewRules.Build(snap: Snapshot, now: number): ViewModel
	local available = typeof(snap.potionCharges) == "string"
	local charges = ConsumableViewRules.DecodeCharges(snap.potionCharges)
	local ends = ConsumableViewRules.DecodeEnds(snap.cocoaEnds, snap.speedEnds, snap.posterEnds)
	local potions: { PotionView } = {}
	local owned: { PotionView } = {}
	local timers: { TimerView } = {}
	for _, id in CollectionSave.PotionIds do
		local effect = effectOf(id)
		local step, max = durations(effect)
		local endsAt = if effect == "Cocoa"
			then math.max(ends.cocoa1, ends.cocoa2)
			elseif effect == "Speed" then ends.speed
			else ends.poster
		local active = available and endsAt > now
		local canUse, blocked = false, "Unavailable" :: string?
		if available then
			local result, err = PotionRules.Drink(charges, ends, id, now)
			canUse = result ~= nil
			blocked = if result then nil else (err or "NoCharge")
		end
		local view: PotionView = {
			id = id,
			effect = effect,
			charges = if available then charges[id] or 0 else 0,
			active = active,
			endsAt = if active then endsAt else 0,
			remaining = if active then math.max(0, math.ceil(endsAt - now)) else 0,
			stepSeconds = step,
			maxSeconds = max,
			canUse = canUse,
			blocked = blocked,
		}
		table.insert(potions, view)
		if view.charges > 0 then
			table.insert(owned, view)
		end
		if available then
			if effect == "Cocoa" then
				for cup, cupEnds in { ends.cocoa1, ends.cocoa2 } do
					if cupEnds > now then
						table.insert(timers, {
							id = id,
							effect = effect,
							cup = cup,
							endsAt = cupEnds,
							remaining = math.ceil(cupEnds - now),
							totalSeconds = step,
						})
					end
				end
			elseif active then
				table.insert(timers, {
					id = id,
					effect = effect,
					endsAt = endsAt,
					remaining = math.ceil(endsAt - now),
					totalSeconds = max,
				})
			end
		end
	end
	table.sort(timers, function(a, b)
		if a.endsAt ~= b.endsAt then
			return a.endsAt < b.endsAt
		end
		return a.id < b.id
	end)

	local aurora = emptyAurora()
	if available then
		local sky: AuroraRules.SkyState =
			{ activeUntil = int(snap.skyUntil), calmUntil = int(snap.skyCalmUntil), ownerUserId = 0 }
		local gift = snap.auroraGift == true
		local ownsAurora = snap.auroraOwned == true
		local nextCharge = if ownsAurora then int(snap.auroraNext) else 0
		local skyActive = AuroraRules.IsActive(sky, now)
		aurora.owned = ownsAurora
		aurora.gift = gift
		aurora.rechargeEndsAt = if nextCharge > now then nextCharge else 0
		aurora.skyActive = skyActive
		aurora.skyEndsAt = if skyActive then sky.activeUntil else 0
		aurora.calmUntil = sky.calmUntil
		aurora.ownerName = if skyActive and typeof(snap.skyOwner) == "string" then snap.skyOwner else ""
		-- Même ordre que le serveur (ItemsV7Service.onConsumableUse) : l'aurore offerte d'abord (sans recharge).
		if gift or ownsAurora then
			local ok, refusal, wait = AuroraRules.CanStart(sky, if gift then 0 else nextCharge, now)
			aurora.canLaunch = ok
			aurora.blocked = refusal
			aurora.waitSeconds = if ok then 0 else wait
		else
			aurora.blocked = "Empty"
		end
	end

	local factor = snap.spendFactor
	return {
		available = available,
		now = now,
		potions = potions,
		owned = owned,
		timers = timers,
		cocoaCups = if available then PotionRules.CocoaCups(ends, now) else 0,
		aurora = aurora,
		radio = {
			owned = available and snap.radioOwned == true,
			giftAt = if available and int(snap.radioGiftAt) > 0 then int(snap.radioGiftAt) else nil,
			spendFactor = if typeof(factor) == "number"
					and factor == factor
					and factor >= 1
					and factor <= 10
				then factor
				else 1,
		},
	}
end

-- Contrôle local d'une demande (avant l'envoi) : (acceptable, refus?, secondes d'attente). Identifiant hors de la liste
-- fermée de la Remote (PotionRules.Usable) : "Invalid".
function ConsumableViewRules.Check(view: ViewModel, itemId: unknown): (boolean, string?, number)
	if typeof(itemId) ~= "string" or PotionRules.Usable[itemId] ~= true then
		return false, "Invalid", 0
	end
	if not view.available then
		return false, "Unavailable", 0
	end
	if itemId == PotionRules.AuroraId then
		local aurora = view.aurora
		return aurora.canLaunch, aurora.blocked, aurora.waitSeconds
	end
	for _, potion in view.potions do
		if potion.id == itemId then
			return potion.canUse, potion.blocked, 0
		end
	end
	return false, "Invalid", 0
end

-- Clé de ce qui change l'interface hors compte à rebours (charges, effets qui commencent ou finissent, aurore, radio) :
-- le contrôleur ne prévient l'interface que lorsqu'elle change.
function ConsumableViewRules.Key(view: ViewModel): string
	local parts: { string } = { tostring(view.available), tostring(view.cocoaCups) }
	for _, potion in view.potions do
		table.insert(parts, `{potion.charges}:{potion.endsAt}:{potion.canUse}:{potion.blocked or ""}`)
	end
	local a = view.aurora
	table.insert(parts, `{a.owned}:{a.gift}:{a.rechargeEndsAt}:{a.skyEndsAt}:{a.calmUntil}:{a.ownerName}:{a.canLaunch}`)
	table.insert(parts, `{a.blocked or ""}:{view.radio.owned}:{view.radio.giftAt or 0}:{view.radio.spendFactor}`)
	return table.concat(parts, "|")
end

return table.freeze(ConsumableViewRules)
