--!strict
-- PotionsRules : règles PURES des écrans des objets à lancer (potions, affiche, aurore, radio ; DEC-136 point 2, COFFRES_V7 §4, §5, §7) : objets à proposer après un coffre, onglets de la Boutique, place des minuteurs du HUD, états d'une ligne, durées écrites, annonce de l'aurore. Propriétaire : ui-ux.
-- Écrans : UI/PotionsWindow (onglet « Potions » de la Boutique, proposition « Utiliser maintenant / Garder » après un
-- coffre), UI/ConsumablesHud (minuteurs, aurore du serveur, carte de la radio). Contrat : Types/Consumables (vue du
-- contrôleur Controllers/ConsumablesController). Testé par tests/unit/PotionsUi.spec.
-- Aucune Instance, aucune horloge : l'heure serveur `now` est donnée par l'appelant. Le serveur décide de tout ; ces
-- règles ne font que choisir quoi montrer.

local PotionsRules = {}

-- Ordre figé des lignes (chocolat, thermos, affiche, aurore) : même ordre que Types/Consumables.PotionView.
PotionsRules.Order = table.freeze({ "PotionLuckCocoa", "PotionSpeed", "PosterAdvert", "SkyAurora" })
PotionsRules.AuroraId = "SkyAurora"

local USABLE: { [string]: boolean } = {
	PotionLuckCocoa = true,
	PotionSpeed = true,
	PosterAdvert = true,
	SkyAurora = true,
}
PotionsRules.Usable = table.freeze(USABLE)

-- Clé d'icône (UI/Icons) par objet.
PotionsRules.IconKeys = table.freeze({
	PotionLuckCocoa = "Cocoa",
	PotionSpeed = "Thermos",
	PosterAdvert = "Poster",
	SkyAurora = "Aurora",
})

-- Les 12 codes de refus affichés (Types/Consumables.UseRefusal) ; "UnknownPotion" et tout code inconnu -> "Invalid".
PotionsRules.RefusalCodes = table.freeze({
	"Unavailable",
	"NoCharge",
	"CupsFull",
	"AtMax",
	"Recharging",
	"Active",
	"SkyResting",
	"Empty",
	"Pending",
	"Busy",
	"NotLoaded",
	"Invalid",
})
local KNOWN: { [string]: boolean } = {}
for _, code in PotionsRules.RefusalCodes do
	KNOWN[code] = true
end

function PotionsRules.RefusalKey(code: unknown): string
	if typeof(code) == "string" and KNOWN[code] then
		return code
	end
	return "Invalid"
end

-- Refus qui disent un temps d'attente (« revient dans 3 h 12 »).
function PotionsRules.RefusalWaits(code: string): boolean
	return code == "Recharging" or code == "SkyResting" or code == "Active"
end

-- ===== Proposition après un coffre =====

