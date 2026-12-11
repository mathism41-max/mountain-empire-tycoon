--!strict
-- ChestArena (types) : contrat de l'ouverture des coffres dans l'arène 3D « grotte de glace » (DEC-133, DEC-160 : storyboard validé) : demande de l'interface, options d'accessibilité, phases, déroulé (tronc commun, escalier des couleurs, roue, plongée, explosion, séquence spéciale), plan de la roue, plan du son, issue. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Écrit AVANT le contrôleur (client/Controllers/ChestArenaController) et avant
-- le branchement de l'ui-ux (UI/ChestOpening). Valeurs : Config/ChestArena ; règles : Utilities/ChestArenaRules.
-- Storyboard : docs/ui/STORYBOARD_COFFRE.md (validé par le créateur le 2026-12-11, DEC-160 point 5).
--
-- Règles non négociables :
-- - Le TIRAGE est fait par le serveur (Services/ChestService) AVANT l'arène ; l'arène ne fait que la mise en scène du
--   résultat déjà reçu (Remote ChestResult). Les objets « leurres » du cercle sont choisis par le client pour le
--   spectacle seulement (chances affichées du coffre, sans biais « presque gagné ») : ils ne sont jamais gagnés.
-- - Même début pour toutes les raretés (DEC-160 point 2) : rien ne trahit la rareté avant l'escalier des couleurs.
-- - Tout est passable (DEC-122 ; « Passer » = Rond, DEC-160 point 5), dès Config.Skip.availableAt (1,5 s) ;
--   « Réduire les mouvements » : fondus (aucune coupe sèche) ; « Réduire les flashs » : aucune montée brusque de
--   lumière, jamais de blanc. Au plus UN flash blanc doux par ouverture (explosion, dès Légendaire).
-- - L'arène n'envoie AUCUNE intention au serveur.

local Chest = require(script.Parent.Chest)

export type CosmeticRarity = Chest.CosmeticRarity

-- Look de la grotte : glace (par défaut) ou obsidienne brillante (coffre Limited dès le début, ou objet Limited à la
-- 7e marche de l'escalier, DEC-133 point 6).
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
	kind: string?, -- Types/Chest.ChestKind : chances affichées (leurres) et coffre posé (ChestLookFrom = "Kind")
	ice: CosmeticRarity?, -- coffre de glace du cadeau du jour (plancher "Epic" | "Legendary") : chances de glace
	-- Coffre à poser (Common..Divine, Limited) = PEAU du coffre acheté (DEC-160 point 6), gardée pendant toute
	-- l'ouverture ; absent : Config.ChestLookFrom (genre acheté, plancher du coffre de glace, sinon KindChestDefault).
	chestRarity: CosmeticRarity?,
	look: ArenaLook?, -- look de DÉPART ; absent : "Obsidian" pour un coffre Limited, sinon "Ice"
	decoys: { ArenaItem }?, -- leurres fournis par l'appelant ; absent : choisis dans Config/Catalog d'après les chances
	seed: number?, -- graine des leurres et de l'ordre du cercle (tests, rejouer la même scène)
	specialSeconds: number?, -- ignoré depuis DEC-160 : la séquence spéciale a une durée fixe par rareté (Config.Story)
}

