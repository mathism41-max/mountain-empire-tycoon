--!strict
-- LookRules : règles PURES des paliers visuels achetés objet par objet (DEC-056) : cibles, clés de sauvegarde, version d'un objet, identifiants de plaque, plaques d'apparence proposées (les moins chères, 3 au plus), contrôle d'achat, place de la plaque devant l'objet, bonus de beauté. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (Vector2 seulement) : testé par tests/unit/Look.spec. Appliqué par LookService (serveur,
-- autorité) ; spécification : docs/design/PALIERS_VISUELS.md ; prix : Config/EconomyProgression.Looks.
--
-- Règles :
-- - Version d'un objet = 1 + pastilles de sa ligne "Look" (0..2) dans le champ `upgrades` ; 1 = blocs, 2 = bois et
--   détails, 3 = réaliste. Clé : "o<id>" (portée Object), sinon l'identifiant de la cible (Fixture, Genre). Un genre
--   sans cible (location : réaliste dès le départ) n'a pas de version (nil). DEC-058 : les PNJ (visiteurs, employés)
--   n'ont aucune version ni plaque (réalistes dès le départ, Config/Characters) ; aucune plaque « Look_Visitors_* » ni
--   « Look_Staff* » n'existe (identifiant refusé "Invalid" : cible inconnue).
-- - Voie de plaques « Look » : construite à partir des cibles, SANS toucher aux 43 boutons du Réveil (`Pads`).
--   Ouverte après le carnet d'Émile (phase effective "FreeBuild"), et OpenDelaySeconds après son achat (la
--   cinématique du carnet est finie). Une offre par objet (Object), par genre présent (Genre) et par installation fixe
--   (Fixture) : la version SUIVANTE seulement (jamais la 3 avant la 2), et seulement si le modèle de cette version est
--   importé ET branché (`available`, jamais un changement invisible).
-- - Plaques montrées (PALIERS_VISUELS v1.1) : les versions 2 restantes d'abord, puis les moins chères, puis
--   l'identifiant ; MaxShown au plus, sans chevauchement ; « Montrer » (clé épinglée) fait apparaître celle de l'objet
--   choisi à la place de la dernière.
-- - Identifiant de plaque : "Look_<cible>_<version>" ou "Look_<cible>_<version>_<id d'objet>" (portée Object) ; la
--   version y est écrite : un achat rejoué après coup est refusé "Owned", jamais transformé en achat de la version 3.
-- - Beauté : BeautyPerVersion points par version au-dessus de 1, au lieu de l'objet (Utilities/BeautyRules, une fois
--   par lieu et par clé pour un genre) ; les PNJ n'ont pas de versions, donc aucun bonus.

local BuildGeometry = require(script.Parent.BuildGeometry)
local Buildings = require(script.Parent.Parent.Config.Buildings)
local CustomizeRules = require(script.Parent.CustomizeRules)
local MultPrices = require(script.Parent.MultPrices)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Features = require(script.Parent.Parent.Config.Features)
local NewStartLayout = require(script.Parent.NewStartLayout)
local PadPlaces = require(script.Parent.PadPlaces)
local PadRules = require(script.Parent.PadRules)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local SpotRules = require(script.Parent.SpotRules)
local ValleyTemplate = require(script.Parent.Parent.Config.ValleyTemplate)
local World = require(script.Parent.Parent.Config.World)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type LookTargetSpec = Refonte.LookTargetSpec
type UpgradeData = Refonte.UpgradeData

-- Objet de la station vu par les règles (bâtiment ou remontée) : position en STUDS dans le repère local de la vallée
-- (remontée : gare aval), `turn` = cran fractionnaire (CustomizeRules.TurnOf ; 0 pour une remontée).
export type LookObject = { id: number, kind: string, x: number, z: number, turn: number, spot: string? }

export type OfferContext = {
	open: boolean, -- LookRules.IsOpen
	upgrades: UpgradeData,
	objects: { LookObject },
	-- Modèle de la version `version` de la cible importé et branché (serveur : LookRules.ModelAvailable + FindAsset).
	available: (target: LookTargetSpec, version: number) -> boolean,
	config: ProgressionConfig?,
}

