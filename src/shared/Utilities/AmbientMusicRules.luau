--!strict
-- AmbientMusicRules : quelle musique d'ambiance jouer, calcul PUR (créateur, 19/12). Propriétaire : lead-luau-developer.
--
-- Un soir orange ou violet passe avant le jour et la nuit, seulement si sa piste est utilisable. Sinon jour ou nuit.

local AmbientMusic = require(script.Parent.Parent.Config.AmbientMusic)

type Moment = AmbientMusic.Moment

local AmbientMusicRules = {}

-- `usable` : pistes envoyées et qui se chargent.
function AmbientMusicRules.Pick(evening: unknown, phase: unknown, usable: { [Moment]: boolean }): Moment
	if evening == "Orange" and usable.Orange then
		return "Orange"
	elseif evening == "Purple" and usable.Purple then
		return "Purple"
	end
	return if phase == "Night" then "Night" else "Day"
end

-- Durée du fondu : entrée ou sortie d'un soir, sinon nil (fondu habituel).
function AmbientMusicRules.Fade(from: string, to: string): number?
	local evening = from == "Orange" or from == "Purple" or to == "Orange" or to == "Purple"
	return if evening then AmbientMusic.EveningFade else nil
end

return AmbientMusicRules