-- Options d'accessibilité et de rythme. Absentes : lues dans les Paramètres (SettingsController) et Roblox.
export type ArenaOptions = {
	reducedMotion: boolean?, -- « Réduire les mouvements » (ou GuiService.ReducedMotionEnabled)
	reduceFlashes: boolean?, -- « Réduire les flashs » (DEC-122)
	visualEffects: number?, -- Settings.Enums.VisualEffects : 0 Full, 1 Reduced, 2 Off (particules)
	fast: boolean?, -- « Ouverture rapide » : version enchaînée de 3 s (DEC-122, storyboard §5)
	short: boolean?, -- « Cinématiques courtes » (D12) : version enchaînée, séquence spéciale raccourcie
	cinematicsOff: boolean?, -- « Cinématiques désactivées » (D12) : comme « Passer » dès le départ
	manualOpen: boolean?, -- ignoré depuis DEC-160 (le coffre s'ouvre seul au même instant pour tous)
	holdAtReveal: boolean?, -- défaut true : la scène reste sur la révélation (dernier coffre) jusqu'à Close()
	transition: boolean?, -- défaut true : l'arène dessine son écran noir et sa ligne de glace
	lowQuality: boolean?, -- mode performance : lumières d'ambiance et aurore coupées, particules réduites
	revealSound: boolean?, -- défaut true ; false si l'interface joue déjà le son de révélation (UI/RarityReveal)
}

-- Phases dans l'ordre (signal PhaseChanged). "Swap" remplace "Enter" pour les coffres suivants d'un lot (le coffre
-- redescend à la place de l'ancien, DEC-160 point 5). "Special" : Légendaire, Mythique, Divin et Limited (storyboard du
-- 2026-12-11, un étage de plus pour les plus rares) ; "Showcase" : Commun, Rare et Épique (présentation de l'objet).
export type ArenaPhase =
	"Enter" -- noir qui se resserre, ligne de glace qui se fend (plans 1-2)
	| "Swap" -- lot : l'ancien coffre s'envole, les socles redescendent
	| "Land" -- le coffre tombe sur le socle hexagonal (plan 3)
	| "Idle" -- anticipation : 3 tremblements qui accélèrent, tassement (plan 4)
	| "Open" -- le couvercle saute, colonne de lumière (plan 5)
	| "Rise" -- les objets jaillissent en arcs et se posent sur leurs socles (plan 6)
	| "Spin" -- la roue démarre et accélère (fin du tronc commun)
	| "Climb" -- l'escalier des couleurs (plan 7)
	| "Settle" -- la roue ralentit et s'arrête pile sur l'objet gagné (plan 8)
	| "Zoom" -- plongée en arc sur l'objet (plan 9)
	| "Burst" -- explosion de la rareté et léger ralenti (plan 10)
	| "Special" -- séquence spéciale (plan 11)
	| "Showcase" -- présentation : l'objet tourne dans sa lumière, anneau et étincelles, la caméra s'approche (sans spécial)
	| "Reveal" -- objet montré (plan 12)
	| "Exit"

-- Valeurs d'une rareté (secondes depuis l'appui, transition comprise ; Config.ChestArena.Timings). `reveal` = durée
-- voulue par le créateur (mise à jour du 2026-12-11, 22 h 52 : 8 s pour Commun à 15 s pour Limited).
export type RarityTiming = {
	stop: number, -- la roue s'arrête (fin du plan 8)
	burst: number, -- explosion = impact du son de la rareté (fin de la plongée)
	reveal: number, -- objet montré
	special: number, -- séquence spéciale (incluse avant `reveal`) ; 0 = aucune
	slowmo: number, -- léger ralenti après l'explosion
	shake: number, -- secousse de l'explosion (studs)
	revealHold: number, -- révélation tenue avant la fermeture automatique (holdAtReveal = false)
	burstParticles: number, -- particules émises à l'explosion (budget, avant réduction)
	rays: number, -- rayons de l'explosion (Parts réutilisées, au plus Config.MaxRays)
	recipe: string, -- forme de l'explosion (« Frost », « Star », « Spiral », « Gold », « Shock », « Prism », « Eclipse »)
}

-- Instants du tronc commun (identiques pour toutes les raretés) ; version complète, ou enchaînée (lot, 3 s).
export type TrunkTimes = {
	closeStart: number, -- l'image se resserre vers le centre (volets noirs)
	closeEnd: number, -- noir complet : l'arène est posée dessous
	lineEnd: number, -- la ligne de glace a traversé l'écran
	openEnd: number, -- l'image de la grotte s'est ouverte depuis la ligne
	swap: number, -- lot, coffres suivants : l'ancien coffre s'envole de 0 à `swap` (0 = sans objet)
	dropStart: number, -- le coffre tombe
	impact: number, -- il touche le socle
	rattles: { number }, -- tremblements (de plus en plus rapprochés)
	squash: number, -- tassement avant l'ouverture
	lid: number, -- le couvercle saute
	itemsOut: number, -- le premier objet sort du coffre
	itemsLand: number, -- le premier objet se pose
	itemsDone: number, -- le cercle est complet
	wheel: number, -- la roue démarre
	climb: number, -- première marche de l'escalier
}

-- Une marche de l'escalier : la grotte prend la couleur `rarity` de `start` à `start + duration` ; `hold` = souffle
-- retenu juste AVANT la marche (0 si aucun). Il n'y a jamais de fausse marche (storyboard §3).
export type ClimbStep = { rarity: CosmeticRarity, start: number, duration: number, hold: number }

export type PhaseSpan = { phase: ArenaPhase, start: number, duration: number }

-- Plan du son de l'explosion (Config.BurstSounds) : le son démarre à `startAt` (secondes de la scène), lu depuis
-- `timePosition`, pour que son impact (`impact` s dans le fichier) tombe pile sur l'explosion. Il ne démarre jamais
-- avant que la rareté soit connue à l'écran (`notBefore`) : on le lit alors plus loin dans le fichier.
export type BurstSoundPlan = { key: string, startAt: number, timePosition: number, impact: number }

export type TimelineMode = "Full" | "Chain" | "Reduced" | "Skip"

-- Déroulé calculé (Utilities/ChestArenaRules.Timeline / ChainTimeline / SkipTimeline). Tous les instants en secondes
-- depuis l'appui (t = 0). `revealAt` : objet montré. `total` : fin de la révélation automatique.
export type Timeline = {
	rarity: CosmeticRarity,
	mode: TimelineMode,
	phases: { PhaseSpan },
	trunk: TrunkTimes,
	steps: { ClimbStep },
	climbStart: number,
	climbEnd: number, -- fin de la dernière marche (la rareté est connue)
	stopAt: number,
	burstAt: number,
	specialAt: number, -- début de la séquence spéciale (= revealAt si aucune)
	special: number,
	showcaseAt: number, -- début de la présentation (= revealAt si aucune : séquence spéciale, lot, réduit, passé)
	slowmo: number,
	revealAt: number,
	total: number,
	sound: BurstSoundPlan,
	clipSpeed: number, -- gardé pour compatibilité (1)
	turns: number, -- tours de roue (calculés par ChestArenaRules.WheelProfile ; 0 = roue immobile)
	reduced: boolean,
	fast: boolean, -- version enchaînée (lot, ouverture rapide, cinématiques courtes)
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

-- Roue en 3 parties (storyboard §3) : accélère de `t0` à `t1`, pleine vitesse `omega` jusqu'à `t2`, ralentit jusqu'à
-- l'arrêt pile à `t3` sur l'objet gagné. Vitesse continue, aucun à-coup.
export type WheelProfile = {
	plan: WheelPlan,
	t0: number,
	t1: number,
	t2: number,
	t3: number,
	omega: number, -- rad/s signée
}

-- Repère son, particules ou vibration (signal Cue du contrôleur ; le contrôleur joue lui-même le son par défaut).
export type ArenaCue = {
	name: string, -- "Impact", "Rattle", "LidBurst", "ColorStep", "Stop", "Dive", "Burst", "SpecialHit", "Reveal", ...
	rarity: CosmeticRarity,
}

-- Issue d'une ouverture (signal Finished, et valeur rendue par Await()).
export type ArenaOutcome = {
	revealed: boolean, -- la révélation (du dernier coffre) a été atteinte (même passée)
	skipped: boolean,
	error: string?, -- erreur rattrapée : caméra et contrôles rendus quand même
	count: number?, -- coffres montrés (lot)
}

-- Mesures d'un coffre posé (ArenaScene.Chest, coffres par rareté de DEC-160 point 6), dans le repère de son pivot
-- (au sol, au centre, façade vers -Z), APRÈS la mise à l'échelle de sécurité. Calculées une fois par rareté.
export type ChestMetrics = {
	size: Vector3, -- boîte englobante, couvercle fermé (studs)
	reach: number, -- distance horizontale maximale à l'axe du coffre, couvercle compris sur toute son ouverture
	top: number, -- point le plus haut (couvercle compris, toute l'ouverture)
	bottom: number, -- point le plus bas du couvercle (toute l'ouverture)
	back: number, -- point le plus en arrière (+Z) du couvercle (toute l'ouverture)
	-- Mise à l'échelle de SÉCURITÉ appliquée par l'arène (1 = taille de l'Art ; < 1 : le coffre aurait touché les
	-- socles). Ce n'est pas Model:GetScale() (3,57 après FinishImport : conversion de l'export, sans effet sur la taille).
	scale: number,
}

-- Éclat du coffre (ChestArenaRules.AuraPhase) : `posed` 0..1 dès que le coffre touche le socle, `open` 0..1 quand le
-- couvercle saute. Les deux sont à 0 pendant la chute et pendant l'envol d'un lot.
export type AuraPhase = { posed: number, open: number }

return {}
