--!strict
-- LaunchPool : filtre UNIQUE des objets tirables de la liste de lancement (DEC-156 ; docs/design/COLLECTION_LANCEMENT.md §9) et contrôle « 100 % fini » des objets du pool (LaunchPoolComplete, DEC-152). Propriétaire : lead-luau-developer.
-- Module PUR : aucun service, aucune Instance. Le contrôle « fini » reçoit les faits du monde par une sonde (Probe)
-- fournie par l'appelant (Studio : MET_Debug « LaunchPool » ; tests : sonde factice).
--
-- Règles :
-- - Drapeau Config/Features.LaunchPool allumé : un objet de coffre est tirable s'il est dans Config/Catalog.LaunchPool ;
--   éteint : tout Config/EconomyShop.Items l'est (mise à jour « trésors »). Dans les deux cas, les objets OFFERTS
--   (Catalog.GiftIds : le lagopède du 1er cadeau) ne sont jamais tirés, et les Limited ne passent jamais par ce filtre
--   (ils ont leur ligne à part : EconomyShop.ChestLimitedIds).
-- - Un objet « à venir » (hors pool) garde son rang, son bit de sauvegarde et sa fiche : un joueur qui le possède le
--   garde. Il n'est ni tiré, ni en vitrine, ni à l'atelier, ni dans les chances (ChestRules construit ses tables ici).
-- - LaunchPoolComplete : un objet incomplet fait ÉCHOUER LE CONTRÔLE (liste de problèmes), jamais le jeu ; le Lead le
--   retire alors du pool. Vérifié pour chaque objet du pool ET chaque Limited de coffre : modèle (ou hôte d'effet pour
--   les traînées, auras et impacts), son propre, animation (émotes), hôte RarityFx connu, capacité branchée.
--
-- API :
--   LaunchPool.IsOn(flag?): boolean
--   LaunchPool.IsDrawable(item, flag?): boolean                      -- objet de coffre tirable (Limited : false)
--   LaunchPool.Drawable(items, flag?): { CatalogItem }               -- liste filtrée, ordre gardé (nouvelle liste)
--   LaunchPool.Counts(items, flag?): { [string]: number }            -- effectifs tirables par rareté
--   LaunchPool.Complete(probe, ids?): { string }                     -- contrôle « 100 % fini » (vide = tout est fini)

local Catalog = require(script.Parent.Parent.Config.Catalog)
local Chest = require(script.Parent.Parent.Types.Chest)
local EconomyShop = require(script.Parent.Parent.Config.EconomyShop)
local Features = require(script.Parent.Parent.Config.Features)

type CatalogItem = Chest.CatalogItem

-- Faits du monde lus par l'appelant (aucun accès au DataModel ici).
export type Probe = {
	hasModel: (id: string) -> boolean, -- modèle sous MET_Assets (objets posés, portés, glisses, compagnons, sac)
	hasFxHost: (id: string) -> boolean, -- hôte d'effet (traînées, auras, impacts, effets)
	soundId: (id: string) -> string?, -- identifiant du son propre de l'objet ("" ou nil : aucun)
	hasAnimation: (id: string) -> boolean, -- émotes et gestes
	rarityFxHost: (id: string) -> boolean, -- hôte RarityFx connu pour sa catégorie (Rare à Divin, Limited)
	capabilityWired: (id: string) -> boolean, -- capacité enregistrée par un service (objets sans capacité : vrai)
}

local LIMITED = "Limited"
-- Catégories dont le « modèle » est un effet (aucun mesh propre) : on demande l'hôte d'effet.
local FX_CATEGORIES: { [string]: boolean } = table.freeze({ Effect = true, Aura = true, Impact = true })
-- Catégories animées : une animation R15 est exigée.
local ANIMATED_CATEGORIES: { [string]: boolean } = table.freeze({ Emote = true })
-- Raretés sans effet de rareté (DEC-149 : Commun sans effet).
local NO_RARITY_FX: { [string]: boolean } = table.freeze({ Common = true })

