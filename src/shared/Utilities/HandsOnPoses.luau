--!strict
-- HandsOnPoses : gestes joués PAR LE CODE dans la « nouvelle boucle du début » tant que leur animation n'est pas publiée (Config/HandsOnStart.Animations à 0) : coup de tampon, skis tenus, remise des skis, client qui montre le râtelier, joie pouce levé, pied qui tape. Règles pures. Propriétaire : lead-luau-developer.
--
-- - Angles en radians, pour un personnage R15. Convention des gestes déjà dans le jeu (Utilities/KidPassRules,
--   Utilities/AutoServeRules) : épaule ou coude, rotation autour de X > 0 = le bras monte vers l'avant ; `out` > 0 = le
--   bras s'écarte du corps (le signe est retourné pour le bras gauche par Transforms) ; cheville, X > 0 = la pointe du
--   pied se lève ; `waist` > 0 = le buste tourne vers la gauche du personnage ; `hop` en studs (petit saut).
-- - Skill motion-design : montée en Cubic Out, coup du tampon accéléré (anticipation puis frappe), retour en douceur ;
--   jamais linéaire. `reduced` (« Réduire les mouvements ») : gestes deux fois plus petits, aucun saut.
-- - Rien n'est décidé ici : le serveur dit ce qui se passe, ces poses le montrent. Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnPoses.Stamp(t, reduced?): Pose      -- 0..StampSeconds ; StampImpact : instant de la frappe
--   HandsOnPoses.StampHand(t): (height, weight) -- main droite guidée vers le forfait posé (0 = contact)
--   HandsOnPoses.Squash(t): number             -- hauteur du tampon (1 = repos, < 1 = écrasé à la frappe)
--   HandsOnPoses.StampScene(t): Scene          -- objets du comptoir : forfait qui glisse, tampon posé qui frappe
--   HandsOnPoses.StampLot(now, sceneAt, hits, leaveAt?): LotScene -- la même scène pour un lot : un forfait par coup
--   HandsOnPoses.Carry(look): Pose             -- skis tenus : "Pair" | "Bundle" (bras le long du corps)
--   HandsOnPoses.Give(t, reduced?): Pose       -- 0..GiveSeconds
--   HandsOnPoses.Point(t, turn): Pose          -- client : il montre le râtelier (`turn` : angle vers lui, rad)
--   HandsOnPoses.Happy(t, reduced?): Pose      -- client : pouce levé et petit saut, 0..HappySeconds
--   HandsOnPoses.TapFoot(t): Pose              -- client impatient : boucle de TapSeconds
--   HandsOnPoses.Transforms(pose): { [string]: CFrame }  -- par nom de joint R15 (RightShoulder, LeftElbow, Root…)
--   HandsOnPoses.Rest: Pose

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

export type Pose = {
	rShoulder: number,
	rOut: number,
	rElbow: number,
	lShoulder: number,
	lOut: number,
	lElbow: number,
	waist: number,
	hop: number,
	foot: number, -- cheville droite
}

local HandsOnPoses = {}

HandsOnPoses.StampSeconds = HandsOnStart.StampSeconds
HandsOnPoses.StampImpact = HandsOnStart.StampSeconds * 0.42 -- la frappe : le son et la trace d'encre partent ici
HandsOnPoses.GiveSeconds = HandsOnStart.GiveSeconds
HandsOnPoses.GiveRelease = HandsOnStart.GiveSeconds * 0.35 -- les bras sont tendus : la paire change de mains
HandsOnPoses.HappySeconds = HandsOnStart.HappySeconds
HandsOnPoses.PointSeconds = 1.3
HandsOnPoses.TapSeconds = 1.5 -- une boucle : deux petits coups de pied
HandsOnPoses.ReducedScale = 0.5

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function rest(): Pose
	return { rShoulder = 0, rOut = 0, rElbow = 0, lShoulder = 0, lOut = 0, lElbow = 0, waist = 0, hop = 0, foot = 0 }
end

HandsOnPoses.Rest = table.freeze(rest())

local function outCubic(a: number): number
	local x = 1 - math.clamp(a, 0, 1)
	return 1 - x * x * x
end

