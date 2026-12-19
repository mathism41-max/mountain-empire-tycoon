--!strict
-- Strings : textes affichés par le HUD et le mode construction (table unique, future localisation). Propriétaire : ui-ux.
-- Textes courts : une ligne lisible à la télévision. Les montants sont mis en forme par Utilities/Format.Money.

local Strings = {}

-- Refus d'une pose ou d'une démolition (Station.ActionError), côté serveur ou aperçu local.
Strings.Errors = table.freeze({
	NotLoaded = "Ta station est encore en cours de chargement.",
	NotOwner = "Tu ne peux construire que dans ta vallée.",
	OutOfZone = "Hors de la zone constructible (le front de neige).",
	Overlap = "Trop près d'un autre bâtiment.",
	Cap = "Limite atteinte pour cet élément.",
	Funds = "Pas assez d'argent.",
	Invalid = "Action impossible.",
	Locked = "Se débloque à l'ouverture de la station.",
	Busy = "Patiente une seconde…",
	NoTarget = "Vise le sol de ta vallée.",
	NoRemoveTarget = "Vise un de tes bâtiments, une piste ou une remontée pour le démolir.",
	TooShort = "Trop court.",
	TooLong = "Trop long.",
	NotDownhill = "Ça ne descend pas.",
	NotLinked = "Pas relié à une remontée.",
	TooFar = "Trop loin de ton personnage : rapproche-toi.",
	Maintenance = "Station en maintenance : rien n'est perdu, réessaie plus tard.",
	NoUpgradeTarget = "Vise ta location, ton café ou ton téléski pour l'améliorer.",
	SpawnArea = "Trop près du point d'arrivée des joueurs : décale un peu.",
	OnAvatar = "Quelqu'un se tient ici : décale la construction.",
	TooSteep = "Sol trop en pente ici : choisis un endroit plus plat.",
	-- Phase 3, tranche B (BuildController.ErrorText, GroomerController).
	StarLocked = "Se débloque à 2 étoiles de réputation.",
	NoGroomer = "Construis d'abord le garage de la dameuse.",
	NoSlope = "Trace d'abord une piste.",
	-- Alpha (Utilities/AlphaRequests) : fonctionnalité pas encore branchée.
	Unavailable = "Pas encore disponible : ça arrive bientôt !",
	-- Construction encadrée (B6, CONSTRUCTION_ENCADREE §6.2 point 6).
	Phase = "Pas encore : termine d'abord le Réveil.",
	SpotInvalid = "Cet emplacement ne convient pas.",
	SpotTaken = "Emplacement déjà pris.",
	OnSpot = "Sur un emplacement",
	OnAlley = "Sur une allée",
})

-- Phase 3 : « Se débloque à 3 étoiles de réputation. » (genre débloqué par les étoiles, Buildings.unlockStars).
function Strings.StarLocked(stars: number): string
	return `Se débloque à {stars} étoile{if stars > 1 then "s" else ""} de réputation.`
end

-- Refus propres à la piste (prioritaires sur Errors quand on trace la piste).
Strings.SlopeErrors = table.freeze({
	OutOfZone = "Hors du couloir de piste (couloir bleu du versant).",
	Cap = "Plus de piste possible : démolis-en une pour la retracer (remboursée à 100 %).",
	TooShort = "Piste trop courte : 150 m au moins.",
	TooLong = "Piste trop longue : 400 m au plus.",
	NotDownhill = "Chaque tronçon doit descendre : trace du haut vers le bas.",
	NotLinked = "Le départ doit être à 30 m de la gare du haut et l'arrivée à 30 m de celle du bas.",
	Invalid = "Tracé invalide : 3 à 10 points, bien espacés.",
	TooFewPoints = "Pose au moins 3 points.",
})

-- Refus propres au téléski.
Strings.LiftErrors = table.freeze({
	OutOfZone = "Hors du couloir de remontée.",
	Cap = "Un seul téléski : démolis-le pour le déplacer (remboursé à 100 %).",
	TooShort = "Téléski trop court : 150 m au moins.",
	TooLong = "Téléski trop long : 350 m au plus.",
	NotDownhill = "Le téléski doit monter la pente.",
	NotLinked = "Les gares doivent être à 30 m du départ et de l'arrivée de ta piste.",
	Invalid = "Gares trop proches.",
})

-- Refus propres au télésiège (alpha, lot 2 ; valeurs : Config/EconomyAlpha.Chair). À brancher par le Lead dans
-- BuildController.errorText quand l'entrée choisie est "Chair" (prioritaires sur LiftErrors).
Strings.ChairErrors = table.freeze({
	OutOfZone = "Hors du couloir du télésiège.",
	Cap = "Un seul télésiège : démolis-le pour le déplacer (remboursé à 100 %).",
	TooShort = "Télésiège trop court : 150 m au moins.",
	TooLong = "Télésiège trop long : 400 m au plus.",
	NotDownhill = "Le télésiège doit monter la pente.",
	NotLinked = "Les gares doivent être à 30 m du départ et de l'arrivée d'une piste.",
	Invalid = "Gares trop proches.",
})

-- Domaine agrandi (alpha, lot 2) : ce qu'il faut faire pour débloquer la pose (Types/Alpha.DomainNeed).
-- Phrases complètes : message de refus (BuildController.errorText) et bulle d'aperçu du catalogue (UI/BuildCatalog).
Strings.DomainNeeds = table.freeze({
	Welcome100Skiers = "Accueille 100 skieurs pour tracer une 2e piste.",
	SecondSlope = "Trace une 2e piste pour débloquer le télésiège.",
	Chairlift = "Pose le télésiège pour tracer une 3e piste.",
	AlphaOff = "Le télésiège arrive bientôt.",
})

-- Version courte, sous le nom de l'entrée dans une case étroite du catalogue.
Strings.DomainNeedsShort = table.freeze({
	Welcome100Skiers = "100 skieurs",
	SecondSlope = "2 pistes",
	Chairlift = "Télésiège",
	AlphaOff = "Bientôt",
})

-- Noms des couleurs de piste (Station.Difficulty).
Strings.Difficulty = table.freeze({
	Green = "verte",
	Blue = "bleue",
	Red = "rouge",
	Black = "noire",
})

-- Catalogue : entrées piste et téléski (avant les bâtiments).
Strings.Track = table.freeze({
	SlopeName = "Piste",
	LiftName = "Téléski",
	ChairName = "Télésiège", -- alpha, lot 2 (entrée "Chair" du catalogue)
	PriceFrom = "dès ", -- « dès 5 500 € » (DEC-126 ; prix de la piste la plus courte, calculé depuis la Config)
	SlopeDone = "Tracée",
	LiftDone = "Posé",
	SlopesDone = "Toutes tracées", -- plafond de pistes atteint (alpha : 3)
	ChairBottom = "Télésiège : pose la gare du bas dans le 2e couloir de remontée",
	SlopeStart = "Piste : pose le départ en haut du couloir bleu",
	LiftBottom = "Téléski : pose la gare du bas dans le couloir orange",
	LiftTopNext = "Vise la gare du haut.",
	ReadyToValidate = "prêt à valider",
	-- Boutons tactiles L1 / R1 selon l'entrée choisie.
	TouchUndoPoint = "Retirer",
	TouchValidate = "Valider",
	TouchUndoStation = "Reprendre",
	TouchSuggested = "Conseillé", -- R1 en mode simple : piste ou téléski conseillé
	SuggestedLiftName = "Téléski conseillé",
})

-- Guide de prise en main (§8 sexies) : une ligne en bas de l'écran tant que la station n'est pas ouverte.
Strings.Guide = table.freeze({
	FlagStart = "Départ",
	FlagFinish = "Arrivée",
	StartAdjusted = "Départ ramené dans le couloir bleu.",
	RouteReady = "Tracé calculé : valide-le !",
	RouteAdjusted = "Tracé ajusté automatiquement : valide-le !",
	RouteAuto = "Arrivée choisie automatiquement.",
	SuggestedSlopeSent = "Piste conseillée : envoi…",
	AdvancedOn = "Mode avancé : pose les points un par un.",
	AdvancedOff = "Mode simple : départ, arrivée, le tracé se calcule.",
	RefusedPrefix = "Impossible : ",
	AdvancedAction = "mode avancé",
	SimpleAction = "mode simple",
	SuggestedAction = "conseillé",
	AutoNote = "ajusté au couloir",
	TouchAdvanced = "Avancé",
})

-- Touches à citer dans une étape du guide (nom du bouton selon l'appareil actif).
export type GuideKeys = {
	toggle: string,
	select: string,
	confirm: string,
	validate: string,
	undo: string,
	cancel: string,
}

-- Texte d'une étape (GuideRules.StepId). `advanced` : mode avancé (points un par un).
function Strings.GuideStep(step: string, keys: GuideKeys, advanced: boolean): string
	if step == "OpenBuild" then
		return `Ouvre la construction ({keys.toggle})`
	elseif step == "SelectSlope" then
		return `Choisis « Piste » ({keys.select})`
	elseif step == "SlopeStart" then
		if advanced then
			return `Mode avancé : pose le départ en haut du couloir bleu ({keys.confirm})`
		end
		return `Pose le départ en haut du couloir bleu ({keys.confirm}) · piste conseillée en 1 pression : {keys.validate}`
	elseif step == "SlopeFinish" then
		return `Pose l'arrivée en bas du couloir ({keys.confirm}) : le tracé se calcule tout seul`
	elseif step == "SlopePoints" then
		return `Pose 2 ou 3 points en descendant, puis l'arrivée en bas ({keys.confirm})`
	elseif step == "SlopeValidate" then
		if advanced then
			return `Valide la piste ({keys.validate}) ou pose un point plus bas ({keys.confirm})`
		end
		return `Valide la piste ({keys.confirm} ou {keys.validate}) · changer l'arrivée : {keys.undo}`
	elseif step == "SelectLift" then
		return `Piste tracée ! Choisis « Téléski » ({keys.select})`
	elseif step == "LiftSuggested" then
		return `Pose le téléski conseillé ({keys.confirm})`
	elseif step == "LiftBottom" then
		return `Pose la gare du bas près de l'arrivée de la piste ({keys.confirm})`
	elseif step == "LiftTop" then
		return `Pose la gare du haut près du départ de la piste ({keys.confirm})`
	elseif step == "Finish" then
		return "Relie la piste et le téléski : gares près du départ et de l'arrivée"
	elseif step == "Opened" then
		return "Station ouverte ! Les skieurs arrivent"
	end
	return ""
end

-- Bornes citées dans les refus du guide (lues dans Config/Economy par le HUD).
export type GuideNumbers = {
	slopeMin: number,
	slopeMax: number,
	liftMin: number,
	liftMax: number,
	reach: number,
}

-- Refus expliqué en clair dans la ligne du guide (code ActionError ou local), selon la piste ou le téléski.
function Strings.GuideRefusal(category: string, code: string, keys: GuideKeys, numbers: GuideNumbers): string
	if category == "Slope" then
		if code == "OutOfZone" then
			return "Hors du couloir bleu : vise dans le couloir"
		elseif code == "NotDownhill" then
			return "Ce point remonte : vise plus bas"
		elseif code == "TooShort" then
			return `Trop court : {numbers.slopeMin} m minimum, pose l'arrivée plus bas`
		elseif code == "TooLong" then
			return `Trop long : {numbers.slopeMax} m maximum (retirer : {keys.undo})`
		elseif code == "NotLinked" then
			return `Trop loin du téléski : départ et arrivée à {numbers.reach} m des gares`
		elseif code == "Funds" then
			return "Pas assez d'argent pour cette piste"
		elseif code == "Invalid" then
			return "Point trop proche du précédent"
		elseif code == "Cap" then
			return "Une seule piste : démolis-la pour la retracer"
		end
	elseif category == "Lift" then
		if code == "OutOfZone" then
			return "Hors du couloir orange"
		elseif code == "NotDownhill" then
			return "La gare du haut doit être plus haut que celle du bas"
		elseif code == "TooShort" then
			return `Trop court : {numbers.liftMin} m minimum`
		elseif code == "TooLong" then
			return `Trop long : {numbers.liftMax} m maximum`
		elseif code == "NotLinked" then
			return `Gares trop loin de la piste : {numbers.reach} m maximum`
		elseif code == "Funds" then
			return "Pas assez d'argent pour le téléski"
		elseif code == "Invalid" then
			return "Gares trop proches"
		elseif code == "Cap" then
			return "Un seul téléski : démolis-le pour le déplacer"
		end
	end
	if code == "TooFar" then
		return `Trop loin de ton personnage : quitte ({keys.cancel}) et rapproche-toi`
	end
	return (Strings.Errors :: any)[code] or Strings.Errors.Invalid
end

Strings.Hud = table.freeze({
	Loading = "Chargement de ta station…",
	ObjectivePrefix = "Objectif : ",
	ObjectiveReward = "prime",
	ObjectivesDone = "Tous les objectifs sont réussis !",
	StationClosed = "Station fermée",
	StationOpen = "Station ouverte",
	StationForced = "Station ouverte (test Studio)",
	Locked = "À l'ouverture",
	BuildTitle = "Construire",
	ObjectiveReached = "Objectif réussi !",
})

-- Aides de commandes : « {touche} : {action} ».
Strings.Actions = table.freeze({
	ToggleBuild = "construire",
	Confirm = "poser",
	Rotate = "pivoter",
	Select = "choisir",
	RemoveHold = "maintenir pour démolir",
	Cancel = "quitter",
	Pan = "déplacer la vue",
	Zoom = "zoom",
	AddPoint = "poser un point",
	UndoPoint = "retirer le point",
	ValidateTrace = "valider la piste",
	PlaceStation = "poser la gare",
	UndoStation = "reprendre la gare",
	-- Phase 2 et 3 (HudController, BuildCatalog, GroomerScreen).
	OpenSettings = "paramètres",
	Customize = "couleurs",
	GroomerStart = "damer la piste",
	StationPanel = "détails de la station",
	RotateFine = "maintenir : au degré",
	-- Histoire (docs/ui/PHASE3_UI_HISTOIRE.md : action ToggleJournal proposée au Lead).
	Journal = "journal",
	-- OBSOLÈTE depuis DEC-071 (plus de bouton pour courir, lot U0-A) ; gardé pour un éventuel retour. DEC-061 : sprint
	-- maintenu (L3 manette, Maj gauche PC). Majuscule : MovementController s'en servait aussi comme texte
	-- du bouton tactile (Strings.Touch.Sprint est la clé visée, à lire par le Lead).
	Sprint = "Courir",
})

-- Boutons tactiles (texte court). Caractères ASCII seulement pour les flèches : les glyphes ← → ◀ ▶ ↺ ↻ sont
-- absents de la police du HUD (vu en jeu le 2026-12-06 : « ← / → » affiché « +/+ »).
Strings.Touch = table.freeze({
	ToggleBuild = "Construire",
	Confirm = "Poser",
	RotateLeft = "< Pivoter",
	RotateRight = "Pivoter >",
	SelectPrev = "<",
	SelectNext = ">",
	Remove = "Démolir",
	Upgrade = "Améliorer",
	ToggleAdvanced = "Avancé",
	Cancel = "Quitter",
	-- Phase 3 (boutons tactiles proposés au Lead : Customize, GroomerStart).
	Customize = "Couleurs",
	GroomerStart = "Damer",
	-- Histoire : sur tactile, toucher la ligne de mission du HUD ouvre le journal (UI/StoryHud).
	Journal = "Journal",
	-- OBSOLÈTE depuis DEC-071 (course au joystick poussé à fond) : DEC-061, bouton tactile du sprint.
	Sprint = "Courir",
})

-- Jalon 5 : refus propres à l'amélioration (BuildUpgrade).
Strings.UpgradeErrors = table.freeze({
	Cap = "Déjà au niveau maximum.",
	Invalid = "Cet élément ne s'améliore pas.",
})

-- Jalon 5 : bulles des visiteurs (VisitorTypes.Bubbles), GDD §5.
Strings.Bubbles = table.freeze({
	[1] = "Pas de skis à louer !",
	[2] = "J'ai froid, un chocolat ?",
	[3] = "Trop d'attente…",
	[4] = "Super piste !",
})

-- Jalon 5 : panneau de la station (étoiles, réputation, revenu, skieurs).
Strings.Visitors = table.freeze({
	StarOn = "★",
	StarOff = "☆",
	Gift = "Offert",
	GiftReceived = "Palier atteint : une décoration offerte !",
	UpgradeAction = "améliorer",
	MaxLevel = "niveau max",
})

Strings.TapAgainToRemove = "Touche encore « Démolir » pour confirmer."

function Strings.Placed(name: string, cost: string): string
	return `{name} construit : -{cost}`
end

function Strings.Removed(name: string, refund: string): string
	return `{name} démoli : +{refund} remboursés`
end

function Strings.FundsNeeded(cost: string): string
	return `Pas assez d'argent : il faut {cost}.`
end

function Strings.Upgraded(name: string, level: number, cost: string): string
	return `{name} amélioré au niveau {level} : -{cost}`
end

function Strings.GiftPlaced(name: string): string
	return `{name} posé : offert !`
end

function Strings.StarReached(stars: number): string
	-- DEC-068 : 4e et 5e étoiles (la dernière dit que la montagne est au sommet).
	if stars >= 5 then
		return "5e étoile ! Ta station est au sommet de la montagne !"
	elseif stars == 4 then
		return "4e étoile ! Les skieurs te recommandent partout !"
	end
	return `Ta station gagne sa {stars}{if stars == 1 then "re" else "e"} étoile !`
end

-- « ★★☆ · Réputation 52 » (ancien HUD MET_Hud). Créateur (2026-12-12) : une seule unité affichée, €/s ; le revenu
-- (doublon du compteur €/s sous l'argent, UI/IncomeLine) et les skieurs (Ma station, onglet Station) sont retirés.
-- `_income` et `_skiers` restent dans la signature pour l'appelant (Controllers/HudController, Lead Luau).
function Strings.StationLine(stars: string, reputation: number, _income: string, _skiers: number): string
	return `{stars} · Réputation {math.floor(reputation + 0.5)}`
end

-- Aide de survol : « Location niv. 1 · améliorer : 120,00 € » ou « Café niv. 2 (max) ».
function Strings.UpgradeHint(name: string, level: number, cost: string?): string
	if cost then
		return `{name} niv. {level} · améliorer : {cost}`
	end
	return `{name} niv. {level} (max)`
end

function Strings.Removing(name: string): string
	return `Démolition : {name}…`
end

-- Ligne d'état pendant le tracé : « Piste · 4 points · 248 m · 64,80 € · bleue ».
function Strings.SlopeStatus(points: number, meters: number, price: string, difficulty: string): string
	return `Piste · {points} point{if points > 1 then "s" else ""} · {math.floor(meters + 0.5)} m · {price} · {difficulty}`
end

function Strings.LiftStatus(meters: number, price: string): string
	return `Téléski · {math.floor(meters + 0.5)} m · {price}`
end

-- Ligne d'état du téléski conseillé : « Téléski conseillé · 290 m · 100,00 € ».
function Strings.SuggestedLiftStatus(meters: number, price: string): string
	return `Téléski conseillé · {math.floor(meters + 0.5)} m · {price}`
end

function Strings.SlopePlaced(meters: number, price: string, difficulty: string): string
	return `Piste {difficulty} de {math.floor(meters + 0.5)} m tracée : -{price}`
end

function Strings.LiftPlaced(meters: number, price: string): string
	return `Téléski de {math.floor(meters + 0.5)} m posé : -{price}`
end

-- Alpha, lot 2 : ligne d'état et confirmation du télésiège (« Télésiège de 320 m posé : -1 200,00 € »).
function Strings.ChairStatus(meters: number, price: string): string
	return `Télésiège · {math.floor(meters + 0.5)} m · {price}`
end

function Strings.ChairPlaced(meters: number, price: string): string
	return `Télésiège de {math.floor(meters + 0.5)} m posé : -{price}`
end

-- Panneau de la station (alpha, lot 2) : forfait domaine et attractivité (« Forfait 8,00 € · Attrait ×1,80 »).
-- `price` déjà mis en forme par Format.Money ; `attract` : multiplicateur d'arrivées (1 = aucun bonus).
function Strings.DomainLine(price: string, attract: number): string
	local value = string.gsub(string.format("%.2f", attract), "%.", ",")
	return `Forfait {price} · Attrait ×{value}`
end

-- Remontées en service (« 2 remontées en service ») ; `placed` : remontées posées. Une remontée posée mais hors
-- service : quoi faire (DEC-018).
function Strings.OperatingLifts(count: number, placed: number): string
	if count < placed then
		local idle = placed - count
		return `{idle} remontée{if idle > 1 then "s" else ""} à l'arrêt : relie-{if idle > 1 then "les" else "la"} à une piste`
	end
	if count <= 0 then
		return "Aucune remontée en service"
	end
	return `{count} remontée{if count > 1 then "s" else ""} en service`
end

-- Noms de touches sans glyphe de flèche (à utiliser par InputController.GetLabel à la place de ← → ↑ ↓,
-- absents de la police). Clés = noms d'Enum.KeyCode. Composite gauche + droite : KeyNames.LeftRight / DPadLeftRight.
Strings.KeyNames = table.freeze({
	Left = "Flèche gauche",
	Right = "Flèche droite",
	Up = "Flèche haut",
	Down = "Flèche bas",
	LeftRight = "Flèches gauche / droite",
	DPadLeft = "Croix dir. gauche",
	DPadRight = "Croix dir. droite",
	DPadUp = "Croix dir. haut",
	DPadDown = "Croix dir. bas",
	DPadLeftRight = "Croix dir. gauche / droite",
})

-- Textes flottants de la sensation de jeu (UI/Feedback, docs/ui/GAME_FEEL.md). Bloc tenu par ui-ux.
-- Très courts (≤ 12 caractères) : ils montent au-dessus de l'objet posé.
Strings.Feedback = table.freeze({
	Offered = "Offert",
	-- Phase 3 (GAME_FEEL.md §2 bis).
	Recolor = "Couleurs !",
	Groomed = "Damée !",
	Magnificent = "Magnifique !",
	SnowGain = "+5 Neige",
})

-- « Niv. 2 » au-dessus d'un objet amélioré.
function Strings.FeedbackLevel(level: number): string
	return `Niv. {level}`
end

-- Carte d'objectif du HUD : « il te manque 40,00 € · ~3 min » ou « prêt ! » (HudController, Lead Luau).
Strings.Objective = table.freeze({
	Missing = "il te manque ",
	Ready = "prêt !",
	MinutesPrefix = "~",
	MinutesSuffix = " min",
	Gift = "cadeau :", -- phase 3 : objectif récompensé par un objet (« (cadeau : Arche d'accueil) »)
})

-- Écran Paramètres (UI/SettingsScreen, docs/ui/SETTINGS_SPEC.md). Explications : 90 caractères au plus.
-- Valeurs des énumérations indexées par leur numéro (Types/Settings.Enums). Flèches en ASCII (« < », « > ») :
-- les glyphes de flèche manquent dans certaines polices (HUD.md §3 point 6).
Strings.Settings = table.freeze({
	Title = "Paramètres",
	Loading = "Chargement de tes réglages…",
	Watch = "Regarder", -- valeur affichée sur une ligne d'action (replayOpening)
	Go = "Partir", -- valeur affichée sur la ligne d'action « Jouer seul » / « Rejoindre un serveur public »
	Again = "Revoir", -- valeur affichée sur la ligne d'action « Revoir les aides » (2026-12-09)
	Tabs = table.freeze({
		Graphics = "Graphismes",
		Controls = "Contrôles",
		Audio = "Audio",
		Interface = "Interface",
		Comfort = "Confort",
		Cinematics = "Cinématiques",
		Session = "Partie",
		Geek = "Mode geek",
	}),
	-- Libellé et explication de chaque réglage (id = nom de la ligne dans SettingsScreen).
	Rows = table.freeze({
		robloxLevel = { label = "Niveau graphique Roblox", help = "Réglé dans le menu Roblox, pas ici." },
		preset = {
			label = "Préréglage",
			help = "Règle tous les graphismes d'un coup. Changer un détail passe en Personnalisé.",
		},
		perf = {
			label = "Mode performance",
			help = "Plus fluide sur les appareils modestes : graphismes Bas et effets réduits.",
		},
		shadows = { label = "Ombres", help = "Ombres du décor et des bâtiments. Désactivées : plus fluide." },
		post = { label = "Effets de lumière", help = "Lueur, rayons du soleil et flou de profondeur." },
		snow = { label = "Flocons et météo", help = "Quantité de flocons et de météo affichée." },
		distance = {
			label = "Décor lointain",
			help = "Jusqu'où le décor est détaillé. La silhouette de la montagne reste visible.",
		},
		tracks = { label = "Traces dans la neige", help = "Traces laissées par les skieurs sur les pistes." },
		visitors = {
			label = "Skieurs affichés",
			help = "Skieurs dessinés dans ta vallée. Le jeu compte toujours tout le monde.",
		},
		aurora = {
			label = "Aurores et feux d'artifice",
			help = "Détail des aurores boréales et des feux d'artifice.",
		},
		materials = { label = "Matériaux", help = "Simplifiés : plus léger pour la mémoire." },
		fov = { label = "Champ de vision", help = "Plus large : on voit plus, mais plus petit." },
		brightness = { label = "Luminosité", help = "Éclaircit ou assombrit l'image du jeu." },
		uiScale = {
			label = "Taille de l'interface",
			help = "Auto s'adapte à ton écran. Réglé pour cet appareil seulement.",
		},
		keyHints = {
			label = "Aides de touches",
			help = "Au début : icônes de touches pendant les premières sessions.",
		},
		colorblind = {
			label = "Mode daltonien",
			help = "Couleurs de pistes adaptées ; les symboles restent toujours.",
		},
		vibration = { label = "Vibrations", help = "La manette vibre à chaque pose, achat et récompense." },
		vibrationIntensity = { label = "Force des vibrations", help = "Force des vibrations de la manette." },
		buildSensitivity = {
			label = "Vitesse de la vue de construction",
			help = "Vitesse de déplacement de la vue de construction, pour cet appareil.",
		},
		invertY = { label = "Inverser l'axe vertical", help = "Inverse haut et bas de la caméra." },
		music = { label = "Musique", help = "Volume de la musique." },
		ambience = { label = "Ambiance", help = "Volume des bruits de la montagne : vent, remontées, foule." },
		effects = { label = "Effets", help = "Volume des sons de construction et de récompense." },
		interface = { label = "Interface", help = "Volume des clics des menus." },
		actionSounds = { label = "Sons d'action", help = "Petits sons à chaque pose, achat et récompense." },
		visualAlerts = {
			label = "Alertes visuelles",
			help = "Affiche une icône quand un son important retentit (panne, file).",
		},
		visualEffects = {
			label = "Effets visuels d'action",
			help = "Particules et textes qui s'affichent quand tu agis.",
		},
		reduceShake = { label = "Réduire les secousses", help = "Moins de secousses de caméra et d'interface." },
		reduceFlashes = { label = "Réduire les flashs", help = "Adoucit feux d'artifice, aurores et étincelles." },
		-- Arbre v2 (2026-12-09) : le même réglage règle la vue sur l'endroit des paliers de l'arbre (2 s, 1 s, aucune).
		cinematics = {
			label = "Cinématiques",
			help = "Courtes : quelques secondes. Désactivées : aussi la vue des paliers de l'arbre. Toujours passables.",
		},
		-- 2026-12-08 (retour PS5 du créateur) : bouton d'action de l'onglet Cinématiques (SettingsScreen).
		replayOpening = {
			label = "Revoir l'arrivée dans la vallée",
			help = "Rejoue la cinématique d'arrivée. Passable d'une touche ; rien n'est redonné ni changé.",
		},
		-- Nouveau début (DEC-108, ui-ux 2026-12-09) : aides du projecteur et réparation jouée. Lignes visibles seulement
		-- quand le réglage existe (section « assist » proposée au Lead) ou que l'action est branchée.
		screenHints = {
			label = "Aides à l'écran",
			help = "Montre où agir au début : écran grisé autour du bon bouton, bulle courte.",
		},
		replayHints = {
			label = "Revoir les aides",
			help = "Les aides du début reviendront au bon moment. Rien n'est perdu ni redonné.",
		},
		simplePress = {
			label = "Appui simple au lieu de maintenir",
			help = "Pour les gestes à maintenir (réparer) : un appui suffit, sans garder la touche enfoncée.",
		},
		-- Prise en main Ultra (ui-ux, 2026-12-09) : ligne d'action de l'onglet Interface (UI/Onboarding).
		replayOnboarding = {
			label = "Revoir la prise en main",
			help = "Les 4 conseils du début, en 20 secondes. Passable d'une touche.",
		},
		-- Lot V1-5 : onglet « Partie » (UI/SoloUi). Une seule des deux lignes est visible, selon l'attribut ServerKind.
		soloPlay = {
			label = "Jouer seul",
			help = "Ta station dans un serveur rien qu'à toi, sans autres joueurs. Rien n'est perdu.",
		},
		publicJoin = {
			label = "Rejoindre un serveur public",
			help = "Retrouve les autres joueurs. Ta station est sauvegardée avant de partir.",
		},
		-- DEC-097 point 10 (ui-ux, 2026-12-09) : onglet « Partie », visible quand le serveur propose les boules de neige.
		snowballHits = {
			label = "Les boules de neige peuvent me toucher", -- libellé de DEC-097 point 10
			help = "Ne change que ce qui peut te toucher : tu peux toujours lancer les tiennes.",
		},
		-- DEC-097 point 23.7 (ui-ux, 2026-12-09, docs/ui/OUVERTURE_COFFRE.md §8) : onglet Cinématiques, visible quand
		-- la sauvegarde des réglages connaît le champ (section `chests`, à ajouter par le Lead).
		fastOpen = {
			label = "Ouverture rapide des coffres",
			help = "Animations raccourcies : bandes ou carte tout de suite.",
		},
		geek = { label = "Infos techniques", help = "Pour les curieux : fluidité, réseau, mémoire." },
		fps = { label = "Images par seconde", help = "Moyenne sur la dernière seconde." },
		ping = { label = "Ping", help = "Délai du réseau vers le serveur." },
		memory = { label = "Mémoire utilisée", help = "Mémoire utilisée par Roblox sur cet appareil." },
	}),
	Values = table.freeze({
		Preset = { [1] = "Bas", [2] = "Moyen", [3] = "Élevé", [4] = "Ultra", [5] = "Personnalisé" },
		Shadows = { [0] = "Désactivées", [1] = "Simples", [2] = "Complètes" },
		Post = { [0] = "Aucun", [1] = "Lueur", [2] = "Lueur + rayons", [3] = "Tout" },
		Distance = { [0] = "Courte", [1] = "Moyenne", [2] = "Longue", [3] = "Maximale" },
		Tracks = { [0] = "Désactivées", [1] = "Courtes", [2] = "Normales", [3] = "Longues" },
		Detail = { [0] = "Simplifiés", [1] = "Détaillés" },
		UiScale = { [0] = "Auto", [1] = "Télévision", [2] = "PC", [3] = "Mobile" },
		KeyHints = { [0] = "Toujours", [1] = "Au début", [2] = "Jamais" },
		Colorblind = { [0] = "Aucun", [1] = "Protanopie", [2] = "Deutéranopie", [3] = "Tritanopie" },
		VisualEffects = { [0] = "Complets", [1] = "Réduits", [2] = "Désactivés" },
		Cinematics = { [0] = "Complètes", [1] = "Courtes", [2] = "Désactivées" },
		Geek = { [0] = "Désactivé", [1] = "Compact (coin)", [2] = "Détaillé (panneau)" },
		SnowballHits = { [0] = "Tout le monde", [1] = "Amis seulement", [2] = "Personne" },
	}),
	-- Paires Oui / Non accordées au libellé.
	Toggles = table.freeze({
		YesNo = { on = "Oui", off = "Non" },
		Masculine = { on = "Activé", off = "Désactivé" },
		MasculinePlural = { on = "Activés", off = "Désactivés" },
		FemininePlural = { on = "Activées", off = "Désactivées" },
	}),
	Suggested = " (conseillé)",
	Auto = "Auto",
	Measuring = "mesure…",
	-- Famille d'appareils des réglages propres à un appareil : « Taille de l'interface (manette) ».
	Devices = table.freeze({
		Gamepad = "manette",
		KeyboardMouse = "clavier-souris",
		Touch = "tactile",
	}),
	-- Pied de l'écran.
	Close = "Fermer",
	Reset = "Réinitialiser l'onglet",
	ResetConfirm = "Appuie encore pour réinitialiser cet onglet.",
	ResetDone = "Onglet réinitialisé.",
	TabHint = "Onglet",
	AdjustHint = "Régler",
	KeyboardHint = "Clic ou flèches gauche / droite : régler",
	TouchHint = "Touche une option pour la changer.",
	RefusedPrefix = "Impossible : ",
	NotLoaded = "réglages en cours de chargement, réessaie dans un instant.",
	Invalid = "valeur refusée.",
	-- Nom des boutons quand l'icône de la manette est indisponible.
	Keys = table.freeze({
		L1 = "L1",
		R1 = "R1",
		Square = "Carré",
		Circle = "Rond",
		DPad = "Croix dir.",
	}),
})

-- « 7 sur 10 » ou « Auto » (niveau graphique lu dans les réglages de Roblox).
function Strings.SettingsRobloxLevel(level: number?): string
	if level == nil then
		return Strings.Settings.Auto
	end
	return `{level} sur 10`
end

-- Infos techniques en une ligne (coin de l'écran) : « 60 img/s · 45 ms · 812 Mo ».
function Strings.SettingsGeekLine(fps: string, ping: string, memory: string): string
	return `{fps} · {ping} · {memory}`
end

function Strings.SettingsFps(fps: number): string
	return `{fps} img/s`
end

function Strings.SettingsPing(milliseconds: number): string
	return `{milliseconds} ms`
end

function Strings.SettingsMemory(megabytes: number): string
	return `{megabytes} Mo`
end

-- ===== Phase 3 (GDD v1.3 §10 et v1.4 ; docs/ui/PHASE3_UI.md) =====

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

-- Messages à l'écran (UI/MessageCard, docs/ui/PRISE_EN_MAIN_ULTRA.md §2.3) : titres courts des familles. Les réponses
-- aux actions, la progression, l'argent et les informations n'ont pas de titre (le texte se suffit).
Strings.Messages = deepFreeze({
	Titles = {
		Story = "Histoire",
		Objective = "Objectif",
		Marcel = "Marcel",
	},
})

-- Carrousel de prise en main (UI/Onboarding, docs/ui/PRISE_EN_MAIN_ULTRA.md §1) : 4 cartes, 15 mots au plus par texte.
-- « {key} » : touche selon l'appareil (Keys.<nom>.<appareil>). La carte 4 parle de la vitesse ×2 seulement quand elle
-- existe (attribut EarlySpeedAvailable, lot suivant) ; sinon TextNoSpeed.
-- Lecture de « la ligne bleue » (décision du Studio Director, 2026-12-09, question posée au créateur) : la barre de
-- pastilles de la fenêtre d'amélioration (UI/StepBar).
Strings.Onboarding = deepFreeze({
	Title = "Bienvenue dans ta station",
	Count = "{index} / {total}",
	Next = "Suivant",
	Previous = "Précédent",
	Skip = "Passer",
	Go = "C'est parti !",
	NextHint = "Suivant",
	SkippedInfo = "Tu peux revoir ces conseils : Paramètres › Interface.",
	Cards = {
		{
			Title = "Améliore, gagne plus",
			Text = "Améliore un bâtiment : il rapporte plus d'€/s et attire plus de skieurs.",
			Where = "{key} Améliorer, devant un bâtiment",
			WhereKey = "Upgrade",
		},
		{
			Title = "Remplis les pastilles",
			Text = "Chaque pastille = plus de skieurs et plus d'argent. Monte aussi la capacité !",
			Where = "Dans la fenêtre d'amélioration",
		},
		{
			Title = "L'arbre de Marcel",
			Text = "Chaque niveau donne des ❄. Dépense-les dans l'arbre pour améliorer toute ta station.",
			Where = "Dès le niveau 3 · {key} Ma station › Arbre",
			WhereKey = "Station",
		},
		{
			Title = "C'est parti !",
			Text = "Suis les empreintes bleues jusqu'à la plaque. Pressé ? {key} : vitesse ×2 !",
			TextNoSpeed = "Suis les empreintes bleues jusqu'à la plaque : elle t'attend !",
			Where = "Prochain achat : {name}",
			WhereKey = "Speed",
		},
	},
	-- Touches citées dans les cartes, par appareil (jamais d'icône seule sur tactile : un mot).
	Keys = {
		Upgrade = { Gamepad = "[Carré]", KeyboardMouse = "[E]", Touch = "Touche" },
		Station = { Gamepad = "[croix haut]", KeyboardMouse = "[N]", Touch = "Icône 🌲 :" },
		-- Speed : manette et clavier lus dans Config/InputActions (UI/SpeedTileRules, lot U1-UI-2) ; seul Touch sert.
		Speed = { Gamepad = "L1", KeyboardMouse = "G", Touch = "La tuile 👟" },
	},
	-- Mini-scènes (vraies briques du jeu : icônes, pastilles, jauge, badge de niveau).
	Scene = {
		LevelTwo = "Niv. 2",
		BeautyGain = "+ €/s", -- DEC-185 : beauté retirée (avant : « +30 beauté »)
		GainGauge = "Recette",
		Ads = "Publicité · + skieurs",
		Cable = "Câble · + capacité",
		Waiting = "Trop d'attente !",
		Coins = "+1 000 €", -- DEC-126 : ×100, sans centimes (avant : « +10,00 € »)
		LevelThree = "Niveau 3 ! +1 ❄",
		Badge = "Niv. 3",
	},
	-- Aide du journal (UI/StoryJournal).
	JournalLine = "Revoir la prise en main",
	JournalKey = { Gamepad = "Triangle", KeyboardMouse = "clic", Touch = "touche" },
	-- Table de traduction future (même clé que les textes français ; non affichée).
	English = {
		Cards = {
			{
				Title = "Prettier means busier",
				Text = "Upgrade a building: it gets prettier, and your resort draws more skiers.",
			},
			{ Title = "Fill the pips", Text = "Each pip means more skiers and more money. Raise capacity too!" },
			{
				Title = "Marcel's tree",
				Text = "Each level gives ❄. Spend them in the tree to improve your whole resort.",
			},
			{ Title = "Let's go!", Text = "Follow the blue footprints to the plate. In a hurry? {key}: speed ×2!" },
		},
	},
})

-- Cinématiques (CinematicController, D12) : clés lues par CinematicController.Text(key) (chaînes seulement au
-- premier niveau) ; sous-tables pour les cinématiques d'histoire du chapitre 1 (CHAPITRE_01_HERITAGE.md §6).
Strings.Cinematic = deepFreeze({
	Skip = "Passer",
	-- 2026-12-13 (tests du 12/12 « impossible de passer la cinématique ») : « L'héritage » se passe en MAINTENANT la
	-- touche (HeritagePlayer, SkipHoldSeconds) ; l'indice disait « Passer » et un appui court ne faisait rien. Texte
	-- PROVISOIRE du Lead, ui-ux à relire.
	SkipHold = "Maintenir pour passer",
	SkipHintPrefix = "Passer : ",
	KeyGamepad = "Croix",
	KeyKeyboard = "Espace",
	ArrivalTitle = "Ta vallée t'attend",
	ReturnTitle = "Bon retour dans ta station",
	Welcome = "Bienvenue ! Suis le guide en bas de l'écran.",
	Prologue = {
		ThirtyYearsAgo = "Il y a trente ans…",
		Today = "Aujourd'hui",
		EmileLine = "Ce soir, on ferme. Pour toujours… ou presque.",
		Title = "Mountain Empire Tycoon",
		Subtitle = "L'héritage de la montagne",
	},
	FirstGlow = {
		ThatEvening = "Le soir venu…",
		EmileLine = "Quand la Lueur brille, quelqu'un te montre le chemin.",
		End = "Fin du chapitre 1 — L'héritage",
	},
	ResortReopens = {
		Title = "La station rouvre !",
	},
	-- Cinématiques v2 (tâche B4, CINEMATIQUE_OUVERTURE_V2.md v2.1 §1.3, §1.5, §2.2, §2.3 ; DEC-049). Écrit par le Lead
	-- (exception accordée par le Studio Director, ui-ux absent) : À RELIRE par ui-ux. Anglais : Strings.CinematicEnglish.
	-- Ouverture de 21 s (plan validé par le créateur, 2026-12-07) : textes du Lead, À RELIRE par ui-ux.
	Opening = {
		Line1 = "Il y a trente ans, Marcel a fermé sa station.",
		Line2 = "Ses pistes se sont endormies sous la neige.",
		Line3 = "Aujourd'hui, la vallée t'attend.",
		Line4 = "Marcel t'a confié sa station.",
		WordBuild = "Construis !",
		WordWelcome = "Accueille !",
		WordCash = "Encaisse !",
		Title = "Mountain Empire Tycoon", -- logo (titre et sous-titre dessinés ensemble)
		Subtitle = "Deviens le maître de la vallée",
		Letter = "Suis la Lueur bleue", -- écrit sur la lettre (texte du monde)
		DisabledBanner = "Une lettre de Marcel : « Suis la Lueur bleue. »",
		SkipGlyph = "◯", -- indice « ◯ Passer » (manette)
	},
	-- Carnet d'Émile v2.3 (DEC-098, docs/narrative/CINEMATIQUE_OUVERTURE_V2.md §2.2 et §2.3) : le carnet débloque le
	-- choix du plan de la station. Banner : version « Désactivée » (pas de prise de caméra) ; versions courte et
	-- « Réduire les mouvements » : mêmes textes (seuls la durée et le mouvement changent).
	Notebook = {
		Page = "Trois plans pour ma station. Lequel sera le tien ?", -- de la main d'Émile, sur la page (K2, texte du monde)
		Title = "Choisis ton plan !", -- K4, ≤ 30 caractères (spec B6 §6.2, relecture ui-ux constat 16)
		Banner = "Le carnet de Marcel : choisis ton plan !",
		BuildHint = "Construire",
		BuildKeyGamepad = "△",
		BuildKeyKeyboard = "B",
	},
	-- Village de montagne (docs/narrative/CINEMATIQUES_VILLAGE.md §1.2, §2.2 ; scène VillageScene, textes OpenCount,
	-- OpenMarcel, OpenTitle, CompleteMarcel, CompleteTitle). Répliques de Marcel gardées par le Studio Director.
	-- Anglais (doublage éventuel, D13) : Strings.CinematicEnglish.Village.
	Village = {
		OpenCount = "1 000 clients !",
		OpenMarcel = "Marcel : Ce train ne s'arrête plus ici… pas encore !",
		OpenTitle = "Le village se réveille !",
		CompleteMarcel = "Marcel : Tout le village est réveillé… comme à la belle époque !",
		CompleteTitle = "Le village renaît !",
	},
	-- « L'héritage d'Émile » v2 (DEC-109) : les 4 sous-titres approuvés par le créateur le 2026-12-09, mot pour mot,
	-- aucune 5e ligne. Lus par client/Cinematic/HeritagePlayer (repli : Config/HeritageCinematic.Subtitles). Écrit par
	-- le Lead (exception accordée par le Studio Director) : À RELIRE par ui-ux.
	Heritage = {
		Sub1 = "Il y a 30 ans, Marcel faisait vivre cette station.",
		Sub2 = "Puis, hiver après hiver, les skieurs ne sont plus venus.",
		Sub3 = "Un soir, il a tout arrêté.",
		Sub4 = "Aujourd'hui, c'est à toi de la faire revivre.",
		-- DEC-163 (audit des débuts, 2026-12-12 ; ligne accordée au Lead par le Studio Director, À RELIRE par ui-ux) :
		-- bilan à la fin de la scène (Controllers/SceneEarningsController) ; {amount} = Format.Money (« 350 € »).
		SceneEarnings = "+{amount} pendant la scène",
	},
	-- Ouverture « Marcel sur son banc » (DEC-192 point 7) : textes du créateur, mot pour mot. Trois lignes en bas de
	-- l'écran et la bulle de Marcel (UI/OpeningPhrases ; instants : Config/HandsOnOpening.Phrases).
	HandsOnOpening = {
		Phrase1 = "La station de Marcel… autrefois pleine de vie.",
		Phrase2 = "Les années ont passé. Les skieurs ne sont jamais revenus.",
		Phrase3 = "Aujourd'hui, quelqu'un arrive enfin.",
		Bubble = "Bon… à toi de la faire revivre.",
	},
})

-- Textes anglais des cinématiques v2 (mêmes clés que Strings.Cinematic.Opening / Notebook). Choisis par
-- Config/CinematicShots.Language (« FR » tant que le jeu n'est pas traduit).
Strings.CinematicEnglish = deepFreeze({
	Opening = {
		Line1 = "Thirty years ago, Marcel closed his resort.",
		Line2 = "His slopes fell asleep under the snow.",
		Line3 = "Today, the valley is waiting for you.",
		Line4 = "Marcel left his resort to you.",
		WordBuild = "Build!",
		WordWelcome = "Welcome!",
		WordCash = "Cash in!",
		Title = "Mountain Empire Tycoon",
		Subtitle = "Become the master of the valley",
		Letter = "Follow the blue Glow",
		DisabledBanner = "A letter from Marcel: “Follow the blue Glow.”",
		SkipGlyph = "◯",
	},
	Notebook = {
		Page = "Three plans for my resort. Which one will be yours?",
		Title = "Choose your plan!",
		Banner = "Marcel's notebook: choose your plan!",
		BuildHint = "Build",
		BuildKeyGamepad = "△",
		BuildKeyKeyboard = "B",
	},
	Village = {
		OpenCount = "1,000 guests!",
		OpenMarcel = "Marcel: That train doesn't stop here anymore… not yet!",
		OpenTitle = "The village is waking up!",
		CompleteMarcel = "Marcel: The whole village is awake… just like the good old days!",
		CompleteTitle = "The village is alive again!",
	},
	Heritage = {
		Sub1 = "Thirty years ago, Marcel kept this resort alive.",
		Sub2 = "Then, winter after winter, the skiers stopped coming.",
		Sub3 = "One evening, he shut it all down.",
		Sub4 = "Today, it's your turn to bring it back to life.",
		SceneEarnings = "+{amount} during the scene",
	},
	HandsOnOpening = {
		Phrase1 = "Marcel's resort… once so full of life.",
		Phrase2 = "Years went by. The skiers never came back.",
		Phrase3 = "Today, someone finally arrives.",
		Bubble = "Well… your turn to bring it back to life.",
	},
})

-- Lieux de beauté (Economy.Beauty.Places : Base, Rental, Cafe) et textes de la beauté.
Strings.Beauty = deepFreeze({
	Title = "Beauté",
	Places = {
		Base = "Pied des pistes",
		Rental = "Location",
		Cafe = "Café",
		Village = "Village", -- DEC-087 : 4e lieu à paliers (Economy.Beauty.TierPlaces)
	},
	-- Lieu le plus faible (panneau de la station) : ce qu'il manque, en une phrase.
	Weakest = {
		Base = "Le pied des pistes est tout nu : décore près de la gare du bas",
		Rental = "La location manque de charme : décore autour",
		Cafe = "Le café manque de charme : décore autour",
	},
	-- Lieu pas encore construit (vaut 0).
	Missing = {
		Base = "Pose un téléski pour avoir un pied des pistes",
		Rental = "Construis la location pour la décorer",
		Cafe = "Construis le café pour le décorer",
	},
	AllMax = "Les 3 lieux sont magnifiques !",
	OutOfPlaces = "Hors des lieux : 0", -- aperçu de pose d'une décoration à plus de 30 m de tout lieu
	Magnificent = "Lieu magnifique !",
	PointsSuffix = " beauté", -- « +16 beauté » sous une décoration du catalogue
})

-- DEC-087 : paliers de beauté par lieu (docs/design/BEAUTE_QUI_RAPPORTE.md §2-§3 ; docs/ui/BEAUTE_PALIERS_UI.md).
-- Textes assemblés par UI/BeautyTierRules (règles pures, testées par BeautyTierUi.spec). Règle du §3 : chaque chiffre
-- de beauté est suivi de ce qu'il fait, en unités du jeu (« clients sur 100 »), et d'un montant en direct (€/s depuis
-- le 2026-12-12, décision du créateur : une seule unité affichée).
Strings.BeautyTiers = deepFreeze({
	-- Palier 1..4 (Config/Economy.Beauty.Tiers : 25, 50, 75, 100).
	Names = { "Coquet", "Charmant", "Superbe", "Carte postale" },
	StarOn = "★",
	StarOff = "☆",
	-- Ce que le palier fait acheter dans le lieu ; {n} = clients en plus sur 100 (cumulés : 1, 2, 4, 6).
	Effect = {
		Base = "+{n} clients sur 100 achètent aux petits stands",
		Rental = "+{n} skieurs équipés sur 100 louent des skis de test",
		Cafe = "+{n} clients sur 100 prennent un chocolat",
		Village = "+{n} clients sur 100 font un achat de plus au village",
	},
	Earn = "≈ +{amount}/s", -- {amount} PAR SECONDE : « 15 € », « 0,7 € » (UI/IncomeLineRules.PerMinuteAmount)
	Line = "{place} · {tier} : {effect}",
	LineEarn = "{place} · {tier} : {effect} ({earn})",
	LineNone = "{place} : pas encore de palier (Coquet à 25 de beauté)",
	Next = "Encore {n} beauté pour {tier} : décore autour",
	-- Village (v0.2 §3, QA M2) : selon ce qui reste à acheter (attributs BeautyVillagePlatesLeft / LevelsLeft).
	NextVillagePlates = "Encore {n} beauté pour {tier} : continue le village",
	NextVillage = "Encore {n} beauté pour {tier} : améliore les commerces du village",
	-- Rien à acheter ne suffit plus pour le palier suivant : jamais une promesse impossible.
	VillageBest = "{place} : {tier}, le plus beau palier du village pour l'instant",
	Max = "{place} : Carte postale, le plus beau palier !",
	-- Aide de la carte Beauté (v0.2 M3, Economy.Beauty.VillageStationCap) : le village est borné dans la station.
	VillageCap = "Le village compte pour {cap} au plus dans la beauté de la station",
	-- Ligne courte d'un lieu (Ma station, à droite de sa jauge ; QA m2) : « ★★☆☆ · ≈ +0,1 €/s ».
	PlaceEarn = "{stars} · {earn}",
	-- BeautyNeed<Lieu> > 0 : la beauté suffit, il manque la version d'un bâtiment du lieu ({version} : « Bois »,
	-- « Réaliste », noms de Strings.Refonte.Pads.Look.Versions) ; village : un commerce au niveau {level}.
	-- v0.2 (QA M5, Economy.Beauty.TierBuildings) : guichet = location, téléski = pied des pistes, buvette = café.
	Need = {
		Base = "Passe le téléski (ou un objet du pied des pistes) en version « {version} » pour {tier}",
		Rental = "Passe le guichet en version « {version} » pour {tier}",
		Cafe = "Passe la buvette (ou un objet tout près) en version « {version} » pour {tier}",
		Village = "Monte un commerce du village au niveau {level} pour {tier}",
	},
	VersionNames = { [2] = "Bois", [3] = "Réaliste" }, -- = Strings.Refonte.Pads.Look.Versions
	-- Titre de la carte Beauté (Ma station, onglet Station) quand les paliers rapportent : « Beauté 87 · rapporte ≈ +0,2 €/s ».
	Title = "{title} · rapporte {earn}",
	-- Bannière au gain d'un palier (ProgressEvent « BeautyTier ») : titre « ★★★ Superbe ! », texte « Café : +4 clients… ».
	BannerTitle = "{stars} {tier} !",
	Banner = "{place} : {effect}",
	-- Suite de l'aperçu de pose d'une décoration (« +22 Beauté (Café) » + …).
	Preview = {
		Reach = " · {tier} !",
		ReachVersion = " · {tier} avec la version « {version} »",
		ReachLevel = " · {tier} avec un commerce niveau {level}",
		Missing = " · encore {n} pour {tier}",
	},
	-- Ligne d'état d'une plaque d'apparence « Look_* » (QA M4, attributs LookPlace / LookOpensTier ; 150 px, ≤ 20
	-- caractères) : palier ouvert par l'achat, sinon « Look seulement » (hors des lieux ou lieu déjà Carte postale).
	Look = {
		Opens = "+{points} beauté → {tier}",
		OpensTight = "+{points} → {tier}", -- repli si la ligne dépasse 20 caractères (« +4 → Carte postale »)
		Only = "Apparence seulement",
	},
})

-- « +22 Beauté (Café) » : aperçu de pose d'une décoration (BeautyRules.PlacementPreview, indicatif).
function Strings.BeautyPreview(gain: number, place: string): string
	local name = (Strings.Beauty.Places :: any)[place] or place
	return `+{math.floor(gain + 0.5)} Beauté ({name})`
end

-- « Lieu magnifique ! Café » (toast du palier 100 d'un lieu).
function Strings.BeautyMagnificent(place: string): string
	local name = (Strings.Beauty.Places :: any)[place] or place
	return `{Strings.Beauty.Magnificent} {name} : 100`
end

-- Notes de la station (affichage seulement, aucun argent ; NoteRules).
Strings.Notes = deepFreeze({
	PanelTitle = "Ta station",
	Global = "Note",
	Reputation = "Réputation",
	Service = "Service",
	Trend = {
		Up = "en hausse",
		Down = "en baisse",
		Flat = "stable",
	},
	Criteria = {
		Wait = "Attente",
		Welcome = "Accueil",
		Food = "Restauration",
		Upkeep = "Entretien",
	},
	-- Critère le plus faible : quoi faire.
	Advice = {
		Wait = "Attente : la file est longue, améliore le téléski",
		Welcome = "Accueil : construis la location",
		Food = "Restauration : construis ou améliore le café",
		Upkeep = "Entretien : dame ta piste",
	},
	AllGood = "Service impeccable !",
	Closed = "Ouvre ta station pour être noté",
	WeakestTag = "à améliorer",
	MoreHint = "détails", -- aide de touche du panneau replié
	LessHint = "réduire", -- aide de touche du panneau complet
})

-- « Note 82 · Réputation 50 (en hausse) » ; la flèche dessinée accompagne toujours le mot (jamais la couleur seule).
function Strings.NotesLine(note: number, reputation: number, trend: string): string
	local word = (Strings.Notes.Trend :: any)[trend] or Strings.Notes.Trend.Flat
	return `{Strings.Notes.Global} {math.floor(note + 0.5)} · {Strings.Notes.Reputation} {math.floor(reputation + 0.5)} ({word})`
end

-- Onglet « Station » de Ma station (UI/StationBoardView) : le panneau de la station dans une fenêtre (retour PS5 du
-- créateur, 2026-12-07 : il ne reste plus ouvert par-dessus le jeu).
Strings.StationBoard = table.freeze({
	Closed = "Ta station n'est pas encore notée",
	ClosedHint = "Elle sera notée dès qu'elle ouvrira : une piste reliée à un téléski.",
	Next = "À faire : {text}",
})

-- Neige de la piste (SnowRules.StateOf : Groomed ≥ 60, Marked ≥ 20, Tracked).
Strings.Snow = deepFreeze({
	Title = "Neige",
	States = {
		Groomed = "Damée",
		Marked = "Marquée",
		Tracked = "Tracée",
	},
	NoSlope = "Pas encore de piste",
	Regroom = "Neige marquée : redame ta piste",
	NeverGroomed = "Neige tracée : dame ta piste pour la note",
})

-- « Beauté 31 · Service 68 · Neige Tracée » (panneau replié).
function Strings.StationSummary(beauty: number, service: number, snowState: string): string
	local snow = (Strings.Snow.States :: any)[snowState] or snowState
	return `{Strings.Beauty.Title} {math.floor(beauty + 0.5)} · {Strings.Notes.Service} {math.floor(service + 0.5)} · {Strings.Snow.Title} {snow}`
end

-- « Neige : Damée (82 %) ».
function Strings.SnowLine(state: string, quality: number): string
	local name = (Strings.Snow.States :: any)[state] or state
	return `{Strings.Snow.Title} : {name} ({math.floor(quality + 0.5)} %)`
end

-- Dameuse (GroomerController, UI/GroomerScreen). Les clés Done, Stopped, Refused, NoGroomer, NoSlope, Busy
-- reprennent celles du repli de GroomerController (même sens).
Strings.Groomer = deepFreeze({
	Title = "Dameuse",
	Start = "Damer la piste",
	Done = "Piste damée !",
	Stopped = "Passage terminé : les tronçons déjà damés le restent.",
	Refused = "Impossible de démarrer la dameuse.",
	NoGroomer = "Construis d'abord le garage de la dameuse.",
	NoSlope = "Trace d'abord une piste.",
	Busy = "La dameuse est déjà en route.",
	-- 2026-12-08 : damage de nuit seulement ({minutes} remplacé par GroomerController).
	Daytime = "La dameuse sort la nuit, comme dans une vraie station. Nuit dans {minutes} min.",
	-- Bouton « Damer la piste » grisé le jour (GroomerScreen, StationBoardView, StationPanel ; RefonteView.NightIn).
	WaitNight = "Damer : nuit dans {minutes} min",
	-- QA m1 (2026-12-09) : la nuit, ligne grisée au-dessus de « Damer la piste » (ne prend pas Carré) ; le panneau
	-- « Améliorer » du garage revient le jour (GroomerSheetRules.NightUpgradeLine, RefonteView.DayIn).
	UpgradeAtDay = "Améliorer la dameuse : de jour (dans {minutes} min)",
	Boarding = "La dameuse sort du garage…",
	Arrived = "En haut ! Le passage se termine…",
	Throttle = "avancer (maintenir)",
	Steer = "décaler",
	Exit = "quitter",
	TouchThrottle = "Avancer",
	TouchExit = "Quitter",
	Idle = "Maintiens l'accélérateur pour monter la piste",
	GoToGarage = "Va devant ton garage pour damer",
	-- Test PS5 du 2026-12-10 : plus de touche manette pour la dameuse (départ par le bouton du tableau de Ma station).
	StartFromBoard = "Damer la piste : Ma station, onglet Station",
	Locked = "Garage de la dameuse : à 2 étoiles",
	NotBuilt = "Construis le garage de la dameuse (catalogue)",
	-- Lot U0-B (P3) : piste que la dameuse va prendre ou prend (attributs GroomerNext*, Groomer* ; {color} :
	-- Strings.Difficulty, « verte », « bleue »…) et avancement de la mission 7.2 (SlopesGroomed / SlopesTotal).
	StartSlope = "Damer la piste {color}", -- bouton devant le garage
	TitleSlope = "Dameuse · piste {color}", -- écran de conduite
	SlopesGroomed = "Pistes damées {n} / {total}", -- ligne d'objectif de la 7.2 (haut de l'écran)
	NextSlope = "Prochaine sortie : la piste {color}",
	AllGroomed = "Toutes tes pistes sont damées !",
	-- DEC-085 (dameuse améliorable, UI/GroomerSheetRules) : fin d'une session enchaînée (GroomerController remplace
	-- {count}), réplique de Lina quand elle apprend l'enchaînement (texte du narrative-designer, chapitre 7 v1.1).
	DoneChain = "{count} pistes damées !",
	LinaChain = "Lina : « Un secret de pilote : une seule pression, et ta dameuse enchaîne toutes les pistes de la nuit. Je te laisse faire ! » Enchaînement appris.",
	-- Écran de conduite : régulateur (voyant ● allumé / ○ prêt, jamais la couleur seule) et enchaînement.
	CruiseOn = "● Régulateur",
	CruiseOff = "○ Régulateur",
	ThrottleCruise = "une pression : régulateur · maintenir : avancer",
	CruiseIdle = "Appuie une fois sur {key} : la dameuse avance seule",
	CruiseRunning = "La dameuse avance seule. Rappuie sur {key} pour t'arrêter.",
	Leg = "Piste {leg} / {legs}", -- titre pendant un enchaînement, couleur inconnue
	LegTitle = "Piste {leg} / {legs} · {color}", -- « Piste 2 / 5 · bleue »
	Transfer = "En route vers la piste suivante…",
	ArrivedChain = "Dernière piste finie ! Retour au garage…",
	ExitChain = "quitter (les pistes damées le restent)",
	TouchCruise = "Régulateur",
	TouchStop = "Arrêter",
	TouchKey = "le bouton", -- {key} des phrases du régulateur sur écran tactile
	-- Panneau du garage (UI/UpgradePanel) : « avant → après » en unités du jeu, aide de la ligne choisie, porte.
	Sheet = {
		SpeedSlope = "Piste {color} : {before} s → {after} s",
		SpeedSlopeMax = "Piste {color} : {before} s",
		SpeedAny = "Ta piste : {before} s → {after} s",
		SpeedAnyMax = "Ta piste : {before} s",
		SpeedKmh = "Vitesse : {before} → {after} km/h",
		SpeedKmhMax = "Vitesse : {before} km/h",
		WidthFirst = "Reste damée +{after} % plus longtemps",
		Width = "Reste damée +{before} % → +{after} %",
		WidthMax = "Reste damée +{before} % plus longtemps",
		Comfort = "{feature} · sortie {before} → {after} s",
		ComfortLearned = "Déjà appris · sortie {before} → {after} s",
		ComfortMax = "Tout le confort · sortie {before} s",
		Features = {
			Cruise = "Régulateur",
			Chain = "Enchaînement",
			Cab = "Cabine chauffée",
			Panorama = "Cabine panoramique",
		},
		Parts = {
			Speed = { "Crampons d'acier", "Fraise haute vitesse", "Moteur V8" },
			Width = { "Lame élargie", "Fraise à ailes", "Peigne de finition", "Lame 12 voies" },
		},
		HelpSpeed = "{part} : la dameuse monte plus vite ({before} → {after} km/h). Tes nuits de damage raccourcissent.",
		HelpWidth = "{part} : la bande damée s'élargit, ta neige reste « Damée » plus longtemps.",
		HelpCruise = "Régulateur : une pression sur {key} et la dameuse avance seule. Rappuie pour t'arrêter.",
		HelpChainLearned = "Lina t'a déjà appris l'enchaînement : cette pastille raccourcit la sortie du garage.",
		Help = {
			Chain = "Enchaînement : une seule sortie dame toutes tes pistes, sans repasser au garage.",
			Cab = "Cabine chauffée : la dameuse sort du garage plus vite.",
			Panorama = "Cabine panoramique, toit vitré : la sortie la plus rapide.",
		},
		HelpMax = "Cette ligne est complète : ta dameuse est au top.",
		ThrottleWord = "l'accélérateur",
		Gate = "🔒 S'ouvre au niveau {level} (tu es niveau {now}).",
		GateShort = "🔒 Niv. {level}",
	},
	English = { -- traduction future (non affichée)
		StartSlope = "Groom the {color} run",
		TitleSlope = "Groomer · {color} run",
		SlopesGroomed = "Runs groomed {n} / {total}",
		NextSlope = "Next trip: the {color} run",
		AllGroomed = "All your runs are groomed!",
	},
})

-- « Piste damée 45 % ».
function Strings.GroomerProgress(progress: number): string
	return `Piste damée {math.floor(math.clamp(progress, 0, 1) * 100)} %`
end

-- Palette alpine (Config/Customization.Palette, ids stables ; 0 = couleur d'origine).
Strings.Palette = deepFreeze({
	Title = "Couleurs",
	Slots = { [1] = "Principale", [2] = "Secondaire", [3] = "Accent" },
	Original = "D'origine",
	Colors = {
		WoodDark = "Bois sombre",
		WoodLight = "Bois clair",
		SignalRed = "Rouge signal",
		Cream = "Crème",
		Render = "Enduit",
		Slate = "Ardoise",
		FirGreen = "Vert sapin",
		GlacierBlue = "Bleu glacier",
	},
	Apply = "Appliquer",
	Close = "Fermer",
	Free = "Gratuit",
	BeautyHint = "1re couleur d'une location, d'un café ou d'une gare : +10 Beauté au lieu",
	NotRecolorable = "Cet objet ne se recolore pas.",
	-- DEC-166 : choix des couleurs des bâtiments désactivé (Config/Features.BuildingColors).
	Off = "Les couleurs des bâtiments ne se choisissent plus.",
	NoTarget = "Vise ta location, ton café, ton téléski, ton garage, un banc ou un lampadaire.",
	Unchanged = "Aucune couleur changée.",
	HintsGamepad = "Croix : choisir  ·  Carré : appliquer  ·  Rond : fermer",
	HintsKeyboard = "Clic : choisir  ·  Entrée : appliquer  ·  Retour arrière : fermer",
})

-- « Principale : Bois sombre ».
function Strings.PaletteSlot(slot: number, colorName: string): string
	local name = (Strings.Palette.Slots :: any)[slot] or tostring(slot)
	return `{name} : {colorName}`
end

-- Réponse acceptée de BuildPaint (BuildController lit Strings.Painted).
Strings.Painted = "Couleurs appliquées !"

-- Catalogue défilant (UI/BuildCatalog) : catégories, états.
Strings.Catalog = deepFreeze({
	Categories = {
		Track = "Piste et remontée",
		Service = "Bâtiments",
		Decor = "Décorations",
		Landmark = "Repères",
	},
	Built = "Construit",
	ArchLocked = "Objectif carte postale",
	ArchReady = "Offerte",
	Orientation = "Orientation",
})

-- « 2 étoiles » sous une entrée verrouillée par la réputation.
function Strings.CatalogStars(stars: number): string
	return `{stars} étoile{if stars > 1 then "s" else ""}`
end

-- « Orientation 135° ».
function Strings.Orientation(degrees: number): string
	return `{Strings.Catalog.Orientation} {math.floor(degrees + 0.5) % 360}°`
end

-- ===== Histoire : chapitre 1 « L'héritage » (docs/narrative/CHAPITRE_01_HERITAGE.md v2.0, DEC-030 à DEC-032, DEC-098) =====
-- Texte de référence du narrative-designer, recopié sans réécriture. « {player} » = nom affiché du joueur
-- (Strings.StoryText). Dialogues : listes de répliques (2 lignes au plus chacune), dans l'ordre.
-- v2.0 (ui-ux, 2026-12-09) : plus aucun texte de pose libre, de déplacement ni de démolition (narration §2 point 7,
-- §11) ; longueurs vérifiées par tests/unit/StoryTexts.spec.
local FIRMIN_ALREADY = {
	"Firmin : Oh ! Tu y avais déjà pensé ? Marcel aussi devine tout, parfois.",
	"Firmin : Et si tu croises la bête des neiges, dis-lui bonjour de la part de Firmin.",
}

Strings.Story = deepFreeze({
	Speakers = {
		Marcel = "Marcel",
		Emile = "Marcel",
	},
	Dialogue = {
		Advance = "Suivant",
		SkipAll = "Tout passer",
	},
	Journal = {
		Title = "Journal",
		Tabs = {
			Story = "Histoire",
			Letter = "Lettre",
			Pages = "Journal",
			Map = "Carte",
			Souvenirs = "Souvenirs",
			Cinematics = "Cinématiques",
		},
		New = "Nouveau",
		NewPrologue = "Nouveau : le prologue",
		ReplayPrologue = "Revoir le prologue",
		ReplayFirstGlow = "Revoir « La première Lueur »",
		PrologueSummary = "Il y a trente ans, en pleine tempête, grand-père Marcel a fermé sa station en une seule nuit. Ce soir-là, une lueur bleue s'est allumée au sommet.",
		FirstGlowSummary = "Le soir venu, une lueur bleue a clignoté trois fois au sommet, puis s'est éteinte. Marcel n'était plus là.",
		-- Vue complète du journal (UI/StoryJournal, docs/ui/PHASE3_UI_HISTOIRE.md §3).
		Close = "Fermer",
		States = {
			Open = "En cours",
			Done = "Réussie",
			Locked = "À venir",
		},
		Secret = "Mission secrète",
		Optional = "Facultative : quand tu veux.",
		Steps = "Étapes",
		StepCurrent = "en cours",
		StepDone = "fait",
		NextMission = "La suite de l'histoire s'ouvre quand la mission en cours est réussie.",
		Side = "Mission secondaire",
		Heard = "Ce qui s'est dit",
		-- Carte du prochain chapitre (pas encore ouvert) : « Chapitre 3 — La vieille remontée · À venir ».
		ChapterLocked = "{title}  —  À venir",
		FindPending = "Une enveloppe de Marcel t'attend à la fin de cette mission.",
		FindNone = "Réussie avant l'arrivée de l'histoire : pas d'enveloppe.",
		SignsProgress = "Vieux panneaux restaurés : {count} / {total}",
		-- « Y aller » d'une mission (texte Story.ChNN.Mxx.Goto) : touche ajoutée après le mot (« Y aller  ·  Carré »).
		GotoKey = { Gamepad = "Carré", KeyboardMouse = "clic", Touch = "touche" },
		SouvenirsTitle = "Souvenirs de Marcel",
		SouvenirsIntro = "Chaque souvenir rejoint ta collection pour le futur musée de la station.",
		SouvenirsEmpty = "Aucun souvenir pour l'instant : chaque mission réussie cache une enveloppe de Marcel.",
		SouvenirsMore = "D'autres souvenirs de Marcel t'attendent plus loin dans l'histoire.",
		FindsTitle = "Trouvailles de Marcel",
		HelpTitle = "Comment ça marche",
		NeverRequired = "L'histoire n'est jamais obligatoire : ta station tourne même si tu l'ignores.",
		HintsGamepad = "L1 / R1 : onglets  ·  croix haut / bas : défiler  ·  Rond : fermer",
		HintsKeyboard = "Clic ou flèches gauche / droite : onglets  ·  molette : défiler  ·  Retour arrière : fermer",
		HintsTouch = "Touche un onglet  ·  glisse pour défiler",
	},
	-- Ligne de mission du HUD (UI/StoryHud) : discrète, jamais bloquante.
	Hud = {
		Label = "Histoire",
		-- Ligne du HUD quand le dernier chapitre disponible est fini (sinon : ChNN.End + Ch(N+1).Unlock).
		MoreSoon = "La suite de l'histoire arrive bientôt.",
		OpenJournal = "journal",
	},
	-- Bandeau « Nouvelle mission » (StoryEvent MissionOpened) ; « Mission réussie » en tête de la trouvaille.
	MissionOpened = "Nouvelle mission",
	MissionDone = "Mission réussie",
	Letter = {
		Greeting = "À toi, mon petit-enfant,",
		Body1 = "Cette station, je l'ai construite de mes mains. Un soir, j'ai dû tout fermer. Un jour, tu sauras pourquoi.",
		Body2 = "Elle est à toi maintenant. Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi.",
		Signature = "— Grand-père Marcel",
	},
	LetterBanner = "Une lettre de Marcel : « Suis la Lueur bleue. Ne laisse personne l'atteindre avant toi. »",
	JournalPages = {
		Slope = {
			Title = "La piste",
			Text = "Une bonne piste descend toujours, sans jamais se presser. Soigne sa neige : la montagne fait le reste.",
		},
		Skiers = {
			Title = "Les skieurs",
			Text = "Un skieur sans skis repart aussitôt. Un skieur qui a froid ne revient pas. Soigne les deux.",
		},
		Flake = {
			Title = "Le flocon",
			Text = "Le flocon garde le chemin. Six branches, six…",
		},
		Queue = {
			Title = "La file",
			Text = "Quand la file s'allonge, la montagne s'impatiente. Une perche plus rapide, et tout le monde sourit.",
		},
		SlopeNames = {
			Title = "Les noms des pistes",
			Text = "La Douce pour apprendre, la Sapinière pour flâner, le Rouge-Gorge pour les braves.",
		},
	},
	-- Chapitres 2 à 7 (docs/narrative/CHAPITRE_02..07_*.md, raccourcis pour l'écran ; contrat :
	-- docs/design/STORY_CH2_7_INTEGRATION.md §4). Par chapitre : Title (journal), Opened (message d'ouverture), End
	-- (message et carte de fin), Unlock (ligne du HUD tant que ce chapitre attend son palier ; « {Fait} » = seuil de
	-- Config/Story.Chapters). Par mission : Title, Goal (ligne du HUD, ≤ 70 caractères ; « {n} » = skieurs à
	-- accueillir, « {Fait} » = seuil de la condition), Before / After (journal), Open / Done (répliques montrées en
	-- message d'une ligne à l'ouverture et à la réussite ; « Nom : » en tête quand quelqu'un parle). Missions
	-- « scène » (attente pendant le dialogue, personnage ou cinématique pas encore là) : Goal finit par « la suite
	-- arrive toute seule » ; rien à trouver dans le monde. Écarts avec le texte : STORY_CH2_7_INTEGRATION §3.
	-- DEC-052 / DEC-053 (CINEMATIQUE_OUVERTURE_V2 v2.2 §4.1, §6) : chapitre 2 ouvert à la fin du carnet d'Émile.
	Ch02 = {
		Title = "Chapitre 2 — Les premiers clients",
		Opened = "Chapitre 2 : Les premiers clients", -- bannière (Story.Ch02.Opened)
		End = "Fin du chapitre 2 — Les premiers clients",
		Unlock = "Pour la suite : achète le carnet de Marcel",
		M1 = {
			Title = "Les sièges de Marcel",
			-- 2026-12-08 (bug PS5) : le vestige n'a aucun bouton ; le serveur compte les « Sections » du télésiège POSÉ.
			Goal = "Pose un télésiège, puis achète ses sections 1 et 2",
			Before = "Le vieux télésiège de Marcel dort dans le deuxième couloir. Marcel propose de reprendre son idée : pose un télésiège neuf avec le marteau (Triangle, onglet Bâtir), puis remets-le en état section par section dans son menu d'améliorations.",
			After = "Le bas et le milieu de la ligne sont réparés. Les poulies tournent, mais aucun siège ne repart encore. Il reste le haut de la ligne.",
			Open = {
				"Marcel : Mon vieux télésiège… Trente ans qu'il dort, mais ses pylônes tiennent encore debout.",
				"Marcel : Pose un télésiège neuf (Triangle, onglet Bâtir), puis achète ses sections, en commençant par le bas.",
			},
			Done = {
				"Marcel : Deux sections sur trois ! Il ne manque plus que le haut de la ligne.",
				"Marcel : Tiens, une enveloppe, coincée dans la gare du bas. Hum. Elle est pour toi.",
			},
		},
		-- Scène de 3 min : les 3 rumeurs arrivent une à une (UI/StoryHud), sans rien à faire.
		M2 = {
			Title = "Les rumeurs du guichet",
			Goal = "Laisse tourner ta station : écoute ce que racontent les clients",
			Before = "Les clients reviennent, et ils parlent beaucoup. Tends l'oreille.",
			After = "Tout le monde parle de la bête des neiges. Un client a vu des traces gigantesques au-dessus des sapins. Marcel, lui, dit qu'il n'a jamais vu que des traces.",
			Rumor1 = "Un client : « Au village, on dit qu'une bête énorme vit là-haut ! »",
			Rumor2 = "Une cliente : « Mon grand-père l'appelait la bête des neiges. Il n'y croyait pas… enfin, presque. »",
			Rumor3 = "Un client : « Ce matin, j'ai vu des traces gigantesques au-dessus des sapins ! »",
			Done = {
				"Marcel : La bête des neiges ? Hum. Les histoires de la vallée ont la vie dure.",
				"Marcel : Moi, en trente ans, je n'ai jamais vu que des traces. Jamais de bête.",
			},
		},
		-- Scène (empreintes et cinématique n° 3 pas encore là).
		M3 = {
			Title = "Les empreintes",
			Goal = "Marcel parle d'empreintes géantes : la suite arrive toute seule",
			Before = "Des traces gigantesques au-dessus des sapins ? Il faut en savoir plus.",
			After = "Les empreintes montaient depuis la forêt… puis s'arrêtaient net, au milieu de la pente, comme si celui qui les faisait s'était envolé. Marcel est parti faire sa ronde.",
			Open = {
				"Marcel : Un client jure avoir vu des traces énormes, près de la forêt, à côté du vieux télésiège.",
				"Marcel : Je suis allé voir. Elles montent de la forêt… et s'arrêtent net, au milieu de la pente.",
			},
			Done = {
				"Marcel : Des traces qui s'arrêtent net ? Hum. La neige garde bien ses secrets.",
				"Marcel : Rentre te mettre au chaud, {player}. Moi, je vais faire ma ronde.",
			},
		},
		-- Secrète, v1.2 (CHAPITRE_02 §3, DEC-098 : plus de pose libre) : remplir un emplacement « Banc » du front de neige
		-- autre que Bench1 (base achetée, banc de la Collection ou « Décorer pour moi »). Open : Firmin quand on lui
		-- parle (pas encore dans le monde : la demande est dans Before). Goto : bouton du journal qui ouvre l'onglet
		-- Décor sur l'emplacement de banc conseillé (UI/StoryJournal, deps.gotoMission). DoneAlready : réussite
		-- quand l'emplacement était déjà rempli au moment de parler à Firmin (StoryEvent variant « Already »).
		MS = {
			Title = "Le banc des habitués",
			Goal = "Remplis un emplacement de banc du front de neige pour Firmin",
			Before = "Un vieux monsieur regarde les skieurs, près de la buvette. Il aimerait un banc face aux pistes.",
			After = "Firmin, le premier habitué, a retrouvé son banc, face aux pistes. Ton grand-père lui a appris à skier.",
			Goto = "Y aller",
			Open = {
				"Firmin : J'ai skié ici à six ans, mon petit. Ton grand-père Marcel m'a appris le chasse-neige !",
				"Firmin : Il me faudrait un banc à moi, face aux pistes, pour regarder les skieurs. Comme avant.",
			},
			Done = {
				"Firmin : Parfait ! Je reviendrai tous les jours, tu verras.",
				"Firmin : Et si tu croises la bête des neiges, dis-lui bonjour de la part de Firmin.",
			},
			DoneAlready = FIRMIN_ALREADY,
		},
		-- Réplique « Déjà fait » de Firmin (v1.2) : même table que MS.DoneAlready.
		FirminAlready = FIRMIN_ALREADY,
	},
	Ch03 = {
		Title = "Chapitre 3 — La vieille remontée",
		Opened = "Chapitre 3 : La vieille remontée",
		End = "Fin du chapitre 3 — La vieille remontée",
		Unlock = "Pour la suite : répare la section 2 du télésiège de Marcel",
		M1 = {
			Title = "Le haut de la ligne",
			Goal = "Répare la section 3 du télésiège de Marcel",
			Before = "Il ne manque plus que le haut de la ligne. Après, les vieux sièges de Marcel pourront repartir.",
			After = "Le dernier tronçon est réparé. Le vieux télésiège s'est remis à chanter.",
			Open = {
				"Marcel : Le dernier tronçon, tout en haut. Après ça, mes vieux sièges pourront repartir.",
				"Marcel : Le siège qui pendait au câble, le premier jour ? Il attend ce moment depuis trente ans.",
			},
			Done = { "Marcel : Tu entends ? Le vieux télésiège chante à nouveau. Trente ans que j'attendais ça." },
		},
		-- Scène (cinématique n° 4 pas encore là).
		M2 = {
			Title = "La photo",
			Goal = "Le vieux siège a lâché une boîte : la suite arrive toute seule",
			Before = "Le vieux télésiège va repartir.",
			After = "Sous le siège qui pendait au câble, une boîte en fer : une photo de Marcel avec un homme en costume, prise la veille de la fermeture, et un deuxième morceau de carte. Marcel se souvient de la date… mais pas du nom de l'homme. Ou il ne veut pas le dire.",
			Open = {
				"Marcel : Tu as vu ? Le siège qui pendait au câble a lâché une petite boîte en fer.",
				"Dans la boîte : une photo de Marcel avec un homme en costume… et un morceau de carte.",
			},
			Done = {
				"Marcel : Cette photo… Hum. La date ? C'était la veille de la fermeture.",
				"Marcel : Range bien ça, {player}. Les vieilles photos n'aiment pas le froid.",
			},
		},
		-- Secrète (D9 : rien ne signale le site du sommet).
		MS = {
			Title = "La pierre de Marcel",
			Goal = "???",
			Before = "???",
			After = "Au-dessus de la gare du haut, un sentier menait à un replat. Marcel y avait posé une pierre, autrefois, avec un flocon gravé. Le même flocon que sur ta carte.",
			Done = { "Sur la pierre de Marcel, un flocon à six branches est gravé. Le même que sur ta carte." },
		},
		-- Secondaire : la couleur de la piste n'est pas vérifiée (SecondSlopeColor absent) ; 2 pistes tracées suffisent.
		MA = {
			Title = "La deuxième piste",
			Goal = "Trace une 2e piste",
			Before = "Une piste, c'est bien. Deux, c'est une vraie station.",
			After = "Ta station a sa deuxième piste. Marcel donnait un nom à chacune : la Douce, la Sapinière, le Rouge-Gorge.",
			Open = { "Marcel : Une piste, c'est bien. Deux, c'est une vraie station !" },
			Done = {
				"Marcel : Une deuxième piste ! De mon temps, la verte s'appelait « la Douce » et la bleue « la Sapinière ».",
			},
		},
	},
	Ch04 = {
		Title = "Chapitre 4 — Le Guide des Neiges",
		Opened = "Chapitre 4 : Le Guide des Neiges",
		End = "Fin du chapitre 4 — Le Guide des Neiges",
		Unlock = "Pour la suite : obtiens ton premier flocon du Guide des Neiges",
		-- Scène (l'inspecteur n'est pas encore dans le monde).
		M1 = {
			Title = "L'homme au carnet rouge",
			Goal = "L'inspecteur du Guide te parle : la suite arrive toute seule",
			Before = "Un monsieur au carnet rouge est venu voir ta station.",
			After = "Augustin Vallier, l'inspecteur du Guide des Neiges, est un vieil ami de Marcel. Il garde une page de son journal, et il la donnera quand ta station aura 2 flocons du Guide.",
			Open = {
				"Marcel : Le monsieur au carnet rouge ? C'est l'inspecteur du Guide des Neiges. Un vieil ami à moi.",
				"L'inspecteur : Augustin Vallier. Vous avez le regard de votre grand-père, {player}.",
				"L'inspecteur : Marcel m'a confié une page de son journal. « Seulement si la station la mérite. »",
			},
			Done = {
				"L'inspecteur : Deux flocons du Guide : voilà ce que j'appelle retrouver sa place. Je repasserai.",
			},
		},
		M2 = {
			Title = "Deux flocons",
			Goal = "Obtiens 2 flocons du Guide des Neiges",
			Before = "Pour retrouver sa place, ta station doit obtenir 2 flocons du Guide des Neiges.",
			After = "Deux flocons ! L'inspecteur t'a remis une page de Marcel, avec quatre couleurs de pistes. Lui ne l'a jamais comprise.",
			Open = {
				"Marcel : Deux flocons… L'inspecteur regarde tout : les pistes, les files, l'accueil, le chocolat.",
			},
			Done = {
				"L'inspecteur : Deux flocons. Marcel peut être fier. Voici sa page, comme promis.",
				"L'inspecteur : Je l'ai lue cent fois sans la comprendre. Peut-être que vous, vous y arriverez.",
			},
		},
		-- Énigme sans cadenas (Remote absente) : la page, deux indices puis la solution arrivent seuls (UI/StoryHud).
		M3 = {
			Title = "Le code des couleurs",
			Goal = "Devine le code de la boîte de Marcel : des indices vont arriver",
			Before = "Une boîte de Marcel dort « au chaud, sous le poêle ». Elle s'ouvre avec quatre couleurs de pistes.",
			After = "Rouge, vert, noir, bleu : 3, 1, 4, 2. La boîte s'est ouverte. Dedans, l'autre moitié de la page du flocon : six branches, six pierres. Chaque flocon montre la suivante.",
			Open = {
				"La page de Marcel : « Ma boîte dort au chaud, sous le poêle. »",
				"« Elle s'ouvre avec : rouge, vert, noir, bleu. Compte comme on apprend à skier. »",
			},
			Hint1 = "Marcel : Comment on apprend à skier ? D'abord la piste la plus facile… puis la suivante. Hum.",
			Hint2 = "Note de l'inspecteur : « Les débutants commencent par la verte. Vert = 1. — A. V. »",
			Solution = "Vert 1, bleu 2, rouge 3, noir 4 : la boîte s'ouvre avec 3 – 1 – 4 – 2.",
			Done = {
				"La boîte s'ouvre ! Dedans, l'autre moitié de la page du flocon : « Six branches, six pierres. »",
				"Marcel : Six pierres… Hum. J'ai toujours aimé les jeux de piste. Il y en a une au-dessus de la gare du haut.",
			},
		},
		MA = {
			Title = "Les enfants du village",
			Goal = "Ouvre ton école de ski",
			Before = "Les enfants du village veulent apprendre à skier.",
			After = "L'école de ski est ouverte. Les petits skieurs du village sont revenus.",
			Open = {
				"Marcel : De mon temps, les enfants du village apprenaient ici. Une école de ski, ce serait bien.",
			},
			Done = { "Marcel : Une école de ski ! Il faut que je retrouve mon bonnet de moniteur." },
		},
		MB = {
			Title = "La piste du haut",
			Goal = "Trace une 3e piste depuis le télésiège",
			Before = "Le vieux télésiège monte haut : une piste pourrait partir de sa gare du haut.",
			After = "Une troisième piste part de la gare du haut du télésiège de Marcel.",
			Open = { "Marcel : Du haut du vieux télésiège, la vue est belle. Il y a de la place pour une piste !" },
			Done = { "Marcel : Une piste qui part de la gare du haut ! J'en ai rêvé trente ans." },
		},
	},
	Ch05 = {
		Title = "Chapitre 5 — La légende du sommet",
		Opened = "Chapitre 5 : La légende du sommet",
		End = "Fin du chapitre 5 — La légende du sommet",
		Unlock = "Pour la suite : termine ta cabane dans les arbres",
		-- Pierre 1 absente : entrer dans la cabane (chocolat d'Émile pris aujourd'hui).
		M1 = {
			Title = "Le carnet de ronde",
			Goal = "Prends le chocolat chaud de ta cabane dans les arbres",
			Before = "Marcel t'a prêté son vieux carnet de ronde. Il est posé dans ta cabane dans les arbres.",
			After = "Dans ta cabane, le carnet de ronde de Marcel : trente ans de chemins… et des pierres marquées d'un flocon.",
			Open = {
				"Marcel : Tiens, prends mon vieux carnet de ronde. Je l'ai posé dans ta cabane dans les arbres.",
				"Marcel : Trente ans de rondes, tout est dedans. Prends un chocolat chaud en passant !",
			},
			Done = {
				"Marcel : Les pierres à flocon ? Hum. On marche beaucoup, quand on garde une montagne.",
			},
		},
		-- Six pierres absentes : la pierre d'Émile (site du sommet), puis une marche de 2 min.
		M2 = {
			Title = "Six pierres",
			Goal = "Retrouve la pierre de Marcel au-dessus de la gare du haut",
			Before = "Six branches, six pierres. Chaque flocon montre la suivante.",
			After = "Le flocon de la pierre de Marcel t'a mené de pierre en pierre. La dernière branche montre un rocher fendu, plus haut.",
			Open = {
				"Marcel : Six branches, six pierres… La mienne est là-haut, au-dessus de la gare du haut.",
				"Marcel : Chaque flocon montre la suivante. Mais ne monte jamais plus haut que les pierres, hein.",
			},
			Done = { "D'ici, la branche longue du flocon montre un gros rocher fendu, plus haut, au bord du massif." },
		},
		-- Scène (6e pierre et scène « Les traces » pas encore là).
		M3 = {
			Title = "Quelqu'un d'autre cherche",
			Goal = "Le rocher fendu cache quelque chose : la suite arrive toute seule",
			Before = "La dernière branche montre un rocher fendu, au bord du massif.",
			After = "Dans la fente du rocher, Marcel avait caché le troisième morceau de carte. Autour, la neige était fouillée, et des traces de motoneige toutes fraîches repartaient vers l'autre versant. Quelqu'un d'autre cherche.",
			Open = {
				"Dans la fente du rocher, une boîte en fer de Marcel. Dedans : un troisième morceau de carte.",
				"Autour, la neige a été fouillée… et des traces de motoneige toutes fraîches repartent vers l'autre versant.",
			},
			Done = {
				"Marcel : Des traces de motoneige, tout là-haut ? Ça, ce n'est pas moi : je n'ai jamais su conduire ces engins.",
				"Marcel : Quelqu'un d'autre suit le flocon, {player}. Ne laisse personne l'atteindre avant toi.",
			},
		},
		MA = {
			Title = "Le chocolat d'altitude",
			Goal = "Ouvre le bar d'altitude",
			Before = "Marcel montait du chocolat chaud à la gare du haut.",
			After = "Le bar d'altitude sert le chocolat de Marcel, tout en haut du vieux télésiège.",
			Open = {
				"Marcel : Je montais un thermos de chocolat à la gare du haut, pour mes pisteurs.",
				"Marcel : Un bar là-haut, ce serait comme au bon vieux temps.",
			},
			Done = { "Marcel : Un chocolat à la gare du haut ! Mes pisteurs en auraient pleuré de joie." },
		},
		-- Secrète : nuits de Lueur et empreintes absentes ; être là une nuit suffit.
		MS = {
			Title = "Les empreintes reviennent",
			Goal = "Une nuit, les traces de la bête reviendront peut-être…",
			Before = "On dit que les traces de la bête reviennent, certaines nuits.",
			After = "Les empreintes géantes sont revenues, une nuit. Elles montent vers le sommet et s'arrêtent net, comme la première fois.",
			Done = {
				"Les mêmes empreintes géantes… Elles montent vers le sommet, puis s'arrêtent net, encore une fois.",
			},
		},
	},
	Ch06 = {
		Title = "Chapitre 6 — Le rival",
		Opened = "Chapitre 6 : Le rival",
		End = "Fin du chapitre 6 — Le rival",
		Unlock = "Pour la suite : construis l'hôtel",
		-- Scène (lettres, cinématique n° 5 et réponse à Victor pas encore là ; la réponse n'est pas gardée).
		M1 = {
			Title = "L'offre",
			Goal = "Des lettres de Darmont Resorts… la suite arrive toute seule",
			Before = "Ton hôtel attire du monde… et pas seulement des skieurs.",
			After = "Victor Darmont, le patron de Darmont Resorts, est venu racheter ta station. Tu as refusé. « On se reverra. En face. »",
			Open = {
				"Marcel : Sous le guichet, des lettres de Darmont Resorts. Une par an, depuis trente ans.",
				"Marcel : Ils veulent racheter la station. Une station en ruine… Pourquoi s'y intéresser autant ? Hum.",
				"Victor Darmont : Votre station m'intéresse. Votre prix sera le mien.",
			},
			Done = {
				"Tu secoues la tête : « Cette station n'est pas à vendre. »",
				"Victor Darmont : Pas à vendre ? Charmant. Tout le monde dit ça… au début. On se reverra. En face.",
			},
		},
		-- Manches : cibles calculées absentes ; 4 étoiles, puis {n} skieurs depuis l'ouverture, puis une Fête.
		M2a = {
			Title = "Défi Darmont : la réputation",
			Goal = "Atteins 4 étoiles de réputation",
			Before = "Darmont lance un défi en trois manches : la réputation, les clients, la fête.",
			After = "Manche 1 gagnée : ta station est plus aimée que celle de Darmont. Victor : « Hum. Coup de chance. »",
			Open = {
				"Victor Darmont : Darmont Resorts, la station la plus aimée de la vallée. Faites mieux, si vous pouvez.",
			},
			Done = { "Marcel : Ta station est plus aimée que la sienne ! Les gens d'ici ne se trompent pas." },
		},
		M2b = {
			Title = "Défi Darmont : les clients",
			Goal = "Accueille encore {n} skieurs dans ta station",
			Before = "Deuxième manche : Darmont se vante de ses clients.",
			After = "Manche 2 gagnée : ton guichet n'a jamais vu autant de monde. Victor : « Charmant. Vraiment charmant. »",
			Open = { "Victor Darmont : Chez moi, les clients se bousculent. Qui dit mieux ?" },
			Done = {
				"Marcel : Le guichet n'a jamais vu autant de monde ! Il paraît que chez Darmont, ils attendent encore.",
			},
		},
		M2c = {
			Title = "Défi Darmont : la fête",
			Goal = "Lance une Fête dans ta station",
			Before = "Troisième manche : ce soir, gala chez Darmont.",
			After = "Trois manches, trois victoires ! La station de Marcel est plus aimée, plus fréquentée et plus joyeuse. Victor a annoncé qu'il viendrait en personne.",
			Open = {
				"Victor Darmont : Ce soir, gala chez Darmont ! Et chez vous ?",
				"Marcel : Une Fête, ça se garde pour les grands soirs. Le cadeau du jour en donne parfois.",
			},
			Done = {
				"Marcel : Quelle fête ! Moi, danser ? Jamais. Hum… bon, un peu.",
				"Victor Darmont : … Je reviendrai. En personne.",
			},
		},
		-- Scène (Victor et scène « La montre » pas encore là).
		M3 = {
			Title = "La montre",
			Goal = "Victor Darmont vient en personne : la suite arrive toute seule",
			Before = "Victor Darmont est venu en personne.",
			After = "Victor a sorti une montre de gousset : la même que celle de l'homme de la photo. L'homme en costume était son père. Il voulait quelque chose, au sommet. Et Victor compte bien découvrir quoi.",
			Open = {
				"Victor Darmont : Bravo. Vous ressemblez à votre grand-père : têtu comme une montagne.",
				"Victor Darmont : Mon père le connaissait bien. Il disait que le sommet valait plus que toutes mes stations.",
				"Victor sort une montre de gousset… la même que sur la photo de Marcel !",
			},
			Done = {
				"Marcel : Le père de Victor… Hum. Oui. Il est venu me voir, la veille de la fermeture.",
				"Marcel : Il y a des choses que je te dirai moi-même, un jour. Continue de suivre le chemin.",
			},
		},
		-- Secrète : point haut et 10 s absents ; être là une nuit suffit.
		MS = {
			Title = "Les lumières d'en face",
			Goal = "Une nuit, regarde vers le sommet…",
			Before = "La nuit, quelque chose bouge du côté du sommet.",
			After = "De nuit, une motoneige est partie de chez Darmont vers le sommet. Les traces du rocher fendu, c'était donc lui.",
			Done = { "Dans la nuit, une motoneige file vers le sommet… Comme les traces du rocher fendu." },
		},
	},
	-- Titre gardé tant que la question Q-A (V1 sans nouvelle vallée) n'est pas tranchée.
	Ch07 = {
		Title = "Chapitre 7 — La nouvelle vallée",
		Opened = "Chapitre 7 : La nouvelle vallée",
		End = "Fin du chapitre 7 — La nouvelle vallée",
		-- Palier provisoire (Q-A) : éclairages posés en attendant l'éclairage nocturne.
		Unlock = "Pour la suite : pose {Lights} lampadaires ou bornes dans ta station",
		-- Scène de nuit (Marmotte et Lina pas encore dans le monde).
		M1 = {
			Title = "La dameuse de nuit",
			Goal = "Attends la nuit : une dameuse inconnue passe sur tes pistes",
			Before = "Une dameuse inconnue passe sur tes pistes, la nuit.",
			After = "Lina, l'ancienne pilote de dameuse de Marcel, est revenue avec sa vieille dameuse, Marmotte. C'est elle qui a damé la dernière piste de Marcel, la nuit de la fermeture.",
			Open = {
				"Marcel : Une vieille dameuse orange passerait sur tes pistes, la nuit ? Ces phares-là…",
				"Marcel : Je crois que je les connais. Attends la nuit, tu verras.",
			},
			Done = {
				"Lina : Enfin quelqu'un qui rallume cette montagne ! Moi, c'est Lina. Et voici Marmotte, ma dameuse.",
				"Lina : C'est moi qui ai damé la dernière piste de Marcel. La nuit où il a tout fermé.",
			},
		},
		-- Session de damage dédiée absente : de nuit, toutes les pistes au moins « Damée » ({MinSnow} %).
		M2 = {
			Title = "Le marché de Lina",
			Goal = "De nuit, dame toutes tes pistes jusqu'à « Damée »",
			Before = "Lina garde un papier de Marcel. Elle te le donnera si tu organises la plus grande nuit de la montagne. D'abord : des pistes parfaites.",
			After = "Tes pistes sont lisses comme du velours. Lina attend ta grande nuit.",
			Open = {
				"Lina : La nuit de la fermeture, Marcel m'a donné un papier : « Pour celui qui rallumera les nuits. »",
				"Lina : Tu le veux ? Organise une grande nuit. Mais d'abord : des pistes lisses comme du velours !",
			},
			Done = {
				"Lina : Lisses comme du velours ! Marmotte est jalouse, et ça, c'est un compliment.",
				"Lina : Maintenant, la fête. Choisis ta nuit, je serai là.",
			},
		},
		-- De nuit, une Fête en cours et {n} skieurs accueillis depuis l'ouverture (cinématique n° 6 pas encore là).
		M3 = {
			Title = "La grande nuit",
			Goal = "De nuit, lance une Fête",
			Before = "Lina attend la plus grande nuit que la montagne ait jamais vue. Lance une Fête, de nuit.",
			After = "Quelle nuit ! Lina t'a donné le dernier morceau de carte. Le chemin du flocon finit sous le sommet, sur un grand flocon bleu. Ce soir-là, Marcel n'a pas fait sa ronde… et la Lueur n'a pas brillé.",
			Open = {
				"Lina : Une Fête, de nuit, sous tes pistes éclairées. Voilà ce que j'appelle une grande nuit !",
			},
			Done = {
				"Marcel : Ce soir, pas de ronde. Je reste avec toi : je ne veux pas rater ça !",
				"Lina : Voici le papier de Marcel. Il disait qu'il mène « là où la montagne garde son cœur ».",
				"La carte est complète. Le chemin du flocon finit sous le sommet… mais où, exactement ?",
			},
		},
		-- Secrète : vieux garage en forêt absent ; le garage d'Émile (plaque) suffit.
		MS = {
			Title = "Le garage de Marmotte",
			Goal = "Remets en état le garage de Marcel",
			Before = "Lina rangeait Marmotte dans un vieux garage, du temps de Marcel.",
			After = "Dans le garage de Marcel, là où Lina rangeait Marmotte, ses dessins sont encore sur le mur.",
			Done = { "Sur le mur du garage, des dizaines de dessins de dameuses… signés « Lina, 20 ans »." },
		},
		-- Secondaire : piste choisie par Lina absente ; une piste à {MaxSnow} % de neige, de nuit.
		MA = {
			Title = "Les leçons de Lina",
			Goal = "De nuit, dame une piste jusqu'à {MaxSnow} % de neige",
			Before = "Lina veut voir une piste parfaite, de nuit.",
			After = "Une piste parfaite : on n'y entend que le vent. Lina est impressionnée.",
			Open = {
				"Lina : Une piste parfaite, c'est une piste où on n'entend que le vent. Montre-moi ça, une nuit !",
			},
			Done = { "Lina : Là, on n'entend que le vent. Marmotte n'en revient pas !" },
		},
	},
	Ch01 = {
		Title = "Chapitre 1 — L'héritage",
		-- Après le carnet d'Émile (CINEMATIQUE_OUVERTURE_V2 §2.3, v2.3) : boîte de dialogue de 2 lignes, passable, au
		-- prochain moment calme, dans les 4 cas (jouée, passée, courte, désactivée). « {player} » = nom affiché.
		-- EN : "Émile could never make up his mind. So he drew his resort in several ways." /
		-- "Choose your plan, {player}. Change whenever you like: nothing gets lost!"
		-- Evening (v2.0) : 2e boîte, juste après la 1re (indice loyal : Marcel en dit trop, puis se rattrape).
		Notebook = {
			Marcel = {
				"Je n'arrivais jamais à choisir. Alors j'ai dessiné ma station de plusieurs façons.",
				"Choisis ton plan, {player}. Et change quand tu veux : rien ne se perd !",
			},
			Evening = {
				"Ce soir, si tu ne dors pas, regarde un peu la montagne.",
				"Enfin… elle est jolie, la nuit. Hum.",
			},
		},
		End = "Fin du chapitre 1 — L'héritage",
		-- Carte de fin (DEC-052) : le chapitre 2 est toujours ouvert quand le 1 finit. Ligne affichée sous End
		-- (« Fin du chapitre 1 — L'héritage. Le chapitre 2 a déjà commencé : Les premiers clients. », narration §5).
		EndCh2Started = "Le chapitre 2 a déjà commencé : Les premiers clients.",
		-- « La station rouvre » (narration §6.3) : moment dans le monde à OpenTBar, bannière de 2 s, sans caméra.
		ResortReopens = "La station rouvre !",
		MapReveal = "Le flocon de la carte… il est exactement là où la Lueur s'est allumée.",
		QuestionTitle = "Et toi, qu'en penses-tu ?",
		Question = "Qui a allumé la Lueur bleue ce soir ?",
		Answers = {
			"Marcel, ton grand-père",
			"Quelqu'un d'autre, qui cherche la même chose que moi",
			"Rien de magique : un reflet sur la glace",
			"Je ne sais pas encore…",
		},
		-- v2.0 (CHAPITRE_01_HERITAGE.md §5, DEC-043, DEC-098) : missions sur les plaques du Réveil. Goal : le « But » en
		-- une ligne (≤ 70 caractères ; jamais montré pendant les plaques : journal seulement, narration §2 point 1).
		M1 = {
			Title = "Rouvrir la station de Marcel",
			Goal = "Rouvre la piste et le téléski, accueille tes premiers skieurs",
			JournalBefore = "Grand-père Marcel a fermé sa station il y a trente ans. Il t'attendait, et il te la confie. Rouvre sa piste et son téléski, et accueille tes premiers skieurs.",
			JournalAfter = "La cloche du téléski sonne à nouveau. Les skieurs louent leurs skis, et Léa tient le guichet comme sa grand-mère avant elle. Dans le vieux tiroir, une enveloppe de Marcel t'attendait.",
		},
		M2 = {
			Title = "Une étoile au-dessus de la vallée",
			Goal = "Fais revivre la vieille buvette, puis ouvre le carnet de Marcel",
			JournalBefore = "Les skieurs ont froid et la file s'allonge. La vieille buvette de Marcel pourrait reprendre du service.",
			JournalAfter = "Ta station a gagné sa première étoile. Sous le comptoir de la vieille buvette, une page de Marcel parle d'un flocon qui « garde le chemin ». Marcel t'a confié son carnet de plans : trois façons de dessiner ta station, et sept pages « Plus tard ». Il a l'air d'en savoir plus qu'il ne le dit.",
		},
		M3 = {
			Title = "La première Lueur",
			Goal = "Ce soir, regarde la montagne et fais-toi ta propre idée",
			JournalBefore = "Ce soir…",
			JournalAfter = "Une lueur bleue a clignoté au sommet, puis s'est éteinte. Le flocon de ta carte montre le même endroit. Marcel, lui, est parti faire sa ronde… et une enveloppe t'attendait sur le quai.",
		},
		-- Mission secrète (v2.0) : restaurer les 3 vieux panneaux (2 plaques du parcours, la rouge cachée, ≈ 6 m).
		MS = {
			Title = "Les vieux panneaux de Marcel",
			Goal = "Restaure les 3 vieux panneaux de piste de Marcel",
		},
		-- Boîtes de dialogue de Marcel (2 lignes, passables, au prochain moment calme ; narration §5, missions 1.2 et 1.3).
		FlakePage = {
			"Un flocon ? Hum. Je dessinais partout, à l'époque.",
			"Ne te casse pas la tête avec ça. Tes skieurs ont soif.",
		},
		AfterGlow = {
			"Une lueur ? Là-haut ? Hum. Au village, certains disent que c'est la lune sur la glace.",
			"Il est tard. Moi, je vais faire ma ronde.",
		},
		-- Bulles d'une ligne de Marcel (« Marcel : » ajouté par Story.Marcel.Prefix) : 1re étoile, 1re « Trop d'attente ».
		Star1 = "Une étoile ! La première depuis trente ans.",
		Queue = "Regarde cette file… Un téléski plus rapide ferait fondre tout ça.",
	},
	-- Répliques de Marcel pendant les boutons du Réveil (CINEMATIQUE_OUVERTURE_V2 v2.2 §5 ; M9 retirée, DEC-046).
	-- Tant que Marcel n'existe pas dans le monde (§8, E3) : ligne du bas « Marcel : … » (UI/MarcelLine, règles :
	-- Utilities/MarcelRules). « {player} » = nom affiché du joueur.
	Marcel = {
		Prefix = "Marcel : {line}",
		Hint = {
			M1 = "Te voilà, {player} ! Marche sur la plaque, la piste se réveille !",
			M2 = "Holà ! La plaque, juste là !",
			M3 = "Suis les empreintes bleues !",
			M4 = "La lanterne est allumée : vas-y !",
			M5 = "Sers tes skieurs : leur argent paiera la suite.",
			M6 = "Ton premier client ! Vite, au guichet !",
			M7 = "Quelqu'un attend au guichet !",
			M8 = "Ça fait la queue ! Au comptoir, {player} !",
			M10 = "Tu cours partout ! Embauche donc quelqu'un au guichet.",
			-- Grand chalet (GRAND_CHALET §2.3, DEC-059) : 20 min sentier ouvert sans découverte (SummitService).
			Summit = "Je montais souvent au-dessus de la gare du haut. C'est là-haut, la plus belle vue de la vallée.",
			-- U1 (DEC-111 n° 8, Services/EarlyMomentService) : Marcel offre le 1er coffre vers 18 min de jeu (texte PROVISOIRE,
			-- ui-ux et narration à relire).
			MarcelChest = "Tiens, {player}, un coffre de glace de ma remise. Il est pour toi : voyons ce qu'il cache !",
			-- 2026-12-13 (tests du 12/12 : motoneige gagnée au coffre « jamais reçue », on ne sait pas la sortir) :
			-- Controllers/SnowmobileController, {key} = touche « Prendre la motoneige » (Rond / H). Texte PROVISOIRE du
			-- Lead, ui-ux et narration à relire.
			SnowmobileReady = "Ta motoneige t'attend, {player} ! {key} pour la sortir, où que tu sois dans ta vallée.",
			-- Nouveau début (DEC-137 ; docs/narrative/NOUVEAU_DEBUT_TEXTES.md §2 v2, narrative-designer ; choix :
			-- Utilities/MarcelRules.NextNewStart). Aucune touche nommée ; défilent seules (ligne du bas, UI/SubtitleBar).
			N1 = "Te voilà ! Avance sur la plaque.", -- DEC-190 (raccourcie)
			N2 = "Voici tes premiers skieurs !",
			N3 = "Mon vieux café servait le meilleur chocolat de la vallée !", -- dite au café (QA m-8)
			N4 = "Un skieur ! Vite, au guichet !",
			N5 = "Viens, je te montre !",
			N6 = "Trente ans sans cette cloche !",
			N7 = "Une buvette, pour réchauffer les skieurs qui redescendent !",
			N8 = "La flèche verte attire des skieurs !",
			N9 = "Ho là ! La plaque, juste devant toi !",
			N10 = "Suis les empreintes bleues : elles mènent où ça compte.",
			-- DEC-163 (Studio Director, consigne de l'agent économie) : part automatique au guichet, le joueur ne sert
			-- plus depuis 60 s (Utilities/MarcelRules.ServeTipDue). 2,5 = 1 / Config/EconomyNewStart.AutoShare (0,4).
			N11 = "Sers-les au comptoir : ils paient 2,5 fois plus !",
		},
		-- Anglais des répliques du nouveau début (même source ; branché quand la langue anglaise le sera).
		HintEnglish = {
			N1 = "There you are, {player}! Step on the pad and my old slope opens!",
			N2 = "The lanterns light up, the shuttle arrives: here are your first skiers!",
			N3 = "My old café served the best hot chocolate in the valley!",
			N4 = "Whoa! A skier! Quick, to the ticket booth, he wants his pass!",
			N5 = "Come with me, {player}. I'll show you my old station.",
			N6 = "The T-bar bell… I haven't heard it in thirty years!",
			N7 = "A refreshment stand, to warm up the skiers on their way down!",
			N8 = "That green arrow up there brings in even more skiers!",
			N9 = "Whoa there! The pad, right in front of you!",
			N10 = "Follow the blue footprints: they lead where it matters.",
			N11 = "Serve them at the counter: they pay 2.5 times more!",
		},
		-- Déblocage d'un plan d'Émile (DEC-098, CARNET_PLANS_EMILE §2.2) : une bulle d'une ligne, une fois par profil, au
		-- prochain moment calme ; écrites pour le déclencheur normal ET le repli sans l'histoire (D13).
		PlanUnlock = {
			TwoBanks = "Mille clients ! J'avais gardé cette page pour ce jour-là.",
			FirHamlets = "Des maisons dans les sapins, des igloos… Je pensais aux enfants !",
			Perched = "Tout le monde là-haut ! La vue vaut le voyage, crois-moi.",
			GrandRue = "Holà ! Une vraie rue de village, comme je la dessinais.",
			VillageSquare = "Une place pour se retrouver ! J'aime tant voir les gens ensemble.",
			Lights = "Ta station la nuit, toute en lumières… J'en rêvais.",
			WholeValley = "La plus grande page du carnet ! À toi de remplir toute la vallée.",
		},
		-- Bulles d'une ligne aux plaques du Réveil (CHAPITRE_01_HERITAGE v2.0 §5 ; CINEMATIQUE_OUVERTURE_V2 §4.2 et §6) :
		-- une par plaque, au plus une bulle toutes les 20 s, jamais pendant une fenêtre ou une cinématique.
		TBarOpen = "Trente ans sans cette cloche !", -- OpenTBar, après « La station rouvre »
		Rental = "Ma vieille cabane ! Personne ne repartira sans skis.", -- RentalCabin
		LeaHired = "Léa ! Ta grand-mère serait fière. Hum.", -- HireTickets, après la boîte de Léa
		CafeCrepes = "Brr ! Ma vieille buvette servait le meilleur chocolat de la vallée.", -- plaque CafeCrepes visible
		CafeCounter = "La vieille buvette revit ! Attends… il y a quelque chose sous le comptoir.", -- CafeCounter : page « Le flocon »
		Flag = "Mon vieux drapeau flotte de nouveau… Hum. Un flocon dans l'œil.", -- DecorFlagPole
		Groomer = "Ma vieille dameuse ronronne encore ! Elle va lisser ta piste.", -- GroomerRestart
		Facade = "La vieille gare a retrouvé ses couleurs. Comme au premier jour !", -- StationFacade (v2.0)
		-- Quand on parle à Marcel (chapitre 1, au hasard ; narration §5.1). Conditions par rang : 3 seulement si la
		-- mission 1.S n'est pas finie ; 6 seulement après le carnet ; 7 seulement si la ruine du refuge se voit.
		Idle = {
			"Je parle souvent à ma montagne. Et parfois, j'ai l'impression qu'elle me répond.",
			"Ma lanterne ? Elle est vieille comme moi. Mais elle éclaire encore, c'est l'essentiel.",
			"Mes vieux panneaux traînent encore quelque part sous la neige…",
			"J'ai promis de… de garder la station propre, voilà. Hum.",
			"Mon vieux télésiège ? Il dort. On le réveillera un jour.",
			"Mon carnet ? Dix façons de dessiner une station. Je n'ai jamais su choisir !",
			"Tout là-haut, sous la neige, il y a mon refuge. J'y montais les nuits de tempête.",
		},
		-- Aide des pierres à flocon (CHAPITRE_05 v1.1 §5) : une bulle au plus toutes les 10 min, sans flèche. [1] : pierre
		-- 1 pas trouvée en 10 min (mission 5.1) ; [2] à [5] : prochaine pierre de la mission 5.2 ([4] = Hint.Summit).
		StoneHints = {
			"Mon carnet parle d'une pierre à la lisière de la forêt, à gauche des pistes. Au-dessus du front de neige.",
			"Les vieux sièges empilés, en bas de mon télésiège… J'aimais m'y asseoir.",
			"Près de la gare du haut, à côté du portillon du sentier.",
			"Je montais souvent au-dessus de la gare du haut. C'est là-haut, la plus belle vue de la vallée.",
			"Au-dessus du replat, il y a un vieux jalon tout seul, sur la crête.",
		},
	},
	-- Trouvailles d'Émile (GDD §11.3) : bannière non bloquante.
	Find = {
		Title = "Trouvaille de Marcel !",
		Money = "Une enveloppe « Pour la station ». Dedans : les économies de ton grand-père.",
		-- « {souvenir} » : nom du souvenir (Story.Souvenirs), première lettre en minuscule (Strings.StoryFindSouvenir).
		Souvenir = "Une enveloppe « Pour la station ». Dedans : {souvenir}. Il rejoint ta collection pour le musée.",
		Help = "Trouvailles de Marcel : 1 chance sur 2 de contenir de l'argent ; jamais deux missions de suite sans argent.",
		Place = {
			Ch01 = {
				M1 = "Léa l'a trouvée dans le vieux tiroir du guichet.",
				M2 = "Elle était glissée entre deux pages du carnet.",
				M3 = "Elle t'attendait sur le quai de la gare. Qui l'a posée là ?",
				MS = "Elle était glissée sous le vieux panneau.",
			},
			Ch02 = {
				M1 = "Elle était coincée dans la gare du bas du vieux télésiège.",
				M2 = "Elle dormait sous le comptoir du guichet.",
				M3 = "Elle était glissée sous un vieux banc, au bord de la piste.",
				MS = "Firmin l'avait gardée trente ans dans sa poche.",
			},
			Ch03 = {
				M1 = "Elle était coincée dans la gare du haut du vieux télésiège.",
				M2 = "Elle était dans la boîte en fer, sous le vieux siège.",
				MS = "Elle était calée au pied de la pierre de Marcel.",
				MA = "Elle t'attendait dans la cabane de la gare du haut.",
			},
			Ch04 = {
				M1 = "L'inspecteur l'avait glissée dans son carnet rouge.",
				M2 = "Elle était cachée derrière la plaque du Guide des Neiges.",
				M3 = "Elle était au fond de la boîte de Marcel, sous la demi-page.",
				MA = "Elle t'attendait dans un vieux casier de moniteur.",
				MB = "Elle était coincée sous le panneau de départ.",
			},
			Ch05 = {
				M1 = "Elle était glissée entre les pages du carnet de ronde.",
				M2 = "Elle était coincée sous une pierre à flocon.",
				M3 = "Elle était tout au fond de la fente, là où personne n'avait cherché.",
				MA = "Elle t'attendait derrière le comptoir du bar d'altitude.",
				MS = "Elle dépassait de la neige, près de la dernière empreinte.",
			},
			Ch06 = {
				M1 = "Elle était cachée au milieu des lettres de Darmont. Marcel, lui, l'avait écrite à la main.",
				M2a = "Elle t'attendait sous le paillasson de l'hôtel.",
				M2b = "Elle était au fond du tiroir-caisse.",
				M2c = "Elle pendait à une guirlande de la Fête.",
				M3 = "Elle était coincée derrière l'affiche de Darmont.",
				MS = "Elle était plantée dans la neige, face à l'horizon.",
			},
			Ch07 = {
				M1 = "Lina l'a sortie de la boîte à gants de Marmotte.",
				M2 = "Elle était scotchée sous un lampadaire de piste.",
				M3 = "Elle était pliée avec le dernier morceau de carte.",
				MS = "Elle t'attendait sur l'établi du vieux garage.",
				MA = "Elle était coincée sous le siège de ta dameuse.",
			},
		},
	},
	-- Souvenirs d'Émile par identifiant (Config/Story.Souvenirs : le rang sauvegardé donne l'identifiant).
	Souvenirs = {
		PassNo1 = "Le forfait n° 1 de la station, en carton, poinçonné",
		ChippedMug = "Une tasse ébréchée de la vieille buvette",
		BrassCompass = "Une boussole en laiton à l'aiguille un peu tordue",
		StationBadge = "L'écusson cousu de la station de Marcel",
		-- Souvenirs 5 à 16 (CHAPITRES_02_07_RESUME §3).
		EnamelPlate7 = "Une plaque émaillée « 7 », tombée d'un siège du vieux télésiège",
		PatrolWhistle = "Le sifflet de chef de piste de Marcel",
		OldPostcard = "Une carte postale de la station, aux couleurs passées",
		RedMittens = "Les moufles rouges de Marcel, reprisées au fil blanc",
		TablePlan = "Le premier plan de la station, dessiné sur une nappe de la buvette",
		NightTicket = "Un ticket « Ski de nuit » en carton, jamais utilisé",
		FirstRaceMedal = "La médaille de la première course de la station",
		InstructorBeanie = "Un bonnet de moniteur à pompon",
		MusicBox = "Une boîte à musique qui joue l'air de la buvette",
		StationKeys = "Le porte-clés de la gare, avec ses trois clés",
		YellowGoggles = "Une paire de lunettes de ski aux verres jaunes",
		PatrolMug = "Une tasse en fer-blanc gravée « Pisteurs »",
	},
})

-- Textes d'une mission par identifiant de Config/Story (« Ch01M1 » -> Strings.Story.Ch01.M1), nil si inconnue.
function Strings.StoryMission(missionId: string): { [string]: any }?
	local chapter, mission = string.match(missionId, "^(Ch%d%d)(M%w+)$")
	if chapter == nil or mission == nil then
		return nil
	end
	local chapterTable = (Strings.Story :: any)[chapter]
	local value = if typeof(chapterTable) == "table" then chapterTable[mission] else nil
	return if typeof(value) == "table" then value else nil
end

-- Textes d'un chapitre par numéro (3 -> Strings.Story.Ch03), nil si inconnu.
function Strings.StoryChapter(chapter: number): { [string]: any }?
	if typeof(chapter) ~= "number" or chapter ~= chapter or chapter < 1 or chapter > 99 then
		return nil
	end
	local value = (Strings.Story :: any)[string.format("Ch%02d", math.floor(chapter))]
	return if typeof(value) == "table" then value else nil
end

-- Valeurs d'un texte d'histoire : « {n} » = skieurs à accueillir, « {Fait} » = seuil d'une condition de
-- Config/Story ({ fact, atLeast }) ; à passer à Strings.Fill.
function Strings.StoryValues(conditions: { any }?, gainSkiers: number?): { [string]: string | number }
	local values: { [string]: string | number } = {}
	if typeof(gainSkiers) == "number" then
		values.n = gainSkiers
	end
	if typeof(conditions) == "table" then
		for _, condition in conditions do
			if typeof(condition) == "table" and typeof(condition.fact) == "string" then
				values[condition.fact] = condition.atLeast
			end
		end
	end
	return values
end

-- Répliques de réussite d'une mission : variante du serveur (StoryEvent.variant, « Already » -> texts.DoneAlready)
-- si elle existe, sinon texts.Done ; nil si la mission n'a pas de réplique.
function Strings.StoryDoneLines(missionId: string, variant: string?): { string }?
	local texts = Strings.StoryMission(missionId)
	if texts == nil then
		return nil
	end
	local lines = if typeof(variant) == "string" and variant ~= "" then texts["Done" .. variant] else nil
	if typeof(lines) ~= "table" then
		lines = texts.Done
	end
	return if typeof(lines) == "table" then lines else nil
end

-- Lieu de l'enveloppe (Config/Story findPlace « Ch01.M1 » -> Strings.Story.Find.Place.Ch01.M1), "" si inconnu.
function Strings.StoryFindPlace(findPlace: string): string
	local node: any = Strings.Story.Find.Place
	for _, part in string.split(findPlace, ".") do
		node = if typeof(node) == "table" then node[part] else nil
	end
	return if typeof(node) == "string" then node else ""
end

-- Remplace « {player} » par le nom affiché du joueur.
function Strings.StoryText(text: string, playerName: string): string
	local result = string.gsub(text, "{player}", function()
		return playerName
	end)
	return result
end

-- Accord après un compteur (3e essai du créateur, 2026-12-10 : « Série : 1 jours ») : quand la valeur d'un « {clé} »
-- vaut 0 ou 1 (règle française : moins de 2) ou un texte « 0 » / « 1 », les mots du modèle qui la suivent passent au
-- singulier s'ils sont dans cette liste (noms, adjectifs, verbe après « sur 100 »). L'anglais (Boot.English, quêtes,
-- coffres) n'accorde qu'à 1. Les mots hors liste arrêtent l'accord (« 1 skieur sur les pistes »).
local AGREE: { fr: { [string]: string }, verbs: { [string]: string }, en: { [string]: string } } = table.freeze({
	fr = table.freeze({
		["jours"] = "jour",
		["skieurs"] = "skieur",
		["SKIEURS"] = "SKIEUR",
		["clients"] = "client",
		["pistes"] = "piste",
		["chocolats"] = "chocolat",
		["chauds"] = "chaud",
		["forfaits"] = "forfait",
		["améliorations"] = "amélioration",
		["décorations"] = "décoration",
		["paires"] = "paire",
		["plaques"] = "plaque",
		["élèves"] = "élève",
		["descentes"] = "descente",
		["chronométrées"] = "chronométrée",
		["étapes"] = "étape",
		["emplacements"] = "emplacement",
		["libres"] = "libre",
		["restent"] = "reste",
		["vides"] = "vide",
		["coffres"] = "coffre",
		["perdus"] = "perdu",
		["objets"] = "objet",
		["posés"] = "posé",
		["éclats"] = "éclat",
		["flocons"] = "flocon",
		["niveaux"] = "niveau",
		["pastilles"] = "pastille",
		["achats"] = "achat",
		["tasses"] = "tasse",
		["chambres"] = "chambre",
		["suites"] = "suite",
		["places"] = "place",
		["passages"] = "passage",
		["points"] = "point",
		["pictogrammes"] = "pictogramme",
		["commerces"] = "commerce",
		["lotissements"] = "lotissement",
		["sont"] = "est",
		["construits"] = "construit",
		["dernières"] = "dernière",
		["ouvertures"] = "ouverture",
		["styles"] = "style",
		["accueillis"] = "accueilli",
		["équipés"] = "équipé",
		["damées"] = "damée",
	}),
	-- Verbe après « {n} clients sur 100 » (« 1 client sur 100 achète »).
	verbs = table.freeze({
		["achètent"] = "achète",
		["louent"] = "loue",
		["prennent"] = "prend",
		["font"] = "fait",
	}),
	en = table.freeze({
		["skiers"] = "skier",
		["customers"] = "customer",
		["guests"] = "guest",
		["upgrades"] = "upgrade",
		["decorations"] = "decoration",
		["pairs"] = "pair",
		["slopes"] = "slope",
		["pads"] = "pad",
		["pupils"] = "pupil",
		["chests"] = "chest",
		["items"] = "item",
		["shards"] = "shard",
		["cups"] = "cup",
		["passes"] = "pass",
	}),
})

-- 1 : « 1 » ou 0 / 1 (français) ; 2 : exactement 1 (anglais) ; 0 : pluriel.
local function countForm(value: any): number
	local number: number? = nil
	if typeof(value) == "number" then
		number = value
	elseif typeof(value) == "string" then
		local digits = string.match(value, "^[%+%-]?([01])$")
		number = if digits then tonumber(digits) else nil
	end
	if number == nil or number ~= number then
		return 0
	end
	local size = math.abs(number :: number)
	return if size == 1 then 2 elseif size < 2 then 1 else 0
end

-- Mots qui suivent un compteur au singulier, jusqu'au premier mot hors liste (au plus 4).
local function agreeAfter(rest: string, form: number): string
	local done = ""
	local remaining = rest
	local french = false
	for _ = 1, 4 do
		local word, gap, tail = string.match(remaining, "^([%a\128-\255]+)( ?)(.*)$")
		if word == nil then
			break
		end
		local single = AGREE.fr[word]
		if single then
			french = true
		elseif form == 2 then
			single = AGREE.en[word]
		end
		if single == nil then
			break
		end
		done ..= single .. gap
		remaining = tail
		if gap == "" then
			break
		end
	end
	if french then
		local verb, tail = string.match(remaining, "^sur 100 ([%a\128-\255]+)(.*)$")
		local single = if verb then AGREE.verbs[verb] else nil
		if single then
			remaining = `sur 100 {single}{tail}`
		end
	end
	return done .. remaining
end

-- Accorde les mots qui suivent chaque « {clé} » au singulier quand sa valeur le demande (modèle encore non rempli).
function Strings.Agree(template: string, values: { [string]: string | number }): string
	local result = string.gsub(template, "{(%w+)}( +)([^{]*)", function(key: string, gap: string, rest: string): string
		local form = countForm(values[key])
		if form == 0 then
			return "{" .. key .. "}" .. gap .. rest
		end
		return "{" .. key .. "}" .. gap .. agreeAfter(rest, form)
	end)
	return result
end

-- Remplace « {clé} » par sa valeur dans un modèle de texte (valeurs déjà mises en forme : Format.Money…), avec
-- l'accord du nom qui suit un compteur (Strings.Agree : « Série : 1 jour », « 1 skieur sur les pistes »).
function Strings.Fill(template: string, values: { [string]: string | number }): string
	local ok, agreed = pcall(Strings.Agree, template, values)
	local result = string.gsub(if ok then agreed else template, "{(%w+)}", function(key: string): string?
		local value = values[key]
		return if value ~= nil then tostring(value) else nil
	end)
	return result
end

-- Durée d'absence en minutes entières : 25 -> « 25 min », 120 -> « 2 h », 80 -> « 1 h 20 min » (carte de retour).
function Strings.AbsenceDuration(minutes: number): string
	local O = Strings.Refonte.Offline
	local total = if minutes == minutes and minutes > 0 then math.floor(minutes) else 0
	if total <= 0 then
		return O.Moments
	end
	local hours, rest = total // 60, total % 60
	if hours == 0 then
		return Strings.Fill(O.Minutes, { n = rest })
	elseif rest == 0 then
		return Strings.Fill(O.Hours, { n = hours })
	end
	return Strings.Fill(O.HoursMinutes, { h = hours, m = rest })
end

-- « Une enveloppe « Pour la station ». Dedans : {souvenir}. Il rejoint ta collection pour le musée. »
function Strings.StoryFindSouvenir(souvenir: string): string
	local lowered = string.lower(string.sub(souvenir, 1, 1)) .. string.sub(souvenir, 2)
	return Strings.Fill(Strings.Story.Find.Souvenir, { souvenir = lowered })
end

-- Nom d'un souvenir par identifiant de Config/Story.Souvenirs (« PassNo1 ») ; l'identifiant si inconnu.
function Strings.StorySouvenir(id: string): string
	local value = (Strings.Story.Souvenirs :: any)[id]
	return if typeof(value) == "string" then value else id
end

-- Quêtes (docs/narrative/QUETES_V2.md v1.2 §3, §3.1 et §5) : texte du tableau par identifiant, « {n} » rempli par
-- l'interface (Strings.Fill). Pour l'instant, seules les quêtes relues pour DEC-098 (plans d'Émile : ni démolition ni
-- pose libre ; « poser » = remplir un emplacement de décor) ; le reste arrive avec le panneau Quêtes.
-- 2026-12-10 (ui-ux, DEC-118 : quêtes du jour au lancement) : les 27 quêtes du jour (QUETES_V2 §3, « Émile » devenu
-- Steve, DEC-112). « {n} » de QJ20 = montant déjà mis en forme (Format.Money, l'objectif est en centimes).
Strings.Quests = deepFreeze({
	QJ01 = "Accueille {n} skieurs",
	QJ02 = "Sers {n} chocolats chauds",
	QJ03 = "Encaisse {n} forfaits toi-même",
	QJ04 = "Achète {n} améliorations",
	QJ05 = "Dame une piste cette nuit",
	QJ06 = "Pose {n} décorations",
	QJ07 = "Lance le Coup de feu au guichet",
	QJ08 = "Bois le chocolat de Marcel",
	QJ09 = "Améliore ta dameuse",
	QJ10 = "Accueille {n} skieurs de nuit",
	QJ11 = "Loue {n} paires de skis",
	QJ12 = "Dame {n} pistes",
	QJ13 = "Construis {n} plaques",
	QJ14 = "Accueille {n} skieurs pendant une Fête",
	QJ15 = "Accueille {n} élèves à l'école",
	QJ16 = "Fais vivre le village : {n} clients",
	QJ17 = "Répare une panne",
	QJ18 = "Termine {n} descentes chronométrées",
	QJ19 = "Accueille {n} skieurs",
	QJ20 = "Gagne {n} auprès de tes clients",
	QJ21 = "Reçois le Guide des Neiges",
	QJ22 = "Construis {n} étapes du village",
	QJ23 = "Ajoute un bloc au grand chalet",
	QJ24 = "Dame une piste à la perfection",
	QJ25 = "Exauce un visiteur légendaire",
	QJ26 = "Fais dormir {n} clients à l'hôtel",
	QJ27 = "Accueille {n} skieurs pendant les Fêtes",
	QH04 = "Achète {n} améliorations",
	English = { -- traduction future (non affichée)
		QJ01 = "Welcome {n} skiers",
		QJ02 = "Serve {n} hot chocolates",
		QJ03 = "Sell {n} passes yourself",
		QJ04 = "Buy {n} upgrades",
		QJ05 = "Groom a slope tonight",
		QJ06 = "Place {n} decorations",
		QJ07 = "Start the Rush at the counter",
		QJ08 = "Drink Marcel's hot chocolate",
		QJ09 = "Upgrade your groomer",
		QJ10 = "Welcome {n} night skiers",
		QJ11 = "Rent out {n} pairs of skis",
		QJ12 = "Groom {n} slopes",
		QJ13 = "Build {n} pads",
		QJ14 = "Welcome {n} skiers during a Party",
		QJ15 = "Welcome {n} pupils at the school",
		QJ16 = "Liven up the village: {n} customers",
		QJ17 = "Fix a breakdown",
		QJ18 = "Finish {n} timed runs",
		QJ19 = "Welcome {n} skiers",
		QJ20 = "Earn {n} from your customers",
		QJ21 = "Get a visit from the Snow Guide",
		QJ22 = "Build {n} village steps",
		QJ23 = "Add a block to the grand chalet",
		QJ24 = "Groom a slope to perfection",
		QJ25 = "Grant a legendary visitor's wish",
		QJ26 = "Host {n} hotel guests overnight",
		QJ27 = "Welcome {n} skiers during Parties",
		QH04 = "Buy {n} upgrades",
	},
})

-- Vestiges d'Émile (GDD v1.4 §11.1 ; plan DEC-030 ; CHAPITRE_01_HERITAGE.md §7). Clés proposées par le Lead Luau
-- (rapport des vestiges) : Heritage.Name.<Id>, Repair, RepairCost, RepairBlocked.Cap, Clear, ClearConfirm.*,
-- WillClear, Locked.OldChairlift. Modèles : « {price} », « {missing} », « {name} », « {key} ».
Strings.Heritage = deepFreeze({
	-- Noms des vestiges (identifiants de Config/Heritage.Order ; displayName de la Config = repli).
	Name = {
		OldStation = "Gare historique",
		ClosedSign = "Panneau « Station fermée »",
		Buvette = "Vieille buvette de Marcel",
		Fence = "Clôture de Marcel",
		OldChairlift = "Vieux télésiège de Marcel",
		OldSignGreen = "Vieux panneau vert",
		OldSignBlue = "Vieux panneau bleu",
		OldSignRed = "Vieux panneau rouge",
		StationSign = "Portique de Marcel", -- Lead, 2026-12-10 (décision du créateur : vestige à retirer) ; à relire par ui-ux
	},
	Repair = "Réparer",
	RepairCost = "Réparer : {price}",
	-- Pourquoi « Réparer » est grisé (raison + quoi faire, jamais la couleur seule).
	RepairBlocked = {
		Cap = "Tu as déjà un café : une seule buvette ou un seul café par station.",
		Funds = "Il te manque {missing} pour la réparer.",
		Closed = "Ouvre d'abord ta station, puis reviens la réparer.",
	},
	RepairTitle = "Impossible : ",
	Clear = "Dégager",
	ClearFree = "gratuit, sans remboursement",
	ClearSign = "Dégager le panneau",
	-- Confirmation avant de dégager (irréversible) : seconde pression de la même touche.
	ClearConfirm = {
		Fence = "Dégager la clôture de Marcel ? C'est gratuit, mais elle ne reviendra pas.",
		Buvette = "Dégager la vieille buvette ? Tu ne pourras plus la réparer.",
		Sign = "Dégager ce vieux panneau ? Il ira rejoindre les pièces du futur musée.",
		StationSign = "Retirer le portique de Marcel ? Ta station portera ton nom.", -- Lead, 2026-12-10 ; ui-ux à relire
	},
	ConfirmAgain = "{key} encore : confirmer",
	ConfirmAgainIcon = "encore : confirmer", -- après l'icône du bouton (manette)
	ConfirmAgainTouch = "Touche encore pour confirmer",
	ConfirmCancel = "{key} : annuler",
	-- Aperçu d'une pose qui chevauche un vestige dégageable (dégagé à la même pression, 0 €).
	WillClear = {
		Fence = "La clôture de Marcel sera dégagée",
		Buvette = "La vieille buvette sera dégagée : tu ne pourras plus la réparer",
		OldSignGreen = "Le vieux panneau vert sera dégagé",
		OldSignBlue = "Le vieux panneau bleu sera dégagé",
		OldSignRed = "Le vieux panneau rouge sera dégagé",
		StationSign = "Le portique de Marcel sera retiré", -- Lead, 2026-12-10 ; ui-ux à relire
		Default = "Un vieil objet de Marcel sera dégagé",
	},
	-- Vestige pas encore actionnable au chapitre en cours.
	Locked = {
		OldChairlift = "Il dort sous la rouille. Pour le chapitre 2, pose un télésiège neuf (Triangle, onglet Bâtir).",
	},
	NotClearable = "Ce vieil objet de Marcel ne se dégage pas.",
	-- Après coup (état du vestige changé par le serveur).
	Repaired = "La vieille buvette est réparée : c'est ton café !",
	Cleared = "Dégagé : {name}",
	-- Marqueur au-dessus de la vieille buvette pendant la mission 1.2 (tant qu'aucun café n'existe).
	Marker = "Réparable : {price}",
	-- Refus du serveur (ActionResult HeritageRepair / HeritageClear, codes Station.ActionError).
	Errors = {
		Locked = "Pas encore : ouvre ta station d'abord.",
		Cap = "Tu as déjà un café : une seule buvette ou un seul café par station.",
		TooFar = "Approche-toi du vestige.",
		Overlap = "Quelque chose gêne : libère la place de la buvette.",
		Busy = "Patiente une seconde…",
		Invalid = "Impossible pour l'instant.",
	},
})

-- Nom d'un vestige par identifiant (repli : l'identifiant).
function Strings.HeritageName(id: string): string
	local value = (Strings.Heritage.Name :: any)[id]
	return if typeof(value) == "string" then value else id
end

-- « Réparer : 100,00 € » (prix déjà mis en forme par Format.Money).
function Strings.HeritageRepairCost(price: string): string
	return Strings.Fill(Strings.Heritage.RepairCost, { price = price })
end

-- Avertissement d'aperçu « … sera dégagé » pour un vestige (texte générique si l'identifiant est inconnu).
function Strings.HeritageWillClear(id: string): string
	local value = (Strings.Heritage.WillClear :: any)[id]
	return if typeof(value) == "string" then value else Strings.Heritage.WillClear.Default
end

-- Texte de confirmation pour dégager un vestige (les 3 vieux panneaux partagent « Sign »).
function Strings.HeritageClearConfirm(id: string): string
	local key = if string.sub(id, 1, 7) == "OldSign" then "Sign" else id
	local value = (Strings.Heritage.ClearConfirm :: any)[key]
	return if typeof(value) == "string" then value else Strings.Heritage.NotClearable
end

-- ===== Refonte des 10 premières minutes (docs/ui/REFONTE_UI.md, DEC-040 à DEC-048) =====
-- Très peu de texte (DEC-040) : icônes au bord de l'écran, une ligne au centre-haut, des prix et des chiffres.
-- Aucune mention de Robux (D11) : les boosts sont gratuits, gagnés en jouant.
Strings.Refonte = table.freeze({
	-- Construction encadrée, menu « Construire » (B6, partie 4 ; REFONTE_UI §16.2, 30 caractères au plus ; anglais de
	-- la future table entre parenthèses dans REFONTE_UI). UI/BuildTray, UI/BuildWorld, GuidedBuildController.
	Build = table.freeze({
		Title = "Construire",
		TabBuild = "Bâtir",
		TabSlopes = "Pistes",
		TabDecor = "Décor",
		Recommended = "Conseillé",
		Soon = "Bientôt : {name}",
		New = "Nouveau",
		Built = "Construit",
		MoveFree = "Déplacer · gratuit",
		FreeSpots = "{n} emplacements libres",
		FreeSpot = "1 emplacement libre",
		ChooseSpot = "Choisir la place",
		SpotCount = "Place {i} / {n}",
		Build = "Construire",
		Move = "Déplacer",
		Here = "Ici",
		BuildHere = "Construire ici",
		From = "dès {price}",
		BuiltToast = "{name} construit !",
		SpotTaken = "Cette place vient d'être prise",
		NewSpots = "Nouveaux emplacements !",
		NewSlope = "Nouvelle piste",
		Retrace = "Retracer",
		RouteShort = "Court",
		RouteBest = "Conseillé",
		RouteLong = "Long",
		RouteLabel = "{route} · {color} · {m} m · {price}",
		Route = "Tracé",
		Current = "Actuel",
		Modify = "Modifier",
		Bend = "Virage",
		AddBend = "Ajouter",
		RemoveBend = "Retirer",
		MoveBend = "Déplacer",
		Draw = "Tracer",
		Proposals = "Propositions",
		BendClamped = "Virage ramené dans le couloir",
		SlopeSmoothed = "Pente lissée",
		RefundHint = "Démolir rembourse tout",
		Place = "Poser",
		Rotate = "Tourner",
		OtherDecor = "Autre décor",
		Placed = "Posés : {n}",
		OnAlley = "Sur une allée",
		OnSpot = "Sur un emplacement",
		OutOfZone = "Hors de la zone",
		Demolish = "Démolir · rembourse {price}",
		DemolishSlope = "Démolir la piste {color}", -- 2026-12-08 : carte de l'onglet Pistes (manette)
		DemolishRefund = "Rembourse {price}",
		DemolishConfirm = "Appuie encore pour démolir",
		-- Lot U0-B (P5) : démolitions trop rapprochées, refusées par le seau local de GuidedBuildController.
		DemolishWait = "Patiente un instant avant de démolir une autre piste.",
		Colors = "Couleurs",
		DecorRefund = "Marcel a rangé {n} décorations (remboursées)",
		Close = "Fermer",
		Back = "Retour",
		Free = "gratuit",
		Offered = "Offert",
		Missing = "Encore {amount}",
		Eta = "encore {time}",
		NoRoute = "Aucun tracé possible ici",
		NoFreeSpot = "Aucune place libre",
		Tab = "Onglet",
		Card = "Choisir",
		-- Condition d'une carte « Bientôt » (BuildTrayRules : Stars<n>, Open, Alpha, Notebook ; pistes : besoin du domaine).
		Conditions = table.freeze({
			Stars1 = "★",
			Stars2 = "★★",
			Stars3 = "★★★",
			Stars4 = "★★★★",
			Stars5 = "★★★★★",
			Open = "Station ouverte",
			Alpha = "Prochaine mise à jour",
			Notebook = "Carnet de Marcel",
		}),
		-- Familles d'emplacements (carte « Bientôt » d'un lot à venir, fiche courte).
		Families = table.freeze({
			Shop = "Petit commerce",
			Sled = "Luge des enfants",
			Rental = "Location de skis",
			Groomer = "Garage",
			School = "École de ski",
			Hotel = "Hôtel",
			AltBar = "Bar d'altitude",
			Treehouse = "Cabane",
			Summit = "Grand chalet",
		}),
		-- Pictogrammes d'effet de la fiche courte (3 au plus).
		Effects = table.freeze({
			Skiers = "+ skieurs",
			Beauty = "+ beauté",
			Money = "+ € par client",
		}),
	}),
	Hud = table.freeze({
		Gift = "Cadeau du jour",
		Journal = "Journal",
		Station = "Ma station",
		Settings = "Paramètres",
		Build = "Construire", -- B6, partie 4 : tuile bas droite (Triangle / B), après le carnet d'Émile
		Party = "Fête ×2",
		Speed = "Vitesse",
		RushChip = "Coup de feu {time}", -- DEC-068 : compteur pendant le Coup de feu (sous les boosts)
		Awakening = "Réveil de la station",
		AwakeningShort = "Réveil", -- 4e essai du créateur (2026-12-10) : ligne fine « Réveil 12 / 43 » sous l'argent
		Level = "Niv. {level}",
		LevelUp = "Niveau {level} ! +{points} ❄",
		LevelUpPlain = "Niveau {level} !",
		XpGain = "+{xp} XP",
		Group = "+{count} skieurs !",
		Arrivals = "{perMinute} skieurs/min",
		Left = "Trop d'attente !",
		Milestone = "{amount} gagnés !",
		FreeBuild = "Le carnet de Marcel est à toi !",
		NewPads = "Nouveau bouton !",
		StockFree = "Gratuit ×{n}", -- seulement si n ≥ 1 (jamais « ×0 », retour du 2026-12-07)
		-- Boost épuisé : quand il revient (cadeau du jour qui le contient). Une ligne de 120 px sous la tuile.
		BoostInGift = "Dans le cadeau",
		BoostIn = "Dans {time}",
		BoostSoon = "Bientôt", -- 1er cadeau retenu par le serveur (DailyHeld) : pas de minuteur
		BoostDay = "Jour {day}", -- précédé du pictogramme cadeau (étiquette d'une ligne, relecture ui-ux constat 7)
		Hours = "{n} h",
		Minutes = "{n} min",
		Seconds = "{n} s",
		BoostEnded = table.freeze({ Party = "Fête terminée", Speed = "Vitesse terminée" }),
		BoostOn = table.freeze({
			Party = "Fête ! Les skieurs dépensent ×2",
			Speed = "Vitesse ×2 : tu cours plus vite !",
		}),
		-- Astuce de course (UI/Refonte : 2 fois par session au plus, jamais après une 1re course). DEC-071 point 3 (lot
		-- U1-UI-2) : plus de bouton pour courir. Manette et tactile : stick (ou joystick) poussé à fond ; clavier : avance
		-- gardée environ 0,6 s. {key} (clavier) : touche d'avance dans la disposition du joueur (Z en AZERTY, W en QWERTY).
		SprintTip = table.freeze({
			Gamepad = "Pousse le stick gauche à fond pour courir !",
			KeyboardMouse = "Garde {key} enfoncée : au bout d'un instant, tu cours !",
			Touch = "Pousse le joystick jusqu'au bord pour courir !",
		}),
		SprintKeyFallback = "la touche d'avance", -- disposition du clavier illisible
		SprintTipEnglish = table.freeze({ -- traduction future (non affichée)
			Gamepad = "Push the left stick all the way to run!",
			KeyboardMouse = "Hold {key}: after a moment, you run!",
			Touch = "Push the joystick to the edge to run!",
		}),
		-- Vitesse ×2 du début (PRISE_EN_MAIN_ULTRA §3, lot U1-UI-2) : tuile de la colonne droite, à la place du boost
		-- « Vitesse » tant que le ×2 est disponible. {key} : « L1 », touche du clavier, ou EarlySpeedTouch en tactile.
		EarlySpeed = "Vitesse ×2", -- nom à côté de la tuile (1re fois) et étiquette quand elle est désactivée
		EarlySpeedBadge = "×2",
		EarlySpeedOn = "Activée",
		EarlySpeedFirst = "Vitesse ×2 activée. {key} pour revenir à la normale.",
		EarlySpeedTouch = "Touche la tuile 👟",
		EarlySpeedSkis = "Tes skis prennent le relais de la vitesse ×2 !",
		EarlySpeedEnglish = table.freeze({ -- traduction future (non affichée)
			EarlySpeed = "Speed ×2",
			EarlySpeedOn = "On",
			EarlySpeedFirst = "Speed ×2 on. {key} to go back to normal.",
			EarlySpeedTouch = "Tap the 👟 tile",
			EarlySpeedSkis = "Your skis take over from speed ×2!",
		}),
	}),
	Prompt = table.freeze({
		Buy = "Acheter",
		Free = "Gratuit",
		-- Plaque gratuite (DEC-110 : plaques 1 et 2 « Offert ») : prix affiché sur la plaque, l'invite, la ligne « À
		-- acheter ensuite », le Guide et la Carte. Aussi lu par PadService (2e Lead).
		Offered = "Offert",
		OfferedEnglish = "Free gift", -- traduction future (non affichée)
		Serve = "Encaisser",
		Dock = "Tenir le guichet", -- DEC-190 : E / Carré place le personnage derrière le guichet
		ServeFaster = "Encaisser plus vite", -- DEC-190 : placé, chaque appui sert le client suivant tout de suite
		Upgrade = "Améliorer",
		Hold = "Reste dessus…",
		Missing = "Encore {amount}",
		Waiting = "Personne au comptoir",
	}),
	Pads = table.freeze({
		Ready = "Acheter",
		Eta = "encore {time}",
		EtaUnknown = "encaisse des clients",
		Hold = "Reste dessus…",
		-- Bouton apparu sous les pieds (marche désarmée, relecture ui-ux constat 11) : {key} = touche d'achat.
		StepOff = "{key} ou fais un pas",
		KeyName = table.freeze({ Gamepad = "Carré", KeyboardMouse = "E", Touch = "Acheter" }),
		-- Modèles des conditions V1 sans texte propre (Strings.PadCondition) : « 6 000 clients », « 4 flocons du Guide ».
		ClientsCount = "{n} clients",
		-- DEC-183 (Play du 15/12) : verrou par clients avec la progression du joueur : « 1 200 / 1 500 clients ».
		ClientsProgress = "{have} / {n} clients",
		-- DEC-185 : ce que rapporte une plaque sans gain en €/s (renfort, confort), à la place du gain.
		Effects = table.freeze({ SecondCounter = "Moins d'attente au guichet" }),
		GuideFlakes = "{n} flocons du Guide",
		-- Clients<n> : plaque V1 grise jusqu'au n-ième client accueilli (Types/V1.V1Condition, CONTENU_V1 §3.2).
		Condition = table.freeze({
			Stars1 = "★",
			Stars2 = "★★",
			Stars3 = "★★★",
			Stars4 = "★★★★",
			Stars5 = "★★★★★",
			Clients1500 = "1 500 clients",
			-- Lot V1-G : l'hôtel attend 3 flocons du Guide des Neiges (Strings.PadCondition gère aussi les autres n).
			NeedsGuideFlakes3 = "3 flocons du Guide",
			-- Lot V1-3 : bar d'altitude (télésiège réparé) et cabane (école ouverte).
			NeedsChairlift = "Répare le télésiège",
			NeedsSchoolOpen = "Ouvre ton école de ski",
			-- Lot V1-6 : agrandissements (Clients30000 et Clients40000 : texte automatique « 30 000 clients »).
			NeedsHotelOpen = "Ouvre ton hôtel",
			NeedsSchoolL2Done = "Termine l'agrandissement de l'école",
			Requires = "Bientôt",
		}),
		-- Noms courts (≤ 24 caractères) des 43 boutons de Config/EconomyProgression.Pads (repli : l'identifiant).
		Names = table.freeze({
			OpenSlope = "Rouvrir la piste",
			OpenTBar = "Relancer le téléski",
			RentalCabin = "Cabane de location",
			Welcome1 = "Affiche",
			Welcome2 = "Panneau du col",
			TBar1 = "Perches rapprochées",
			Welcome3 = "Radio locale",
			TBar2 = "Moteur révisé",
			TBar3 = "Câble neuf",
			Welcome4 = "Navette du village",
			TBar4 = "Perches doubles",
			NewSkis = "Skis neufs",
			Welcome5 = "Forfait famille",
			TBar5 = "Poulies graissées",
			HireTickets = "Embaucher Léa",
			CafeCrepes = "Crêpes à la buvette",
			Welcome6 = "Parking",
			CafeCounter = "Comptoir de la buvette",
			CashRegister = "Caisse enregistreuse",
			Welcome7 = "Car des écoles",
			TBar6 = "Restaurer la gare", -- grande réparation 3/3 (ACCUEIL_10_MIN §5 et §12)
			TBar7 = "Réparer le pylône", -- grande réparation 1/3
			CafeStove = "Poêle de la buvette",
			SecondCounter = "2e guichet",
			RentalLevel2 = "Agrandir la location",
			Welcome8 = "Site de la station",
			Garage = "Garage de Marcel",
			Welcome9 = "Navette de la gare",
			PayTerminal = "Terminal de paiement",
			GroomerRestart = "Dameuse en route",
			TBar8 = "Remplacer le câble", -- grande réparation 2/3
			Welcome10 = "Hôtels partenaires",
			Notebook = "Carnet de Marcel",
			DecorFir = "Sapin",
			DecorBench = "Banc",
			DecorBunting = "Fanions",
			DecorLantern = "Lanterne",
			DecorSled = "Luge en bois",
			DecorFlagPole = "Mât et drapeau",
			DecorDeckchair = "Transat et parasol",
			OldSign1 = "Vieux panneau n° 1",
			StationFacade = "Façade de la gare",
			OldSign2 = "Vieux panneau n° 2",
		}),
		-- DEC-056 : plaques d'apparence « Look_<cible>_<version> » : nom « <objet> · <version> » (≤ 20 caractères,
		-- panneau de 150 px) ; le gain de beauté (PALIERS_VISUELS §2.1, « +4 Beauté ») s'écrit dans la ligne d'état de
		-- la plaque quand elle est prête (UI/PadGuide ; valeur : Config EconomyProgression.Looks.BeautyPerVersion).
		Look = table.freeze({
			Format = "{name} · {version}",
			Beauty = "+{points} beauté",
			Versions = table.freeze({ [2] = "Bois", [3] = "Réaliste" }),
			Names = table.freeze({
				Counter = "Guichet",
				WelcomeSign = "Panneau d'accueil",
				TBar = "Téléski",
				Cafe = "Buvette",
				Groomer = "Garage",
				PhotoSpot = "Point photo",
				SkiLockers = "Casiers",
				KidsSledRun = "Luge des enfants",
				MulledWineStand = "Vin chaud",
				Chair = "Télésiège",
				FirSmall = "Sapins",
				Bench = "Bancs",
				Bunting = "Fanions",
				Lamp = "Lanternes",
				SledWood = "Luges",
				FlagPole = "Mâts",
				Deckchair = "Transats",
				FirLarge = "Grands sapins",
				FirSnow = "Sapins enneigés",
				SkiRack = "Râteliers",
				BollardLight = "Bornes",
				Snowman = "Bonshommes",
				Woodpile = "Tas de bois",
				WelcomeArch = "Arche",
				StaffTickets = "Léa",
				StaffRental = "Hugo",
				StaffBar = "Rose",
				Visitors = "Visiteurs",
			}),
		}),
	}),
	Counter = table.freeze({
		Want = table.freeze({ Pass = "Forfait", Pack = "Casque et bâtons", Snack = "Crêpe" }),
		Away = "…",
		Queue = "+{n}",
	}),
	Daily = table.freeze({
		Title = "Cadeau du jour",
		Day = "Jour {day}",
		Big = "Grand cadeau",
		Claim = "Récupérer",
		Later = "Plus tard",
		Close = "Fermer",
		Streak = "Série : {n} jours",
		NextIn = "Prochain cadeau dans {time}",
		NextSoon = "Prochain cadeau : bientôt", -- 1er cadeau retenu par le serveur (DailyHeld)
		Party = "Fête · {min} min",
		Speed = "Vitesse · {min} min",
		-- Jour avec argent ET boost (DEC-061 : jour 1 = argent + Vitesse ; jour 6 = argent + Fête). Carte de 110 px.
		MoneyPlus = "Argent + {boost}",
		PartyShort = "Fête",
		SpeedShort = "Vitesse",
		-- Tout 1er cadeau (CALENDRIER_CADEAUX §11.5, UI/DailyGiftRules) : montant de Steve en chiffres + le reste
		-- (« 2 000 € + Fête 5 min »).
		AmountPlus = "{amount} + {boost}",
		PartyFor = "Fête {min} min",
		SpeedFor = "Vitesse {min} min",
		-- Jour à Fête lancée à l'ouverture (option A, §11.2) : ligne au-dessus du cadeau (« Jour 1 · la Fête… »).
		PartyNow = "{label} · la Fête démarre tout de suite",
		Decor = "Déco offerte",
		DecorRare = "Déco rare",
		Money = "Argent",
		Got = "Reçu !",
		DecorOwed = "Pose ta déco offerte dans le menu de construction",
		Boosts = "Tes boosts gratuits",
		Use = "Utiliser",
		Stock = "En réserve : {n}",
		Active = "En cours · {time}",
		PartyHelp = "Les skieurs dépensent ×2",
		SpeedHelp = "Tu cours ×2",
		PartyLeft = "Fête possible aujourd'hui : {time}",
		-- Refus « Cap » : boost déjà au plus long, ou temps de Fête du jour épuisé (BoostRules.Activate).
		BoostCap = "Impossible de prolonger ce boost pour l'instant.",
		-- Relecture QA S3-5 (DailyGiftRules.PartyOutcome "Lost") : Fête du cadeau ni lancée ni rangée (réserve pleine et
		-- temps de Fête du jour épuisé, DailyGiftService). Le joueur sait pourquoi rien ne s'est passé (DEC-018).
		PartyLost = "Réserve pleine : la Fête du cadeau n'a pas pu être ajoutée.",
		-- QA 2, S3-12 (BoostService.Grant) : réserve pleine, le boost du cadeau est ACTIVÉ tout de suite (réponse
		-- partyActivated / speedActivated) au lieu d'être rangé : « Utiliser » serait inutile (DailyGiftRules.BoostOutcome).
		Activated = {
			Party = "Boost activé : Fête ! Les skieurs dépensent ×2",
			Speed = "Boost activé : Vitesse ×2, tu cours plus vite !",
		},
		-- Refus « Cap » de l'ouverture : l'argent du cadeau dépasserait le plafond de la caisse.
		GiftCap = "Ta caisse est pleine : dépense un peu avant d'ouvrir le cadeau.",
		-- DEC-119 / DEC-120 : coffre de glace du prochain cadeau (attribut DailyIce ; UI/ChestLaunchRules.IceGift).
		IceChest = "Coffre de glace",
		IceKey = "Clé de glace",
		IceDetails = "Détails", -- chances du coffre de glace (UI/ChestOddsView) : un MOT, jamais un (i)
		-- DEC-146 (CALENDRIER_SEMAINES, variante A ; UI/DailyGiftRules.Items) : cadeau à plusieurs éléments.
		Many = "{n} × {name}", -- « 2 × Coffre en pin »
		EarnedBoost = "Boost ×{mult} · {min} min",
		Cocoa = "Chocolat de chance",
		CocoaMany = "{n} chocolats de chance",
		Nothing = "Rien aujourd'hui", -- coffres éteints pour ce joueur et rien d'autre ce jour-là
		Received = "Reçu : {items}", -- après « Récupérer » : ce qui est rangé (réserve des coffres, sac, boosts)
		EarnedBoostMissed = "Le boost ×{mult} n'a pas pu être rangé dans ta réserve.",
		-- 2026-12-10 (soirée de test, UI/ShopTabs) : intercalaires de la Boutique.
		Tabs = { Daily = "Cadeau du jour", Chests = "Coffres", Potions = "Potions" }, -- Potions : UI/PotionsWindow
		-- DEC-147 (CALENDRIER_SEMAINES v3.0 ; UI/DailyGiftRules, UI/DailyGift) : famille « Héritage de Steve ». Nom d'un
		-- objet : « Skis de Steve · Épique » (Item : objet + nom de rareté de Strings.Rarity.Names) ; monument sans rareté.
		Legacy = {
			Title = "Trésors de Marcel",
			Objects = {
				SteveSkis = "Skis de Marcel",
				SteveTrail = "Traînée de poudreuse",
				SteveDog = "Chien de Marcel",
				SteveEggCabin = "Cabine-œuf de Marcel",
			},
			Item = "{object} · {rarity}",
			Tomorrow = "Demain : {name}", -- prochain cosmétique au prochain cadeau
			Later = "Dans {n} cadeaux : {name}",
			Progress = "{n}/{total}", -- barre des skins d'un objet (« 1/5 »)
			Wear = "{object} : {choice}", -- choix du skin porté (bouton : Croix ou clic pour changer)
			Off = "rangé", -- rien porté pour cet objet
			New = "Nouveau ! {items}", -- après « Récupérer » : cosmétiques reçus
			Refused = "Ce skin n'est pas disponible.",
		},
	}),
	-- Carte de retour (lot V1-1, DEC-066 ; UI/OfflineCard). Le montant et la durée viennent du serveur.
	Offline = table.freeze({
		Title = "Bon retour !",
		Lead = "Pendant ton absence, tes skieurs ont rapporté",
		Away = "Absence comptée : {duration}",
		Close = "Super !",
		-- Durée : « 25 min », « 2 h », « 1 h 20 min » (Strings.AbsenceDuration).
		Minutes = "{n} min",
		Hours = "{n} h",
		HoursMinutes = "{h} h {m} min",
		Moments = "quelques instants",
		-- A3 (DEC-148, Lead, à relire par ui-ux) : caisse hors ligne. {duration} : Strings.AbsenceDuration.
		BoxFill = "Ta caisse sera pleine dans {duration}",
		BoxWasFull = "Ta caisse était pleine !",
		-- « Une amélioration à faire » (U1 lot 3, DEC-111 point 18 ; UI/NextActionLine, relu par ui-ux le 2026-12-09).
		Next = table.freeze({
			Lead = "Une amélioration à faire :",
			Repair = "serrer le dernier boulon du téléski de Marcel",
			Pad = "{name} ({price})",
			PadFree = "{name} (offert)",
			Hire = "embaucher {name}, {post} ({price})",
			Step = "{object} : {line} ({price})",
			Mission = "{title}",
			Generic = "une amélioration ({price})",
		}),
		NextEnglish = table.freeze({ -- traduction future (non affichée)
			Lead = "Something to improve:",
			Repair = "tighten the last bolt of Marcel's T-bar",
			Pad = "{name} ({price})",
			PadFree = "{name} (free)",
			Hire = "hire {name}, {post} ({price})",
			Step = "{object}: {line} ({price})",
			Mission = "{title}",
			Generic = "an upgrade ({price})",
		}),
	}),
	Crew = table.freeze({
		Title = "Équipe",
		Posts = table.freeze({ Tickets = "Guichet des forfaits", Rental = "Location", Bar = "Buvette" }),
		-- Prénoms (affichage seulement ; Léa : DEC-046). Location et Buvette : à choisir avec la narration.
		Names = table.freeze({ Tickets = "Léa", Rental = "Hugo", Bar = "Rose" }),
		Level = "Niv. {level}",
		Hire = "Embaucher",
		HireHelp = "Encaisse à ta place",
		Locked = table.freeze({ Rental = "Agrandis la location", Bar = "Répare le comptoir de la buvette" }),
		Traits = table.freeze({ Speed = "Rapidité", Kindness = "Amabilité", Extra = "Renfort" }),
		TraitHelp = table.freeze({
			Speed = "+15 % de clients/min",
			Kindness = "+ patience, + note de service",
			-- DEC-064 : effet de la PROCHAINE pastille, lu dans Config/EconomyProgression.Staff[poste]
			-- (KindnessPatiencePerStep : +10 s puis +5 s dès la 6e ; KindnessAcceptPerStep × 100 : +4 puis +3 points).
			KindnessPatience = "+{seconds} s de patience",
			KindnessOffer = "+{points} points d'acceptation",
			Extra = "+1 employé au poste",
		}),
		Max = "Au maximum",
		Hired = "{name} arrive au guichet !",
		Soon = "Bientôt",
		Future = table.freeze({ Instructor = "Moniteur", Patrol = "Pisteur", Groomer = "Dameur" }),
	}),
	Upgrades = table.freeze({
		LevelBar = "Niveau {level} : {done} / {total}",
		LevelUp = "Passer au niveau {level}",
		-- DEC-064 : bouton du niveau suivant grisé tant que la barre n'est pas pleine (Strings.LevelNeed).
		LevelNeed = "Encore {left} pastilles pour le niveau {level}",
		LevelNeedOne = "Encore 1 pastille pour le niveau {level}",
		LevelLocked = "Remplis d'abord la barre du niveau.",
		-- DEC-068 : effet du niveau suivant du guichet (Config : CounterPatience+5, CounterSpeed+0.05), à la suite de
		-- « Niveau n : x / N ». Deux effets : formes courtes jointes (« +5 s et +5 % »).
		LevelEffect = table.freeze({
			CounterPatience = "+{n} s de patience",
			CounterSpeed = "+{n} % de vitesse",
			CounterPatienceShort = "+{n} s",
			CounterSpeedShort = "+{n} %",
			And = " et ",
			Join = " · ",
		}),
		-- DEC-068 : bouton « Coup de feu au guichet » (BoostActivate("Rush"), gratuit, sans Robux).
		Rush = table.freeze({
			Title = "Coup de feu au guichet",
			Help = "×1,5 sur les achats des skieurs pendant 2 min, gratuit",
			PartyHelp = "La Fête (×2) est active : c'est elle qui compte.",
			Ready = "Prêt",
			Active = "Actif · {time}",
			Wait = "Encore {time}",
			On = "Coup de feu ! Les skieurs dépensent ×1,5",
			Busy = "Le Coup de feu est déjà en cours.",
			NotReady = "Pas encore prêt : encore {time}.",
			NotOwner = "Le Coup de feu se lance dans ta propre vallée.",
			NotLoaded = "Ta station se charge encore, patiente un instant.",
		}),
		LineFull = "Cette ligne est complète.",
		-- DEC-166 : améliorations dévoilées (UI/UpgradeRevealRules, docs/ui/AMELIORATIONS_DEVOILEES.md) : carte verrouillée
		-- « ? » (jamais achetable, jamais sous le focus) et bouton d'une ligne commencée dont la suite n'est pas encore visible.
		Reveal = table.freeze({
			Mystery = "?",
			MysteryTitle = "Amélioration à découvrir",
			MysteryHint = "Achète une amélioration pour la dévoiler.",
			Waiting = "?",
			WaitingRefuse = "Achète d'abord une amélioration déjà visible.",
		}),
		-- DEC-181 (2026-12-15) : menu bloqué (rien à acheter au palier ouvert) : UNE seule étape et « Y aller »
		-- (UI/NextStepRules). Jamais ailleurs.
		NextStep = table.freeze({
			Mark = "→",
			Title = "Pour aller plus loin",
			Crew = "rends Léa plus rapide (onglet Équipe)",
			Build = "pose le télésiège (après une 2e piste)",
			Chair = "ajoute la section {n} du télésiège",
			Pad = "construis « {name} » au grand chalet",
			Other = "continue d'améliorer ta station",
			Share = "améliore tes autres bâtiments ({owned} / {need} achats)", -- palier suivant ouvert par la part des achats
			ShareShort = "améliore tes autres bâtiments",
			Go = "Y aller",
			Summit = "Le grand chalet se construit au sommet : monte le découvrir.",
		}),
		-- DEC-144 point 4 : « Tout acheter » d'une ligne (Triangle à la manette) et le message du lot acheté.
		BuyAll = "Tout acheter ×{n}",
		BuyAllNone = "Tout acheter",
		BuyAllDone = "{n} niveaux achetés · {price}",
		-- DEC-172 §4 (lot 4, UI/UpgradePanel) : « Tout acheter » de TOUTE la station (après le carnet). Manette : Triangle
		-- maintenu 0,6 s (appui court = ligne choisie) ; PC et mobile : le bouton. Une seule réponse du serveur.
		Station = table.freeze({
			Button = "Tout acheter (station)",
			Hold = "Garde Triangle appuyé…", -- « Réduire les mouvements » : remplace la jauge pendant le maintien
			Done = "{n} améliorations achetées · {price}",
			DoneFunds = "{n} améliorations achetées · {price} · plus assez d'argent pour la suite",
			DoneMax = "{n} améliorations achetées · {price} · appuie encore pour continuer",
			Errors = table.freeze({
				NotLoaded = "Ta station se charge encore, patiente un instant.",
				NotOwner = "« Tout acheter » marche dans ta propre vallée.",
				Phase = "« Tout acheter » s'ouvre avec le carnet de Marcel.",
				Busy = "Attends la fin de la scène pour tout acheter.",
				Maintenance = "La station est en maintenance : réessaie dans un instant.",
				Funds = "Pas assez d'argent : la moins chère coûte {price}.",
				FundsUnknown = "Pas assez d'argent pour une amélioration.",
				Cap = "Tout est déjà acheté : construis ou monte un niveau pour en ouvrir d'autres.",
				Cooldown = "Un instant : réessaie dans 3 secondes.",
			}),
		}),
		-- Compteur des lignes de plus de 10 pastilles (UI/StepBar).
		StepCount = "{count} / {total}",
		Max = "Au maximum",
		Locked = "Monte d'abord ce bâtiment au niveau {level}.",
		LockedStars = "{stars} requis",
		-- Test du 16/12 : boutons verrouillés lisibles (UI/UpgradePanel) au lieu de « 🔒 Niv. 2 ».
		LockedBuilding = "Bâtiment niv. {level}",
		LockedLater = "Plus tard",
		LockedShare = "{owned} / {need} achats", -- DEC-187 (Q3) : palier suivant ouvert à 80 % des achats
		Kinds = table.freeze({
			WelcomeSign = "Faire venir du monde",
			TBar = "Téléski de Marcel",
			Counter = "Guichet de Marcel",
			Rental = "Location",
			Cafe = "Buvette de Marcel",
			SmallSpots = "Petits endroits",
			Chair = "Télésiège de Marcel",
			Groomer = "Ta dameuse", -- DEC-085 : panneau du garage (pastilles attachées au joueur, sans niveau)
		}),
		Lines = table.freeze({
			Ads = "Publicité",
			Transport = "Transports",
			Partners = "Partenariats",
			Poles = "Perches",
			Motor = "Moteur",
			Cable = "Câble",
			HeatedStation = "Gare chauffée",
			Equipment = "Équipement",
			QueueComfort = "Confort de la file",
			NewSkis = "Skis neufs",
			Gear = "Guichets et matériel",
			ServiceCounter = "Comptoir",
			Terrace = "Service et terrasse",
			Sled = "Luge des enfants",
			Photo = "Point photo",
			Lockers = "Casiers",
			MulledWine = "Vin chaud",
			Common = "Améliorations communes",
			Sections = "Sections",
			Seats = "Sièges et vitesse",
			-- DEC-085 : dameuse améliorable (cible "Groomer").
			Speed = "Vitesse",
			Width = "Largeur damée",
			Comfort = "Confort",
		}),
		Effects = table.freeze({
			Arrivals = "+ skieurs",
			LiftCapacity = "+ capacité",
			LiftPatience = "+ patience",
			LiftRate = "+ skieurs/min",
			CounterSpeed = "+ vitesse",
			CounterPatience = "+ patience",
			RentalPrice = "+ prix",
			BarShare = "+ clients",
			SmallShare = "+ clients",
			Opens = "Ouvre",
			Satisfaction = "+ satisfaction",
			-- DEC-085 : dameuse améliorable.
			GroomerSpeedMps = "+ vitesse",
			GroomerWear = "+ tenue de la neige",
			GroomerBoardSeconds = "+ confort",
		}),
	}),
	Tree = table.freeze({
		Title = "Savoir-faire de Marcel",
		Tabs = table.freeze({ Tree = "Arbre", Crew = "Équipe", Board = "Station" }), -- « Station » : retour du créateur (2026-12-07)
		Branches = table.freeze({
			ACC = "Accueil",
			REM = "Remontées",
			SER = "Services",
			PIS = "Pistes",
			EQU = "Équipe",
			EVE = "Fêtes",
			REP = "Réputation",
			VIL = "Village",
		}),
		Points = "❄ {n}",
		Cost = "{n} ❄",
		Unlock = "Débloquer",
		Owned = "Acquise",
		Closed = "Niv. {level}",
		TreeClosed = "L'arbre s'ouvre au niveau {level}",
		Soon = "Bientôt",
		NeedPrevious = "{name} d'abord",
		NeedLevel = "Niveau {level} requis",
		NeedPoints = "Pas assez de ❄",
		Respec = "Rendre mes ❄",
		RespecConfirm = "Rendre tous tes ❄ ? (gratuit)",
		RespecDone = "Tes ❄ sont rendus",
		Mastery = "Maîtrise",
		MasteryHelp = "Récompense de décor (aucun effet de jeu)",
		MasteryCount = "Maîtrise ×{n}",
		Next = "Prochain achat",
		Progress = "{done}/{total}",
		-- Arbre v2, lot 1 (ui-ux, 2026-12-09 ; ARBRE_COMPETENCES_XP v2 §2.3, §2.3 bis, §7.1 ; ARBRE_ATELIER §2) : fiche
		-- « avant → après » en unités du jeu (le pourcentage en petit), paliers, signatures, game changers.
		Sheet = table.freeze({
			Milestone = "◆ Palier", -- maillons 3, 6, 9, 12
			Signature = "★ Signature",
			GameChanger = "★ Game changer",
			See = "Tu verras : {what}",
			NextMilestone = "Prochain palier : encore {n} achat",
			NextMilestonePlural = "Prochain palier : encore {n} achats",
			ThisMilestone = "C'est un palier : bannière et vue sur l'endroit !",
			Summit = "Au bout de la branche : {name} · niv. {level}",
			Before = "Avant : {text}",
			After = "Après : {text}",
			Delta = "({delta})",
			-- Lignes « avant → après » (SkillSheetRules.Lines). {before} / {after} déjà mis en forme (virgule décimale).
			Lines = table.freeze({
				Arrivals = "Arrivées : {before} → {after} skieurs/min",
				ArrivalsPct = "Arrivées : +{before} % → +{after} %",
				Shuttle = "Navette : {n} skieurs toutes les {minutes} min",
				ShuttleGroup = "Navette : groupes d'au moins {n} skieurs",
				CounterPatience = "Patience au guichet : {before} → {after} s",
				CounterRate = "Guichet : {before} → {after} clients/min",
				CounterPct = "Encaissement du guichet : +{before} % → +{after} %",
				CounterHelper = "Caissiers au guichet : {before} → {after}",
				LiftWait = "Attente au téléski : {before} → {after} s",
				LiftCapacity = "Capacité des remontées : +{before} % → +{after} %",
				LiftPatience = "Patience dans les files : +{before} → +{after} s",
				LiftUpgradeDiscount = "Pastilles des remontées : −{before} % → −{after} %",
				ServiceUpgradeDiscount = "Pastilles des services : −{before} % → −{after} %",
				StaffUpgradeDiscount = "Qualités des employés : −{before} % → −{after} %",
				HireDiscount = "Embauche : −{before} % → −{after} %",
				LiftRepairSpeed = "Durée d'une panne : {before} % → {after} %",
				Satisfaction = "Satisfaction : +{before} → +{after}",
				BarShare = "Buvette : +{before} → +{after} clients sur 100",
				SmallShare = "Petits endroits : +{before} → +{after} clients sur 100",
				RentalPackShare = "Pack de location : +{before} → +{after} clients sur 100",
				BarPrice = "Prix de la buvette : +{before} % → +{after} %",
				RentalPrice = "Prix de la location : +{before} % → +{after} %",
				SmallPrice = "Prix des petits endroits : +{before} % → +{after} %",
				SnowWear = "La neige reste « Damée » : {before} → {after} passages",
				GroomerSpeed = "Dameuse : {before} → {after} m/s",
				SlopeNote = "Note des pistes : +{before} → +{after}",
				StaffSpeed = "Vitesse des employés : +{before} % → +{after} %",
				Generic = "{before} → {after}",
			}),
		}),
		-- Moments forts (UI/TreeMoments) : bannière, son propre à la branche, vue de 2 s sur l'endroit (passable).
		Moment = table.freeze({
			Milestone = "Palier !",
			Signature = "Signature !",
			GameChanger = "Game changer !",
			Skip = "Passer",
			Look = "Regarde : c'est ici !", -- repère clignotant des petits achats
			GameChangerReady = "Game changer disponible !",
			GameChangerReadyDetail = "{name} : ouvre l'Arbre (Améliorations) pour l'acheter.",
		}),
		-- « Tu verras : … » (ce qu'on voit dans le monde, ARBRE v2 §2.3, objets de Config/SkillVisuals).
		Visible = table.freeze({
			ACC_01 = "un banc et une lanterne dans la file",
			ACC_02 = "3 affiches sur la route d'arrivée",
			ACC_03 = "un minibus qui dépose un groupe au parking",
			ACC_04 = "une caisse aux pièces qui brillent",
			ACC_05 = "un thermos fumant au bout de la file",
			ACC_06 = "un saisonnier qui encaisse à côté de Léa",
			ACC_SA = "l'autocar bleu au parking",
			ACC_07 = "des panneaux bleus le long de la route",
			ACC_08 = "un présentoir de forfaits sur le comptoir",
			ACC_09 = "un kiosque en bois au parking",
			ACC_10 = "2 bornes lumineuses près du guichet",
			ACC_11 = "4 petits drapeaux au-dessus du guichet",
			ACC_12 = "un bus jaune qui dessert la station",
			ACC_13 = "une 2e rangée de barrières dans la file",
			ACC_14 = "un banc avec des braises",
			ACC_SB = "le vieux car rouge de Marcel et la cloche du guichet",
			REM_01 = "des perches repeintes",
			REM_02 = "un haut-parleur au départ",
			REM_03 = "un pisteur qui aide au départ",
			REM_04 = "un bidon d'huile, des prix barrés",
			REM_05 = "un toit en bois au-dessus de la file",
			REM_06 = "un moteur révisé à la gare",
			REM_SA = "un panneau des attentes au départ",
			REM_07 = "un technicien sur un pylône",
			REM_08 = "les plans de Marcel affichés",
			REM_09 = "un écran lumineux dans la cabane",
			REM_10 = "des coussins rouges",
			REM_11 = "des caisses de pièces au pied du pylône",
			REM_12 = "2 mécaniciens et leur cabane",
			REM_13 = "la cheminée de la gare qui fume",
			REM_14 = "un râtelier de pièces neuves",
			REM_SB = "un levier rouge et des gyrophares à chaque gare",
			SER_01 = "de la vapeur au-dessus des tasses",
			SER_02 = "des skis qui brillent sur le râtelier",
			SER_03 = "une terrasse avec des parasols",
			SER_04 = "une crêpière fumante",
			SER_05 = "des casiers repeints et numérotés",
			SER_06 = "un photographe au point photo",
			SER_SA = "une ardoise devant la buvette",
			SER_07 = "un camion de livraison derrière la buvette",
			SER_08 = "des casques alignés sur une étagère",
			SER_09 = "un chaudron de vin chaud",
			SER_10 = "un banc chauffant sur la terrasse",
			SER_11 = "un tampon « Remise » sur les factures",
			SER_12 = "des lanternes le long de la luge, la nuit",
			SER_13 = "le carnet de Marcel sur le comptoir",
			SER_14 = "des palettes de caisses",
			SER_SB = "un serveur de Marcel avec son plateau",
			PIS_01 = "des jalons orange le long de la piste",
			PIS_02 = "une piste qui brille un peu plus",
			PIS_03 = "un gyrophare sur la dameuse",
			PIS_04 = "un panneau « Pistes damées ce matin »",
			PIS_05 = "des filets rouges au bord de la piste",
			PIS_06 = "des canons à neige",
			PIS_SA = "des canons sur toute la piste",
			PIS_07 = "la dameuse qui fume à l'échappement",
			PIS_08 = "des jalons plus écartés",
			PIS_09 = "une table d'orientation au sommet",
			PIS_10 = "des traces fraîches de damage",
			PIS_11 = "un treuil sur la dameuse",
			PIS_12 = "des canons sur la crête",
			PIS_13 = "un champ de bosses",
			PIS_14 = "un pisteur en rouge sur la piste",
			PIS_SB = "des lampadaires sur toutes les pistes",
		}),
		-- Game changers (signatures B, §2.3 bis) : fiche du sommet « Au bout de la branche ». Lot 2 (EQU, EVE, REP) : nom
		-- seulement (effets encore v1 dans la Config).
		GameChangers = table.freeze({
			ACC = table.freeze({
				before = "les skieurs arrivent au hasard ; une file trop longue fait partir des clients.",
				after = "sonne la cloche du guichet : 30 skieurs arrivent 15 s plus tard (recharge 8 min). "
					.. "Plus personne ne quitte la file.",
			}),
			REM = table.freeze({
				before = "la file s'allonge, on attend qu'elle se vide.",
				after = "tire le levier rouge : toutes les remontées +20 % pendant 60 s, puis 4 min de repos. "
					.. "Si une file dépasse 12 skieurs, Marcel le tire pour toi (40 s).",
			}),
			SER = table.freeze({
				before = "chaque comptoir a sa file ; les files des remontées ne rapportent rien.",
				after = "buvette et petits endroits servent 2 clients à la fois ; un skieur qui attend plus de 20 s "
					.. "dans une file commande au serveur.",
			}),
			PIS = table.freeze({
				before = "la nuit ressemble au jour.",
				after = "chaque nuit devient une nocturne : lampadaires, musique et +20 % d'arrivées la nuit.",
			}),
		}),
		-- Signatures B du lot 1 (UI/SignatureUi) : cloche du car d'Émile (ACC_SB), levier de l'Heure de pointe (REM_SB).
		-- Étiquettes de médaillon : capitales, 13 caractères au plus (Strings.Carnet).
		Signatures = table.freeze({
			BellLabel = "CLOCHE",
			LeverLabel = "LEVIER",
			Ready = "PRÊTE",
			LeverReady = "PRÊT",
			Coming = "EN ROUTE {time}",
			Regrouping = "CAR {n}",
			Cooldown = "{time}",
			Active = "POINTE {time}",
			ActiveMarcel = "MARCEL {time}",
			Rest = "REPOS {time}",
			RingBell = "Sonner la cloche",
			PullLever = "Tirer le levier",
			BellSent = "Le car de Marcel est en route : arrivée dans {seconds} s !",
			LeverPulled = "Heure de pointe ! Toutes les remontées +20 % pendant {seconds} s.",
			MarcelPulled = "Marcel a tiré le levier : Heure de pointe ({seconds} s) !",
			RushOver = "Fin de l'Heure de pointe : le levier remonte.",
			NightSkiing = "Nocturne ! Les lampadaires s'allument : +20 % d'arrivées cette nuit.",
			SharedQueues = "Files : téléski {tbar} · télésiège {chair}",
			WaitShort = "{n} s",
			WaitLong = "{n} min",
			-- Refus du serveur (ActionResult « SignatureUse ») : un texte clair par raison (DEC-018).
			Refusals = table.freeze({
				NotLoaded = "Ta station se charge encore : réessaie dans un instant.",
				NotOwner = "Ce geste se fait dans ta propre station.",
				Locked = "Pas encore débloqué : achète d'abord le game changer dans l'Arbre.",
				Unavailable = "Impossible pour l'instant : la station doit être ouverte.",
				Full = "Trop de monde arrive déjà : réessaie dans un instant.",
				BellBusy = "Le car de Marcel est déjà en route.",
				LeverBusy = "L'Heure de pointe est déjà lancée.",
				BellNotReady = "La cloche se recharge : encore {time}.",
				LeverNotReady = "Le levier remonte : encore {time}.",
				Regrouping = "Le car précédent regroupe encore des skieurs : patiente un peu.",
			}),
		}),
		-- Petites cartes d'arrivée par groupes (ProgressEvent « Group », `vehicle`).
		Groups = table.freeze({
			EmileBus = "Le car de Marcel arrive : {count} skieurs !",
			WeekendBus = "Un car arrive : {count} skieurs !",
			ClubShuttle = "La navette du ski-club dépose {count} skieurs.",
			TrainShuttle = "Le bus de la gare dépose {count} skieurs.",
			EmileBusTitle = "Car de Marcel",
			WeekendBusTitle = "Car du week-end",
			ShuttleTitle = "Navette",
			-- U1 (DEC-110 n° 6, ProgressEvent « ShuttleWow ») : la grande navette, une fois par profil (texte PROVISOIRE).
			WowShuttle = "La grande navette débarque {count} skieurs d'un coup !",
			WowShuttleTitle = "Grosse arrivée",
		}),
		-- Noms et effets courts des 128 compétences (docs/design/ARBRE_COMPETENCES_XP.md §2.3 ; noms à relire par la
		-- narration). Format : identifiant de Config/EconomyProgression.Tree.Nodes -> { nom, effet }.
		Skills = table.freeze({
			-- Arbre v2, lot 1 (DEC-074, DEC-080 ; ARBRE_COMPETENCES_XP v2 §2.3) : textes recalés sur Config/EconomyProgression
			-- (effets v2). Contrôlés par tests/unit/ArbreV2Ui.spec (chiffres de la Config présents, aucun texte v1).
			ACC_01 = { "Accueil chaleureux", "Patience au guichet +10 s" },
			ACC_02 = { "Affiches au col", "+2 % d'arrivées" },
			ACC_03 = { "Navette du ski-club", "+6 % d'arrivées, livrées par groupes (navette)" },
			ACC_04 = { "Monnaie préparée", "Encaissement du guichet +3 %" },
			ACC_05 = { "Thé offert dans la file", "Patience au guichet +10 s" },
			ACC_06 = { "Le saisonnier", "Un saisonnier aide Léa : +0,3 caissier au guichet" },
			ACC_SA = { "Car du week-end", "Un car de 10 skieurs toutes les 10 min de station ouverte" },
			ACC_07 = { "Panneaux sur la route", "+2 % d'arrivées" },
			ACC_08 = { "Forfaits à la journée", "Encaissement du guichet +3 %" },
			ACC_09 = { "Office du tourisme", "+4 % d'arrivées : la navette passe plus souvent" },
			ACC_10 = { "Bornes de forfaits", "Encaissement du guichet +3 %" },
			ACC_11 = { "Accueil en plusieurs langues", "+2 % d'arrivées" },
			ACC_12 = { "Navette de la gare", "+4 % d'arrivées, livrées par groupes (bus jaune)" },
			ACC_13 = { "Deuxième file", "Encaissement du guichet +3 %" },
			ACC_14 = { "Banc chauffé", "Patience au guichet +5 s" },
			ACC_SB = {
				"Le car de Marcel",
				"La cloche du guichet fait venir 30 skieurs d'un coup (recharge 8 min) ; plus personne ne quitte la file",
			},
			REM_01 = { "Perches bien réglées", "Capacité des remontées +1 %" },
			REM_02 = { "Musique au départ", "Patience dans les files +10 s" },
			REM_03 = { "Pisteur au départ", "Capacité des remontées +3 %" },
			REM_04 = { "Graissage régulier", "Pastilles des remontées −3 %" },
			REM_05 = { "Abri de file", "Patience dans les files +10 s" },
			REM_06 = { "Moteurs révisés", "Capacité des remontées +3 %" },
			REM_SA = {
				"Files partagées",
				"Une file 2 fois plus longue envoie ses skieurs vers la remontée la moins chargée",
			},
			REM_07 = { "Câbles contrôlés", "Capacité des remontées +1 %" },
			REM_08 = { "Plans de Marcel", "Pastilles des remontées −4 %" },
			REM_09 = { "Commande électronique", "Capacité des remontées +2 %" },
			REM_10 = { "Sièges rembourrés", "Satisfaction +1" },
			REM_11 = { "Achats en gros", "Pastilles des remontées −4 %" },
			REM_12 = { "Équipe de maintenance", "Capacité +2 % et pannes réparées 2 fois plus vite" },
			REM_13 = { "Gare chauffée de Marcel", "Patience dans les files +10 s" },
			REM_14 = { "Pièces d'avance", "Pastilles des remontées −4 %" },
			REM_SB = {
				"Heure de pointe",
				"Le levier rouge : toutes les remontées +20 % pendant 60 s, puis 4 min de repos",
			},
			SER_01 = { "Chocolat bien chaud", "Part de la buvette +2 points" },
			SER_02 = { "Skis bien fartés", "Prix de la location +2 %" },
			SER_03 = { "Terrasse au soleil", "Part de la buvette +3 points" },
			SER_04 = { "Crêpes au sucre", "Prix de la buvette +2 %" },
			SER_05 = { "Casiers bien rangés", "Part des petits endroits +2 points" },
			SER_06 = { "Photo souvenir", "Part des petits endroits +3 points" },
			SER_SA = { "Plat du jour", "Part de la buvette +5 points ; l'ardoise change à chaque session" },
			SER_07 = { "Fournisseurs de la vallée", "Pastilles des services −5 %" },
			SER_08 = { "Pack casque et bâtons", "Part du pack de location +3 points" },
			SER_09 = { "Vin chaud maison", "Prix de la buvette +3 %" },
			SER_10 = { "Banc chauffant", "Part de la buvette +1 point" },
			SER_11 = { "Remises fournisseurs", "Pastilles des services −5 %" },
			SER_12 = { "Luge du soir", "Prix des petits endroits +3 %" },
			SER_13 = { "Recettes de Marcel", "Part des petits endroits +2 points" },
			SER_14 = { "Achats groupés", "Pastilles des services −5 %" },
			SER_SB = {
				"Service en terrasse",
				"Buvette et petits endroits servent 2 clients à la fois ; le serveur vend dans les files des remontées",
			},
			PIS_01 = { "Balisage soigné", "Note des pistes +1" },
			PIS_02 = { "Neige tassée", "Usure de la neige −5 %" },
			PIS_03 = { "Dameuse rodée", "Dameuse +10 % de vitesse" },
			PIS_04 = { "Pistes damées", "+2 % d'arrivées" },
			PIS_05 = { "Filets et matelas", "Note des pistes +1" },
			PIS_06 = { "Canons d'appoint", "Usure de la neige −10 %" },
			PIS_SA = { "Neige de culture", "La neige ne descend jamais sous « Damée »" },
			PIS_07 = { "Dameuse chauffée", "Dameuse +5 % de vitesse" },
			PIS_08 = { "Pistes élargies", "Note des pistes +1" },
			PIS_09 = { "Panorama noté", "+2 % d'arrivées et note des pistes +1" },
			PIS_10 = { "Neige du matin", "Usure de la neige −5 %" },
			PIS_11 = { "Dameuse à treuil", "Dameuse +5 % de vitesse" },
			PIS_12 = { "Canons sur les crêtes", "Usure de la neige −10 %" },
			PIS_13 = { "Bosses sculptées", "Note des pistes +1" },
			PIS_14 = { "Pisteur-secouriste", "Satisfaction +1" },
			PIS_SB = { "Ski de nuit", "Chaque nuit devient une nocturne : lampadaires et +20 % d'arrivées la nuit" },
			EQU_01 = { "Tablier neuf", "Vitesse des employés +2 %" },
			EQU_02 = { "Formation express", "Qualités des employés −3 %" },
			EQU_03 = { "Pause chocolat", "Vitesse +3 %" },
			EQU_04 = { "Badge du personnel", "Patience à tous les postes +5 s" },
			EQU_05 = { "Rotation des postes", "Vitesse +2 %" },
			EQU_06 = { "Uniformes de Marcel", "Satisfaction +1" },
			EQU_SA = {
				"Encaisser à deux",
				"Quand le joueur sert à côté d'un employé, l'employé va +25 % plus vite",
			},
			EQU_07 = { "Caisse rapide", "Vitesse +3 %" },
			EQU_08 = { "Recrutement au village", "Prix d'embauche −10 %" },
			EQU_09 = { "Tutorat", "Qualités −4 %" },
			EQU_10 = { "Repas du personnel", "Vitesse +2 %" },
			EQU_11 = { "Esprit d'équipe", "Patience à tous les postes +5 s" },
			EQU_12 = { "Logement du personnel", "Vitesse +3 %" },
			EQU_13 = { "Plans de formation", "Qualités −4 %" },
			EQU_14 = { "Maîtres du métier", "Vitesse +3 %" },
			EQU_SB = {
				"Polyvalence",
				"Un employé sans client depuis 10 s va aider le poste le plus chargé de sa zone",
			},
			EVE_01 = { "Fanions de fête", "Fête +15 s" },
			EVE_02 = { "Chaussures légères", "Boost Vitesse +30 s" },
			EVE_03 = { "Clochettes", "Fête +15 s" },
			EVE_04 = { "Annonce au micro", "Au début de chaque Fête, une navette de 4 skieurs arrive" },
			EVE_05 = { "Lampions", "Boost Vitesse +30 s" },
			EVE_06 = { "Musique d'ambiance", "Pendant une Fête, satisfaction +2" },
			EVE_SA = { "Fête du samedi", "+1 Fête gratuite par jour réel ; plafond quotidien de Fête +5 min" },
			EVE_07 = { "Feux de Bengale", "Fête +15 s" },
			EVE_08 = { "Carnet des fêtes", "Un objectif sur trois donne en plus un boost Vitesse" },
			EVE_09 = { "Grand bal", "Fête +15 s" },
			EVE_10 = { "Calendrier des fêtes", "Stock de boosts +2" },
			EVE_11 = { "Moniteurs déguisés", "Pendant une Fête, patience au guichet +10 s" },
			EVE_12 = { "Feu de camp", "Boost Vitesse +60 s" },
			EVE_13 = { "Retraite aux flambeaux", "Une descente aux flambeaux pendant chaque Fête" },
			EVE_14 = { "Festival d'hiver", "Chaque nouvelle étoile donne une Fête gratuite" },
			EVE_SB = { "Grande Fête", "Une fois par jour réel, une Fête devient « Grande Fête »" },
			REP_01 = { "Livre d'or", "Réputation +4 % plus vite" },
			REP_02 = { "Sourire de Marcel", "Satisfaction +1" },
			REP_03 = { "Bulles claires", "Les bulles des skieurs montrent le problème principal 2 fois plus souvent" },
			REP_04 = { "Toilettes propres", "Satisfaction +1" },
			REP_05 = { "Avis des habitués", "Réputation +4 %" },
			REP_06 = { "Plan des pistes", "Satisfaction +1" },
			REP_SA = { "Carnet du Guide", "Les 3 critères du Guide s'affichent 10 min avant son passage" },
			REP_07 = { "Panneau des records", "Réputation +4 %" },
			REP_08 = { "Photographe", "+2 % d'arrivées" },
			REP_09 = { "Accueil des familles", "Satisfaction +1" },
			REP_10 = { "Réponses aux avis", "Réputation +4 %" },
			REP_11 = { "Station photogénique", "Beauté +5 %" },
			REP_12 = { "Label « Station familiale »", "+2 % d'arrivées" },
			REP_13 = { "Vitrine de Marcel", "Beauté +5 %" },
			REP_14 = { "Critiques élogieuses", "Réputation +4 %" },
			REP_SB = { "Ambassadeurs", "Chaque nouvelle étoile amène +10 % d'arrivées pendant 10 min" },
			VIL_01 = { "Chambres chez l'habitant", "Arrivées du village +3 %" },
			VIL_02 = { "Boulangerie", "Part des boutiques du village +2 points" },
			VIL_03 = { "Sentier éclairé", "Marche village → pistes −5 %" },
			VIL_04 = { "Gîte de la vallée", "Arrivées du village +3 %" },
			VIL_05 = { "Marché d'hiver", "Part des boutiques +2 points" },
			VIL_06 = { "Patinoire en bois", "Satisfaction au village +1" },
			VIL_SA = { "Petit train de montagne", "Le train arrive toutes les 6 min avec un groupe" },
			VIL_07 = { "Hôtel des cimes", "Arrivées du village +4 %" },
			VIL_08 = { "Navette village-pistes", "Marche −5 %" },
			VIL_09 = { "Restaurants du village", "Part des boutiques +3 points" },
			VIL_10 = { "Fontaine gelée", "Beauté du village +5 %" },
			VIL_11 = { "Gare restaurée", "Arrivées du village +4 %" },
			VIL_12 = { "Boutiques de souvenirs", "Part des boutiques +3 points" },
			VIL_13 = { "Rues illuminées", "Pendant une Fête, satisfaction au village +2" },
			VIL_14 = { "Grand hôtel", "Arrivées du village +5 %" },
			VIL_SB = { "Station-village", "Les clients logés au village reviennent le lendemain" },
		}),
	}),
	-- Refus du serveur (Station.ActionError) propres à la refonte ; les autres viennent de Strings.Errors.
	Errors = table.freeze({
		Phase = "Plus disponible ici : passe par le menu de construction.",
		Owned = "Déjà fait !",
		NotReady = "Pas encore prêt.",
		NoStock = "Aucun boost en réserve.",
		Points = "Pas assez de ❄.",
		-- Retour du test PS5 : « pour aujourd'hui » était faux (pastille, qualité, niveau : plafond définitif). Les refus
		-- quotidiens ont leur propre texte (Daily.BoostCap, Daily.GiftCap).
		Cap = "Déjà au maximum.",
		Locked = "Pas encore débloqué.",
		TooFar = "Approche-toi.",
		Funds = "Pas assez d'argent.",
	}),
})

-- Construction encadrée (B6, CONSTRUCTION_ENCADREE §6.2 point 6 ; 30 caractères au plus). UI/SpotPads.
Strings.Spots = table.freeze({
	BuildHere = "Construire ici",
	NewSpots = "Nouveaux emplacements débloqués !",
	Move = "Déplacer (gratuit)",
	MoveTitle = "Déplacer vers…",
	Here = "Ici",
	Spot = "Emplacement {n}",
	Free = "gratuit",
	Tidied = "Marcel a rangé {count} décorations (remboursées)",
	Built = "Construit !",
	Moved = "Déplacé !",
})

-- Planche de contrôle des icônes (UI/IconSheet, débogage Studio et place de test seulement, jamais en production).
Strings.IconSheet = table.freeze({
	Title = "Icônes : {count} pictogrammes (capture pour la PS5)",
	Close = "L3 + R3 ou attribut MET_DebugIcons = false pour fermer",
	Drawn = "(dessiné)",
	Image = "(image)",
})

-- DEC-064 : « Encore 18 pastilles pour le niveau 3 » (singulier pour 1) ; bouton du niveau suivant grisé (UpgradePanel).
function Strings.LevelNeed(left: number, level: number): string
	local U = Strings.Refonte.Upgrades
	local n = math.max(1, math.floor(left))
	if n == 1 then
		return Strings.Fill(U.LevelNeedOne, { level = level })
	end
	return Strings.Fill(U.LevelNeed, { left = n, level = level })
end

-- Texte d'erreur d'une action de la refonte : Strings.Refonte.Errors, puis Strings.Errors, puis un repli.
function Strings.RefonteError(code: string?): string
	local key = code or "Invalid"
	local own = (Strings.Refonte.Errors :: any)[key]
	if typeof(own) == "string" then
		return own
	end
	local common = (Strings.Errors :: any)[key]
	return if typeof(common) == "string" then common else Strings.Errors.Invalid
end

-- « Jouer seul » et retour public (lot V1-5, SoloService ; UI/SoloUi, ligne de l'onglet « Partie » des Paramètres).
Strings.Solo = table.freeze({
	ConfirmSolo = "Tu vas jouer seul, sur ta propre copie du jeu. Appuie encore pour confirmer.",
	ConfirmPublic = "Tu vas rejoindre un serveur public avec d'autres joueurs. Appuie encore pour confirmer.",
	Starting = "Départ dans quelques secondes… ta station est sauvegardée.",
	Waiting = "Demande envoyée…",
	Reasons = table.freeze({
		Studio = "Pas disponible dans Studio.",
		Unpublished = "Pas disponible : le jeu n'est pas encore publié.",
		NotLoaded = "Ta station se charge encore : réessaie dans un instant.",
		AlreadySolo = "Tu joues déjà seul.",
		AlreadyPublic = "Tu es déjà sur un serveur public.",
		Busy = "Un départ est déjà en cours.",
		Cooldown = "Patiente une minute avant de changer de serveur.",
		ReserveFailed = "Impossible de préparer ta partie : tu restes ici, réessaie plus tard.",
		SaveFailed = "Ta station n'a pas pu être sauvegardée : tu restes ici pour ne rien perdre.",
		TeleportFailed = "Le départ a échoué : tu restes ici, réessaie plus tard.",
		Unknown = "Départ impossible pour le moment.",
	}),
})

-- Grand chalet du sommet (GRAND_CHALET v1.1, DEC-059, DEC-060 ; relu par l'ui-ux le 2026-12-07, docs/ui/GRAND_CHALET_UI.md).
-- Écrans : UI/SummitUi (invites, ligne d'objectif, longue-vue, trajets), UI/SummitView (onglet « Chalet » de Ma
-- station), UI/StoryJournal (ligne du journal), UI/PadGuide (nom court des plaques).
-- Bloc -> avantage : copie de Config/EconomySummit.Blocks[].perk (Strings ne requiert aucun module ; test Summit.spec).
local SUMMIT_PERKS: { [string]: string } =
	table.freeze({ Ground = "Spawn", Terrace = "Spyglass", Lounge = "Party", Glass = "Complete", Suite = "Vip" })
Strings.Summit = deepFreeze({
	-- Après la cinématique de découverte (SummitController, 4 s), puis une ligne dans le journal.
	Discovered = "Le replat de Marcel : ton grand chalet peut naître ici.",
	Format = "{name} · {perk}",
	Title = "Grand chalet",
	Tab = "Chalet", -- onglet de Ma station (visible seulement après la découverte : secret, D9)
	-- Noms complets (menu, ligne d'objectif, journal).
	Blocks = {
		Found = "Fondations en pierre",
		Frame = "Plancher et charpente",
		Ground = "Rez-de-chaussée et entrée",
		Terrace = "Terrasse et belvédère",
		Floors = "Étages et balcons",
		Roof = "Toit enneigé",
		Spa = "Bain nordique",
		Chimneys = "Deux cheminées de pierre",
		Lounge = "Salon",
		Glass = "Grande baie vitrée",
		Suite = "Mezzanine et suite VIP",
	},
	-- Noms des plaques (panneau flottant de 150 px : 18 caractères au plus ; l'avantage tient dans le nom).
	Plates = {
		Found = "Fondations",
		Frame = "Charpente",
		Ground = "Rez · apparition",
		Terrace = "Terrasse · longue-vue",
		Floors = "Étages et balcons",
		Roof = "Toit enneigé",
		Spa = "Bain nordique",
		Chimneys = "Deux cheminées",
		Lounge = "Salon · soirées",
		Glass = "Baie · chalet fini",
		Suite = "Suite VIP",
	},
	Perks = {
		Spawn = "apparition au sommet",
		Spyglass = "longue-vue",
		Party = "soirée au coin du feu",
		Complete = "chalet achevé",
		Vip = "suite VIP louée",
	},
	-- Ce que l'avantage fait (onglet Chalet, une ligne).
	PerkHelp = {
		Spawn = "Tu peux apparaître au sommet",
		Spyglass = "Regarde toute ta station de là-haut",
		Party = "+3 réputation, une fois par jour",
		Complete = "Absence comptée jusqu'à 2 h 30",
		Vip = "Un hôte VIP paie toutes les 40 min",
	},
	-- Message juste après l'achat du bloc qui débloque l'avantage (le bloc « Complete » a sa cinématique, puis Done).
	Unlocked = {
		Spawn = "Le chalet se visite ! Tu peux apparaître au sommet.",
		Spyglass = "Longue-vue prête, au bout de la terrasse !",
		Party = "Salon prêt : lance une soirée au coin du feu !",
		Vip = "Suite VIP prête : un hôte viendra toutes les 40 min.",
	},
	Step = "Grand chalet {count} / {total}",
	BlockBuilt = "{name} : {count} / {total} !",
	Done = "Ton grand chalet est achevé !",
	Travel = { Up = "Y aller", Down = "Redescendre" },
	-- Onglet « Chalet » de Ma station (UI/SummitView).
	Next = "Prochaines étapes",
	Spine = "Gros œuvre",
	Annex = "Aménagement",
	Missing = "encore {amount}",
	Ready = "Prête : va sur la plaque !",
	BuyOnSite = "On achète sur place, en marchant sur la plaque.",
	Perked = "Avantages",
	NoPerk = "Le rez-de-chaussée donne le 1er avantage.",
	Site = "Emplacement {site}",
	Move = "Déplacer le chalet · gratuit",
	Moved = "Chalet déplacé !",
	Here = "Tu es au sommet",
	-- Ligne d'objectif en haut de l'écran (au sommet seulement) et journal.
	Goal = "{name} · {have} / {price}",
	GoalReady = "{name} · à toi de jouer !",
	Affordable = "Grand chalet : {name} à ta portée !",
	Journal = "Grand chalet : {count} / {total}",
	JournalNext = "Prochaine étape : {name} · {price}",
	JournalHelp = "« Y aller » : Ma station, onglet Chalet.",
	-- Invites (Carré / E) près du poteau, de la longue-vue et du feu du salon.
	Prompt = {
		Down = "Redescendre",
		Spyglass = "Longue-vue",
		Party = "Lancer la soirée",
		PartyDone = "Demain",
		PartyOn = "En cours",
	},
	SpyglassExit = "Quitter",
	SpyglassHint = "{key} : quitter la longue-vue",
	SpyglassKey = { Gamepad = "Rond", KeyboardMouse = "Espace", Touch = "Quitter" },
	PartyStarted = "Soirée au coin du feu ! +3 réputation",
	Vip = "Un hôte VIP loue ta suite : +{amount}",
	VipLast = "Dernier hôte VIP : il y a {time}",
	VipSoon = "Le premier hôte VIP arrive bientôt",
	-- Refus lisibles (ActionResult.error) ; repli : Strings.RefonteError.
	Errors = {
		Travel = {
			Busy = "Un instant : réessaie dans quelques secondes.",
			NotOwner = "Le chalet se rejoint depuis ta propre vallée.",
			Locked = "Trouve d'abord le replat de Marcel.",
		},
		Party = {
			Locked = "Construis d'abord le salon.",
			TooFar = "Entre dans le salon, près du feu.",
			Owned = "Soirée déjà faite aujourd'hui : reviens demain !",
			NotOwner = "Seul le propriétaire du chalet lance la soirée.",
		},
		Move = {
			Locked = "Construis d'abord les fondations.",
			Busy = "Un instant : réessaie dans quelques secondes.",
			Invalid = "Le chalet est déjà à cet emplacement.",
			NotOwner = "Seulement dans ta propre vallée.",
		},
	},
	BlockPerks = SUMMIT_PERKS,
})

-- Refus d'une action du sommet (`kind` : "Travel", "Party", "Move") : texte propre, sinon Strings.RefonteError.
function Strings.SummitError(kind: string, code: string?): string
	local own = ((Strings.Summit.Errors :: any)[kind] or {})[code or ""]
	if typeof(own) == "string" then
		return own
	end
	return Strings.RefonteError(code)
end

-- Village de montagne (docs/design/VILLAGE.md v1.1 §3.1, §3.2 règles 1 et 9, §5.4 ; DEC-050 : enseignes en noms
-- communs, aucune marque ; docs/ui/VILLAGE_UI.md). Écrans : UI/PadGuide (nom et effet des plaques), UI/VillageView
-- (onglet « Village » de Ma station), UI/VillageUi (messages, « Montrer », « Déplacer »), UI/StoryJournal (ligne du
-- journal). Effets chiffrés : UI/VillageText (lit Config/EconomyVillage ; Strings ne requiert aucun module).
-- `Order` : COPIE de l'ordre de Config/EconomyVillage.Plates (index n = plaque « Village_<n>_<A|B> ») ; à garder
-- identique (test proposé au Lead dans Village.spec).
-- Onglet « Guide » de Ma station (UI/GuideView, repère posé par UI/PadGuide.Pin).
Strings.Guide = deepFreeze({
	Tab = "Guide",
	Title = "Où aller ?",
	Help = "Choisis une amélioration : des pas lumineux t'y mènent. Un seul repère à la fois.",
	Empty = "Rien à montrer pour l'instant. Avance dans la station : les plaques apparaissent ici.",
	Go = "Y aller",
	Active = "Repère actif",
	Remove = "Retirer le repère",
	Marker = "Repère : {name}",
	None = "Aucun repère",
	Placed = "Repère posé : {name}. Suis les pas.",
	Removed = "Repère retiré.",
	Arrived = "Tu y es !",
	Unavailable = "Cette plaque n'est pas visible d'ici.",
	Distance = "{meters} m",
	Ready = "Prête",
	Missing = "encore {amount}",
	Locked = "Pas encore",
	Free = "Gratuit",
})

Strings.Village = deepFreeze({
	Order = {
		"Gate",
		"Station1",
		"Shop1",
		"Lodge1",
		"Cafe",
		"Rescue",
		"Fountain",
		"Station2",
		"Rink1",
		"Lodge2",
		"Shop2",
		"XmasTree",
		"Resto1",
		"Station3",
		"Lodge3",
		"Inn1",
		"Bandstand",
		"Resto2",
		"Shop3",
		"Inn2",
		"Rink2",
		"StreetLights",
		"Igloo1",
		"Igloo2",
		"Inn3",
	},
	-- Nom court sur la plaque (≤ 18 caractères, lisible à 3 m ; « Gare : quai » : la plaque est au pied de la gare du
	-- village). Ailleurs, « gare du village » (CINEMATIQUES_VILLAGE C6 : « la gare » = la gare d'Émile dans l'histoire).
	Short = {
		Gate = "Porte du village",
		Station1 = "Gare : quai",
		Shop1 = "Boutique souvenirs",
		Lodge1 = "Chalet d'hôtes 1",
		Cafe = "Café du village",
		Rescue = "Poste de secours",
		Fountain = "Fontaine gelée",
		Station2 = "Gare : bâtiment",
		Rink1 = "Patinoire : glace",
		Lodge2 = "Chalet d'hôtes 2",
		Shop2 = "Boutique de sport",
		XmasTree = "Grand sapin",
		Resto1 = "Restaurant : salle",
		Station3 = "Gare : horloge",
		Lodge3 = "Chalet d'hôtes 3",
		Inn1 = "Auberge : rez",
		Bandstand = "Kiosque à musique",
		Resto2 = "Resto : terrasse",
		Shop3 = "Boutique fromages",
		Inn2 = "Auberge : étage",
		Rink2 = "Patinoire : chalet",
		StreetLights = "Lampadaires",
		Igloo1 = "Igloos",
		Igloo2 = "Bar de glace",
		Inn3 = "Auberge : toit",
	},
	-- Nom complet (onglet Village, journal, message après l'achat).
	Full = {
		Gate = "Porte du village",
		Station1 = "Gare du village : quai et abri",
		Shop1 = "Boutique de souvenirs",
		Lodge1 = "Chalet d'hôtes 1",
		Cafe = "Café du village",
		Rescue = "Poste de secours",
		Fountain = "Fontaine gelée",
		Station2 = "Gare du village : bâtiment",
		Rink1 = "Patinoire : glace et bordures",
		Lodge2 = "Chalet d'hôtes 2",
		Shop2 = "Boutique de sport",
		XmasTree = "Grand sapin illuminé",
		Resto1 = "Restaurant : salle et cuisine",
		Station3 = "Gare du village : horloge",
		Lodge3 = "Chalet d'hôtes 3",
		Inn1 = "Auberge : rez et chambres",
		Bandstand = "Kiosque à musique",
		Resto2 = "Restaurant : terrasse",
		Shop3 = "Boutique fromages et douceurs",
		Inn2 = "Auberge : étage et balcons",
		Rink2 = "Patinoire : chalet des patins",
		StreetLights = "Éclairage de la Grand-Rue",
		Igloo1 = "Village d'igloos",
		Igloo2 = "Bar de glace",
		Inn3 = "Auberge : toit et enseigne",
	},
	-- Grands bâtiments à 2 emplacements (Config/EconomyVillage.TwoSiteBuildings), bouton « Déplacer ».
	Buildings = {
		Station = "Gare du village",
		Rink = "Patinoire",
		Resto = "Restaurant",
		Inn = "Auberge",
		Igloo = "Igloos",
	},
	-- Effets en clair : court (plaque) et long (onglet Village). {price} déjà mis en forme (Format.Money).
	Effect = {
		Arrivals = "+{pct} % clients",
		ArrivalsLong = "+{pct} % de clients à la station",
		Shop = "Vend à {price}",
		ShopLong = "Vend à {price} à {share} % des clients",
		Beauty = "+{points} beauté",
		BeautyLong = "+{points} beauté au village",
		-- Plaques à deux effets (v0.2 §2.6 : Station3, Resto2, Inn2, Rink2, Inn3) : la beauté s'ajoute à l'effet. Court
		-- (ligne d'état de 150 px, ≤ 20 caractères) : forme serrée ; long : effet complet puis « · +5 beauté au village ».
		ShopBeauty = "{price} · +{points} beauté",
		ArrivalsBeauty = "+{pct} % · +{points} beauté",
		AlsoBeautyLong = " · +{points} beauté au village",
		Happy = " · clients plus contents",
		-- Poste de secours (§5.4) : l'effet RÉEL du moment (+10 s au plus, jamais au-delà de 80 s au total).
		Rescue = "+{seconds} s de patience",
		RescueLong = "+{seconds} s de patience au guichet ({cap} s au plus)",
		RescueMax = "Déjà au maximum",
		RescueMaxLong = "Rien de plus : ton guichet patiente déjà {seconds} s",
		RescueEndless = "Patience sans limite",
		RescueEndlessLong = "Rien pour l'instant : tes clients attendent sans limite",
	},
	-- Onglet « Village » de Ma station (UI/VillageView) : le menu ne vend rien, on achète sur place.
	Tab = "Village",
	Title = "Village {count} / {total}",
	Summary = "Ton village : +{pct} % de clients · {shops} commerces",
	SummaryNone = "Chaque achat réveille un peu plus le village.",
	Step = "Étape {step} / {steps}",
	Single = "Bâtiment",
	TwoSites = "Côté de la rue au choix",
	Missing = "encore {amount}",
	Ready = "Prête : va sur la plaque !",
	BuyOnSite = "On achète sur place, en marchant sur la plaque.",
	Done = "Ton village est complet : il renaît !",
	Show = "Montrer",
	Showing = "Suis les empreintes : {name}",
	NotHere = "Va dans ta vallée pour voir les plaques du village.",
	MoveTitle = "Déplacer un grand bâtiment (gratuit) :",
	-- Bouton : le côté où ira le bâtiment (A = à gauche de la rue, B = à droite, en descendant de la station).
	MoveTo = { "{name} : à gauche", "{name} : à droite" },
	Moved = "{name} : changement de côté fait !",
	-- Messages d'une ligne (UI/VillageUi).
	Opened = "{count} clients ! Le village se réveille : descends le voir !",
	Built = "{name} : c'est fait ! Village {count} / {total}",
	BuiltEffect = "{name} : c'est fait ! Village {count} / {total} · {effect}",
	Reborn = "Village {total} / {total} : tous ses habitants sont revenus !",
	-- Bulles facultatives de Léa au-dessus d'elle, au prochain moment calme (≥ 20 s après la cinématique ;
	-- CINEMATIQUES_VILLAGE §1.3, §2.3). Anglais : Strings.VillageEnglish.
	LeaOpen = "Mille clients ! Au village, tout le monde en parle !",
	LeaComplete = "Mamie Jo dit que la Grand-Rue n'a jamais été aussi belle !",
	-- Enseignes posées sur les bâtiments (SurfaceGui, Controllers/VillageLifeController) : noms communs, aucune marque
	-- (DEC-050). Clé = identifiant de la plaque qui pose l'enseigne (Config/EconomyVillage).
	Signs = {
		Station2 = "Gare",
		Shop1 = "Boutique",
		Shop2 = "Boutique",
		Shop3 = "Boutique",
		Cafe = "Café",
		Rescue = "Secours",
		Resto1 = "Restaurant",
		Rink1 = "Patinoire",
		Inn3 = "Auberge",
		-- École de ski V1 (lot V1-2 : Plate_School3 = enseigne, Plate_SchoolGround = terrain des débutants, Station/V1).
		School3 = "École de ski",
		SchoolGround = "Débutants",
		-- Lots V1-3 et V1-4 : bar d'altitude (AltBar2 = enseigne) et hôtel (Hotel3 = enseigne).
		AltBar2 = "Bar d'altitude",
		Hotel3 = "Hôtel",
	},
	-- Lotissements (DEC-068, docs/design/VILLAGE_V2_ETOILES.md §3) : une plaque « Village_Lot<n> » à la fois, après les
	-- 25 plaques du village. `Name` : COPIE de Config/EconomyVillage.Lots[n].name (UI/VillageText prévient si elles
	-- divergent) ; `Short` : nom sur la plaque (≤ 18 caractères) ; `Blurb` : une phrase pour l'onglet Village.
	Lots = {
		Lot1 = {
			Name = "Les Mélèzes",
			Short = "Les Mélèzes",
			Blurb = "6 chalets de bois clair sous les mélèzes.",
		},
		Lot2 = {
			Name = "Les Chamois",
			Short = "Les Chamois",
			Blurb = "6 maisons accrochées au flanc de la montagne.",
		},
		Lot3 = {
			Name = "Les Gentianes",
			Short = "Les Gentianes",
			Blurb = "6 maisons fleuries dès que la neige recule.",
		},
		Lot4 = {
			Name = "Le Torrent",
			Short = "Le Torrent",
			Blurb = "6 maisons au bord de l'eau vive.",
		},
		Lot5 = {
			Name = "Le Plateau",
			Short = "Le Plateau",
			Blurb = "6 maisons avec vue sur toute la vallée.",
		},
		Lot6 = {
			Name = "La Combe",
			Short = "La Combe",
			Blurb = "6 maisons blotties au creux de la combe.",
		},
	},
	-- {pct} : « 0,5 » ou « 1 » (UI/VillageText.Percent).
	LotEffect = "+{pct} % de clients",
	LotStep = "Lotissement {n} / {total}",
	LotsCount = "Lotissements : {n} / {total}",
	LotsSummary = "Lotissements : {n} / {total} · +{pct} % de clients",
	LotBuilt = "{name} : 6 maisons de plus ! Lotissements {count} / {total} · {effect}",
	LotsDone = "Les {total} lotissements sont construits : la vallée déborde de vie !",
	LotsAllDone = "Tous tes lotissements sont construits.",
	JournalLotNext = "Prochain lotissement : {name} · {price}",
	-- Journal.
	Journal = "Village : {count} / {total}",
	JournalNext = "Prochain achat : {name} · {price}",
	JournalHelp = "« Montrer » : Ma station, onglet Village.",
	-- Barre des 25 cases (puis 6 lotissements) parcourable dans l'onglet Village (UI/VillageView) : carte de détail.
	Detail = {
		Plate = "Plaque {n} / {total}",
		Owned = "✔ Achetée",
		Locked = "Pas encore ouverte",
		AfterStep = "S'ouvre après « {name} ».",
		Queue = "S'ouvre dès qu'un des achats en cours est fait.",
		LotAfterVillage = "S'ouvre quand les {total} plaques du village sont achetées.",
		LotAfterLot = "S'ouvre après le lotissement « {name} ».",
		NotOpen = "Cet achat n'est pas encore ouvert.",
		BrowseGamepad = "Croix directionnelle ← → : parcourir · Croix : montrer la plaque · Rond : fermer",
		BrowseKeyboard = "Clique sur une case ou flèches ← → pour parcourir · reclique pour revenir",
		BrowseTouch = "Touche une case pour la voir · retouche-la pour revenir",
	},
	-- Refus de VillageMove (ActionResult.error) ; repli : Strings.RefonteError.
	Errors = {
		Busy = "Un instant : réessaie dans quelques secondes.",
		NotOwner = "Seulement dans ta propre vallée.",
		Locked = "Construis d'abord ce bâtiment.",
		Invalid = "Ce bâtiment est déjà de ce côté.",
	},
})

-- DEC-087 : niveaux 2 et 3 des commerces du village (docs/design/VILLAGE_NIVEAUX.md §1-§2, §4 ; Types/VillageLevels).
-- Plaques « Village_N<n> » : n = rang dans Config/EconomyVillage.Levels (`Order` en est la COPIE : UI/VillageLevelText
-- prévient si elles divergent). Textes assemblés par UI/VillageLevelText (règles pures, BeautyTierUi.spec).
Strings.VillageLevels = deepFreeze({
	Order = {
		"CafeL2",
		"Shop1L2",
		"Shop2L2",
		"Shop3L2",
		"RestoL2",
		"CafeL3a",
		"CafeL3b",
		"Shop1L3",
		"Shop2L3",
		"Shop3L3",
		"RestoL3a",
		"RestoL3b",
	},
	-- Nom court sur la plaque (≤ 18 caractères, lisible à 3 m) : « commerce : ajout ».
	Short = {
		CafeL2 = "Café : terrasse",
		Shop1L2 = "Souvenirs : auvent",
		Shop2L2 = "Sport : auvent",
		Shop3L2 = "Fromages : auvent",
		RestoL2 = "Resto : étage",
		CafeL3a = "Café : véranda",
		CafeL3b = "Café : salon",
		Shop1L3 = "Souvenirs : étage",
		Shop2L3 = "Sport : fartage",
		Shop3L3 = "Fromages : cave",
		RestoL3a = "Resto : panorama",
		RestoL3b = "Resto : cheminée",
	},
	-- Nom complet (messages, onglet Village).
	Full = {
		CafeL2 = "Café du village : terrasse chauffée",
		Shop1L2 = "Boutique de souvenirs : vitrine et auvent",
		Shop2L2 = "Boutique de sport : vitrine et auvent",
		Shop3L2 = "Boutique de fromages : vitrine et auvent",
		RestoL2 = "Restaurant : salle à l'étage",
		CafeL3a = "Café du village : véranda vitrée",
		CafeL3b = "Café du village : salon de thé et poêle",
		Shop1L3 = "Boutique de souvenirs : étage et enseigne lumineuse",
		Shop2L3 = "Boutique de sport : étage et atelier de fartage",
		Shop3L3 = "Boutique de fromages : étage et cave d'affinage",
		RestoL3a = "Restaurant : terrasse panoramique",
		RestoL3b = "Restaurant : cheminée et table du chef",
	},
	-- Effet en clair (part × prix À LA FIN du niveau, qui remplace celui d'avant). Court : ligne d'état de la plaque.
	Effect = "{share} sur 100 · {price}",
	EffectHalf = "Étape 1/2 · moitié du gain",
	EffectLong = "{share} clients sur 100 achètent à {price}",
	EffectHalfLong = "étape 1 / 2, la moitié du gain tout de suite, puis {share} clients sur 100 à {price}",
	-- Messages d'une ligne après l'achat (ProgressEvent « VillageLevel »), titre de la carte : « Niveaux 3 / 12 ».
	BuiltTitle = "Niveaux {count} / {total}",
	Built = "{name} : niveau {level} ! {effect} · +{beauty} beauté au village",
	BuiltStep = "{name} · {effect} · +{beauty} beauté au village", -- QA m11 : la 1re étape donne aussi sa beauté
	BuiltStepPlain = "{name} · {effect}", -- étape sans beauté (repli)
	AllDone = "Les {shops} commerces sont au niveau 3 : le village brille !",
	-- 2e ligne du résumé de l'onglet Village (Ma station).
	Summary = "Commerces : niveaux {count} / {total}",
	SummaryReady = "Commerces : niveaux {count} / {total} · prête : {name} ({price})",
	SummaryNext = "Commerces : niveaux {count} / {total} · prochain niveau : {clients} clients",
	SummaryDone = "Commerces : niveaux {total} / {total}, tous au niveau 3",
	-- Refus « Locked » d'une plaque de niveau (repli : Strings.V1Locked selon la condition « Clients<N> »).
	NeedClients = "Pas encore : accueille {count} clients pour ouvrir ce niveau.",
})

-- Village en anglais (doublage ou traduction future, comme Strings.CinematicEnglish).
Strings.VillageEnglish = deepFreeze({
	Opened = "{count} guests! The village is waking up: go down and see!",
	Reborn = "Village {total} / {total}: everyone has come home!",
	LeaOpen = "A thousand guests! The whole village is talking about it!",
	LeaComplete = "Grandma Jo says Main Street has never looked this good!",
})

-- Refus d'une action du village (VillageMove) : texte propre, sinon Strings.RefonteError.
function Strings.VillageError(code: string?): string
	local own = (Strings.Village.Errors :: any)[code or ""]
	if typeof(own) == "string" then
		return own
	end
	return Strings.RefonteError(code)
end

-- Identifiant de Config d'une plaque du village « Village_<n>_<A|B> » (nil sinon).
function Strings.VillagePlateId(padId: string): string?
	local digits = string.match(padId, "^Village_(%d%d?)_[AB]$")
	local index = if digits then tonumber(digits) else nil
	local id = if index then (Strings.Village.Order :: any)[index] else nil
	return if typeof(id) == "string" then id else nil
end

-- Lotissement d'une plaque « Village_Lot<n> » : (n, "Lot<n>") ; nil sinon (DEC-068, VillageRules.ParseLotPadId).
function Strings.VillageLotId(padId: string): (number?, string?)
	local digits = string.match(padId, "^Village_Lot([1-9])$")
	local n = if digits then tonumber(digits) else nil
	if n == nil or (Strings.Village.Lots :: any)[`Lot{n}`] == nil then
		return nil, nil
	end
	return n, `Lot{n}`
end

-- Nom d'un lotissement (`full` : nom complet ; repli : l'identifiant).
function Strings.VillageLotName(id: string, full: boolean?): string
	local entry = (Strings.Village.Lots :: any)[id]
	local value = if typeof(entry) == "table" then (if full then entry.Name else entry.Short) else nil
	return if typeof(value) == "string" then value else id
end

-- Nom d'une plaque du village par identifiant de Config (`full` : nom complet ; repli : l'identifiant).
function Strings.VillageName(id: string, full: boolean?): string
	local names = if full then Strings.Village.Full else Strings.Village.Short
	local value = (names :: any)[id]
	return if typeof(value) == "string" then value else id
end

-- Contenu V1, lot V1-2 (docs/design/CONTENU_V1.md §3.1 et §3.2, DEC-066 ; Types/V1) : école de ski en 3 plaques
-- « V1_School1..3_<A|B> », objectifs « ThirdSlope » et « OpenSkiSchool ». Écrans : UI/PadGuide (nom, effet, refus),
-- UI/V1Ui (messages d'une ligne), UI/StoryJournal (carte « Objectifs de la station »), UI/VillageText (noms, icônes).
-- Les valeurs chiffrées (élèves par minute, prix du cours) viennent de Config/EconomyAlpha.V1 (UI/VillageText).
Strings.V1 = deepFreeze({
	-- Nom court sur la plaque (≤ 18 caractères, lisible à 3 m) et nom complet (messages, journal). Clé = V1PlateId.
	Short = {
		School1 = "École : terrain",
		School2 = "École : chalet",
		School3 = "École : moniteurs",
		AltBar1 = "Bar : terrasse",
		AltBar2 = "Bar d'altitude",
		Treehouse1 = "Cabane : échelle",
		Treehouse2 = "Cabane : toit",
		Hotel1 = "Hôtel : rez",
		Hotel2 = "Hôtel : étages",
		Hotel3 = "Hôtel : toit",
		-- Lot V1-6 : agrandissements (CONTENU_V1 §3.6), ≤ 18 caractères.
		SchoolL2_1 = "École : 2e tapis",
		SchoolL2_2 = "École : moniteurs",
		HotelL2_1 = "Hôtel : suites",
		HotelL2_2 = "Hôtel : spa",
	},
	Full = {
		School1 = "École de ski : terrain et tapis",
		School2 = "École de ski : chalet",
		School3 = "École de ski : enseigne et cours",
		AltBar1 = "Bar d'altitude : terrasse et comptoir",
		AltBar2 = "Bar d'altitude : chalet et poêle",
		Treehouse1 = "Cabane dans les arbres : plateforme et échelle",
		Treehouse2 = "Cabane dans les arbres : cabane et lanterne",
		Hotel1 = "Hôtel : fondations et rez-de-chaussée",
		Hotel2 = "Hôtel : étages et balcons",
		Hotel3 = "Hôtel : toit, enseigne et 1re nuit",
		SchoolL2_1 = "École de ski : 2e tapis et jardin des neiges",
		SchoolL2_2 = "École de ski : club des moniteurs",
		HotelL2_1 = "Hôtel : aile des suites",
		HotelL2_2 = "Hôtel : spa et salon panoramique",
	},
	-- Nom du bâtiment (clé = V1Building).
	Buildings = {
		School = "École de ski",
		AltBar = "Bar d'altitude",
		Treehouse = "Cabane dans les arbres",
		Hotel = "Hôtel",
		SchoolL2 = "École de ski, 2e niveau",
		HotelL2 = "Hôtel, 2e niveau",
	},
	-- Effet en clair d'une plaque d'école : court (plaque au sol), long (journal).
	Effect = {
		Students = "{n} élèves/min",
		StudentsLesson = "{n} élèves/min + cours",
		StudentsLong = "Jusqu'à {n} élèves par minute au tapis des débutants : moins de file au téléski",
		LessonLong = " · cours à {price} par élève",
		-- Bar d'altitude et hôtel (dernière étape) : valeurs lues dans Config/EconomyAlpha.V1.
		AltBar = "{pct} % des skieurs du télésiège achètent à {price}",
		AltBarLong = "{pct} % des skieurs du télésiège achètent un vin chaud ou une soupe à {price}",
		Hotel = "{rooms} chambres · +{amount} par aube",
		HotelLong = "{rooms} chambres · +{amount} par aube (3 flocons du Guide et plus) · +{pct} % de clients",
		-- Lot V1-6 : école niv. 2 (cours à prix fort dès l'étape 1) et hôtel niv. 2 (dernière étape, suites en plus).
		StudentsLessonPrice = "{n} élèves/min · cours {price}",
		HotelL2 = "{rooms} suites · +{amount} par aube",
		HotelL2Long = "{rooms} suites en plus · +{amount} par aube (3 flocons du Guide et plus) · +{pct} % de clients",
	},
	-- Messages d'une ligne après un achat (UI/V1Ui), même forme que Strings.Village.Built.
	Built = "{name} : c'est fait ! {building} {count} / {total}",
	BuiltEffect = "{name} : c'est fait ! {building} {count} / {total} · {effect}",
	-- Dernière étape d'un bâtiment (clé = V1Building).
	Opened = {
		School = "Ton école de ski est ouverte ! Les élèves arrivent au tapis.",
		AltBar = "Ton bar d'altitude est ouvert ! Les skieurs montent boire un vin chaud.",
		Treehouse = "Ta cabane dans les arbres est prête ! Tu peux y apparaître : Ma station, onglet Village.",
		Hotel = "Ton hôtel est ouvert ! Les nuits sont payées à chaque aube.",
		SchoolL2 = "Ton école de ski a grandi ! Plus d'élèves au tapis, et des cours mieux payés.",
		HotelL2 = "Ton hôtel a sa nouvelle aile ! Plus de suites à remplir, payées à chaque aube.",
	},
	-- Nuit d'hôtel payée à l'aube (ProgressEvent « HotelNight », UI/V1Ui) et choix d'apparition (UI/VillageView).
	HotelNight = "Hôtel : +{amount}",
	-- Chocolat chaud d'Émile (ProgressEvent « Chocolate », attribut ChocolateReady ; boost Vitesse x2 de 5 min).
	Chocolate = "Marcel : « Tiens, un chocolat chaud ! Ça donne des jambes. » Vitesse ×2 pendant 5 minutes.",
	ChocolateWaiting = "Un chocolat chaud t'attend à la cabane dans les arbres (Vitesse ×2, gratuit, une fois par jour).",
	-- Coffre de la cabane (ActionResult « DecorStore » / « DecorRestore », attribut ChestContents ; UI/V1Ui, UI/VillageView).
	Chest = {
		Title = "Coffre de la cabane : {count} / {cap}",
		Empty = "Vide : en construction, vise une décoration et range-la ici.",
		Locked = "Se débloque quand la cabane dans les arbres est finie.",
		Restore = "Reposer",
		Stored = "Rangé dans le coffre : {name} ({count} / {cap}).",
		Restored = "Reposé depuis le coffre : {name} (gratuit).",
		StoreHint = "Ranger dans le coffre",
		NeedCabin = "Le coffre s'ouvre quand la cabane dans les arbres est finie.",
		NotDecor = "Seules tes décorations se rangent dans le coffre.",
		Full = "Le coffre est plein ({cap} places) : repose-en une d'abord.",
		RestoreCap = "Tu as déjà posé le maximum de décorations.",
		Invalid = "Ça ne se range pas : choisis une de tes décorations.",
	},
	Spawn = {
		Base = "Apparition : station",
		Treehouse = "Apparition : cabane",
		Set = "Tu apparaîtras à la cabane dans les arbres.",
		Unset = "Tu apparaîtras à la station.",
	},
	-- Prime versée (objectif de Config/Economy.Objectives) et nouvel objectif.
	PrimeDone = "Objectif réussi : {text} · prime {amount}",
	NewGoal = "Nouvel objectif : {text} (prime {amount})",
	-- Plaque grise refusée : ce qu'il faut faire (Locked), selon V1Condition.
	NeedClients = "Pas encore : accueille {count} clients pour débloquer cette plaque.",
	-- Autre nombre de flocons (« GuideFlakes<n> » sans texte propre).
	NeedGuideFlakes = "Pas encore : obtiens {n} flocons du Guide des Neiges pour débloquer cette plaque.",
	Needs = {
		NeedsChairlift = "Pas encore : répare d'abord le télésiège de Marcel.",
		NeedsSchoolOpen = "Pas encore : ouvre d'abord ton école de ski.",
		-- Lot V1-G (DEC-067 point 2) : l'hôtel demande 3 flocons du Guide des Neiges (meilleur niveau atteint).
		NeedsGuideFlakes3 = "Pas encore : obtiens 3 flocons du Guide des Neiges pour débloquer l'hôtel.",
		-- Lot V1-6 : les agrandissements s'enchaînent (école niv. 2 après l'hôtel, hôtel niv. 2 après l'école niv. 2).
		NeedsHotelOpen = "Pas encore : ouvre d'abord ton hôtel.",
		NeedsSchoolL2Done = "Pas encore : termine d'abord l'agrandissement de l'école.",
	},
	-- Carte « Objectifs de la station » du journal (UI/StoryJournal).
	Journal = {
		Title = "Objectifs de la station",
		Prime = "Prime : {amount}",
		SchoolProgress = "École de ski : {count} / {total}",
		SchoolNext = "Prochaine étape : {name} · {price}",
		SchoolHelp = "Les plaques de l'école sont au front de neige : marche dessus pour acheter.",
		SchoolDone = "École ouverte : les élèves skient sur le terrain des débutants.",
		ThirdSlopeHelp = "Trace-la depuis le menu Construire, en partant du télésiège.",
		-- Autres bâtiments de la V1 (clé = V1Building) : progression, aide et ligne de fin.
		Progress = {
			AltBar = "Bar d'altitude : {count} / {total}",
			Treehouse = "Cabane dans les arbres : {count} / {total}",
			Hotel = "Hôtel : {count} / {total}",
			SchoolL2 = "École, 2e niveau : {count} / {total}",
			HotelL2 = "Hôtel, 2e niveau : {count} / {total}",
		},
		Help = {
			SchoolL2 = "La plaque est à côté de l'école : si elle est grise, elle dit ce qu'il te manque.",
			HotelL2 = "La plaque est à côté de l'hôtel : si elle est grise, elle dit ce qu'il te manque.",
			AltBar = "La plaque est devant le chantier : marche dessus pour acheter.",
			Treehouse = "La plaque est devant la cabane : marche dessus pour acheter.",
			Hotel = "La plaque est devant l'hôtel : marche dessus pour acheter.",
		},
		Finished = {
			AltBar = "Bar ouvert : un skieur sur quatre du télésiège y achète un vin chaud.",
			Treehouse = "Cabane prête : choisis d'y apparaître dans Ma station, onglet Village.",
			Hotel = "Hôtel ouvert : une nuit payée à chaque aube. Garde 3 flocons du Guide pour la remplir.",
			SchoolL2 = "École agrandie : plus d'élèves au tapis et des cours mieux payés.",
			HotelL2 = "Hôtel agrandi : de nouvelles suites, payées à chaque aube.",
		},
		-- Lot V1-G : ligne du Guide des Neiges (seulement après sa 1re visite).
		GuideBest = "Guide des Neiges : meilleur niveau {n} / 5",
		GuideHelp = "Il repasse de temps en temps : soigne la neige, les remontées, l'accueil, le repas et le décor.",
	},
})

-- Guide des Neiges, version simple (lot V1-G, DEC-066 point 5, DEC-067 ; CONTENU_V1 §3.10 ; Types/V1.GuideVisitNotice).
-- Écrans : UI/GuideCard (carte de fin de visite), UI/RefonteHud (ligne « dans ta station »), UI/StoryJournal (ligne du
-- journal). Les conseils sont dits par Marcel (docs/narrative/CHAPITRE_04_GUIDE_DES_NEIGES.md, « Conseils de Marcel »).
Strings.SnowGuide = deepFreeze({
	-- Ligne discrète du HUD, tant que la visite est en cours (attribut GuideVisitLeft > 0).
	Visit = "Le Guide des Neiges est dans ta station",
	-- Carte de fin de visite : 4 s ; palier de 8 s quand le meilleur niveau monte.
	Title = "Le Guide des Neiges : {flakes}",
	Raised = "Le Guide des Neiges a noté ta station !",
	Score = "{score} / 100",
	ScoreRaised = "{flakes} · {score} / 100",
	Cell = "{n} / 20",
	Lowest = "À soigner",
	Marcel = "Marcel : « {tip} »",
	-- 1re visite (previous = 0) : toujours 1 flocon.
	First = "C'est sa première visite : voici ton premier flocon. Il repassera, et la note peut monter !",
	Prime = "Prime du Guide : {amount}",
	-- Nom court d'un critère (clé = Types/V1.GuideCriterion), 12 caractères au plus.
	Criteria = {
		Slopes = "Pistes",
		Lifts = "Remontées",
		Welcome = "Accueil",
		Food = "Restauration",
		Beauty = "Beauté",
	},
	-- Conseil de Marcel sur le critère le plus bas : une phrase, aucun chiffre.
	Tips = {
		Slopes = "L'inspecteur regarde la neige de près. Un petit coup de dameuse, cette nuit ?",
		Lifts = "Il n'aime pas les files d'attente. Améliore tes remontées !",
		Welcome = "Il compte les sourires à la location. Soigne l'accueil !",
		Food = "Un chocolat chaud, ça compte aussi pour le Guide.",
		Beauty = "Quelques sapins, un banc, des lanternes… Le Guide aime les jolies stations.",
	},
	-- Flocons : singulier pour 0 et 1 (« 1 flocon », « 3 flocons »).
	Flake = "{n} flocon",
	Flakes = "{n} flocons",
})

-- « 3 flocons », « 1 flocon » (note du Guide des Neiges).
function Strings.GuideFlakes(n: number): string
	local count = math.floor(n)
	return Strings.Fill(if count > 1 then Strings.SnowGuide.Flakes else Strings.SnowGuide.Flake, { n = count })
end

-- « 1500 » -> « 1 500 » (espace entre les milliers, comme Utilities/Format.Money).
local function groupDigits(digits: string): string
	local spaced = string.gsub(string.reverse(digits), "(%d%d%d)", "%1 ")
	return (string.gsub(string.reverse(spaced), "^ ", ""))
end

-- Nom d'une plaque V1 par identifiant (`full` : nom complet ; repli : l'identifiant).
function Strings.V1Name(plate: string, full: boolean?): string
	local names = if full then Strings.V1.Full else Strings.V1.Short
	local value = (names :: any)[plate]
	return if typeof(value) == "string" then value else plate
end

-- Refus « Locked » d'une plaque V1 : dit quoi faire selon la condition de la plaque (« Clients1500 », « NeedsChairlift »).
function Strings.V1Locked(condition: string?): string
	local own = if condition then (Strings.V1.Needs :: any)[condition] else nil
	if typeof(own) == "string" then
		return own
	end
	local flakes = if condition then string.match(condition, "^NeedsGuideFlakes(%d+)$") else nil
	if flakes then
		return Strings.Fill(Strings.V1.NeedGuideFlakes, { n = flakes })
	end
	local count = if condition then string.match(condition, "^Clients(%d+)$") else nil
	if count then
		return Strings.Fill(Strings.V1.NeedClients, { count = groupDigits(count) })
	end
	return Strings.RefonteError("Locked")
end

-- Texte court d'une plaque grise (ligne d'état) : « 1 500 clients », « 3 flocons du Guide », « Bientôt » (inconnue).
function Strings.PadCondition(condition: string?): string
	local conditions = Strings.Refonte.Pads.Condition
	-- DEC-183 : verrou par clients : progression lue sur l'attribut SkiersWelcomed du joueur local (serveur).
	local needed = if condition then string.match(condition, "^Clients(%d+)$") else nil
	local localPlayer = game:GetService("Players").LocalPlayer
	local have = if needed and localPlayer then localPlayer:GetAttribute("SkiersWelcomed") else nil
	if needed and typeof(have) == "number" and have == have and have >= 0 then
		return Strings.Fill(Strings.Refonte.Pads.ClientsProgress, {
			have = groupDigits(tostring(math.min(math.floor(have), tonumber(needed) :: number))),
			n = groupDigits(needed),
		})
	end
	local own = if condition then (conditions :: any)[condition] else nil
	if typeof(own) == "string" then
		return own
	end
	local flakes = if condition then string.match(condition, "^NeedsGuideFlakes(%d+)$") else nil
	if flakes then
		return Strings.Fill(Strings.Refonte.Pads.GuideFlakes, { n = flakes })
	end
	local count = if condition then string.match(condition, "^Clients(%d+)$") else nil
	if count then
		return Strings.Fill(Strings.Refonte.Pads.ClientsCount, { n = groupDigits(count) })
	end
	return conditions.Requires
end

-- Nom court d'un bouton au sol (repli : l'identifiant).
function Strings.PadName(id: string): string
	local value = (Strings.Refonte.Pads.Names :: any)[id]
	if typeof(value) == "string" then
		return value
	end
	-- Village (DEC-062, revue QA A3) : « Village_<n>_<A|B> » -> nom court (« Gare : quai »). Le prix est écrit à part
	-- sur la plaque, l'effet dans sa ligne d'état (UI/VillageText.Effect).
	local villageId = Strings.VillagePlateId(id)
	if villageId then
		return Strings.VillageName(villageId)
	end
	-- DEC-087 : niveau d'un commerce « Village_N<n> » -> « Café : terrasse » (effet dans la ligne d'état).
	local levelDigits = string.match(id, "^Village_N([1-9]%d?)$")
	local levelId = if levelDigits then (Strings.VillageLevels.Order :: any)[tonumber(levelDigits)] else nil
	if typeof(levelId) == "string" then
		local short = (Strings.VillageLevels.Short :: any)[levelId]
		return if typeof(short) == "string" then short else levelId
	end
	-- Lotissement (DEC-068) : « Village_Lot<n> » -> « Les Mélèzes ».
	local _, lotId = Strings.VillageLotId(id)
	if lotId then
		return Strings.VillageLotName(lotId)
	end
	-- Contenu V1 (lot V1-2) : plaque « V1_<plaque>_<A|B|C> » -> nom court (« École : terrain »).
	local v1Plate = string.match(id, "^V1_([%w_]+)_[ABC]$")
	if v1Plate then
		return Strings.V1Name(v1Plate)
	end
	-- DEC-092 (relecture QA M2) : morceau des chalets 2 et 3 « Refuge_<n> » / « Lake_<n> » -> « Refuge : murs ».
	local chalet, piece = string.match(id, "^(%a+)_(%d)$")
	if chalet == "Refuge" or chalet == "Lake" then
		local names = (Strings.Chalets.Pieces :: any)[chalet]
		local name = if names then names[tonumber(piece)] else nil
		if typeof(name) == "string" then
			return name
		end
	end
	-- DEC-059 : plaque du grand chalet « Summit_<bloc>_<A|B> » (Utilities/SummitRules.ParsePadId) : nom court qui
	-- dit l'avantage (« Salon · soirées ») ; repli : nom complet, puis l'identifiant du bloc.
	local block = string.match(id, "^Summit_(%a%w*)_[AB]$")
	if block then
		local short = (Strings.Summit.Plates :: any)[block]
		local full = (Strings.Summit.Blocks :: any)[block]
		return if typeof(short) == "string" then short elseif typeof(full) == "string" then full else block
	end
	-- DEC-056 : plaque d'apparence « Look_<cible>_<version>[_<id>] » (Utilities/LookRules.ParsePadId). Le gain de
	-- beauté est écrit à part, dans la ligne d'état (Strings.LookBeauty, UI/PadGuide).
	local target, version = string.match(id, "^Look_(%a%w*)_(%d)")
	if target and version then
		local look = Strings.Refonte.Pads.Look
		local name = (look.Names :: any)[target]
		return Strings.Fill(look.Format, {
			name = if typeof(name) == "string" then name else target,
			version = (look.Versions :: any)[tonumber(version)] or version,
		})
	end
	return id
end

-- « +4 beauté » d'une plaque d'apparence (nil : pas une plaque d'apparence, ou plaque sans beauté).
function Strings.LookBeauty(id: string, points: number): string?
	local target = string.match(id, "^Look_(%a%w*)_%d")
	if target == nil or string.sub(target, 1, 5) == "Staff" or target == "Visitors" or points <= 0 then
		return nil
	end
	return Strings.Fill(Strings.Refonte.Pads.Look.Beauty, { points = points })
end

-- { nom, effet } d'une compétence (repli : identifiant, "").
function Strings.SkillText(id: string): (string, string)
	local entry = (Strings.Refonte.Tree.Skills :: any)[id]
	if typeof(entry) == "table" then
		return entry[1], entry[2]
	end
	return id, ""
end

-- HUD « Carnet d'Émile » (DEC-076, docs/ui/STYLE_CARNET_EMILE.md §4) : étiquettes des médaillons (capitales écrites,
-- la police manuscrite n'a pas de capitales accentuées automatiques) et cartouches des plaques du haut.
-- Longueurs : étiquette 13 caractères au plus (150 px en 18 px), cartouche 16 caractères au plus.
Strings.Carnet = deepFreeze({
	Medallions = {
		Shop = "BOUTIQUE", -- quand la Boutique existera (case 1 de la colonne)
		-- 2026-12-10 (décision du créateur, soirée de test) : la case 1 s'appelle « Boutique » : onglets Cadeau du jour
		-- (cadeau, boosts Fête et Vitesse) et Coffres (UI/ShopTabs). Même touche (croix droite / R).
		Gift = "BOUTIQUE",
		Build = "CONSTRUIRE",
		Map = "CARTE",
		Station = "AMÉLIORATIONS", -- ouvre « Ma station » (Arbre, Équipe, Station…)
		Journal = "QUÊTES", -- ouvre le journal (missions de l'histoire)
		Settings = "PARAMÈTRES",
	},
	-- Créateur (2026-12-12) : plus de cartouche « N SKIEURS » sous l'argent ; le nombre se lit dans Ma station, onglet
	-- Station (Strings.MenusV2.Station.SkiersOne / SkiersMany).
	Tabs = {
		Reputation = "RÉPUTATION",
		Xp = "{xp} / {needed} XP",
		XpUnknown = "XP",
	},
	Level = "NIV. {level}",
	-- Gains sous l'argent, PAR SECONDE depuis DEC-163 (2026-12-12 ; UI/IncomeLine, UI/IncomeLineRules.RateAmount) :
	-- {amount} = « 0,5 € », « 14 € », « 12,4 K € ». Zéro sans « + » : « 0 €/s ».
	Income = {
		Zero = "{amount}/s",
		Rate = "+{amount}/s",
		Gain = "+{amount}/s", -- petit texte qui flotte quand les gains montent
		PadGain = "+{amount}/s", -- gain d'une plaque avant l'achat, au-dessus du prix (UI/PadGuide, DEC-163)
		-- DEC-165 : plaque de débit du téléski (TBar1 « Perches rapprochées ») : le téléski n'ajoute aucune recette, la
		-- plaque dit son gain de débit (NewStartProgression.LiftGainPercent) ; {pct} = « 25 », « 2,5 ».
		LiftGain = "Téléski +{pct} %",
		Boost = "×{factor}", -- coup de pouce de l'ouverture collé au compteur (DEC-162) : « ×2 », « ×1,8 »
		-- Test PS5 du 14/12 : Fête en cours (recette ×2 comptée dans les €/s) et son temps restant, « 4:32 ».
		Party = "Fête ×{factor} · {time}",
		-- DEC-172 / DEC-173 (lot 5, UI/MultDisplayRules) : après le carnet, gain d'un achat qui multiplie la recette, sur la
		-- carte d'amélioration et la plaque (le prix reste sur le bouton ou le panneau) ; {amount} = « 32 € », « 1,2 K € »,
		-- {pct} = « 6,2 », « 103 ». MultPct : gain trop petit pour s'écrire en €/s. MultPop : étiquette qui monte à l'achat.
		-- DEC-191 (16/12 soir, en attendant la vallée) : seulement « +X €/s », qui ne baisse jamais ; le % n'est plus affiché
		-- (sauf MultPct, recette encore nulle). MultPop reçoit déjà « 32 €/s » ou « 6,2 % ».
		MultLine = "+{amount}/s",
		MultPct = "+{pct} %",
		MultPop = "+{pct}",
	},
	-- Pression sur « Construire » verrouillé (avant le carnet d'Émile) : jamais bloquer sans dire quoi faire (DEC-018).
	BuildLocked = "Construire s'ouvre avec le carnet de Marcel : achète d'abord les boutons au sol.",
})

-- Chalets 2 et 3 (DEC-092 ; relecture QA M2 et M3 du 2026-12-09) : noms courts des plaques (20 caractères au plus,
-- jamais de « _ »), onglet « Styles » de Ma station (UI/ChaletStylesView) et refus de la Remote ChaletStyle.
Strings.Chalets = deepFreeze({
	Pieces = {
		Refuge = {
			"Refuge : fondations",
			"Refuge : murs",
			"Refuge : toit",
			"Refuge : salle",
			"Refuge : raquettes",
			"Refuge : chenil",
			"Refuge : sentier",
		},
		Lake = { "Lac : pilotis", "Lac : murs", "Lac : verrière", "Lac : patinoire", "Lac : pêche", "Lac : salon" },
	},
	Names = { Refuge = "Refuge de la forêt", Lake = "Chalet du lac gelé" },
	Tab = "Styles",
	Sides = { Ext = "Extérieur", Int = "Intérieur" },
	Empty = "Les styles s'ouvrent quand un chalet a son toit : achète ses morceaux sur les plaques.",
	Help = "Le premier style est offert. Un autre s'achète une fois, puis se choisit gratuitement.",
	Chosen = "✔ Choisi",
	Owned = "Choisir",
	Free = "Offert",
	Buy = "Acheter · {price}",
	Funds = "Il manque {price}",
	Locked = "🔒 Après : {piece}",
	Changed = "{chalet} : style « {style} » !",
	Bought = "{chalet} : style « {style} » acheté !",
	Errors = {
		Locked = "Ce chalet n'est pas encore assez construit pour ce style.",
		Owned = "Ce style est déjà choisi.",
		Funds = "Pas assez d'argent pour ce style.",
		TooFar = "Approche-toi du chalet pour changer son style.",
		NotOwner = "Seul le propriétaire de la vallée peut changer les styles.",
		Maintenance = "Les styles sont en pause pendant une maintenance. Réessaie dans un moment.",
		NotLoaded = "Ta station se charge encore. Réessaie dans un instant.",
		Invalid = "Ce style n'existe pas.",
		Default = "Impossible de changer ce style pour l'instant.",
	},
})

-- Raretés de la collection (DEC-089 à DEC-091, DEC-097 ; docs/ui/RARITY_REVEAL.md). Noms repris de Config/Rarities
-- (liste du créateur) ; « Shout » : titre crié des raretés Légendaire et plus (capitales accentuées écrites à la main,
-- string.upper ne les connaît pas). Longueurs : nom 12 caractères au plus, ligne d'éclats 40 au plus.
Strings.Rarity = deepFreeze({
	Names = {
		Common = "Commun",
		Rare = "Rare",
		Epic = "Épique",
		Legendary = "Légendaire",
		Mythic = "Mythique",
		Divine = "Divin",
		Limited = "Limitée",
	},
	Shout = {
		-- Arène des coffres (storyboard du 2026-12-11) : la rareté est toujours écrite en gros, lisible sur téléphone.
		Common = "COMMUN",
		Rare = "RARE !",
		Epic = "ÉPIQUE !",
		Legendary = "LÉGENDAIRE !",
		Mythic = "MYTHIQUE !",
		Divine = "DIVIN !",
		Limited = "ÉDITION LIMITÉE !",
	},
	New = "Nouveau !",
	Duplicate = "Déjà dans ta collection : +{shards} éclats",
	Pity = "Garanti !",
	Skip = "Passer",
	Continue = "Super !",
	PlaceNow = "Poser maintenant", -- U10 (ACHATS_SATISFAISANTS §8) : objet de décor obtenu
	Opening = "Ouverture…",
	-- Carte de révélation v2 (DEC-097 point 17, docs/ui/SAC_ET_REVELATION.md §2). Boutons : 20 caractères au plus.
	Later = "Plus tard", -- toujours présent : l'objet reste dans la Collection
	Equip = "Équiper", -- tenue, glisse, compagnon, effet, émote, titre
	ToBag = "Mettre dans le sac", -- objet à utiliser
	Equipped = "Équipé !",
	StoredInBag = "Rangé dans ton sac !",
	-- Doublons (point 13 : étoiles, 3 au plus ; éclats).
	StarGained = "+1 étoile",
	StarsFull = "3 étoiles : effet en plus !",
	StarsMax = "Déjà 3 étoiles",
	Shards = "+{shards} éclats",
	-- Versions givrées (point 13) : cartouche de la carte et titre crié.
	Variant = {
		Frost = "❄ Givré",
		DiamondFrost = "◆ Diamant givré",
	},
	VariantShout = {
		Frost = "VERSION GIVRÉE !",
		DiamondFrost = "DIAMANT GIVRÉ !",
	},
	Serial = "N° {serial}",
	-- Objet secret (point 16) : nom caché jusqu'à l'éclatement.
	Secret = {
		Hidden = "???",
		Ribbon = "Objet secret",
		Shout = "OBJET SECRET !",
	},
})

-- Sac de 4 places (DEC-097 point 18 ; 5e place, point 20) : docs/ui/SAC_ET_REVELATION.md §1. Un jouet de neige :
-- aucun mot de combat (test de tests/unit/GadgetBag.spec sur tout Strings). Messages : 70 caractères au plus.
Strings.Bag = deepFreeze({
	Title = "Sac",
	Empty = "Vide",
	EmptyHint = "Place vide : range un objet à utiliser depuis ta Collection.",
	Hold = "maintenir", -- sous le glyphe L2 (mode Maintien)
	Cooldown = "{seconds} s",
	CooldownHint = "Encore {seconds} s avant de le réutiliser.",
	InHand = "En main",
	-- Raisons de blocage (clés envoyées par le serveur ; inconnue : Other).
	Blocked = {
		Race = "Pas pendant une course.",
		Interior = "Pas à l'intérieur.",
		Groomer = "Pas en conduisant la dameuse.",
		Build = "Pas pendant la construction.",
		Other = "Pas ici.",
	},
	-- Fenêtre « Ranger dans le sac » (GadgetBag.PickSlot).
	PickTitle = "Ranger dans le sac",
	PickFull = "Le sac est plein : choisis la place à échanger.",
	PickFree = "Choisis une place.",
	SwapWith = "Échange avec : {name}",
	BackToCollection = "{name} retourne dans ta Collection.",
	Stored = "{name} est dans ton sac.",
	PickHint = {
		Gamepad = "Croix dir. : place · Croix : ranger · Rond : annuler",
		KeyboardMouse = "1 à {count} : ranger · Retour arrière : annuler",
		Touch = "Touche une place.",
	},
	Cancel = "Annuler",
	-- Bouton tactile de lancer de boule de neige (à gauche du saut).
	Throw = "Lancer",
	PreviewName = "Objet d'essai {n}", -- GadgetBag.Preview (essai en Play seulement)
})

-- Collection : catégories et pages d'album (Types/Chest.CatalogCategory, Types/Shop.AlbumOrder). « Glisse » (Ride)
-- remplace « Skis » ; « Objets à utiliser » (Gadget) est la 13e page. Catégories de la liste v6 prévues d'avance.
Strings.Collection = deepFreeze({
	Title = "Collection",
	Categories = {
		Decor = "Décor",
		Facade = "Façades",
		Outfit = "Tenues",
		Ride = "Glisse",
		Effect = "Effets",
		Sign = "Enseignes",
		Gadget = "Objets à utiliser",
		Companion = "Compagnons",
		Monument = "Monuments",
		Emote = "Émotes", -- liste v6 : les titres ont leur propre page (bit 15)
		Title = "Titres",
		Trinket = "Petits plaisirs", -- pin's et autocollants (bit 16)
		Secret = "Objets secrets",
		-- Catégories v7 (COFFRES_V7 §1.4, rapport QA du 2026-12-09, F) : pages de l'album. « Tenues » et « Enseignes »
		-- ne sont plus des pages (gardées pour les anciens textes).
		Impact = "Impacts",
		Skin = "Habillages",
		Aura = "Auras",
		Frame = "Cadres de nom",
		RideSkin = "Habillages de glisse",
		Potion = "Potions",
		Gear = "Matériel d'aventure",
		Equipment = "Matériel de station",
	},
	RarityPage = "Page {rarity}", -- « Page Légendaire »
	-- Noms affichés des objets de la liste v7 (Config/Catalog.Order ; liste v6 d'origine : 106 de coffre + 4 Limited + 3 secrets), d'après
	-- ECONOMIE_BOUTIQUE_V2 §17.4 et §17.9 ; DEC-097 point 25 (« Couronne des cimes ») et point 26 (Hermine, Esprit de
	-- l'aurore en forme de loup). Lus par Controllers/BagController, la vitrine, l'album et les cartes de révélation.
	-- Titres : entre guillemets français, comme sous le nom du joueur. 40 caractères au plus.
	Items = {
		-- Commun (30)
		PalPtarmigan = "Lagopède des neiges",
		PalStoat = "Hermine",
		BenchCastIron = "Banc de fonte",
		LampCrown = "Lampadaire à couronne",
		PathLightLantern = "Borne-lanterne",
		LightsGolden = "Guirlandes d'étoiles",
		DeckchairPlaid = "Transat au plaid",
		ParasolStripe = "Parasol à rayures",
		FlagGold = "Drapeau brodé",
		ArchLantern = "Arche aux lanternes",
		SkiRackPainted = "Râtelier aux skis peints",
		FirRibbon = "Sapin enrubanné",
		RentalShutRed = "Location aux volets rouges",
		CafeAwnStripe = "Café à l'auvent rayé",
		RestoChalet = "Restaurant à la fresque",
		InnGoldSign = "Auberge à l'enseigne",
		StickerPeak = "Autocollant « Sommet »",
		StickerGroomer = "Autocollant « Dameuse »",
		StickerCocoa = "Autocollant « Chocolat chaud »",
		StickerHeart = "Autocollant « Cœur des neiges »",
		EmoteWave = "Salut de la moufle",
		EmoteThumb = "Pouce levé",
		EmoteRubHands = "Se frotter les mains",
		TitleSunday = "« Skieur du dimanche »",
		TitleMarmot = "« Ami des marmottes »",
		TitleCocoa = "« Buveur de chocolat »",
		-- Rare (24)
		PalMarmot = "Marmotte",
		PalMarmotBeanie = "Marmotte au bonnet tricoté",
		RideSledWood = "Luge en bois",
		RideSledRed = "Luge à patins rouges",
		TrailFlakes = "Traîne de flocons",
		TrailBlueMist = "Brume bleutée",
		TrailStars = "Traîne d'étoiles",
		DanceChamois = "Danse du chamois",
		DanceWaltz = "Valse des moufles",
		DanceJig = "Gigue du bûcheron",
		GadgetThermos = "Thermos",
		GadgetShovel = "Pelle à igloo",
		SnowmanSkier = "Bonhomme skieur",
		SnowmanFamily = "Famille de bonshommes",
		BigFirWool = "Grand sapin aux nœuds de laine",
		-- Épique (18)
		PalOwlSnowy = "Chouette harfang",
		PalOwlLantern = "Chouette à la lanterne",
		RideBoardPine = "Snowboard de pin",
		RideBoardCarved = "Snowboard gravé",
		SprayIce = "Gerbe de glace",
		SprayStars = "Gerbe d'étoiles",
		EmoteCocoa = "Chocolat partagé",
		EmoteSnowman = "Bonhomme express",
		GadgetCamera = "Appareil photo",
		GadgetCowbell = "Clarine",
		LauncherPine = "Lance-boules en pin",
		IglooLantern = "Igloo aux lanternes",
		IglooForged = "Igloo à la porte forgée",
		BigFirLantern = "Grand sapin aux lanternes",
		-- Légendaire (16)
		PalFoxGold = "Renard au collier d'or",
		SkisGoldLeaf = "Skis à la feuille d'or",
		SkisIvoryGold = "Skis ivoire et or",
		StatueChamois = "Statue d'or du chamois",
		ClockAutomaton = "Horloge aux automates",
		FirGoldStar = "Grand sapin à l'étoile d'or",
		Carousel = "Carrousel de chevaux de bois",
		FireGolden = "Feu d'artifice doré",
		FireGoldComet = "Feu des comètes d'or",
		EmoteGoldRain = "Pluie d'or",
		TitleKeeper = "« Gardien de la vallée »",
		GadgetSkyLantern = "Lanterne volante",
		HornGold = "Cor des Alpes doré",
		LauncherGold = "Lance-boules doré",
		-- Mythique (12)
		PalChamoisEmber = "Chamois de braise",
		RideDogSled = "Traîneau à chiens",
		Montgolfiere = "Montgolfière captive",
		BrazierSummit = "Grand brasero",
		ForgeEmber = "Forge de braise",
		SnowWheel = "Grande roue des neiges",
		LandEmber = "Réception de braises",
		GadgetTorch = "Torche des flambeaux",
		GadgetCompass = "Boussole des sommets",
		LauncherEmber = "Lance-boules de braise",
		-- Divine (6)
		PalAuroraSpirit = "Esprit de l'aurore", -- loup de lumière (DEC-097 point 26)
		SnowmobileAurora = "Motoneige de l'aurore",
		AuroraSpire = "Flèche de l'aurore",
		GadgetAuroraWand = "Baguette d'aurore",
		LauncherAurora = "Lance-boules de l'aurore",
		-- Limited (4)
		LtdNoelLauncher = "Lance-boules de la nuit de Noël",
		LtdNoelSleigh = "Traîneau de la nuit de Noël",
		LtdCarnivalFloat = "Char du carnaval",
		-- Objets secrets (3) ; la clé ouvre la « Salle de glace » (DEC-097 point 25)
		SecretLantern = "Lanterne de Marcel",
		SecretSnowGlobe = "Boule à neige de la vallée",
		SecretIceKey = "Clé de glace",
		-- Objets v7 (COFFRES_V7 §1, rapport QA du 2026-12-09, E : 33 objets sans nom affiché). 40 caractères au plus.
		ImpactPof = "Impact « POF ! »",
		PotionLuckCocoa = "Chocolat chaud de chance",
		SignCarvedWood = "Panneaux de piste en bois gravé",
		AuraFrost = "Aura de givre",
		PotionSpeed = "Thermos de vitesse",
		ChairWoodRetro = "Sièges en bois rétro",
		ChairRed = "Sièges rouges",
		TBarFresco = "Cabine de téléski à fresque",
		AuraFlurry = "Aura Tourbillon de flocons",
		AuraHearth = "Aura Braise de chalet",
		SnowmobFlames = "Motoneige à flammes",
		SkisAuroraPaint = "Skis peints aurore",
		ImpactSnowman = "Impact « Bonhomme de neige »",
		RadioVintage = "Radio de la station",
		SpyglassBrass = "Longue-vue en laiton",
		PosterAdvert = "Affiche publicitaire",
		GearPogo = "Bâton sauteur",
		Groomer70s = "Dameuse années 70",
		AuraPolarStar = "Aura Étoile polaire",
		SnowmobChrome = "Motoneige chromée",
		ImpactAvalanche = "Impact « Mini-avalanche »",
		RideSledTrain = "Train de luges",
		GearGrapple = "Grappin de montagne",
		SnowCannonGold = "Canon à neige doré",
		GroomerGold = "Dameuse dorée",
		AuraBlizzard = "Aura Blizzard",
		-- Exclusif au pack Pionnier (DEC-120), hors coffres et vitrine
		SnowmobPioneer = "Motoneige Pionnier",
		FrameEmberIce = "Cadre braise et glace",
		ImpactIceStatue = "Impact « Statue de glace »",
		GearParaglider = "Parapente",
		SkyAurora = "Aurore boréale",
		FrameAurora = "Cadre de nom aurore",
		GearAuroraBoard = "Planche volante de l'aurore",
		LtdFrameEclipse = "Cadre « Éclipse »",
		-- DEC-156 (Lead, 2026-12-11) : liste de lancement, noms PROVISOIRES repris de Config/Catalog.FallbackNames ; à
		-- relire par ui-ux.
		PalTit = "Mésange",
		EmoteSnowAngel = "Ange de neige",
		EmoteBellySlide = "Glissade à plat ventre",
		SnowFort = "Fort de neige",
		SnowTarget = "Cible",
		RideSledEpic = "Luge violette",
		RideSledGold = "Luge dorée",
		RideSledEmber = "Luge de braise",
		RideSledAurora = "Luge d'aurore",
		SnowmobEmber = "Motoneige de braise",
		SkisWoodRare = "Skis en bois",
		SkisWoodEpic = "Skis violets",
		SkisWoodMyth = "Skis de lave",
		SkisWoodDiv = "Skis nacrés",
		BoardLegend = "Planche dorée",
		BoardMyth = "Planche de braise",
		BoardDiv = "Planche d'aurore",
		TrailFlakesEpic = "Traînée violette",
		TrailFlakesLeg = "Traînée dorée",
		TrailFlakesMyth = "Traînée de braises",
		TrailFlakesDiv = "Traînée d'aurore",
		AuraFrostEpic = "Aura violette",
		AuraFrostLeg = "Aura dorée",
		AuraFrostMyth = "Aura de braise",
		AuraFrostDiv = "Aura d'aurore",
		LtdCometIce = "Comète de glace",
		LtdBoardStar = "Planche étoile filante",
		LtdSkyStars = "Ciel étoilé",
	},
	-- Objets RETIRÉS du catalogue v7 (COFFRES_V7, « Retirés (23) » ; Utilities/CatalogRemap) : hors de Items (un nom
	-- n'y existe que pour un objet de Config/Catalog.Order), gardés pour Strings.ItemName (historique, anciens textes).
	Retired = {
		PinFlake = "Pin's flocon",
		PinChamois = "Pin's chamois",
		PinChairlift = "Pin's du télésiège de Marcel",
		PinEdelweiss = "Pin's edelweiss",
		BeaniePompom = "Bonnet à pompon",
		BeanieNordic = "Bonnet à flocons",
		BeanieEarflap = "Bonnet à oreillettes",
		ScarfStripe = "Écharpe rayée",
		ScarfTartan = "Écharpe écossaise",
		MittensKnit = "Moufles à flocon",
		MittensLeather = "Moufles de cuir fourrées",
		GogglesRetro = "Lunettes de glacier",
		GogglesAmber = "Lunettes ambrées",
		HatFur = "Chapka",
		PackGuide = "Sac de guide",
		PackSnowshoe = "Sac aux raquettes",
		PackIceAxe = "Sac au piolet",
		CoatLoden = "Manteau de guide 1960",
		HatTyrol = "Chapeau tyrolien à l'edelweiss d'or",
		CrownRockCrystal = "Couronne des cimes", -- DEC-097 point 25 (était « Couronne de cristal »)
		BootsEmber = "Bottes de braise",
		CapeAurora = "Cape de l'aurore",
		LtdCarnivalMask = "Masque du carnaval",
	},
	IceHall = "Salle de glace", -- lieu ouvert par la clé de glace (DEC-097 point 25 ; « grotte » interdite avant le ch. 8)
	English = { -- traduction future (non affichée) : catégories et objets v7
		Categories = {
			Impact = "Impacts",
			Skin = "Skins",
			Aura = "Auras",
			Frame = "Name frames",
			RideSkin = "Ride skins",
			Potion = "Potions",
			Gear = "Adventure gear",
			Equipment = "Resort equipment",
		},
		Items = {
			ImpactPof = "“POF!” impact",
			PotionLuckCocoa = "Lucky hot cocoa",
			SignCarvedWood = "Carved wood trail signs",
			AuraFrost = "Frost aura",
			PotionSpeed = "Speed thermos",
			ChairWoodRetro = "Retro wooden chairs",
			ChairRed = "Red chairs",
			TBarFresco = "Fresco T-bar hut",
			AuraFlurry = "Flurry aura",
			AuraHearth = "Hearth ember aura",
			SnowmobFlames = "Flame snowmobile",
			SkisAuroraPaint = "Aurora-painted skis",
			ImpactSnowman = "“Snowman” impact",
			RadioVintage = "Resort radio",
			SpyglassBrass = "Brass spyglass",
			PosterAdvert = "Advertising poster",
			GearPogo = "Pogo stick",
			Groomer70s = "70s groomer",
			AuraPolarStar = "Polar star aura",
			SnowmobChrome = "Chrome snowmobile",
			ImpactAvalanche = "“Mini avalanche” impact",
			RideSledTrain = "Sled train",
			GearGrapple = "Mountain grapple",
			SnowCannonGold = "Golden snow cannon",
			GroomerGold = "Golden groomer",
			AuraBlizzard = "Blizzard aura",
			FrameEmberIce = "Ember and ice frame",
			ImpactIceStatue = "“Ice statue” impact",
			GearParaglider = "Paraglider",
			SkyAurora = "Northern lights",
			FrameAurora = "Aurora name frame",
			GearAuroraBoard = "Aurora flying board",
			LtdFrameEclipse = "“Eclipse” frame",
			SnowmobPioneer = "Pioneer snowmobile",
		},
	},
})

-- Nom affiché d'un objet de la collection (Config/Catalog) ; l'identifiant si inconnu.
function Strings.ItemName(id: string): string
	local name = (Strings.Collection.Items :: any)[id] or (Strings.Collection.Retired :: any)[id]
	return if typeof(name) == "string" then name else id
end

-- Nom d'une page d'album depuis sa clé ("r:<rareté>" ou "c:<catégorie>", Types/Shop.AlbumPageKey) ; la clé si inconnue.
function Strings.AlbumPageName(key: string): string
	local kind, id = string.match(key, "^(%a):(%a+)$")
	if kind == "r" and id then
		local name = (Strings.Rarity.Names :: any)[id]
		if name then
			return Strings.Fill(Strings.Collection.RarityPage, { rarity = name })
		end
	elseif kind == "c" and id then
		local name = (Strings.Collection.Categories :: any)[id]
		if name then
			return name
		end
	end
	return key
end

-- Ouverture des coffres (DEC-097 point 23, docs/ui/OUVERTURE_COFFRE.md). Compteur de garantie : ligne NEUTRE
-- (ECONOMIE_BOUTIQUE_V2 §2.8 : aucun « plus que », aucun point d'exclamation, jamais à côté d'un bouton d'achat).
-- Longueurs : ligne de garantie 44 caractères au plus, messages 60 au plus, boutons 18 au plus.
Strings.Chest = deepFreeze({
	-- DEC-188 / DEC-189 (16/12) : un seul coffre (identifiant Pine) ; les anciens genres ne se gagnent plus qu'en
	-- cadeau (quêtes, cadeau du jour) et gardent leurs meilleures chances.
	Kinds = {
		Pine = "Coffre de la station",
		Alpine = "Coffre cadeau (bon)",
		Summit = "Coffre cadeau (très bon)",
		Glow = "Coffre cadeau (excellent)",
	},
	-- DEC-189 : passage d'un palier de la vallée (ChestState.upgrade : la chance Légendaire monte).
	Upgraded = "Coffre amélioré ! Légendaire : {pct}",
	PityIn = "{rarity} garanti dans {n} coffres", -- « Divin garanti dans 12 coffres » (exemple du créateur)
	PityNext = "{rarity} garanti au prochain coffre",
	OrBetter = "{rarity} ou mieux",
	Batch = "× {n}", -- cartouche de laiton sur le coffre d'un lot
	-- Bandes (ouverture multiple).
	StripsTitle = "Ouverture de {n} coffres",
	StripsTitleOne = "Ouverture du coffre", -- un seul coffre : une bande (2026-12-10)
	Skip = "Passer",
	-- Aide du bouton « Passer » de l'arène (DEC-160 point 5 : Rond seulement à la manette ; Espace ou Entrée au clavier).
	SkipHint = {
		Gamepad = "◯ Passer",
		KeyboardMouse = "Espace : passer",
		Touch = "Passer",
	},
	-- Même bouton quand le dernier coffre d'un lot est montré : « Continuer » mène au résumé.
	ContinueHint = {
		Gamepad = "◯ Continuer",
		KeyboardMouse = "Espace : continuer",
		Touch = "Continuer",
	},
	-- Résumé.
	SummaryTitle = "Tes trouvailles",
	SummaryCount = "{n} objets",
	InCollection = "Tout est rangé dans ta Collection.",
	Best = "Le plus beau",
	NewTag = "Nouveau",
	StarTag = "+1 ★",
	ShardsTag = "+{shards} éclats",
	-- Pourquoi le coffre n'est pas ouvert tout de suite (UI/ChestOpening.BlockReason).
	Blocked = {
		Race = "Pas pendant une course : ton coffre t'attend.",
		Cinematic = "Ton coffre s'ouvrira après la scène.",
		Build = "Pas pendant la construction.",
		Groomer = "Pas en conduisant la dameuse.",
		Window = "Ferme d'abord la fenêtre ouverte.",
		NoCharacter = "Attends d'être dans la vallée.",
		Moving = "Arrête-toi pour ouvrir ton coffre.",
		Snowmobile = "Descends de la motoneige pour ouvrir ton coffre.",
	},
	Waiting = "Ton coffre s'ouvrira juste après.",
	-- « Ouvrir encore » sur le résumé (DEC-097 point 28.1) : coffres DÉJÀ en réserve seulement, jamais un achat.
	Again = "Ouvrir encore",
	AgainCount = "Ouvrir encore {n}",
	-- Historique des 20 dernières ouvertures (DEC-097 point 28.2, UI/ChestHistory) : lecture seule.
	History = "Dernières ouvertures",
	HistoryEmpty = "Aucun coffre ouvert pour l'instant.",
	HistoryCount = "{n} dernières ouvertures",
	HistoryLine = "{item} · {rarity}",
	HistoryWhen = {
		Now = "à l'instant",
		Minutes = "il y a {n} min",
		Hours = "il y a {n} h",
		Days = "il y a {n} j",
	},
	HistoryHint = {
		Gamepad = "Haut / bas : faire défiler · Rond : fermer",
		KeyboardMouse = "Molette : faire défiler · Retour arrière : fermer",
		Touch = "Fais glisser pour voir la suite",
	},
	-- Menu de choix (UI/ChestPicker).
	PickerTitle = "Mes coffres",
	-- 2026-12-10 (soirée de test, docs/ui/HUD.md §10) : nouveau coffre en réserve (Marcel, quête) : comment l'ouvrir.
	NewInStock = {
		Gamepad = "Nouveau coffre ! Croix droite (Boutique), puis R1 : onglet Coffres.",
		KeyboardMouse = "Nouveau coffre ! Touche R (Boutique), puis l'onglet Coffres.",
		Touch = "Nouveau coffre ! Touche Boutique, puis l'onglet Coffres.",
	},
	NewInStockTitle = "Coffre en réserve",
	Stock = "{n} en réserve",
	Open = "Ouvrir",
	OpenCount = "Ouvrir {n}",
	Empty = "Aucun coffre en réserve. Les quêtes et le cadeau du jour en donnent.",
	OddsTitle = "Chances de ce coffre",
	OddsLine = "{rarity} : {pct}",
	-- DEC-189 (Play du 16/12) : sous le coffre unique, ce que le palier suivant de la vallée apporte.
	NextTierOdds = "🔒 Palier suivant : Légendaire {pct} (×{mult})",
	-- DEC-189 (Play du 16/12) : menu vide avant la mise en vente du coffre (N-ième client).
	SaleAt = "🔒 Le coffre de la station est en vente dès ton {skiers}e client ({now} / {skiers}). Les quêtes et le cadeau du jour en donnent aussi.",
	FrostOdds = "Givré : {pct}",
	DiamondOdds = "Diamant givré : {pct} des Légendaires ou mieux",
	-- CHANCES_PAR_OBJET §6.4 (hors des 100 %) ; QA m-4 (2026-12-10) : le pourcentage en plus du « 1 sur N » (règle
	-- Roblox des objets aléatoires payants) : « 1 sur 13 000, soit 0,0076923 % ».
	SecretOdds = "En plus de l'objet : objet secret, 1 sur {n}, soit {pct}",
	PickerHint = {
		Gamepad = "◀ ▶ : nombre · Croix : ouvrir ou acheter · Carré : détails · Rond : fermer",
		KeyboardMouse = "◀ ▶ : nombre · clic : ouvrir ou acheter · Retour arrière : fermer",
		Touch = "◀ ▶ : nombre · touche un coffre pour l'ouvrir ou l'acheter",
	},
	-- DEC-123 : achat d'un coffre en € du jeu (UI/ChestLaunchRules ; menu des coffres et « Détails »). Ton neutre :
	-- aucun point d'exclamation, aucun « plus que », aucun compte à rebours.
	Buy = {
		Label = "Acheter · {price}", -- « Acheter · 12 345 € »
		Pending = "Achat en cours…",
		Missing = "Il te manque {amount}",
		NoAnswer = "Pas de réponse du serveur. Réessaie dans un moment.",
		Errors = {
			Funds = "Pas assez d'argent pour ce coffre.",
			Locked = "Ce coffre n'est pas encore en vente.",
			Unavailable = "Achat impossible pour le moment.",
			Invalid = "Achat impossible pour le moment.",
			NotLoaded = "Ta station se charge encore. Réessaie dans un instant.",
			Cap = "Ta réserve d'éclats est pleine : utilise-les à l'atelier avant d'acheter.",
			Busy = "Un achat est déjà en cours.",
		},
	},
	-- DEC-119 / DEC-120 : titre du coffre de glace sur la scène d'ouverture (ChestResult.ice = plancher).
	Ice = {
		Epic = "Coffre de glace · Épique ou mieux",
		Legendary = "Clé de glace · Légendaire ou mieux",
		Other = "Coffre de glace",
	},
})

-- Fenêtre « Détails » des chances d'un coffre (DEC-118, UI/ChestOddsView, règles UI/ChestOddsRules) :
-- docs/ui/COFFRES_CHANCES_UI.md. Règles de Roblox (docs/gemini/RELECTURE_COFFRES_LANCEMENT.md §1) : bouton qui porte
-- le MOT « Détails », chaque objet avec sa chance, mention d'arrondi, garantie et chocolat en chiffres. Ton neutre :
-- aucun point d'exclamation, aucun « plus que », aucune phrase qui pousse à acheter. Coffre = « chest » en anglais.
Strings.Odds = deepFreeze({
	IsEnglish = false,
	Details = "Détails", -- bouton : un MOT, jamais un simple (i)
	Title = "Contenu et chances",
	Loading = "Chargement des chances…",
	Unavailable = "Chances indisponibles pour l'instant. Réessaie dans un moment.",
	-- 2026-12-10 : refus « Unavailable » de ChestOddsRequest (coffres éteints côté serveur). Ton neutre, sans « ! ».
	Off = "Les coffres arrivent bientôt.",
	-- QA m-8 : aucune réponse du serveur après ChestOddsRules.LoadTimeout secondes.
	Timeout = "Chances indisponibles pour le moment.",
	TimeoutFallback = "Chances indisponibles pour le moment : voici les chances par rareté.",
	GroupTitle = "{rarity} · {pct}",
	SharedPct = "Chance de chaque objet ci-dessous : {pct}",
	ItemOne = "1 objet",
	ItemCount = "{n} objets",
	OneIn = "1 sur {n}",
	FrostOneIn = "givré : 1 sur {n}",
	DiamondOneIn = "diamant givré : 1 sur {n}",
	Owned = "déjà possédé → {n} éclats",
	OwnedNoShards = "déjà possédé",
	Rounded = "Chances arrondies : le total affiché peut ne pas faire exactement 100 %.",
	OrBetter = "{rarity} ou mieux",
	PityDue = "Garanti : {rarity} au plus tard au {nth} coffre (encore {left})",
	PityCount = "Où tu en es : {opens} / {threshold}",
	PityActive = "Garantie active : cette ouverture donne au moins un objet {rarity}",
	PityNextPct = "Chance d'avoir {rarity} à la prochaine ouverture : {pct}",
	Luck = "Chocolat de chance actif : chances mises à jour",
	LuckCup = "{n} tasse : +{pct} de chances de variantes (givré, diamant)",
	LuckCups = "{n} tasses : +{pct} de chances de variantes (givré, diamant)",
	Variants = "Variantes de l'objet tiré",
	Restricted = "Ici, les coffres se gagnent avec les quêtes et les cadeaux.",
	Buy = "Acheter",
	Close = "Fermer",
	Hint = {
		Gamepad = "Haut / bas : défiler · ◀ ▶ : rareté · Rond : fermer",
		KeyboardMouse = "Molette : défiler · ◀ ▶ : rareté · Retour arrière : fermer",
		Touch = "Fais glisser pour voir la suite",
	},
	English = {
		IsEnglish = true,
		Details = "Details",
		Title = "Contents and odds",
		Loading = "Loading odds…",
		Unavailable = "Odds unavailable right now. Try again in a moment.",
		Off = "Chests are coming soon.",
		Timeout = "Odds unavailable for now.",
		TimeoutFallback = "Odds unavailable for now: here are the odds by rarity.",
		GroupTitle = "{rarity} · {pct}",
		SharedPct = "Chance of each item below: {pct}",
		ItemOne = "1 item",
		ItemCount = "{n} items",
		OneIn = "1 in {n}",
		FrostOneIn = "frosted: 1 in {n}",
		DiamondOneIn = "diamond frost: 1 in {n}",
		Owned = "already owned → {n} shards",
		OwnedNoShards = "already owned",
		Rounded = "Odds are rounded: the displayed total may not be exactly 100%.",
		OrBetter = "{rarity} or better",
		PityDue = "Guaranteed: {rarity} by your {nth} chest at the latest ({left} to go)",
		PityCount = "Your progress: {opens} / {threshold}",
		PityActive = "Guarantee active: this opening gives at least one {rarity} item",
		PityNextPct = "Chance of {rarity} on the next opening: {pct}",
		Luck = "Lucky hot chocolate active: odds updated",
		LuckCup = "{n} cup: +{pct} variant chance (frost, diamond)",
		LuckCups = "{n} cups: +{pct} variant chance (frost, diamond)",
		Variants = "Variants of the item you get",
		Restricted = "Here, chests are earned through quests and gifts.",
		Buy = "Buy",
		Close = "Close",
		Hint = {
			Gamepad = "Up / down: scroll · ◀ ▶: rarity · Circle: close",
			KeyboardMouse = "Wheel: scroll · ◀ ▶: rarity · Backspace: close",
			Touch = "Swipe to see more",
		},
	},
})

-- Annonces sur le serveur (DEC-097 points 14 à 16) : docs/ui/SAC_ET_REVELATION.md §4. 2 lignes au plus.
Strings.Banner = deepFreeze({
	DiamondFrost = "{player} a trouvé {item} en diamant givré, n° {serial} !",
	DiamondFrostNoSerial = "{player} a trouvé {item} en diamant givré !",
	DiamondFrostNoItem = "{player} a trouvé un objet en diamant givré !",
	GoldenSnow = "{player} a secoué la boule à neige : neige dorée sur la vallée !",
	-- Aurore boréale lancée par un autre joueur (UI/ConsumablesHud ; DEC-136 point 2).
	Aurora = "{player} a lancé une aurore boréale : givrés et diamants ×2 pour tout le serveur !",
	AuroraAnon = "Une aurore boréale brille : givrés et diamants ×2 pour tout le serveur !",
})

-- Achats satisfaisants (DEC-095, docs/design/ACHATS_SATISFAISANTS.md §8, docs/ui/ACHATS_SATISFAISANTS_UI.md).
-- Montants déjà mis en forme par UI/PurchaseJoyRules (« 37,9 M € »). Aucun compte à rebours, aucun « plus que n
-- achats » (U9). Longueurs : titre de bandeau 40 caractères au plus, ligne 60 au plus.
Strings.Joy = deepFreeze({
	-- Créateur (2026-12-12) : une seule unité affichée, €/s. {amount} PAR SECONDE (UI/IncomeLineRules.PerMinuteAmount :
	-- « 0,7 € », « 15 € », « 12,4 K € ») ; les valeurs serveur restent en unités par minute.
	Gain = "+{amount}/s",
	Income = "Recette : {amount}/s", -- U2 : recette après l'achat pendant 2 s
	Effects = {
		Patience = "+{value} s de patience",
		Seats = "+{value} places",
		Beauty = "+{value} beauté",
		Arrivals = "+{value} skieurs/min",
		OfflineMinutes = "+{value} min d'absence payées",
		Style = "Nouveau style",
	},
	Lines = { -- Config/EconomyRenown.EndlessLines
		WelcomeSign = "Accueil",
		TBar = "Téléski",
		Chair = "Télésiège",
		Counter = "Guichet",
		Rental = "Location",
		Cafe = "Café",
	},
	LineStar = "★ {stars} · {line} · {gain}",
	LineStarTitle = "Nouvelle étoile !",
	NextStar = "Prochaine étoile dans {n} niveaux",
	NextStarOne = "Prochaine étoile au prochain niveau",
	LineShare = "{line} : {amount}/s", -- {amount} PAR SECONDE (lineCentsPerMin ÷ 60, IncomeLineRules.PerMinuteAmount)
	-- Grands paliers de ligne (§3.3) : un élément de décor ajouté au bâtiment, dans cet ordre.
	Grand = {
		"fanions",
		"guirlande lumineuse",
		"enseigne sculptée",
		"drapeaux de la station",
		"lanternes dorées",
		"enseigne dorée",
		"sapin illuminé",
		"couronne de Marcel",
	},
	GrandTitle = "{line} · grand palier {n}",
	GrandText = "Nouveau décor : {decor}",
	NextGrand = "Prochain grand palier : {decor} au niveau {level}",
	BuyAll = "{levels} niveaux · {gain}",
	BuyAllStars = "{levels} niveaux · {gain} · {stars} ★",
	RenownTitle = "Palier de renommée : {name}",
	RenownText = "Clients ×{mult}",
	Chalets = { "Grand chalet", "Refuge de la forêt", "Chalet du lac gelé" },
	ChaletPiece = "{chalet} · {count} / {total}",
	ChaletOpened = "{chalet} ouvre ses portes !",
	StyleTitle = "Nouveau style !",
	StyleText = "{owned} / {total} styles",
	ExceptionTitle = "Grand achat n° {n} !",
	PartOpened = "Nouveaux niveaux ouverts : partie {part} / {parts}",
	MilestoneTitle = "{count}e achat !",
	MilestoneChest = "{chest} offert",
	Chests = {
		Pine = "Coffre en pin",
		Alpine = "Coffre alpin",
		Summit = "Coffre du sommet",
		Glow = "Coffre de l'aurore",
	},
})

-- Motoneige du joueur (DEC-097 points 12, 14 et 27 ; docs/ui/MOTONEIGE_UI.md). Les 11 premières clés sont lues par
-- Controllers/SnowmobileController (mêmes clés que son FALLBACK) ; le reste par UI/SnowmobileUi.
-- Longueurs : messages 60 caractères au plus, aides 16 au plus, boutons tactiles 12 au plus.
Strings.Snowmobile = deepFreeze({
	Refused = "Impossible de prendre la motoneige ici.",
	Locked = "La motoneige se débloque plus tard dans l'aventure.",
	Busy = "Tu fais déjà autre chose.",
	OutOfZone = "Pas de place pour la motoneige ici.",
	Overlap = "Quelque chose gêne devant toi.",
	Full = "Il n'y a plus de place derrière.",
	TooFar = "Approche-toi de la motoneige.",
	NotOwner = "Seuls les amis du conducteur peuvent monter derrière.",
	Unavailable = "La motoneige n'est pas disponible.",
	Driver = "Le conducteur s'est arrêté : tu descends.",
	Race = "Course en cours : la motoneige attendra.",
	-- Écran de conduite (UI/SnowmobileUi).
	Title = "Motoneige",
	Speed = "{n} km/h",
	Reverse = "Marche arrière",
	Passenger = "Derrière {name}",
	PassengerNoName = "Passager",
	Throttle = "Accélérer",
	Brake = "Freiner",
	Steer = "Diriger",
	Exit = "Descendre",
	-- Invite distincte (relecture QA m6) : la même touche sort sa propre motoneige quand aucune place n'est proposée.
	Board = "Monter derrière {name}",
	BoardNoName = "Monter derrière",
	-- Boutons tactiles (maintenus : Accélérer, Freiner).
	TouchThrottle = "Accélérer",
	TouchBrake = "Freiner",
	TouchExit = "Descendre",
	-- Écran des habillages (2026-12-11, UI/SnowmobileUi ; Remote SnowmobileSkinEquip). Étiquette 16 caractères au plus,
	-- boutons 22, lignes 60.
	Skins = "Habillage", -- étiquette au-dessus de l'écran de conduite (croix haut / L / toucher)
	SkinsTitle = "Habillages", -- enseigne de la fenêtre
	SkinNote = "Ton choix vaut pour ta prochaine sortie en motoneige.",
	SkinOrigin = "Origine",
	SkinOriginRarity = "D'origine",
	SkinEquip = "Équiper",
	SkinEquipped = "✔ Équipé",
	SkinLockedButton = "🔒 Verrouillé",
	SkinActive = "✔ En place",
	SkinActiveAuto = "✔ En place (auto)",
	SkinLocked = "🔒 Pas encore à toi",
	SkinAuto = "Le plus rare (auto)",
	SkinAutoOn = "✔ Le plus rare (auto)",
	SkinClose = "Fermer",
	SkinDone = "{name} : pour ta prochaine sortie.",
	SkinDoneAuto = "Ton habillage le plus rare : pour ta prochaine sortie.",
	SkinHelpPad = "Croix : Équiper · Triangle : le plus rare · Rond : fermer",
	SkinHelpKeys = "Clic : Équiper · Retour arrière : fermer",
	SkinHelpTouch = "Touche « Équiper » sous une carte.",
	SkinRefused = {
		Locked = "Tu n'as pas encore cet habillage : gagne-le aux coffres.",
		Invalid = "Cet habillage n'existe pas.",
		Unavailable = "La motoneige n'est pas disponible.",
		Default = "Impossible de changer d'habillage pour l'instant.",
	},
})

-- Menu « Construire » à 3 onglets Bâtir · Décor · Modèles (DEC-098, docs/ui/CONSTRUIRE_MODELES.md). Noms et notes des
-- plans : Strings.Models ; quartiers : Strings.Quarter (docs/narrative/CARNET_PLANS_EMILE.md, accepté).
-- Lus par UI/BuildMenuRules, UI/DecorPicker, UI/DecorAutoCard, UI/SnowCurtain et UI/BuildTray (cartes de plan).
-- Longueurs : onglets 10 caractères, noms de plan 26, aides 16, lignes de fiche 60, annonces 60.
Strings.BuildMenu = deepFreeze({
	Tabs = { Build = "Bâtir", Decor = "Décor", Models = "Modèles" },
	-- Onglet Bâtir (2 pressions : Croix -> caméra 1 s sur l'endroit -> Croix)
	BuildHere = "Construire ici",
	BuildLook = "Voici sa place",
	-- Onglet Modèles : cartes « plan d'Émile »
	PlanTitle = "Plan n° {n} · {name}",
	PlanNumber = "Plan n° {n}",
	CurrentPlan = "Mon plan",
	Free = "Gratuit",
	UnlockLater = "Quand la station sera prête",
	LockedLine = "Marcel l'ouvrira avec : {condition}",
	CurrentLine = "C'est le plan de ta station.",
	AdoptLine = "Rien ne se perd : tout se déplace avec toi.",
	CooldownLine = "La vallée se redessine : encore {seconds} s",
	Preview = "Aperçu",
	Adopt = "Adopter",
	PreviewBanner = "Aperçu · {name}",
	Adopted = "Nouveau plan : {name}",
	-- Conditions des plans fermés (clé `condition` de Config/StationModels, contrat provisoire §6.1 de la spec)
	Unlock = {
		Start = "Dès le début",
		Notebook = "le carnet de Marcel",
		Clients1000 = "le 1 000e client",
		Tier3 = "le palier 3 de renommée",
		Tier4 = "le palier 4 de renommée",
		Tier5 = "le palier 5 de renommée",
		Tier6 = "le palier 6 de renommée",
		Tier8 = "le palier 8 de renommée",
		AltBar = "construire le bar d'altitude",
		Village = "finir le village (25 plaques)",
		Chapter7 = "l'éclairage de nuit (chapitre 7)",
	},
	-- Onglet Décor
	SlotEmpty = "Vide",
	SlotPinned = "Choisi à la main",
	SlotAt = "{type} · {place}",
	SlotCount = "Emplacement {i} / {n}",
	Choose = "Choisir",
	PlaceObject = "Poser",
	Remove = "Retirer",
	PickerTitle = "{type} : tes objets",
	PickerEmpty = "Aucun objet de ce type : la base est en dessous.",
	BaseWord = "Base",
	BaseFree = "Base · en réserve",
	BasePrice = "Base · {price}",
	PlacedHere = "Posé ici",
	PlacedElsewhere = "Posé ailleurs : il sera déplacé",
	-- « Décorer pour moi » (Carré, 3 pressions avec la confirmation)
	Auto = "Décorer pour moi",
	AutoCost = "Décorer pour moi · {price}",
	AutoFree = "Décorer pour moi · gratuit",
	AutoNothing = "Tout est déjà décoré",
	AutoTitle = "Décorer pour moi",
	AutoLines = {
		Keep = "Tes choix à la main ne bougent pas.",
		Best = "Les plus beaux objets vont aux plus beaux endroits.",
	},
	AutoConfirm = "Décorer",
	AutoRedo = "Tout refaire",
	AutoRedoConfirm = "Tout refaire ? Tes choix à la main seront aussi revus.",
	AutoRedoYes = "Oui, tout refaire",
	AutoPlaced = "{n} objets posés",
	AutoPlacedOne = "1 objet posé",
	AutoEmpty = "{n} emplacements restent vides",
	AutoEmptyOne = "1 emplacement reste vide",
	Cancel = "Annuler",
	-- Dans le monde (Carré près d'un emplacement vide) et carte de révélation (« Poser »)
	WorldPrompt = "Décorer ici",
	RevealPlace = "Poser",
	NoFreeSlot = "Aucun emplacement libre : remplace un objet",
	-- Types d'emplacements (MODELES_STATION annexe A)
	Types = {
		Fir = "Sapin",
		BigFir = "Grand sapin",
		Bench = "Banc",
		Lamp = "Lampadaire",
		PathLight = "Borne lumineuse",
		Garland = "Guirlande",
		Deckchair = "Transat",
		Parasol = "Parasol",
		Snowman = "Bonhomme",
		Igloo = "Igloo",
		Flag = "Drapeau",
		Arch = "Arche",
		SmallDecor = "Petit décor",
		Monument = "Monument",
		Facade = "Façade",
	},
	TypeIcons = {
		Fir = "FirSmall",
		BigFir = "FirLarge",
		Bench = "Bench",
		Lamp = "Lamp",
		PathLight = "BollardLight",
		Garland = "Bunting",
		Deckchair = "Deckchair",
		Parasol = "Parasol",
		Snowman = "Snowman",
		Igloo = "VillageIgloo",
		Flag = "FlagPole",
		Arch = "WelcomeArch",
		SmallDecor = "SledWood",
		Monument = "Summit",
		Facade = "Chalet",
	},
	-- Bases sans coffre (nom affiché d'une base, clé `baseKey`)
	Bases = {
		FirSmall = "Petit sapin",
		Fir = "Sapin",
		FirSnow = "Sapin enneigé",
		FirLarge = "Grand sapin",
		Bench = "Banc",
		Lamp = "Lampadaire",
		BollardLight = "Borne",
		Bunting = "Fanions du Réveil",
		Deckchair = "Transat",
		Parasol = "Parasol",
		Snowman = "Bonhomme de neige",
		GardenIgloo = "Igloo de jardin",
		FlagPole = "Mât et drapeau",
		WelcomeArch = "Arche d'accueil",
		SledWood = "Luge en bois",
		Woodpile = "Tas de bois",
		SkiRack = "Râtelier à skis",
		SnowSculpture = "Sculpture de neige",
	},
	-- Lieux près desquels se trouve un emplacement (clé `place` du contrat)
	Places = {
		Counter = "guichet",
		Rental = "location",
		Cafe = "café",
		Buvette = "buvette",
		Village = "village",
		Square = "place",
		Lift = "téléski",
		Slopes = "pistes",
		School = "école",
		Hotel = "hôtel",
		Station = "gare",
		Path = "allée",
	},
	-- Refus (codes du serveur, contrat provisoire §6.3 de la spec) : 60 caractères au plus
	Refusals = {
		Locked = "Ce plan n'est pas encore retrouvé.",
		Current = "C'est déjà ton plan.",
		Cooldown = "La vallée se redessine : patiente un instant.",
		Grooming = "Termine le damage d'abord.",
		Race = "Après la course.",
		Maintenance = "Patiente : la vallée se prépare.",
		Collaborator = "Seul le propriétaire de la station peut faire ça.",
		Funds = "Pas assez d'argent.",
		NotOwned = "Tu n'as plus cet objet.",
		WrongType = "Cet objet ne va pas sur cet emplacement.",
		Busy = "Un instant, la station travaille.",
		Other = "Impossible pour le moment.",
	},
	-- Fiche du palier (quartier de renommée, Strings.Quarter) ; {pct} : Config/EconomyRenown.Quarters
	QuarterSheet = "Quartier : {name} (+{pct} % de visiteurs)",
})

-- Plans d'Émile (DEC-098, docs/narrative/CARNET_PLANS_EMILE.md §2 et §3.1, accepté) : clés de la narration
-- `Models.Plan.<Id>.Name` / `.Note` (note d'Émile au crayon sur la page, 14 mots au plus), `Models.Locked.Later` (en
-- haut des 7 pages « pour plus tard »), `Models.Unlocked` (annonce du déblocage). Noms : 26 caractères au plus.
Strings.Models = deepFreeze({
	Plan = {
		Heritage = {
			Name = "Autour du guichet",
			Note = "Tout près du guichet : comme ça, personne ne se perd.",
		},
		BuvetteStreet = {
			Name = "La rue de la buvette",
			Note = "Une rue du guichet à la buvette. Ça sentira le chocolat chaud !",
		},
		OldStation = {
			Name = "Côté vieille gare",
			Note = "Tout tourné vers ma gare, là où arrivent les skieurs.",
		},
		TwoBanks = {
			Name = "Les deux rives",
			Note = "Une grande rue, des maisons des deux côtés : deux rives qui se font signe.",
		},
		FirHamlets = {
			Name = "Les hameaux des sapins",
			Note = "Des petits hameaux cachés dans les sapins. Des igloos au bord, pour les enfants.",
		},
		Perched = {
			Name = "La station perchée",
			Note = "Monter le cœur de la station tout là-haut. Quelle vue !",
		},
		GrandRue = {
			Name = "La Grand-Rue",
			Note = "Des façades bien alignées, des guirlandes d'un toit à l'autre.",
		},
		VillageSquare = {
			Name = "La place du village",
			Note = "Une place ronde : la patinoire d'un côté, le restaurant en face.",
		},
		Lights = {
			Name = "Le village des lumières",
			Note = "La nuit aussi, ma station doit briller. Deux fois plus de lumières !",
		},
		WholeValley = {
			Name = "La vallée entière",
			Note = "Un jour, des skieurs dans toute la vallée. Il faut rêver grand !",
		},
	},
	Locked = { Later = "Plus tard" },
	Unlocked = "Nouveau plan de Marcel : {plan}",
	-- Page « Nouveau plan d'Émile » (UI/PlanUnlockPage, docs/ui/CONSTRUIRE_MODELES.md §2.6) : titre sur le cuir (22
	-- caractères au plus) et bouton qui ouvre Modèles sur l'aperçu du plan (manette : Triangle, clavier : B).
	PageTitle = "Nouveau plan de Marcel",
	See = "Voir",
})

-- Quartiers de renommée (DEC-098, MODELES_STATION §9 bis ; CARNET_PLANS_EMILE §3.2 et §3.3, accepté) : clés de la
-- narration `Quarter.<n>.Name` / `.Opened`, n = palier 6 à 10 ; une annonce par quartier (accord du verbe). {pct} vient
-- de Config/EconomyRenown.Quarters (jamais de nombre écrit ici). Annonce : 8 mots au plus.
Strings.Quarter = deepFreeze({
	[6] = { Name = "Les Sorbiers", Opened = "Les Sorbiers s'éveillent : +{pct} % de visiteurs !" },
	[7] = { Name = "Les Balcons", Opened = "Les Balcons s'éveillent : +{pct} % de visiteurs !" },
	[8] = { Name = "Les Myrtilles", Opened = "Les Myrtilles s'éveillent : +{pct} % de visiteurs !" },
	[9] = { Name = "Le Quartier du train", Opened = "Le Quartier du train s'éveille : +{pct} % de visiteurs !" },
	[10] = { Name = "Le Pré de Marcel", Opened = "Le Pré de Marcel s'éveille : +{pct} % de visiteurs !" },
})

-- Barre d'objets équipables (demande du créateur, 2026-12-09 : « déséquiper le ski » ; Config/Equipment, UI/EquipBar,
-- Controllers/EquipController). Écrit par le Lead Luau (exception accordée par le Studio Director) : À RELIRE par ui-ux.
-- Items[id] : Name (légende de la place), Equip (verbe pour le prendre), Unequip (verbe pour le ranger). Aide de la
-- touche « objet suivant » : « [R2] Déchausser » (skis choisis) / « [R2] Chausser » (mains libres). Anglais : English.
Strings.Equip = deepFreeze({
	Items = {
		Hand = { Name = "Mains libres", Equip = "Mains libres", Unequip = "Mains libres" },
		Skis = { Name = "Skis de Marcel", Equip = "Chausser", Unequip = "Déchausser" },
	},
	Worn = "Skis chaussés",
	Removed = "Skis déchaussés : tu marches",
	Busy = "Pas en pleine descente", -- refus de changer d'objet (EquipBar.Refuse)
	English = { -- traduction future (non affichée)
		Items = {
			Hand = { Name = "Free hands", Equip = "Free hands", Unequip = "Free hands" },
			Skis = { Name = "Marcel's skis", Equip = "Put on", Unequip = "Take off" },
		},
		Worn = "Skis on",
		Removed = "Skis off: you're walking",
		Busy = "Not mid-run",
	},
})

-- Projecteur du nouveau début (DEC-108, UI/Spotlight ; scénario docs/reports/point-tuto-scenario-2026-12-09.md §2) :
-- bulles de 8 mots au plus, jamais d'ordre sec. Relu par ui-ux (2026-12-09).
Strings.Spotlight = deepFreeze({
	HintPad = "Marche sur la plaque",
	HintServe = "Encaisse les clients",
	HintHire = "Embauche Léa",
	HintUpgrade = "Plus beau = plus de clients",
	HintSkill = "Choisis ta 1re compétence",
	HintSkillOpen = "Ouvre Ma station",
	HintCapacity = "File pleine : ajoute de la capacité",
	-- Test PS5 du 2026-12-11 (Lead Luau, À RELIRE par ui-ux) : présentation de chaque bouton du HUD quand il apparaît
	-- au nouveau début (Controllers/SpotlightController, écran grisé sur le bouton, une phrase).
	HintTileJournal = "Tes quêtes : objectifs et récompenses",
	HintTileMap = "La carte : toute ta vallée",
	HintTileStation = "Améliorations : fais grandir ta station",
	-- DEC-164 (ui-ux, 2026-12-12) : même guide, montré juste après l'embauche de Léa (UI/LeaUpgradeRules) ; 8 mots.
	HintTileStationLea = "Léa tient le guichet. Améliore ta station ici !",
	HintTileBuild = "Construire : pistes, remontées, bâtiments",
	-- 2e essai du créateur (2026-12-10) : « Passer » seul ne disait pas ce qu'il passe. Le bouton n'est montré que
	-- pendant l'aide (faisceau et bulle, ou écran grisé), jamais pendant le jeu normal.
	-- 2026-12-11 (PLAN_AIDES §7.0, validé par le créateur ; modification minimale du Lead, À RELIRE par ui-ux) : on
	-- passe d'un appui sur Croix (icône dessinée à côté), Espace / Entrée, ou en touchant l'écran.
	Skip = "Compris",
	SkipKeyboard = "Compris (Espace)",
	SkipTouch = "Touche pour continuer",
	English = { -- traduction future (non affichée)
		HintPad = "Step on the plate",
		HintServe = "Serve the customers",
		HintHire = "Hire Léa",
		HintUpgrade = "Prettier = more customers",
		HintSkill = "Pick your first skill",
		HintSkillOpen = "Open My Resort",
		HintCapacity = "Queue full: add capacity",
		HintTileJournal = "Your quests: goals and rewards",
		HintTileMap = "The map: your whole valley",
		HintTileStation = "Upgrades: grow your resort",
		HintTileStationLea = "Léa runs the ticket booth. Upgrade your resort here!",
		HintTileBuild = "Build: slopes, lifts, buildings",
		Skip = "Got it",
		SkipKeyboard = "Got it (Space)",
		SkipTouch = "Tap to continue",
	},
})

-- Réparation jouée du téléski de Steve (DEC-110 technique 1, UI/RepairButton). « Tap » : réglage « Appui simple au
-- lieu de maintenir » (accessibilité). Relu par ui-ux (2026-12-09).
Strings.HeritageBolt = deepFreeze({
	Hold = "Maintiens pour réparer",
	Tap = "Appuie pour réparer",
	Done = "Serré !",
	Marker = "Le dernier boulon",
	-- DEC-145 : bandeau « prochain » du guidage (nouveau début, après le café).
	Next = "Répare le téléski de Marcel",
	English = { -- traduction future (non affichée)
		Hold = "Hold to repair",
		Tap = "Press to repair",
		Done = "Tight!",
		Marker = "The last bolt",
		Next = "Repair Marcel's T-bar",
	},
})

-- Menus v2 (DEC-113, docs/ui/MENUS_V2.md) : socle commun (bouton Fermer, aides de touches), « Ma station » en panneau de
-- la cabane du gardien (B), « Quêtes » en carnet de terrain de Steve (A). Textes affichés en français ; `English` :
-- traduction future (non affichée). Majuscules seulement sur les tampons et le titre gravé.
Strings.MenusV2 = deepFreeze({
	Close = "Fermer",
	-- Touches du clavier dessinées en touches (keycaps) ; les flèches sont dessinées (aucun glyphe ← → dans la police).
	Keys = {
		Backspace = "Retour",
		BackspaceLong = "Retour arrière",
		Click = "clic",
		Wheel = "molette",
	},
	-- Noms des boutons de manette quand Roblox ne donne pas d'icône (GetImageForKeyCode vide).
	Pads = {
		ButtonA = "Croix",
		ButtonB = "Rond",
		ButtonX = "Carré",
		ButtonY = "Triangle",
		ButtonL1 = "L1",
		ButtonR1 = "R1",
		ButtonL2 = "L2",
		ButtonR2 = "R2",
		DPadUp = "Haut",
		DPadDown = "Bas",
	},
	Hints = {
		Tabs = "Onglets",
		Groom = "Damer",
		Choose = "Choisir",
		Trees = "Sapins",
		NextBuy = "Prochain achat",
		Close = "Fermer",
		Click = "clic",
		Wheel = "molette",
		Scroll = "défiler",
		Goto = "Y aller",
		Replay = "Revoir la prise en main",
		ClickOr = "Clic ou",
		JournalTabs = "onglets",
		JournalClose = "fermer",
	},
	Station = {
		Title = "MA STATION",
		NoteTitle = "NOTE DE LA STATION",
		NoNote = "—",
		Reputation = "Réputation {n}",
		-- Créateur (2026-12-12) : le nombre de skieurs quitte le HUD ; il se lit ici, en bas de la colonne de la note
		-- (UI/StationBoardView). « 0 skieur » au singulier (CarnetRules.SkiersKey).
		SkiersOne = "{n} skieur dans ta station",
		SkiersMany = "{n} skieurs dans ta station",
		-- DEC-181 (décision 2 du créateur, 2026-12-15) : les compteurs quittent le HUD (€/s seulement) et se lisent ici.
		SkiersStats = "{rate} skieurs/min · record {best}\n{total} skieurs accueillis depuis le début",
		Pass = "FORFAIT",
		Attract = "Attrait ×{value}",
		BeautyEarn = "rapporte {earn}",
		WeakValue = "{value} · à améliorer",
		Bulletin = "Bulletin du jour",
		Weak = "À AMÉLIORER",
	},
	Journal = {
		Title = "Quêtes",
		LetterTitle = "La lettre de Marcel",
		Stamps = {
			Open = "EN COURS",
			Done = "RÉUSSIE",
			Locked = "À VENIR",
		},
	},
	-- Carte (A, MENUS_V2 §4.3) : double page du carnet. Gauche : croquis de la vallée (provisoire tant que l'image de
	-- l'Art n'est pas livrée ; aucun numéro ni repère dessus sans l'accord du créateur) ; droite : la liste du Guide.
	Map = {
		Title = "Carte",
		SketchTitle = "La vallée",
		SketchNote = "Croquis provisoire",
		SketchHelp = "Les pas lumineux te guident sur place : choisis où aller sur la page de droite.",
		Peaks = "Les sommets",
		Slopes = "Les pistes",
		Village = "Le village",
		Base = "Le pied des pistes",
		Pin = "Pense-bête",
		HintsTouch = "Touche une ligne pour y aller",
	},
	English = { -- traduction future (non affichée)
		Close = "Close",
		Keys = { Backspace = "Back", BackspaceLong = "Backspace", Click = "click", Wheel = "wheel" },
		Pads = {
			ButtonA = "Cross",
			ButtonB = "Circle",
			ButtonX = "Square",
			ButtonY = "Triangle",
			ButtonL1 = "L1",
			ButtonR1 = "R1",
			ButtonL2 = "L2",
			ButtonR2 = "R2",
			DPadUp = "Up",
			DPadDown = "Down",
		},
		Hints = {
			Tabs = "Tabs",
			Groom = "Groom",
			Choose = "Choose",
			Trees = "Trees",
			NextBuy = "Next purchase",
			Close = "Close",
			Click = "click",
			Wheel = "wheel",
			Scroll = "scroll",
			Goto = "Go there",
			Replay = "Replay the tutorial",
			ClickOr = "Click or",
			JournalTabs = "tabs",
			JournalClose = "close",
		},
		Station = {
			Title = "MY RESORT",
			NoteTitle = "RESORT RATING",
			NoNote = "—",
			Reputation = "Reputation {n}",
			Pass = "LIFT PASS",
			Attract = "Appeal ×{value}",
			BeautyEarn = "earns {earn}",
			WeakValue = "{value} · needs work",
			Bulletin = "Today's bulletin",
			Weak = "NEEDS WORK",
		},
		Journal = {
			Title = "Quests",
			LetterTitle = "Marcel's letter",
			Stamps = { Open = "IN PROGRESS", Done = "DONE", Locked = "COMING" },
		},
		Map = {
			Title = "Map",
			SketchTitle = "The valley",
			SketchNote = "Temporary sketch",
			SketchHelp = "Glowing footprints guide you there: pick a place on the right page.",
			Peaks = "The peaks",
			Slopes = "The slopes",
			Village = "The village",
			Base = "The base area",
			Pin = "Reminder",
			HintsTouch = "Tap a line to go there",
		},
	},
})

-- ===== DEC-148 (A1, A3, A7) : notifications, caisse hors ligne, groupe Roblox (Lead, 2026-12-11, à relire par ui-ux) =====
-- Montrés en message court (Notices.Toast) juste avant la fenêtre Roblox ; textes de la fenêtre elle-même : Roblox.
Strings.Community = deepFreeze({
	NotifAsk = "Un cadeau t'attend chaque jour. On te prévient ?",
	GroupAsk = "Rejoins le groupe : un titre t'attend !",
	GroupThanks = "Bienvenue, habitant de la vallée !",
	ResidentTitle = "Habitant de la vallée",
	-- Ouverture du menu Roblox (le joueur va peut-être partir). {duration} : Strings.AbsenceDuration.
	BoxLeaving = "Ta caisse sera pleine dans {duration}",
})

-- ===== Lancement (DEC-118) : boutique Robux, célébration du pack, quêtes du jour (ui-ux, 2026-12-10) =====
-- Passe anti-IA (MENUS_V2 §9) : une ligne par élément, 6 mots au plus, aucun paragraphe. Aucun motif trompeur : pas
-- de « dernière chance », pas de culpabilisation ; le compte à rebours est le vrai temps restant (DEC-101).
-- `English` : traduction future (non affichée).

-- Boutique Robux (UI/RobuxShopView) : pack « Pionnier » (DEC-107), pass VIP (DEC-101), pass ×2 (DEC-107 D).
-- PORTÉE DU ×2 À CONFIRMER par l'économie et le Lead (la ligne dit « argent gagné » sans préciser les sources).
Strings.RobuxShop = deepFreeze({
	Title = "Boutique",
	-- DEC-121 (QA B-1) : titre doré au-dessus des joueurs VIP (BillboardGui du Lead dans src/client/Controllers,
	-- couleur Monetization.Vip.ChatTagColor). Court, lisible de loin.
	VipTitle = "VIP",
	Price = "{n} Robux",
	Buy = "Acheter",
	Pending = "Patiente…",
	Owned = "À TOI", -- tampon d'un pass possédé
	Received = "REÇU", -- tampon du pack déjà acheté (visible jusqu'à la fin de ses 7 jours, DEC-135)
	Timer = "Encore {time}", -- temps réel restant, « 23:41:08 »
	Once = "Une seule fois, pendant 7 jours", -- DEC-135 (2026-12-11) : 24 h -> 7 jours
	Forever = "Pour toujours",
	Empty = "Rien en vitrine pour l'instant.",
	Close = "Fermer",
	Hints = { Buy = "Acheter", Choose = "Choisir", Close = "Fermer", Click = "clic" },
	HintsTouch = "Touche une offre pour l'acheter",
	Offers = {
		Pack = {
			Name = "Pack Pionnier",
			Lines = {
				-- DEC-126 : Pack.MinCents = 50 000 unités = 50 000 € ; espaces insécables (U+202F dans le nombre, U+00A0
				-- avant €, comme ChestLaunchRules) : le montant ne se coupe pas et la ligne garde 6 mots.
				"20 min de recette, 50\u{202F}000\u{00A0}€ minimum",
				"Clients ×2 pendant 30 min de jeu", -- COFFRES_V7 §22 : le ×2 du pack ne double que les clients
				"Motoneige Pionnier, rouge et bois",
				"Enseigne dorée sur ton guichet",
				"3 thermos de vitesse",
			},
		},
		Vip = {
			Name = "Pass VIP",
			-- DEC-121 : le belvédère VIP viendra avec la mise à jour 1 ; au lancement, titre doré et tag « VIP » seulement.
			Lines = { "Titre doré au-dessus de toi", "Tag « VIP » dans le chat" },
		},
		X2 = {
			Name = "Argent ×2",
			-- COFFRES_V7 §22 : le pass double ce que paient les clients ET tout ce qui se calcule sur la recette.
			-- 2e ligne raccourcie (« Primes, cadeaux et gains hors ligne aussi » : 41 caractères, limite 36).
			Lines = { "Tes clients paient ×2, pour toujours", "Primes, cadeaux, hors ligne aussi" },
		},
	},
	English = {
		Title = "Shop",
		VipTitle = "VIP",
		Price = "{n} Robux",
		Buy = "Buy",
		Pending = "Please wait…",
		Owned = "YOURS",
		Received = "RECEIVED",
		Timer = "{time} left",
		Once = "One time only, for 7 days",
		Forever = "Forever",
		Empty = "Nothing on display right now.",
		Close = "Close",
		Hints = { Buy = "Buy", Choose = "Choose", Close = "Close", Click = "click" },
		HintsTouch = "Tap an offer to buy it",
		Offers = {
			Pack = {
				Name = "Pioneer Pack",
				Lines = {
					"20 min of takings, at least €50,000", -- DEC-126 (×100)
					"Customers ×2 for 30 min of play",
					"Pioneer snowmobile, red and wood",
					"Golden sign on your counter",
					"3 speed thermoses",
				},
			},
			Vip = {
				Name = "VIP Pass",
				Lines = { "Golden title above you", "“VIP” tag in chat" },
			},
			X2 = {
				Name = "Money ×2",
				Lines = { "Your customers pay ×2, forever", "Bonuses, daily gifts and offline earnings too" },
			},
		},
	},
})

-- Célébration du pack (UI/PackCelebration, DEC-107) : Steve accueille le joueur. Réplique PROVISOIRE de l'ui-ux, À
-- RELIRE par narrative-designer (voix de Steve, NARRATIVE_BIBLE).
Strings.PackCelebration = deepFreeze({
	Title = "Bienvenue, pionnier !",
	Speaker = "Marcel",
	Line = "Merci ! Avec toi, ma vieille vallée revit.",
	Snowmobile = "Ta motoneige Pionnier est arrivée !",
	Items = { "Recette versée sur ton solde", "Clients ×2 pendant 30 min de jeu", "Enseigne dorée et 3 thermos" },
	Continue = "Super !",
	Skip = "Passer",
	English = {
		Title = "Welcome, pioneer!",
		Speaker = "Marcel",
		Line = "Thank you! With you, my old valley lives again.",
		Snowmobile = "Your Pioneer snowmobile has arrived!",
		Items = { "Takings added to your balance", "Customers ×2 for 30 min of play", "Golden sign and 3 thermoses" },
		Continue = "Great!",
		Skip = "Skip",
	},
})

-- Quêtes du jour (UI/DailyQuestsView, carnet de Steve, onglet « Du jour » à côté de « Histoire »). Titres des quêtes :
-- Strings.Quests (clé `titleKey`).
Strings.DailyQuests = deepFreeze({
	Title = "Quêtes",
	TabStory = "Histoire",
	TabDaily = "Du jour",
	Claim = "Réclamer",
	Claiming = "Patiente…",
	Ready = "RÉUSSIE", -- tampon : faite, à réclamer
	Claimed = "REÇU", -- tampon : récompense reçue
	Count = "{n} / {goal}",
	Reward = "Récompense : {reward}",
	AllDone = "Tout est fait pour aujourd'hui !",
	Empty = "Pas encore de quêtes du jour.",
	Reset = "Nouvelles quêtes dans {time}",
	Hours = "{h} h {m} min",
	HoursOnly = "{h} h",
	Minutes = "{m} min",
	Soon = "un instant",
	Hints = { Claim = "Réclamer", Choose = "Choisir", Tabs = "Histoire", Close = "Fermer", Click = "clic" },
	HintsTouch = "Touche une quête faite pour la réclamer",
	English = {
		Title = "Quests",
		TabStory = "Story",
		TabDaily = "Daily",
		Claim = "Claim",
		Claiming = "Please wait…",
		Ready = "DONE",
		Claimed = "CLAIMED",
		Count = "{n} / {goal}",
		Reward = "Reward: {reward}",
		AllDone = "All done for today!",
		Empty = "No daily quests yet.",
		Reset = "New quests in {time}",
		Hours = "{h} h {m} min",
		HoursOnly = "{h} h",
		Minutes = "{m} min",
		Soon = "a moment",
		Hints = { Claim = "Claim", Choose = "Choose", Tabs = "Story", Close = "Close", Click = "click" },
		HintsTouch = "Tap a finished quest to claim it",
	},
})

-- Séquence au démarrage (UI/BootScreen, docs/ui/DEMARRAGE.md ; demande du créateur du 2026-12-10, DEC-122) :
-- avertissement « flashs », écran de chargement, astuces, carte de la station d'un joueur qui revient, « Jouer »,
-- bandeau « Nouveautés ». Astuces : identifiants et drapeaux dans UI/BootConfig.Tips (chargement : conseils T seulement,
-- décision du créateur du 2026-12-10) ; annonces B et secrets S : BootConfig.Teasers / Secrets, page « Nouveautés »
-- (UI/NewsPage, textes ci-dessous inchangés). TOUTES LES ASTUCES ET LES
-- ANNONCES « BIENTÔT » SONT À VALIDER PAR LE CRÉATEUR (aucune date, aucun contenu payant ; secrets sans rien de la
-- bible §12). Une ligne lisible à la télé : 90 caractères au plus (tests/unit/BootSequence.spec).
Strings.Boot = deepFreeze({
	Title = "Mountain Empire Tycoon",
	Subtitle = "Deviens le maître de la vallée",
	Version = "v{v}",
	Warning = {
		Title = "Attention : lumières qui clignotent",
		Body = "Lumières vives dans le jeu. Tu peux les réduire.", -- DEC-190
		Note = "Tu pourras changer ce choix dans Paramètres > Confort.",
		Reduce = "Réduire les flashs",
		Reduced = "Flashs réduits",
		Continue = "Continuer",
	},
	-- Étapes RÉELLES du chargement (UI/BootRules.Stage).
	Stages = {
		Connect = "Connexion à la montagne",
		Profile = "Lecture de ton carnet",
		Valley = "Ta vallée se dessine",
		Station = "Les remontées démarrent",
		Ready = "Prêt !",
	},
	Percent = "{n} %",
	Kinds = { Tip = "ASTUCE", Secret = "SECRET", Teaser = "BIENTÔT" },
	Hints = {
		Next = "Astuce suivante",
		NextTouch = "Touche l'écran : astuce suivante",
		NextKeyboard = "Espace ou clic : astuce suivante",
		Play = "Jouer",
		Continue = "Continuer",
	},
	Return = {
		Welcome = "Bon retour !",
		Station = "La station de {name}",
		StationNoName = "Ta station",
		Stars = "{n} / 5 étoiles",
		Skiers = "{n} skieurs sur les pistes",
		SkiersOne = "1 skieur sur les pistes",
		Play = "Jouer",
		Auto = "La partie démarre dans {n} s",
		SeeAll = "Tout voir", -- bandeau « NOUVEAU » : ouvre la page « Nouveautés » (Triangle, N, clic, toucher)
	},
	NewsLabel = "NOUVEAU",
	-- Une ligne par version (UI/BootConfig.NewsId). À VALIDER PAR LE CRÉATEUR.
	News = {
		News1 = "Les quêtes du jour et un cadeau du jour encore plus beau !",
	},
	Tips = {
		-- Astuces de jeu (écran de chargement, 2026-12-11 : 12 au plus, voix du carnet de Steve, aucune révélation de l'histoire)
		T01 = "Un bouton au sol qui s'allume ? Tu as assez d'argent pour l'acheter.",
		T02 = "Perdu ? Suis les traces de pas dans la neige : elles mènent à ta prochaine étape.",
		T03 = "Avance sans t'arrêter : au bout d'un instant, ton personnage se met à courir.",
		T04 = "Carnet de Marcel : « Un joli guichet rend les skieurs généreux. » Décore l'accueil !",
		T05 = "Trop de monde au téléski ? Améliore-le : il montera plus de skieurs à la fois.",
		T06 = "Tes skieurs paient même quand tu n'es pas là. Reviens chercher tes gains !",
		T07 = "Embauche quelqu'un au guichet : il encaisse les clients pendant que tu construis.",
		T08 = "Chaque étoile de réputation attire plus de skieurs. Garde-les de bonne humeur !",
		T09 = "Carnet de Marcel : « Piste bien damée, skieurs ravis. » Pense à la dameuse !",
		T10 = "Chaque niveau te donne un flocon ❄ à dépenser dans l'arbre de compétences.",
		T11 = "Le cadeau du jour grandit à chaque jour d'affilée. Le 7e jour est le plus beau !",
		T12 = "Les quêtes du jour changent chaque jour : fais-les pour gagner des récompenses.",
		-- Secrets à trouver
		S01 = "Marcel a laissé des souvenirs près du départ. Approche-toi de ce qui semble étrange…",
		S02 = "Un bonhomme de neige tout frais près du départ… Mais qui a bien pu le faire ?",
		S03 = "Un calendrier s'est arrêté sur un jour précis. Pourquoi celui-là ?",
		S04 = "Une inscription est gravée au couteau sur un vieux pylône. Sauras-tu la trouver ?",
		S05 = "Marcel en sait plus qu'il ne le dit. Écoute bien ses histoires…",
		S06 = "La montagne change avec les heures : certains moments ne durent qu'un instant.",
		-- Annonces « Bientôt » (le tampon BIENTÔT est à côté : pas de « Bientôt : » dans la phrase)
		B01 = "La Grande montagne : une deuxième vallée à rejoindre en télécabine !",
		B02 = "Un sommet immense, plus haut que tout ce que tu as vu jusqu'ici.",
		B03 = "Des compagnons pour te suivre partout sur les pistes.",
		B04 = "Des courses de ski chronométrées, avec des médailles à gagner.",
		B05 = "Des pannes à réparer toi-même, avec leur petite cinématique !",
		B06 = "Entre dans tes bâtiments et découvre-les à la première personne.",
		B07 = "Des soirées spéciales sous un ciel orange… ou même violet !",
		B08 = "Des batailles de boules de neige avec tes amis.",
		B09 = "Des classements pour comparer ta station à celles des autres.",
	},
	English = {
		Title = "Mountain Empire Tycoon",
		Subtitle = "Become the master of the valley",
		Version = "v{v}",
		Warning = {
			Title = "Warning: flashing lights",
			Body = "This game contains bright lights and sparkles (fireworks, auroras, sparks). If you are sensitive to flashing lights, reduce them.",
			Note = "You can change this later in Settings > Comfort.",
			Reduce = "Reduce flashes",
			Reduced = "Flashes reduced",
			Continue = "Continue",
		},
		Stages = {
			Connect = "Connecting to the mountain",
			Profile = "Reading your notebook",
			Valley = "Your valley takes shape",
			Station = "The lifts are starting",
			Ready = "Ready!",
		},
		Percent = "{n}%",
		Kinds = { Tip = "TIP", Secret = "SECRET", Teaser = "COMING SOON" },
		Hints = {
			Next = "Next tip",
			NextTouch = "Tap the screen: next tip",
			NextKeyboard = "Space or click: next tip",
			Play = "Play",
			Continue = "Continue",
		},
		Return = {
			Welcome = "Welcome back!",
			Station = "{name}'s resort",
			StationNoName = "Your resort",
			Stars = "{n} / 5 stars",
			Skiers = "{n} skiers on the slopes",
			SkiersOne = "1 skier on the slopes",
			Play = "Play",
			Auto = "Starting in {n} s",
			SeeAll = "See all",
		},
		NewsLabel = "NEW",
		News = {
			News1 = "Daily quests and an even better daily gift!",
		},
		Tips = {
			T01 = "A floor button lighting up? You have enough money to buy it.",
			T02 = "Lost? Follow the footprints in the snow: they lead to your next step.",
			T03 = "Keep moving: after a moment, your character starts to run.",
			T04 = 'Marcel\'s notebook: "A pretty ticket booth makes skiers generous." Decorate it!',
			T05 = "Too many people at the T-bar? Upgrade it to carry more skiers at once.",
			T06 = "Your skiers keep paying while you're away. Come back for your earnings!",
			T07 = "Hire someone at the ticket booth: they serve guests while you build.",
			T08 = "Every reputation star brings more skiers. Keep them happy!",
			T09 = 'Marcel\'s notebook: "Well-groomed slope, happy skiers." Use the groomer!',
			T10 = "Each level gives you a snowflake ❄ to spend in the skill tree.",
			T11 = "The daily gift grows every day in a row. Day 7 is the best one!",
			T12 = "Daily quests change every day: complete them to earn rewards.",
			S01 = "Marcel left some memories near the start. Take a look at anything strange…",
			S02 = "A freshly made snowman near the start… But who could have built it?",
			S03 = "A calendar stopped on one particular day. Why that one?",
			S04 = "Words are carved with a knife on an old pylon. Can you find them?",
			S05 = "Marcel knows more than he lets on. Listen closely to his stories…",
			S06 = "The mountain changes with the hours: some moments last only an instant.",
			B01 = "The Great Mountain: a second valley you reach by gondola!",
			B02 = "A huge summit, higher than anything you've seen so far.",
			B03 = "Companions to follow you all over the slopes.",
			B04 = "Timed ski races, with medals to win.",
			B05 = "Breakdowns to fix yourself, each with its own little cutscene!",
			B06 = "Step inside your buildings and explore them in first person.",
			B07 = "Special evenings under an orange… or even purple sky!",
			B08 = "Snowball fights with your friends.",
			B09 = "Leaderboards to compare your resort with everyone else's.",
		},
	},
})

-- Page « Nouveautés » (UI/NewsPage, docs/ui/DEMARRAGE.md §8 ; décision du créateur du 2026-12-10) : cadre de la page.
-- Les lignes elles-mêmes restent dans Strings.Boot (News, Tips B01-B09 et S01-S06). Aucune date, aucun Robux.
Strings.News = deepFreeze({
	Title = "NOUVEAUTÉS",
	Tabs = { New = "Nouveau", Soon = "Bientôt", Secrets = "Secrets de la vallée" },
	Intro = {
		New = "Ce qui vient d'arriver dans la vallée.",
		Soon = "Ce qui se prépare dans la vallée.",
		Secrets = "Des indices pour les curieux. À toi de chercher !",
	},
	Stamps = { News = "NOUVEAU", Teaser = "BIENTÔT", Secret = "SECRET" },
	Version = "Version {v}",
	Empty = {
		New = "Rien de neuf pour l'instant : reviens après la prochaine mise à jour !",
		Soon = "Tout ce qui était annoncé est arrivé ! D'autres surprises se préparent.",
		Secrets = "Tous les secrets sont trouvés… pour l'instant.",
	},
	Hints = {
		Sections = "Sections",
		Scroll = "défiler",
		Close = "Fermer",
		Click = "clic",
		Wheel = "molette",
	},
	TouchHint = "Touche un onglet, glisse pour défiler",
	-- Ligne d'action de Paramètres > Interface (UI/SettingsScreen).
	SettingsRow = {
		label = "Nouveautés",
		help = "Ce qui vient d'arriver, ce qui se prépare et les secrets de la vallée.",
	},
	SettingsAction = "Ouvrir",
	English = {
		Title = "WHAT'S NEW",
		Tabs = { New = "New", Soon = "Coming soon", Secrets = "Valley secrets" },
		Intro = {
			New = "What just arrived in the valley.",
			Soon = "What's being prepared in the valley.",
			Secrets = "Clues for the curious. Go and look!",
		},
		Stamps = { News = "NEW", Teaser = "COMING SOON", Secret = "SECRET" },
		Version = "Version {v}",
		Empty = {
			New = "Nothing new for now: come back after the next update!",
			Soon = "Everything announced has arrived! More surprises are on the way.",
			Secrets = "Every secret has been found… for now.",
		},
		Hints = {
			Sections = "Sections",
			Scroll = "scroll",
			Close = "Close",
			Click = "click",
			Wheel = "wheel",
		},
		TouchHint = "Tap a tab, swipe to scroll",
		SettingsRow = {
			label = "What's new",
			help = "What just arrived, what's coming and the secrets of the valley.",
		},
		SettingsAction = "Open",
	},
})

-- Quêtes : refus et récupération automatique (2026-12-10, demande du Studio Director ; affichés par UI/Refonte).
-- Refus « Full » de QuestCollect : réserve de coffres pleine (99) ; Notice « QuestsCollected » : `chestsLost` > 0.
Strings.QuestNotes = deepFreeze({
	Errors = {
		Full = "Ta réserve de coffres est pleine : ouvre-en quelques-uns !",
	},
	ChestsLostOne = "1 coffre perdu : réserve pleine",
	ChestsLost = "{n} coffres perdus : réserve pleine",
	English = {
		Errors = {
			Full = "Your chest stock is full: open a few!",
		},
		ChestsLostOne = "1 chest lost: stock full",
		ChestsLost = "{n} chests lost: stock full",
	},
})

-- Refus de QuestCollect : texte propre (« Full »), sinon Strings.RefonteError.
function Strings.QuestCollectError(code: string?): string
	local own = if code then (Strings.QuestNotes.Errors :: any)[code] else nil
	if typeof(own) == "string" then
		return own
	end
	return Strings.RefonteError(code)
end

-- « N coffre(s) perdu(s) : réserve pleine » ; nil si rien n'a été perdu (valeur absente, nulle ou absurde).
function Strings.QuestChestsLost(count: any): string?
	if typeof(count) ~= "number" or count ~= count or count < 1 or count == math.huge then
		return nil
	end
	local n = math.floor(count)
	if n == 1 then
		return Strings.QuestNotes.ChestsLostOne
	end
	return Strings.Fill(Strings.QuestNotes.ChestsLost, { n = n })
end

-- Invite au sol quand le solde ne suffit pas (UI/RefonteHud.SetPrompt `note`, appelée par UI/Refonte) : le prix reste
-- affiché, cette ligne dit ce qui manque (Play du 2026-12-10 : « Acheter 20 € » avec 4 € en poche).
Strings.PadPrompt = deepFreeze({
	Missing = "Il te manque {amount}",
	English = {
		Missing = "You need {amount} more",
	},
})

-- Titre d'une quête par clé (Strings.Quests), « {n} » rempli avec `amount` (texte déjà mis en forme : nombre groupé ou
-- montant). Clé inconnue : la clé elle-même (visible au test, jamais d'erreur).
function Strings.QuestTitle(titleKey: string, amount: string): string
	local value = (Strings.Quests :: any)[titleKey]
	if typeof(value) ~= "string" then
		return titleKey
	end
	return Strings.Fill(value, { n = amount })
end

-- Durée avant la remise à zéro des quêtes (heures et minutes entières, DailyQuestsRules.Split).
function Strings.QuestReset(hours: number, minutes: number): string
	local D = Strings.DailyQuests
	local time
	if hours <= 0 and minutes <= 0 then
		time = D.Soon
	elseif hours <= 0 then
		time = Strings.Fill(D.Minutes, { m = minutes })
	elseif minutes <= 0 then
		time = Strings.Fill(D.HoursOnly, { h = hours })
	else
		time = Strings.Fill(D.Hours, { h = hours, m = minutes })
	end
	return Strings.Fill(D.Reset, { time = time })
end

-- Forfait de l'enfant (monde vivant 2, approuvé par le créateur le 2026-12-10 ; UI/KidPassView, docs/ui/FORFAIT_ENFANT.md).
-- Station : toujours « La station de {name} » (DisplayName du joueur), jamais une station réelle ni un logo (DEC-050).
Strings.KidPass = deepFreeze({
	Verb = "Voir son forfait",
	Title = "Forfait journée",
	Kind = "Enfant", -- catégorie imprimée sur la carte (comme un vrai forfait : Enfant, Adulte)
	NameLabel = "Nom",
	StationLabel = "Station",
	DateLabel = "Valable le",
	Station = "La station de {name}",
	StationNoName = "Ta station",
	KidNoName = "Petit skieur",
	First = "1er",
	Months = {
		"janvier",
		"février",
		"mars",
		"avril",
		"mai",
		"juin",
		"juillet",
		"août",
		"septembre",
		"octobre",
		"novembre",
		"décembre",
	},
	-- Aide sous la carte (manette : glyphe de Rond devant « Fermer »).
	Close = {
		Gamepad = "Fermer",
		KeyboardMouse = "Échap ou E : fermer",
		Touch = "Touche la carte pour la fermer",
	},
	-- Invite du bas de l'écran (WorldPrompt.IsScreen("KidPass")) au clavier : « E : Voir son forfait ».
	PromptKey = "{key} : {verb}",
})

-- Bandeau « Sauvegarde en attente » (UI/SaveBanner, relecture QA SAV-02, 2026-12-11 ; docs/ui/SAUVEGARDE_EN_ATTENTE.md).
-- Ton calme, sans alarme : rien n'est perdu, le serveur réessaie tout seul. Titre ≤ 22 caractères (tient seul dans le
-- bandeau compact), détail ≤ 34 (2 lignes au plus), « Sauvegardé » ≤ 14.
Strings.SaveBanner = deepFreeze({
	Pending = "Sauvegarde en attente",
	PendingDetail = "Tout est gardé, on réessaie.",
	Saved = "Sauvegardé !",
})

-- DEC-136 point 3 (SEC-06, 2026-12-11) : redistribution des ❄ de l'arbre (UI/SkillTreeView, bouton « Rendre mes ❄ »).
-- La 1re est gratuite et tout de suite, puis une toutes les 20 h réelles (le serveur décide, attribut RespecReadyAt).
-- Écrit par le lead-luau-developer (strict nécessaire) : À RELIRE par ui-ux. Bouton en TextScaled : textes courts.
Strings.SkillRespec = deepFreeze({
	Wait = "Rendre mes ❄ · dans {time}", -- bouton pendant l'attente
	Confirm = "Rendre tes ❄ ? Suivante dans {h} h", -- 2e pression pour confirmer ({h} : Config, 20)
	Refused = "Prochaine redistribution dans {time}", -- refus du serveur (ou bouton pressé pendant l'attente)
	Empty = "Aucun ❄ à rendre", -- aucune compétence acquise (rien n'est consommé)
	Hours = "{h} h {m}", -- « 19 h 05 »
	HoursOnly = "{h} h",
	Minutes = "{m} min",
	Seconds = "{s} s",
	English = {
		Wait = "Return my ❄ · in {time}",
		Confirm = "Return your ❄? Next in {h} h",
		Refused = "Next reset in {time}",
		Empty = "No ❄ to return",
		Hours = "{h} h {m}",
		HoursOnly = "{h} h",
		Minutes = "{m} min",
		Seconds = "{s} s",
	},
})

-- Temps restant avant la prochaine redistribution : « 20 h », « 19 h 05 », « 12 min », « 40 s ». Arrondi à la minute
-- SUPÉRIEURE au-delà d'une minute (jamais « 0 min » pendant l'attente) ; valeur absurde : 0 s.
function Strings.RespecTime(seconds: number): string
	local S = Strings.SkillRespec
	local total = if typeof(seconds) == "number"
			and seconds == seconds
			and seconds ~= math.huge
		then math.max(0, math.ceil(seconds))
		else 0
	if total < 60 then
		return Strings.Fill(S.Seconds, { s = total })
	end
	local minutes = math.ceil(total / 60)
	if minutes < 60 then
		return Strings.Fill(S.Minutes, { m = minutes })
	end
	local hours, rest = minutes // 60, minutes % 60
	if rest == 0 then
		return Strings.Fill(S.HoursOnly, { h = hours })
	end
	return Strings.Fill(S.Hours, { h = hours, m = string.format("%02d", rest) })
end

-- Refus de SkillRespec : « Cooldown » (temps restant du serveur), « Current » (rien à rendre), sinon RefonteError.
function Strings.RespecRefusal(code: string?, waitSeconds: any): string
	if code == "Cooldown" then
		local wait = if typeof(waitSeconds) == "number" then waitSeconds else 0
		return Strings.Fill(Strings.SkillRespec.Refused, { time = Strings.RespecTime(wait) })
	elseif code == "Current" then
		return Strings.SkillRespec.Empty
	end
	return Strings.RefonteError(code)
end

-- DEC-136 point 2 (2026-12-11) : bonus des coffres (« 1 objet + 1 bonus », docs/design/BONUS_COFFRES.md §6). Clés des
-- bonus = Config/EconomyShop.ChestBonus.Bonuses (chiffres recopiés : tests/unit/ChestBonus.spec les compare à la Config).
-- Chaque ligne porte son effet chiffré et sa durée (règle Roblox des objets aléatoires payants). Écrit par le
-- lead-luau-developer (strict nécessaire : 2e liste de « Détails » et ligne de la révélation) : À RELIRE par ui-ux.
Strings.ChestBonus = deepFreeze({
	Card = "1 objet + 1 bonus",
	Header = "Le bonus (en plus) :",
	Line = "{label} : {pct}",
	Replaced = "{label} : {pct} (au lieu de : {original}, {reason})",
	MoneyLeft = "Bonus d'argent encore possibles aujourd'hui : {min} min de recette",
	Reveal = "Bonus : {label}",
	RevealReplaced = "Bonus : {label} (au lieu de : {original}, {reason})",
	Shards = "{n} éclats",
	Labels = {
		Party = "Fête ×2 pendant 3 min (tes clients paient double)",
		BigParty = "Grande Fête ×2 pendant 6 min (tes clients paient double)",
		Speed = "Vitesse ×2 pendant 5 min (marche et ski hors course)",
		Poster = "Affiche : +20 % de recette des clients pendant 15 min",
		Coupon = "Bon : −20 % sur ta prochaine étape de bâtiment, valable 30 min de jeu",
		Cocoa = "Chocolat de chance : +25 % de givrés et de diamants pendant 10 min",
		Cocoa2 = "2 chocolats de chance (+25 % de givrés et de diamants, 10 min chacun)",
		Aurora = "Aurore boréale prête : 10 min de givrés et diamants ×2 pour tout le serveur",
	},
	Reasons = {
		DailyCap = "plafond du jour atteint",
		Ready = "aurore déjà prête",
		Active = "un bon est déjà actif",
		Full = "réserve pleine",
		Off = "pas encore disponible",
	},
	English = {
		Card = "1 item + 1 bonus",
		Header = "The bonus (extra):",
		Line = "{label}: {pct}",
		Replaced = "{label}: {pct} (instead of: {original}, {reason})",
		MoneyLeft = "Money bonuses still possible today: {min} min of income",
		Reveal = "Bonus: {label}",
		RevealReplaced = "Bonus: {label} (instead of: {original}, {reason})",
		Shards = "{n} shards",
		Labels = {
			Party = "Party ×2 for 3 min (your customers pay double)",
			BigParty = "Big Party ×2 for 6 min (your customers pay double)",
			Speed = "Speed ×2 for 5 min (walking and skiing outside races)",
			Poster = "Poster: +20% customer income for 15 min",
			Coupon = "Voucher: −20% on your next building step, valid for 30 min of play",
			Cocoa = "Lucky cocoa: +25% frosted and diamond chance for 10 min",
			Cocoa2 = "2 lucky cocoas (+25% frosted and diamond chance, 10 min each)",
			Aurora = "Northern lights ready: 10 min of frosted and diamond ×2 for the whole server",
		},
		Reasons = {
			DailyCap = "daily limit reached",
			Ready = "northern lights already ready",
			Active = "a voucher is already active",
			Full = "reserve full",
			Off = "not available yet",
		},
	},
})

-- Texte d'un bonus (clé de la Config) : libellé, ou « N éclats » pour une clé « ShardsN ». Clé inconnue : la clé.
function Strings.ChestBonusLabel(key: string, english: boolean?): string
	local S: any = if english then Strings.ChestBonus.English else Strings.ChestBonus
	local label = S.Labels[key]
	if typeof(label) == "string" then
		return label
	end
	local n = string.match(key, "^Shards(%d+)$")
	if n then
		return Strings.Fill(S.Shards, { n = tonumber(n) :: number })
	end
	return key
end

-- Chance d'une ligne (0..100, un chiffre après la virgule au plus) : « 70 % », « 34 % », « 12,5 % ».
local function bonusPct(pct: number, english: boolean?): string
	local text = string.format("%.1f", pct)
	text = string.gsub(text, "%.0$", "")
	if english then
		return text .. "%"
	end
	return (string.gsub(text, "%.", ",")) .. " %"
end

-- 2e liste de « Détails » (Types/ChestBonus.BonusView du serveur) : titre puis une ligne par bonus, avec le remplacement
-- en éclats déjà décidé pour CE joueur. Vue absente ou illisible : aucune ligne.
function Strings.ChestBonusLines(view: any, english: boolean?): { string }
	local lines: { string } = {}
	if typeof(view) ~= "table" or typeof(view.lines) ~= "table" then
		return lines
	end
	local S: any = if english then Strings.ChestBonus.English else Strings.ChestBonus
	table.insert(lines, S.Header)
	for _, line in view.lines do
		if typeof(line) ~= "table" or typeof(line.bonus) ~= "string" or typeof(line.pct) ~= "number" then
			continue
		end
		local pct = bonusPct(line.pct, english)
		local give = if typeof(line.give) == "string" then line.give else line.bonus
		if give ~= line.bonus and typeof(line.reason) == "string" then
			table.insert(
				lines,
				Strings.Fill(S.Replaced, {
					label = Strings.ChestBonusLabel(give, english),
					pct = pct,
					original = Strings.ChestBonusLabel(line.bonus, english),
					reason = S.Reasons[line.reason] or line.reason,
				})
			)
		else
			table.insert(
				lines,
				Strings.Fill(S.Line, { label = Strings.ChestBonusLabel(line.bonus, english), pct = pct })
			)
		end
	end
	return lines
end

-- Ligne de la révélation d'un bonus (Types/ChestBonus.BonusResult). nil si illisible.
function Strings.ChestBonusReveal(result: any, english: boolean?): string?
	if typeof(result) ~= "table" or typeof(result.give) ~= "string" then
		return nil
	end
	local S: any = if english then Strings.ChestBonus.English else Strings.ChestBonus
	local label = Strings.ChestBonusLabel(result.give, english)
	if typeof(result.bonus) == "string" and result.bonus ~= result.give and typeof(result.reason) == "string" then
		return Strings.Fill(S.RevealReplaced, {
			label = label,
			original = Strings.ChestBonusLabel(result.bonus, english),
			reason = S.Reasons[result.reason] or result.reason,
		})
	end
	return Strings.Fill(S.Reveal, { label = label })
end

-- Moment « Fête ×2 » (docs/design/SCENARIO_FETE_X2.md ; Controllers/PartyMomentController).
Strings.PartyMoment = deepFreeze({
	Title = "FÊTE ×2",
	Added = "+{time}",
	Earned = "La Fête t'a rapporté {amount}",
	English = { Title = "PARTY ×2", Added = "+{time}", Earned = "The party earned you {amount}" },
})

-- Carte des 6 heures (ui-ux, 2026-12-11) : quêtes du jour branchées dans le journal (UI/DailyQuestsBook, onglet « Du
-- jour » d'UI/StoryJournal), soirs orangés et violets (UI/EveningBadge, DEC-105, docs/design/SOIREES.md), Fête du
-- 1er cadeau offerte à l'ouverture du carnet de Steve (UI/DailyGift, UI/Refonte ; CALENDRIER_CADEAUX §11.2 option C).
-- Longueurs : intercalaire 12 caractères, morceau de récompense 20, lignes du bandeau du soir 32, messages 90.
Strings.QuestBook = deepFreeze({
	TabCount = "Du jour ({n})", -- intercalaire du journal quand des quêtes sont à réclamer
	Locked = "Les quêtes du jour arrivent après le chapitre 1, quand ta station a bien tourné.",
	Rewards = {
		Shards = "{n} éclats",
		Xp = "+{n} % d'XP",
		Minutes = "{n} min de recettes",
		Boosts = { Party = "Fête ×2", Speed = "Vitesse ×2" },
		BoostMany = "{name} · {n} fois",
		Sep = " · ",
	},
	DoneTitle = "Quête réussie",
	Done = "{quest} · Réclame-la dans Quêtes, onglet « Du jour »",
	AutoOne = "1 quête finie récupérée pour toi",
	AutoMany = "{n} quêtes finies récupérées pour toi",
	English = {
		TabCount = "Daily ({n})",
		Locked = "Daily quests arrive after chapter 1, once your resort has been running a while.",
		Rewards = {
			Shards = "{n} shards",
			Xp = "+{n} % XP",
			Minutes = "{n} min of takings",
			Boosts = { Party = "Party ×2", Speed = "Speed ×2" },
			BoostMany = "{name} · {n} times",
			Sep = " · ",
		},
		DoneTitle = "Quest done",
		Done = "{quest} · Claim it in Quests, “Daily” tab",
		AutoOne = "1 finished quest claimed for you",
		AutoMany = "{n} finished quests claimed for you",
	},
})

Strings.Evening = deepFreeze({
	Names = { Orange = "Soir orangé", Purple = "Soir violet" },
	Title = "{name} · {time}",
	Spend = "Clients +{n} %",
	Tip = "Pourboires ×{n}",
	Luck = "Chance des coffres +{n} %",
	Announce = "Le ciel rosit… un soir violet arrive !",
	StartPurple = "Soir violet ! Ouvre tes coffres : la chance est plus grande.",
	English = {
		Names = { Orange = "Orange evening", Purple = "Purple evening" },
		Title = "{name} · {time}",
		Spend = "Customers +{n} %",
		Tip = "Tips ×{n}",
		Luck = "Chest luck +{n} %",
		Announce = "The sky turns pink… a purple evening is coming!",
		StartPurple = "Purple evening! Open your chests: luck is higher.",
	},
})

Strings.NotebookParty = deepFreeze({
	Note = "Fête ×2 offerte à l'ouverture du carnet", -- ligne du cadeau du jour (avant l'achat du carnet)
	Waiting = "Ta Fête ×2 t'attend : elle démarrera quand tu ouvriras le carnet de Marcel.",
	Started = "Fête ×2 offerte ! Tes clients dépensent ×2 pendant {time}.",
	Stored = "Ta Fête ×2 offerte est rangée dans ta réserve (Boutique, Cadeau du jour).",
	Lost = "Réserve pleine : la Fête offerte n'a pas pu être ajoutée.",
	English = {
		Note = "Party ×2 given when you open the notebook",
		Waiting = "Your Party ×2 is waiting: it starts when you open Marcel's notebook.",
		Started = "Party ×2 given! Your customers spend ×2 for {time}.",
		Stored = "Your free Party ×2 is in your stock (Shop, Daily gift).",
		Lost = "Stock full: the free Party could not be added.",
	},
})

-- Objets à lancer (ui-ux, 2026-12-11 ; DEC-136 point 2, COFFRES_V7 §4, §5, §7) : onglet « Potions » de la Boutique et
-- proposition après un coffre (UI/PotionsWindow), minuteurs du HUD, aurore du serveur et carte de la radio
-- (UI/ConsumablesHud). Valeurs ({pct}, {min}, {max}, {cups}, {mult}) tirées de la Config par UI/PotionsRules.EffectValues.
-- Longueurs : nom 22 caractères, verbe 10, état 34, effet 70, refus 80, bandeau 90.
Strings.Potions = deepFreeze({
	Title = "Potions",
	Intro = "Lance-les quand tu veux : l'effet commence tout de suite.",
	Empty = "Pas encore de potion : les coffres en donnent (onglet Coffres).",
	Names = {
		PotionLuckCocoa = "Chocolat de chance",
		PotionSpeed = "Thermos de vitesse",
		PosterAdvert = "Affiche",
		SkyAurora = "Aurore boréale",
	},
	Effects = {
		PotionLuckCocoa = "+{pct} % de givrés et de diamants, {min} min par tasse ({cups} tasses au plus)",
		PotionSpeed = "+{pct} % de vitesse hors course, {min} min (jusqu'à {max} min)",
		PosterAdvert = "+{pct} % de recette des clients, {min} min (jusqu'à {max} min)",
		SkyAurora = "Givrés et diamants ×{mult} pour tout le serveur pendant {min} min",
	},
	Verbs = { PotionLuckCocoa = "Boire", PotionSpeed = "Boire", PosterAdvert = "Afficher", SkyAurora = "Lancer" },
	Charges = "×{n}",
	NoCharge = "×0",
	Status = {
		Ready = "Prête",
		Active = "En cours · {time}",
		ActiveCups = "{n} tasses en cours · {time}",
		None = "Les coffres en donnent",
		Gift = "Offerte par un coffre",
		Sky = "Brille sur le serveur · {time}",
		Recharging = "Revient dans {time}",
		Resting = "Ciel calme encore {time}",
	},
	Wait = { Hours = "{h} h {m}", HoursOnly = "{h} h", Minutes = "{m} min", Seconds = "{s} s" },
	Radio = "📻 Radio de la station : tes clients paient +{pct} %",
	Offer = {
		Title = "Utiliser maintenant ?",
		Use = "Utiliser maintenant",
		UseShort = "Utiliser",
		Keep = "Garder",
		Note = "Gardé ? Tu le retrouves dans la Boutique, onglet Potions.",
		Used = "✔ Fait",
	},
	Done = {
		PotionLuckCocoa = "Chocolat bu : +{pct} % de givrés et de diamants pendant {min} min.",
		PotionSpeed = "Thermos bu : +{pct} % de vitesse hors course.",
		PosterAdvert = "Affiche posée : +{pct} % de recette des clients.",
		SkyAurora = "Ton aurore illumine le ciel : givrés et diamants ×{mult} pour tout le serveur pendant {min} min !",
	},
	-- Les 12 codes de refus (Types/Consumables.UseRefusal) ; {time} : attente écrite (PotionsRules.Wait).
	Refusals = {
		Unavailable = "Pas encore disponible : ça arrive bientôt !",
		NoCharge = "Tu n'en as plus : les coffres en donnent.",
		CupsFull = "Déjà 2 chocolats en cours : attends qu'un finisse.",
		AtMax = "Déjà au maximum : attends que l'effet baisse un peu.",
		Recharging = "Ton aurore se recharge : elle revient dans {time}.",
		Active = "Une aurore brille déjà sur le serveur : profites-en !",
		SkyResting = "Le ciel se repose après l'aurore : réessaie dans {time}.",
		Empty = "Pas d'aurore à lancer : le coffre aurore peut t'en offrir une.",
		Pending = "Un instant, c'est en route…",
		Busy = "Patiente une seconde…",
		NotLoaded = "Ta station est encore en cours de chargement.",
		Invalid = "Action impossible.",
	},
	-- Refus sans temps connu (Recharging, SkyResting) : la phrase sans le délai.
	RefusalsNoTime = {
		Recharging = "Ton aurore se recharge : elle revient bientôt.",
		SkyResting = "Le ciel se repose après l'aurore : réessaie un peu plus tard.",
	},
	Aurora = "Aurore",
	RadioCard = {
		Title = "Cadeau : la radio de la station",
		Body = "Tes clients paient +{pct} % dès maintenant, dans toute ta station.",
		Note = "Elle est rangée dans ta collection.",
	},
	Hints = { Use = "Utiliser", Tabs = "Onglets", Keep = "Garder", Close = "Fermer" },
	English = {
		Title = "Potions",
		Intro = "Use them whenever you like: the effect starts right away.",
		Empty = "No potions yet: chests give them (Chests tab).",
		Names = {
			PotionLuckCocoa = "Lucky cocoa",
			PotionSpeed = "Speed thermos",
			PosterAdvert = "Poster",
			SkyAurora = "Northern lights",
		},
		Effects = {
			PotionLuckCocoa = "+{pct}% frosted and diamond chance, {min} min per cup (up to {cups} cups)",
			PotionSpeed = "+{pct}% speed outside races, {min} min (up to {max} min)",
			PosterAdvert = "+{pct}% customer income, {min} min (up to {max} min)",
			SkyAurora = "Frosted and diamond ×{mult} for the whole server for {min} min",
		},
		Verbs = { PotionLuckCocoa = "Drink", PotionSpeed = "Drink", PosterAdvert = "Put up", SkyAurora = "Launch" },
		Charges = "×{n}",
		NoCharge = "×0",
		Status = {
			Ready = "Ready",
			Active = "Active · {time}",
			ActiveCups = "{n} cups active · {time}",
			None = "Chests give them",
			Gift = "Gift from a chest",
			Sky = "Shining on the server · {time}",
			Recharging = "Back in {time}",
			Resting = "Calm sky for {time}",
		},
		Wait = { Hours = "{h} h {m}", HoursOnly = "{h} h", Minutes = "{m} min", Seconds = "{s} s" },
		Radio = "📻 Resort radio: your customers pay +{pct}%",
		Offer = {
			Title = "Use it now?",
			Use = "Use now",
			UseShort = "Use",
			Keep = "Keep",
			Note = "Kept? Find it in the Shop, Potions tab.",
			Used = "✔ Done",
		},
		Done = {
			PotionLuckCocoa = "Cocoa drunk: +{pct}% frosted and diamond chance for {min} min.",
			PotionSpeed = "Thermos drunk: +{pct}% speed outside races.",
			PosterAdvert = "Poster up: +{pct}% customer income.",
			SkyAurora = "Your northern lights fill the sky: frosted and diamond ×{mult} for the whole server for {min} min!",
		},
		Refusals = {
			Unavailable = "Not available yet: coming soon!",
			NoCharge = "You have none left: chests give them.",
			CupsFull = "Already 2 cocoas active: wait for one to finish.",
			AtMax = "Already at the maximum: wait for the effect to run down a bit.",
			Recharging = "Your northern lights are recharging: back in {time}.",
			Active = "Northern lights are already shining on the server: enjoy!",
			SkyResting = "The sky is resting after the northern lights: try again in {time}.",
			Empty = "No northern lights to launch: the aurora chest can give you some.",
			Pending = "One moment, on its way…",
			Busy = "Wait a second…",
			NotLoaded = "Your resort is still loading.",
			Invalid = "Action not possible.",
		},
		RefusalsNoTime = {
			Recharging = "Your northern lights are recharging: back soon.",
			SkyResting = "The sky is resting after the northern lights: try again a bit later.",
		},
		Aurora = "Aurora",
		RadioCard = {
			Title = "Gift: the resort radio",
			Body = "Your customers pay +{pct}% from now on, all over your resort.",
			Note = "It is stored in your collection.",
		},
		Hints = { Use = "Use", Tabs = "Tabs", Keep = "Keep", Close = "Close" },
	},
})

-- Objectifs du nouveau début (DEC-143, drapeau NewStart) : texte affiché de l'objectif (clé = identifiant de
-- Types/Economy.ObjectiveId ; repli serveur : Utilities/NewStartEconomy). Ton de Marcel (NOUVEAU_DEBUT_TEXTES §2) :
-- une phrase courte, la raison avant l'ordre, Steve en souvenir. 45 caractères au plus (ligne d'objectif du HUD).
-- `Marcel` : sa réplique quand l'objectif apparaît (4 s, passable, aucune touche nommée).
Strings.Objectives = deepFreeze({
	HireFirst = "Prends du renfort : embauche ta 1re employée",
	Marcel = {
		HireFirst = "Même moi, je ne tenais pas ça tout seul !",
	},
	English = { -- traduction future (non affichée)
		HireFirst = "Get some help: hire your first employee",
		Marcel = {
			HireFirst = "Even I couldn't run the station all alone!",
		},
	},
})

-- Nouveau début, lot 3 (ui-ux, 2026-12-11, docs/ui/NOUVEAU_DEBUT_FLECHE.md) : flèche verte au-dessus des objets
-- (UI/UpgradeArrows). `Open` : nom lu par le lecteur d'écran sur la flèche (jamais la couleur seule).
-- Face imprimée du forfait posé sur le comptoir pendant le tampon (boucle du début, Controllers/
-- HandsOnGestureController). Très court : c'est un petit objet. Aucune marque réelle (DEC-050).
-- Retour de pause de Léa, le joueur l'a remplacée au guichet (Controllers/HandsOnController ; créateur, 19/12).
Strings.LeaBreak = deepFreeze({
	Bonus = "Léa te remercie : +{amount}",
	English = { Bonus = "Léa says thanks: +{amount}" },
})

-- Tâche facultative du boulon (Controllers/HandsOnRepairController ; plan du créateur, 2026-12-19).
Strings.BoltTask = deepFreeze({
	Notice = "Un boulon du téléski s'est desserré. Petit coup de clé ?",
	Marker = "Boulon à resserrer · +{amount}",
	Done = "Boulon resserré : +{amount}",
	English = {
		Notice = "A lift bolt came loose. Got your wrench?",
		Marker = "Loose bolt · +{amount}",
		Done = "Bolt tightened: +{amount}",
	},
})

Strings.StampPass = deepFreeze({
	Title = "FORFAIT",
	Day = "1 jour",
	Stamp = "VALIDÉ",
	English = {
		Title = "LIFT PASS",
		Day = "1 day",
		Stamp = "VALID",
	},
})

Strings.NewStartUi = deepFreeze({
	Arrow = {
		Open = "Améliorer",
		Advised = "Amélioration conseillée",
		TooExpensive = "Pas encore assez d'argent",
	},
	English = {
		Arrow = {
			Open = "Upgrade",
			Advised = "Suggested upgrade",
			TooExpensive = "Not enough money yet",
		},
	},
})

-- Menu Objectifs en chapitres et Ma station (ui-ux, 2026-12-17 ; maquettes « carnet cartoon » validées par le créateur,
-- Config/ObjectivesBook, Features.ObjectivesBook). Écrans : UI/ObjectivesBookView, UI/StationStatsPage, UI/ObjectiveHudLine ;
-- règles : UI/ObjectivesBookUiRules. Longueurs (lisible à 2-3 m) : titre 32 caractères, ligne d'objectif 34, prochaine
-- étape 8 mots, aide 60. Jamais « il te manque X € » : une seule prochaine étape. Billet vert et « € », jamais « $ ».
-- PROPOSITIONS du Studio à valider (créateur, narrative-designer) : titres des chapitres 2 à 5, lignes courtes et
-- prochaines étapes (la boucle du début change encore : relire après le lot HandsOn).
Strings.ObjectivesBook = deepFreeze({
	Title = "Objectifs",
	Tabs = { Objectives = "Objectifs", Station = "Ma station" },
	PhoneTabs = { Chapter = "Chapitre", Daily = "Du jour", Station = "Station", Stats = "Chiffres" },
	Chapters = {
		C1 = { Name = "Premiers clients", Title = "Prépare l'arrivée de Léa", Done = "Bravo, Léa est là !" },
		C2 = { Name = "Les habitués", Title = "Fais revenir les skieurs", Done = "Bravo, ils reviennent tous !" },
		C3 = { Name = "La belle neige", Title = "Une piste parfaite", Done = "Bravo, quelle belle neige !" },
		C4 = { Name = "Plus haut", Title = "Agrandis ton domaine", Done = "Bravo, ton domaine grandit !" },
		C5 = { Name = "Carte postale", Title = "La plus belle station", Done = "Bravo, quelle station !" },
	},
	ChapterOver = "Chapitre {n} · {name}",
	ChapterFallback = "Chapitre {n}",
	-- Lignes courtes du carnet (repli : texte de Config/Economy.Objectives).
	Lines = {
		LoopCarry4 = "Porte 4 paires de skis",
		LoopServe20 = "Sers 20 clients",
		LoopLea = "Embauche Léa",
		TraceSlope = "Rouvre la piste",
		OpenStation = "Relance le téléski",
		BuildRental = "Construis la location",
		BuildCafe = "Ouvre la buvette",
		Welcome100Skiers = "Accueille 100 skieurs",
		Star1 = "Atteins 1 étoile",
		Serve50Chocolates = "Sers 50 chocolats chauds",
		UpgradeLift = "Améliore le téléski",
		Welcome200Skiers = "Accueille 200 skieurs",
		Star2 = "Atteins 2 étoiles",
		GroomSlope = "Dame ta piste",
		Star3 = "Atteins 3 étoiles",
		ThirdSlope = "Trace une 3e piste",
		OpenSkiSchool = "Ouvre l'école de ski",
		OpenAltBar = "Ouvre le bar d'altitude",
		OpenHotel = "Ouvre ton hôtel",
		Star4 = "Atteins 4 étoiles",
		PostcardStation = "Accueille 5 000 skieurs",
		Star5 = "Atteins 5 étoiles",
	},
	-- « Y aller » : UNE prochaine étape (8 mots au plus), montrée après 1 min sans progrès.
	NextPrefix = "Prochaine étape : {step}",
	Next = {
		LoopCarry4 = "ouvre le PC et choisis les skis",
		LoopServe20 = "un forfait, une paire de skis chacun",
		LoopLea = "ouvre le PC, Léa t'y attend",
		TraceSlope = "achète « Rouvrir la piste » au sol",
		OpenStation = "achète « Relancer le téléski » au sol",
		BuildRental = "achète la cabane de location",
		BuildCafe = "achète le comptoir de la buvette",
		Welcome100Skiers = "va voir Léa au guichet",
		Star1 = "améliore tes lieux pour plaire",
		Serve50Chocolates = "fais tourner la buvette",
		UpgradeLift = "améliore le téléski",
		Welcome200Skiers = "améliore l'accueil des skieurs",
		Star2 = "embellis ta station",
		GroomSlope = "remets la dameuse en route",
		Star3 = "embellis encore ta station",
		ThirdSlope = "trace une piste depuis le télésiège",
		OpenSkiSchool = "construis l'école de ski",
		OpenAltBar = "construis le bar d'altitude",
		OpenHotel = "construis l'hôtel",
		Star4 = "soigne chaque coin de ta station",
		PostcardStation = "continue d'accueillir des skieurs",
		Star5 = "fais de ta station la plus belle",
	},
	Go = "Y aller ➜",
	-- Libellés des boutons brillants (planche du 2026-12-17 : texte blanc en majuscules ; écrits ici, jamais passés par
	-- string.upper, qui ne met pas « é » en capitale).
	Buttons = {
		Go = "Y ALLER ➜",
		Claim = "RÉCLAMER",
		Claiming = "PATIENTE…",
		DailyClaim = "RÉCLAMER",
	},
	New = "Nouveau !",
	DoneStamp = "FAIT",
	Gift = "Cadeau",
	ChapterReward = "Récompense du chapitre",
	RewardMoney = "Argent",
	RewardChest = "Coffre",
	Claim = "RÉCLAMER",
	Claiming = "Patiente…",
	Locked = "Finis le chapitre pour l'ouvrir",
	Teaser = "Chapitre {n} · ? — Il s'ouvrira quand tu auras réclamé",
	AllDone = "Tous les chapitres sont finis. Bravo !",
	Soon = "Chapitre 1 fini. La suite arrive bientôt !",
	Claimed = "Chapitre {n} réclamé : +{money} et {chests}",
	ClaimedMoneyOnly = "Chapitre {n} réclamé : +{money}",
	ClaimedChestsOnly = "Chapitre {n} réclamé : {chests}",
	ChestOne = "1 coffre",
	ChestMany = "{n} coffres",
	ClaimErrors = {
		Full = "Ouvre tes coffres d'abord : ta réserve est pleine.",
		NotFinished = "Finis d'abord tous les objectifs du chapitre.",
		AlreadyClaimed = "Cette récompense est déjà réclamée.",
		Cap = "Récompense en pause : réessaie un peu plus tard.",
		NotLoaded = "Ta station se charge encore : réessaie.",
		Default = "Impossible pour le moment : réessaie.",
	},
	Daily = {
		Title = "Quêtes du jour",
		Sub = "3 petites choses",
		Note = "Moins de 10 minutes. La 3e donne un coffre.",
		Reward = "Argent + XP",
		RewardChest = "Argent + XP + coffre",
		Locked = "Elles arrivent après {n} min de station ouverte.",
		LockedLoop = "Elles arrivent un peu plus tard.",
		Empty = "Pas de quêtes pour l'instant.",
		AllDone = "Tout est fait pour aujourd'hui !",
		Claim = "Réclamer",
		Claimed = "REÇU",
	},
	Station = {
		Title = "Ma station",
		Name = "Station de Marcel",
		Level = "Niveau",
		LevelHidden = "Ton niveau arrive bientôt",
		Xp = "{n} / {goal} XP",
		StatsTitle = "Chiffres",
		StatsSub = "Comment ça tourne",
		Income = { Icon = "💵", Label = "Argent par seconde", Help = "Ce que ta station gagne quand tout tourne." },
		PerMinute = {
			Icon = "🎿",
			Label = "Skieurs par minute",
			Help = "Combien arrivent à ta station chaque minute.",
		},
		Total = { Icon = "🏔️", Label = "Skieurs depuis le début", Help = "Tous ceux que tu as accueillis." },
		Hidden = "?",
		PerSecond = "{amount}/s",
	},
	Help = {
		Objectives = "À gauche, ton chapitre. À droite, 3 quêtes du jour.",
		Station = "Les chiffres apparaissent un par un, quand ta station grandit.",
	},
	Hud = {
		Line = "Objectif : {text}",
		ClaimChapter = "Objectif : réclame ta récompense (Quêtes)",
	},
	Hints = {
		Tabs = "Onglet",
		Choose = "Choisir",
		Claim = "Réclamer",
		Go = "Y aller",
		Help = "Aide",
		Close = "Fermer",
	},
	HintsTouch = "Touche un onglet ou un bouton",
	English = { -- traduction future (non affichée)
		Title = "Goals",
		Tabs = { Objectives = "Goals", Station = "My resort" },
		Go = "Go there ➜",
		New = "New!",
		DoneStamp = "DONE",
		Claim = "CLAIM",
		NextPrefix = "Next step: {step}",
		Hud = { Line = "Goal: {text}", ClaimChapter = "Goal: claim your chapter reward (Quests)" },
	},
})

-- Texte d'un refus des objets à lancer (code de Types/Consumables, normalisé par UI/PotionsRules.RefusalKey ; temps
-- d'attente déjà écrit, ou nil). Code inconnu : « Action impossible. »
function Strings.PotionRefusal(code: string, waitText: string?, english: boolean?): string
	local P: any = if english then Strings.Potions.English else Strings.Potions
	if waitText == nil or waitText == "" then
		local short = P.RefusalsNoTime[code]
		if typeof(short) == "string" then
			return short
		end
	end
	local text = P.Refusals[code] or P.Refusals.Invalid
	return Strings.Fill(text, { time = waitText or "" })
end

return table.freeze(Strings)
