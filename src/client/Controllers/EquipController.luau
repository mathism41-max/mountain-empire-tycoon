--!strict
-- EquipController : barre d'objets équipables du bas (mains libres, skis d'Émile ; d'autres objets plus tard) : places possédées, objet choisi, touches (R2 objet suivant, clavier 1 à 6, toucher), effet de chaque objet et retour visuel et sonore. Propriétaire : lead-luau-developer.
--
-- Demande du créateur (test sur PC, 2026-12-09) : « je ne peux pas déséquiper mon ski » puis « les skis dans notre
-- petit inventaire du bas ; on peut équiper la main ou le ski, ou d'autres objets ». Données : Config/Equipment ;
-- règles pures : Utilities/EquipRules (tests/unit/Equip.spec) ; affichage : UI/EquipBar (ui-ux) ; touches :
-- Config/InputActions, contexte Equip (EquipNext R2, EquipSlot1..6 clavier 1 à 6).
-- - Places : mains libres toujours (place 1), puis chaque objet possédé (attribut du Player posé par le serveur, ex.
--   SkisOwned). Barre proposée quand il y a au moins 2 places et que le joueur est libre dehors (à pied, hors menu,
--   fenêtre, construction, plateau, cinématique, dameuse, assis, motoneige) ; contexte Equip actif seulement alors.
-- - Choix du joueur (touche, toucher, clic) : effet appliqué tout de suite (EFFECTS) avec `fromPlayer` = vrai ; skis
--   -> SkiController.SetWanted(true, true) (l'automatique reprend : épaule en montée raide, à pied hors neige ; pendant
--   la scène du don : chaussés tout de suite) ; mains libres -> SetWanted(false) (à pied même sur la neige).
-- - Choix automatique (EquipRules.AfterOwnership) : objet `equipOnGain` reçu (skis du chapitre 2, ou possédés au
--   chargement) -> choisi sans court-circuiter la scène du don ; objet perdu -> mains libres.
-- - Le client n'envoie rien ici : l'intention part par le contrôleur de l'objet (skis : SkisWear, SkiService valide).
-- - Le choix n'est pas sauvegardé (nouvelle session : skis chaussés, comme avant la barre).
-- - Retour (DEC-103, monde vivant) : skis chaussés sur la neige -> « clac, clac » (son Tick ×2), petite vibration,
--   bouffée de neige aux pieds ; déchaussés -> « toc » feutré (son Place) et bouffée ; ailleurs -> son d'interface
--   doux. Rebond de la place choisie. Bouffée : réglage « Effets visuels » (Off : rien, Reduced : moitié) ; rebond :
--   rien si « Réduire les mouvements ». Pas de son pendant une cinématique (Feedback).
-- - Pas de boucle par image : relecture de l'état libre à 5 Hz.
-- - Relecture QA du 2026-12-09 (docs/reports/qa-lots-2026-12-09.md) :
--   M1 : pas de changement d'objet en pleine glisse (EquipRules.CanSwitch, Config/Equipment.SwitchMaxSpeed) ; un
--   choix refusé donne un « non » doux (son Refuse bas, Interface, une fois par 0,6 s au plus) et le signe visuel
--   EquipBar.Refuse() au même moment (accessibilité : jamais le son seul).
--   m1 : la barre est re-proposée à chaque relecture (EquipBar.SetVisible ne redessine qu'au changement) : elle
--   revient d'elle-même quand le HUD réapparaît ; le contexte Equip n'est actif que si la barre est VRAIMENT montrée.
--   m2 : skis retirés par autre chose que la barre (SetWanted(false)) -> mains libres affichées.
--   m3 : touches ignorées pendant la saisie de texte (chat : TextChatService.ChatInputBarConfiguration.IsFocused,
--   ou une TextBox du jeu qui a le focus).
--
-- API :
--   EquipController.GetSelected(): string            -- objet choisi ("Hand" | "Skis" | …)
--   EquipController.GetSlots(): { string }           -- places possédées, dans l'ordre
--   EquipController.Select(index, fromPlayer?): boolean -- choisir la place `index` (comme une touche)
--   EquipController.Changed : Signal<(string)>       -- objet choisi changé

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EquipRules = require(Utilities:WaitForChild("EquipRules"))
local Equipment = require(Config:WaitForChild("Equipment"))
local InputActions = require(Config:WaitForChild("InputActions"))
local MovementRules = require(Utilities:WaitForChild("MovementRules"))
local Signal = require(Utilities:WaitForChild("Signal"))
local SkiFeel = require(Config:WaitForChild("SkiFeel"))
local SkiProbe = require(Utilities:WaitForChild("SkiProbe"))
local SkiRules = require(Utilities:WaitForChild("SkiRules"))

local UI = script.Parent.Parent:WaitForChild("UI")
local EquipBar = require(UI:WaitForChild("EquipBar"))
local Feedback = require(UI:WaitForChild("Feedback"))
local Refonte = require(UI:WaitForChild("Refonte"))
local Strings = require(UI:WaitForChild("Strings"))

local BuildController = require(script.Parent:WaitForChild("BuildController"))
local CinematicController = require(script.Parent:WaitForChild("CinematicController"))
local GroomerController = require(script.Parent:WaitForChild("GroomerController"))
local GuidedBuildController = require(script.Parent:WaitForChild("GuidedBuildController"))
local InputController = require(script.Parent:WaitForChild("InputController"))
local MenuController = require(script.Parent:WaitForChild("MenuController"))
local SkiController = require(script.Parent:WaitForChild("SkiController"))

type Effect = {
	-- `on` : l'objet est choisi ; `fromPlayer` : choix du joueur. Renvoie vrai si l'effet a déjà son propre retour
	-- (skis chaussés par la scène du don : petit saut et signal Worn).
	set: (on: boolean, fromPlayer: boolean) -> boolean,
}

local ATTR = ClientContract.PlayerAttributes
local FREE_INTERVAL = 0.2
local REFUSE_GAP = 0.6 -- secondes entre deux « non » sonores (R2 maintenu ou répété en descente)
local PUFF_NAME = "MET_EquipPuff"
local PUFF_FULL, PUFF_REDUCED = 14, 6
local SLOT_ACTIONS: { InputActions.ActionName } =
	{ "EquipSlot1", "EquipSlot2", "EquipSlot3", "EquipSlot4", "EquipSlot5", "EquipSlot6" }

-- Effet de chaque objet équipable (hors mains libres, qui n'a pas d'effet : tout le reste est rangé).
local EFFECTS: { [string]: Effect } = {
	Skis = {
		set = function(on: boolean, fromPlayer: boolean): boolean
			return SkiController.SetWanted(on, fromPlayer)
		end,
	},
}

local player = Players.LocalPlayer

local EquipController = {}

EquipController.Changed = Signal.new() :: Signal.Signal<string>

local slots: EquipRules.Slots = { Equipment.Default }
local selected: string = Equipment.Default
local free = false
local padKey: Enum.KeyCode? = nil
local contextOn = false
local lastRefuse = -math.huge

-- Touche de la manette de l'action EquipNext (Config/InputActions), pour l'aide de la barre.
local function readPadKey(): Enum.KeyCode?
	for _, context in InputActions.Contexts do
		for _, action in context.actions do
			if action.name == "EquipNext" then
				for _, binding in action.bindings do
					if binding.device == "Gamepad" and binding.key then
						local ok, code = pcall(function(): any
							return (Enum.KeyCode :: any)[binding.key]
						end)
						if ok and typeof(code) == "EnumItem" then
							return code :: any
						end
					end
				end
			end
		end
	end
	return nil
end

local function owns(spec: Equipment.ItemSpec): boolean
	local attribute = spec.ownedAttribute
	return attribute == nil or player:GetAttribute(attribute) == true
end

local function itemTexts(id: string): { [string]: string }
	local items = (Strings :: any).Equip and (Strings :: any).Equip.Items
	local entry = if typeof(items) == "table" then items[id] else nil
	return if typeof(entry) == "table" then entry else { Name = id, Equip = id, Unequip = id }
end

local function specOf(id: string): Equipment.ItemSpec?
	for _, spec in Equipment.Items do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

-- ===== Affichage =====

local function redraw()
	local views: { EquipBar.SlotView } = {}
	for index, id in slots do
		local spec = specOf(id)
		views[index] = {
			id = id,
			name = itemTexts(id).Name,
			glyph = if spec then spec.glyph else "?",
			icon = if spec then spec.icon else nil,
			key = if EquipRules.KeyboardKey(index) then EquipRules.KeyLabel(index) else nil,
		}
	end
	EquipBar.SetSlots(views, EquipRules.IndexOf(selected, slots) or 1)
	local target, verb = EquipRules.Hint(selected, slots)
	if target then
		local nextId = EquipRules.Next(selected, slots, 1)
		local nextIndex = EquipRules.IndexOf(nextId, slots)
		EquipBar.SetHint({
			verb = itemTexts(target)[verb] or "",
			key = if nextIndex and EquipRules.KeyboardKey(nextIndex) then EquipRules.KeyLabel(nextIndex) else nil,
			padKey = padKey,
		})
	else
		EquipBar.SetHint(nil)
	end
end

-- Barre proposée (EquipBar ne redessine qu'au changement : appel bon marché à chaque relecture) ; contexte Equip actif
-- seulement si la barre est réellement montrée (HUD caché par un réglage : ni barre, ni R2 / 1-6 actifs).
local function refreshVisible()
	local visible = EquipRules.BarVisible(slots, free)
	EquipBar.SetVisible(visible)
	local active = visible and EquipBar.IsVisible()
	if active ~= contextOn then
		contextOn = active
		InputController.SetContext("Equip", active)
	end
end

-- Saisie de texte en cours (chat, champ du jeu) : les chiffres tapés ne changent pas d'objet (QA m3).
local function typing(): boolean
	if UserInputService:GetFocusedTextBox() ~= nil then
		return true
	end
	local ok, focused = pcall(function(): boolean
		local bar = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		return bar ~= nil and bar.IsFocused
	end)
	return ok and focused == true
end

-- Garde de la glisse (QA M1) : vrai si le joueur peut changer d'objet ; sinon « non » doux et faux.
local function canSwitch(): boolean
	if EquipRules.CanSwitch(SkiController.GetMode(), SkiController.GetSpeed()) then
		return true
	end
	local now = os.clock()
	if now - lastRefuse >= REFUSE_GAP then
		lastRefuse = now
		Feedback.PlayTone("Refuse", 0.3, 1.15, "Interface")
		EquipBar.Refuse() -- signe visuel (place cerclée de rouge, légende) : jamais le son seul (ui-ux, b84febe)
	end
	return false
end

-- ===== Retour visuel et sonore =====

local function onSnow(humanoid: Humanoid): boolean
	return SkiRules.SnowMaterials[humanoid.FloorMaterial.Name] == true or SkiController.GetMode() == "Skis"
end

-- Bouffée de neige aux pieds (locale, 1,5 s, réglage « Effets visuels »).
local function puff(root: BasePart, humanoid: Humanoid)
	local level = Feedback.VisualOptions().visualEffects
	if level == "Off" then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = PUFF_NAME
	attachment.Position = Vector3.new(0, -SkiProbe.GroundOffset(root, humanoid) + 0.3, 0)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = PUFF_NAME
	emitter.Texture = SkiFeel.SprayTexture
	emitter.Color = ColorSequence.new(SkiFeel.SprayColor)
	emitter.LightInfluence = 1
	emitter.Enabled = false
	emitter.Rate = 0
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.SpreadAngle = Vector2.new(70, 70)
	emitter.Speed = NumberRange.new(4, 8)
	emitter.Lifetime = NumberRange.new(0.35, 0.6)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.2) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.Acceleration = Vector3.new(0, -25, 0)
	emitter.Drag = 3
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Parent = attachment
	attachment.Parent = root
	emitter:Emit(if level == "Reduced" then PUFF_REDUCED else PUFF_FULL)
	task.delay(1.5, function()
		attachment:Destroy()
	end)
end

-- Retour d'un choix du joueur : `id` = objet choisi ; `wasSkiing` : le personnage glissait avant le changement.
local function playFeedback(id: string, wasSkiing: boolean)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local snowy = humanoid ~= nil and onSnow(humanoid)
	if id == "Skis" and snowy then
		Feedback.PlayTone("Tick", 0.55, 1.35)
		task.delay(0.09, function()
			Feedback.PlayTone("Tick", 0.5, 1.55)
		end)
		Feedback.PlayPulses({
			{ motor = "Small", intensity = 0.35, ms = 40, gapMs = 50 },
			{ motor = "Small", intensity = 0.35, ms = 40 },
		}, 1)
	elseif id ~= "Skis" and wasSkiing then
		Feedback.PlayTone("Place", 0.55, 1.1)
		Feedback.PlayPulses({ { motor = "Small", intensity = 0.3, ms = 50 } }, 1)
	else
		Feedback.PlayTone(if id == Equipment.Default then "UiBack" else "UiConfirm", 0.6, 1)
	end
	if snowy and (id == "Skis" or wasSkiing) and humanoid and root and root:IsA("BasePart") then
		local ok, err = pcall(puff, root, humanoid)
		if not ok then
			warn(`[Equip] bouffée de neige : {err}`)
		end
	end
	EquipBar.Pop(EquipRules.IndexOf(id, slots) or 1)
end

-- ===== Choix =====

-- Applique `id` (effets de tous les objets) et le publie. Rien si c'est déjà l'objet choisi.
local function choose(id: string, fromPlayer: boolean): boolean
	local resolved = EquipRules.Resolve(id, slots)
	if resolved == selected then
		return false
	end
	local wasSkiing = SkiController.GetMode() == "Skis"
	selected = resolved
	local ownFeedback = false
	for key, effect in EFFECTS do
		local ok, result = pcall(effect.set, key == resolved, fromPlayer)
		if not ok then
			warn(`[Equip] effet de {key} : {result}`)
		elseif result == true then
			ownFeedback = true
		end
	end
	redraw()
	if fromPlayer and not ownFeedback then
		playFeedback(resolved, wasSkiing)
	elseif fromPlayer then
		EquipBar.Pop(EquipRules.IndexOf(resolved, slots) or 1)
	end
	EquipController.Changed:Fire(resolved)
	return true
end

-- Possession relue (attributs du serveur) : places, choix automatique au gain, mains libres si l'objet est perdu.
local function refreshSlots()
	local previous = slots
	slots = EquipRules.Slots(Equipment.Items, owns)
	local nextId, auto = EquipRules.AfterOwnership(selected, previous, slots, Equipment.Items)
	if nextId ~= selected then
		choose(nextId, false)
	elseif auto then
		-- Objet regagné alors qu'il était déjà choisi : effet réappliqué (sans retour).
		local effect = EFFECTS[nextId]
		if effect then
			pcall(effect.set, true, false)
		end
	end
	redraw()
	refreshVisible()
end

-- Joueur libre dehors : à pied (MovementRules), hors menu, fenêtre et motoneige.
local function readFree(): boolean
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil then
		return false
	end
	local riding = player:GetAttribute(ATTR.SnowmobileState)
	if typeof(riding) == "string" and riding ~= "" then
		return false
	end
	if MenuController.IsOpen() or Refonte.IsWindowOpen() then
		return false
	end
	local context = MovementRules.ClientContext({
		alive = humanoid.Health > 0,
		cinematic = CinematicController.IsPlaying(),
		groomer = GroomerController.IsDriving(),
		seated = humanoid.Sit,
		building = BuildController.IsBuilding(),
		tray = GuidedBuildController.IsOpen(),
		paused = BuildController.IsPaused(),
	})
	return context == "OnFoot"
end

-- Relit l'état libre et re-propose la barre (QA m1 : elle revient avec le HUD) ; renvoie l'état. Appelé à 5 Hz ET à chaque appui : une
-- fenêtre qui vient de s'ouvrir (R2 y change d'onglet) n'attend pas la relecture suivante.
local function pollFree(): boolean
	local ok, value = pcall(readFree)
	local now = ok and value == true
	free = now
	refreshVisible()
	return now
