--!strict
-- ChestArena (types) : contrat de l'ouverture des coffres dans l'arène 3D « grotte de glace » (DEC-133) : demande de l'interface, options d'accessibilité, phases, plan de la roue, issue. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Écrit AVANT le contrôleur (client/Controllers/ChestArenaController) et avant
-- le branchement de l'ui-ux (UI/ChestOpening). Valeurs : Config/ChestArena ; règles : Utilities/ChestArenaRules.
--
-- Règles non négociables :
-- - Le TIRAGE est fait par le serveur (Services/ChestService) AVANT l'arène ; l'arène ne fait que la mise en scène du
--   résultat déjà reçu (Remote ChestResult). Les objets « leurres » du cercle sont choisis par le client pour le
--   spectacle seulement (chances affichées du coffre, sans biais « presque gagné ») : ils ne sont jamais gagnés.
-- - Tout est passable (DEC-122) ; « Réduire les mouvements » : fondus, durées courtes, caméra qui coupe ; « Réduire
--   les flashs » : aucune montée brusque de lumière (rayons et éclair adoucis).
-- - L'arène n'envoie AUCUNE intention au serveur.

local Chest = require(script.Parent.Chest)

export type CosmeticRarity = Chest.CosmeticRarity

-- Look de la grotte : glace (par défaut) ou obsidienne brillante (coffre Limited, DEC-133 point 6).
export type ArenaLook = "Ice" | "Obsidian"

-- Un objet montré sur un petit socle. `id` : identifiant du catalogue (Config/Catalog) ; `name` : nom déjà écrit par
-- l'appelant (UI/Strings.ItemName) ; `image` : rbxassetid d'une image de l'objet ; `icon` : clé de UI/Icons.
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
	kind: string?, -- Types/Chest.ChestKind : chances affichées (leurres) et coffre posé si ChestLookFrom = "Kind"
	ice: CosmeticRarity?, -- coffre de glace du cadeau du jour (plancher "Epic" | "Legendary") : chances de glace
	chestRarity: CosmeticRarity?, -- coffre à poser (Common..Divine, Limited) ; absent : Config.ChestLookFrom
	look: ArenaLook?, -- absent : "Obsidian" pour un coffre ou un objet Limited, sinon "Ice"
	decoys: { ArenaItem }?, -- leurres fournis par l'appelant ; absent : choisis dans Config/Catalog d'après les chances
	seed: number?, -- graine des leurres et de l'ordre du cercle (tests, rejouer la même scène)
	specialSeconds: number?, -- animation spéciale d'un objet spécial, logée après les rayons (bornée par la Config)
}

-- Options d'accessibilité et de rythme. Absentes : lues dans les Paramètres (SettingsController) et Roblox.
export type ArenaOptions = {
	reducedMotion: boolean?, -- « Réduire les mouvements » (ou GuiService.ReducedMotionEnabled)
	reduceFlashes: boolean?, -- « Réduire les flashs » (DEC-122)
	visualEffects: number?, -- Settings.Enums.VisualEffects : 0 Full, 1 Reduced, 2 Off (particules)
	fast: boolean?, -- « Ouverture rapide » ou lot de plusieurs coffres : 3 s au plus (DEC-122)
	short: boolean?, -- « Cinématiques courtes » : durées × Config.ShortFactor
	manualOpen: boolean?, -- le coffre attend OpenNow() (bouton « Ouvrir » de l'interface) ; délai max Config
	holdAtReveal: boolean?, -- défaut true : la scène reste sur la révélation jusqu'à Close() (boutons de l'interface)
	transition: boolean?, -- défaut true : l'arène dessine son écran noir et sa ligne de lumière
	lowQuality: boolean?, -- mode performance : lumières d'ambiance coupées, particules réduites
	revealSound: boolean?, -- défaut true ; false si l'interface joue déjà le son de révélation (UI/RarityReveal)
}

-- Phases dans l'ordre. "Idle" peut s'allonger (manualOpen). "Special" n'existe que si specialSeconds > 0.
export type ArenaPhase =
	"Enter"
	| "Land"
	| "Idle"
	| "Open"
	| "Rise"
	| "Spin"
	| "Zoom"
	| "Burst"
	| "Special"
	| "Reveal"
	| "Exit"

-- Durées d'une rareté (secondes, version complète). land et open = durées des mouvements (Config/ChestArenaMotion).
export type RarityTiming = {
	enter: number, -- fondu d'entrée (après l'écran noir)
	idle: number, -- respiration et secousses avant l'ouverture
	rise: number, -- les objets montent sur leurs socles
	spin: number, -- la roue tourne, ralentit, s'arrête
	turns: number, -- tours complets de la roue (entiers)
	zoom: number, -- la caméra s'approche de l'objet gagné
	burst: number, -- explosion de rayons
	revealHold: number, -- révélation tenue avant la fermeture automatique (holdAtReveal = false)
	burstParticles: number, -- particules émises à l'explosion (budget, avant réduction)
	rays: number, -- rayons de l'explosion (Parts réutilisées, au plus Config.MaxRays)
}

export type PhaseSpan = { phase: ArenaPhase, start: number, duration: number }

-- Déroulé calculé (Utilities/ChestArenaRules.Timeline). `clipSpeed` : vitesse des mouvements du coffre (> 1 en
-- ouverture rapide). `revealAt` : début de "Reveal". `total` : fin de la révélation automatique.
export type Timeline = {
	rarity: CosmeticRarity,
	phases: { PhaseSpan },
	revealAt: number,
	total: number,
	clipSpeed: number,
	turns: number,
	reduced: boolean,
	fast: boolean,
}

-- Une place du cercle (Utilities/ChestArenaRules.Layout).
export type SlotEntry = { item: ArenaItem, winner: boolean }

-- Roue : rotation totale (radians, autour de l'axe vertical) qui amène winIndex devant la caméra.
export type WheelPlan = {
	count: number,
	winIndex: number, -- 1..count
	startAngle: number,
	totalAngle: number, -- angle final - angle de départ (signe = sens)
}

-- Repère son ou particules (signal Cue du contrôleur ; le contrôleur joue lui-même le son par défaut).
export type ArenaCue = {
	name: string, -- "Impact", "Rattle", "LidBurst", "LightOn", "Rise", "Tick", "Stop", "Zoom", "Burst", "Reveal", ...
	rarity: CosmeticRarity,
}

-- Issue d'une ouverture (signal Finished, et valeur rendue par Wait()).
export type ArenaOutcome = {
	revealed: boolean, -- la révélation a été atteinte (même passée)
	skipped: boolean,
	error: string?, -- erreur rattrapée : caméra et contrôles rendus quand même
}

return {}
