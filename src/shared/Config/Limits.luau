--!strict
-- Limits : plafonds TECHNIQUES de la station et des intentions client (validation serveur, codage). Propriétaire : lead-luau-developer.
-- Source : docs/TechnicalArchitecture.md §4 et §5. Aucune valeur économique ici (prix, primes : Config/Economy,
-- Game & Economy). Les plafonds de jeu (nombre de bâtiments, de pistes, de téléskis) sont provisoires :
-- À CONFIRMER PAR GAME & ECONOMY.

export type LimitsConfig = {
	-- Plafonds de jeu vérifiés à chaque action (à confirmer par Game & Economy).
	MaxBuildings: number,
	MaxSlopes: number,
	MaxLifts: number,
	MaxSlopePoints: number,
	MaxLevel: number, -- niveau maximal d'un bâtiment ou d'un téléski (prototype : 2)
	-- Plafonds du FORMAT de sauvegarde (StationCodec, PlayerData) : au-delà, l'entrée est écartée au décodage.
	-- Plus larges que les plafonds de jeu pour qu'une baisse de plafond ne détruise pas une sauvegarde.
	SchemaMaxBuildings: number,
	SchemaMaxSlopes: number,
	SchemaMaxLifts: number,
	SchemaMaxLevel: number,
	SchemaMaxObjectives: number, -- taille maximale de l'ensemble des objectifs réussis
	ObjectiveIdMaxLength: number, -- longueur maximale d'un identifiant d'objectif sauvegardé
	-- Bornes techniques de validation.
	CoordinateLimit: number, -- |x|, |z| en studs, repère local de la vallée
	RotationSteps: number, -- rot entier 0..RotationSteps-1 (pas de 15°)
	SlopeWidthMin: number, -- studs (borne de validation, largeur de jeu à définir)
	SlopeWidthMax: number, -- studs (borne de validation, largeur de jeu à définir)
	MaxId: number, -- identifiants d'objets 1..MaxId
	MaxCents: number, -- solde maximal accepté en centimes (garde-fou, reste << 2^53 : entiers exacts)
	MaxEncodedBytes: number, -- taille JSON d'un profil au-delà de laquelle une anomalie est journalisée
}

local Limits: LimitsConfig = table.freeze({
	MaxBuildings = 60, -- à confirmer par Game & Economy (location, café et décorations)
	MaxSlopes = 1, -- à confirmer par Game & Economy (prototype D3 : 1 piste)
	MaxLifts = 1, -- à confirmer par Game & Economy (prototype D3 : 1 téléski)
	MaxSlopePoints = 32, -- borne technique ; le GDD limite le tracé à 10 points (Config/Economy.Slope.MaxPoints)
	MaxLevel = 2,

	SchemaMaxBuildings = 60,
	SchemaMaxSlopes = 8,
	SchemaMaxLifts = 4,
	SchemaMaxLevel = 8,
	SchemaMaxObjectives = 64,
	ObjectiveIdMaxLength = 32,

	CoordinateLimit = 4096,
	RotationSteps = 24,
	SlopeWidthMin = 1,
	SlopeWidthMax = 128,
	MaxId = 2 ^ 31 - 1,
	MaxCents = 1e14, -- = l'ancien MaxEuros (1e12) x 100 : une valeur v1 bornée reste bornée à l'identique
	MaxEncodedBytes = 32 * 1024,
})

return Limits
