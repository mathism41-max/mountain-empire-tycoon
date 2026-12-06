--!strict
-- Network : catalogue unique des Remotes (nom, type, sens, limite de débit, charge utile). Propriétaire : lead-luau-developer.
-- Toute Remote du jeu DOIT être déclarée ici ; Net.luau refuse tout nom absent du catalogue.
-- Toute nouvelle entrée passe par la relecture sécurité (checklist du QA). docs/TechnicalArchitecture.md §4.

export type RemoteKind = "RemoteEvent" | "UnreliableRemoteEvent" | "RemoteFunction"

-- Seau à jetons : `capacity` appels en rafale, rechargé de `refillPerSecond` jetons par seconde.
export type RateLimit = {
	capacity: number,
	refillPerSecond: number,
}

export type RemoteSpec = {
	kind: RemoteKind,
	-- Sens autorisé : "ToServer" (intention client), "ToClient" (réplication serveur) ou "Both".
	direction: "ToServer" | "ToClient" | "Both",
	rateLimit: RateLimit?, -- obligatoire si direction ~= "ToClient"
	description: string,
}

export type Catalog = { [string]: RemoteSpec }

-- Noms des Remotes déclarées (évite les fautes de frappe : Net.FireClient(Network.Names.ActionResult, ...)).
export type RemoteName =
	"ActionResult"
	| "BuildPlace"
	| "BuildRemove"
	| "SlopePlace"
	| "SlopeRemove"
	| "LiftPlace"
	| "LiftRemove"
	| "BuildUpgrade"
	| "VisitorState"
	| "SettingsSave"
	| "CinematicSeen"
	| "BuildPaint"
	| "GroomerStart"
	| "GroomerDrive"
	| "GroomerExit"
	| "HeritageRepair"
	| "HeritageClear"
	| "StoryEvent"

-- Limite par défaut appliquée si une Remote ToServer/Both n'en déclare pas (ne devrait pas arriver).
local DEFAULT_RATE_LIMIT: RateLimit = table.freeze({ capacity = 10, refillPerSecond = 5 })

