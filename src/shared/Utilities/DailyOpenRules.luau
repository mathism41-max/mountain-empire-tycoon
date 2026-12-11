--!strict
-- DailyOpenRules : enchaînement SERVEUR de l'ouverture du cadeau du jour (état, coffre de glace, argent), effets injectés, pour que les specs exécutent le chemin réel de DailyGiftService. Propriétaire : lead-luau-developer.
--
-- Relecture QA du 2026-12-11 (docs/reports/qa-sensibles-fable-2026-12-11.md) :
-- - S3-29 : l'enchaînement n'était exécuté par aucun test (seules les règles pures l'étaient). DailyGiftService appelle
--   maintenant `Open` avec ses vrais effets ; tests/unit/DailyParty.spec l'appelle avec des effets simulés.
-- - S3-21 : une ERREUR du coffre de glace (après ou avant l'écriture) ne laisse plus le client sans réponse : le cadeau
--   reste consommé (jamais un 2e coffre), le reste du cadeau est donné, l'anomalie est journalisée ("IceError").
-- - S3-22 : la branche « Cap » rendait `opened` (argent et Fête du cycle que CALENDRIER_CADEAUX §11 retire aux cadeaux 2
--   et 3) : elle donne maintenant le contenu RÉDUIT, sans le coffre (DailyRules.WithIce sans `ice`).
-- - S3-24 : un refus DURABLE du coffre de glace ("Invalid", "Cap") bloquait le calendrier pour toujours (état rétabli à
--   chaque essai) : le cadeau est maintenant consommé, contenu réduit sans le coffre, journalisé. Seuls les refus
--   PASSAGERS ("NotLoaded", "Unavailable", autre) rétablissent l'état (le cadeau reste prêt).
--
-- Ordre (inchangé) : état du cadeau écrit -> coffre de glace -> argent. Les boosts et le décor sont donnés ensuite par
-- le service (BoostService, ConstructionService), après un `Open` réussi.

local DailyRules = require(script.Parent.DailyRules)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type DailyData = Refonte.DailyData
type DailyGiftResult = Refonte.DailyGiftResult

local DailyOpenRules = {}

-- Texte court d'une erreur (journal).
local function errorText(value: unknown): string
	local text = tostring(value)
	if #text > 120 then
		return string.sub(text, 1, 120) .. "..."
	end
	return text
end

-- Refus du coffre de glace qui ne passeront pas en réessayant : le cadeau est donné sans le coffre (S3-22, S3-24).
local DURABLE_ICE_REFUSALS: { [string]: boolean } = table.freeze({ Invalid = true, Cap = true })

export type OpenEffects = {
	before: DailyData, -- profile.Data.daily au moment de la demande
	now: number, -- os.time() du serveur
	chestsOn: boolean, -- coffres allumés pour le joueur (ChestService.IsOn)
	store: (daily: DailyData) -> (), -- écrit data.daily + MarkDirty + attributs (synchrone)
	current: () -> DailyData, -- data.daily actuel (l'état n'est rétabli que s'il n'a pas changé entre-temps)
	openIce: (floor: string) -> (boolean, string?), -- ChestService.OpenIce ; peut lever une erreur
	pay: (cents: number) -> boolean, -- payeur réservé "DailyGift" ; peut lever une erreur
	log: (message: string) -> (), -- warn du service
}

-- Issue d'une ouverture : `notes` = anomalies journalisées ("IceError", "IceRefused:<raison>", "PayError",
-- "PayRefusedAfterIce" ; DEC-146 : "ChestsOff" = coffres du cadeau non donnés, coffres éteints pour le joueur), pour le
-- journal et les specs.
export type OpenOutcome = {
	ok: boolean,
	error: string?, -- refus renvoyé au client (ok = false)
	gift: DailyGiftResult?, -- contenu réellement donné jusqu'ici (ok = true), boosts et décor encore à donner
	notes: { string },
}

-- Contenu sans le coffre de glace, en GARDANT la réduction de §11 (`alone` : ni argent, ni Fête, ni Vitesse, ni décor).
function DailyOpenRules.WithoutIce(gift: DailyGiftResult): DailyGiftResult
	local out = table.clone(gift)
	out.ice = nil
	return out
end

function DailyOpenRules.Open(fx: OpenEffects): OpenOutcome
	local notes: { string } = {}
	local ok, refusal, out, opened = DailyRules.Open(fx.before, fx.now)
	if not ok or out == nil or opened == nil then
		return { ok = false, error = refusal or "NotReady", notes = notes }
	end
	local nextState = out
	local function restore()
		if fx.current() == nextState then
			fx.store(fx.before)
		end
	end
	local gift = opened
	-- DEC-146 : coffres éteints pour le joueur : le cadeau ne range aucun coffre gagné (réponse honnête).
	if not fx.chestsOn and gift.chests ~= nil then
		-- Play du 2026-12-11 : ce chemin était muet ; noté pour le résumé du service (« ChestsOff »).
		table.insert(notes, "ChestsOff")
		gift = DailyRules.WithoutChests(gift)
	end
	-- DEC-119 / DEC-120 : coffre de glace de ce numéro de cadeau, seulement si les coffres sont allumés pour le joueur.
	local iceFloor, alone = DailyRules.IceGift(fx.before.streak)
	if iceFloor ~= nil and fx.chestsOn then
		gift = DailyRules.WithIce(gift, iceFloor, alone)
	end
	fx.store(nextState)
	-- Le coffre de glace est donné, ou peut-être donné (erreur) : l'état ne peut plus être rétabli (jamais un 2e coffre).
	local iceTaken = false
	local ice = gift.ice
	if ice ~= nil then
		local called, iceOk, iceErr = pcall(fx.openIce, ice)
		if not called then
			-- S3-21 : erreur : on ne sait pas si le coffre a été écrit. Jamais de 2e coffre : cadeau consommé, sans le
			-- coffre dans la réponse, journalisé.
			table.insert(notes, "IceError")
			iceTaken = true
			fx.log(`coffre de glace {ice} en erreur ({errorText(iceOk)}) : cadeau consommé, donné sans le coffre`)
			gift = DailyOpenRules.WithoutIce(gift)
		elseif iceOk == true then
			iceTaken = true
		elseif DURABLE_ICE_REFUSALS[iceErr or ""] then
			-- S3-22, S3-24 : refus durable : cadeau consommé, contenu réduit sans le coffre (jamais tout le calendrier
			-- bloqué, jamais l'argent ni la Fête retirés par §11).
			table.insert(notes, `IceRefused:{iceErr}`)
			fx.log(`coffre de glace {ice} refusé ({iceErr}) : cadeau donné sans le coffre`)
			gift = DailyOpenRules.WithoutIce(gift)
		else
			-- Refus passager : l'état est rétabli, le cadeau reste prêt.
			restore()
			return { ok = false, error = iceErr or "Unavailable", notes = notes }
		end
	end
	if gift.cents > 0 then
		local called, paid = pcall(fx.pay, gift.cents)
		if not called then
			-- Erreur du payeur : on ne sait pas si l'argent est parti. Jamais de 2e versement : cadeau consommé, argent
			-- annoncé 0, journalisé.
			table.insert(notes, "PayError")
			fx.log(`argent du cadeau en erreur ({errorText(paid)}) : cadeau consommé, argent annoncé 0`)
			gift = table.clone(gift)
			gift.cents = 0
		elseif paid ~= true then
			if iceTaken then
				-- Le coffre de glace est déjà donné (ou peut-être, après une erreur) : jamais un 2e coffre.
				table.insert(notes, "PayRefusedAfterIce")
				fx.log("argent du cadeau refusé (plafond) après le coffre de glace : argent perdu")
				gift = table.clone(gift)
				gift.cents = 0
			else
				restore()
				return { ok = false, error = "Cap", notes = notes }
			end
		end
	end
	return { ok = true, gift = gift, notes = notes }
end

-- ===== MET_Debug « DailySet » (S3-29 : tests Play P-32 à P-34 ; Studio ET store de test seulement) =====

local STREAK_MAX = 100_000

local function wholeIn(value: unknown, low: number, high: number): number?
	if typeof(value) ~= "number" or value ~= value or value < low or value > high then
		return nil
	end
	return math.floor(value)
end

-- Nouvel état du cadeau (copie ; nil si un argument fourni est invalide) : `streak` (cadeaux déjà ouverts, 0..100 000),
-- `nextDay` (1..`days` ; DEC-146 : déplace la série sur ce jour de sa semaine, le contenu se lisant à la série), `readyIn` (secondes avant que le cadeau soit prêt, 0..`cooldown` ; -1 = « jamais ouvert »,
-- lastAt = 0). Un argument nil garde la valeur actuelle. `cooldown` : EconomyProgression.Daily.CooldownSeconds.
function DailyOpenRules.DebugState(
	daily: DailyData,
	streak: unknown,
	nextDay: unknown,
	readyIn: unknown,
	now: number,
	cooldown: number,
	days: number
): DailyData?
	local out = table.clone(daily)
	out.decorsOwed = table.clone(daily.decorsOwed)
	if streak ~= nil then
		local value = wholeIn(streak, 0, STREAK_MAX)
		if value == nil then
			return nil
		end
		out.streak = value
	end
	if nextDay ~= nil then
		local value = wholeIn(nextDay, 1, days)
		if value == nil then
			return nil
		end
		-- DEC-146 : le contenu se lit à la série ; « jour » place la série sur ce jour de la même semaine.
		out.streak = (out.streak // days) * days + value - 1
	end
	if readyIn ~= nil then
		if readyIn == -1 then
			out.lastAt = 0
		else
			local value = wholeIn(readyIn, 0, cooldown)
			if value == nil then
				return nil
			end
			out.lastAt = now + value - cooldown
		end
	end
	-- DEC-146 : jour et cycle déduits de la série (DailyRules.Migrate).
	return (DailyRules.Migrate(out))
end

return table.freeze(DailyOpenRules)