-- Objets à lancer gagnés par un lot de coffres : bonus (Types/ChestBonus.BonusResult, clé `give` lue dans
-- `bonusSpecs` = Config/EconomyShop.ChestBonus.Bonuses) et objets (cartes { id, duplicate? }). Une aurore en doublon
-- (rendue en éclats) n'est pas proposée ; une potion en doublon ajoute une charge (le filtre de la vue tranche).
-- Sans doublon, dans l'ordre figé.
function PotionsRules.Candidates(bonuses: unknown, cards: unknown, bonusSpecs: unknown): { string }
	local found: { [string]: boolean } = {}
	local specs = if typeof(bonusSpecs) == "table" then bonusSpecs :: { [string]: any } else {}
	if typeof(bonuses) == "table" then
		for _, result in bonuses :: { any } do
			local give = if typeof(result) == "table" then result.give else nil
			local spec = if typeof(give) == "string" then specs[give] else nil
			if typeof(spec) == "table" then
				if spec.effect == "Potion" and typeof(spec.target) == "string" and USABLE[spec.target] then
					found[spec.target] = true
				elseif spec.effect == "Aurora" then
					found[PotionsRules.AuroraId] = true
				end
			end
		end
	end
	if typeof(cards) == "table" then
		for _, card in cards :: { any } do
			local id = if typeof(card) == "table" then card.id else nil
			if typeof(id) == "string" and USABLE[id] then
				if not (id == PotionsRules.AuroraId and card.duplicate == true) then
					found[id] = true
				end
			end
		end
	end
	local out: { string } = {}
	for _, id in PotionsRules.Order do
		if found[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- Relecture QA ItemsV7 (2026-12-11, S2) : la proposition s'ouvre dans la même image que la fin de la révélation, la
-- sélection posée sur « Utiliser maintenant ». Un joueur qui tape Croix pour passer l'ouverture lançait l'objet sans
-- l'avoir voulu (aurore offerte comprise). Les boutons « lancer » ne répondent qu'après OfferArmSeconds ; « Garder »
-- et Rond répondent tout de suite (ils ne dépensent rien).
PotionsRules.OfferArmSeconds = 0.6

-- Un bouton « lancer » de la proposition répond-il ? `openedAt` et `now` : os.clock() de l'appelant. Valeurs illisibles :
-- non (jamais de lancement sur une horloge invalide).
function PotionsRules.OfferArmed(openedAt: unknown, now: unknown, armSeconds: number?): boolean
	if typeof(openedAt) ~= "number" or typeof(now) ~= "number" or openedAt ~= openedAt or now ~= now then
		return false
	end
	-- 1e-6 : 100.6 - 100 vaut 0.5999… en flottant ; « au délai » doit compter comme armé.
	return now - openedAt >= (armSeconds or PotionsRules.OfferArmSeconds) - 1e-6
end

-- Propositions : candidats qu'on peut lancer MAINTENANT (`canUse(id)` : ConsumableViewRules.Check de la vue). Un objet
-- qu'on ne peut pas lancer (2 tasses déjà, aurore en recharge) est gardé sans rien demander.
function PotionsRules.Offers(candidates: { string }, canUse: (id: string) -> boolean): { string }
	local out: { string } = {}
	for _, id in candidates do
		local ok, value = pcall(canUse, id)
		if ok and value == true then
			table.insert(out, id)
		end
	end
	return out
end

-- ===== Onglets de la Boutique (UI/ShopTabs) =====

-- Onglet suivant (direction +1 / -1, en boucle) parmi ceux qui existent (`isOn`), sans compter `active`. nil : seul.
function PotionsRules.NextTab(
	order: { string },
	active: string,
	direction: number,
	isOn: (tab: string) -> boolean
): string?
	local count = #order
	local start = table.find(order, active)
	if count == 0 or start == nil then
		return nil
	end
	local step = if direction < 0 then -1 else 1
	for offset = 1, count - 1 do
		local index = ((start - 1 + step * offset) % count) + 1
		local tab = order[index]
		if isOn(tab) then
			return tab
		end
	end
	return nil
end

-- ===== Minuteurs du HUD =====

export type Plates = { right: number, bottom: number }
export type TimerSlot = { right: number, top: number }

-- Coin haut droit de la rangée des minuteurs (pixels écran, repère AbsolutePosition) : sous les plaques Niveau et
-- Réputation (UI/RefonteHud.RightPlatesBottom) et sous le bandeau des soirs s'il est visible (`eveningBottom`), à
-- `gap` pixels. nil : HUD caché (plaques absentes) -> minuteurs cachés.
function PotionsRules.TimerSlot(plates: Plates?, eveningBottom: number?, gap: number): TimerSlot?
	if plates == nil then
		return nil
	end
	local bottom = plates.bottom
	if typeof(eveningBottom) == "number" and eveningBottom == eveningBottom and eveningBottom > bottom then
		bottom = eveningBottom
	end
	return { right = plates.right, top = bottom + gap }
end

export type Chip = {
	key: string, -- « PotionLuckCocoa:1 », « PotionSpeed:0 », « Aurora »
	id: string, -- objet (icône, nom)
	endsAt: number,
	totalSeconds: number, -- pour la jauge
	shared: boolean, -- aurore : effet du serveur entier
}

-- Pastilles des minuteurs : effets du joueur (vue.timers, déjà triés par fin), puis l'aurore du serveur.
function PotionsRules.Chips(view: any, now: number): { Chip }
	local out: { Chip } = {}
	if typeof(view) ~= "table" or view.available ~= true then
		return out
	end
	if typeof(view.timers) == "table" then
		for _, timer in view.timers do
			if typeof(timer) == "table" and typeof(timer.endsAt) == "number" and timer.endsAt > now then
				table.insert(out, {
					key = `{timer.id}:{timer.cup or 0}`,
					id = timer.id,
					endsAt = timer.endsAt,
					totalSeconds = if typeof(timer.totalSeconds) == "number" then timer.totalSeconds else 0,
					shared = false,
				})
			end
		end
	end
	local aurora = view.aurora
	if typeof(aurora) == "table" and aurora.skyActive == true and typeof(aurora.skyEndsAt) == "number" then
		if aurora.skyEndsAt > now then
			table.insert(out, {
				key = "Aurora",
				id = PotionsRules.AuroraId,
				endsAt = aurora.skyEndsAt,
				totalSeconds = 0,
				shared = true,
			})
		end
	end
	return out
end

-- Part restante (0..1) d'un minuteur (jauge) ; 0 sans durée connue.
function PotionsRules.Share(chip: Chip, now: number): number
	if chip.totalSeconds <= 0 then
		return 0
	end
	return math.clamp((chip.endsAt - now) / chip.totalSeconds, 0, 1)
end

-- ===== Durées écrites =====

-- « 7:05 », « 0:09 », « 1:02:03 » (secondes arrondies au-dessus, jamais négatif).
function PotionsRules.Clock(seconds: number): string
	local s = if seconds == seconds then math.max(0, math.ceil(seconds)) else 0
	local h = s // 3600
	local m = (s % 3600) // 60
	local r = s % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, r)
	end
	return string.format("%d:%02d", m, r)
