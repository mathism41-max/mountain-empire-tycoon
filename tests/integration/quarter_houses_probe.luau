--!strict
-- Sonde de performance PROVISOIRE : 40 maisons des quartiers de renommée posées d'un coup. Propriétaire : qa-engineer.
-- Cas : tests/manual/JALON_COFFRES_PLANS_2_JOUEURS.md, TC-PERF-01 (mode B, tant que le service des quartiers du Lead
-- n'existe pas). Le mode A (vrais quartiers ouverts par le jeu) reste la mesure qui compte.
--
-- Usage : PENDANT UN PLAY seulement (« Clients et serveur »), barre de commande en contexte SERVEUR. Jamais en mode
-- édition : rien ne doit rester dans le place (règle safety-and-permissions). Relancer le script retire les maisons.
-- Positions : plan 1 « Autour du guichet » (assets/plans/station_models/plan_01_Heritage.luau, mètres du repère de la
-- vallée, 2,5 studs par mètre ; cran 0 / 12 = façade vers -Z / +Z). Modèles PROCHES uniquement (pire cas : aucune
-- version lointaine), rangés sous ReplicatedStorage.MET_Assets.Village.Quarters (import du 2026-12-09, place v384).
-- Construit dans un dossier non attaché, puis attaché en une fois (une seule réplication groupée).

local VALLEY = 1 -- vallée du joueur 1 : D:Invoke("Valley", "Player1").index
local STUDS_PER_METER = 2.5
local FOLDER_NAME = "MET_QAQuarterProbe"

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local existing = Workspace:FindFirstChild(FOLDER_NAME)
if existing then
	existing:Destroy()
	print("[QA] sonde des quartiers retirée")
	return
end

local source = ReplicatedStorage:FindFirstChild("MET_Assets")
source = source and source:FindFirstChild("Village")
source = source and source:FindFirstChild("Quarters")
local valley = Workspace:FindFirstChild("MET_Map")
valley = valley and valley:FindFirstChild("Valleys")
valley = valley and valley:FindFirstChild("Valley_" .. VALLEY)
local origin = valley and valley:FindFirstChild("Origin")
if source == nil or origin == nil or not origin:IsA("BasePart") then
	warn("[QA] introuvable : MET_Assets.Village.Quarters ou MET_Map.Valleys.Valley_" .. VALLEY .. ".Origin")
	return
end

-- { palier, abscisses (m), rangée cran 0 (variante B), rangée cran 12 (variante A) } : plan 1, 8 maisons par quartier.
local QUARTERS = {
	{ 6, { 80.5, 93.5, 106.5, 119.5 }, -245.7, -260.3 },
	{ 7, { -119.5, -106.5, -93.5, -80.5 }, -245.7, -260.3 },
	{ 8, { -119.5, -106.5, -93.5, -80.5 }, -385.7, -400.3 },
	{ 9, { -19.5, -6.5, 6.5, 19.5 }, -385.7, -400.3 },
	{ 10, { 80.5, 93.5, 106.5, 119.5 }, -385.7, -400.3 },
}

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { Workspace.Terrain }

local folder = Instance.new("Folder")
folder.Name = FOLDER_NAME
local placed, missing, noGround = 0, 0, 0
local started = os.clock()

local function place(tier: number, variant: string, xMeters: number, zMeters: number, cran: number)
	local template = (source :: Instance):FindFirstChild(`MET_Village_Quarter{tier}_{variant}`)
	if template == nil or not template:IsA("Model") then
		missing += 1
		return
	end
	local flat = (origin :: BasePart).CFrame * CFrame.new(xMeters * STUDS_PER_METER, 0, zMeters * STUDS_PER_METER)
	local hit = Workspace:Raycast(flat.Position + Vector3.new(0, 400, 0), Vector3.new(0, -1200, 0), params)
	if hit == nil then
		noGround += 1
		return
	end
	local clone = template:Clone()
	clone:PivotTo(CFrame.new(hit.Position) * CFrame.Angles(0, math.rad(cran * 15), 0))
	clone.Parent = folder
	placed += 1
end

for _, q in QUARTERS do
	local tier, xs, zB, zA = q[1] :: number, q[2] :: { number }, q[3] :: number, q[4] :: number
	for _, x in xs do
		place(tier, "B", x, zB, 0)
		place(tier, "A", x, zA, 12)
	end
end

folder.Parent = Workspace
local parts = 0
for _, d in folder:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	end
end
print(
	`[QA] sonde des quartiers : {placed} maisons posées (attendu 40), {missing} modèle(s) absent(s), {noGround} sans sol,`
		.. ` {parts} BasePart(s), {string.format("%.1f", (os.clock() - started) * 1000)} ms ; vallée {VALLEY}`
)
