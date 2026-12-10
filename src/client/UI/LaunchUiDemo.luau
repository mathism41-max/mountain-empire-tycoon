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
--   ...LaunchUiDemo).HideAll()
--   ...LaunchUiDemo).Boot()            -- séquence au démarrage d'un NOUVEAU joueur : avertissement, chargement, noir
--   ...LaunchUiDemo).BootReturning()   -- joueur qui revient : chargement, carte de la station, « Nouveautés », « Jouer »
--   ...LaunchUiDemo).BootNoWarning()   -- joueur qui revient et a déjà vu l'avertissement
-- (Boot* : progression imitée, aucun « déjà vu » envoyé, aucun réglage changé, caméra non touchée.)

local Workspace = game:GetService("Workspace")

local BootScreen = require(script.Parent:WaitForChild("BootScreen"))
local DailyQuestsView = require(script.Parent:WaitForChild("DailyQuestsView"))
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

function LaunchUiDemo.HideAll()
	RobuxShopView.Hide()
	DailyQuestsView.Hide()
	PackCelebration.Stop()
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

return LaunchUiDemo
