--!strict
-- Story (Config) : missions de l'histoire (chapitres 1 à 7), ouvertures des chapitres, conditions lues par le serveur, souvenirs d'Émile. Propriétaire : lead-luau-developer (structure) ; contenu : narrative-designer (docs/narrative/CHAPITRE_0N_*.md) ; valeurs : game-economy-designer (Config/Economy.Story, StoryFinds, et les valeurs PROVISOIRES de `Tuning` ci-dessous).
--
-- Chapitre 1 (docs/narrative/CHAPITRE_01_HERITAGE.md §3, §5 ; GDD v1.4 §11.4) :
-- - 1.1 « Rouvrir la station d'Émile » : ouverte au chargement ; réussie quand TraceSlope, OpenStation et BuildRental
--   sont réussis (primes des objectifs inchangées, versées par ObjectiveService).
-- - 1.2 « Une étoile au-dessus de la vallée » : après 1.1 ; BuildCafe (café neuf OU buvette réparée), Star1, UpgradeLift.
-- - 1.3 « La première Lueur » : après 1.2, OU repli (E3) Economy.Story.Ch1GlowFallbackSeconds après Star1 si
--   UpgradeLift n'est pas réussi (1.1 réussie) ; réussie quand le client signale la cinématique « FirstGlow » jouée,
--   passée ou désactivée (Remote CinematicSeen, PENDANT que la mission est ouverte).
-- - 1.S « Les vieux panneaux d'Émile » (secrète, facultative) : après 1.1 ; réussie quand les 3 vieux panneaux de
--   piste sont dégagés (vestiges OldSignGreen / Blue / Red, Config/Heritage).
-- Chapitre 2 « Les premiers clients » (DEC-052, DEC-053) : ouvert à la fin du carnet d'Émile (bouton « Notebook »).
-- Chapitres 3 à 7 (CHAPITRES_02_07_RESUME.md §2.1) : ouverts quand leur palier est atteint ET que la mission de fin du
-- chapitre précédent est réussie (`opensWhen` + `afterMission`) ; chapitre 3 : aussi dès la section 3 (`orWhen`).
-- Conditions des chapitres 2 à 7 : objectifs existants, grandeurs du profil (`facts`, Utilities/StoryFacts), attente
-- en jeu (`waitSeconds`) ou skieurs accueillis depuis l'ouverture (`gainSkiers`). Les étapes dont la mécanique n'existe
-- pas (proximité d'un figurant, cinématique d'histoire, cadenas, pierres, manches chiffrées) sont REMPLACÉES par la
-- condition existante la plus proche : tableau complet dans docs/design/STORY_CH2_7_INTEGRATION.md.
-- Chaque mission réussie EN JEU tire une trouvaille d'Émile (GDD §11.3) ; une mission rattrapée au chargement d'un
-- profil est cochée en silence (aucune trouvaille, DEC-030 : rien de rétroactif). Aucun texte ici : clés de textes à
-- l'ui-ux (Strings.Story.ChNN.<suffixe>, Strings.Story.Find.Place.<findPlace>).

local Economy = require(script.Parent.Economy)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Heritage = require(script.Parent.Heritage)
local StoryTypes = require(script.Parent.Parent.Types.Story)

type MissionId = StoryTypes.MissionId
type ObjectiveId = EconomyTypes.ObjectiveId
type Condition = StoryTypes.Condition

-- Ouverture de repli : `requires` réussies, `afterObjective` réussi depuis au moins `seconds` (horloge os.time()) et
-- `unlessObjective` pas encore réussi.
export type Fallback = {
	requires: { MissionId },
	afterObjective: ObjectiveId,
	unlessObjective: ObjectiveId,
	seconds: number,
}

