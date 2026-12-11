--!strict
-- SkillTreeView : onglet « Arbre » de Ma station (maquette e) : les 8 sapins du « Savoir-faire d'Émile », fiche de la compétence, achat en ❄, réattribution gratuite, maîtrise. Propriétaire : ui-ux.
-- Spécification : docs/design/ARBRE_COMPETENCES_XP.md §2.1 et §2.5 (proposition retenue par l'ui-ux) ; REFONTE_UI §10 ;
-- DEC-045, DEC-046 (arbre ouvert au niveau 3, pendant le Réveil aussi).
-- Affichage (manette PS5 d'abord, lisible à 2-3 m) :
-- - 8 pastilles de branche en haut (« 9/16 », pastille rouge si un achat est possible, branche affichée en Lanterne) ;
-- - 3 sapins visibles à la fois, celui du milieu à 100 %, les voisins à 80 % ; L2 / R2 font glisser la rangée ; la
--   croix au bord d'un sapin passe au voisin (la sélection qui entre dans un sapin voisin le recentre) ;
-- - dans un sapin : chaîne de 14 en zigzag du bas vers le haut, signature A sur le côté à mi-hauteur, signature B =
--   étoile du sommet (devient « Maîtrise » quand la branche est complète) ; étages pas encore ouverts repliés en un
--   seul cadenas « Niv. 10 » / « Niv. 30 » ;
-- - Triangle = « Prochain achat » (nœud achetable le moins cher) ; Croix sur un nœud = débloquer (manette) ; souris et
--   tactile : toucher un nœud ouvre sa fiche, le bouton « Débloquer » achète ;
-- - noms seulement dans la fiche de droite (Strings.Refonte.Tree.Skills).
-- Règles : affichage indicatif avec SkillTreeRules.CanUnlock (attributs Level, SkillPoints, Skills, Mastery) ; le
-- serveur décide (Remotes SkillUnlock(id), SkillRespec(), MasteryBuy(branch)). Aucune compétence ne coûte d'argent.
-- DEC-136 point 3 (SEC-06, lead-luau-developer, strict nécessaire, à relire par ui-ux) : « Rendre mes ❄ » montre le
-- temps restant avant la prochaine redistribution (attribut RespecReadyAt ; Strings.SkillRespec, FR et EN).
-- Arbre v2, lot 1 (ui-ux, 2026-12-09 ; ARBRE v2 §2.3, §2.3 bis, §7.1 ; docs/ui/ARBRE_V2_UI.md) : fiche « avant → après »
-- en unités du jeu, le % en petit (UI/SkillSheetRules.Lines, valeurs vivantes : ArrivalsPerMinute, Crew, LiftWaitTBar) ;
-- « Tu verras : … » ; « Prochain palier : encore N achats » ; « Au bout de la branche : <game changer> · niv. N » dès
-- l'ouverture ; palier ◆ / signature ★ sur la ligne de branche ; game changer : « Avant / Après » (§2.3 bis). Achat
-- accepté : UI/TreeMoments (bannière, son de branche, vue de 2 s, repère clignotant) ; maillon 14 acheté au bon niveau :
-- « Game changer disponible ! ».

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))
local Refonte = require(Shared:WaitForChild("Types"):WaitForChild("Refonte"))
local SkillTreeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillTreeRules"))

