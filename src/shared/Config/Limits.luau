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
	SchemaMaxStars: number, -- jalon 5 : étoiles sauvegardées 0..SchemaMaxStars (jeu : #Economy.Reputation.Stars)
	SchemaMaxGifts: number, -- jalon 5 : décorations offertes en attente 0..SchemaMaxGifts
	SchemaMaxCinematics: number, -- phase 3 : taille maximale de l'ensemble des cinématiques déjà vues (schéma v5)
	-- Phase 3, schéma v6 :
	SchemaMaxSnowSections: number, -- tronçons de neige par piste (400 m / 20 m = 20 au jeu)
	SchemaMaxColor: number, -- indice de couleur sauvegardé 0..SchemaMaxColor (jeu : palette de 8, tranche B)
	ColorSlots: number, -- emplacements de couleur par objet (principal, secondaire, accent)
	FineRotationMax: number, -- degrés ajoutés au cran de 15° : 0..FineRotationMax (orientation au degré)
	SchemaMaxLandmarkGifts: number, -- repères offerts (droit de pose gratuite), au plus
	-- Schéma v7 (vestiges et histoire, GDD v1.4 §11) :
	SchemaMaxMissions: number, -- missions de l'histoire sauvegardées (réussies, trouvailles), au plus
	SchemaMaxSouvenirs: number, -- souvenirs d'Émile donnés, au plus
	SchemaMaxPity: number, -- compteur anti-malchance sauvegardé 0..SchemaMaxPity
	-- Bornes techniques de validation.
	CoordinateLimit: number, -- |x|, |z| en studs, repère local de la vallée (gabarit à 2,5 : |z| <= 1 100)
	RotationSteps: number, -- rot entier 0..RotationSteps-1 (pas de 15°)
	SlopeWidthMin: number, -- studs (borne de validation, largeur de jeu à définir)
	SlopeWidthMax: number, -- studs (borne de validation, largeur de jeu à définir)
	MaxId: number, -- identifiants d'objets 1..MaxId
	MaxCents: number, -- solde maximal accepté en centimes (garde-fou, reste << 2^53 : entiers exacts)
	MaxEncodedBytes: number, -- taille JSON d'un profil au-delà de laquelle une anomalie est journalisée
	-- Portée de construction (correctif QA E3-06, GDD §5 « le serveur valide ... distance ») : distance maximale,
	-- À PLAT dans le plan local de la vallée, entre le personnage (HumanoidRootPart) et le point le plus proche
	-- de l'objet posé (centre d'un bâtiment, tracé de piste, ligne du téléski). Sans personnage : refus TooFar.
	MaxBuildReach: number, -- studs (300 m de jeu x World.StudsPerMeter)
}

local World = require(script.Parent.World)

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
	SchemaMaxStars = 8,
	SchemaMaxGifts = 32,
	SchemaMaxCinematics = 32,
	SchemaMaxSnowSections = 64,
	SchemaMaxColor = 63,
	ColorSlots = 3,
	FineRotationMax = 14,
	SchemaMaxLandmarkGifts = 8,
	SchemaMaxMissions = 64, -- 10 chapitres x ~6 missions (D13)
	SchemaMaxSouvenirs = 256,
	SchemaMaxPity = 16,

	CoordinateLimit = 4096,
	RotationSteps = 24,
	SlopeWidthMin = 1,
	SlopeWidthMax = 128,
	MaxId = 2 ^ 31 - 1,
	MaxCents = 1e14, -- = l'ancien MaxEuros (1e12) x 100 : une valeur v1 bornée reste bornée à l'identique
	MaxEncodedBytes = 32 * 1024,
	-- 300 m de jeu (750 studs à l'échelle 2,5 ; suit World.StudsPerMeter comme le gabarit) : généreux. Le front de
	-- neige mesure 300 m de large et la caméra de construction se déplace sans le personnage : depuis n'importe quel
	-- point du front de neige, tout le front de neige et le bas de la piste et du téléski restent à portée. Depuis
	-- le haut du versant, il faut
	-- redescendre pour construire en bas (et inversement). Bloque la construction « à distance » (depuis le
	-- massif ou le fond d'une autre vallée). À ajuster en playtest (Game & Economy).
	MaxBuildReach = World.MetersToStuds(300),
})

return Limits
