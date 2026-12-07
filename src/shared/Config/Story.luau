--!strict
-- Story (Config) : missions de l'histoire (chapitre 1 : 1.1, 1.2, 1.3, secrète 1.S), conditions lues par le serveur, souvenirs d'Émile. Propriétaire : lead-luau-developer (structure) ; contenu : narrative-designer (docs/narrative/CHAPITRE_01_HERITAGE.md) ; valeurs : game-economy-designer (Config/Economy.Story, StoryFinds).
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
-- Chaque mission réussie EN JEU tire une trouvaille d'Émile (GDD §11.3) ; une mission rattrapée au chargement d'un
-- profil d'avant l'histoire est cochée en silence (aucune trouvaille, DEC-030 : rien de rétroactif).
-- Chapitre 2 « Les premiers clients » (DEC-052, DEC-053 ; CINEMATIQUE_OUVERTURE_V2 v2.2 §4.1) : ouvert à la fin du
-- carnet d'Émile (bouton « Notebook » acheté), pendant que l'épilogue 1.3 du chapitre 1 est encore à venir (≈ 1 à
-- 2 min de chevauchement : le journal montre le chapitre 2 comme chapitre en cours). Ses missions sont à écrire (porte
-- G2) : aucune mission du chapitre 2 ici. Textes : Strings.Story.Ch02.Opened, Strings.Story.Ch01.EndCh2Started.
-- Aucun dialogue ni texte ici : clés de textes proposées à l'ui-ux (src/client/UI/Strings).

local Economy = require(script.Parent.Economy)
local EconomyTypes = require(script.Parent.Parent.Types.Economy)
local Heritage = require(script.Parent.Heritage)
local StoryTypes = require(script.Parent.Parent.Types.Story)

type MissionId = StoryTypes.MissionId
type ObjectiveId = EconomyTypes.ObjectiveId

-- Ouverture de repli : `requires` réussies, `afterObjective` réussi depuis au moins `seconds` (horloge os.time()) et
-- `unlessObjective` pas encore réussi.
export type Fallback = {
	requires: { MissionId },
	afterObjective: ObjectiveId,
	unlessObjective: ObjectiveId,
	seconds: number,
}

export type MissionSpec = {
	id: MissionId,
	chapter: number,
	secret: boolean, -- mission secrète (facultative)
	opensAfter: { MissionId }, -- toutes réussies -> ouverte (liste vide : ouverte dès le chargement)
	fallback: Fallback?,
	objectives: { ObjectiveId }?, -- réussite : tous ces objectifs réussis
	clearVestiges: { string }?, -- réussite : tous ces vestiges dégagés (Config/Heritage)
	ack: string?, -- réussite : signal du client (identifiant de Config/Cinematics.SeenIds) reçu PENDANT qu'elle est ouverte
	findPlace: string, -- lieu de l'enveloppe (clé de texte Story.Find.Place.<findPlace>, ui-ux)
}

-- Ouverture d'un chapitre : `opensOnPad` = bouton au sol (EconomyProgression.Pads) dont l'achat ouvre le chapitre ;
-- nil = ouvert dès le départ (chapitre 1).
export type ChapterSpec = { number: number, opensOnPad: string? }

export type StoryConfigTable = {
	CurrentChapter: number, -- dernier chapitre disponible dans cette version
	Chapters: { ChapterSpec }, -- dans l'ordre ; chapitre en cours = le dernier ouvert (StoryRules.ChapterOf)
	Order: { MissionId }, -- ordre d'évaluation et d'affichage
	Missions: { [string]: MissionSpec },
	-- Souvenirs d'Émile, dans l'ordre (chapitre 1, §4.4) : la n-ième trouvaille sans argent donne le n-ième souvenir.
	-- Identifiants SAUVEGARDÉS par leur rang : ne jamais réordonner, seulement ajouter à la fin.
	Souvenirs: { string },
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

local Story: StoryConfigTable = deepFreeze({
	CurrentChapter = 2,
	Chapters = {
		{ number = 1 },
		{ number = 2, opensOnPad = "Notebook" }, -- fin du carnet d'Émile (DEC-052, DEC-053)
	},
	Order = { "Ch01M1", "Ch01M2", "Ch01M3", "Ch01MS" },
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
	},
	Souvenirs = { "PassNo1", "ChippedMug", "BrassCompass", "StationBadge" },
} :: StoryConfigTable)

do
	for index, chapter in Story.Chapters do
		assert(chapter.number == index, "[Config.Story] Chapters dans l'ordre, numérotés 1..n")
		assert(index == 1 or chapter.opensOnPad ~= nil, `[Config.Story] chapitre {index} : bouton d'ouverture requis`)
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
		local conditions = (if spec.objectives then 1 else 0)
			+ (if spec.clearVestiges then 1 else 0)
			+ (if spec.ack then 1 else 0)
		assert(conditions == 1, `[Config.Story] {id} : exactement une condition de réussite`)
	end
end

return Story