end

-- Choix du joueur par une touche ou un toucher : libre dehors, pas en train d'écrire, pas en pleine glisse.
local function playerMayChoose(fromKey: boolean): boolean
	if fromKey and typing() then
		return false
	end
	return pollFree() and canSwitch()
end

-- ===== API =====

function EquipController.GetSelected(): string
	return selected
end

function EquipController.GetSlots(): { string }
	return table.clone(slots)
end

-- Choisit la place `index` (touche 1 à 6, toucher, clic). `fromPlayer` : vrai par défaut.
function EquipController.Select(index: number, fromPlayer: boolean?): boolean
	local id = EquipRules.AtIndex(slots, index)
	if id == nil then
		return false
	end
	return choose(id, fromPlayer ~= false)
end

function EquipController.Init() end

function EquipController.Start()
	padKey = readPadKey()
	EquipBar.Init({
		getUiScalePreference = MenuController.GetUiScale,
		uiScaleChanged = MenuController.UiScaleChanged,
		pick = function(index: number)
			if EquipRules.AtIndex(slots, index) ~= selected and playerMayChoose(false) then
				EquipController.Select(index, true)
			end
		end,
	})
	EquipBar.SetDevice(InputController.GetDevice())
	InputController.DeviceChanged:Connect(function(device)
		EquipBar.SetDevice(device)
	end)
	local nextAction = InputController.GetAction("EquipNext")
	if nextAction then
		nextAction.Pressed:Connect(function()
			if #slots >= 2 and playerMayChoose(true) then
				choose(EquipRules.Next(selected, slots, 1), true)
			end
		end)
	end
	for index, name in SLOT_ACTIONS do
		local action = InputController.GetAction(name)
		if action then
			action.Pressed:Connect(function()
				-- Place déjà choisie (ou vide) : rien à refuser, aucun son.
				local id = EquipRules.AtIndex(slots, index)
				if id ~= nil and id ~= selected and playerMayChoose(true) then
					EquipController.Select(index, true)
				end
			end)
		end
	end
	-- Possession de chaque objet (attribut du serveur).
	for _, spec in Equipment.Items do
		local attribute = spec.ownedAttribute
		if attribute then
			player:GetAttributeChangedSignal(attribute):Connect(refreshSlots)
		end
	end
	-- Skis chaussés par l'invite « Chausser » (scène du don) ou chaussage direct : la barre suit, retour sonore.
	SkiController.WantedChanged:Connect(function(on: boolean)
		if on and selected ~= "Skis" and table.find(slots, "Skis") then
			selected = "Skis"
			redraw()
			EquipController.Changed:Fire(selected)
		elseif not on and selected == "Skis" then
			-- QA m2 : skis retirés par autre chose que la barre : mains libres affichées (aucun effet rejoué).
			selected = Equipment.Default
			redraw()
			EquipController.Changed:Fire(selected)
		end
	end)
	SkiController.Worn:Connect(function()
		Feedback.PlayTone("Tick", 0.55, 1.35)
		task.delay(0.09, function()
			Feedback.PlayTone("Tick", 0.5, 1.55)
		end)
	end)
	refreshSlots()
	task.spawn(function()
		while true do
			pollFree()
			task.wait(FREE_INTERVAL)
		end
	end)
end

return EquipController
