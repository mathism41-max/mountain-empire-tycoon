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
-- Sous-titres façon cinéma (ui-ux, 2026-12-10, demande du créateur ; docs/ui/SOUS_TITRES_ET_INVITES.md §1) : la vue de
-- l'emplacement « Voice » n'est plus une carte de papier mais la bande de UI/SubtitleBar (bas au centre, fond sombre
-- semi-transparent, nom en petit onglet au-dessus). Elle sert à TOUTES les répliques (Marcel, Steve, Firmin, clients
-- des missions : UI/StoryHud passe aussi par Notices.Voice). Durée inchangée.

local Players = game:GetService("Players")

local Notices = require(script.Parent:WaitForChild("Notices"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local SubtitleBar = require(script.Parent:WaitForChild("SubtitleBar"))

-- Réplique demandée pendant une cinématique ou une fenêtre : gardée dans la file au plus HOLD_SECONDS (l'indice du
-- sommet n'est dit qu'une fois : il ne doit pas tomber derrière un menu).
local HOLD_SECONDS = 120

export type Deps = { getUiScalePreference: (() -> number)?, uiScaleChanged: any? }

local player = Players.LocalPlayer

local MarcelLine = {}

local started = false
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

-- `values` (2026-12-13, facultatif) : autres « {clé} » à remplir (ex. { key = "Rond" } : touche de la motoneige).
function MarcelLine.Show(id: string, values: { [string]: string | number }?)
	local line = body(id)
	if not started or line == nil then
		return
	end
	if values then
		line = Strings.Fill(line, values)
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
	if started then
		return
	end
	started = true
	-- Sous-titres façon cinéma (écran MET_Subtitles ; textes 23 px de référence, toujours 15 % sous l'ancienne carte).
	SubtitleBar.Init({ getUiScalePreference = deps.getUiScalePreference, uiScaleChanged = deps.uiScaleChanged })
	Notices.SetVoiceView({
		show = function(info: Notices.MessageInfo)
			SubtitleBar.Show({ text = info.text, title = info.title })
		end,
		hide = function()
			SubtitleBar.Hide()
		end,
	})
end

return MarcelLine
