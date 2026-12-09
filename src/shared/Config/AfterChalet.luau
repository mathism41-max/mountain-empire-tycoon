--!strict
-- AfterChalet (Config) : place des chalets 2 « Refuge de la forêt » et 3 « Chalet du lac gelé » (DEC-092) dans la vallée, repères de secours, glace du lac, poteaux du sentier rapide, chantier et plaques. Propriétaire : lead-luau-developer.
--
-- Contrats de l'Art (morceaux, styles, meubles) : Config/AfterChaletModels (généré). Prix et déblocages :
-- Config/EconomyAfterChalet. Règles pures (sauvegarde `ac`, achats, styles, palette, sentier) : Utilities/AfterChaletRules.
-- Service : Services/AfterChaletService. Contrôle des emprises : tools/studio/check_village_footprints.py (contrôle 13).
--
-- Emplacement (choisi par le Lead le 2026-12-09, documenté dans docs/TechnicalArchitecture.md §8 vicies) : les deux
-- chalets sont posés aux DEUX FLANCS de la terrasse plate du village (relief modelé de la carte, Sculpt.VillageProfile :
-- fond à -10 m entre z = -236 et z = -200, aucun sapin dessus, gabarit commun des 6 vallées), hors de toute emprise du
-- village (bâtiments, maisons, lotissements, lampadaires, Grand-Rue, place ronde) :
-- - Refuge : bord gauche (x = -125 m), à la lisière de la forêt (la forêt de la carte commence au-delà de x = -150 m),
--   façade vers la Grand-Rue (+X, cran 18).
-- - Lac gelé : bord droit (x = 125 m), façade et glace vers la Grand-Rue (-X, cran 6) ; la glace du lac est un disque de
--   Part en matière Ice posé par le serveur (aucune écriture du Terrain, D2), à plat sur la terrasse.
-- Repère VALLÉE : mètres (comme Config/ValleyTemplate), studs = mètres × World.StudsPerMeter ; cran `rot` 0 / 6 / 12 /
-- 18 = façade vers -Z / -X / +Z / +X (ValleyTemplate.FacadeOf). Repère CHALET : studs, pivot commun au sol.

export type Marker = { pos: Vector3, look: Vector3 } -- repère du chalet (studs) ; look : direction à plat

