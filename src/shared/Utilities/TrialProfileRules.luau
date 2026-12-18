--!strict
-- TrialProfileRules : décisions PURES du profil d'essai de Studio (MET_Debug « TrialProfile ») et garde-fou du reset du nouveau début. Propriétaire : lead-luau-developer.
--
-- Demande du Studio Director (2026-12-11) : MET_Debug « NewStart », true, true effaçait le VRAI profil DEV du créateur
-- (clé player_<UserId> de MET_PlayerData_DEV ; il a déjà fallu le restaurer une fois). Désormais :
-- - « TrialProfile », true (Studio ET store _DEV ou en mémoire) : un repère trialmode_<UserId> est écrit dans le MÊME
--   store de test (numéro d'essai + 1), puis le joueur est déconnecté : son départ sauvegarde le profil en cours et
--   relâche son verrou (chemin de départ habituel). Au Play suivant, PlayerDataService lit le repère AU CHARGEMENT et
--   charge la clé trial_<UserId>_<n>, jamais utilisée : exactement le chemin d'un joueur neuf. La clé player_<UserId>
--   n'est ni lue ni écrite tant que le repère est allumé (son champ session reste nil).
-- - « TrialProfile », false : repère éteint, déconnexion si un essai est en cours ; au Play suivant, le vrai profil.
-- - Le reset de « NewStart » REFUSE d'agir tant que la session n'est pas un profil d'essai (CheckNewStartReset).
-- Pourquoi une déconnexion et pas un échange en direct : 41 services construisent leur état au chargement
-- (ProfileLoaded) et ne savent que le remettre à neuf ; seul un vrai chargement donne un état propre (même raison que
-- le « relancer Play » de ResetProfile).
--
-- Aucun service, aucune horloge : tout est passé par l'appelant (spec tests/unit/TrialProfile.spec).

local TrialProfileRules = {}

-- Préfixe des clés des vrais profils (PlayerDataService.KEY_PREFIX).
TrialProfileRules.RealKeyPrefix = "player_"
TrialProfileRules.TrialKeyPrefix = "trial_"
TrialProfileRules.MarkerKeyPrefix = "trialmode_"
-- Numéro d'essai borné (repère abîmé : on repart de 0 au lieu d'une clé absurde).
TrialProfileRules.MaxGeneration = 1_000_000

TrialProfileRules.KickEnter = "Profil d'essai prêt (neuf, séparé de ton vrai profil). "
	.. "Arrête Play puis relance-le pour jouer dessus."
TrialProfileRules.KickReopen = "Ancien essai prêt. Arrête Play puis relance-le pour le retrouver."
TrialProfileRules.KickExit = "Profil d'essai fermé. Ton vrai profil est intact : arrête Play puis relance-le "
	.. "pour le retrouver."

export type Marker = {
	on: boolean,
	n: number, -- numéro du dernier essai ouvert (clé trial_<UserId>_<n>)
	at: number, -- os.time() de la dernière écriture
	top: number?, -- plus grand numéro déjà ouvert (absent : n) ; posé par un retour à un ancien essai
}

-- Contexte d'une décision (lu par l'appelant au moment de la commande).
export type Context = {
	isStudio: boolean, -- RunService:IsStudio()
	storeAllowed: boolean, -- PlayerDataService.CanResetProfile() (store _DEV ou en mémoire)
	loaded: boolean, -- profil chargé (GetProfile ~= nil)
	trial: boolean, -- la session en cours est un profil d'essai
	userId: number,
}

function TrialProfileRules.RealKey(userId: number): string
	return TrialProfileRules.RealKeyPrefix .. tostring(userId)
end

function TrialProfileRules.TrialKey(userId: number, n: number): string
	return `{TrialProfileRules.TrialKeyPrefix}{userId}_{n}`
end

function TrialProfileRules.MarkerKey(userId: number): string
	return TrialProfileRules.MarkerKeyPrefix .. tostring(userId)
end

