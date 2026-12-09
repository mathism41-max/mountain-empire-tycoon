--!strict
-- Beauty (Types) : contrat des paliers de beauté par lieu (DEC-087, docs/design/BEAUTE_QUI_RAPPORTE.md) entre BeautyService (serveur, autorité), VisitorService (achats en plus) et l'interface (ui-ux, lecture seule). Propriétaire : lead-luau-developer.
--
-- Valeurs : Config/Economy.Beauty (Tiers, TierPoints, TierVersion, TierCap, TierPlaces). Règles pures :
-- Utilities/BeautyRules (TierOf, TierPointsOf, PlaceTiers, PlaceVersions). Aucune donnée sauvegardée : tout se déduit de
-- la station (décors, apparences achetées, niveaux des commerces du village) à chaque recalcul.

-- Lieu à paliers (Config/Economy.Beauty.TierPlaces) : "Base" (pied des pistes), "Rental" (location), "Cafe" (buvette),
-- "Village" (village de montagne).
export type TierPlace = string

-- Palier d'un lieu : 0 = aucun, 1 = Coquet ★, 2 = Charmant ★★, 3 = Superbe ★★★, 4 = Carte postale ★★★★.
export type Tier = number

-- État calculé d'UN lieu (BeautyRules.PlaceTiers).
export type PlaceTier = {
	place: TierPlace,
	beauty: number, -- beauté du lieu 0..100 (règles du GDD §10.3, inchangées)
	tier: Tier, -- palier atteint (seuil de beauté ET version demandée)
	points: number, -- clients en plus sur 100 qui achètent dans ce lieu (0, 1, 2, 4, 6 ; TierCap au plus)
	-- Meilleure version d'un « bâtiment du lieu » (apparence 1..3 ; 0 si aucun) ; lieu Village : niveau du meilleur
	-- commerce (0 sans commerce, 1 à 3).
	version: number,
	-- Version qui manque pour le palier suivant alors que la beauté suffit déjà (2 ou 3), 0 sinon : « encore la version
	-- réaliste de la buvette pour Carte postale ».
	needVersion: number,
	-- Seuil de beauté du palier suivant (0 au palier maximal) : « il manque 3 points pour Superbe » = nextAt − beauty.
	nextAt: number,
}

-- Points par lieu transmis à la simulation (StationEnv.beautyTiers) ; un lieu absent = 0.
export type TierPointsEnv = { [TierPlace]: number }

-- Recette des achats « en plus » des paliers (centimes, comprise dans la recette Customer) par lieu, sur une fenêtre
-- glissante de 5 minutes (BeautyRules.EarnAdd / EarnPerMinute) : affichage « ≈ +6 €/min ».
export type EarnWindow = {
	bucketSeconds: number, -- durée d'un seau (60 s)
	buckets: { [TierPlace]: { number } }, -- centimes par seau (anneau de `count` seaux)
	stamps: { number }, -- numéro de seau (os.clock() // bucketSeconds) de chaque case de l'anneau
	count: number, -- seaux de l'anneau (5)
	-- Relecture QA m3 : instant de la 1re recette d'un lieu dont la fenêtre était vide (début de la période couverte).
	since: { [TierPlace]: number },
}

-- ProgressEvent « BeautyTier » (affichage seulement : bannière « Buvette Superbe ! +2 clients sur 100 … ») : envoyé
-- au propriétaire quand un lieu GAGNE un palier en jeu (jamais au chargement, jamais à la perte d'un palier).
-- Champs du ProgressEvent : place = lieu, count = nouveau palier (1..4), points = clients en plus sur 100.
-- Relecture QA M1 : « jamais au chargement » quel que soit l'ordre de démarrage des services : aucune bannière tant
-- que la station de la session n'est pas restaurée (BeautyRules.TierSettled : beauté du village reçue, remontées
-- mesurées, hors quarantaine, ou 20 s après le chargement) ; le calcul qui pose cette base est lui-même muet.
--
-- Attributs du Player publiés par le serveur (ClientContract.PlayerAttributes, lecture seule) en plus des paliers :
-- - BeautyVersion<Lieu> (QA m1) : PlaceTier.version (meilleure version d'un bâtiment du lieu ; village : niveau du
--   meilleur commerce), pour l'aperçu de pose (« · Superbe ! » au lieu de « · Superbe avec la version Bois »).
-- - BeautyVillagePlatesLeft / BeautyVillageLevelsLeft (v0.2 §3, conseil du village) : beauté encore à gagner par les
--   plaques du village non achetées / par les plaques de niveau non achetées (0 = plus rien de ce côté).
-- Attributs des plaques d'apparence `Look_*` (ClientContract.PadAttributes, QA M4) : LookPlace (lieu de l'objet, ""
-- hors des lieux ; bâtiment attitré = son lieu) et LookOpensTier (palier ouvert par l'achat, 0 = « Look seulement »).

return {}
