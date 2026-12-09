--!strict
-- Race (types) : contrats des descentes chronométrées (portes détectées par le serveur, médailles, records) (DEC-089 point 3, lot G1). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/Races (PROVISOIRES : aucune piste tant que les skis du joueur et les pistes du haut
-- n'existent pas). Règles : Utilities/RaceRules (lot G7). Service prévu : Services/RaceService (lot G7, drapeau
-- Config/Features.Races). Plan : docs/gemini/PLAN_INTEGRATION_V2.md §7.
--
-- Règles (rappel) :
-- - Départ détecté par le SERVEUR au passage du portique de départ (DEC-078) : aucune Remote de départ. Seule
--   intention : RaceCancel() (abandon).
-- - Portes en coordonnées LOCALES de la vallée (ValleyService.GetOriginCFrame) : chaque vallée a ses courses (D1).
-- - Passage testé sur le SEGMENT entre deux positions successives (une porte ne se rate pas à grande vitesse).
-- - Course invalidée : temps sous le minimum, pas impossible (téléportation, vitesse modifiée), session de plus de
--   Config/Races.MaxSessionSeconds, départ du joueur, mort, sortie de la vallée, montée dans la dameuse ou un siège.
-- - Prime : seulement à la 1re médaille de chaque niveau, par piste (payeur réservé "Race", prime) ; AUCUNE prime de
--   participation.

-- Médaille sauvegardée en entier : 0 = aucune, 1 = bronze, 2 = argent, 3 = or (index + 1 dans MedalList).
export type RaceMedal = "None" | "Bronze" | "Silver" | "Gold"

-- Porte en repère LOCAL de la vallée (studs) : segment au sol entre deux piquets `a` et `b`.
export type RaceGate = { a: Vector2, b: Vector2 }

-- Piste chronométrée (Config/Races.Tracks). id : SAUVEGARDÉ (clé de `races.tracks`), <= 8 caractères, jamais renommé.
-- medalMs : temps à battre (ms) pour bronze, argent, or (décroissants ; temps de référence mesuré en Play ×
-- Config/EconomyShop.Races.MedalFactors) ; minMs : temps minimum légitime (longueur / vitesse maximale des skis) ;
-- penaltyMs : pénalité par porte manquée. Primes : Config/EconomyShop.Races (1re médaille de chaque niveau).
export type RaceTrackSpec = {
	id: string,
	start: RaceGate,
	finish: RaceGate,
	gates: { RaceGate },
	minMs: number,
	penaltyMs: number,
	medalMs: { number },
}

-- Record d'une piste (sauvegardé). bestMs : meilleur temps VALIDE (0 = jamais finie) ; medal : meilleure médaille 0..3.
export type RaceRecord = { bestMs: number, medal: number }

-- Champ v16 `races` (propriétaire prévu : RaceService). tracks : identifiant de piste -> record ; finished : descentes
-- valides terminées (toutes pistes), entier borné.
export type RaceData = {
	tracks: { [string]: RaceRecord },
	finished: number,
}

-- Raison d'une course invalidée ou abandonnée (aucun temps, aucune prime).
export type RaceInvalid = "Cancelled" | "Timeout" | "TooFast" | "Teleport" | "Left" | "Vehicle" | "Died"

-- Résultat envoyé au client (Notice "RaceResult" : track, ms, medal, best, cents, reason). Affichage seulement.
export type RaceResult = {
	track: string,
	valid: boolean,
	ms: number, -- temps final (pénalités comprises), 0 si invalide
	missedGates: number,
	medal: number, -- médaille de CETTE descente 0..3
	best: boolean, -- nouveau record personnel
	cents: number, -- prime versée (1re médaille d'un niveau), 0 sinon
	reason: RaceInvalid?,
}

local MEDAL_LIST: { RaceMedal } = table.freeze({ "None", "Bronze", "Silver", "Gold" } :: { RaceMedal })
local MAX_MEDAL = 3

return table.freeze({
	MedalList = MEDAL_LIST,
	MaxMedal = MAX_MEDAL,
})
