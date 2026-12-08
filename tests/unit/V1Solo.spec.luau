--!strict
-- V1Solo.spec : tests du lot V1-5 (D1, DEC-066, CONTENU_V1 §3.8) : règles pures de « Jouer seul » et du retour sur un serveur public (Utilities/SoloRules) : refus lisibles dans l'ordre (Studio, place non publiée, profil absent, déjà sur ce genre de serveur, demande en cours, minute d'attente), raison -> code d'erreur du contrat, genre de serveur, Remotes sans argument (rien ne vient du client), seau d'une demande par minute, et indicateur de téléportation du hors ligne (une téléportation n'est pas une absence). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. Le service (Services/SoloService : ReserveServer, MarkTeleport, SaveAsync, TeleportAsync,
-- TeleportInitFailed) ne se vérifie que sur la place PUBLIÉE : tests/manual/V1_JOUER_SEUL.md.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local Network = require(Shared.Types.Network)
local OfflineRules = require(Shared.Utilities.OfflineRules)
local SoloRules = require(Shared.Utilities.SoloRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local function ctx(overrides: { [string]: any }?): SoloRules.Context
	local base: any = {
		isStudio = false,
		placeId = 123_456,
		privateServerId = "",
		loaded = true,
		busy = false,
		secondsSinceLast = nil,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: SoloRules.Context
end

return function(test: TestKit.TestFn)
	test("accepté : serveur public, place publiée, profil chargé, aucune demande récente", function()
		local ok, reason = SoloRules.Check("Solo", ctx())
		True(ok)
		Nil(reason)
		True((SoloRules.Check("Solo", ctx({ secondsSinceLast = 61 }))), "après la minute")
		True((SoloRules.Check("Public", ctx({ privateServerId = "abc" }))), "retour public depuis un serveur réservé")
	end)

	test("refus lisibles dans l'ordre : Studio, place non publiée, profil absent", function()
		local ok, reason = SoloRules.Check("Solo", ctx({ isStudio = true }))
		Equal(ok, false)
		Equal(reason, "Studio", "la téléportation n'existe pas dans Studio")
		Equal(select(2, SoloRules.Check("Public", ctx({ isStudio = true }))), "Studio")
		Equal(select(2, SoloRules.Check("Solo", ctx({ isStudio = true, placeId = 0, loaded = false }))), "Studio")
		Equal(select(2, SoloRules.Check("Solo", ctx({ placeId = 0 }))), "Unpublished")
		Equal(select(2, SoloRules.Check("Solo", ctx({ placeId = 0, loaded = false }))), "Unpublished")
		Equal(select(2, SoloRules.Check("Solo", ctx({ loaded = false }))), "NotLoaded")
	end)

	test("déjà sur ce genre de serveur : Jouer seul depuis un serveur réservé, public depuis un public", function()
		Equal(select(2, SoloRules.Check("Solo", ctx({ privateServerId = "abc" }))), "AlreadySolo")
		Equal(select(2, SoloRules.Check("Public", ctx())), "AlreadyPublic")
		Equal(SoloRules.ServerKind(""), "Public")
		Equal(SoloRules.ServerKind("0123abcd"), "Solo")
	end)

	test("une demande à la fois et une minute entre deux demandes acceptées", function()
		Equal(select(2, SoloRules.Check("Solo", ctx({ busy = true }))), "Busy")
		Equal(select(2, SoloRules.Check("Public", ctx({ busy = true, privateServerId = "abc" }))), "Busy")
		Equal(SoloRules.CooldownSeconds, 60)
		Equal(select(2, SoloRules.Check("Solo", ctx({ secondsSinceLast = 0 }))), "Cooldown")
		Equal(select(2, SoloRules.Check("Solo", ctx({ secondsSinceLast = 59.9 }))), "Cooldown")
		True((SoloRules.Check("Solo", ctx({ secondsSinceLast = 60 }))), "exactement une minute : accepté")
		-- Les refus de contexte passent avant la fréquence (message plus utile).
		Equal(select(2, SoloRules.Check("Solo", ctx({ secondsSinceLast = 1, loaded = false }))), "NotLoaded")
		Equal(select(2, SoloRules.Check("Solo", ctx({ secondsSinceLast = 1, busy = true }))), "Busy")
	end)

	test("raison -> code d'erreur du contrat client ; toutes les raisons sont couvertes", function()
		Equal(SoloRules.ErrorOf("Studio"), "Unavailable")
		Equal(SoloRules.ErrorOf("Unpublished"), "Unavailable")
		Equal(SoloRules.ErrorOf("ReserveFailed"), "Unavailable")
		Equal(SoloRules.ErrorOf("TeleportFailed"), "Unavailable")
		Equal(SoloRules.ErrorOf("NotLoaded"), "NotLoaded")
		Equal(SoloRules.ErrorOf("AlreadySolo"), "Invalid")
		Equal(SoloRules.ErrorOf("AlreadyPublic"), "Invalid")
		Equal(SoloRules.ErrorOf("Busy"), "Busy")
		Equal(SoloRules.ErrorOf("Cooldown"), "Busy")
		Equal(SoloRules.ErrorOf("SaveFailed"), "Busy")
		Equal(#SoloRules.Reasons, 10)
		local seen: { [string]: boolean } = {}
		for _, reason in SoloRules.Reasons do
			Equal(seen[reason], nil, `raison en double : {reason}`)
			seen[reason] = true
			True(SoloRules.ErrorOf(reason) ~= "", reason)
		end
		Equal(SoloRules.StartingReason, "Starting")
		True(SoloRules.TimeoutSeconds > 0 and SoloRules.TimeoutSeconds <= 120)
	end)

	test("Remotes : SoloPlay et PublicJoin sans argument, une demande par minute, rien ne vient du client", function()
		for _, name in { "SoloPlay", "PublicJoin" } do
			local spec = (Network.Remotes :: any)[name]
			Equal(spec.direction, "ToServer")
			Equal(spec.kind, "RemoteEvent")
			local limit = spec.rateLimit
			assert(limit, "seau attendu")
			Equal(limit.capacity, 1)
			Near(limit.refillPerSecond, 1 / 60, 1e-12, "1 demande par minute")
			local validate = AlphaRequests.Validators[name]
			True(validate(), "sans argument")
			Equal(validate(1), false, "un argument de trop")
			Equal(validate("place"), false, "aucune destination choisie par le client")
			Equal(validate({ placeId = 1 }), false)
			Equal(validate(nil, nil), false)
		end
	end)

	test("hors ligne : une téléportation n'est pas une absence (aucun gain, indicateur consommé)", function()
		local now = 1_800_000_000
		local away = { departedAt = now - 3 * 3600, refCents = 100_000, roles = 2, wasOpen = true, teleport = true }
		local result, consumed = OfflineRules.Settle(away, now, 7_200)
		Equal(result.outcome, "Teleport")
		Equal(result.cents, 0)
		Equal(consumed.teleport, false, "indicateur consommé : la prochaine fois sera une vraie absence")
		Equal(consumed.departedAt, 0)
		-- Annulé (TeleportInitFailed) : redevient une absence normale.
		away.teleport = false
		local paid = OfflineRules.Settle(away, now, 7_200)
		Equal(paid.outcome, "Paid")
		True(paid.cents > 0)
	end)
end
