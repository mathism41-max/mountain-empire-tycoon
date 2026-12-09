--!strict
-- StationDecorRules : règles PURES des décors visibles des modèles de station (point 6.5, DEC-098) : quel modèle 3D poser sur chaque emplacement ouvert, où (studs du repère de la vallée), dans quel ordre, et dans quel budget d'instances. Aucun service ni Instance. Propriétaire : lead-luau-developer.
--
-- Contrat de pose (fiche d'import de la collection, lot 1) : un objet de coffre posé REMPLACE la base sans coffre de son
-- emplacement, même pivot (au sol, au centre de l'emprise), façade vers -Z Roblox ; modèle
-- ReplicatedStorage.MET_Assets.Collection.MET_Collection_<Id> (attribut CollectionId). Une base sans coffre est le
-- genre de bâtiment existant (Config/Buildings, BuildingModels.Create : kit de l'Art, repli greybox).
-- Emplacement fixe du Réveil (`reveil`) déjà occupé par le décor de son bouton (ancien système, objet de
-- station.buildings à la même place) : « pris » ; rien n'y est posé par le modèle (ni à l'écran, ni en beauté, ni par
-- « Décorer pour moi »), le décor du bouton reste.
--
-- API :
--   StationDecorRules.AssetFor(slotType, entry): Asset?          -- modèle à poser pour une entrée (nil : aucun)
--   StationDecorRules.CollectionAssetName(id): string            -- "MET_Collection_<Id>"
--   StationDecorRules.TakenReveil(spec, stage, legacy): { [slotId]: string }   -- emplacements du Réveil pris -> genre
--   StationDecorRules.Desired(models, spec, stage, taken?): { Placement }      -- par importance (1 d'abord)
--   StationDecorRules.Fit(placements, costOf, budget): ({ Placement }, number dropped, number total)
--   StationDecorRules.Ident(placement): string                   -- identité visuelle (modèle + position) : diff

local Buildings = require(script.Parent.Parent.Config.Buildings)
local Catalog = require(script.Parent.Parent.Config.Catalog)
local StationModelRules = require(script.Parent.StationModelRules)
local StationModels = require(script.Parent.Parent.Types.StationModels)

type ModelsData = StationModels.ModelsData
type StationModelSpec = StationModels.StationModelSpec
type DecorEntry = StationModels.DecorEntry

-- "Collection" : objet de coffre (id du catalogue) ; "Base" : genre de bâtiment de Config/Buildings.
export type Asset = { source: "Collection" | "Base", name: string }

export type Placement = {
	slotId: string,
	slotType: string,
	importance: number,
	asset: Asset,
	key: string, -- "C:<id>" ou "B:<genre>" (cache des avertissements « modèle absent »)
	x: number, -- STUDS, repère local de la vallée
	z: number,
	rot: number, -- cran 0..23 (0 / 6 / 12 / 18 dans les plans)
}

-- Objet posé de l'ancien système (station.buildings), en studs.
export type LegacyDecor = { kind: string, x: number, z: number }

local S = StationModels.StudsPerMeter

local StationDecorRules = {}

-- Type d'emplacement de chaque genre de base (le genre d'une base vendue ou offerte).
local TYPE_OF_KIND: { [string]: string } = {}
for slotType, bases in StationModels.Bases do
	for _, base in bases do
		local kind = base.kind or (if Buildings.Specs[base.key] then base.key else nil)
		if kind ~= nil and TYPE_OF_KIND[kind] == nil then
			TYPE_OF_KIND[kind] = slotType
		end
	end
end
table.freeze(TYPE_OF_KIND)
StationDecorRules.TypeOfKind = TYPE_OF_KIND

function StationDecorRules.CollectionAssetName(id: string): string
	return "MET_Collection_" .. id
end

-- Modèle d'une entrée de la liste ordonnée : objet de coffre du bon type, sinon base vendue / offerte. Une base qui n'a
-- pas de genre de bâtiment (fanions, igloo de jardin, sculpture de neige) n'a pas de modèle : nil.
function StationDecorRules.AssetFor(slotType: string, entry: DecorEntry): Asset?
	if entry.base <= 0 then
		return nil
	end
	if entry.object > 0 then
		local id = Catalog.Order[entry.object]
		local item = if id then Catalog.ById[id] else nil
		if item == nil or item.slot ~= slotType then
			return nil
		end
		return { source = "Collection", name = item.id }
	end
	local bases = StationModels.Bases[slotType]
	local base = if bases then bases[entry.base] else nil
	if base == nil then
		return nil
	end
	local kind = base.kind or (if Buildings.Specs[base.key] then base.key else nil)
	return if kind then { source = "Base", name = kind } else nil
end

local function keyOf(asset: Asset): string
	return (if asset.source == "Collection" then "C:" else "B:") .. asset.name
end
StationDecorRules.KeyOf = keyOf

-- Emplacements du Réveil OUVERTS du modèle dont la place porte déjà le décor de son bouton (même type, à
-- ReveilToleranceStuds près). Valeur : genre de ce décor (affiché « posé » dans l'état client).
function StationDecorRules.TakenReveil(
	spec: StationModelSpec,
	stage: number,
	legacy: { LegacyDecor }
): { [string]: string }
	local taken: { [string]: string } = {}
	local tolerance = StationModels.ReveilToleranceStuds
	for _, slot in spec.slots do
		if slot.reveil ~= nil and StationModelRules.IsOpen(slot, stage) then
			local sx, sz = slot.x * S, slot.z * S
			for _, object in legacy do
				if
					TYPE_OF_KIND[object.kind] == slot.type
					and math.abs(object.x - sx) <= tolerance
					and math.abs(object.z - sz) <= tolerance
				then
					taken[slot.id] = object.kind
					break
				end
			end
		end
	end
	return taken
end

-- Ce qui doit être posé : emplacements OUVERTS du modèle adopté qui portent un objet ayant un modèle, hors
-- emplacements du Réveil pris ; par importance (1 = le plus visible d'abord).
function StationDecorRules.Desired(
	models: ModelsData,
	spec: StationModelSpec,
	stage: number,
	taken: { [string]: string }?
): { Placement }
	local out: { Placement } = {}
	for _, pair in StationModelRules.Placed(models, spec, stage) do
		local slot = pair.slot
		if taken and taken[slot.id] ~= nil then
			continue
		end
		local asset = StationDecorRules.AssetFor(slot.type, pair.entry)
		if asset then
			table.insert(out, {
				slotId = slot.id,
				slotType = slot.type,
				importance = slot.importance,
				asset = asset,
				key = keyOf(asset),
				x = slot.x * S,
				z = slot.z * S,
				rot = slot.rot,
			})
		end
	end
	return out
end

-- Garde les placements dans l'ordre tant que le total d'instances tient dans `budget` ; `costOf(placement)` = nombre
-- d'instances du modèle (nil : modèle absent, placement écarté sans coût). Renvoie les gardés, le nombre écarté
-- PAR LE BUDGET et le total gardé. Un placement trop gros n'arrête pas les suivants (un petit peut encore tenir).
function StationDecorRules.Fit(
	placements: { Placement },
	costOf: (Placement) -> number?,
	budget: number
): ({ Placement }, number, number)
	local kept: { Placement } = {}
	local total, dropped = 0, 0
	for _, placement in placements do
		local cost = costOf(placement)
		if cost == nil then
			continue
		end
		if total + cost > budget then
			dropped += 1
		else
			total += cost
			table.insert(kept, placement)
		end
	end
	return kept, dropped, total
end

-- Identité visuelle : même modèle à la même place -> rien à refaire au prochain rendu.
function StationDecorRules.Ident(placement: Placement): string
	return `{placement.key}@{placement.x},{placement.z},{placement.rot}`
end

return table.freeze(StationDecorRules)