-- Réussite : TOUTES les conditions présentes sont remplies (objectifs, vestiges, grandeurs, attente, skieurs) ; une
-- mission à accusé (`ack`) n'a que cette condition.
export type MissionSpec = {
	id: MissionId,
	chapter: number,
	secret: boolean, -- mission secrète (facultative)
	optional: boolean?, -- mission secondaire (facultative, reste ouverte après la fin du chapitre)
	opensAfter: { MissionId }, -- toutes réussies -> ouverte (liste vide : ouverte dès l'ouverture du chapitre)
	fallback: Fallback?,
	orOpensWhen: { Condition }?, -- repli : ouverte aussi quand ces grandeurs sont atteintes (chapitre ouvert)
	objectives: { ObjectiveId }?, -- réussite : tous ces objectifs réussis
	clearVestiges: { string }?, -- réussite : tous ces vestiges dégagés (Config/Heritage)
	facts: { Condition }?, -- réussite : toutes ces grandeurs atteintes (StoryFacts)
	waitSeconds: number?, -- réussite : ouverte depuis au moins ce temps dans la session (dialogue, scène à venir)
	gainSkiers: number?, -- réussite : au moins ce nombre de skieurs accueillis depuis l'ouverture (session)
	ack: string?, -- réussite : signal du client (identifiant de Config/Cinematics.SeenIds) reçu PENDANT qu'elle est ouverte
	findPlace: string, -- lieu de l'enveloppe (clé de texte Story.Find.Place.<findPlace>, ui-ux)
}

-- Ouverture d'un chapitre (dans l'ordre, chacun exige le précédent ouvert) : `opensOnPad` = bouton au sol acheté
-- (EconomyProgression.Pads), OU `opensWhen` atteintes ET `afterMission` réussie (fin du chapitre précédent), OU
-- `orWhen` atteintes. Chapitre 1 : ouvert dès le départ.
export type ChapterSpec = {
	number: number,
	opensOnPad: string?,
	opensWhen: { Condition }?,
	afterMission: MissionId?,
	orWhen: { Condition }?,
}

export type StoryConfigTable = {
	CurrentChapter: number, -- dernier chapitre disponible dans cette version
	Chapters: { ChapterSpec }, -- dans l'ordre ; chapitre en cours = le dernier ouvert (StoryRules.ChapterOf)
	Order: { MissionId }, -- ordre d'évaluation et d'affichage
	Missions: { [string]: MissionSpec },
	-- Souvenirs d'Émile, dans l'ordre (chapitre 1 §4.4, CHAPITRES_02_07_RESUME §3) : la n-ième trouvaille sans argent
	-- donne le n-ième souvenir. Identifiants SAUVEGARDÉS par leur rang : ne jamais réordonner, seulement ajouter.
	Souvenirs: { string },
}

