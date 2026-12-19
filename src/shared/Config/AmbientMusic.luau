--!strict
-- AmbientMusic : les 4 musiques d'ambiance validées par le créateur (19/12) : jour, nuit, soir orange, soir violet. Propriétaire : lead-luau-developer.
--
-- Fichiers : assets/audio/candidats/ambiances-elevenlabs/{jour,nuit_version2,soir_orange_version2,soir_violet}_boucle.ogg
-- (≈ 115 s, boucles exactes, même niveau ≈ -17,7 LUFS).
-- Envoyées le 19/12 (accord du créateur). `id` vide : piste absente. Jour et nuit gardent alors l'ancienne piste ; un soir garde la musique du moment.

export type Moment = "Day" | "Night" | "Orange" | "Purple"

return table.freeze({
	Ids = table.freeze({
		Day = "rbxassetid://111839387850221",
		Night = "rbxassetid://99636707723380",
		Orange = "rbxassetid://100519446247507",
		Purple = "rbxassetid://123790280638976",
	}) :: { [Moment]: string },
	Volume = 0.12, -- avant le réglage « Musique » ; même niveau perçu que le thème du début (0,16 à -20,7 LUFS)
	EveningFade = 25, -- s : entrée et sortie d'un soir (créateur, 18/12), comme la lumière (Config/Evenings.Light)
	LoadWait = 10, -- s : piste pas chargée au bout de ce temps, l'ancienne musique revient (jamais de jeu muet)
})
