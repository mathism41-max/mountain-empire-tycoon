--!strict
-- Heritage (types) : contrats des vestiges d'Émile dans la vallée du joueur (identifiants sauvegardés, états, forme de sauvegarde). Propriétaire : lead-luau-developer.
-- Module PUR. Catalogue et positions : Config/Heritage. Règles : Utilities/HeritageRules. Serveur : HeritageService.
-- Références : D13 (DEC-028), DEC-030 (plan validé), DEC-031 (buvette, télésiège), GDD v1.4 §11.1,
-- docs/narrative/CHAPITRE_01_HERITAGE.md §7, docs/TechnicalArchitecture.md §8 terdecies.

-- Identifiants SAUVEGARDÉS (profile.Data.heritage) : ne jamais renommer. Noms neutres (bible §12).
--   Buvette      : vieille buvette d'Émile (ex-« refuge » du décor), réparable en café niv. 1 à sa place fixe
--   OldChairlift : vieux télésiège d'Émile (ruine ; réparé au chapitre 3, alpha)
--   OldStation   : gare historique (lieu de l'histoire, jamais dégagée)
--   ClosedSign   : panneau « STATION FERMÉE », retourné à l'ouverture (jamais dégagé)
--   Fence        : vieille clôture (décor, dégageable)
--   OldSignGreen / OldSignBlue / OldSignRed : vieux panneaux de piste de la mission secrète 1.S (dégageables)
--   StationSign  : grand portique « STATION DE STEVE » de l'entrée (décision du créateur, 2026-12-10 : vestige à
--                  retirer comme la clôture ; une fois retiré, le panneau d'accueil porte le nom du joueur)
export type VestigeId =
	"Buvette"
	| "OldChairlift"
	| "OldStation"
	| "ClosedSign"
	| "Fence"
	| "OldSignGreen"
	| "OldSignBlue"
	| "OldSignRed"
	| "StationSign"

-- État d'un vestige : Ruin (départ), Repaired (devenu un objet de station : la buvette réparée = un café), Cleared
-- (dégagé : gratuit, remboursé 0 €, irréversible au chapitre 1).
export type VestigeState = "Ruin" | "Repaired" | "Cleared"

-- Rôle (modèle greybox, règles) d'un vestige.
-- Gateway : portique de l'entrée, DESSINÉ PAR LE CLIENT (Controllers/StartKitController : modèle de l'Art, réveil
-- lettre par lettre) ; le serveur ne pose aucun modèle pour lui (VestigeSpec.clientDrawn).
export type VestigeRole = "Buvette" | "Chairlift" | "Station" | "ClosedSign" | "Fence" | "TrailSign" | "Gateway"

-- Sauvegarde (schéma v7, champ de HeritageService) : identifiant -> nombre entier.
--   absent ou 0 : Ruin ; -1 : Cleared ; 1..Limits.MaxId : Repaired, identifiant de l'objet de station qui le remplace
--   (la buvette réparée est le café d'identifiant N ; démolir ce café la remet en ruine).
-- Les positions ne sont JAMAIS sauvegardées (Config/Heritage : terrain fixe, D2).
export type SavedStates = { [string]: number }

local Heritage = {}

Heritage.RUIN = 0
Heritage.CLEARED = -1

Heritage.States = table.freeze({ Ruin = true, Repaired = true, Cleared = true }) :: { [string]: boolean }

return table.freeze(Heritage)
