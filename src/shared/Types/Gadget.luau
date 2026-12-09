--!strict
-- Gadget (types) : contrats des objets à utiliser et des boules de neige (lance-boules, boule à la main ; réglage « Les boules de neige peuvent me toucher » ; zones sans boules ; trajet publié aux clients). Propriétaire : lead-luau-developer.
-- Module PUR. Spécification : docs/design/ECONOMIE_BOUTIQUE_V2.md §16.5.6 (validée, DEC-097 points 10 et 11).
-- Valeurs : Config/Snowball. Règles : Utilities/SnowballRules (testées, tests/unit/Snowball.spec).
-- Service : Services/SnowballService, ÉTEINT tant que Config/Features.Snowballs = false.
--
-- Règles non négociables (rappel) :
-- - Un JOUET de neige, jamais une arme : aucun dégât, aucun recul, aucun ralentissement, aucune chute, aucune perte
--   d'argent ou d'objet, aucun écran masqué, aucun gain, aucun classement de touches. Seul effet d'une touche : une
--   petite gerbe de neige visible de tous et un son (clients).
-- - Le client n'envoie qu'une INTENTION (origine, direction). Le serveur vérifie la cadence, l'origine (près du
--   personnage), la zone, et décide SEUL des touches (réglage de la cible, amis, zone de la cible).
-- - Aucune touche ne lit ni n'écrit l'argent, la satisfaction des visiteurs, la recette, l'XP ou la sauvegarde.

-- Identifiant d'un PROFIL de lancer (Config/Snowball.Gadgets, liste fermée) : "Snowball" (à la main, gratuit),
-- "Launcher" (1 boule), "LauncherBurst" (rafale de 3). Générique : aucun objet du catalogue n'est nommé ici (liste v5
-- refusée le 2026-12-09) ; un objet « à utiliser » de la future liste pointera vers un profil.
export type GadgetId = string

-- Fiche d'un lanceur (Config/Snowball.Gadgets). Une rafale de `balls` boules compte pour UN tir dans la cadence
-- (`interval`), mais chaque boule compte dans le plafond par minute et dans les boules en vol.
export type GadgetSpec = {
	id: GadgetId,
	balls: number, -- boules par tir (1 ou 3)
	burstSpacing: number, -- s entre deux boules d'une rafale (affichage ; le serveur résout tout au tir)
	interval: number, -- s minimum entre deux tirs (main 1, lanceurs 1,5)
	range: number, -- studs : portée (main 40, lanceurs 70)
	speed: number, -- studs/s : vitesse de départ
}

-- Réglage « Les boules de neige peuvent me toucher » (Types/Settings.Enums.SnowballHits) : 0 = Tout le monde,
-- 1 = Amis seulement (défaut), 2 = Personne.
export type HitPolicy = number

-- États déclarés par le client (Remote SnowballBusy, champ de bits). Un client ne peut que SE protéger lui-même :
-- l'état ne sert qu'à refuser SES lancers et à le rendre intouchable (comme le réglage « Personne »).
-- Bit 1 : construction ; bit 2 : cinématique ; bit 4 : dialogue ; bit 8 : écran plein (menu, boutique).
export type BusyFlags = number

-- Contexte d'une zone sans boules, rempli par le serveur (SnowballService) ; aucune valeur ne vient d'un autre client.
export type ZoneContext = {
	busy: BusyFlags, -- états déclarés par le joueur lui-même (SnowballBusy)
	interior: boolean, -- dans un volume étiqueté Config/Snowball.NoSnowTag (intérieurs, comptoirs, files des remontées)
	groomer: boolean, -- à bord de la dameuse (attribut GroomerState du serveur)
	raceRunning: boolean, -- ce joueur court une course chronométrée (DEC-097 point 29, m9 : les coureurs seulement)
}

-- Raison d'une zone sans boules (premier motif trouvé, ordre de SnowballRules.ZoneBlock).
export type ZoneBlock = "Race" | "Build" | "Cinematic" | "Dialogue" | "Screen" | "Interior" | "Groomer"

