--!strict
-- PlanPageRules : règles PURES des pages du carnet de plans d'Émile (DEC-098) : vignettes des 10 plans (id de plan -> image), aspect d'une carte « plan d'Émile » du menu Modèles (pâleur de la page verrouillée, « Plus tard », repli sans image), vue et minutage de la page « Nouveau plan d'Émile », file des pages à annoncer, réplique de Marcel qui suit. Propriétaire : ui-ux.
-- Spécification : docs/ui/CONSTRUIRE_MODELES.md §2.3 et §2.6 ; narration : docs/narrative/CARNET_PLANS_EMILE.md §1 et
-- §2.2 ; images : docs/reports/import-plans-station-2026-12-09.md §6 et « Résultat de l'envoi des vignettes » (10 images
-- Approved le 2026-12-09, 512 × 384, bande du haut 60 px réservée à « Plus tard », bande du bas 72 px à la note).
-- Aucun service ni Instance. Testé par tests/unit/PlanPages.spec. Vues : UI/BuildTray (cartes), UI/PlanUnlockPage (page).

local Strings = require(script.Parent:WaitForChild("Strings"))

local PlanPageRules = {}

-- Vignettes « plan d'Émile » (pages du carnet, Art, envoyées en type Image et approuvées le 2026-12-09, 14:21 UTC).
local IMAGES: { [string]: string } = {
	Heritage = "rbxassetid://110388060470753",
	BuvetteStreet = "rbxassetid://83524231284747",
	OldStation = "rbxassetid://108038941651736",
	TwoBanks = "rbxassetid://92260255529041",
	FirHamlets = "rbxassetid://135351972979948",
	Perched = "rbxassetid://133400371961410",
	GrandRue = "rbxassetid://101266219897619",
	VillageSquare = "rbxassetid://101082483554152",
	Lights = "rbxassetid://114714304705357",
	WholeValley = "rbxassetid://122309147023082",
}
PlanPageRules.Images = table.freeze(table.clone(IMAGES))

-- Ordre des pages (MODELES_STATION §2.1) : id -> n° de page.
local ORDER: { string } = {
	"Heritage",
	"BuvetteStreet",
	"OldStation",
	"TwoBanks",
	"FirHamlets",
	"Perched",
	"GrandRue",
	"VillageSquare",
	"Lights",
	"WholeValley",
}
PlanPageRules.Order = table.freeze(table.clone(ORDER))

-- Image source (pixels) et bandes laissées libres par l'Art pour le texte (contrôlées à chaque rendu).
PlanPageRules.SourceW = 512
PlanPageRules.SourceH = 384
PlanPageRules.TopBand = 60 -- « Plus tard » (cartes) / nom du plan (page)
PlanPageRules.BottomBand = 72 -- nom du plan (cartes) / note d'Émile (page)

