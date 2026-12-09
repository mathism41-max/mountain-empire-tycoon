--!strict
-- Snowball (Config) : cadence, portée et plafonds des boules de neige (boule à la main et lance-boules), zones sans boules, étiquettes du décor (ECONOMIE_BOUTIQUE_V2 §16.5.6, validé : DEC-097 points 10 et 11). Propriétaire : lead-luau-developer.
-- Aucune valeur d'argent ici : les boules n'ont AUCUNE conséquence de jeu (Types/Gadget). Lu par Utilities/SnowballRules,
-- Services/SnowballService (serveur, décide) et Controllers/SnowballController (client, affichage et intention).
-- Valeurs de la spécification (cadence, plafonds, portées) : §16.5.6. Valeurs techniques du Lead (vitesse, gravité,
-- tolérance d'origine, échantillonnage du trajet) : à régler en Play quand le drapeau s'allumera.

local Gadget = require(script.Parent.Parent.Types.Gadget)

type GadgetSpec = Gadget.GadgetSpec

export type SnowballConfig = {
	-- Plafonds du serveur (§16.5.6 « Cadence fixée par le serveur ») :
	MaxPerMinute: number, -- boules par joueur sur 60 s glissantes (une rafale de 3 compte 3)
	MaxInFlightPerPlayer: number, -- boules en vol par joueur
	MaxInFlightServer: number, -- boules en vol sur tout le serveur
	-- Vérifications de l'intention :
	OriginMaxOffset: number, -- studs : l'origine annoncée doit être à moins de cette distance du HumanoidRootPart
	-- QA M1 (2026-12-09) : à ski, la position vue par le serveur suit celle du client avec retard ; la tolérance grandit
	-- avec la vitesse du personnage : OriginMaxOffset + min(vitesse, OriginMaxSpeed) × OriginLagSeconds.
	OriginLagSeconds: number,
	OriginMaxSpeed: number, -- studs/s : vitesse prise en compte au plus (skis : 80)
	-- QA m1 : un lanceur reste touchable ExposedSeconds après son dernier tir, quels que soient ses états déclarés.
	ExposedSeconds: number,
	-- QA m2 : une amitié inconnue (ou « pas ami ») est relue au plus toutes les FriendRecheckSeconds, hors d'un tir.
	FriendRecheckSeconds: number,
	MinDirection: number, -- norme minimale du vecteur de direction reçu (avant normalisation)
	-- Trajet (simulé par le serveur pour décider des touches, rejoué par les clients pour l'affichage) :
	Gravity: number, -- studs/s² (jouet : bien plus faible que la gravité du monde)
	Samples: number, -- segments de lancer de sphère le long du trajet
	BallRadius: number, -- studs : rayon du lancer de sphère
	-- Zones sans boules :
	NoSnowTag: string, -- CollectionService : volumes (BasePart) des intérieurs, comptoirs et files des remontées
	-- QA M4 : un Model peut aussi porter NoSnowTag (Utilities/NoSnowZone.Mark, posé par les services qui construisent
	-- ces lieux). Sa zone : boîte NoSnowFrameAttribute / NoSnowSizeAttribute (attributs CFrame / Vector3) si elle est
	-- posée, sinon sa boîte englobante élargie de NoSnowMargin studs sur les côtés et de NoSnowHeadroom vers le haut.
	NoSnowFrameAttribute: string,
	NoSnowSizeAttribute: string,
	NoSnowMargin: number,
	NoSnowHeadroom: number,
	LiftQueueSize: Vector3, -- studs : file d'attente au pied d'une remontée (largeur, hauteur, longueur vers l'aval)
	StoryCharacterTag: string, -- CollectionService : modèles des personnages de l'histoire (la boule fond)
	BusySendInterval: number, -- s : au plus un envoi de SnowballBusy par intervalle (client)
	Gadgets: { [string]: GadgetSpec },
	HandGadget: string, -- lanceur utilisé sans objet équipé (boule à la main, base gratuite)
}

local function gadget(spec: GadgetSpec): GadgetSpec
	return table.freeze(spec)
end

local Snowball: SnowballConfig = table.freeze({
	MaxPerMinute = 40,
	MaxInFlightPerPlayer = 6,
	MaxInFlightServer = 60,
	OriginMaxOffset = 6,
	OriginLagSeconds = 0.3,
	OriginMaxSpeed = 90,
	ExposedSeconds = 3,
	FriendRecheckSeconds = 60,
	MinDirection = 0.5,
	Gravity = 40,
	Samples = 8,
	BallRadius = 0.6,
	NoSnowTag = "MET_NoSnowball",
	NoSnowFrameAttribute = "MET_NoSnowFrame",
	NoSnowSizeAttribute = "MET_NoSnowSize",
	NoSnowMargin = 4,
	NoSnowHeadroom = 12,
	LiftQueueSize = Vector3.new(30, 16, 36),
	StoryCharacterTag = "MET_StoryCharacter",
	BusySendInterval = 0.25,
	HandGadget = "Snowball",
	-- §16.5.6 : main 1 boule par seconde, portée 40 ; lanceurs 1 tir (ou 1 rafale) toutes les 1,5 s, portée 70.
	-- PROFILS GÉNÉRIQUES (2026-12-09, liste v5 refusée par le créateur) : aucun objet du catalogue ici. Quand la liste
	-- des objets sera refaite, chaque objet « à utiliser » qui lance des boules pointera vers un de ces profils
	-- (correspondance objet -> profil tenue par le futur service de collection, qui appelle SnowballService.SetEquipped).
	Gadgets = table.freeze({
		Snowball = gadget({
			id = "Snowball",
			balls = 1,
			burstSpacing = 0,
			interval = 1,
			range = 40,
			speed = 60,
		}),
		-- Lanceur à 1 boule, plus loin et plus tendue.
		Launcher = gadget({
			id = "Launcher",
			balls = 1,
			burstSpacing = 0,
			interval = 1.5,
			range = 70,
			speed = 90,
		}),
		-- Lanceur à rafale de 3 boules (une rafale = UN tir dans la cadence).
		LauncherBurst = gadget({
			id = "LauncherBurst",
			balls = 3,
			burstSpacing = 0.12,
			interval = 1.5,
			range = 70,
			speed = 90,
		}),
	} :: { [string]: GadgetSpec }),
})

for id, spec in Snowball.Gadgets do
	assert(spec.id == id, `[Config.Snowball] identifiant incohérent : {id}`)
	assert(#id <= 16, `[Config.Snowball] identifiant trop long : {id}`)
	assert(spec.balls == 1 or spec.balls == 3, `[Config.Snowball] balls 1 ou 3 : {id}`)
	assert(spec.interval > 0 and spec.range > 0 and spec.speed > 0, `[Config.Snowball] valeurs > 0 : {id}`)
	assert(spec.balls <= Snowball.MaxInFlightPerPlayer, `[Config.Snowball] rafale plus grande que les boules en vol`)
end
assert(Snowball.Gadgets[Snowball.HandGadget] ~= nil, "[Config.Snowball] HandGadget absent")

return Snowball
