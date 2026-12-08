--!strict
-- RushRules : règles PURES du boost gratuit « Coup de feu au guichet » (DEC-068, D11 : aucun Robux) : activation, attente, multiplicateur des achats des skieurs (jamais cumulé avec la Fête), attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/Guichet1208.spec. Appliqué par BoostService (horloge SERVEUR : os.time).
-- État en MÉMOIRE de session (jamais sauvegardé : au pire un joueur qui change de serveur le relance, soit 120 s à ×1,5).
--
-- Règles :
-- - Activation : refusée "Busy" tant qu'il est actif, "NotReady" pendant l'attente ; sinon actif `DurationSeconds`, puis
--   `CooldownSeconds` d'attente comptées depuis la FIN du boost.
-- - Multiplicateur appliqué aux achats des skieurs = max(Fête, Coup de feu), jamais leur produit, jamais plus de ×2
--   (Config/EconomyProgression : assertion « jamais ×3 »). Le hors ligne (OfflineService) divise par ce multiplicateur :
--   le Coup de feu est donc neutralisé comme la Fête.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)

type RushConfig = EconomyProgression.RushConfig

-- endsAt : fin du boost (os.time), 0 = jamais lancé ; readyAt : premier instant où il peut être relancé (0 = prêt).
export type RushState = { endsAt: number, readyAt: number }

local RushRules = {}

local DEFAULT = EconomyProgression.Rush

function RushRules.NewState(): RushState
	return { endsAt = 0, readyAt = 0 }
end

local function cfg(config: RushConfig?): RushConfig
	return config or DEFAULT
end

function RushRules.IsActive(state: RushState?, now: number): boolean
	return state ~= nil and state.endsAt > now
end

-- Secondes d'attente restantes avant de pouvoir le relancer (0 = prêt ; pendant le boost : attente + reste du boost).
function RushRules.WaitLeft(state: RushState?, now: number): number
	if state == nil then
		return 0
	end
	return math.max(0, state.readyAt - now)
end

-- Activation : (accepté, refus, nouvel état, fin). L'état d'entrée n'est pas modifié. `now` invalide : "Invalid".
function RushRules.Activate(
	state: RushState?,
	now: number,
	config: RushConfig?
): (boolean, string?, RushState?, number?)
	if typeof(now) ~= "number" or now ~= now or now < 0 then
		return false, "Invalid", nil, nil
	end
	local c = cfg(config)
	if RushRules.IsActive(state, now) then
		return false, "Busy", nil, nil
	end
	if state ~= nil and state.readyAt > now then
		return false, "NotReady", nil, nil
	end
	local endsAt = now + c.DurationSeconds
	return true, nil, { endsAt = endsAt, readyAt = endsAt + c.CooldownSeconds }, endsAt
end

-- Multiplicateur de la dépense des clients : le plus fort de la Fête (`party`, 1 ou 2) et du Coup de feu (1 ou 1,5),
-- jamais leur produit ; borné à 1..Party.Multiplier (2).
function RushRules.SpendMultiplier(party: number, state: RushState?, now: number, config: RushConfig?): number
	local partyValue = if typeof(party) == "number" and party == party then party else 1
	local rush = if RushRules.IsActive(state, now) then cfg(config).Multiplier else 1
	return math.clamp(math.max(partyValue, rush), 1, EconomyProgression.Boosts.Party.Multiplier)
end

-- Attributs du joueur : fin du boost (0 = inactif) et instant où on peut le relancer (0 = prêt maintenant).
function RushRules.EndsAtAttribute(state: RushState?, now: number): number
	return if RushRules.IsActive(state, now) then (state :: RushState).endsAt else 0
end

function RushRules.ReadyAtAttribute(state: RushState?, now: number): number
	return if state ~= nil and state.readyAt > now then state.readyAt else 0
end

return table.freeze(RushRules)
