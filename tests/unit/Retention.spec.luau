--!strict
-- Retention.spec : règles pures de l'audit « revenir, acheter » (DEC-148 point 3) : A1 notifications (moment de la proposition, heure d'envoi, un par 24 h, valeurs du store des envois prévus), A3 caisse hors ligne, A6 classement de la semaine (semaine du samedi, score de la semaine, stores), A7 groupe Roblox (invitation, liste des groupes), A8 tests A/B (bornes) et événements, champ de sauvegarde `reach`, Remote CommunityAck. Propriétaire : lead-luau-developer.
-- Les services (CommunityService, LeaderboardService, OfflineService, ExperimentService, TelemetryService) se vérifient
-- en Play avec MET_Debug (Community, CommunityTest, CommunityPoll, LeaderboardsOn, LeaderboardsWeekBase, Experiments).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Analytics = require(Shared.Config.Analytics)
local Community = require(Shared.Config.Community)
local CommunityRules = require(Shared.Utilities.CommunityRules)
local Deployment = require(Shared.Config.Deployment)
local ExperimentRules = require(Shared.Utilities.ExperimentRules)
local Experiments = require(Shared.Config.Experiments)
local Features = require(Shared.Config.Features)
local LeaderboardRules = require(Shared.Utilities.LeaderboardRules)
local Leaderboards = require(Shared.Config.Leaderboards)
local Network = require(Shared.Types.Network)
local OfflineRules = require(Shared.Utilities.OfflineRules)
local PlayerData = require(Shared.Types.PlayerData)
local TestKit = require(script.Parent.TestKit)

local Equal, Nil, True = TestKit.Equal, TestKit.Nil, TestKit.True

local F = CommunityRules.Flags
local HOUR = 3600
local DAY = 86400
local NAN = 0 / 0

-- Samedi 12 décembre 2026, 16:00:00 UTC (vérifié : 2026-12-12 est un samedi).
local SATURDAY_16H = 1_797_091_200

