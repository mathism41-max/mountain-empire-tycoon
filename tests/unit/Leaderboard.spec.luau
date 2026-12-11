--!strict
-- Leaderboard.spec : règles pures des classements mondiaux (lot G6, Utilities/LeaderboardRules) : entiers bornés, échelle de l'argent (euros), meilleur score (UpdateAsync), décision d'écriture (intervalle, valeur inchangée, départ), clés, lecture d'une page, tri, budget, noms des stores, catégories publiées, affichage, cache des noms, lignes reçues par le client. Propriétaire : lead-luau-developer.
-- Le service (Services/LeaderboardService : stores, budget réel, Remote) se vérifie en Play avec MET_Debug
-- (LeaderboardsOn, LeaderboardsWrite, LeaderboardsRead, Leaderboards) sur le store _DEV.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Deployment = require(Shared.Config.Deployment)
local LeaderboardRules = require(Shared.Utilities.LeaderboardRules)
local Leaderboards = require(Shared.Config.Leaderboards)
local Network = require(Shared.Types.Network)
local TestKit = require(script.Parent.TestKit)

local Equal, Nil, True = TestKit.Equal, TestKit.Nil, TestKit.True

local NAN = 0 / 0
local INF = math.huge
local MAX = LeaderboardRules.MaxValue

