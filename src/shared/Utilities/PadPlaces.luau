--!strict
-- PadPlaces : position PURE de la plaque de chaque bouton du Réveil, tirée de la position réelle de l'objet qu'elle achète (décision du créateur après son test PS5 du 2026-12-07). Propriétaire : lead-luau-developer.
--
-- Règle (aucune coordonnée de plaque en dur : tout vient du gabarit, Config/ValleyTemplate, Config/Heritage, World) :
-- - "On" : la plaque est À L'EMPLACEMENT de l'objet qu'elle fait sortir de la neige (piste : pied du tracé conseillé ;
--   téléski : gare aval conseillée ; location / garage : point `plaque` de l'emplacement ; décors : leur place
--   Spots.<spot>). `exit` / `clear` : avant la pose, tout personnage à moins de `clear` mètres de la plaque est déplacé
--   à `exit` (PadService) ; bâtiments sur emplacement : c'est ConstructionService qui dégage l'emplacement (§5.2 pt 8).
-- - "Front" : amélioration sans bâtiment neuf (pastilles, niveaux, embauches, réparation de la buvette, dameuse,
--   façade de la gare, carnet) : JUSTE DEVANT le bâtiment concerné, à `Gap` mètres de sa façade, décalée sur le côté
--   quand une file de clients occupe l'axe (guichet, location, buvette, téléski). Plusieurs plaques d'un même objet
--   visibles ensemble : cases voisines espacées de `SlotStep` mètres (case choisie une fois pour toutes par voie,
--   `slot`, jamais la même que les 2 boutons précédents du même objet dans la voie).
-- - Vieux panneaux de piste (hors du replat, sur le versant) : au pied du versant gauche, sur le fond plat, dans
--   l'axe des panneaux (jamais de plaque dans une pente).
-- - Carnet d'Émile : sur le quai de la gare historique, à côté de Marcel (CINEMATIQUE_OUVERTURE_V2 §2).
-- Contrôlé par tests/unit/PadPlaces.spec : plaques sur un sol plat, hors des emprises existantes, des allées et des
-- couloirs de pente ; jamais deux plaques visibles qui se chevauchent (tous les états atteignables du parcours).
-- Positions en MÈTRES dans le repère local de la vallée ; `rot` = cran 0..23 (comme les bâtiments).

local BuildGeometry = require(script.Parent.BuildGeometry)
local Buildings = require(script.Parent.Parent.Config.Buildings)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local EconomyRules = require(script.Parent.EconomyRules)
local Heritage = require(script.Parent.Parent.Config.Heritage)
local LiftRules = require(script.Parent.LiftRules)
local NewStartLayout = require(script.Parent.NewStartLayout)
local PadRules = require(script.Parent.PadRules)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)
local World = require(script.Parent.Parent.Config.World)

type PadSpec = Refonte.PadSpec
type ProgressionConfig = EconomyProgression.ProgressionConfig

export type PlaceMode = "On" | "Front"

