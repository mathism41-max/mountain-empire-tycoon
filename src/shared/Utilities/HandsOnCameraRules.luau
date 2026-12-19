--!strict
-- HandsOnCameraRules : règles PURES de la caméra du geste « servir » (nouvelle boucle du début ; Features.HandsOnStart éteint par défaut) : qui tient la caméra, quel mode, où est posée la vue fixe du comptoir, à quels instants. Aucun service Roblox. Propriétaire : lead-luau-developer.
--
-- - Vue du tampon (décision du créateur du 17/12 : « en vue première personne », d'après sa vidéo de référence) : vue
--   FIXE calculée d'après le COMPTOIR, jamais d'après le personnage (caché pour le joueur pendant la vue) : dans la
--   cabane du guichet, à hauteur d'yeux, plongeante ; le plateau dans le bas de l'écran, le client en face. Vecteur
--   « haut » : toujours la verticale (Controllers/HandsOnCameraController).
-- - Lot de tampons (décision du créateur du 18/12 : 1 appui = 1 forfait) : la vue s'ouvre au 1er coup et reste ouverte
--   jusqu'au dernier (aucun aller-retour). Chaque appui ajoute UNE frappe au plan (Hit), même pendant l'entrée de la
--   vue ou juste après la frappe d'avant : elles s'enchaînent, aucune n'est perdue. Le lot fini autrement (abandonné,
--   Léa) : Close.
-- - Un seul propriétaire de caméra à la fois (tampon, écran du PC) ; rien pendant une cinématique.
-- - Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnCameraRules.Mode(attribute): Mode            -- absent ou inconnu : "View" (par défaut)
--   HandsOnCameraRules.CanTake(owner, custom, busy): boolean
--   HandsOnCameraRules.CanRelease(owner, name, scriptable, busy): (boolean, boolean) -- (lâche, rend le type Custom)
--   HandsOnCameraRules.View(tray, forward, groundY, values?): (Vector3, Vector3)?  -- (œil, point regardé) ; nil : invalide
--   HandsOnCameraRules.TuneKeys, TuneAttribute(key), Default(key), Value(key, override)  -- réglages d'essai
--   HandsOnCameraRules.Plan(now, settleAt, view, left?, placed?): Plan  -- 1er coup d'un lot : instants de la vue et de
--     la scène ; `left` : coups qui restent dans le lot (absent : 0) ; `placed` : la vue est déjà posée
--   HandsOnCameraRules.Hit(plan, now, count, left): Plan  -- coup(s) suivant(s) du même lot
--   HandsOnCameraRules.WaitPlan(now, settleAt): Plan    -- comptoir vide : vue posée qui attend ; IsWaiting(plan)
--   HandsOnCameraRules.Close(plan, now): Plan           -- lot fini sans nouveau coup (même plan s'il est déjà fini)
--   HandsOnCameraRules.LeftCounter(plan, distance): boolean -- en plein lot, le joueur s'est éloigné du plateau
--   HandsOnCameraRules.ShouldEnd(now, plan, alive, on): boolean

local HandsOnPoses = require(script.Parent.HandsOnPoses)
local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

local HandsOnCameraRules = {}

-- "View" : vue fixe du comptoir (par défaut). "Free" : caméra du joueur, champ resserré un instant. "Off" : rien.
-- "Plongee", "C", "A" : anciens essais (MET_Debug « HandsOnCamera »).
export type Mode = "View" | "Free" | "Off" | "Plongee" | "C" | "A"

export type Plan = {
	view: boolean, -- la vue du comptoir est prise
	viewAt: number, -- la caméra part vers la vue (le joueur est en place)
	sceneAt: number, -- la scène des objets commence (la caméra est posée)
	hits: { number }, -- heure de chaque frappe du lot, dans l'ordre : sons, encre, choc
	impactAt: number, -- la dernière frappe du plan
	open: boolean, -- il reste des coups dans le lot : la vue attend
	leaveAt: number?, -- les forfaits repartent vers les clients (nil tant que le lot est ouvert)
	backAt: number, -- la caméra repart vers celle du joueur
	endAt: number, -- tout est rendu
	limitAt: number, -- délai de sécurité : tout est rendu quoi qu'il arrive
}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function HandsOnCameraRules.Mode(attribute: unknown): Mode
	if attribute == "Fov" or attribute == "Free" then
		return "Free"
	elseif attribute == "Off" or attribute == "Plongee" or attribute == "C" or attribute == "A" then
		return attribute :: Mode
	end
	return "View"
end

-- Prendre la caméra : seulement si personne ne la tient (`owner` nil), si elle est celle du joueur (`custom`) et si
-- aucune cinématique n'est en cours (`busy`).
function HandsOnCameraRules.CanTake(owner: unknown, custom: unknown, busy: unknown): boolean
	return owner == nil and custom == true and busy ~= true
end

-- Rendre la caméra : seul celui qui la tient la lâche ; son type n'est remis à celui du joueur que si elle est
-- encore scriptée et qu'aucune cinématique ne l'a reprise entre-temps (elle la rendra elle-même).
function HandsOnCameraRules.CanRelease(
	owner: unknown,
	name: unknown,
	scriptable: unknown,
	busy: unknown
): (boolean, boolean)
	if owner == nil or owner ~= name then
		return false, false
	end
	return true, scriptable == true and busy ~= true
end

-- Réglages de la vue et des objets (Config StampView / StampProps, nombres seulement), dans l'ordre d'affichage.
-- MET_Debug « HandsOnView » peut les remplacer le temps d'une session (attribut Player TuneAttribute(key)).
HandsOnCameraRules.RescueStillSeconds = 1 -- s d'immobilité avant de rendre une caméra restée scriptée sans propriétaire

HandsOnCameraRules.TuneKeys = table.freeze({
	"EyeHeightStuds",
	"BackStuds",
	"SideStuds",
	"PitchDegrees",
	"Fov",
	"PassFrontStuds",
	"PassSlideStuds",
	"PassWidthStuds",
	"LiftStuds",
	"ToolScale",
	"ToolOutStuds",
	"ToolFrontStuds",
	"SlateInStuds",
	"SlateFrontStuds",
	"SlateScale",
	"FaceTurns",
	"MarkScale",
	-- Caméra de l'écran du PC (Config PcView, storyboard du 17/12) : relue à chaque ouverture du PC.
	"PcBackStuds",
	"PcUpStuds",
	"PcFov",
})

function HandsOnCameraRules.TuneAttribute(key: string): string
	return "HandsOnTune_" .. key
end

-- Valeur de la Config pour ce réglage ; nil : réglage inconnu.
function HandsOnCameraRules.Default(key: unknown): number?
	if typeof(key) ~= "string" or not table.find(HandsOnCameraRules.TuneKeys, key) then
		return nil
	end
	local value = (HandsOnStart.StampView :: any)[key]
	if value == nil then
		value = (HandsOnStart.StampProps :: any)[key]
	end
	if value == nil then
		value = (HandsOnStart.PcView :: any)[key]
	end
	return if typeof(value) == "number" then value else nil
end

-- Valeur à utiliser : le réglage d'essai s'il est un nombre fini (borné : jamais de caméra à l'infini ni d'objet de
-- taille nulle), sinon la Config. Réglage inconnu : 0.
function HandsOnCameraRules.Value(key: string, override: unknown): number
	local default = HandsOnCameraRules.Default(key)
	if default == nil then
		return 0
	end
	if not finite(override) then
		return default
	end
	local value = override :: number
	if key == "Fov" or key == "PcFov" then
		return math.clamp(value, 20, 110)
	elseif key == "PcBackStuds" then
		return math.clamp(value, 1, 20) -- jamais derrière l'écran
	elseif key == "PcUpStuds" then
		return math.clamp(value, -3, 5)
	elseif key == "PitchDegrees" then
		return math.clamp(value, -30, 80)
	elseif key == "PassWidthStuds" or key == "ToolScale" or key == "SlateScale" then
		return math.clamp(value, 0.2, 5)
	elseif key == "MarkScale" then
		return math.clamp(value, 0.2, 3)
	elseif key == "FaceTurns" then
		return math.floor(value + 0.5) % 4 -- quarts de tour entiers
	end
	return math.clamp(value, -20, 20)
end

export type ViewValues = { EyeHeightStuds: number, BackStuds: number, SideStuds: number, PitchDegrees: number }

-- Vue fixe du tampon, d'après le COMPTOIR seulement. `tray` : ancre du plateau ; `forward` : de l'employé vers le
-- client ; `groundY` : hauteur du sol au comptoir ; `values` : réglages (défaut : Config). L'œil est derrière l'ancre,
-- à hauteur d'yeux ; le regard part droit vers le client, incliné de PitchDegrees sous l'horizon. Rend l'œil et un
-- point regardé (à 4 studs).
function HandsOnCameraRules.View(
	tray: Vector3,
	forward: Vector3,
	groundY: number,
	values: ViewValues?
): (Vector3?, Vector3?)
	local flat = Vector3.new(forward.X, 0, forward.Z)
	if flat.Magnitude < 1e-3 or not finite(groundY) or tray.X ~= tray.X or tray.Y ~= tray.Y or tray.Z ~= tray.Z then
		return nil, nil
	end
	flat = flat.Unit
	local v: ViewValues = values or (HandsOnStart.StampView :: any)
	local along = flat:Cross(Vector3.yAxis) -- le long du comptoir
	local eye = Vector3.new(tray.X, groundY + v.EyeHeightStuds, tray.Z) - flat * v.BackStuds + along * v.SideStuds
	local pitch = math.rad(v.PitchDegrees)
	local look = flat * math.cos(pitch) - Vector3.yAxis * math.sin(pitch)
	return eye, eye + look * 4
end

-- Lot ouvert : la vue attend le coup suivant un peu plus longtemps que le serveur (StampLotIdleSeconds), qui dit
-- lui-même quand le lot est fini ; ce délai ne sert que si sa réponse se perd.
local OPEN_MARGIN = 1

-- Fin du plan d'après sa dernière frappe. Écrit dans `plan` (toujours une table neuve de l'appelant).
local function finish(plan: Plan, now: number, left: number): Plan
	local v = HandsOnStart.StampView
	plan.impactAt = plan.hits[#plan.hits]
	plan.open = left > 0
	if plan.open then
		plan.leaveAt = nil
		plan.backAt = math.max(plan.impactAt, now + HandsOnStart.StampLotIdleSeconds) + OPEN_MARGIN
	else
		local leaveAt = math.max(plan.impactAt + HandsOnPoses.StampLeaveDelay, now)
		plan.leaveAt = leaveAt
		plan.backAt = leaveAt + HandsOnPoses.StampLeaveSeconds
	end
	plan.endAt = if plan.view then plan.backAt + v.OutSeconds else plan.backAt
	plan.limitAt = math.max(now + v.MaxSeconds, plan.endAt + 0.5)
	return plan
end

-- Instants du 1er coup de tampon d'un lot. `settleAt` : le joueur est en place contre le comptoir (jamais de vue pendant son
-- déplacement). Sans vue (`view` faux) : la scène des objets part dès que le joueur est en place.
-- `placed` : un lot en suit un autre, la vue est encore posée (aucune entrée, le joueur est déjà en place).
function HandsOnCameraRules.Plan(now: number, settleAt: unknown, view: boolean, left: number?, placed: boolean?): Plan
	local v = HandsOnStart.StampView
	local start = now
	if finite(settleAt) and not placed then
		start = math.clamp(settleAt :: number, now, now + v.SettleMaxSeconds)
	end
	local sceneAt = if view and not placed then start + v.InSeconds else start
	local impactAt = sceneAt + HandsOnStart.StampSceneSeconds * HandsOnStart.StampSceneImpact
	local plan: Plan = {
		view = view,
		viewAt = start,
		sceneAt = sceneAt,
		hits = { impactAt },
		impactAt = impactAt,
		open = false,
		leaveAt = nil,
		backAt = impactAt,
		endAt = impactAt,
		limitAt = impactAt,
	}
	return finish(plan, now, left or 0)
