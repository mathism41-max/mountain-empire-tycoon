--!strict
-- Wildlife (Config) : animaux sauvages animés de la planche 163 (modèles, animations jouées au hasard, emplacements fixes par vallée, distances de réveil et de sommeil). Propriétaire : lead-luau-developer.
--
-- Origine : DEC-097 points 7 et 9 (animaux modélisés par l'Art, importés le 2026-12-09 : docs/reports/
-- import-animaux-2026-12-09.md), Art Bible §57. Lu par Controllers/WildlifeController (CLIENT seulement : aucun objet
-- serveur, aucune Remote, aucune sauvegarde) et par Utilities/WildlifeRules (règles pures, tests/unit/Wildlife.spec).
-- Éteint tant que Config/Features.Wildlife = false (aucun animal posé).
--
-- Modèles : ReplicatedStorage.MET_Assets.Animals.<model>, chacun avec un dossier `Animations` (objets Animation : Idle,
-- plus deux gestes parmi Look, Ears, Tail, Peck, Flutter, Blink) et `AnimationController.Animator`. Le même dossier
-- contient aussi les chiens de traîneau (MET_SledDog_*) : ce module ne les nomme pas, le contrôleur ne les touche pas.
--
-- Emplacements : MÈTRES dans le repère LOCAL de la vallée (comme Config/ValleyTemplate), identiques dans les 6 vallées
-- (DEC-011) ; `rot` = cran 0..23 comme les bâtiments (cran 0 : tête vers -Z ; 6 : -X ; 12 : +Z ; 18 : +X). Hauteur :
-- rayon sur le terrain côté client (aucune hauteur écrite ici).
-- Règle de placement (vérifiée par tests/unit/Wildlife.spec ; DEC-098 « remplir toute la vallée ») : tous les animaux
-- sont sur les FLANCS DES CRÊTES ou à leur pied, hors de tout ce qui se construit ou se parcourt :
--   - à ClearanceMeters.Zones m au moins de la partie protégée (zones Building, Slope, Lift + FlatMargin du gabarit :
--     front de neige, pistes, couloirs de remontée) ;
--   - à ClearanceMeters.Spots m au moins du bord d'un emplacement de construction (Config/ValleyTemplate.Emplacements,
--     altitude comprise : bars, cabanes) et d'un vestige d'Émile (Config/Heritage) ;
--   - hors du village (Config/ValleyTemplate.Village, + ClearanceMeters.Village m), loin du replat, de la rampe et du
--     sentier du sommet (ClearanceMeters.Summit m), du Spawn, de l'entrée et de la sortie des visiteurs, des allées.
-- Les futurs modèles de station (DEC-098) couvrent le village, les remontées et les pistes : ces flancs n'en font pas
-- partie. Si un modèle de station venait à les utiliser, déplacer l'animal ICI (une ligne) et relancer le test.

export type AnimalKind = "Chamois" | "Ibex" | "Fox" | "Marmot" | "Birds" | "Owl"

export type AnimalSpec = {
	model: string, -- nom du Model sous MET_Assets.Animals
	gestures: { string }, -- animations jouées au hasard (en plus de Idle, toujours en boucle)
	nightOnly: boolean, -- visible seulement la nuit du cycle (Types/Alpha.DayPhase "Night")
	radius: number, -- studs : demi-emprise (enfoncement dans une pente, contrôle de place)
}

export type AnimalSpot = {
	id: string, -- identifiant stable (diagnostics)
	kind: AnimalKind,
	x: number, -- mètres, repère local de la vallée
	z: number,
	rot: number, -- cran 0..23
}

export type ClearanceConfig = {
	Zones: number, -- m au-delà de la partie protégée (zones + FlatMargin)
	Spots: number, -- m au-delà du bord d'un emplacement de construction ou d'un vestige
	Village: number, -- m au-delà du rectangle du village
	Summit: number, -- m du replat, de la rampe et du sentier du sommet
	Spawn: number, -- m du Spawn, de l'entrée et de la sortie des visiteurs
	Animals: number, -- m entre deux animaux
}

