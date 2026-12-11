--!strict
-- ShopTabs : intercalaires « Cadeau du jour · Coffres · Potions » de la Boutique (médaillon de la colonne gauche, croix droite / R), posés en haut des fenêtres UI/DailyGift, UI/ChestPicker et UI/PotionsWindow. Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §10 (décision du créateur, 2026-12-10, soirée de test : pas de bouton « Coffres »
-- dédié ; le médaillon « Cadeaux » devient « Boutique » et ouvre un menu à onglets). 2026-12-11 : 3e onglet « Potions »
-- (objets à lancer, DEC-136 point 2), seulement quand le serveur les publie (Features.ItemsV7).
-- Règles :
-- - Plusieurs fenêtres, un seul menu : changer d'onglet ferme une fenêtre et ouvre l'autre (même principe que le
--   journal : UI/StoryJournal <-> UI/DailyQuestsView). Manette : L1 / R1 (rappel `onTab` de RefonteKit.Window) passent
--   à l'onglet précédent / suivant qui existe (en boucle, UI/PotionsRules.NextTab), glyphes de part et d'autre des
--   onglets ; clavier, souris, tactile : cliquer ou toucher l'onglet.
-- - « Cadeau du jour » existe toujours ; « Coffres » si les coffres sont allumés (`hasChests`, UI/ChestPicker.IsOn) ;
--   « Potions » si l'onglet est enregistré et allumé (ShopTabs.Register). Un seul onglet : il sert de titre (aucun
--   glyphe).
-- - Les intercalaires remplacent l'enseigne de la fenêtre (cachée) et dépassent du bord haut, au centre ; tailles du
--   carnet (MenuKit.PaperTab, 150 × 52 au plus) : rien d'énorme.
-- - Aucun require de ChestPicker, DailyGift ni PotionsWindow (pas de boucle) : l'appelant passe `hasChests` et
--   `onSwitch` ; les ouvreurs sont enregistrés par UI/Refonte (ShopTabs.Register).
--
-- API :
--   ShopTabs.Attach(win, active, deps) -> Bar      -- active : "Daily" | "Chests" | "Potions"
--   bar.refresh()                                   -- relit les onglets et l'appareil (à l'ouverture de la fenêtre)
--   bar.other(direction?) -> Tab?                   -- onglet vers lequel L1 (-1) / R1 (+1) mènent (nil : seul)
--   ShopTabs.Register(tab, open, isOn)              -- ouvreur d'un onglet (UI/Refonte)
--   ShopTabs.Open(tab): boolean                     -- ouvre l'onglet enregistré (après fermeture de la fenêtre)
--   ShopTabs.IsOn(tab): boolean                     -- onglet enregistré et allumé

local Components = require(script.Parent:WaitForChild("Components"))
local MenuKit = require(script.Parent:WaitForChild("MenuKit"))
local PotionsRules = require(script.Parent:WaitForChild("PotionsRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local make = Components.make

export type Tab = "Daily" | "Chests" | "Potions"

export type Deps = {
	input: any?,
	hasChests: () -> boolean,
	onSwitch: (target: Tab) -> (), -- l'appelant ferme sa fenêtre et ouvre l'autre (ShopTabs.Open)
}

export type Bar = { refresh: () -> (), other: (direction: number?) -> Tab? }

local ORDER: { Tab } = { "Daily", "Chests", "Potions" }
local TINTS: { [string]: Color3 } = {
	Daily = Color3.fromHex("EFE0BC"),
	Chests = Color3.fromHex("E9D6AA"),
	Potions = Color3.fromHex("E4D9B6"),
}

type Entry = { open: () -> (), isOn: () -> boolean }
local registry: { [string]: Entry } = {}

local ShopTabs = {}

-- Ouvreur d'un onglet (UI/Refonte) : `open()` ouvre sa fenêtre ; `isOn()` dit si l'onglet existe pour ce joueur.
function ShopTabs.Register(tab: Tab, open: () -> (), isOn: (() -> boolean)?)
	registry[tab] = {
		open = open,
		isOn = isOn or function(): boolean
			return true
		end,
	}
end

local function registeredOn(tab: string): boolean
	local entry = registry[tab]
	if entry == nil then
		return false
	end
	local ok, value = pcall(entry.isOn)
	return ok and value == true
end

-- Onglet enregistré et allumé pour ce joueur.
function ShopTabs.IsOn(tab: Tab): boolean
	return registeredOn(tab)
end

-- Ouvre l'onglet enregistré `tab` (la fenêtre appelante est déjà fermée). false : rien d'enregistré ou éteint.
function ShopTabs.Open(tab: Tab): boolean
	local entry = registry[tab]
	if entry == nil or not registeredOn(tab) then
		return false
	end
	local ok, err = pcall(entry.open)
	if not ok then
		warn(`[ShopTabs] ouverture de {tab} : {err}`)
	end
	return ok
end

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
		Size = UDim2.fromOffset(600, 54),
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
			LayoutOrder = if index == 1 then 0 else #ORDER + 1,
			ZIndex = 25,
		}, bar) :: Frame
		local glyph = MenuKit.PadGlyph(holder, keyName, 30)
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
		glyph.Position = UDim2.fromScale(0.5, 0.5)
		glyph.ZIndex = 26
		table.insert(glyphs, holder)
	end
	-- Onglet présent : celui de la fenêtre, le cadeau du jour, les coffres allumés, les potions enregistrées et allumées.
	local function isOn(tab: string): boolean
		if tab == active or tab == "Daily" then
			return true
		elseif tab == "Chests" then
			local ok, value = pcall(deps.hasChests)
			return ok and value == true
		end
		return registeredOn(tab)
	end
	local tabs: { [string]: MenuKit.PaperTab } = {}
	for index, id in ORDER do
		local tab = MenuKit.PaperTab(bar, (Strings.Refonte.Daily.Tabs :: any)[id] or id, TINTS[id], index)
		tab.button.ZIndex = 25
		tab.setActive(id == active)
		tab.button.Activated:Connect(function()
			if id ~= active and isOn(id) then
				deps.onSwitch(id)
			end
		end)
		tabs[id] = tab
	end
	local self: Bar
	self = {
		refresh = function()
			local count = 0
			for _, id in ORDER do
				local on = isOn(id)
				tabs[id].button.Visible = on
				if on then
					count += 1
				end
			end
			local pad = RefonteKit.Device(deps.input) == "Gamepad"
			for _, holder in glyphs do
				holder.Visible = count > 1 and pad
			end
		end,
		other = function(direction: number?): Tab?
			local target = PotionsRules.NextTab(ORDER :: { string }, active, direction or 1, isOn)
			return target :: Tab?
		end,
	}
	self.refresh()
	return self
end

return ShopTabs