-- Refus d'un tir (silencieux pour le client, compté par le serveur pour l'anti-abus).
export type ThrowRefusal =
	"Disabled" -- drapeau éteint
	| "NotLoaded" -- profil pas encore chargé
	| "Locked" -- skis du joueur pas encore reçus (déblocage de la boule à la main, fin du chapitre 2)
	| "Invalid" -- arguments
	| "NoGadget" -- objet tenu inconnu
	| "Origin" -- origine trop loin du personnage, ou pas de personnage
	| "Zone" -- zone sans boules
	| "Cooldown" -- tir trop proche du précédent
	| "Minute" -- plus de MaxPerMinute boules sur 60 s
	| "InFlight" -- MaxInFlightPerPlayer boules déjà en vol
	| "ServerFull" -- MaxInFlightServer boules en vol sur le serveur
	| "Riding" -- en motoneige (conducteur ou passager) : pas de boules (DEC-097 point 27)
	| "Hidden" -- le lanceur est réglé sur « Personne » : il ne lance pas non plus (réciprocité, DEC-097 point 27)

-- Ce qu'une boule a rencontré (décidé par le serveur) :
-- "Player" : un joueur qui accepte d'être touché par ce lanceur (gerbe sur l'avatar, aucun autre effet) ;
-- "Melt"   : un personnage de l'histoire (Émile, Marcel, Léa) : la boule fond avant de le toucher ;
-- "World"  : le décor ou le sol (gerbe au sol ; les réactions des sapins, bonshommes et figurants sont jouées par les
--            clients, sans conséquence) ;
-- "None"   : rien dans la portée (la boule retombe en fin de course) ;
-- "Visitor": coffres v7 (COFFRES_V7 §8, Features.ItemsV7) : un visiteur dessiné par les clients, touché selon le calcul
--            du SERVEUR (Services/VisitorHitService) ; `target` = identifiant d'affichage du visiteur (0..65535). Le
--            pourboire éventuel est décidé à l'arrivée par TipService, jamais par le client.
export type OutcomeKind = "Player" | "Melt" | "World" | "None" | "Visitor"

-- Résultat d'une boule. AUCUN champ d'argent, de satisfaction, d'XP ou de récompense (tests/unit/Snowball.spec).
export type BallOutcome = {
	kind: OutcomeKind,
	target: number, -- UserId du joueur touché ("Player"), identifiant du visiteur ("Visitor"), 0 sinon
	point: Vector3, -- point d'impact (ou de fin de course)
	time: number, -- s de vol jusqu'à l'impact
}

-- Une boule publiée aux clients (affichage seulement).
export type FlightBall = {
	velocity: Vector3, -- vitesse de départ (studs/s), gravité Config/Snowball.Gravity
	delay: number, -- s après le tir (rafale)
	kind: OutcomeKind,
	target: number,
	point: Vector3,
	time: number,
}

-- Charge de la Remote ToClient SnowballFlight (UnreliableRemoteEvent, à tous les clients). Affichage seulement : un
-- client qui la perd ne voit pas la boule, rien d'autre ne change.
export type SnowballFlight = {
	thrower: number, -- UserId du lanceur
	gadget: GadgetId,
	origin: Vector3,
	balls: { FlightBall },
}

-- Coffres v7 : charge de la Remote ToClient VisitorReply (Services/VisitorHitService -> Controllers/VisitorController).
-- Affichage seulement : bulle au-dessus du visiteur et pièce « +0,40 € » si `cents` > 0 (déjà versé par le serveur).
export type VisitorReply = {
	valley: number, -- vallée du visiteur
	visitor: number, -- identifiant d'affichage du visiteur
	reply: string, -- clé de texte PROVISOIRE (TipService.ReplyKeys : "Tip.Reply.Tip" | "Tip.Reply.NoTip" | "Tip.Reply.Evening")
	cents: number, -- pourboire versé au lanceur (0 : aucun ; envoyé au lanceur seul, 0 pour les autres)
}

local BUSY_BITS = table.freeze({
	Build = 1,
	Cinematic = 2,
	Dialogue = 4,
	Screen = 8,
})

return table.freeze({
	BusyBits = BUSY_BITS,
	BusyMax = 15, -- tous les bits connus
	-- Clés autorisées d'un résultat de boule et d'une boule publiée (contrôle « aucune conséquence » des tests).
	OutcomeKeys = table.freeze({ kind = true, target = true, point = true, time = true } :: { [string]: boolean }),
	FlightBallKeys = table.freeze({
		velocity = true,
		delay = true,
		kind = true,
		target = true,
		point = true,
		time = true,
	} :: { [string]: boolean }),
})