local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SpotlightBridge = require(script.Parent:WaitForChild("SpotlightBridge"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local SkillSheetRules = require(script.Parent:WaitForChild("SkillSheetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local TreeMoments = require(script.Parent:WaitForChild("TreeMoments"))

local C = CarnetTheme.FromNight -- carnet d'Émile (DEC-076) : mêmes clés que Theme.Colors, valeurs du carnet
local T = Strings.Refonte.Tree
local ATTR = ClientContract.PlayerAttributes
local make = Components.make
local TREE = EconomyProgression.Tree
local BRANCHES = Refonte.BranchOrder

local TREE_W, TREE_H = 220, 410
local NODE = 46
local RESPEC_CONFIRM_SECONDS = 4

export type Deps = {
	send: (name: string, ...any) -> boolean,
	hud: any?,
	input: any?,
}

type NodeView = {
	id: string,
	node: any,
	button: TextButton,
	icon: Frame,
	dot: Frame,
	stroke: UIStroke,
	center: Vector2,
}

type TreeView = {
	branch: string,
	frame: Frame,
	scale: UIScale,
	nodes: { [string]: NodeView },
	order: { string },
	segments: { { frame: Frame, to: string } },
	folds: { [string]: TextLabel },
	cover: TextLabel,
}

type Pill = { frame: Frame, count: TextLabel, dot: Frame, stroke: UIStroke }

local player = Players.LocalPlayer

local SkillTreeView = {}

local deps: Deps
local container: Frame
local trees: { [string]: TreeView } = {}
local pills: { [string]: Pill } = {}
local center = 1
local focused: string? = nil
local pointsLabel: TextLabel
local closedLabel: TextLabel
local sheet: {
	icon: Frame,
	name: TextLabel,
	branch: TextLabel,
	see: TextLabel,
	effect: TextLabel,
	milestone: TextLabel,
	summit: TextLabel,
	cost: TextLabel,
	condition: TextLabel,
	unlock: TextButton,
	respec: TextButton,
}
local respecArmedUntil = 0
local respecTicking = false
local pendingUnlock = false
local RS = Strings.SkillRespec -- DEC-136 point 3 : 1 redistribution / 20 h (textes du lead, à relire par ui-ux)

-- DEC-136 point 3 (SEC-06) : secondes avant la prochaine redistribution, d'après l'attribut RespecReadyAt posé par le
-- serveur (heure serveur). Affichage seulement : le serveur revérifie à chaque demande.
local function respecWait(): number
	return math.max(0, math.ceil(RefonteView.Number(ATTR.RespecReadyAt) - RefonteView.ServerNow()))
end

-- Texte du bouton « Rendre mes ❄ » : confirmation armée, temps restant, ou libellé normal. Pendant l'attente, se
-- redessine seul (toutes les 20 s, chaque seconde sous 2 min) ; s'arrête quand la redistribution redevient permise.
local function renderRespec()
	if sheet == nil then
		return
	end
	if os.clock() <= respecArmedUntil then
		return
	end
	local wait = respecWait()
	sheet.respec.Text = if wait > 0 then Strings.Fill(RS.Wait, { time = Strings.RespecTime(wait) }) else T.Respec
	if wait > 0 and not respecTicking then
		respecTicking = true
		task.delay(if wait > 120 then 20 else 1, function()
			respecTicking = false
			renderRespec()
		end)
	end
end

-- ===== Lecture de l'état =====

type State = { level: number, points: number, owned: { [string]: number }, mastery: { [string]: number } }

local function state(): State
	local owned: { [string]: number } = {}
	for id in RefonteView.Skills() do
		owned[id] = 1
	end
	local mastery = RefonteView.ParseCounts(player:GetAttribute(ATTR.Mastery))
	return {
		level = RefonteView.Number(ATTR.Level),
		points = RefonteView.Number(ATTR.SkillPoints),
		owned = owned,
		mastery = mastery,
	}
end

local function canUnlock(id: string, current: State): (boolean, string?)
	return SkillTreeRules.CanUnlock(id, { level = current.level, points = current.points, owned = current.owned })
end

local function complete(branch: string, current: State): boolean
	return SkillTreeRules.IsBranchComplete(branch, current.owned)
end

-- ===== Construction d'un sapin =====

-- Position (centre, pixels du sapin) d'un nœud : zigzag de 7 rangées du bas vers le haut, SA à droite à mi-hauteur,
-- SB au sommet.
local function nodeCenter(node: any): Vector2
	if node.stage == "SB" then
		return Vector2.new(TREE_W / 2, 34)
	elseif node.stage == "SA" then
		return Vector2.new(TREE_W - 26, TREE_H - 40 - 3 * 50)
	end
	local position = node.index - 1
	local row = position // 2
	local col = position % 2
	if row % 2 == 1 then
		col = 1 - col
	end
	local x = if col == 0 then TREE_W * 0.3 else TREE_W * 0.62
	return Vector2.new(x, TREE_H - 40 - row * 50)
end

local function segment(parent: Instance, a: Vector2, b: Vector2): Frame
	local delta = b - a
	local mid = (a + b) / 2
	local frame = make("Frame", {
		Name = "Link",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mid.X, mid.Y),
		Size = UDim2.fromOffset(delta.Magnitude, 5),
		Rotation = math.deg(math.atan2(delta.Y, delta.X)),
		BackgroundColor3 = C.Locked,
		BorderSizePixel = 0,
		ZIndex = 22,
	}, parent) :: Frame
	return frame
end

local function selectNode(id: string)
	focused = id
	SkillTreeView.RefreshSheet()
end

local function tryUnlock(id: string)
	local current = state()
	local node = SkillTreeRules.GetNode(id)
	if node == nil then
		return
	end
	-- Étoile du sommet d'une branche complète : maîtrise (cosmétique, 1 ❄).
	if node.stage == "SB" and current.owned[id] ~= nil and complete(node.branch, current) then
		if current.points < TREE.Cost.Mastery then
			Feedback.Play("Refuse")
			Components.call(deps.hud, "Refuse", T.NeedPoints)
		elseif not deps.send("MasteryBuy", node.branch) then
			Feedback.Play("Refuse")
			Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
		end
		return
	end
	local ok = canUnlock(id, current)
	if not ok then
		Feedback.Play("Refuse", { gui = sheet.unlock })
		return
	end
	if pendingUnlock then
		return
	end
	pendingUnlock = true
	task.delay(2, function()
		pendingUnlock = false
	end)
	if not deps.send("SkillUnlock", id) then
		pendingUnlock = false
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
	end
end

local function buildTree(branch: string, index: number): TreeView
	local frame = make("Frame", {
		Name = branch,
		AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.fromOffset(TREE_W, TREE_H),
		BackgroundColor3 = Color3.fromHex("1E4A3A"),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 21,
		LayoutOrder = index,
	}, container) :: Frame
	Components.corner(frame, 0.08)
	local scale = make("UIScale", { Scale = 1 }, frame) :: UIScale
	-- Tronc « Station d'Émile ».
	make("Frame", {
		Name = "Trunk",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.fromOffset(18, TREE_H - 30),
		BackgroundColor3 = C.Wood,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = 21,
	}, frame)
	local view: TreeView = {
		branch = branch,
		frame = frame,
		scale = scale,
		nodes = {},
		order = {},
		segments = {},
		folds = {},
		cover = Components.label(frame, {
			Name = "Cover",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.25,
			FontFace = Theme.Fonts.Bold,
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
			ZIndex = 30,
		}, 30),
	}
	Components.corner(view.cover, 0.08)
	local list: { any } = {}
	for _, node in TREE.Nodes do
		if node.branch == branch then
			table.insert(list, node)
		end
	end
	table.sort(list, function(a, b)
		return a.index < b.index
	end)
	local centers: { [string]: Vector2 } = {}
	for _, node in list do
		centers[node.id] = nodeCenter(node)
	end
	-- Traits : maillon précédent -> maillon (SA accroché à 6, SB à 14).
	for _, node in list do
		local previous = SkillTreeRules.Previous(node)
		if previous and centers[previous] then
			table.insert(view.segments, { frame = segment(frame, centers[previous], centers[node.id]), to = node.id })
		end
	end
	for _, node in list do
		local size = if node.stage == "SA" or node.stage == "SB" then NODE + 10 else NODE
		local c = centers[node.id]
		local button = make("TextButton", {
			Name = node.id,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(c.X, c.Y),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = C.Night,
			BorderSizePixel = 0,
			AutoButtonColor = true,
			Text = "",
			ZIndex = 24,
		}, frame) :: TextButton
		Components.corner(button, 0.5)
		local stroke = Components.stroke(button, C.Locked, 3, "State")
		RefonteKit.MakeSelectable(button)
		local icon = Icons.Make(button, if node.stage == "SB" then "Star" else branch, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.62, 0.62),
			ZIndex = 25,
		})
		local dot = make("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.9, 0.1),
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = C.SignRed,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 26,
		}, button) :: Frame
		Components.corner(dot, 0.5)
		local id = node.id
		button.SelectionGained:Connect(function()
			local position = table.find(BRANCHES, branch) or center
			if position ~= center then
				SkillTreeView.Center(position, false)
			end
			selectNode(id)
		end)
		button.Activated:Connect(function()
			if RefonteKit.Device(deps.input) == "Gamepad" then
				selectNode(id)
				tryUnlock(id)
			else
				selectNode(id)
			end
		end)
		view.nodes[id] = { id = id, node = node, button = button, icon = icon, dot = dot, stroke = stroke, center = c }
		table.insert(view.order, id)
	end
	-- Étages repliés : un seul cadenas par étage pas encore ouvert.
	for _, stage in { "II", "III" } do
		local first = if stage == "II" then 7 else 12
		local c = nodeCenter({ stage = stage, index = first })
		view.folds[stage] = Components.label(frame, {
			Name = "Fold" .. stage,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(TREE_W / 2, c.Y - 25),
			Size = UDim2.fromOffset(150, 40),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.1,
			FontFace = Theme.Fonts.Bold,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = "🔒 " .. Strings.Fill(T.Closed, { level = TREE.StageLevel[stage] }),
			Visible = false,
			ZIndex = 27,
		}, 22)
		Components.corner(view.folds[stage], 0.3)
	end
	return view