export type PadPlace = {
	id: string, -- identifiant du bouton
	anchor: string, -- objet concerné (identifiant d'emplacement, de place Spots, "Slope", "TBar", "Cafe", ...)
	mode: PlaceMode,
	at: Vector2, -- MÈTRES : centre de la dalle
	rot: number, -- cran 0..23
	half: number, -- MÈTRES : demi-côté de la dalle (PadRules.Side du modèle)
	slot: number, -- case devant l'objet (0 pour "On")
	exit: Vector2?, -- MÈTRES : où déplacer un personnage avant que l'objet sorte de la neige
	clear: number?, -- MÈTRES : rayon autour de `at` dans lequel un personnage est déplacé
}

export type Options = {
	liftBottom: Vector2?, -- MÈTRES : gare aval du téléski du joueur (sinon gare aval conseillée du gabarit)
	config: ProgressionConfig?, -- boutons (tests) ; défaut Config/EconomyProgression
}

type Anchor = {
	rot: number,
	on: Vector2?, -- point "On" (nil : jamais de plaque sur l'objet)
	front: Vector2, -- case 0 "Front"
	step: Vector2, -- décalage entre deux cases
	exit: Vector2?,
	clear: number?,
}

local PadPlaces = {}

PadPlaces.Gap = 2 -- m entre la façade de l'objet et le bord de la plaque (> marge d'avatar des contrôles de pose)
PadPlaces.SlotStep = 4 -- m entre deux cases voisines (dalle de 3,2 m + 0,8 m)
PadPlaces.MaxSlots = 3 -- 3 plaques visibles au plus (PadRules.MaxShown)

local S = World.StudsPerMeter
local WORK_HALF = PadRules.Side.Work / 2 / S -- m : la plus grande dalle
local SIGN_HALF_DEPTH = 0.5 -- m : panneau d'accueil (poteau 0,6 m), CounterService
local DESK_HALF_DEPTH, DESK_HALF_WIDTH = 0.5, 1.5 -- m : comptoir 3 × 1 m, CounterService
local LIFT_STATION_HALF = 12 / 2 / S -- m : socle de la gare aval du téléski (TrackModels.StationSizes.Bottom = 12)
local EXIT_MARGIN = 0.8 -- m ajoutés à la marge d'avatar pour la sortie d'un décor
local ROT_EAST = 18 -- cran : façade vers +X (gare historique, pied du versant gauche)
local SIGN_FOOT_Z = 16 -- m : haut du fond plat sous les vieux panneaux (profil nul jusqu'à z = 40 - 20 de lissage)
-- Cible d'un bouton dont la plaque reste devant l'objet même si l'effet est une pose (la dameuse sort du garage).
local FRONT_TARGETS: { [string]: boolean } = table.freeze({ GroomerMachine = true })
-- Décalage latéral (m) de la case 0 devant un emplacement, quand une file de clients occupe l'axe de la façade.
local EMPLACEMENT_LATERAL: { [string]: number } = table.freeze({ Rental_A = 4 })

local function facade(rot: number): Vector2
	return ValleyTemplate.FacadeOf(rot)
end

-- Perpendiculaire à une façade, dans le plan local (sens des cases voisines, au signe près).
local function side(dir: Vector2): Vector2
	return Vector2.new(-dir.Y, dir.X)
end

-- Case 0 devant une façade : `halfDepth` = centre -> façade (m), `lateral` = décalage sur le côté (m).
local function frontOf(center: Vector2, rot: number, halfDepth: number, lateral: number, stepSign: number): Anchor
	local out = facade(rot)
	local right = side(out)
	return {
		rot = rot,
		on = nil,
		front = center + out * (halfDepth + PadPlaces.Gap + WORK_HALF) + right * lateral,
		step = right * (PadPlaces.SlotStep * stepSign),
	}
end

-- ===== Gare aval conseillée du gabarit (même calcul que le bouton OpenTBar : LiftRules.Suggest) =====

local templateBottom: Vector2? = nil
local templateTop: Vector2? = nil

function PadPlaces.TemplateLiftBottom(): Vector2
	-- Nouveau début (lot 1) : ligne FIXE de Config/NewStart (gare aval sur l'axe), au lieu de LiftRules.Suggest.
	local fixedBottom = NewStartLayout.LiftLine()
	if fixedBottom then
		return fixedBottom
	end
	local cached = templateBottom
	if cached then
		return cached
	end
	local scaled = ValleyTemplate.Scaled(S)
	local zones: { BuildGeometry.Zone } = {}
	local liftMinX = math.huge
	for _, zone in scaled.zones do
		if zone.kind == "Lift" then
			table.insert(zones, { center = zone.center, half = zone.size / 2, yaw = 0 })
		end
	end
	for _, zone in ValleyTemplate.Zones do
		if zone.kind == "Lift" and zone.min.X > 0 then
			liftMinX = math.min(liftMinX, zone.min.X)
		end
	end
	local guide = World.GuideSlope -- drapeau éteint seulement (la ligne fixe du nouveau début est rendue plus haut)
	local ok, bottom, top = pcall(function(): (Vector2?, Vector2?)
		local b, t = LiftRules.Suggest({
			zones = zones,
			liftCount = 0,
			slopes = { { points = guide } },
			heightAt = ValleyTemplate.HeightFn(S),
			balance = nil,
			allowSwap = true,
			checkReach = false,
		}, guide[1], guide[#guide])
		return b, t
	end)
	local guideEnd = ValleyTemplate.GuideSlope[#ValleyTemplate.GuideSlope]
	local result = if ok and bottom then bottom / S else Vector2.new(liftMinX + 2, guideEnd.Y)
	templateBottom = result
	templateTop = if ok and top then top / S else nil
	return result
end

-- Ligne conseillée du téléski du gabarit (gare aval, gare amont), en MÈTRES ; gare amont nil si le calcul échoue.
-- Sert aux contrôles d'emprise du téléski de Steve restauré (tests/unit/HeritageLift.spec).
function PadPlaces.TemplateLiftLine(): (Vector2, Vector2?)
	local fixedBottom, fixedTop = NewStartLayout.LiftLine()
	if fixedBottom then
		return fixedBottom, fixedTop
	end
	local bottom = PadPlaces.TemplateLiftBottom()
	return bottom, templateTop
end

-- ===== Objets =====

-- Objet concerné par un bouton (nil : bouton inconnu du gabarit, signalé par les tests).
function PadPlaces.AnchorOf(spec: PadSpec): string?
	local target = spec.target or ""
	if spec.effect == "Notebook" then
		return "Quay"
	elseif spec.effect == "Hire" or spec.effect == "Renfort" then
		return "Counter"
	elseif target == "Slope" or target == "TBar" then
		return target
	elseif NewStartLayout.Emplacement(spec.spot) ~= nil then
		return spec.spot
	elseif target == "Cafe" then
		return "Cafe"
	elseif NewStartLayout.Spots()[spec.spot] ~= nil then
		return spec.spot
	end
	local vestige = Heritage.Specs[spec.spot]
	if vestige then
		return if vestige.role == "TrailSign" then "SignFoot" else spec.spot
	end
	return nil
end

-- Sortie d'un décor posé à sa place : devant lui, au-delà de son emprise et de la marge d'avatar.
local function decorExit(spec: PadSpec, at: Vector2, rot: number): (Vector2?, number?)
	local target = spec.target or ""
	local kind = EconomyRules.PadKindAlias[target] or target
	local building = Buildings.Specs[kind]
	if building == nil then
		return nil, nil -- rien de solide n'est posé (fanions, vestiges)
	end
	local radius = building.footprint.Magnitude / 2 / S + World.AvatarClearance / S + EXIT_MARGIN
	return at + facade(rot) * radius, radius
end

-- Cache par état du nouveau début (les places du guichet, du panneau et du café changent avec lui).
local anchorsOld: { [string]: Anchor } = {}
local anchorsNew: { [string]: Anchor } = {}

local function anchorOf(name: string, spec: PadSpec, liftBottom: Vector2?): Anchor?
	if name == "TBar" then
		-- Gare aval : plaque d'ouverture dessus ; pastilles devant, décalées à droite de la file (axe de la ligne).
		local bottom = liftBottom or PadPlaces.TemplateLiftBottom()
		return {
			rot = 0,
			on = bottom,
			front = bottom + Vector2.new(7, -4),
			step = Vector2.new(PadPlaces.SlotStep, 0),
			exit = bottom + Vector2.new(0, -(LIFT_STATION_HALF + WORK_HALF + 1)),
			clear = LIFT_STATION_HALF * math.sqrt(2) + 0.5,
		}
	end
	local anchors = if NewStartLayout.IsOn() then anchorsNew else anchorsOld
	local cached = anchors[name]
	if cached then
		return cached
	end
	local anchor: Anchor? = nil
	local emplacement = NewStartLayout.Emplacement(name) -- lot 4 : Rental_N, Shop_N (drapeau allumé)
	local spots = NewStartLayout.Spots()
	if name == "Slope" then
		local guide = NewStartLayout.GuideSlope()
		local foot = guide[#guide] -- pied du tracé conseillé (nouveau début : (4 ; 8))
		local slope = frontOf(foot, 0, 0, 0, 1)
		slope.on = foot
		anchor = slope
	elseif emplacement then
		local center = Vector2.new(emplacement.x, emplacement.z)
		local halfDepth = emplacement.size.Y / 2 / ValleyTemplate.SpotStudsPerMeter
		local building = frontOf(center, emplacement.rot, halfDepth, EMPLACEMENT_LATERAL[name] or 0, 1)
		building.on = emplacement.plaque -- avatars dégagés par ConstructionService (sortie de l'emplacement)
		anchor = building
	elseif name == "Counter" then
		local spot = spots.Counter
		-- File du guichet dans l'axe : plaques à droite du comptoir.
		local lateral = DESK_HALF_WIDTH + 1 + WORK_HALF
		anchor = frontOf(Vector2.new(spot.x, spot.z), spot.rot, DESK_HALF_DEPTH, lateral, 1)
	elseif name == "WelcomeSign" then
		local spot = spots.WelcomeSign
		-- Cases suivantes vers la gauche : loin de l'allée d'entrée des visiteurs (A1).
		anchor = frontOf(Vector2.new(spot.x, spot.z), spot.rot, SIGN_HALF_DEPTH, 0, -1)
	elseif name == "Cafe" then
		local buvette = NewStartLayout.HeritageSpec("Buvette") or Heritage.Specs.Buvette
		local halfDepth = buvette.size.Y / 2 / S
		local halfWidth = buvette.size.X / 2 / S
		local repair = buvette.repair
		-- File de la buvette dans l'axe et départ de l'allée A4 : plaques à droite, au coin de la façade. Nouveau
		-- début : café au cran 6, façade vers la place (cran de la réparation ; 0 drapeau éteint).
		local rot = if repair then repair.rot else 0
		anchor = frontOf(Vector2.new(buvette.x, buvette.z), rot, halfDepth, halfWidth + 0.2, 1)
	elseif name == "OldStation" or name == "Quay" then
		local gare = Heritage.Specs.OldStation
		local center = Vector2.new(gare.x, gare.z)
		local halfDepth = gare.size.X / 2 / S -- façade du rideau vers +X (OpeningScene : quai côté +X)
		local base = frontOf(center, ROT_EAST, halfDepth, 0, 1)
		if name == "Quay" then
			-- Quai, à côté de Marcel (OpeningScene : 6 m sur le côté du rideau) : une seule case.
			anchor = {
				rot = ROT_EAST,
				on = nil,
				front = base.front - side(facade(ROT_EAST)) * 5.5,
				step = Vector2.zero,
			}
		else
			anchor = base
		end
	elseif name == "SignFoot" then
		-- Pied du versant gauche (hors des couloirs de piste et de remontée, fond plat), dans l'axe des panneaux.
		local signX = math.huge
		for _, id in Heritage.Order do
			local vestige = Heritage.Specs[id]
			if vestige.role == "TrailSign" and vestige.x < 0 then
				signX = math.min(signX, vestige.x)
			end
		end
		local zonesMinX = math.huge
		for _, zone in ValleyTemplate.Zones do
			zonesMinX = math.min(zonesMinX, zone.min.X)
		end
		local flatEdge = zonesMinX - ValleyTemplate.FlatMargin -- bord du fond plat sans bruit
		local x = math.max(signX, flatEdge + WORK_HALF)
		anchor = {
			rot = ROT_EAST,
			on = nil,
			front = Vector2.new(x, SIGN_FOOT_Z),
			step = Vector2.new(0, -PadPlaces.SlotStep),
		}
	else
		local spot = spots[name]
		if spot then
			local at = Vector2.new(spot.x, spot.z)
			local decor = frontOf(at, spot.rot, 0, 0, 1)
			decor.on = at
			decor.exit, decor.clear = decorExit(spec, at, spot.rot)
			anchor = decor
		end
	end
	if anchor and anchor.exit == nil then
		anchors[name] = anchor -- (les décors dépendent du genre du bouton : non gardés)
	end
	return anchor
end

local function modeOf(spec: PadSpec, anchor: Anchor): PlaceMode
	local effect = spec.effect
	if (effect == "Build" or effect == "Decor") and anchor.on ~= nil and not FRONT_TARGETS[spec.target or ""] then
		return "On"
	end
	return "Front"
end

-- ===== Cases devant un même objet =====

local defaultSlots: { [string]: number }? = nil

-- Case de chaque bouton "Front" : par voie, la plus petite case libre parmi celles des 2 boutons précédents de la
-- voie devant le même objet (3 plaques visibles au plus, et celles d'un même objet sont consécutives dans leur voie).
local function slotsFor(config: ProgressionConfig): { [string]: number }
	local slots: { [string]: number } = {}
	local lanes: { [string]: { PadSpec } } = {}
	for _, spec in config.Pads do
		local list = lanes[spec.lane]
		if list == nil then
			list = {}
			lanes[spec.lane] = list
		end
		table.insert(list, spec)
	end
	for _, list in lanes do
		for index, spec in list do
			local name = PadPlaces.AnchorOf(spec)
			local anchor = if name then anchorOf(name, spec, nil) else nil
			if name == nil or anchor == nil or modeOf(spec, anchor) == "On" then
				slots[spec.id] = 0
				continue
			end
			local used: { [number]: boolean } = {}
			for back = math.max(1, index - (PadPlaces.MaxSlots - 1)), index - 1 do
				local other = list[back]
				if PadPlaces.AnchorOf(other) == name then
					local otherAnchor = anchorOf(name, other, nil)
					if otherAnchor and modeOf(other, otherAnchor) == "Front" then
						used[slots[other.id]] = true
					end
				end
			end
			local slot = 0
			while used[slot] do
				slot += 1
			end
			slots[spec.id] = slot
		end
	end
	return slots
end

local function slotOf(spec: PadSpec, config: ProgressionConfig?): number
	if config ~= nil and config ~= EconomyProgression then
		return slotsFor(config)[spec.id] or 0
	end
	local slots = defaultSlots
	if slots == nil then
		slots = slotsFor(EconomyProgression)
		defaultSlots = slots
	end
	return (slots :: { [string]: number })[spec.id] or 0
end

-- ===== API =====

-- Place de la plaque d'un bouton (nil : objet introuvable dans le gabarit).
function PadPlaces.Place(spec: PadSpec, options: Options?): PadPlace?
	local name = PadPlaces.AnchorOf(spec)
	if name == nil then
		return nil
	end
	local anchor = anchorOf(name, spec, if options then options.liftBottom else nil)
	if anchor == nil then
		return nil
	end
	local mode = modeOf(spec, anchor)
	local slot = if mode == "On" then 0 else slotOf(spec, if options then options.config else nil)
	local at = if mode == "On" then anchor.on :: Vector2 else anchor.front + anchor.step * slot
	local exit = if mode == "On" then anchor.exit else nil
	local clear = if mode == "On" then anchor.clear else nil
	-- Nouveau début (lot 1) : plaque « Ouvrir la piste » devant l'apparition, plaques de l'arche au pied du pilier côté
	-- -X (cases suivantes vers -X, loin du passage). Rien d'autre ne bouge ; drapeau éteint : nil.
	local forced = NewStartLayout.PadAt(spec.id, spec.target)
	if forced then
		at = forced + Vector2.new(-PadPlaces.SlotStep, 0) * slot
		exit, clear = nil, nil
	end
	return {
		id = spec.id,
		anchor = name,
		mode = mode,
		at = at,
		rot = anchor.rot,
		half = PadRules.Side[PadRules.ModelKind(spec)] / 2 / S,
		slot = slot,
		exit = exit,
		clear = clear,
	}
end

-- DEC-056 (plaques d'apparence, Utilities/LookRules) : case `slot` devant un objet nommé, sans bouton du Réveil :
-- installation fixe ("Counter", "WelcomeSign"), buvette ("Cafe"), remontée ("TBar" : `liftBottom` en mètres) ou
-- emplacement de Config/ValleyTemplate.Emplacements. `half` : demi-côté de la dalle (m). nil pour tout autre nom
-- (les places de décor du Réveil dépendent du genre du bouton : jamais lues ici).
local FRONT_SPEC: PadSpec = table.freeze({
	id = "",
	lane = "Small",
	price = 0,
	effect = "Step",
	spot = "",
	holdSeconds = 0,
}) :: any

function PadPlaces.FrontOf(name: string, slot: number, half: number, liftBottom: Vector2?): PadPlace?
	local known = name == "Counter"
		or name == "WelcomeSign"
		or name == "Cafe"
		or name == "TBar"
		or NewStartLayout.Emplacement(name) ~= nil
	if not known then
		return nil
	end
	local anchor = anchorOf(name, FRONT_SPEC, liftBottom)
	if anchor == nil then
		return nil
	end
	local index = math.max(0, math.floor(slot))
	return {
		id = "",
		anchor = name,
		mode = "Front",
		at = anchor.front + anchor.step * index,
		rot = anchor.rot,
		half = half,
		slot = index,
	}
end

-- Centre de la plaque en STUDS (plan local) : ce que PadService pose et mesure (portée).
function PadPlaces.Studs(place: PadPlace): Vector2
	return place.at * S
end

return table.freeze(PadPlaces)