end

-- Attente longue lisible : « 3 h 12 », « 2 h », « 12 min », « 45 s » (`words` : Hours, HoursOnly, Minutes, Seconds,
-- gabarits {h} {m} {s}). Minutes arrondies au-dessus.
function PotionsRules.Wait(seconds: number, words: { [string]: string }): string
	local s = if seconds == seconds then math.max(0, math.ceil(seconds)) else 0
	local function fill(template: string, values: { [string]: any }): string
		return (
			string.gsub(template, "{(%w+)}", function(key: string): string
				local value = values[key]
				return if value ~= nil then tostring(value) else ""
			end)
		)
	end
	if s < 60 then
		return fill(words.Seconds, { s = s })
	end
	local minutes = math.ceil(s / 60)
	if minutes < 60 then
		return fill(words.Minutes, { m = minutes })
	end
	local h = minutes // 60
	local m = minutes % 60
	if m == 0 then
		return fill(words.HoursOnly, { h = h })
	end
	return fill(words.Hours, { h = h, m = string.format("%02d", m) })
end

-- ===== État d'une ligne =====

export type RowState = {
	kind: "Ready" | "Active" | "Blocked" | "None" | "Gift" | "Sky" | "Recharging" | "Resting",
	seconds: number?, -- temps à écrire (fin d'effet, recharge, ciel calme)
	cups: number?, -- chocolat : tasses actives
	canUse: boolean,
	refusal: string?, -- code (RefusalKey) si canUse = false
}

-- Ligne d'une potion (Types/Consumables.PotionView) à l'heure `now`. `cups` : vue.cocoaCups.
function PotionsRules.PotionRow(potion: any, now: number, cups: number?): RowState
	local canUse = potion.canUse == true
	local refusal = if canUse then nil else PotionsRules.RefusalKey(potion.blocked)
	local active = potion.active == true and typeof(potion.endsAt) == "number" and potion.endsAt > now
	if active then
		return {
			kind = "Active",
			seconds = potion.endsAt - now,
			cups = if potion.effect == "Cocoa" then cups else nil,
			canUse = canUse,
			refusal = refusal,
		}
	end
	if (tonumber(potion.charges) or 0) <= 0 then
		return { kind = "None", canUse = false, refusal = "NoCharge" }
	end
	if canUse then
		return { kind = "Ready", canUse = true }
	end
	return { kind = "Blocked", canUse = false, refusal = refusal }
end

-- Ligne de l'aurore (Types/Consumables.AuroraView) à l'heure `now`.
function PotionsRules.AuroraRow(aurora: any, now: number): RowState
	local canLaunch = aurora.canLaunch == true
	local refusal = if canLaunch then nil else PotionsRules.RefusalKey(aurora.blocked)
	if aurora.skyActive == true and typeof(aurora.skyEndsAt) == "number" and aurora.skyEndsAt > now then
		return { kind = "Sky", seconds = aurora.skyEndsAt - now, canUse = false, refusal = refusal or "Active" }
	end
	if aurora.owned ~= true and aurora.gift ~= true then
		return { kind = "None", canUse = false, refusal = "Empty" }
	end
	if canLaunch then
		return { kind = if aurora.gift == true then "Gift" else "Ready", canUse = true }
	end
	if refusal == "Recharging" then
		local left = (tonumber(aurora.rechargeEndsAt) or 0) - now
		return { kind = "Recharging", seconds = math.max(left, 0), canUse = false, refusal = refusal }
	elseif refusal == "SkyResting" then
		local left = (tonumber(aurora.calmUntil) or 0) - now
		return { kind = "Resting", seconds = math.max(left, 0), canUse = false, refusal = refusal }
	end
	return { kind = "Blocked", canUse = false, refusal = refusal }
end

-- ===== Aurore du serveur =====

-- Une NOUVELLE aurore vient de commencer : la fin passe d'une valeur passée (ou 0) à une valeur future.
function PotionsRules.AuroraStarted(previousUntil: number, untilValue: unknown, now: number): boolean
	if typeof(untilValue) ~= "number" or untilValue ~= untilValue or untilValue <= now then
		return false
	end
	return untilValue ~= previousUntil and previousUntil <= now
end

-- Qui l'a lancée : "Self" (le joueur lui-même : message à lui), "Other" (bandeau « Aurore lancée par X »), "Anon"
-- (joueur parti « ? » ou nom absent : bandeau sans nom).
function PotionsRules.AuroraAuthor(ownerName: unknown, localNames: { string }, launchedByMe: boolean): string
	if launchedByMe then
		return "Self"
	end
	if typeof(ownerName) ~= "string" or ownerName == "" or ownerName == "?" then
		return "Anon"
	end
	for _, name in localNames do
		if name ~= "" and name == ownerName then
			return "Self"
		end
	end
	return "Other"
end

-- ===== Valeurs écrites dans les textes (tirées de la Config : jamais recopiées à la main) =====

-- `potions` = Config/ItemCapabilities.Potions ; `surprises` = Config/EconomyShop.Surprises.
function PotionsRules.EffectValues(id: string, potions: any, surprises: any): { [string]: number }
	if id == "PotionLuckCocoa" then
		return { pct = surprises.CocoaPct, min = surprises.CocoaMinutes, cups = surprises.CocoaMaxCups }
	elseif id == "PotionSpeed" then
		return { pct = potions.SpeedPct, min = potions.SpeedMinutes, max = potions.SpeedMaxMinutes }
	elseif id == "PosterAdvert" then
		return { pct = potions.AffluencePct, min = potions.AffluenceMinutes, max = potions.AffluenceMaxMinutes }
	end
	return { mult = surprises.AuroraFrostMult, min = surprises.AuroraMinutes }
end

return table.freeze(PotionsRules)
