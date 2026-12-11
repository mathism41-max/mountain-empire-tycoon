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
-- - DEC-147 : cosmétiques « Héritage de Steve » du cadeau, nom « Skis de Steve · Épique » (rareté lue dans Config/SteveLegacy), prochain
--   cosmétique (« Demain : … ») et choix du skin porté (NextWear).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LegacyRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("LegacyRules"))

local DailyGiftRules = {}

-- Icône de chaque objet de la famille Héritage (UI/Icons).
local LEGACY_ICONS: { [string]: string } = {
	SteveSkis = "LegacySkis",
	SteveTrail = "LegacyTrail",
	SteveDog = "LegacyDog",
	SteveEggCabin = "LegacyCabin",
}

export type DaySpec = {
	day: number?,
	moneyMinutes: number?,
	moneyMinCents: number?,
	partySeconds: number?,
	partyAtOpen: boolean?,
	speedSeconds: number?,
	decor: string?,
	-- DEC-146 (CALENDRIER_SEMAINES, variante A) : éléments en plus (Types/Refonte.DailyDaySpec).
	chests: { string }?,
	earnedBoost: number?,
	cocoa: number?,
	-- DEC-147 : cosmétiques « Héritage de Steve » (identifiants de Config/SteveLegacy).
	cosmetics: { string }?,
}

-- DEC-146 : un élément d'un cadeau à plusieurs éléments (pastille sous la grosse icône + texte).
export type GiftItem = { icon: string, text: string, count: number }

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

-- ===== DEC-147 : famille « Héritage de Steve » =====

-- Nom affiché d'un cosmétique : « Skis de Steve · Épique » ; monument : son nom seul. `legacy` :
-- Strings.Refonte.Daily.Legacy ; `rarityNames` : Strings.Rarity.Names. nil si l'identifiant est inconnu.
function DailyGiftRules.CosmeticName(id: string, legacy: any, rarityNames: { [string]: string }): string?
	local spec = LegacyRules.Spec(id)
	if spec == nil then
		return nil
	end
	local object = legacy.Objects[spec.object] or spec.object
	local rarity = spec.rarity
	if rarity == nil then
		return object
	end
	return fill(legacy.Item, { object = object, rarity = rarityNames[rarity] or rarity })
end

-- Icône d'un cosmétique (UI/Icons), "Gift" si inconnu.
function DailyGiftRules.CosmeticIcon(id: string): string
	local spec = LegacyRules.Spec(id)
	return if spec then LEGACY_ICONS[spec.object] or "Gift" else "Gift"
end

