--!strict
-- ChairRideController : le joueur monte sur le télésiège animé (attente sur la ligne d'embarquement, demande au serveur, personnage assis qui suit SON siège, descente à la gare amont). Propriétaire : lead-luau-developer.
--
-- Principes (DEC-099 ; Services/ChairRideService, Utilities/ChairCycle, Config/ChairLift) :
-- - Comme un vrai télésiège : le joueur s'arrête sur la ligne d'embarquement (repère Board de la gare aval, à moins de
--   BoardRadius studs, immobile BoardDwell s) ; le client envoie l'INTENTION ChairRide(true). Aucun bouton : l'invite
--   et l'écran (« Avance jusqu'à la ligne », « Descendre ») sont à proposer à l'ui-ux.
-- - Le serveur choisit le siège et la place (attribut Player ChairRide) ; le client attend à la place, puis s'assoit
--   (Humanoid.Sit, saut coupé) et suit le siège : AlignPosition et AlignOrientation rigides en mode une pièce, cible
--   recalculée à chaque pas de physique sur l'heure du serveur. La position du personnage se réplique comme d'habitude :
--   les autres joueurs le voient assis sur le même siège (même cycle chez eux).
-- - Arrivée (heure d'arrivée de l'attribut) : le personnage descend sur le côté (droite de la ligne, comme le repère
--   Unload), se relève, le saut revient ; ChairRide(false). Attribut retiré par le serveur, personnage perdu ou
--   télésiège disparu : tout est relâché.
-- - Avant le passage du siège, s'éloigner de plus de BoardRadius × 2 studs = renoncer (ChairRide(false)).
--
-- API : ChairRideController.IsRiding(): boolean ; ChairRideController.GetDebug(): { [string]: any }

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Types = Shared:WaitForChild("Types")
local Utilities = Shared:WaitForChild("Utilities")
local ChairCycle = require(Utilities:WaitForChild("ChairCycle"))
local ChairFollowRules = require(Utilities:WaitForChild("ChairFollowRules"))
local ChairLift = require(Config:WaitForChild("ChairLift"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))

local ChairLiftController = require(script.Parent:WaitForChild("ChairLiftController"))

type Ride = {
	line: ChairLiftController.Line,
	seat: number,
	place: number,
	boardAt: number,
	arriveAt: number,
	seated: boolean,
}

local PATTR = ClientContract.PlayerAttributes
local CHECK_SECONDS = 0.1
local REQUEST_COOLDOWN = 3
local STILL_SPEED = 4 -- studs/s : au-dessus, le joueur n'attend pas sur la ligne

local ChairRideController = {}

local player = Players.LocalPlayer
local ride: Ride? = nil
local dwell = 0
local lastRequest = -math.huge
local holders: { attachment: Attachment, position: AlignPosition, orientation: AlignOrientation }? = nil
local consumed: string? = nil -- attribution déjà jouée (ou abandonnée) : jamais rejouée
local counters = { requests = 0, rides = 0, released = 0 }

local function characterParts(): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		return nil, nil
	end
	return humanoid, root
end

local function parse(value: unknown): Ride?
	if typeof(value) ~= "string" then
		return nil
	end
	local owner, liftId, seat, place, boardAt, arriveAt =
		string.match(value, "^(%d+)|(%d+)|(%d+)|(%d)|([%d%.]+)|([%d%.]+)$")
	local ownerId, id = tonumber(owner), tonumber(liftId)
	local seatIndex, placeIndex = tonumber(seat), tonumber(place)
	local board, arrive = tonumber(boardAt), tonumber(arriveAt)
	if ownerId == nil or id == nil or seatIndex == nil or placeIndex == nil or board == nil or arrive == nil then
		return nil
	end
	local line = ChairLiftController.FindLine(ownerId, id)
	if line == nil then
		return nil
	end
	return {
		line = line,
		seat = seatIndex,
		place = math.clamp(placeIndex, 1, 4),
		boardAt = board,
		arriveAt = arrive,
		seated = false,
	}
end

-- Cible de la racine du personnage assis à la place de son siège, à l'heure t. SEC-A : même calcul que le contrôle du
-- serveur (Utilities/ChairFollowRules), qui retire l'attribution si la racine s'en écarte trop.
local function seatedTarget(current: Ride, t: number): CFrame
	return ChairFollowRules.RootTarget(current.line.loop, current.boardAt, current.place, t)
end

local function release(humanoid: Humanoid?, root: BasePart?, stepOut: boolean)
	local current = ride
	ride = nil
	if holders then
		holders.position:Destroy()
		holders.orientation:Destroy()
		holders.attachment:Destroy()
		holders = nil
	end
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		if humanoid.Sit then
			humanoid.Sit = false
		end
	end
	if stepOut and current and current.seated and root then
		local loop = current.line.loop
		local seatCFrame = ChairCycle.SeatCFrame(loop, loop.unloadS, ChairLift.GripDrop)
		local place = seatCFrame * CFrame.new(ChairLift.SeatPlaces[current.place])
		local ground = place.Position - Vector3.new(0, ChairLift.SeatPlaces[current.place].Y, 0)
		local out = ground + loop.right * ChairLift.UnloadStep + Vector3.new(0, 3, 0)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.lookAt(out, out + loop.right)
		if humanoid then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
	counters.released += 1
end