export type ChaletSite = {
	x: number, -- mètres (vallée)
	z: number,
	rot: number, -- cran 0 / 6 / 12 / 18
	-- Repères de secours (fiches d'import) quand le modèle n'a pas son repère `Markers` : chantier et poteau.
	markers: { [string]: Marker },
	plates: { Vector3 }, -- plaques d'achat (repère du chalet) : [1] gros œuvre, [2] aménagements
	plateOfPiece: { number }, -- morceau n -> index de plaque (1 ou 2)
	trailPostPiece: number, -- morceau qui pose le poteau du sentier rapide de ce chalet
	trailPostMarker: string, -- repère du poteau (sur le morceau `trailPostMarkerPiece`)
	trailPostMarkerPiece: number,
	interiorPiece: number, -- morceau qui ouvre le chalet (meubles du style intérieur posés)
	exteriorPiece: number, -- morceau à posséder pour choisir un style extérieur
	appear: { [number]: "Rise" | "Drop" }, -- effet d'apparition joué par les clients (aucun : pose directe)
}

export type LakeIce = {
	center: Vector3, -- repère du chalet du lac (studs, y = hauteur du dessus de la glace au-dessus du pivot)
	diameter: number, -- studs
	thickness: number, -- studs
	color: Color3,
}

export type AfterChaletConfig = {
	Order: { string }, -- index sauvegardé (1 = Refuge, 2 = Lake) : ne jamais réordonner
	Sites: { [string]: ChaletSite },
	LakeIce: LakeIce,
	-- Poteau du sentier rapide près du grand chalet : à côté de l'arrivée « Y aller » du sommet (mètres, vallée),
	-- façade vers -Z (vers le joueur qui arrive en regardant +Z).
	SummitPost: Vector2,
	SummitPostRot: number,
	TrailRadiusStuds: number, -- à plat, autour du repère `Teleport` du poteau : le joueur qui y entre part
	TrailRearmStuds: number, -- il faut s'éloigner d'autant du poteau d'arrivée avant de repartir
	TrailCooldownSeconds: number,
	TrailArriveAhead: number, -- studs devant l'anneau d'arrivée où le personnage est posé
	TrailPollSeconds: number,
	PlateReachStuds: number, -- personnage -> centre de la plaque (3D, comme le grand chalet)
	FolderName: string, -- Station/<FolderName>
	AssetFolders: { string }, -- dossiers de ReplicatedStorage.MET_Assets cherchés d'abord
}

local function marker(x: number, y: number, z: number, lx: number, lz: number): Marker
	return table.freeze({ pos = Vector3.new(x, y, z), look = Vector3.new(lx, 0, lz).Unit })
end

local AfterChalet: AfterChaletConfig = {
	Order = { "Refuge", "Lake" },
	Sites = {
		Refuge = {
			x = -125,
			z = -218,
			rot = 18,
			-- Fiche import-refuge-foret-2026-12-09 : repères du morceau 1 (MET_Refuge_01_Foundation).
			markers = {
				Scaffold_1 = marker(-14, 0, 23.4, 0, -1),
				Scaffold_2 = marker(12, 0, 23.4, 0, -1),
				Scaffold_3 = marker(-28.4, 0, 8, 1, 0),
				Scaffold_4 = marker(19, 0, -15.4, 0, 1),
				Piles_1 = marker(-20, 0, -21, 0, -1),
				Piles_2 = marker(20.5, 0, -21.5, 0, -1),
				TrailPost = marker(-30, 0, -20, 0, -1),
			},
			plates = { Vector3.new(-8, 0, -25), Vector3.new(8, 0, -25) },
			plateOfPiece = { 1, 1, 1, 2, 2, 2, 2 },
			trailPostPiece = 7,
			trailPostMarker = "TrailPost",
			trailPostMarkerPiece = 1,
			interiorPiece = 4, -- salle commune : « le refuge ouvre »
			exteriorPiece = 3, -- toit (soulevé par le Grand lodge)
			appear = { [1] = "Rise", [2] = "Drop", [3] = "Drop", [5] = "Rise", [6] = "Rise" },
		},
		Lake = {
			x = 125,
			z = -218,
			rot = 6,
			-- Fiche import-lac-gele-2026-12-09 : repères du morceau 1 (MET_LakeChalet_01_Stilts) et du morceau 6 (Salon).
			markers = {
				Scaffold_1 = marker(-14, 0, 23.6, 0, -1),
				Scaffold_2 = marker(14, 0, 23.6, 0, -1),
				Scaffold_3 = marker(-30.4, 0, 6, 1, 0),
				Scaffold_4 = marker(30.4, 0, -6, -1, 0),
				Piles_1 = marker(-22, 0, 27.5, 0, -1),
				Piles_2 = marker(22, 0, 27.5, 0, -1),
				TrailPost_Lake = marker(38, 0, 22, 0, 1),
			},
			-- Plaques côté LAC, sur la glace, devant la boîte du chalet (la fiche les propose côté rive, derrière : la rive
			-- touche le bord de la terrasse du village, le joueur arrive par la Grand-Rue, donc par le lac).
			plates = { Vector3.new(-9, 0.1, -37), Vector3.new(9, 0.1, -37) }, -- y : dessus de la glace (LakeIce)
			plateOfPiece = { 1, 1, 1, 2, 2, 2 },
			trailPostPiece = 6,
			trailPostMarker = "TrailPost_Lake",
			trailPostMarkerPiece = 6,
			interiorPiece = 3, -- toit et grande verrière : « le chalet ouvre »
			exteriorPiece = 3,
			appear = { [1] = "Rise", [2] = "Drop", [3] = "Drop", [4] = "Rise", [5] = "Rise" },
		},
	},
	-- Disque de glace : 90 studs (36 m) de diamètre, centré 40 studs devant le pivot ; il couvre l'avant de la boîte
	-- (ponton, patinoire, cabanes : z de -32 à 0) et passe sous les pilotis. Il reste sur la partie plate de la terrasse
	-- (z de -236 à -200 m) : contrôle 13 de check_village_footprints.py.
	LakeIce = {
		center = Vector3.new(0, 0.1, -40),
		diameter = 90,
		thickness = 0.4,
		color = Color3.fromHex("BFD9EA"), -- glace bleu pâle (Art Bible : glace du lac, à confirmer par l'Art)
	},
	SummitPost = Vector2.new(-6, 506),
	SummitPostRot = 0,
	TrailRadiusStuds = 3,
	TrailRearmStuds = 7,
	TrailCooldownSeconds = 3,
	TrailArriveAhead = 5,
	TrailPollSeconds = 0.25,
	PlateReachStuds = 12,
	FolderName = "AfterChalet",
	AssetFolders = { "Buildings", "KitInterior", "KitVillage", "Catalog" },
}

-- ===== Contrôles de forme et gel =====
assert(#AfterChalet.Order == 2, "[Config.AfterChalet] deux chalets (Refuge, Lake)")
for _, id in AfterChalet.Order do
	local site = AfterChalet.Sites[id]
	assert(site ~= nil, `[Config.AfterChalet] site absent : {id}`)
	assert(site.rot == 0 or site.rot == 6 or site.rot == 12 or site.rot == 18, `[Config.AfterChalet] cran : {id}`)
	assert(#site.plates == 2, `[Config.AfterChalet] deux plaques : {id}`)
	for _, plate in site.plateOfPiece do
		assert(plate == 1 or plate == 2, `[Config.AfterChalet] plaque 1 ou 2 : {id}`)
	end
	assert(site.markers[site.trailPostMarker] ~= nil, `[Config.AfterChalet] repère du poteau : {id}`)
	table.freeze(site.markers)
	table.freeze(site.plates)
	table.freeze(site.plateOfPiece)
	table.freeze(site.appear)
	table.freeze(site)
end
assert(AfterChalet.TrailRearmStuds > AfterChalet.TrailRadiusStuds, "[Config.AfterChalet] réarmement > rayon")
assert(AfterChalet.TrailArriveAhead > AfterChalet.TrailRadiusStuds, "[Config.AfterChalet] arrivée hors de l'anneau")
table.freeze(AfterChalet.Order)
table.freeze(AfterChalet.Sites)
table.freeze(AfterChalet.LakeIce)
table.freeze(AfterChalet.AssetFolders)

return table.freeze(AfterChalet)
