--!strict
-- HandsOnService : « nouvelle boucle du début », lot 1 (accord du créateur du 2026-12-17) : UN client seul arrive au guichet, le joueur lui donne un coup de tampon (25 €), va chercher une paire de skis au râtelier et la lui donne (35 €), le client part vers la piste. Derrière Features.HandsOnStart, ÉTEINT par défaut. Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review) :
-- - Éteint (drapeau à false et aucune dérogation Studio) : ce service ne crée rien, n'écoute rien d'utile, ne crédite
--   rien. Dérogation Studio pour UN joueur et UNE session : MET_Debug « HandsOnStart true|false » (FeatureGate, store
--   _DEV ou mémoire seulement ; jamais sur le place publié).
-- - Le SERVEUR décide de tout : cadence des arrivées, phase du client, paire portée, montants (Config/HandsOnStart),
--   place du joueur (position vue par le serveur, MovementService.IsPositionTrusted, portées de la Config). Règles
--   pures : Utilities/HandsOnRules (tests/unit/HandsOnStart.spec).
-- - Un appui n'apporte AUCUNE donnée du client : Remote CounterServe déjà existante, relayée par CounterService
--   (signal HandsOnPress) vers `press`. L'invite est celle du jeu (UI/Refonte, offre de Controllers/HandsOnController ;
--   le jeu n'a aucun ProximityPrompt). Anti-répétition (HandsOnRules.Press, PressMinSeconds) : un appui en double ne
--   paie jamais deux fois. La place est celle que le SERVEUR voit, sans ligne de vue : la distance au tapis suffit.
-- - Journal : une ligne « [HandsOn] » à chaque étape (session, arrivée, client prêt, parti) et à chaque appui
--   (action, ou refus avec sa raison). Preuve sans joueur humain : MET_Debug « HandsOnProof » (Studio + store de test).
-- - « État avant argent » : la phase avance AVANT le crédit, sans yield entre les deux ; crédit par
--   EconomyService.Credit (raison "Customer"), montants entiers de la Config.
-- - Tant que l'interrupteur est allumé pour un joueur : encaissement automatique du guichet et plaques du Réveil
--   inactifs pour lui (gardes dans CounterService et PadService ; rien n'est supprimé).
-- - AUCUNE sauvegarde : état de session seulement (table `sessions`), effacé au départ du joueur. Seul le solde change,
--   par EconomyService.
-- - Affichage du lot 1 (provisoire, pièces simples) : client = figurant R15 du serveur (CharacterRigService.NewFigure,
--   repli en pièce simple), mot au-dessus de sa tête (« Forfait », « Skis »), râtelier en pièces simples, paire
--   soudée dans le dos du joueur, « +25 € » flottant. Dossier Workspace.MET_HandsOn/<UserId>, créé à l'allumage.
--   Sons, vibration et mouvement du « +€ » : Controllers/HandsOnController (attributs Player HandsOn*).
--
-- API publique (serveur) :
--   HandsOnService.IsActive(player): boolean
--   HandsOnService.GetDebug(player): { [string]: any }?
--   HandsOnService.Register(commands, resolvePlayer, noPlayer) / HandsOnService.Help   -- MET_Debug

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Format = require(Shared.Utilities.Format)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local NewStart = require(Shared.Config.NewStart)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local R15Rules = require(Shared.Utilities.R15Rules)
local World = require(Shared.Config.World)

local CharacterRigService = require(script.Parent.CharacterRigService)
local CounterService = require(script.Parent.CounterService)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local MovementService = require(script.Parent.MovementService)
local ValleyService = require(script.Parent.ValleyService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local FEATURE: FeatureGate.Feature = "HandsOnStart"
local TICK = 0.1 -- s : pas de la boucle du serveur
local FOLDER_NAME = "MET_HandsOn"
local GAIN_TAG = "HandsOnGain" -- BillboardGui « +25 € » (le client l'anime)
local RACK_TAG = "HandsOnRack" -- pièce d'ancrage du râtelier (le client y lit la place)
local COUNTER_TAG = "HandsOnCounter" -- pièce d'ancrage du tapis du guichet (idem)
local PROOF_WAIT = 45 -- s : attente la plus longue d'un client prêt, pour la preuve

-- Attributs Player lus par Controllers/HandsOnController (session seulement, jamais sauvegardés).
local ATTR = table.freeze({
	On = "HandsOn", -- boolean : boucle active pour ce joueur
	Phase = "HandsOnPhase", -- string : HandsOnRules.Phase
	Carry = "HandsOnCarry", -- boolean : une paire sur le dos
	PaidSeq = "HandsOnPaidSeq", -- number : +1 à chaque paiement
	PaidCents = "HandsOnPaidCents", -- number : montant du dernier paiement
})

local WOOD = Color3.fromHex("7A5433")
local SKI_COLORS = { Color3.fromHex("C8372D"), Color3.fromHex("1B2A4E"), Color3.fromHex("E8B23A") }
local CUSTOMER_LOOK = table.freeze({
	skin = Color3.fromHex("E0B08C"),
	jacket = Color3.fromHex("C8372D"),
	pants = Color3.fromHex("2B3A55"),
})

type Session = {
	state: HandsOnRules.State,
	index: number,
	layoutOn: boolean,
	folder: Folder,
	matStuds: Vector2, -- plan local, studs
	rackStuds: Vector2,
	points: { [string]: Vector3 }, -- monde : stand, arrive, leaveSide, leaveEnd, counter
	customer: Model?,
	bubble: TextLabel?,
	tween: Tween?,
	carry: Model?,
	paidSeq: number,
	creditRefused: boolean,
}

local HandsOnService = {}

local sessions: { [Player]: Session } = {}
local proving: { [Player]: boolean } = {}

local function log(player: Player, text: string)
	print(`[HandsOn] {player.UserId} : {text}`)
end

-- ===== Pièces simples =====

local function part(parent: Instance, name: string, cframe: CFrame, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.Parent = parent
	return p
end

local function anchor(parent: Instance, name: string, at: Vector3): Part
	local p = part(parent, name, CFrame.new(at), Vector3.new(1, 1, 1), Color3.new(1, 1, 1))
	p.Transparency = 1
	return p
end

-- Râtelier provisoire : deux poteaux, une barre, trois paires de skis posées debout.
local function buildRack(folder: Folder, at: Vector3, face: Vector3): Part
	local frame = CFrame.lookAt(at, at + face)
	local model = Instance.new("Model")
	model.Name = "Rack"
	for _, x in { -3, 3 } do
		local post = part(model, "Post", frame * CFrame.new(x, 2, 0), Vector3.new(0.5, 4, 0.5), WOOD)
		post.CanCollide = true
	end
	part(model, "Bar", frame * CFrame.new(0, 3.6, 0), Vector3.new(6.5, 0.4, 0.4), WOOD)
	for i, color in SKI_COLORS do
		local x = (i - 2) * 1.7
		for _, dx in { -0.25, 0.25 } do
			part(
				model,
				"Ski",
				frame * CFrame.new(x + dx, 2.7, -0.35) * CFrame.Angles(math.rad(8), 0, 0),
				Vector3.new(0.35, 5.4, 0.1),
				color
			)
		end
	end
	model.Parent = folder
	local hold = anchor(folder, "RackAnchor", at + Vector3.new(0, 3, 0))
	hold:AddTag(RACK_TAG)
	return hold
end

-- ===== Client (figurant) =====

local function setClip(model: Model?, clip: string)
	if model then
		model:SetAttribute(R15Rules.NpcClipAttribute, clip)
	end
end

local function newCustomer(session: Session): Model
	local model = CharacterRigService.NewFigure(HandsOnStart.CustomerRig, { paint = CUSTOMER_LOOK, clip = "Walk" })
	if model == nil then
		-- Gabarit pas prêt : pièce simple, pour que la boucle reste jouable.
		local fallback = Instance.new("Model")
		local body = part(fallback, "Body", CFrame.new(), Vector3.new(2, 5, 1.2), CUSTOMER_LOOK.jacket)
		body.PivotOffset = CFrame.new(0, -2.5, 0)
		fallback.PrimaryPart = body
		model = fallback
	end
	local figure = model :: Model
	figure.Name = "Customer"
	local root = figure.PrimaryPart :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Name = "Ask"
	gui.Adornee = root
	gui.Size = UDim2.fromScale(5, 1.6)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 160
	gui.Enabled = false
	local label = Instance.new("TextLabel")
	label.Name = "Word"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromHex("FFF8E7")
	label.BackgroundTransparency = 0.1
	label.TextColor3 = Color3.fromHex("2B2118")
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.3, 0)
	corner.Parent = label
	label.Parent = gui
	gui.Parent = root
	session.bubble = label
	return figure
end

local function pivotAt(at: Vector3, toward: Vector3): CFrame
	local flat = Vector3.new(toward.X - at.X, 0, toward.Z - at.Z)
	if flat.Magnitude < 0.05 then
		return CFrame.new(at)
	end
	return CFrame.lookAt(at, at + flat)
end

local function stopTween(session: Session)
	local tween = session.tween
	if tween then
		tween:Cancel()
		tween:Destroy()
		session.tween = nil
	end
end

-- Marche en ligne droite de la place actuelle vers `to`, en `seconds` (racine ancrée : une seule écriture répliquée).
local function walk(session: Session, to: Vector3, seconds: number, after: (() -> ())?)
	local model = session.customer
	local root = if model then model.PrimaryPart else nil
	if model == nil or root == nil then
		return
	end
	stopTween(session)
	local from = model:GetPivot().Position
	model:PivotTo(pivotAt(from, to))
	local goal = pivotAt(to, to + (to - from)) * root.PivotOffset:Inverse()
	local tween = TweenService:Create(root, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { CFrame = goal })
	session.tween = tween
	if after then
		tween.Completed:Once(function(state: Enum.PlaybackState)
			if state == Enum.PlaybackState.Completed and session.tween == tween then
				after()
			end
		end)
	end
	tween:Play()
end

local function removeCustomer(session: Session)
	stopTween(session)
	if session.customer then
		session.customer:Destroy()
		session.customer = nil
	end
	session.bubble = nil
end

-- ===== Paire portée =====

local function removeCarry(session: Session)
	if session.carry then
		session.carry:Destroy()
		session.carry = nil
	end
end

local function attachCarry(player: Player, session: Session)
	local character = player.Character
	local torso = if character
		then (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso"))
		else nil
	if character == nil or torso == nil or not torso:IsA("BasePart") then
		return
	end
	removeCarry(session)
	local model = Instance.new("Model")
	model.Name = "HandsOnSkis"
	for _, dx in { -0.22, 0.22 } do
		local ski = part(
			model,
			"Ski",
			torso.CFrame * CFrame.new(dx, 0.6, 0.75) * CFrame.Angles(0, 0, math.rad(12)),
			Vector3.new(0.3, 4.6, 0.1),
			SKI_COLORS[1]
		)
		ski.Anchored = false
		ski.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = ski
		weld.Parent = ski
	end
	model.Parent = character
	session.carry = model
end

-- ===== Affichage de l'état =====

local function showGain(session: Session, cents: number)
	local at = session.points.stand + Vector3.new(0, 6, 0)
	local hold = anchor(session.folder, "Gain", at)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Gain"
	gui.Adornee = hold
	gui.Size = UDim2.fromScale(6, 2)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 200
	local label = Instance.new("TextLabel")
	label.Name = "Amount"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextColor3 = Color3.fromHex("4CD26B") -- gains en vert (DEC-112)
	label.TextStrokeColor3 = Color3.fromHex("123A1C")
	label.TextStrokeTransparency = 0.2
	label.Text = `+{Format.MoneyExact(cents)}`
	label.Parent = gui
	gui:AddTag(GAIN_TAG)
	gui.Parent = hold
	Debris:AddItem(hold, 1.6)
end

local function publish(player: Player, session: Session)
	local state = session.state
	player:SetAttribute(ATTR.On, true)
	player:SetAttribute(ATTR.Phase, state.phase)
	player:SetAttribute(ATTR.Carry, state.carrying)
	local bubble = session.bubble
	local gui = if bubble then bubble.Parent else nil
	if bubble and gui and gui:IsA("BillboardGui") then
		if state.phase == "WaitStamp" then
			bubble.Text = "Forfait"
			gui.Enabled = true
		elseif state.phase == "WaitSkis" then
			bubble.Text = "Skis"
			gui.Enabled = true
		else
			gui.Enabled = false
		end
	end
	if state.carrying then
		if session.carry == nil or session.carry.Parent == nil then
			attachCarry(player, session) -- aussi après une réapparition du personnage
		end
	else
		removeCarry(session)
	end
end

-- ===== Session =====

local function metersToStuds(p: Vector2): Vector2
	return Vector2.new(World.MetersToStuds(p.X), World.MetersToStuds(p.Y))
end

local function meters(spot: { x: number, z: number }): Vector2
	return Vector2.new(spot.x, spot.z)
end

local function getFolder(player: Player): Folder
	local root = Workspace:FindFirstChild(FOLDER_NAME)
	if root == nil then
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = Workspace
		root = created
	end
	local folder = Instance.new("Folder")
	folder.Name = tostring(player.UserId)
	folder.Parent = root
	return folder
end

local function stop(player: Player)
	local session = sessions[player]
	if session == nil then
		return
	end
	sessions[player] = nil
	removeCustomer(session)
	removeCarry(session)
	session.folder:Destroy()
	log(player, "session arrêtée")
	if player.Parent ~= nil then
		for _, name in ATTR do
			player:SetAttribute(name, nil)
		end
	end
end

local function start(player: Player, index: number): Session?
	local spots = NewStartLayout.Spots()
	local rentalId = if NewStartLayout.IsOn() then NewStart.Layout.rentalSpot else "Rental_A"
	local rental = NewStartLayout.Emplacement(rentalId)
	if spots.Counter == nil or spots.CounterMat == nil or rental == nil then
		return nil
	end
	local counter, mat = meters(spots.Counter), meters(spots.CounterMat)
	local places = HandsOnRules.Places(counter, mat, meters(rental))
	local points: { [string]: Vector3 } = {}
	local wanted: { [string]: Vector2 } = {
		stand = places.stand,
		arrive = places.arrive,
		leaveSide = places.leaveSide,
		leaveEnd = places.leaveEnd,
		rack = places.rack,
		mat = mat,
		counter = counter,
	}
	for name, local2 in wanted do
		local world = ValleyService.ToWorld(index, metersToStuds(local2))
		if world == nil then
			return nil -- terrain pas encore là : nouvel essai au pas suivant
		end
		points[name] = world
	end
	local folder = getFolder(player)
	anchor(folder, "CounterAnchor", points.mat + Vector3.new(0, 3.5, 0)):AddTag(COUNTER_TAG)
	buildRack(folder, points.rack, points.counter - points.rack)
	local session: Session = {
		state = HandsOnRules.New(os.clock()),
		index = index,
		layoutOn = NewStartLayout.IsOn(),
		folder = folder,
		matStuds = metersToStuds(mat),
		rackStuds = metersToStuds(places.rack),
		points = points,
		customer = nil,
		bubble = nil,
		tween = nil,
		carry = nil,
		paidSeq = 0,
		creditRefused = false,
	}
	sessions[player] = session
	log(player, `session démarrée (place {if session.layoutOn then "nouveau début" else "ancien début"})`)
	publish(player, session)
	return session
end

local function onEvent(session: Session, event: HandsOnRules.Event)
	local points = session.points
	if event == "Arrive" then
		removeCustomer(session)
		local model = newCustomer(session)
		model:PivotTo(pivotAt(points.arrive, points.stand))
		model.Parent = session.folder
		session.customer = model
		setClip(model, "Walk")
		walk(session, points.stand, HandsOnStart.WalkInSeconds, nil)
	elseif event == "Ready" then
		stopTween(session)
		local model = session.customer
		if model then
			model:PivotTo(pivotAt(points.stand, points.counter))
			setClip(model, "Queue")
		end
	elseif event == "Gone" then
		removeCustomer(session)
	end
end

local function leave(session: Session)
	local points = session.points
	setClip(session.customer, "Walk")
	local first = HandsOnStart.WalkOutSeconds * 0.45
	walk(session, points.leaveSide, first, function()
		walk(session, points.leaveEnd, HandsOnStart.WalkOutSeconds - first, nil)
	end)
end

function HandsOnService.IsActive(player: Player): boolean
	return sessions[player] ~= nil
end

local function placeName(where: HandsOnRules.Where): string
	return if where.atRack and not where.atCounter then "râtelier" elseif where.atCounter then "guichet" else "loin"
end

-- Un appui du joueur (CounterServe relayée). Aucune donnée du client. `forced` : place imposée par la preuve
-- (MET_Debug « HandsOnProof », Studio + store de test seulement) ; un vrai appui est ignoré pendant la preuve.
local function press(player: Player, forced: HandsOnRules.Where?): HandsOnRules.Outcome?
	local session = sessions[player]
	if session == nil or not FeatureGate.IsOn(FEATURE, player) or not ValleyService.IsOccupiedBy(player) then
		return nil
	end
	if forced == nil and proving[player] then
		return nil
	end
	local feet = if MovementService.IsPositionTrusted(player) then ValleyService.GetCharacterLocal(player) else nil
	local where: HandsOnRules.Where = forced or HandsOnRules.Where(feet, session.matStuds, session.rackStuds)
	local before = session.state.phase
	local after, outcome = HandsOnRules.Press(session.state, os.clock(), where)
	session.state = after -- état AVANT argent ; aucun yield jusqu'au crédit
	if outcome.kind == "None" then
		log(player, `appui refusé ({outcome.reason or "?"}) ; phase {before}, place {placeName(where)}`)
		return outcome
	end
	log(player, `appui {outcome.kind} ; client {outcome.customer}, +{outcome.cents}, phase {before} -> {after.phase}`)
	if outcome.cents > 0 then
		if EconomyService.Credit(player, outcome.cents, "Customer") then
			session.paidSeq += 1
			player:SetAttribute(ATTR.PaidCents, outcome.cents)
			player:SetAttribute(ATTR.PaidSeq, session.paidSeq)
			showGain(session, outcome.cents)
		elseif not session.creditRefused then
			session.creditRefused = true
			warn(`[HandsOn] {player.UserId} : crédit de {outcome.cents} refusé (profil ou plafond)`)
		end
	end
	if outcome.kind == "Give" then
		leave(session)
	end
	publish(player, session)
	return outcome
end

-- Preuve de la boucle entière sans joueur humain : mêmes règles, même `press`, même crédit ; seule la place est
-- imposée. Rend { ok, steps } et écrit une ligne « [HandsOn][Proof] » par étape.
local function prove(player: Player): Reply
	if sessions[player] == nil then
		return { ok = false, error = "Aucune session : HandsOnStart true d'abord" }
	end
	if proving[player] then
		return { ok = false, error = "Preuve déjà en cours" }
	end
	proving[player] = true
	local steps: { string } = {}
	local allOk = true
	local function note(ok: boolean, text: string)
		allOk = allOk and ok
		local line = `{if ok then "ok" else "ÉCHEC"} : {text}`
		table.insert(steps, line)
		print(`[HandsOn][Proof] {line}`)
	end
	local COUNTER: HandsOnRules.Where = { atCounter = true, atRack = false }
	local RACK: HandsOnRules.Where = { atCounter = false, atRack = true }
	local FAR: HandsOnRules.Where = { atCounter = false, atRack = false }
	local function balance(): number
		return EconomyService.GetBalance(player) or 0
	end
	-- Un appui, puis la comparaison : action, raison du refus, argent gagné.
	local function name(kind: string, reason: string?): string
		return if reason then `{kind} ({reason})` else kind
	end
	local function expect(label: string, where: HandsOnRules.Where, kind: string, reason: string?, cents: number)
		local had = balance()
		local outcome = press(player, where)
		local gained = balance() - had
		local ok = outcome ~= nil and outcome.kind == kind and outcome.reason == reason and gained == cents
		local got = if outcome then name(outcome.kind, outcome.reason) else "rien"
		note(ok, `{label} -> {got}, +{gained} (attendu {name(kind, reason)}, +{cents})`)
	end
	local gap = HandsOnStart.PressMinSeconds + 0.1
	local deadline = os.clock() + PROOF_WAIT
	while sessions[player] ~= nil and sessions[player].state.phase ~= "WaitStamp" and os.clock() < deadline do
		task.wait(0.2)
	end
	local session = sessions[player]
	if session == nil or session.state.phase ~= "WaitStamp" then
		note(false, `aucun client prêt après {PROOF_WAIT} s`)
	else
		local start = balance()
		note(session.customer ~= nil, "client arrivé devant le guichet, il attend son tampon")
		expect("appui de loin", FAR, "None", "TooFar", 0)
		task.wait(gap)
		expect("tampon au guichet", COUNTER, "Stamp", nil, HandsOnStart.StampCents)
		expect("double appui tout de suite", COUNTER, "None", "TooSoon", 0)
		task.wait(gap)
		expect("guichet sans les skis", COUNTER, "None", "NeedSkis", 0)
		task.wait(gap)
		expect("prise au râtelier", RACK, "Take", nil, 0)
		task.wait(gap)
		expect("2e prise au râtelier", RACK, "None", "Carrying", 0)
		task.wait(gap)
		expect("remise des skis", COUNTER, "Give", nil, HandsOnStart.SkisCents)
		task.wait(gap)
		expect("guichet, client parti", COUNTER, "None", "NoCustomer", 0)
		local total = balance() - start
		local wanted = HandsOnStart.StampCents + HandsOnStart.SkisCents
		note(total == wanted, `total gagné +{total} (attendu +{wanted})`)
	end
	proving[player] = nil
	print(`[HandsOn][Proof] {if allOk then "RÉUSSIE" else "ÉCHOUÉE"} ({#steps} étapes)`)
	return { ok = allOk, steps = steps }
end

local function step(player: Player, now: number)
	local session = sessions[player]
	local wanted = FeatureGate.IsOn(FEATURE, player)
		and ValleyService.IsOccupiedBy(player)
		and EconomyService.GetBalance(player) ~= nil
	if not wanted then
		if session then
			stop(player)
		end
		return
	end
	local index = ValleyService.GetValleyIndex(player)
	if index == nil then
		return
	end
	if session and (session.index ~= index or session.layoutOn ~= NewStartLayout.IsOn()) then
		stop(player) -- vallée ou place changée : la boucle repart sur les nouvelles places
		session = nil
	end
	if session == nil then
		session = start(player, index)
		if session == nil then
			return
		end
	end
	local after, event = HandsOnRules.Tick(session.state, now)
	if event then
		session.state = after
		log(player, `{event} ; client {after.customer}, phase {after.phase}`)
		onEvent(session, event)
		publish(player, session)
	elseif session.state.carrying and (session.carry == nil or session.carry.Parent == nil) then
		publish(player, session) -- personnage réapparu : la paire revient sur son dos
	end
end

function HandsOnService.GetDebug(player: Player): { [string]: any }?
	local session = sessions[player]
	if session == nil then
		return nil
	end
	local state = session.state
	return {
		phase = state.phase,
		customer = state.customer,
		carrying = state.carrying,
		paidCents = state.paidCents,
		nextArrivalIn = math.max(0, state.nextArrivalAt - os.clock()),
		hasFigure = session.customer ~= nil,
	}
end

-- ===== MET_Debug =====

HandsOnService.Help = table.freeze({
	"HandsOnStart [true|false] [cible]  (Studio + store de test : nouvelle boucle du début, lot 1, pour ce joueur et cette session)",
	"HandsOnPress [cible]  (Studio : rejoue un appui du joueur là où il se tient)",
	"HandsOnProof [cible]  (Studio : joue la boucle entière sans joueur, ≈ 5 à 30 s ; lignes [HandsOn][Proof], rend { ok, steps })",
})

function HandsOnService.Register(commands: Commands, resolvePlayer: (unknown) -> Player?, noPlayer: (unknown) -> Reply)
	commands.HandsOnStart = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = true
		if on ~= nil then
			done = FeatureGate.SetOverride(FEATURE, player, on ~= false)
		end
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn(FEATURE, player),
			provisional = HandsOnStart.Provisional,
			session = HandsOnService.GetDebug(player),
		}
	end
	commands.HandsOnPress = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		local outcome = press(player)
		return { ok = true, outcome = outcome, session = HandsOnService.GetDebug(player) }
	end
	commands.HandsOnProof = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		if not FeatureGate.OverridesAllowed() then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement" }
		end
		return prove(player)
	end
end

function HandsOnService.Init() end

function HandsOnService.Start()
	CounterService.HandsOnPress:Connect(function(player: Player)
		press(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		proving[player] = nil
		stop(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		stop(player)
	end)
	task.spawn(function()
		local warned = 0
		while true do
			task.wait(TICK)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(step, player, now)
				if not ok and warned < 5 then
					warned += 1
					warn(`[HandsOn] {err}`)
				end
			end
		end
	end)
end

return HandsOnService