export type LookOffer = {
	padId: string,
	target: LookTargetSpec,
	key: string, -- clé du champ `upgrades`
	version: number, -- version visée (2 ou 3)
	price: number, -- centimes (Config)
	objectId: number?, -- portée Object
	anchor: LookObject?, -- objet devant lequel la plaque est posée (Object : lui-même ; Genre : le plus ancien)
	ids: { number }, -- objets dont le modèle change, par identifiant croissant (Object : 1 ; Genre : tous)
}

-- Repère des plaques déjà choisies (chevauchement) : centre en mètres, demi-côté en mètres.
export type PlaceLike = { at: Vector2, half: number }

-- Élément de beauté (BeautyRules.Compute) : position en studs, points ; `key` compté une fois par lieu.
-- DEC-087 : `version` (2 ou 3) et `building` (vrai pour un objet ou une installation fixe, faux pour un genre de décor) :
-- « bâtiment du lieu » en version 2 / 3 demandé par les paliers Superbe et Carte postale (BeautyRules.PlaceVersions).
-- BEAUTE v0.2 (QA M5) : `target` = identifiant de la cible (bâtiments seulement), lu par Economy.Beauty.TierBuildings.
export type BeautyItem = {
	key: string,
	position: Vector2,
	points: number,
	version: number?,
	building: boolean?,
	target: string?,
}

local LookRules = {}

local DEFAULT = EconomyProgression
local S = World.StudsPerMeter

LookRules.Line = "Look" -- ligne sauvegardée dans `upgrades`
LookRules.MaxVersion = 3
-- DEC-185 : aspect final d'office (Config/Features.FinalLooks) ; les tests de DEC-056 l'éteignent (SetFinalLooks).
local finalLooks = Features.FinalLooks
LookRules.PadPrefix = "Look_"
-- Secondes après l'achat du carnet avant la 1re plaque d'apparence (cinématique du carnet : 8 s).
LookRules.OpenDelaySeconds = 10
-- Écart minimal (m) entre deux plaques d'apparence montrées (bords des dalles).
LookRules.PlateGap = 0.5

-- Lot V1 : modèles de l'Art des installations fixes, par version (nommage : version 3 = nom sans suffixe, version 2 =
-- « _Look2 », version 1 = « _Look1 »). Panneau d'accueil branché dans CounterService ; guichet : pas de version 2
-- (commandée), rien ici. 2026-12-10 : version 1 du panneau (rondins, kit du début) : modèle de départ, jamais vendue
-- sur une plaque (ModelAvailable : versions 2 et 3 seulement).
LookRules.FixtureAssets = table.freeze({
	WelcomeSign = table.freeze({
		[1] = table.freeze({ "Signage/MET_Sign_Welcome_A_Look1" }),
		[2] = table.freeze({ "Signage/MET_Sign_Welcome_A_Look2" }),
		[3] = table.freeze({ "Signage/MET_Sign_Welcome_A" }),
	}),
}) :: { [string]: { [number]: { string } } }

-- DEC-099 : modèles des remontées par version (kit du télésiège du lot H : gare aval de l'apparence ; LiftService
-- refait gares, pylônes et sièges ensemble, Config/ChairLift). Version 1 = « _Look1 » (blocs, DEC-077).
LookRules.LiftAssets = table.freeze({
	Chair = table.freeze({
		[2] = table.freeze({ "KitChair/MET_KitChair_StationBottom_A_Look2" }),
		[3] = table.freeze({ "KitChair/MET_KitChair_StationBottom_A" }),
	}),
}) :: { [string]: { [number]: { string } } }

local function looksOf(config: ProgressionConfig?): Refonte.LookConfig
	return (config or DEFAULT).Looks
end

function LookRules.Targets(config: ProgressionConfig?): { LookTargetSpec }
	return looksOf(config).Targets
end

function LookRules.Target(id: string, config: ProgressionConfig?): LookTargetSpec?
	for _, target in looksOf(config).Targets do
		if target.id == id then
			return target
		end
	end
	return nil
end

-- Cible Object ou Genre qui couvre ce genre d'objet (nil : pas de versions, ex. la location).
function LookRules.TargetOfKind(kind: string, config: ProgressionConfig?): LookTargetSpec?
	for _, target in looksOf(config).Targets do
		if (target.scope == "Object" or target.scope == "Genre") and table.find(target.kinds or {}, kind) ~= nil then
			return target
		end
	end
	return nil
