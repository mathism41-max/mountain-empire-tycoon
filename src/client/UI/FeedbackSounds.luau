--!strict
-- FeedbackSounds : identifiants des sons courts de la sensation de jeu (DEC-020). Propriétaire : ui-ux.
-- Clés du prototype : À REMPLIR PAR LE PROPRIÉTAIRE après import (Toolbox > Audio, sons gratuits de Roblox, ou sons originaux importés).
-- Format : "rbxassetid://123456789". Une chaîne vide = pas de son pour cet événement (aucune erreur).
-- Recherches conseillées et durée visée par son : docs/ui/GAME_FEEL.md §4. Un son ne doit jamais dépasser 2 s.
-- `Tuning` (clé réservée, pas un son) : réglage PAR CLÉ d'un son réutilisé sous plusieurs clés, pour les distinguer à
-- l'oreille. volume = facteur (1 = volume de l'événement) ; pitch = hauteur de base (PlaybackSpeed, 1 = normale,
-- multipliée par la hauteur de l'événement puis bornée 0,5..2). Lu par UI/Feedback et Cinematic/SequencePlayer ;
-- clé absente = { volume = 1, pitch = 1 }.

export type Tuning = { volume: number, pitch: number }

-- 2026-12-07 (Studio Director) : PadAppear, PadReady et GuideHint reprennent le ding de PlaceBeauty100 (aucun son
-- nouveau), réglés pour se distinguer ; NON ÉCOUTÉS en jeu (à valider à l'oreille par le propriétaire).
local TUNING: { [string]: Tuning } = {
	PadAppear = table.freeze({ volume = 0.8, pitch = 1.0 }), -- ding franc, hauteur d'origine
	PadReady = table.freeze({ volume = 0.6, pitch = 1.25 }), -- un peu plus aigu, plus léger
	GuideHint = table.freeze({ volume = 0.4, pitch = 0.85 }), -- plus doux et plus grave
}

return table.freeze({
	Tuning = table.freeze(TUNING),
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
	-- Phase 3 : sons de la bibliothèque gratuite de Roblox (Creator Store, créateurs « Roblox » et « ProSoundEffects »,
	-- prix 0), rien à importer. Identifiants relevés le 2026-12-06 par la recherche du Creator Store ; NON ÉCOUTÉS en jeu
	-- (à valider à l'oreille par le propriétaire ; une chaîne vide coupe le son sans erreur).
	GroomDone = "rbxassetid://15675043410", -- « Roblox_UI_Tonal_Stinger » (Roblox, ≈ 1 s) : piste damée
	Recolor = "rbxassetid://17208402198", -- « Roblox GUI - Spraypaint » (Roblox, ≈ 1 s) : couleurs appliquées
	PlaceBeauty100 = "rbxassetid://9126073001", -- « Synth Sparkle Tone High Pitch Bell Tone Ding » (ProSoundEffects, ≈ 1 s)
	-- Refonte (docs/ui/REFONTE_UI.md §11) : clés « neuves ». Choix à faire dans la bibliothèque gratuite de Roblox
	-- (tâche A5, famille bois, neige, cloches, grelots) ; vide = silence, aucune erreur. Aucun envoi de son par l'ui-ux.
	-- LevelUp : provisoire, reprend le « Roblox_UI_Tonal_Stinger » déjà relevé (non écouté) en attendant la tâche A5.
	LevelUp = "rbxassetid://15675043410", -- passage de niveau : carillon montant + souffle, ≤ 1,2 s
	Serve = "", -- encaisser un client : caisse courte + pièce, ≤ 0,3 s (hauteur réglée par le jeu)
	PadAppear = "rbxassetid://9126073001", -- nouveau bouton au sol (ding repris, Tuning), ≤ 0,6 s
	PadReady = "rbxassetid://9126073001", -- bouton abordable (ding repris, Tuning), ≤ 0,5 s
	PadHold = "", -- maintien sur un bouton > 50 € : ton qui monte, 0,5 s
	BuildRise = "", -- l'objet sort de la neige : 3 coups de marteau + neige + ding, ≤ 2,5 s
	Hire = "", -- embauche : porte + petite fanfare de 3 notes, ≤ 1,2 s
	BoostOn = "", -- boost activé : souffle montant + scintillement, ≤ 0,8 s
	BoostOff = "", -- boost terminé : note descendante douce, ≤ 0,6 s
	SkillUnlock = "", -- compétence : carillon de verre + souffle, ≤ 0,8 s
	DailyOpen = "", -- fenêtre du cadeau : glissement de bois + grelots, ≤ 0,8 s
	BoostGet = "", -- boost reçu : scintillement montant, ≤ 0,6 s
	GuideHint = "rbxassetid://9126073001", -- indice de guidage (ding repris, Tuning), ≤ 0,5 s
	UiMove = "", -- sélection déplacée : tic très léger, ≤ 0,05 s
	UiTab = "", -- onglet : page de carnet qui tourne, ≤ 0,3 s
	UiOpen = "", -- fenêtre ouverte : bois qui glisse, ≤ 0,3 s
	UiClose = "", -- fenêtre fermée : bois qui se pose, ≤ 0,3 s
})
