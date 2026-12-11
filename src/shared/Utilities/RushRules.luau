--!strict
-- RushRules : règles PURES du boost gratuit « Coup de feu au guichet » (DEC-068, D11 : aucun Robux) : activation, attente, multiplicateur des achats des skieurs (jamais cumulé avec la Fête), attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/Guichet1208.spec. Appliqué par BoostService (horloge SERVEUR : os.time).
-- État en MÉMOIRE du serveur (jamais sauvegardé, aucun champ de profil). SEC-02 (audit anti-triche du 2026-12-11) :
-- gardé par UserId au départ (CarryUntil) et rendu au retour sur ce serveur ; à l'arrivée, si le dernier instant de
-- présence lu au chargement (OfflineService.GetArrivalDepartedAt) date de moins de CooldownSeconds, le Coup de feu est
-- compté comme utilisé à cet instant (ArrivalGuard), sauf état exact de ce serveur (CarriedStateExact). Même règle que
-- SignatureService (cloche, levier).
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

-- ===== SEC-02 : changement de serveur =====

-- Secondes de jeu tolérées entre le départ noté par ce serveur et le dernier instant de présence relu au chargement
-- suivant (même valeur que SignatureRules.CarriedSlackSeconds).
RushRules.CarriedSlackSeconds = 2

local function validTime(value: unknown): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Instant (os.time) jusqu'auquel l'état d'un joueur parti est gardé en mémoire du serveur : fin du boost, fin de
-- l'attente, et au moins CooldownSeconds après le départ (un retour rapide reprend l'état exact au lieu de la garde).
function RushRules.CarryUntil(state: RushState?, leftAt: number, config: RushConfig?): number
	local at = if validTime(leftAt) then leftAt else 0
	local keep = at + cfg(config).CooldownSeconds
	if state == nil then
		return keep
	end
	return math.max(state.endsAt, state.readyAt, keep)
end

-- État gardé par CE serveur (départ à `leftAt`) : exact si le joueur n'a joué nulle part depuis (dernier instant de
-- présence lu au chargement <= leftAt + CarriedSlackSeconds). Entrées absentes ou invalides : exact (la garde les
-- ignorerait de toute façon).
function RushRules.CarriedStateExact(leftAt: number, departedAt: number?): boolean
	if not validTime(leftAt) or not validTime(departedAt) or (departedAt :: number) <= 0 then
		return true
	end
	return (departedAt :: number) <= leftAt + RushRules.CarriedSlackSeconds
end

-- Garde d'arrivée (SEC-02) : `departedAt` = `away.departedAt` LU AU CHARGEMENT (dernier instant de présence sur le
-- serveur précédent, horloge serveur ; 0 = inconnu). S'il date de moins de CooldownSeconds, on suppose le pire : le
-- Coup de feu a tourné jusqu'au départ, donc il est fini (endsAt ramené au départ au plus tard) et l'attente court
-- jusqu'à départ + CooldownSeconds. Ne fait qu'AVANCER l'attente (max avec l'état reçu) ; ne crée jamais de boost.
-- Un départ dans le futur (horloges de deux serveurs) compte comme « maintenant ». Renvoie un état NEUF (ou nil).
function RushRules.ArrivalGuard(
	state: RushState?,
	departedAt: number?,
	now: number,
	config: RushConfig?
): (RushState?, boolean)
	local copy: RushState? = if state then { endsAt = state.endsAt, readyAt = state.readyAt } else nil
	if not validTime(now) or not validTime(departedAt) or (departedAt :: number) <= 0 then
		return copy, false
	end
	local c = cfg(config)
	local at = math.min(departedAt :: number, now)
	if now - at >= c.CooldownSeconds then
		return copy, false
	end
	local out: RushState = copy or RushRules.NewState()
	out.endsAt = math.min(out.endsAt, at)
	out.readyAt = math.max(out.readyAt, at + c.CooldownSeconds)
	return out, true
end

return table.freeze(RushRules)
