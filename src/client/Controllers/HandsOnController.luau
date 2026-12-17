--!strict
-- HandsOnController : effets simples de la « nouvelle boucle du début », lot 1 (Features.HandsOnStart, éteint par défaut) : son de caisse et vibration à chaque paiement, petit son quand la paire est prise, « +25 € » qui monte et s'efface au-dessus du client. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici : phase du client, paire portée, montants et places viennent du SERVEUR
--   (Services/HandsOnService, attributs Player HandsOn*). Éteint : aucun attribut, ce contrôleur ne fait rien.
-- - Invite : celle du jeu (UI/Refonte, genre « HandsOn »), qui lit ICI son offre (GetOffer) et son appui (Activate).
--   L'offre suit la même règle pure que le serveur (HandsOnRules.Where puis HandsOnRules.Prompt) : la distance au
--   tapis ou au râtelier suffit, aucune ligne de vue. Active seulement quand un appui a un effet ; grisée sinon.
--   Activate renvoie l'intention CounterServe déjà existante (aucune donnée ; le serveur relit la place et la phase,
--   et ignore un appui en double). Interrupteur allumé, l'ancienne invite du guichet n'est plus proposée (UI/Refonte).
-- - Textes provisoires du lot 1 (8 mots au plus), ici et non dans UI/Strings tant que la boucle n'est pas validée.
-- - « Réduire les mouvements » (Feedback.VisualOptions) : le « +€ » reste en place et s'efface seulement.
--
-- API publique :
--   HandsOnController.IsOn(): boolean        -- boucle active pour le joueur local (attribut du serveur)
--   HandsOnController.GetOffer(): Offer?     -- invite à montrer là où il se tient ; nil = aucune
--   HandsOnController.Activate()             -- Carré / E / toucher sur l'invite

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HandsOnRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnRules"))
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
local COUNTER_TAG = "HandsOnCounter"

-- Textes provisoires (lot 1).
local TEXT = table.freeze({
	Stamp = "Tamponner",
	Take = "Prendre des skis",
	Give = "Donner les skis",
	NoCustomer = "Personne au comptoir",
	NeedSkis = "Va chercher les skis",
})

export type Offer = {
	id: string,
	verb: string,
	ready: boolean,
	detail: string?,
	anchor: Vector3,
}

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

-- Pièce d'ancrage de CE joueur (dossier Workspace.MET_HandsOn/<UserId> posé par le serveur).
local function ownAnchor(tag: string): BasePart?
	for _, instance in CollectionService:GetTagged(tag) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			return instance
		end
	end
	return nil
end

function HandsOnController.IsOn(): boolean
	return isOn()
end

-- Invite à montrer (place affichée seulement : le serveur relit la sienne à l'appui).
function HandsOnController.GetOffer(): Offer?
	if not isOn() then
		return nil
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local counter, rack = ownAnchor(COUNTER_TAG), ownAnchor(RACK_TAG)
	if root == nil or not root:IsA("BasePart") or counter == nil or rack == nil then
		return nil
	end
	local feet = Vector2.new(root.Position.X, root.Position.Z)
	local where = HandsOnRules.Where(
		feet,
		Vector2.new(counter.Position.X, counter.Position.Z),
		Vector2.new(rack.Position.X, rack.Position.Z)
	)
	local phase = player:GetAttribute(ATTR_PHASE)
	local offer = HandsOnRules.Prompt(phase, player:GetAttribute(ATTR_CARRY) == true, where)
	if offer == nil then
		return nil
	end
	local detail: string? = nil
	if not offer.ready then
		detail = if offer.action == "Give" then TEXT.NeedSkis else TEXT.NoCustomer
	end
	return {
		id = `HandsOn:{offer.action}`,
		verb = TEXT[offer.action],
		ready = offer.ready,
		detail = detail,
		anchor = (if offer.action == "Take" then rack.Position else counter.Position) + Vector3.new(0, 2.5, 0),
	}
end

function HandsOnController.Activate()
	local offer = HandsOnController.GetOffer()
	if offer and offer.ready then
		Net.FireServer(Network.Names.CounterServe, "Tickets")
	end
end

function HandsOnController.Init() end

function HandsOnController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	player:GetAttributeChangedSignal(ATTR_CARRY):Connect(onCarry)
	CollectionService:GetInstanceAddedSignal(GAIN_TAG):Connect(animateGain)
end

return HandsOnController
