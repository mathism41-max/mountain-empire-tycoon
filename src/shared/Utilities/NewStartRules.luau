--!strict
-- NewStartRules : règles PURES du rythme du nouveau début (lot 1, NOUVEAU_DEBUT_ECONOMIE §2) : ancien déclencheur de la cinématique « L'héritage » au 2e client encaissé après la réparation du café (désactivé par DEC-145 : réparation jouée du téléski) ; prime HireFirst (lot 2, DEC-143) ; coup de pouce de l'ouverture (DEC-162, WelcomeBoost) ; part automatique au guichet (DEC-163, AutoShare) ; facteur permanent de dépense (accélération du 2026-12-12 soir, SpendFactor). Propriétaire : lead-luau-developer.
--
-- Valeurs : Config/EconomyNewStart.Cinematic (ServedAfter = 3 depuis DEC-163, LatestSecondsAfter = 40,
-- LatestSessionSeconds = 130).
-- Utilisé par Services/NewStartService seulement si Utilities/NewStartLayout.IsOn() ; testé par tests/unit/NewStart.spec.
-- Aucune Instance, aucune horloge lue ici (l'appelant passe `now`).

local EconomyNewStart = require(script.Parent.Parent.Config.EconomyNewStart)
local RenownTier = require(script.Parent.RenownTier)

export type CinematicInput = {
	seen: boolean, -- « L'héritage » déjà vue (profil) : jamais relancée
	awakening: boolean, -- phase « Réveil » (le début n'est pas fini)
	cafeAt: number?, -- secondes (horloge de l'appelant) de la réparation du café pendant cette session ; nil = pas encore
	servedSinceCafe: number, -- clients encaissés au guichet depuis la réparation
	now: number, -- même horloge que cafeAt
	playSeconds: number, -- temps de jeu cumulé (PlayerDataService.GetPlayTime)
}

export type CinematicReason = "Served" | "AfterCafe" | "Session"

local NewStartRules = {}

-- DEC-145 (2026-12-11, créateur : « je veux que la cinématique se déclenche lorsqu'on appuie sur R2 pour réparer le
-- téléski ») : déclencheur « Bolt » = réparation jouée (HeritageCinematic.Repair). « Served » = ancien déclencheur du
-- lot 1 (2e client après le café, 40 s, 2:10 : CinematicDue), DÉSACTIVÉ et gardé.
NewStartRules.CinematicTrigger = "Bolt" :: "Bolt" | "Served"

local CINE = EconomyNewStart.Cinematic

-- Faut-il lancer la cinématique maintenant ? (oui, raison) : au `ServedAfter`-ième client après le café ; au plus tard
-- `LatestSecondsAfter` s après le café ; et dans tous les cas à `LatestSessionSeconds` de jeu (garde-fou : 2:10).
function NewStartRules.CinematicDue(input: CinematicInput): (boolean, CinematicReason?)
	if input.seen or not input.awakening then
		return false, nil
	end
	local cafeAt = input.cafeAt
	if cafeAt ~= nil then
		if input.servedSinceCafe >= CINE.ServedAfter then
			return true, "Served"
		end
		if input.now - cafeAt >= CINE.LatestSecondsAfter then
			return true, "AfterCafe"
		end
	end
	if input.playSeconds >= CINE.LatestSessionSeconds then
		return true, "Session"
	end
	return false, nil
end

-- Déclenchement par les CLIENTS (NewStartService, à chaque encaissement et chaque seconde) : CinematicDue seulement si
-- le déclencheur est « Served » ; DEC-145 (« Bolt ») : jamais.
function NewStartRules.ClientTrigger(input: CinematicInput): (boolean, CinematicReason?)
	if NewStartRules.CinematicTrigger ~= "Served" then
		return false, nil
	end
	return NewStartRules.CinematicDue(input)
end

-- Prime HireFirst (DEC-143, « Embauche ta 1re employée ») : relue à chaque CrewChanged, qui part aussi à chaque
-- pastille d'un employé (CrewService.Train), pas seulement à l'embauche.
export type HireFirstInput = {
	awakening: boolean, -- phase « Réveil » (le début n'est pas fini)
	hiredNow: boolean, -- au moins un employé embauché maintenant
	hiredAtLoad: boolean?, -- au moins un employé embauché au chargement du profil ; nil = inconnu (refus prudent)
	completed: boolean, -- HireFirst déjà dans objectivesCompleted
	cafeOldRate: boolean?, -- lot 4 : prime du café versée 4 000 € (NewStartEconomy.CafePaidOldRate) : pas de HireFirst
}

-- QA 2026-12-11 (relecture des lots 1 et 2) : un profil qui avait DÉJÀ un employé au chargement ne reçoit jamais la
-- prime (sinon la 1re pastille de Léa versait +2 500 € à un ancien profil encore au Réveil).
-- Lot 4 (QA 2026-12-11 §3 point 1) : réservé aux nouveaux départs : un profil dont le café a été payé au tarif d'avant
-- (4 000 €) ne touche pas les +2 500 € (le total des primes reste 6 000 €).
function NewStartRules.HireFirstDue(input: HireFirstInput): boolean
	return input.awakening
		and input.hiredNow
		and input.hiredAtLoad == false
		and not input.completed
		and input.cafeOldRate ~= true
end

-- Ligne d'objectif « Embauche ta 1re employée » (attribut HireFirstGoal, lot 4) : "Done" réussi ; "Open" quand la
-- plaque de Léa est la plaque de chantier courante et que la prime est encore possible ; "" sinon.
export type HireFirstGoalInput = {
	completed: boolean,
	awakening: boolean,
	hiredAtLoad: boolean?,
	cafeOldRate: boolean,
	leaPadCurrent: boolean,
}

function NewStartRules.HireFirstGoal(input: HireFirstGoalInput): string
	if input.completed then
		return "Done"
	end
	if input.awakening and input.hiredAtLoad == false and not input.cafeOldRate and input.leaPadCurrent then
		return "Open"
	end
	return ""
end

-- ===== DEC-162 : coup de pouce de l'ouverture (NOUVEAU_DEBUT_ECONOMIE §12.1, §12.6) =====
-- Facteur sur la recette de chaque client (raison "Customer" : forfait, location, café, buvette), JAMAIS sur les primes
-- ni sur les recettes hors clients : BoostService le range dans le groupe des temporaires (max(Fête, boosts, coup de
-- pouce), jamais le produit), lu par VisitorService (env.counter.spendMultiplier, donc les gains par minute aussi) et par
-- la garde earnRate (compté comme le boost actif). Le pass ×2 Robux reste un facteur permanent à part (CustomerSpend).
-- Index = min(niveau de l'arche, 10) + 1 dans Config/EconomyNewStart.WelcomeBoost. 1 si le drapeau est éteint, si le
-- carnet est acheté (phase « FreeBuild » ; profil sans onboarding : 1 aussi) ou si la valeur est invalide (pas un
-- nombre, NaN, hors de [1, WELCOME_BOOST_MAX]).
local WELCOME_BOOST_MAX = 2 -- même borne que la Fête (Economy.Guards.SpendMax : jamais ×3)

export type WelcomeBoostInput = {
	on: boolean, -- Utilities/NewStartLayout.IsOn()
	notebook: boolean, -- carnet acheté (fin du Réveil)
	archLevel: number, -- RenownTier.ArchLevel(profil)
}

function NewStartRules.WelcomeBoost(input: WelcomeBoostInput): number
	if input.on ~= true or input.notebook ~= false then
		return 1
	end
	local level = input.archLevel
	if typeof(level) ~= "number" or level ~= level then
		return 1
	end
	local index = math.clamp(math.floor(level), 0, 10) + 1
	local value = EconomyNewStart.WelcomeBoost[index]
	if typeof(value) ~= "number" or value ~= value or value < 1 or value > WELCOME_BOOST_MAX then
		return 1
	end
	return value
end

-- Niveau de l'arche lu dans un profil (RenownTier.ArchLevel ; diagnostic MET_Debug).
function NewStartRules.ArchLevel(data: any): number
	return RenownTier.ArchLevel(data)
end

-- Même facteur lu dans un profil (PlayerData, `any` : module pur). Seule la phase « Awakening » (Réveil en cours)
-- l'allume ; tout autre état (carnet acheté, onboarding absent ou abîmé) rend 1.
function NewStartRules.WelcomeBoostOf(data: any, on: boolean): number
	local onboarding = if typeof(data) == "table" then data.onboarding else nil
	local awakening = typeof(onboarding) == "table" and onboarding.phase == "Awakening"
	if not on or not awakening then
		return 1
	end
	return NewStartRules.WelcomeBoost({ on = on, notebook = false, archLevel = RenownTier.ArchLevel(data) })
end

-- ===== DEC-163 : part automatique au guichet (NOUVEAU_DEBUT_ECONOMIE §13.1) =====
-- Part de la recette d'un client versée à son ARRIVÉE au guichet (Config/EconomyNewStart.AutoShare), le reste à
-- l'encaissement. nil (comportement d'avant : tout au service, pause des arrivées à 12 avant Léa) si le drapeau est
-- éteint ou si la valeur est invalide (pas un nombre, NaN, hors de [0, 1]). Lu par VisitorService (serveur, autorité)
-- et par l'interface (conseil de Marcel, affichage seulement). `share` : valeur à tester (défaut : la Config).
function NewStartRules.AutoShare(on: boolean, share: unknown?): number?
	local value = if share == nil then (EconomyNewStart :: any).AutoShare else share
	if on ~= true or typeof(value) ~= "number" or value ~= value or value < 0 or value > 1 then
		return nil
	end
	return value
end

-- ===== Accélération du 2026-12-12 soir (créateur : « ×2 après le carnet ») : facteur PERMANENT de dépense =====
-- Config/EconomyNewStart.SpendFactor : facteur sur la recette de chaque client (raison "Customer"), avant ET après le
-- carnet, en PRODUIT hors du groupe « le plus fort s'applique » (Fête, coup de pouce, pourboire, car doré par-dessus).
-- Lu par Services/CustomerSpend (Factor et Permanent) et par VisitorService (affichage des gains). 1 si le drapeau
-- NewStart est éteint ou si la valeur est invalide (pas un nombre, NaN, hors de [1, SPEND_FACTOR_MAX]).
-- `value` : valeur à tester (défaut : la Config).
local SPEND_FACTOR_MAX = 2

function NewStartRules.SpendFactor(on: boolean, value: unknown?): number
	local factor = if value == nil then (EconomyNewStart :: any).SpendFactor else value
	if on ~= true or typeof(factor) ~= "number" or factor ~= factor or factor < 1 or factor > SPEND_FACTOR_MAX then
		return 1
	end
	return factor
end

return table.freeze(NewStartRules)
