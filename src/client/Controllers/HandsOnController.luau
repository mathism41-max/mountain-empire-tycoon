--!strict
-- HandsOnController : effets simples de la « nouvelle boucle du début », lots 1 et 2 (Features.HandsOnStart, éteint par défaut) : son de caisse et vibration à chaque paiement (en rafale, un par client, quand plusieurs paient d'un coup), petit son quand des paires sont prises, « +50 € » qui monte et s'efface au-dessus de la file. Affichage seulement. Propriétaire : lead-luau-developer.
--
-- - Rien n'est décidé ici : phase du client, paire portée, montants et places viennent du SERVEUR
--   (Services/HandsOnService, attributs Player HandsOn*). Éteint : aucun attribut, ce contrôleur ne fait rien.
-- - Invite : celle du jeu (UI/Refonte, genre « HandsOn »), qui lit ICI son offre (GetOffer) et son appui (Activate).
--   L'offre suit la même règle pure que le serveur (HandsOnRules.Where puis HandsOnRules.Prompt) : la distance au
--   tapis ou au râtelier suffit, aucune ligne de vue. Active seulement quand un appui a un effet ; grisée sinon.
--   Devant le PC allumé (lot 3) : « Ouvrir », qui ouvre son écran (Controllers/HandsOnPcController) sans rien envoyer.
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
local HandsOnPcController = require(script.Parent.HandsOnPcController)

local HandsOnController = {}

local player = Players.LocalPlayer

-- Mêmes noms que Services/HandsOnService.
local ATTR_ON = "HandsOn"
local ATTR_STAMP = "HandsOnStamp"
local ATTR_SKIS = "HandsOnSkis"
local ATTR_CARRY = "HandsOnCarry"
local ATTR_CARRY_MAX = "HandsOnCarryMax"
local ATTR_PAID_SEQ = "HandsOnPaidSeq"
local ATTR_PAID_COUNT = "HandsOnPaidCount"
local ATTR_PAID_KIND = "HandsOnPaidKind" -- "Stamp" | "Give"
local GAIN_TAG = "HandsOnGain"
local RACK_TAG = "HandsOnRack"
local COUNTER_TAG = "HandsOnCounter"
local PC_TAG = "HandsOnPc"
local ATTR_PC = "HandsOnPc"

-- Textes provisoires (lot 1).
local TEXT = table.freeze({
	Stamp = "Tamponner",
	Take = "Prendre des skis",
	Give = "Donner les skis",
	Pc = "Ouvrir",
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

-- Rafale (lot 2) : un « tchac » par client payé, rapprochés, un peu plus aigu à chaque fois.
local BURST_GAP = 0.09 -- s entre deux sons
local BURST_MAX = 6
local BURST_PITCH_STEP = 0.06

local lastSeq = 0
local lastCarry = 0

local function number(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

local function isOn(): boolean
	return player:GetAttribute(ATTR_ON) == true
end

-- Sons des gestes (choisis par le créateur le 17/12, UI/FeedbackSounds) : demandés dès l'allumage pour être chargés
-- au premier geste ; pas chargés (modération) : les anciens sons restent.
local GESTURES = { "HandsStamp", "HandsSkisTake", "HandsSkisGive" }

local function warmGestures()
	if player:GetAttribute(ATTR_ON) == true then
		for _, key in GESTURES do
			Feedback.ToneReady(key)
		end
	end
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	if seq > lastSeq then
		-- Le geste d'abord (coup de tampon, ou skis remis), une fois ; puis le paiement.
		local gesture = if player:GetAttribute(ATTR_PAID_KIND) == "Give" then "HandsSkisGive" else "HandsStamp"
		if Feedback.ToneReady(gesture) then
			Feedback.PlayTone(gesture)
		end
		-- Son de caisse et vibration légère (réglages du joueur), répétés : l'effet grandit avec le nombre de clients.
		local count = math.clamp(math.floor(number(ATTR_PAID_COUNT)), 1, BURST_MAX)
		for i = 1, count do
			task.delay((i - 1) * BURST_GAP, Feedback.Play, "Serve", { pitch = 1 + (i - 1) * BURST_PITCH_STEP })
		end
	end
	lastSeq = seq
end

local function onCarry()
	local carry = number(ATTR_CARRY)
	if isOn() and carry > lastCarry then
		Feedback.Play("UiConfirm", { sound = "HandsSkisTake" }) -- des paires viennent d'être prises
	end
	lastCarry = carry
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
-- `near` : s'il y en a plusieurs (2e râtelier, lot 5), celle qui est la plus proche de ce point du monde.
local function ownAnchor(tag: string, near: Vector3?): BasePart?
	local best: BasePart? = nil
	local bestGap = math.huge
	for _, instance in CollectionService:GetTagged(tag) do
		local owner = instance.Parent
		if instance:IsA("BasePart") and owner and owner.Name == tostring(player.UserId) then
			if near == nil then
				return instance
			end
			local gap = (instance.Position - near).Magnitude
			if gap < bestGap then
				best, bestGap = instance, gap
			end
		end
	end
	return best
end

function HandsOnController.IsOn(): boolean
	return isOn()
end

-- Invite à montrer (place affichée seulement : le serveur relit la sienne à l'appui).
function HandsOnController.GetOffer(): Offer?
	if not isOn() or HandsOnPcController.IsOpen() then
		return nil -- écran du PC ouvert : il a ses propres appuis
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	local counter, rack, pc = ownAnchor(COUNTER_TAG), ownAnchor(RACK_TAG, root.Position), ownAnchor(PC_TAG)
	if counter == nil or rack == nil then
		return nil
	end
	local feet = Vector2.new(root.Position.X, root.Position.Z)
	local where = HandsOnRules.Where(
		feet,
		Vector2.new(counter.Position.X, counter.Position.Z),
		Vector2.new(rack.Position.X, rack.Position.Z),
		if pc then Vector2.new(pc.Position.X, pc.Position.Z) else nil
	)
	local offer = HandsOnRules.Prompt({
		stamp = number(ATTR_STAMP),
		skis = number(ATTR_SKIS),
		carry = number(ATTR_CARRY),
		carryMax = number(ATTR_CARRY_MAX),
		pc = player:GetAttribute(ATTR_PC) == true,
	}, where)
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
		anchor = (if offer.action == "Take"
			then rack.Position
			elseif offer.action == "Pc" and pc then pc.Position
			else counter.Position) + Vector3.new(0, 2.5, 0),
	}
end

function HandsOnController.Activate()
	local offer = HandsOnController.GetOffer()
	if offer == nil or not offer.ready then
		return
	end
	if offer.id == "HandsOn:Pc" then
		HandsOnPcController.Open() -- le PC : son écran s'ouvre ici, l'achat part de l'écran
	else
		Net.FireServer(Network.Names.CounterServe, "Tickets")
	end
end

function HandsOnController.Init() end

function HandsOnController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	player:GetAttributeChangedSignal(ATTR_ON):Connect(warmGestures)
	warmGestures()
	player:GetAttributeChangedSignal(ATTR_CARRY):Connect(onCarry)
	CollectionService:GetInstanceAddedSignal(GAIN_TAG):Connect(animateGain)
end

return HandsOnController
