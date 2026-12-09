--!strict
-- Deployment : noms du store joueur et listes blanches des places (production, test, ou données désactivées). Propriétaire : lead-luau-developer.
-- Règle « fermé par défaut » (docs/TechnicalArchitecture.md §5), appliquée par PlayerDataService.Init :
--   - Studio (RunService:IsStudio())         -> TOUJOURS "MET_PlayerData_DEV", quelles que soient ces listes
--                                                (store en mémoire si Studio n'a pas accès aux API) ;
--   - game.PlaceId dans ProductionPlaceIds    -> "MET_PlayerData" (production) ;
--   - game.PlaceId dans TestPlaceIds          -> "MET_PlayerData_DEV" (places de test publiées) ;
--   - toute autre place                       -> AUCUN store : données désactivées, chaque joueur est expulsé
--                                                avec un message clair, aucune lecture ni écriture.
-- Un même PlaceId ne doit jamais figurer dans les deux listes (refusé au démarrage : données désactivées).
-- Ajout d'un PlaceId : uniquement sur décision du Studio Director (checklist de publication).
-- La version du schéma vit dans les données (PlayerData.schemaVersion), pas dans le nom du store.

export type DeploymentConfig = {
	StoreName: string,
	SerialStoreName: string,
	DevSuffix: string,
	ProductionPlaceIds: { [number]: boolean },
	TestPlaceIds: { [number]: boolean },
}

local Deployment: DeploymentConfig = table.freeze({
	StoreName = "MET_PlayerData",
	-- Compteurs des numéros de série des diamants givrés (Services/SerialService, collection v6) : même règle que le
	-- store joueur (suffixe DevSuffix en Studio et sur les places de test, rien si les données sont désactivées).
	SerialStoreName = "MET_Serials",
	DevSuffix = "_DEV",
	-- Vide : aucune place de production n'existe encore. Format : [123456789] = true.
	ProductionPlaceIds = table.freeze({}),
	-- Places de test publiées (persistance, verrou entre serveurs, QA).
	-- 128183074660709 : MET_Sandbox, place de test privée publiée par le propriétaire (DEC-013, DEC-017).
	TestPlaceIds = table.freeze({ [128183074660709] = true }),
})

return Deployment
