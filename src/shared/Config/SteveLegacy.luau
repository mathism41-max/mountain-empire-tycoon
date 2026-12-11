--!strict
-- SteveLegacy (Config) : famille « Héritage de Steve » (DEC-147) : cosmétiques donnés SEULEMENT par le calendrier des cadeaux (skins de rareté des skis et de la traînée de Steve, chien, cabine-œuf), emplacement de la cabine et points d'entrée des modèles de l'Art. Propriétaire : lead-luau-developer (forme, emplacement) ; liste des objets : décision du créateur (DEC-147), jours : game-economy-designer (Config/EconomyProgression.Daily).
--
-- Règles (DEC-147, docs/design/CALENDRIER_SEMAINES.md v3.0 §3 et §4) :
-- - Jamais vendue, jamais en coffre, jamais en vitrine, jamais dans un produit Robux (contrôlé par
--   tests/unit/SteveLegacy.spec). Les identifiants ne sont PAS dans Config/Catalog (collection des coffres).
-- - Skins de rareté sur les cosmétiques PORTÉS seulement (skis, traînée, compagnon) ; la cabine-œuf est un monument,
--   sans rareté. La rareté d'un objet est LUE ici (`rarity`), son rang dans Config/Rarities.List (jamais écrit en dur).
-- - Un skin plus haut remplace le précédent sur le même objet ; le joueur peut choisir celui qu'il porte parmi ceux
--   qu'il a (Utilities/LegacyRules.Choose).
-- - Aucun effet d'argent, d'XP ni de capacité (purement visuel).
--
-- SAUVEGARDE : l'ordre de `Items` est l'ordre des BITS sauvegardés (daily `lo`, Utilities/LegacyRules.Encode), hors de
-- l'ordre figé des coffres (Config/Catalog.Order). AJOUTER À LA FIN SEULEMENT ; ne jamais retirer ni déplacer une
-- ligne (un objet retiré garde sa ligne, marqué `retired = true`). Au plus 48 objets (LegacyRules.MaxItems).
--
-- Modèles de l'Art (à brancher plus tard, rien à changer dans le code) : sous ReplicatedStorage.MET_Assets.<AssetsFolder>
--   MET_SteveEggCabin          : Model, pivot au centre du socle, au sol, façade vers -Z (remplace le bloc provisoire)
--   SkiSkin_<Rarity>           : Model ou Folder de pièces : si présent, ses enfants BasePart (même nom qu'une pièce de
--                                MET_Skis_Emile, ex. MET_Skis_Emile_SkiTop) donnent Color, Material et TextureID à la pièce
--                                du même nom des skis portés ; absent : la bande est recolorée (couleur de la rareté)
--   Trail_<Rarity>             : ParticleEmitter modèle de la traînée (copié sous les pieds) ; absent : particules de
--                                couleur de la rareté (Utilities/LegacyModels)
--   MET_SteveDog               : compagnon (Art ; pas encore utilisé : remise seulement)

local Rarities = require(script.Parent.Rarities)

export type LegacyObject = "SteveSkis" | "SteveTrail" | "SteveDog" | "SteveEggCabin"
export type LegacyKind = "Skis" | "Trail" | "Companion" | "Monument"

export type LegacyItem = {
	id: string, -- identifiant sauvegardé (bit = rang dans Items) ; lettres et chiffres
	object: LegacyObject, -- objet porté ou posé (un skin plus haut remplace le précédent du même objet)
	rarity: string?, -- identifiant de Config/Rarities (nil : monument, sans skin)
	retired: boolean?, -- objet retiré : bit gardé, plus jamais donné ni montré
}

export type ObjectSpec = {
	kind: LegacyKind,
	choosable: boolean, -- le joueur choisit le skin porté (ou rien)
}

