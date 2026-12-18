--!strict
-- ChestArena (types) : contrat de l'ouverture des coffres dans l'arène 3D « grotte de glace » (DEC-133 ; mise en scène DEC-188 et DEC-189 : chute, tension, « la montée » des couleurs, compteur « 1 sur X », fausse fin, sommet au-dessus des nuages et choix d'une porte, faux bug des coffres gratuits) : demande de l'interface, options d'accessibilité, phases, déroulé, issue. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Valeurs : Config/ChestArena ; règles : Utilities/ChestArenaRules ; pilote :
-- client/Controllers/ChestArenaController. Storyboard accepté : docs/design/STORYBOARD_COFFRES_brouillon_2026-12-15.md ;
-- croquis : docs/design/croquis-coffres-2026-12-16.png.
--
-- Règles non négociables :
-- - Le TIRAGE est fait par le serveur (Services/ChestService) AVANT l'arène ; l'arène ne fait que la mise en scène du
--   résultat déjà reçu (Remote ChestResult). La montée ne dépasse jamais la rareté gagnée ; le choix d'une porte ne change
--   jamais l'objet.
-- - Même début pour toutes les raretés : chute, tension, tremblements ; rien ne trahit la rareté avant le 1er palier.
-- - « Passer » partout dès Config.Skip.availableAt, SAUF pendant le faux bug ; « Réduire les mouvements » : ni secousse
--   ni à-coup de caméra ; « Réduire les flashs » : fondus lents, jamais de blanc.
-- - L'arène n'envoie AUCUNE intention au serveur.

local Chest = require(script.Parent.Chest)

export type CosmeticRarity = Chest.CosmeticRarity

-- Look de la grotte : glace (par défaut) ou obsidienne (coffre Limited posé au départ).
export type ArenaLook = "Ice" | "Obsidian"

-- Objet montré. `id` : identifiant du catalogue (Config/Catalog) ; `name` : nom déjà écrit par l'appelant ; `image` :
-- rbxassetid d'une image ; `icon` : clé de UI/Icons.
export type ArenaItem = {
	id: string?,
	rarity: CosmeticRarity,
	name: string?,
	image: string?,
	icon: string?,
	category: string?,
}

-- Demande de l'interface (UI/ChestOpening) pour UN coffre.
export type ArenaRequest = {
	winner: ArenaItem, -- objet gagné, tiré par le serveur (OpenResult)
	kind: string?, -- Types/Chest.ChestKind : chances affichées (compteur « 1 sur X ») et coffre posé
	ice: CosmeticRarity?, -- coffre de glace du cadeau du jour (plancher "Epic" | "Legendary") : chances de glace
	chestRarity: CosmeticRarity?, -- peau du coffre posé ; absent : Config.KindChest[kind]
	look: ArenaLook?, -- look de départ ; absent : "Obsidian" pour une peau Limited, sinon "Ice"
	seed: number?, -- graine (porte qui s'ouvre seule, faux bug) : rejouer la même scène
	-- DEC-189 : palier de la vallée du joueur (chances du coffre unique, ChestRules.TierOdds). Absent : palier 0.
	tier: number?,
	-- Vraie chance de l'objet, « 1 sur N », quand l'appelant l'a (résultat du serveur). Absent : calculée par
	-- ChestArenaRules.ItemOneIn depuis les chances affichées du coffre (genre, glace, palier).
	oneIn: number?,
	-- Décision du 17/12 (vrais chiffres de l'objet EXACT) : « 1 sur N » d'un objet de chaque rareté à cette ouverture
	-- (serveur, ChestRules.OneInByRarity) pour les paliers et la rareté espérée ; absent : calculé depuis les chances du
	-- coffre. variant : version tirée ("Frost" | "DiamondFrost") -> dernier palier du compteur ; serial : n° du diamant.
	oneInBy: { [string]: number }?,
	variant: string?,
	serial: number?,
	-- Coffre GRATUIT gagné en jeu, marqué par le SERVEUR. Seul cas où le faux bug peut jouer (DEC-188 point 2). Le
	-- résultat du serveur ne porte pas encore cette information (2026-12-16) : faux bug coupé (Config.FakeBug.enabled).
	free: boolean?,
	specialSeconds: number?, -- ignoré (gardé pour les anciens appelants)
}

-- Options d'accessibilité et de rythme. Absentes : lues dans les Paramètres (SettingsController) et Roblox.
export type ArenaOptions = {
	reducedMotion: boolean?, -- « Réduire les mouvements » (ou GuiService.ReducedMotionEnabled)
	reduceFlashes: boolean?, -- « Réduire les flashs » (DEC-122)
	visualEffects: number?, -- Settings.Enums.VisualEffects : 0 Full, 1 Reduced, 2 Off (particules)
	fast: boolean?, -- « Ouverture rapide » : version enchaînée (Config.Chain)
	short: boolean?, -- « Cinématiques courtes » (D12) : version enchaînée
	cinematicsOff: boolean?, -- « Cinématiques désactivées » (D12) : comme « Passer » dès le départ
	manualOpen: boolean?, -- ignoré (le coffre s'ouvre seul)
	holdAtReveal: boolean?, -- défaut true : la scène reste sur la révélation (dernier coffre) jusqu'à Close()
	transition: boolean?, -- défaut true : l'arène dessine son écran noir et sa ligne de glace
	lowQuality: boolean?, -- mode performance : lumières d'ambiance coupées, particules réduites
	revealSound: boolean?, -- défaut true ; false si l'interface joue déjà le son de révélation
	story: boolean?, -- Studio seulement (MET_DebugArena « :story ») : scénarios Mythique et Divin, même drapeau éteint
	forceBug: boolean?, -- Studio seulement (MET_DebugArena « :bug ») : force le faux bug, même coffre payant
}

-- Séquence modèle (DEC-188 point 2) : A courte (Commun, Rare, Épique), B « la montée » avec fausse fin (Légendaire,
-- Mythique), C changement de monde : la grotte se brise, sommet au-dessus des nuages, choix d'une porte (Divin, Limited).
export type Sequence = "A" | "B" | "C"

-- Phases dans l'ordre (signal PhaseChanged). "Swap" remplace "Enter" pour les coffres suivants d'un lot.
export type ArenaPhase =
	"Enter" -- l'image se resserre, ligne de glace
	| "Swap" -- lot : l'ancien coffre s'envole, le suivant tombe
	| "Land" -- le coffre tombe sur son socle de glace
	| "Tension" -- tremblements de plus en plus forts, fissures qui s'allument
	| "Climb" -- la montée : les murs prennent la couleur de chaque palier, le compteur grimpe
	| "FalseEnd" -- fausse fin : tout s'éteint et se fige ~1 s (B et C)
	| "Surge" -- ça repart d'un cran : le dernier palier, puis la lumière monte
	| "Shatter" -- C : la grotte se brise
	| "Summit" -- C : sommet au-dessus des nuages
	| "Doors" -- C : choix d'une porte
	| "Open" -- le couvercle (ou la porte) s'ouvre, éclats et étincelles de la couleur
	| "Rise" -- l'objet monte, seul, devant la caméra
	| "Glitch" -- faux bug : image figée, son coupé
	| "Blackout" -- faux bug : écran noir
	| "Reveal" -- objet montré (nom, rareté, « 1 sur X »)
	| "Exit"

export type PhaseSpan = { phase: ArenaPhase, start: number, duration: number }

-- Un palier de la montée : la grotte prend la couleur de `rarity` à `start` ; `hold` = souffle retenu juste avant
-- (lumières qui baissent, 0 si aucun). Jamais de palier au-dessus de la rareté gagnée.
-- `secret` : séquence C, dernier palier caché jusqu'à l'ouverture de la porte (ChestArenaRules.ShownRarity).
export type Palier = { rarity: CosmeticRarity, start: number, hold: number, secret: boolean? }

-- Instants du début (communs à toutes les raretés pour un même mode) et du coffre. Secondes depuis l'appui.
export type TrunkTimes = {
	closeStart: number, -- l'image se resserre (volets noirs)
	closeEnd: number, -- noir complet : l'arène est posée dessous
	lineEnd: number, -- la ligne de glace a traversé l'écran
	openEnd: number, -- l'image de la grotte s'est ouverte
	swap: number, -- lot : l'ancien coffre s'envole de 0 à `swap` (0 = sans objet)
	dropStart: number, -- le coffre tombe (début des durées de DEC-188 point 3)
	impact: number, -- il touche le socle
	rattles: { number }, -- tremblements de la tension (de plus en plus rapprochés)
	squash: number, -- tassement avant l'ouverture
	lid: number, -- le couvercle saute
}

-- Plan du son de l'objet (Config.BurstSounds) : démarre à `startAt`, lu depuis `timePosition`, pour que son impact
-- tombe pile sur l'ouverture ; jamais avant que la rareté soit connue à l'écran.
export type BurstSoundPlan = { key: string, startAt: number, timePosition: number, impact: number }

export type TimelineMode = "Full" | "Chain" | "Skip" | "Bug"

-- Déroulé calculé (Utilities/ChestArenaRules.Timeline / ChainTimeline / SkipTimeline / BugTimeline). Instants en
-- secondes depuis l'appui. Les instants absents d'une séquence valent math.huge.
export type Timeline = {
	rarity: CosmeticRarity,
	mode: TimelineMode,
	sequence: Sequence,
	phases: { PhaseSpan },
	trunk: TrunkTimes,
	paliers: { Palier },
	tensionEnd: number, -- fin de la tension (1er palier)
	climbEnd: number, -- dernier palier atteint (la rareté est connue)
	falseEnd: number, -- fausse fin (B, C) ; math.huge sinon
	falseEndUntil: number, -- reprise d'un cran
	shatterAt: number, -- C : la grotte se brise
	summitAt: number, -- C : sommet au-dessus des nuages
	doorsAt: number, -- C : les portes apparaissent
	doorPick: number, -- C : la porte s'ouvre seule si le joueur n'a pas choisi
	bugAt: number, -- faux bug : l'image se fige
	blackAt: number, -- faux bug : écran noir
	openAt: number, -- le couvercle (ou la porte) s'ouvre : impact du son de l'objet
	riseEnd: number, -- l'objet est à sa place, seul devant la caméra
	revealAt: number, -- objet montré (nom, rareté, « 1 sur X ») : DEC-188 point 3 = dropStart + durée
	total: number,
	sound: BurstSoundPlan,
	fast: boolean, -- version enchaînée (lot, ouverture rapide, cinématiques courtes)
}

-- Compteur « 1 sur X » à l'instant t : valeur affichée, couleur du palier atteint, visible ou non, et `final` vrai
-- quand il montre la vraie chance de l'objet.
-- `climbing` : rareté du palier atteint, nommée pendant la montée (« Épique : 1 sur 129 »), nil quand l'objet sort.
export type CounterState = {
	value: number,
	rarity: CosmeticRarity?,
	visible: boolean,
	final: boolean,
	climbing: string?,
	variant: string?, -- décision du 17/12 : version tirée ("Frost" | "DiamondFrost") écrite devant le chiffre
	progress: number?, -- avancement 0..1 de la montée en cours (hauteur du clic)
}

-- Repère son, particules ou vibration (signal Cue du contrôleur).
export type ArenaCue = {
	name: string, -- "Impact", "Rattle", "Palier", "FalseEnd", "Restart", "Shatter", "Doors", "Open", "Reveal", ...
	rarity: CosmeticRarity,
}

-- Issue d'une ouverture (signal Finished, et valeur rendue par Await()).
export type ArenaOutcome = {
	revealed: boolean, -- la révélation (du dernier coffre) a été atteinte (même passée)
	skipped: boolean,
	error: string?, -- erreur rattrapée : caméra et contrôles rendus quand même
	count: number?, -- coffres montrés (lot)
}

-- Mesures d'un coffre posé (ArenaScene.Chest), dans le repère de son pivot (au sol, au centre, façade vers -Z), APRÈS
-- la mise à l'échelle de sécurité. Calculées une fois par rareté.
export type ChestMetrics = {
	size: Vector3, -- boîte englobante, couvercle fermé (studs)
	reach: number, -- distance horizontale maximale à l'axe du coffre, couvercle compris sur toute son ouverture
	top: number, -- point le plus haut (couvercle compris, toute l'ouverture)
	bottom: number, -- point le plus bas du couvercle (toute l'ouverture)
	back: number, -- point le plus en arrière (+Z) du couvercle (toute l'ouverture)
	scale: number, -- mise à l'échelle de SÉCURITÉ appliquée par l'arène (1 = taille de l'Art)
}

-- Éclat du coffre (ChestArenaRules.AuraPhase) : `posed` 0..1 dès que le coffre touche le socle, `open` 0..1 quand le
-- couvercle saute. Les deux sont à 0 pendant la chute et pendant l'envol d'un lot.
export type AuraPhase = { posed: number, open: number }

return {}
