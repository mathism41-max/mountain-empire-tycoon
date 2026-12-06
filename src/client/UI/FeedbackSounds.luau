--!strict
-- FeedbackSounds : identifiants des sons courts de la sensation de jeu (DEC-020). Propriétaire : ui-ux.
-- À REMPLIR PAR LE PROPRIÉTAIRE après import (Toolbox > Audio, sons gratuits de Roblox, ou sons originaux importés).
-- Format : "rbxassetid://123456789". Une chaîne vide = pas de son pour cet événement (aucune erreur).
-- Recherches conseillées et durée visée par son : docs/ui/GAME_FEEL.md §4. Un son ne doit jamais dépasser 2 s.

return table.freeze({
	Tick = "", -- fanion ou gare posé (étape locale), ≤ 0,15 s
	Place = "", -- pose offerte acceptée (toc feutré dans la neige), ≤ 0,4 s
	Purchase = "", -- pose payante acceptée (toc + petite caisse), ≤ 0,6 s
	Refuse = "", -- refus doux (deux notes graves descendantes), ≤ 0,4 s
	Remove = "", -- démolition remboursée (souffle de poudreuse + pièces), ≤ 0,7 s
	Upgrade = "", -- amélioration (arpège montant de 3 notes), ≤ 0,8 s
	Reward = "", -- prime d'objectif (carillon 2 notes + pièces), ≤ 1 s
	Star = "", -- nouvelle étoile (cloches, courte fanfare), ≤ 1,5 s
	Gift = "", -- cadeau reçu (grelots), ≤ 0,8 s
	Coin = "", -- revenu d'un client (petite pièce, très discret), ≤ 0,2 s
	StationOpen = "", -- station ouverte (cloche de remontée), ≤ 2 s
	UiConfirm = "", -- interface : valider, ≤ 0,1 s
	UiBack = "", -- interface : retour, ≤ 0,1 s
})