local LaunchPool = {}

function LaunchPool.IsOn(flag: boolean?): boolean
	if flag ~= nil then
		return flag
	end
	return (Features :: any).LaunchPool == true
end

-- Objet de coffre (rareté des coffres, hors Limited) tirable à cette ouverture ?
function LaunchPool.IsDrawable(item: CatalogItem?, flag: boolean?): boolean
	if item == nil or item.rarity == LIMITED or Catalog.GiftIds[item.id] then
		return false
	end
	if LaunchPool.IsOn(flag) then
		return Catalog.LaunchPoolIds[item.id] == true
	end
	return true
end

function LaunchPool.Drawable(items: { CatalogItem }, flag: boolean?): { CatalogItem }
	local out: { CatalogItem } = {}
	for _, item in items do
		if LaunchPool.IsDrawable(item, flag) then
			table.insert(out, item)
		end
	end
	return out
end

function LaunchPool.Counts(items: { CatalogItem }, flag: boolean?): { [string]: number }
	local counts: { [string]: number } = {}
	for _, item in LaunchPool.Drawable(items, flag) do
		counts[item.rarity] = (counts[item.rarity] or 0) + 1
	end
	return counts
end

-- Problèmes de la liste elle-même (identifiants connus, uniques, objets de coffre, ni offerts ni Limited).
function LaunchPool.ListProblems(pool: { string }?, items: { CatalogItem }?): { string }
	local list = pool or Catalog.LaunchPool
	local problems: { string } = {}
	local inItems: { [string]: CatalogItem } = {}
	for _, item in items or EconomyShop.Items do
		inItems[item.id] = item
	end
	local seen: { [string]: boolean } = {}
	for _, id in list do
		local item = inItems[id]
		if seen[id] then
			table.insert(problems, `LaunchPool : {id} en double`)
		elseif item == nil then
			table.insert(problems, `LaunchPool : {id} absent des objets de coffre (Items)`)
		elseif item.rarity == LIMITED then
			table.insert(problems, `LaunchPool : {id} est un Limited (ligne à part : ChestLimitedIds)`)
		elseif Catalog.GiftIds[id] then
			table.insert(problems, `LaunchPool : {id} est offert (GiftIds), jamais tiré`)
		end
		seen[id] = true
	end
	return problems
end

-- Contrôle « 100 % fini » (DEC-152) des objets `ids` (défaut : pool + Limited de coffre). Vide = tout est fini.
function LaunchPool.Complete(probe: Probe, ids: { string }?): { string }
	local list: { string } = {}
	if ids ~= nil then
		list = ids
	else
		for _, id in Catalog.LaunchPool do
			table.insert(list, id)
		end
		for _, id in EconomyShop.ChestLimitedIds do
			table.insert(list, id)
		end
	end
	local problems: { string } = {}
	for _, id in list do
		local item = Catalog.ById[id]
		if item == nil then
			table.insert(problems, `{id} : inconnu du catalogue`)
			continue
		end
		local missing: { string } = {}
		if FX_CATEGORIES[item.category] then
			if not probe.hasFxHost(id) then
				table.insert(missing, "hôte d'effet")
			end
		elseif ANIMATED_CATEGORIES[item.category] then
			if not probe.hasAnimation(id) then
				table.insert(missing, "animation")
			end
		elseif not probe.hasModel(id) then
			table.insert(missing, "modèle")
		end
		local sound = probe.soundId(id)
		if sound == nil or sound == "" then
			table.insert(missing, "son")
		end
		if not NO_RARITY_FX[item.rarity] and not probe.rarityFxHost(id) then
			table.insert(missing, "effets de rareté")
		end
		if item.capability ~= nil and not probe.capabilityWired(id) then
			table.insert(missing, "capacité")
		end
		if #missing > 0 then
			table.insert(problems, `{id} : manque {table.concat(missing, ", ")}`)
		end
	end
	return problems
end

return table.freeze(LaunchPool)