local function inQuad(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Part du geste entre `from` et `to` (0 avant, 1 après).
local function span(u: number, from: number, to: number): number
	return math.clamp((u - from) / (to - from), 0, 1)
end

local function scaled(pose: Pose, reduced: boolean?): Pose
	if reduced then
		for key, value in pose :: any do
			(pose :: any)[key] = value * HandsOnPoses.ReducedScale
		end
		pose.hop = 0
	end
	return pose
end

local function progress(t: unknown, total: number): number?
	if not finite(t) or (t :: number) <= 0 or (t :: number) >= total then
		return nil
	end
	return (t :: number) / total
end

-- Coup de tampon (mains alignées sur la version de l'Art, Player_StampPass : TAMPON MAIN DROITE, forfait main
-- gauche) : la main gauche tient le forfait posé devant soi ; la main droite lève le tampon (anticipation), frappe
-- (accélérée), reste une fraction de seconde, puis tout revient.
function HandsOnPoses.Stamp(t: unknown, reduced: boolean?): Pose
	local u = progress(t, HandsOnPoses.StampSeconds)
	local pose = rest()
	if u == nil then
		return pose
	end
	-- Main gauche : elle va au forfait vite, reste, revient à la fin.
	local hold = outCubic(span(u, 0, 0.18)) * (1 - smooth(span(u, 0.78, 1)))
	pose.lShoulder = math.rad(58) * hold
	pose.lElbow = math.rad(42) * hold
	pose.lOut = math.rad(-14) * hold
	-- Main droite : levée (0 à 0,30), frappe (0,30 à 0,42), arrêt (jusqu'à 0,56), retour.
	local lift = outCubic(span(u, 0.04, 0.3))
	local strike = inQuad(span(u, 0.3, 0.42))
	local back = smooth(span(u, 0.56, 0.95))
	local high, low = math.rad(118), math.rad(62)
	pose.rShoulder = (high * lift + (low - high) * strike) * (1 - back)
	pose.rElbow = (math.rad(28) * lift + math.rad(30) * strike) * (1 - back)
	pose.rOut = math.rad(-16) * lift * (1 - back)
	return scaled(pose, reduced)
end

-- Main droite guidée vers le forfait POSÉ sur le comptoir (le tampon doit vraiment le toucher) : `height` = hauteur
-- de la main au-dessus du point de contact (1 = tampon levé, 0 = il touche le forfait) ; `weight` = part du guidage
-- (0 = bras libre, 1 = main exactement sur sa cible). Mêmes temps que Stamp : contact à StampImpact, tenu jusqu'à 0,56.
function HandsOnPoses.StampHand(t: unknown): (number, number)
	local u = progress(t, HandsOnPoses.StampSeconds)
	if u == nil then
		return 1, 0
	end
	local strike = inQuad(span(u, 0.3, 0.42))
	local back = smooth(span(u, 0.56, 0.95))
	local height = (1 - strike) + 0.6 * back
	local weight = outCubic(span(u, 0, 0.22)) * (1 - smooth(span(u, 0.72, 1)))
	return math.clamp(height, 0, 1), weight
end

-- Hauteur du tampon (écrasement « cartoon ») : 1 au repos, 0,55 à la frappe, petit dépassement à 1,08, puis 1.
function HandsOnPoses.Squash(t: unknown): number
	local u = progress(t, HandsOnPoses.StampSeconds)
	if u == nil or u < 0.42 then
		return 1
	elseif u < 0.47 then
		return 1 - 0.45 * span(u, 0.42, 0.47)
	elseif u < 0.56 then
		return 0.55 + 0.53 * outCubic(span(u, 0.47, 0.56))
	end
	return 1.08 - 0.08 * smooth(span(u, 0.56, 0.66))
end

-- Scène du tampon vue du comptoir (17/12, d'après la référence du créateur : ce sont les OBJETS qui bougent, pas de
-- main à l'écran). 0..StampSceneSeconds :
--   slide 0→1 : le forfait glisse du côté client vers le milieu du plateau ;
--   lift : hauteur du tampon au-dessus de sa frappe (1 = levé au plus haut, 0 = sur le forfait) ; `reach` 0→1 : il
--     quitte son encreur pour venir au-dessus du forfait (et y retourne après la frappe) ;
--   squash : écrasement à la frappe (1 = repos) ; ink 0→1 : la trace d'encre apparaît ; shake : choc du plateau
--     (1 à la frappe, retombe vite) ; leave 0→1 : le forfait repart vers le client.
export type Scene = {
	slide: number,
	reach: number,
	lift: number,
	squash: number,
	ink: number,
	shake: number,
	leave: number,
	hit: boolean, -- la frappe a eu lieu
}

HandsOnPoses.StampSceneSeconds = HandsOnStart.StampSceneSeconds
HandsOnPoses.StampSceneImpact = HandsOnStart.StampSceneSeconds * HandsOnStart.StampSceneImpact

function HandsOnPoses.StampScene(t: unknown): Scene
	local u = progress(t, HandsOnPoses.StampSceneSeconds)
	local scene: Scene = { slide = 0, reach = 0, lift = 0, squash = 1, ink = 0, shake = 0, leave = 0, hit = false }
	if u == nil then
		if finite(t) and (t :: number) > 0 then
			-- Après la scène : forfait reparti, tampon revenu sur son encreur.
			scene.slide, scene.ink, scene.leave, scene.hit = 1, 1, 1, true
		end
		return scene
	end
	local impact = HandsOnStart.StampSceneImpact
	scene.hit = u >= impact
	scene.slide = outCubic(span(u, 0, 0.17))
	-- Le tampon quitte l'encreur en se levant, frappe, puis y retourne.
	local up = outCubic(span(u, 0.1, impact - 0.09))
	local down = inQuad(span(u, impact - 0.07, impact))
	local back = smooth(span(u, impact + 0.12, impact + 0.37))
	scene.reach = up * (1 - back)
	scene.lift = if u < impact then up * (1 - down) else outCubic(span(u, impact + 0.1, impact + 0.3)) * (1 - back)
	local hold = span(u, impact, impact + 0.1)
	scene.squash = if scene.hit then 1 - 0.3 * (1 - smooth(hold)) else 1
	scene.ink = if scene.hit then outCubic(span(u, impact, impact + 0.12)) else 0
	scene.shake = if scene.hit then 1 - smooth(span(u, impact, impact + 0.16)) else 0
	scene.leave = smooth(span(u, impact + 0.3, 1))
	return scene
end

-- Scène d'un LOT de tampons (18/12 : 1 appui = 1 forfait). `hits` : heure de chaque frappe, dans l'ordre (une au moins) ;
-- `sceneAt` : début de la scène ; `leaveAt` : les forfaits repartent (nil : le lot n'est pas fini, ils restent). Le
-- 1er coup est exactement StampScene ; chaque coup suivant pose un forfait de plus sur la pile et le frappe vite
-- (StampHitLeadSeconds). Au dernier, tous repartent ensemble.
--   aim : forfait visé par le tampon (1, 2… ; entre deux : il passe de l'un à l'autre) ; struck : frappes déjà faites ;
--   passes : pour chaque frappe, `slide` 0→1 (0 : pas encore là) et `ink` 0→1.
export type LotPass = { slide: number, ink: number }
export type LotScene = {
	reach: number,
	lift: number,
	squash: number,
	shake: number,
	leave: number,
	aim: number,
	struck: number,
	passes: { LotPass },
}

-- Après la dernière frappe : temps d'arrêt, puis durée du départ des forfaits (mêmes instants que StampScene).
HandsOnPoses.StampLeaveDelay = HandsOnStart.StampSceneSeconds * 0.3
HandsOnPoses.StampLeaveSeconds = HandsOnStart.StampSceneSeconds * (0.7 - HandsOnStart.StampSceneImpact)
local QUICK_LIFT = 0.7 -- coup suivant : tampon levé moins haut

function HandsOnPoses.StampLot(now: number, sceneAt: number, hits: { number }, leaveAt: number?): LotScene
	local lead = HandsOnStart.StampHitLeadSeconds
	local inkSeconds = HandsOnStart.StampSceneSeconds * 0.12
	local struck = 0
	local passes: { LotPass } = {}
	for index, at in hits do
		if now >= at then
			struck = index
		end
		passes[index] = {
			-- Le 1er arrive avec la scène ; les suivants, juste avant leur frappe.
			slide = if index == 1
				then HandsOnPoses.StampScene(now - sceneAt).slide
				else outCubic(span(now, at - lead, at - lead * 0.3)),
			ink = if now >= at then outCubic(span(now, at, at + inkSeconds)) else 0,
		}
	end
	local base = if struck == 0
		then HandsOnPoses.StampScene(now - sceneAt)
		else HandsOnPoses.StampScene(HandsOnPoses.StampSceneImpact + (now - hits[struck]))
	local scene: LotScene = {
		reach = base.reach,
		lift = base.lift,
		squash = base.squash,
		shake = base.shake,
		leave = if leaveAt then smooth(span(now, leaveAt, leaveAt + HandsOnPoses.StampLeaveSeconds)) else 0,
		aim = math.max(struck, 1),
		struck = struck,
		passes = passes,
	}
	local nextAt = hits[struck + 1]
	if struck > 0 and nextAt ~= nil and now > nextAt - lead then
		local p = span(now, nextAt - lead, nextAt)
		local toward = outCubic(p / 0.4)
		scene.aim = struck + toward
		scene.reach = base.reach + (1 - base.reach) * toward
		scene.squash = base.squash + (1 - base.squash) * toward
		scene.lift = if p < 0.5
			then base.lift + (QUICK_LIFT - base.lift) * outCubic(p / 0.5)
			else QUICK_LIFT * (1 - inQuad((p - 0.5) / 0.5))
	end
	return scene
end

-- Skis tenus : le bras droit reste LE LONG DU CORPS, sans plier (les paires sont soudées debout à la main, talon
-- au-dessus du sol : Services/HandsOnService) ; à peine écarté pour une paire, un peu plus pour un fagot. La pose
-- remplace celle de la marche : les skis ne se balancent pas.
function HandsOnPoses.Carry(look: unknown): Pose
	local pose = rest()
	if look == "Pair" then
		pose.rOut = math.rad(3)
	elseif look == "Bundle" then
		pose.rOut = math.rad(8)
	end
	return pose
end

-- Remise des skis : les deux bras se tendent vers le client, un court arrêt, retour.
function HandsOnPoses.Give(t: unknown, reduced: boolean?): Pose
	local u = progress(t, HandsOnPoses.GiveSeconds)
	local pose = rest()
	if u == nil then
		return pose
	end
	local reach = outCubic(span(u, 0, 0.35)) * (1 - smooth(span(u, 0.55, 1)))
	-- Bras tendus à hauteur d'épaule, presque droits : la paire est tenue DEBOUT devant soi, à bout de bras.
	pose.rShoulder = math.rad(84) * reach
	pose.lShoulder = math.rad(80) * reach
	pose.rElbow = math.rad(6) * reach
	pose.lElbow = math.rad(10) * reach
	pose.rOut = math.rad(-6) * reach
	pose.lOut = math.rad(-6) * reach
	return scaled(pose, reduced)
end

-- Le client montre le râtelier : le buste tourne vers lui (60° au plus), le bras droit se tend, puis revient.
function HandsOnPoses.Point(t: unknown, turn: unknown): Pose
	local u = progress(t, HandsOnPoses.PointSeconds)
	local pose = rest()
	if u == nil then
		return pose
	end
	local angle = if finite(turn) then math.clamp(turn :: number, -math.rad(60), math.rad(60)) else 0
	local reach = outCubic(span(u, 0, 0.25)) * (1 - smooth(span(u, 0.7, 1)))
	pose.waist = angle * reach
	pose.rShoulder = math.rad(84) * reach
	pose.rElbow = math.rad(8) * reach
	return pose
end

-- Joie : pouce levé bien haut et deux petits sauts.
function HandsOnPoses.Happy(t: unknown, reduced: boolean?): Pose
	local u = progress(t, HandsOnPoses.HappySeconds)
	local pose = rest()
	if u == nil then
		return pose
	end
	local up = outCubic(span(u, 0, 0.2)) * (1 - smooth(span(u, 0.75, 1)))
	pose.rShoulder = math.rad(150) * up
	pose.rElbow = math.rad(24) * up
	pose.rOut = math.rad(12) * up
	pose.lShoulder = math.rad(18) * up
	-- Deux sauts (0,05 à 0,40 et 0,40 à 0,75) : un demi-sinus chacun, le 2e plus petit.
	if u > 0.05 and u < 0.4 then
		pose.hop = 0.55 * math.sin(math.pi * span(u, 0.05, 0.4))
	elseif u >= 0.4 and u < 0.75 then
		pose.hop = 0.3 * math.sin(math.pi * span(u, 0.4, 0.75))
	end
	return scaled(pose, reduced)
end

-- Impatience : la pointe du pied droit se lève et retombe deux fois par boucle, le buste se balance à peine.
function HandsOnPoses.TapFoot(t: unknown): Pose
	local pose = rest()
	if not finite(t) then
		return pose
	end
	local u = ((t :: number) % HandsOnPoses.TapSeconds) / HandsOnPoses.TapSeconds
	local beat = (u * 2) % 1 -- deux coups par boucle
	local raised = if beat < 0.55 then math.sin(math.pi * beat / 0.55) else 0
	pose.foot = math.rad(24) * raised
	pose.waist = math.rad(3) * math.sin(u * 2 * math.pi)
	pose.lShoulder = math.rad(10)
	pose.lElbow = math.rad(70) -- main sur la hanche
	pose.lOut = math.rad(18)
	return pose
end

-- Transform de chaque joint R15 pour cette pose (le bras gauche est le miroir du droit).
function HandsOnPoses.Transforms(pose: Pose): { [string]: CFrame }
	return {
		RightShoulder = CFrame.Angles(pose.rShoulder, 0, 0) * CFrame.Angles(0, 0, pose.rOut),
		RightElbow = CFrame.Angles(pose.rElbow, 0, 0),
		LeftShoulder = CFrame.Angles(pose.lShoulder, 0, 0) * CFrame.Angles(0, 0, -pose.lOut),
		LeftElbow = CFrame.Angles(pose.lElbow, 0, 0),
		Waist = CFrame.Angles(0, pose.waist, 0),
		Root = CFrame.new(0, pose.hop, 0),
		RightAnkle = CFrame.Angles(pose.foot, 0, 0),
	}
end

return table.freeze(HandsOnPoses)
