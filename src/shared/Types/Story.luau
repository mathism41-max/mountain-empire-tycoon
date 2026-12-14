--!strict
-- Story (types) : contrats de l'histoire « L'héritage de la montagne » côté serveur (missions, trouvailles d'Émile, sauvegarde, messages au client). Propriétaire : lead-luau-developer.
-- Module PUR. Missions : Config/Story. Valeurs des trouvailles : Config/Economy.StoryFinds. Règles : Utilities/StoryRules.
-- Serveur : StoryService (aucune interface : boîte de dialogue, journal et bannière sont à l'ui-ux).
-- Références : D13 (DEC-028), DEC-031 point 2, DEC-032, GDD v1.4 §11.3 et §11.4, docs/narrative/CHAPITRE_01_HERITAGE.md.

-- Identifiants SAUVEGARDÉS (story.done, story.finds) : ne jamais renommer. Format « ChNN » + « M » + suffixe (lu par
-- Strings.StoryMission côté ui-ux) : M1..M3 principales, MS secrète, MA / MB secondaires, M2a..M2c manches (ch. 6).
-- Chapitre 1 : 1.1, 1.2, 1.3, 1.S. Chapitres 2 à 7 (docs/design/STORY_CH2_7_INTEGRATION.md).
export type MissionId =
	"Ch01M1"
	| "Ch01M2"
	| "Ch01M3"
	| "Ch01MS"
	| "Ch02M1"
	| "Ch02M2"
	| "Ch02M3"
	| "Ch02MS"
	| "Ch03M1"
	| "Ch03M2"
	| "Ch03MS"
	| "Ch03MA"
	| "Ch04M1"
	| "Ch04M2"
	| "Ch04M3"
	| "Ch04MA"
	| "Ch04MB"
	| "Ch05M1"
	| "Ch05M2"
	| "Ch05M3"
	| "Ch05MA"
	| "Ch05MS"
	| "Ch06M1"
	| "Ch06M2a"
	| "Ch06M2b"
	| "Ch06M2c"
	| "Ch06M3"
	| "Ch06MS"
	| "Ch07M1"
	| "Ch07M2"
	| "Ch07M3"
	| "Ch07MS"
	| "Ch07MA"

-- Grandeurs de jeu lues par le SERVEUR dans le profil (Utilities/StoryFacts.Of), conditions des chapitres 2 à 7.
-- Jamais envoyées par le client. Booléens = 0 / 1.
--   ChairSections : sections réparées du télésiège d'Émile (0..3)     GuideBest : meilleur niveau du Guide (0..5)
--   SummitFound   : site du sommet découvert (pierre d'Émile)          Treehouse / Hotel : cabane / hôtel achevés
--   CabinToday    : chocolat d'Émile pris aujourd'hui (entrée dans la cabane finie, jour UTC)
--   Benches       : bancs posés                                         Lights : décors de la famille « Lighting »
--   Slopes        : pistes tracées                                      Night : il fait nuit (cycle commun)
--   Party         : une Fête est en cours                               Skiers : skieurs accueillis à vie
--   MinSnow / MaxSnow : qualité moyenne de neige (0..100) de la pire / meilleure piste (0 sans piste)
--   Garage        : garage de la dameuse acheté (bouton « Garage »)
--   ChairBuilt    : télésiège d'Émile posé sur sa ligne EmileChair (0 / 1 ; mission 2.1, étape 1, Utilities/ChairLine)
export type FactId =
	"ChairSections"
	| "GuideBest"
	| "SummitFound"
	| "Treehouse"
	| "Hotel"
	| "CabinToday"
	| "Benches"
	| "Lights"
	| "Slopes"
	| "Night"
	| "Party"
	| "Skiers"
	| "MinSnow"
	| "MaxSnow"
	| "Garage"
	| "ChairBuilt"
export type Facts = { [string]: number }

-- Condition sur une grandeur : facts[fact] >= atLeast.
export type Condition = { fact: FactId, atLeast: number }

-- Instant où une mission a été vue « en cours » dans CETTE session (mémoire du serveur, jamais sauvegardé).
-- skiers = facts.Skiers à cet instant. Ce qui survit aux reconnexions est sauvegardé à part : U0-A, point de départ du
-- compte `gainSkiers` (StoryData.gains) ; U0-B, secondes déjà attendues des `waitSeconds` (StoryData.waits).
export type OpenSnapshot = { at: number, skiers: number }

-- Locked : prérequis non remplis ; Open : en cours (affichable) ; Done : réussie (trouvaille tirée, ou rattrapée en
-- silence au chargement d'un profil d'avant l'histoire : aucune trouvaille).
export type MissionState = "Locked" | "Open" | "Done"

-- Trouvaille d'une mission (GDD v1.4 §11.3) : `cents` > 0 = argent crédité ; 0 = souvenir. `souvenir` = rang du
-- souvenir donné (1 = premier de Config/Story.Souvenirs ; 0 = aucun, trouvaille d'argent). `at` = os.time().
export type FindRecord = { cents: number, souvenir: number, at: number }

-- Forme en mémoire (champ de StoryService).
export type StoryData = {
	done: { [string]: number }, -- mission -> os.time() de réussite (présence = réussie)
	finds: { [string]: FindRecord }, -- mission -> trouvaille tirée (absente : mission rattrapée en silence)
	pity: number, -- missions de suite terminées SANS argent (anti-malchance)
	souvenirs: number, -- souvenirs déjà donnés (le prochain est le rang souvenirs + 1)
	-- U0-A (2026-12-09) : missions « accueille N skieurs » (`gainSkiers`) EN COURS -> stats.skiersWelcomed au moment où
	-- elles ont été vues ouvertes pour la première fois. Sauvegardé : le compte ne repart plus de zéro à la reconnexion.
	-- Retiré dès que la mission est réussie (StoryRules.SyncGains).
	gains: { [string]: number },
	-- U0-B (2026-12-09) : missions à attente (`waitSeconds`) EN COURS -> secondes déjà attendues (0..waitSeconds), +1 par
	-- seconde de jeu tant qu'elles sont ouvertes (StoryRules.TickWaits). Sauvegardé avec l'autosauvegarde (comme
	-- stats.openSeconds) : l'attente reprend où elle en était après une reconnexion. Retiré dès la réussite.
	waits: { [string]: number },
	-- Test PS5 du 14/12 (créateur) : missions à Fête (fait « Party ») EN COURS -> os.time() de la Fête offerte au joueur
	-- qui n'en avait aucune (StoryRules.PartyGrantDue) : une seule par mission, même après une reconnexion. Retiré dès
	-- la réussite. Facultatif (profils et tests d'avant).
	parties: { [string]: number }?,
}

-- Forme sur disque (compacte) : d = done, f = { [mission] = { cents, souvenir, at } }, p = pity, n = souvenirs,
-- g = gains (U0-A), w = waits (U0-B) : absents quand vides (champs facultatifs, aucun changement de version du schéma).
export type EncodedStory = {
	d: { [string]: number },
	f: { [string]: { number } },
	p: number,
	n: number,
	g: { [string]: number }?,
	w: { [string]: number }?,
	pa: { [string]: number }?, -- test PS5 du 14/12 : Fêtes offertes par les missions en cours (StoryData.parties)
}

-- Résultat du tirage (StoryRules.DrawFind). capped : raison pour laquelle le montant a été réduit ou annulé
-- ("roll" : tirage sans argent ; "early" : plafond des 25 premières minutes ; "share" : plafond D11 ; "min" : sous 1 €).
export type FindDraw = {
	money: boolean,
	cents: number,
	pityAfter: number,
	capped: string?,
}

-- Message serveur -> client (Remote StoryEvent), pour la bannière et le journal de l'ui-ux. Aucune autorité.
--   MissionOpened    : la mission devient « en cours » (l'interface attend un moment calme pour en parler)
--   MissionCompleted : réussie en jeu ; `find` = trouvaille ("Money" + cents, ou "Souvenir" + rang)
--   ChapterOpened    : un chapitre s'ouvre (`chapter`, `mission` = "") : bannière « Chapitre 2 : Les premiers clients »
export type StoryEventKind = "MissionOpened" | "MissionCompleted" | "ChapterOpened"
export type StoryEvent = {
	kind: StoryEventKind,
	mission: string,
	chapter: number,
	find: { kind: "Money" | "Souvenir", cents: number?, souvenir: number? }?,
}

local MISSION_STATES: { [string]: boolean } = table.freeze({ Locked = true, Open = true, Done = true })

local FACT_IDS: { string } = table.freeze({
	"ChairSections",
	"GuideBest",
	"SummitFound",
	"Treehouse",
	"Hotel",
	"CabinToday",
	"Benches",
	"Lights",
	"Slopes",
	"Night",
	"Party",
	"Skiers",
	"MinSnow",
	"MaxSnow",
	"Garage",
	"ChairBuilt", -- point 6.8 (2026-12-09) : ajouté à la fin
})

return table.freeze({
	MissionStates = MISSION_STATES,
	FactIds = FACT_IDS,
})
