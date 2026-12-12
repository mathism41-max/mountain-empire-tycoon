--!strict
-- StationPanel : panneau de la station (phase 3) : note globale et flèche de réputation, 3 jauges de beauté, note de service et ses 4 critères (le plus faible en évidence), neige et départ de la dameuse. Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI.md §2 ; GDD v1.3 §10.3 (« Note 82 · Réputation 50 ↗ », 3 jauges, 4 critères, le
-- plus faible en évidence) ; DEC-018 (jamais bloquant, toujours quoi faire) ; DEC-020 (« Lieu magnifique ! »).
--
-- Règles :
-- - Affichage seulement : lit les attributs du joueur posés par le SERVEUR (StationBeauty, BeautyBase, BeautyRental,
--   BeautyCafe, ServiceNote, GlobalNote, Reputation, SnowQuality, Stars) et la station répliquée (UI/StationView).
--   Le critère Attente n'est pas publié : il est lu dans l'attribut « ServiceDetail » s'il existe (proposé au Lead,
--   « attente,accueil,restauration,entretien »), sinon déduit de la note de service et des 3 autres critères
--   (écart de 2 points au plus, dû à l'arrondi de la moyenne).
-- - Trois vues : repliée (exploration : note, résumé, la prochaine chose à faire), complète (bascule : clic ou
--   toucher sur le panneau, ou StationPanel.Toggle lié par le Lead à une action manette), construction (pose d'un
--   bâtiment ou d'une décoration : note et 3 jauges, gain indicatif de la pose en clair sur la jauge du lieu visé).
--   Masqué tant que la station est fermée, pendant la pose de piste ou de téléski et pendant la conduite de la dameuse.
-- - Retour PS5 du créateur (2026-12-07, photos de la télé) : le panneau complet restait ouvert au centre-droit,
--   par-dessus le prochain achat, le personnage et le décor (l'onglet « Tableau » de Ma station l'affichait dans le
--   HUD sans moyen simple de le refermer). Quand le HUD de la refonte est monté (ScreenGui MET_RefonteHud), les vues
--   repliée et complète ne s'affichent PLUS dans le HUD : le contenu est dans la fenêtre Ma station, onglet
--   « Tableau » (UI/StationBoardView, lue par StationPanel.Report). Seule la vue construction (jauges de beauté pendant
--   la pose d'un bâtiment ou d'une décoration) reste dans le HUD.
-- - Jamais la couleur seule : flèche dessinée + mot (« en hausse »), critère le plus faible = contour + phrase.
-- - DEC-087 (2026-12-09, docs/ui/BEAUTE_PALIERS_UI.md) : avec les paliers (attributs BeautyTier<Lieu>, BeautyNeed<Lieu>,
--   BeautyEarn<Lieu>), Report donne 4 lieux (+ Village), leurs étoiles, le total en €/s dans le titre, le lieu mis
--   en avant (UI/BeautyTierRules.Focus) avec sa ligne et ce qu'il lui manque. « Lieu magnifique » n'est plus fêté :
--   la bannière de palier (UI/BeautyUi) le remplace.
-- - Corrections du 2026-12-07 (vu en jeu) : « Pas encore de piste » n'apparaît plus deux fois dans la vue complète ;
--   les lignes tiennent dans le cadre (écarts comptés) ; aide de la touche de bascule (deps.toggleAction, défaut
--   ToggleStationPanel : « Croix dir. haut : détails » / « N : réduire ») ; sur tactile, le panneau passe sous la
--   ligne de mission de l'histoire (UI/StoryHud) et suit la taille d'interface du solde.
--
-- API (branchement par le Lead Luau, HudController ; voir docs/ui/PHASE3_UI.md §6) :
--   StationPanel.Mount(root: GuiObject, deps: Deps): Frame   -- crée le panneau dans la zone sûre du HUD
--   StationPanel.Toggle()                                    -- vue complète <-> repliée
--   StationPanel.SetExpanded(expanded: boolean)
--   StationPanel.IsExpanded(): boolean
--   StationPanel.Refresh()
--   StationPanel.Report(): Report                            -- valeurs et textes du tableau (UI/StationBoardView)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Economy = require(Config:WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local SnowRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SnowRules"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))

local BeautyTierRules = require(script.Parent:WaitForChild("BeautyTierRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Theme = require(script.Parent:WaitForChild("Theme"))

local C = Theme.Colors
local ATTR = ClientContract.PlayerAttributes
local NOTES = Economy.Notes
local PLACES = Economy.Beauty.Places -- { "Base", "Rental", "Cafe" }
local PLACE_ATTR: { [string]: string } = {
	Base = ATTR.BeautyBase,
	Rental = ATTR.BeautyRental,
	Cafe = ATTR.BeautyCafe,
}
-- DEC-087 : paliers par lieu (Base, Rental, Cafe, Village) : beauté, palier, version qui manque, €/s (attributs du
-- serveur, ClientContract). Clés absentes (serveur sans paliers) : le tableau garde l'affichage d'avant.
local TIER_PLACES = BeautyTierRules.Places
local TIER_BEAUTY_ATTR: { [string]: string } = {
	Base = ATTR.BeautyBase,
	Rental = ATTR.BeautyRental,
	Cafe = ATTR.BeautyCafe,
	Village = ATTR.BeautyVillage,
}
local CRITERIA = { "Wait", "Welcome", "Food", "Upkeep" }
-- Ordre de priorité à égalité (le plus facile à corriger d'abord).
local CRITERIA_PRIORITY = { "Welcome", "Food", "Upkeep", "Wait" }
local SERVICE_DETAIL_ATTR = "ServiceDetail" -- proposé au Lead : « attente,accueil,restauration,entretien »
local TREND_EPSILON = 1 -- points d'écart note / réputation sous lesquels la tendance est « stable »
local GOOD_CRITERION = 90 -- tous les critères au-dessus : « Service impeccable ! »
local MAGNIFICENT_SECONDS = 4
local POLL_SECONDS = 1 -- relecture de la station répliquée (niveaux, objets posés)

-- Contrat minimal des contrôleurs (Lead Luau), vérifié à l'exécution.
export type Deps = {
	build: any?, -- BuildController : GetStatus(), StateChanged
	groomer: any?, -- GroomerController : GetStatus(), RequestStart(), StateChanged
	input: any?, -- InputController : GetDevice(), GetLabel(name, device), GetKeyImage(name), DeviceChanged
	groomAnywhere: boolean?, -- GroomerStart accepté loin du garage (proposition au Lead) : aide « Carré » partout
	toggleAction: string?, -- action liée à Toggle (aide de touche) ; défaut "ToggleStationPanel"
	showToggleHint: (() -> boolean)?, -- faux : aide de bascule retirée (refonte : la touche ouvre « Ma station »)
}

type View = "Hidden" | "Compact" | "Full" | "Build"

-- Tableau de la station (fenêtre Ma station, onglet « Tableau ») : mêmes règles et mêmes textes que le panneau.
export type GroomerState = "NoSlope" | "Locked" | "NotBuilt" | "Ready"
export type Report = {
	open: boolean, -- profil chargé et station ouverte (sinon : pas encore notée)
	noteLine: string, -- « Note 62 · Réputation 40 (en hausse) »
	trend: string, -- "Up" | "Down" | "Flat"
	trendColor: Color3,
	domain: string?, -- « Forfait 5,00 € · Attrait ×1,00 » (nil : pas publié par le serveur)
	lifts: string?, -- « 1 remontée en service »
	liftsColor: Color3,
	beautyTitle: string, -- « Beauté 31 » ; avec les paliers : « Beauté 87 · rapporte ≈ +0,2 €/s »
	-- Lieux (Base, Rental, Cafe, puis Village avec les paliers) : beauté, construit, palier 0..4 et ses étoiles.
	-- `stars` : « ★★☆☆ », suivi avec les paliers de ce que le lieu rapporte (« ★★☆☆ · ≈ +0,1 €/s », QA m2).
	places: { [string]: { value: number, exists: boolean, tier: number, stars: string } },
	tiers: boolean, -- paliers publiés par le serveur (DEC-087) : 4 lieux, étoiles, lignes ci-dessous
	beautyFocus: string?, -- lieu mis en avant (BeautyTierRules.Focus) : contour Lanterne
	beautyTierLine: string, -- « Café · Superbe : +4 clients sur 100 prennent un chocolat (≈ +0,2 €/s) »
	beautyAdvice: string, -- avec les paliers : ce qu'il manque au lieu mis en avant (version, beauté)
	beautyAdviceColor: Color3,
	beautyHelp: string, -- v0.2 M3 : « Le village compte pour 25 au plus dans la beauté de la station » ("" : village fermé)
	serviceTitle: string, -- « Service 68 »
	criteria: { [string]: number },
	weakest: string?,
	serviceAdvice: string,
	serviceAdviceColor: Color3,
	snow: string,
	snowColor: Color3,
	advice: string, -- la prochaine chose à faire
	adviceColor: Color3,
	groomer: GroomerState,
	groomerText: string,
	groomerNightIn: number?, -- minutes avant la nuit (le jour, garage construit) : bouton grisé
	-- Menus v2 (DEC-113, ui-ux) : mêmes informations, en morceaux, pour les objets du tableau (plaque, forfait, étiquette).
	note: number, -- note de la station (arrondie)
	reputation: number, -- réputation (arrondie)
	trendWord: string, -- « en hausse », « en baisse », « stable »
	passPrice: string?, -- « 12,00 € » (nil : pas publié par le serveur)
	attract: number?, -- attrait (×1,15) ; nil avec passPrice
	liftsIdle: boolean, -- au moins une remontée posée à l'arrêt (étiquette d'alerte)
	beautyHead: string, -- « Beauté 64 »
	beautyEarn: string, -- « ≈ +0,2 €/s » quand les paliers rapportent, sinon ""
	-- Créateur (2026-12-12) : le nombre de skieurs quitte le HUD et se lit ici (onglet Station, UI/StationBoardView).
	skiers: number, -- skieurs présents (attribut SkiersPresent, sinon VisitorCount ; 0 si absent)
}

local StationPanel = {}

local player = Players.LocalPlayer
local deps: Deps = {}
local frame: Frame? = nil
local rows: { [string]: GuiObject } = {}
local gauges: { [string]: Components.Gauge } = {}
local headerText: TextLabel? = nil
local arrow: Components.Arrow? = nil
local groomHint: Components.KeyHint? = nil
local toggleHint: Components.KeyHint? = nil
local expanded = false
local lastBeauty: { [string]: number } = {}
local magnificentUntil = 0
local magnificentPlace = ""
local summary: StationView.Summary = StationView.Summarize()

-- ===== Lecture =====

local function num(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

-- Skieurs présents, comme l'ancien cartouche du HUD : SkiersPresent (servis récents + files), sinon VisitorCount.
local function skiersPresent(): number
	local value = player:GetAttribute(ATTR.SkiersPresent)
	if typeof(value) ~= "number" or value ~= value then
		value = player:GetAttribute(ATTR.VisitorCount)
	end
	return if typeof(value) == "number" and value == value and value > 0 then math.floor(value) else 0
end

local function call(target: any, name: string, ...: any): any
	if typeof(target) ~= "table" or typeof(target[name]) ~= "function" then
		return nil
	end
	local ok, result = pcall(target[name], ...)
	return if ok then result else nil
end

local function device(): string
	local value = call(deps.input, "GetDevice")
	return if typeof(value) == "string" then value else "KeyboardMouse"
end

local function buildStatus(): any
	return call(deps.build, "GetStatus")
end

local function groomerStatus(): any
	return call(deps.groomer, "GetStatus")
end

-- Critères de service : { Wait, Welcome, Food, Upkeep } (0..100).
local function serviceCriteria(): { [string]: number }
	local detail = player:GetAttribute(SERVICE_DETAIL_ATTR)
	if typeof(detail) == "string" then
		local values = string.split(detail, ",")
		local parsed: { number } = {}
		for _, text in values do
			local value = tonumber(text)
			if value == nil then
				break
			end
			table.insert(parsed, math.clamp(value, 0, 100))
		end
		if #parsed == 4 then
			return { Wait = parsed[1], Welcome = parsed[2], Food = parsed[3], Upkeep = parsed[4] }
		end
	end
	local welcome = if (summary.counts.Rental or 0) > 0 then NOTES.AccueilWithRental else NOTES.AccueilWithoutRental
	local cafeLevel = if (summary.counts.Cafe or 0) > 0 then summary.levels.Cafe or 1 else 0
	local food = if cafeLevel >= 2
		then NOTES.Restauration.Level2
		elseif cafeLevel >= 1 then NOTES.Restauration.Level1
		else NOTES.Restauration.None
	local upkeep = math.clamp(num(ATTR.SnowQuality), 0, 100)
	-- Attente déduite : moyenne arrondie de 4 critères -> écart de 2 points au plus.
	local wait = math.clamp(math.floor(4 * num(ATTR.ServiceNote) - (welcome + food + upkeep) + 0.5), 0, 100)
	return { Wait = wait, Welcome = welcome, Food = food, Upkeep = upkeep }
end

local function weakestCriterion(criteria: { [string]: number }): string?
	local best: string? = nil
	for _, name in CRITERIA_PRIORITY do
		if best == nil or criteria[name] < criteria[best :: string] then
			best = name
		end
	end
	if best and criteria[best] >= GOOD_CRITERION then
		return nil
	end
	return best
end

local function placeExists(place: string): boolean
	if place == "Base" then
		return summary.liftCount > 0
	end
	return (summary.counts[place] or 0) > 0
end

-- Lieu à décorer en priorité (lieu construit le plus faible, sinon lieu manquant) et phrase associée.
local function beautyAdvice(): (string?, string)
	local weakest: string? = nil
	for _, place in PLACES do
		if placeExists(place) and num(PLACE_ATTR[place]) < 100 then
			if weakest == nil or num(PLACE_ATTR[place]) < num(PLACE_ATTR[weakest :: string]) then
				weakest = place
			end
		end
	end
	if weakest then
		return weakest, (Strings.Beauty.Weakest :: any)[weakest]
	end
	for _, place in PLACES do
		if not placeExists(place) then
			return place, (Strings.Beauty.Missing :: any)[place]
		end
	end
	return nil, Strings.Beauty.AllMax
end

-- Paliers publiés par le serveur (attribut BeautyTierBase présent).
local function tiersActive(): boolean
	return typeof(player:GetAttribute(ATTR.BeautyTierBase)) == "number"
end

-- Nom d'attribut du contrat (ClientContract.PlayerAttributes : BeautyTier<Lieu>, BeautyNeed<Lieu>, BeautyEarn<Lieu>).
local function tierAttr(prefix: string, place: string): string
	local value = (ATTR :: any)[prefix .. place]
	return if typeof(value) == "string" then value else prefix .. place
end

local function optionalNumber(name: string): number?
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else nil
end

-- État de chaque lieu à paliers, dans l'ordre d'Economy.Beauty.TierPlaces (lecture seule des attributs).
local function tierStates(): { BeautyTierRules.PlaceState }
	local states: { BeautyTierRules.PlaceState } = {}
	for _, place in TIER_PLACES do
		local exists = if place == "Village" then VillageRules.IsOpen(num(ATTR.VillageState)) else placeExists(place)
		table.insert(states, {
			place = place,
			exists = exists,
			beauty = num(TIER_BEAUTY_ATTR[place]),
			tier = BeautyTierRules.Clean(player:GetAttribute(tierAttr("BeautyTier", place))),
			need = num(tierAttr("BeautyNeed", place)),
			earn = num(tierAttr("BeautyEarn", place)),
			-- v0.2 §3 (QA M2) : ce qui reste à acheter au village (nil : serveur qui ne les publie pas).
			platesLeft = if place == "Village" then optionalNumber(ATTR.BeautyVillagePlatesLeft) else nil,
			levelsLeft = if place == "Village" then optionalNumber(ATTR.BeautyVillageLevelsLeft) else nil,
		})
	end
	return states
end

local function snowState(): string
	return SnowRules.StateOf(num(ATTR.SnowQuality))
end

local function trend(): string
	local diff = num(ATTR.GlobalNote) - num(ATTR.Reputation)
	return if diff >= TREND_EPSILON then "Up" elseif diff <= -TREND_EPSILON then "Down" else "Flat"
end

-- Aide de la dameuse : (icône, texte, cliquable).
local function groomerLine(): (string?, string, boolean)
	if summary.slopeCount == 0 then
		return nil, Strings.Snow.NoSlope, false
	end
	local groomer = groomerStatus()
	local hasGarage = (summary.counts.Groomer or 0) > 0 or (typeof(groomer) == "table" and groomer.hasGarage == true)
	if not hasGarage then
		local spec = Economy.Groomer
		if num(ATTR.Stars) < spec.UnlockStars then
			return nil, Strings.Groomer.Locked, false
		end
		return nil, Strings.Groomer.NotBuilt, false
	end
	-- Le jour : « Damer : nuit dans N min », grisé (refus serveur « Daytime »).
	local nightIn = RefonteView.NightIn()
	if nightIn then
		return nil, Strings.Fill(Strings.Groomer.WaitNight, { minutes = nightIn }), false
	end
	local current = device()
	if current == "Touch" or current == "KeyboardMouse" then
		-- Clic ou toucher : départ d'ici (le serveur vérifie tout).
		local label = if current == "KeyboardMouse" then call(deps.input, "GetLabel", "GroomerStart", current) else nil
		local prefix = if typeof(label) == "string" and label ~= "?" then `{label} : ` else ""
		return nil, prefix .. Strings.Groomer.Start, true
	end
	-- Test PS5 du 2026-12-10 : GroomerStart n'a plus de touche manette (Lead) : départ par Ma station > Tableau (avant :
	-- « : damer la piste » sans touche).
	local padImage = call(deps.input, "GetKeyImage", "GroomerStart")
	local padLabel = call(deps.input, "GetLabel", "GroomerStart", current)
	if
		(typeof(padImage) ~= "string" or padImage == "")
		and (typeof(padLabel) ~= "string" or padLabel == "" or padLabel == "?")
	then
		return nil, Strings.Groomer.StartFromBoard, false
	end
	local near = typeof(groomer) == "table" and groomer.nearGarage == true
	if not near and not deps.groomAnywhere then
		return nil, Strings.Groomer.GoToGarage, false
	end
	local image = call(deps.input, "GetKeyImage", "GroomerStart")
	local label = call(deps.input, "GetLabel", "GroomerStart", current)
	local keyText = if typeof(label) == "string" and label ~= "?" then label else ""
	if typeof(image) == "string" and image ~= "" then
		return image, Strings.Actions.GroomerStart, false
	end
	return nil, `{keyText} : {Strings.Actions.GroomerStart}`, false
end

-- État de la dameuse pour le tableau de Ma station (bouton « Damer la piste » si le garage existe).
local function groomerState(): GroomerState
	if summary.slopeCount == 0 then
		return "NoSlope"
	end
	local groomer = groomerStatus()
	local hasGarage = (summary.counts.Groomer or 0) > 0 or (typeof(groomer) == "table" and groomer.hasGarage == true)
	if hasGarage then
		return "Ready"
	end
	return if num(ATTR.Stars) < Economy.Groomer.UnlockStars then "Locked" else "NotBuilt"
end

local function trendColor(direction: string): Color3
	return if direction == "Up" then C.Pine elseif direction == "Down" then C.SignalText else C.Frost
end

-- Ligne de neige (« Neige : Damée (82 %) » ou « Pas encore de piste ») et sa couleur.
local function snowLine(state: string): (string, Color3)
	if summary.slopeCount == 0 then
		return Strings.Snow.NoSlope, C.Frost
	end
	return Strings.SnowLine(state, num(ATTR.SnowQuality)),
		if state == "Groomed" then C.Pine elseif state == "Marked" then C.Glacier else C.Frost
end

-- Prochaine chose à faire : beauté, puis service, puis neige (« Lieu magnifique ! » pendant 4 s).
local function nextAdvice(weakest: string?, weakPlace: string?, beautyText: string, state: string): (string, Color3)
	if os.clock() < magnificentUntil then
		return Strings.BeautyMagnificent(magnificentPlace), C.Gold
	elseif weakest == "Welcome" or weakest == "Food" then
		return (Strings.Notes.Advice :: any)[weakest], C.Lantern
	elseif weakPlace then
		return beautyText, C.Lantern
	elseif weakest then
		return (Strings.Notes.Advice :: any)[weakest], C.Lantern
	elseif summary.slopeCount > 0 and state ~= "Groomed" then
		return if num(ATTR.SnowQuality) > 0 then Strings.Snow.Regroom else Strings.Snow.NeverGroomed, C.Lantern
	end
	return Strings.Notes.AllGood, C.Pine
end

-- ===== Vue =====

-- HUD de la refonte monté (UI/RefonteHud) : le tableau vit dans Ma station, plus dans le HUD.
local function refonteMounted(): boolean
	local playerGui = player:FindFirstChildOfClass("PlayerGui")
	return playerGui ~= nil and playerGui:FindFirstChild("MET_RefonteHud") ~= nil
end

local function currentView(): View
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	if not loaded or player:GetAttribute(ATTR.StationOpen) ~= true then
		return "Hidden"
	end
	local groomer = groomerStatus()
	if typeof(groomer) == "table" and typeof(groomer.state) == "string" and groomer.state ~= "" then
		return "Hidden"
	end
	local status = buildStatus()
	if typeof(status) == "table" and status.mode == "Build" then
		return if status.category == "Building" then "Build" else "Hidden"
	end
	if refonteMounted() then
		return "Hidden" -- jamais ouvert en permanence par-dessus le jeu (retour PS5 du 2026-12-07)
	end
	return if expanded then "Full" else "Compact"
end

-- Lignes visibles par vue (ordre d'affichage). « ToggleHint » : aide de la touche qui bascule la vue (retirée sur
-- tactile, où l'on touche l'en-tête, et si l'action n'existe pas).
local VIEW_ROWS: { [View]: { string } } = {
	Hidden = {},
	Compact = { "Header", "Summary", "Domain", "Advice", "Groomer", "ToggleHint" },
	Build = { "Header", "BeautyTitle", "Base", "Rental", "Cafe", "BeautyAdvice" },
	Full = {
		"Header",
		"Domain",
		"Lifts",
		"BeautyTitle",
		"Base",
		"Rental",
		"Cafe",
		"BeautyAdvice",
		"ServiceTitle",
		"Wait",
		"Welcome",
		"Food",
		"Upkeep",
		"ServiceAdvice",
		"Snow",
		"Groomer",
		"ToggleHint",
	},
}
local ROW_UNIT = 0.034 -- hauteur d'une ligne, fraction de la zone sûre (≈ 23 px en 720 : texte ≥ 18)
local HEADER_UNITS = 1.4
local PAD_Y = 0.02 -- marge haute et basse (UIPadding, part de la hauteur du panneau)
local ROW_GAP = 0.004 -- écart entre deux lignes (UIListLayout, part de la hauteur du contenu)
local TOUCH_TOP = 0.27 -- tactile : sous le solde
local WALLET_HEIGHT = 0.25 -- hauteur du panneau du solde (HudController.buildWallet), avant UIScale
local STORY_LINE = "StoryLine" -- ligne de mission de UI/StoryHud (même zone sûre) : le panneau passe dessous

-- Lignes réellement affichées : sans piste, la ligne de neige dit déjà « Pas encore de piste » (la ligne de la
-- dameuse le répétait) ; l'aide de bascule n'existe ni sur tactile ni sans action liée.
local function visibleRows(view: View): { string }
	local out: { string } = {}
	for _, name in VIEW_ROWS[view] do
		local keep = true
		if name == "Groomer" and view == "Full" and summary.slopeCount == 0 then
			keep = false
		elseif name == "Domain" or name == "Lifts" then
			-- Alpha, lot 2 : forfait domaine et remontées en service, seulement si le serveur les publie.
			keep = typeof(player:GetAttribute(ATTR.LiftPassPrice)) == "number"
		elseif name == "ToggleHint" then
			local label = call(deps.input, "GetLabel", deps.toggleAction or "ToggleStationPanel", device())
			keep = device() ~= "Touch" and typeof(label) == "string" and label ~= "?"
			local wanted = deps.showToggleHint
			if keep and wanted then
				local ok, value = pcall(wanted)
				keep = not ok or value ~= false
			end
		end
		if keep then
			table.insert(out, name)
		end
	end
	return out
end

local function layout(view: View)
	local panel = frame
	if panel == nil then
		return
	end
	if view == "Hidden" then
		panel.Visible = false
		return
	end
	local list = visibleRows(view)
	local units = 0
	for _, name in list do
		units += if name == "Header" then HEADER_UNITS else 1
	end
	for _, row in rows do
		row.Visible = false
		row.LayoutOrder = 0
	end
	-- Les lignes et leurs écarts tiennent exactement dans le contenu (la dernière ligne débordait : 14 lignes à
	-- 98 % + 13 écarts de 0,4 % = 103 %, vu en jeu le 2026-12-06).
	-- (marge de sécurité de 5 % sur les écarts et de 0,5 % au total : arrondis au pixel près).
	local fill = 1 - math.max(#list - 1, 0) * ROW_GAP * 1.05 - 0.005
	for order, name in list do
		local row = rows[name]
		if row then
			row.Visible = true
			row.LayoutOrder = order
			local share = (if name == "Header" then HEADER_UNITS else 1) / units
			row.Size = UDim2.fromScale(1, share * fill)
		end
	end
	panel.Size = UDim2.fromScale(0.27, (units * ROW_UNIT) / (1 - 2 * PAD_Y))
	-- Tactile : à gauche sous le solde (la colonne de boutons tactiles occupe la droite), et sous la ligne de mission
	-- de l'histoire si elle est affichée ; sinon en haut à droite, sous le bouton des paramètres.
	if device() == "Touch" then
		-- Les panneaux du HUD grandissent depuis leur coin haut gauche avec la taille d'interface (UIScale posé par
		-- HudController) : le solde occupe 0,25 × échelle.
		local function scaleOf(object: Instance): number
			local uiScale = object:FindFirstChildOfClass("UIScale")
			return if uiScale then uiScale.Scale else 1
		end
		local top = math.max(TOUCH_TOP, WALLET_HEIGHT * scaleOf(panel) + 0.02)
		local parent = panel.Parent
		local storyLine = if parent then parent:FindFirstChild(STORY_LINE) else nil
		if storyLine and storyLine:IsA("GuiObject") and storyLine.Visible then
			top = math.max(top, storyLine.Position.Y.Scale + storyLine.Size.Y.Scale * scaleOf(storyLine) + 0.01)
		end
		panel.AnchorPoint = Vector2.new(0, 0)
		panel.Position = UDim2.fromScale(0, top)
	else
		panel.AnchorPoint = Vector2.new(1, 0)
		panel.Position = UDim2.fromScale(1, 0.075)
	end
	panel.Visible = true
end

local function setRowText(name: string, text: string, color: Color3?)
	local row = rows[name]
	if row and row:IsA("TextLabel") then
		row.Text = text
		if color then
			row.TextColor3 = color
		end
	end
end

function StationPanel.Refresh()
	local panel = frame
	if panel == nil then
		return
	end
	local view = currentView()
	layout(view)
	if view == "Hidden" then
		return
	end
	-- En-tête : note globale, réputation, tendance (flèche dessinée + mot).
	local direction = trend()
	local header = headerText
	if header then
		header.Text = Strings.NotesLine(num(ATTR.GlobalNote), num(ATTR.Reputation), direction)
	end
	local trendArrow = arrow
	if trendArrow then
		Components.setArrow(trendArrow, direction, trendColor(direction))
	end
	-- Domaine (alpha, lot 2) : forfait en vigueur, attractivité (1 si l'attribut manque), remontées en service.
	local attractValue = player:GetAttribute(ATTR.Attractiveness)
	local attract = if typeof(attractValue) == "number" and attractValue == attractValue then attractValue else 1
	setRowText("Domain", Strings.DomainLine(Format.Money(num(ATTR.LiftPassPrice)), attract), C.Glacier)
	local operating = num(ATTR.OperatingLifts)
	setRowText(
		"Lifts",
		Strings.OperatingLifts(operating, summary.liftCount),
		if operating < summary.liftCount then C.Lantern else C.Frost
	)
	-- Beauté : 3 jauges, aperçu indicatif de la pose en cours.
	local status = buildStatus()
	local previewPlace = if typeof(status) == "table"
			and status.mode == "Build"
			and status.beautyApplies
		then status.beautyPlace
		else nil
	local previewGain = if previewPlace and typeof(status.beautyGain) == "number" then status.beautyGain else 0
	local now = os.clock()
	for _, place in PLACES do
		local gauge = gauges[place]
		if gauge then
			local exists = placeExists(place)
			local value = num(PLACE_ATTR[place])
			local preview = if place == previewPlace then previewGain else nil
			local text = if not exists
				then "—"
				elseif preview and preview > 0 then `{math.floor(value + 0.5)} +{math.floor(preview + 0.5)}`
				else nil
			Components.setGauge(gauge, value, preview, text, if value >= 100 then C.Gold else C.Pine)
			gauge.focus.Enabled = place == previewPlace
			gauge.name.TextColor3 = if place == previewPlace then C.Lantern else C.Frost
		end
	end
	setRowText("BeautyTitle", `{Strings.Beauty.Title} {math.floor(num(ATTR.StationBeauty) + 0.5)}`)
	local weakPlace, beautyText = beautyAdvice()
	if now < magnificentUntil then
		setRowText("BeautyAdvice", Strings.BeautyMagnificent(magnificentPlace), C.Gold)
	else
		setRowText("BeautyAdvice", beautyText, if weakPlace then C.Lantern else C.Pine)
	end
	-- Service : 4 critères, le plus faible en évidence (contour + phrase).
	local criteria = serviceCriteria()
	local weakest = weakestCriterion(criteria)
	for _, name in CRITERIA do
		local gauge = gauges[name]
		if gauge then
			Components.setGauge(gauge, criteria[name], nil, nil, if name == weakest then C.Lantern else C.Glacier)
			gauge.focus.Enabled = name == weakest
			gauge.name.TextColor3 = if name == weakest then C.Lantern else C.Frost
		end
	end
	setRowText("ServiceTitle", `{Strings.Notes.Service} {math.floor(num(ATTR.ServiceNote) + 0.5)}`)
	setRowText(
		"ServiceAdvice",
		if weakest then (Strings.Notes.Advice :: any)[weakest] else Strings.Notes.AllGood,
		if weakest then C.Lantern else C.Pine
	)
	-- Neige.
	local state = snowState()
	setRowText("Snow", snowLine(state))
	-- Résumé (vue repliée) et prochaine chose à faire : beauté, puis service, puis neige.
	setRowText("Summary", Strings.StationSummary(num(ATTR.StationBeauty), num(ATTR.ServiceNote), state), C.Frost)
	setRowText("Advice", nextAdvice(weakest, weakPlace, beautyText, state))
	-- Dameuse.
	local hint = groomHint
	if hint then
		local image, text, clickable = groomerLine()
		Components.setKeyHint(hint, image, text)
		hint.text.TextColor3 = if clickable or image then C.Snow else C.Frost
		local button = rows.Groomer
		if button and button:IsA("TextButton") then
			button.Active = clickable
			button.AutoButtonColor = clickable
			button.BackgroundTransparency = if clickable then 0.35 else 1
		end
	end
	-- Aide de bascule (deps.toggleAction, défaut ToggleStationPanel).
	local toggle = toggleHint
	if toggle and toggle.frame.Visible then
		local current = device()
		local action = deps.toggleAction or "ToggleStationPanel"
		local word = if view == "Full" then Strings.Notes.LessHint else Strings.Notes.MoreHint
		local image = if current == "Gamepad" then call(deps.input, "GetKeyImage", action) else nil
		if typeof(image) == "string" and image ~= "" then
			Components.setKeyHint(toggle, image, word)
		else
			local label = call(deps.input, "GetLabel", action, current)
			Components.setKeyHint(toggle, nil, `{if typeof(label) == "string" then label else "?"} : {word}`)
		end
	end
end

-- Un lieu atteint 100 : « Lieu magnifique ! » (DEC-020 : visuel + son + vibration désactivable).
local function onBeautyChanged(place: string)
	local value = num(PLACE_ATTR[place])
	local previous = lastBeauty[place]
	lastBeauty[place] = value
	-- DEC-087 : avec les paliers, 100 de beauté sans bâtiment en version 3 n'est que « Superbe » : la fête est la
	-- bannière de palier (UI/BeautyUi, ProgressEvent « BeautyTier »), jamais « Lieu magnifique » en plus.
	if previous ~= nil and previous < 100 and value >= 100 and not tiersActive() then
		magnificentUntil = os.clock() + MAGNIFICENT_SECONDS
		magnificentPlace = place
		local gauge = gauges[place]
		Feedback.Play("PlaceBeauty100", {
			gui = if gauge and gauge.frame.Visible then gauge.frame else frame,
			worldPosition = StationView.PlacePosition(place),
			text = Strings.Feedback.Magnificent,
		})
		task.delay(MAGNIFICENT_SECONDS + 0.1, StationPanel.Refresh)
	end
end

-- Tableau de la station (fenêtre Ma station, onglet « Tableau », UI/StationBoardView) : relu à chaque appel, même
-- si le panneau n'est pas monté (les aides de la dameuse lisent alors seulement la station répliquée).
function StationPanel.Report(): Report
	summary = StationView.Summarize()
	local direction = trend()
	local hasDomain = typeof(player:GetAttribute(ATTR.LiftPassPrice)) == "number"
	local attractValue = player:GetAttribute(ATTR.Attractiveness)
	local attract = if typeof(attractValue) == "number" and attractValue == attractValue then attractValue else 1
	local operating = num(ATTR.OperatingLifts)
	local places: { [string]: { value: number, exists: boolean, tier: number, stars: string } } = {}
	for _, place in PLACES do
		places[place] =
			{ value = num(PLACE_ATTR[place]), exists = placeExists(place), tier = 0, stars = BeautyTierRules.Stars(0) }
	end
	local weakPlace, beautyText = beautyAdvice()
	local beautyLine, beautyColor = beautyText, if weakPlace then C.Lantern else C.Pine
	if os.clock() < magnificentUntil then
		beautyLine, beautyColor = Strings.BeautyMagnificent(magnificentPlace), C.Gold
	end
	local beautyTitle = `{Strings.Beauty.Title} {math.floor(num(ATTR.StationBeauty) + 0.5)}`
	local beautyHead = beautyTitle
	local beautyEarn = ""
	-- DEC-087 : paliers par lieu. Chaque chiffre de beauté dit ce qu'il fait (BEAUTE_QUI_RAPPORTE §3).
	local tiers = tiersActive()
	local focusPlace: string? = nil
	local tierLine = ""
	local help = ""
	if tiers then
		local states = tierStates()
		for _, state in states do
			places[state.place] = {
				value = state.beauty,
				exists = state.exists,
				tier = state.tier,
				stars = BeautyTierRules.PlaceEarn(state),
			}
			if state.place == "Village" and state.exists then
				help = BeautyTierRules.VillageCapHelp()
			end
		end
		local earn = BeautyTierRules.Earn(BeautyTierRules.TotalEarn(states))
		if earn ~= "" then
			beautyEarn = earn
			beautyTitle = Strings.Fill(Strings.BeautyTiers.Title, { title = beautyTitle, earn = earn })
		end
		local focus = BeautyTierRules.Focus(states)
		if focus then
			focusPlace = focus.place
			tierLine = BeautyTierRules.Line(focus)
			beautyLine = BeautyTierRules.Advice(focus)
			beautyColor = if focus.tier >= BeautyTierRules.MaxTier then C.Gold else C.Lantern
		end
	end
	local criteria = serviceCriteria()
	local weakest = weakestCriterion(criteria)
	local state = snowState()
	local snow, snowColor = snowLine(state)
	local advice, adviceColor = nextAdvice(weakest, weakPlace, beautyText, state)
	local groomer = groomerState()
	local nightIn = if groomer == "Ready" then RefonteView.NightIn() else nil
	local groomerText = if nightIn
		then Strings.Fill(Strings.Groomer.WaitNight, { minutes = nightIn })
		elseif groomer == "Ready" then Strings.Groomer.Start
		elseif groomer == "Locked" then Strings.Groomer.Locked
		elseif groomer == "NotBuilt" then Strings.Groomer.NotBuilt
		else Strings.Snow.NoSlope
	return {
		open = player:GetAttribute(ATTR.DataState) == "Loaded" and player:GetAttribute(ATTR.StationOpen) == true,
		noteLine = Strings.NotesLine(num(ATTR.GlobalNote), num(ATTR.Reputation), direction),
		trend = direction,
		trendColor = trendColor(direction),
		domain = if hasDomain then Strings.DomainLine(Format.Money(num(ATTR.LiftPassPrice)), attract) else nil,
		lifts = if hasDomain then Strings.OperatingLifts(operating, summary.liftCount) else nil,
		liftsColor = if operating < summary.liftCount then C.Lantern else C.Frost,
		beautyTitle = beautyTitle,
		places = places,
		tiers = tiers,
		beautyFocus = focusPlace,
		beautyTierLine = tierLine,
		beautyAdvice = beautyLine,
		beautyAdviceColor = beautyColor,
		beautyHelp = help,
		serviceTitle = `{Strings.Notes.Service} {math.floor(num(ATTR.ServiceNote) + 0.5)}`,
		criteria = criteria,
		weakest = weakest,
		serviceAdvice = if weakest then (Strings.Notes.Advice :: any)[weakest] else Strings.Notes.AllGood,
		serviceAdviceColor = if weakest then C.Lantern else C.Pine,
		snow = snow,
		snowColor = snowColor,
		advice = advice,
		adviceColor = adviceColor,
		groomer = groomer,
		groomerText = groomerText,
		groomerNightIn = nightIn,
		note = math.floor(num(ATTR.GlobalNote) + 0.5),
		reputation = math.floor(num(ATTR.Reputation) + 0.5),
		trendWord = (Strings.Notes.Trend :: any)[direction] or Strings.Notes.Trend.Flat,
		passPrice = if hasDomain then Format.Money(num(ATTR.LiftPassPrice)) else nil,
		attract = if hasDomain then attract else nil,
		liftsIdle = hasDomain and operating < summary.liftCount,
		beautyHead = beautyHead,
		beautyEarn = beautyEarn,
		skiers = skiersPresent(),
	}
end

function StationPanel.Toggle()
	StationPanel.SetExpanded(not expanded)
end

function StationPanel.SetExpanded(value: boolean)
	expanded = value == true
	StationPanel.Refresh()
end

function StationPanel.IsExpanded(): boolean
	return expanded
end

-- ===== Construction =====

local function textRow(parent: Instance, name: string, props: { [string]: any }?): TextLabel
	local label = Components.label(parent, {
		Name = name,
		Size = UDim2.fromScale(1, 0.1),
		Visible = false,
	}, 22)
	for key, value in props or {} do
		(label :: any)[key] = value
	end
	rows[name] = label
	return label
end

local function build(root: GuiObject): Frame
	local panel = Components.panel(root, {
		Name = "StationPanel",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0.075),
		Size = UDim2.fromScale(0.27, 0.2),
		Visible = false,
	})
	Components.padding(panel, 0.04, PAD_Y)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(ROW_GAP, 0),
	}, panel)

	-- En-tête cliquable (vue complète / repliée) : texte + flèche + aide de touche manette.
	local header = Components.make("TextButton", {
		Name = "Header",
		Text = "",
		AutoButtonColor = false,
		Selectable = false,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0.15),
		Visible = false,
	}, panel) :: TextButton
	header:SetAttribute(Components.BlocksPointer, true)
	headerText = Components.label(header, {
		Name = "Text",
		Size = UDim2.fromScale(0.86, 1),
		FontFace = Theme.Fonts.Bold,
	}, 26)
	arrow = Components.arrow(header, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1, 0.5),
		Size = UDim2.fromScale(0.7, 0.7),
	})
	header.Activated:Connect(StationPanel.Toggle)
	rows.Header = header

	textRow(panel, "Summary")
	textRow(panel, "Domain")
	textRow(panel, "Lifts")
	textRow(panel, "Advice", { FontFace = Theme.Fonts.Bold })
	textRow(panel, "BeautyTitle", { FontFace = Theme.Fonts.Bold })
	for order, place in PLACES do
		local gauge = Components.gauge(panel, place, order)
		gauge.name.Text = (Strings.Beauty.Places :: any)[place] or place
		gauge.frame.Visible = false
		gauges[place] = gauge
		rows[place] = gauge.frame
	end
	textRow(panel, "BeautyAdvice")
	textRow(panel, "ServiceTitle", { FontFace = Theme.Fonts.Bold })
	for order, name in CRITERIA do
		local gauge = Components.gauge(panel, name, order)
		gauge.name.Text = (Strings.Notes.Criteria :: any)[name] or name
		gauge.frame.Visible = false
		gauges[name] = gauge
		rows[name] = gauge.frame
	end
	textRow(panel, "ServiceAdvice")
	textRow(panel, "Snow")

	-- Dameuse : bouton (souris, tactile) ou aide de touche (manette, clavier).
	local groomerButton = Components.make("TextButton", {
		Name = "Groomer",
		Text = "",
		Selectable = false,
		AutoButtonColor = false,
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0.1),
		Visible = false,
	}, panel) :: TextButton
	Components.corner(groomerButton, 0.3)
	groomerButton:SetAttribute(Components.BlocksPointer, true)
	groomHint = Components.keyHint(groomerButton, { Size = UDim2.fromScale(1, 1) }, 22)
	local hint = groomHint :: Components.KeyHint
	hint.text.TextXAlignment = Enum.TextXAlignment.Left
	groomerButton.Activated:Connect(function()
		if groomerButton.Active then
			call(deps.groomer, "RequestStart")
		end
	end)
	rows.Groomer = groomerButton

	-- Aide de la touche qui bascule la vue (« Croix dir. haut : détails » ; « N : réduire »).
	toggleHint = Components.keyHint(panel, { Name = "ToggleHint", Size = UDim2.fromScale(1, 0.1), Visible = false }, 20)
	local toggle = toggleHint :: Components.KeyHint
	toggle.text.TextXAlignment = Enum.TextXAlignment.Left
	toggle.text.TextColor3 = C.Frost
	rows.ToggleHint = toggle.frame
	return panel