-- Catalogue du prototype D3, jalon 4 : ActionResult (ToClient) ; BuildPlace, BuildRemove (jalon 3) ; SlopePlace,
-- SlopeRemove, LiftPlace, LiftRemove (jalon 4) (ToServer).
-- - TutorialAdvance (jalon 1) est SUPPRIMÉE : les objectifs sont validés uniquement par le serveur
--   (ObjectiveService.Complete) ; aucune Remote ne permet au client de réclamer une prime ni de créditer
--   (GDD §8 critère 16).
-- - BuildPlace / BuildRemove : INTENTIONS seulement (genre, position locale 2D, cran de rotation ; identifiant).
--   Aucun prix, aucune hauteur, aucun résultat n'est accepté du client : ConstructionService recalcule tout.
-- - SlopePlace / SlopeRemove / LiftPlace / LiftRemove (jalon 4) : INTENTIONS seulement (points de contrôle locaux,
--   2 gares locales ; identifiant). Longueur, hauteurs, pentes, couleur, prix et pylônes sont recalculés par
--   SlopeService / LiftService. (L'ancien nom prévu « SlopeCommit » est remplacé par SlopePlace.)
-- Jalon 5 : BuildUpgrade (ToServer) et VisitorState (ToClient, UnreliableRemoteEvent).
-- - BuildUpgrade : INTENTION seulement (identifiant d'un objet de SA station : location, café ou téléski). Niveau
--   suivant, prix (Config/Economy Level2Cost) et remboursement sont décidés par le serveur.
-- - VisitorState : affichage seulement (figurants, bulles, pièces) ; l'argent est crédité côté serveur par
--   VisitorService -> EconomyService.Credit("Customer") et répliqué par l'attribut Cents.
-- Phase 2 : SettingsSave (ToServer). Réglages du joueur (écran Paramètres, docs/ui/SETTINGS_SPEC.md §6) : affichage,
-- son, contrôles, confort SEULEMENT. Validés par SettingsRules.Validate (table complète, aucun champ inconnu,
-- types, bornes, énumérations) et enregistrés tels quels par SettingsService ; aucun effet sur la simulation,
-- l'économie ni la construction. Lecture au chargement : attribut Player "Settings" (ClientContract), pas de Remote.
-- Phase 3 : CinematicSeen (ToServer). Indicateur « déjà vu » d'une cinématique (D12) : identifiant de
-- Config/Cinematics.SeenIds seulement (CinematicRules.IsSeenId), enregistré une fois par CinematicService ; aucun effet
-- sur la simulation, l'économie ni la construction. Lecture : attribut Player "CinematicsSeen", pas de réponse.
-- Phase 3, tranche B (GDD v1.3 §10.2, §10.4) : BuildPlace accepte un 5e argument optionnel `fineRot` (degrés ajoutés
-- au cran, entier 0..Limits.FineRotationMax) ; BuildPaint, GroomerStart, GroomerDrive, GroomerExit (ToServer). Toutes
-- portent des INTENTIONS : couleurs = indices de la palette (gratuit, refus hors palette) ; conduite = « j'appuie /
-- je lâche » + décalage latéral visuel. Vitesse, position, tronçons damés, beauté : décidés par le serveur seulement.
-- Vestiges d'Émile et histoire (D13, DEC-030, DEC-031, GDD v1.4 §11) : HeritageRepair, HeritageClear (ToServer) et
-- StoryEvent (ToClient). Les deux intentions ne portent QUE l'identifiant d'un vestige du catalogue Config/Heritage
-- (HeritageRules.IsValidRequest : un seul argument, chaîne connue) : position, prix (Config/Economy.Heritage), portée,
-- état et chapitre sont décidés par HeritageService. Dégager ne débite ni ne crédite jamais rien. StoryEvent :
-- affichage seulement (mission ouverte / réussie, trouvaille) ; les trouvailles sont tirées et créditées par le serveur
-- (StoryService), aucune Remote ne permet d'en réclamer une. La mission 1.3 se termine sur l'accusé « FirstGlow » de
-- la Remote existante CinematicSeen, seulement pendant qu'elle est ouverte (StoryRules.AckTarget).
local REMOTES: Catalog = {
	-- Serveur -> client : résultat d'une intention (au plus un par intention). Charge : ClientContract.ActionResult.
	-- Un FireServer client sur cette Remote est ignoré et compté (Net, rejet "direction").
	ActionResult = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : résultat d'une intention (ClientContract.ActionResult)",
	},
	-- Client -> serveur : (kind: BuildingKind, x: number, z: number, rot: entier 0..23, fineRot: entier 0..14 ?).
	-- x, z : repère LOCAL de la vallée du joueur, finis, |v| <= Limits.CoordinateLimit. fineRot (phase 3, tranche B,
	-- optionnel, absent = 0) : degrés ajoutés au cran (orientation au degré). Réponse : ActionResult.
	BuildPlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 5, refillPerSecond = 2 }),
		description = "Client -> serveur : poser un bâtiment (genre, x, z locaux, cran de rotation)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) d'un bâtiment de SA station. Réponse : ActionResult.
	BuildRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 5, refillPerSecond = 2 }),
		description = "Client -> serveur : démolir un de ses bâtiments (identifiant)",
	},
	-- Client -> serveur : (points: { number }) tableau PLAT { x1, z1, x2, z2, ... } de 2 x (Economy.Slope.MinPoints
	-- .. MaxPoints) nombres finis, |v| <= Limits.CoordinateLimit, repère LOCAL, du départ (haut) à l'arrivée (bas).
	-- Débit bas : un tracé est une action rare (le client vérifie d'abord l'aperçu). Réponse : ActionResult.
	SlopePlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : tracer la piste (points de contrôle locaux)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) de SA piste. Réponse : ActionResult (remboursement).
	SlopeRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : démolir sa piste (identifiant)",
	},
	-- Client -> serveur : (bx, bz, tx, tz) gares aval puis amont, repère LOCAL, finis, |v| <= CoordinateLimit.
	-- Le serveur inverse les gares si la « gare amont » est plus basse. Réponse : ActionResult.
	LiftPlace = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : poser le téléski (2 gares locales)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) de SON téléski. Réponse : ActionResult (remboursement).
	LiftRemove = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : démolir son téléski (identifiant)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId) d'un objet de SA station (location, café, téléski) à
	-- améliorer au niveau suivant. Action rare et payante : débit bas. Réponse : ActionResult (cost, level).
	BuildUpgrade = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 0.5 }),
		description = "Client -> serveur : améliorer un de ses objets (identifiant)",
	},
	-- Serveur -> client : instantané compact (buffer, Utilities/VisitorCodec) des visiteurs de la vallée où se
	-- trouve le personnage du joueur, au plus 1 par seconde et par joueur (environ 13 + 6 x visiteurs octets).
	-- Non fiable : un instantané perdu est remplacé par le suivant (cosmétique). Un FireServer client est ignoré.
	VisitorState = {
		kind = "UnreliableRemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : visiteurs de la vallée regardée (figurants, bulles, pièces)",
	},
	-- Client -> serveur : (settings: Types/Settings.Settings) table COMPLÈTE, forme lisible. Au plus une fois toutes
	-- les 5 s par joueur (seau de 1 jeton, recharge 0,2 / s) ; le client envoie au plus toutes les 6 s (marge de
	-- gigue réseau). Pas de réponse : l'attribut Player "Settings" est mis à jour après acceptation.
	SettingsSave = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 1, refillPerSecond = 0.2 }),
		description = "Client -> serveur : enregistrer ses réglages (affichage, son, contrôles ; sans effet de jeu)",
	},
	-- Client -> serveur : (id: string) d'une cinématique jouée, passée ou désactivée (Config/Cinematics.SeenIds, ex.
	-- "Arrival"). Rare : seau de 2 jetons rechargé de 0,1 / s. Déjà vue : rien n'est écrit. Pas de réponse.
	CinematicSeen = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.1 }),
		description = "Client -> serveur : cinématique vue (indicateur « déjà vu », sans effet de jeu)",
	},
	-- Client -> serveur : (id: entier 1..Limits.MaxId, c1, c2, c3: entiers 0..#Config/Customization.Palette) d'un
	-- objet recolorable de SA station (bâtiment ou téléski). Gratuit ; hors palette = rejet silencieux (Net,
	-- "invalid"). Réponse : ActionResult (kind, colors).
	BuildPaint = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 6, refillPerSecond = 2 }),
		description = "Client -> serveur : changer les 3 couleurs d'un de ses objets (indices de palette)",
	},
	-- Client -> serveur : () « Damer la piste » (une pression, depuis le garage ou le panneau de la station). Le
	-- serveur vérifie garage, piste valide, personnage ; réponse : ActionResult. Rare : seau de 2, recharge 0,5 / s.
	GroomerStart = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : monter dans sa dameuse et damer sa piste",
	},
	-- Client -> serveur : (throttle: boolean, lateral: nombre -1..1). Envoyé au changement et toutes les 0,2 s tant que
	-- l'accélérateur est maintenu (GroomerRules.ResendSeconds) ; une intention tient l'accélérateur au plus 0,5 s.
	-- Vitesse et progression décidées par le serveur (horloge serveur, 6 m/s au plus). Pas de réponse.
	GroomerDrive = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 12, refillPerSecond = 8 }),
		description = "Client -> serveur : accélérateur de la dameuse (appuyé / relâché) et décalage latéral visuel",
	},
	-- Client -> serveur : () quitter la dameuse (Rond) : retour au garage, les tronçons damés restent. Réponse :
	-- ActionResult (progress, completed).
	GroomerExit = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 1 }),
		description = "Client -> serveur : quitter la dameuse",
	},
	-- Client -> serveur : (id: string) d'un vestige réparable de SA vallée (Config/Heritage : la vieille buvette). Le
	-- serveur pose le café niv. 1 à la place fixe, au prix Config/Economy.Heritage (contrôles de ConstructionService).
	-- Action rare et payante. Réponse : ActionResult (action "HeritageRepair", kind = id, cost, objectId).
	HeritageRepair = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 2, refillPerSecond = 0.5 }),
		description = "Client -> serveur : réparer un vestige d'Émile de sa vallée (identifiant)",
	},
	-- Client -> serveur : (id: string) d'un vestige dégageable de SA vallée. Gratuit, remboursé 0 €, irréversible.
	-- Réponse : ActionResult (action "HeritageClear", kind = id).
	HeritageClear = {
		kind = "RemoteEvent",
		direction = "ToServer",
		rateLimit = table.freeze({ capacity = 3, refillPerSecond = 1 }),
		description = "Client -> serveur : dégager un vestige d'Émile de sa vallée (identifiant)",
	},
	-- Serveur -> client : événement d'histoire (Types/Story.StoryEvent) : mission ouverte, mission réussie et sa
	-- trouvaille. Affichage seulement ; l'état durable est dans les attributs StoryMissions / StoryFinds.
	StoryEvent = {
		kind = "RemoteEvent",
		direction = "ToClient",
		description = "Serveur -> client : mission ouverte ou réussie, trouvaille d'Émile (Types/Story.StoryEvent)",
	},
}

