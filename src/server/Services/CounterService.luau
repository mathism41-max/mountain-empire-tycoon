--!strict
-- CounterService : guichet d'Émile (comptoir, tapis de service, panneau d'accueil) dans la vallée du joueur, attributs du comptoir et encaissement À LA MAIN (Remote CounterServe) (refonte B2, DEC-042, DEC-046). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies ; skill roblox-security-review) :
-- - Le guichet et le panneau d'accueil sont des INSTALLATIONS FIXES (Config/ValleyTemplate.Spots), pas des objets de
--   station : greybox serveur (repli, en attendant les modèles de l'Art), identifiants RÉSERVÉS
--   (UpgradeRules.FixtureIds) portés par l'attribut BuildingId pour la Remote StepBuy.
-- - CounterServe(post) : seul le poste "Tickets" a un comptoir au prototype ; vallée OCCUPÉE par le joueur ;
--   personnage sur le tapis de service (distance SERVEUR <= MAT_REACH) ; un client dans la file (sinon AUCUNE
--   réponse, aucun son) ; prix calculé par le serveur (VisitorService.ServeTicket, × Fête), crédit "Customer" ;
--   XP ClientManual ; compteur onboarding.servedByHand (PadService). Cadence (U1, ACCUEIL_10_MIN §3.5 point 3, DEC-110
--   B) : un client toutes les 2,5 s (WelcomeRules.HandServe, horloge SERVEUR) ; un appui trop tôt est GARDÉ (un seul)
--   et servi dès que l'anneau est plein : jamais perdu, jamais doublé. Le joueur s'AJOUTE à Léa (point 4) : les
--   encaissements des employés continuent dans la simulation, le sien prend le client suivant de la file.
-- - DEC-179 (test du 14/12 matin, correction du créateur le même jour) : encaissement AUTOMATIQUE. Plus aucune touche :
--   tant que le personnage se tient dans la zone derrière le guichet (Utilities/AutoServeRules.Inside, position du
--   SERVEUR, côté joueur), un client est servi toutes les 2,5 s ; immobile (moins de 2 studs) plus de 150 s : toutes
--   les 5 s, jusqu'au prochain déplacement. Boucle du serveur (AutoServeRules.Tick) ; même service qu'avant
--   (ServeTicket, XP, compteurs, ActionResult « CounterServe » qui déclenche le geste et la vibration côté client,
--   Controllers/AutoServeController). La Remote CounterServe reste déclarée mais n'est plus acceptée
--   (AutoServeRules.Enabled) : le client n'envoie rien. Diagnostic : attribut AutoServeSlow du guichet.
-- - DEC-190 (Play du 16/12, choix du créateur : « mode guichet », comme une machine de musculation) : la zone derrière le
--   guichet est remplacée. CounterServe hors du guichet, à DOCK_REACH du tapis ou du comptoir : le SERVEUR place le
--   personnage sur le tapis, tourné vers les clients (MovementService.NoteTeleport), attribut joueur AtCounter vrai.
--   Placé : encaissement automatique (cadence et ralentissement d'avant, AutoServeRules) ; chaque CounterServe sert
--   tout de suite le client suivant, au plus un toutes les PRESS_MIN s (geste, son et vibration du client sur
--   l'ActionResult « CounterServe ») et compte comme un mouvement (pas de ralentissement à 150 s). Le personnage
--   s'éloigne du tapis de plus de DOCK_LEAVE studs : il quitte le guichet. Économie inchangée : le plafond des
--   arrivées reste celui de la cadence automatique (SetPlayerServeRate) ; appuyer vide la file plus vite.
-- - Attributs du comptoir (ClientContract.CounterAttributes) écrits seulement s'ils changent (1 fois par seconde).
-- - DEC-056, lot V1 : le panneau d'accueil suit sa version d'apparence (ligne "Look" de la clé "WelcomeSign", achetée
--   sur une plaque, LookService) : version 1 = greybox, version 2 ou 3 = modèle de l'Art (LookRules.FixtureAssets,
--   repli sur la version d'en dessous, puis greybox). Refait quand la version change (UpgradeService.StepsChanged).
-- - DEC-058 : Léa (employée du poste "Tickets") est montrée derrière le comptoir, MODÉLISÉE (MET_Char_Lea_A), dès
--   qu'elle est embauchée (CrewRules.IsHired : menu Équipe ou plaque du Réveil), et retirée si elle ne l'est plus.
--   Règle générique de tous les employés : Utilities/CharacterLooks.StaffFigure (poste -> modèle, Config/Characters
--   StaffModels et StaffPlaces) ; aucune version ni plaque d'apparence. Modèle absent de MET_Assets : aucun figurant.
--   Modèle ancré, sans collision ni rayon, Station/StaffFigure_Tickets, SANS attribut Post (ce n'est pas un comptoir).
--   Revu à l'embauche (CrewChanged) et à chaque rafraîchissement (1 fois par seconde).
-- - DEC-068 : niveaux 2 à 4 du guichet (Config Upgrades.Counter.levels, achetés par BuildUpgrade -> UpgradeService.BuyLevel).
--   Le niveau (UpgradeService.GetFixtureLevel) choisit le greybox : 1 = bureau, 2 = cabane en bois, 3 = cabane aménagée
--   (auvent, enseigne, lanternes, soubassement), 4 = vrai guichet de station (soubassement de pierre, toit d'ardoise,
--   liseré rouge, vitre, enseigne « FORFAITS »). Attribut Level (BuildingAttributes) et panneau « NIV. n » dès le niv. 2.
--   Modèle refait quand le niveau change (UpgradeService.StepsChanged, clé "Counter"). Le kit
--   MET_Building_TicketBooth_A n'est pas encore importé : niveaux 2 à 4 en pièces simples.
-- - 2026-12-10, kit du début (docs/reports/import-debut-2026-12-10.md) : NIVEAU 1 = modèle de l'Art
--   MET_Building_Counter_L1 au point Counter (pivot du modèle remis à la hauteur du bureau greybox : bulle, aide et
--   tapis côté client lisent ce pivot) et MET_Building_Counter_Mat_L1 au point CounterMat (tapis « Mat », sans
--   collision ; l'encaissement lit toujours le POINT CounterMat, jamais la pièce). Enseigne vierge « Billets » écrite
--   par le jeu (DEC-050). Léa sur le repère Staff (plancher), calendrier du secret sur le repère Calendar
--   (StartKitController). Lanterne : lumière de nuit au repère Lamp (Model genre "Lamp", budget de la vallée).
--   Panneau d'accueil version 1 = MET_Sign_Welcome_A_Look1 (rondins). Repli greybox si un modèle est absent.
-- - 3e Play du 2026-12-10 : tapis de l'Art recalé sur le centre de ses pièces VISIBLES (point CounterMat ; un écart
--   de plus de 0,25 stud est corrigé et signalé par un warn « tapis de l'Art recalé »). Guichet et panneau étiquetés
--   CameraShellRules.Tag : la caméra du joueur s'arrête devant eux (Controllers/CameraShellController, client).
-- - Règle du créateur (DEC-115, rappelée le 2026-12-10) : Léa est un vrai personnage Roblox R15 (gabarit nommé
--   « Lea », Services/CharacterRigService.NewFigure ; clé de figurant « R15:Lea », CharacterLooks.StaffFigureKey),
--   animée par les clients (NpcRigController) ; le modèle de l'Art MET_Char_Lea_A reste le repli tant que le gabarit
--   n'est pas prêt (le figurant est reposé dès qu'il l'est, rafraîchissement d'une seconde).
-- - Décision du créateur (2026-12-10) : le panneau d'accueil est CACHÉ (gardé : BuildingId, plaques, achats) tant que
--   le portique « STATION DE STEVE » est debout (vestige StationSign, HeritageService) ; une fois le portique retiré,
--   il est refait et affiche « Bienvenue dans la station de <DisplayName> » (StartKitRules.WelcomeText). Jamais les
--   deux panneaux d'entrée à la fois.
-- - Nouveau début, lot 2 (DEC-139, drapeau NewStart) : le genre WelcomeSign devient l'ARCHE de l'Art
--   (Config/NewStart.ArchModel : Landmarks/MET_Landmark_WelcomeArch_B) à sa place du lot 1 (20 ; -82), cran 0 ; même
--   BuildingId, mêmes attributs Steps (pastilles des lignes Ads / Transport / Partners), aucune nouvelle sauvegarde.
--   Couches cachées par la finition, montrées par les CLIENTS (Controllers/ArchController, attribut MET_Layers recopié
--   sur le Model du jeu). Seule la collision Opt_FamilySign est décidée ici : solide seulement quand le panneau
--   « Forfait famille » est montré (Utilities/ArchRules.FamilySignShown, pastilles du SERVEUR). Suggestion de la voie
--   (plaques Welcome2 à Welcome10, « Hint ») publiée en attributs HintPad / HintLine / HintStep / HintCents /
--   HintState (PadService.ArchHint, 1 fois par seconde, écrits seulement s'ils changent). Arche absente de MET_Assets :
--   panneau caché comme au lot 1 (repli).
--
-- API publique (serveur) :
--   CounterService.GetModel(player): Model?
-- Remote : CounterServe.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ArchRules = require(Shared.Utilities.ArchRules)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local BuildingModels = require(Shared.Utilities.BuildingModels)
local Buildings = require(Shared.Config.Buildings)
local CameraShellRules = require(Shared.Utilities.CameraShellRules)
local CharacterLooks = require(Shared.Utilities.CharacterLooks)
local Characters = require(Shared.Config.Characters)
local ClientContract = require(Shared.Types.ClientContract)
local CrewRules = require(Shared.Utilities.CrewRules)
local LookRules = require(Shared.Utilities.LookRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local NewStart = require(Shared.Config.NewStart)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NoSnowZone = require(Shared.Utilities.NoSnowZone)
local StartKitRules = require(Shared.Utilities.StartKitRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local WelcomeRules = require(Shared.Utilities.WelcomeRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local AutoServeRules = require(Shared.Utilities.AutoServeRules)
local Signal = require(Shared.Utilities.Signal)

local CharacterRigService = require(script.Parent.CharacterRigService)
local FeatureGate = require(script.Parent.FeatureGate)
local CrewService = require(script.Parent.CrewService)
local HeritageService = require(script.Parent.HeritageService)
local MovementService = require(script.Parent.MovementService)
local NewStartService = require(script.Parent.NewStartService)
local PadService = require(script.Parent.PadService)
local PlayEvents = require(script.Parent.PlayEvents)
local ProgressService = require(script.Parent.ProgressService)
local UpgradeService = require(script.Parent.UpgradeService)
local ValleyService = require(script.Parent.ValleyService)
local VisitorService = require(script.Parent.VisitorService)

local CATTR = ClientContract.CounterAttributes
local BATTR = ClientContract.BuildingAttributes
-- Distance du personnage au centre du tapis (studs, plan local). 2026-12-12 (test PS5 du créateur, accord pour cette
-- seule valeur) : 4 m -> 5 m (12,5 studs) ; zone d'encaissement élargie du client (UI/ServeZoneRules : 8,5 studs, 10
-- pour en sortir), marge de retard réseau au-dessus. Le côté (joueur ou clients) n'est filtré que par le client.
local MAT_REACH = World.MetersToStuds(5)
local DOCK_REACH = 14 -- studs : distance (à plat) au tapis ou au comptoir pour se placer au guichet (DEC-190)
local DOCK_LEAVE = 3 -- studs : éloigné du tapis de plus que ça, le joueur quitte le guichet
local PRESS_MIN = 0.45 -- s : un appui sert au plus un client toutes les 0,45 s
local SIGN_KEY = "WelcomeSign"
local SIGN_SHOWN_ATTR = "WelcomeShown" -- panneau d'accueil montré (portique retiré) ; diagnostic
local ARCH_ATTR = "NewStartArch" -- true : le modèle du genre WelcomeSign est l'arche du nouveau début (lot 2)
local ARCH = NewStart.ArchModel
local HINT_ATTRS = { "HintPad", "HintLine", "HintStep", "HintCents", "HintState" } -- Types/NewStart.UpgradeHint
-- Panneaux vierges des modèles de l'Art (fiches assets/models/signage/*_FICHE.md) : texte écrit par le jeu.
local SIGN_BOARDS = {
	{ part = "MET_Sign_Welcome_A_Sign_WoodLight", text = "Bienvenue", facing = Vector3.new(0, 0, -1) },
	{ part = "MET_Sign_Welcome_A_Look2_Sign_WoodLight", text = "Bienvenue", facing = Vector3.new(0, 0, -1) },
	{ part = "MET_Sign_Welcome_A_Look1_Sign_BlockLight", text = "Bienvenue", facing = Vector3.new(0, 0, -1) },
}
-- 2026-12-10 : guichet niveau 1 et son tapis (kit du début) ; enseigne vierge écrite par le jeu (DEC-050).
local COUNTER_ASSET = "Buildings/MET_Building_Counter_L1"
local COUNTER_MAT_ASSET = "Buildings/MET_Building_Counter_Mat_L1"
local COUNTER_BOARDS = {
	{ part = "MET_Building_Counter_L1_Sign_BlockLight", text = "Billets", facing = Vector3.new(0, 0, -1) },
}
local DESK_HEIGHT = 1.1 -- m : bureau greybox (le pivot du modèle de l'Art est remis à mi-hauteur, comme le bureau)
local LAMP_WARM = Color3.fromHex("FFB65C")
local MAT_COLOR = Color3.fromRGB(70, 110, 160) -- tapis greybox (repli)
local MAT_TOLERANCE = 0.25 -- studs : écart toléré entre le centre visible du tapis de l'Art et le point CounterMat

local STAFF_POST = "Tickets" -- poste tenu au guichet (Léa)

-- `lea` : figurant de Léa posé (nil : aucun) ; `leaPath` : modèle de l'Art qu'il copie.
type Built = { index: number, counter: Model, sign: Model, lea: Model?, leaPath: string? }

local CounterService = {}

local built: { [Player]: Built } = {}

-- Fonctions de l'arche (lot 2), définies plus bas (avant makeModel).
local archModel: () -> Model?
local syncFamilySign: (Player, Model) -> ()

local function studs(spot: ValleyTemplate.Spot): Vector2
	return Vector2.new(World.MetersToStuds(spot.x), World.MetersToStuds(spot.z))
end

local function box(parent: Instance, name: string, at: Vector3, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.WoodPlanks
	part.CFrame = CFrame.new(at + Vector3.new(0, size.Y / 2, 0))
	part.Parent = parent
	return part
end

-- ===== Niveaux du guichet (DEC-068) =====

-- Pièce greybox : `at` = centre du pied (mètres, axes du monde comme le bureau), `size` en mètres, `tilt` : degrés
-- autour de X (toits). Sans collision par défaut ; `solid` pour les murs et le soubassement.
type PieceSpec = {
	name: string,
	at: Vector3,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	solid: boolean?,
	tilt: number?,
	transparency: number?,
	text: string?, -- texte de l'enseigne (face avant, -Z)
}

type PieceExtra = { solid: boolean?, tilt: number?, transparency: number?, text: string? }

local TRIM = {
	WoodWall = Color3.fromHex("8A5A34"),
	WoodRoof = Color3.fromHex("6B4528"),
	Plaster = Color3.fromHex("EDE3CF"),
	Slate = Color3.fromHex("3B3F46"),
	Red = Color3.fromHex("C8282E"),
	Stone = Color3.fromHex("8C8C88"),
	Snow = Color3.fromHex("F4F7FB"),
	Glass = Color3.fromHex("9CC4E4"),
	Lamp = Color3.fromHex("FFB65C"),
	Board = Color3.fromHex("EDE3CF"),
	Ink = Color3.fromHex("3B2716"),
}

local function piece(
	name: string,
	x: number,
	y: number,
	z: number,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	extra: PieceExtra?
): PieceSpec
	return {
		name = name,
		at = Vector3.new(x, y, z),
		size = size,
		color = color,
		material = material,
		solid = if extra then extra.solid else nil,
		tilt = if extra then extra.tilt else nil,
		transparency = if extra then extra.transparency else nil,
		text = if extra then extra.text else nil,
	}
end

-- Pièces d'un niveau (>= 2) : cabane de 3,4 x 2,6 m derrière le bureau (le tapis du joueur reste 4 m derrière, Léa à
-- 0,95 m derrière le bureau, DANS la cabane), fenêtre de service ouverte côté file (-Z).
local function levelPieces(level: number): { PieceSpec }
	local station = level >= 4
	local wallColor = if station then TRIM.Plaster else TRIM.WoodWall
	local wallMaterial = if station then Enum.Material.Concrete else Enum.Material.WoodPlanks
	local roofColor = if station then TRIM.Slate else TRIM.WoodRoof
	local roofMaterial = if station then Enum.Material.Slate else Enum.Material.WoodPlanks
	local solid: PieceExtra = { solid = true }
	local slabs = Vector3.new(3.9, 0.12, 1.7)
	local snow = Vector3.new(3.95, 0.1, 1.72)
	local pieces: { PieceSpec } = {
		piece("WallL", -1.6, 0, 0.8, Vector3.new(0.2, 2.3, 2.6), wallColor, wallMaterial, solid),
		piece("WallR", 1.6, 0, 0.8, Vector3.new(0.2, 2.3, 2.6), wallColor, wallMaterial, solid),
		piece("WallBack", 0, 0, 2, Vector3.new(3.4, 2.3, 0.2), wallColor, wallMaterial, solid),
		piece("Header", 0, 1.9, -0.5, Vector3.new(3.4, 0.4, 0.25), wallColor, wallMaterial, solid),
		piece("RoofFront", 0, 2.55, -0.05, slabs, roofColor, roofMaterial, { tilt = -20 }),
		piece("RoofBack", 0, 2.55, 1.55, slabs, roofColor, roofMaterial, { tilt = 20 }),
		piece("SnowFront", 0, 2.65, -0.05, snow, TRIM.Snow, Enum.Material.Snow, { tilt = -20 }),
		piece("SnowBack", 0, 2.65, 1.55, snow, TRIM.Snow, Enum.Material.Snow, { tilt = 20 }),
	}
	if level >= 3 then
		local plinthMaterial = if station then Enum.Material.Slate else Enum.Material.Cobblestone
		local signColor = if station then TRIM.Red else TRIM.Board
		table.insert(
			pieces,
			piece(
				"Plinth",
				0,
				-0.3,
				0.8,
				Vector3.new(3.7, if station then 1 else 0.5, 2.9),
				TRIM.Stone,
				plinthMaterial,
				solid
			)
		)
		table.insert(
			pieces,
			piece("Awning", 0, 2.15, -1.25, Vector3.new(3.8, 0.1, 1.3), TRIM.Red, Enum.Material.Fabric, { tilt = -12 })
		)
		table.insert(
			pieces,
			piece("Sign", 0, 2, -0.66, Vector3.new(2.2, 0.34, 0.08), signColor, Enum.Material.SmoothPlastic, {
				text = if station then "FORFAITS" else "BILLETS",
			})
		)
		local lamp = Vector3.new(0.2, 0.3, 0.2)
		table.insert(pieces, piece("LampL", -1.3, 1.75, -0.7, lamp, TRIM.Lamp, Enum.Material.Neon, nil))
		table.insert(pieces, piece("LampR", 1.3, 1.75, -0.7, lamp, TRIM.Lamp, Enum.Material.Neon, nil))
	end
	if station then
		table.insert(
			pieces,
			piece(
				"Trim",
				0,
				2.2,
				-0.88,
				Vector3.new(3.95, 0.14, 0.1),
				TRIM.Red,
				Enum.Material.SmoothPlastic,
				{ tilt = -20 }
			)
		)
		table.insert(
			pieces,
			piece(
				"Glass",
				0,
				1.1,
				-0.46,
				Vector3.new(2.9, 0.8, 0.04),
				TRIM.Glass,
				Enum.Material.Glass,
				{ transparency = 0.65 }
			)
		)
	end
	return pieces
end

local function addLevelPieces(model: Model, ground: Vector3, level: number)
	local s = World.StudsPerMeter
	for _, spec in levelPieces(level) do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Anchored = true
		part.Size = spec.size * s
		part.Color = spec.color
		part.Material = spec.material
		part.CanCollide = spec.solid == true
		part.CanQuery = spec.solid == true
		part.CanTouch = false
		part.CastShadow = spec.material ~= Enum.Material.Neon
		part.Transparency = spec.transparency or 0
		local center = ground + Vector3.new(spec.at.X, spec.at.Y + spec.size.Y / 2, spec.at.Z) * s
		part.CFrame = CFrame.new(center) * CFrame.Angles(math.rad(spec.tilt or 0), 0, 0)
		if spec.text then
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.PixelsPerStud = 50
			gui.Parent = part
			local label = Instance.new("TextLabel")
			label.BackgroundTransparency = 1
			label.Size = UDim2.fromScale(1, 1)
			label.Font = Enum.Font.GothamBold
			label.TextScaled = true
			label.Text = spec.text
			label.TextColor3 = if level >= 4 then TRIM.Board else TRIM.Ink
			label.Parent = gui
		end
		part.Parent = model
	end
end

-- Version d'apparence du panneau d'accueil (1 = greybox) : valeur du SERVEUR (profil).
local function signVersion(player: Player): number
	local lines = UpgradeService.GetLines(player, SIGN_KEY)
	return if lines then LookRules.Version({ [SIGN_KEY] = lines }, SIGN_KEY) else 1
end

-- Planches du panneau avec le texte de CE joueur (décision du créateur, 2026-12-10 : « Bienvenue dans la station de
-- <nom> » une fois le portique retiré ; DisplayName déjà modéré par Roblox, StartKitRules.WelcomeName).
local function signBoards(player: Player): { Buildings.BuildingSign }
	local text = StartKitRules.WelcomeText(player.DisplayName, player.Name)
	local boards: { Buildings.BuildingSign } = {}
	for _, board in SIGN_BOARDS do
		table.insert(boards, { part = board.part, text = text, facing = board.facing })
	end
	return boards
end

-- Modèle de l'Art du panneau à cette version (repli sur la version d'en dessous, jusqu'à la version 1 en rondins),
-- nil : greybox.
local function signAsset(version: number, boards: { Buildings.BuildingSign }): Model?
	local byVersion = LookRules.FixtureAssets[SIGN_KEY]
	if byVersion == nil then
		return nil
	end
	for wanted = version, 1, -1 do
		local paths = byVersion[wanted]
		local model = if paths then BuildingModels.CreateFromAsset(SIGN_KEY, paths, boards) else nil
		if model then
			return model
		end
	end
	return nil
end

-- Panneau d'accueil montré ? Seulement une fois le portique « STATION DE STEVE » retiré (jamais deux panneaux
-- d'entrée à la fois ; StartKitRules.WelcomeSignShown).
local function signShown(player: Player): boolean
	if NewStartLayout.IsOn() then
		return false -- nouveau début : l'arche remplace le panneau (lot 2) ; panneau gardé (pastilles, achats), caché
	end
	return StartKitRules.WelcomeSignShown(HeritageService.GetStates(player))
end

-- Panneau gardé (identifiant BuildingId, attributs Steps et LookVersion : plaques et achats inchangés) mais caché tant
-- que le portique est debout : invisible, sans collision ni rayon, textes éteints, pas d'arrêt de caméra.
local function hideSign(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 1
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
			descendant.CastShadow = false
		elseif descendant:IsA("SurfaceGui") or descendant:IsA("BillboardGui") then
			descendant.Enabled = false
		elseif descendant:IsA("Light") then
			descendant.Enabled = false
		end
	end
	model:RemoveTag(CameraShellRules.Tag)
end

-- Texte du panneau greybox (repli sans modèle de l'Art) : même texte que les planches de l'Art.
local function addGreyboxText(board: BasePart, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.PixelsPerStud = 50
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.Position = UDim2.fromScale(0.05, 0.1)
	label.Font = Enum.Font.SourceSansBold
	label.TextScaled = true
	label.TextColor3 = TRIM.Ink
	label.Text = text
	label.Parent = gui
end

-- Repère `name` d'un modèle de l'Art (Attachment sous une Part « Markers »), nil s'il manque.
local function markerOf(model: Instance?, name: string): Attachment?
	if model == nil then
		return nil
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Attachment") and descendant.Name == name then
			local host = descendant.Parent
			if host and host.Name == "Markers" then
				return descendant
			end
		end
	end
	return nil
end

-- Tapis de service greybox (repli) au point CounterMat : traversable.
local function addGreyboxMat(model: Model, index: number)
	local matGround = ValleyService.ToWorld(index, studs(NewStartLayout.Spots().CounterMat))
	if matGround then
		local mat = box(model, "Mat", matGround, Vector3.new(1.6, 0.05, 1.2) * World.StudsPerMeter, MAT_COLOR)
		mat.CanCollide = false
	end
end

-- Tapis de service de l'Art (niveau 1) dans le guichet, au point CounterMat : traversable, comme le greybox. false
-- s'il n'est pas importé ou si le terrain manque (l'appelant pose le greybox).
local function addArtMat(model: Model, index: number, origin: CFrame): boolean
	local spot = NewStartLayout.Spots().CounterMat
	local matGround = ValleyService.ToWorld(index, studs(spot))
	local mat = if matGround then BuildingModels.CreateFromAsset("Mat", { COUNTER_MAT_ASSET }) else nil
	if mat == nil or matGround == nil then
		return false
	end
	local visibleParts: { BasePart } = {}
	for _, descendant in mat:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.CanCollide = false
			descendant.CanTouch = false
			if descendant.Transparency < 1 then
				table.insert(visibleParts, descendant)
			end
		end
	end
	local placed = BuildGeometry.ObjectCFrame(origin, studs(spot), spot.rot, matGround.Y)
	mat:PivotTo(placed)
	-- 3e Play du 2026-12-10 : tapis vu à 2-3 studs de la place du joueur alors que son pivot était au point CounterMat.
	-- Le caillebotis est recalé sur ce qu'on VOIT (boîte des pièces visibles), centré sur le point CounterMat (celui
	-- de l'encaissement, de l'invite et du guidage), quel que soit le pivot rangé dans MET_Assets.
	local visible: { BuildGeometry.OrientedBox } = {}
	for _, part in visibleParts do
		table.insert(visible, { cframe = part.CFrame, size = part.Size })
	end
	local center = BuildGeometry.BoundsCenter(visible)
	if center then
		local shift = Vector3.new(placed.X - center.X, 0, placed.Z - center.Z)
		if shift.Magnitude > MAT_TOLERANCE then
			warn(`[Counter] tapis de l'Art recalé de {string.format("%.2f", shift.Magnitude)} studs (pivot décalé)`)
			mat:PivotTo(mat:GetPivot() + shift)
		end
	end
	mat.Parent = model
	return true
end

-- Lanterne du guichet de l'Art (repère Lamp) : PointLight éteinte, allumée la nuit par LightingController (genre
-- "Lamp" : budget de la vallée, les plus proches d'abord, coupée en qualité basse).
local function addCounterLamp(model: Model)
	local marker = markerOf(model, "Lamp")
	if marker == nil then
		return
	end
	local lamp = Instance.new("Model")
	lamp.Name = "CounterLamp"
	local holder = Instance.new("Part")
	holder.Name = "LightHolder"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.CastShadow = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.3, 0.3, 0.3)
	holder.CFrame = CFrame.new(marker.WorldPosition)
	holder.Parent = lamp
	local light = Instance.new("PointLight")
	light.Color = LAMP_WARM
	light.Range = 12
	light.Brightness = 1.2
	light.Shadows = false
	light.Enabled = false
	light.Parent = holder
	lamp.WorldPivot = holder.CFrame
	lamp:SetAttribute(BATTR.Kind, "Lamp")
	lamp.Parent = model
end

-- ===== Arche du nouveau début (lot 2, DEC-139) =====

-- Copie de l'arche de l'Art (ancrée, collisions du dossier `Colliders` gardées), attribut MET_Layers recopié sur le
-- Model du jeu ; vitres des lanternes NON taguées pour la nuit (ArchController les allume au niveau 1). nil si l'arche
-- n'est pas importée (repli : panneau caché du lot 1).
archModel = function(): Model?
	local model = BuildingModels.CreateFromAsset(SIGN_KEY, { ARCH.asset })
	if model == nil then
		return nil
	end
	local asset = BuildingModels.FindAsset(ARCH.asset)
	local layers = if asset then asset:GetAttribute(ARCH.layersAttribute) else nil
	if typeof(layers) == "string" then
		model:SetAttribute(ARCH.layersAttribute, layers)
		local mismatches = ArchRules.LayerMismatches(ArchRules.ParseLayersAttribute(layers))
		if #mismatches > 0 then
			warn(
				`[Counter] arche : MET_Layers et Config/NewStart.Arch diffèrent pour {table.concat(mismatches, ", ")}`
			)
		end
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Name == ARCH.glassPart then
			descendant:RemoveTag(BuildingModels.NightGlowTag)
		end
	end
	return model
end

-- Collision du panneau « Forfait famille » : solide seulement quand le panneau est montré (pastilles du serveur).
syncFamilySign = function(player: Player, model: Model)
	local lines = UpgradeService.GetLines(player, SIGN_KEY) or {}
	local solid = ArchRules.FamilySignShown(lines :: any)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") and descendant.Name == ARCH.familySignCollider then
			descendant.CanCollide = solid
			descendant.CanQuery = solid
		end
	end
end

-- Suggestion de la voie sur l'arche (attributs écrits seulement s'ils changent ; effacés hors suggestion).
local function syncArchHint(player: Player, model: Model)
	local hint = PadService.ArchHint(player)
	local values: { any } = if hint
		then { hint.pad, hint.line, hint.step, hint.cents, hint.state }
		else { nil, nil, nil, nil, nil }
	for index, name in HINT_ATTRS do
		if model:GetAttribute(name) ~= values[index] then
			model:SetAttribute(name, values[index])
		end
	end
end

-- Comptoir + tapis (niveau 1 : modèles de l'Art, repli greybox), ou panneau (modèle de l'Art à sa version, DEC-056,
-- repli greybox). Rien si le terrain n'est pas trouvé sous l'emplacement.
local function makeModel(player: Player, index: number, name: string, spot: ValleyTemplate.Spot, id: number): Model?
	local folder = ValleyService.GetStationFolder(index)
	local ground = ValleyService.ToWorld(index, studs(spot))
	if folder == nil or ground == nil then
		return nil
	end
	local s = World.StudsPerMeter
	local isSign = name == SIGN_KEY
	local version = if isSign then signVersion(player) else 1
	local boards = if isSign then signBoards(player) else nil
	-- Lot 2 : arche du nouveau début (drapeau NewStart), sinon panneau d'accueil d'aujourd'hui.
	local arch = if isSign and NewStartLayout.IsOn() then archModel() else nil
	local shown = isSign and (arch ~= nil or signShown(player))
	-- DEC-068 : niveau (installation fixe : ligne "Level" de la clé "Counter", jamais une valeur du client).
	local level = if isSign then 1 else UpgradeService.GetFixtureLevel(player, name)
	local origin = ValleyService.GetOriginCFrame(index)
	local art = if origin == nil
		then nil
		elseif arch then arch
		elseif isSign then signAsset(version, boards or {})
		elseif level == 1 then BuildingModels.CreateFromAsset(name, { COUNTER_ASSET }, COUNTER_BOARDS)
		else nil
	local model = art or Instance.new("Model")
	model.Name = name
	if art and origin then
		local placed = BuildGeometry.ObjectCFrame(origin, studs(spot), spot.rot, ground.Y)
		art:PivotTo(placed)
		if arch then
			art:SetAttribute(ARCH_ATTR, true)
		elseif isSign then
			for _, board in SIGN_BOARDS do
				local part = art:FindFirstChild(board.part, true)
				if part and part:IsA("BasePart") then
					art.PrimaryPart = part
					break
				end
			end
		else
			-- Pivot à mi-hauteur du bureau, comme le PrimaryPart du greybox (bulle, aide « Servir », tapis côté client).
			art.WorldPivot = placed + Vector3.new(0, DESK_HEIGHT * s / 2, 0)
			if not addArtMat(art, index, origin) then
				addGreyboxMat(art, index)
			end
			addCounterLamp(art)
		end
	elseif isSign then
		box(model, "Post", ground, Vector3.new(0.6, 3, 0.6) * s, Color3.fromRGB(110, 80, 55))
		local board = box(
			model,
			"Board",
			ground + Vector3.new(0, 2 * s, 0),
			Vector3.new(3, 1.4, 0.3) * s,
			Color3.fromRGB(196, 160, 110)
		)
		if boards and boards[1] then
			addGreyboxText(board, boards[1].text)
		end
		model.PrimaryPart = board
	else
		local desk = box(model, "Desk", ground, Vector3.new(3, DESK_HEIGHT, 1) * s, Color3.fromRGB(150, 105, 70))
		model.PrimaryPart = desk
		addGreyboxMat(model, index)
		if level >= 2 then
			addLevelPieces(model, ground, level)
			BuildingModels.AddLevelBadge(model, level, ground + Vector3.new(0, 3.9, 0.75) * s)
		end
	end
	if not isSign then
		model:SetAttribute(BATTR.Level, level)
		model:SetAttribute(CATTR.Post, "Tickets")
		local mat = studs(NewStartLayout.Spots().CounterMat)
		model:SetAttribute(CATTR.MatX, mat.X)
		model:SetAttribute(CATTR.MatZ, mat.Y)
	end
	if isSign then
		model:SetAttribute(BATTR.LookVersion, version)
	end
	model:SetAttribute(BATTR.BuildingId, id)
	model:SetAttribute(CATTR.OwnerUserId, player.UserId)
	model:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(UpgradeService.GetLines(player, name)))
	if not isSign then
		NoSnowZone.Mark(model) -- guichet et sa file : sans boules de neige (QA M4, §16.5.6)
	end
	-- 3e Play du 2026-12-10 : la caméra s'arrête devant le guichet et le panneau au lieu d'y entrer (côté client
	-- seulement : Controllers/CameraShellController ; règles : Utilities/CameraShellRules). Pas l'arche (lot 2) : on
	-- passe dessous, la caméra la traverse.
	if arch == nil then
		model:AddTag(CameraShellRules.Tag)
	end
	if arch then
		syncFamilySign(player, model)
	end
	if isSign then
		-- Décision du créateur (2026-12-10) : caché tant que le portique « STATION DE STEVE » est debout.
		model:SetAttribute(SIGN_SHOWN_ATTR, shown)
		if not shown then
			hideSign(model)
		end
	end
	model.Parent = folder
	return model
end

-- Portique retiré (ou remis en ruine par MET_Debug) : panneau refait, montré avec le nom du joueur ou caché.
local function syncSignShown(player: Player)
	local state = built[player]
	if state == nil then
		return
	end
	-- Lot 2 : l'arche est voulue (drapeau allumé, modèle importé) ou non ; refaite aussi quand le drapeau change.
	local archWanted = NewStartLayout.IsOn() and BuildingModels.HasAsset(ARCH.asset)
	local isArch = state.sign:GetAttribute(ARCH_ATTR) == true
	local shownWanted = archWanted or signShown(player)
	if isArch == archWanted and state.sign:GetAttribute(SIGN_SHOWN_ATTR) == shownWanted then
		return
	end
	local fresh = makeModel(
		player,
		state.index,
		SIGN_KEY,
		NewStartLayout.Spots().WelcomeSign,
		UpgradeRules.FixtureIds.WelcomeSign
	)
	if fresh then
		state.sign:Destroy()
		state.sign = fresh
	end
end

-- ===== Léa au guichet (DEC-058 : modélisée dès l'embauche) =====

-- Figurant à montrer pour l'employé d'un poste (nil : aucun) : « R15:<clé> » (personnage Roblox, gabarit prêt) ou
-- chemin du modèle de l'Art (repli) ; embauche lue sur le SERVEUR (équipe).
local function staffPathOf(player: Player, post: string): string?
	local crew = CrewService.GetCrew(player)
	local hired = crew ~= nil and CrewRules.IsHired(crew[post])
	return CharacterLooks.StaffFigureKey(post, hired, BuildingModels.HasAsset, CharacterRigService.HasNamed)
end

-- Corps du figurant : personnage R15 (CharacterRigService.NewFigure : racine seule ancrée, animé par les clients),
-- sinon copie ancrée du modèle de l'Art. nil : rien de prêt.
local function staffBody(path: string): Model?
	local rigKey = CharacterLooks.RigOf(path)
	if rigKey then
		return CharacterRigService.NewFigure(rigKey, { clip = "Idle" })
	end
	local asset = BuildingModels.FindAsset(path)
	if asset == nil or not asset:IsA("Model") then
		return nil
	end
	local model = (asset :: Model):Clone()
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanQuery = false
			descendant.CanTouch = false
		end
	end
	return model
end

-- Figurant sans collision ni rayon, posé à la place du poste (Config/Characters.StaffPlaces), face aux clients.
-- `host` : guichet de l'Art dont le repère Staff (sur le plancher) donne la position (orientation : celle du poste).
local function makeStaff(index: number, post: string, path: string, host: Model?): Model?
	local place = Characters.StaffPlaces[post]
	local anchor = if place then NewStartLayout.Spots()[place.anchor] else nil
	local folder = ValleyService.GetStationFolder(index)
	local origin = ValleyService.GetOriginCFrame(index)
	if place == nil or anchor == nil or folder == nil or origin == nil then
		return nil
	end
	local offset = BuildGeometry.Rotate(place.offset, BuildGeometry.YawOf(anchor.rot)) * World.StudsPerMeter
	local at = studs(anchor) + offset
	local ground = ValleyService.ToWorld(index, at)
	if ground == nil then
		return nil
	end
	local model = staffBody(path)
	if model == nil then
		return nil
	end
	model.Name = `StaffFigure_{post}`
	-- Pivot au sol entre les pieds, LookVector = face (fiche npc_lea) : GetPivot / PivotTo seulement.
	local pivot = BuildGeometry.ObjectCFrame(origin, at, anchor.rot + place.rot, ground.Y)
	local staff = markerOf(host, "Staff")
	if staff then
		pivot = pivot.Rotation + staff.WorldPosition
	end
	model:PivotTo(pivot)
	NoSnowZone.MarkStoryCharacter(model) -- Léa : une boule fond avant de la toucher (§16.5.6)
	model.Parent = folder
	return model
end

-- Pose ou retire Léa selon l'embauche (rien si rien n'a changé ; un échec de pose n'est signalé qu'une fois, retenté
-- au prochain changement ou à la prochaine reconstruction du guichet).
local function updateLea(player: Player, state: Built)
	local path = staffPathOf(player, STAFF_POST)
	if path == state.leaPath then
		return
	end
	if state.lea then
		state.lea:Destroy()
		state.lea = nil
	end
	state.leaPath = path
	if path then
		state.lea = makeStaff(state.index, STAFF_POST, path, state.counter)
		if state.lea == nil then
			warn(`[Counter] Léa non posée (joueur {player.UserId}, {path})`)
		end
	end
end

local function destroy(player: Player)
	local state = built[player]
	built[player] = nil
	if state then
		state.counter:Destroy()
		state.sign:Destroy()
		if state.lea then
			state.lea:Destroy()
		end
	end
end

-- Boucle du début (Features.HandsOnStart) : le joueur ne se tient plus sur le tapis (il va au point du tampon) : le
-- tapis « Mat » est CACHÉ (gardé dans le modèle, rien n'est détruit) tant que l'interrupteur est allumé pour ce joueur,
-- et remontré dès qu'il s'éteint, sans reconstruire le guichet (Play du créateur du 17/12 : l'interrupteur est allumé
-- par MET_Debug APRÈS la construction). L'encaissement lit le POINT CounterMat, jamais la pièce.
local MAT_SHOWN = "ShownTransparency"
local function syncMat(player: Player)
	local state = built[player]
	local mat = if state then state.counter:FindFirstChild("Mat", true) else nil
	if mat == nil then
		return
	end
	local hide = FeatureGate.IsOn("HandsOnStart", player)
	local items: { Instance } = mat:GetDescendants()
	table.insert(items, mat)
	for _, item in items do
		if item:IsA("BasePart") or item:IsA("Decal") then -- Decal : les Texture aussi
			local kept = item:GetAttribute(MAT_SHOWN)
			if hide then
				if kept == nil then
					item:SetAttribute(MAT_SHOWN, item.Transparency)
				end
				item.Transparency = 1
			elseif typeof(kept) == "number" then
				item.Transparency = kept
				item:SetAttribute(MAT_SHOWN, nil)
			end
		end
	end
end

local function build(player: Player, index: number)
	destroy(player)
	local ids = UpgradeRules.FixtureIds
	local counter = makeModel(player, index, "Counter", NewStartLayout.Spots().Counter, ids.Counter)
	local sign = makeModel(player, index, "WelcomeSign", NewStartLayout.Spots().WelcomeSign, ids.WelcomeSign)
	if counter and sign then
		counter.Name = "Counter_Tickets"
		local state: Built = { index = index, counter = counter, sign = sign, lea = nil, leaPath = nil }
		built[player] = state
		syncMat(player)
		updateLea(player, state)
	else
		warn(`[Counter] Terrain introuvable sous le guichet (joueur {player.UserId}, vallée {index})`)
		if counter then
			counter:Destroy()
		end
		if sign then
			sign:Destroy()
		end
	end
end

-- Nouveau début (lot 1, MET_Debug « NewStart ») : guichet, tapis et panneau refaits à leur place du moment
-- (Utilities/NewStartLayout). false si le joueur n'occupe pas sa vallée.
function CounterService.Rebuild(player: Player): boolean
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		return false
	end
	build(player, index)
	return built[player] ~= nil
end

function CounterService.GetModel(player: Player): Model?
	local state = built[player]
	return if state then state.counter else nil
end

-- Figurant de Léa au guichet (nil : pas embauchée ou pas posée). Sa place reste décidée ici (makeStaff).
function CounterService.GetLea(player: Player): Model?
	local state = built[player]
	return if state then state.lea else nil
end

local function setIfChanged(model: Model, name: string, value: any)
	if model:GetAttribute(name) ~= value then
		model:SetAttribute(name, value)
	end
end

local function refresh()
	local now = os.time()
	for player, state in built do
		local view = VisitorService.GetCounterView(player)
		local model = state.counter
		local queue = if view then view.queue else 0
		local wait = if view then view.frontWait else nil
		setIfChanged(model, CATTR.QueueLength, queue)
		-- FrontAt ne bouge pas tant que le même client attend (écart d'une seconde toléré).
		local frontAt = if wait then now - wait else 0
		local previous = model:GetAttribute(CATTR.FrontAt)
		if typeof(previous) ~= "number" or math.abs(previous - frontAt) > 1 then
			model:SetAttribute(CATTR.FrontAt, frontAt)
		end
		setIfChanged(model, CATTR.FrontWant, if view then view.frontWant else "")
		setIfChanged(model, CATTR.FrontPrice, if view then view.frontPrice else 0)
		setIfChanged(model, CATTR.PatienceSeconds, if view then view.patience else 0)
		setIfChanged(model, CATTR.StaffCount, if view then view.staffCount else 0)
		setIfChanged(model, CATTR.Staffed, view ~= nil and view.staffCount > 0)
		updateLea(player, state)
		-- Filet : profil chargé après la pose du panneau (StatesChanged ne part qu'au changement d'un vestige).
		syncSignShown(player)
		if state.sign:GetAttribute(ARCH_ATTR) == true then
			syncArchHint(player, state.sign)
		end
	end
end

local lastServeAt: { [Player]: number } = {} -- os.clock() du dernier encaissement à la main accepté
local heldServe: { [Player]: boolean } = {} -- un appui trop tôt, servi à la fin de l'anneau

local autoInside: { [Player]: boolean } = {} -- DEC-179 : dans la zone au dernier pas (hystérésis)
local autoIdle: { [Player]: AutoServeRules.Idle } = {} -- DEC-179 : repère d'immobilité dans la zone
local autoEmptyUntil: { [Player]: number } = {} -- DEC-179 : file vide au dernier essai -> prochain essai à cette heure
local docked: { [Player]: boolean } = {} -- DEC-190 : placé au guichet (mode guichet)

-- Nouvelle boucle du début, lot 1 (2026-12-17, Features.HandsOnStart, éteint par défaut) : allumée pour un joueur,
-- l'encaissement automatique et le mode guichet sont INACTIFS pour lui (rien n'est supprimé) ; son appui CounterServe
-- est relayé tel quel à Services/HandsOnService, qui décide (place vue par le serveur, phase du client).
CounterService.HandsOnPress = Signal.new() :: Signal.Signal<Player>
local lastPressAt: { [Player]: number } = {} -- DEC-190 : dernier appui servi
local EMPTY_RETRY = 0.5 -- s : un client arrivé dans une file vide est servi au plus 0,5 s plus tard

-- Un client servi (zone et cadence déjà vérifiées) ; false : personne au comptoir (aucune réponse, aucun son).
local function serveOne(player: Player, nextSlot: (number?) -> number): boolean
	local paid = VisitorService.ServeTicket(player)
	if paid == nil then
		return false -- personne au comptoir : aucune réponse (REFONTE §6 bis)
	end
	lastServeAt[player] = nextSlot(lastServeAt[player])
	local xp = ProgressService.AwardFixed(player, "ClientManual")
	PadService.CountServedByHand(player)
	NewStartService.OnServedByHand(player) -- nouveau début (lot 1) : 2e client après le café -> cinématique
	PlayEvents.Emit(player, "TicketServedByHand") -- lot G1 : forfait encaissé à la main (QUETES_V2 QJ03)
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "CounterServe",
			ok = true,
			post = "Tickets",
			paid = paid,
			xp = xp,
		} :: ClientContract.ActionResult
	)
	refresh()
	return true
end

local function serveByHand(player: Player)
	local state = built[player]
	if state == nil or not ValleyService.IsOccupiedBy(player) then
		return
	end
	-- S2-1 / S2-2 (QA du lot 8a37d72) : position fiable exigée (pas d'attente : les appuis se répètent, la cadence
	-- n'est vérifiée qu'ici).
	local here = ValleyService.GetCharacterLocal(player)
	if
		here == nil
		or not MovementService.IsPositionTrusted(player)
		or (here - studs(NewStartLayout.Spots().CounterMat)).Magnitude > MAT_REACH
	then
		return
	end
	serveOne(player, function(lastAt: number?): number
		return WelcomeRules.HandServeSlot(lastAt, os.clock())
	end)
end

local function forgetAuto(player: Player)
	if autoInside[player] then
		VisitorService.SetPlayerServeRate(player, 0)
	end
	autoInside[player] = nil
	autoIdle[player] = nil
	autoEmptyUntil[player] = nil
	if docked[player] then
		docked[player] = nil
		if player.Parent ~= nil then
			player:SetAttribute(ClientContract.PlayerAttributes.AtCounter, false)
		end
	end
end

-- DEC-190 : E / Carré près du guichet : le serveur place le personnage sur le tapis, tourné vers les clients.
local function dock(player: Player)
	local state = built[player]
	if state == nil or docked[player] or not ValleyService.IsOccupiedBy(player) then
		return
	end
	local here = ValleyService.GetCharacterLocal(player)
	if here == nil or not MovementService.IsPositionTrusted(player) then
		return
	end
	local spots = NewStartLayout.Spots()
	local matLocal, counterLocal = studs(spots.CounterMat), studs(spots.Counter)
	if (here - matLocal).Magnitude > DOCK_REACH and (here - counterLocal).Magnitude > DOCK_REACH then
		return
	end
	local matWorld = ValleyService.ToWorld(state.index, matLocal)
	local counterWorld = ValleyService.ToWorld(state.index, counterLocal)
	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if matWorld == nil or counterWorld == nil or humanoid == nil or root == nil or not root:IsA("BasePart") then
		return
	end
	local flat = Vector3.new(counterWorld.X - matWorld.X, 0, counterWorld.Z - matWorld.Z)
	local look = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local at = matWorld + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.1, 0)
	MovementService.NoteTeleport(player)
	root.AssemblyLinearVelocity = Vector3.zero
	local model = character :: Model
	model:PivotTo(CFrame.lookAt(at, at + look))
	docked[player] = true
	autoIdle[player] = nil
	player:SetAttribute(ClientContract.PlayerAttributes.AtCounter, true)
end

-- DEC-190 : appui au guichet : le client suivant tout de suite (au plus un toutes les PRESS_MIN s).
local function pressServe(player: Player)
	local now = os.clock()
	local last = lastPressAt[player]
	if last ~= nil and now - last < PRESS_MIN then
		return
	end
	lastPressAt[player] = now
	autoIdle[player] = nil -- un appui compte comme un mouvement (pas de ralentissement)
	if serveOne(player, function(): number
		return now
	end) then
		autoEmptyUntil[player] = nil
	end
end

-- DEC-179 : un pas de l'encaissement automatique (zone, immobilité et cadence décidées ici, position du SERVEUR).
local function autoStep(player: Player, state: Built, now: number)
	if FeatureGate.IsOn("HandsOnStart", player) then
		forgetAuto(player)
		setIfChanged(state.counter, "AutoServeSlow", false)
		return
	end
	local feet = if ValleyService.IsOccupiedBy(player) then ValleyService.GetCharacterLocal(player) else nil
	if feet ~= nil and docked[player] and not MovementService.IsPositionTrusted(player) then
		return -- DEC-190 : juste après la mise en place (déplacement du serveur), la position redevient sûre : on attend
	end
	if feet == nil or not MovementService.IsPositionTrusted(player) then
		forgetAuto(player)
		return
	end
	local spots = NewStartLayout.Spots()
	-- DEC-190 : plus de zone : seulement placé au guichet (E / Carré), tant qu'il reste sur le tapis.
	if not docked[player] or (feet - studs(spots.CounterMat)).Magnitude > DOCK_LEAVE then
		forgetAuto(player)
		setIfChanged(state.counter, "AutoServeSlow", false)
		return
	end
	autoInside[player] = true
	local idle = AutoServeRules.Track(autoIdle[player], feet, now)
	autoIdle[player] = idle
	local interval = AutoServeRules.Interval(idle, now)
	VisitorService.SetPlayerServeRate(player, 60 / interval) -- DEC-181 : plafond des arrivées = Léa + le joueur
	setIfChanged(state.counter, "AutoServeSlow", interval > AutoServeRules.Seconds)
	if AutoServeRules.Due(lastServeAt[player], now, interval) and now >= (autoEmptyUntil[player] or 0) then
		local served = serveOne(player, function(lastAt: number?): number
			return AutoServeRules.Slot(lastAt, now, interval)
		end)
		autoEmptyUntil[player] = if served then nil else now + EMPTY_RETRY
	end
end

local function autoServeAll()
	local now = os.clock()
	for player, state in built do
		if player.Parent ~= nil and state.counter.Parent ~= nil then
			autoStep(player, state, now)
		end
	end
end

local function onCounterServe(player: Player, postArg: unknown)
	local post = postArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	if post ~= "Tickets" then
		return
	end
	if FeatureGate.IsOn("HandsOnStart", player) then
		CounterService.HandsOnPress:Fire(player)
		return
	end
	if AutoServeRules.Enabled then
		-- DEC-190 : hors du guichet, l'appui y place le joueur ; placé, il sert le client suivant plus vite.
		if docked[player] then
			pressServe(player)
		else
			dock(player)
		end
		return
	end
	-- QA M1 : un appui déjà gardé -> celui-ci est ignoré ; l'appui gardé revérifie la cadence au moment de servir.
	local decision, wait = WelcomeRules.HandServeDecision(lastServeAt[player], os.clock(), heldServe[player] == true)
	if decision == "Serve" then
		serveByHand(player)
	elseif decision == "Hold" then
		heldServe[player] = true
		task.delay(wait, function()
			heldServe[player] = nil
			if player.Parent ~= nil and (WelcomeRules.HandServe(lastServeAt[player], os.clock())) then
				serveByHand(player)
			end
		end)
	end
end

function CounterService.Init() end

function CounterService.Start()
	Net.OnServerEvent(Network.Names.CounterServe, RefonteRequests.Validators.CounterServe, onCounterServe)
	ValleyService.ValleyOccupied:Connect(build)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		destroy(player)
	end)
	Players.PlayerRemoving:Connect(destroy)
	FeatureGate.Changed:Connect(function(feature: string, player: Player)
		if feature == "HandsOnStart" then
			syncMat(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastServeAt[player] = nil
		heldServe[player] = nil
		forgetAuto(player)
		docked[player] = nil
		lastPressAt[player] = nil
	end)
	UpgradeService.StepsChanged:Connect(function(player: Player, key: string)
		local state = built[player]
		local model = if state == nil
			then nil
			elseif key == "Counter" then state.counter
			elseif key == "WelcomeSign" then state.sign
			else nil
		if model then
			model:SetAttribute(BATTR.Steps, UpgradeRules.StepsAttribute(UpgradeService.GetLines(player, key)))
			if model:GetAttribute(ARCH_ATTR) == true then
				syncFamilySign(player, model) -- lot 2 : panneau « Forfait famille » montré -> collision
			end
		end
		-- DEC-068 : niveau du guichet acheté -> modèle refait à son nouveau niveau.
		if
			state
			and key == "Counter"
			and state.counter:GetAttribute(BATTR.Level) ~= UpgradeService.GetFixtureLevel(player, "Counter")
		then
			local fresh = makeModel(
				player,
				state.index,
				"Counter",
				NewStartLayout.Spots().Counter,
				UpgradeRules.FixtureIds.Counter
			)
			if fresh then
				fresh.Name = "Counter_Tickets"
				state.counter:Destroy()
				state.counter = fresh
				-- Léa reposée sur le nouveau guichet (plancher du niveau 1 de l'Art, sol des niveaux 2 à 4).
				if state.lea then
					state.lea:Destroy()
					state.lea = nil
				end
				state.leaPath = nil
				updateLea(player, state)
			end
		end
		-- DEC-056 : apparence du panneau achetée -> modèle refait à sa nouvelle version.
		-- Lot 2 : l'arche ne change pas de modèle avec la version (ses couches suivent l'attribut Steps).
		if
			state
			and key == SIGN_KEY
			and state.sign:GetAttribute(ARCH_ATTR) ~= true
			and state.sign:GetAttribute(BATTR.LookVersion) ~= signVersion(player)
		then
			local spot = NewStartLayout.Spots().WelcomeSign
			local fresh = makeModel(player, state.index, SIGN_KEY, spot, UpgradeRules.FixtureIds.WelcomeSign)
			if fresh then
				state.sign:Destroy()
				state.sign = fresh
			end
		end
	end)
	CrewService.CrewChanged:Connect(function(player: Player)
		local state = built[player]
		if state then
			updateLea(player, state)
		end
	end)
	-- Décision du créateur (2026-12-10) : portique retiré -> panneau « Bienvenue dans la station de <nom> ».
	HeritageService.StatesChanged:Connect(syncSignShown)
	for _, player in Players:GetPlayers() do
		local index = ValleyService.GetValleyIndex(player)
		if index and ValleyService.IsOccupiedBy(player) then
			build(player, index)
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(refresh)
			if not ok then
				warn(`[Counter] {err}`)
			end
		end
	end)
	if AutoServeRules.Enabled then
		task.spawn(function()
			local warned = 0
			while true do
				task.wait(AutoServeRules.Tick)
				local ok, err = pcall(autoServeAll)
				if not ok and warned < 5 then
					warned += 1
					warn(`[Counter] encaissement automatique : {err}`)
				end
			end
		end)
	end
end

return CounterService
