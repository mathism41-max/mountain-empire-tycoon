--!strict
-- StationStatsPage : onglet « Ma station » du carnet des objectifs (maquette « carnet cartoon » validée le 2026-12-17) :
-- page de gauche « Ma station » (nom, photo scotchée, rond bleu du niveau + jauge d'XP), page de droite « Chiffres —
-- Comment ça tourne » (€/s, skieurs/min, skieurs depuis le début, en gros chiffres ; « ? » gris tant qu'ils ne sont pas
-- révélés ; « Nouveau ! » sur la ligne qui vient d'apparaître). Propriétaire : ui-ux.
-- Construit par UI/ObjectivesBookView dans ses pages ; données préparées par Controllers/ObjectivesBookController
-- (règles pures : UI/ObjectivesBookUiRules.Stats). Affichage seulement : aucun calcul de jeu, aucune Remote.
-- Photo : feuille de carnet scotchée avec trombone (ObjectivesBookParts.NotebookCard), ciel en dégradé et montagne
-- (aucun ViewportFrame : rien de coûteux). Style : planche « UI Style Sheet » du 2026-12-17 (rond de niveau bleu
-- brillant, jauge verte segmentée, chiffres en Fredoka One sur des cartes crème).
--
-- API :
--   StationStatsPage.Build(left: Frame, right: Frame): Page
--   page.setStation(data)            -- { level: number?, xp: number, xpNeeded: number, levelShown: boolean }
--   page.setStats(rows, compact)     -- { ObjectivesBookUiRules.StatRow }
--   page.selectables(): { GuiObject } -- lignes de chiffres visibles (manette)
--   page.cascade()                   -- entrée en cascade (rien avec « Réduire les mouvements »)

local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local ObjectivesBookParts = require(script.Parent:WaitForChild("ObjectivesBookParts"))
local ObjectivesBookUiRules = require(script.Parent:WaitForChild("ObjectivesBookUiRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local P = ObjectivesBookParts.Colors
local PF = ObjectivesBookParts.Fonts
local S = Strings.ObjectivesBook.Station
local make = Components.make

export type StationData = { level: number?, xp: number, xpNeeded: number, levelShown: boolean }
export type Page = {
	setStation: (data: StationData) -> (),
	setStats: (rows: { ObjectivesBookUiRules.StatRow }, compact: boolean) -> (),
	selectables: () -> { GuiObject },
	cascade: () -> (),
}

local StationStatsPage = {}

local PAD = 30 -- retrait du contenu de la page de gauche (plus de marge rouge : planche du 17-12)

local function text(parent: Instance, props: { [string]: any }, maxSize: number?): TextLabel
	local label = MenuKit.Text(parent, props)
	if maxSize then
		label.TextScaled = true
		make("UITextSizeConstraint", { MinTextSize = Components.MinText, MaxTextSize = maxSize }, label)
	end
	return label
end

function StationStatsPage.Build(left: Frame, right: Frame): Page
	-- ===== Page de gauche : Ma station =====
	local over = text(left, {
		Name = "Over",
		Position = UDim2.fromOffset(PAD, 18),
		Size = UDim2.new(1, -(PAD + 20), 0, 26),
		FontFace = PF.Title,
		TextSize = 22,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = S.Title,
		ZIndex = 25,
	})
	local title = text(left, {
		Name = "Title",
		Position = UDim2.fromOffset(PAD, 44),
		Size = UDim2.new(1, -(PAD + 20), 0, 46),
		FontFace = PF.Title,
		TextColor3 = P.Brown,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = S.Name,
		ZIndex = 25,
	}, 36)
	-- Photo sur une feuille de carnet (scotch + trombone), penchée de 2° : objet de feuille, hors de toute liste qui
	-- découpe.
	local photo = ObjectivesBookParts.NotebookCard(left, {
		Name = "Photo",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 108),
		Size = UDim2.fromOffset(300, 176),
		ZIndex = 25,
	}, -2)
	local photoCard = photo.Parent :: Frame -- les deux feuilles bougent ensemble à l'entrée
	local sky = make("Frame", {
		Name = "Sky",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -20),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 27,
	}, photo) :: Frame
	make("UIGradient", {
		Color = ColorSequence.new(Color3.fromHex("9CC6E8"), Color3.fromHex("EAF3FA")),
		Rotation = 90,
	}, sky)
	text(sky, {
		Name = "Mountain",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 16),
		Size = UDim2.fromOffset(200, 150),
		TextSize = 120,
		Text = "🏔️",
		ZIndex = 28,
	})
	-- Niveau : rond bleu brillant + jauge d'XP segmentée.
	local levelRow = make("Frame", {
		Name = "Level",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 308),
		Size = UDim2.fromOffset(340, 76),
		BackgroundTransparency = 1,
		ZIndex = 25,
	}, left) :: Frame
	local disc = make("Frame", {
		Name = "Disc",
		Size = UDim2.fromOffset(72, 72),
		BorderSizePixel = 0,
		ZIndex = 26,
	}, levelRow) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, disc)
	ObjectivesBookParts.GlossDisc(disc, "Blue")
	local levelNumber = text(disc, {
		Name = "Number",
		Size = UDim2.fromScale(1, 1),
		FontFace = PF.Title,
		TextSize = 34,
		TextColor3 = P.White,
		ZIndex = 27,
	})
	local levelOutline = ObjectivesBookParts.Outline(levelNumber, ObjectivesBookParts.Kinds.Blue.dark, 2)
	local levelWord = text(levelRow, {
		Name = "Word",
		Position = UDim2.fromOffset(86, 2),
		Size = UDim2.new(1, -86, 0, 30),
		FontFace = PF.Title,
		TextSize = 24,
		TextColor3 = P.Brown,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 26,
	})
	local xpRail = ObjectivesBookParts.Gauge(levelRow, 0, {
		Position = UDim2.fromOffset(86, 36),
		Size = UDim2.new(1, -86, 0, 16),
		ZIndex = 26,
	})
	local xpText = text(levelRow, {
		Name = "Xp",
		Position = UDim2.fromOffset(86, 54),
		Size = UDim2.new(1, -86, 0, 22),
		FontFace = PF.BodyRegular,
		TextSize = 18,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 26,
	})

	-- ===== Page de droite : Chiffres =====
	local statsTitle = text(right, {
		Name = "StatsTitle",
		Position = UDim2.fromOffset(30, 18),
		Size = UDim2.new(1, -60, 0, 44),
		FontFace = PF.Title,
		RichText = true, -- texte du jeu seulement (jamais de texte de joueur)
		TextColor3 = P.Brown,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = `{S.StatsTitle} <font size="22" color="#6B4A2B">— {S.StatsSub}</font>`,
		ZIndex = 25,
	}, 34)
	local list = make("Frame", {
		Name = "Stats",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(26, 74),
		Size = UDim2.new(1, -52, 1, -90),
		ZIndex = 24,
	}, right) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 12),
	}, list)

	local rowButtons: { GuiObject } = {}
	local rowsKey = ""

	local function setStation(data: StationData)
		local shown = data.levelShown and data.level ~= nil
		levelNumber.Text = if shown then tostring(data.level) else "?"
		-- Pas encore de niveau : rond gris (+ « ? » et une phrase : jamais la couleur seule).
		local kind: ObjectivesBookParts.Kind = if shown then "Blue" else "Locked"
		ObjectivesBookParts.GlossDisc(disc, kind)
		levelOutline.Color = ObjectivesBookParts.Kinds[kind].dark
		levelWord.Text = if shown then `{S.Level} {data.level}` else S.LevelHidden
		xpRail.Visible = shown
		xpText.Visible = shown
		if shown then
			local need = math.max(1, data.xpNeeded)
			ObjectivesBookParts.SetGauge(xpRail, data.xp / need)
			xpText.Text = Strings.Fill(S.Xp, {
				n = math.max(0, math.floor(data.xp)),
				goal = math.floor(need),
			})
		end
	end

	local function setStats(rows: { ObjectivesBookUiRules.StatRow }, compact: boolean)
		-- Mêmes lignes, mêmes états : seuls les chiffres changent (les gains bougent chaque seconde ; rien n'est recréé,
		-- la sélection manette ne saute pas et « Nouveau ! » ne rebondit pas à chaque fois).
		local parts = { tostring(compact) }
		for _, row in rows do
			table.insert(parts, `{row.key}:{row.shown}:{row.isNew}`)
		end
		local key = table.concat(parts, "|")
		if key == rowsKey and #rowButtons == #rows then
			for index, row in rows do
				local value = rowButtons[index]:FindFirstChild("Value") :: TextLabel?
				if value then
					value.Text = row.value
				end
			end
			return
		end
		rowsKey = key
		for _, child in list:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(rowButtons)
		local height = if compact then 128 else 112
		for index, row in rows do
			local button = ObjectivesBookParts.Row(list, `Stat_{row.key}`, height, index, true)
			button.BackgroundTransparency = 0
			button.BackgroundColor3 = if row.shown then P.CreamLight else P.HiddenFill
			Components.stroke(button, if row.shown then P.CreamEdge else K.LockedInk, 2, "Edge")
			MenuKit.Interactive(button)
			table.insert(rowButtons, button)
			if not row.shown then
				-- Pas encore révélé : un « ? » gris, rien d'autre (jamais la couleur seule : le « ? » est écrit).
				text(button, {
					Name = "Unknown",
					Size = UDim2.fromScale(1, 1),
					FontFace = PF.Title,
					TextSize = ObjectivesBookParts.Size(44, compact),
					TextColor3 = K.LockedInk,
					Text = S.Hidden,
					ZIndex = 26,
				})
				continue
			end
			text(button, {
				Name = "Icon",
				Position = UDim2.fromOffset(12, 10),
				Size = UDim2.fromOffset(44, 44),
				TextSize = ObjectivesBookParts.Size(34, compact),
				Text = row.icon,
				ZIndex = 26,
			})
			text(button, {
				Name = "Label",
				Position = UDim2.fromOffset(64, 8),
				Size = UDim2.new(0.55, -64, 0, 30),
				FontFace = PF.Title,
				TextColor3 = P.Brown,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = row.label,
				ZIndex = 26,
			}, ObjectivesBookParts.Size(22, compact))
			text(button, {
				Name = "Value",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 4),
				Size = UDim2.new(0.45, -14, 0, 52),
				FontFace = PF.Title,
				TextColor3 = P.Brown,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = row.value,
				ZIndex = 26,
			}, ObjectivesBookParts.Size(40, compact))
			text(button, {
				Name = "Help",
				Position = UDim2.fromOffset(64, 60),
				Size = UDim2.new(1, -80, 0, 40),
				FontFace = PF.BodyRegular,
				TextColor3 = K.InkSoft,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped = true,
				Text = row.help,
				ZIndex = 26,
			}, ObjectivesBookParts.Size(18, compact))
			if row.isNew then
				ObjectivesBookParts.NewBadge(button, compact)
			end
		end
		-- Voisins manette : haut / bas dans la liste.
		for index, button in rowButtons do
			button.NextSelectionUp = rowButtons[index - 1]
			button.NextSelectionDown = rowButtons[index + 1]
		end
	end

	return {
		setStation = setStation,
		setStats = setStats,
		selectables = function(): { GuiObject }
			return table.clone(rowButtons)
		end,
		cascade = function()
			MenuKit.Cascade({ over, title, photoCard, levelRow, statsTitle } :: { GuiObject? }, 10)
		end,
	}
end

return table.freeze(StationStatsPage)