local NAMES = table.freeze({
	ActionResult = "ActionResult" :: RemoteName,
	BuildPlace = "BuildPlace" :: RemoteName,
	BuildRemove = "BuildRemove" :: RemoteName,
	SlopePlace = "SlopePlace" :: RemoteName,
	SlopeRemove = "SlopeRemove" :: RemoteName,
	LiftPlace = "LiftPlace" :: RemoteName,
	LiftRemove = "LiftRemove" :: RemoteName,
	BuildUpgrade = "BuildUpgrade" :: RemoteName,
	VisitorState = "VisitorState" :: RemoteName,
	SettingsSave = "SettingsSave" :: RemoteName,
	CinematicSeen = "CinematicSeen" :: RemoteName,
	BuildPaint = "BuildPaint" :: RemoteName,
	GroomerStart = "GroomerStart" :: RemoteName,
	GroomerDrive = "GroomerDrive" :: RemoteName,
	GroomerExit = "GroomerExit" :: RemoteName,
	HeritageRepair = "HeritageRepair" :: RemoteName,
	HeritageClear = "HeritageClear" :: RemoteName,
	StoryEvent = "StoryEvent" :: RemoteName,
})

for name in NAMES do
	assert(REMOTES[name] ~= nil, `[Network] Nom {name} absent du catalogue`)
end

return table.freeze({
	Remotes = table.freeze(REMOTES),
	Names = NAMES,
	DefaultRateLimit = DEFAULT_RATE_LIMIT,
})
