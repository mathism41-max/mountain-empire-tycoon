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

export type LineId = "M1" | "M2" | "M3" | "M4" | "M5" | "M6" | "M7" | "M8" | "M10"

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
}

export type Memory = {
	lastAt: number?, -- dernière réplique dite
	said: { [string]: boolean }, -- répliques uniques déjà dites (M1, M5 du cycle, M6, M10)
	padsSeen: number, -- padsBought au dernier achat vu
	purchaseAt: number, -- moment du dernier achat vu (ou de la 1re lecture)
	idleIndex: number, -- 0 : prochain indice M2 ; 3 : M2 à M4 dits, silence jusqu'au prochain achat
}

local MarcelRules = {}

MarcelRules.GAP = 20 -- s entre deux répliques
MarcelRules.IDLE = 10 -- s sans achat avant un indice
MarcelRules.WAIT = 10 -- s d'attente d'un client avant M7
MarcelRules.QUEUE = 3 -- file à partir de laquelle M8

local IDLE_LINES: { LineId } = { "M2", "M3", "M4" }

function MarcelRules.NewMemory(now: number, padsBought: number): Memory
	return { lastAt = nil, said = {}, padsSeen = padsBought, purchaseAt = now, idleIndex = 0 }
end

-- Réplique à dire maintenant (nil : rien) ; met `memory` à jour (achat vu, réplique dite).
function MarcelRules.Next(input: Input, memory: Memory): LineId?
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

return MarcelRules
