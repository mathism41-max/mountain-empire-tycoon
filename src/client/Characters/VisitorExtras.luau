--!strict
-- VisitorExtras : clips R15 du lot 2 sur les visiteurs (2026-12-10 soir) : chute rare d'un skieur qui se relève et repart, perche du téléski (TBar_Ride), mains froides à l'arrêt (Cold_RubHands), chocolat à la buvette avec gobelet (Drink_Cocoa) ; particules légères. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- Appelé par Controllers/VisitorController à chaque image, pour chaque figurant montré (fonctions à part : la boucle
-- `update` du contrôleur est déjà pleine de registres). Règles pures : Utilities/R15Rules (StageClip, FallStarts,
-- FallShownProgress, TBarCableHeight, TBarStemLength, MarksBetween ; tests/unit/R15Clips.spec) ; valeurs :
-- Config/CharacterRigs.Lot2 (fiche docs/reports/import-animations-r15-2026-12-10.md, « Lot 2 »).
-- - Chute : tirée UNE fois par descente (math.random, propre à chaque client : simple décor), seulement près de la
--   caméra, sur un rig R15 animé et si le clip est jouable ; le skieur reste assis pendant le clip (avancement figé),
--   puis rattrape sa place en RecoverSeconds (R15Rules.FallShownProgress) : aucun saut de position.
--   Relecture QA 2, S3-16 : jamais sur un rig gelé par le budget (R15Rules.CanFall) ; rattrapage fini avant la fin de
--   l'étape même si la descente accélère (FallShownProgress rattrape aussi selon l'avancement).
-- - Gestes (FallGetUp, ColdRubHands) : R15Rig.Gesture, priorité Action, par-dessus le clip courant ; un clip non
--   jouable n'est simplement pas joué (repli : la scène d'avant). TBarRide repli Ski, DrinkCocoa repli Idle.
-- - Perche : tige allongée jusqu'au câble (StationCable aux gares, PylonCable entre les pylônes), sinon le skieur
--   flotterait sous une perche de 5 studs. Le skieur reste sur l'axe de la ligne (VisitorPlaces) : la tige monte
--   droit devant lui (écart latéral avec le câble visible : point Play à vérifier).
-- - Particules (R15Fx) : jamais avec « réduire les mouvements » ni effets coupés (`fxAllowed` de l'appelant).
--
-- API :
--   VisitorExtras.Progress(figure, visitorId, stage, t, stageSeconds, rig?, near): number   -- avancement montré
--   VisitorExtras.Clip(stage, base, onSkis): ClipKey                                        -- clip de l'étape
--   VisitorExtras.Falling(figure): boolean                                                  -- assis dans la neige
--   VisitorExtras.After(figure, rig?, clip, stage, gesture, t, liftLength, fxAllowed)      -- objets, gestes, particules

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared:WaitForChild("Config"):WaitForChild("CharacterRigs"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))
local VisitorTypes = require(Shared:WaitForChild("Types"):WaitForChild("Visitor"))

local R15Fx = require(script.Parent:WaitForChild("R15Fx"))
local R15Rig = require(script.Parent:WaitForChild("R15Rig"))

local S = VisitorTypes.Stages
local LOT2 = CharacterRigs.Lot2
local FALL_SECONDS = LOT2.OneShots.FallGetUp
local DESCENTS: { [number]: boolean } = { [S.Descent] = true, [S.ChairDescent] = true }

type State = {
	visitor: number?,
	stage: number?,
	roll: number, -- tirage de la descente (0..1)
	fallAt: number?, -- os.clock() du début de la chute
	fallT: number,
	fallPlayed: boolean,
	fallCursor: number, -- temps du clip déjà parcouru (bouffées de neige)
	rubbing: boolean,
	breathCursor: number,
}

local VisitorExtras = {}

local states: { [any]: State } = setmetatable({}, { __mode = "k" }) :: any

local function stateOf(figure: any): State
	local state = states[figure]
	if state == nil then
		local made: State = {
			visitor = nil,
			stage = nil,
			roll = 1,
			fallAt = nil,
			fallT = 0,
			fallPlayed = false,
			fallCursor = 0,
			rubbing = false,
			breathCursor = 0,
		}
		states[figure] = made
		return made
	end
	return state
end

