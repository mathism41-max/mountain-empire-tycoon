--!strict
-- BeautyTierRules : règles PURES d'affichage des paliers de beauté par lieu (DEC-087) : étoiles, nom du palier, ce que le palier fait acheter, montant en €/min, ce qu'il manque (beauté ou version d'un bâtiment), lieu mis en avant, bannière, suite de l'aperçu de pose. Propriétaire : ui-ux.
-- Spécification : docs/design/BEAUTE_QUI_RAPPORTE.md §2-§3 ; docs/ui/BEAUTE_PALIERS_UI.md. Contrat : Types/Beauty,
-- ClientContract (attributs BeautyTier<Lieu>, BeautyNeed<Lieu>, BeautyEarn<Lieu>, lecture seule).
-- Aucun service, aucune Instance, aucune lecture d'attribut : l'appelant (UI/StationPanel, UI/BeautyUi,
-- UI/BuildCatalog) passe les valeurs. Testé par tests/unit/BeautyTierUi.spec. Ne décide rien : le serveur calcule
-- les paliers (BeautyService) ; ici, on ne fait que les dire en clair.
--
-- API :
--   BeautyTierRules.Places                                  -- Economy.Beauty.TierPlaces (Base, Rental, Cafe, Village)
--   BeautyTierRules.Clean(value): number                    -- palier lisible 0..#Tiers (nil, NaN, hors bornes -> borné)
--   BeautyTierRules.Stars(tier): string                     -- « ★★☆☆ »
--   BeautyTierRules.Name(tier): string                      -- « Superbe » ("" au palier 0)
--   BeautyTierRules.Points(tier): number                    -- clients en plus sur 100 (0, 1, 2, 4, 6)
--   BeautyTierRules.Effect(place, points): string           -- « +4 clients sur 100 prennent un chocolat » ("" si 0)
--   BeautyTierRules.Earn(centsPerMinute): string            -- « ≈ +9 €/min » ("" si rien)
--   BeautyTierRules.Line(state): string                     -- « Café · Superbe : +4 clients … (≈ +9 €/min) »
--   BeautyTierRules.Advice(state): string                   -- ce qu'il manque pour le palier suivant
--   BeautyTierRules.PlaceEarn(state): string                -- ligne courte d'un lieu « ★★☆☆ · ≈ +4 €/min » (QA m2)
--   BeautyTierRules.LookStatus(points, place, opens, tierNow): string? -- plaque Look_* « +4 beauté → Superbe » (QA M4)
--   BeautyTierRules.Focus(states): PlaceState?              -- lieu à montrer (version qui manque > plus faible > gain)
--   BeautyTierRules.TotalEarn(states): number               -- centimes par minute, somme des lieux
--   BeautyTierRules.Banner(place, tier, points): (string, string) -- (titre, texte) de la bannière de palier
--   BeautyTierRules.PreviewSuffix(beauty, gain, tier, need, place, version?): string -- « · encore 5 pour Superbe »
--   BeautyTierRules.VillageCapHelp(): string               -- « Le village compte pour 25 au plus … » (v0.2 M3)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))

local Strings = require(script.Parent:WaitForChild("Strings"))

local BEAUTY = Economy.Beauty
local T = Strings.BeautyTiers
local MAX_TIER = #BEAUTY.Tiers

