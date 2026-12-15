--!strict
-- VillageLevelText : textes PURS des niveaux 2 et 3 des commerces du village (DEC-087) : nom et icône d'une plaque « Village_N<n> », effet en clair (part × prix), message après l'achat, résumé de l'onglet Village. Propriétaire : ui-ux.
-- Spécification : docs/design/VILLAGE_NIVEAUX.md §1 (règle 6 : « Café : terrasse chauffée · 1 500 € · 30 clients sur
-- 100 · 2,50 € »), §2, §4 (« Niveaux 3 / 12 », prochain déblocage « 45 000 clients ») ; docs/ui/BEAUTE_PALIERS_UI.md.
-- Contrat : Types/VillageLevels (plaques, conditions « Clients<N> »). Valeurs : Config/EconomyVillage.Levels (rien
-- n'est écrit en dur ici). Aucun service, aucune Instance, aucune lecture d'attribut : testé par BeautyTierUi.spec.
-- Utilisé par UI/VillageText (plaque au sol), UI/PadGuide (icône, refus), UI/VillageUi (message), UI/VillageView.
--
-- Sur la plaque au sol (UI/PadGuide) : nom court (Strings.PadName), prix (à part) et ligne d'état = effet court
-- (« 30 sur 100 · 2,50 € ») ; plaque grise : « 15 000 clients » (Strings.PadCondition, condition « Clients15000 »).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyVillage = require(Shared:WaitForChild("Config"):WaitForChild("EconomyVillage"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local VillageLevelRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageLevelRules"))

local Strings = require(script.Parent:WaitForChild("Strings"))

local L = Strings.VillageLevels

-- Icône par commerce (déjà dessinées, UI/Icons) : les mêmes que leurs plaques du village (UI/VillageText).
local ICONS: { [string]: string } = {
	Cafe = "Cafe",
	Shop1 = "Shop",
	Shop2 = "Shop",
	Shop3 = "Shop",
	Resto = "VillageResto",
}

-- Plaque visible telle que l'onglet Village la lit (RefonteView.Pads : état et condition de la plaque au sol).
export type PadView = { index: number, state: string, condition: string, price: number }

local VillageLevelText = {}

VillageLevelText.Total = VillageLevelRules.Count

-- Rang (1..12) d'un identifiant de plaque « Village_N<n> », nil sinon.
function VillageLevelText.IndexOf(padId: any): number?
	return VillageLevelRules.ParsePadId(padId)
end

-- Rang d'un identifiant de plaque de la Config (« CafeL2 », champ `plate` du ProgressEvent), nil sinon.
function VillageLevelText.PlateIndex(plate: any): number?
	return if typeof(plate) == "string" then VillageLevelRules.IndexOf(plate) else nil
end

function VillageLevelText.IsPad(padId: any): boolean
	return VillageLevelRules.ParsePadId(padId) ~= nil
end

function VillageLevelText.Spec(index: number?): EconomyVillage.VillageLevelSpec?
	if index == nil then
		return nil
	end
	return VillageLevelRules.Spec(index)
end

function VillageLevelText.Icon(index: number?): string
	local spec = VillageLevelText.Spec(index)
	return if spec then ICONS[spec.building] or "Village" else "Village"
end

function VillageLevelText.Name(index: number?, full: boolean?): string
	local spec = VillageLevelText.Spec(index)
	if spec == nil then
		return ""
	end
	local names = if full then L.Full else L.Short
	local value = (names :: any)[spec.id]
	return if typeof(value) == "string" then value else spec.id
end

-- « 2,50 € », « 6 € » (centimes ronds sans « ,00 »).
local function money(cents: number): string
	return Format.MoneyCompact(cents) -- DEC-126 : « 250 € » (jamais « ,00 »)
end

-- Effet en clair d'une plaque (court : ligne d'état de la plaque ; long : message, onglet). Valeurs de la FIN du
-- niveau ; la 1re étape d'un niveau en 2 étapes donne la moitié du gain (VILLAGE_NIVEAUX §1 règle 2).
function VillageLevelText.Effect(index: number?, long: boolean?): string
	local spec = VillageLevelText.Spec(index)
	if spec == nil then
		return ""
	end
	local values = { share = spec.shop.sharePoints, price = money(spec.shop.priceCents) }
	if spec.step < spec.steps then
		return if long == true then Strings.Fill(L.EffectHalfLong, values) else L.EffectHalf
	end
	return Strings.Fill(if long == true then L.EffectLong else L.Effect, values)
end

-- Message d'une ligne après l'achat (ProgressEvent « VillageLevel » : plate, count, level) : (titre, texte).
function VillageLevelText.Built(plate: string?, count: number?, level: number?): (string, string)
	local total = VillageLevelText.Total
	local owned = if typeof(count) == "number" and count == count then math.clamp(math.floor(count), 0, total) else 0
	local title = Strings.Fill(L.BuiltTitle, { count = owned, total = total })
	if owned >= total then
		return title, Strings.Fill(L.AllDone, { shops = #VillageLevelRules.Buildings })
	end
	local index = VillageLevelText.PlateIndex(plate)
	local spec = VillageLevelText.Spec(index)
	if spec == nil then
		return title, title
	end
	local name = VillageLevelText.Name(index, true)
	if typeof(level) == "number" and spec.step == spec.steps then
		return title,
			Strings.Fill(L.Built, {
				name = name,
				level = level,
				effect = VillageLevelText.Effect(index, true),
				beauty = spec.beauty,
			})
	end
	-- QA m11 : la 1re étape d'un niveau en 2 étapes donne aussi sa beauté au village (+5) : le message le dit.
	local values = { name = name, effect = VillageLevelText.Effect(index, true), beauty = spec.beauty }
	return title, Strings.Fill(if spec.beauty > 0 then L.BuiltStep else L.BuiltStepPlain, values)
end

-- « 45 000 » (espaces entre les milliers).
local function groupDigits(value: number): string
	local digits = tostring(math.max(0, math.floor(value)))
	local spaced = string.gsub(string.reverse(digits), "(%d%d%d)", "%1 ")
	return (string.gsub(string.reverse(spaced), "^ ", ""))
end

-- Résumé de l'onglet Village : niveaux possédés, plaque prête (la moins chère) ou prochain déblocage (le plus petit
-- N-ième client des plaques grises). "" tant qu'aucun commerce n'a de plaque de niveau et qu'aucun niveau n'est acheté.
function VillageLevelText.Summary(vn: number, pads: { PadView }): string
	local total = VillageLevelText.Total
	local owned = VillageLevelRules.Owned(vn)
	if owned >= total then
		return Strings.Fill(L.SummaryDone, { total = total })
	end
	local ready: PadView? = nil
	local nextClients: number? = nil
	for _, pad in pads do
		if pad.state == "Open" then
			if ready == nil or pad.price < (ready :: PadView).price then
				ready = pad
			end
		else
			local digits = string.match(pad.condition, "^Clients(%d+)$")
			local clients = if digits then tonumber(digits) else nil
			if clients and (nextClients == nil or clients < (nextClients :: number)) then
				nextClients = clients
			end
		end
	end
	local values: { [string]: string | number } = { count = owned, total = total }
	if ready then
		values.name = VillageLevelText.Name(ready.index)
		values.price = money(ready.price)
		return Strings.Fill(L.SummaryReady, values)
	end
	if nextClients then
		values.clients = groupDigits(nextClients :: number)
		-- DEC-183 : progression du joueur (« 32 000 / 50 000 clients »), attribut SkiersWelcomed du serveur.
		local localPlayer = game:GetService("Players").LocalPlayer
		local have = if localPlayer then localPlayer:GetAttribute("SkiersWelcomed") else nil
		if typeof(have) == "number" and have == have and have >= 0 then
			values.clients = `{groupDigits(math.min(math.floor(have), nextClients :: number))} / {values.clients}`
		end
		return Strings.Fill(L.SummaryNext, values)
	end
	return if owned > 0 then Strings.Fill(L.Summary, values) else ""
end

-- Libellés gardés en phase avec la Config (sinon : nom faux sur une plaque).
for index, spec in EconomyVillage.Levels do
	if (L.Order :: any)[index] ~= spec.id then
		warn(
			`[VillageLevelText] Strings.VillageLevels.Order[{index}] ≠ {spec.id} : recopier Config/EconomyVillage.Levels`
		)
	end
end

return table.freeze(VillageLevelText)
