--!strict
-- GroomerKitRules : règles PURES de l'apparence de la dameuse améliorée (pastilles -> pièces du kit de l'Art, groupes cachés, ailes repliées, bande de stries, particules). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (CFrame seulement) : testé par tests/unit/GroomerUpgrades.spec. Appliqué par le client
-- (Controllers/GroomerKitController), affichage seulement : le serveur ne lit rien de ce module.
--
-- Référence : docs/design/DAMEUSE_AMELIORABLE.md §2 et §10 (couloir C) ; fiche de l'Art
-- docs/reports/import-groomer-kit-2026-12-09.md (QA M2, 2026-12-09) :
-- - 8 pièces, chacune un Model dans le repère de MET_Vehicle_Groomer_A : `piece:PivotTo(<pivot de la dameuse>)`.
--   Vitesse V1 TrackCleats, V2 + TillerFast, V3 + V8Exhaust ; Largeur L1 BladeWide, L2 + TillerWings (repliées),
--   L3 + FinisherWide (ailes dépliées en damage), L4 tout ; Confort C3 CabHeated, C4 + CabPanorama.
-- - Groupes (nom des MeshParts « MET_GroomerKit_<Pièce>_<Groupe>_<Matière> », ou dossier du même nom) : Rams et
--   Roller* cachés sous L4 ; Spray (gerbe en maillage) et Fog (buée) cachés par défaut ; WingL / WingR tournent de
--   −90° / +90° autour de l'axe Z des repères Hinge_L / Hinge_R pour replier les ailes.
-- - Bande de stries : L0 garde l'effet actuel (aucune bande) ; L1..L4 = 16 / 19 / 22 / 25 studs (attribut BandStuds,
--   modèles Tracks_W16..W25 posés bout à bout tous les 16 studs ; repli : une bande simple de la même largeur).
-- Emplacement des modèles (pas encore importés, en attente d'accord du créateur) : ReplicatedStorage.MET_Assets.
-- GroomerKit.<nom> (nom complet « MET_GroomerKit_<Pièce> » ou court « <Pièce> »), sinon MET_Assets.Vehicles (fiche).
-- Sans modèle : rien n'est posé, aucune erreur.

local GroomerRules = require(script.Parent.GroomerRules)

export type Levels = { Speed: number, Width: number, Comfort: number }
export type PieceSpec = { name: string, line: string, from: number }
export type Groups = {
	Spray: boolean,
	Fog: boolean,
	Rams: boolean,
	Roller: boolean,
	WingL: boolean,
	WingR: boolean,
}
export type SprayStyle = "Particles" | "Mesh" | "None"

local GroomerKitRules = {}

GroomerKitRules.Prefix = "MET_GroomerKit_"
GroomerKitRules.ContainerName = "MET_GroomerKit" -- Model des pièces rangé dans la dameuse (ApplyColors le parcourt)
GroomerKitRules.MaxSteps = table.freeze({ Speed = 3, Width = 4, Comfort = 4 })

-- Pièces dans l'ordre de pose (fiche, « Paliers -> pièces »).
GroomerKitRules.Pieces = table.freeze({
	table.freeze({ name = "TrackCleats", line = "Speed", from = 1 }),
	table.freeze({ name = "TillerFast", line = "Speed", from = 2 }),
	table.freeze({ name = "V8Exhaust", line = "Speed", from = 3 }),
	table.freeze({ name = "BladeWide", line = "Width", from = 1 }),
	table.freeze({ name = "TillerWings", line = "Width", from = 2 }),
	table.freeze({ name = "FinisherWide", line = "Width", from = 3 }),
	table.freeze({ name = "CabHeated", line = "Comfort", from = 3 }),
	table.freeze({ name = "CabPanorama", line = "Comfort", from = 4 }),
} :: { PieceSpec })

GroomerKitRules.BandWidths = table.freeze({ 16, 19, 22, 25 }) -- studs, L1..L4 (Config Upgrades.Groomer.bandStuds)
GroomerKitRules.MaxBandStuds = 25
GroomerKitRules.SegmentLength = 16 -- studs : longueur d'un modèle Tracks_W* (2 images de stries, raccord invisible)
GroomerKitRules.SegmentThickness = 0.2 -- studs : bande simple de repli
GroomerKitRules.RearOffset = 12.77 -- studs : arrière de la dameuse depuis son pivot, vers +Z (25,54 / 2, fiche)
GroomerKitRules.FoldDegrees = 90 -- attribut FoldDegrees des pièces à ailes (fiche)
GroomerKitRules.FogSeconds = 4 -- buée effacée en 3 à 5 s à la montée en cabine (spec §2.4)
GroomerKitRules.FogTransparency = 0.55 -- voiles de buée (fiche)
GroomerKitRules.SprayMinSpeed = 2 -- studs/s : la gerbe ne sort que si la dameuse avance
GroomerKitRules.BandFadeSeconds = 12 -- après la session, la bande s'efface en fondu
-- Segments gardés derrière chaque dameuse selon le réglage « Traces dans la neige » (Settings Enums.Tracks : Off,
-- Short, Normal, Long). Off garde une bande courte : c'est le retour visible d'une pastille payée (4 parts au plus).
GroomerKitRules.BandSegments = table.freeze({ [0] = 4, [1] = 12, [2] = 24, [3] = 48 })

local function stepCount(value: unknown, max: number): number
	local n = tonumber(value)
	if n == nil or n ~= n or n == math.huge or n == -math.huge then
		return 0
	end
	return math.clamp(math.floor(n), 0, max)
end

-- Pastilles lues dans l'attribut Kit (dameuse en route) ou Steps (garage) : « Comfort=n,Speed=n,Width=n »
-- (UpgradeRules.StepsAttribute). Lignes inconnues ignorées, valeurs bornées (0..MaxSteps), texte non chaîne = 0.
function GroomerKitRules.ParseKit(text: unknown): Levels
	local levels: Levels = { Speed = 0, Width = 0, Comfort = 0 }
	if typeof(text) ~= "string" or #text > 128 then
		return levels
	end
	for line, count in string.gmatch(text, "(%a+)=([^,]+)") do
		local max = (GroomerKitRules.MaxSteps :: any)[line]
		if typeof(max) == "number" then
			(levels :: any)[line] = stepCount(count, max)
		end
	end
	return levels
end

-- Noms courts des pièces visibles, dans l'ordre de pose.
function GroomerKitRules.PieceNames(levels: Levels): { string }
	local names: { string } = {}
	for _, piece in GroomerKitRules.Pieces do
		if ((levels :: any)[piece.line] or 0) >= piece.from then
			table.insert(names, piece.name)
		end
	end
	return names
end

-- Chemins MET_Assets (« Dossier/Nom », BuildingModels.FindAsset) d'une pièce ou d'une bande, dans l'ordre essayé.
function GroomerKitRules.AssetPaths(short: string): { string }
	local full = GroomerKitRules.Prefix .. short
	return { `GroomerKit/{full}`, `GroomerKit/{short}`, `Vehicles/{full}` }
end

-- Groupes d'une pièce d'après son nom et celui de ses dossiers (jetons séparés par « _ »).
function GroomerKitRules.GroupsOf(names: { string }): Groups
	local groups: Groups = { Spray = false, Fog = false, Rams = false, Roller = false, WingL = false, WingR = false }
	for _, name in names do
		for token in string.gmatch(name, "[^_]+") do
			if token == "Spray" then
				groups.Spray = true
			elseif token == "Fog" then
				groups.Fog = true
			elseif token == "Rams" then
				groups.Rams = true
			end
			if string.sub(token, 1, 6) == "Roller" then
				groups.Roller = true
			end
			if string.find(token, "WingL", 1, true) then
				groups.WingL = true
			elseif string.find(token, "WingR", 1, true) then
				groups.WingR = true
			end
		end
	end
	return groups
end

-- Pièce retirée pour de bon à ce palier : vérins de la lame 12 voies et rouleau finisseur seulement en L4.
function GroomerKitRules.StaticHidden(groups: Groups, levels: Levels): boolean
	return (groups.Rams or groups.Roller) and levels.Width < 4
end

-- Ailes repliées ? Garage et sortie du garage : toujours ; L2 : toujours ; L3 et L4 : dépliées pendant le damage.
function GroomerKitRules.WingsFolded(levels: Levels, grooming: boolean): boolean
	return levels.Width < 3 or not grooming
end

-- Angle (degrés, autour de l'axe Z de la charnière) d'une pièce d'aile.
function GroomerKitRules.FoldAngle(groups: Groups, folded: boolean): number
	if not folded then
		return 0
	end
	if groups.WingL then
		return -GroomerKitRules.FoldDegrees
	elseif groups.WingR then
		return GroomerKitRules.FoldDegrees
	end
	return 0
end

-- Position d'une pièce d'aile dans le repère de la dameuse : `hinge` et `offset` dans ce repère (aile dépliée).
-- Formule de la fiche : h * Rz(angle) * h⁻¹ * pièce.
function GroomerKitRules.FoldedOffset(hinge: CFrame, offset: CFrame, degrees: number): CFrame
	if degrees == 0 or degrees ~= degrees then
		return offset
	end
	return hinge * CFrame.Angles(0, 0, math.rad(degrees)) * hinge:Inverse() * offset
end

-- Largeur de la bande de stries (studs), nil pour L0 (largeur de base : effet actuel gardé) ou valeur invalide.
function GroomerKitRules.BandWidth(bandStuds: unknown): number?
	if typeof(bandStuds) ~= "number" or bandStuds ~= bandStuds then
		return nil
	end
	if bandStuds <= GroomerRules.BaseBandStuds + 0.01 then
		return nil
	end
	return math.min(bandStuds, GroomerKitRules.MaxBandStuds)
end

-- Modèle de bande de l'Art pour cette largeur (« Tracks_W16 » … « Tracks_W25 », la plus petite qui couvre).
function GroomerKitRules.BandModel(width: number?): string?
	if width == nil then
		return nil
	end
	for _, candidate in GroomerKitRules.BandWidths do
		if width <= candidate + 0.01 then
			return `Tracks_W{candidate}`
		end
	end
	return `Tracks_W{GroomerKitRules.MaxBandStuds}`
end

-- Segments gardés derrière une dameuse (réglage effectif « Traces dans la neige »).
function GroomerKitRules.SegmentsFor(tracks: unknown): number
	local value = if typeof(tracks) == "number" then GroomerKitRules.BandSegments[tracks] else nil
	return value or GroomerKitRules.BandSegments[1]
end

-- Gerbe de neige : particules (effets d'action complets), gerbe en maillage (effets réduits ou mode performance :
-- repli de la fiche pour la qualité basse) ou rien (effets coupés). Enums.VisualEffects : Full 0, Reduced 1, Off 2.
function GroomerKitRules.SprayStyle(visualEffects: unknown, perf: boolean?): SprayStyle
	if visualEffects == 2 then
		return "None"
	end
	if visualEffects == 1 or perf == true then
		return "Mesh"
	end
	return "Particles"
end

-- La gerbe sort pendant le damage seulement, quand la dameuse avance.
function GroomerKitRules.SprayOn(phase: unknown, speedStuds: number): boolean
	return phase == "Driving" and speedStuds == speedStuds and speedStuds >= GroomerKitRules.SprayMinSpeed
end

-- Signature de ce qui est posé (pour ne reconstruire qu'au changement).
function GroomerKitRules.Signature(levels: Levels, colors: unknown, mode: string, assets: boolean): string
	local colorText = if typeof(colors) == "string" then colors else ""
	return `{mode}|S{levels.Speed}W{levels.Width}C{levels.Comfort}|{colorText}|{if assets then 1 else 0}`
end

return table.freeze(GroomerKitRules)