-- État d'un lieu tel que l'interface le lit (attributs du joueur, posés par le serveur).
export type PlaceState = {
	place: string, -- "Base" | "Rental" | "Cafe" | "Village"
	exists: boolean, -- lieu construit (village : ouvert)
	beauty: number, -- 0..100
	tier: number, -- 0..4
	need: number, -- version qui manque (2 ou 3 ; village : niveau d'un commerce), 0 sinon
	earn: number, -- centimes par minute (moyenne des 5 dernières minutes)
	-- Village seulement (v0.2 §3, QA M2) : beauté encore à gagner par les plaques du village / par les niveaux des
	-- commerces (attributs BeautyVillagePlatesLeft / BeautyVillageLevelsLeft) ; nil : serveur qui ne les publie pas.
	platesLeft: number?,
	levelsLeft: number?,
}

local BeautyTierRules = {}

BeautyTierRules.Places = BEAUTY.TierPlaces
BeautyTierRules.MaxTier = MAX_TIER

local function finite(value: any): number
	return if typeof(value) == "number"
			and value == value
			and value ~= math.huge
			and value ~= -math.huge
		then value
		else 0
end

function BeautyTierRules.Clean(value: any): number
	return math.clamp(math.floor(finite(value)), 0, MAX_TIER)
end

function BeautyTierRules.Stars(tier: any): string
	local count = BeautyTierRules.Clean(tier)
	return string.rep(T.StarOn, count) .. string.rep(T.StarOff, MAX_TIER - count)
end

function BeautyTierRules.Name(tier: any): string
	local value = T.Names[BeautyTierRules.Clean(tier)]
	return if typeof(value) == "string" then value else ""
end

-- Cumul de Economy.Beauty.TierPoints (borné à TierCap) : même calcul que BeautyRules.TierPointsOf.
function BeautyTierRules.Points(tier: any): number
	local total = 0
	for index = 1, BeautyTierRules.Clean(tier) do
		total += BEAUTY.TierPoints[index]
	end
	return math.min(total, BEAUTY.TierCap)
end

local function placeName(place: string): string
	local value = (Strings.Beauty.Places :: any)[place]
	return if typeof(value) == "string" then value else place
end

function BeautyTierRules.Effect(place: string, points: any): string
	local n = math.floor(finite(points))
	local template = (T.Effect :: any)[place]
	if n <= 0 or typeof(template) ~= "string" then
		return ""
	end
	return Strings.Fill(template, { n = n })
end

-- DEC-126 (euros entiers) : 900 -> « 900 € », 40 -> « 40 € », 1449 -> « 1 449 € ». Si Config/MoneyDisplay revient à
-- 100 unités par euro : arrondi à l'euro dès 10 € (« 14 € »), au centime en dessous (« 0,40 € »), jamais « ,00 ».
local function money(cents: number): string
	local perEuro = Format.UnitsPerEuro
	local units = math.floor(cents + 0.5)
	if perEuro > 1 and cents >= 10 * perEuro then
		units = math.floor(cents / perEuro + 0.5) * perEuro
	end
	return Format.MoneyCompact(units)
end

function BeautyTierRules.Earn(centsPerMinute: any): string
	local cents = finite(centsPerMinute)
	if cents < 1 then
		return ""
	end
	return Strings.Fill(T.Earn, { amount = money(cents) })
end

-- Ligne d'un lieu : palier, ce qu'il fait acheter et ce que ça rapporte en ce moment.
function BeautyTierRules.Line(state: PlaceState): string
	local tier = BeautyTierRules.Clean(state.tier)
	local name = placeName(state.place)
	if tier <= 0 then
		return Strings.Fill(T.LineNone, { place = name })
	end
	local values = {
		place = name,
		tier = BeautyTierRules.Name(tier),
		effect = BeautyTierRules.Effect(state.place, BeautyTierRules.Points(tier)),
		earn = BeautyTierRules.Earn(state.earn),
	}
	return Strings.Fill(if values.earn ~= "" then T.LineEarn else T.Line, values)
end

-- Ce qu'il manque pour le palier suivant : la version d'un bâtiment (BeautyNeed), sinon des points de beauté.
function BeautyTierRules.Advice(state: PlaceState): string
	local tier = BeautyTierRules.Clean(state.tier)
	if tier >= MAX_TIER then
		return Strings.Fill(T.Max, { place = placeName(state.place) })
	end
	local nextName = BeautyTierRules.Name(tier + 1)
	local need = math.floor(finite(state.need))
	if need > 0 then
		local template = (T.Need :: any)[state.place]
		if typeof(template) == "string" then
			return Strings.Fill(template, {
				version = (T.VersionNames :: any)[need] or tostring(need),
				level = need,
				tier = nextName,
			})
		end
	end
	local missing = math.max(1, math.ceil(BEAUTY.Tiers[tier + 1] - finite(state.beauty) - 1e-9))
	if state.place ~= "Village" then
		return Strings.Fill(T.Next, { n = missing, tier = nextName })
	end
	-- Village (v0.2 §3, QA M2) : plaques du village d'abord, puis niveaux des commerces ; si tout ce qui reste ne
	-- suffit pas (ou s'il ne reste rien), jamais de promesse impossible.
	local values = { n = missing, tier = nextName }
	if state.platesLeft == nil and state.levelsLeft == nil then
		return Strings.Fill(T.NextVillage, values)
	end
	local plates = math.max(0, finite(state.platesLeft))
	local levels = math.max(0, finite(state.levelsLeft))
	if plates + levels + 1e-9 < missing then
		if tier <= 0 then
			return Strings.Fill(T.LineNone, { place = placeName(state.place) })
		end
		return Strings.Fill(T.VillageBest, { place = placeName(state.place), tier = BeautyTierRules.Name(tier) })
	end
	return Strings.Fill(if plates > 0 then T.NextVillagePlates else T.NextVillage, values)
end

-- Ligne courte d'un lieu, à droite de sa jauge (QA m2) : étoiles, puis ce qu'il rapporte en ce moment s'il rapporte.
function BeautyTierRules.PlaceEarn(state: PlaceState): string
	local stars = BeautyTierRules.Stars(state.tier)
	local earn = BeautyTierRules.Earn(state.earn)
	if earn == "" then
		return stars
	end
	return Strings.Fill(T.PlaceEarn, { stars = stars, earn = earn })
end

-- Aide de la carte Beauté (v0.2 M3) : le village compte pour Economy.Beauty.VillageStationCap au plus.
function BeautyTierRules.VillageCapHelp(): string
	local cap = (BEAUTY :: any).VillageStationCap
	if typeof(cap) ~= "number" then
		return ""
	end
	return Strings.Fill(T.VillageCap, { cap = cap })
end

-- Ligne d'état d'une plaque d'apparence « Look_* » (QA M4), lue dans ses attributs LookPlace / LookOpensTier :
-- « +4 beauté → Superbe » (palier ouvert), « Look seulement » (hors des lieux, ou lieu déjà au plus haut palier),
-- « +4 beauté » (le palier ne bouge pas encore : la version compte quand même pour plus tard). `tierNow` : palier
-- actuel du lieu (BeautyTier<Lieu>). nil : serveur sans ces attributs (l'appelant garde l'affichage d'avant).
function BeautyTierRules.LookStatus(points: any, place: any, opens: any, tierNow: any): string?
	if typeof(opens) ~= "number" then
		return nil
	end
	local n = math.max(0, math.floor(finite(points)))
	local opened = BeautyTierRules.Clean(opens)
	if opened > 0 then
		local values = { points = n, tier = BeautyTierRules.Name(opened) }
		local text = Strings.Fill(T.Look.Opens, values)
		if (utf8.len(text) or 0) > 20 then
			text = Strings.Fill(T.Look.OpensTight, values)
		end
		return text
	end
	if typeof(place) ~= "string" or place == "" or BeautyTierRules.Clean(tierNow) >= MAX_TIER or n <= 0 then
		return T.Look.Only
	end
	return nil
end

-- Lieu à mettre en avant : d'abord un lieu bloqué par une version (il y a quelque chose de précis à faire), puis le
-- lieu construit au palier le plus bas (à égalité : beauté la plus basse, puis l'ordre des lieux), puis, tout au
-- maximum, celui qui rapporte le plus. nil : aucun lieu construit.
function BeautyTierRules.Focus(states: { PlaceState }): PlaceState?
	for _, state in states do
		if state.exists and finite(state.need) > 0 and BeautyTierRules.Clean(state.tier) < MAX_TIER then
			return state
		end
	end
	local weakest: PlaceState? = nil
	for _, state in states do
		if state.exists and BeautyTierRules.Clean(state.tier) < MAX_TIER then
			local current = weakest
			if
				current == nil
				or BeautyTierRules.Clean(state.tier) < BeautyTierRules.Clean(current.tier)
				or (
					BeautyTierRules.Clean(state.tier) == BeautyTierRules.Clean(current.tier)
					and finite(state.beauty) < finite(current.beauty)
				)
			then
				weakest = state
			end
		end
	end
	if weakest then
		return weakest
	end
	local best: PlaceState? = nil
	for _, state in states do
		if state.exists and (best == nil or finite(state.earn) > finite((best :: PlaceState).earn)) then
			best = state
		end
	end
	return best
end

function BeautyTierRules.TotalEarn(states: { PlaceState }): number
	local total = 0
	for _, state in states do
		if state.exists then
			total += math.max(0, finite(state.earn))
		end
	end
	return total
end

-- Bannière au gain d'un palier : (« ★★★ Superbe ! », « Café : +4 clients sur 100 prennent un chocolat »).
-- `points` : clients en plus sur 100 envoyés par le serveur (repli : calculés depuis le palier).
function BeautyTierRules.Banner(place: string, tier: any, points: any): (string, string)
	local clean = BeautyTierRules.Clean(tier)
	local count = math.floor(finite(points))
	if count <= 0 then
		count = BeautyTierRules.Points(clean)
	end
	local title =
		Strings.Fill(T.BannerTitle, { stars = BeautyTierRules.Stars(clean), tier = BeautyTierRules.Name(clean) })
	local effect = BeautyTierRules.Effect(place, count)
	local text = if effect ~= "" then Strings.Fill(T.Banner, { place = placeName(place), effect = effect }) else ""
	return title, text
end

-- Suite de l'aperçu de pose d'une décoration (« +22 Beauté (Café) » + « · Charmant ! » / « · encore 5 pour Superbe »).
-- `tier` nil : serveur sans paliers, rien n'est ajouté. Un lieu bloqué par une version : la version qu'il faut.
-- `version` (QA m1, attribut BeautyVersion<Lieu>) : meilleure version d'un bâtiment du lieu (village : niveau du
-- meilleur commerce) ; si elle suffit déjà au palier visé, « · Superbe ! » ; nil : serveur ancien, version demandée.
function BeautyTierRules.PreviewSuffix(
	beauty: any,
	gain: any,
	tier: any,
	need: any,
	place: string?,
	version: any?
): string
	if tier == nil then
		return ""
	end
	local current = BeautyTierRules.Clean(tier)
	if current >= MAX_TIER then
		return ""
	end
	local nextTier = current + 1
	local nextName = BeautyTierRules.Name(nextTier)
	local required = BEAUTY.TierVersion[nextTier] or 0
	local has = if typeof(version) == "number" then finite(version) else nil
	local blocked = math.floor(finite(need))
	local after = math.min(BEAUTY.PlaceCap, finite(beauty) + math.max(0, finite(gain)))
	local function versionText(value: number): string
		if place == "Village" then
			return Strings.Fill(T.Preview.ReachLevel, { tier = nextName, level = value })
		end
		return Strings.Fill(
			T.Preview.ReachVersion,
			{ tier = nextName, version = (T.VersionNames :: any)[value] or tostring(value) }
		)
	end
	if blocked > 0 then
		return versionText(blocked)
	end
	local threshold = BEAUTY.Tiers[nextTier]
	if after + 1e-9 >= threshold then
		local missingVersion = required > 0 and (has == nil or has < required)
		return if missingVersion then versionText(required) else Strings.Fill(T.Preview.Reach, { tier = nextName })
	end
	return Strings.Fill(T.Preview.Missing, { n = math.max(1, math.ceil(threshold - after - 1e-9)), tier = nextName })
end

return table.freeze(BeautyTierRules)
