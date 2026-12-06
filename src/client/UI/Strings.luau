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
	OutOfZone = "Hors du couloir de piste (couloir bleu du versant).",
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
})

-- « Niv. 2 » au-dessus d'un objet amélioré.
function Strings.FeedbackLevel(level: number): string
	return `Niv. {level}`
end

return table.freeze(Strings)