end

-- ===== Rendu =====

local function renderTree(view: TreeView, current: State): (number, boolean)
	local branch = view.branch
	local open = SkillTreeRules.IsBranchOpen(branch, current.level)
	local owned = 0
	local buyable = false
	for _, id in view.order do
		if current.owned[id] ~= nil then
			owned += 1
		end
	end
	if not open then
		view.cover.Visible = true
		view.cover.Text = if branch == "VIL" and not TREE.VillageAvailable
			then T.Soon
			else "🔒 " .. Strings.Fill(
				T.Closed,
				{ level = math.max(TREE.BranchOpenLevel[branch] or 0, TREE.OpenLevel) }
			)
	else
		view.cover.Visible = false
	end
	local folded: { [string]: boolean } = {
		II = current.level < (TREE.StageLevel.II or 0),
		III = current.level < (TREE.StageLevel.III or 0),
	}
	for stage, label in view.folds do
		label.Visible = open and folded[stage] == true
	end
	local isComplete = complete(branch, current)
	for id, nodeView in view.nodes do
		local node = nodeView.node
		local hidden = (node.stage == "II" and folded.II) or (node.stage == "III" and folded.III)
		nodeView.button.Visible = not hidden
		nodeView.button.Selectable = open and not hidden
		local has = current.owned[id] ~= nil
		local can = open and canUnlock(id, current)
		local masteryReady = node.stage == "SB" and has and isComplete and current.points >= TREE.Cost.Mastery
		if can or masteryReady then
			buyable = true
		end
		nodeView.button.BackgroundColor3 = if has then CarnetTheme.Colors.Gold else C.Night -- or vif sous l'icône (carnet)
		nodeView.stroke.Color = if has then CarnetTheme.Colors.GoldDeep elseif can then C.Lantern else C.Locked
		nodeView.dot.Visible = can or masteryReady
		local iconKey = if has or can then (if node.stage == "SB" then "Star" else branch) else "Lock"
		Icons.Set(nodeView.icon, iconKey)
	end
	for _, link in view.segments do
		local ownedTo = current.owned[link.to] ~= nil
		local toNode = view.nodes[link.to]
		local hidden = toNode ~= nil and not toNode.button.Visible
		link.frame.Visible = not hidden
		link.frame.BackgroundColor3 = if ownedTo then CarnetTheme.Colors.GoldDeep else C.Locked
	end
	local pill = pills[branch]
	if pill then
		pill.count.Text = Strings.Fill(T.Progress, { done = owned, total = #view.order })
		pill.dot.Visible = buyable
	end
	return owned, buyable
end

-- Position des sapins autour du sapin central (glissement par Tween).
local function layoutTrees(animate: boolean)
	for position, branch in BRANCHES do
		local view = trees[branch]
		local offset = position - center
		view.frame.Visible = math.abs(offset) <= 1
		local goal = UDim2.new(0.5, offset * (TREE_W + 16), 0, 0)
		if animate then
			Components.tween(view.frame, 0.2, { Position = goal })
		else
			view.frame.Position = goal
		end
		view.scale.Scale = if offset == 0 then 1 else 0.8
		local pill = pills[branch]
		if pill then
			pill.stroke.Color = if offset == 0 then C.Lantern else C.Wood
			pill.stroke.Thickness = if offset == 0 then 3 else 2
		end
	end
end

-- ===== Construction de l'onglet =====

function SkillTreeView.Build(parent: Frame, dependencies: Deps)
	deps = dependencies
	-- Pastilles de branche (haut).
	for index, branch in BRANCHES do
		local pill = make("TextButton", {
			Name = branch,
			Position = UDim2.fromOffset((index - 1) * 86, 0),
			Size = UDim2.fromOffset(80, 44),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			Text = "",
			Selectable = false,
			ZIndex = 22,
		}, parent) :: TextButton
		Components.corner(pill, 0.25)
		local stroke = Components.stroke(pill, C.Wood, 2, "Frame")
		Icons.Make(pill, branch, { Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(32, 32), ZIndex = 23 })
		local count = Components.label(pill, {
			Name = "Count",
			Position = UDim2.fromOffset(36, 6),
			Size = UDim2.fromOffset(42, 32),
			FontFace = Theme.Fonts.Bold,
			ZIndex = 23,
		}, 18)
		local dot = make("Frame", {
			Name = "Dot",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.95, 0.05),
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = C.SignRed,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 24,
		}, pill) :: Frame
		Components.corner(dot, 0.5)
		pill.Activated:Connect(function()
			SkillTreeView.Center(index, true)
		end)
		pills[branch] = { frame = pill :: any, count = count, dot = dot, stroke = stroke }
	end
	pointsLabel = Components.label(parent, {
		Name = "Points",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(120, 44),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.1,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Glacier,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 22,
	}, 28)
	Components.corner(pointsLabel, 0.25)

	-- Rangée de sapins (zone découpée).
	container = make("Frame", {
		Name = "Trees",
		Position = UDim2.fromOffset(0, 56),
		Size = UDim2.fromOffset(700, TREE_H),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 21,
	}, parent) :: Frame
	for index, branch in BRANCHES do
		trees[branch] = buildTree(branch, index)
	end
	closedLabel = Components.label(container, {
		Name = "Closed",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(560, 60),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.05,
		FontFace = Theme.Fonts.Bold,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 40,
	}, 28)
	Components.corner(closedLabel, 0.3)

	-- Fiche de droite.
	local card = make("Frame", {
		Name = "Sheet",
		Position = UDim2.fromOffset(716, 56),
		Size = UDim2.new(1, -716, 0, TREE_H),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 21,
	}, parent) :: Frame
	Components.corner(card, 0.06)
	-- v2 (fiche « avant → après ») : nom, branche et rang, « Tu verras », lignes d'effet, prochain palier, sommet, coût,
	-- condition, Débloquer, Rendre mes ❄ (hauteur 410 px de référence).
	local icon =
		Icons.Make(card, "Star", { Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(56, 56), ZIndex = 22 })
	local name = Components.label(card, {
		Name = "Name",
		Position = UDim2.fromOffset(84, 8),
		Size = UDim2.new(1, -96, 0, 34),
		FontFace = Theme.Fonts.Bold,
		ZIndex = 22,
	}, 26)
	local branchLabel = Components.label(card, {
		Name = "Branch",
		Position = UDim2.fromOffset(84, 42),
		Size = UDim2.new(1, -96, 0, 24),
		TextColor3 = C.Frost,
		ZIndex = 22,
	}, 18)
	local see = Components.label(card, {
		Name = "See",
		Position = UDim2.fromOffset(16, 72),
		Size = UDim2.new(1, -32, 0, 38),
		TextColor3 = C.Frost,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 22,
	}, 18)
	-- Lignes « avant → après » : texte riche (le pourcentage en petit), taille fixe 20, retour à la ligne.
	local effect = Components.label(card, {
		Name = "Effect",
		Position = UDim2.fromOffset(16, 112),
		Size = UDim2.new(1, -32, 0, 92),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Pine,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextScaled = false,
		TextSize = 20,
		RichText = true,
		ZIndex = 22,
	}, 20)
	local milestone = Components.label(card, {
		Name = "Milestone",
		Position = UDim2.fromOffset(16, 206),
		Size = UDim2.new(1, -32, 0, 22),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		ZIndex = 22,
	}, 18)
	local summit = Components.label(card, {
		Name = "Summit",
		Position = UDim2.fromOffset(16, 228),
		Size = UDim2.new(1, -32, 0, 22),
		TextColor3 = C.Glacier,
		ZIndex = 22,
	}, 18)
	local cost = Components.label(card, {
		Name = "Cost",
		Position = UDim2.fromOffset(16, 252),
		Size = UDim2.new(1, -32, 0, 26),
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Glacier,
		ZIndex = 22,
	}, 24)
	local condition = Components.label(card, {
		Name = "Condition",
		Position = UDim2.fromOffset(16, 278),
		Size = UDim2.new(1, -32, 0, 22),
		TextColor3 = C.Frost,
		TextYAlignment = Enum.TextYAlignment.Top,
		ZIndex = 22,
	}, 18)
	local unlock = RefonteKit.Button(card, T.Unlock, C.Pine, {
		Name = "Unlock",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 302),
		Size = UDim2.new(1, -32, 0, 48),
		TextColor3 = C.NightDeep,
		ZIndex = 23,
	})
	unlock.Activated:Connect(function()
		if focused then
			tryUnlock(focused)
		end
	end)
	local respec = RefonteKit.Button(card, T.Respec, C.NightDeep, {
		Name = "Respec",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -32, 0, 44),
		ZIndex = 23,
	})
	respec.Activated:Connect(function()
		local now = os.clock()
		-- DEC-136 point 3 : pendant l'attente, refus tout de suite avec le temps restant (le serveur décide aussi).
		local wait = respecWait()
		if wait > 0 then
			respecArmedUntil = 0
			Feedback.Play("Refuse", { gui = respec })
			Components.call(deps.hud, "Refuse", Strings.RespecRefusal("Cooldown", wait))
			renderRespec()
			return
		end
		if now > respecArmedUntil then
			respecArmedUntil = now + RESPEC_CONFIRM_SECONDS
			respec.Text = Strings.Fill(RS.Confirm, { h = math.floor(TREE.RespecCooldownSeconds / 3600 + 0.5) })
			task.delay(RESPEC_CONFIRM_SECONDS, function()
				if os.clock() >= respecArmedUntil then
					renderRespec()
				end
			end)
			return
		end
		respecArmedUntil = 0
		renderRespec()
		if not deps.send("SkillRespec") then
			Feedback.Play("Refuse")
			Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
		end
	end)
	sheet = {
		icon = icon,
		name = name,
		branch = branchLabel,
		see = see,
		effect = effect,
		milestone = milestone,
		summit = summit,
		cost = cost,
		condition = condition,
		unlock = unlock,
		respec = respec,
	}
	layoutTrees(false)
	player:GetAttributeChangedSignal(ATTR.RespecReadyAt):Connect(renderRespec)
	renderRespec()
	-- Aide du projecteur « Choisis ta 1re compétence » (DEC-108, scénario §2, 2e temps) : aucune compétence encore, au
	-- moins un point ; le nœud achetable du sapin du milieu, sinon d'un voisin visible. L'onglet Arbre doit être affiché
	-- (SpotlightBridge vérifie la visibilité réelle). 1er temps : HintSkillOpen ci-dessous.
	SpotlightBridge.Track("HintSkill", function(): GuiObject?
		local current = state()
		if next(current.owned) ~= nil or current.points < 1 or current.level < TREE.OpenLevel then
			return nil
		end
		for _, offset in { 0, -1, 1 } do
			local branch = BRANCHES[center + offset]
			local view = if branch then trees[branch] else nil
			if view then
				for _, id in view.order do
					local nodeView = view.nodes[id]
					if nodeView.button.Visible and canUnlock(id, current) then
						return nodeView.button
					end
				end
			end
		end
		return nil
	end)
	-- 1er temps (« Ouvre Ma station ») : même condition, aucune fenêtre ouverte (Ma station ouverte : le 2e temps prend
	-- le relais) ; cible : l'icône « Ma station » du HUD (RefonteHud lu à l'appel : aucun cycle au chargement).
	SpotlightBridge.Track("HintSkillOpen", function(): GuiObject?
		local current = state()
		if next(current.owned) ~= nil or current.points < 1 or current.level < TREE.OpenLevel then
			return nil
		end
		if RefonteKit.OpenCount() > 0 then
			return nil
		end
		local module = script.Parent:FindFirstChild("RefonteHud")
		if module == nil or not module:IsA("ModuleScript") then
			return nil
		end
		local ok, hud = pcall(require, module)
		local tile = if ok and typeof(hud) == "table" then Components.call(hud, "TileGui", "Station") else nil
		return if typeof(tile) == "Instance" and tile:IsA("GuiObject") then tile else nil
	end)
