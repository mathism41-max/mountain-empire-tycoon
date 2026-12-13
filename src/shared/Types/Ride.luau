--!strict
-- Ride (types) : contrats de la glisse du joueur et de la motoneige qu'il conduit (données d'un objet de glisse, capacités génériques, voie B : bonus hors course seulement, égalité en course). Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/Snowmobile. Règles : Utilities/SnowmobileRules (tests/unit/Snowmobile.spec).
-- Service : Services/SnowmobileService, ÉTEINT tant que Config/Features.Snowmobile = false.
--
-- Décisions : DEC-097 point 12 (motoneige du joueur au lancement, conduite par lui-même), point 14 (voie B), point 15
-- (échelle de la glisse : luge +5 %, snowboard +10 %, skis +15 %, traîneau +20 % et Passager, motoneige +25 %, Passager
-- et Grimpe), point 20 (capacités à partir d'Épique, toujours hors course). La liste v6 des objets est EN COURS
-- (game-economy-designer) : AUCUN objet n'est nommé ici. Un objet de la catégorie "Ride" (Types/Chest.CatalogCategory)
-- portera un RideStats ; l'appelant (futur service de la collection) vérifie la possession et le passe à
-- SnowmobileService.SetRideStats.
--
-- Règles non négociables (voie B, D11) :
-- - Le bonus de vitesse et les capacités ne s'appliquent QU'EN MODE LIBRE. En course, tout est remis à égalité :
--   vitesse de base, aucune capacité (SnowmobileRules.Effective).
-- - Aucun bonus ne touche l'argent, la recette, la réputation ni l'XP : ces contrats n'ont aucun champ de ce genre,
--   et SnowmobileService ne requiert aucun service d'argent ni d'XP (tests/unit/Snowmobile.spec).

-- Capacité générique d'un objet de glisse. Liste FERMÉE (une capacité inconnue est ignorée, jamais une erreur) :
-- "Passenger" : un ami peut monter derrière le conducteur ;
-- "Climb"     : SANS EFFET depuis DEC-174 (toutes les motoneiges montent les pentes) ; gardée dans les données des
--               objets et des sauvegardes, rien n'est effacé.
export type RideAbility = "Passenger" | "Climb"

-- Données de glisse d'un objet (forme publiée, à recopier par la Config des objets). speedBonus : fraction ajoutée à la
-- vitesse de base en mode libre (0,05 = +5 %), bornée à Config/Snowmobile.MaxSpeedBonus ; abilities : capacités.
export type RideStats = {
	speedBonus: number,
	abilities: { string },
}

-- Effet RÉEL calculé par le serveur (SnowmobileRules.Effective) : jamais lu du client.
export type RideEffect = {
	speedMultiplier: number, -- 1 en course ; 1 + bonus borné en mode libre
	passenger: boolean,
	climb: boolean,
}

-- État d'un joueur vis-à-vis de la motoneige (attribut Player SnowmobileState, ClientContract).
export type RideState = "" | "Driving" | "Passenger"

-- Fins d'une balade (ActionResult SnowmobileExit.reason) :
-- "Exit" (demande du joueur), "Driver" (le conducteur est parti : le passager descend), "Race" (une course commence),
-- "Character" (personnage perdu ou mort), "Moved" (un autre service a déplacé le personnage : téléportation du jeu),
-- "Released" (vallée libérée), "Disabled" (drapeau éteint), "Error".
export type EndReason = "Exit" | "Driver" | "Race" | "Character" | "Moved" | "Released" | "Disabled" | "Error"

-- Capacité ACTIVE d'un habillage de motoneige (exception du créateur à DEC-161, 2026-12-11), déclenchée par le
-- conducteur (Remote SnowmobileAbility, intention sans argument ; le serveur décide de tout) :
-- "Dash"         : élan des flammes (SnowmobFlames) : brève poussée vers l'avant, vitesse max relevée quelques
--                  secondes (jamais au-delà de Config/Snowmobile.HardMaxSpeed), puis recharge ;
-- "MountainCall" : klaxon d'appel de la chromée (SnowmobChrome) : les amis du serveur voient où est la motoneige
--                  pendant la durée du catalogue (repère affiché par leur client), puis recharge.
-- Aucune ne touche l'argent, la recette, la réputation ni l'XP ; en course, aucune capacité (voie B).
export type ActiveAbility = "Dash" | "MountainCall"

-- Capacité active résolue par le serveur (SnowmobileRules.AbilityOf) : valeurs du catalogue bornées par la Config.
export type AbilitySpec = {
	kind: ActiveAbility,
	itemId: string, -- habillage qui porte la capacité
	boost: number, -- Dash : fraction ajoutée à la vitesse max (0,1 = +10 %) ; 0 sinon
	duration: number, -- s
	cooldown: number, -- s, depuis le déclenchement (>= duration)
}

-- État d'une capacité active pendant une balade (horloge du serveur, os.clock).
export type AbilityState = {
	readyAt: number, -- utilisable à partir de cet instant
	activeUntil: number, -- effet en cours jusqu'à cet instant
	uses: number, -- déclenchements acceptés (diagnostic)
}

local ABILITIES: { [string]: boolean } = table.freeze({ Passenger = true, Climb = true })
local ACTIVE: { [string]: boolean } = table.freeze({ Dash = true, MountainCall = true })

return table.freeze({
	Abilities = ABILITIES,
	AbilityList = table.freeze({ "Passenger", "Climb" } :: { RideAbility }),
	ActiveAbilities = ACTIVE,
	-- Nom du tag CollectionService du Model de motoneige en route (posé par SnowmobileService).
	Tag = "MET_Snowmobile",
})
