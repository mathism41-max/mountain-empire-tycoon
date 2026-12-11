--!strict
-- LeaderboardController : vue-modèle des classements mondiaux pour l'interface (lot G6), construite à partir de la Remote serveur -> client LeaderboardUpdate et de l'attribut Player LeaderboardsOn (Services/LeaderboardService). N'envoie rien au serveur, ne décide rien. Propriétaire : lead-luau-developer.
--
-- ===== CONTRAT POUR L'INTERFACE (ui-ux) =====
-- L'écran (panneau du menu, ou plus tard un panneau dans la station) appartient à ui-ux ; ce module ne crée aucune
-- interface. Tant que le serveur n'a pas allumé les classements (Features.Leaderboards éteint), `enabled` est faux et
-- `boards` est vide.
--
--   local vm = LeaderboardController.GetViewModel()
--   vm.enabled   : boolean                       -- attribut LeaderboardsOn (afficher l'entrée du menu)
--   vm.order     : { "Wealth", "Skiers", "Level" } -- ordre des onglets (Config/Leaderboards ; RaceTime jamais publié)
--   vm.boards    : {                             -- une entrée par catégorie déjà reçue (absente : « chargement »)
--     Wealth = {
--       category  : "Wealth" | "Skiers" | "Level",
--       scope     : "World" | "Server",          -- "Server" : top des joueurs du serveur (aucun store accessible) :
--                                                --   afficher « Classement du serveur » au lieu de « Monde »
--       rows      : { {                          -- 0 à 10 lignes, déjà triées (rang 1 en premier)
--         rank    : number,                      -- 1..10
--         userId  : number,                      -- pour la vignette (Players:GetUserThumbnailAsync, côté ui-ux)
--         name    : string,                      -- pseudo Roblox ; "" si inconnu : afficher un repli (« Joueur »)
--         value   : number,                      -- entier : Wealth = EUROS gagnés à vie ; Skiers = skieurs accueillis ;
--                                                --   Level = niveau
--         display : string,                      -- chiffres prêts : Wealth « 12 450 € » / « 1,23 M € » ; autres
--                                                --   « 12 450 » (libellé « skieurs », « Niv. » : UI/Strings, ui-ux)
--         isMe    : boolean,                     -- ligne du joueur local (surlignage)
--       } },
--       myRank    : number?,                     -- rang du joueur local s'il est dans le top ; nil sinon
--                                                --   (« Pas encore dans le top 10 »)
--       updatedAt : number,                      -- os.time() du SERVEUR à la lecture (« il y a 3 min » :
--                                                --   workspace:GetServerTimeNow() - updatedAt)
--     },
--     Skiers = { ... }, Level = { ... },
--   }
--   vm.onChanged : Signal<(category: string)>    -- après chaque top reçu ou changement de `enabled` ("" dans ce cas) ;
--                                                --   top de la semaine : "Week:Wealth", "Week:Skiers"
--   -- A6 (DEC-148) : classement de la SEMAINE, à côté du classement à vie (onglet ou bascule « Semaine / Toujours ») :
--   vm.weekOrder     : { "Wealth", "Skiers" }    -- Config/Leaderboards.Weekly.Categories
--   vm.weekBoards    : { Wealth = Board, Skiers = Board } -- même forme que `boards` ; value = gagné CETTE semaine
--                                                --   (euros) ou skieurs accueillis cette semaine ; vide = semaine éteinte
--   vm.weekResetsAt  : number?                   -- os.time() du serveur de la remise à zéro (samedi 17 h Paris) :
--                                                --   « Fin dans 2 j 5 h » (workspace:GetServerTimeNow())
--
-- Fréquence : le serveur envoie le top à l'arrivée (dernier top en mémoire) puis toutes les 5 min
-- (Config/Leaderboards.ReadIntervalSeconds) : aucun bouton « actualiser » (pas de Remote client -> serveur).
-- Règle DEC-103 / « réduire les mouvements » : animations d'entrée des lignes, confettis du rang 1 : à la charge de ui-ux.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local ClientContract = require(Types:WaitForChild("ClientContract"))
local LeaderboardRules = require(Utilities:WaitForChild("LeaderboardRules"))
local Leaderboards = require(Config:WaitForChild("Leaderboards"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))
local Signal = require(Utilities:WaitForChild("Signal"))

local PATTR = ClientContract.PlayerAttributes

export type BoardRow = {
	rank: number,
	userId: number,
	name: string,
	value: number,
	display: string,
	isMe: boolean,
}

export type Board = {
	category: string,
	scope: string,
	rows: { BoardRow },
	myRank: number?,
	updatedAt: number,
}

export type ViewModel = {
	enabled: boolean,
	order: { string },
	boards: { [string]: Board },
	weekOrder: { string },
	weekBoards: { [string]: Board },
	weekResetsAt: number?,
	onChanged: Signal.Signal<string>,
}

local LeaderboardController = {}

local localPlayer = Players.LocalPlayer
local published: { [string]: boolean } = {}
local order: { string } = {}
for _, spec in LeaderboardRules.PublicCategories(Leaderboards.Categories) do
	published[spec.category] = true
	table.insert(order, spec.category)
end

local weekPublished: { [string]: boolean } = {}
for _, category in Leaderboards.Weekly.Categories do
	weekPublished[category] = true
end

local viewModel: ViewModel = {
	enabled = false,
	order = table.freeze(order),
	boards = {},
	weekOrder = table.freeze(table.clone(Leaderboards.Weekly.Categories)),
	weekBoards = {},
	weekResetsAt = nil,
	onChanged = Signal.new() :: Signal.Signal<string>,
}

function LeaderboardController.GetViewModel(): ViewModel
	return viewModel
end

-- Charge reçue -> (tableau d'affichage, semaine ?, fin de la semaine) ; nil si illisible (catégorie non publiée,
-- forme inattendue).
local function toBoard(payload: unknown): (Board?, boolean, number?)
	if typeof(payload) ~= "table" then
		return nil, false, nil
	end
	local update = payload :: { [string]: unknown }
	local category, entries, at, scope = update.category, update.entries, update.at, update.scope
	local isWeek = update.period == "Week"
	local allowed = if isWeek then weekPublished else published
	if typeof(category) ~= "string" or not allowed[category] or typeof(entries) ~= "table" then
		return nil, false, nil
	end
	local resetsAt = update.resetsAt
	local weekEnd = if isWeek and typeof(resetsAt) == "number" and resetsAt == resetsAt then resetsAt else nil
	local rows: { BoardRow } = {}
	local myRank: number? = nil
	for index, entry in ipairs(entries :: { unknown }) do
		if #rows >= Leaderboards.TopSize then
			break
		end
		local row = LeaderboardRules.RowFromEntry(category, entry, index)
		if row ~= nil then
			local isMe = localPlayer ~= nil and row.userId == localPlayer.UserId
			if isMe then
				myRank = row.rank
			end
			table.insert(rows, {
				rank = row.rank,
				userId = row.userId,
				name = row.name,
				value = row.value,
				display = row.display,
				isMe = isMe,
			})
		end
	end
	return {
		category = category,
		scope = if scope == "World" then "World" else "Server",
		rows = rows,
		myRank = myRank,
		updatedAt = if typeof(at) == "number" and at == at then at else 0,
	},
		isWeek,
		weekEnd
end

local function readEnabled()
	local on = localPlayer ~= nil and localPlayer:GetAttribute(PATTR.LeaderboardsOn) == true
	if on ~= viewModel.enabled then
		viewModel.enabled = on
		if not on then
			viewModel.boards = {}
			viewModel.weekBoards = {}
			viewModel.weekResetsAt = nil
		end
		viewModel.onChanged:Fire("")
	end
end

function LeaderboardController.Init() end

function LeaderboardController.Start()
	Net.OnClientEvent(Network.Names.LeaderboardUpdate, function(payload: unknown)
		local board, isWeek, weekEnd = toBoard(payload)
		if board == nil then
			return
		end
		if isWeek then
			if weekEnd ~= nil and weekEnd ~= viewModel.weekResetsAt then
				-- Nouvelle semaine : les tops de la semaine passée disparaissent.
				if viewModel.weekResetsAt ~= nil then
					viewModel.weekBoards = {}
				end
				viewModel.weekResetsAt = weekEnd
			end
			viewModel.weekBoards[board.category] = board
			viewModel.onChanged:Fire(`Week:{board.category}`)
			return
		end
		viewModel.boards[board.category] = board
		viewModel.onChanged:Fire(board.category)
	end)
	if localPlayer ~= nil then
		localPlayer:GetAttributeChangedSignal(PATTR.LeaderboardsOn):Connect(readEnabled)
		readEnabled()
	end
end

return LeaderboardController
