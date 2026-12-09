--!strict
-- VillageText : textes calculés du village de montagne (nom, icône et effet en clair d'une plaque, effet réel du poste de secours, état lu dans VillageState). Propriétaire : ui-ux.
-- DEC-087 : plaques de niveau des commerces « Village_N<n> » (effet court : UI/VillageLevelText).
-- Contenu V1 (lot V1-2) : même rôle pour les plaques d'école « V1_School1..3_<A|B> » (V1Plate*, V1Effect).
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
local V1Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("V1Rules"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local VillageLevelText = require(script.Parent:WaitForChild("VillageLevelText"))

local V = Strings.Village
local E = Strings.Village.Effect
local V1E = Strings.V1.Effect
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

-- Icône (déjà dessinée) de chaque plaque V1 : terrain des débutants (luge), chalet, école ouverte (skieur).
local V1_ICONS: { [string]: string } = {
	School1 = "Sled",
	School2 = "Chalet",
	School3 = "Skier",
	AltBar1 = "MulledWineStand",
	AltBar2 = "MulledWineStand",
	Treehouse1 = "FirSmall",
	Treehouse2 = "Chalet",
	Hotel1 = "VillageInn",
	Hotel2 = "VillageInn",
	Hotel3 = "VillageInn",
	-- Lot V1-6 : agrandissements (icônes de l'école et de l'hôtel, déjà dessinées).
	SchoolL2_1 = "School",
	SchoolL2_2 = "School",
	HotelL2_1 = "Hotel",
	HotelL2_2 = "Hotel",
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
	-- v0.2 §2.6 : plaque à deux effets (clients ou commerce + beauté) : la beauté s'ajoute, forme serrée sur la plaque.
	local beauty = spec.beauty or 0
	local also = if isLong and beauty > 0 then Strings.Fill(E.AlsoBeautyLong, { points = beauty }) else ""
	if spec.arrivalsPct then
		local pct = percent(spec.arrivalsPct)
		if not isLong and beauty > 0 then
			return Strings.Fill(E.ArrivalsBeauty, { pct = pct, points = beauty })
		end
		return Strings.Fill(if isLong then E.ArrivalsLong else E.Arrivals, { pct = pct }) .. also .. happy
	end
	local shop = spec.shop
	if shop then
		local price = Format.Money(shop.priceCents)
		if not isLong and beauty > 0 then
			return Strings.Fill(E.ShopBeauty, { price = price, points = beauty })
		end
		return Strings.Fill(if isLong then E.ShopLong else E.Shop, {
			price = price,
			share = percent(shop.sharePoints),
		}) .. also .. happy
	end
	if spec.beauty then
		return Strings.Fill(if isLong then E.BeautyLong else E.Beauty, { points = spec.beauty }) .. happy
	end
	return ""
end

-- ===== Plaques de la V1 (école de ski) =====

-- Identifiant de plaque (« School1 ») d'un padId « V1_School1_A » ; nil si ce n'est pas une plaque V1 connue.
function VillageText.V1PlateOf(padId: string): string?
	local plate = V1Rules.ParsePadId(padId)
	return plate :: string?
end

function VillageText.V1IconFor(plate: string?): string
	return (plate and V1_ICONS[plate]) or "Star"
end

function VillageText.V1Name(plate: string, full: boolean?): string
	return Strings.V1Name(plate, full)
end

-- Nom du bâtiment d'une plaque V1 (« École de ski »), repli : l'identifiant du bâtiment.
function VillageText.V1Building(plate: string): string
	local building = V1Rules.BuildingOf(plate)
	local name = if building then (Strings.V1.Buildings :: any)[building] else nil
	return if typeof(name) == "string" then name else (building or plate)
end

-- Effet en clair d'une plaque V1 (valeurs de Config/EconomyAlpha.V1 : rien n'est écrit en dur ici) : école (élèves par
-- minute), bar d'altitude (dernière étape : part des skieurs et prix), hôtel (dernière étape : chambres et recette d'une
-- aube à 3 flocons et plus). Lot V1-6 : école niv. 2 (élèves par minute et prix du cours dès l'étape 1) et hôtel niv. 2
-- (dernière étape : suites en plus et recette d'une aube en plus). "" si la plaque n'a aucun effet chiffré.
function VillageText.V1Effect(plate: string, long: boolean?): string
	local building = V1Rules.BuildingOf(plate)
	local group = if building then V1Rules.Config(building) else nil
	if group and building == "AltBar" and V1Rules.StepOf(plate) == #group.Steps then
		local values = {
			pct = math.floor((group.ChairSkierShare or 0) * 100 + 0.5),
			price = RefonteView.MoneyShort(group.PriceCents or 0),
		}
		return Strings.Fill(if long == true then V1E.AltBarLong else V1E.AltBar, values)
	end
	if group and (building == "Hotel" or building == "HotelL2") and V1Rules.StepOf(plate) == #group.Steps then
		local night = math.round((group.Rooms or 0) * (group.Occupancy or 0) * (group.NightCents or 0))
		local values = {
			rooms = group.Rooms or 0,
			amount = RefonteView.MoneyShort(night),
			pct = math.floor((group.ArrivalsBonus or 0) * 100 + 0.5),
		}
		if building == "HotelL2" then
			return Strings.Fill(if long == true then V1E.HotelL2Long else V1E.HotelL2, values)
		end
		return Strings.Fill(if long == true then V1E.HotelLong else V1E.Hotel, values)
	end
	local config = V1Rules.StepConfig(plate)
	local students = if config then config.StudentsPerMin else nil
	if config == nil or students == nil then
		return ""
	end
	local lesson = config.LessonCents or 0
	local values = { n = students, price = Format.Money(lesson) }
	if building == "SchoolL2" and long ~= true then
		return Strings.Fill(V1E.StudentsLessonPrice, { n = students, price = RefonteView.MoneyShort(lesson) })
	end
	if long == true then
		local text = Strings.Fill(V1E.StudentsLong, values)
		return if lesson > 0 then text .. Strings.Fill(V1E.LessonLong, values) else text
	end
	return Strings.Fill(if lesson > 0 then V1E.StudentsLesson else V1E.Students, values)
end

-- ===== Lotissements (DEC-068) =====

-- `vl` du joueur (attribut VillageLots, 0..63) ; 0 si absent ou illisible.
function VillageText.Vl(): number
	local value = player:GetAttribute(ATTR.VillageLots)
	return if typeof(value) == "number" and value == value and value >= 0 then value else 0
end

-- (n, spec) d'un identifiant de plaque « Village_Lot<n> » ; nil sinon.
function VillageText.LotOf(padId: string): (number?, EconomyVillage.VillageLotSpec?)
	local n = VillageRules.ParseLotPadId(padId)
	if n == nil then
		return nil, nil
	end
	return n, VillageRules.Lot(n)
end

function VillageText.LotsTotal(): number
	return #EconomyVillage.Lots
end

-- Icône d'un lotissement : les chalets d'hôtes du village (déjà dessinés), plus parlants que « Village ».
function VillageText.LotIcon(): string
	return "VillageLodge"
end

function VillageText.LotName(n: number, full: boolean?): string
	return Strings.VillageLotName(`Lot{n}`, full)
end

-- Phrase de présentation d'un lotissement ("" si absente).
function VillageText.LotBlurb(n: number): string
	local entry = (V.Lots :: any)[`Lot{n}`]
	local value = if typeof(entry) == "table" then entry.Blurb else nil
	return if typeof(value) == "string" then value else ""
end

-- « +0,5 % de clients » (pourcentage décimal à virgule).
function VillageText.LotEffect(spec: EconomyVillage.VillageLotSpec): string
	return Strings.Fill(V.LotEffect, { pct = percent(spec.arrivalsPct) })
end

-- Effet court d'une plaque au sol (nil : ni plaque du village ni plaque V1, ou aucun effet).
function VillageText.PadEffect(padId: string): string?
	-- DEC-087 : niveau d'un commerce « Village_N<n> » : « 30 sur 100 · 2,50 € » (UI/VillageLevelText).
	local levelIndex = VillageLevelText.IndexOf(padId)
	if levelIndex then
		local effect = VillageLevelText.Effect(levelIndex)
		return if effect ~= "" then effect else nil
	end
	local lotIndex, lot = VillageText.LotOf(padId)
	if lotIndex and lot then
		return VillageText.LotEffect(lot)
	end
	local _, spec = VillageText.PlateOf(padId)
	local text = if spec then VillageText.Effect(spec) else ""
	if spec == nil then
		local plate = VillageText.V1PlateOf(padId)
		if plate == nil then
			return nil
		end
		text = VillageText.V1Effect(plate)
	end
	return if text ~= "" then text else nil
end

-- Total de clients en plus des lotissements possédés, au format décimal (« 1,5 »).
function VillageText.LotsPercent(vl: number): string
	return percent(VillageRules.LotArrivalsPct(vl))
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

for index, spec in EconomyVillage.Lots do
	if Strings.VillageLotName(spec.id, true) ~= spec.name then
		warn(
			`[VillageText] Strings.Village.Lots[{index}].Name ≠ « {spec.name} » : recopier le nom de Config/EconomyVillage`
		)
	end
end

return table.freeze(VillageText)
