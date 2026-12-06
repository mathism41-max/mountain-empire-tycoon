--!strict
-- Deployment : listes blanches des places (store de production, store _DEV ou données désactivées). Propriétaire : lead-luau-developer.
-- Règle « fermé par défaut » (docs/TECHNICAL_ARCHITECTURE.md §5), appliquée par PlayerDataService.Init :
--   - Studio (RunService:IsStudio())         -> TOUJOURS "PlayerData_v1_DEV", quelles que soient ces listes ;
--   - game.PlaceId dans ProductionPlaceIds    -> "PlayerData_v1" (production) ;
--   - game.PlaceId dans TestPlaceIds          -> "PlayerData_v1_DEV" (places de test publiées) ;
--   - toute autre place                       -> AUCUN store : données désactivées, chaque joueur est expulsé
--                                                avec un message clair, aucune lecture ni écriture.
-- Un même PlaceId ne doit jamais figurer dans les deux listes (refusé au démarrage : données désactivées).
-- Ajout d'un PlaceId : uniquement sur décision du Studio Director (checklist de publication, §5).

export type DeploymentConfig = {
	ProductionPlaceIds: { [number]: boolean },
	TestPlaceIds: { [number]: boolean },
}

local Deployment: DeploymentConfig = table.freeze({
	-- Vide en phase 1 : aucune place de production n'existe encore. Format : [123456789] = true.
	ProductionPlaceIds = table.freeze({}),
	-- Places de test publiées (tests du verrou entre serveurs, QA). Vide en phase 1.
	TestPlaceIds = table.freeze({}),
})

return Deployment
