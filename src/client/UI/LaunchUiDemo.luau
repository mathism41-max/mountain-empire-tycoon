--!strict
-- LaunchUiDemo : démonstration des écrans du lancement (boutique Robux, célébration du pack, quêtes du jour) avec des données FACTICES, pour le Play du Studio Director avant que le Lead branche la logique. Propriétaire : ui-ux.
-- Rien n'est envoyé au serveur, rien n'est acheté : les rappels se contentent d'imiter les réponses (achat « fini »
-- après 1,5 s, quête réclamée après 0,6 s). À NE PAS appeler en jeu publié (aucun accroche dans le code du jeu).
--
-- Usage en Play dans Studio : onglet Test > passer la barre de commandes en « Client », puis par exemple
--   require(game.Players.LocalPlayer.PlayerScripts.Client.UI.LaunchUiDemo).Shop()
--   ...LaunchUiDemo).ShopOwned()      -- VIP et ×2 possédés, pack acheté (tampons)
--   ...LaunchUiDemo).ShopNoPrice()    -- prix pas encore lus (« Acheter »), pack seul
--   ...LaunchUiDemo).ShopEmpty()      -- tout éteint (vitrine vide, « Fermer » choisi)
--   ...LaunchUiDemo).Celebration()
--   ...LaunchUiDemo).Quests()         -- 4 quêtes : une à réclamer, une reçue, deux en cours
--   ...LaunchUiDemo).QuestsDone()     -- tout réclamé
--   ...LaunchUiDemo).QuestsEmpty()
--   ...LaunchUiDemo).Odds()           -- « Détails » d'un coffre alpin : garantie 6 / 10, 2 tasses de chocolat,
--                                     --   doublons ; au bout de 4 s, une tasse finit (mise à jour en direct)
--   ...LaunchUiDemo).OddsRestricted() -- joueur restreint (message à la place de « Acheter »), garantie active
--   ...LaunchUiDemo).OddsPicker()     -- menu des coffres réel avec le bouton « Détails » (Carré) et des chances factices
--   ...LaunchUiDemo).HideAll()
--   ...LaunchUiDemo).Boot()            -- séquence au démarrage d'un NOUVEAU joueur : avertissement, chargement, noir
--   ...LaunchUiDemo).BootReturning()   -- joueur qui revient : chargement, carte de la station, « Nouveautés », « Jouer »
--   ...LaunchUiDemo).BootNoWarning()   -- joueur qui revient et a déjà vu l'avertissement
--   ...LaunchUiDemo).News()            -- page « Nouveautés » (section Nouveau) ; .NewsSoon(), .NewsSecrets()
-- (Boot* : progression imitée, aucun « déjà vu » envoyé, aucun réglage changé, caméra non touchée.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Catalog"))

local ChestOddsView = require(script.Parent:WaitForChild("ChestOddsView"))
local ChestPicker = require(script.Parent:WaitForChild("ChestPicker"))
local BootScreen = require(script.Parent:WaitForChild("BootScreen"))
local DailyQuestsView = require(script.Parent:WaitForChild("DailyQuestsView"))
local NewsPage = require(script.Parent:WaitForChild("NewsPage"))
local PackCelebration = require(script.Parent:WaitForChild("PackCelebration"))
local RobuxShopView = require(script.Parent:WaitForChild("RobuxShopView"))

local LaunchUiDemo = {}

local function serverNow(): number
	local ok, value = pcall(function(): number
		return Workspace:GetServerTimeNow()
	end)
	return if ok then value else os.time()
end

-- ===== Boutique =====

local shopModel: any = nil

local function shopCallbacks()
	return {
		onBuy = function(id: string)
			print(`[LaunchUiDemo] onBuy({id}) : achat imité dans 1,5 s`)
			task.delay(1.5, function()
				for _, offer in shopModel.offers do
					if offer.id == id then
						offer.owned = true
					end
				end
				RobuxShopView.SetPending(nil)
				RobuxShopView.Update(shopModel)
				if id == "Pack" then
					RobuxShopView.Hide()
					PackCelebration.Play()
				end
			end)
		end,
		onClose = function()
			print("[LaunchUiDemo] onClose (boutique)")
		end,
	}
end

function LaunchUiDemo.Shop()
	shopModel = {
		offers = {
			{
				id = "Pack",
				owned = false,
				available = true,
				priceRobux = 99,
				endsAt = serverNow() + 23 * 3600 + 41 * 60,
			},
			{ id = "Vip", owned = false, available = true, priceRobux = 249 },
			{ id = "X2", owned = false, available = true, priceRobux = 1200 },
		},
	}
	RobuxShopView.Show(shopModel, shopCallbacks())
end

function LaunchUiDemo.ShopOwned()
	shopModel = {
		offers = {
			{ id = "Pack", owned = true, available = false, endsAt = serverNow() + 3 * 3600 },
			{ id = "Vip", owned = true, available = true, priceRobux = 249 },
			{ id = "X2", owned = true, available = true, priceRobux = 1200 },
		},
	}
	RobuxShopView.Show(shopModel, shopCallbacks())
end

function LaunchUiDemo.ShopNoPrice()
	shopModel = {
		offers = {
			{ id = "Pack", owned = false, available = true, endsAt = serverNow() + 90 },
			{ id = "Vip", owned = false, available = false },
			{ id = "X2", owned = false, available = false },
		},
	}
	RobuxShopView.Show(shopModel, shopCallbacks())
end

function LaunchUiDemo.ShopEmpty()
	shopModel = {
		offers = {
			{ id = "Pack", owned = false, available = false },
			{ id = "Vip", owned = false, available = false },
			{ id = "X2", owned = false, available = false },
		},
	}
	RobuxShopView.Show(shopModel, shopCallbacks())
end

-- ===== Célébration =====

function LaunchUiDemo.Celebration()
	PackCelebration.Play()
end

-- ===== Quêtes du jour =====

local questModel: any = nil

local function questCallbacks()
	return {
		onClaim = function(id: string)
			print(`[LaunchUiDemo] onClaim({id}) : réclamation imitée dans 0,6 s`)
			task.delay(0.6, function()
				for _, quest in questModel.daily do
					if quest.id == id then
						quest.claimed = true
					end
				end
				DailyQuestsView.Update(questModel)
			end)
		end,
		onClose = function()
			print("[LaunchUiDemo] onClose (quêtes)")
		end,
		onOpenStory = function()
			print("[LaunchUiDemo] onOpenStory : le Lead ouvrirait StoryJournal ici")
		end,
	}
end

function LaunchUiDemo.Quests()
	questModel = {
		resetsAt = serverNow() + 5 * 3600 + 12 * 60,
		daily = {
			{
				id = "d1",
				titleKey = "QJ01",
				progress = 150,
				goal = 150,
				rewardText = "10 éclats · XP",
				done = true,
				claimed = false,
			},
			{
				id = "d2",
				titleKey = "QJ02",
				progress = 30,
				goal = 30,
				rewardText = "10 éclats · XP",
				done = true,
				claimed = true,
			},
			{
				id = "d3",
				titleKey = "QJ10",
				progress = 23,
				goal = 50,
				rewardText = "25 éclats · XP",
				done = false,
				claimed = false,
			},
			{
				id = "d4",
				titleKey = "QJ20",
				progress = 412_000,
				goal = 1_250_000,
				rewardText = "1 coffre en pin · XP",
				done = false,
				claimed = false,
			},
		},
	}
	DailyQuestsView.Show(questModel, questCallbacks())
end

function LaunchUiDemo.QuestsDone()
	questModel = {
		resetsAt = serverNow() + 47 * 60,
		daily = {
			{ id = "d1", titleKey = "QJ01", progress = 150, goal = 150, done = true, claimed = true },
			{ id = "d2", titleKey = "QJ05", progress = 1, goal = 1, done = true, claimed = true },
			{ id = "d3", titleKey = "QJ19", progress = 1000, goal = 1000, done = true, claimed = true },
		},
	}
	DailyQuestsView.Show(questModel, questCallbacks())
end

function LaunchUiDemo.QuestsEmpty()
	questModel = { resetsAt = serverNow() + 3600, daily = {} }
	DailyQuestsView.Show(questModel, questCallbacks())
end

-- ===== Chances des coffres (« Détails », DEC-118) =====
-- OddsView FACTICE au format du contrat du serveur (docs/ui/COFFRES_CHANCES_UI.md §2), calculée comme
-- CHANCES_PAR_OBJET §2.1 pour un coffre alpin (Commun 55, Rare 30, Épique 11, Légendaire 3,3, Mythique 0,6, Divin
-- 0,1 %) avec 5 Limited à 1 sur 25 000. Objets : Config/Catalog (les vrais Limited de coffre ne sont pas encore au
-- catalogue : ceux des événements servent d'exemple).

local ALPINE_WEIGHTS: { [string]: number } = {
	Common = 55,
	Rare = 30,
	Epic = 11,
	Legendary = 3.3,
	Mythic = 0.6,
	Divine = 0.1,
}
local SHARDS: { [string]: number } = { Common = 5, Rare = 25, Epic = 60, Legendary = 150, Mythic = 400, Divine = 1000 }
local ORDER = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" }
local LIMITED_ONE_IN = 25_000

local function fakeOdds(kind: string, keep: { [string]: boolean }?, pity: any?, luck: any?, restricted: boolean): any
	local byRarity: { [string]: { string } } = {}
	for _, item in Catalog.Items do
		local list = byRarity[item.rarity]
		if list == nil then
			list = {}
			byRarity[item.rarity] = list
		end
		table.insert(list :: { string }, item.id)
	end
	local limited: { string } = {}
	for _, id in byRarity.Limited or {} do
		if #limited < 5 then
			table.insert(limited, id)
		end
	end
	local weightSum = 0
	for _, rarity in ORDER do
		if keep == nil or keep[rarity] then
			weightSum += ALPINE_WEIGHTS[rarity]
		end
	end
	local share = 1 - #limited / LIMITED_ONE_IN
	local rarities = {}
	local owned = 0
	for _, rarity in ORDER do
		local ids = byRarity[rarity] or {}
		if (keep == nil or keep[rarity]) and #ids > 0 then
			local rarityPct = 100 * share * ALPINE_WEIGHTS[rarity] / weightSum
			local items = {}
			for index, id in ids do
				local isOwned = index % 4 == 1 -- un objet sur quatre déjà possédé
				if isOwned then
					owned += 1
				end
				table.insert(items, {
					id = id,
					pct = rarityPct / #ids,
					owned = isOwned,
					shards = if isOwned then SHARDS[rarity] else nil,
				})
			end
			table.insert(rarities, { rarity = rarity, pct = rarityPct, items = items })
		end
	end
	if #limited > 0 then
		local items = {}
		for _, id in limited do
			table.insert(items, { id = id, pct = 100 / LIMITED_ONE_IN, owned = false })
		end
		table.insert(rarities, { rarity = "Limited", pct = 100 * #limited / LIMITED_ONE_IN, items = items })
	end
	return {
		kind = kind,
		total = 100,
		rounded = true,
		rarities = rarities,
		pity = pity,
		luck = luck,
		restricted = restricted,
	}
end

local NOTES = { "Givré : 3\u{00A0}%", "Diamant givré : 0,15\u{00A0}% des Légendaires ou mieux" }

function LaunchUiDemo.Odds()
	local pity = { opens = 6, threshold = 10, guarantee = "Epic" }
	ChestOddsView.Open(fakeOdds("Alpine", nil, pity, { cups = 2, bonusPct = 50 }, false), {
		kind = "Alpine",
		notes = NOTES,
		onBack = function()
			print("[LaunchUiDemo] onBack (Détails)")
		end,
	})
	task.delay(4, function()
		print("[LaunchUiDemo] une tasse de chocolat finit : mise à jour en direct")
		ChestOddsView.Update(fakeOdds("Alpine", nil, pity, { cups = 1, bonusPct = 25 }, false))
	end)
end

function LaunchUiDemo.OddsRestricted()
	-- 10e coffre alpin sans Épique ou mieux : la table garantie (Commun et Rare retirés), CHANCES_PAR_OBJET §4.
	local keep = { Epic = true, Legendary = true, Mythic = true, Divine = true }
	local pity = { opens = 9, threshold = 10, guarantee = "Epic" }
	ChestOddsView.Open(fakeOdds("Alpine", keep, pity, nil, true), {
		kind = "Alpine",
		notes = NOTES,
		buyText = "Acheter · 150 000 €", -- DEC-126 (×100)
		onBuy = function()
			print("[LaunchUiDemo] onBuy : NE DOIT PAS arriver pour un joueur restreint")
		end,
		onBack = function()
			print("[LaunchUiDemo] onBack (Détails, restreint)")
		end,
	})
end

function LaunchUiDemo.OddsPicker()
	ChestPicker.Init({})
	ChestPicker.SetData({
		stock = { Alpine = 3, Glow = 1 },
		frost = 0.03,
		diamond = 1 / 667,
		secretOneIn = { Alpine = 9_300, Glow = 3_600 },
	})
	ChestPicker.SetHandler(function(kind: string, count: number)
		print(`[LaunchUiDemo] ouvrir {count} × {kind} (imité, rien n'est envoyé)`)
	end)
	ChestPicker.SetOddsRequest(function(kind: string)
		print(`[LaunchUiDemo] chances demandées : {kind} (réponse imitée dans 0,5 s)`)
		task.delay(0.5, function()
			ChestPicker.SetOdds(fakeOdds(kind, nil, { opens = 3, threshold = 10, guarantee = "Epic" }, nil, false))
		end)
	end)
	ChestPicker.Open()
end

function LaunchUiDemo.HideAll()
	RobuxShopView.Hide()
	DailyQuestsView.Hide()
	PackCelebration.Stop()
	ChestOddsView.Close()
	ChestPicker.Close()
	NewsPage.Close()
	task.spawn(BootScreen.Release)
end

-- ===== Séquence au démarrage (docs/ui/DEMARRAGE.md) =====

function LaunchUiDemo.Boot()
	task.spawn(BootScreen.Preview, "First", true)
end

function LaunchUiDemo.BootReturning()
	task.spawn(BootScreen.Preview, "Return", true)
end

function LaunchUiDemo.BootNoWarning()
	task.spawn(BootScreen.Preview, "Return", false)
end

-- ===== Page « Nouveautés » (docs/ui/DEMARRAGE.md §8) =====

function LaunchUiDemo.News()
	NewsPage.Open({ section = "New" })
end

function LaunchUiDemo.NewsSoon()
	NewsPage.Open({ section = "Soon" })
end

function LaunchUiDemo.NewsSecrets()
	NewsPage.Open({ section = "Secrets" })
end

return LaunchUiDemo
