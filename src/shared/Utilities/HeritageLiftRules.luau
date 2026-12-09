--!strict
-- HeritageLiftRules : téléski de Steve restauré après la grande réparation (DEC-108, DEC-109) : quel téléski, à partir de quand, et où poser sa poulie, sa cabane du levier, ses lanternes, ses perches et ses pylônes (plan local de la vallée, STUDS). Mêmes places pour le monde (TrackModels.CreateLift, LiftService) et pour la cinématique « L'héritage » (client/Cinematic/HeritageScene) : ce que le joueur voit au plan 5 existe à la même place quand il réapparaît. Pur. Propriétaire : lead-luau-developer.
--
-- Retour du créateur (2026-12-09) : les lanternes allumées à la fin de la cinématique et la poulie restaurée
-- disparaissaient au retour dans le jeu (décor local détruit), et la remontée ne montrait que des câbles. Désormais :
-- - le téléski « de Steve » est le PREMIER téléski du joueur (plus petit identifiant de genre "TBar", comme
--   UpgradeService.FirstOfKind : c'est lui que les pastilles TBar1..TBar8 améliorent, ligne EmileTBar) ;
-- - il est « restauré » quand la grande réparation est finie ET JOUÉE (DEC-110 technique 1, U1 du 2026-12-09) : plaque
--   `TBar6` (3/3 « Gare », ACCUEIL_10_MIN §5) inscrite ET dernier boulon serré par le joueur (le serveur marque alors la
--   cinématique « Heritage » vue : HeritageCinematic.Repair). Plaque payée sans boulon serré = réparation EN ATTENTE
--   (RepairPending : grand bouton « Maintiens pour réparer », Controllers/HeritageBoltController) ;
-- - restauré, il porte : la poulie neuve d'Émile À LA PLACE de la gare aval greybox, la cabane du levier, les
--   lanternes de la ligne (nombre et écarts de Config/HeritageCinematic.Lamps), de vrais pylônes (MET_Lift_Pylon_A
--   réduit pour que ses galets tombent sur les brins de la poulie) et des perches qui descendent à hauteur de skieur.
--
-- Repère du kit (le même que la cinématique) : origine = gare aval au sol ; « right » = côté droit vu depuis l'aval
-- (RightVector du CFrame qui REGARDE L'AVAL, celui des modèles de l'Art) ; « along » = vers le haut de la ligne.
-- Un point du kit (x, z) est `bottom + right * x + up * z` ; dans un CFrame du kit, X = right et +Z = vers l'amont.
--
-- API :
--   HeritageLiftRules.IsRestored(seen?, pads?): boolean
--   HeritageLiftRules.RepairPending(seen?, pads?): boolean   -- plaque 3/3 payée, dernier boulon pas encore serré
--   HeritageLiftRules.HeritageLiftId(lifts): number?
--   HeritageLiftRules.InBoltReach(here?, bottom?, buttonDistance): boolean  -- QA m1 : boulon serré près de la gare aval
--   HeritageLiftRules.FrameOf(bottom, top): Frame
--   HeritageLiftRules.At(frame, x, z): Vector2
--   HeritageLiftRules.CabinPlace(frame): Vector2
--   HeritageLiftRules.LampPlaces(frame): { Vector2 }
--   HeritageLiftRules.HangerDistances(length, spacing): { number }
--   HeritageLiftRules.Boxes(frame, pylons?): { Box }        -- emprises au sol (contrôle des chevauchements, tests)
--   HeritageLiftRules.PylonScale(extents): (number, number)  -- facteur d'échelle et hauteur du câble du pylône de l'Art

local CinematicRules = require(script.Parent.CinematicRules)
local HeritageCinematic = require(script.Parent.Parent.Config.HeritageCinematic)

export type Frame = { bottom: Vector2, up: Vector2, right: Vector2, length: number, yaw: number }
export type Box = { name: string, center: Vector2, size: Vector2, yaw: number }

local HeritageLiftRules = {}

-- Plaque qui termine la grande réparation (3/3 « Gare », docs/design/ACCUEIL_10_MIN.md §5).
HeritageLiftRules.RepairPad = "TBar6"
-- Plaque 2/3 « Câble » : le client précharge la cinématique (HeritageCinematic.Prepare).
HeritageLiftRules.PreparePad = "TBar8"
-- « Déjà vu » de la cinématique, écrit par le serveur quand le joueur serre le dernier boulon (HeritageCinematic.Repair).
HeritageLiftRules.SeenId = HeritageCinematic.SeenId
-- Attribut du Model du téléski restauré (ClientContract.LiftAttributes.HeritageRestored).
HeritageLiftRules.KitFolder = "HeritageKit"
HeritageLiftRules.PulleyName = "HeritagePulley"
HeritageLiftRules.CabinName = "HeritageCabin"
HeritageLiftRules.LampPrefix = "HeritageLamp_"

-- Modèles de l'Art (ReplicatedStorage.MET_Assets.<Dossier>.<Nom>) ; repli en volumes simples s'ils manquent.
HeritageLiftRules.Assets = table.freeze({
	Pulley = { folder = "Cinematic", name = "MET_Cine_Pulley_New" },
	Cabin = { folder = "Cinematic", name = "MET_Cine_LeverCabin_New" },
	Lamp = { folder = "Props", name = "MET_Prop_OldStreetLamp" },
	Pylon = { folder = "Lift", name = "MET_Lift_Pylon_A" },
})

-- Poulie neuve (fiche assets/models/heritage_cine/pulley_new_parts.json, studs, repère du kit).
HeritageLiftRules.PulleySize = Vector2.new(9.2, 17.2) -- emprise X × Z
HeritageLiftRules.CableHalfGap = 4.13 -- brins à ±4,13 (repères CableDropLeft / CableDropRight)
HeritageLiftRules.CableDropHeight = 3.95
HeritageLiftRules.CableDropAlong = 4.5
-- Cabane du levier (fiche lever_cabin_new_parts.json) : à GAUCHE de la ligne (vu depuis l'aval), un peu en aval de la
-- gare, en (-17 ; -5), retournée d'un demi-tour (CabinYaw = pi) pour que le levier regarde la ligne. Play du 2026-12-09
-- (Studio Director) : l'ancienne place, à droite en (9 ; -6), chevauchait les décors d'arbre REM_09 (écran de commande)
-- et REM_06 (moteur révisé) posés au pied de chaque remontée (Config/SkillVisuals) ; la nouvelle est libre, vérifiée en
-- Play (marge 0,5 stud), et contrôlée contre ces décors et les emplacements des 10 plans par HeritageLift.spec.
HeritageLiftRules.CabinOffset = Vector2.new(-17, -5)
HeritageLiftRules.CabinYaw = math.pi
HeritageLiftRules.CabinSize = Vector2.new(7.28, 9.04)
-- Lanternes de la ligne : greybox de la cinématique (poteau 0,7 × 16, tête 2,4) réduit à 0,6, ou modèle de l'Art.
HeritageLiftRules.LampScale = 0.6
HeritageLiftRules.LampSize = Vector2.new(1.6, 1.6) -- emprise de la tête (2,4 × 0,6 = 1,44) arrondie
HeritageLiftRules.LampEndMargin = 12 -- studs : aucune lanterne à moins de 12 studs de la gare amont
-- Perches (côté GAUCHE, opposé aux lanternes ; la cabane est aussi à gauche mais en aval de la gare, avant la 1re
-- perche) : la 1re après la poulie, la barre à hauteur de skieur.
HeritageLiftRules.PercheSide = -1 -- -1 = gauche (opposé à right)
HeritageLiftRules.HangerFrom = 14 -- studs depuis la gare aval
HeritageLiftRules.BarHeight = 2.6 -- studs au-dessus du sol
HeritageLiftRules.MinHanger = 1.5 -- longueur minimale de la tige (câble trop bas près des gares)
-- Pylône de l'Art MET_Lift_Pylon_A (fiche lift_pylon_FICHE.md, mètres Blender) : demi-largeur 1,65 m, brins à ±1,4 m,
-- câble à 5,5 m pour 6,08 m de haut. Réduit pour que ses brins tombent sur ceux de la poulie (±4,13 studs).
HeritageLiftRules.PylonStrandRatio = 1.4 / 1.65 -- brin / demi-largeur
HeritageLiftRules.PylonCableRatio = 5.5 / 6.08 -- câble / hauteur
HeritageLiftRules.PylonFallbackCable = 16 -- studs : câble du pylône greybox (≈ 6,4 m, réaliste pour un téléski)
HeritageLiftRules.PylonDepth = 3.21 * (4.13 / 5.0) -- studs : profondeur du pylône réduit (emprise)

local function repairPaid(pads: { [string]: any }?): boolean
	return typeof(pads) == "table" and (pads :: any)[HeritageLiftRules.RepairPad] ~= nil
end

local function boltDone(seen: { [string]: any }?): boolean
	return typeof(seen) == "table" and CinematicRules.IsSeenValue((seen :: any)[HeritageLiftRules.SeenId])
end

-- Restauré : plaque 3/3 payée ET dernier boulon serré (« Heritage » vu). « Heritage » n'est écrit QUE par le serveur
-- (HeritageCinematic.Repair, MET_Debug en Studio) : l'accusé CinematicSeen d'un client ne l'écrit jamais
-- (Config/Cinematics.ServerSeenIds, QA M2 du 2026-12-09). « Heritage » sans la plaque (MET_Debug) ne restaure rien.
function HeritageLiftRules.IsRestored(seen: { [string]: any }?, pads: { [string]: any }?): boolean
	return repairPaid(pads) and boltDone(seen)
end

-- Réparation en attente du joueur : plaque 3/3 payée, dernier boulon pas encore serré (grand bouton proposé).
function HeritageLiftRules.RepairPending(seen: { [string]: any }?, pads: { [string]: any }?): boolean
	return repairPaid(pads) and not boltDone(seen)
end

-- QA m1 (qa-accueil-2026-12-09) : le serveur n'accepte le dernier boulon que près de la gare aval (plan local, studs) :
-- distance du bouton du client (HeritageBoltRules.Tuning.ButtonDistance) + BoltReachSlack (latence, glisse).
HeritageLiftRules.BoltReachSlack = 15

function HeritageLiftRules.InBoltReach(here: Vector2?, bottom: Vector2?, buttonDistance: number): boolean
	if typeof(here) ~= "Vector2" or typeof(bottom) ~= "Vector2" then
		return false
	end
	local distance = ((here :: Vector2) - (bottom :: Vector2)).Magnitude
	return distance == distance and distance <= buttonDistance + HeritageLiftRules.BoltReachSlack
end

-- Premier téléski du joueur (plus petit identifiant de genre "TBar"), nil s'il n'en a pas.
function HeritageLiftRules.HeritageLiftId(lifts: { { id: number, kind: string } }): number?
	local best: number? = nil
	for _, lift in lifts do
		if lift.kind == "TBar" and typeof(lift.id) == "number" and (best == nil or lift.id < best) then
			best = lift.id
		end
	end
	return best
end

function HeritageLiftRules.FrameOf(bottom: Vector2, top: Vector2): Frame
	local along = top - bottom
	local length = along.Magnitude
	local up = if length > 1e-6 then along / length else Vector2.new(0, 1)
	-- RightVector d'un CFrame qui regarde l'aval (-up) : (-up) × Y = (up.z, -up.x) dans le plan (x, z).
	local right = Vector2.new(up.Y, -up.X)
	-- Yaw de BuildGeometry.Rotate tel que l'axe X d'une emprise suive `right` et son axe Z suive `up`.
	return { bottom = bottom, up = up, right = right, length = length, yaw = math.atan2(-right.Y, right.X) }
end

function HeritageLiftRules.At(frame: Frame, x: number, z: number): Vector2
	return frame.bottom + frame.right * x + frame.up * z
end

function HeritageLiftRules.CabinPlace(frame: Frame): Vector2
	local offset = HeritageLiftRules.CabinOffset
	return HeritageLiftRules.At(frame, offset.X, offset.Y)
end

-- Lanternes : mêmes nombre, côté, départ et pas que la cinématique (Config/HeritageCinematic.Lamps) ; une ligne trop
-- courte en garde moins (jamais au-delà de la gare amont).
function HeritageLiftRules.LampPlaces(frame: Frame): { Vector2 }
	local lamps = HeritageCinematic.Lamps
	local list: { Vector2 } = {}
	for index = 1, lamps.count do
		local z = lamps.first + (index - 1) * lamps.step
		if z > frame.length - HeritageLiftRules.LampEndMargin then
			break
		end
		table.insert(list, HeritageLiftRules.At(frame, lamps.side, z))
	end
	return list
end

-- Distances (le long de la ligne) des perches : de HangerFrom jusqu'à 8 studs de la gare amont, tous les `spacing`.
function HeritageLiftRules.HangerDistances(length: number, spacing: number): { number }
	local list: { number } = {}
	if spacing <= 0 then
		return list
	end
	local d = HeritageLiftRules.HangerFrom
	while d < length - 8 do
		table.insert(list, d)
		d += spacing
	end
	return list
end

-- Facteur d'échelle du pylône de l'Art (taille mesurée `extents`) pour que ses brins tombent à ±CableHalfGap, et
-- hauteur du câble (studs au-dessus du pied) une fois réduit. Taille invalide : (1, PylonFallbackCable).
function HeritageLiftRules.PylonScale(extents: Vector3): (number, number)
	local halfStrand = extents.X / 2 * HeritageLiftRules.PylonStrandRatio
	if not (halfStrand > 0.1) or not (extents.Y > 1) then
		return 1, HeritageLiftRules.PylonFallbackCable
	end
	local scale = HeritageLiftRules.CableHalfGap / halfStrand
	return scale, extents.Y * scale * HeritageLiftRules.PylonCableRatio
end

-- Emprises au sol du décor restauré (poulie, cabane, lanternes, pylônes donnés), orientées selon la ligne.
function HeritageLiftRules.Boxes(frame: Frame, pylons: { Vector2 }?): { Box }
	local boxes: { Box } = {
		{ name = "Pulley", center = frame.bottom, size = HeritageLiftRules.PulleySize, yaw = frame.yaw },
		{
			name = "Cabin",
			center = HeritageLiftRules.CabinPlace(frame),
			size = HeritageLiftRules.CabinSize,
			yaw = frame.yaw,
		},
	}
	for index, at in HeritageLiftRules.LampPlaces(frame) do
		table.insert(boxes, { name = `Lamp_{index}`, center = at, size = HeritageLiftRules.LampSize, yaw = frame.yaw })
	end
	local pylonWidth = (HeritageLiftRules.CableHalfGap / HeritageLiftRules.PylonStrandRatio) * 2
	for index, at in pylons or {} do
		table.insert(boxes, {
			name = `Pylon_{index}`,
			center = at,
			size = Vector2.new(pylonWidth, HeritageLiftRules.PylonDepth),
			yaw = frame.yaw,
		})
	end
	return boxes
end

return table.freeze(HeritageLiftRules)
