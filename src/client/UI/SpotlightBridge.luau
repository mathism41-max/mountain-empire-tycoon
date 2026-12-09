--!strict
-- SpotlightBridge : branche les aides d'interface du projecteur (HintUpgrade, HintSkill, HintCapacity ; DEC-108) sur les écrans de l'ui-ux, sans qu'un module d'interface requière un contrôleur au chargement. Propriétaire : ui-ux.
-- Chaque écran donne, une fois, une fonction « où est le bouton à éclairer maintenant ? » (Track). Deux fois par
-- seconde, le pont vérifie que le bouton est vraiment à l'écran (visible jusqu'à son ScreenGui actif, taille non nulle)
-- et appelle Controllers/SpotlightController.Request(id, bouton) quand il change, Cancel(id) quand il disparaît. Le
-- contrôleur (Lead Luau) décide seul du moment, du « déjà vu », du « passer » et du réglage « Aides à l'écran ».
-- Le contrôleur est requis tard (au 1er passage), jamais au chargement : pas de boucle de require. Absent (place de
-- test) : rien ne se passe.
--
-- API :
--   SpotlightBridge.Track(id: string, getter: () -> GuiObject?)
--   SpotlightBridge.Visible(gui: GuiObject): boolean      -- vrai si l'objet est réellement affiché

local SpotlightBridge = {}

local PERIOD = 0.5

local trackers: { [string]: () -> GuiObject? } = {}
local requested: { [string]: GuiObject } = {}
local controller: any = nil
local looking = false
local running = false

local function getController(): any
	if controller ~= nil or looking then
		return controller
	end
	local client = script.Parent.Parent
	local folder = if client then client:FindFirstChild("Controllers") else nil
	local module = if folder then folder:FindFirstChild("SpotlightController") else nil
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	looking = true
	local ok, result = pcall(require, module)
	looking = false
	if ok then
		controller = result
	else
		warn(`[SpotlightBridge] SpotlightController non chargé : {result}`)
	end
	return controller
end

function SpotlightBridge.Visible(gui: GuiObject): boolean
	if not gui.Parent or gui.AbsoluteSize.X <= 0 or gui.AbsoluteSize.Y <= 0 then
		return false
	end
	local node: Instance? = gui
	while node do
		if node:IsA("GuiObject") and not (node :: GuiObject).Visible then
			return false
		end
		if node:IsA("LayerCollector") then
			return (node :: LayerCollector).Enabled
		end
		node = node.Parent
	end
	return false
end

local function tick()
	local spot = getController()
	if spot == nil then
		return
	end
	for id, getter in trackers do
		local ok, target = pcall(getter)
		local shown = if ok
				and typeof(target) == "Instance"
				and target:IsA("GuiObject")
			then SpotlightBridge.Visible(target)
			else false
		if shown then
			if requested[id] ~= target then
				requested[id] = target :: GuiObject
				pcall(spot.Request, id, target)
			end
		elseif requested[id] then
			requested[id] = nil
			pcall(spot.Cancel, id)
		end
	end
end

function SpotlightBridge.Track(id: string, getter: () -> GuiObject?)
	trackers[id] = getter
	if running then
		return
	end
	running = true
	task.spawn(function()
		while true do
			task.wait(PERIOD)
			local ok, err = pcall(tick)
			if not ok then
				warn(`[SpotlightBridge] {err}`)
			end
		end
	end)
end

return SpotlightBridge
