--!strict
-- MarcelLine : répliques de Marcel en bas de l'écran (M1 à M10 pendant les boutons du Réveil, indice du sommet) tant que Marcel n'existe pas dans le monde (pas de bulle au-dessus de lui ni de caméra tournée vers lui). Propriétaire : lead-luau-developer (main sur src/client/UI ; relecture ui-ux).
-- Spécification : docs/narrative/CINEMATIQUE_OUVERTURE_V2.md v2.2 §5 et §8 (E3, DEC-053). Choix de la réplique :
-- Utilities/MarcelRules (pur) ; branchement : UI/Refonte (boucle à 5 Hz). Non bloquante, jamais sélectionnable ;
-- textes : Strings.Story.Marcel.Hint (sans nom de touche).
-- Retour PS5 du créateur (2026-12-07, relu par ui-ux) : la ligne est remontée (24 px au-dessus de l'invite de 68 px)
-- et bornée à LINE_MAX_W px de référence, pour ne jamais toucher le panneau des skieurs en taille Télévision.
-- Prise en main Ultra (ui-ux, 2026-12-09, docs/ui/PRISE_EN_MAIN_ULTRA.md §2.3, demandé par le Studio Director) :
-- - Marcel rejoint la file UNIQUE (UI/Notices, emplacement « Voice » : une réplique à la fois, priorité Histoire) ;
--   plus de minuteur propre. Réplique demandée pendant une cinématique, une fenêtre ou un gel (MarcelLine.SetGate ->
--   garde de l'emplacement « Voice ») : elle attend dans la file, 120 s au plus (maxWait), puis elle est montrée.
-- - Affichage par UI/MessageCard (carte arrondie, portrait-icône, titre « Marcel », hauteur calculée) : corrige le texte
--   coupé (AutomaticSize XY + TextWrapped mesurait le texte sur une ligne, puis la contrainte de largeur le coupait).
-- - Durée selon la longueur (NoticeRules.DurationFor, histoire : 4 s au moins, 7 s au plus) au lieu de 28 caractères/s.

local Players = game:GetService("Players")

local Components = require(script.Parent:WaitForChild("Components"))
local MessageCard = require(script.Parent:WaitForChild("MessageCard"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))

-- Réplique demandée pendant une cinématique ou une fenêtre : gardée dans la file au plus HOLD_SECONDS (l'indice du
-- sommet n'est dit qu'une fois : il ne doit pas tomber derrière un menu).
local HOLD_SECONDS = 120
local DISPLAY_ORDER = 8 -- au-dessus du HUD de la refonte (7), sous le menu Construire (11)
-- Bas de la carte : marge 36 + invite 68 + écart 24 (UI/RefonteHud, Utilities/HudLayout), pixels de référence 720.
local LINE_BOTTOM = 36 + 68 + 24
-- Largeur maximale : le panneau des skieurs (64 + 170 px à gauche) reste libre jusqu'à la taille Télévision (×1,2).
local LINE_MAX_W = 560

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local player = Players.LocalPlayer

local MarcelLine = {}

local screen: Components.ScaledScreen? = nil
local card: MessageCard.Card? = nil
local gate: (() -> boolean)? = nil
local gateAdded = false

-- Réplique seule (« {player} » = nom affiché du joueur), nil si inconnue.
local function body(id: string): string?
	local lines = Strings.Story.Marcel.Hint :: { [string]: string }
	local text = lines[id]
	if text == nil then
		return nil
	end
	return Strings.StoryText(text, player.DisplayName)
end

-- Texte complet « Marcel : … » (journal, débogage), nil si inconnue.
function MarcelLine.Text(id: string): string?
	local line = body(id)
	if line == nil then
		return nil
	end
	return Strings.Fill(Strings.Story.Marcel.Prefix, { line = line })
end

-- Écran occupé (cinématique, fenêtre) : fn() -> true. Branché par UI/Refonte.
function MarcelLine.SetGate(fn: (() -> boolean)?)
	gate = fn
	if not gateAdded then
		gateAdded = true
		Notices.AddGate("Voice", function(): boolean
			local current = gate
			return current ~= nil and current() == true
		end)
	end
end

function MarcelLine.Show(id: string)
	local line = body(id)
	if card == nil or line == nil then
		return
	end
	Notices.Voice(line, {
		key = `Marcel:{id}`,
		title = Strings.Messages.Titles.Marcel,
		icon = "Marcel",
		maxWait = HOLD_SECONDS,
	})
end

-- Sujet de la réplique à l'écran (2e essai du créateur, 2026-12-10 : le bandeau dit la même chose que Marcel) :
-- « Counter » quand Marcel envoie au guichet (UI/OneCueRules.CounterLine), nil sinon. Lu par UI/PadGuide.
function MarcelLine.Topic(): string?
	local key = Notices.CurrentKey("Voice")
	local id = if key then string.match(key, "^Marcel:(.+)$") else nil
	return if OneCueRules.CounterLine(id) then "Counter" else nil
end

-- Cinématique qui démarre : la réplique à l'écran s'efface (celles en attente restent dans la file).
function MarcelLine.Hide()
	Notices.Dismiss("Voice")
end

function MarcelLine.Init(deps: Deps)
	if screen then
		return
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	local created = Components.scaledScreen(
		playerGui,
		"MET_MarcelLine",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	created.gui.Enabled = true -- l'écran reste allumé ; seule la carte apparaît et disparaît
	screen = created
	local view = MessageCard.new(created.root, {
		name = "Line",
		anchor = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -LINE_BOTTOM),
		maxWidth = LINE_MAX_W,
		zIndex = 2,
		scale = 0.85, -- test PS5 du créateur (2026-12-10) : répliques 15 % plus petites (texte 26 -> 22 px de référence)
	})
	card = view
	Notices.SetVoiceView({
		show = function(info: Notices.MessageInfo)
			view.show(info)
		end,
		hide = function()
			view.hide()
		end,
	})
end

return MarcelLine
