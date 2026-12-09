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
-- Vérification du 2026-12-09 (retour PS5 : bâtiments qui disparaissent pendant la cinématique de retour) :
-- - Prime : avant la 1re image (pendant le noir), les points des Lead premières secondes sont demandés et attendus
--   (au plus `timeout` s) : la caméra ne démarre plus sur une zone vide.
-- - Les points restés en file alors que la caméra est déjà passée sont abandonnés (CinematicLoading.Prune) : la file ne
--   prend plus de retard sur les points suivants.
-- - Bilan à la fin (Stop) : une ligne « [StreamKeeper] <id> : n demandes, x à temps, y en retard… » dans la sortie.
--   « En retard » = le moteur a fini APRÈS le passage de la caméra : si ce nombre n'est pas faible en Play, rapprocher
--   les plans (caméra moins loin de l'avatar) plutôt que d'augmenter les demandes.
--
-- API :
--   StreamKeeper.New(duration, sample, label?): Keeper?   -- nil sans StreamingEnabled
--   StreamKeeper.Prime(keeper, timeout)            -- yield : demandes des Lead premières secondes, attendues
--   StreamKeeper.Update(keeper, t)                 -- à chaque image (t = temps écoulé de la cinématique)
--   StreamKeeper.Stop(keeper)                      -- arrêt et ligne de bilan
--   StreamKeeper.GetStats(keeper): Stats?

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CinematicLoading = require(Shared:WaitForChild("Utilities"):WaitForChild("CinematicLoading"))
local Cinematics = require(Shared:WaitForChild("Config"):WaitForChild("Cinematics"))

export type Keeper = {
	label: string,
	plan: { CinematicLoading.Entry },
	cursor: number,
	queue: { CinematicLoading.Entry },
	inFlight: number,
	stopped: boolean,
	t: number, -- dernier temps de cinématique reçu (Update)
	stats: CinematicLoading.Stats,
}

local StreamKeeper = {}

local CONFIG = Cinematics.StreamPath
local DROP_GRACE = 0.5 -- secondes : un point dépassé depuis plus longtemps n'est plus demandé
local player = Players.LocalPlayer

function StreamKeeper.New(duration: number, sample: CinematicLoading.Sampler, label: string?): Keeper?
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
	return {
		label = label or "?",
		plan = plan,
		cursor = 1,
		queue = {},
		inFlight = 0,
		stopped = false,
		t = 0,
		stats = CinematicLoading.NewStats(),
	}
end

local function request(keeper: Keeper, entry: CinematicLoading.Entry)
	keeper.inFlight += 1
	keeper.stats.requested += 1
	local sentAt = os.clock()
	task.spawn(function()
		local ok = pcall(function()
			player:RequestStreamAroundAsync(entry.point, CONFIG.RequestTimeout)
		end)
		keeper.inFlight -= 1
		local stats = keeper.stats
		stats.maxWait = math.max(stats.maxWait, os.clock() - sentAt)
		if not ok then
			stats.failed += 1
		elseif keeper.stopped or keeper.t > entry.at then
			-- Terminée après le passage de la caméra (ou après la fin de la cinématique).
			stats.late += 1
		else
			stats.onTime += 1
		end
	end)
end

local function enqueueDue(keeper: Keeper, t: number)
	local from = keeper.cursor
	local cursor = CinematicLoading.Due(keeper.plan, from, t, CONFIG.Lead)
	for index = from, cursor - 1 do
		table.insert(keeper.queue, keeper.plan[index])
	end
	keeper.cursor = cursor
end

local function pump(keeper: Keeper)
	local kept, dropped = CinematicLoading.Prune(keeper.queue, keeper.t, DROP_GRACE)
	keeper.queue = kept
	keeper.stats.dropped += dropped
	while #keeper.queue > 0 and keeper.inFlight < CONFIG.MaxInFlight do
		request(keeper, table.remove(keeper.queue, 1) :: CinematicLoading.Entry)
	end
end

-- Avant la 1re image : demande les points des Lead premières secondes et attend leur fin (au plus `timeout` s).
function StreamKeeper.Prime(keeper: Keeper?, timeout: number)
	if keeper == nil or keeper.stopped then
		return
	end
	keeper.t = 0
	enqueueDue(keeper, 0)
	local deadline = os.clock() + math.max(timeout, 0)
	pump(keeper)
	while (keeper.inFlight > 0 or #keeper.queue > 0) and os.clock() < deadline and not keeper.stopped do
		task.wait(0.05)
		pump(keeper)
	end
end

function StreamKeeper.Update(keeper: Keeper?, t: number)
	if keeper == nil or keeper.stopped then
		return
	end
	keeper.t = t
	enqueueDue(keeper, t)
	pump(keeper)
end

function StreamKeeper.GetStats(keeper: Keeper?): CinematicLoading.Stats?
	return if keeper then table.clone(keeper.stats) else nil
end

function StreamKeeper.Stop(keeper: Keeper?)
	if keeper == nil or keeper.stopped then
		return
	end
	keeper.stopped = true
	keeper.stats.dropped += #keeper.queue
	table.clear(keeper.queue)
	keeper.stats.pending = keeper.inFlight
	print(CinematicLoading.Summary(keeper.label, keeper.stats))
end

return StreamKeeper
