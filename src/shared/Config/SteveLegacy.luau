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
-- Modèles de l'Art (importés dans MET_Sandbox le 2026-12-11, fiche docs/reports/import-heritage-steve-2026-12-11.md),
-- chemins sous ReplicatedStorage.MET_Assets (`Assets` ci-dessous ; les modèles ne sont PAS déplacés) :
--   Heritage.MET_Heritage_EggCabin  : cabine-œuf (pivot au centre du socle, façade vers -Z), vitres `_Glass` (attribut
--                                     GlowColor), ampoules `_Light`, repères LampIn, Lantern_L/R, PhotoSpot…
--   Skis.MET_SkiSkins_Steve         : 5 Configuration (attributs Rarity, StripeColor, StripeMaterial, Fx, Overlay,
--                                     TextureID ; SurfaceAppearance « SkiTop » pour Légendaire, Mythique, Divin)
--   Skis.MET_Skis_Steve_Aurora      : surcouche Divine (pièce `_Aurora`, repères Glint_L/R, Dust_L/R)
--   Companions.MET_Companion_SteveDog : compagnon (Config/Companions.Models.SteveDog)
-- Absents : remplaçants provisoires (Utilities/LegacyModels).
-- Traînée de poudreuse : réglages de la fiche (lot HS-2) dans `Trails` (images : Config/RarityFx.Textures).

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

-- Chemin d'un modèle : dossier sous ReplicatedStorage.MET_Assets, puis nom.
export type AssetPath = { folder: string, name: string }

-- Skin de la traînée de poudreuse (fiche HS-2) : ruban par ski, gerbe recolorée, accent = palier Config/RarityFx.
export type TrailSkin = {
	colors: { Color3 }, -- ruban (Trail.Color)
	lightEmission: number,
	transparency: number, -- au départ du ruban (1 à la fin)
	lifetime: number, -- s
	width: number, -- studs : largeur des DEUX rubans ensemble (un par ski, chacun la moitié)
	spray: Color3, -- couleur de la gerbe (SkiFeelController)
	accent: boolean, -- particules du palier Config/RarityFx (DEC-149 : dès Épique ; fiche HS-2 : dès Légendaire)
}

export type SteveLegacyConfig = {
	Items: { LegacyItem },
	Objects: { [string]: ObjectSpec },
	ObjectOrder: { LegacyObject },
	Cabin: CabinSpot,
	Assets: {
		Cabin: AssetPath,
		SkiSkins: AssetPath,
		SkiOverlay: AssetPath, -- surcouche Divine (posée si la Configuration du skin la nomme dans Overlay)
		Skis: AssetPath, -- skis portés (Utilities/SkiModels) : pièce dessus `<name>_SkiTop`, bandes `*Stripe*`
	},
	Trails: { [string]: TrailSkin }, -- rareté -> skin de la traînée
	FolderName: string, -- Station.<FolderName> : modèles de la famille posés dans la vallée du joueur
}

local function item(id: string, object: LegacyObject, rarity: string?): LegacyItem
	return table.freeze({ id = id, object = object, rarity = rarity })
end

local function trail(
	colors: { string },
	lightEmission: number,
	transparency: number,
	lifetime: number,
	width: number,
	spray: string,
	accent: boolean
): TrailSkin
	local list: { Color3 } = {}
	for _, h in colors do
		table.insert(list, Color3.fromHex(h))
	end
	return table.freeze({
		colors = table.freeze(list),
		lightEmission = lightEmission,
		transparency = transparency,
		lifetime = lifetime,
		width = width,
		spray = Color3.fromHex(spray),
		accent = accent,
	})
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
	-- Emprise réelle 9,26 × 10,80 studs (avec la marche) dans 12 × 12 ; hauteur 14,61 studs (fiche HS-3).
	Cabin = table.freeze({ x = -55, z = -98, rot = 18, size = Vector2.new(12, 12), height = 15 }),
	Assets = table.freeze({
		Cabin = table.freeze({ folder = "Heritage", name = "MET_Heritage_EggCabin" }),
		SkiSkins = table.freeze({ folder = "Skis", name = "MET_SkiSkins_Steve" }),
		SkiOverlay = table.freeze({ folder = "Skis", name = "MET_Skis_Steve_Aurora" }),
		Skis = table.freeze({ folder = "Skis", name = "MET_Skis_Emile" }),
	}),
	Trails = table.freeze({
		Epic = trail({ "F4F7FB", "CDB8EE" }, 0, 0.35, 1.6, 0.75, "E8DEFA", true), -- DEC-149 : bulles dès Épique
		Legendary = trail({ "FFF6DE", "F0C85A" }, 0.15, 0.3, 1.8, 0.8, "FFF1CF", true),
		Mythic = trail({ "FFE4DC", "E8343F", "FF7A5C" }, 0.25, 0.3, 1.8, 0.8, "FFE9E3", true),
		Divine = trail(
			{ "F0C85A", "F6C3A0", "EFB3C8", "CDB8EE", "A9D3F2", "B5E8CF", "F0C85A" },
			0.45,
			0.25,
			2.0,
			0.85,
			"FFFFFF",
			true
		),
	}) :: any,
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
for _, entry in SteveLegacy.Items do
	if entry.object == "SteveTrail" and entry.rarity then
		assert(SteveLegacy.Trails[entry.rarity] ~= nil, `[Config.SteveLegacy] traînée sans skin : {entry.id}`)
	end
end
assert(#SteveLegacy.Items <= 48, "[Config.SteveLegacy] 48 objets au plus (bits sauvegardés)")

return SteveLegacy
