--!strict
-- ChestOpeningRules : règles PURES de l'ouverture des coffres (DEC-097 point 23) : coffre dans le monde et montée de la lumière du couvercle, bandes d'objets de l'ouverture multiple (2 à 10), résumé, givré et diamant givré à l'écran, rayon de lumière dès Légendaire, compteur de garantie, blocages et « Ouverture rapide ». Propriétaire : ui-ux.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md. Testé par tests/unit/ChestOpening.spec.
-- Aucun service, aucune Instance, aucune donnée de jeu : les modules d'affichage (UI/ChestOpening, UI/ChestStrips,
-- UI/FrostScreen, UI/RarityBeam, UI/ChestPicker) appliquent ces règles.
--
-- Honnêteté (ECONOMIE_BOUTIQUE_V2 §2.8, DEC-097 point 23.2) : le serveur tire TOUS les résultats AVANT l'animation.
-- Ici, on ne fait que mettre en scène :
-- - la lumière du couvercle ne montre jamais une rareté AU-DESSUS du résultat ; elle ne redescend jamais ; elle finit
--   toujours sur la vraie rareté avant l'ouverture ; les montées sont tirées au hasard à partir du résultat connu ;
-- - les cartes des bandes (sauf l'objet gagné) suivent les vraies chances du coffre, sans retouche des voisines ;
--   la bande s'arrête nettement au milieu de l'objet gagné (jamais au bord d'une carte : aucun « presque gagné ») ;
-- - le compteur de garantie est une ligne neutre (aucun « plus que », aucun point d'exclamation, aucun clignotement).
--
-- API :
--   ChestOpeningRules.ClampBatch(n): number                  -- 1..10 (entier)
--   ChestOpeningRules.UseStrips(count, fast?): boolean       -- toujours vrai depuis le 2026-12-10 : 1 à 10 bandes
--   ChestOpeningRules.AfterStrips(count): "Reveal" | "Summary" -- 1 bande : révélation ; 2 ou plus : résumé
--   ChestOpeningRules.UseArena(count, hasArena, strips?): boolean -- DEC-133 / DEC-160 pt 5 : arène 3D pour 1 à 10 coffres
--   ChestOpeningRules.StripsForBatch: boolean                -- réglage : vrai = bandes pour 2 à 10 coffres (défaut faux)
--   ChestOpeningRules.ArenaRequest(item, kind?, ice?)        -- demande de l'arène (objet secret : rien sur le socle)
--   ChestOpeningRules.ArenaRequests(items, kind?, ice?)      -- lot : une demande par coffre, nil si l'une est invalide
--   ChestOpeningRules.ArenaOptions(options?)                 -- options de l'arène (le son de révélation est celui de l'arène)
--   ChestOpeningRules.ArenaSkipKey(key, processed): boolean  -- Rond (manette), Espace, Entrée (DEC-160 pt 5)
--   ChestOpeningRules.ArenaKeep / ArenaSkipGuard / ArenaSkipGap
--   ChestOpeningRules.DrawRarity(odds, roll01): string?      -- rareté selon les chances (dix-millièmes), roll dans [0, 1[
--   ChestOpeningRules.LidBase(odds?): string                 -- rareté la plus basse du coffre (départ de la lumière)
--   ChestOpeningRules.LidSteps(final, base, shake, rng, fast?): { LidStep }
--   ChestOpeningRules.LidRarityAt(steps, t): string
--   ChestOpeningRules.WorldPlan(rarity, options?): WorldPlan
--   ChestOpeningRules.StripLayout(count, availW, availH): StripLayout
--   ChestOpeningRules.StripTiming(count, options?): StripTiming
--   ChestOpeningRules.StopAt(timing, index): number          -- instant d'arrêt de la bande n° index
--   ChestOpeningRules.StripCards(odds, winRarity, rng, length?): StripCards
--   ChestOpeningRules.StopOffset(winIndex, pitch, cardW, rng): number
--   ChestOpeningRules.StripOffset(t, spin, distance): number -- position (px) à l'instant t (ralentit jusqu'à l'arrêt)
--   ChestOpeningRules.Window(offset, pitch, slots): (number, number) -- carte au centre, décalage des cadres
--   ChestOpeningRules.Crossed(previous, offset, pitch): number -- cartes passées sous le repère (tic sonore)
--   ChestOpeningRules.Score(item): number / SummaryOrder(items): { number } -- meilleur en dernier
--   ChestOpeningRules.SummaryDisplay(items): { number }  -- résumé d'un lot : TOUS les gains, le meilleur d'abord
--   ChestOpeningRules.SummaryGrid(count): (number, number) -- colonnes, lignes de la grille du résumé
--   ChestOpeningRules.FrostPlan(level, options?): FrostPlan? -- écran qui gèle (1) ou glace qui éclate (2)
--   ChestOpeningRules.Engrave(text, share): string           -- gravure du numéro, caractère par caractère (UTF-8)
--   ChestOpeningRules.BeamSpec(rarity, diamond, options?): BeamSpec?
--   ChestOpeningRules.BeamVisible(spec, distance): boolean
--   ChestOpeningRules.PityLines(rules, counters, topRarity?): { PityLine }
--   ChestOpeningRules.PityHeadline(lines): PityLine?
--   ChestOpeningRules.PityText(line, strings, rarityStrings?): string
--   ChestOpeningRules.Percent(tenThousandths): string      -- « 86 % », « 0,45 % »
--   ChestOpeningRules.OddsLines(odds): { { rarity, value } }
--   ChestOpeningRules.BlockReason(state): string?          -- "Race" | "Cinematic" | "Build" | "Groomer" | ...
--   ChestOpeningRules.AgainCount(lastCount, stock): number   -- « Ouvrir encore » : 0 = pas de bouton (DEC-097 pt 28.1)
--   ChestOpeningRules.HeartbeatIndex(items): number?         -- bande qui bat comme un cœur à l'arrêt (pt 28.3)
--   ChestOpeningRules.Heartbeat                              -- impulsions du battement (UI/Feedback.PlayPulses)
--   ChestOpeningRules.History(entries): { HistoryEntry }     -- 20 dernières ouvertures, la plus récente d'abord (pt 28.2)
--   ChestOpeningRules.HistoryWhen(seconds): (string, number) -- "Now" | "Minutes" | "Hours" | "Days", nombre

local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))

export type Options = {
	reducedMotion: boolean?, -- GuiService.ReducedMotionEnabled
	visualEffects: ("Full" | "Reduced" | "Off")?,
	reduceFlashes: boolean?,
	reduceShake: boolean?,
	short: boolean?, -- « Cinématiques courtes » (D12)
	fast: boolean?, -- Paramètres : « Ouverture rapide »
}

-- Générateur aléatoire : un objet Random (ou un faux, dans les tests). Seul NextNumber est utilisé.
export type Rng = { NextNumber: (self: any, min: number, max: number) -> number }

export type LidStep = { rarity: string, at: number } -- couleur du couvercle à partir de `at` (s depuis le début du tremblement)

export type WorldPlan = {
	appear: number, -- s : le coffre sort de la neige devant le personnage, la caméra le cadre
	shake: number, -- s : le coffre tremble, la lumière du couvercle change et peut monter
	open: number, -- s : le couvercle s'ouvre, éclat de lumière (puis la révélation prend le relais)
	total: number,
	chestShake: boolean, -- le coffre tremble (pas si « Réduire les mouvements »)
	cameraTween: boolean, -- caméra qui glisse (sinon coupe franche)
	lightFade: number, -- s : passage d'une couleur à l'autre (0 = coupe nette)
}

export type StripLayout = {
	stripH: number, -- hauteur d'une bande (px de référence)
	gap: number,
	cardW: number,
	cardH: number,
	pitch: number, -- distance d'une carte à la suivante
	visible: number, -- cartes entièrement visibles (impair : l'objet gagné au centre)
	slots: number, -- cadres réutilisés par bande (visible + 2)
	viewW: number, -- largeur de la fenêtre de la bande
	pips: boolean, -- losanges de rang assez grands pour être lus
	total: number, -- hauteur de toutes les bandes
}

export type StripTiming = {
	scroll: boolean, -- faux si « Réduire les mouvements » : chaque bande apparaît arrêtée sur son objet
	spin: number, -- s : durée de la 1re bande
	stagger: number, -- s : décalage d'arrêt d'une bande à la suivante
	settle: number, -- s : après l'arrêt de la dernière bande, avant le résumé
}

export type StripCards = { cards: { string }, win: number }

export type FrostPlan = {
	level: number, -- 1 givré, 2 diamant givré
	cover: number, -- part de l'écran couverte (1 = tout l'écran devient de la glace)
	freeze: number, -- s : la glace gagne l'écran
	hold: number, -- s : glace immobile, craquements
	cracks: number, -- fissures dessinées
	shatter: boolean, -- la glace éclate (diamant)
	shards: number, -- éclats qui volent
	thaw: number, -- s : fonte (givré) ou chute des éclats (diamant)
	flash: number, -- opacité de l'éclair blanc à l'éclatement (0 = aucun)
	total: number,
	engraveAt: number, -- s : début de la gravure du numéro (diamant) ; -1 = pas de gravure
	engrave: number, -- s : durée de la gravure
	sound: string, -- clé UI/FeedbackSounds (craquement)
	breakSound: string?, -- éclatement (diamant)
}

export type BeamSpec = {
	rank: number,
	diamond: boolean,
	height: number, -- studs au-dessus du joueur (ou de la station, diamant)
	width: number, -- studs
	seconds: number, -- durée totale (montée, maintien, fondu)
	range: number, -- studs : visible des joueurs à cette distance au plus (math.huge = tout le serveur)
	light: boolean, -- lumière ponctuelle au pied
	pulse: boolean, -- largeur qui respire (pas si « Réduire les mouvements »)
	swirl: boolean, -- Légendaire : rubans dorés et étoiles autour du joueur, PAS de colonne (créateur, 19/12)
	rainbow: boolean, -- couleur qui tourne (Divine), pas si mouvements réduits
	fadeIn: number, -- s
}

export type PityLine = { floor: string, remaining: number, top: boolean }

-- Une ouverture passée (contrat du serveur : docs/ui/OUVERTURE_COFFRE.md §12 point 9, champ de profil `chestHistory`).
export type HistoryEntry = {
	at: number, -- os.time() de l'ouverture (horloge du serveur)
	kind: string, -- Types/Chest.ChestKind
	rarity: string,
	name: string, -- nom affiché (objet secret : le serveur envoie déjà le nom qu'on a le droit de voir)
	icon: string?,
	variant: string?, -- "Frost" | "DiamondFrost"
	serial: number?,
	secret: boolean?,
	duplicate: boolean?,
}

export type BlockState = {
	racing: boolean?,
	cinematic: boolean?,
	building: boolean?,
	groomer: boolean?,
	snowmobile: boolean?, -- en balade (conducteur ou passager)
	window: boolean?, -- une fenêtre, un menu, une révélation déjà ouverte
	noCharacter: boolean?,
	airborne: boolean?,
	speed: number?, -- studs/s du personnage
}

local MAX_BATCH = 10
local MAX_RANK = RarityRevealRules.MaxRank
local DIAMOND_MIN_RANK = RarityRevealRules.DiamondMinRank
local ODDS_ORDER = RarityRevealRules.Ids()

-- ===== Lot =====

local ChestOpeningRules = {}

function ChestOpeningRules.ClampBatch(n: any): number
	if typeof(n) ~= "number" or n ~= n then
		return 1
	end
	return math.clamp(math.floor(n), 1, MAX_BATCH)
end

-- 2026-12-10 (DEC-129 §4 : toute l'ouverture dans l'interface, plus de scène dans le monde) : chaque ouverture passe
-- par les bandes, même un seul coffre (une seule bande, centrée, agrandie). Après l'arrêt : un coffre = la révélation
-- (UI/RarityReveal : titre de rareté, teinte, rayon) ; deux ou plus = le résumé des bandes.
function ChestOpeningRules.UseStrips(_count: number, _fast: boolean?): boolean
	return true
end

function ChestOpeningRules.AfterStrips(count: number): string
	return if ChestOpeningRules.ClampBatch(count) <= 1 then "Reveal" else "Summary"
end

-- ===== Arène 3D (DEC-133, 2026-12-10 soir) =====
-- 1 à 10 coffres : l'arène « grotte de glace » (Controllers/ChestArenaController, injectée par ChestOpening.SetArena ;
-- DEC-160 point 5 : un lot reste dans la grotte, le coffre suivant redescend à la place de l'ancien, puis le résumé).
-- Sans arène (non injectée, refus de Play) : les bandes et le résumé, comme avant.

-- Écrans gardés allumés pendant la scène (UI/ChestOpening -> Cinematic/Heritage/UiHider.Begin(keep)) : écran noir de
-- l'arène (29), bouton « Passer » (30), révélation (30, 31), glace des objets givrés, choix de la place du sac.
ChestOpeningRules.ArenaKeep = table.freeze({
	"MET_ChestArenaOverlay",
	"MET_ChestArenaSkip",
	"MET_RarityRevealVeil",
	"MET_RarityReveal",
	"MET_FrostScreen",
	"MET_GadgetBagPick",
})

-- Étiquettes du monde dessinées par-dessus tout (BillboardGui / SurfaceGui AlwaysOnTop du Workspace : prix des
-- plaques, bulles des guichets, flèches, médaille de réparation…) : cachées pendant l'arène (UI/WorldLabels), sauf
-- celles de l'arène elle-même (modèle `ArenaRootName`, Lead : ChestArena/ArenaScene). Sans AlwaysOnTop, la grotte
-- les cache déjà (et le monde est à des dizaines de milliers de studs) : on n'y touche pas.
ChestOpeningRules.ArenaRootName = "MET_ChestArena"

export type WorldLabelInfo = { isLabel: boolean, enabled: boolean, alwaysOnTop: boolean, inScene: boolean }

function ChestOpeningRules.HideWorldLabel(info: WorldLabelInfo): boolean
	return info.isLabel and info.enabled and info.alwaysOnTop and not info.inScene
end

ChestOpeningRules.ArenaSkipGuard = 0.35 -- s : l'appui qui a ouvert le coffre ne passe rien
ChestOpeningRules.ArenaSkipGap = 0.25 -- s : deux « Passer » rapprochés (bouton sélectionné + touche) n'en font qu'un

local VISUAL_LEVEL: { [string]: number } = { Full = 0, Reduced = 1, Off = 2 } -- Settings.Enums.VisualEffects

export type ArenaWinner = {
	id: string?,
	rarity: string,
	name: string?,
	image: string?,
	icon: string?,
	category: string?,
}

export type ArenaRequestOut = {
	winner: ArenaWinner,
	kind: string?,
	ice: string?,
	oneIn: number?,
	oneInBy: { [string]: number }?,
	variant: string?,
	serial: number?,
}

export type ArenaOptionsOut = {
	reducedMotion: boolean,
	reduceFlashes: boolean,
	visualEffects: number,
	fast: boolean,
	short: boolean,
	revealSound: boolean,
	holdAtReveal: boolean,
}

-- Réglage (DEC-160 point 5, 2026-12-11) : les bandes de UI/ChestStrips pour 2 à 10 coffres sont DÉSACTIVÉES (le lot passe
-- par l'arène). Le code des bandes reste (secours, et ce réglage à vrai pour les remettre). Un seul coffre : toujours l'arène.
ChestOpeningRules.StripsForBatch = false

-- `stripsForBatch` : valeur de remplacement du réglage (tests) ; absent : ChestOpeningRules.StripsForBatch.
function ChestOpeningRules.UseArena(count: number, hasArena: boolean, stripsForBatch: boolean?): boolean
	if hasArena ~= true or typeof(count) ~= "number" or count ~= count or count < 1 or count > MAX_BATCH then
		return false
	end
	local strips = if stripsForBatch ~= nil then stripsForBatch else ChestOpeningRules.StripsForBatch
	return count == 1 or strips ~= true
end

-- Table « rareté -> 1 sur N » du serveur, assainie (entiers 1..2^53, au plus 16 lignes) ; nil si vide ou absente.
local function oneInTable(raw: unknown): { [string]: number }?
	if typeof(raw) ~= "table" then
		return nil
	end
	local out: { [string]: number } = {}
	local count = 0
	for key, value in raw :: any do
		if
			typeof(key) == "string"
			and typeof(value) == "number"
			and value == value
			and value >= 1
			and value < 2 ^ 53
		then
			out[key] = math.floor(value)
			count += 1
			if count >= 16 then
				break
			end
		end
	end
	return if count > 0 then out else nil
end

-- Demande pour l'arène (Types/ChestArena.ArenaRequest) à partir du résultat DÉJÀ tiré par le serveur. Objet secret :
-- ni image, ni icône, ni nom sur le socle (le « ??? » de la révélation garde la surprise) ; nil si le résultat est
-- invalide (les bandes prennent le relais).
function ChestOpeningRules.ArenaRequest(item: any, kind: string?, ice: string?): ArenaRequestOut?
	if typeof(item) ~= "table" or typeof(item.rarity) ~= "string" or typeof(item.name) ~= "string" then
		return nil
	end
	local function text(value: unknown): string?
		return if typeof(value) == "string" and value ~= "" then value else nil
	end
	local secret = item.secret == true
	return {
		winner = {
			id = text(item.id),
			rarity = item.rarity,
			name = if secret then nil else item.name,
			image = if secret then nil else text(item.image),
			icon = if secret then nil else text(item.icon),
			category = if secret then nil else text(item.category),
		},
		kind = text(kind),
		ice = text(ice),
		-- DEC-188 : vraie chance de l'objet calculée par le serveur (compteur « 1 sur X » de l'arène) ; objet secret : rien.
		oneIn = if not secret
				and typeof(item.oneIn) == "number"
				and item.oneIn == item.oneIn
				and item.oneIn >= 1
				and item.oneIn < 2 ^ 53
			then math.floor(item.oneIn)
			else nil,
		-- Décision du 17/12 : paliers du compteur au niveau de l'objet (serveur, ChestRules.OneInByRarity) et palier de
		-- la version (givré, diamant givré) ; numéro du diamant en badge. Objet secret : rien.
		oneInBy = if secret then nil else oneInTable(item.oneInBy),
		variant = if not secret and (item.variant == "Frost" or item.variant == "DiamondFrost")
			then item.variant
			else nil,
		serial = if not secret
				and item.variant == "DiamondFrost"
				and typeof(item.serial) == "number"
				and item.serial == item.serial
				and item.serial >= 1
				and item.serial < 2 ^ 53
			then math.floor(item.serial)
			else nil,
	}
end

-- Demande par coffre d'un lot (Types/ChestArena.ArenaRequest), dans l'ordre : l'index de ChestRevealed(n) est celui des
-- résultats. Une seule demande invalide : nil (l'arène ignorerait ce coffre et décalerait les index ; les bandes
-- prennent le relais).
function ChestOpeningRules.ArenaRequests(items: { any }, kind: string?, ice: string?): { ArenaRequestOut }?
	if typeof(items) ~= "table" or #items == 0 or #items > MAX_BATCH then
		return nil
	end
	local requests: { ArenaRequestOut } = {}
	for index, item in items do
		local request = ChestOpeningRules.ArenaRequest(item, kind, ice)
		if request == nil then
			return nil
		end
		requests[index] = request
	end
	return requests
end

-- Options pour l'arène (Types/ChestArena.ArenaOptions) : réglages du joueur ; le son de révélation est joué par l'arène
-- (DEC-160 : calé sur l'explosion ; UI/RarityReveal ne le rejoue pas dans l'arène) ; scène tenue sur la révélation
-- jusqu'à la fermeture de la carte (un coffre) ou jusqu'au « Continuer » (lot).
function ChestOpeningRules.ArenaOptions(options: Options?): ArenaOptionsOut
	local o: Options = options or {}
	local level = o.visualEffects
	return {
		-- Comme les cinématiques (Utilities/CinematicRules.IsReduced) : réglage de Roblox ou « Réduire les secousses ».
		reducedMotion = o.reducedMotion == true or o.reduceShake == true,
		reduceFlashes = o.reduceFlashes == true,
		visualEffects = if level then VISUAL_LEVEL[level] or 0 else 0,
		fast = o.fast == true,
		short = o.short == true,
		revealSound = true,
		holdAtReveal = true,
	}
end

-- Touche qui passe la scène de l'arène : Rond seulement à la manette (décision du créateur, DEC-160 point 5 : la Croix ne
-- passe plus rien ici ; les guides, eux, se passent toujours avec la Croix), Espace et Entrée au clavier (pas dans une
-- zone de texte). Échap reste au menu de Roblox.
function ChestOpeningRules.ArenaSkipKey(key: Enum.KeyCode, processed: boolean): boolean
	if key == Enum.KeyCode.ButtonB then
		return true
	end
	return (key == Enum.KeyCode.Space or key == Enum.KeyCode.Return) and not processed
end

-- ===== Chances =====

-- Rareté tirée selon les chances d'un coffre (dix-millièmes, Types/Chest.ChestOdds), dans l'ordre de Config/Rarities.
-- roll01 dans [0, 1[ ; nil si aucune chance (coffre vide ou inconnu).
function ChestOpeningRules.DrawRarity(odds: { [string]: number }?, roll01: number): string?
	if odds == nil then
		return nil
	end
	local total = 0
	for _, id in ODDS_ORDER do
		local value = odds[id]
		if typeof(value) == "number" and value > 0 then
			total += value
		end
	end
	if total <= 0 then
		return nil
	end
	local target = math.clamp(roll01, 0, 0.999999) * total
	local last: string? = nil
	for _, id in ODDS_ORDER do
		local value = odds[id]
		if typeof(value) == "number" and value > 0 then
			last = id
			if target < value then
				return id
			end
			target -= value
		end
	end
	return last
end

function ChestOpeningRules.LidBase(odds: { [string]: number }?): string
	if odds then
		for _, id in ODDS_ORDER do
			local value = odds[id]
			if typeof(value) == "number" and value > 0 then
				return id
			end
		end
	end
	return ODDS_ORDER[1]
end

-- ===== Coffre dans le monde : lumière du couvercle =====

-- Nombre de montées (0 à 3) : la lumière part de `final - k` et monte d'une rareté à la fois jusqu'à `final`.
local CLIMB_WEIGHTS = { 0.3, 0.4, 0.2, 0.1 } -- k = 0, 1, 2, 3
local CLIMB_FROM, CLIMB_TO = 0.3, 0.9 -- part du tremblement où les montées ont lieu

function ChestOpeningRules.LidSteps(final: any, base: any, shake: number, rng: Rng, fast: boolean?): { LidStep }
	local finalId = if RarityRevealRules.Known(final) then final :: string else ODDS_ORDER[1]
	if finalId == "Limited" then
		return { { rarity = finalId, at = 0 } } -- jamais dans un coffre ; par sécurité : couleur fixe
	end
	local f = RarityRevealRules.Rank(finalId)
	local b = math.min(RarityRevealRules.Rank(base), f)
	local maxClimb = math.min(#CLIMB_WEIGHTS - 1, f - b)
	if fast == true then
		maxClimb = math.min(maxClimb, 1)
	end
	local total = 0
	for k = 0, maxClimb do
		total += CLIMB_WEIGHTS[k + 1]
	end
	local roll = rng:NextNumber(0, total)
	local climbs = maxClimb
	for k = 0, maxClimb do
		roll -= CLIMB_WEIGHTS[k + 1]
		if roll < 0 then
			climbs = k
			break
		end
	end
	local steps: { LidStep } = { { rarity = ODDS_ORDER[f - climbs], at = 0 } }
	if climbs > 0 then
		local span = (CLIMB_TO - CLIMB_FROM) / climbs
		for index = 1, climbs do
			-- Une montée par tranche, au milieu de sa tranche (60 %) : toujours dans l'ordre et bien espacées.
			local from = CLIMB_FROM + (index - 1) * span
			local share = from + span * rng:NextNumber(0.2, 0.8)
			table.insert(steps, { rarity = ODDS_ORDER[f - climbs + index], at = share * math.max(0, shake) })
		end
	end
	return steps
end

function ChestOpeningRules.LidRarityAt(steps: { LidStep }, t: number): string
	local current = if steps[1] then steps[1].rarity else ODDS_ORDER[1]
	for _, s in steps do
		if t >= s.at then
			current = s.rarity
		end
	end
	return current
end

-- Durées du coffre dans le monde. Le tremblement reprend l'anticipation de la révélation (RarityRevealRules : 0,6 s
-- Commun → 2,8 s Divine), qui commence ensuite directement à l'éclatement : la durée totale reste celle de DEC-097
-- point 6, plus l'apparition et l'ouverture du couvercle (≈ 0,8 s).
function ChestOpeningRules.WorldPlan(rarity: any, options: Options?): WorldPlan
	local o: Options = options or {}
	local reveal = RarityRevealRules.Plan(rarity, { short = o.short })
	local appear, shake, open = 0.45, math.max(0.6, reveal.build), 0.35
	if o.fast == true then
		appear, shake, open = 0.25, 0.6, 0.2
	end
	return {
		appear = appear,
		shake = shake,
		open = open,
		total = appear + shake + open,
		chestShake = o.reducedMotion ~= true,
		cameraTween = o.reducedMotion ~= true,
		lightFade = if o.reduceFlashes == true or o.reducedMotion == true then 0.25 else 0.08,
	}
end

-- ===== Bandes (ouverture multiple) =====

local STRIP_LENGTH = 36 -- cartes par bande
local WIN_FROM_END = 4 -- cartes après l'objet gagné (la fenêtre reste pleine à l'arrêt)
local MAX_VISIBLE = 9 -- cartes visibles au plus par bande (performance PS5 : 11 cadres réutilisés par bande)
local MIN_VISIBLE = 5
local STRIP_MAX_H, STRIP_MIN_H = 132, 44
local STRIP_GAP = 6
local CARD_RATIO = 0.82 -- largeur / hauteur d'une carte
local CARD_GAP = 8
local PIPS_MIN_H = 60 -- en dessous, les losanges sont trop petits : la carte garde un symbole de rang seul
local STOP_JITTER = 0.18 -- part de la largeur d'une carte : l'arrêt reste toujours au milieu de l'objet gagné

function ChestOpeningRules.StripLayout(count: number, availW: number, availH: number): StripLayout
	local n = ChestOpeningRules.ClampBatch(count)
	local h = math.floor((math.max(0, availH) - (n - 1) * STRIP_GAP) / n)
	h = math.clamp(h, STRIP_MIN_H, STRIP_MAX_H)
	local cardH = h - 8
	local cardW = math.floor(cardH * CARD_RATIO)
	local pitch = cardW + CARD_GAP
	local fit = math.floor((math.max(0, availW) + CARD_GAP) / pitch)
	local visible = math.clamp(fit, MIN_VISIBLE, MAX_VISIBLE)
	if visible % 2 == 0 then
		visible -= 1
	end
	return {
		stripH = h,
		gap = STRIP_GAP,
		cardW = cardW,
		cardH = cardH,
		pitch = pitch,
		visible = visible,
		slots = visible + 2,
		viewW = visible * pitch - CARD_GAP,
		pips = cardH >= PIPS_MIN_H,
		total = n * h + (n - 1) * STRIP_GAP,
	}
end

function ChestOpeningRules.StripTiming(count: number, options: Options?): StripTiming
	local o: Options = options or {}
	local n = ChestOpeningRules.ClampBatch(count)
	local spin, stagger, settle = 3.2, 0.22, 0.7
	if o.fast == true then
		spin, stagger, settle = 1.3, 0.06, 0.3
	elseif o.short == true then
		spin, stagger, settle = 2.2, 0.15, 0.5
	end
	if n <= 1 then
		stagger = 0
	end
	if o.reducedMotion == true then
		-- Aucun défilement : chaque bande apparaît arrêtée sur son objet, l'une après l'autre (fondu).
		return { scroll = false, spin = 0.35, stagger = math.max(0.12, stagger), settle = settle }
	end
	return { scroll = true, spin = spin, stagger = stagger, settle = settle }
end

function ChestOpeningRules.StopAt(timing: StripTiming, index: number): number
	return timing.spin + (math.max(1, index) - 1) * timing.stagger
end

-- Fin de toutes les bandes : le résumé s'affiche à cet instant.
function ChestOpeningRules.SummaryAt(timing: StripTiming, count: number): number
	return ChestOpeningRules.StopAt(timing, ChestOpeningRules.ClampBatch(count)) + timing.settle
end

-- Cartes d'une bande : l'objet gagné (décidé par le serveur) en `win`, toutes les autres tirées selon les vraies
-- chances du coffre, sans retouche (pas de rare placé exprès à côté de l'objet gagné).
function ChestOpeningRules.StripCards(
	odds: { [string]: number }?,
	winRarity: string,
	rng: Rng,
	length: number?
): StripCards
	local count = math.max(WIN_FROM_END + 2, math.floor(length or STRIP_LENGTH))
	local win = count - WIN_FROM_END
	local cards: { string } = {}
	for index = 1, count do
		if index == win then
			cards[index] = winRarity
		else
			cards[index] = ChestOpeningRules.DrawRarity(odds, rng:NextNumber(0, 1)) or winRarity
		end
	end
	return { cards = cards, win = win }
end

-- Distance totale parcourue : la carte n° 1 part du repère, l'objet gagné y arrive, à ± 18 % de sa largeur.
function ChestOpeningRules.StopOffset(winIndex: number, pitch: number, cardW: number, rng: Rng): number
	local jitter = rng:NextNumber(-STOP_JITTER, STOP_JITTER) * cardW
	return (winIndex - 1) * pitch + jitter
end

-- Position à l'instant t : départ rapide, ralentissement continu, arrêt net (aucun rebond, aucun retour en arrière).
function ChestOpeningRules.StripOffset(t: number, spin: number, distance: number): number
	if spin <= 0 or t ~= t then
		return distance
	end
	local u = math.clamp(t / spin, 0, 1)
	return distance * (1 - (1 - u) ^ 4)
end

-- Cadres réutilisés : `slots` cadres (impair) ; le cadre j (0..slots-1) montre la carte `center + j - (slots-1)/2`,
-- à x = (j - (slots-1)/2) * pitch - shift. Renvoie la carte la PLUS PROCHE du repère (1 = première) et le décalage
-- (-pitch/2 <= shift < pitch/2) : à l'arrêt, l'objet gagné est toujours dans le cadre du centre, même avec un arrêt
-- légèrement avant son milieu.
function ChestOpeningRules.Window(offset: number, pitch: number, _slots: number): (number, number)
	if pitch <= 0 then
		return 1, 0
	end
	local base = math.floor(offset / pitch + 0.5)
	return base + 1, offset - base * pitch
end

-- Cartes passées sous le repère entre deux images (tic de bois, borné par l'appelant).
function ChestOpeningRules.Crossed(previous: number, offset: number, pitch: number): number
	if pitch <= 0 then
		return 0
	end
	return math.max(0, math.floor(offset / pitch) - math.floor(previous / pitch))
end

-- ===== Résumé =====

export type ScoredItem = { rarity: string?, variant: string?, secret: boolean?, duplicate: boolean? }

-- Valeur d'un gain pour l'ordre du résumé : objet secret > rang > diamant givré > givré > nouvel objet > doublon.
function ChestOpeningRules.Score(item: ScoredItem): number
	local rank = RarityRevealRules.Rank(item.rarity)
	local variant = RarityRevealRules.Variant(item.rarity, item.variant)
	local frost = if variant == "DiamondFrost" then 2 elseif variant == "Frost" then 1 else 0
	return (if item.secret == true then 1000 else 0) + rank * 10 + frost * 3 + (if item.duplicate == true then 0 else 1)
end

-- Indices des gains du moins bon au meilleur (égalité : ordre des coffres) : le meilleur est le DERNIER.
function ChestOpeningRules.SummaryOrder(items: { ScoredItem }): { number }
	local order: { number } = {}
	for index = 1, #items do
		order[index] = index
	end
	table.sort(order, function(a: number, b: number): boolean
		local sa, sb = ChestOpeningRules.Score(items[a]), ChestOpeningRules.Score(items[b])
		if sa ~= sb then
			return sa < sb
		end
		return a < b
	end)
	return order
end

-- Résumé d'un lot (créateur, 2026-12-11) : TOUS les gains côte à côte, dans l'ordre de lecture : le meilleur d'abord
-- (le même que SummaryOrder, mis en avant), puis les autres du plus beau au moins beau ; égalité : ordre des coffres.
function ChestOpeningRules.SummaryDisplay(items: { ScoredItem }): { number }
	local order = ChestOpeningRules.SummaryOrder(items)
	local count = #order
	if count == 0 then
		return {}
	end
	local best = order[count]
	local rest: { number } = {}
	for index = 1, count do
		if index ~= best then
			table.insert(rest, index)
		end
	end
	table.sort(rest, function(a: number, b: number): boolean
		local sa, sb = ChestOpeningRules.Score(items[a]), ChestOpeningRules.Score(items[b])
		if sa ~= sb then
			return sa > sb
		end
		return a < b
	end)
	table.insert(rest, 1, best)
	return rest
end

-- Grille du résumé (lisible sur téléphone) : une ligne jusqu'à 5 gains, sinon deux lignes (10 gains : 5 × 2).
function ChestOpeningRules.SummaryGrid(count: number): (number, number)
	local n = if typeof(count) == "number" and count == count then math.clamp(math.floor(count), 1, MAX_BATCH) else 1
	if n <= 5 then
		return n, 1
	end
	return math.ceil(n / 2), 2
end

-- Meilleure rareté du lot : couleur finale du couvercle du coffre de lot dans le monde.
function ChestOpeningRules.BestRarity(items: { ScoredItem }): string
	local best = ODDS_ORDER[1]
	local bestRank = 0
	for _, item in items do
		local rank = RarityRevealRules.Rank(item.rarity)
		if rank > bestRank and RarityRevealRules.Known(item.rarity) then
			best, bestRank = item.rarity :: string, rank
		end
	end
	return best
end

-- Version givrée la plus forte du lot (0, 1 givré, 2 diamant givré) : un seul effet d'écran, au résumé.
function ChestOpeningRules.BestFrost(items: { ScoredItem }): number
	local level = 0
	for _, item in items do
		local variant = RarityRevealRules.Variant(item.rarity, item.variant)
		if variant == "DiamondFrost" then
			level = 2
		elseif variant == "Frost" then
			level = math.max(level, 1)
		end
	end
	return level
end

-- ===== Givré et diamant givré à l'écran =====

local SHORT = 0.6

function ChestOpeningRules.FrostPlan(level: number, options: Options?): FrostPlan?
	if level ~= 1 and level ~= 2 then
		return nil
	end
	local o: Options = options or {}
	local visual = o.visualEffects or "Full"
	local still = o.reducedMotion == true
	local plan: FrostPlan
	if level == 1 then
		plan = {
			level = 1,
			cover = 0.45, -- le givre gagne les bords de l'écran
			freeze = 0.45,
			hold = 0.35,
			cracks = 3,
			shatter = false,
			shards = 0,
			thaw = 0.6,
			flash = 0,
			total = 0,
			engraveAt = -1,
			engrave = 0,
			sound = "IceCrack",
			breakSound = nil,
		}
	else
		plan = {
			level = 2,
			cover = 1, -- tout l'écran devient de la glace
			freeze = 0.6,
			hold = 0.45,
			cracks = 7,
			shatter = true,
			shards = 28,
			thaw = 0.35,
			flash = 0.4,
			total = 0,
			engraveAt = 0,
			engrave = 0.9,
			sound = "IceCrack",
			breakSound = "IceShatter",
		}
	end
	if visual == "Off" then
		plan.cracks, plan.shards = 0, 0
		plan.cover = math.min(plan.cover, 0.3)
	elseif visual == "Reduced" then
		plan.shards = math.floor(plan.shards / 2)
	end
	if still then
		plan.shards = 0 -- pas d'éclats qui volent : la glace s'efface en fondu
	end
	if o.reduceFlashes == true or visual ~= "Full" then
		plan.flash = 0
	end
	if o.short == true or o.fast == true then
		plan.freeze *= SHORT
		plan.hold *= SHORT
		plan.thaw *= SHORT
		plan.engrave *= SHORT
	end
	plan.total = plan.freeze + plan.hold + plan.thaw
	if plan.level == 2 then
		plan.engraveAt = plan.total
		if still then
			plan.engrave = 0 -- numéro affiché d'un coup
		end
	end
	return plan
end

-- Gravure : les `share` premiers pour cent du texte, caractère par caractère (UTF-8 : « N° » compte 2 caractères).
function ChestOpeningRules.Engrave(text: string, share: number): string
	local count = utf8.len(text) or #text
	local shown = math.clamp(math.floor(count * math.clamp(share, 0, 1) + 1e-9), 0, count)
	if shown >= count then
		return text
	elseif shown <= 0 then
		return ""
	end
	local cut = utf8.offset(text, shown + 1)
	return if cut then string.sub(text, 1, cut - 1) else text
end

-- ===== Rayon de lumière (dès Légendaire) =====

type BeamRow = { height: number, width: number, seconds: number, range: number }
local BEAM_ROWS: { [number]: BeamRow } = {
	[4] = { height = 140, width = 2.5, seconds = 4, range = 220 }, -- Légendaire (et Limited)
	[5] = { height = 180, width = 3.5, seconds = 5, range = 280 }, -- Mythique
	[6] = { height = 240, width = 4.5, seconds = 6, range = 360 }, -- Divine
}
local DIAMOND_BEAM: BeamRow = { height = 420, width = 8, seconds = 10, range = math.huge } -- tout le serveur
local MAX_BEAMS = 4

function ChestOpeningRules.BeamSpec(rarity: any, diamond: boolean?, options: Options?): BeamSpec?
	local rank = RarityRevealRules.Rank(rarity)
	local isDiamond = diamond == true
	if rank < DIAMOND_MIN_RANK and not isDiamond then
		return nil -- Commun, Rare, Épique : aucun rayon
	end
	local row = if isDiamond then DIAMOND_BEAM else BEAM_ROWS[math.min(rank, MAX_RANK)]
	local o: Options = options or {}
	local visual = o.visualEffects or "Full"
	local still = o.reducedMotion == true
	return {
		rank = rank,
		diamond = isDiamond,
		height = row.height,
		width = if visual == "Off" then row.width * 0.5 else row.width,
		seconds = row.seconds,
		range = row.range,
		light = visual == "Full",
		pulse = not still and visual ~= "Off",
		swirl = rarity == "Legendary" and not isDiamond,
		rainbow = not still and rank >= MAX_RANK and not isDiamond,
		fadeIn = if o.reduceFlashes == true or still then 0.8 else 0.35,
	}
end

function ChestOpeningRules.BeamVisible(spec: BeamSpec, distance: number): boolean
	return distance == distance and distance <= spec.range
end

-- ===== Compteur de garantie (pitié) =====

-- rules : Types/Chest.PityRule (floor, nth), counters : compteurs du joueur pour ce genre de coffre (même ordre).
-- remaining : coffres à ouvrir pour que la garantie joue au plus tard (1 = le prochain). top : floor = la rareté la plus
-- haute du coffre (on n'écrit pas « ou mieux »).
function ChestOpeningRules.PityLines(rules: { any }?, counters: { any }?, topRarity: string?): { PityLine }
	local lines: { PityLine } = {}
	if rules == nil then
		return lines
	end
	for index, rule in rules do
		if typeof(rule) == "table" and typeof(rule.nth) == "number" and RarityRevealRules.Known(rule.floor) then
			local counter = if counters and typeof(counters[index]) == "number" then counters[index] else 0
			local remaining = math.max(1, math.floor(rule.nth - math.max(0, counter)))
			table.insert(lines, {
				floor = rule.floor,
				remaining = remaining,
				top = topRarity ~= nil and RarityRevealRules.Rank(rule.floor) >= RarityRevealRules.Rank(topRarity),
			})
		end
	end
	return lines
end

-- Ligne affichée sur le coffre : la garantie de la rareté la plus haute.
function ChestOpeningRules.PityHeadline(lines: { PityLine }): PityLine?
	local best: PityLine? = nil
	for _, line in lines do
		if best == nil or RarityRevealRules.Rank(line.floor) > RarityRevealRules.Rank(best.floor) then
			best = line
		end
	end
	return best
end

-- Rareté la plus haute d'un coffre (chances > 0).
function ChestOpeningRules.TopRarity(odds: { [string]: number }?): string?
	local top: string? = nil
	if odds then
		for _, id in ODDS_ORDER do
			local value = odds[id]
			if typeof(value) == "number" and value > 0 then
				top = id
			end
		end
	end
	return top
end

-- « Divin garanti dans 12 coffres », « Légendaire ou mieux garanti au prochain coffre ». strings : Strings.Chest ;
-- rarityStrings : Strings.Rarity (noms des raretés).
function ChestOpeningRules.PityText(line: PityLine, strings: any, rarityStrings: any?): string
	local name = RarityRevealRules.Name(line.floor, rarityStrings)
	local who = if line.top then name else (string.gsub(strings.OrBetter, "{rarity}", name))
	local template = if line.remaining <= 1 then strings.PityNext else strings.PityIn
	local text = string.gsub(template, "{rarity}", who)
	text = string.gsub(text, "{n}", tostring(line.remaining))
	return text
end

-- ===== Chances affichées (menu de choix) =====

-- Pourcentage à la française : 8 600 dix-millièmes -> « 86 % », 45 -> « 0,45 % », 5 -> « 0,05 % ».
function ChestOpeningRules.Percent(tenThousandths: number): string
	local value = math.max(0, math.floor(tenThousandths + 0.5)) / 100
	local text = string.format("%.2f", value)
	text = string.gsub(text, "0+$", "")
	text = string.gsub(text, "%.$", "")
	text = string.gsub(text, "%.", ",")
	return `{text} %`
end

-- Lignes des chances d'un coffre, dans l'ordre des raretés (raretés à 0 omises). Total affiché = 100 %.
function ChestOpeningRules.OddsLines(odds: { [string]: number }?): { { rarity: string, value: number } }
	local lines: { { rarity: string, value: number } } = {}
	if odds then
		for _, id in ODDS_ORDER do
			local value = odds[id]
			if typeof(value) == "number" and value > 0 then
				table.insert(lines, { rarity = id, value = value })
			end
		end
	end
	return lines
end

-- ===== Blocages =====

local MOVING_SPEED = 24 -- studs/s : au-delà, on glisse ou on court vite ; le coffre attend qu'on s'arrête

-- Raison de ne PAS ouvrir maintenant (nil = possible). Ordre : la plus importante d'abord.
function ChestOpeningRules.BlockReason(state: BlockState): string?
	if state.cinematic == true then
		return "Cinematic"
	elseif state.racing == true then
		return "Race"
	elseif state.building == true then
		return "Build"
	elseif state.groomer == true then
		return "Groomer"
	elseif state.snowmobile == true then
		return "Snowmobile"
	elseif state.window == true then
		return "Window"
	elseif state.noCharacter == true then
		return "NoCharacter"
	elseif state.airborne == true or (typeof(state.speed) == "number" and state.speed > MOVING_SPEED) then
		return "Moving"
	end
	return nil
end

-- ===== Après l'ouverture (DEC-097 point 28) =====

-- « Ouvrir encore » : même coffre, même nombre, borné par la réserve et par 10. 0 = pas de bouton : jamais d'achat
-- proposé, seulement des coffres DÉJÀ en réserve.
function ChestOpeningRules.AgainCount(lastCount: any, stock: any): number
	if typeof(lastCount) ~= "number" or typeof(stock) ~= "number" or lastCount ~= lastCount or stock ~= stock then
		return 0
	end
	local n = math.min(math.floor(lastCount), math.floor(stock), MAX_BATCH)
	return if n >= 1 then n else 0
end

-- Battement de cœur : à l'ARRÊT de la bande qui porte le meilleur gain du lot (jamais pendant le défilement : aucun
-- faux « presque gagné »), seulement si ce gain est Épique ou mieux (ou un objet secret). nil : aucune bande ne bat.
function ChestOpeningRules.HeartbeatIndex(items: { any }): number?
	if typeof(items) ~= "table" or #items < 2 then
		return nil
	end
	local order = ChestOpeningRules.SummaryOrder(items)
	local best = order[#order]
	local item = if best then items[best] else nil
	if item == nil or (item.secret ~= true and RarityRevealRules.Rank(item.rarity) < 3) then
		return nil
	end
	return best
end

-- Deux coups (fort, puis plus fort), comme un cœur ; réglage Vibrations appliqué par UI/Feedback.
ChestOpeningRules.Heartbeat = table.freeze({
	table.freeze({ motor = "Large", intensity = 0.55, ms = 70, gapMs = 110 }),
	table.freeze({ motor = "Large", intensity = 0.85, ms = 120 }),
})

local HISTORY_MAX = 20

-- Historique : entrées valides seulement, la plus récente d'abord, 20 au plus.
function ChestOpeningRules.History(entries: any): { HistoryEntry }
	local list: { HistoryEntry } = {}
	if typeof(entries) ~= "table" then
		return list
	end
	for _, entry in entries do
		if
			typeof(entry) == "table"
			and typeof(entry.at) == "number"
			and entry.at == entry.at
			and typeof(entry.kind) == "string"
			and typeof(entry.rarity) == "string"
			and typeof(entry.name) == "string"
		then
			table.insert(list, entry :: HistoryEntry)
		end
	end
	table.sort(list, function(a: HistoryEntry, b: HistoryEntry): boolean
		return a.at > b.at
	end)
	for index = #list, HISTORY_MAX + 1, -1 do
		list[index] = nil
	end
	return list
end

-- Âge d'une ouverture en mots : moins d'une minute = "Now" ; puis minutes, heures, jours (arrondis vers le bas).
function ChestOpeningRules.HistoryWhen(seconds: number): (string, number)
	local s = if typeof(seconds) == "number" and seconds == seconds then math.max(0, seconds) else 0
	if s < 60 then
		return "Now", 0
	elseif s < 3600 then
		return "Minutes", math.floor(s / 60)
	elseif s < 86400 then
		return "Hours", math.floor(s / 3600)
	end
	return "Days", math.floor(s / 86400)
end

ChestOpeningRules.HistoryMax = HISTORY_MAX
ChestOpeningRules.MaxBatch = MAX_BATCH
ChestOpeningRules.StripLength = STRIP_LENGTH
ChestOpeningRules.MaxVisible = MAX_VISIBLE
ChestOpeningRules.MaxBeams = MAX_BEAMS
ChestOpeningRules.StopJitter = STOP_JITTER
ChestOpeningRules.MovingSpeed = MOVING_SPEED

return table.freeze(ChestOpeningRules)
