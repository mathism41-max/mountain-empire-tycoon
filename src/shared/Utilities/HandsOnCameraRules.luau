--!strict
-- HandsOnCameraRules : règles PURES de la caméra du geste « servir » (nouvelle boucle du début ; Features.HandsOnStart éteint par défaut) : qui tient la caméra, quel mode, où est posée la vue fixe du comptoir, à quels instants. Aucun service Roblox. Propriétaire : lead-luau-developer.
--
-- - Vue du tampon (décision du créateur du 17/12 : « en vue première personne », d'après sa vidéo de référence) : vue
--   FIXE calculée d'après le COMPTOIR, jamais d'après le personnage (caché pour le joueur pendant la vue) : dans la
--   cabane du guichet, à hauteur d'yeux, plongeante ; le plateau dans le bas de l'écran, le client en face. Vecteur
--   « haut » : toujours la verticale (Controllers/HandsOnCameraController).
-- - Un seul propriétaire de caméra à la fois (tampon, écran du PC) ; rien pendant une cinématique.
-- - Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnCameraRules.Mode(attribute): Mode            -- absent ou inconnu : "View" (par défaut)
--   HandsOnCameraRules.CanTake(owner, custom, busy): boolean
--   HandsOnCameraRules.CanRelease(owner, name, scriptable, busy): (boolean, boolean) -- (lâche, rend le type Custom)
--   HandsOnCameraRules.View(tray, forward, groundY, values?): (Vector3, Vector3)?  -- (œil, point regardé) ; nil : invalide
--   HandsOnCameraRules.TuneKeys, TuneAttribute(key), Default(key), Value(key, override)  -- réglages d'essai
--   HandsOnCameraRules.Plan(now, settleAt, view): Plan  -- instants de la vue et de la scène du tampon
--   HandsOnCameraRules.ShouldEnd(now, plan, alive, on): boolean

local HandsOnStart = require(script.Parent.Parent.Config.HandsOnStart)

local HandsOnCameraRules = {}

-- "View" : vue fixe du comptoir (par défaut). "Free" : caméra du joueur, champ resserré un instant. "Off" : rien.
-- "Plongee", "C", "A" : anciens essais (MET_Debug « HandsOnCamera »).
export type Mode = "View" | "Free" | "Off" | "Plongee" | "C" | "A"

export type Plan = {
	view: boolean, -- la vue du comptoir est prise
	viewAt: number, -- la caméra part vers la vue (le joueur est en place)
	sceneAt: number, -- la scène des objets commence (la caméra est posée)
	impactAt: number, -- le tampon frappe : sons, encre, choc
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

-- Instants d'un coup de tampon. `settleAt` : le joueur est en place contre le comptoir (jamais de vue pendant son
-- déplacement). Sans vue (`view` faux) : la scène des objets part dès que le joueur est en place.
function HandsOnCameraRules.Plan(now: number, settleAt: unknown, view: boolean): Plan
	local v = HandsOnStart.StampView
	local start = now
	if finite(settleAt) then
		start = math.clamp(settleAt :: number, now, now + v.SettleMaxSeconds)
	end
	local sceneAt = if view then start + v.InSeconds else start
	local backAt = sceneAt + HandsOnStart.StampSceneSeconds
	local endAt = if view then backAt + v.OutSeconds else backAt
	return {
		view = view,
		viewAt = start,
		sceneAt = sceneAt,
		impactAt = sceneAt + HandsOnStart.StampSceneSeconds * HandsOnStart.StampSceneImpact,
		backAt = backAt,
		endAt = endAt,
		limitAt = now + v.MaxSeconds,
	}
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