return function(test: TestKit.TestFn)
	test("entiers : arrondi vers le bas, bornes [0, 2^53 - 1], NaN / infini / non-nombre refusés", function()
		Equal(MAX, 2 ^ 53 - 1)
		Equal(LeaderboardRules.Sanitize(12.9), 12)
		Equal(LeaderboardRules.Sanitize(0), 0)
		Equal(LeaderboardRules.Sanitize(-5), 0, "négatif -> 0")
		Equal(LeaderboardRules.Sanitize(2 ^ 60), MAX, "au-delà de 2^53 -> borne")
		Nil(LeaderboardRules.Sanitize(NAN), "NaN")
		Nil(LeaderboardRules.Sanitize(INF), "infini")
		Nil(LeaderboardRules.Sanitize(-INF), "-infini")
		Nil(LeaderboardRules.Sanitize("3"), "chaîne")
		Nil(LeaderboardRules.Sanitize(nil), "nil")
	end)

	test("Wealth : euros entiers = centimes // 100, jamais au-delà de 2^53", function()
		Equal(LeaderboardRules.WealthEuros(1_250_099), 12_500)
		Equal(LeaderboardRules.WealthEuros(99), 0)
		Equal(LeaderboardRules.WealthEuros(-300), 0)
		Equal(LeaderboardRules.WealthEuros(1e14), 1e12, "plafond actuel Limits.MaxCents")
		Equal(LeaderboardRules.WealthEuros(9e15), 9e13, "plafond de la courbe B")
		True((LeaderboardRules.WealthEuros(9e15) :: number) < MAX)
		Equal(LeaderboardRules.WealthEuros(2 ^ 70), MAX, "borne")
		Nil(LeaderboardRules.WealthEuros(NAN))
		Nil(LeaderboardRules.WealthEuros(INF))
	end)

	test(
		"meilleur score : max (ordre décroissant), min pour un chrono ; valeur stockée illisible remplacée",
		function()
			True(LeaderboardRules.Better(false, 11, 10))
			Equal(LeaderboardRules.Better(false, 10, 10), false, "égalité : pas meilleur")
			True(LeaderboardRules.Better(true, 9, 10))
			-- Décroissant
			Nil(LeaderboardRules.KeepBest(false, 100, 90), "plus bas ignoré")
			Nil(LeaderboardRules.KeepBest(false, 100, 100), "égal : aucune écriture")
			Equal(LeaderboardRules.KeepBest(false, 100, 110), 110)
			Equal(LeaderboardRules.KeepBest(false, nil, 5), 5, "clé absente")
			Equal(LeaderboardRules.KeepBest(false, "x", 5), 5, "valeur illisible")
			Equal(LeaderboardRules.KeepBest(false, 1.5, 5), 5, "non entière")
			Equal(LeaderboardRules.KeepBest(false, -3, 0), 0, "négative")
			Equal(LeaderboardRules.KeepBest(false, 10, 12.7), 12, "candidat tronqué")
			Nil(LeaderboardRules.KeepBest(false, 10, NAN), "candidat NaN")
			-- Croissant (chrono)
			Nil(LeaderboardRules.KeepBest(true, 60_000, 61_000), "chrono plus lent ignoré")
			Equal(LeaderboardRules.KeepBest(true, 60_000, 59_000), 59_000)
			Equal(LeaderboardRules.Best(false, 3, 7), 7)
			Equal(LeaderboardRules.Best(true, 3, 7), 3)
			Equal(LeaderboardRules.Best(false, nil, 7), 7)
			Equal(LeaderboardRules.Best(false, 4, nil), 4)
		end
	)

	test("écriture : jamais sans valeur, jamais inchangée, une par intervalle, sans attendre au départ", function()
		local interval = Leaderboards.WriteIntervalSeconds
		local track = LeaderboardRules.NewTrack()
		Equal(LeaderboardRules.NeedsWrite(track, false, 0, interval), false, "aucun relevé")
		track.value = 0
		Equal(LeaderboardRules.NeedsWrite(track, false, 0, interval, true), false, "0 jamais écrit (décroissant)")
		True(LeaderboardRules.NeedsWrite(track, true, 0, interval), "chrono : 0 est une valeur")
		track.value = 50
		True(LeaderboardRules.NeedsWrite(track, false, 0, interval), "première écriture")
		LeaderboardRules.MarkWritten(track, false, 50, nil, 100)
		Equal(track.written, 50)
		Equal(track.writtenAt, 100)
		Equal(LeaderboardRules.NeedsWrite(track, false, 100 + interval, interval), false, "valeur inchangée")
		Equal(
			LeaderboardRules.NeedsWrite(track, false, 100 + interval, interval, true),
			false,
			"inchangée même forcée"
		)
		track.value = 60
		Equal(LeaderboardRules.NeedsWrite(track, false, 100 + interval - 1, interval), false, "intervalle pas écoulé")
		True(LeaderboardRules.NeedsWrite(track, false, 100 + interval, interval), "intervalle écoulé")
		True(LeaderboardRules.NeedsWrite(track, false, 101, interval, true), "départ / fermeture : sans attendre")
		track.value = 40
		Equal(LeaderboardRules.NeedsWrite(track, false, 1e9, interval, true), false, "valeur plus basse : rien")
		-- Le store avait mieux (autre serveur) : on retient la valeur du store, aucune réécriture inutile.
		local other = LeaderboardRules.NewTrack()
		other.value = 70
		LeaderboardRules.MarkWritten(other, false, 70, 90, 5)
		Equal(other.written, 90)
		Equal(LeaderboardRules.NeedsWrite(other, false, 1e9, interval, true), false)
		other.value = 95
		True(LeaderboardRules.NeedsWrite(other, false, 5 + interval, interval))
		-- Valeur du store illisible : la valeur envoyée est retenue.
		LeaderboardRules.MarkWritten(other, false, 95, "?", 500)
		Equal(other.written, 95)
	end)

	test("clés : player_<UserId>, lecture stricte", function()
		Equal(LeaderboardRules.Key(123456), "player_123456")
		Equal(LeaderboardRules.UserIdFromKey(LeaderboardRules.Key(987654321)), 987654321)
		for _, bad in
			{ "123", "player_", "player_-1", "player_0", "player_1.5", "Player_12", "player_12x", 12 } :: { any }
		do
			Nil(LeaderboardRules.UserIdFromKey(bad), tostring(bad))
		end
		Nil(LeaderboardRules.UserIdFromKey("player_" .. string.rep("9", 40)), "trop longue")
	end)

	test("page lue : entrées illisibles et doublons écartés, ordre du store gardé, au plus topSize", function()
		local page = {
			{ key = "player_1", value = 900 },
			{ key = "bad", value = 800 },
			{ key = "player_2", value = 700.5 },
			{ key = "player_3", value = -1 },
			{ key = "player_4", value = NAN },
			{ key = "player_1", value = 600 },
			"x",
			{ key = "player_5", value = 500 },
			{ key = "player_6", value = 400 },
		} :: { any }
		local rows = LeaderboardRules.ParsePage(page, 10)
		Equal(#rows, 3)
		Equal(rows[1].userId, 1)
		Equal(rows[1].value, 900)
		Equal(rows[2].userId, 5)
		Equal(rows[3].userId, 6)
		Equal(#LeaderboardRules.ParsePage(page, 2), 2, "topSize")
		Equal(#LeaderboardRules.ParsePage(nil, 10), 0)
		Equal(#LeaderboardRules.ParsePage("page", 10), 0)
	end)

	test("tri local : valeur puis UserId croissant à égalité, croissant pour un chrono, top borné", function()
		local rows = LeaderboardRules.SortTop({ [30] = 5, [10] = 9, [20] = 9, [40] = 1, [50] = NAN }, false, 3)
		Equal(#rows, 3)
		Equal(rows[1].userId, 10, "égalité : plus petit UserId d'abord")
		Equal(rows[2].userId, 20)
		Equal(rows[3].userId, 30)
		local asc = LeaderboardRules.SortTop({ [1] = 300, [2] = 100, [3] = 200 }, true, 10)
		Equal(asc[1].userId, 2)
		Equal(asc[3].userId, 1)
		Equal(#LeaderboardRules.SortTop({}, false, 10), 0)
	end)

	test("budget : une requête seulement au-dessus de la réserve", function()
		local reserve = Leaderboards.BudgetReserve
		True(reserve >= 1, "réserve pour les sauvegardes")
		True(LeaderboardRules.CanSpend(reserve + 1, reserve))
		Equal(LeaderboardRules.CanSpend(reserve, reserve), false)
		Equal(LeaderboardRules.CanSpend(0, 0), false)
		Equal(LeaderboardRules.CanSpend(NAN, 0), false)
		Equal(LeaderboardRules.CanSpend(nil, 0), false)
	end)

	test("débit : écritures et lectures sous les limites des stores triés (6 joueurs)", function()
		local players = 6
		local published = #LeaderboardRules.PublicCategories(Leaderboards.Categories)
		local writesPerMinute = players * published * 60 / Leaderboards.WriteIntervalSeconds
		True(writesPerMinute <= (30 + 5 * players) / 2, `écritures {writesPerMinute}/min, moitié du budget au plus`)
		local readsPerMinute = published * 60 / Leaderboards.ReadIntervalSeconds
		True(readsPerMinute <= 5 + 2 * 1, `lectures {readsPerMinute}/min (1 joueur)`)
		True(Leaderboards.WriteIntervalSeconds >= 120 and Leaderboards.WriteIntervalSeconds <= 300, "2 à 5 min")
		True(Leaderboards.SampleSeconds < Leaderboards.WriteIntervalSeconds)
		True(Leaderboards.CloseBudgetSeconds < 30, "BindToClose : moins que les 30 s de Roblox")
		Equal(Leaderboards.TopSize, 10)
		True(Leaderboards.MaxNameLookupsPerRead >= Leaderboards.TopSize)
	end)

	test("stores : suffixe _DEV hors production, aucun store en mémoire ni sans données", function()
		Equal(
			LeaderboardRules.StoreName(Leaderboards.StorePrefix, "Wealth", "Dev", Deployment.DevSuffix),
			"MET_Top_Wealth_DEV"
		)
		Equal(
			LeaderboardRules.StoreName(Leaderboards.StorePrefix, "Level", "Production", Deployment.DevSuffix),
			"MET_Top_Level"
		)
		Nil(LeaderboardRules.StoreName(Leaderboards.StorePrefix, "Wealth", "Memory", Deployment.DevSuffix))
		Nil(LeaderboardRules.StoreName(Leaderboards.StorePrefix, "Wealth", "None", Deployment.DevSuffix))
		Nil(LeaderboardRules.StoreName(Leaderboards.StorePrefix, "Wealth", "?", Deployment.DevSuffix))
		Equal(Deployment.DevSuffix, "_DEV")
		Nil(Deployment.ProductionPlaceIds[128183074660709], "le place de test n'est pas la production")
	end)

	test("catégories publiées : Wealth, Skiers, Level ; RaceTime jamais publiée", function()
		local list = LeaderboardRules.PublicCategories(Leaderboards.Categories)
		Equal(#list, 3)
		Equal(list[1].category, "Wealth")
		Equal(list[2].category, "Skiers")
		Equal(list[3].category, "Level")
		for _, spec in list do
			True(spec.category ~= "RaceTime")
		end
		local spec = Network.Remotes.LeaderboardUpdate
		Equal(spec.direction, "ToClient", "aucune Remote client -> serveur de classement")
	end)

	test("affichage : euros au format court pour Wealth, entier groupé sinon", function()
		-- DEC-126 : valeur du store = floor(unités / 100) ; affichage = unités × 100 lues en euros entiers.
		Equal(LeaderboardRules.Display("Wealth", 12_450), "1,24 M €")
		Equal(LeaderboardRules.Display("Wealth", 1_230_000), "123 M €")
		Equal(LeaderboardRules.Display("Wealth", 9_999), "999 K €", "DEC-144 : K dès 1 000 €")
		Equal(LeaderboardRules.Display("Wealth", 0), "0 €")
		Equal(LeaderboardRules.Display("Skiers", 12_450), "12 450")
		Equal(LeaderboardRules.Display("Level", 7), "7")
		Equal(LeaderboardRules.Display("Level", NAN), "0")
	end)

	test("cache des noms : durée de vie, nouvel essai après échec, taille bornée", function()
		local now = 0
		local cache = LeaderboardRules.NewNameCache(3, 100, 10, function()
			return now
		end)
		local name, lookup = cache:Get(1)
		Nil(name)
		True(lookup, "inconnu : à demander")
		cache:Put(1, "Alice")
		name, lookup = cache:Get(1)
		Equal(name, "Alice")
		Equal(lookup, false, "en cache")
		now = 100
		name, lookup = cache:Get(1)
		Equal(name, "Alice", "nom périmé gardé")
		True(lookup, "périmé : à redemander")
		-- Échec sans nom connu : rien, puis nouvel essai après failTtl.
		cache:Fail(2)
		name, lookup = cache:Get(2)
		Nil(name)
		Equal(lookup, false, "pas de nouvel essai tout de suite")
		now = 110
		_, lookup = cache:Get(2)
		True(lookup, "nouvel essai après failTtl")
		-- Échec avec un nom connu : nom gardé, nouvel essai après failTtl.
		cache:Fail(1)
		name, lookup = cache:Get(1)
		Equal(name, "Alice")
		Equal(lookup, false)
		now = 120
		_, lookup = cache:Get(1)
		True(lookup)
		-- Taille bornée : les plus anciennes sortent.
		now = 200
		cache:Put(3, "C")
		now = 201
		cache:Put(4, "D")
		True(cache:Count() <= 3, "au plus 3 noms")
		Equal((cache:Get(4)), "D")
	end)

	test("ligne reçue par le client : forme vérifiée, texte prêt", function()
		local row = LeaderboardRules.RowFromEntry("Wealth", { userId = 42, name = "Bob", value = 12_450, rank = 2 }, 1)
		assert(row ~= nil, "ligne valide")
		Equal(row.rank, 2)
		Equal(row.name, "Bob")
		Equal(row.display, "1,24 M €", "DEC-126 : 12 450 stockés = 1 245 000 €")
		local noRank = LeaderboardRules.RowFromEntry("Skiers", { userId = 42, name = "Bob", value = 3 }, 4)
		Equal(noRank and noRank.rank, 4, "rang absent : position")
		Nil(LeaderboardRules.RowFromEntry("Wealth", { userId = "42", name = "Bob", value = 1 }, 1), "UserId texte")
		Nil(LeaderboardRules.RowFromEntry("Wealth", { userId = 42, name = "Bob", value = 1.5 }, 1), "non entier")
		Nil(LeaderboardRules.RowFromEntry("Wealth", { userId = 42, name = "Bob", value = -1 }, 1), "négatif")
		Nil(LeaderboardRules.RowFromEntry("Wealth", "x", 1))
		local long = LeaderboardRules.RowFromEntry("Level", { userId = 42, name = string.rep("a", 80), value = 1 }, 1)
		Equal(long and long.name, "", "nom trop long -> repli")
	end)
end
