--!strict
-- NewStartLayout : source UNIQUE des positions du front de neige quand le nouveau début est allumé (lot 1, DEC-137) : apparition, guichet, tapis, arche (ancien panneau d'accueil), entrée et sortie des visiteurs (arrêt de la navette), allées, piste conseillée, zones Lift, ligne fixe du téléski, café déplacé, décors de l'arbre qui suivent leur objet. Propriétaire : lead-luau-developer.
--
-- Règle absolue (DEC-137 point 9) : drapeau ÉTEINT = chaque fonction renvoie EXACTEMENT la valeur d'aujourd'hui
-- (Config/ValleyTemplate, Config/Heritage, Config/SkillVisuals) : rien ne change pour le joueur ni pour les profils
-- existants. Allumé = valeurs de Config/NewStart.
--
-- Allumé si Config/Features.NewStart (ALLUMÉ depuis le 2026-12-11), sauf en Studio si l'attribut ReplicatedStorage
-- « MET_NewStart » est un booléen : il décide alors pour la session (true allume, false éteint). Posé par le SERVEUR
-- (MET_Debug « NewStart », store _DEV), répliqué aux clients, jamais sauvegardé (il disparaît à la fin du Play). Hors
-- Studio, l'attribut est ignoré (un client ne peut rien changer : il ne toucherait de toute façon que son propre
-- affichage). Les specs forcent l'état par SetTestOverride (RunAll : ancien début comme base ;
-- NewStart.spec force true dans ses tests).
--
-- Lecture À CHAQUE APPEL (pas de valeur figée au chargement) : la dérogation Studio peut s'allumer en cours de Play.
-- Aucun service, aucune Remote ; Vector2 seulement (testable sans Instance hors de la lecture de l'attribut).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BuildGeometry = require(script.Parent.BuildGeometry)
local Features = require(script.Parent.Parent.Config.Features)
local Heritage = require(script.Parent.Parent.Config.Heritage)
local NewStart = require(script.Parent.Parent.Config.NewStart)
local NewStartTypes = require(script.Parent.Parent.Types.NewStart)
local Spots = require(script.Parent.Parent.Types.Spots)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)

type Spot = ValleyTemplate.Spot
type ZoneSpec = ValleyTemplate.ZoneSpec
type VestigeSpec = Heritage.VestigeSpec

local NewStartLayout = {}

NewStartLayout.Attribute = "MET_NewStart" -- attribut de ReplicatedStorage (Studio : MET_Debug « NewStart »)

local LAYOUT = NewStart.Layout
local testOverride: boolean? = nil

-- ===== État =====

function NewStartLayout.IsOn(): boolean
	local forced = testOverride
	if forced ~= nil then
		return forced
	end
	-- 2026-12-11 (drapeau allumé par défaut) : en Studio, l'attribut vaut dans LES DEUX SENS (true allume, false éteint
	-- pour la session : retour à l'ancien début pour un ancien profil) ; absent : la Config décide.
	if RunService:IsStudio() then
		local session = ReplicatedStorage:GetAttribute(NewStartLayout.Attribute)
		if typeof(session) == "boolean" then
			return session
		end
	end
	return Features.NewStart
end

-- Specs seulement : force l'état (nil = retour à la règle normale).
function NewStartLayout.SetTestOverride(on: boolean?)
	testOverride = on
end

-- Specs seulement : dérogation en cours (nil = règle normale), pour la rendre après un test.
function NewStartLayout.GetTestOverride(): boolean?
	return testOverride
end

-- ===== Valeurs (mètres du repère local de la vallée) =====

function NewStartLayout.Spawn(): Vector2
	return if NewStartLayout.IsOn() then LAYOUT.spawn else ValleyTemplate.Spawn
end

-- Regard de l'apparition (plan local, vecteur unitaire) : nil = regard de la pièce Spawn de la carte (aujourd'hui).
function NewStartLayout.SpawnLook(): Vector2?
	if not NewStartLayout.IsOn() then
		return nil
	end
	local yaw = math.rad(LAYOUT.spawnYawDeg)
	return Vector2.new(math.sin(yaw), math.cos(yaw)) -- 0° = +Z
