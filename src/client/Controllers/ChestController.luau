--!strict
-- ChestController : branche l'ouverture des coffres de la collection v6 côté client : état du serveur (ChestState) -> UI/ChestPicker.SetData et UI/ChestHistory.SetData ; « Ouvrir » du menu -> intention ChestOpenKind(genre, nombre) ; résultats (ChestResult) -> UI/ChestOpening.Play ; réglage « Ouverture rapide » -> ChestOpening.SetPreferences. Propriétaire : lead-luau-developer.
-- Spécification : docs/ui/OUVERTURE_COFFRE.md §7, §8, §11, §12. Serveur : Services/ChestService.
--
-- Règles :
-- - Le client n'envoie qu'une INTENTION (genre, nombre 1..10) ; réserve, tirage, pitié et écriture : serveur. Les
--   résultats arrivent DÉJÀ tirés ; ce contrôleur ne décide rien.
-- - ÉTEINT tant que le serveur n'envoie pas ChestState (Features.Chests, ou dérogation Studio « ChestsOn ») : le menu
--   reste vide (ChestPicker n'ouvre rien sans SetData) et aucune intention ne part.
-- - Traduction du contrat du serveur (Types/Chest.OpenResult, HistoryEntry : identifiants seulement) vers celui de
--   l'interface (UI/ChestStrips.Result, UI/ChestOpeningRules.HistoryEntry : `name`, `rarity`, `secret` booléen) :
--   nom par UI/Strings.ItemName, rareté par Config/Catalog. Un objet secret gagné EN PLUS d'un objet est ajouté à la
--   fin de la liste (`secret = true`) ; au-delà de 10 cartes, l'interface ne le montre pas (il est bien gagné et
--   figure dans l'historique).
-- - Rayons des AUTRES joueurs (Remote RarityBeam) -> UI/RarityBeam.Show (joueur, ou point au-dessus de sa station
--   pour un diamant givré) ; le client limite la portée et le nombre (UI/RarityBeam).
-- - Init des modules d'interface : UI/Refonte (ui-ux) initialise ChestOpening ; ChestPicker s'initialise à sa première
--   ouverture. L'ouverture du menu (bouton, carnet) appartient à l'ui-ux.
-- - 2026-12-10 : chances par objet (fenêtre « Détails ») : ChestPicker.SetOddsRequest(fn) -> intention
--   ChestOddsRequest(genre) (genres de coffre, "IceEpic", "IceKey") ; réponse ChestOdds -> ChestPicker.SetOdds(view).
--   Le client ne calcule aucune chance.
-- - DEC-123 : achat de coffres en euros du jeu. Le client n'envoie que l'INTENTION ChestBuy(genre) ; prix, région
--   (PolicyService), mise en vente, solde, tirage et débit : serveur (Services/ChestService, Utilities/ChestBuyRules).
--   Réponse : ActionResult { action = "ChestBuy", ok, error?, cost?, chest?, item? } (relayée à UI/ChestPicker
--   .OnBuyResult et au signal BuyResult), puis, si ok, ChestResult (animation d'ouverture, comme un coffre gagné) et
--   ChestState (prices, restricted à jour). Le menu de l'ui-ux appelle ChestPicker.SetBuyHandler -> ChestController.Buy.
--
-- API publique (pour l'ui-ux : bouton d'achat de ChestOddsView.Open(..., { onBuy }) et du menu des coffres) :
--   ChestController.Buy(kind: string): boolean   -- envoie l'intention ; false (rien envoyé) si les coffres sont
--                                                -- éteints, genre inconnu, achat en cours (une réponse attendue à
--                                                -- la fois, 5 s au plus) ou moins de ChestBuyRules.MIN_GAP_SECONDS
--                                                -- (2 s) depuis le dernier envoi (QA m-A : le seau du serveur n'est
--                                                -- jamais vidé ; refus local "Busy" rendu au menu) ; région, vente,
--                                                -- solde : refus du serveur. Le serveur répond aussi "Busy" s'il
--                                                -- rejette l'appel (écart ou seau) : jamais 10 s sans réponse.
--   ChestController.GetPrices(): { [string]: number }?  -- ChestState.prices (CENTIMES, genres en vente seulement)
--   ChestController.IsRestricted(): boolean             -- ChestState.restricted (aucun bouton d'achat si vrai)
--   ChestController.BuyResult : Signal<ClientContract.ActionResult>  -- réponse du serveur à chaque ChestBuy
--     error : "Unavailable" | "RegionRestricted" | "NotLoaded" | "Invalid" | "Locked" | "Funds" | "Cap" | "Busy"

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = Shared:WaitForChild("Types")
local Catalog = require(Shared:WaitForChild("Config"):WaitForChild("Catalog"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Types:WaitForChild("Network"))

local UI = script.Parent.Parent:WaitForChild("UI")
local ChestHistory = require(UI:WaitForChild("ChestHistory"))
local ChestOpening = require(UI:WaitForChild("ChestOpening"))
local ChestPicker = require(UI:WaitForChild("ChestPicker"))
local Notices = require(UI:WaitForChild("Notices"))
local PotionsWindow = require(UI:WaitForChild("PotionsWindow"))
local RarityBeam = require(UI:WaitForChild("RarityBeam"))
local RarityReveal = require(UI:WaitForChild("RarityReveal"))
local Strings = require(UI:WaitForChild("Strings"))

local SettingsController = require(script.Parent:WaitForChild("SettingsController"))

local Chest = require(Shared:WaitForChild("Types"):WaitForChild("Chest"))
local ClientContract = require(Types:WaitForChild("ClientContract"))
local ChestBuyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("ChestBuyRules"))
local Signal = require(Shared:WaitForChild("Utilities"):WaitForChild("Signal"))

local CHEST_KINDS: { [string]: boolean } = Chest.ChestKinds -- QA m5 : liste unique

local ChestController = {}

local active = false
local prices: { [string]: number }? = nil
local restricted = false
local buyPendingUntil = 0 -- os.clock() : une intention d'achat à la fois (réponse attendue au plus BUY_WAIT s)
local BUY_WAIT = 5
local lastBuySentAt: number? = nil -- os.clock() du dernier envoi de ChestBuy (QA m-A)

ChestController.BuyResult = Signal.new() :: Signal.Signal<ClientContract.ActionResult>

local function call(label: string, fn: (...any) -> ...any, ...: any)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn(`[Chest] {label} : {err}`)
	end
end

-- Réglages : « Ouverture rapide » (format 3) et « Cinématiques courtes ».
local function applySettings(settings: any)
	local chests = if typeof(settings) == "table" then settings.chests else nil
	local fast = typeof(chests) == "table" and chests.fastOpen == true
	local short = typeof(settings) == "table" and settings.cinematics ~= nil and settings.cinematics ~= 0
	call("ChestOpening.SetPreferences", ChestOpening.SetPreferences, { fast = fast, short = short })
end

local function rarityOf(id: string, fallback: unknown): string
	if typeof(fallback) == "string" then
		return fallback
	end
	local entry = Catalog.ById[id]
	return if entry then entry.rarity else "Common"
end

-- Historique du serveur -> entrées de l'interface.
local function historyRows(raw: { any }): { any }
	local rows = {}
	for _, entry in raw do
		if typeof(entry) == "table" and typeof(entry.item) == "string" then
			table.insert(rows, {
				at = entry.at,
				kind = entry.kind,
				rarity = rarityOf(entry.item, nil),
				name = Strings.ItemName(entry.item),
				variant = if entry.variant ~= "Normal" then entry.variant else nil,
				serial = if typeof(entry.serial) == "number" and entry.serial > 0 then entry.serial else nil,
				secret = entry.secret == true,
				duplicate = entry.duplicate == true,
			})
		end
	end
	return rows
end

-- Résultats du serveur -> cartes de l'interface (objet secret ajouté à la fin).
local function resultCards(raw: { any }): { any }
	local cards = {}
	local secrets = {}
	for _, result in raw do
		if typeof(result) == "table" and typeof(result.id) == "string" then
			local card = table.clone(result)
			card.name = Strings.ItemName(result.id)
			card.rarity = rarityOf(result.id, result.rarity)
			card.secret = false
			table.insert(cards, card)
			if typeof(result.secret) == "string" then
				table.insert(secrets, {
					id = result.secret,
					name = Strings.ItemName(result.secret),
					rarity = rarityOf(result.secret, nil),
					category = (Catalog.ById[result.secret] or {} :: any).category,
					secret = true,
					duplicate = false,
				})
			end
		end
	end
	for _, card in secrets do
		table.insert(cards, card)
	end
	return cards
end

local function onState(state: unknown)
	if typeof(state) ~= "table" or typeof((state :: any).stock) ~= "table" then
		return
	end
	active = true
	local rawPrices = (state :: any).prices
	prices = if typeof(rawPrices) == "table" then rawPrices else nil
	restricted = (state :: any).restricted == true
	call("ChestPicker.SetData", ChestPicker.SetData, state)
	local history = (state :: any).history
	if typeof(history) == "table" then
		call("ChestHistory.SetData", ChestHistory.SetData, historyRows(history))
	end
end

-- File des nouveautés (DEC-157 point 5) : contrôleurs retrouvés à l'usage (déjà chargés par Lifecycle).
local ICE_SETTLE = 0.25 -- s : le ProgressEvent « MarcelChest » arrive juste après ChestResult
local MARCEL_CHEST_HOLD = 310 -- s : attente maximale de la scène du coffre de Marcel
local function sibling(name: string): any?
	local module = script.Parent:FindFirstChild(name)
	if module == nil or not module:IsA("ModuleScript") then
		return nil
	end
	local ok, result = pcall(require, module)
	return if ok and typeof(result) == "table" then result else nil
end

local function earlyMoments(): any?
	local early = sibling("EarlyMomentController")
	return if early and typeof(early.IsMarcelChestWaiting) == "function" then early else nil
end

local function noveltyFinish(id: string)
	local queue = sibling("NoveltyQueue")
	if queue then
		queue.Finish(id)
	end
end

-- Filet de fin de scène (test PS5 du 2026-12-14 : personnage figé et boutons sans effet après le coffre de Marcel).
-- Après CHAQUE ouverture (fermée, passée, en erreur ou jamais lancée), dès que plus rien du coffre n'est à l'écran
-- (UI/ChestOpening, UI/RarityReveal, arène) : l'arène rend ce qu'elle a pu garder (EnsureReleased) et l'état « fenêtre
-- ouverte » est relu tout de suite (UiController.ResyncWindows : gel « Refonte » levé). Au-delà de SCENE_GUARD_MAX s,
-- l'arène est fermée de force. Idempotent : plusieurs filets en même temps ne gênent pas.
local SCENE_GUARD_STEP = 0.5
local SCENE_GUARD_MAX = 300 -- s : bien au-delà du filet de UI/ChestOpening (RevealHoldMax + 90 s)

local function sceneOnScreen(arena: any?): boolean
	if ChestOpening.IsOpen() or RarityReveal.IsOpen() then
		return true
	end
	return arena ~= nil and arena.IsPlaying() == true
end

local function releaseNow(arena: any?)
	if arena and typeof(arena.EnsureReleased) == "function" then
		call("ChestArenaController.EnsureReleased", arena.EnsureReleased)
	end
	local ui = sibling("UiController")
	if ui and typeof(ui.ResyncWindows) == "function" then
		call("UiController.ResyncWindows", ui.ResyncWindows)
	end
end

-- La scène peut attendre son tour (fenêtre ouverte, course : UI/ChestOpening la garde en file) : le filet attend
-- d'abord qu'elle commence (SCENE_GUARD_MAX s au plus), puis qu'elle finisse (SCENE_GUARD_MAX s au plus).
local function waitScene(arena: any?, wanted: boolean, seconds: number): boolean
	local deadline = os.clock() + seconds
	while os.clock() < deadline do
		local ok, onScreen = pcall(sceneOnScreen, arena)
		if not ok or onScreen == wanted then
			return true
		end
		task.wait(SCENE_GUARD_STEP)
	end
	return false
end

-- Plus aucun coffre à l'écran : le serveur peut envoyer Léa en pause (Config/LeaBreak).
local function sceneDone(arena: any?)
	local ok, onScreen = pcall(sceneOnScreen, arena)
	if not ok or not onScreen then
		Net.FireServer(Network.Names.ChestSceneDone)
	end
end

local function guardScene()
	task.spawn(function()
		local arena = sibling("ChestArenaController")
		task.wait(SCENE_GUARD_STEP)
		if waitScene(arena, true, SCENE_GUARD_MAX) and not waitScene(arena, false, SCENE_GUARD_MAX) then
			warn("[Chest] scène du coffre sans fin : arène fermée de force, contrôles rendus")
			if arena and typeof(arena.Close) == "function" then
				call("ChestArenaController.Close", arena.Close)
			end
			task.wait(2)
		end
		releaseNow(arena)
		sceneDone(arena)
	end)
end

local function onResult(payload: unknown)
	if typeof(payload) ~= "table" or typeof((payload :: any).results) ~= "table" then
		return
	end
	local batch = payload :: any
	local cards = resultCards(batch.results)
	if #cards == 0 then
		return
	end
	-- DEC-136 point 2 (strict nécessaire, À RELIRE par ui-ux) : bonus de chaque coffre montré à la fin de l'ouverture,
	-- une ligne par bonus (Notices : file unique). La mise en scène propre à chaque coffre (BONUS_COFFRES §6) : ui-ux.
	local reveals: { string } = {}
	if typeof(batch.bonuses) == "table" then
		for _, result in batch.bonuses do
			local text = Strings.ChestBonusReveal(result)
			if text then
				table.insert(reveals, text)
			end
		end
	end
	local marcelChest = false
	local closed = false
	local function play()
		local ok, err = pcall(ChestOpening.Play, {
			kind = if typeof(batch.kind) == "string" then batch.kind else nil,
			results = cards,
			pityCounters = if typeof(batch.pityCounters) == "table" then batch.pityCounters else nil,
			ice = if typeof(batch.ice) == "string" then batch.ice else nil,
		}, {
			onClosed = function()
				if closed then
					return
				end
				closed = true
				releaseNow(sibling("ChestArenaController")) -- filet : contrôles et gel « Refonte » rendus
				if marcelChest then
					noveltyFinish("MarcelChest") -- place rendue, calme « Chest » (Config/NoveltyQueue)
				end
				for index, text in reveals do
					call("Notices.Toast", Notices.Toast, text, {
						key = `ChestBonus{index}`,
						priority = Notices.Priority.Progress,
						tone = "success",
					})
				end
				-- ui-ux (2026-12-11) : potion, affiche ou aurore gagnée (bonus ou objet) -> « Utiliser maintenant / Garder »
				-- (UI/PotionsWindow ; rien si ItemsV7 est éteint ou si rien ne peut être lancé maintenant).
				call("PotionsWindow.OfferFromChest", PotionsWindow.OfferFromChest, batch.bonuses, cards)
			end,
		})
		if not ok then
			-- La scène n'a jamais commencé : la place de la file des nouveautés est rendue quand même (sinon plus
			-- aucune nouveauté ne passe), les contrôles aussi. L'objet est déjà écrit par le serveur.
			warn(`[Chest] ChestOpening.Play : {err}`)
			if not closed then
				closed = true
				if marcelChest then
					noveltyFinish("MarcelChest")
				end
			end
			releaseNow(sibling("ChestArenaController"))
			sceneDone(sibling("ChestArenaController"))
			return
		end
		guardScene()
	end
	if typeof(batch.ice) ~= "string" then
		play()
		return
	end
	-- Coffre de glace : le ProgressEvent « MarcelChest » suit ChestResult dans le même pas du serveur. Coffre de
	-- Marcel -> la scène attend son tour dans la file des nouveautés (EarlyMomentController, DEC-157 point 5) ; cadeau
	-- du jour (ouvert par le joueur) -> joué tout de suite.
	task.delay(ICE_SETTLE, function()
		local early = earlyMoments()
		local deadline = os.clock() + MARCEL_CHEST_HOLD
		if early and early.IsMarcelChestWaiting() then
			marcelChest = true
			while early.IsMarcelChestWaiting() and os.clock() < deadline do
				task.wait(0.25)
			end
		end
		play()
	end)
end

local function onBeam(raw: unknown)
	if typeof(raw) ~= "table" then
		return
	end
	local event = raw :: any
	if typeof(event.rarity) ~= "string" or typeof(event.userId) ~= "number" then
		return
	end
	local delay = if typeof(event.delay) == "number" and event.delay == event.delay
		then math.clamp(event.delay, 0, 10)
		else 0
	if event.diamond == true then
		local target: any = if typeof(event.at) == "Vector3" then event.at else Players:GetPlayerByUserId(event.userId)
		if target ~= nil then
			call("RarityBeam.Show", RarityBeam.Show, target, event.rarity, true, delay)
		end
		return
	end
	local opener = Players:GetPlayerByUserId(event.userId)
	if opener ~= nil and opener ~= Players.LocalPlayer then
		call("RarityBeam.Show", RarityBeam.Show, opener, event.rarity, false, delay)
	end
end

local function send(kind: string, count: number)
	if not active or not CHEST_KINDS[kind] then
		return
	end
	local n = math.clamp(math.floor(count), 1, Chest.MaxOpenBatch)
	Net.FireServer(Network.Names.ChestOpenKind, kind, n)
end

-- Chances par objet (CHANCES_PAR_OBJET.md) : intention ChestOddsRequest(genre) ; le serveur répond par ChestOdds
-- (Types/Chest.OddsView), puis la renvoie de lui-même quand la pitié, le chocolat ou PolicyService changent.
local ODDS_KINDS: { [string]: boolean } = { IceEpic = true, IceKey = true }
for kind in CHEST_KINDS do
	ODDS_KINDS[kind] = true
end

local function requestOdds(kind: string)
	if not active or not ODDS_KINDS[kind] then
		return
	end
	Net.FireServer(Network.Names.ChestOddsRequest, kind)
end

local function onOdds(view: unknown)
	if typeof(view) ~= "table" or typeof((view :: any).kind) ~= "string" then
		return
	end
	call("ChestPicker.SetOdds", ChestPicker.SetOdds, view)
end

-- ===== Achat (DEC-123) =====

function ChestController.GetPrices(): { [string]: number }?
	return prices
end

function ChestController.IsRestricted(): boolean
	return restricted
end

function ChestController.Buy(kind: string): boolean
	-- Seuls les cas sûrs sont filtrés ici (coffres éteints, genre inconnu, réponse attendue) ; région, mise en vente et
	-- solde sont décidés par le serveur (réponse BuyResult), jamais devinés d'un état peut-être en retard.
	if not active or not CHEST_KINDS[kind] then
		return false
	end
	local now = os.clock()
	if now < buyPendingUntil or not ChestBuyRules.GapOk(lastBuySentAt, now) then
		return false
	end
	buyPendingUntil = now + BUY_WAIT
	lastBuySentAt = now
	Net.FireServer(Network.Names.ChestBuy, kind)
	return true
end

local function onActionResult(result: unknown)
	if typeof(result) ~= "table" or (result :: any).action ~= "ChestBuy" then
		return
	end
	buyPendingUntil = 0
	call("ChestPicker.OnBuyResult", ChestPicker.OnBuyResult, result)
	ChestController.BuyResult:Fire(result :: any)
end

-- Bouton d'achat du menu (UI/ChestPicker) : intention envoyée, ou refus local rendu tout de suite au menu (sinon il
-- attendrait une réponse qui ne viendra pas).
local function buyFromPicker(kind: string)
	if ChestController.Buy(kind) then
		return
	end
	local now = os.clock()
	local busy = now < buyPendingUntil or not ChestBuyRules.GapOk(lastBuySentAt, now)
	local err = if not active then "NotLoaded" elseif busy then "Busy" else "Invalid"
	call(
		"ChestPicker.OnBuyResult",
		ChestPicker.OnBuyResult,
		{ action = "ChestBuy", ok = false, error = err, chest = kind }
	)
end

function ChestController.Init() end

function ChestController.Start()
	call("ChestPicker.SetHandler", ChestPicker.SetHandler, send)
	call("ChestPicker.SetOddsRequest", ChestPicker.SetOddsRequest, requestOdds)
	call("ChestPicker.SetBuyHandler", ChestPicker.SetBuyHandler, buyFromPicker)
	call("ChestOpening.SetArena", function() -- DEC-133 (ajout ui-ux) : arène 3D pour un seul coffre
		ChestOpening.SetArena(require(script.Parent:WaitForChild("ChestArenaController")) :: any)
	end)
	Net.OnClientEvent(Network.Names.ChestOdds, onOdds)
	Net.OnClientEvent(Network.Names.ChestState, onState)
	Net.OnClientEvent(Network.Names.ChestResult, onResult)
	Net.OnClientEvent(Network.Names.RarityBeam, onBeam)
	Net.OnClientEvent(Network.Names.ActionResult, onActionResult)
	applySettings(SettingsController.Get())
	SettingsController.Changed:Connect(applySettings)
end

return ChestController