-- Valeurs PROVISOIRES (game-economy-designer, CHAPITRES_02_07_RESUME §7) : attentes des scènes sans mécanique,
-- paliers et cibles. Toutes en secondes ou en unités entières.
local Tuning = table.freeze({
	SceneSeconds = 60, -- dialogue d'une scène qui remplace une cinématique / un figurant à venir
	RumorSeconds = 180, -- 2.2 : trois rumeurs, au plus une par minute
	PuzzleSeconds = 120, -- 4.3 : code des couleurs montré par l'interface (indices puis solution)
	StonesSeconds = 120, -- 5.2 : marche vers le sommet après la pierre d'Émile
	NightSceneSeconds = 30, -- 7.1 : rencontre de nuit
	ClientsRound = 100, -- 6.2 manche 2 : skieurs accueillis depuis l'ouverture de la manche
	GrandNightSkiers = 30, -- 7.3 : skieurs accueillis depuis l'ouverture, de nuit, pendant une Fête
	Ch7Lights = 4, -- palier du chapitre 7 : 4 éclairages posés (en attendant l'éclairage nocturne, Q-A)
	SmoothSnow = Economy.Snow.GroomedLabel, -- 7.2 : toutes les pistes « Damées » (60)
	PerfectSnow = 95, -- 7.A : une piste presque parfaite
})

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local function at(fact: StoryTypes.FactId, atLeast: number): Condition
	return { fact = fact, atLeast = atLeast }
end

local Story: StoryConfigTable = deepFreeze({
	CurrentChapter = 7,
	Chapters = {
		{ number = 1 },
		{ number = 2, opensOnPad = "Notebook" }, -- fin du carnet d'Émile (DEC-052, DEC-053)
		-- Ch. 3 : plaque de la section 3 proposée (section 2) et chapitre 2 fini, ou section 3 déjà achetée.
		{
			number = 3,
			opensWhen = { at("ChairSections", 2) },
			afterMission = "Ch02M3",
			orWhen = { at("ChairSections", 3) },
		},
		{ number = 4, opensWhen = { at("GuideBest", 1) }, afterMission = "Ch03M2" }, -- 1re note du Guide
		{ number = 5, opensWhen = { at("Treehouse", 1) }, afterMission = "Ch04M3" }, -- cabane dans les arbres
		{ number = 6, opensWhen = { at("Hotel", 1) }, afterMission = "Ch05M3" }, -- hôtel
		{ number = 7, opensWhen = { at("Lights", Tuning.Ch7Lights) }, afterMission = "Ch06M3" }, -- éclairage (Q-A)
	},
	Order = {
		"Ch01M1",
		"Ch01M2",
		"Ch01M3",
		"Ch01MS",
		"Ch02M1",
		"Ch02M2",
		"Ch02M3",
		"Ch02MS",
		"Ch03M1",
		"Ch03M2",
		"Ch03MS",
		"Ch03MA",
		"Ch04M1",
		"Ch04M2",
		"Ch04M3",
		"Ch04MA",
		"Ch04MB",
		"Ch05M1",
		"Ch05M2",
		"Ch05M3",
		"Ch05MA",
		"Ch05MS",
		"Ch06M1",
		"Ch06M2a",
		"Ch06M2b",
		"Ch06M2c",
		"Ch06M3",
		"Ch06MS",
		"Ch07M1",
		"Ch07M2",
		"Ch07M3",
		"Ch07MS",
		"Ch07MA",
	},
	Missions = {
		Ch01M1 = {
			id = "Ch01M1",
			chapter = 1,
			secret = false,
			opensAfter = {},
			objectives = { "TraceSlope", "OpenStation", "BuildRental" },
			findPlace = "Ch01.M1",
		},
		Ch01M2 = {
			id = "Ch01M2",
			chapter = 1,
			secret = false,
			opensAfter = { "Ch01M1" },
			objectives = { "BuildCafe", "Star1", "UpgradeLift" },
			findPlace = "Ch01.M2",
		},
		Ch01M3 = {
			id = "Ch01M3",
			chapter = 1,
			secret = false,
			opensAfter = { "Ch01M2" },
			fallback = {
				requires = { "Ch01M1" },
				afterObjective = "Star1",
				unlessObjective = "UpgradeLift",
				seconds = Economy.Story.Ch1GlowFallbackSeconds,
			},
			ack = "FirstGlow",
			findPlace = "Ch01.M3",
		},
		Ch01MS = {
			id = "Ch01MS",
			chapter = 1,
			secret = true,
			opensAfter = { "Ch01M1" },
			clearVestiges = { "OldSignGreen", "OldSignBlue", "OldSignRed" },
			findPlace = "Ch01.MS",
		},
		-- ===== Chapitre 2 « Les premiers clients » =====
		Ch02M1 = { -- Les sièges d'Émile : sections 1 et 2 du télésiège d'Émile
			id = "Ch02M1",
			chapter = 2,
			secret = false,
			opensAfter = {},
			facts = { at("ChairSections", 2) },
			findPlace = "Ch02.M1",
		},
		Ch02M2 = { -- Les rumeurs du guichet : après la Lueur ; 3 rumeurs (au plus une par minute) -> attente
			id = "Ch02M2",
			chapter = 2,
			secret = false,
			opensAfter = { "Ch01M3" },
			waitSeconds = Tuning.RumorSeconds,
			findPlace = "Ch02.M2",
		},
		Ch02M3 = { -- Les empreintes : empreintes + cinématique n° 3 « Footprints » -> scène (attente)
			id = "Ch02M3",
			chapter = 2,
			secret = false,
			opensAfter = { "Ch02M1", "Ch02M2" },
			orOpensWhen = { at("ChairSections", 3) }, -- repli : section 3 achetée avant
			waitSeconds = Tuning.SceneSeconds,
			findPlace = "Ch02.M3",
		},
		Ch02MS = { -- Le banc des habitués : parler à Firmin (absent) puis poser un banc -> un banc posé
			id = "Ch02MS",
			chapter = 2,
			secret = true,
			opensAfter = { "Ch02M2" },
			facts = { at("Benches", 1) },
			findPlace = "Ch02.MS",
		},
		-- ===== Chapitre 3 « La vieille remontée » =====
		Ch03M1 = { -- Le haut de la ligne : section 3
			id = "Ch03M1",
			chapter = 3,
			secret = false,
			opensAfter = {},
			facts = { at("ChairSections", 3) },
			findPlace = "Ch03.M1",
		},
		Ch03M2 = { -- La photo : cinématique n° 4 « ChairWakes » + dialogue -> scène (attente)
			id = "Ch03M2",
			chapter = 3,
			secret = false,
			opensAfter = { "Ch03M1" },
			waitSeconds = Tuning.SceneSeconds,
			findPlace = "Ch03.M2",
		},
		Ch03MS = { -- La pierre d'Émile : découverte du site du sommet (SummitService, 15 studs)
			id = "Ch03MS",
			chapter = 3,
			secret = true,
			opensAfter = { "Ch03M1" },
			facts = { at("SummitFound", 1) },
			findPlace = "Ch03.MS",
		},
		Ch03MA = { -- La deuxième piste : « SecondSlopeColor » n'existe pas -> 2 pistes tracées (couleur non vérifiée)
			id = "Ch03MA",
			chapter = 3,
			secret = false,
			optional = true,
			opensAfter = { "Ch03M1" },
			facts = { at("Slopes", 2) },
			findPlace = "Ch03.MA",
		},
		-- ===== Chapitre 4 « Le Guide des Neiges » =====
		Ch04M1 = { -- L'homme au carnet rouge : parler à l'inspecteur (absent) -> scène (attente)
			id = "Ch04M1",
			chapter = 4,
			secret = false,
			opensAfter = {},
			waitSeconds = Tuning.SceneSeconds,
			findPlace = "Ch04.M1",
		},
		Ch04M2 = { -- Deux flocons : meilleur niveau du Guide >= 2 (GuideService ; rattrapage de visite tant qu'ouverte)
			id = "Ch04M2",
			chapter = 4,
			secret = false,
			opensAfter = { "Ch04M1" },
			facts = { at("GuideBest", 2) },
			findPlace = "Ch04.M2",
		},
		Ch04M3 = { -- Le code des couleurs : cadenas (Remote absente) -> énigme montrée par l'interface (attente)
			id = "Ch04M3",
			chapter = 4,
			secret = false,
			opensAfter = { "Ch04M2" },
			waitSeconds = Tuning.PuzzleSeconds,
			findPlace = "Ch04.M3",
		},
		Ch04MA = { -- Les enfants du village (4.A1) : « BuildSchool » -> objectif OpenSkiSchool
			id = "Ch04MA",
			chapter = 4,
			secret = false,
			optional = true,
			opensAfter = {},
			objectives = { "OpenSkiSchool" },
			findPlace = "Ch04.MA",
		},
		Ch04MB = { -- La piste du haut (4.A2) : « OpenThirdSlope » -> objectif ThirdSlope
			id = "Ch04MB",
			chapter = 4,
			secret = false,
			optional = true,
			opensAfter = {},
			objectives = { "ThirdSlope" },
			findPlace = "Ch04.MB",
		},
		-- ===== Chapitre 5 « La légende du sommet » =====
		Ch05M1 = { -- Le carnet du gardien : carnet posé dans la cabane, pierre 1 (absente) -> entrer dans la cabane
			id = "Ch05M1",
			chapter = 5,
			secret = false,
			opensAfter = {},
			facts = { at("CabinToday", 1) },
			findPlace = "Ch05.M1",
		},
		Ch05M2 = { -- Six pierres (absentes) -> la pierre d'Émile (site du sommet) puis la marche (attente)
			id = "Ch05M2",
			chapter = 5,
			secret = false,
			opensAfter = { "Ch05M1" },
			facts = { at("SummitFound", 1) },
			waitSeconds = Tuning.StonesSeconds,
			findPlace = "Ch05.M2",
		},
		Ch05M3 = { -- Quelqu'un d'autre cherche : 6e pierre + scène « SledTracks » -> scène (attente)
			id = "Ch05M3",
			chapter = 5,
			secret = false,
			opensAfter = { "Ch05M2" },
			waitSeconds = Tuning.SceneSeconds,
			findPlace = "Ch05.M3",
		},
		Ch05MA = { -- Le chocolat d'altitude : « BuildAltitudeBar » -> objectif OpenAltBar
			id = "Ch05MA",
			chapter = 5,
			secret = false,
			optional = true,
			opensAfter = {},
			objectives = { "OpenAltBar" },
			findPlace = "Ch05.MA",
		},
		Ch05MS = { -- Les empreintes reviennent : nuit de Lueur + empreintes (absentes) -> être là une nuit
			id = "Ch05MS",
			chapter = 5,
			secret = true,
			opensAfter = { "Ch05M1" },
			facts = { at("Night", 1) },
			findPlace = "Ch05.MS",
		},
		-- ===== Chapitre 6 « Le rival » =====
		Ch06M1 = { -- L'offre : lettres + cinématique n° 5 « DarmontArrives » + réponse -> scène (attente)
			id = "Ch06M1",
			chapter = 6,
			secret = false,
			opensAfter = {},
			waitSeconds = Tuning.SceneSeconds,
			findPlace = "Ch06.M1",
		},
		Ch06M2a = { -- Défi Darmont, manche 1 « La réputation » : cible calculée (absente) -> objectif Star4
			id = "Ch06M2a",
			chapter = 6,
			secret = false,
			opensAfter = { "Ch06M1" },
			objectives = { "Star4" },
			findPlace = "Ch06.M2a",
		},
		Ch06M2b = { -- Manche 2 « Les clients » : 10 min chiffrées (absent) -> skieurs accueillis depuis l'ouverture
			id = "Ch06M2b",
			chapter = 6,
			secret = false,
			opensAfter = { "Ch06M2a" },
			gainSkiers = Tuning.ClientsRound,
			findPlace = "Ch06.M2b",
		},
		Ch06M2c = { -- Manche 3 « La fête » : Fête + cible de clients (absente) -> une Fête en cours
			id = "Ch06M2c",
			chapter = 6,
			secret = false,
			opensAfter = { "Ch06M2b" },
			facts = { at("Party", 1) },
			findPlace = "Ch06.M2c",
		},
		Ch06M3 = { -- La montre : parler à Victor + scène « TheWatch » -> scène (attente)
			id = "Ch06M3",
			chapter = 6,
			secret = false,
			opensAfter = { "Ch06M2c" },
			waitSeconds = Tuning.SceneSeconds,
			findPlace = "Ch06.M3",
		},
		Ch06MS = { -- Les lumières d'en face : point haut de nuit 10 s (position absente) -> être là une nuit
			id = "Ch06MS",
			chapter = 6,
			secret = true,
			opensAfter = { "Ch06M1" },
			facts = { at("Night", 1) },
			findPlace = "Ch06.MS",
		},
		-- ===== Chapitre 7 « La nouvelle vallée » (V1 : nuit, Q-A) =====
		Ch07M1 = { -- La dameuse de nuit : Marmotte et Lina (absents) -> de nuit, scène (attente)
			id = "Ch07M1",
			chapter = 7,
			secret = false,
			opensAfter = {},
			facts = { at("Night", 1) },
			waitSeconds = Tuning.NightSceneSeconds,
			findPlace = "Ch07.M1",
		},
		Ch07M2 = { -- Le marché de Lina : de nuit, toutes les pistes au-dessus du seuil (damage existant)
			id = "Ch07M2",
			chapter = 7,
			secret = false,
			opensAfter = { "Ch07M1" },
			facts = { at("Night", 1), at("MinSnow", Tuning.SmoothSnow) },
			findPlace = "Ch07.M2",
		},
		Ch07M3 = { -- La grande nuit : de nuit, une Fête, des clients (cible provisoire) ; cinématique n° 6 à venir
			id = "Ch07M3",
			chapter = 7,
			secret = false,
			opensAfter = { "Ch07M2" },
			-- 2026-12-08 (test du créateur, bloqué) : le compte de skieurs repartait de zéro à chaque reconnexion et
			-- n'était affiché nulle part ; il est retiré : de nuit, une Fête suffit (GrandNightSkiers gardé pour plus tard).
			facts = { at("Night", 1), at("Party", 1) },
			-- U0-B (P8, QA 2026-12-09) : une Fête déjà en cours quand la 7.2 réussit validait la 7.3 dans la même
			-- évaluation (scène « Avant » sautée). Elle doit maintenant être ouverte depuis 30 s (comme la 7.1).
			waitSeconds = Tuning.NightSceneSeconds,
			findPlace = "Ch07.M3",
		},
		Ch07MS = { -- Le garage de Marmotte : vieux garage dans la forêt (absent) -> garage de la dameuse acheté
			id = "Ch07MS",
			chapter = 7,
			secret = true,
			opensAfter = { "Ch07M1" },
			facts = { at("Garage", 1) },
			findPlace = "Ch07.MS",
		},
		Ch07MA = { -- Les leçons de Lina : de nuit, une piste presque parfaite
			id = "Ch07MA",
			chapter = 7,
			secret = false,
			optional = true,
			opensAfter = { "Ch07M3" },
			facts = { at("Night", 1), at("MaxSnow", Tuning.PerfectSnow) },
			findPlace = "Ch07.MA",
		},
	},
	-- 1 à 4 : chapitre 1 ; 5 à 16 : CHAPITRES_02_07_RESUME §3 (plaque « 7 », sifflet, carte postale, moufles, plan sur
	-- la nappe, ticket « Ski de nuit », médaille, bonnet de moniteur, boîte à musique, porte-clés, lunettes, tasse).
	Souvenirs = {
		"PassNo1",
		"ChippedMug",
		"BrassCompass",
		"StationBadge",
		"EnamelPlate7",
		"PatrolWhistle",
		"OldPostcard",
		"RedMittens",
		"TablePlan",
		"NightTicket",
		"FirstRaceMedal",
		"InstructorBeanie",
		"MusicBox",
		"StationKeys",
		"YellowGoggles",
		"PatrolMug",
	},
} :: StoryConfigTable)

do
	local factIds: { [string]: boolean } = {}
	for _, id in StoryTypes.FactIds do
		factIds[id] = true
	end
	local function checkConditions(where: string, conditions: { Condition }?)
		for _, condition in conditions or {} do
			assert(factIds[condition.fact] == true, `[Config.Story] {where} : grandeur {condition.fact} inconnue`)
			assert(
				condition.atLeast == condition.atLeast and condition.atLeast >= 0,
				`[Config.Story] {where} : seuil invalide`
			)
		end
	end
	for index, chapter in Story.Chapters do
		assert(chapter.number == index, "[Config.Story] Chapters dans l'ordre, numérotés 1..n")
		assert(
			index == 1 or chapter.opensOnPad ~= nil or chapter.opensWhen ~= nil,
			`[Config.Story] chapitre {index} : ouverture requise`
		)
		checkConditions(`chapitre {index}`, chapter.opensWhen)
		checkConditions(`chapitre {index}`, chapter.orWhen)
		local last = chapter.afterMission
		if last ~= nil then
			local spec = Story.Missions[last]
			assert(
				spec ~= nil and spec.chapter == index - 1 and not spec.secret and not spec.optional,
				`[Config.Story] chapitre {index} : afterMission doit être une mission principale du chapitre précédent`
			)
		end
	end
	assert(#Story.Chapters == Story.CurrentChapter, "[Config.Story] CurrentChapter = dernier de Chapters")
	local count = 0
	for _ in Story.Missions do
		count += 1
	end
	assert(count == #Story.Order, "[Config.Story] Order et Missions diffèrent")
	for index, id in Story.Order do
		local spec = Story.Missions[id]
		assert(spec ~= nil and spec.id == id, `[Config.Story] mission {id} absente ou mal nommée`)
		assert(string.match(id, "^Ch%d%dM%w+$") ~= nil, `[Config.Story] {id} : format ChNNM… (Strings.StoryMission)`)
		assert(
			spec.chapter >= 1
				and spec.chapter <= Story.CurrentChapter
				and tonumber(string.sub(id, 3, 4)) == spec.chapter,
			`[Config.Story] {id} : chapitre incohérent`
		)
		for _, before in spec.opensAfter do
			local position = table.find(Story.Order, before)
			assert(position ~= nil and position < index, `[Config.Story] {id} : prérequis {before} mal ordonné`)
		end
		for _, vestige in spec.clearVestiges or {} do
			local vestigeSpec = Heritage.Specs[vestige]
			assert(
				vestigeSpec ~= nil and vestigeSpec.clearable and vestigeSpec.mission == id,
				`[Config.Story] {id} : vestige {vestige} inconnu, non dégageable ou d'une autre mission`
			)
		end
		checkConditions(id, spec.facts)
		checkConditions(id, spec.orOpensWhen)
		local function positive(value: number?): boolean
			return value == nil or (value > 0 and math.floor(value) == value)
		end
		assert(positive(spec.waitSeconds) and positive(spec.gainSkiers), `[Config.Story] {id} : valeur invalide`)
		local stateConditions = (if spec.objectives then 1 else 0)
			+ (if spec.clearVestiges then 1 else 0)
			+ (if spec.facts then 1 else 0)
			+ (if spec.waitSeconds then 1 else 0)
			+ (if spec.gainSkiers then 1 else 0)
		if spec.ack ~= nil then
			assert(stateConditions == 0, `[Config.Story] {id} : un accusé est la seule condition de réussite`)
		else
			assert(stateConditions >= 1, `[Config.Story] {id} : au moins une condition de réussite`)
		end
	end
end

return Story