end

local function spot(at: Vector2, rot: number): Spot
	return table.freeze({ x = at.X, z = at.Y, rot = rot })
end

local NEW_SPOTS: { [string]: Spot } = (function()
	local out: { [string]: Spot } = table.clone(ValleyTemplate.Spots)
	out.Counter = spot(LAYOUT.counter.center, LAYOUT.counter.rot)
	out.CounterMat = spot(LAYOUT.counterMat, LAYOUT.counter.rot)
	out.WelcomeSign = spot(LAYOUT.arch.center, LAYOUT.arch.rot) -- l'arche prend la place du panneau d'accueil
	return table.freeze(out)
end)()

-- Places fixes du Réveil (mêmes clés que ValleyTemplate.Spots) : guichet, tapis et panneau d'accueil (= arche) déplacés.
function NewStartLayout.Spots(): { [string]: Spot }
	return if NewStartLayout.IsOn() then NEW_SPOTS else ValleyTemplate.Spots
end

-- Test du 16/12 (Mathis : « Dégager » proposé sur un portique invisible) : vestige d'Émile non posé au nouveau début
-- (Layout.disabledHeritage, ex. le portique StationSign remplacé par l'arche) ; jamais proposé à l'action.
function NewStartLayout.HeritageDisabled(id: string): boolean
	return NewStartLayout.IsOn() and table.find(LAYOUT.disabledHeritage, id) ~= nil
end

function NewStartLayout.Spot(name: string): Spot?
	return NewStartLayout.Spots()[name]
end

function NewStartLayout.VisitorEntrance(): Vector2
	return if NewStartLayout.IsOn() then LAYOUT.shuttleStop.dropOff else ValleyTemplate.VisitorEntrance
end

function NewStartLayout.VisitorExit(): Vector2
	return if NewStartLayout.IsOn() then LAYOUT.shuttleStop.pickUp else ValleyTemplate.VisitorExit
end

-- Test PS5 du 2026-12-11 (passants dans le grand sapin) : obstacles ronds que la marche des visiteurs contourne
-- (mètres : grand sapin et feu de camp de la place) et marge en plus de leur rayon. Drapeau éteint : nil (inchangé).
function NewStartLayout.WalkObstacles(): ({ { center: Vector2, radius: number } }?, number)
	if not NewStartLayout.IsOn() then
		return nil, 0
	end
	return { LAYOUT.plazaTree, LAYOUT.campfire }, NewStart.VisitorClearanceMeters
end

function NewStartLayout.Alleys(): { Spots.Alley }
	return if NewStartLayout.IsOn() then LAYOUT.alleys else ValleyTemplate.Alleys
end

function NewStartLayout.AlleyHalfWidth(id: string): number
	if NewStartLayout.IsOn() then
		return NewStart.AlleyHalfWidths[id] or ValleyTemplate.AlleyHalfWidth
	end
	return ValleyTemplate.AlleyHalfWidth
end

function NewStartLayout.GuideSlope(): { Vector2 }
	return if NewStartLayout.IsOn() then LAYOUT.guideSlope else ValleyTemplate.GuideSlope
end

local function scaled(points: { Vector2 }, s: number): { Vector2 }
	local out = table.create(#points)
	for index, point in points do
		out[index] = point * s
	end
	return table.freeze(out)
end
local GUIDE_STUDS_OLD: { [number]: { Vector2 } } = {}
local GUIDE_STUDS_NEW: { [number]: { Vector2 } } = {}

-- Piste conseillée en STUDS du plan local (comme World.GuideSlope), du haut vers le bas.
function NewStartLayout.GuideSlopeStuds(s: number): { Vector2 }
	local on = NewStartLayout.IsOn()
	local cache = if on then GUIDE_STUDS_NEW else GUIDE_STUDS_OLD
	local found = cache[s]
	if found == nil then
		found = scaled(if on then LAYOUT.guideSlope else ValleyTemplate.GuideSlope, s)
		cache[s] = found
	end
	return found
end

-- Zones du gabarit (mètres), avec les zones Lift du nouveau début (élargie et ajoutée) quand il est allumé. Les zones
-- ACTUELLES restent incluses : une ligne de téléski déjà posée par un ancien profil reste valide.
local NEW_ZONES: { ZoneSpec } = (function()
	local out: { ZoneSpec } = {}
	for _, zone in ValleyTemplate.Zones do
		table.insert(out, zone)
	end
	for _, patch in LAYOUT.zonePatches do
		table.insert(out, table.freeze({ kind = patch.kind, min = patch.min, max = patch.max }))
	end
	return table.freeze(out)
end)()

function NewStartLayout.Zones(): { ZoneSpec }
	return if NewStartLayout.IsOn() then NEW_ZONES else ValleyTemplate.Zones
end

-- Zones AJOUTÉES (mètres) quand le nouveau début est allumé (vide sinon) : ValleyService les ajoute en mémoire aux
-- zones lues dans la carte (aucune régénération, aucune Part créée).
function NewStartLayout.ExtraZones(): { ZoneSpec }
	if not NewStartLayout.IsOn() then
		return {}
	end
	local out: { ZoneSpec } = {}
	for _, patch in LAYOUT.zonePatches do
		table.insert(out, { kind = patch.kind, min = patch.min, max = patch.max })
	end
	return out
end

-- Zone du plan local en STUDS (forme de BuildGeometry, sans rotation) d'un rectangle en mètres.
function NewStartLayout.ZoneStuds(zone: ZoneSpec, s: number): BuildGeometry.Zone
	local min, max = zone.min * s, zone.max * s
	return { center = (min + max) / 2, half = (max - min) / 2, yaw = 0 }
end

-- Ligne FIXE du téléski d'un nouveau départ (mètres) ; nil drapeau éteint (LiftRules.Suggest, comme aujourd'hui).
function NewStartLayout.LiftLine(): (Vector2?, Vector2?)
	if not NewStartLayout.IsOn() then
		return nil, nil
	end
	return LAYOUT.liftLine.bottom, LAYOUT.liftLine.top
end

-- DEC-145 : gare aval de la ligne fixe (plan local, STUDS) : où la réparation du téléski est proposée avant qu'il
-- existe. nil drapeau éteint.
function NewStartLayout.LiftBottomStuds(studsPerMeter: number): Vector2?
	local bottom = NewStartLayout.LiftLine()
	return if bottom then bottom * studsPerMeter else nil
end

function NewStartLayout.IsSpotDisabled(id: string): boolean
	return NewStartLayout.IsOn() and table.find(LAYOUT.disabledSpots, id) ~= nil
end

-- ===== Lot 4 : emplacements ajoutés (Config/NewStart.Emplacements : Rental_N, Shop_N) =====
-- Même calcul que le gabarit (Config/ValleyTemplate) : plaque à 4 studs du bord de façade, sortie 3 m devant.
local PLAQUE_HALF_STUDS = 4
local EXIT_METERS = 3
NewStartLayout.WorkPlateStuds = 8 -- côté de la dalle de chantier (= PadRules.Side.Work, sans require : pas de boucle)

local function extraSpot(spec: NewStartTypes.ExtraEmplacement): Spots.SpotSpec
	local spm = ValleyTemplate.SpotStudsPerMeter
	local facade = ValleyTemplate.FacadeOf(spec.rot)
	local halfDepth = spec.size.Y / 2 / spm
	local ahead = spec.plaqueAhead
	if ahead ~= nil then
		-- Plaque sortie de l'emprise, devant la façade (dalle de chantier, PadRules.Side.Work ; NewStart.spec vérifie
		-- l'égalité) ; sortie au-delà.
		local plateHalf = NewStartLayout.WorkPlateStuds / 2 / spm
		return table.freeze({
			id = spec.id,
			family = spec.family :: any,
			x = spec.at.X,
			z = spec.at.Y,
			rot = spec.rot,
			size = spec.size,
			place = "Front" :: Spots.SpotPlace,
			plaque = spec.at + facade * (halfDepth + ahead + plateHalf),
			exit = spec.at + facade * (halfDepth + ahead + 2 * plateHalf + 1),
		})
	end
	return table.freeze({
		id = spec.id,
		family = spec.family :: any,
		x = spec.at.X,
		z = spec.at.Y,
		rot = spec.rot,
		size = spec.size,
		place = "Front" :: Spots.SpotPlace,
		plaque = spec.at + facade * (halfDepth - PLAQUE_HALF_STUDS / spm),
		exit = spec.at + facade * (halfDepth + EXIT_METERS),
	})
end

local EXTRA_SPOTS: { [string]: Spots.SpotSpec } = {}
local NEW_SPOT_LIST: { Spots.SpotSpec } = table.clone(ValleyTemplate.EmplacementList)
for _, spec in NewStart.Emplacements do
	local built = extraSpot(spec)
	EXTRA_SPOTS[spec.id] = built
	table.insert(NEW_SPOT_LIST, built)
end
table.freeze(EXTRA_SPOTS)
table.freeze(NEW_SPOT_LIST)

-- Emplacement par identifiant : les emplacements ajoutés quand le nouveau début est allumé, sinon le gabarit seul
-- (drapeau éteint : exactement ValleyTemplate.Emplacements[id]).
function NewStartLayout.Emplacement(id: unknown): Spots.SpotSpec?
	if typeof(id) ~= "string" then
		return nil
	end
	if NewStartLayout.IsOn() then
		local extra = EXTRA_SPOTS[id]
		if extra then
			return extra
		end
	end
	return ValleyTemplate.Emplacements[id]
end

-- Liste ordonnée des emplacements (gabarit, puis les ajoutés quand le nouveau début est allumé).
function NewStartLayout.EmplacementList(): { Spots.SpotSpec }
	return if NewStartLayout.IsOn() then NEW_SPOT_LIST else ValleyTemplate.EmplacementList
end

-- Genre RÉSERVÉ par un emplacement ajouté (Shop_N : buvette de la place), nil sinon ou drapeau éteint : le
-- rattachement des anciens bâtiments (SpotRules.Reconcile) n'y pose jamais un autre genre.
function NewStartLayout.SpotReservedKind(spotId: unknown): string?
	if not NewStartLayout.IsOn() or typeof(spotId) ~= "string" then
		return nil
	end
	local model = NewStart.SpotModels[spotId]
	return if model then model.kind else nil
end

-- Modèle de l'Art propre à un emplacement ajouté (buvette de la place), nil sinon ou drapeau éteint.
function NewStartLayout.SpotModel(spotId: unknown, kind: string): string?
	if not NewStartLayout.IsOn() or typeof(spotId) ~= "string" then
		return nil
	end
	local model = NewStart.SpotModels[spotId]
	return if model and model.kind == kind then model.asset else nil
end

-- ===== Vestiges d'Émile déplacés =====

local MOVED_HERITAGE: { [string]: VestigeSpec } = (function()
	local out: { [string]: VestigeSpec } = {}
	for id, move in NewStart.Heritage do
		local base = Heritage.Specs[id]
		if base then
			local copy = table.clone(base)
			copy.x = move.x
			copy.z = move.z
			copy.rotDeg = move.rotDeg
			local repair = base.repair
			if repair then
				local fixed = table.clone(repair)
				fixed.rot = move.repairRot
				copy.repair = table.freeze(fixed)
			end
			out[id] = table.freeze(copy)
		end
	end
	return table.freeze(out)
end)()

-- Fiche d'un vestige à SA place (déplacée par le nouveau début, sinon Config/Heritage) ; nil si inconnu.
function NewStartLayout.HeritageSpec(id: string): VestigeSpec?
	if NewStartLayout.IsOn() then
		local moved = MOVED_HERITAGE[id]
		if moved then
			return moved
		end
	end
	return Heritage.Specs[id]
end

-- ===== Décors fixes de l'arbre (Config/SkillVisuals, ancrage "Fixed") =====

-- Place d'un décor fixe : (point en mètres, yaw ajouté en radians). Drapeau éteint : inchangé.
function NewStartLayout.ShiftFixed(at: Vector2): (Vector2, number)
	if not NewStartLayout.IsOn() then
		return at, 0
	end
	for _, shift in NewStart.VisualShifts do
		local offset = at - shift.from
		if offset.Magnitude <= shift.radius then
			local yaw = BuildGeometry.YawOf(shift.turnSteps)
			return shift.to + BuildGeometry.Rotate(offset, yaw), yaw
		end
	end
	return at, 0
end

-- ===== Plaques =====

-- Place forcée d'une plaque du début (mètres) : OpenSlope devant l'apparition ; plaques de l'arche (cible
-- WelcomeSign) au pied du pilier côté -X. nil = règle de Utilities/PadPlaces (aujourd'hui).
function NewStartLayout.PadAt(padId: string, target: string?): Vector2?
	if not NewStartLayout.IsOn() then
		return nil
	end
	if padId == "OpenSlope" then
		return LAYOUT.openSlopePad
	elseif target == "WelcomeSign" then
		return LAYOUT.skiersPad
	end
	return nil
end

-- ===== Lot 11 : chalet dans l'arbre (Config/NewStart.TreeChalet) =====

local TREE = NewStart.TreeChalet

-- Emplacement recalculé : centre et cran de la Config, emprise 47 × 47 ; plaque et sortie gardent le RETRAIT de
-- l'emplacement d'origine (ValleyTemplate) par rapport au bord de façade, reporté sur la nouvelle demi-profondeur.
local function treeSpot(site: NewStartTypes.TreeSite): Spots.SpotSpec?
	local base = ValleyTemplate.Emplacements[site.id]
	if base == nil then
		return nil
	end
	local spm = ValleyTemplate.SpotStudsPerMeter
	local oldCenter = Vector2.new(base.x, base.z)
	local grow = (TREE.sizeStuds.Y - base.size.Y) / 2 / spm
	local plaqueDistance = (base.plaque - oldCenter).Magnitude + grow
	local exitDistance = (base.exit - oldCenter).Magnitude + grow
	local facade = ValleyTemplate.FacadeOf(site.rot)
	local center = Vector2.new(site.x, site.z)
	return table.freeze({
		id = base.id,
		family = base.family,
		x = site.x,
		z = site.z,
		rot = site.rot,
		size = TREE.sizeStuds,
		place = base.place,
		plaque = center + facade * plaqueDistance,
		exit = center + facade * exitDistance,
	})
end

local TREE_SPOTS: { [string]: Spots.SpotSpec } = {}
for _, site in TREE.sites do
	local built = treeSpot(site)
	if built then
		TREE_SPOTS[site.id] = built
	end
end
table.freeze(TREE_SPOTS)

-- Emplacement du chalet dans l'arbre qui remplace `id` (Treehouse_A/B/C), drapeau allumé ; nil sinon (emplacement
-- d'aujourd'hui, ValleyTemplate.Emplacements).
function NewStartLayout.TreeSpot(id: string): Spots.SpotSpec?
	if not NewStartLayout.IsOn() then
		return nil
	end
	return TREE_SPOTS[id]
end

-- Site du chalet par rang (1 = A, 2 = B, 3 = C) ; nil drapeau éteint ou rang inconnu.
function NewStartLayout.TreeSite(rank: number): NewStartTypes.TreeSite?
	if not NewStartLayout.IsOn() then
		return nil
	end
	return TREE.sites[rank]
end

-- Sites proposés à l'achat (rangs) : nil drapeau éteint (tous les sites de V1Look).
function NewStartLayout.TreeOffered(): { number }?
	return if NewStartLayout.IsOn() then TREE.offered else nil
end

-- Plan complet (lecture ; specs, contrôleurs du nouveau début).
function NewStartLayout.Layout(): NewStartTypes.NewStartLayout
	return LAYOUT
end

return table.freeze(NewStartLayout)