local function attach(humanoid: Humanoid, root: BasePart, current: Ride)
	local attachment = Instance.new("Attachment")
	attachment.Name = "MET_ChairRide"
	attachment.Parent = root
	local position = Instance.new("AlignPosition")
	position.Name = "MET_ChairRidePosition"
	position.Mode = Enum.PositionAlignmentMode.OneAttachment
	position.Attachment0 = attachment
	position.RigidityEnabled = true
	position.Parent = root
	local orientation = Instance.new("AlignOrientation")
	orientation.Name = "MET_ChairRideOrientation"
	orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orientation.Attachment0 = attachment
	orientation.RigidityEnabled = true
	orientation.Parent = root
	holders = { attachment = attachment, position = position, orientation = orientation }
	local target = seatedTarget(current, Workspace:GetServerTimeNow())
	position.Position = target.Position
	orientation.CFrame = target.Rotation
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid.Sit = true
	current.seated = true
	counters.rides += 1
end

-- Pas de physique : cible du siège ; avant le passage, le joueur marche jusqu'à sa place.
local function follow()
	local current = ride
	if current == nil then
		return
	end
	local humanoid, root = characterParts()
	if humanoid == nil or root == nil or current.line.model.Parent == nil then
		release(humanoid, root, false)
		return
	end
	local t = Workspace:GetServerTimeNow()
	if t >= current.arriveAt then
		release(humanoid, root, true)
		Net.FireServer(Network.Names.ChairRide, false)
		return
	end
	if not current.seated then
		if t >= current.boardAt - 0.1 then
			attach(humanoid, root, current)
		end
		return
	end
	local target = seatedTarget(current, t)
	local active = holders
	if active then
		active.position.Position = target.Position
		active.orientation.CFrame = target.Rotation
	end
	if not humanoid.Sit then
		humanoid.Sit = true
	end
end

-- Attente de la place (avant le passage du siège) et demande d'embarquement sur la ligne.
local function check()
	local humanoid, root = characterParts()
	local current = ride
	if current then
		if humanoid and root and not current.seated then
			local loop = current.line.loop
			local at = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop)
				* CFrame.new(ChairLift.SeatPlaces[current.place])
			local stand = at.Position - Vector3.new(0, ChairLift.SeatPlaces[current.place].Y, 0)
			local gap = Vector3.new(root.Position.X - stand.X, 0, root.Position.Z - stand.Z).Magnitude
			if gap > ChairLift.BoardRadius * 2 then
				release(humanoid, root, false)
				Net.FireServer(Network.Names.ChairRide, false)
			elseif gap > 0.6 then
				humanoid:MoveTo(stand)
			end
		end
		return
	end
	local assigned = player:GetAttribute(PATTR.ChairRide)
	if typeof(assigned) == "string" and assigned ~= consumed then
		-- Attribution arrivée avant la ligne (réplication) : nouvel essai.
		ride = parse(assigned)
		if ride then
			consumed = assigned
		end
		return
	end
	if humanoid == nil or root == nil or assigned ~= nil then
		dwell = 0
		return
	end
	local velocity = root.AssemblyLinearVelocity
	if Vector3.new(velocity.X, 0, velocity.Z).Magnitude > STILL_SPEED or humanoid.Sit then
		dwell = 0
		return
	end
	-- Ligne d'embarquement la plus proche (tous les télésièges animés connus du client).
	local near = false
	local here = root.Position
	for _, line in ChairLiftController.GetLines() do
		local loop = line.loop
		local board = ChairCycle.SeatCFrame(loop, loop.boardS, ChairLift.GripDrop).Position
		local flat = Vector3.new(board.X - here.X, 0, board.Z - here.Z).Magnitude
		if flat <= ChairLift.BoardRadius and math.abs(board.Y - here.Y) <= 6 then
			near = true
			break
		end
	end
	if not near then
		dwell = 0
		return
	end
	dwell += CHECK_SECONDS
	local now = os.clock()
	if dwell >= ChairLift.BoardDwell and now - lastRequest >= REQUEST_COOLDOWN then
		lastRequest = now
		counters.requests += 1
		Net.FireServer(Network.Names.ChairRide, true)
	end
end

local function onAttribute()
	local value = player:GetAttribute(PATTR.ChairRide)
	if value == nil then
		if ride then
			local humanoid, root = characterParts()
			-- Retiré par le serveur avant l'arrivée (télésiège démoli…) : relâché sur place ; après : descente normale.
			release(humanoid, root, ride.seated and Workspace:GetServerTimeNow() >= ride.arriveAt - 0.5)
		end
		return
	end
	if ride or value == consumed then
		return
	end
	ride = parse(value)
	if ride then
		consumed = value :: string
	end
	dwell = 0
end

function ChairRideController.IsRiding(): boolean
	return ride ~= nil
end

function ChairRideController.GetDebug(): { [string]: any }
	local current = ride
	local t = Workspace:GetServerTimeNow()
	return {
		attribute = player:GetAttribute(PATTR.ChairRide),
		riding = current ~= nil,
		seated = if current then current.seated else false,
		seat = if current then current.seat else nil,
		place = if current then current.place else nil,
		secondsToBoard = if current then math.round((current.boardAt - t) * 10) / 10 else nil,
		secondsToArrive = if current then math.round((current.arriveAt - t) * 10) / 10 else nil,
		requests = counters.requests,
		rides = counters.rides,
		released = counters.released,
	}
end

function ChairRideController.Start()
	player:GetAttributeChangedSignal(PATTR.ChairRide):Connect(onAttribute)
	onAttribute()
	player.CharacterRemoving:Connect(function()
		if ride then
			release(nil, nil, false)
		end
	end)
	RunService.PreSimulation:Connect(function()
		local ok, err = pcall(follow)
		if not ok then
			warn(`[ChairRide] Suivi du siège : {err}`)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			local ok, err = pcall(check)
			if not ok then
				warn(`[ChairRide] Embarquement : {err}`)
			end
		end
	end)
end

return ChairRideController
