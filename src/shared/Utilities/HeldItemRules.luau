--!strict
-- HeldItemRules : objet TENU dans la main d'un personnage (clé de Steve, clé à cliquet des cinématiques) : prise posée dans la paume, bout de travail tourné vers sa cible (le boulon), point où amener la main pour que l'outil, tenu, touche la cible. Règles pures (aucune Instance). Propriétaire : lead-luau-developer.
--
-- Pourquoi (test PS5 du créateur, 2026-12-10 : « l'objet qu'on tient dans les mains ne fait pas une utilisation
-- réaliste ») : la clé était posée mâchoires sur le boulon, son axe tiré de la paume vers le boulon ; or la paume était
-- AMENÉE SUR le boulon (cible de PoseRig.SolveReach), donc l'axe ne valait presque rien (quelques centièmes de stud) :
-- la clé se dressait à la verticale, le manche passait dans le bras, la main ne la tenait pas.
-- Règle : 1) la main vise le point de prise (GripTarget : à la longueur de l'outil du boulon, côté personnage, un peu
-- au-dessus) ; 2) l'outil est posé repère « Grip » DANS la paume, axe Grip -> Jaw vers le boulon (HoldPivot) ; si la
-- paume est trop près de la cible pour donner une direction, l'outil part à l'horizontale vers l'avant du personnage
-- (Play du 2026-12-10 : l'avant de la MAIN, pris d'abord, pointe vers le HAUT quand le bras est tendu devant, et la clé
-- se dressait à la verticale au-dessus de la tête de Steve).
--
-- API :
--   HeldItemRules.Length(grip, jaw): number
--   HeldItemRules.GripTarget(target, from, length, rise): Vector3
--   HeldItemRules.ReachTarget(handLocal, length): Vector3
--   HeldItemRules.Forward(look): Vector3          -- direction de secours : l'avant du personnage, à plat
--   HeldItemRules.HoldPivot(palm, aimAt, grip, jaw, fallbackAim, minReach): CFrame

local HeldItemRules = {}

local function safeUnit(v: Vector3, fallback: Vector3): Vector3
	return if v.Magnitude > 1e-4 and v.Magnitude == v.Magnitude then v.Unit else fallback
end

-- Repère orthonormé d'axe X = `dir`, Y le plus proche possible de `up`.
local function frameAlong(dir: Vector3, up: Vector3): CFrame
	local hint = if math.abs(dir:Dot(up)) > 0.95 then Vector3.zAxis else up
	local z = dir:Cross(hint).Unit
	local y = z:Cross(dir).Unit
	return CFrame.fromMatrix(Vector3.zero, dir, y, z)
end

-- Direction de secours : l'avant du personnage (LookVector de son pivot) ramené à l'horizontale.
function HeldItemRules.Forward(look: Vector3): Vector3
	return safeUnit(Vector3.new(look.X, 0, look.Z), Vector3.new(0, 0, -1))
end

-- Longueur de l'outil entre la prise et le bout de travail (repères locaux du modèle).
function HeldItemRules.Length(grip: Vector3, jaw: Vector3): number
	return (jaw - grip).Magnitude
end

-- Point où amener la paume pour que l'outil de longueur `length`, tenu, ait son bout sur `target` : côté `from` (le
-- personnage), à l'horizontale, `rise` studs plus haut (borné à 0,9 x length).
function HeldItemRules.GripTarget(target: Vector3, from: Vector3, length: number, rise: number): Vector3
	local flat = safeUnit(Vector3.new(from.X - target.X, 0, from.Z - target.Z), Vector3.zAxis)
	local len = if length == length and length > 0 then length else 0
	local up = math.clamp(if rise == rise then rise else 0, 0, len * 0.9)
	local across = math.sqrt(math.max(len * len - up * up, 0))
	return target + flat * across + Vector3.new(0, up, 0)
end

-- Personnage ANIMÉ dont le geste amène la main en `handLocal` (repère du personnage : pieds, +X droite, +Y haut, -Z
-- devant) : place de la cible dans ce même repère pour que l'outil, tenu à l'horizontale dans le prolongement de la
-- direction pieds -> main, la touche du bout (`length` studs plus loin, même hauteur). Direction de secours : devant.
-- Play du 2026-12-10 (plan 2) : l'animation du boulon amène la MAIN sur le boulon (BoltOffset) ; posé ainsi, Steve
-- avait le poing sur le boulon et la clé ne trouvait plus de direction.
function HeldItemRules.ReachTarget(handLocal: Vector3, length: number): Vector3
	local flat = safeUnit(Vector3.new(handLocal.X, 0, handLocal.Z), Vector3.new(0, 0, -1))
	local len = if length == length and length > 0 then length else 0
	return handLocal + flat * len
end

-- Pivot du modèle tenu : repère local `grip` exactement sur `palm`, direction locale grip -> jaw tournée vers `aimAt`
-- (ou `fallbackAim` si la cible est à moins de `minReach` studs de la paume), à plat autant que possible (Y vers le haut).
function HeldItemRules.HoldPivot(
	palm: Vector3,
	aimAt: Vector3,
	grip: Vector3,
	jaw: Vector3,
	fallbackAim: Vector3,
	minReach: number
): CFrame
	local localDir = safeUnit(jaw - grip, Vector3.xAxis)
	local aim = aimAt - palm
	local worldDir = if aim.Magnitude >= minReach
		then safeUnit(aim, Vector3.xAxis)
		else safeUnit(fallbackAim, Vector3.xAxis)
	local rotation = frameAlong(worldDir, Vector3.yAxis) * frameAlong(localDir, Vector3.yAxis):Inverse()
	return rotation + (palm - rotation:VectorToWorldSpace(grip))
end

return table.freeze(HeldItemRules)