return function(test: TestKit.TestFn)
	-- ===== Interrupteurs et paramètres =====

	test(
		"interrupteurs : chaque nouveauté a son drapeau ; tests A/B éteints ; groupe et texte de notification vides",
		function()
			Equal(typeof(Features.Notifications), "boolean")
			Equal(typeof(Features.GroupGift), "boolean")
			Equal(typeof(Features.WeeklyLeaderboard), "boolean")
			Equal(typeof(Features.OfflineBox), "boolean")
			Equal(typeof(Features.GiftAnalytics), "boolean")
			Equal(Features.Experiments, false, "tests A/B éteints par défaut (A8)")
			Equal(Community.Group.GroupId, 0, "id du groupe : à renseigner par le créateur")
			Equal(Community.Notifications.MessageId, "", "texte de notification : à créer dans le Creator Hub")
			Equal(Community.Group.InviteAfterPlaySeconds, 20 * 60, "invitation après 20 min de jeu")
			True(Community.Notifications.MinGapSeconds >= DAY, "au plus une notification par jour")
			Equal(Leaderboards.Weekly.ResetWeekday, 6, "remise à zéro le samedi")
		end
	)

	-- ===== Drapeaux et champ `reach` =====

	test("drapeaux : Has / With, valeurs illisibles -> 0", function()
		local flags = CommunityRules.With(0, F.NotifAsked)
		True(CommunityRules.Has(flags, F.NotifAsked))
		True(not CommunityRules.Has(flags, F.GroupGift))
		flags = CommunityRules.With(flags, F.GroupGift)
		Equal(flags, 5)
		True(not CommunityRules.Has(NAN, F.NotifAsked), "NaN")
		Equal(CommunityRules.With(NAN, F.GroupInvited), F.GroupInvited)
		Equal(CommunityRules.With(99, F.NotifAsked), 7, "borné à 7")
	end)

	test("reach : rien à écrire par défaut ; aller-retour ; valeurs invalides comptées et remises à 0", function()
		Nil(CommunityRules.Encode(CommunityRules.Defaults()), "profil neuf : aucun octet")
		Nil(CommunityRules.Encode(nil))
		local reach = CommunityRules.Defaults()
		reach.flags = 3
		reach.notifSent = 1_797_000_000
		reach.week = 2971
		reach.weekEuros = 12_500
		local encoded = CommunityRules.Encode(reach) :: { [string]: number }
		Equal(encoded.f, 3)
		Equal(encoded.s, 1_797_000_000)
		Equal(encoded.w, 2971)
		Equal(encoded.e, 12_500)
		Nil(encoded.k, "valeur nulle non écrite")
		local back, fixes = CommunityRules.Decode(encoded)
		Equal(fixes, 0)
		Equal(back.flags, 3)
		Equal(back.weekEuros, 12_500)
		Equal(back.weekSkiers, 0)
		local _, none = CommunityRules.Decode(nil)
		Equal(none, 0, "absent : défauts sans correction")
		local bad, badFixes = CommunityRules.Decode({ f = 99, s = -1, w = 1.5, e = "x", k = NAN })
		Equal(badFixes, 5)
		Equal(bad.flags, 0)
		Equal(bad.notifSent, 0)
		local _, notTable = CommunityRules.Decode("abc")
		Equal(notTable, 1)
	end)

	test("sauvegarde : profil neuf avec `reach` par défaut, aller-retour Encode / Reconcile", function()
		local now = 1_797_000_000
		local data = PlayerData.Default(now)
		Equal(data.reach.flags, 0)
		data.reach.flags = F.GroupGift
		data.reach.notifSent = now
		data.reach.weekSkiers = 42
		local encoded = HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(data))) :: any
		True(typeof(encoded.rc) == "table", "clé disque rc écrite")
		local back, err = PlayerData.Migrate(encoded, now)
		Nil(err)
		local loaded = back :: PlayerData.PlayerData
		Equal(loaded.reach.flags, F.GroupGift, "drapeau relu")
		Equal(loaded.reach.notifSent, now)
		Equal(loaded.reach.weekSkiers, 42)
		local fresh = PlayerData.Default(now)
		Nil((PlayerData.Encode(fresh) :: any).rc, "profil neuf : pas de clé rc")
	end)

	-- ===== Remote CommunityAck =====

	test("CommunityAck : ToServer, débit bas, liste fermée, nombre EXACT d'arguments", function()
		local spec = Network.Remotes.CommunityAck
		Equal(spec.direction, "ToServer")
		True(spec.rateLimit ~= nil and spec.rateLimit.capacity <= 4, "débit bas")
		True(CommunityRules.ValidAck("NotifShown"))
		True(CommunityRules.ValidAck("NotifUnavailable"))
		True(CommunityRules.ValidAck("GroupShown"))
		True(CommunityRules.ValidAck("GroupJoined"))
		True(not CommunityRules.ValidAck("GroupGift"), "mot hors liste")
		True(not CommunityRules.ValidAck(), "aucun argument")
		True(not CommunityRules.ValidAck("GroupJoined", 123), "argument en trop")
		True(not CommunityRules.ValidAck(1), "nombre")
		True(not CommunityRules.ValidAck({}), "table")
	end)

	-- ===== A1 : proposition et envoi =====

	test("A1 : proposition seulement APRÈS le 1er cadeau ouvert, une fois, texte de notification prêt", function()
		local base = { on = true, ready = true, flags = 0, giftsOpened = 1 }
		True(CommunityRules.NotifPromptDue(base))
		True(
			not CommunityRules.NotifPromptDue({ on = true, ready = true, flags = 0, giftsOpened = 0 }),
			"jamais au début"
		)
		True(not CommunityRules.NotifPromptDue({ on = true, ready = true, flags = 0, giftsOpened = nil }), "inconnu")
		True(
			not CommunityRules.NotifPromptDue({ on = true, ready = true, flags = F.NotifAsked, giftsOpened = 3 }),
			"déjà"
		)
		True(not CommunityRules.NotifPromptDue({ on = false, ready = true, flags = 0, giftsOpened = 3 }), "éteint")
		True(
			not CommunityRules.NotifPromptDue({ on = true, ready = false, flags = 0, giftsOpened = 3 }),
			"pas de texte"
		)
		True(not CommunityRules.NotifPromptDue({ on = true, ready = true, flags = 0, giftsOpened = NAN }), "NaN")
	end)

	test("A1 : heure d'envoi = max(cadeau prêt, départ + 4 h, dernier envoi + 24 h)", function()
		local left = 1_797_000_000
		local away, gap = 4 * HOUR, DAY
		Equal(CommunityRules.DueAt(nil, left, 0, away, gap), left + away, "cadeau déjà prêt")
		Equal(CommunityRules.DueAt(left + 10 * HOUR, left, 0, away, gap), left + 10 * HOUR, "cadeau prêt plus tard")
		Equal(
			CommunityRules.DueAt(left + HOUR, left, 0, away, gap),
			left + away,
			"jamais moins de 4 h après le départ"
		)
		Equal(CommunityRules.DueAt(nil, left, left - HOUR, away, gap), left - HOUR + DAY, "un par 24 h")
		Equal(CommunityRules.DueAt(NAN, left, NAN, away, gap), left + away, "valeurs illisibles ignorées")
	end)

	test("A1 : codage du store (heure × 1000 + cadeau), lecture, borne de la requête", function()
		local due = 1_797_100_000
		local value = CommunityRules.EncodeDue(due, 4)
		Equal(value, due * 1000 + 4)
		True(value < 2 ^ 53, "entier exact")
		local at, day = CommunityRules.DecodeDue(value)
		Equal(at, due)
		Equal(day, 4)
		Equal(select(2, CommunityRules.DecodeDue(CommunityRules.EncodeDue(due, 5000))), 999, "cadeau borné à 999")
		Equal(select(2, CommunityRules.DecodeDue(CommunityRules.EncodeDue(due, 0))), 1, "cadeau au moins 1")
		Nil(CommunityRules.DecodeDue(-due), "négatif = déjà envoyé")
		Nil(CommunityRules.DecodeDue(0))
		Nil(CommunityRules.DecodeDue(due * 1000), "cadeau 0 : illisible")
		Nil(CommunityRules.DecodeDue("x"))
		True(CommunityRules.QueryMax(due) >= value, "dû à l'heure dite")
		True(CommunityRules.QueryMax(due - 1) < value, "pas dû une seconde avant")
	end)

	test("A1 : départ, arrivée, réservation (un seul serveur), envoi pas trop en retard", function()
		local due = 1_797_100_000
		-- Départ : rien avant -> envoi prévu ; dernier envoi il y a 2 h -> repoussé à +24 h.
		Equal(CommunityRules.ScheduleValue(nil, due, 3, DAY), due * 1000 + 3)
		local sentAt = due - 2 * HOUR
		Equal(CommunityRules.ScheduleValue(-sentAt, due, 3, DAY), (sentAt + DAY) * 1000 + 3)
		Equal(CommunityRules.ScheduleValue(-(due - 2 * DAY), due, 3, DAY), due * 1000 + 3, "envoi ancien : sans effet")
		-- Arrivée : envoi prévu annulé ; dernier envoi relu (sans écrire).
		local cancel, seen = CommunityRules.CancelValue(due * 1000 + 3)
		Equal(cancel, 0)
		Nil(seen)
		local keep, last = CommunityRules.CancelValue(-sentAt)
		Nil(keep, "rien à écrire")
		Equal(last, sentAt)
		Nil((CommunityRules.CancelValue(nil)))
		-- Réservation : seul celui qui voit la valeur attendue gagne.
		local expected = due * 1000 + 3
		Equal(CommunityRules.ClaimValue(expected, expected, due + 5), -(due + 5))
		Nil(CommunityRules.ClaimValue(-(due + 1), expected, due + 5), "déjà pris par un autre serveur")
		Nil(CommunityRules.ClaimValue(0, expected, due + 5), "joueur revenu")
		True(CommunityRules.Sendable(due, due + 60, 3 * DAY))
		True(not CommunityRules.Sendable(due, due - 1, 3 * DAY), "pas encore dû")
		True(not CommunityRules.Sendable(due, due + 4 * DAY, 3 * DAY), "trop tard : abandonné")
	end)

	-- ===== A3 : caisse hors ligne =====

	test("A3 : temps de remplissage de la caisse ; caisse pleine au retour", function()
		Equal(OfflineRules.BoxSeconds(true, true, 500, 3 * HOUR), 3 * HOUR)
		Equal(OfflineRules.BoxSeconds(false, true, 500, 3 * HOUR), 0, "avant le carnet")
		Equal(OfflineRules.BoxSeconds(true, false, 500, 3 * HOUR), 0, "station fermée")
		Equal(OfflineRules.BoxSeconds(true, true, 0, 3 * HOUR), 0, "sans référence")
		Equal(OfflineRules.BoxSeconds(true, true, NAN, 3 * HOUR), 0, "NaN")
		local paid = {
			outcome = "Paid",
			cents = 1000,
			seconds = 3 * HOUR,
			absenceSeconds = 5 * HOUR,
			ratePct = 15,
			capped = false,
		} :: any
		True(OfflineRules.BoxFull(paid, 3 * HOUR))
		paid.absenceSeconds = HOUR
		True(not OfflineRules.BoxFull(paid, 3 * HOUR), "partie seulement 1 h")
		paid.absenceSeconds = 5 * HOUR
		paid.outcome = "TooShort"
		True(not OfflineRules.BoxFull(paid, 3 * HOUR), "rien versé")
	end)

	-- ===== A6 : classement de la semaine =====

	test("A6 : semaine du samedi 16 h UTC ; seconde d'avant = semaine précédente ; fin de semaine", function()
		local wd, h = Leaderboards.Weekly.ResetWeekday, Leaderboards.Weekly.ResetHourUtc
		Equal(h, 16)
		local index = LeaderboardRules.WeekIndex(SATURDAY_16H, wd, h)
		Equal(index, 2971)
		Equal(LeaderboardRules.WeekIndex(SATURDAY_16H - 1, wd, h), 2970)
		Equal(LeaderboardRules.WeekIndex(SATURDAY_16H + 7 * DAY - 1, wd, h), 2971)
		Equal(LeaderboardRules.WeekStartsAt(index, wd, h), SATURDAY_16H)
		Equal(LeaderboardRules.WeekResetsAt(SATURDAY_16H + DAY, wd, h), SATURDAY_16H + 7 * DAY)
		Equal(LeaderboardRules.WeekResetsAt(SATURDAY_16H - 1, wd, h), SATURDAY_16H)
		-- os.date (UTC) confirme : samedi.
		Equal((os.date("!*t", SATURDAY_16H) :: any).wday, 7, "samedi (wday Lua : 1 = dimanche)")
	end)

	test("A6 : score de la semaine = valeur à vie - base, jamais négatif", function()
		Equal(LeaderboardRules.WeeklyValue(12_500, 10_000), 2500)
		Equal(LeaderboardRules.WeeklyValue(9000, 10_000), 0, "base plus haute (profil restauré) : 0")
		Equal(LeaderboardRules.WeeklyValue(12_500, nil), 12_500, "base illisible : 0")
		Nil(LeaderboardRules.WeeklyValue(NAN, 0), "valeur illisible")
	end)

	test("A6 : stores de la semaine : _DEV en test, sans suffixe en production, rien sinon ; clés UserId", function()
		local prefix = Leaderboards.Weekly.WeekStorePrefix
		Equal(
			LeaderboardRules.WeekStoreName(prefix, "Wealth", 2971, "Dev", Deployment.DevSuffix),
			`{prefix}Wealth_2971{Deployment.DevSuffix}`
		)
		Equal(LeaderboardRules.WeekStoreName(prefix, "Skiers", 2971, "Production", "_DEV"), `{prefix}Skiers_2971`)
		Nil(LeaderboardRules.WeekStoreName(prefix, "Wealth", 2971, "Memory", "_DEV"))
		Nil(LeaderboardRules.WeekStoreName(prefix, "Wealth", 2971, "None", "_DEV"))
		Equal(Deployment.DevSuffix, "_DEV")
		Equal(LeaderboardRules.Key(123), "player_123", "clé = UserId (droit à l'oubli)")
		-- Budget (6 joueurs) : classements à vie + semaine, écritures triées <= moitié du budget par minute.
		local boards = #LeaderboardRules.PublicCategories(Leaderboards.Categories) + #Leaderboards.Weekly.Categories
		local perMinute = 6 * boards * 60 / Leaderboards.WriteIntervalSeconds
		True(perMinute <= (30 + 5 * 6) / 2, `écritures {perMinute}/min`)
		for _, category in Leaderboards.Weekly.Categories do
			True(category == "Wealth" or category == "Skiers", "catégories de la semaine")
		end
	end)

	-- ===== A7 : groupe Roblox =====

	test("A7 : invitation une fois, après 20 min, seulement si NON membre (vérifié), groupe renseigné", function()
		-- `cleared` : champs mis à nil. Un `{ member = nil }` passé dans `overrides` serait une table VIDE (Luau ne garde
		-- pas les clés nil) et ne changerait rien : faux échec vu en Play le 2026-12-11 (QA).
		local function due(overrides: { [string]: any }, cleared: { string }?): boolean
			local input: any = {
				on = true,
				groupId = 12345,
				flags = 0,
				playSeconds = 1200,
				member = false,
				afterSeconds = 1200,
			}
			for key, value in overrides do
				input[key] = value
			end
			for _, key in cleared or {} do
				input[key] = nil
			end
			return CommunityRules.GroupInviteDue(input)
		end
		True(due({}))
		True(not due({ playSeconds = 1199 }), "pas encore 20 min")
		True(not due({ groupId = 0 }), "groupe vide (Config)")
		True(not due({ flags = F.GroupInvited }), "déjà invité")
		True(not due({ flags = F.GroupGift }), "titre déjà donné")
		True(not due({ member = true }), "déjà membre")
		True(not due({}, { "member" }), "appartenance pas encore vérifiée")
		True(not due({ on = false }), "éteint")
		True(not due({}, { "playSeconds" }), "temps inconnu")
	end)

	test("A7 : liste des groupes (GetGroupsAsync) : entrée Id, entrées illisibles ignorées", function()
		True(CommunityRules.InGroupList({ { Id = 1 }, { Id = 12345, Name = "x" } }, 12345))
		True(not CommunityRules.InGroupList({ { Id = 1 } }, 12345))
		True(not CommunityRules.InGroupList({ "x", 12345 }, 12345))
		True(not CommunityRules.InGroupList(nil, 12345))
		True(not CommunityRules.InGroupList({ { Id = 0 } }, 0), "groupe 0 : jamais")
	end)

	-- ===== A8 : tests A/B et événements =====

	test("A8 : clé de test A/B acceptée seulement au bon type et dans les bornes", function()
		local cap = Experiments.Specs.ChestDailyCap
		True(cap ~= nil)
		local v, remote = ExperimentRules.Pick(cap, 5, 3)
		Equal(v, 5)
		True(remote)
		Equal((ExperimentRules.Pick(cap, 5.7, 3)), 5, "entier")
		local low, lowRemote = ExperimentRules.Pick(cap, 0, 3)
		Equal(low, 3, "sous la borne : repli")
		True(not lowRemote)
		Equal((ExperimentRules.Pick(cap, 1000, 3)), 3, "au-dessus : repli")
		Equal((ExperimentRules.Pick(cap, "5", 3)), 3, "texte : repli")
		Equal((ExperimentRules.Pick(cap, NAN, 3)), 3, "NaN : repli")
		Equal((ExperimentRules.Pick(cap, nil, 3)), 3, "absente : repli")
		local flag = Experiments.Specs.NotifAfterFirstGift
		Equal((ExperimentRules.Pick(flag, false, true)), false)
		Equal((ExperimentRules.Pick(flag, 1, true)), true, "mauvais type : repli")
		Equal(ExperimentRules.Label(5), "5")
		Equal(ExperimentRules.Label(true), "true")
	end)

	test("A8 : événements des cadeaux : liste fermée, noms courts et uniques", function()
		local seen: { [string]: boolean } = {}
		for _, name in Analytics.GiftEvents do
			True(#name > 0 and #name <= 50, name)
			True(not seen[name], `doublon {name}`)
			seen[name] = true
		end
		True(
			seen.DailyGiftOpened and seen.NotifPromptShown and seen.GroupGiftGiven and seen.OfflineReturn,
			"événements"
		)
	end)
end
