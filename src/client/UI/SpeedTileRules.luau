--!strict
-- SpeedTileRules : règles PURES de la tuile « Vitesse ×2 » du début (HUD, UI/RefonteHud) : état affiché, changement à fêter, porte de la touche et texte de la touche selon l'appareil. Propriétaire : ui-ux.
-- Spécification : docs/ui/PRISE_EN_MAIN_ULTRA.md §3 (DEC-071 point 3, lot U1-UI-2). Aucun service, aucune Instance :
-- testé par tests/unit/U1Ui2.spec.luau.
--
-- - État : "Hidden" (×2 plus disponible : skis reçus, ou état du serveur pas encore connu), "Off", "On". L'état vient
--   TOUJOURS du serveur (attributs EarlySpeedOn / EarlySpeedAvailable) : la tuile n'affiche jamais un état deviné.
-- - Changement : la 1re lecture (chargement, état inconnu avant) ne déclenche rien (ni son ni message) ; ensuite
--   Off -> On « On », On -> Off « Off », visible -> caché « Retire » (message des skis), caché -> visible « Appear ».
-- - Porte : la touche (L1 / clavier) et la tuile ne font rien pendant une cinématique, une fenêtre de la refonte (dont le
--   carrousel de prise en main, qui lit aussi L1), les Paramètres, un gel, la construction ou la dameuse. Aucun refus
--   affiché (spec §3.3 : le choix reste tel quel).
-- - Touches : lues dans Config/InputActions (action SpeedToggle) pour que la tuile, le carrousel et les messages disent
--   toujours la VRAIE touche, même si le Lead la change (L1 / G aujourd'hui ; V proposé par la spec).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InputActions =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("InputActions"))

export type TileState = "Hidden" | "Off" | "On"
export type Change = "None" | "Appear" | "On" | "Off" | "Retire"
export type Device = "Gamepad" | "KeyboardMouse" | "Touch"

export type Gate = {
	playing: boolean, -- cinématique en cours
	blocked: boolean, -- gel, menu, Paramètres, construction, dameuse (Refonte.computeBlocked)
	windowOpen: boolean, -- fenêtre de la refonte ouverte (cadeau, Ma station, amélioration…)
	carousel: boolean, -- carrousel de prise en main ouvert (fenêtre ou bandeau de la carte 4)
}

local ACTION = "SpeedToggle"

-- Noms affichés des boutons de manette (PS5 d'abord, D6), comme InputController.
local PAD_NAMES: { [string]: string } = {
	ButtonA = "Croix",
	ButtonB = "Rond",
	ButtonX = "Carré",
	ButtonY = "Triangle",
	ButtonL1 = "L1",
	ButtonR1 = "R1",
	ButtonL2 = "L2",
	ButtonR2 = "R2",
	ButtonL3 = "L3",
	ButtonR3 = "R3",
}

local SpeedTileRules = {}

function SpeedTileRules.State(known: boolean, available: boolean, on: boolean): TileState
	if not known or not available then
		return "Hidden"
	end
	return if on then "On" else "Off"
end

-- `previous` nil : première lecture (rien à fêter).
function SpeedTileRules.ChangeOf(previous: TileState?, current: TileState): Change
	if previous == nil or previous == current then
		return "None"
	end
	if current == "Hidden" then
		return "Retire"
	end
	if previous == "Hidden" then
		return "Appear"
	end
	return if current == "On" then "On" else "Off"
end

function SpeedTileRules.CanToggle(gate: Gate): boolean
	return not (gate.playing or gate.blocked or gate.windowOpen or gate.carousel)
end

-- Première touche liée à l'action SpeedToggle pour un appareil (nom de l'Enum.KeyCode), nil si aucune.
function SpeedTileRules.BindingKey(device: "Gamepad" | "KeyboardMouse"): string?
	for _, context in InputActions.Contexts do
		for _, action in context.actions do
			if action.name == ACTION then
				for _, binding in action.bindings do
					if binding.device == device and binding.key ~= nil then
						return binding.key
					end
				end
			end
		end
	end
	return nil
end

-- KeyCode de la manette (glyphe au coin de la tuile), nil si l'action n'a pas de bouton.
function SpeedTileRules.PadKeyCode(): Enum.KeyCode?
	local name = SpeedTileRules.BindingKey("Gamepad")
	if name == nil then
		return nil
	end
	local ok, code = pcall(function(): Enum.KeyCode
		return (Enum.KeyCode :: any)[name]
	end)
	return if ok then code else nil
end

-- Lettre du clavier (aide au coin de la tuile), nil si l'action n'a pas de touche.
function SpeedTileRules.KeyLetter(): string?
	return SpeedTileRules.BindingKey("KeyboardMouse")
end

-- Texte de la touche dans une phrase : « L1 », « G », ou `touchText` (« Touche la tuile 👟 ») en tactile.
function SpeedTileRules.KeyText(device: Device, touchText: string): string
	if device == "Touch" then
		return touchText
	end
	local key = SpeedTileRules.BindingKey(device)
	if key == nil then
		return touchText
	end
	if device == "Gamepad" then
		return PAD_NAMES[key] or (string.gsub(key, "^Button", ""))
	end
	return key
end

return table.freeze(SpeedTileRules)
