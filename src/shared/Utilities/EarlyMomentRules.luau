--!strict
-- EarlyMomentRules : règles PURES des deux moments uniques des 30 premières minutes (coffre offert par Marcel, DEC-111 n° 8 ; navette « waouh », DEC-110 n° 6) : drapeau sauvegardé, moment dû maintenant. Propriétaire : lead-luau-developer.
-- Aucune Instance, aucun service : testé par tests/unit/EarlyMoments.spec. Valeurs : Config/EarlyMoments.
--
-- Drapeau sauvegardé : onboarding.moments (clé disque `mo`, Utilities/RefonteSave ; absent = 0) : bit 1 = coffre donné,
-- bit 2 = navette arrivée. Un bit n'est posé qu'APRÈS le succès du moment (coffre de bienvenue ouvert, DEC-130 §2 ; groupe accepté) : un
-- joueur qui part avant le reçoit à sa reconnexion ; un moment réussi n'est jamais rejoué.
--
-- Moment dû (Due), dans l'ordre :
-- 1. jamais pendant les SettleSeconds premières secondes de la session ;
-- 2. jamais pendant la grande réparation : accueil fini, et « L'héritage » vu depuis CalmAfterHeritageSeconds (ou
--    jamais vu mais carnet atteint : profil d'avant la cinématique) ;
-- 3. jamais à moins de MinGapSeconds de jeu du moment précédent de la session ;
-- 4. coffre : à partir de Chest.AtSeconds de jeu cumulé, coffres allumés ; sinon il attend (aucun bit posé) ;
-- 5. navette : de Shuttle.AtSeconds à Shuttle.LatestSeconds de jeu, après le carnet (hors Réveil) ; le coffre passe
--    d'abord s'il est dû au même moment.

local EarlyMoments = require(script.Parent.Parent.Config.EarlyMoments)

export type Moment = "Chest" | "Shuttle"

export type Input = {
	played: number, -- temps de jeu cumulé (s)
	sessionSeconds: number, -- secondes depuis le chargement du profil (cette session)
	flags: number?, -- onboarding.moments
	welcomeOver: boolean, -- WelcomeService.IsOver
	awakening: boolean, -- Réveil en cours (avant le carnet)
	heritageSeenAt: number?, -- os.time() de « L'héritage » vu (nil : pas encore)
	now: number, -- os.time()
	chestsOn: boolean, -- coffres allumés pour ce joueur (FeatureGate « Chests ») ET pas d'échec récent (réserve pleine) :
	-- faux, le coffre attend sans retenir la navette
	lastMomentPlayed: number?, -- temps de jeu du moment précédent de CETTE session (nil : aucun)
	chestLost: boolean?, -- bit « coffre donné » posé sans coffre ouvert (EarlyMomentRules.ChestLost) : rendu une fois
}

local EarlyMomentRules = {}

EarlyMomentRules.ChestBit = 1
EarlyMomentRules.ShuttleBit = 2
EarlyMomentRules.MaxEncoded = 3

local BITS: { [Moment]: number } = table.freeze({ Chest = 1, Shuttle = 2 })

-- Drapeau assaini : entier 0..MaxEncoded (nil, NaN, négatif, fraction, hors bornes -> borné).
function EarlyMomentRules.Clean(flags: unknown): number
	if typeof(flags) ~= "number" or flags ~= flags then
		return 0
	end
	return math.clamp(math.floor(flags), 0, EarlyMomentRules.MaxEncoded)
end

function EarlyMomentRules.Has(flags: unknown, moment: Moment): boolean
	return bit32.btest(EarlyMomentRules.Clean(flags), BITS[moment])
end

-- Drapeau avec le moment marqué fait (idempotent).
function EarlyMomentRules.With(flags: unknown, moment: Moment): number
	return bit32.bor(EarlyMomentRules.Clean(flags), BITS[moment])
end

-- Grande réparation et sa cinématique finies depuis assez longtemps ?
function EarlyMomentRules.Calm(input: Input): boolean
	if not input.welcomeOver then
		return false
	end
	local seenAt = input.heritageSeenAt
	if seenAt == nil then
		return not input.awakening -- profil d'avant la cinématique : le carnet prouve que la réparation est faite
	end
	return input.now - seenAt >= EarlyMoments.CalmAfterHeritageSeconds
end

