--!strict
-- PartyMoment : musique de la Fête ×2 (créateur, 18/12 : sa propre musique, celle du jeu se coupe ; version A, piano seul). Propriétaire : lead-luau-developer.
--
-- Fichier : assets/audio/candidats/fete-elevenlabs/fete_boucle.ogg (32 s, boucle exacte, tools/audio/fete_final.py).
-- `id` vide : pas encore envoyé sur Roblox, la musique du jeu continue comme avant.

export type Music = {
	id: string,
	volume: number, -- avant le réglage « Musique » du joueur
	fadeIn: number, -- s : entre sur l'impact du lancement
	fadeOut: number, -- s : s'efface à la fin, pendant que la musique du jeu revient
	loadWait: number, -- s : pas chargée au bout de ce temps, la musique du jeu revient
}

return table.freeze({
	Music = table.freeze({
		id = "rbxassetid://130346521983334",
		volume = 0.34,
		fadeIn = 0.15,
		fadeOut = 3,
		loadWait = 6,
	}) :: Music,
})