end

-- Comptoir vide (créateur, 2026-12-19) : la vue se pose et ATTEND un client. Plan sans aucune frappe, ouvert ; le 1er
-- coup de tampon prend sa suite (la vue est déjà posée) et la vue se ferme comme d'habitude à la fin du lot.
function HandsOnCameraRules.WaitPlan(now: number, settleAt: unknown): Plan
	local v = HandsOnStart.StampView
	local start = if finite(settleAt) then math.clamp(settleAt :: number, now, now + v.SettleMaxSeconds) else now
	local backAt = start + v.InSeconds + v.WaitMaxSeconds
	return {
		view = true,
		viewAt = start,
		sceneAt = start + v.InSeconds,
		hits = {},
		impactAt = backAt,
		open = true,
		leaveAt = nil,
		backAt = backAt,
		endAt = backAt + v.OutSeconds,
		limitAt = backAt + v.OutSeconds + 0.5,
	}
end

function HandsOnCameraRules.IsWaiting(plan: Plan?): boolean
	return plan ~= nil and plan.open and #plan.hits == 0
end

-- `count` coups de plus dans le même lot (1 d'ordinaire ; plus si deux appuis arrivent dans la même image). Chaque
-- frappe vient vite après l'appui, et jamais collée à la précédente. Le plan d'entrée n'est pas modifié.
function HandsOnCameraRules.Hit(plan: Plan, now: number, count: number, left: number): Plan
	local after = table.clone(plan)
	after.hits = table.clone(plan.hits)
	for _ = 1, math.max(math.floor(count), 1) do
		local last = after.hits[#after.hits]
		table.insert(
			after.hits,
			math.max(now + HandsOnStart.StampHitLeadSeconds, last + HandsOnStart.StampHitGapSeconds)
		)
	end
	return finish(after, now, left)
end

function HandsOnCameraRules.Close(plan: Plan, now: number): Plan
	if not plan.open then
		return plan
	end
	return finish(table.clone(plan), now, 0)
end

-- En plein lot seulement (au dernier coup, la vue se ferme d'elle-même). Distance inconnue : non.
function HandsOnCameraRules.LeftCounter(plan: Plan, distance: unknown): boolean
	return plan.open and finite(distance) and (distance :: number) > HandsOnStart.StampView.LeaveStuds
end

-- La vue doit-elle être rendue TOUT DE SUITE ? Joueur mort ou sans personnage, boucle éteinte, délai de sécurité.
-- Où en est la vue à l'instant `now` : "Wait" (le joueur se place), "FadeIn" (fondu d'entrée de `fadeIn` s, la caméra
-- n'est pas encore prise), "View" (vue posée), "FadeOut" (fondu de sortie de `fadeOut` s), "Done". Sans vue : "Done".
export type Phase = "Wait" | "FadeIn" | "View" | "FadeOut" | "Done"
function HandsOnCameraRules.Phase(now: number, plan: Plan, fadeIn: number, fadeOut: number): Phase
	if not plan.view or now ~= now then
		return "Done"
	elseif now < plan.viewAt then
		return "Wait"
	elseif now < plan.viewAt + fadeIn then
		return "FadeIn"
	elseif now < plan.backAt then
		return "View"
	elseif now < plan.backAt + fadeOut then
		return "FadeOut"
	end
	return "Done"
end

-- Mort, personnage retiré ou nouveau personnage pendant la vue, À N'IMPORTE QUELLE PHASE : ce qu'il faut défaire.
-- `cancel` : la tâche de la vue s'arrête (même avant que la vue soit posée) ; `unfade` : le noir est levé ; `restore` :
-- la caméra, le champ, le personnage et les pièces de la cabane sont rendus (seulement si la vue les avait pris).
function HandsOnCameraRules.Abort(phase: Phase): { cancel: boolean, unfade: boolean, restore: boolean }
	return {
		cancel = phase ~= "Done",
		unfade = phase == "FadeIn" or phase == "View" or phase == "FadeOut",
		restore = phase == "View" or phase == "FadeOut",
	}
end

-- Filet de sécurité après une réapparition : la caméra est restée scriptée, immobile depuis `stillSeconds`, sans
-- propriétaire (ni tampon, ni PC) et sans cinématique : elle est rendue au joueur.
function HandsOnCameraRules.Rescue(scriptable: unknown, owner: unknown, busy: unknown, stillSeconds: unknown): boolean
	return scriptable == true
		and owner == nil
		and busy ~= true
		and typeof(stillSeconds) == "number"
		and stillSeconds == stillSeconds
		and stillSeconds >= HandsOnCameraRules.RescueStillSeconds
end

function HandsOnCameraRules.ShouldEnd(now: number, plan: Plan, alive: unknown, on: unknown): boolean
	return alive ~= true or on ~= true or now ~= now or now >= plan.limitAt
end

return HandsOnCameraRules