-- Cabine-œuf : place FIXE dans la vallée du joueur (repère local, MÈTRES ; emprise en STUDS ; cran 0..23). Au bord de
-- l'arrivée des skieurs, hors des emplacements, des allées, des vestiges et du disque du Spawn
-- (tests/unit/SteveLegacy.spec, mêmes écarts que tools/validation/economy_construction_spots_check.py : 2 m des objets
-- fixes et des emplacements, 1 m du bord des allées). Façade vers +X (cran 18) : vers l'allée d'arrivée.
export type CabinSpot = { x: number, z: number, rot: number, size: Vector2, height: number }

export type SteveLegacyConfig = {
	Items: { LegacyItem },
	Objects: { [string]: ObjectSpec },
	ObjectOrder: { LegacyObject },
	Cabin: CabinSpot,
	AssetsFolder: string, -- dossier sous ReplicatedStorage.MET_Assets
	FolderName: string, -- Station.<FolderName> : modèles de la famille posés dans la vallée du joueur
}

local function item(id: string, object: LegacyObject, rarity: string?): LegacyItem
	return table.freeze({ id = id, object = object, rarity = rarity })
end

local SteveLegacy: SteveLegacyConfig = table.freeze({
	-- ORDRE DES BITS SAUVEGARDÉS : ajouter à la fin seulement.
	Items = table.freeze({
		item("SteveSkisRare", "SteveSkis", "Rare"),
		item("SteveSkisEpic", "SteveSkis", "Epic"),
		item("SteveSkisLegendary", "SteveSkis", "Legendary"),
		item("SteveSkisMythic", "SteveSkis", "Mythic"),
		item("SteveSkisDivine", "SteveSkis", "Divine"),
		item("SteveTrailEpic", "SteveTrail", "Epic"),
		item("SteveTrailLegendary", "SteveTrail", "Legendary"),
		item("SteveTrailMythic", "SteveTrail", "Mythic"),
		item("SteveTrailDivine", "SteveTrail", "Divine"),
		item("SteveEggCabin", "SteveEggCabin", nil),
		item("SteveDogMythic", "SteveDog", "Mythic"), -- DEC-147 : Mythique (pas Divin)
	}),
	Objects = table.freeze({
		SteveSkis = table.freeze({ kind = "Skis", choosable = true }),
		SteveTrail = table.freeze({ kind = "Trail", choosable = true }),
		SteveDog = table.freeze({ kind = "Companion", choosable = true }),
		SteveEggCabin = table.freeze({ kind = "Monument", choosable = false }),
	}) :: any,
	ObjectOrder = table.freeze({ "SteveSkis", "SteveTrail", "SteveDog", "SteveEggCabin" }) :: any,
	Cabin = table.freeze({ x = -55, z = -98, rot = 18, size = Vector2.new(12, 12), height = 12 }),
	AssetsFolder = "SteveLegacy",
	FolderName = "SteveLegacy",
})

-- Contrôles au chargement : identifiants uniques, objets connus, raretés de Config/Rarities, monument sans rareté.
local rarityIds: { [string]: boolean } = {}
for _, spec in Rarities.List do
	rarityIds[spec.id] = true
end
local seen: { [string]: boolean } = {}
for _, entry in SteveLegacy.Items do
	assert(
		string.match(entry.id, "^%a[%w]*$") ~= nil and #entry.id <= 32,
		`[Config.SteveLegacy] identifiant {entry.id}`
	)
	assert(not seen[entry.id], `[Config.SteveLegacy] identifiant en double {entry.id}`)
	seen[entry.id] = true
	local object = SteveLegacy.Objects[entry.object]
	assert(object ~= nil, `[Config.SteveLegacy] objet inconnu {entry.object}`)
	if object.kind == "Monument" then
		assert(entry.rarity == nil, "[Config.SteveLegacy] un monument n'a pas de skin de rareté")
	else
		assert(entry.rarity ~= nil and rarityIds[entry.rarity] == true, `[Config.SteveLegacy] rareté de {entry.id}`)
	end
end
assert(#SteveLegacy.Items <= 48, "[Config.SteveLegacy] 48 objets au plus (bits sauvegardés)")

return SteveLegacy