end

-- Clé partagée (Genre) : jamais retirée du champ `upgrades` (jamais perdue, jamais remboursée). Les installations
-- fixes ("Counter", "WelcomeSign") sont déjà gardées par UpgradeRules.FixtureIds. DEC-058 : les anciennes clés des PNJ
-- ("Visitors", "Staff<Poste>") ne sont plus partagées : orphelines, retirées sans remboursement à la prochaine purge.
function LookRules.IsSharedKey(key: string, config: ProgressionConfig?): boolean
	local target = LookRules.Target(key, config)
	return target ~= nil and target.scope == "Genre"
end

-- Clé de sauvegarde : "o<id>" pour un objet, l'identifiant de la cible sinon ; nil si l'objet manque (Object).
function LookRules.SaveKey(target: LookTargetSpec, objectId: number?): string?
	if target.scope == "Object" then
		return if objectId ~= nil then `o{objectId}` else nil
	end
	return target.id
end

-- Pastilles « Look » achetées (0..MaxVersion − 1) sous une clé.
function LookRules.Count(upgrades: UpgradeData, key: string): number
	local lines = upgrades[key]
	local value = if lines then lines[LookRules.Line] else nil
	if typeof(value) ~= "number" or value ~= value then
		return 0
	end
	return math.clamp(math.floor(value), 0, LookRules.MaxVersion - 1)
end

-- Tests seulement : bascule le mode « aspect final » ; renvoie la valeur d'avant (à remettre en fin de test).
function LookRules.SetFinalLooks(on: boolean): boolean
	local before = finalLooks
	finalLooks = on
	return before
end

function LookRules.Version(upgrades: UpgradeData, key: string): number
	if finalLooks then
		return LookRules.MaxVersion -- DEC-185 : aspect final tout de suite
	end
	return 1 + LookRules.Count(upgrades, key)
end

-- Version du modèle d'un bâtiment (ou d'une remontée) de ce genre et de cet identifiant ; nil : genre sans versions.
function LookRules.BuildingVersion(upgrades: UpgradeData, kind: string, id: number, config: ProgressionConfig?): number?
	local target = LookRules.TargetOfKind(kind, config)
	if target == nil then
		return nil
	end
	local key = LookRules.SaveKey(target, id)
	return if key then LookRules.Version(upgrades, key) else 1
end

-- Objets d'une station sauvegardée (bâtiments, puis remontées à leur gare aval), vus par les règles. `skipBuildings` :
-- bâtiments ignorés (station en quarantaine de reconstruction).
function LookRules.ObjectsOf(station: any, skipBuildings: boolean?): { LookObject }
	local objects: { LookObject } = {}
	if typeof(station) ~= "table" then
		return objects
	end
	if skipBuildings ~= true then
		for _, record in station.buildings or {} do
			table.insert(objects, {
				id = record.id,
				kind = record.kind,
				x = record.x,
				z = record.z,
				turn = CustomizeRules.TurnOf(record),
				spot = record.spot,
			})
		end
	end
	for _, lift in station.lifts or {} do
		table.insert(objects, { id = lift.id, kind = lift.kind, x = lift.bottom.X, z = lift.bottom.Y, turn = 0 })
	end
	return objects
end

-- ===== Identifiants de plaque =====

function LookRules.PadId(target: LookTargetSpec, version: number, objectId: number?): string
	if target.scope == "Object" and objectId ~= nil then
		return `{LookRules.PadPrefix}{target.id}_{version}_{objectId}`
	end
	return `{LookRules.PadPrefix}{target.id}_{version}`
end

