--!strict
-- StreamKeeper : pendant une cinématique, redemande au moteur (RequestStreamAroundAsync) le chargement autour des points de la trajectoire de la caméra, quelques secondes avant son passage. Propriétaire : lead-luau-developer.
--
-- Retour PS5 du 2026-12-08 : des objets lointains disparaissaient pendant l'ouverture (StreamingEnabled : la zone
-- demandée avant le départ peut être déchargée pendant le vol, la caméra étant loin du personnage). Échéancier pur :
-- Utilities/CinematicLoading.Plan / Due ; réglages : Config/Cinematics.StreamPath. Sans effet si StreamingEnabled est
-- coupé. Demandes non bloquantes (task.spawn + pcall), au plus MaxInFlight à la fois ; les erreurs sont ignorées
-- (indicatif : la cinématique ne s'arrête jamais pour un chargement). Aucune Remote, rien d'envoyé au serveur par le
-- jeu (la demande est une fonction du moteur).
--
-- API :
--   StreamKeeper.New(duration, sample): Keeper?   -- nil sans StreamingEnabled
--   StreamKeeper.Update(keeper, t)                -- à chaque image (t = temps écoulé de la cinématique)
--   StreamKeeper.Stop(keeper)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicLoading = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicLoading"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))

export type Keeper = {
	plan: { CinematicLoading.Entry },
	cursor: number,
	queue: { Vector3 },
	inFlight: number,
	stopped: boolean,
}

local StreamKeeper = {}

local CONFIG = Cinematics.StreamPath
local player = Players.LocalPlayer

function StreamKeeper.New(duration: number, sample: CinematicLoading.Sampler): Keeper?
	if not Workspace.StreamingEnabled then
		return nil
	end
	local ok, plan = pcall(CinematicLoading.Plan, duration, sample, {
		step = CONFIG.Step,
		lookDistance = CONFIG.LookDistance,
		minSpacing = CONFIG.MinSpacing,
		refresh = CONFIG.Refresh,
		maxPoints = CONFIG.MaxPoints,
	})
	if not ok then
		warn(`[StreamKeeper] trajectoire non échantillonnée : {plan}`)
		return nil
	end
	return { plan = plan, cursor = 1, queue = {}, inFlight = 0, stopped = false }
end

local function request(keeper: Keeper, point: Vector3)
	keeper.inFlight += 1
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(point, CONFIG.RequestTimeout)
		end)
		keeper.inFlight -= 1
	end)
end

function StreamKeeper.Update(keeper: Keeper?, t: number)
	if keeper == nil or keeper.stopped then
		return
	end
	local cursor, due = CinematicLoading.Due(keeper.plan, keeper.cursor, t, CONFIG.Lead)
	keeper.cursor = cursor
	for _, point in due do
		table.insert(keeper.queue, point)
	end
	while #keeper.queue > 0 and keeper.inFlight < CONFIG.MaxInFlight do
		request(keeper, table.remove(keeper.queue, 1) :: Vector3)
	end
end

function StreamKeeper.Stop(keeper: Keeper?)
	if keeper then
		keeper.stopped = true
		table.clear(keeper.queue)
	end
end

return StreamKeeper