end

local function connectSignal(target: any, name: string, callback: (...any) -> ())
	if typeof(target) ~= "table" then
		return
	end
	local event = target[name]
	if typeof(event) == "table" or typeof(event) == "RBXScriptSignal" then
		pcall(function()
			event:Connect(callback)
		end)
	end
end

function StationPanel.Mount(root: GuiObject, dependencies: Deps?): Frame
	if frame then
		return frame :: Frame
	end
	deps = dependencies or {}
	local panel = build(root)
	frame = panel
	for _, place in PLACES do
		lastBeauty[place] = nil
		player:GetAttributeChangedSignal(PLACE_ATTR[place]):Connect(function()
			onBeautyChanged(place)
			StationPanel.Refresh()
		end)
	end
	for _, name in
		{
			ATTR.StationBeauty,
			ATTR.ServiceNote,
			ATTR.GlobalNote,
			ATTR.Reputation,
			ATTR.SnowQuality,
			ATTR.Stars,
			ATTR.StationOpen,
			ATTR.DataState,
			SERVICE_DETAIL_ATTR,
			ATTR.LiftPassPrice,
			ATTR.Attractiveness,
			ATTR.OperatingLifts,
		}
	do
		player:GetAttributeChangedSignal(name):Connect(StationPanel.Refresh)
	end
	connectSignal(deps.build, "StateChanged", StationPanel.Refresh)
	connectSignal(deps.groomer, "StateChanged", StationPanel.Refresh)
	connectSignal(deps.input, "DeviceChanged", StationPanel.Refresh)
	-- Valeur de départ des jauges : le palier 100 ne se fête qu'en jeu, jamais au chargement.
	task.spawn(function()
		while frame ~= nil do
			if player:GetAttribute(ATTR.DataState) == "Loaded" then
				for _, place in PLACES do
					if lastBeauty[place] == nil then
						lastBeauty[place] = num(PLACE_ATTR[place])
					end
				end
			end
			summary = StationView.Summarize()
			StationPanel.Refresh()
			task.wait(POLL_SECONDS)
		end
	end)
	return panel
end

return StationPanel