end

-- Test PS5 du 2026-12-11 (guide de l'Arbre « pas déclenché ») : 1re compétence à prendre (aucune compétence, au
-- moins un point, arbre ouvert). UI/Refonte.ToggleStation ouvre alors Ma station sur l'onglet Arbre, où le 2e temps
-- de l'aide (HintSkill) trouve son nœud. Modification minimale du Lead, À RELIRE par ui-ux.
function SkillTreeView.WantsFirstSkill(): boolean
	local current = state()
	return next(current.owned) == nil and current.points >= 1 and current.level >= TREE.OpenLevel
end

-- Texte de la condition d'achat d'un nœud.
local function conditionText(id: string, node: any, current: State): string
	local ok, refusal = canUnlock(id, current)
	if ok then
		return ""
	end
	if refusal == "Owned" then
		return T.Owned
	elseif refusal == "TreeClosed" then
		return Strings.Fill(T.TreeClosed, { level = TREE.OpenLevel })
	elseif refusal == "BranchClosed" then
		return if node.branch == "VIL"
			then T.Soon
			else Strings.Fill(T.NeedLevel, { level = TREE.BranchOpenLevel[node.branch] or 0 })
	elseif refusal == "Previous" then
		local previous = SkillTreeRules.Previous(node)
		local previousName = if previous then (Strings.SkillText(previous)) else ""
		return Strings.Fill(T.NeedPrevious, { name = previousName })
	elseif refusal == "Level" then
		return Strings.Fill(T.NeedLevel, { level = SkillTreeRules.MinLevel(node) })
	elseif refusal == "Points" then
		return T.NeedPoints
	end
	return ""