-- (cible, version, identifiant d'objet ou nil) ; nil si ce n'est pas un identifiant de plaque d'apparence.
function LookRules.ParsePadId(id: unknown): (string?, number?, number?)
	if typeof(id) ~= "string" or #id > 40 then
		return nil, nil, nil
	end
	local target, version, objectId = string.match(id, "^Look_(%a%w*)_(%d)_(%d+)$")
	if target == nil then
		target, version = string.match(id, "^Look_(%a%w*)_(%d)$")
	end
	if target == nil or version == nil then
		return nil, nil, nil
	end
	local objectNumber = if objectId then tonumber(objectId) else nil
	if objectId ~= nil and (objectNumber == nil or #objectId > 10) then
		return nil, nil, nil
	end
	return target, tonumber(version), objectNumber
end

function LookRules.IsPadId(id: unknown): boolean
	return typeof(id) == "string" and string.sub(id, 1, #LookRules.PadPrefix) == LookRules.PadPrefix
end

-- ===== Ouverture et modèles =====

-- Plaques d'apparence ouvertes : après le carnet d'Émile (phase effective "FreeBuild") et OpenDelaySeconds après son
-- achat (`now` = os.time() du serveur). Profil passé en construction libre sans carnet (migration) : ouvert.
function LookRules.IsOpen(onboarding: Refonte.OnboardingData, now: number, config: ProgressionConfig?): boolean
	if PadRules.EffectivePhase(onboarding, config) ~= "FreeBuild" then
		return false
	end
	local notebookAt = onboarding.pads.Notebook
	return notebookAt == nil or now - notebookAt >= LookRules.OpenDelaySeconds
end

-- Modèle de la version `version` importé ET branché pour cette cible. Branchés aujourd'hui : bâtiments et décors
-- (Config/Buildings `lookAssets`, ConstructionService) ; chaque genre de la cible présent au catalogue doit avoir un
-- modèle importé (`hasAsset`) à cette version ; installations fixes listées dans FixtureAssets (CounterService).
-- Remontées et guichet : pas encore branchés (faux : aucune plaque, jamais un achat invisible). PNJ : aucune cible
-- (DEC-058).
function LookRules.ModelAvailable(target: LookTargetSpec, version: number, hasAsset: (path: string) -> boolean): boolean
	if version < 2 or version > LookRules.MaxVersion then
		return false
	end
	if target.scope == "Fixture" then
		local byVersion = LookRules.FixtureAssets[target.id]
		for _, path in (if byVersion then byVersion[version] else nil) or {} do
			if hasAsset(path) then
				return true
			end
		end
		return false
	end
	if target.scope ~= "Object" and target.scope ~= "Genre" then
		return false
	end
	local any = false
	for _, kind in target.kinds or {} do
		local spec = Buildings.Specs[kind]
		local liftPaths = LookRules.LiftAssets[kind]
		if spec == nil and liftPaths ~= nil then
			local found = false
			for _, path in liftPaths[version] or {} do
				if hasAsset(path) then
					found = true
					break
				end
			end
			if not found then
				return false
			end
			any = true
		elseif spec ~= nil then
			local byVersion = spec.lookAssets
			local paths = if byVersion then byVersion[version] else nil
			if paths == nil then
				return false
			end
			local found = false
			for _, path in paths do
				if hasAsset(path) then
					found = true
					break
				end
			end
			if not found then
				return false
			end
			any = true
		end
	end
	return any
end

-- ===== Offres =====

local function offerFor(
	context: OfferContext,
	target: LookTargetSpec,
	key: string,
	objectId: number?,
	anchor: LookObject?,
	ids: { number }
): LookOffer?
	local count = LookRules.Count(context.upgrades, key)
	if count >= #target.steps or count >= LookRules.MaxVersion - 1 then
		return nil
	end
	local version = count + 2
	if not context.available(target, version) then
		return nil
	end
	return {
		padId = LookRules.PadId(target, version, objectId),
		target = target,
		key = key,
		version = version,
		price = MultPrices.Floored(target.steps[count + 1]), -- DEC-183 : jamais sous le prix du niveau actuel
		objectId = objectId,
		anchor = anchor,
		ids = ids,
	}
end

-- Toutes les offres possibles (une par clé, version suivante), triées : versions 2 d'abord, puis prix, puis identifiant.
-- Rien si fermé.
function LookRules.Offers(context: OfferContext): { LookOffer }
	local offers: { LookOffer } = {}
	if not context.open or finalLooks then
		return offers -- DEC-185 : aucune plaque d'apparence (aspect final d'office)
	end
	local sorted = table.clone(context.objects)
	table.sort(sorted, function(a: LookObject, b: LookObject): boolean
		return a.id < b.id
	end)
	for _, target in LookRules.Targets(context.config) do
		local scope = target.scope
		if scope == "Object" then
			for _, object in sorted do
				if table.find(target.kinds or {}, object.kind) ~= nil then
					local offer = offerFor(context, target, `o{object.id}`, object.id, object, { object.id })
					if offer then
						table.insert(offers, offer)
					end
				end
			end
		elseif scope == "Genre" then
			local ids: { number } = {}
			local oldest: LookObject? = nil
			for _, object in sorted do
				if table.find(target.kinds or {}, object.kind) ~= nil then
					table.insert(ids, object.id)
					oldest = oldest or object
				end
			end
			if oldest then
				local offer = offerFor(context, target, target.id, nil, oldest, ids)
				if offer then
					table.insert(offers, offer)
				end
			end
		else -- Fixture
			local offer = offerFor(context, target, target.id, nil, nil, {})
			if offer then
				table.insert(offers, offer)
			end
		end
	end
	-- PALIERS_VISUELS v1.1 : les versions 2 restantes d'abord, puis le prix, puis l'identifiant de plaque.
	table.sort(offers, function(a: LookOffer, b: LookOffer): boolean
		if a.version ~= b.version then
			return a.version < b.version
		end
		if a.price ~= b.price then
			return a.price < b.price
		end
		return a.padId < b.padId
	end)
	return offers
end

local function overlaps(a: PlaceLike, b: PlaceLike): boolean
	local limit = a.half + b.half + LookRules.PlateGap
	local d = a.at - b.at
	return math.abs(d.X) < limit and math.abs(d.Y) < limit
end

-- Plaques montrées : `pinned` (clé, « Montrer » du menu « Ma station ») d'abord s'il a une offre, puis dans l'ordre
-- de `offers` (déjà triées : versions 2, prix, identifiant), sans chevauchement (`places` : padId -> place ; une offre sans place
-- est ignorée si `places` est fourni), jusqu'à `max` (Config Looks.MaxShown par défaut).
function LookRules.Shown(
	offers: { LookOffer },
	max: number?,
	pinned: string?,
	places: { [string]: PlaceLike }?,
	config: ProgressionConfig?
): { LookOffer }
	local limit = max or looksOf(config).MaxShown
	local chosen: { LookOffer } = {}
	local taken: { PlaceLike } = {}
	local function try(offer: LookOffer): boolean
		local place = if places then places[offer.padId] else nil
		if places and place == nil then
			return false
		end
		if place then
			for _, other in taken do
				if overlaps(place, other) then
					return false
				end
			end
			table.insert(taken, place)
		end
		table.insert(chosen, offer)
		return true
	end
	local pinnedOffer: LookOffer? = nil
	if pinned ~= nil then
		for _, offer in offers do
			if offer.key == pinned then
				pinnedOffer = offer
				break
			end
		end
	end
	if pinnedOffer and limit > 0 then
		try(pinnedOffer)
	end
	for _, offer in offers do
		if #chosen >= limit then
			break
		end
		if offer ~= pinnedOffer then
			try(offer)
		end
	end
	return chosen
end

-- Achat d'une plaque d'apparence : (accepté, refus, offre). Refus : "Phase" (avant le carnet), "Invalid" (identifiant
-- mal formé, cible ou objet inconnu ; DEC-058 : toute ancienne plaque de PNJ), "Owned" (version déjà atteinte),
-- "Locked" (version sautée, modèle absent, plaque non montrée). `shown` : identifiants des plaques posées (nil : pas de contrôle).
function LookRules.Check(
	context: OfferContext,
	padId: unknown,
	shown: { [string]: boolean }?
): (boolean, string?, LookOffer?)
	if not context.open or finalLooks then
		return false, "Phase", nil -- DEC-185 : plus d'apparence à acheter
	end
	local targetId, version, objectId = LookRules.ParsePadId(padId)
	if targetId == nil or version == nil then
		return false, "Invalid", nil
	end
	local target = LookRules.Target(targetId, context.config)
	if target == nil or (target.scope == "Object") ~= (objectId ~= nil) then
		return false, "Invalid", nil
	end
	if objectId ~= nil then
		local found = false
		for _, object in context.objects do
			if object.id == objectId and table.find(target.kinds or {}, object.kind) ~= nil then
				found = true
				break
			end
		end
		if not found then
			return false, "Invalid", nil
		end
	end
	local key = LookRules.SaveKey(target, objectId) :: string
	local current = LookRules.Version(context.upgrades, key)
	if version <= current then
		return false, "Owned", nil
	end
	if version ~= current + 1 then
		return false, "Locked", nil
	end
	for _, offer in LookRules.Offers(context) do
		if offer.padId == padId then
			if shown ~= nil and not shown[offer.padId] then
				return false, "Locked", offer
			end
			return true, nil, offer
		end
	end
	return false, "Locked", nil
end

-- ===== Place de la plaque (MÈTRES, repère local ; même forme que PadPlaces.PadPlace) =====

-- Dalle : 8 × 8 studs pour un bâtiment ou une remontée (portée Object), 6 × 6 pour le décor et les installations
-- (DEC-050, PALIERS_VISUELS §2.1).
function LookRules.ModelKind(offer: LookOffer): PadRules.PadModelKind
	return if offer.target.scope == "Object" then "Work" else "Small"
end

function LookRules.HoldSeconds(price: number): number
	return if price > PadRules.WorkPriceAbove then 0.5 else 0
end

local function footprintOf(object: LookObject): Vector2
	local spec = Buildings.Specs[object.kind]
	if spec then
		return spec.footprint
	end
	local side = if object.kind == "Chair" then 16 else 12 -- socle de la gare aval (TrackModels.StationSizesFor)
	return Vector2.new(side, side)
end

-- Place libre pour une dalle de demi-côté `half` (m) centrée en `at` (m) : hors des allées, des emplacements du front
-- de neige et des emprises des objets de la station.
function LookRules.IsFree(at: Vector2, half: number, objects: { LookObject }): boolean
	local p = at * S
	if SpotRules.AlleyDistance(p) < (ValleyTemplate.AlleyHalfWidth + half) * S then
		return false
	end
	for _, spot in NewStartLayout.EmplacementList() do
		if spot.place == "Front" and SpotRules.InSpot(spot, p, half * S) then
			return false
		end
	end
	local size = Vector2.new(half * 2 * S, half * 2 * S)
	for _, object in objects do
		local yaw = BuildGeometry.YawOf(object.turn)
		if BuildGeometry.RectsOverlap(p, size, 0, Vector2.new(object.x, object.z), footprintOf(object), yaw) then
			return false
		end
	end
	return true
end

-- Places essayées devant un objet posé (m) : coins de la façade (droite puis gauche), côtés, centre de la façade.
local function aroundObject(object: LookObject, half: number): { Vector2 }
	local footprint = footprintOf(object)
	local facade = ValleyTemplate.FacadeOf(object.turn)
	local right = Vector2.new(-facade.Y, facade.X)
	local center = Vector2.new(object.x, object.z) / S
	local halfWidth, halfDepth = footprint.X / 2 / S, footprint.Y / 2 / S
	local gap = PadPlaces.Gap
	local front = center + facade * (halfDepth + gap + half)
	local lateral = math.max(0, halfWidth - half)
	local beside = halfWidth + gap + half
	return {
		front + right * lateral,
		front - right * lateral,
		center + right * beside,
		center - right * beside,
		front,
		center - facade * (halfDepth + gap + half),
	}
end

local function placeAt(offer: LookOffer, at: Vector2, rot: number, half: number, anchor: string): PadPlaces.PadPlace
	return { id = offer.padId, anchor = anchor, mode = "Front", at = at, rot = rot, half = half, slot = 0 }
end

local function fromFront(offer: LookOffer, front: PadPlaces.PadPlace?): PadPlaces.PadPlace?
	if front == nil then
		return nil
	end
	front.id = offer.padId
	return front
end

-- Place de la plaque d'une offre (nil : objet introuvable). `objects` : objets de la station (contrôle de place libre).
-- Installations : cases des plaques du Réveil (PadPlaces.FrontOf), libres en construction libre ; guichet et panneau
-- en case 0. Buvette : case 0 devant la façade
-- (PadPlaces) ; téléski : devant la gare aval. Autre objet : devant lui, sur le côté de la façade, première place libre
-- (sinon la première essayée).
function LookRules.Place(offer: LookOffer, objects: { LookObject }): PadPlaces.PadPlace?
	local half = PadRules.Side[LookRules.ModelKind(offer)] / 2 / S
	local target = offer.target
	if target.scope == "Fixture" then
		return fromFront(offer, PadPlaces.FrontOf(target.id, 0, half))
	end
	local anchor = offer.anchor
	if anchor == nil then
		return nil
	end
	if anchor.kind == "Cafe" then
		return fromFront(offer, PadPlaces.FrontOf("Cafe", 0, half))
	elseif anchor.kind == "TBar" or anchor.kind == "Chair" then
		return fromFront(offer, PadPlaces.FrontOf("TBar", 0, half, Vector2.new(anchor.x, anchor.z) / S))
	end
	local spot = anchor.spot
	if spot ~= nil and NewStartLayout.Emplacement(spot) ~= nil then
		local front = PadPlaces.FrontOf(spot, 0, half)
		if front and LookRules.IsFree(front.at, half, objects) then
			return fromFront(offer, front)
		end
	end
	local candidates = aroundObject(anchor, half)
	for _, at in candidates do
		if LookRules.IsFree(at, half, objects) then
			return placeAt(offer, at, anchor.turn, half, `o{anchor.id}`)
		end
	end
	return placeAt(offer, candidates[1], anchor.turn, half, `o{anchor.id}`)
end

-- ===== Beauté (PALIERS_VISUELS §2.3) =====

-- Éléments de beauté des versions achetées : objets (clé "o<id>"), genres de décor (clé de la cible : une fois par
-- lieu dans BeautyRules), installations fixes (place du gabarit). PNJ : aucun. `objects` : positions en studs.
function LookRules.BeautyItems(
	upgrades: UpgradeData,
	objects: { LookObject },
	config: ProgressionConfig?
): { BeautyItem }
	local items: { BeautyItem } = {}
	local perVersion = looksOf(config).BeautyPerVersion
	if perVersion <= 0 then
		return items
	end
	for _, object in objects do
		local target = LookRules.TargetOfKind(object.kind, config)
		if target then
			local key = LookRules.SaveKey(target, object.id) :: string
			local count = LookRules.Count(upgrades, key)
			if count > 0 then
				table.insert(items, {
					key = key,
					position = Vector2.new(object.x, object.z),
					points = count * perVersion,
					version = 1 + count,
					building = target.scope == "Object",
					target = if target.scope == "Object" then target.id else nil,
				})
			end
		end
	end
	for _, target in LookRules.Targets(config) do
		if target.scope == "Fixture" then
			local count = LookRules.Count(upgrades, target.id)
			local spot = ValleyTemplate.Spots[target.id]
			if count > 0 and spot then
				table.insert(items, {
					key = target.id,
					position = Vector2.new(spot.x, spot.z) * S,
					points = count * perVersion,
					version = 1 + count,
					building = true, -- installation fixe (guichet, panneau d'accueil) : bâtiment du lieu (DEC-087)
					target = target.id,
				})
			end
		end
	end
	return items
end

-- Relecture QA M4 : copie de `upgrades` où la clé `key` est à la version `version` (2 ou 3) : base de l'effet d'un achat
-- sur les paliers (BeautyRules.LookOpens). Le profil n'est jamais modifié (copie de la seule ligne touchée).
function LookRules.WithVersion(upgrades: UpgradeData, key: string, version: number): UpgradeData
	local copy = table.clone(upgrades)
	local lines = table.clone(upgrades[key] or {})
	lines[LookRules.Line] = math.clamp(math.floor(version) - 1, 0, LookRules.MaxVersion - 1)
	copy[key] = lines
	return copy
end

-- Relecture QA M4 : position (studs) de l'objet d'une offre pour son rattachement à un lieu : objet de la plaque
-- (Object : lui-même ; Genre : le plus ancien exemplaire) ou place du gabarit (installation fixe) ; nil sinon.
function LookRules.OfferPosition(offer: LookOffer): Vector2?
	local anchor = offer.anchor
	if anchor then
		return Vector2.new(anchor.x, anchor.z)
	end
	local spot = ValleyTemplate.Spots[offer.target.id]
	return if spot then Vector2.new(spot.x, spot.z) * S else nil
end

return table.freeze(LookRules)