-- Moment à lancer maintenant (nil : rien).
function EarlyMomentRules.Due(input: Input): Moment?
	local played = input.played
	if typeof(played) ~= "number" or played ~= played then
		return nil
	end
	if input.sessionSeconds < EarlyMoments.SettleSeconds or not EarlyMomentRules.Calm(input) then
		return nil
	end
	local last = input.lastMomentPlayed
	if last ~= nil and played - last < EarlyMoments.MinGapSeconds then
		return nil
	end
	local flags = EarlyMomentRules.Clean(input.flags)
	local chestOwed = not EarlyMomentRules.Has(flags, "Chest") or input.chestLost == true
	if input.chestsOn and chestOwed and played >= EarlyMoments.Chest.AtSeconds then
		return "Chest"
	end
	local shuttle = EarlyMoments.Shuttle
	if
		not EarlyMomentRules.Has(flags, "Shuttle")
		and not input.awakening
		and played >= shuttle.AtSeconds
		and played <= shuttle.LatestSeconds
	then
		return "Shuttle"
	end
	return nil
end

-- Coffre de bienvenue PERDU (test PS5 du 2026-12-14) ? Avant ce jour, une erreur pendant l'ouverture marquait le coffre
-- donné quand même (« au pire un coffre perdu, jamais doublé », QA D1). Un coffre de Marcel réellement ouvert écrit
-- toujours une entrée de genre `iceKind` ("Glow") dans l'historique des ouvertures (CollectionSave, HistoryMax entrées
-- au plus). Perdu = bit posé, AUCUNE entrée de ce genre, et historique pas plein (plein : une ouverture a pu en sortir,
-- on ne sait pas -> rien). Un coffre de glace du cadeau du jour compte aussi comme preuve : jamais de doublon, au pire
-- un coffre perdu non rendu. Le coffre rendu écrit une entrée "Glow" : la règle redevient fausse (idempotent).
function EarlyMomentRules.ChestLost(flags: unknown, history: unknown, historyMax: number, iceKind: string): boolean
	if not EarlyMomentRules.Has(flags, "Chest") or typeof(history) ~= "table" then
		return false
	end
	local count = 0
	for _, entry in history :: { any } do
		count += 1
		if typeof(entry) ~= "table" or entry.kind == iceKind then
			return false -- entrée illisible : prudence, rien n'est rendu
		end
	end
	return count < historyMax
end

-- ===== Client : rafale de caisse de la navette (affichage seulement) =====

EarlyMomentRules.RushDingsMax = 3 -- sons « caisse » au plus par encaissement regroupé (≈ 1 par seconde)
EarlyMomentRules.RushPitchStep = 0.025
EarlyMomentRules.RushPitchMax = 1.4

-- Nombre de « ding » pour un encaissement regroupé des employés de `count` clients (0 si invalide).
function EarlyMomentRules.RushDings(count: unknown): number
	if typeof(count) ~= "number" or count ~= count or count < 1 then
		return 0
	end
	return math.min(math.floor(count), EarlyMomentRules.RushDingsMax)
end

-- Hauteur du n-ième « ding » de la rafale (1 = normale), qui monte un peu puis plafonne.
function EarlyMomentRules.RushPitch(index: number): number
	local n = if index ~= index or index < 1 then 1 else math.floor(index)
	return math.min(1 + (n - 1) * EarlyMomentRules.RushPitchStep, EarlyMomentRules.RushPitchMax)
end

-- ===== Client : musique de la navette (DEC-110 n° 6, affichage seulement) =====

-- "Track" : la piste entraînante remplace l'ambiance ; "Swell" : l'ambiance monte doucement ; "None" : rien.
export type RushMusicMode = "Track" | "Swell" | "None"

-- Mode de la musique de la navette. `musicFactor` = réglage « Musique » du joueur (0..1) : 0 (ou invalide) -> rien.
-- « Réduire les mouvements » (`reduced`) ou piste absente : pas de changement de piste, seulement la montée douce.
function EarlyMomentRules.RushMusicMode(musicFactor: number, reduced: boolean, trackId: string): RushMusicMode
	if typeof(musicFactor) ~= "number" or musicFactor ~= musicFactor or musicFactor <= 0 then
		return "None"
	end
	if reduced or trackId == "" then
		return "Swell"
	end
	return "Track"
end

-- Secondes pendant lesquelles la musique de la navette est tenue avant son fondu de sortie (FadeOutSeconds) :
-- rafale + ExtraSeconds, au plus la longueur de la piste (`trackLength`, 0 ou invalide : inconnue), pour que le
-- fondu de sortie finisse avec la piste. Jamais moins que le fondu d'entrée.
function EarlyMomentRules.RushMusicHold(trackLength: unknown): number
	local music = EarlyMoments.Shuttle.Music
	local window = EarlyMoments.Shuttle.RushSeconds + music.ExtraSeconds
	if typeof(trackLength) == "number" and trackLength == trackLength and trackLength > 0 then
		window = math.min(window, trackLength)
	end
	return math.max(window - music.FadeOutSeconds, music.FadeInSeconds)
end

return EarlyMomentRules
