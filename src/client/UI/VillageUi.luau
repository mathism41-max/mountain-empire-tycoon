--!strict
-- VillageUi : interface du village de montagne en jeu : message d'une ligne à l'ouverture (1 000e client) et après chaque plaque, pastille sur Ma station, « Montrer » (guidage vers la plaque la moins chère) et « Déplacer » (Remote VillageMove, refus lisibles). Propriétaire : ui-ux.
-- Spécification : docs/ui/VILLAGE_UI.md ; docs/design/VILLAGE.md v1.1 §3.2 (règle 9), §3.3, §11 ; TechnicalArchitecture
-- §8 novovicies (attribut VillageState ; ProgressEvent VillageOpened / VillagePlate ; ActionResult VillageMove).
-- Règles :
-- - Intentions seulement : VillageMove(building 1..5, site 1..2). Le serveur décide (refus : Strings.VillageError).
--   Le menu ne vend rien : on achète sur place (plaques au sol, UI/PadGuide).
-- - Débit de VillageMove : 1 envoi / 10 s (Types/Network) ; un envoi rejeté par le débit n'a AUCUNE réponse : le
--   client refuse lui-même une 2e pression trop tôt (« Un instant ») et rend la main après 4 s sans réponse.
-- - Ouverture : message d'une ligne SANS cinématique (lot suivant) ; la file UI/Notices le garde tant qu'une
--   cinématique est en cours (garde « Toast » de UI/Refonte) : jamais pendant une autre cinématique.
-- - Aucune boucle : tout arrive par les événements (UI/Refonte les relaie).
--
-- API (UI/Refonte, UI/VillageView) :
--   VillageUi.Init(deps)
--   VillageUi.IsAvailable(): boolean           -- village ouvert (onglet Village, ligne du journal)
--   VillageUi.Show(index?)                     -- « Montrer » : ferme les fenêtres, guide vers la plaque la moins chère
--                                              -- (ou la plaque `index` choisie dans la barre de l'onglet Village)
--   VillageUi.Move(rank: number)               -- « Déplacer » le grand bâtiment `rank` de l'autre côté de la rue
--   VillageUi.IsMoving(): boolean              -- déplacement envoyé, réponse attendue
--   VillageUi.OnResult(result)                 -- ActionResult « VillageMove »
--   VillageUi.OnProgress(event)                -- ProgressEvent « VillageOpened », « VillagePlate », « VillageLot »,
--                                              -- « VillageLevel » (DEC-087 : niveaux des commerces)
--   VillageUi.TakeStationDot(): boolean        -- vrai une fois après l'ouverture (Ma station s'ouvre sur Village)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyVillage = require(Shared:WaitForChild("Config"):WaitForChild("EconomyVillage"))
local ValleyTemplate = require(Shared:WaitForChild("Config"):WaitForChild("ValleyTemplate"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local VillageRules = require(Shared:WaitForChild("Utilities"):WaitForChild("VillageRules"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local PadGuide = require(script.Parent:WaitForChild("PadGuide"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local VillageLevelText = require(script.Parent:WaitForChild("VillageLevelText"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))

local V = Strings.Village

local SHOW_SECONDS = 60 -- guidage de « Montrer » au plus
local MOVE_COOLDOWN = 10 -- s : débit de VillageMove (capacité 1, 0,1 par seconde)
local RESULT_TIMEOUT = 4 -- s sans réponse : la main est rendue

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?, -- UI/RefonteHud : Toast, Info, SetDot, TileGui
	closeWindows: (() -> ())?, -- fermer les fenêtres avant « Montrer »
}

local VillageUi = {}

local deps: Deps? = nil
local stationDot = false
local moveSentAt: number? = nil -- os.clock() du dernier envoi accepté par `send`
local moveWaiting = false

local function hudCall(name: string, ...: any): any
	return Components.call(if deps then deps.hud else nil, name, ...)
end

function VillageUi.IsAvailable(): boolean
	return VillageRules.IsOpen(VillageText.Vg())
end

-- Position de repli d'une plaque (gabarit de la vallée), tant que le modèle n'est pas répliqué.
local function fallbackPosition(plate: VillageRules.Plate): Vector3?
	local origin = StationView.Origin()
	local building = (ValleyTemplate.Village.Buildings :: any)[plate.spec.building]
	local site = if building then building.sites[plate.site] or building.sites[1] else nil
	if origin == nil or site == nil then
		return nil
	end
	local s = World.StudsPerMeter
	local plaque = site.plaque :: Vector2
	local floor = ValleyTemplate.VillageFloorMeters(plaque.Y)
	return origin:PointToWorldSpace(Vector3.new(plaque.X * s, floor * s, plaque.Y * s))
end

-- « Montrer » un lotissement : guidage vers « Village_Lot<n> » (position de repli : aucune, la plaque est répliquée).
local function showLot(n: number)
	if deps and deps.closeWindows then
		deps.closeWindows()
	end
	local padId = VillageRules.LotPadId(n)
	if not PadGuide.Focus(padId, SHOW_SECONDS, nil) then
		Feedback.Play("Refuse")
		hudCall("Refuse", V.NotHere)
		return
	end
	Feedback.Play("UiConfirm")
	hudCall("Toast", Strings.Fill(V.Showing, { name = VillageText.LotName(n) }))
end

-- Plaque ouverte d'index `index` (1er emplacement si le bâtiment en a 2), nil si elle n'est pas ouverte à l'achat.
local function openPlate(vg: number, index: number): VillageRules.Plate?
	for _, entry in VillageRules.Visible(vg, MultPrices.ClientOpenTier(Players.LocalPlayer)) do
		if entry.index == index then
			return entry
		end
	end
	return nil
end

-- « Montrer » : la plaque la moins chère parmi les achats ouverts (VillageRules.Cheapest), ou la plaque `index` choisie
-- dans la barre des 25 cases de l'onglet Village (UI/VillageView) si elle est ouverte à l'achat.
function VillageUi.Show(index: number?)
	local vg = VillageText.Vg()
	local plate = if index
		then openPlate(vg, index)
		else VillageRules.Cheapest(vg, MultPrices.ClientOpenTier(Players.LocalPlayer))
	if index and plate == nil then
		Feedback.Play("Refuse")
		hudCall("Refuse", V.Detail.NotOpen)
		return
	end
	if plate == nil then
		-- Village complet : le lotissement ouvert à l'achat (DEC-068), sa plaque est unique.
		local lot = VillageRules.NextLot(vg, VillageText.Vl(), MultPrices.ClientOpenTier(Players.LocalPlayer))
		if lot then
			showLot(lot)
			return
		end
		Feedback.Play("Refuse")
		hudCall("Refuse", if VillageRules.IsOpen(vg) then V.Done else Strings.Errors.Locked)
		return
	end
	if deps and deps.closeWindows then
		deps.closeWindows()
	end
	local fallback = fallbackPosition(plate)
	local seen = PadGuide.Focus(plate.padId, SHOW_SECONDS, fallback)
	if not seen and fallback == nil then
		Feedback.Play("Refuse")
		hudCall("Refuse", V.NotHere)
		return
	end
	Feedback.Play("UiConfirm")
	hudCall("Toast", Strings.Fill(V.Showing, { name = VillageText.Name(plate.spec) }))
end

function VillageUi.IsMoving(): boolean
	return moveWaiting and moveSentAt ~= nil and os.clock() - (moveSentAt :: number) < RESULT_TIMEOUT
end

-- « Déplacer » : grand bâtiment `rank` (Config/EconomyVillage.TwoSiteBuildings) vers l'autre emplacement (gratuit).
function VillageUi.Move(rank: number)
	local current = deps
	if current == nil then
		return
	end
	local building = VillageRules.TwoSiteBuilding(rank)
	if building == nil then
		return
	end
	local now = os.clock()
	if VillageUi.IsMoving() or (moveSentAt ~= nil and now - (moveSentAt :: number) < MOVE_COOLDOWN) then
		Feedback.Play("Refuse")
		hudCall("Refuse", V.Errors.Busy)
		return
	end
	local vg = VillageText.Vg()
	local target = if VillageRules.SiteOf(vg, building) == 2 then 1 else 2
	-- Contrôle local (affichage) : mêmes règles que le serveur, qui revérifie tout.
	local ok, refusal = VillageRules.CheckMove(vg, rank, target)
	if not ok then
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.VillageError(refusal))
		return
	end
	if not current.send("VillageMove", rank, target) then
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.Errors.Unavailable)
		return
	end
	moveSentAt = now
	moveWaiting = true
	Feedback.Play("UiConfirm")
end

function VillageUi.OnResult(result: any)
	if typeof(result) ~= "table" or result.action ~= "VillageMove" then
		return
	end
	moveWaiting = false
	if result.ok == true then
		local building = VillageRules.TwoSiteBuilding(result.building)
		local name = if building then (V.Buildings :: any)[building] else nil
		Feedback.Play("Place")
		hudCall("Toast", Strings.Fill(V.Moved, { name = if typeof(name) == "string" then name else "" }))
	else
		Feedback.Play("Refuse")
		hudCall("Refuse", Strings.VillageError(if typeof(result.error) == "string" then result.error else nil))
	end
end

-- « 1 000e client » : nombre groupé (1 000), message d'une ligne qui attend la fin de toute cinématique.
local function onOpened()
	Feedback.Play("Star", { gui = hudCall("TileGui", "Station") })
	hudCall(
		"Info",
		Strings.Fill(V.Opened, { count = VillageText.Count(EconomyVillage.UnlockClients) }),
		"VillageOpened",
		Notices.Priority.Story
	)
	stationDot = true
	hudCall("SetDot", "Station", -1)
end

local function onPlate(count: number, plateId: string?)
	local total = VillageText.Total()
	if count >= total then
		hudCall("Info", Strings.Fill(V.Reborn, { total = total }), "VillageReborn", Notices.Priority.Story)
		return
	end
	local index = if plateId then VillageRules.IndexOf(plateId) else nil
	local spec = if index then VillageRules.Plate(index) else nil
	if spec == nil then
		hudCall(
			"Info",
			Strings.Fill(V.Journal, { count = count, total = total }),
			"VillagePlate",
			Notices.Priority.Star
		)
		return
	end
	-- Poste de secours : son effet réel se lit AVANT l'achat (après, la patience du guichet l'inclut déjà).
	local effect = if spec.patienceSeconds then "" else VillageText.Effect(spec)
	local values = { name = VillageText.Name(spec, true), count = count, total = total, effect = effect }
	hudCall(
		"Info",
		Strings.Fill(if effect ~= "" then V.BuiltEffect else V.Built, values),
		"VillagePlate",
		Notices.Priority.Star
	)
end

-- Lotissement acheté (ProgressEvent « VillageLot » { count, plate = "Lot<n>" }) : message d'une ligne.
local function onLot(count: number, plate: string?)
	local total = VillageText.LotsTotal()
	if count >= total then
		hudCall("Info", Strings.Fill(V.LotsDone, { total = total }), "VillageLot", Notices.Priority.Star)
		return
	end
	local digits = if plate then string.match(plate, "(%d)$") else nil
	local n = if digits then tonumber(digits) else nil
	local spec = if n then VillageRules.Lot(n) else nil
	if n == nil or spec == nil then
		hudCall("Info", Strings.Fill(V.LotsCount, { n = count, total = total }), "VillageLot", Notices.Priority.Star)
		return
	end
	hudCall(
		"Info",
		Strings.Fill(
			V.LotBuilt,
			{ name = VillageText.LotName(n, true), count = count, total = total, effect = VillageText.LotEffect(spec) }
		),
		"VillageLot",
		Notices.Priority.Star
	)
end

-- DEC-087 : plaque de niveau achetée (ProgressEvent « VillageLevel » { plate, count, level }) : message d'une ligne
-- titré « Niveaux 3 / 12 » (niveau fini : part × prix et beauté ; 1re étape d'un niveau en 2 étapes : moitié du gain).
local function onLevel(event: any)
	local title, text = VillageLevelText.Built(
		if typeof(event.plate) == "string" then event.plate else nil,
		if typeof(event.count) == "number" then event.count else nil,
		if typeof(event.level) == "number" then event.level else nil
	)
	Feedback.Play("Star", { gui = hudCall("TileGui", "Station") })
	Notices.Toast(text, {
		key = "VillageLevel",
		priority = Notices.Priority.Star,
		kind = "Success",
		title = title,
		icon = VillageLevelText.Icon(VillageLevelText.PlateIndex(event.plate)),
	})
end

function VillageUi.OnProgress(event: any)
	if typeof(event) ~= "table" then
		return
	end
	if event.kind == "VillageLevel" then
		onLevel(event)
	elseif event.kind == "VillageLot" and typeof(event.count) == "number" then
		onLot(event.count, if typeof(event.plate) == "string" then event.plate else nil)
	elseif event.kind == "VillageOpened" then
		onOpened()
	elseif event.kind == "VillagePlate" and typeof(event.count) == "number" then
		onPlate(event.count, if typeof(event.plate) == "string" then event.plate else nil)
	end
end

-- Vrai une seule fois après l'ouverture : « Ma station » s'ouvre alors sur l'onglet Village.
function VillageUi.TakeStationDot(): boolean
	if not stationDot then
		return false
	end
	stationDot = false
	hudCall("SetDot", "Station", 0)
	return true
end

function VillageUi.Init(dependencies: Deps)
	if deps then
		return
	end
	deps = dependencies
end

return VillageUi
