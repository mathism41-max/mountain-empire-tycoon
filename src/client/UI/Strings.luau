--!strict
-- Strings : textes affichés par le HUD et le mode construction (table unique, future localisation). Propriétaire : lead-luau-developer.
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
	NoRemoveTarget = "Vise un de tes bâtiments, ta piste ou ton téléski pour le démolir.",
	TooShort = "Trop court.",
	TooLong = "Trop long.",
	NotDownhill = "Ça ne descend pas.",
	NotLinked = "Pas relié au téléski.",
	TooFar = "Trop loin de ton personnage : rapproche-toi.",
	Maintenance = "Station en maintenance : rien n'est perdu, réessaie plus tard.",
	NoUpgradeTarget = "Vise ta location, ton café ou ton téléski pour l'améliorer.",
})

-- Refus propres à la piste (prioritaires sur Errors quand on trace la piste).
Strings.SlopeErrors = table.freeze({
	OutOfZone = "Hors du couloir de piste (zone verte du versant).",
	Cap = "Une seule piste : démolis-la pour la retracer (remboursée à 100 %).",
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
	PriceFrom = "dès ", -- « dès 55,00 € » (prix de la piste la plus courte, calculé depuis la Config)
	SlopeDone = "Tracée",
	LiftDone = "Posé",
	SlopeStart = "Piste : pose le départ en haut du couloir bleu",
	LiftBottom = "Téléski : pose la gare du bas dans le couloir orange",
	LiftTopNext = "Vise la gare du haut.",
	ReadyToValidate = "prêt à valider",
	-- Boutons tactiles L1 / R1 selon l'entrée choisie.
	TouchUndoPoint = "Retirer",
	TouchValidate = "Valider",
	TouchUndoStation = "Reprendre",
})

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
})

-- Boutons tactiles (texte court).
Strings.Touch = table.freeze({
	ToggleBuild = "Construire",
	Confirm = "Poser",
	RotateLeft = "↺",
	RotateRight = "↻",
	SelectPrev = "◀",
	SelectNext = "▶",
	Remove = "Démolir",
	Upgrade = "Améliorer",
	Cancel = "Quitter",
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
	return `Ta station gagne sa {stars}{if stars == 1 then "re" else "e"} étoile !`
end

-- « ★★☆ · Réputation 52 · 32,00 €/min · 12 skieurs »
function Strings.StationLine(stars: string, reputation: number, income: string, skiers: number): string
	local plural = if skiers > 1 then "s" else ""
	return `{stars} · Réputation {math.floor(reputation + 0.5)} · {income}/min · {skiers} skieur{plural}`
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

function Strings.SlopePlaced(meters: number, price: string, difficulty: string): string
	return `Piste {difficulty} de {math.floor(meters + 0.5)} m tracée : -{price}`
end

function Strings.LiftPlaced(meters: number, price: string): string
	return `Téléski de {math.floor(meters + 0.5)} m posé : -{price}`
end

return table.freeze(Strings)
