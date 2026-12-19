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
-- - Tampon (décision du créateur du 18/12) : 1 appui = 1 forfait. L'invite dit combien de forfaits attendent, le nombre
--   descend à chaque coup. Le son de tampon déjà en place monte un peu à chaque coup du lot (HandsOnRules.StampPitch) et
--   repart de 1 au lot suivant ; un pop et des billets par coup ; le bruit de caisse seulement au dernier. Les clics
--   rapides partent tous au serveur, sans attendre la scène ni la vue.
-- - Textes provisoires du lot 1 (8 mots au plus), ici et non dans UI/Strings tant que la boucle n'est pas validée.
-- - « Réduire les mouvements » (Feedback.VisualOptions) : le « +€ » reste en place et s'efface seulement.
-- - Finition du 17/12 (rendu seulement) : à chaque paiement, des billets verts partent des clients vers le compteur
--   d'argent du HUD (UI/RefonteHud.CoinBurst, SANS son : option `silent`) et UN « pop » par client payé, en rafale
--   (HandsOnRules.PopPlan ; son HandsPayPop, repli sur l'ancien son de caisse tant qu'il n'est pas chargé). Plus de
--   son de caisse en double, plus l'ancien son de remise des skis (refusé au Play). Ardoise « n / 20 » : le chiffre
--   saute à chaque client (tag HandsOnSlate). Gestes des mains : Controllers/HandsOnGestureController.
--
-- API publique :
--   HandsOnController.IsOn(): boolean        -- boucle active pour le joueur local (attribut du serveur)
--   HandsOnController.GetOffer(): Offer?     -- invite à montrer là où il se tient ; nil = aucune
--   HandsOnController.Activate()             -- Carré / E / toucher sur l'invite

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HandsOnRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnRules"))
local HandsOnStart = require(Shared:WaitForChild("Config"):WaitForChild("HandsOnStart"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))

local UI = script.Parent.Parent:WaitForChild("UI")
local ChestOpening = require(UI:WaitForChild("ChestOpening"))
local Feedback = require(UI:WaitForChild("Feedback"))
local Notices = require(UI:WaitForChild("Notices"))
local RarityReveal = require(UI:WaitForChild("RarityReveal"))
local Strings = require(UI:WaitForChild("Strings"))
local HandsOnCameraController = require(script.Parent.HandsOnCameraController)
local HandsOnPcController = require(script.Parent.HandsOnPcController)
local InputController = require(script.Parent.InputController)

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
local ATTR_PAID_KIND = "HandsOnPaidKind" -- "Stamp" | "Give" | "Lea"
local ATTR_PAID_CENTS = "HandsOnPaidCents"
local STAND_TAG = "HandsOnStand"
local GIVE_TAG = "HandsOnGive"
local SLATE_TAG = "HandsOnSlate"
local GAIN_TAG = "HandsOnGain"
local RACK_TAG = "HandsOnRack"
local COUNTER_TAG = "HandsOnCounter"
local APPROACH_MAX_SPEED = 14 -- studs/s : moins vite que la marche
local TRAY_TAG = "HandsOnTray" -- plateau du comptoir : l'invite « Tamponner » est dessus, face au client
local PC_TAG = "HandsOnPc"
local ATTR_PC = "HandsOnPc"

-- Textes provisoires (lot 1).
local TEXT = table.freeze({
	Stamp = "Tamponner",
	Take = "Prendre des skis",
	Give = "Donner les skis",
	Pc = "Ouvrir",
	NoCustomer = "Personne au comptoir",
	Wait = "Attendre un client",
	Leave = "Sortir",
	LeavePad = "Rond : sortir",
	LeaveKey = "Retour arrière : sortir",
	NeedSkis = "Va chercher les skis",
	OnePass = "1 forfait",
	Passes = "%d forfaits",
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

local SLATE_POP = TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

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
local GESTURES = {
	"HandsStamp",
	"HandsSkisTake",
	"HandsPayPop",
	"HandsPayPop1",
	"HandsPayPop2",
	"HandsPayPop3",
	"HandsPayPop4",
	"HandsPayPop5",
	"HandsRegister",
}

-- UI/RefonteHud chargé à la demande (module d'interface d'ui-ux, déjà requis par l'orchestrateur Refonte).
local function hud(): any
	local module = script.Parent.Parent:WaitForChild("UI"):FindFirstChild("RefonteHud")
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, loaded = pcall(require, module)
	return if ok then loaded else nil
end

local function warmGestures()
	if player:GetAttribute(ATTR_ON) == true then
		for _, key in GESTURES do
			Feedback.ToneReady(key)
		end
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

-- Billets verts : des clients (1er rang de la file) vers le compteur d'argent du HUD, avec « +x € » et rebond du
-- compteur. Sans son : le pop par client le fait déjà. Le montant vient du serveur (attribut), affichage seulement.
local function flyBills(cents: number)
	local loaded = hud()
	if loaded == nil or cents < 1 then
		return
	end
	local from: Vector2? = nil
	local stand, camera = ownAnchor(STAND_TAG), Workspace.CurrentCamera
	if stand and camera then
		local point, visible = camera:WorldToViewportPoint(stand.Position + Vector3.new(0, 4, 0))
		if visible then
			from = Vector2.new(point.X, point.Y)
		end
	end
	pcall(loaded.CoinBurst, from, cents, { silent = true })
end

local PAY_AFTER_STAMP = 0.15 -- s : billets et pops juste après la frappe du tampon
local REGISTER_VOLUME = 0.45 -- bruit de caisse, en retrait derrière les pops
local HIRE_QUIET_SECONDS = 2.5
local hireQuietUntil = 0

-- « Bop » d'un paiement : une variante au hasard, plus aiguë quand les paiements s'enchaînent (créateur, 18/12).
local payCombo, payVariant, lastPayAt = 0, 0, -math.huge
local payRandom = Random.new()

local function payPop()
	local now = os.clock()
	payCombo = HandsOnRules.PayCombo(payCombo, now - lastPayAt)
	lastPayAt = now
	payVariant = HandsOnRules.PayVariant(payVariant, payRandom:NextNumber())
	local key = `HandsPayPop{payVariant}`
	local pitch = HandsOnRules.PayComboSound(payCombo)
	pitch *= 1 + payRandom:NextNumber(-0.012, 0.012)
	Feedback.Play("Serve", { pitch = pitch, sound = if Feedback.ToneReady(key) then key else "HandsPayPop" })
end

-- Caisse, en retrait derrière les pops, encore plus quand les paiements s'enchaînent.
local function payRegister()
	local _, soft = HandsOnRules.PayComboSound(payCombo)
	local key = if Feedback.ToneReady("HandsRegister") then "HandsRegister" else "Serve"
	Feedback.PlayTone(key, REGISTER_VOLUME * soft, 1 + payRandom:NextNumber(-0.015, 0.015))
end

-- Un coup de tampon (plusieurs si deux appuis arrivent dans la même image) : à chaque frappe, le « tac » un peu plus
-- haut que le précédent, puis le pop et les billets de CE client. Instants : HandsOnCameraController.StampPlan.
local function onStamp(seq: number, cents: number)
	local plan, first = HandsOnCameraController.StampPlan(seq)
	local finished = not plan.open
	for step = first, #plan.hits do
		local wait = math.max(plan.hits[step] - os.clock(), 0)
		task.delay(wait, function()
			if Feedback.ToneReady("HandsStamp") then
				Feedback.PlayTone("HandsStamp", nil, HandsOnRules.StampPitch(step))
			end
		end)
		task.delay(wait + PAY_AFTER_STAMP, function()
			if not isOn() then
				return
			end
			payPop()
			if finished and step == #plan.hits then
				payRegister() -- bruit de caisse, en retrait : une fois, lot fini
			end
			flyBills(cents)
		end)
	end
end

local function onPaid()
	local seq = player:GetAttribute(ATTR_PAID_SEQ)
	if typeof(seq) ~= "number" then
		lastSeq = 0
		return
	end
	if seq > lastSeq then
		-- Coup de tampon du joueur : son, billets et pop partent À LA FRAPPE du tampon de la scène. Remise des skis et
		-- Léa : tout de suite.
		local kind = player:GetAttribute(ATTR_PAID_KIND)
		local count, cents = number(ATTR_PAID_COUNT), number(ATTR_PAID_CENTS)
		if kind == "Stamp" then
			onStamp(seq, cents)
		else
			-- Un pop par client payé, en rafale, de plus en plus aigu ; vibration légère (réglages du joueur). Pas de pop
			-- de Léa juste après son embauche : le « ka-ching » de l'achat reste seul.
			local quiet = kind == "Lea" and os.clock() < hireQuietUntil
			task.defer(function()
				if not isOn() then
					return
				end
				if not quiet then
					for _, pop in HandsOnRules.PopPlan(count) do
						task.delay(pop.delay, payPop)
					end
					-- Petit bruit de caisse avec le pop (demande du créateur, 17/12) : une fois par paiement du joueur,
					-- en retrait. Pas pour Léa (elle encaisse sans arrêt).
					if kind ~= "Lea" then
						task.delay(0, payRegister) -- après le 1er pop : même cran d'enchaînement
					end
				end
				flyBills(cents)
			end)
		end
	end
	lastSeq = seq
end

-- Bonus de retour de pause : message à part et bruit de caisse. Un coffre à l'écran : ils attendent sa fermeture.
local BONUS_WAIT = 180
local lastBonusSeq = 0
local function onLeaBonus()
	local seq = number("HandsOnLeaBonusSeq")
	if seq <= lastBonusSeq then
		lastBonusSeq = seq
		return
	end
	lastBonusSeq = seq
	local cents = number("HandsOnLeaBonus")
	task.spawn(function()
		local deadline = os.clock() + BONUS_WAIT
		while (ChestOpening.IsOpen() or RarityReveal.IsOpen()) and os.clock() < deadline do
			task.wait(0.25)
		end
		Feedback.PlayTone(if Feedback.ToneReady("HandsRegister") then "HandsRegister" else "Serve", REGISTER_VOLUME)
		Notices.Toast(Strings.Fill(Strings.LeaBreak.Bonus, { amount = Format.Money(cents) }), {
			key = "LeaBonus",
			priority = Notices.Priority.Progress,
			kind = "Money",
			maxWait = 30,
		})
	end)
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
	local give = ownAnchor(GIVE_TAG)
	if counter == nil or rack == nil then
		return nil
	end
	local feet = Vector2.new(root.Position.X, root.Position.Z)
	-- Ligne du comptoir (attributs de l'ancre, écrits par le serveur) : tampon derrière, remise devant.
	local origin, axis = counter:GetAttribute("LineOrigin"), counter:GetAttribute("LineAxis")
	local line: HandsOnRules.CounterLine? = nil
	if typeof(origin) == "Vector3" and typeof(axis) == "Vector3" and axis.Magnitude > 1e-3 then
		line = { origin = Vector2.new(origin.X, origin.Z), axis = Vector2.new(axis.X, axis.Z).Unit }
	end
	local where = HandsOnRules.Where(
		feet,
		Vector2.new(counter.Position.X, counter.Position.Z),
		Vector2.new(rack.Position.X, rack.Position.Z),
		if pc then Vector2.new(pc.Position.X, pc.Position.Z) else nil,
		nil, -- 2e râtelier : `rack` est déjà le plus proche des deux
		if give then Vector2.new(give.Position.X, give.Position.Z) else nil,
		line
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
	-- Comptoir vide (créateur, 2026-12-19) : Carré pose la vue et attend un client ; Rond en sort. Au doigt, il n'y a pas
	-- de touche de sortie : le bouton lui-même fait sortir.
	local action: string, ready = offer.action, offer.ready
	local verb = TEXT[offer.action]
	if offer.action == "Stamp" and not offer.ready and HandsOnCameraController.IsWaiting() then
		local device = InputController.GetDevice()
		if device == "Touch" then
			action, ready, verb = "Leave", true, TEXT.Leave
		else
			verb = TEXT.NoCustomer
			detail = if device == "Gamepad" then TEXT.LeavePad else TEXT.LeaveKey
		end
	elseif offer.action == "Stamp" and not offer.ready and HandsOnCameraController.CanWait() then
		action, ready, verb = "Wait", true, TEXT.Wait
		detail = TEXT.NoCustomer
	elseif not offer.ready then
		detail = if offer.action == "Give" then TEXT.NeedSkis else TEXT.NoCustomer
	elseif offer.action == "Stamp" then
		-- Combien de forfaits attendent (le nombre du serveur) : il descend d'un à chaque coup.
		local left = number(ATTR_STAMP)
		detail = if left == 1 then TEXT.OnePass else string.format(TEXT.Passes, left)
	end
	-- « Tamponner » : sur le plateau du comptoir, face au client. « Donner » : sur le groupe de clients qui attendent.
	local tray = ownAnchor(TRAY_TAG)
	local anchor: Vector3
	if offer.action == "Take" then
		anchor = rack.Position + Vector3.new(0, 2.5, 0)
	elseif offer.action == "Pc" and pc then
		anchor = pc.Position + Vector3.new(0, 2.5, 0)
	elseif offer.action == "Give" and give then
		anchor = give.Position + Vector3.new(0, 2.5, 0)
	elseif tray then
		anchor = tray.Position + Vector3.new(0, 1.4, 0)
	else
		anchor = counter.Position + Vector3.new(0, 2.5, 0)
	end
	return {
		id = `HandsOn:{action}`,
		verb = verb,
		ready = ready,
		detail = detail,
		anchor = anchor,
	}
end

-- À l'appui, le joueur est amené en douceur là où le geste se fait : contre le comptoir, tourné vers le client
-- (tampon) ; ou simplement tourné vers les clients (remise). Jamais plus vite qu'en marchant (le serveur surveille les
-- déplacements), rien si le joueur est déjà en place. Le serveur, lui, a déjà jugé la place à l'appui.
-- Rend l'heure (os.clock) où le joueur est en place.
local approachTween: Tween? = nil
local function approach(to: Vector3?, toward: Vector3): number
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return os.clock()
	end
	local here = root.Position
	local at = if to then Vector3.new(to.X, here.Y, to.Z) else here
	local facing = (toward - at) * Vector3.new(1, 0, 1)
	if facing.Magnitude < 1e-3 then
		return os.clock()
	end
	facing = facing.Unit
	local gap = (at - here).Magnitude
	if gap < 0.4 and root.CFrame.LookVector:Dot(facing) > 0.97 then
		return os.clock() -- déjà en place
	end
	if gap > HandsOnStart.CounterReachStuds + 1 then
		return os.clock()
	end
	if approachTween then
		approachTween:Cancel()
	end
	local seconds = math.max(HandsOnStart.ApproachSeconds, gap / APPROACH_MAX_SPEED)
	local tween = TweenService:Create(
		root,
		TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = CFrame.lookAt(at, at + facing) }
	)
	approachTween = tween
	tween:Play()
	return os.clock() + seconds
end

function HandsOnController.Activate()
	local offer = HandsOnController.GetOffer()
	if offer == nil or not offer.ready then
		return
	end
	if offer.id == "HandsOn:Pc" then
		HandsOnPcController.Open() -- le PC : son écran s'ouvre ici, l'achat part de l'écran
	elseif offer.id == "HandsOn:Leave" then
		HandsOnCameraController.StopWaiting()
	elseif offer.id == "HandsOn:Wait" then
		local counter, tray = ownAnchor(COUNTER_TAG), ownAnchor(TRAY_TAG)
		if counter and tray then
			HandsOnCameraController.SetSettle(approach(counter.Position, tray.Position + tray.CFrame.LookVector * 4))
			HandsOnCameraController.Wait() -- rien au serveur : personne à servir
		end
	else
		Net.FireServer(Network.Names.CounterServe, "Tickets") -- le serveur juge la place À CET INSTANT
		local counter, tray, give = ownAnchor(COUNTER_TAG), ownAnchor(TRAY_TAG), ownAnchor(GIVE_TAG)
		if offer.id == "HandsOn:Stamp" and counter and tray then
			-- La vue du comptoir ne part qu'une fois le joueur en place (jamais pendant ce déplacement).
			HandsOnCameraController.SetSettle(approach(counter.Position, tray.Position + tray.CFrame.LookVector * 4))
		elseif offer.id == "HandsOn:Give" and give then
			-- À sa place réservée, face aux clients qui attendent (attribut Stand posé par le serveur).
			local stand = give:GetAttribute("Stand")
			approach(if typeof(stand) == "Vector3" then stand else nil, give.Position)
		end
	end
end

-- Ardoise « n / 20 » : le chiffre saute à chaque client servi (le texte est écrit par le serveur).
local function watchSlate(instance: Instance)
	-- Deux faces (joueur, clients) : FaceFront et FaceBack.
	local scales: { UIScale } = {}
	for _, name in { "FaceFront", "FaceBack" } do
		local gui = instance:WaitForChild(name, 5)
		local label = if gui then gui:WaitForChild("Count", 5) else nil
		if label and label:IsA("TextLabel") then
			local scale = Instance.new("UIScale")
			scale.Parent = label
			table.insert(scales, scale)
		end
	end
	instance:GetAttributeChangedSignal("Served"):Connect(function()
		if Feedback.VisualOptions().reducedMotion then
			return
		end
		for _, scale in scales do
			scale.Scale = if instance:GetAttribute("Glow") == true then 1.6 else 1.35
			TweenService:Create(scale, SLATE_POP, { Scale = 1 }):Play()
		end
	end)
end

function HandsOnController.Init() end

function HandsOnController.Start()
	player:GetAttributeChangedSignal(ATTR_PAID_SEQ):Connect(onPaid)
	lastBonusSeq = number("HandsOnLeaBonusSeq")
	player:GetAttributeChangedSignal("HandsOnLeaBonusSeq"):Connect(onLeaBonus)
	player:GetAttributeChangedSignal("HandsOnTeamSeq"):Connect(function()
		hireQuietUntil = os.clock() + HIRE_QUIET_SECONDS
	end)
	player:GetAttributeChangedSignal(ATTR_ON):Connect(warmGestures)
	warmGestures()
	player:GetAttributeChangedSignal(ATTR_CARRY):Connect(onCarry)
	CollectionService:GetInstanceAddedSignal(GAIN_TAG):Connect(animateGain)
	CollectionService:GetInstanceAddedSignal(SLATE_TAG):Connect(function(slate)
		task.spawn(watchSlate, slate)
	end)
	for _, slate in CollectionService:GetTagged(SLATE_TAG) do
		task.spawn(watchSlate, slate)
	end
end

return HandsOnController