-- Pastilles des cosmétiques (dans l'ordre du cadeau).
function DailyGiftRules.CosmeticItems(ids: { string }, legacy: any, rarityNames: { [string]: string }): { GiftItem }
	local items: { GiftItem } = {}
	for _, id in ids do
		local name = DailyGiftRules.CosmeticName(id, legacy, rarityNames)
		if name then
			table.insert(items, { icon = DailyGiftRules.CosmeticIcon(id), text = name, count = 1 })
		end
	end
	return items
end

-- Cosmétiques d'un jour (identifiants connus), pour l'aperçu.
function DailyGiftRules.Cosmetics(spec: DaySpec): { string }
	return LegacyRules.CosmeticsOf(spec :: any)
end

-- « Demain : Skis de Steve · Épique » (`away` = cadeaux à ouvrir avant celui qui le donne, 0 = le prochain) ou
-- « Dans 3 cadeaux : … ». nil sans nom.
function DailyGiftRules.UpcomingText(away: number, name: string?, legacy: any): string?
	if name == nil then
		return nil
	end
	if away <= 0 then
		return fill(legacy.Tomorrow, { name = name })
	end
	return fill(legacy.Later, { n = away + 1, name = name })
end

-- Choix suivant du skin porté (cycle) : `choices` = LegacyRules.Choices (skins possédés puis "Off"), `current` = choix
-- porté (identifiant, ou nil/"Off" = rien). nil si aucun choix.
function DailyGiftRules.NextWear(choices: { string }, current: string?): string?
	if #choices == 0 then
		return nil
	end
	local index = table.find(choices, current or LegacyRules.Off) or table.find(choices, LegacyRules.Off) or 0
	return choices[index % #choices + 1]
end

-- Identifiant porté pour un objet d'après la rareté publiée (attribut LegacySkis / LegacyTrail / LegacyDog) : l'objet
-- de cette rareté (unique par objet) ; nil si "" (rien porté).
function DailyGiftRules.WornId(object: string, rarity: any): string?
	if typeof(rarity) ~= "string" or rarity == "" then
		return nil
	end
	for _, id in LegacyRules.Ladder(object) do
		if LegacyRules.RarityOf(id) == rarity then
			return id
		end
	end
	return nil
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

-- ===== DEC-146 : cadeau à plusieurs éléments (coffres, boost gagné, chocolats de chance) =====

-- Éléments en plus du jour, dans l'ordre : boost gagné, coffres (regroupés par genre, seulement `chestsOn`), chocolats.
-- `names` : Strings.Chest.Kinds ; `boostSeconds` : durée du boost gagné (DailyRules.EarnedBoostOf, Config).
function DailyGiftRules.Items(
	spec: DaySpec,
	strings: any,
	names: { [string]: string },
	chestsOn: boolean,
	boostSeconds: number?,
	rarityNames: { [string]: string }?
): { GiftItem }
	local D = strings
	local items: { GiftItem } = {}
	-- DEC-147 : cosmétiques en tête (le plus désirable), si les noms de rareté sont fournis.
	if rarityNames ~= nil and D.Legacy ~= nil then
		for _, item in DailyGiftRules.CosmeticItems(DailyGiftRules.Cosmetics(spec), D.Legacy, rarityNames) do
			table.insert(items, item)
		end
	end
	local multiplier = spec.earnedBoost
	if typeof(multiplier) == "number" and boostSeconds ~= nil and boostSeconds > 0 then
		table.insert(items, {
			icon = "Star",
			text = fill(D.EarnedBoost, { mult = multiplier, min = minutes(boostSeconds) }),
			count = 1,
		})
	end
	if chestsOn then
		local order: { string } = {}
		local counts: { [string]: number } = {}
		for _, kind in spec.chests or {} do
			if typeof(kind) == "string" and names[kind] ~= nil then
				if counts[kind] == nil then
					table.insert(order, kind)
				end
				counts[kind] = (counts[kind] or 0) + 1
			end
		end
		for _, kind in order do
			local count = counts[kind]
			table.insert(items, {
				icon = if kind == "Glow" then "Aurora" else "Chest",
				text = if count > 1 then fill(D.Many, { n = count, name = names[kind] }) else names[kind],
				count = count,
			})
		end
	end
	local cocoa = spec.cocoa
	if typeof(cocoa) == "number" and cocoa >= 1 then
		local count = math.floor(cocoa)
		table.insert(items, {
			icon = "Cocoa",
			text = if count > 1 then fill(D.CocoaMany, { n = count }) else D.Cocoa,
			count = count,
		})
	end
	return items
end

-- Icône, texte complet et éléments du cadeau : la partie habituelle (Content : argent, Fête, Vitesse, décor) puis les
-- éléments en plus, joints par « + » (« Argent + Fête + Coffre alpin »). Rien du tout : D.Nothing.
function DailyGiftRules.Describe(
	spec: DaySpec,
	strings: any,
	amount: string?,
	names: { [string]: string },
	chestsOn: boolean,
	boostSeconds: number?,
	rarityNames: { [string]: string }?
): (string, string, { GiftItem })
	local D = strings
	local items = DailyGiftRules.Items(spec, strings, names, chestsOn, boostSeconds, rarityNames)
	local hasBase = spec.moneyMinutes ~= nil
		or spec.moneyMinCents ~= nil
		or spec.partySeconds ~= nil
		or spec.speedSeconds ~= nil
		or spec.decor ~= nil
		or (amount ~= nil and amount ~= "")
	local parts: { string } = {}
	local icon: string? = nil
	if hasBase then
		local baseIcon, baseText = DailyGiftRules.Content(spec, strings, amount)
		icon = baseIcon
		table.insert(parts, baseText)
	end
	for _, item in items do
		table.insert(parts, item.text)
	end
	if icon == nil then
		icon = if items[1] then items[1].icon else "Gift"
	end
	local text = if #parts > 0 then table.concat(parts, " + ") else D.Nothing
	return icon :: string, text, items
end

-- Message après « Récupérer » : ce qui a été RÉELLEMENT rangé (réponse du serveur, DailyRules.ExtrasReply) ; nil si
-- rien en plus. `gift` : réponse (chests, cocoa, earnedBoost, earnedBoostSeconds).
function DailyGiftRules.ReceivedText(gift: any, strings: any, names: { [string]: string }): string?
	if typeof(gift) ~= "table" then
		return nil
	end
	local spec: DaySpec = {
		chests = if typeof(gift.chests) == "table" then gift.chests else nil,
		earnedBoost = if typeof(gift.earnedBoost) == "number" then gift.earnedBoost else nil,
		cocoa = if typeof(gift.cocoa) == "number" then gift.cocoa else nil,
	}
	local seconds = if typeof(gift.earnedBoostSeconds) == "number" then gift.earnedBoostSeconds else nil
	local items = DailyGiftRules.Items(spec, strings, names, true, seconds)
	if #items == 0 then
		return nil
	end
	local parts: { string } = {}
	for _, item in items do
		table.insert(parts, item.text)
	end
	return fill(strings.Received, { items = table.concat(parts, " + ") })
end

-- DEC-147 : « Nouveau ! Skis de Steve · Rare » : cosmétiques RÉELLEMENT donnés (réponse `cosmetics`), nil sinon.
function DailyGiftRules.NewCosmeticsText(gift: any, strings: any, rarityNames: { [string]: string }): string?
	if typeof(gift) ~= "table" or typeof(gift.cosmetics) ~= "table" or strings.Legacy == nil then
		return nil
	end
	local names: { string } = {}
	for _, id in gift.cosmetics do
		local name = if typeof(id) == "string"
			then DailyGiftRules.CosmeticName(id, strings.Legacy, rarityNames)
			else nil
		if name then
			table.insert(names, name)
		end
	end
	if #names == 0 then
		return nil
	end
	return fill(strings.Legacy.New, { items = table.concat(names, " + ") })
end

-- Boost gagné annoncé mais PAS rangé (profil sans courbe B, réserve pleine) : message, sinon nil.
function DailyGiftRules.MissedBoostText(gift: any, strings: any): string?
	if typeof(gift) ~= "table" or typeof(gift.earnedBoostMissed) ~= "number" then
		return nil
	end
	return fill(strings.EarnedBoostMissed, { mult = gift.earnedBoostMissed })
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
