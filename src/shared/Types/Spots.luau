--!strict
-- Spots : contrats de la construction encadrée (DEC-048, DEC-051, tâche B6) : emplacements prédéfinis des bâtiments, familles, allées des skieurs, lignes des remontées, placement d'un genre de bâtiment. Propriétaire : lead-luau-developer.
-- Module PUR (types et petits ensembles fermés). Spec : docs/design/CONSTRUCTION_ENCADREE.md §3 et §5.1 ; contrôle :
-- tools/validation/economy_construction_spots_check.py ; données : Config/ValleyTemplate (Emplacements,
-- EmplacementFamilies, Alleys, AlleyHalfWidth, Lines) ; règles : Utilities/SpotRules.
--
-- Unités : positions en MÈTRES du repère local de la vallée (comme ValleyTemplate) ; tailles d'emplacement en STUDS
-- (échelle de l'avatar, comme les emprises de Config/Buildings). Orientation `rot` = cran 0..23 de 15° ; seuls
-- 0, 6, 12, 18 servent (façade vers -Z, -X, +Z, +X ; un modèle regarde -Z à rot 0).
--
-- Identifiant d'emplacement : « Famille_X » (X = une lettre majuscule ou un chiffre), 16 caractères au plus. Il est
-- SAUVEGARDÉ (BuildingRecord.spot) : ne jamais renommer un emplacement existant ; un emplacement retiré du gabarit
-- fait rattacher l'objet au plus proche libre (SpotRules.Reconcile, CONSTRUCTION_ENCADREE §5.3 point 6).

-- Placement d'un genre de bâtiment (Config/Buildings.placement) :
--   "Spot"  : bâtiment ou chalet, construit sur un emplacement prédéfini (BuildAtSpot, déplacer : BuildMove) ;
--   "Decor" : petit décor, posé librement sur le front de neige hors emplacements et allées (BuildPlace, 45°) ;
--   "Fixed" : place fixe de l'histoire (café = buvette d'Émile réparée ; jamais construit par le menu).
export type Placement = "Spot" | "Decor" | "Fixed"

-- Familles d'emplacements (spec §3.2). Les familles de l'alpha (School, Hotel, AltBar, Treehouse, Summit) sont
-- déclarées pour les contrôles et l'affichage « Bientôt » ; leurs genres n'existent pas encore (refus "Locked").
export type SpotFamily = "Rental" | "Groomer" | "Shop" | "Sled" | "School" | "Hotel" | "AltBar" | "Treehouse" | "Summit"

-- Lieu d'un emplacement : front de neige (zone Building), altitude (terrasse à modeler, alpha), hors gabarit (sommet).
export type SpotPlace = "Front" | "Altitude" | "Outside"

-- Étape de déblocage d'une famille : "Awakening" = places des boutons du Réveil (location, garage), déplaçables
-- après le carnet ; "Notebook" = carnet d'Émile ; "Alpha" / "AfterAlpha" : lots à venir (toujours verrouillées ici).
export type SpotStage = "Awakening" | "Notebook" | "Alpha" | "AfterAlpha"

-- Un emplacement (Config/ValleyTemplate.Emplacements). `plaque` et `exit` sont calculés par le gabarit à partir de
-- la façade : plaque au milieu du bord côté façade, à l'intérieur de l'emplacement ; sortie 3 m devant la façade
-- (avatar présent déplacé là à la construction, §5.2 point 8).
export type SpotSpec = {
	id: string,
	family: SpotFamily,
	x: number, -- mètres (centre)
	z: number,
	rot: number, -- cran 0 / 6 / 12 / 18
	size: Vector2, -- studs : taille max (axe X, axe Z du modèle avant rotation)
	place: SpotPlace,
	plaque: Vector2, -- mètres : centre de la plaque d'emplacement
	exit: Vector2, -- mètres : point de sortie d'un avatar présent
}

export type FamilySpec = {
	accepts: { string }, -- genres de bâtiments acceptés (genres de l'alpha : pas encore dans Types/Station)
	maxCount: number, -- objets de la famille posés en même temps au plus (plafond + 1 <= emplacements)
	stage: SpotStage,
	order: number, -- ordre d'affichage (cartes du plateau, groupes du carnet)
}

-- Allée des skieurs (mètres) : segment de largeur 2 x AlleyHalfWidth ; ni emplacement ni décor dessus.
export type Alley = { id: string, a: Vector2, b: Vector2 }

-- Ligne prédéfinie d'une remontée (mètres). nil = calculée par le code (téléski conseillé, LiftRules.Suggest).
export type LineSpec = { id: string, kind: string, bottom: Vector2?, top: Vector2?, fixed: boolean }

-- Rattachement d'un bâtiment sauvegardé (SpotRules.Reconcile, migration v9 -> v10 et chaque chargement).
--   "Attached"  : bâtiment sans emplacement (ou emplacement inconnu, ou doublon) rattaché au libre le plus proche ;
--   "Moved"     : position ou cran recalés sur le gabarit (gabarit retouché, critère 13 : aucune anomalie) ;
--   "Cafe"      : café ramené à la place de la buvette d'Émile ;
--   "NoSpot"    : aucun emplacement libre compatible (impossible par construction) -> retiré, remboursé ;
--   "DecorOnSpot" / "DecorOnAlley" : décor sur un emplacement ou une allée -> retiré, remboursé (cadeau rendu).
--   "RelaxCorner" : DEC-068, banc / transat / luge posés aux anciennes coordonnées du coin détente -> déplacés au nouveau
--                   (SpotRules.MigrateRelaxCorner : rien n'est retiré ni remboursé).
export type ReconcileReason = "Attached" | "Moved" | "Cafe" | "NoSpot" | "DecorOnSpot" | "DecorOnAlley" | "RelaxCorner"
export type ReconcileChange = { id: number, kind: string, reason: ReconcileReason, spot: string? }

local Spots = {}

Spots.Placements = table.freeze({ Spot = true, Decor = true, Fixed = true } :: { [string]: boolean })
Spots.Families = table.freeze({
	Rental = true,
	Groomer = true,
	Shop = true,
	Sled = true,
	School = true,
	Hotel = true,
	AltBar = true,
	Treehouse = true,
	Summit = true,
} :: { [string]: boolean })
-- Longueur maximale d'un identifiant d'emplacement (contrôle 1 du script, BuildAtSpot, StationCodec).
Spots.IdMaxLength = 16
-- Forme d'un identifiant : Famille_X.
Spots.IdPattern = "^%u%a+_[%u%d]$"

return table.freeze(Spots)
