--!strict
-- BuildController : mode construction côté client (bâtiments : fantôme, rotation ; piste : tracé point par point ; téléski : 2 gares ; caméra de construction, démolition maintenue) ; n'envoie que des intentions. Propriétaire : lead-luau-developer.
--
-- Principes (D6, GDD §5 et §7 ; docs/TechnicalArchitecture.md §4, §7, §8 quater) :
-- - Le client n'envoie que des INTENTIONS : BuildPlace(kind, x, z, cran), BuildRemove(id), SlopePlace(points
--   locaux à plat), SlopeRemove(id), LiftPlace(bx, bz, tx, tz), LiftRemove(id). Le serveur décide et répond par
--   ActionResult. La validité affichée (vert / couleur de piste / rouge) est INDICATIVE : mêmes règles pures
--   (ConstructionRules, SlopeRules, LiftRules) appliquées aux données répliquées (zones, objets, solde,
--   ouverture, personnage) et au même terrain (rayon vertical local).
-- - Entrées par l'Input Action System seulement (InputController). Catalogue : Piste, Téléski, puis bâtiments
--   (SelectPrev / SelectNext). Sens des boutons selon l'entrée choisie (manette PS5 d'abord) :
--     bâtiment : Croix poser, L1 / R1 pivoter ;
--     piste    : Croix poser un point (du haut vers le bas), L1 retirer le dernier point, R1 valider le tracé ;
--     téléski  : Croix gare du bas puis gare du haut (pose), L1 reprendre la gare du bas ;
--     partout  : Carré maintenu démolir l'objet visé (bâtiment, piste, téléski), Rond quitter ;
--                croix haut (U au clavier) améliorer l'objet visé (location, café, téléski ; jalon 5 :
--                intention BuildUpgrade(id), prix et niveau décidés par le serveur).
-- - Jalon 5 : décoration offerte en attente (attribut GiftsPending > 0) -> aperçu gratuit (fonds non vérifiés).
-- - Visée : manette et tactile -> centre de l'écran ; clavier-souris -> position de la souris (lue, non liée).
-- - Caméra de construction (manette, clavier-souris) : vue plongeante à 55°, déplacement CameraPan, zoom
--   CameraZoom, bornée au gabarit de la vallée ; personnage immobilisé. Tactile (minimal) : caméra normale.
-- - Guide de prise en main (§8 sexies, « en quelques pressions, sans jamais bloquer ») :
--     piste, mode simple (par défaut) : Croix pose le départ, Croix pose l'arrivée -> le client calcule 1 à 3
--       points intermédiaires (SlopeRules.AutoRoute : couloir, descente, 150-400 m, liaison au téléski) et corrige
--       au lieu de refuser ; Croix (3e) ou R1 valide. R1 sans point = piste conseillée (tracé de référence) ;
--       R1 avec le départ seul = arrivée automatique et envoi. Point visé hors du couloir : ramené dans le couloir.
--     téléski, mode simple : si la piste existe, téléski conseillé (LiftRules.Suggest) ; Croix ou R1 l'envoie.
--     croix bas / M : mode avancé (ancien comportement : points un par un, gares une par une).
--     tracé conseillé (pointillés et fanions « Départ » / « Arrivée », client seulement) tant qu'il n'y a pas de
--       piste ; la visée s'aimante aux fanions (GUIDE_SNAP).
--     vue d'ensemble de la vallée quand on choisit Piste ou Téléski ; entrée en construction : Piste si aucune
--       piste, sinon Téléski si aucun téléski ; après une piste acceptée, passage automatique au Téléski.
--   Aucune nouvelle Remote : SlopePlace et LiftPlace, revalidées entièrement par le serveur.
--
-- API (pour HudController) :
--   BuildController.Entries : { string }                   -- "Slope", "Lift", puis Config/Buildings.Order
--   BuildController.StateChanged : Signal<()>             -- relire GetStatus()
--   BuildController.Message : Signal<(string, Tone)>       -- texte à afficher (succès, refus, info)
--   BuildController.GetStatus(): Status
--   BuildController.SelectKind(kind)                       -- clic sur le catalogue du HUD
--   BuildController.DisplayName(kind): string
--   BuildController.ErrorText(code, cost, kind?): string
--   BuildController.SetPointerBlocker(predicate)           -- le HUD dit si la souris est sur l'interface
--   BuildController.Trigger(actionName)                    -- repli tactile
--   BuildController.SetMenuOpen(open)                      -- menu (Paramètres) ouvert : construction, caméra et
--                                                          -- personnage figés (MenuController)
--   BuildController.IsMenuOpen(): boolean
--   BuildController.SetPaused(reason, paused)              -- même gel pour d'autres raisons (phase 3 : "Cinematic",
--                                                          -- CinematicController) ; gel tant qu'une raison reste
--   BuildController.IsPaused(): boolean                    -- au moins une raison (menu compris)
-- Phase 3, tranche B (GDD v1.3 §10.4 ; docs/TechnicalArchitecture.md §8 duodecies) :
--   BuildController.AllEntries : { string }                -- Entries + Buildings.ServiceOrder + Buildings.KitOrder
--                                                          -- (catalogue défilant de l'ui-ux ; SelectKind les accepte)
--   BuildController.RequestPaint(id, c1, c2, c3)           -- intention BuildPaint (bâtiment ou téléski ; 0 = origine)
--   BuildController.SetBlocked(reason, blocked)            -- construction interdite (phase 3 : "Groomer", conduite de
--                                                          -- la dameuse) : quitte le mode, ToggleBuild ignoré
--   Status : degrees (0..359), fineRot, beautyApplies / beautyPlace / beautyGain (aperçu « +N Beauté (lieu) » ou
--            « Hors des lieux : 0 », BeautyRules.PlacementPreview, indicatif), blocked.
--   Vestiges d'Émile (GDD v1.4 §11.1) : Status.heritageClears = vestiges que la pose visée dégagerait à la même
--   pression (HeritageRules.ClearedByPlacement sur l'attribut Player "Heritage", indicatif ; HeritageService décide),
--   pour l'avertissement de l'ui-ux (« La clôture d'Émile sera dégagée »).
--   Rotation : appui bref L1 / R1 = cran de 15° ; maintien > 0,4 s = rotation continue de 90°/s au degré
--   (CustomizeRules.TapRotate / HoldRotate) ; BuildPlace(kind, x, z, cran, degrés ajoutés 0..14).
--
-- Critère 19c (risques QA R1 à R3, 2026-12-06) : l'aperçu applique aussi la zone d'apparition (attribut de vallée
-- SpawnLocal), les avatars présents et la pente sous l'emprise (mêmes règles que le serveur) ; la visée de
-- construction démarre DEVANT l'avatar, hors de l'emprise du plus grand bâtiment (R2).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local BeautyRules = require(Utilities:WaitForChild("BeautyRules"))
local HeritageRules = require(Utilities:WaitForChild("HeritageRules"))
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local BuildingModels = require(Utilities:WaitForChild("BuildingModels"))
local Buildings = require(Config:WaitForChild("Buildings"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local ConstructionRules = require(Utilities:WaitForChild("ConstructionRules"))
local CustomizeRules = require(Utilities:WaitForChild("CustomizeRules"))
local Economy = require(Config:WaitForChild("Economy"))
local EconomyRules = require(Utilities:WaitForChild("EconomyRules"))
local Format = require(Utilities:WaitForChild("Format"))
local InputActions = require(Config:WaitForChild("InputActions"))
local LiftRules = require(Utilities:WaitForChild("LiftRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SlopeRules = require(Utilities:WaitForChild("SlopeRules"))
local StationRules = require(Utilities:WaitForChild("StationRules"))
local TrackModels = require(Utilities:WaitForChild("TrackModels"))
local World = require(Config:WaitForChild("World"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))
local Strings = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Strings"))
local InputController = require(script.Parent:WaitForChild("InputController"))

type Zone = BuildGeometry.Zone
type Placed = ConstructionRules.Placed

export type Mode = "Explore" | "Build"
export type Tone = "success" | "error" | "info"
export type Category = "Building" | "Slope" | "Lift"
-- Aperçu de la piste ou du téléski en cours (indicatif).
export type TrackStatus = {
	category: "Slope" | "Lift",
	placedPoints: number, -- points posés (piste) ou gares posées (téléski : 0 ou 1)
	lengthMeters: number?, -- longueur de l'aperçu (points posés + point visé)
	cost: number?, -- prix de l'aperçu (centimes)
	difficulty: string?, -- couleur de l'aperçu (piste)
	ready: boolean, -- piste : le tracé posé peut être validé (R1) ; téléski : la 2e gare peut être posée
	readyReason: string?, -- refus du tracé posé (piste)
}
export type Status = {
	ready: boolean, -- profil chargé et vallée connue
	mode: Mode,
	kind: string, -- entrée sélectionnée ("Slope", "Lift" ou BuildingKind)
	category: Category,
	rot: number, -- cran 0..23 (bâtiments)
	fineRot: number, -- tranche B : degrés ajoutés au cran 0..14
	degrees: number, -- tranche B : orientation affichée 0..359 (rot x 15 + fineRot)
	beautyApplies: boolean, -- tranche B : l'entrée est une décoration notée (aperçu de beauté pertinent)
	beautyPlace: string?, -- tranche B : lieu gagné ("Base" | "Rental" | "Cafe"), nil = hors des lieux
	beautyGain: number, -- tranche B : gain de beauté du lieu (0 hors des lieux), indicatif
	heritageClears: { string }, -- vestiges d'Émile dégagés par la pose visée (ordre de Config/Heritage), indicatif
	blocked: boolean, -- tranche B : construction interdite (conduite de la dameuse)
	hasTarget: boolean, -- le pointeur vise le sol de la vallée
	valid: boolean, -- validité locale indicative de l'action Confirm
	reason: string?, -- ActionError (ou code local) si invalide
	cost: number?, -- prix indicatif de l'action en cours (centimes)
	track: TrackStatus?,
	slopeCount: number, -- pistes déjà posées (répliqué)
	liftCount: number, -- téléskis déjà posés (répliqué)
	hoverId: number?, -- objet visé (démolition)
	hoverKind: string?, -- BuildingKind, "Slope" ou "Lift"
	hoverRefund: number?, -- remboursement attendu (centimes), indicatif
	hoverLevel: number?, -- niveau de l'objet visé (jalon 5)
	hoverUpgradeCost: number?, -- prix de l'amélioration de l'objet visé, nil si impossible (indicatif)
	gift: boolean, -- la pose de la décoration sélectionnée serait offerte
	removeProgress: number, -- 0..1 pendant le maintien de Remove
	pending: boolean, -- une intention attend sa réponse
	-- Guide de prise en main (§8 sexies).
	advanced: boolean, -- mode avancé (piste point par point, téléski gare par gare)
	routeReady: boolean, -- piste, mode simple : tracé calculé, prêt à valider
	liftSuggested: boolean, -- téléski conseillé proposé (Croix / R1 l'envoie)
	adjusted: boolean, -- le point visé a été ramené dans le couloir de piste
}

type ValleyView = {
	index: number,
	model: Model,
	originCFrame: CFrame,
	zones: { [string]: { Zone } }, -- par ZoneKind
	zoneParts: { [string]: { BasePart } },
	station: Folder,
	boundsMin: Vector3,
	boundsMax: Vector3,
}

type PlacedSlope = { id: number, points: { Vector2 } } -- départ et arrivée seulement (attributs)

local RENDER_STEP_NAME = "MET_Build"
-- Caméra de construction BORNÉE PAR LE RENDU (constat du 2026-12-06, client Studio en qualité Automatique) : le
-- moteur n'affiche le terrain qu'à une distance limitée de la caméra, qui dépend de la qualité graphique (un mobile
-- sera au moins aussi limité) ; à 450 studs de hauteur, plus aucun terrain, à 250-350 il s'arrête net. Constante
-- unique : BUILD_CAMERA_MAX_HEIGHT (studs au-dessus du sol visé, avec marge). La vue ne cadre donc plus toute la
-- vallée : on se déplace (pan) le long des couloirs. Valeurs en studs, indépendantes de World.StudsPerMeter.
local BUILD_CAMERA_MAX_HEIGHT = 260
local PITCH_NEAR = math.rad(55) -- regard vers le bas au zoom de départ
local PITCH_FAR = math.rad(62) -- au zoom maximal : moins de ciel et de terrain lointain en haut de l'écran
local MAP = World.StudsPerMeter
local ZOOM_MIN, ZOOM_START = 30, 110
local ZOOM_MAX = BUILD_CAMERA_MAX_HEIGHT / math.sin(PITCH_FAR) -- ≈ 294 studs
local PAN_SPEED = 1.2 -- fraction de la distance de caméra par seconde
local PAN_DISTANCE_CAP = 200 -- distance prise en compte pour la vitesse (vue d'ensemble : visée manette précise)
local CAMERA_BLEND = 5 -- vitesse du glissement vers la vue d'ensemble (1/s)
-- Vue d'ensemble (§8 sexies, revue en phase 3) : zoom maximal, foyer OVERVIEW_FOCUS_AHEAD studs au-dessus du bas
-- des couloirs. À 62° et 260 studs de hauteur, champ vertical 70° : sol visible d'environ 170 studs avant le foyer
-- (haut du front de neige) à environ 370 studs après (bas de la piste et du téléski) ; le haut se rejoint en pan.
local OVERVIEW_FOCUS_AHEAD = 120
local ZOOM_SPEED = 160 -- studs par seconde
-- Streaming (phase 3) : la vallée mesure ~1 400 studs de long à l'échelle 2,5 ; en construction, on demande au
-- moteur de charger le terrain autour du centre des couloirs (le personnage reste au front de neige). Sans effet si
-- StreamingEnabled est coupé. Au plus une demande tous les STREAM_REQUEST_INTERVAL secondes.
local STREAM_REQUEST_INTERVAL = 5
local STREAM_REQUEST_TIMEOUT = 3
local PENDING_TIMEOUT = 3
local GHOST_VALID = Color3.fromRGB(70, 210, 110)
local GHOST_INVALID = Color3.fromRGB(230, 70, 70)
local ZONE_COLORS: { [string]: Color3 } = {
	Building = Color3.fromRGB(120, 220, 150),
	Slope = Color3.fromRGB(120, 180, 255),
	Lift = Color3.fromRGB(255, 190, 110),
}
local ZONE_TILE = 24 * MAP -- studs : tuiles d'aperçu de zone posées sur le relief (nombre de tuiles constant)
local PREVIEW_LINE_WIDTH = 2
local CABLE_PREVIEW_HEIGHT = 8
local GHOST_AUTO = Color3.fromRGB(255, 182, 92) -- aperçu que le tracé automatique corrigera

-- Tracé conseillé de la première piste (repère local, client seulement) : piste de référence vérifiée en jeu
-- (§8 quater, ≈ 316 m, bleue), tirée du gabarit (Config/ValleyTemplate via World.GuideSlope). Les 6 vallées ont
-- le même relief (DEC-011). Affiché seulement s'il est dans le couloir de la vallée ; jamais envoyé tel quel sans
-- Evaluate (le serveur revalide).
local GUIDE_SLOPE: { Vector2 } = World.GuideSlope
local GUIDE_SNAP = 10 * MAP -- studs : la visée s'aimante à un fanion du tracé conseillé
local GUIDE_DASH_STEP, GUIDE_DASH_LENGTH, GUIDE_DASH_WIDTH = 12 * MAP, 6 * MAP, 2.5
local GUIDE_POLE_HEIGHT = 14
local GUIDE_COLOR = Color3.fromRGB(245, 247, 251)
local GUIDE_FLAG_COLOR = Color3.fromRGB(255, 182, 92)
local SUGGESTION_RETRY = 2 -- s : nouvel essai de téléski conseillé (terrain pas encore chargé)

local ATTR = ClientContract.PlayerAttributes
local VATTR = ClientContract.ValleyAttributes
local BATTR = ClientContract.BuildingAttributes
local SATTR = ClientContract.SlopeAttributes
local LATTR = ClientContract.LiftAttributes
local ZATTR = ClientContract.ZoneAttributes

local ENTRIES: { string } = { "Slope", "Lift" }
for _, buildingKind in Buildings.Order do
	table.insert(ENTRIES, buildingKind)
end
table.freeze(ENTRIES)
-- Tranche B : toutes les entrées (le HUD actuel n'affiche que ENTRIES ; L2 / R2 parcourent ENTRIES puis le garage).
local ALL_ENTRIES: { string } = table.clone(ENTRIES)
for _, buildingKind in Buildings.ServiceOrder do
	table.insert(ALL_ENTRIES, buildingKind)
end
local CYCLE_COUNT = #ALL_ENTRIES
for _, buildingKind in Buildings.KitOrder do
	table.insert(ALL_ENTRIES, buildingKind)
end
table.freeze(ALL_ENTRIES)

local BuildController = {}

BuildController.Entries = ENTRIES
BuildController.AllEntries = ALL_ENTRIES
BuildController.StateChanged = Signal.new() :: Signal.Signal<()>
BuildController.Message = Signal.new() :: Signal.Signal<string, Tone>

local player = Players.LocalPlayer
local valley: ValleyView? = nil
local mode: Mode = "Explore"
local kindIndex = 1
local rot = 0
local fineRot = 0 -- tranche B : degrés ajoutés au cran
-- Maintien de L1 / R1 (rotation continue) : sens, orientation de départ (degrés), heure de l'appui.
local rotateHold: { direction: number, base: number, startedAt: number }? = nil
local blockReasons: { [string]: true } = {}
local liftBase: BeautyRules.BaseInput? = nil -- pied des pistes (gare aval du premier téléski), aperçu de beauté
local beautyApplies: boolean, beautyPlace: string?, beautyGain: number = false, nil, 0
local heritageClears: { string } = {}
local target: { p: Vector2, groundY: number }? = nil
local valid = false
local reason: string? = nil
local actionCost: number? = nil
local trackStatus: TrackStatus? = nil
local hoverModel: Model? = nil
local hoverHighlight: Highlight? = nil
local removeStartedAt: number? = nil
local removeTargetId: number? = nil
local removeProgress = 0
local pendingUntil = 0
local ghost: Model? = nil
local ghostKind: string? = nil
local ghostHighlight: Highlight? = nil
local zoneOverlays: { BasePart } = {}
local zoneOverlayCategory: Category? = nil
local placedCache: { Placed } = {}
local placedSlopes: { PlacedSlope } = {}
local placedLifts: { StationRules.LiftEnds } = {}
local tracePoints: { Vector2 } = {} -- piste : points posés (du haut vers le bas)
local liftBottom: Vector2? = nil -- téléski : gare du bas posée
local evaluationKey = ""
local previewFolder: Folder? = nil
local previewSegments: { Part } = {}
local previewMarkers: { Part } = {}
local focus: Vector3? = nil
local distance = ZOOM_START
local savedHumanoid: { walkSpeed: number, jumpPower: number, jumpHeight: number }? = nil
local usingBuildCamera = false
local lastSignature = ""
local pointerBlocker: ((Vector2) -> boolean)? = nil
local tapRemoveArmed: { id: number, at: number }? = nil
local TAP_REMOVE_WINDOW = 3
local handlers: { [string]: () -> () } = {}
-- Guide de prise en main.
local advanced = false
local routeReady = false
local adjusted = false
local suggestedMode = false
local cameraGoal: { focus: Vector3, distance: number }? = nil
local guideParts: { Instance } = {}
local guideState: "none" | "shown" | "failed" = "none"
local liftSuggestion: { bottom: Vector2, top: Vector2 }? = nil
local liftSuggestionKey = ""
local liftSuggestionRetryAt = 0
-- Menu (écran Paramètres) ouvert ou cinématique en cours : rien ne bouge (SetMenuOpen, SetPaused). `menuOpen` = au
-- moins une raison de gel active (nom historique, gardé pour ne pas toucher aux nombreuses gardes).
local menuOpen = false
local pauseReasons: { [string]: true } = {}
local menuCamera: { cameraType: Enum.CameraType }? = nil
-- R2 : la visée de construction démarre à cette distance devant l'avatar (ConstructionRules.AimStartDistance :
-- le plus grand bâtiment, à n'importe quel cran, plus la marge d'avatar, reste hors de lui).
local AIM_START_AHEAD = ConstructionRules.AimStartDistance()

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
local stationParams = RaycastParams.new()
stationParams.FilterType = Enum.RaycastFilterType.Include

local function kind(): string
	return ALL_ENTRIES[kindIndex]
end

local function categoryOf(entry: string): Category
	if entry == "Slope" then
		return "Slope"
	elseif entry == "Lift" then
		return "Lift"
	end
	return "Building"
end

local function category(): Category
	return categoryOf(kind())
end

local function message(text: string, tone: Tone)
	BuildController.Message:Fire(text, tone)
end

-- Critère 19c : textes de repli des refus SpawnArea, OnAvatar, TooSteep tant que UI/Strings (ui-ux) ne les a pas.
local FALLBACK_ERRORS: { [string]: string } = table.freeze({
	SpawnArea = "Trop près du point d'arrivée des joueurs : décale un peu.",
	OnAvatar = "Quelqu'un se tient ici : décale la construction.",
	TooSteep = "Sol trop en pente ici : choisis un endroit plus plat.",
	-- Tranche B (textes définitifs : Strings de l'ui-ux).
	StarLocked = "Se débloque à 2 étoiles.",
	NoGroomer = "Construis d'abord le garage de la dameuse.",
	NoSlope = "Trace d'abord une piste.",
})

local function stars(): number
	local value = player:GetAttribute(ATTR.Stars)
	return if typeof(value) == "number" then value else 0
end

local function errorText(code: string?, cost: number?, forKind: string?): string
	if code == "Funds" and cost then
		return Strings.FundsNeeded(Format.Money(cost))
	end
	local key = code or "Invalid"
	-- Tranche B : "Locked" d'un genre débloqué par les étoiles, station ouverte -> palier d'étoiles manquant.
	if
		key == "Locked"
		and forKind
		and player:GetAttribute(ATTR.StationOpen) == true
		and ConstructionRules.IsStarLocked(forKind, stars())
	then
		local spec = Buildings.Specs[forKind]
		local needed = if spec then spec.unlockStars else nil
		return (Strings.Errors :: any).StarLocked
			or if needed == 2 then FALLBACK_ERRORS.StarLocked else `Se débloque à {needed} étoiles.`
	end
	if forKind == "Slope" and (Strings.SlopeErrors :: any)[key] then
		return (Strings.SlopeErrors :: any)[key]
	end
	if forKind == "Lift" and (Strings.LiftErrors :: any)[key] then
		return (Strings.LiftErrors :: any)[key]
	end
	return (Strings.Errors :: any)[key] or FALLBACK_ERRORS[key] or Strings.Errors.Invalid
end

local function cents(): number?
	local value = player:GetAttribute(ATTR.Cents)
	return if typeof(value) == "number" then value else nil
end

function BuildController.DisplayName(entry: string?): string
	if entry == "Slope" then
		return Strings.Track.SlopeName
	elseif entry == "Lift" then
		return Strings.Track.LiftName
	end
	local spec = ConstructionRules.GetSpec(entry)
	return if spec then spec.displayName else "?"
end

-- ===== Objet visé (démolition) =====

-- Genre, identifiant, remboursement indicatif et niveau d'un objet posé (bâtiment, piste, téléski).
local function describePlaced(model: Model): (string?, number?, number?, number?)
	local paid = tonumber(model:GetAttribute(BATTR.Paid)) or 0
	local buildingId = model:GetAttribute(BATTR.BuildingId)
	if typeof(buildingId) == "number" then
		local buildingKind = model:GetAttribute(BATTR.Kind)
		local level = tonumber(model:GetAttribute(BATTR.Level)) or 1
		local refund = ConstructionRules.RefundFor({
			kind = if typeof(buildingKind) == "string" then buildingKind else "",
			level = level,
			paid = paid,
			gifted = model:GetAttribute(BATTR.Gifted) == true,
		})
		return if typeof(buildingKind) == "string" then buildingKind else nil, buildingId, refund, level
	end
	local slopeId = model:GetAttribute(SATTR.SlopeId)
	if typeof(slopeId) == "number" then
		return "Slope", slopeId, EconomyRules.RefundFor("Slope", 1, paid, false), 1
	end
	local liftId = model:GetAttribute(LATTR.LiftId)
	if typeof(liftId) == "number" then
		local level = tonumber(model:GetAttribute(LATTR.Level)) or 1
		return "Lift", liftId, EconomyRules.RefundFor("TBar", level, paid, false), level
	end
	return nil, nil, nil, nil
end

-- Prix indicatif de l'amélioration d'un objet posé (nil : piste, décoration, objet offert, niveau maximal).
local function upgradeCostOf(model: Model, placedKind: string?, level: number?): number?
	if placedKind == nil or level == nil or model:GetAttribute(BATTR.Gifted) == true then
		return nil
	end
	return EconomyRules.UpgradeCost(if placedKind == "Lift" then "TBar" else placedKind, level)
end

local function giftsPending(): number
	local value = player:GetAttribute(ATTR.GiftsPending)
	return if typeof(value) == "number" then value else 0
end

-- La pose de cette entrée serait-elle offerte (décoration et cadeau en attente) ?
local function isGift(entry: string): boolean
	local spec = Buildings.Specs[entry]
	return spec ~= nil and spec.category == "Decor" and giftsPending() > 0
end

-- ===== Statut publié au HUD =====

function BuildController.GetStatus(): Status
	local hoverKind: string?, hoverId: number?, hoverRefund: number?, hoverLevel: number? = nil, nil, nil, nil
	local hoverUpgradeCost: number? = nil
	local hovered = hoverModel
	if hovered then
		hoverKind, hoverId, hoverRefund, hoverLevel = describePlaced(hovered)
		hoverUpgradeCost = upgradeCostOf(hovered, hoverKind, hoverLevel)
	end
	return {
		ready = valley ~= nil,
		mode = mode,
		kind = kind(),
		category = category(),
		rot = rot,
		fineRot = fineRot,
		degrees = CustomizeRules.Degrees(rot, fineRot),
		beautyApplies = beautyApplies,
		beautyPlace = beautyPlace,
		beautyGain = beautyGain,
		heritageClears = if target ~= nil
				and kind() ~= "Slope"
				and kind() ~= "Lift"
			then table.clone(heritageClears)
			else {},
		blocked = next(blockReasons) ~= nil,
		hasTarget = target ~= nil or suggestedMode,
		valid = valid,
		reason = reason,
		cost = actionCost,
		track = trackStatus,
		slopeCount = #placedSlopes,
		liftCount = #placedLifts,
		hoverId = hoverId,
		hoverKind = hoverKind,
		hoverRefund = hoverRefund,
		hoverLevel = hoverLevel,
		hoverUpgradeCost = hoverUpgradeCost,
		gift = isGift(kind()),
		removeProgress = removeProgress,
		pending = os.clock() < pendingUntil,
		advanced = advanced,
		routeReady = routeReady,
		liftSuggested = suggestedMode,
		adjusted = adjusted,
	}
end

local function publishIfChanged()
	local status = BuildController.GetStatus()
	local track = status.track
	local signature = table.concat({
		tostring(status.ready),
		status.mode,
		status.kind,
		tostring(status.degrees),
		tostring(status.beautyApplies),
		tostring(status.beautyPlace),
		tostring(status.beautyGain),
		table.concat(status.heritageClears, "+"),
		tostring(status.blocked),
		tostring(status.hasTarget),
		tostring(status.valid),
		tostring(status.reason),
		tostring(status.cost),
		tostring(status.hoverId),
		tostring(status.hoverLevel),
		tostring(status.gift),
		string.format("%.2f", status.removeProgress),
		tostring(status.pending),
		tostring(status.slopeCount),
		tostring(status.liftCount),
		tostring(status.advanced),
		tostring(status.routeReady),
		tostring(status.liftSuggested),
		tostring(status.adjusted),
		tostring(status.track and status.track.readyReason),
		if track
			then `{track.placedPoints}:{math.floor((track.lengthMeters or 0) + 0.5)}:{track.cost}:{track.difficulty}:{track.ready}`
			else "-",
	}, "|")
	if signature ~= lastSignature then
		lastSignature = signature
		BuildController.StateChanged:Fire()
	end
end

-- ===== Vallée du joueur (données répliquées) =====

local function numberAttr(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

local function refreshPlacedCache()
	local list: { Placed } = {}
	local slopes: { PlacedSlope } = {}
	local lifts: { StationRules.LiftEnds } = {}
	local base: BeautyRules.BaseInput? = nil
	local baseId = math.huge
	local current = valley
	if current then
		for _, child in current.station:GetChildren() do
			local id = numberAttr(child, BATTR.BuildingId)
			local childKind = child:GetAttribute(BATTR.Kind)
			local x, z, r = numberAttr(child, BATTR.X), numberAttr(child, BATTR.Z), numberAttr(child, BATTR.Rot)
			if id and typeof(childKind) == "string" and x and z and r then
				local fine = numberAttr(child, BATTR.FineRot)
				table.insert(list, {
					id = id,
					kind = childKind,
					x = x,
					z = z,
					rot = r,
					fineRot = if CustomizeRules.IsFineRot(fine) then fine else nil,
					colors = CustomizeRules.ParseColors(child:GetAttribute(BATTR.Colors)),
				})
			end
			local slopeId = numberAttr(child, SATTR.SlopeId)
			local sx, sz = numberAttr(child, SATTR.StartX), numberAttr(child, SATTR.StartZ)
			local ex, ez = numberAttr(child, SATTR.EndX), numberAttr(child, SATTR.EndZ)
			if slopeId and sx and sz and ex and ez then
				table.insert(slopes, { id = slopeId, points = { Vector2.new(sx, sz), Vector2.new(ex, ez) } })
			end
			local liftId = numberAttr(child, LATTR.LiftId)
			local bx, bz = numberAttr(child, LATTR.BottomX), numberAttr(child, LATTR.BottomZ)
			local tx, tz = numberAttr(child, LATTR.TopX), numberAttr(child, LATTR.TopZ)
			if liftId and bx and bz and tx and tz then
				table.insert(lifts, { bottom = Vector2.new(bx, bz), top = Vector2.new(tx, tz) })
				-- Pied des pistes (beauté) : gare aval du premier téléski (plus petit identifiant).
				if liftId < baseId then
					baseId = liftId
					base = {
						position = BeautyRules.BaseAnchorPoint(Vector2.new(bx, bz), current.zones.Building),
						colors = CustomizeRules.ParseColors(child:GetAttribute(LATTR.Colors)),
					}
				end
			end
		end
	end
	placedCache, placedSlopes, placedLifts, liftBase = list, slopes, lifts, base
	evaluationKey = "" -- les règles dépendent des objets posés : réévaluer l'aperçu
end

local function loadValley(index: number): ValleyView?
	local map = Workspace:WaitForChild(World.MapName, 30)
	local container = if map then map:WaitForChild(World.ValleysFolderName, 10) else nil
	local model = if container then container:WaitForChild(World.ValleyPrefix .. index, 10) else nil
	if model == nil or not model:IsA("Model") then
		warn(`[Build] Vallée {index} introuvable côté client`)
		return nil
	end
	local station = model:WaitForChild(World.StationName, 10)
	local zonesContainer = model:WaitForChild(World.ZonesName, 10)
	local originAttr = model:GetAttribute(VATTR.OriginCFrame)
	local originPart = model:FindFirstChild(World.OriginName)
	local originCFrame = if typeof(originAttr) == "CFrame"
		then originAttr
		elseif originPart and originPart:IsA("BasePart") then originPart.CFrame
		else nil
	if station == nil or not station:IsA("Folder") or zonesContainer == nil or originCFrame == nil then
		warn(`[Build] Vallée {index} incomplète côté client (Station, Zones ou OriginCFrame)`)
		return nil
	end
	local zones: { [string]: { Zone } } = { Building = {}, Slope = {}, Lift = {} }
	local zoneParts: { [string]: { BasePart } } = { Building = {}, Slope = {}, Lift = {} }
	for _, descendant in zonesContainer:GetDescendants() do
		local zoneKind = if descendant:IsA("BasePart") then descendant:GetAttribute(ZATTR.ZoneKind) else nil
		if descendant:IsA("BasePart") and (zoneKind == "Building" or zoneKind == "Slope" or zoneKind == "Lift") then
			table.insert(zones[zoneKind], BuildGeometry.ZoneFromPart(originCFrame, descendant.CFrame, descendant.Size))
			table.insert(zoneParts[zoneKind], descendant)
		end
	end
	local boundsMin = model:GetAttribute(VATTR.BoundsMin)
	local boundsMax = model:GetAttribute(VATTR.BoundsMax)
	return {
		index = index,
		model = model,
		originCFrame = originCFrame,
		zones = zones,
		zoneParts = zoneParts,
		station = station,
		boundsMin = if typeof(boundsMin) == "Vector3" then boundsMin else Vector3.new(-200, 0, -120),
		boundsMax = if typeof(boundsMax) == "Vector3" then boundsMax else Vector3.new(200, 0, 440),
	}
end

-- ===== Rayons =====

local function pointerScreen(): Vector2
	local camera = Workspace.CurrentCamera
	if InputController.GetDevice() == "KeyboardMouse" then
		return UserInputService:GetMouseLocation()
	end
	return camera.ViewportSize / 2
end

local function castFromPointer(params: RaycastParams): RaycastResult?
	local camera = Workspace.CurrentCamera
	local screen = pointerScreen()
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	return Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
end

local function groundAt(current: ValleyView, p: Vector2): number?
	local flat = BuildGeometry.ToWorldFlat(current.originCFrame, p)
	local start = Vector3.new(flat.X, current.originCFrame.Y + World.RaycastHeight, flat.Z)
	local result = Workspace:Raycast(start, Vector3.new(0, -2 * World.RaycastHeight, 0), terrainParams)
	return if result then result.Position.Y else nil
end

local function characterLocal(current: ValleyView): Vector2?
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	return BuildGeometry.ToLocal(current.originCFrame, root.Position)
end

-- R2 : personnages de tous les joueurs (soi et visiteurs) dans le plan local, comme le serveur.
local function avatarsLocal(current: ValleyView): { Vector2 }
	local list: { Vector2 } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			table.insert(list, BuildGeometry.ToLocal(current.originCFrame, root.Position))
		end
	end
	return list
end

-- R1 : Spawn de la vallée (attribut publié par ValleyService), nil si absent.
local function spawnLocal(current: ValleyView): Vector2?
	local value = current.model:GetAttribute(VATTR.SpawnLocal)
	return if typeof(value) == "Vector2" then value else nil
end

local function worldAt(current: ValleyView, p: Vector2, height: number): Vector3
	local flat = BuildGeometry.ToWorldFlat(current.originCFrame, p)
	return Vector3.new(flat.X, height, flat.Z)
end

-- Point du monde pour la sensation de jeu (UI/Feedback) : la visée actuelle, 6 studs au-dessus du sol.
local function feedbackPoint(): Vector3?
	local current, aim = valley, target
	if current == nil or aim == nil then
		return nil
	end
	return worldAt(current, aim.p, aim.groundY + 6)
end

-- ===== Aperçu fantôme (bâtiments) =====

local function destroyGhost()
	if ghost then
		ghost:Destroy()
	end
	ghost, ghostKind, ghostHighlight = nil, nil, nil
end

local function ensureGhost(): Model?
	local wanted = kind()
	if ghost and ghostKind == wanted then
		return ghost
	end
	destroyGhost()
	local model = BuildingModels.Create(wanted)
	if model == nil then
		return nil
	end
	BuildingModels.MakeGhost(model)
	model.Name = "MET_BuildGhost"
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 0.55
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	ghost, ghostKind, ghostHighlight = model, wanted, highlight
	return model
end

-- ===== Aperçu de la piste et du téléski (Parts recyclées, locales au client) =====

local function ensurePreviewFolder(): Folder
	local folder = previewFolder
	if folder == nil or folder.Parent == nil then
		local newFolder = Instance.new("Folder")
		newFolder.Name = "MET_TrackPreview"
		newFolder.Parent = Workspace
		previewFolder = newFolder
		return newFolder
	end
	return folder
end

local function previewPart(pool: { Part }, index: number): Part
	local part = pool[index]
	if part == nil then
		local newPart = Instance.new("Part")
		newPart.Name = "Preview"
		newPart.Anchored = true
		newPart.CanCollide = false
		newPart.CanQuery = false
		newPart.CanTouch = false
		newPart.CastShadow = false
		newPart.Material = Enum.Material.Neon
		newPart.Transparency = 0.35
		pool[index] = newPart
		part = newPart
	end
	part.Parent = ensurePreviewFolder()
	return part
end

local function hidePool(pool: { Part }, fromIndex: number)
	for index = fromIndex, #pool do
		pool[index].Parent = nil
	end
end

local function clearPreview()
	hidePool(previewSegments, 1)
	hidePool(previewMarkers, 1)
end

-- Dessine une ligne brisée (monde) et des repères verticaux aux points donnés.
local function drawPreview(path: { Vector3 }, markers: { Vector3 }, color: Color3, width: number)
	local used = 0
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		local length = (b - a).Magnitude
		if length > 1e-3 then
			used += 1
			local part = previewPart(previewSegments, used)
			part.Color = color
			part.Size = Vector3.new(width, 0.4, length + 0.3)
			part.CFrame = CFrame.lookAt((a + b) / 2, b)
		end
	end
	hidePool(previewSegments, used + 1)
	for index, position in markers do
		local part = previewPart(previewMarkers, index)
		part.Color = color
		part.Size = Vector3.new(1, 6, 1)
		part.CFrame = CFrame.new(position + Vector3.new(0, 3, 0))
	end
	hidePool(previewMarkers, #markers + 1)
end

-- Points au sol (monde) d'une liste de points locaux ; hauteur de l'Origin si le terrain manque.
local function groundPoints(current: ValleyView, points: { Vector2 }, lift: number): { Vector3 }
	local list: { Vector3 } = {}
	for _, point in points do
		local height = groundAt(current, point) or current.originCFrame.Y
		table.insert(list, worldAt(current, point, height + lift))
	end
	return list
end

-- ===== Zones (tuiles posées sur le relief, seulement la zone de l'entrée choisie) =====

local function showZones(visible: boolean)
	for _, overlay in zoneOverlays do
		overlay:Destroy()
	end
	table.clear(zoneOverlays)
	zoneOverlayCategory = nil
	local current = valley
	if not visible or current == nil then
		return
	end
	local zoneKind: string = category()
	zoneOverlayCategory = category()
	local color = ZONE_COLORS[zoneKind]
	for _, zonePart in current.zoneParts[zoneKind] do
		local size = zonePart.Size
		local countX = math.max(1, math.ceil(size.X / ZONE_TILE))
		local countZ = math.max(1, math.ceil(size.Z / ZONE_TILE))
		local tileX, tileZ = size.X / countX, size.Z / countZ
		for i = 0, countX - 1 do
			for j = 0, countZ - 1 do
				local offsetX = -size.X / 2 + tileX * (i + 0.5)
				local offsetZ = -size.Z / 2 + tileZ * (j + 0.5)
				local back = zonePart.CFrame:PointToWorldSpace(Vector3.new(offsetX, 0, offsetZ - tileZ / 2))
				local front = zonePart.CFrame:PointToWorldSpace(Vector3.new(offsetX, 0, offsetZ + tileZ / 2))
				local backY = groundAt(current, BuildGeometry.ToLocal(current.originCFrame, back))
				local frontY = groundAt(current, BuildGeometry.ToLocal(current.originCFrame, front))
				if backY and frontY then
					local a = Vector3.new(back.X, backY + 0.3, back.Z)
					local b = Vector3.new(front.X, frontY + 0.3, front.Z)
					local overlay = Instance.new("Part")
					overlay.Name = "MET_ZoneOverlay"
					overlay.Anchored = true
					overlay.CanCollide = false
					overlay.CanQuery = false
					overlay.CanTouch = false
					overlay.CastShadow = false
					overlay.Material = Enum.Material.SmoothPlastic
					overlay.Color = color
					overlay.Transparency = 0.78
					overlay.Size = Vector3.new(math.max(1, tileX - 1), 0.2, math.max(1, (b - a).Magnitude - 1))
					overlay.CFrame = CFrame.lookAt((a + b) / 2, b)
					overlay.Parent = Workspace
					table.insert(zoneOverlays, overlay)
				end
			end
		end
	end
end

-- ===== Tracé conseillé de la première piste (pointillés et fanions, client seulement) =====

local function clearGuideTrail()
	for _, instance in guideParts do
		instance:Destroy()
	end
	table.clear(guideParts)
	guideState = "none"
end

local function guidePart(size: Vector3, cframe: CFrame, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = "MET_GuideTrail"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Transparency = transparency
	part.Size = size
	part.CFrame = cframe
	part.Parent = ensurePreviewFolder()
	table.insert(guideParts, part)
	return part
end

-- Étiquette lisible de loin (taille fixe à l'écran) au-dessus d'un fanion.
local function guideLabel(pole: BasePart, text: string)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Label"
	billboard.Size = UDim2.fromOffset(160, 42)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, GUIDE_POLE_HEIGHT / 2 + 5, 0)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 2000
	billboard.Adornee = pole
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromHex("1B2A4E")
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.fromHex("F4F7FB")
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = text
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.25, 0)
	round.Parent = label
	label.Parent = billboard
	billboard.Parent = pole
end

local function drawGuideTrail(current: ValleyView)
	clearGuideTrail()
	local checkSamples = BuildGeometry.SamplePath(GUIDE_SLOPE, World.TrackSampleStep)
	if not BuildGeometry.AllInZones(current.zones.Slope, checkSamples) then
		guideState = "failed" -- carte différente du gabarit : pas de tracé conseillé affiché
		return
	end
	local samples = BuildGeometry.SamplePath(GUIDE_SLOPE, GUIDE_DASH_STEP)
	for index = 1, #samples - 1 do
		local a, b = samples[index], samples[index + 1]
		local along = b - a
		if along.Magnitude > 1 then
			local tip = a + along.Unit * math.min(GUIDE_DASH_LENGTH, along.Magnitude)
			local ya, yb = groundAt(current, a), groundAt(current, tip)
			if ya and yb then
				local wa, wb = worldAt(current, a, ya + 0.5), worldAt(current, tip, yb + 0.5)
				guidePart(
					Vector3.new(GUIDE_DASH_WIDTH, 0.3, (wb - wa).Magnitude),
					CFrame.lookAt((wa + wb) / 2, wb),
					GUIDE_COLOR,
					0.2
				)
			end
		end
	end
	for index, point in GUIDE_SLOPE do
		local y = groundAt(current, point)
		if y then
			local base = worldAt(current, point, y)
			local pole = guidePart(
				Vector3.new(0.6, GUIDE_POLE_HEIGHT, 0.6),
				CFrame.new(base + Vector3.new(0, GUIDE_POLE_HEIGHT / 2, 0)),
				GUIDE_COLOR,
				0.1
			)
			guidePart(
				Vector3.new(0.3, 3, 5),
				CFrame.new(base + Vector3.new(0, GUIDE_POLE_HEIGHT - 1.5, 2.5)),
				GUIDE_FLAG_COLOR,
				0.1
			)
			if index == 1 then
				guideLabel(pole, Strings.Guide.FlagStart)
			elseif index == #GUIDE_SLOPE then
				guideLabel(pole, Strings.Guide.FlagFinish)
			end
		end
	end
	guideState = "shown"
end

-- Affiché en mode Piste tant que le joueur n'a pas de piste.
local function updateGuideTrail(current: ValleyView)
	local wanted = mode == "Build" and category() == "Slope" and #placedSlopes == 0
	if wanted and guideState == "none" then
		drawGuideTrail(current)
	elseif not wanted and guideState ~= "none" then
		clearGuideTrail()
	end
end

-- ===== Objet visé =====

local function setHover(model: Model?)
	if hoverModel == model then
		return
	end
	if hoverHighlight then
		hoverHighlight:Destroy()
		hoverHighlight = nil
	end
	hoverModel = model
	removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
	if model then
		local highlight = Instance.new("Highlight")
		highlight.FillColor = GHOST_INVALID
		highlight.FillTransparency = 0.75
		highlight.OutlineColor = GHOST_INVALID
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
		hoverHighlight = highlight
	end
end

-- ===== Caméra de construction et personnage =====

local function humanoid(): Humanoid?
	local character = player.Character
	local found = if character then character:FindFirstChildOfClass("Humanoid") else nil
	return found
end

-- Une sélection d'interface restée active (GuiService.SelectedObject, laissée par un menu) capte Entrée / Croix
-- avant le jeu : le premier appui serait perdu. Le HUD n'a aucun élément sélectionnable : on l'efface.
local function clearStaleSelection()
	if GuiService.SelectedObject ~= nil then
		GuiService.SelectedObject = nil
	end
end

local function freezeCharacter(freeze: boolean)
	local h = humanoid()
	if freeze then
		if h and savedHumanoid == nil then
			savedHumanoid = { walkSpeed = h.WalkSpeed, jumpPower = h.JumpPower, jumpHeight = h.JumpHeight }
			h.WalkSpeed = 0
			h.JumpPower = 0
			h.JumpHeight = 0
		end
	else
		local saved = savedHumanoid
		if h and saved then
			h.WalkSpeed = saved.walkSpeed
			h.JumpPower = saved.jumpPower
			h.JumpHeight = saved.jumpHeight
		end
		savedHumanoid = nil
	end
end

local function clampFocus(current: ValleyView, world: Vector3): Vector3
	local p = BuildGeometry.ToLocal(current.originCFrame, world)
	local clamped = Vector2.new(
		math.clamp(p.X, current.boundsMin.X, current.boundsMax.X),
		math.clamp(p.Y, current.boundsMin.Z, current.boundsMax.Z)
	)
	local y = groundAt(current, clamped) or world.Y
	local flat = BuildGeometry.ToWorldFlat(current.originCFrame, clamped)
	return Vector3.new(flat.X, y, flat.Z)
end

local function startBuildCamera(current: ValleyView)
	local camera = Workspace.CurrentCamera
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local start = current.originCFrame.Position
	if root and root:IsA("BasePart") then
		-- R2 : visée DEVANT l'avatar (hors de l'emprise du plus grand bâtiment) : poser aussitôt ne l'enferme pas.
		local look = root.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		local ahead = if flat.Magnitude > 1e-3
			then flat.Unit
			else current.originCFrame:VectorToWorldSpace(Vector3.zAxis)
		start = root.Position + ahead * AIM_START_AHEAD
	end
	focus = clampFocus(current, start)
	distance = ZOOM_START
	camera.CameraType = Enum.CameraType.Scriptable
	usingBuildCamera = true
end

-- Vue d'ensemble : foyer et distance qui montrent les couloirs de piste et de remontée en entier (vue tournée
-- vers +Z local, le haut du versant). Repli : gabarit de la vallée.
local function overviewGoal(current: ValleyView): (Vector3, number)
	local minX, minZ, maxX, maxZ = math.huge, math.huge, -math.huge, -math.huge
	for _, zoneKind in { "Slope", "Lift" } do
		for _, zone in current.zones[zoneKind] do
			for _, corner in BuildGeometry.Corners(zone.center, zone.half * 2, zone.yaw) do
				minX, maxX = math.min(minX, corner.X), math.max(maxX, corner.X)
				minZ, maxZ = math.min(minZ, corner.Y), math.max(maxZ, corner.Y)
			end
		end
	end
	if minX > maxX then
		minX, maxX = current.boundsMin.X, current.boundsMax.X
		minZ, maxZ = current.boundsMin.Z, current.boundsMax.Z
	end
	local focusLocal = Vector2.new((minX + maxX) / 2, math.min(minZ + OVERVIEW_FOCUS_AHEAD, maxZ))
	return clampFocus(current, worldAt(current, focusLocal, current.originCFrame.Y)), ZOOM_MAX
end

-- Phase 3 : demande au moteur de charger le terrain autour du centre des couloirs (streaming), pour l'aperçu des
-- tracés (hauteurs lues par rayon sur le client). Sans effet sans StreamingEnabled ; erreurs ignorées (indicatif).
local lastStreamRequest = -math.huge
local function requestStreamAround(current: ValleyView)
	if not Workspace.StreamingEnabled or os.clock() - lastStreamRequest < STREAM_REQUEST_INTERVAL then
		return
	end
	lastStreamRequest = os.clock()
	local goalFocus = overviewGoal(current)
	task.spawn(function()
		local ok, err = pcall(function()
			player:RequestStreamAroundAsync(goalFocus, STREAM_REQUEST_TIMEOUT)
		end)
		if not ok then
			warn(`[Build] Chargement du terrain autour des couloirs non demandé : {err}`)
		end
	end)
end

-- Glisse la caméra de construction vers la vue d'ensemble (interrompu dès que le joueur déplace ou zoome).
local function startOverview(current: ValleyView)
	if not usingBuildCamera then
		return
	end
	local goalFocus, goalDistance = overviewGoal(current)
	cameraGoal = { focus = goalFocus, distance = goalDistance }
end

local function stopBuildCamera()
	cameraGoal = nil
	if not usingBuildCamera then
		return
	end
	usingBuildCamera = false
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	local h = humanoid()
	if h then
		camera.CameraSubject = h
	end
end

local function updateCamera(current: ValleyView, dt: number)
	local currentFocus = focus
	if not usingBuildCamera or currentFocus == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local pan = InputController.GetState("CameraPan")
	local zoom = InputController.GetState("CameraZoom")
	local panning = typeof(pan) == "Vector2" and pan.Magnitude > 0.05
	local zooming = typeof(zoom) == "number" and zoom ~= 0
	local goal = cameraGoal
	if goal and (panning or zooming) then
		cameraGoal, goal = nil, nil -- le joueur reprend la main
	end
	if goal then
		local alpha = 1 - math.exp(-CAMERA_BLEND * dt)
		currentFocus = currentFocus:Lerp(goal.focus, alpha)
		focus = currentFocus
		distance += (goal.distance - distance) * alpha
		if (currentFocus - goal.focus).Magnitude < 0.5 and math.abs(goal.distance - distance) < 0.5 then
			cameraGoal = nil
		end
	end
	if zooming then
		distance = math.clamp(distance - zoom * ZOOM_SPEED * dt, ZOOM_MIN, ZOOM_MAX)
	end
	if panning then
		local look = camera.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		local right = camera.CFrame.RightVector
		right = Vector3.new(right.X, 0, right.Z)
		if forward.Magnitude > 1e-3 and right.Magnitude > 1e-3 then
			local move = (right.Unit * pan.X + forward.Unit * pan.Y)
				* math.min(distance, PAN_DISTANCE_CAP)
				* PAN_SPEED
				* dt
			currentFocus = clampFocus(current, currentFocus + move)
			focus = currentFocus
		end
	end
	-- Vue fixe tournée vers le haut de la vallée (+Z local, le versant) : même cap pour les 6 vallées.
	local uphill = current.originCFrame:VectorToWorldSpace(Vector3.zAxis)
	local t = math.clamp((distance - ZOOM_START) / (ZOOM_MAX - ZOOM_START), 0, 1)
	local pitch = PITCH_NEAR + (PITCH_FAR - PITCH_NEAR) * t
	local offset = -uphill * math.cos(pitch) * distance + Vector3.yAxis * math.sin(pitch) * distance
	camera.CFrame = CFrame.lookAt(currentFocus + offset, currentFocus)
end

-- ===== Évaluation de l'action en cours =====

local function slopeContext(current: ValleyView): SlopeRules.SlopeContext
	return {
		zones = current.zones.Slope,
		slopeCount = #placedSlopes,
		lifts = placedLifts,
		heightAt = function(p: Vector2): number?
			return groundAt(current, p)
		end,
		balance = cents(),
		checkReach = true,
		reachFrom = characterLocal(current),
		liftZones = current.zones.Lift, -- tracé automatique : piste reliable au futur téléski
	}
end

local function liftContext(current: ValleyView): LiftRules.LiftContext
	return {
		zones = current.zones.Lift,
		liftCount = #placedLifts,
		slopes = placedSlopes,
		heightAt = function(p: Vector2): number?
			return groundAt(current, p)
		end,
		balance = cents(),
		allowSwap = true,
		checkReach = true,
		reachFrom = characterLocal(current),
	}
end

local function updateBuildingTarget(current: ValleyView, p: Vector2, groundY: number)
	clearPreview()
	trackStatus = nil
	heritageClears = {}
	local model = ensureGhost()
	if model == nil then
		valid, reason, actionCost = false, "Invalid", nil
		return
	end
	local gift = isGift(kind())
	local function heightAt(point: Vector2): number?
		return groundAt(current, point)
	end
	local ok, refusal, price = ConstructionRules.CheckPlacement({
		zones = current.zones.Building,
		buildings = placedCache,
		stationOpen = player:GetAttribute(ATTR.StationOpen) == true,
		balance = if gift then nil else cents(),
		checkReach = true,
		reachFrom = characterLocal(current),
		spawnPoint = spawnLocal(current),
		avatars = avatarsLocal(current),
		heightAt = heightAt,
		stars = stars(),
	}, kind(), p.X, p.Y, rot, fineRot)
	valid, reason, actionCost = ok, refusal, if gift then 0 else price
	-- Tranche B : aperçu de beauté (indicatif ; BeautyService décide).
	local placedInputs = placedCache :: { any }
	beautyApplies, beautyPlace, beautyGain = BeautyRules.PlacementPreview(placedInputs, liftBase, kind(), p.X, p.Y)
	-- R3 : même appui que le serveur (base au centre ou au point le plus bas selon le genre).
	local turn = CustomizeRules.Turn(rot, fineRot)
	-- Vestiges d'Émile dégagés à la même pression (aperçu, seulement si la pose est valide).
	heritageClears = if ok
		then HeritageRules.ClearedByPlacement(
			HeritageRules.StatesFromAttribute(player:GetAttribute(ATTR.Heritage)),
			kind(),
			p.X,
			p.Y,
			turn
		)
		else {}
	local footing = ConstructionRules.MeasureFooting(kind(), p, turn, heightAt)
	model:PivotTo(BuildGeometry.ObjectCFrame(current.originCFrame, p, turn, if footing then footing.baseY else groundY))
	model.Parent = Workspace
	local highlight = ghostHighlight
	if highlight then
		local color = if ok then GHOST_VALID else GHOST_INVALID
		highlight.FillColor = color
		highlight.OutlineColor = color
	end
end

-- ===== Piste conseillée, tracé automatique et téléski conseillé (guide de prise en main) =====

local NOT_GEOMETRIC: { [string]: boolean } = { Funds = true, TooFar = true, Cap = true }

-- Piste conseillée : le tracé de référence s'il est accepté tel quel, sinon un tracé automatique entre ses
-- extrémités (relié au téléski s'il existe). Renvoie (points, refus).
local function suggestedSlope(current: ValleyView): ({ Vector2 }?, string?)
	local context = slopeContext(current)
	local ok, refusal = SlopeRules.Evaluate(context, GUIDE_SLOPE, true)
	if ok then
		return table.clone(GUIDE_SLOPE), nil
	end
	if refusal == "Funds" then
		return table.clone(GUIDE_SLOPE), refusal -- tracé montré avec son refus (prix affiché)
	end
	if refusal and NOT_GEOMETRIC[refusal] then
		return nil, refusal
	end
	local points, autoRefusal = SlopeRules.AutoRoute(context, GUIDE_SLOPE[1], GUIDE_SLOPE[#GUIDE_SLOPE])
	if points and autoRefusal == nil then
		return points, nil
	end
	return nil, autoRefusal or refusal
end

-- Tracé automatique départ -> arrivée, avec replis : même départ vers l'arrivée conseillée, puis piste conseillée.
-- Renvoie (points, refus, corrigé) ; refus "Funds" : points rendus quand même (tracé montré, refus expliqué).
local function autoRoute(current: ValleyView, start: Vector2, finish: Vector2): ({ Vector2 }?, string?, boolean)
	local context = slopeContext(current)
	local points, refusal, corrected = SlopeRules.AutoRoute(context, start, finish)
	if points and (refusal == nil or refusal == "Funds") then
		return points, refusal, corrected
	end
	if refusal == "Cap" then
		return nil, refusal, corrected -- TooFar, lui, peut se régler par une arrivée plus basse (repli)
	end
	local fallback, fallbackRefusal = SlopeRules.AutoRoute(context, start, GUIDE_SLOPE[#GUIDE_SLOPE])
	if fallback and fallbackRefusal == nil then
		return fallback, nil, true
	end
	local suggested, suggestedRefusal = suggestedSlope(current)
	if suggested then
		return suggested, suggestedRefusal, true
	end
	return nil, refusal or suggestedRefusal, corrected
end

-- Téléski conseillé pour la piste posée (calculé une fois par piste ; nouvel essai si le terrain manquait).
local function liftSuggestionFor(current: ValleyView): { bottom: Vector2, top: Vector2 }?
	local slope = placedSlopes[1]
	if slope == nil or #placedLifts > 0 or #slope.points < 2 then
		return nil
	end
	local key = `{slope.id}|{slope.points[1]}|{slope.points[#slope.points]}`
	if key == liftSuggestionKey and (liftSuggestion ~= nil or os.clock() < liftSuggestionRetryAt) then
		return liftSuggestion
	end
	liftSuggestionKey = key
	liftSuggestionRetryAt = os.clock() + SUGGESTION_RETRY
	local context = liftContext(current)
	context.balance = nil -- fonds et portée affichés ensuite comme refus, pas comme absence de conseil
	context.checkReach = false
	local bottom, top = LiftRules.Suggest(context, slope.points[1], slope.points[#slope.points])
	liftSuggestion = if bottom and top then { bottom = bottom, top = top } else nil
	return liftSuggestion
end

-- Aperçu du téléski conseillé (indépendant de la visée).
local function updateLiftSuggestion(current: ValleyView, suggestion: { bottom: Vector2, top: Vector2 })
	destroyGhost()
	local key = table.concat({
		"Suggest",
		tostring(suggestion.bottom),
		tostring(suggestion.top),
		tostring(cents()),
		tostring(characterLocal(current)),
		tostring(#placedLifts),
	}, "|")
	if key == evaluationKey then
		return
	end
	evaluationKey = key
	local ok, refusal, metrics, price =
		LiftRules.Evaluate(liftContext(current), suggestion.bottom, suggestion.top, true)
	valid, reason, actionCost = ok, refusal, price or Economy.Lift.Cost
	trackStatus = {
		category = "Lift",
		placedPoints = 0,
		lengthMeters = if metrics then metrics.lengthMeters else nil,
		cost = actionCost,
		difficulty = nil,
		ready = ok,
		readyReason = refusal,
	}
	local ends = { suggestion.bottom, suggestion.top }
	drawPreview(
		groundPoints(current, ends, CABLE_PREVIEW_HEIGHT),
		groundPoints(current, ends, 0),
		if ok then GHOST_VALID else GHOST_INVALID,
		PREVIEW_LINE_WIDTH
	)
end

-- Dessine un tracé de piste (mesuré si possible) dans la couleur de sa difficulté, ou `fallbackColor`.
local function drawSlopePreview(
	current: ValleyView,
	draft: { Vector2 },
	metrics: SlopeRules.SlopeMetrics?,
	ok: boolean,
	fallbackColor: Color3?
)
	local color = if ok and metrics
		then (TrackModels.DifficultyColors :: any)[metrics.difficulty] or GHOST_VALID
		elseif ok then GHOST_VALID
		else fallbackColor or GHOST_INVALID
	local path: { Vector3 }
	if metrics then
		path = {}
		for index, sample in metrics.samples do
			table.insert(path, worldAt(current, sample, metrics.heights[index] + 0.4))
		end
	else
		path = groundPoints(current, draft, 0.4)
	end
	drawPreview(path, groundPoints(current, draft, 0), color, PREVIEW_LINE_WIDTH)
end

-- Piste, mode simple : départ, puis arrivée visée (le tracé sera calculé à la pression), puis tracé calculé.
local function updateSimpleSlopeTarget(current: ValleyView, p: Vector2)
	destroyGhost()
	local context = slopeContext(current)
	if #placedSlopes >= 1 then
		valid, reason, actionCost = false, "Cap", nil
		trackStatus = { category = "Slope", placedPoints = #tracePoints, ready = false, readyReason = "Cap" }
		drawPreview({}, groundPoints(current, { p }, 0), GHOST_INVALID, PREVIEW_LINE_WIDTH)
		return
	end
	if routeReady then
		local ok, refusal, metrics, price = SlopeRules.Evaluate(context, tracePoints, true)
		valid, reason, actionCost = ok, refusal, price
		trackStatus = {
			category = "Slope",
			placedPoints = #tracePoints,
			lengthMeters = if metrics then metrics.lengthMeters else nil,
			cost = price,
			difficulty = if metrics then metrics.difficulty else nil,
			ready = ok,
			readyReason = refusal,
		}
		drawSlopePreview(current, tracePoints, metrics, ok)
		return
	end
	local start = tracePoints[1]
	if start == nil then
		local inZone = BuildGeometry.PointInAnyZone(context.zones, p) and groundAt(current, p) ~= nil
		local inReach = ConstructionRules.WithinReach(context.reachFrom, { p })
		valid = inZone and inReach
		reason = if not inZone then "OutOfZone" elseif not inReach then "TooFar" else nil
		actionCost = nil
		trackStatus = { category = "Slope", placedPoints = 0, ready = false, readyReason = nil }
		drawPreview(
			{},
			groundPoints(current, { p }, 0),
			if valid then GHOST_VALID else GHOST_INVALID,
			PREVIEW_LINE_WIDTH
		)
		return
	end
	-- Arrivée visée : aperçu en ligne droite ; un défaut géométrique sera corrigé à la pression (orange).
	local draft = { start, p }
	local ok: boolean, refusal: string?, metrics: SlopeRules.SlopeMetrics?, price: number? = false, "Invalid", nil, nil
	if (p - start).Magnitude >= World.TrackMinSegment then
		ok, refusal, metrics, price = SlopeRules.Evaluate(context, draft, false)
	end
	-- Seule la limite d'une piste bloque ici : le reste (couloir, pente, longueur, portée) est corrigé à la pression.
	local blocking = refusal == "Cap"
	valid, reason, actionCost = not blocking, if blocking then refusal else nil, price
	trackStatus = {
		category = "Slope",
		placedPoints = 1,
		lengthMeters = if metrics then metrics.lengthMeters else nil,
		cost = price,
		difficulty = if metrics then metrics.difficulty else nil,
		ready = false,
		readyReason = nil,
	}
	drawSlopePreview(current, draft, metrics, ok, if blocking then GHOST_INVALID else GHOST_AUTO)
end

-- Piste, mode avancé : aperçu = points posés + point visé ; « valide » = le point visé peut être ajouté.
local function updateSlopeTarget(current: ValleyView, p: Vector2)
	if not advanced then
		updateSimpleSlopeTarget(current, p)
		return
	end
	destroyGhost()
	local context = slopeContext(current)
	local draft = table.clone(tracePoints)
	local last = tracePoints[#tracePoints]
	if last == nil or (p - last).Magnitude >= World.TrackMinSegment then
		table.insert(draft, p)
	end
	local ok: boolean, refusal: string?, metrics: SlopeRules.SlopeMetrics?, price: number? = false, nil, nil, nil
	if #placedSlopes >= 1 then
		ok, refusal, metrics, price = false, "Cap", nil, nil
	elseif #draft >= 2 then
		ok, refusal, metrics, price = SlopeRules.Evaluate(context, draft, false)
	else
		-- Premier point : dans le couloir, sur le terrain, à portée.
		local inZone = BuildGeometry.PointInAnyZone(context.zones, p) and groundAt(current, p) ~= nil
		local inReach = ConstructionRules.WithinReach(context.reachFrom, { p })
		ok = inZone and inReach
		refusal = if not inZone then "OutOfZone" elseif not inReach then "TooFar" else nil
	end
	if #draft > Economy.Slope.MaxPoints then
		ok, refusal = false, "Invalid"
	end
	-- Tracé déjà posé (sans le point visé) : peut-il être validé ?
	local readyOk: boolean, readyReason: string? = false, "TooFewPoints"
	if #tracePoints >= Economy.Slope.MinPoints then
		local finalOk, finalReason = SlopeRules.Evaluate(context, tracePoints, true)
		readyOk, readyReason = finalOk, finalReason
	end
	valid, reason, actionCost = ok, refusal, price
	trackStatus = {
		category = "Slope",
		placedPoints = #tracePoints,
		lengthMeters = if metrics then metrics.lengthMeters else nil,
		cost = price,
		difficulty = if metrics then metrics.difficulty else nil,
		ready = readyOk,
		readyReason = readyReason,
	}
	local color = if ok and metrics
		then (TrackModels.DifficultyColors :: any)[metrics.difficulty] or GHOST_VALID
		elseif ok then GHOST_VALID
		else GHOST_INVALID
	local path: { Vector3 }
	if metrics then
		path = {}
		for index, sample in metrics.samples do
			table.insert(path, worldAt(current, sample, metrics.heights[index] + 0.4))
		end
	else
		path = groundPoints(current, draft, 0.4)
	end
	drawPreview(path, groundPoints(current, draft, 0), color, PREVIEW_LINE_WIDTH)
end

-- Téléski : avant la gare du bas, aperçu d'une gare ; ensuite, ligne gare du bas -> point visé.
local function updateLiftTarget(current: ValleyView, p: Vector2)
	destroyGhost()
	local context = liftContext(current)
	local bottom = liftBottom
	local ok: boolean, refusal: string?, metrics: LiftRules.LiftMetrics?, price: number? = false, nil, nil, nil
	if #placedLifts >= 1 then
		ok, refusal, price = false, "Cap", Economy.Lift.Cost
	elseif bottom == nil then
		local inZone = BuildGeometry.PointInAnyZone(context.zones, p) and groundAt(current, p) ~= nil
		local inReach = ConstructionRules.WithinReach(context.reachFrom, { p })
		ok = inZone and inReach
		refusal = if not inZone then "OutOfZone" elseif not inReach then "TooFar" else nil
		price = Economy.Lift.Cost
	else
		ok, refusal, metrics, price = LiftRules.Evaluate(context, bottom, p, true)
	end
	valid, reason, actionCost = ok, refusal, price
	trackStatus = {
		category = "Lift",
		placedPoints = if bottom then 1 else 0,
		lengthMeters = if metrics then metrics.lengthMeters else nil,
		cost = price,
		difficulty = nil,
		ready = bottom ~= nil and ok,
		readyReason = refusal,
	}
	local color = if ok then GHOST_VALID else GHOST_INVALID
	local ends = if bottom then { bottom, p } else { p }
	local markers = groundPoints(current, ends, 0)
	local cable: { Vector3 } = {}
	if bottom then
		cable = groundPoints(current, ends, CABLE_PREVIEW_HEIGHT)
	end
	drawPreview(cable, markers, color, PREVIEW_LINE_WIDTH)
end

-- Visée de la piste : aimantée aux fanions du tracé conseillé ; en mode simple, ramenée dans le couloir.
-- Renvoie (point, ramené dans le couloir ?).
local function adjustAim(current: ValleyView, p: Vector2): (Vector2, boolean)
	if category() ~= "Slope" or #placedSlopes > 0 or routeReady then
		return p, false
	end
	if guideState == "shown" then
		local best: Vector2? = nil
		local bestDistance = GUIDE_SNAP
		for _, point in GUIDE_SLOPE do
			local gap = (point - p).Magnitude
			if gap <= bestDistance then
				best, bestDistance = point, gap
			end
		end
		if best then
			return best, false
		end
	end
	if not advanced and not BuildGeometry.PointInAnyZone(current.zones.Slope, p) then
		local inside = BuildGeometry.ClosestPointInZones(current.zones.Slope, p, SlopeRules.AutoMargin)
		if inside then
			return inside, true
		end
	end
	return p, false
end

-- R2 : signature des avatars (au stud près) : l'aperçu d'un bâtiment est réévalué quand quelqu'un bouge.
local function avatarsKey(current: ValleyView): string
	local parts: { string } = {}
	for _, avatar in avatarsLocal(current) do
		table.insert(parts, `{math.round(avatar.X)},{math.round(avatar.Y)}`)
	end
	return table.concat(parts, ";")
end

local function updateTarget(current: ValleyView)
	local suggestion = liftSuggestion
	if suggestedMode and suggestion then
		target = nil
		updateLiftSuggestion(current, suggestion)
		return
	end
	local hit = castFromPointer(terrainParams)
	if hit == nil then
		target, valid, reason, actionCost = nil, false, "NoTarget", nil
		if ghost then
			ghost.Parent = nil
		end
		if not routeReady then
			clearPreview() -- un tracé calculé reste affiché même si la visée quitte le sol
		end
		evaluationKey = ""
		return
	end
	local p, wasAdjusted =
		adjustAim(current, BuildGeometry.SnapPoint(BuildGeometry.ToLocal(current.originCFrame, hit.Position)))
	adjusted = wasAdjusted
	local groundY = groundAt(current, p) or hit.Position.Y
	target = { p = p, groundY = groundY }
	-- Réévalue seulement si quelque chose a changé (les pistes mesurent le terrain : ~50 rayons).
	local key = table.concat({
		kind(),
		`{rot}:{fineRot}:{stars()}`,
		tostring(p),
		tostring(#tracePoints),
		tostring(liftBottom),
		tostring(cents()),
		tostring(player:GetAttribute(ATTR.StationOpen)),
		tostring(characterLocal(current)),
		if category() == "Building" then avatarsKey(current) else "",
		tostring(advanced),
		tostring(routeReady),
		tostring(#placedSlopes),
	}, "|")
	if key == evaluationKey then
		return
	end
	evaluationKey = key
	local currentCategory = category()
	if currentCategory == "Slope" then
		updateSlopeTarget(current, p)
	elseif currentCategory == "Lift" then
		updateLiftTarget(current, p)
	else
		updateBuildingTarget(current, p, groundY)
	end
end

local function updateHover(current: ValleyView)
	stationParams.FilterDescendantsInstances = { current.station }
	local hit = castFromPointer(stationParams)
	local found: Model? = nil
	if hit then
		local instance: Instance? = hit.Instance
		while instance and instance ~= current.station do
			if
				instance:IsA("Model")
				and (
					instance:GetAttribute(BATTR.BuildingId) ~= nil
					or instance:GetAttribute(SATTR.SlopeId) ~= nil
					or instance:GetAttribute(LATTR.LiftId) ~= nil
				)
			then
				found = instance
				break
			end
			instance = instance.Parent
		end
	end
	if found and found:GetAttribute(BATTR.OwnerUserId) ~= player.UserId then
		found = nil
	end
	setHover(found)
end

local function sendRemove(model: Model)
	local placedKind, id = describePlaced(model)
	if id == nil then
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	message(Strings.Removing(BuildController.DisplayName(placedKind)), "info")
	if placedKind == "Slope" then
		Net.FireServer(Network.Names.SlopeRemove, id)
	elseif placedKind == "Lift" then
		Net.FireServer(Network.Names.LiftRemove, id)
	else
		Net.FireServer(Network.Names.BuildRemove, id)
	end
end

-- Jalon 5 : intention d'amélioration de l'objet visé (le serveur vérifie propriétaire, niveau, prix, fonds).
local function sendUpgrade()
	if mode ~= "Build" then
		return
	end
	local model = hoverModel
	if model == nil then
		message(Strings.Errors.NoUpgradeTarget, "error")
		return
	end
	local placedKind, id, _, level = describePlaced(model)
	if id == nil or placedKind == "Slope" then
		message(Strings.Errors.NoUpgradeTarget, "error")
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	local cost = upgradeCostOf(model, placedKind, level)
	if cost == nil then
		local spec = Buildings.Specs[placedKind or ""]
		local isDecor = spec ~= nil and spec.category == "Decor"
		message(if isDecor then Strings.UpgradeErrors.Invalid else Strings.UpgradeErrors.Cap, "error")
		return
	end
	local balance = cents()
	if balance ~= nil and balance < cost then
		message(Strings.FundsNeeded(Format.Money(cost)), "error")
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.BuildUpgrade, id)
end

local function hoveredId(model: Model): number?
	local _, id = describePlaced(model)
	return id
end

local function updateRemoveHold()
	local startedAt = removeStartedAt
	local model = hoverModel
	if startedAt == nil or model == nil then
		removeProgress = 0
		return
	end
	if hoveredId(model) ~= removeTargetId then
		removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		return
	end
	removeProgress = math.clamp((os.clock() - startedAt) / InputActions.RemoveHoldSeconds, 0, 1)
	if removeProgress >= 1 then
		removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		sendRemove(model)
	end
end

-- Tranche B : maintien de L1 / R1 -> rotation continue au degré (après HoldDelaySeconds).
local function updateRotateHold()
	local hold = rotateHold
	if hold == nil then
		return
	end
	if category() ~= "Building" then
		rotateHold = nil
		return
	end
	local held = os.clock() - hold.startedAt
	if CustomizeRules.IsHolding(held) then
		rot, fineRot = CustomizeRules.Split(CustomizeRules.HoldRotate(hold.base, held, hold.direction))
	end
end

local function step(dt: number)
	local current = valley
	if current == nil or mode ~= "Build" or menuOpen then
		return
	end
	updateCamera(current, dt)
	updateRotateHold()
	suggestedMode = category() == "Lift"
		and not advanced
		and liftBottom == nil
		and #placedLifts == 0
		and liftSuggestionFor(current) ~= nil
	updateGuideTrail(current)
	updateTarget(current)
	updateHover(current)
	updateRemoveHold()
	publishIfChanged()
end

-- ===== Entrée / sortie du mode =====

local function resetDrafts()
	table.clear(tracePoints)
	liftBottom = nil
	routeReady = false
	adjusted = false
	trackStatus = nil
	evaluationKey = ""
	clearPreview()
end

local function enterBuild()
	local current = valley
	if current == nil or mode == "Build" or next(blockReasons) ~= nil then
		return
	end
	mode = "Build"
	clearStaleSelection()
	refreshPlacedCache()
	-- Guide : station pas encore ouverte -> l'entrée utile est déjà choisie (Piste, sinon Téléski).
	if player:GetAttribute(ATTR.StationOpen) ~= true then
		local wanted = if #placedSlopes == 0 then "Slope" elseif #placedLifts == 0 then "Lift" else nil
		local wantedIndex = if wanted then table.find(ALL_ENTRIES, wanted) else nil
		if wantedIndex and wantedIndex ~= kindIndex then
			kindIndex = wantedIndex
			resetDrafts()
		end
	end
	InputController.SetContext("Build", true)
	if InputController.GetDevice() ~= "Touch" then
		freezeCharacter(true)
		startBuildCamera(current)
		if category() ~= "Building" then
			startOverview(current)
		end
	end
	showZones(true)
	requestStreamAround(current)
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, step)
	publishIfChanged()
end

local function exitBuild()
	if mode ~= "Build" then
		return
	end
	mode = "Explore"
	RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	InputController.SetContext("Build", false)
	InputController.ResetStates({ "CameraPan", "CameraZoom", "Remove", "Confirm", "RotateLeft", "RotateRight" })
	rotateHold = nil
	beautyApplies, beautyPlace, beautyGain = false, nil, 0
	heritageClears = {}
	destroyGhost()
	resetDrafts()
	clearGuideTrail()
	suggestedMode = false
	setHover(nil)
	showZones(false)
	stopBuildCamera()
	freezeCharacter(false)
	target = nil
	publishIfChanged()
end

local function pointerOverInterface(): boolean
	if InputController.GetDevice() ~= "KeyboardMouse" then
		return false
	end
	local blocker = pointerBlocker
	if blocker == nil then
		return false
	end
	local inset = GuiService:GetGuiInset()
	return blocker(UserInputService:GetMouseLocation() - inset)
end

local function selectIndex(index: number)
	if index == kindIndex then
		return
	end
	local before = category()
	kindIndex = index
	rotateHold = nil
	beautyApplies, beautyPlace, beautyGain = false, nil, 0
	heritageClears = {}
	resetDrafts()
	if mode == "Build" and zoneOverlayCategory ~= category() then
		showZones(true)
	end
	-- Guide : vue d'ensemble de la vallée quand on choisit Piste ou Téléski.
	local current = valley
	if mode == "Build" and current and category() ~= "Building" and category() ~= before then
		startOverview(current)
	end
	publishIfChanged()
end

-- Piste : valider le tracé posé (R1).
local function validateTrace()
	if mode ~= "Build" or category() ~= "Slope" then
		return
	end
	local current = valley
	if current == nil then
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	if #tracePoints < Economy.Slope.MinPoints then
		message(Strings.SlopeErrors.TooFewPoints, "error")
		return
	end
	local ok, refusal, _, price = SlopeRules.Evaluate(slopeContext(current), tracePoints, true)
	if not ok then
		message(errorText(refusal, price, "Slope"), "error")
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.SlopePlace, SlopeRules.ToFlat(tracePoints))
	publishIfChanged()
end

-- Piste : retirer le dernier point (L1 ; mode simple : retirer l'arrivée et le tracé calculé) ; téléski :
-- reprendre la gare du bas.
local function undoTrackPoint()
	if category() == "Slope" and routeReady then
		local start = tracePoints[1]
		table.clear(tracePoints)
		if start then
			table.insert(tracePoints, start)
		end
		routeReady = false
	elseif category() == "Slope" and #tracePoints > 0 then
		table.remove(tracePoints)
	elseif category() == "Lift" then
		liftBottom = nil
	end
	evaluationKey = ""
	publishIfChanged()
end

-- Remplace le tracé en cours par un tracé calculé (mode simple).
local function setRoute(points: { Vector2 })
	table.clear(tracePoints)
	for _, point in points do
		table.insert(tracePoints, point)
	end
	routeReady = true
	evaluationKey = ""
end

-- Téléski conseillé : une pression (Croix ou R1) envoie LiftPlace avec les gares conseillées.
local function placeSuggestedLift()
	local suggestion = liftSuggestion
	if mode ~= "Build" or not suggestedMode or suggestion == nil then
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	if not valid then
		message(errorText(reason, actionCost, "Lift"), "error")
		return
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(
		Network.Names.LiftPlace,
		suggestion.bottom.X,
		suggestion.bottom.Y,
		suggestion.top.X,
		suggestion.top.Y
	)
	publishIfChanged()
end

-- R1 en mode simple, piste : sans point -> piste conseillée envoyée ; départ seul -> arrivée automatique et envoi ;
-- tracé calculé -> validation.
local function slopeShortcut()
	local current = valley
	if mode ~= "Build" or current == nil then
		return
	end
	if routeReady then
		validateTrace()
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	if #placedSlopes >= 1 then
		message(errorText("Cap", nil, "Slope"), "error")
		return
	end
	local route: { Vector2 }?, refusal: string? = nil, nil
	local start = tracePoints[1]
	if start then
		route, refusal = autoRoute(current, start, GUIDE_SLOPE[#GUIDE_SLOPE])
	else
		route, refusal = suggestedSlope(current)
	end
	if route == nil then
		message(errorText(refusal, nil, "Slope"), "error")
		return
	end
	setRoute(route)
	if refusal then
		message(errorText(refusal, nil, "Slope"), "error") -- tracé montré, refus expliqué dans le guide
		return
	end
	message(if start then Strings.Guide.RouteAuto else Strings.Guide.SuggestedSlopeSent, "info")
	validateTrace()
end

-- Croix / M : mode avancé (points un par un, gares une par une) <-> mode simple.
local function toggleAdvanced()
	if mode ~= "Build" then
		return
	end
	advanced = not advanced
	resetDrafts()
	message(if advanced then Strings.Guide.AdvancedOn else Strings.Guide.AdvancedOff, "info")
	publishIfChanged()
end

local function confirm()
	-- Seul un CLIC sur un panneau du HUD est ignoré : la touche Entrée ne vise rien avec la souris (constat du
	-- 2026-12-06 : un Entrée perdu quand le curseur restait sur un panneau après un menu).
	local byKey = UserInputService:IsKeyDown(Enum.KeyCode.Return)
	if mode ~= "Build" or (not byKey and pointerOverInterface()) then
		return
	end
	if os.clock() < pendingUntil then
		message(Strings.Errors.Busy, "info")
		return
	end
	if category() == "Lift" and suggestedMode then
		placeSuggestedLift()
		return
	end
	if category() == "Slope" and not advanced and routeReady then
		validateTrace() -- 3e pression : valider le tracé calculé
		return
	end
	local current = target
	if current == nil then
		message(Strings.Errors.NoTarget, "error")
		return
	end
	local entry = kind()
	if not valid then
		message(errorText(reason, actionCost, entry), "error")
		return
	end
	local currentCategory = category()
	local currentValley = valley
	if currentCategory == "Slope" and not advanced and currentValley then
		local start = tracePoints[1]
		if start == nil then
			table.insert(tracePoints, current.p)
			evaluationKey = ""
			Feedback.Play("PlacePoint", { worldPosition = feedbackPoint() })
			if adjusted then
				message(Strings.Guide.StartAdjusted, "info")
			end
		else
			local route, refusal, corrected = autoRoute(currentValley, start, current.p)
			if route == nil then
				message(errorText(refusal, nil, "Slope"), "error")
				return
			end
			setRoute(route)
			Feedback.Play("PlacePoint", { worldPosition = feedbackPoint() })
			if refusal then
				message(errorText(refusal, nil, "Slope"), "error")
			else
				message(if corrected then Strings.Guide.RouteAdjusted else Strings.Guide.RouteReady, "info")
			end
		end
	elseif currentCategory == "Slope" then
		local last = tracePoints[#tracePoints]
		if last == nil or (current.p - last).Magnitude >= World.TrackMinSegment then
			table.insert(tracePoints, current.p)
			evaluationKey = ""
			Feedback.Play("PlacePoint", { worldPosition = feedbackPoint() })
		end
	elseif currentCategory == "Lift" then
		local bottom = liftBottom
		if bottom == nil then
			liftBottom = current.p
			evaluationKey = ""
			Feedback.Play("PlacePoint", { worldPosition = feedbackPoint() })
			message(Strings.Track.LiftTopNext, "info")
		else
			pendingUntil = os.clock() + PENDING_TIMEOUT
			Net.FireServer(Network.Names.LiftPlace, bottom.X, bottom.Y, current.p.X, current.p.Y)
		end
	else
		pendingUntil = os.clock() + PENDING_TIMEOUT
		Net.FireServer(Network.Names.BuildPlace, entry, current.p.X, current.p.Y, rot, fineRot)
	end
	publishIfChanged()
end

-- ===== API =====

-- Texte lisible d'un refus (ActionError ou code local), avec le prix pour "Funds" ; textes propres à la piste et
-- au téléski si `forKind` vaut "Slope" ou "Lift".
function BuildController.ErrorText(code: string?, cost: number?, forKind: string?): string
	return errorText(code, cost, forKind)
end

function BuildController.SelectKind(wanted: string)
	if menuOpen then
		return
	end
	for index, candidate in ALL_ENTRIES do
		if candidate == wanted then
			selectIndex(index)
			return
		end
	end
end

function BuildController.SetPointerBlocker(predicate: (Vector2) -> boolean)
	pointerBlocker = predicate
end

local RESULT_KINDS: { [string]: boolean } = {
	BuildPlace = true,
	BuildRemove = true,
	SlopePlace = true,
	SlopeRemove = true,
	LiftPlace = true,
	LiftRemove = true,
	BuildUpgrade = true,
	BuildPaint = true, -- tranche B
}

-- Sensation de jeu d'un achat accepté (docs/ui/GAME_FEEL.md §6) ; les refus sont joués par le HUD (un seul endroit).
local function playPurchase(cost: number?)
	Feedback.Play("Purchase", { worldPosition = feedbackPoint(), text = Format.Money(-(cost or 0)) })
end

local function onActionResult(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local result = payload :: ClientContract.ActionResult
	if not RESULT_KINDS[result.action] then
		return
	end
	pendingUntil = 0
	local action = result.action
	local resultKind = if action == "SlopePlace" or action == "SlopeRemove"
		then "Slope"
		elseif action == "LiftPlace" or action == "LiftRemove" then "Lift"
		else result.kind
	local name = BuildController.DisplayName(resultKind)
	if result.ok and action == "SlopePlace" then
		table.clear(tracePoints)
		routeReady = false
		local difficulty = (Strings.Difficulty :: any)[result.difficulty or ""] or ""
		message(Strings.SlopePlaced(result.lengthMeters or 0, Format.Money(result.cost or 0), difficulty), "success")
		playPurchase(result.cost)
		-- Guide : piste acceptée et pas encore de téléski -> passage direct au Téléski (une pression de moins).
		if mode == "Build" and #placedLifts == 0 and category() == "Slope" then
			BuildController.SelectKind("Lift")
		end
	elseif result.ok and action == "LiftPlace" then
		liftBottom = nil
		message(Strings.LiftPlaced(result.lengthMeters or 0, Format.Money(result.cost or 0)), "success")
		playPurchase(result.cost)
	elseif result.ok and action == "BuildPlace" and result.gifted then
		message(Strings.GiftPlaced(name), "success")
		Feedback.Play("Place", { worldPosition = feedbackPoint(), text = Strings.Feedback.Offered })
	elseif result.ok and action == "BuildPlace" then
		message(Strings.Placed(name, Format.Money(result.cost or 0)), "success")
		playPurchase(result.cost)
	elseif result.ok and action == "BuildPaint" then
		-- Tranche B : texte et sensation définitifs de l'ui-ux (Strings, Feedback « Recolor » proposés).
		message((Strings :: any).Painted or "Couleurs appliquées.", "success")
	elseif result.ok and action == "BuildUpgrade" then
		message(Strings.Upgraded(name, result.level or 2, Format.Money(result.cost or 0)), "success")
		Feedback.Play("Upgrade", { worldPosition = feedbackPoint(), text = Strings.FeedbackLevel(result.level or 2) })
	elseif result.ok then
		message(Strings.Removed(name, Format.Money(result.refund or 0)), "success")
		Feedback.Play("Remove", { worldPosition = feedbackPoint(), text = "+" .. Format.Money(result.refund or 0) })
	elseif action == "BuildUpgrade" and (Strings.UpgradeErrors :: any)[result.error or ""] then
		message((Strings.UpgradeErrors :: any)[result.error or ""], "error")
	else
		message(errorText(result.error, result.cost, resultKind), "error")
	end
	evaluationKey = ""
	publishIfChanged()
end

-- Repli tactile (si InputBinding.UIButton est refusé) : le HUD appelle Trigger(nom) au clic d'un bouton.
-- Démolir au toucher : deux appuis sur le même objet en moins de TAP_REMOVE_WINDOW s (confirmation).
function BuildController.Trigger(name: InputActions.ActionName)
	if menuOpen then
		return
	end
	if name == "Remove" then
		local model = hoverModel
		local id = if model then hoveredId(model) else nil
		if model == nil or id == nil then
			message(Strings.Errors.NoRemoveTarget, "error")
			return
		end
		local armed = tapRemoveArmed
		if armed and armed.id == id and os.clock() - armed.at <= TAP_REMOVE_WINDOW then
			tapRemoveArmed = nil
			sendRemove(model)
		else
			tapRemoveArmed = { id = id, at = os.clock() }
			message(Strings.TapAgainToRemove, "info")
		end
		return
	end
	local handler = handlers[name]
	if handler then
		handler()
	end
end

local function connectActions()
	local function onPressed(name: InputActions.ActionName, callback: () -> ())
		handlers[name] = callback
		local action = InputController.GetAction(name)
		if action == nil then
			warn(`[Build] Action {name} absente`)
			return
		end
		action.Pressed:Connect(callback)
	end
	onPressed("ToggleBuild", function()
		if menuOpen or next(blockReasons) ~= nil then
			return
		end
		if mode == "Build" then
			exitBuild()
		else
			enterBuild()
		end
	end)
	onPressed("Cancel", exitBuild)
	onPressed("Confirm", confirm)
	-- L1 / R1 : rotation des bâtiments (appui bref : cran de 15° ; maintien : rotation continue au degré, tranche B) ;
	-- piste : retirer le dernier point / valider ; téléski : reprendre la gare.
	local function tapRotate(direction: number)
		rot, fineRot = CustomizeRules.Split(CustomizeRules.TapRotate(CustomizeRules.Degrees(rot, fineRot), direction))
		publishIfChanged()
	end
	-- Appui : cran, puis maintien armé dans la MÊME connexion (la rotation continue part de l'orientation obtenue
	-- par l'appui). Le repli tactile (Trigger) ne fait que l'appui.
	local function onRotate(name: InputActions.ActionName, direction: number, otherwise: () -> ())
		local function pressed()
			if category() == "Building" then
				tapRotate(direction)
			else
				otherwise()
			end
		end
		handlers[name] = pressed
		local action = InputController.GetAction(name)
		if action == nil then
			warn(`[Build] Action {name} absente`)
			return
		end
		action.Pressed:Connect(function()
			pressed()
			if mode == "Build" and not menuOpen and category() == "Building" then
				rotateHold =
					{ direction = direction, base = CustomizeRules.Degrees(rot, fineRot), startedAt = os.clock() }
			end
		end)
		action.Released:Connect(function()
			local hold = rotateHold
			if hold and hold.direction == direction then
				rotateHold = nil
				publishIfChanged()
			end
		end)
	end
	onRotate("RotateLeft", -1, undoTrackPoint)
	onRotate("RotateRight", 1, function()
		if category() == "Slope" and advanced then
			validateTrace()
		elseif category() == "Slope" then
			slopeShortcut()
		elseif suggestedMode then
			placeSuggestedLift()
		end
	end)
	onPressed("ToggleAdvanced", toggleAdvanced)
	-- L2 / R2 : entrées du HUD puis garage de la dameuse (tranche B) ; les décorations du kit passent par SelectKind.
	onPressed("SelectPrev", function()
		selectIndex(
			if kindIndex <= 1 then CYCLE_COUNT elseif kindIndex > CYCLE_COUNT then CYCLE_COUNT else kindIndex - 1
		)
	end)
	onPressed("SelectNext", function()
		selectIndex(if kindIndex >= CYCLE_COUNT then 1 else kindIndex + 1)
	end)
	onPressed("Upgrade", sendUpgrade)
	onPressed("Remove", function()
		if mode ~= "Build" then
			return
		end
		local model = hoverModel
		if model == nil then
			message(Strings.Errors.NoRemoveTarget, "error")
			return
		end
		removeStartedAt = os.clock()
		removeTargetId = hoveredId(model)
	end)
	local removeAction = InputController.GetAction("Remove")
	if removeAction then
		removeAction.Released:Connect(function()
			removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		end)
	end
end

-- Menu ouvert (écran Paramètres, MenuController) : comme un menu de jeu, plus rien ne bouge derrière.
-- - Construction : contexte Build désactivé (aucune pose, rotation, démolition), états remis à zéro, aperçu et
--   caméra de construction figés (step ne tourne plus).
-- - Exploration : personnage immobilisé (WalkSpeed / saut à 0, comme en construction) et caméra figée
--   (Scriptable à sa position actuelle), rendus à la fermeture. Le contexte Explore reste actif : la touche
--   OpenSettings referme le menu ; ToggleBuild est ignoré tant que le menu est ouvert.
local function applyPause(open: boolean)
	if open == menuOpen then
		return
	end
	menuOpen = open
	local camera = Workspace.CurrentCamera
	if open then
		removeStartedAt, removeTargetId, removeProgress = nil, nil, 0
		rotateHold = nil
		if mode == "Build" then
			InputController.SetContext("Build", false)
			InputController.ResetStates({ "CameraPan", "CameraZoom", "Remove", "Confirm", "RotateLeft", "RotateRight" })
		end
		freezeCharacter(true)
		if not usingBuildCamera and camera then
			menuCamera = { cameraType = camera.CameraType }
			camera.CameraType = Enum.CameraType.Scriptable
		end
	else
		if mode == "Build" then
			InputController.SetContext("Build", true)
		end
		-- Le personnage reste immobile seulement si la construction l'avait figé (caméra de construction).
		if not (mode == "Build" and usingBuildCamera) then
			freezeCharacter(false)
		end
		clearStaleSelection()
		local saved = menuCamera
		menuCamera = nil
		if saved and camera and not usingBuildCamera then
			camera.CameraType = saved.cameraType
		end
	end
	publishIfChanged()
end

-- Gel par raison (phase 3) : "Menu" (écran Paramètres), "Cinematic" (CinematicController). Les raisons se cumulent :
-- la construction, la caméra et le personnage ne sont rendus qu'à la levée de la dernière.
function BuildController.SetPaused(reason: string, paused: boolean)
	if paused then
		pauseReasons[reason] = true
	else
		pauseReasons[reason] = nil
	end
	applyPause(next(pauseReasons) ~= nil)
end

function BuildController.SetMenuOpen(open: boolean)
	BuildController.SetPaused("Menu", open)
end

function BuildController.IsMenuOpen(): boolean
	return pauseReasons.Menu == true
end

function BuildController.IsPaused(): boolean
	return menuOpen
end

-- Tranche B : construction interdite pour une raison (ex. "Groomer" : conduite de la dameuse). Quitte le mode
-- construction ; ToggleBuild est ignoré tant qu'une raison reste. Caméra et personnage ne sont PAS figés ici.
function BuildController.SetBlocked(reason: string, blocked: boolean)
	if blocked then
		blockReasons[reason] = true
		exitBuild()
	else
		blockReasons[reason] = nil
	end
	publishIfChanged()
end

-- Tranche B : recolorer un objet posé (bâtiment ou téléski), 3 indices de palette 0..8 (0 = couleur d'origine).
-- Intention seulement : le serveur valide (palette, genre recolorable, propriétaire) et répond par ActionResult.
function BuildController.RequestPaint(id: number, c1: number, c2: number, c3: number): boolean
	if not CustomizeRules.IsValidColors(c1, c2, c3) or os.clock() < pendingUntil then
		return false
	end
	pendingUntil = os.clock() + PENDING_TIMEOUT
	Net.FireServer(Network.Names.BuildPaint, id, c1, c2, c3)
	return true
end

-- Attend profil et vallée, puis active le contexte Explore. Rappelée si la vallée change.
local function bindValley()
	local index = player:GetAttribute(ATTR.ValleyIndex)
	local loaded = player:GetAttribute(ATTR.DataState) == "Loaded"
	if typeof(index) ~= "number" or index < 1 or not loaded then
		return
	end
	if valley and valley.index == index then
		return
	end
	exitBuild()
	local current = loadValley(index)
	valley = current
	if current == nil then
		return
	end
	terrainParams.FilterDescendantsInstances = { Workspace.Terrain }
	current.station.ChildAdded:Connect(function()
		task.defer(refreshPlacedCache)
	end)
	current.station.ChildRemoved:Connect(function()
		task.defer(refreshPlacedCache)
	end)
	refreshPlacedCache()
	InputController.SetContext("Explore", true)
	publishIfChanged()
end

function BuildController.Start()
	connectActions()
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	player:GetAttributeChangedSignal(ATTR.ValleyIndex):Connect(function()
		task.spawn(bindValley)
	end)
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(function()
		task.spawn(bindValley)
	end)
	player.CharacterAdded:Connect(function()
		-- Nouveau personnage (réapparition) : ses valeurs de déplacement sont neuves.
		savedHumanoid = nil
		if (mode == "Build" and usingBuildCamera) or menuOpen then
			freezeCharacter(true)
		end
	end)
	task.spawn(bindValley)
end

return BuildController
