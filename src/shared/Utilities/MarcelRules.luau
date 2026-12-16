--!strict
-- MarcelRules : choix PUR de la réplique d'une ligne de Marcel pendant les boutons du Réveil (M1 à M10, sans M9) : déclencheurs, priorité du guichet, rotation des indices, 20 s entre deux répliques. Propriétaire : lead-luau-developer.
-- Spécification : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.2 §5 et §8 (E3, DEC-053) : tant que Marcel n'existe pas
-- dans le monde, la réplique passe sur la LIGNE DU BAS de l'écran (« Marcel : … », UI/MarcelLine), sans bulle ni
-- mouvement de caméra. Aucune autorité : affichage seulement, rien n'est envoyé au serveur. Testé par
-- tests/unit/B6Fixes.spec.
--
-- Règles (§5) :
-- - jamais pendant une cinématique, une fenêtre ou un dialogue (`blocked`) ; après le carnet (`awakening` faux) : rien ;
-- - au plus une réplique toutes les GAP secondes ;
-- - M1 une fois, à la fin de l'ouverture ;
-- - guichet prioritaire tant que Léa n'est pas embauchée : M6 (1er client, une fois), M8 (file de 3 ou plus), M7 (un
--   client attend depuis plus de 10 s, personne au guichet) ; après l'embauche, M6 à M8 se taisent ;
-- - M10 une fois, quand la plaque « Embaucher Léa » apparaît ;
-- - 10 s sans achat : M2, M3, M4 dans l'ordre si une plaque est abordable, puis silence jusqu'au prochain achat ;
--   rien d'abordable : M5, une fois par achat.
--
-- Nouveau début (DEC-137, `newStart` vrai ; textes N1 à N10 de docs/narrative/NOUVEAU_DEBUT_TEXTES.md §2 ; spec
-- docs/ui/NOUVEAU_DEBUT_INTERFACE.md §4) : mêmes règles d'affichage (ligne du bas, une à la fois, défile seule), mais :
-- - N1 remplace M1 ; N4 remplace M6 (1er client) ; N9 / N10 remplacent M2-M4 / M5 (relances, une par achat) ;
-- - répliques d'ÉVÉNEMENT, chacune une fois par session, dans cet ordre de priorité : N2 (plaque skieurs Welcome1
--   achetée : sa plaque, vue pendant la session, a disparu), N5 (réparation du téléski proposée), N3 (plaque du café
--   abordable), N6 (fin de l'accueil pendant la session : téléski accordé après « L'héritage »), N8 (flèche verte de
--   l'arche, après N6), N7 (plaque de la buvette abordable, après N8) ;
-- - écart de EVENT_GAP s seulement avant une réplique d'événement (elles accompagnent un geste) ; GAP pour le reste.
-- - DEC-163 (part automatique au guichet, `autoShare` vrai) : N11 « servir rapporte 2,5 fois plus » quand le joueur n'a
--   servi aucun client à la main depuis SERVE_IDLE s (depuis la 1re lecture s'il n'a jamais servi) alors qu'un client
--   attend au guichet depuis plus de WAIT s, Léa pas embauchée ; une fois, puis au plus toutes les SERVE_REPEAT s.
--   Prioritaire sur M8 / M7 (sinon M8, redite toutes les GAP s quand la file est longue, la cacherait toujours).

export type LineId =
	"M1"
	| "M2"
	| "M3"
	| "M4"
	| "M5"
	| "M6"
	| "M7"
	| "M8"
	| "M10"
	| "N1"
	| "N2"
	| "N3"
	| "N4"
	| "N5"
	| "N6"
	| "N7"
	| "N8"
	| "N9"
	| "N10"
	| "N11"

export type Input = {
	now: number, -- secondes (os.clock du client)
	blocked: boolean, -- cinématique, fenêtre, dialogue
	awakening: boolean, -- phase du Réveil (avant le carnet)
	openingDone: boolean, -- cinématique d'arrivée finie
	padsBought: number, -- compteur de boutons achetés (change à chaque achat)
	affordable: boolean, -- au moins une plaque ouverte et abordable
	leaHired: boolean,
	leaPadVisible: boolean, -- plaque « Embaucher Léa » présente
	queue: number, -- clients dans la file du guichet
	frontWait: number, -- secondes d'attente du 1er client (0 sans client)
	staffed: boolean, -- un employé tient le guichet
	-- Nouveau début (absents : ancien début, comportement d'avant) :
	newStart: boolean?,
	padsVisible: { [string]: boolean }?, -- plaques au sol présentes (identifiants)
	cafeAffordable: boolean?, -- plaque du café (CafeCrepes) présente et payable
	buvetteAffordable: boolean?, -- plaque de la buvette présente et payable
	boltPending: boolean?, -- réparation du téléski proposée (attribut HeritageBoltPending)
	welcomeOver: boolean?, -- attribut WelcomeOver (fin de l'accueil)
	archArrow: boolean?, -- flèche verte de l'arche à l'écran (UI/UpgradeArrows)
	-- DEC-163 (absents : pas de N11) :
	autoShare: boolean?, -- part automatique au guichet allumée (NewStartRules.AutoShare)
	lastServedAt: number?, -- même horloge que `now` : dernier client servi à la main (nil : aucun cette session)
	-- Test PS5 du 2026-12-12 (N9 dite sans plaque devant le joueur) : une plaque au sol VISIBLE, ouverte et payable à
	-- au plus PadNearStuds du joueur (MarcelRules.PadNearby). Absent : `affordable` (comportement d'avant).
	padNearby: boolean?,
}

-- Plaque au sol vue par le client (plan du monde, studs) pour MarcelRules.PadNearby.
export type NearPad = { position: Vector3, open: boolean, price: number, visible: boolean }

export type Memory = {
	lastAt: number?, -- dernière réplique dite
	said: { [string]: boolean }, -- répliques uniques déjà dites (M1, M5 du cycle, M6, M10)
	padsSeen: number, -- padsBought au dernier achat vu
	purchaseAt: number, -- moment du dernier achat vu (ou de la 1re lecture)
	idleIndex: number, -- 0 : prochain indice M2 ; 3 : M2 à M4 dits, silence jusqu'au prochain achat
	-- Nouveau début : plaques vues pendant la session, fin de l'accueil lue au 1er passage (nil : pas encore lue).
	padsSeenVisible: { [string]: boolean }?,
	welcomeOverAtStart: boolean?,
	-- DEC-163 : 1re lecture (repère de « aucun client servi » si le joueur n'a jamais servi) et dernier N11 dit.
	createdAt: number?,
	serveTipAt: number?,
}

local MarcelRules = {}

MarcelRules.GAP = 20 -- s entre deux répliques
MarcelRules.IDLE = 10 -- s sans achat avant un indice
MarcelRules.WAIT = 10 -- s d'attente d'un client avant M7
MarcelRules.QUEUE = 3 -- file à partir de laquelle M8
MarcelRules.EVENT_GAP = 6 -- s avant une réplique d'événement du nouveau début (la précédente a eu le temps d'être lue)
MarcelRules.SERVE_IDLE = 60 -- DEC-163 : s sans client servi à la main avant N11
MarcelRules.SERVE_REPEAT = 180 -- DEC-163 : s au moins entre deux N11
MarcelRules.SkiersPad = "Welcome1"
MarcelRules.PadNearStuds = 25 -- N9 « la plaque, juste devant toi » : 10 m au plus (World.StudsPerMeter = 2,5)

-- N9 : une plaque au sol visible, ouverte, payable avec `cents`, à au plus PadNearStuds (à plat) de `at` ?
function MarcelRules.PadNearby(at: Vector3?, pads: { NearPad }, cents: number): boolean
	if at == nil then
		return false
	end
	for _, pad in pads do
		local flat = Vector2.new(pad.position.X - at.X, pad.position.Z - at.Z)
		if pad.open and pad.visible and pad.price <= cents and flat.Magnitude <= MarcelRules.PadNearStuds then
			return true
		end
	end
	return false
end

local IDLE_LINES: { LineId } = { "M2", "M3", "M4" }

function MarcelRules.NewMemory(now: number, padsBought: number): Memory
	return { lastAt = nil, said = {}, padsSeen = padsBought, purchaseAt = now, idleIndex = 0, createdAt = now }
end

-- DEC-163 : N11 due maintenant ? (voir l'en-tête) ; ne marque rien.
function MarcelRules.ServeTipDue(input: Input, memory: Memory): boolean
	if input.autoShare ~= true or input.leaHired or input.staffed or input.queue < 1 then
		return false
	end
	if not (input.frontWait > MarcelRules.WAIT) then
		return false
	end
	local now = input.now
	local servedAt = input.lastServedAt or memory.createdAt or now
	if now - servedAt < MarcelRules.SERVE_IDLE then
		return false
	end
	local tipAt = memory.serveTipAt
	return tipAt == nil or now - tipAt >= MarcelRules.SERVE_REPEAT
end

-- Nouveau début : réplique d'événement due (nil : aucune) ; ne marque rien.
local function newStartEvent(input: Input, memory: Memory): LineId?
	local said = memory.said
	local seen = memory.padsSeenVisible or {}
	local visible = input.padsVisible or {}
	if not said.N2 and seen[MarcelRules.SkiersPad] and not visible[MarcelRules.SkiersPad] then
		return "N2"
	end
	if not said.N5 and input.boltPending == true then
		return "N5"
	end
	-- DEC-190 (16/12, textes des 5 premières minutes validés) : N3 (vieux café) et N7 (buvette) coupées : ambiance,
	-- aucune action, le bâtiment se voit.
	local overNow = input.welcomeOver == true and memory.welcomeOverAtStart == false
	if not said.N6 and overNow then
		return "N6"
	end
	if not said.N8 and said.N6 and input.archArrow == true then
		return "N8"
	end
	return nil
end

-- Réplique à dire maintenant (nil : rien) ; met `memory` à jour (achat vu, réplique dite).
function MarcelRules.Next(input: Input, memory: Memory): LineId?
	if input.newStart == true then
		return MarcelRules.NextNewStart(input, memory)
	end
	local now = input.now
	if input.padsBought ~= memory.padsSeen then
		memory.padsSeen = input.padsBought
		memory.purchaseAt = now
		memory.idleIndex = 0
		memory.said.M5 = nil
	end
	if input.blocked or not input.awakening or not input.openingDone then
		return nil
	end
	local last = memory.lastAt
	if last ~= nil and now - last < MarcelRules.GAP then
		return nil
	end
	local chosen: LineId? = nil
	if not memory.said.M1 then
		chosen = "M1"
	elseif not input.leaHired and input.queue >= 1 and not memory.said.M6 then
		chosen = "M6"
	elseif not input.leaHired and input.queue >= MarcelRules.QUEUE then
		chosen = "M8"
	elseif not input.leaHired and not input.staffed and input.queue >= 1 and input.frontWait > MarcelRules.WAIT then
		chosen = "M7"
	elseif input.leaPadVisible and not input.leaHired and not memory.said.M10 then
		chosen = "M10"
	elseif now - memory.purchaseAt >= MarcelRules.IDLE then
		if input.affordable then
			if memory.idleIndex < #IDLE_LINES then
				memory.idleIndex += 1
				chosen = IDLE_LINES[memory.idleIndex]
			end
		elseif not memory.said.M5 then
			chosen = "M5"
		end
	end
	if chosen then
		memory.lastAt = now
		memory.said[chosen] = true
	end
	return chosen
end

-- Nouveau début (voir l'en-tête). Appelée par Next quand `newStart` est vrai.
function MarcelRules.NextNewStart(input: Input, memory: Memory): LineId?
	local now = input.now
	if input.padsBought ~= memory.padsSeen then
		memory.padsSeen = input.padsBought
		memory.purchaseAt = now
		memory.idleIndex = 0
		memory.said.N9 = nil
		memory.said.N10 = nil
	end
	if memory.welcomeOverAtStart == nil then
		memory.welcomeOverAtStart = input.welcomeOver == true
	end
	-- Plaques vues pendant la session (une plaque qui disparaît après avoir été vue = achetée).
	local seen = memory.padsSeenVisible or {}
	memory.padsSeenVisible = seen
	local event = newStartEvent(input, memory)
	for id, shown in input.padsVisible or {} do
		if shown then
			seen[id] = true
		end
	end
	if input.blocked or not input.awakening or not input.openingDone then
		return nil
	end
	local last = memory.lastAt
	local since = if last == nil then math.huge else now - last
	local chosen: LineId? = nil
	if not memory.said.N1 then
		chosen = "N1"
	elseif not input.leaHired and input.queue >= 1 and not memory.said.N4 and since >= MarcelRules.EVENT_GAP then
		chosen = "N4"
	elseif event ~= nil and since >= MarcelRules.EVENT_GAP then
		chosen = event
	elseif since < MarcelRules.GAP then
		return nil
	elseif MarcelRules.ServeTipDue(input, memory) then
		chosen = "N11"
		memory.serveTipAt = now
	elseif not input.leaHired and input.queue >= MarcelRules.QUEUE then
		chosen = "M8"
	elseif not input.leaHired and not input.staffed and input.queue >= 1 and input.frontWait > MarcelRules.WAIT then
		chosen = "M7"
	elseif input.leaPadVisible and not input.leaHired and not memory.said.M10 then
		chosen = "M10"
	elseif now - memory.purchaseAt >= MarcelRules.IDLE then
		-- Test PS5 du 2026-12-12 : N9 seulement avec une plaque visible et payable tout près (padNearby) ; une plaque
		-- payable ailleurs : N10 (« Suis les empreintes bleues »).
		local near = if input.padNearby ~= nil then input.padNearby else input.affordable
		if near then
			if not memory.said.N9 then
				chosen = "N9"
			end
		end
		-- DEC-190 : N10 (« suis les empreintes bleues ») coupée : les empreintes se voient.
	end
	if chosen then
		memory.lastAt = now
		memory.said[chosen] = true
	end
	return chosen
end

return MarcelRules