end

-- Texte riche sûr (les lignes viennent de Strings, aucun texte du joueur ; échappement par prudence).
local function escape(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end

-- Valeurs vivantes de la fiche (attributs du joueur) : arrivées, guichet, attente au téléski.
local function liveValues(): SkillSheetRules.Live
	local crew = RefonteView.Crew().Tickets
	return {
		arrivalsPerMinute = RefonteView.Number(ATTR.ArrivalsPerMinute),
		ticketsHired = crew ~= nil and crew.hired,
		ticketsSpeed = if crew then crew.Speed else 0,
		ticketsKindness = if crew then crew.Kindness else 0,
		ticketsExtra = if crew then crew.Extra else 0,
		liftWait = RefonteView.Number(ATTR.LiftWaitTBar),
	}
end

-- Lignes de l'effet : « avant → après » (le % en petit), sinon le texte court ; game changer : « Avant / Après ».
local function effectText(id: string, node: any, current: State): string
	local lines = SkillSheetRules.Lines(id, current.owned, liveValues())
	if #lines > 0 then
		local parts: { string } = {}
		for _, line in lines do
			local text = escape(line.text)
			if line.delta then
				text ..= ` <font size="16" color="#C9D6EA">{escape(Strings.Fill(T.Sheet.Delta, { delta = line.delta }))}</font>`
			end
			table.insert(parts, text)
		end
		return table.concat(parts, "\n")
	end
	local _, effect = Strings.SkillText(id)
	local changer = if node.stage == "SB" then (T.GameChangers :: any)[node.branch] else nil
	if changer then
		local before = escape(Strings.Fill(T.Sheet.Before, { text = changer.before }))
		local after = escape(Strings.Fill(T.Sheet.After, { text = changer.after }))
		return `<font size="17">{before}\n{after}</font>`
	end
	return escape(effect)
end

-- Rang dans la branche : « 3 · ◆ Palier », « ★ Signature · niv. 10 », « ★ Game changer · niv. 40 ».
local function rankText(node: any): string
	local S = T.Sheet
	if node.stage == "SB" then
		return `{S.GameChanger} · {Strings.Fill(T.Closed, { level = SkillTreeRules.MinLevel(node) })}`
	elseif node.stage == "SA" then
		return `{S.Signature} · {Strings.Fill(T.Closed, { level = SkillTreeRules.MinLevel(node) })}`
	elseif node.milestone then
		return `{node.index} · {S.Milestone}`
	end
	return tostring(node.index)
end

-- « Prochain palier : encore N achats » (ou « C'est un palier ») ; vide si la branche est finie.
local function milestoneText(id: string, node: any, current: State): string
	if current.owned[id] == nil and SkillTreeRules.IsHighlight(node) then
		return T.Sheet.ThisMilestone
	end
	local count = SkillSheetRules.NextMilestone(node.branch, current.owned)
	if count == nil then
		return ""
	end
	return Strings.Fill(if count > 1 then T.Sheet.NextMilestonePlural else T.Sheet.NextMilestone, { n = count })
end

-- « Au bout de la branche : Le car d'Émile · niv. 40 » (dès l'ouverture de la branche ; caché une fois acquis).
local function summitText(node: any, current: State): string
	local summitId, level = SkillSheetRules.Summit(node.branch)
	if node.stage == "SB" or current.owned[summitId] ~= nil or SkillTreeRules.GetNode(summitId) == nil then
		return ""
	end
	local summitName = Strings.SkillText(summitId)
	return Strings.Fill(T.Sheet.Summit, { name = summitName, level = level })
end

function SkillTreeView.RefreshSheet()
	local current = state()
	local id = focused
	local node = if id then SkillTreeRules.GetNode(id) else nil
	if id == nil or node == nil then
		sheet.name.Text = ""
		sheet.see.Text = ""
		sheet.effect.Text = ""
		sheet.milestone.Text = ""
		sheet.summit.Text = ""
		sheet.cost.Text = ""
		sheet.condition.Text = ""
		sheet.unlock.Visible = false
		return
	end
	local name = Strings.SkillText(id)
	local branchName = (T.Branches :: any)[node.branch] or node.branch
	local has = current.owned[id] ~= nil
	local masteryMode = node.stage == "SB" and has and complete(node.branch, current)
	Icons.Set(sheet.icon, if node.stage == "SB" then "Star" else node.branch)
	sheet.branch.Text = `{branchName} · {rankText(node)}`
	if masteryMode then
		local count = current.mastery[node.branch] or 0
		sheet.name.Text = T.Mastery
		sheet.see.Text = ""
		sheet.effect.Text = escape(T.MasteryHelp)
		sheet.milestone.Text = ""
		sheet.summit.Text = ""
		sheet.cost.Text = Strings.Fill(T.Cost, { n = TREE.Cost.Mastery })
		sheet.condition.Text = if count > 0 then Strings.Fill(T.MasteryCount, { n = count }) else ""
		sheet.unlock.Visible = true
		sheet.unlock.Text = T.Mastery
		sheet.unlock.BackgroundColor3 = if current.points >= TREE.Cost.Mastery then C.Gold else C.Locked
		return
	end
	sheet.name.Text = name
	local visible = (T.Visible :: any)[id]
	sheet.see.Text = if typeof(visible) == "string" then Strings.Fill(T.Sheet.See, { what = visible }) else ""
	sheet.effect.Text = effectText(id, node, current)
	sheet.milestone.Text = milestoneText(id, node, current)
	sheet.summit.Text = summitText(node, current)
	sheet.cost.Text = if has then T.Owned else Strings.Fill(T.Cost, { n = SkillTreeRules.Cost(node) })
	sheet.condition.Text = if has then "" else conditionText(id, node, current)
	local can = canUnlock(id, current)
	sheet.unlock.Visible = not has
	sheet.unlock.Text = T.Unlock
	sheet.unlock.BackgroundColor3 = if can then C.Pine else C.Locked
end

function SkillTreeView.Refresh()
	local current = state()
	pointsLabel.Text = Strings.Fill(T.Points, { n = math.floor(current.points) })
	local treeOpen = current.level >= TREE.OpenLevel
	closedLabel.Visible = not treeOpen
	closedLabel.Text = Strings.Fill(T.TreeClosed, { level = TREE.OpenLevel })
	for _, branch in BRANCHES do
		renderTree(trees[branch], current)
	end
	SkillTreeView.RefreshSheet()
	renderRespec()
end

-- Centre la rangée sur la branche `position` (1..8) ; `reselect` : la sélection passe au 1er nœud utile du sapin.
function SkillTreeView.Center(position: number, reselect: boolean)
	local clamped = math.clamp(position, 1, #BRANCHES)
	if clamped ~= center then
		center = clamped
		Feedback.Play("UiTab")
		layoutTrees(true)
	end
	if reselect then
		SkillTreeView.FocusBranch(BRANCHES[center])
	end
end

-- L2 / R2 : sapin voisin.
function SkillTreeView.Shift(direction: number)
	SkillTreeView.Center(center + direction, true)
end

-- Premier nœud utile d'une branche : achetable, sinon le prochain non acquis visible, sinon le sommet.
function SkillTreeView.FocusBranch(branch: string): GuiObject?
	local view = trees[branch]
	if view == nil then
		return nil
	end
	local current = state()
	local chosen: NodeView? = nil
	for _, id in view.order do
		local nodeView = view.nodes[id]
		if nodeView.button.Visible and current.owned[id] == nil then
			if canUnlock(id, current) then
				chosen = nodeView
				break
			elseif chosen == nil then
				chosen = nodeView
			end
		end
	end
	if chosen == nil then
		chosen = view.nodes[view.order[#view.order]]
	end
	if chosen then
		selectNode(chosen.id)
		if RefonteKit.Device(deps.input) == "Gamepad" and chosen.button.Selectable then
			local GuiService = game:GetService("GuiService")
			GuiService.SelectedObject = chosen.button
		end
		return chosen.button
	end
	return nil
end

-- Triangle : saute au nœud achetable le moins cher (branche par branche, du bas vers le haut).
function SkillTreeView.Next(): boolean
	local current = state()
	local best: any = nil
	local bestCost = math.huge
	for position, branch in BRANCHES do
		local view = trees[branch]
		for _, id in view.order do
			if canUnlock(id, current) then
				local cost = SkillTreeRules.Cost(view.nodes[id].node)
				if cost < bestCost then
					best, bestCost = { position = position, id = id }, cost
				end
			end
		end
	end
	if best == nil then
		Feedback.Play("Refuse")
		return false
	end
	SkillTreeView.Center(best.position, false)
	selectNode(best.id)
	local button = trees[BRANCHES[best.position]].nodes[best.id].button
	if RefonteKit.Device(deps.input) == "Gamepad" then
		game:GetService("GuiService").SelectedObject = button
	end
	return true
end

-- Objet à sélectionner à l'ouverture de l'onglet.
function SkillTreeView.FirstSelectable(): GuiObject?
	if state().level < TREE.OpenLevel then
		return sheet.respec
	end
	return SkillTreeView.FocusBranch(BRANCHES[center])
end

-- Réponses : SkillUnlock, SkillRespec, MasteryBuy.
function SkillTreeView.OnResult(result: any)
	pendingUnlock = false
	if result.ok then
		if result.action == "SkillUnlock" then
			local id = if typeof(result.skill) == "string" then result.skill else focused
			local node = if id then SkillTreeRules.GetNode(id) else nil
			local view = if node then trees[node.branch] else nil
			local nodeView = if view and id then view.nodes[id] else nil
			Feedback.Play("SkillUnlock", { gui = if nodeView then nodeView.button else nil })
			if id and node then
				-- v2 : bannière, son de branche, vue de 2 s (paliers et signatures) ou repère clignotant (petits achats).
				TreeMoments.OnUnlocked(id)
				-- Maillon 14 acheté alors que le niveau du game changer est déjà atteint : « Game changer disponible ! ».
				if node.index == 14 then
					local owned = table.clone(state().owned)
					owned[id] = 1
					local level = RefonteView.Number(ATTR.Level)
					local ready: { string } = {}
					for _, branch in SkillSheetRules.GameChangersReady(owned, 0, level) do
						if branch == node.branch then
							table.insert(ready, branch)
						end
					end
					TreeMoments.GameChangersReady(ready)
				end
			end
		elseif result.action == "SkillRespec" then
			Feedback.Play("Remove")
			Components.call(deps.hud, "Toast", T.RespecDone)
		else
			Feedback.Play("Star")
		end
	elseif result.action == "SkillRespec" then
		-- DEC-136 point 3 : trop tôt (temps restant du serveur) ou rien à rendre.
		Feedback.Play("Refuse", { gui = sheet.respec })
		Components.call(deps.hud, "Refuse", Strings.RespecRefusal(result.error, result.waitSeconds))
	else
		Feedback.Play("Refuse", { gui = sheet.unlock })
		local refusal = result.refusal
		local text = if refusal == "Points" then T.NeedPoints else Strings.RefonteError(result.error)
		Components.call(deps.hud, "Refuse", text)
	end
	-- Les attributs (Skills, SkillPoints) arrivent juste après : léger délai avant de redessiner.
	task.delay(0.15, SkillTreeView.Refresh)
end

return SkillTreeView