-- Repère lu dans le store (valeur quelconque, éventuellement abîmée) -> repère propre (éteint par défaut).
function TrialProfileRules.ParseMarker(value: unknown): Marker
	local marker: Marker = { on = false, n = 0, at = 0 }
	if typeof(value) ~= "table" then
		return marker
	end
	local raw = value :: { [string]: unknown }
	local n = raw.n
	if typeof(n) == "number" and n == n and n >= 0 and n <= TrialProfileRules.MaxGeneration and math.floor(n) == n then
		marker.n = n
	end
	local at = raw.at
	if typeof(at) == "number" and at == at and at >= 0 and at < math.huge then
		marker.at = at
	end
	local top = raw.top
	if
		typeof(top) == "number"
		and top == top
		and top > marker.n
		and top <= TrialProfileRules.MaxGeneration
		and math.floor(top) == top
	then
		marker.top = top
	end
	marker.on = raw.on == true and marker.n > 0
	return marker
end

-- Repère à écrire : allumer ouvre TOUJOURS un nouvel essai (n + 1, clé jamais utilisée = profil neuf) ; éteindre
-- garde le numéro (le prochain essai ne réutilise pas une ancienne clé).
function TrialProfileRules.NextMarker(current: unknown, on: boolean, now: number): Marker
	local previous = TrialProfileRules.ParseMarker(current)
	if not on then
		return { on = false, n = previous.n, at = now, top = previous.top }
	end
	local last = previous.top or previous.n
	return { on = true, n = if last >= TrialProfileRules.MaxGeneration then 1 else last + 1, at = now }
end

-- « TrialProfile », <numéro> (2026-12-18, accord du créateur) : rouvre un essai DÉJÀ ouvert (1 .. plus grand numéro). Le
-- plus grand numéro est gardé dans `top` : le prochain essai neuf prend toujours une clé jamais utilisée. nil : refusé.
function TrialProfileRules.ReopenMarker(current: unknown, n: number, now: number): Marker?
	local previous = TrialProfileRules.ParseMarker(current)
	local last = previous.top or previous.n
	if n ~= n or n < 1 or n > last or math.floor(n) ~= n then
		return nil
	end
	return { on = true, n = n, at = now, top = if last > n then last else nil }
end

-- Clé à charger pour ce joueur. Le repère n'est suivi QU'EN Studio ET sur un store de test ou en mémoire : ailleurs (place
-- publiée), toujours le vrai profil, quel que soit le contenu du store.
function TrialProfileRules.LoadKey(
	userId: number,
	marker: unknown,
	isStudio: boolean,
	storeAllowed: boolean
): (string, boolean)
	if not isStudio or not storeAllowed then
		return TrialProfileRules.RealKey(userId), false
	end
	local parsed = TrialProfileRules.ParseMarker(marker)
	if not parsed.on then
		return TrialProfileRules.RealKey(userId), false
	end
	return TrialProfileRules.TrialKey(userId, parsed.n), true
end

-- Conditions communes : Studio, store de test, profil chargé. Renvoie un message d'erreur ou nil.
local function baseRefusal(ctx: Context): string?
	if not ctx.isStudio then
		return "refusé : Studio seulement"
	end
	if not ctx.storeAllowed then
		return "refusé : store _DEV ou en mémoire seulement"
	end
	if not ctx.loaded then
		return "profil non chargé"
	end
	return nil
end

-- « TrialProfile », true / false : permis ?
function TrialProfileRules.CheckSwitch(ctx: Context): (boolean, string?)
	local refusal = baseRefusal(ctx)
	if refusal ~= nil then
		return false, refusal
	end
	return true, nil
end

-- Reset du nouveau début (« NewStart », on, true) : permis SEULEMENT sur un profil d'essai. Sur le vrai profil : refus
-- avec un message qui dit quoi faire ; rien n'est effacé.
function TrialProfileRules.CheckNewStartReset(ctx: Context): (boolean, string?)
	local refusal = baseRefusal(ctx)
	if refusal ~= nil then
		return false, refusal
	end
	if not ctx.trial then
		return false,
			`refusé : le reset effacerait ton VRAI profil ({TrialProfileRules.RealKey(ctx.userId)}). `
				.. `Lance d'abord MET_Debug:Invoke("TrialProfile", true), relance Play (profil d'essai neuf), `
				.. `ou utilise NewStart sans reset.`
	end
	return true, nil
end

return table.freeze(TrialProfileRules)
