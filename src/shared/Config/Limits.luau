--!strict
-- Limits : plafonds TECHNIQUES de la station et des intentions client (validation serveur, codage). Propriétaire : lead-luau-developer.
-- Source : docs/TechnicalArchitecture.md §4 et §5. Aucune valeur économique ici (prix, revenus : Config/Economy,
-- Game & Economy). Les plafonds de jeu (nombre de bâtiments, de pistes, de téléskis, étapes du tutoriel) sont
-- provisoires : À CONFIRMER PAR GAME & ECONOMY.

export type LimitsConfig = {
	-- Plafonds de jeu vérifiés à chaque action (à confirmer par Game & Economy).
	MaxBuildings: number,
	MaxSlopes: number,
	MaxLifts: number,
	MaxSlopePoints: number,
	MaxTutorialStep: number,
	-- Plafonds du FORMAT de sauvegarde (StationCodec) : au-delà, l'entrée est écartée au décodage.
	-- Plus larges que les plafonds de jeu pour qu'une baisse de plafond ne détruise pas une sauvegarde.
	SchemaMaxBuildings: number,
	SchemaMaxSlopes: number,
	SchemaMaxLifts: number,
	SchemaMaxTutorialStep: number, -- borne de l'étape du tutoriel au chargement (assainissement, J1-01)
	-- Bornes techniques de validation.
	CoordinateLimit: number, -- |x|, |z| en studs, repère local de la vallée
	RotationSteps: number, -- rot entier 0..RotationSteps-1 (pas de 15°)
	SlopeWidthMin: number, -- studs (borne de validation, largeur de jeu à définir)
	SlopeWidthMax: number, -- studs (borne de validation, largeur de jeu à définir)
	MaxId: number, -- identifiants d'objets 1..MaxId
	MaxEuros: number, -- solde maximal accepté (garde-fou, reste << 2^53 : entiers exacts)
	MaxEncodedBytes: number, -- taille JSON d'un profil au-delà de laquelle une anomalie est journalisée
}

local Limits: LimitsConfig = table.freeze({
	MaxBuildings = 60, -- à confirmer par Game & Economy
	MaxSlopes = 1, -- à confirmer par Game & Economy (prototype D3 : 1 piste)
	MaxLifts = 1, -- à confirmer par Game & Economy (prototype D3 : 1 téléski)
	MaxSlopePoints = 32, -- à confirmer par Game & Economy
	MaxTutorialStep = 32, -- borne technique ; nombre réel d'étapes à confirmer par Game & Economy

	SchemaMaxBuildings = 60,
	SchemaMaxSlopes = 8,
	SchemaMaxLifts = 4,
	SchemaMaxTutorialStep = 255,

	CoordinateLimit = 4096,
	RotationSteps = 24,
	SlopeWidthMin = 1,
	SlopeWidthMax = 128,
	MaxId = 2 ^ 31 - 1,
	MaxEuros = 1e12,
	MaxEncodedBytes = 32 * 1024,
})

return Limits