-- Avancement montré du visiteur : `t` hors chute ; figé puis rattrapé pendant et après une chute.
function VisitorExtras.Progress(
	figure: any,
	visitorId: number,
	stage: number,
	t: number,
	stageSeconds: number,
	rig: R15Rig.Rig?,
	near: boolean
): number
	local state = stateOf(figure)
	if state.visitor ~= visitorId or state.stage ~= stage then
		state.visitor, state.stage = visitorId, stage
		state.roll = math.random()
		state.fallAt = nil
		state.fallPlayed = false
		state.fallCursor = 0
	end
	if not DESCENTS[stage] or rig == nil then
		return t
	end
	local fallAt = state.fallAt
	if fallAt == nil then
		-- QA 2, S3-16 : seulement sur un rig ANIMÉ (rig.current) : jamais sur un rig proche gelé par le budget.
		local animated = (rig :: R15Rig.Rig).current ~= nil
		if
			R15Rules.CanFall(true, animated, near, R15Rig.Available().FallGetUp == true)
			and R15Rules.FallStarts(state.roll, t, stageSeconds)
		then
			state.fallAt = os.clock()
			state.fallT = t
			state.roll = 1 -- une seule chute par descente
		end
		return t
	end
	return R15Rules.FallShownProgress(t, state.fallT, os.clock() - fallAt)
end

-- Vrai pendant la chute elle-même (assis dans la neige) : pas d'inclinaison de virage.
function VisitorExtras.Falling(figure: any): boolean
	local state = states[figure]
	local fallAt = if state then state.fallAt else nil
	return fallAt ~= nil and os.clock() - fallAt < FALL_SECONDS
end

function VisitorExtras.Clip(stage: number, base: R15Rules.ClipKey, onSkis: boolean): R15Rules.ClipKey
	local onTBar = stage == S.Lift and onSkis
	local atCocoa = stage == S.Cafe or stage == S.Terrace
	return R15Rules.StageClip(base, onTBar, atCocoa)
end

local function feetOf(rig: R15Rig.Rig): Vector3
	return rig.root.Position - Vector3.new(0, rig.rootHeight, 0)
end

-- Après R15Rig.Play (VisitorController.animateR15) : perche, gobelet, gestes une fois et leurs particules.
function VisitorExtras.After(
	figure: any,
	rig: R15Rig.Rig?,
	clip: R15Rules.ClipKey,
	stage: number,
	gesture: string,
	t: number,
	liftLength: number,
	fxAllowed: boolean
)
	if rig == nil then
		return
	end
	local r = rig :: R15Rig.Rig
	local state = stateOf(figure)
	-- Perche du téléski : tige jusqu'au câble à cet endroit de la ligne.
	if clip == "TBarRide" then
		local cable = R15Rules.TBarCableHeight(t * liftLength, liftLength)
		local pivotHeight = r.rootHeight + CharacterRigs.SkiThickness + LOT2.TBar.PivotOffset.Y
		R15Rig.SetHanger(r, R15Rules.TBarStemLength(cable, pivotHeight))
	else
		R15Rig.SetHanger(r, nil)
	end
	-- Gobelet de chocolat (repère CupGrip) et vapeur légère.
	local drinking = clip == "DrinkCocoa" and r.current == "DrinkCocoa"
	local cup = R15Rig.SetProp(r, "Cup", drinking)
	if cup then
		R15Fx.Steam(cup, drinking and fxAllowed)
	end
	local animated = r.current ~= nil -- figé au loin : aucun geste
	-- Chute : geste lancé une fois, bouffées de neige au bassin puis aux cuisses.
	if state.fallAt ~= nil and DESCENTS[stage] then
		if not state.fallPlayed and animated then
			state.fallPlayed = true
			R15Rig.Gesture(r, "FallGetUp")
		end
		local played = R15Rig.GestureTime(r, "FallGetUp")
		if played then
			for _, index in R15Rules.MarksBetween(LOT2.Fall.PuffAt, state.fallCursor, played) do
				R15Fx.Puff("Snow", feetOf(r) + Vector3.new(0, LOT2.Fall.PuffHeight[index], 0), fxAllowed)
			end
			state.fallCursor = played
		end
	end
	-- Mains froides : le geste « frotter » de la file (VisitorMotion.QueueGesture) joue Cold_RubHands, une fois par
	-- fenêtre ; buée devant les mains.
	local rubbing = gesture == "Rub" and animated
	if rubbing and not state.rubbing then
		R15Rig.Gesture(r, "ColdRubHands")
		state.breathCursor = 0
	end
	state.rubbing = rubbing
	local cold = R15Rig.GestureTime(r, "ColdRubHands")
	if cold then
		for _ in R15Rules.MarksBetween({ LOT2.Cold.BreathAt }, state.breathCursor, cold) do
			local ahead = r.root.CFrame.LookVector * LOT2.Cold.BreathAhead
			R15Fx.Puff("Breath", feetOf(r) + ahead + Vector3.new(0, LOT2.Cold.BreathHeight, 0), fxAllowed)
		end
		state.breathCursor = cold
	end
end

return VisitorExtras