-- Pâleur de la page verrouillée (fiche §6 : appliquée par l'UI, pas d'image séparée) : transparence de l'image posée
-- sur le papier de la carte (le dessin pâlit vers le papier, le texte d'encre posé dessus reste lisible).
PlanPageRules.LockedPale = 0.6

-- Page « Nouveau plan d'Émile » (narration §1, spec §2.6) : glisse en 0,4 s, reste 3 s, repart en 0,4 s ; jamais
-- bloquante. Mode calme (« Réduire les mouvements » ou Confort) : apparaît et disparaît sur place, sans glissade.
PlanPageRules.SlideIn = 0.4
PlanPageRules.Hold = 3
PlanPageRules.SlideOut = 0.4
-- Réplique de Marcel : au prochain moment calme (gardes de la file « Voice » : cinématique, fenêtre, menu), abandonnée
-- sans moment calme dans les 2 min (narration §2.2, règles « Rythme »).
PlanPageRules.MarcelMaxWait = 120

export type CardState = "Available" | "TooExpensive" | "Built" | "Soon"

-- Aspect d'une carte « plan d'Émile » : `image` nil = repli (mise en page à icône d'avant les vignettes).
export type CardLook = {
	image: string?,
	imageTransparency: number,
	later: boolean, -- « Plus tard » de la main d'Émile dans la bande du haut (page verrouillée)
	icon: boolean, -- icône (carte, cadenas) au centre : seulement sans image
}

export type PageView = {
	id: string,
	order: number?,
	title: string, -- « Nouveau plan d'Émile »
	name: string, -- « Les deux rives »
	note: string, -- note d'Émile (sans guillemets) ; "" si absente
	announce: string, -- « Nouveau plan d'Émile : Les deux rives » (Models.Unlocked)
	image: string?, -- nil = repli (papier + icône de carte)
	marcel: string?, -- réplique de Marcel (plans 4 à 10), nil sinon
}

local function text(value: any): string?
	return if typeof(value) == "string" and value ~= "" then value else nil
end

-- Vignette d'un plan ; nil si l'id est inconnu ou si l'image a échoué au chargement (`failed`).
function PlanPageRules.Image(id: string?, failed: { [string]: boolean }?): string?
	if typeof(id) ~= "string" then
		return nil
	end
	local image = IMAGES[id]
	if image == nil or (failed ~= nil and failed[image] == true) then
		return nil
	end
	return image
end

function PlanPageRules.OrderOf(id: string?): number?
	if typeof(id) ~= "string" then
		return nil
	end
	return table.find(ORDER, id)
end

-- Aspect d'une carte : page verrouillée (« Soon ») pâlie avec « Plus tard » ; débloquée ou actuelle : dessin net.
function PlanPageRules.CardLook(state: CardState, image: string?): CardLook
	local locked = state == "Soon"
	if image == nil then
		return { image = nil, imageTransparency = 1, later = false, icon = true }
	end
	return {
		image = image,
		imageTransparency = if locked then PlanPageRules.LockedPale else 0,
		later = locked,
		icon = false,
	}
end

-- Hauteurs (pixels d'affichage) des bandes du haut et du bas d'une image affichée `height` pixels de haut.
function PlanPageRules.Bands(height: number): (number, number)
	local h = if height == height and height > 0 then height else 0
	return h * PlanPageRules.TopBand / PlanPageRules.SourceH, h * PlanPageRules.BottomBand / PlanPageRules.SourceH
end

-- Hauteur d'une image 4:3 affichée sur `width` pixels.
function PlanPageRules.HeightFor(width: number): number
	return width * PlanPageRules.SourceH / PlanPageRules.SourceW
end

-- Vue de la page « Nouveau plan d'Émile » ; nil si l'id n'est pas un plan connu (rien n'est montré).
function PlanPageRules.PageView(id: string?, failed: { [string]: boolean }?): PageView?
	if typeof(id) ~= "string" then
		return nil
	end
	local plan = (Strings.Models.Plan :: any)[id]
	if typeof(plan) ~= "table" then
		return nil
	end
	local name = text(plan.Name) or id
	local marcelLines = (Strings.Story.Marcel :: any).PlanUnlock
	return {
		id = id,
		order = PlanPageRules.OrderOf(id),
		title = Strings.Models.PageTitle,
		name = name,
		note = text(plan.Note) or "",
		announce = Strings.Fill(Strings.Models.Unlocked, { plan = name }),
		image = PlanPageRules.Image(id, failed),
		marcel = if typeof(marcelLines) == "table" then text(marcelLines[id]) else nil,
	}
end

-- Ajoute un plan à la file des pages à annoncer : ignoré s'il est déjà dans la file, à l'écran (`showing`) ou déjà
-- annoncé pendant cette session (`done`). Renvoie true s'il a été ajouté. Le « une fois par profil » (champ `mu`)
-- reste au serveur : le client n'annonce que ce qu'on lui demande, une fois par session au plus.
function PlanPageRules.Enqueue(queue: { string }, id: string, showing: string?, done: { [string]: boolean }): boolean
	if typeof(id) ~= "string" or id == "" then
		return false
	end
	if showing == id or done[id] == true or table.find(queue, id) ~= nil then
		return false
	end
	table.insert(queue, id)
	return true
end

-- Durée totale à l'écran (secondes) : glissades comprises, ou la tenue seule en mode calme.
function PlanPageRules.TotalSeconds(calm: boolean): number
	if calm then
		return PlanPageRules.Hold
	end
	return PlanPageRules.SlideIn + PlanPageRules.Hold + PlanPageRules.SlideOut
end

return PlanPageRules
