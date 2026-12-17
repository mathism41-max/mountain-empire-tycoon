--!strict
-- HandsOnCameraRules : règles PURES de la caméra du geste « servir » (nouvelle boucle du début ; Features.HandsOnStart éteint par défaut) : qui tient la caméra, quel mode, où est posée la vue fixe du comptoir, à quels instants. Aucun service Roblox. Propriétaire : lead-luau-developer.
--
-- - Vue du tampon (décision du créateur du 17/12 : « en vue première personne », d'après sa vidéo de référence) : vue
--   FIXE calculée d'après le COMPTOIR, jamais d'après le personnage (caché pour le joueur pendant la vue) : derrière
--   le plateau, à hauteur d'yeux, un peu plongeante ; le plateau dans le bas de l'écran, le client en face. Vecteur
--   « haut » : toujours la verticale (Controllers/HandsOnCameraController).
-- - Un seul propriétaire de caméra à la fois (tampon, écran du PC) ; rien pendant une cinématique.
-- - Tests : tests/unit/HandsOnStart.spec.
--
-- API :
--   HandsOnCameraRules.Mode(attribute): Mode            -- absent ou inconnu : "View" (par défaut)
--   HandsOnCameraRules.CanTake(owner, custom, busy): boolean
--   HandsOnCameraRules.CanRelease(owner, name, scriptable, busy): (boolean, boolean) -- (lâche, rend le type Custom)
--   HandsOnCameraRules.View(tray, forward, groundY): (Vector3, Vector3)?  -- (œil, point regardé) ; nil : invalide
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

-- Vue fixe du tampon. `tray` : ancre du plateau (sur le dessus, près du bord côté employé) ; `forward` : de l'employé
-- vers le client ; `groundY` : hauteur du sol au comptoir. L'œil est derrière le bord du plateau, à hauteur d'yeux ;
-- le regard vise un point entre le forfait et la poitrine du client.
function HandsOnCameraRules.View(tray: Vector3, forward: Vector3, groundY: number): (Vector3?, Vector3?)
	local flat = Vector3.new(forward.X, 0, forward.Z)
	if flat.Magnitude < 1e-3 or not finite(groundY) or tray.X ~= tray.X or tray.Y ~= tray.Y or tray.Z ~= tray.Z then
		return nil, nil
	end
	flat = flat.Unit
	local view = HandsOnStart.StampView
	local edge = tray - flat * HandsOnStart.TrayInsetStuds
	local eye = Vector3.new(edge.X, groundY + view.EyeHeightStuds, edge.Z) - flat * view.BackStuds
	local target = Vector3.new(edge.X, tray.Y + view.TargetUpStuds, edge.Z) + flat * view.TargetFrontStuds
	return eye, target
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
function HandsOnCameraRules.ShouldEnd(now: number, plan: Plan, alive: unknown, on: unknown): boolean
	return alive ~= true or on ~= true or now ~= now or now >= plan.limitAt
end

return HandsOnCameraRules
