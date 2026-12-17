--!strict
-- HandsOnController : effets simples de la « nouvelle boucle du début », lot 1 (Features.HandsOnStart, éteint par défaut) : son de caisse et vibration à chaque paiement, petit son quand la paire est prise, « +25 € » qui monte et s'efface au-dessus du client. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici : phase du client, paire portée, montants et places viennent du SERVEUR
--   (Services/HandsOnService, attributs Player HandsOn*). Éteint : aucun attribut, ce contrôleur ne fait rien.
-- - Appui : les invites de proximité du serveur (E / Carré / toucher) suffisent. Filet de sécurité près du râtelier
--   seulement, si une autre action du jeu retient la touche : E ou Carré renvoie l'intention CounterServe déjà
--   existante (aucune donnée ; le serveur relit la place et la phase, et ignore un appui en double).
-- - « Réduire les mouvements » (Feedback.VisualOptions) : le « +€ » reste en place et s'efface seulement.
--
-- API publique : aucune.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HandsOnStart = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnStart"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local Feedback = require(script.Parent.Parent:WaitForChild("UI"):WaitForChild("Feedback"))

local HandsOnController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_PHASE = "HandsOnPhase"
local ATTR_CARRY = "HandsOnCarry"
local ATTR_PAID_SEQ = "HandsOnPaidSeq"
local GAIN_TAG = "HandsOnGain"
local RACK_TAG = "HandsOnRack"

local GAIN_SECONDS = 1.2
local GAIN_RISE_STUDS = 3

local lastSeq = 0

local function isOn(): boolean
	return player:GetAttribute(ATTR_ON) == true
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	if seq > lastSeq then
		Feedback.Play("Serve") -- son de caisse et vibration légère (réglages du joueur)
	end
	lastSeq = seq
end

local function onCarry()
	if isOn() and player:GetAttribute(ATTR_CARRY) == true then
		Feedback.Play("UiConfirm")
	end
end

-- « +25 € » posé par le serveur : monte et s'efface (le serveur le retire ensuite).
local function animateGain(instance: Instance)
	if not instance:IsA("BillboardGui") then
		return
	end
	local label = instance:FindFirstChildWhichIsA("TextLabel")
	local info = TweenInfo.new(GAIN_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if not Feedback.VisualOptions().reducedMotion then
		TweenService:Create(instance, info, { StudsOffsetWorldSpace = Vector3.new(0, GAIN_RISE_STUDS, 0) }):Play()
	end
	if label then
		local fade = TweenInfo.new(
			GAIN_SECONDS * 0.5,
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In,
			0,
			false,
			GAIN_SECONDS * 0.5
		)
		TweenService:Create(label, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end
end

-- Râtelier de CE joueur à portée (place affichée seulement : le serveur relit la sienne).
local function nearRack(): boolean
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return false
	end
	for _, rack in CollectionService:GetTagged(RACK_TAG) do
		local owner = rack.Parent
		if rack:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			local flat = Vector3.new(rack.Position.X - root.Position.X, 0, rack.Position.Z - root.Position.Z)
			if flat.Magnitude <= HandsOnStart.RackReachStuds then
				return true
			end
		end
	end
	return false
end

local function onInput(input: InputObject, processed: boolean)
	if input.KeyCode ~= Enum.KeyCode.E and input.KeyCode ~= Enum.KeyCode.ButtonX then
		return
	end
	if not isOn() or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() ~= nil then
		return
	end
	if processed and input.KeyCode == Enum.KeyCode.E then
		return -- touche déjà prise par une fenêtre
	end
	if player:GetAttribute(ATTR_PHASE) ~= "WaitSkis" or player:GetAttribute(ATTR_CARRY) == true then
		return
	end
	if nearRack() then
		Net.FireServer(Network.Names.CounterServe, "Tickets")
	end
end

function HandsOnController.Init() end

function HandsOnController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	player:GetAttributeChangedSignal(ATTR_CARRY):Connect(onCarry)
	CollectionService:GetInstanceAddedSignal(GAIN_TAG):Connect(animateGain)
	UserInputService.InputBegan:Connect(onInput)
end

return HandsOnController
