--!strict
-- DailyGiftRules : texte PUR du cadeau montré en grand dans la fenêtre « Cadeau du jour » (contenu d'un jour, argent du tout 1er cadeau, Fête lancée à l'ouverture). Propriétaire : ui-ux.
-- Aucune Instance, aucun service (lisible par tests/unit/DailyGiftUi.spec). Vue : UI/DailyGift.
-- Spécification : docs/design/CALENDRIER_CADEAUX.md §11 (décision du créateur du 2026-12-10 soir, option A) et
-- docs/ui/REFONTE_UI.md §4.
-- Règles :
-- - Le client ne décide RIEN : le serveur donne l'argent et lance la Fête (DailyRules.Open, DailyGiftService). Ces
--   règles reprennent seulement ce que la Config annonce, pour que l'aperçu dise la vérité AVANT « Récupérer ».
-- - Tout 1er cadeau (DailyStreak = 0 et jour 1, même condition que DailyRules.MoneyFor) : le montant de Steve est
--   écrit en chiffres devant le reste (« 2 000 € + Fête 5 min » ; critère §11.5).
-- - Jour à Fête lancée à l'ouverture (DailyDaySpec.partyAtOpen) : la petite ligne au-dessus le dit (« Jour 1 · la Fête
--   démarre tout de suite »), pour que le joueur ne cherche pas la Fête dans sa réserve.
-- - Sans montant connu (jours ordinaires) : « Argent » (le montant dépend du revenu, décidé à l'ouverture).

local DailyGiftRules = {}

export type DaySpec = {
	day: number?,
	moneyMinutes: number?,
	moneyMinCents: number?,
	partySeconds: number?,
	partyAtOpen: boolean?,
	speedSeconds: number?,
	decor: string?,
}

local function fill(template: string, values: { [string]: string | number }): string
	local result = string.gsub(template, "{(%w+)}", function(key: string): string?
		local value = values[key]
		return if value ~= nil then tostring(value) else nil
	end)
	return result
end

local function minutes(seconds: number): number
	return math.max(1, math.floor(seconds / 60))
end

-- Vrai si ce cadeau est le tout 1er du profil (DailyRules.MoneyFor : firstEver et jour 1). `streak` = attribut
-- DailyStreak (nil tant que les données ne sont pas arrivées : jamais « 1er cadeau » par défaut).
function DailyGiftRules.FirstEver(spec: DaySpec, streak: any): boolean
	return typeof(streak) == "number" and streak <= 0 and spec.day == 1
end

-- Icône et texte du cadeau en grand. `amount` : montant écrit (« 2 000 € ») du tout 1er cadeau, sinon nil.
-- `strings` : Strings.Refonte.Daily.
function DailyGiftRules.Content(spec: DaySpec, strings: any, amount: string?): (string, string)
	local D = strings
	local hasMoney = spec.moneyMinutes ~= nil or spec.moneyMinCents ~= nil
	if amount ~= nil and amount ~= "" then
		-- Tout 1er cadeau : le montant exact de Steve devant le reste.
		if spec.partySeconds ~= nil then
			return "Party",
				fill(D.AmountPlus, {
					amount = amount,
					boost = fill(D.PartyFor, { min = minutes(spec.partySeconds) }),
				})
		elseif spec.speedSeconds ~= nil then
			return "Speed",
				fill(D.AmountPlus, {
					amount = amount,
					boost = fill(D.SpeedFor, { min = minutes(spec.speedSeconds) }),
				})
		elseif spec.decor ~= nil then
			local text = if spec.decor == "Rare" then D.DecorRare else D.Decor
			return "Gift", fill(D.AmountPlus, { amount = amount, boost = text })
		end
		return "Coin", amount
	end
	if spec.decor ~= nil then
		local text = if spec.decor == "Rare" then D.DecorRare else D.Decor
		return "Gift", if hasMoney then `{text} + {D.Money}` else text
	elseif spec.partySeconds ~= nil and hasMoney then
		return "Party", fill(D.MoneyPlus, { boost = D.PartyShort })
	elseif spec.partySeconds ~= nil then
		return "Party", fill(D.Party, { min = minutes(spec.partySeconds) })
	elseif spec.speedSeconds ~= nil and hasMoney then
		-- DEC-061 : argent + boost Vitesse (la durée est écrite dans « Tes boosts gratuits » une fois reçu).
		return "Speed", fill(D.MoneyPlus, { boost = D.SpeedShort })
	elseif spec.speedSeconds ~= nil then
		return "Speed", fill(D.Speed, { min = minutes(spec.speedSeconds) })
	end
	return "Coin", D.Money
end

-- Petite ligne au-dessus du cadeau : « Jour 3 », « Grand cadeau » (jour 7), suivie de « · la Fête démarre tout de
-- suite » quand la Fête de ce jour est lancée à l'ouverture.
function DailyGiftRules.DayLabel(index: number, spec: DaySpec, strings: any): string
	local D = strings
	local label = if index == 7 then D.Big else fill(D.Day, { day = index })
	if spec.partySeconds ~= nil and spec.partyAtOpen == true then
		return fill(D.PartyNow, { label = label })
	end
	return label
end

-- ===== Après « Récupérer » (relecture QA S3-5, 2026-12-10) =====
-- Réponse du serveur (Types/Refonte.DailyGiftResult, après DailyRules.BoostReply) : seuls les champs lus ici.
-- `partyActivated` / `speedActivated` (QA 2, S3-12) : boost du cadeau ACTIVÉ tout de suite (réserve pleine).
export type GiftReply = {
	party: any,
	partyNow: any,
	partyStarted: any,
	speed: any,
	partyActivated: any?,
	speedActivated: any?,
}
-- "Started" : Fête lancée tout de suite (message « Fête ! », tuile du HUD) ; "Stored" : Fête mise dans la réserve ;
-- "Lost" : rien n'a pu être donné (réserve pleine et plafond du jour atteint) ; "None" : pas de Fête dans ce cadeau.
export type PartyOutcome = "Started" | "Stored" | "Lost" | "None"
-- Contrôle sélectionné après le cadeau : "Day" = le ticket du jour qui vient d'être pris (Croix n'y fait rien) ;
-- "Party" / "Speed" = le mot « Utiliser » de ce boost (le joueur choisit : Croix l'utilise, Rond le garde).
export type Focus = "Day" | "Party" | "Speed"

local function positive(value: any): boolean
	return typeof(value) == "number" and value == value and value > 0
end

-- Sort de la Fête du cadeau. `partyStarted` (S3-1) fait foi ; sans lui (ancien serveur) : `partyNow`.
function DailyGiftRules.PartyOutcome(gift: GiftReply): PartyOutcome
	if typeof(gift.partyStarted) == "number" then
		if positive(gift.partyStarted) then
			return "Started"
		end
		return if positive(gift.party) then "Stored" else "Lost"
	end
	if positive(gift.party) then
		return if positive(gift.partyNow) then "Started" else "Stored"
	end
	return "None"
end

-- Sort d'un boost du cadeau, Fête ou Vitesse (QA 2, S3-12, 2026-12-10) : "Started" = Fête lancée à l'ouverture ;
-- "Activated" = réserve pleine, boost activé tout de suite (« Boost activé », jamais « Utiliser ») ; "Stored" = rangé
-- dans la réserve ; "Lost" = Fête ni lancée ni rangée ; "None" = pas de ce boost dans le cadeau.
export type BoostOutcome = "Started" | "Activated" | "Stored" | "Lost" | "None"

function DailyGiftRules.BoostOutcome(gift: GiftReply, kind: string): BoostOutcome
	if kind == "Party" then
		local outcome = DailyGiftRules.PartyOutcome(gift)
		if outcome == "Stored" and positive(gift.partyActivated) then
			return "Activated"
		end
		return outcome
	elseif kind == "Speed" then
		if not positive(gift.speed) then
			return "None"
		end
		return if positive(gift.speedActivated) then "Activated" else "Stored"
	end
	return "None"
end

-- Sélection de la manette après le cadeau. Jamais « Utiliser » de la Fête quand elle tourne déjà : Croix y dépenserait
-- une Fête de la réserve par erreur (S3-5). Un boost rangé dans la réserve : son « Utiliser » (choix immédiat).
function DailyGiftRules.FocusAfterGift(gift: GiftReply): Focus
	local outcome = DailyGiftRules.BoostOutcome(gift, "Party")
	if outcome == "Stored" then
		return "Party"
	elseif outcome == "Started" then
		return "Day"
	end
	-- Boost activé tout de suite (S3-12) : il tourne déjà, Croix sur « Utiliser » le prolongerait par erreur.
	if DailyGiftRules.BoostOutcome(gift, "Speed") == "Stored" then
		return "Speed"
	end
	return "Day"
end

-- Sélection à l'ouverture de la fenêtre : « Récupérer » si le cadeau est prêt ; sinon « Utiliser » du 1er boost en
-- réserve qui ne tourne pas déjà ; sinon le ticket du jour (jamais un « Utiliser » grisé, ni un « Utiliser » qui
-- prolongerait par erreur un boost en cours).
function DailyGiftRules.OpenFocus(ready: boolean, stock: { [string]: number }, left: { [string]: number }): string
	if ready then
		return "Claim"
	end
	for _, kind in { "Party", "Speed" } do
		if positive(stock[kind]) and not positive(left[kind]) then
			return kind
		end
	end
	return "Day"
end

-- Ligne « Fête ×2 offerte à l'ouverture du carnet » (2026-12-11, CALENDRIER_CADEAUX §11.2 option C ;
-- DailyRules.PartyWaitsForNotebook / NotebookParty) : tant que le carnet de Steve n'est pas acheté (phase autre que
-- "FreeBuild"), la Fête du 1er cadeau attend le carnet (à venir si aucun cadeau n'est ouvert, gardée sinon).
-- `replied` : la réponse du serveur contenait `partyAtNotebook` (fait foi même si la phase n'est pas encore connue).
-- `flagOn` : Daily.FirstPartyAtNotebook ; `partyAtOpen` : Days[1].partyAtOpen.
function DailyGiftRules.NotebookNote(flagOn: boolean, partyAtOpen: boolean, phase: any, replied: boolean): boolean
	if phase == "FreeBuild" then
		return false
	end
	if replied then
		return true
	end
	return flagOn and partyAtOpen and typeof(phase) == "string" and phase ~= ""
end

-- Secondes de la Fête gardée pour le carnet dans la réponse (nil : champ absent ou illisible).
function DailyGiftRules.PartyAtNotebook(gift: any): number?
	if typeof(gift) ~= "table" then
		return nil
	end
	local value = gift.partyAtNotebook
	return if positive(value) then value else nil
end

return table.freeze(DailyGiftRules)
