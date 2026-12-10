--!strict
-- ShopTabs : intercalaires « Cadeau du jour · Coffres » de la Boutique (médaillon de la colonne gauche, croix droite / R), posés en haut des fenêtres UI/DailyGift et UI/ChestPicker. Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §10 (décision du créateur, 2026-12-10, soirée de test : pas de bouton « Coffres »
-- dédié ; le médaillon « Cadeaux » devient « Boutique » et ouvre un menu à onglets).
-- Règles :
-- - Deux fenêtres, un seul menu : changer d'onglet ferme une fenêtre et ouvre l'autre (même principe que le journal :
--   UI/StoryJournal <-> UI/DailyQuestsView). Manette : L1 / R1 (rappel `onTab` de RefonteKit.Window), glyphes de part
--   et d'autre des onglets ; clavier, souris, tactile : cliquer ou toucher l'onglet.
-- - L'onglet « Coffres » n'existe que si les coffres sont allumés pour ce joueur (`hasChests`, UI/ChestPicker.IsOn) ;
--   seul, l'onglet « Cadeau du jour » sert de titre (aucun glyphe).
-- - Les intercalaires remplacent l'enseigne de la fenêtre (cachée) et dépassent du bord haut, au centre ; tailles du
--   carnet (MenuKit.PaperTab, 150 × 52 au plus) : rien d'énorme.
-- - Aucun require de ChestPicker ni de DailyGift (pas de boucle) : l'appelant passe `hasChests` et `onSwitch`.
--
-- API :
--   ShopTabs.Attach(win, active, deps) -> Bar   -- active : "Daily" | "Chests"
--   bar.refresh()                                -- relit hasChests et l'appareil (à l'ouverture de la fenêtre)

local Components = require(script.Parent:WaitForChild("Components"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local make = Components.make

export type Tab = "Daily" | "Chests"

export type Deps = {
	input: any?,
	hasChests: () -> boolean,
	onSwitch: (target: Tab) -> (), -- l'appelant ferme sa fenêtre et ouvre l'autre
}

export type Bar = { refresh: () -> (), other: () -> Tab? }

local TINTS: { [string]: Color3 } = { Daily = Color3.fromHex("EFE0BC"), Chests = Color3.fromHex("E9D6AA") }

local ShopTabs = {}

function ShopTabs.Attach(win: RefonteKit.Window, active: Tab, deps: Deps): Bar
	local frame = win.frame
	local sign = frame:FindFirstChild("Sign")
	if sign and sign:IsA("GuiObject") then
		sign.Visible = false
	end
	local bar = make("Frame", {
		Name = "ShopTabs",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(420, 54),
		ZIndex = 25,
	}, frame) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, bar)
	local glyphs: { GuiObject } = {}
	for index, keyName in { "ButtonL1", "ButtonR1" } do
		local holder = make("Frame", {
			Name = if index == 1 then "KeyBefore" else "KeyAfter",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(34, 44),
			LayoutOrder = if index == 1 then 0 else 3,
			ZIndex = 25,
		}, bar) :: Frame
		local glyph = MenuKit.PadGlyph(holder, keyName, 30)
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.ZIndex = 26
		table.insert(glyphs, holder)
	end
	local tabs: { [Tab]: MenuKit.PaperTab } = {}
	for index, id in { "Daily", "Chests" } :: { Tab } do
		local tab = MenuKit.PaperTab(bar, (Strings.Refonte.Daily.Tabs :: any)[id], TINTS[id], index)
		tab.button.ZIndex = 25
		tab.setActive(id == active)
		tab.button.Activated:Connect(function()
			if id ~= active and (id ~= "Chests" or deps.hasChests()) then
				deps.onSwitch(id)
			end
		end)
		tabs[id] = tab
	end
	local self: Bar
	self = {
		refresh = function()
			local chests = deps.hasChests()
			tabs.Chests.button.Visible = chests
			local pad = RefonteKit.Device(deps.input) == "Gamepad"
			for _, holder in glyphs do
				holder.Visible = chests and pad
			end
		end,
		-- Onglet vers lequel L1 / R1 mènent (nil : un seul onglet).
		other = function(): Tab?
			if not deps.hasChests() then
				return nil
			end
			return if active == "Daily" then "Chests" else "Daily"
		end,
	}
	self.refresh()
	return self
end

return ShopTabs