export type WildlifeConfig = {
	AssetsFolder: string, -- ReplicatedStorage.<AssetsFolder>
	AnimalsFolder: string, -- ReplicatedStorage.<AssetsFolder>.<AnimalsFolder>
	AnimationsFolder: string, -- dossier des objets Animation dans chaque modèle
	IdleName: string, -- animation jouée en boucle
	LocalFolderName: string, -- dossier local (client) sous Workspace où les copies sont posées
	WakeStuds: number, -- caméra OU personnage à moins de WakeStuds : l'animal joue ses animations
	SleepStuds: number, -- au-delà de SleepStuds (caméra ET personnage) : il dort (aucune piste jouée)
	SpawnStuds: number, -- caméra à moins de SpawnStuds : la copie est posée (si le terrain est là)
	DespawnStuds: number, -- au-delà : la copie est retirée du monde (gardée en mémoire)
	GestureMinSeconds: number, -- délai entre deux gestes, tiré au hasard dans [min, max]
	GestureMaxSeconds: number,
	CheckSeconds: number, -- s entre deux mesures de distance (aucun travail par image)
	IdleFadeSeconds: number,
	GestureFadeSeconds: number,
	BaseSinkStuds: number, -- enfoncement minimal dans la neige (pas de jour sous les pattes)
	MaxSinkStuds: number, -- enfoncement maximal sur une pente (rayon × tangente de la pente)
	RayHeightStuds: number, -- hauteur du départ du rayon au-dessus de l'Origin de la vallée
	ClearanceMeters: ClearanceConfig,
	Animals: { [AnimalKind]: AnimalSpec },
	Spots: { AnimalSpot },
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local Wildlife: WildlifeConfig = deepFreeze({
	AssetsFolder = "MET_Assets",
	AnimalsFolder = "Animals",
	AnimationsFolder = "Animations",
	IdleName = "Idle",
	LocalFolderName = "MET_Wildlife",
	-- Consigne du Studio Director (2026-12-09) : gestes seulement à moins de 80 studs ; 10 studs d'hystérésis pour
	-- qu'un joueur posé à 80 studs ne réveille pas l'animal à chaque mesure.
	WakeStuds = 80,
	SleepStuds = 90,
	SpawnStuds = 320,
	DespawnStuds = 380,
	GestureMinSeconds = 6,
	GestureMaxSeconds = 15,
	CheckSeconds = 0.25,
	IdleFadeSeconds = 0.4,
	GestureFadeSeconds = 0.25,
	BaseSinkStuds = 0.15,
	MaxSinkStuds = 1.5,
	RayHeightStuds = 600,
	ClearanceMeters = {
		Zones = 8,
		Spots = 15,
		Village = 5,
		Summit = 25,
		Spawn = 40,
		Animals = 20,
	},
	Animals = {
		Chamois = { model = "MET_Animal_Chamois", gestures = { "Look", "Ears" }, nightOnly = false, radius = 2.5 },
		Ibex = { model = "MET_Animal_Ibex", gestures = { "Look", "Ears" }, nightOnly = false, radius = 3 },
		Fox = { model = "MET_Animal_Fox", gestures = { "Look", "Tail" }, nightOnly = false, radius = 1.5 },
		Marmot = { model = "MET_Animal_Marmot", gestures = { "Look", "Tail" }, nightOnly = false, radius = 1 },
		Birds = { model = "MET_Animal_Birds", gestures = { "Peck", "Flutter" }, nightOnly = false, radius = 2 },
		-- Chouette : de nuit seulement (consigne du Studio Director : « de nuit seulement, ou plus visible la nuit »).
		Owl = { model = "MET_Animal_Owl", gestures = { "Look", "Blink" }, nightOnly = true, radius = 1.5 },
	},
	-- Repères (mètres) : crête gauche de x = -165 à -200 (fond à -150, partie protégée jusqu'à -158) ; crête droite à
	-- partir de x = 120 (fond du couloir de remontée à 100, partie protégée jusqu'à 108 ; 160 devant le front de neige).
	-- La forêt commence à 6 m de la partie protégée et s'épaissit sur 14 m (Utilities/ForestRules : lisière).
	Spots = {
		-- Chamois et bouquetin : rochers en hauteur, sur les crêtes, tournés vers la vallée.
		{ id = "ChamoisLeft", kind = "Chamois", x = -190, z = 210, rot = 18 },
		{ id = "ChamoisRight", kind = "Chamois", x = 182, z = 170, rot = 6 },
		{ id = "IbexRight", kind = "Ibex", x = 175, z = 300, rot = 6 },
		-- Renard : dans la forêt de la crête gauche, entre la cabane B et les bars d'altitude.
		{ id = "FoxForest", kind = "Fox", x = -178, z = 245, rot = 16 },
		-- Marmottes : au pied des crêtes, au bord du bas des pistes et du couloir du téléski.
		{ id = "MarmotLeft", kind = "Marmot", x = -168, z = 12, rot = 18 },
		{ id = "MarmotRight", kind = "Marmot", x = 135, z = 25, rot = 6 },
		-- Oiseaux sur leur branche : crête gauche, à côté du haut du village (bande de crête entre vallées).
		{ id = "BirdsVillage", kind = "Birds", x = -196, z = -160, rot = 18 },
		-- Chouette : lisière de la forêt de la crête droite, de nuit.
		{ id = "OwlEdge", kind = "Owl", x = 130, z = 210, rot = 6 },
	},
} :: WildlifeConfig)

assert(Wildlife.SleepStuds > Wildlife.WakeStuds, "[Config.Wildlife] SleepStuds doit dépasser WakeStuds")
assert(Wildlife.DespawnStuds > Wildlife.SpawnStuds, "[Config.Wildlife] DespawnStuds doit dépasser SpawnStuds")
assert(Wildlife.SpawnStuds > Wildlife.SleepStuds, "[Config.Wildlife] SpawnStuds doit dépasser SleepStuds")
assert(
	Wildlife.GestureMinSeconds > 0 and Wildlife.GestureMaxSeconds >= Wildlife.GestureMinSeconds,
	"[Config.Wildlife] délais des gestes"
)
for _, spot in Wildlife.Spots do
	assert(Wildlife.Animals[spot.kind] ~= nil, `[Config.Wildlife] {spot.id} : animal inconnu {spot.kind}`)
end

return Wildlife
