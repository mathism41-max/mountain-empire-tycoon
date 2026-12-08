--!strict
-- VillageText : textes calculés du village de montagne (nom, icône et effet en clair d'une plaque, effet réel du poste de secours, état lu dans VillageState). Propriétaire : ui-ux.
-- Spécification : docs/ui/VILLAGE_UI.md ; docs/design/VILLAGE.md v1.1 §3.1, §3.2 (règle 1 : « Gare : quai · 400 € ·
-- +5 % clients »), §5.4 (poste de secours : +10 s, jamais au-delà de 80 s au total, effet réel affiché).
-- Affichage seulement : aucune valeur n'est décidée ici (Config/EconomyVillage, Utilities/VillageRules) ; le serveur
-- revérifie tout achat. Utilisé par UI/PadGuide, UI/VillageView, UI/VillageUi, UI/StoryJournal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyVillage = require(Shared:WaitForChild("Config"):WaitForChild("EconomyVillage"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local V = Strings.Village
local E = Strings.Village.Effect
local ATTR = ClientContract.PlayerAttributes
local TICKETS = "Tickets" -- guichet (Counter_Tickets) : patience lue dans PatienceSeconds

local player = Players.LocalPlayer

-- Icône d'un bâtiment : commerces déjà connus (Shop, Cafe), chalets d'hôtes regroupés, sinon « Village<bâtiment> ».
local BUILDING_ICONS: { [string]: string } = {
	Shop1 = "Shop",
	Shop2 = "Shop",
	Shop3 = "Shop",
	Cafe = "Cafe",
	Lodge1 = "VillageLodge",
	Lodge2 = "VillageLodge",
	Lodge3 = "VillageLodge",
}

local VillageText = {}

-- `vg` du joueur (attribut VillageState, posé par VillageService) ; 0 si absent ou illisible.
function VillageText.Vg(): number
	local value = player:GetAttribute(ATTR.VillageState)
	return if typeof(value) == "number" and value == value and value >= 0 then value else 0
end

-- (index, spec) d'un identifiant de plaque « Village_<n>_<A|B> » ; nil sinon.
function VillageText.PlateOf(padId: string): (number?, EconomyVillage.VillagePlateSpec?)
	local index = VillageRules.ParsePadId(padId)
	if index == nil then
		return nil, nil
	end
	return index, VillageRules.Plate(index)
end

function VillageText.IsPad(padId: string): boolean
	return (VillageText.PlateOf(padId)) ~= nil
end

function VillageText.IconFor(spec: EconomyVillage.VillagePlateSpec?): string
	if spec == nil then
		return "Village"
	end
	return BUILDING_ICONS[spec.building] or `Village{spec.building}`
end

function VillageText.Name(spec: EconomyVillage.VillagePlateSpec, full: boolean?): string
	return Strings.VillageName(spec.id, full)
end

-- Patience actuelle du guichet (s ; 0 = sans limite), nil si le guichet n'est pas répliqué.
local function counterPatience(): number?
	for _, counter in RefonteView.Counters() do
		if counter.post == TICKETS then
			return counter.patience
		end
	end
	return nil
end

-- Effet réel du poste de secours s'il était acheté maintenant (§5.4) : min(10, max(0, 80 − patience sans lui)) ;
-- renvoie (bonus, patience actuelle) ; bonus nil = patience sans limite ; patience nil = guichet inconnu.
function VillageText.RescueBonus(): (number?, number?)
	local seconds = EconomyVillage.RescuePatienceSeconds
	local patience = counterPatience()
	if patience == nil then
		return seconds, nil
	end
	if patience <= 0 then
		return nil, 0
	end
	return math.clamp(EconomyVillage.RescuePatienceCap - patience, 0, seconds), patience
end

local function rescueText(long: boolean): string
	local bonus, patience = VillageText.RescueBonus()
	if bonus == nil then
		return if long then E.RescueEndlessLong else E.RescueEndless
	end
	if bonus <= 0 then
		return if long then Strings.Fill(E.RescueMaxLong, { seconds = math.floor(patience or 0) }) else E.RescueMax
	end
	local seconds = math.floor(bonus)
	return if long
		then Strings.Fill(E.RescueLong, { seconds = seconds, cap = EconomyVillage.RescuePatienceCap })
		else Strings.Fill(E.Rescue, { seconds = seconds })
end

local function percent(value: number): string
	local text = if value == math.floor(value) then string.format("%d", value) else string.format("%.1f", value)
	return (string.gsub(text, "%.", ","))
end

-- Effet en clair d'une plaque (court : plaque au sol ; long : onglet Village). "" si la plaque n'a aucun effet.
function VillageText.Effect(spec: EconomyVillage.VillagePlateSpec, long: boolean?): string
	local isLong = long == true
	if spec.patienceSeconds then
		return rescueText(isLong)
	end
	local happy = if isLong and (spec.satisfaction or 0) > 0 then E.Happy else ""
	if spec.arrivalsPct then
		return Strings.Fill(if isLong then E.ArrivalsLong else E.Arrivals, { pct = percent(spec.arrivalsPct) }) .. happy
	end
	local shop = spec.shop
	if shop then
		return Strings.Fill(if isLong then E.ShopLong else E.Shop, {
			price = Format.Money(shop.priceCents),
			share = percent(shop.sharePoints),
		}) .. happy
	end
	if spec.beauty then
		return Strings.Fill(if isLong then E.BeautyLong else E.Beauty, { points = spec.beauty }) .. happy
	end
	return ""
end

-- Effet court d'une plaque au sol (nil : pas une plaque du village, ou aucun effet).
function VillageText.PadEffect(padId: string): string?
	local _, spec = VillageText.PlateOf(padId)
	if spec == nil then
		return nil
	end
	local text = VillageText.Effect(spec)
	return if text ~= "" then text else nil
end

-- Résumé du village possédé : (% de clients, nombre de commerces).
function VillageText.Totals(vg: number): (string, number)
	local effects = VillageRules.Effects(vg)
	return percent(effects.arrivalsPct), #effects.shops
end

function VillageText.Total(): number
	return #EconomyVillage.Plates
end

-- « 1 000 » (espace entre les milliers, comme Format.Money).
function VillageText.Count(value: number): string
	local text = Format.Money(math.max(0, math.floor(value)) * 100)
	return (string.gsub(text, ",00 €$", ""))
end

-- Libellés de la Config gardés en phase avec Strings.Village.Order (sinon : nom faux sur une plaque).
for index, spec in EconomyVillage.Plates do
	if (V.Order :: any)[index] ~= spec.id then
		warn(`[VillageText] Strings.Village.Order[{index}] ≠ {spec.id} : recopier l'ordre de Config/EconomyVillage`)
	end
end

return table.freeze(VillageText)
