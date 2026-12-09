--!strict
-- Snowball.spec : boules de neige (DEC-097 points 10 et 11 ; ECONOMIE_BOUTIQUE_V2 §16.5.6) : drapeau éteint, valeurs de la spécification, cadence décidée par le serveur (main, lanceur, rafale = 1 tir, 40 / min, 6 en vol, 60 par serveur), zones sans boules, réglage de la cible (Tout le monde / Amis / Personne), schéma de l'intention, aucune conséquence (ni argent, ni satisfaction, ni XP), Remotes et action de lancer. Propriétaire : lead-luau-developer.
-- Le service (Services/SnowballService) et les touches réelles (lancers de sphère) se vérifient en Play à 2 joueurs,
-- drapeau allumé dans un place de test (critères d'acceptation de §16.5.6, QA).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaRequests = require(ReplicatedStorage.Shared.Utilities.AlphaRequests)
local Features = require(ReplicatedStorage.Shared.Config.Features)
local Gadget = require(ReplicatedStorage.Shared.Types.Gadget)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local Snowball = require(ReplicatedStorage.Shared.Config.Snowball)
local SnowballRules = require(ReplicatedStorage.Shared.Utilities.SnowballRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local HITS = SettingsRules.Enums.SnowballHits
local BUSY = Gadget.BusyBits
local HAND = Snowball.Gadgets.Snowball
local PINE = Snowball.Gadgets.Launcher -- profil à 1 boule
local GOLD = Snowball.Gadgets.LauncherBurst -- profil à rafale de 3

-- Mots qui trahiraient une conséquence de jeu ou un vocabulaire d'arme (§16.5.6 « Règles Roblox »).
local FORBIDDEN = {
	"cent",
	"money",
	"price",
	"cost",
	"satisf",
	"xp",
	"reward",
	"income",
	"damage",
	"health",
	"knock",
	"kill",
	"weapon",
	"gun",
	"ammo",
	"score",
}

-- Compare mot par mot (camelCase, chiffres, « _ ») : « MaxPerMinute » ne doit pas trouver « xp » à cheval sur deux mots.
local function forbiddenIn(text: string): string?
	local spaced = string.gsub(text, "(%l)(%u)", "%1 %2")
	spaced = string.gsub(spaced, "(%u)(%u%l)", "%1 %2")
	for token in string.gmatch(string.lower(spaced), "%a+") do
		for _, word in FORBIDDEN do
			if string.sub(token, 1, #word) == word then
				return word
			end
		end
	end
	return nil
end

-- Envoie `requests` demandes régulières sur `seconds` secondes (instants entiers en dixièmes : aucun cumul d'erreurs) ;
-- renvoie le nombre de tirs acceptés et le maximum de boules en vol observé.
local function burst(
	spec: Gadget.GadgetSpec,
	requests: number,
	seconds: number,
	flightTime: number
): (number, number, SnowballRules.ThrowState)
	local state = SnowballRules.NewState()
	local accepted, maxInFlight = 0, 0
	for i = 0, requests - 1 do
		local now = 1_000 + (i * seconds * 10 // requests) / 10
		if SnowballRules.TryThrow(state, spec, now, 0, flightTime) == nil then
			accepted += 1
		end
		maxInFlight = math.max(maxInFlight, SnowballRules.InFlight(state, now))
	end
	return accepted, maxInFlight, state
end

local function ctx(overrides: { [string]: any }?): Gadget.ZoneContext
	local base: { [string]: any } = { busy = 0, interior = false, groomer = false, raceRunning = false }
	for key, value in overrides or {} do
		base[key] = value
	end
	return base :: any
end

return function(test: TestKit.TestFn)
	test(
		"drapeau éteint ; valeurs de §16.5.6 (main 1 / s, portée 40 ; lanceurs 1,5 s, portée 70 ; rafale de 3)",
		function()
			Equal(Features.Snowballs, false, "service prêt mais éteint")
			Equal(Snowball.MaxPerMinute, 40)
			Equal(Snowball.MaxInFlightPerPlayer, 6)
			Equal(Snowball.MaxInFlightServer, 60)
			Equal(HAND.interval, 1)
			Equal(HAND.range, 40)
			Equal(HAND.balls, 1)
			Equal(PINE.interval, 1.5)
			Equal(PINE.range, 70)
			Equal(PINE.balls, 1, "lanceur : 1 boule plus tendue")
			for _, id in { "LauncherBurst" } do
				local spec = Snowball.Gadgets[id]
				Equal(spec.balls, 3, `{id} : rafale de 3`)
				Equal(spec.interval, 1.5, id)
				Equal(spec.range, 70, id)
			end
		end
	)

	test("cadence : 100 demandes en 10 s -> au plus 11 à la main, 7 au lanceur, jamais plus de 6 en vol", function()
		local hand, handFlight = burst(HAND, 100, 10, SnowballRules.FlightTime(HAND))
		True(hand <= 11 and hand >= 10, `main : {hand} tirs acceptés`)
		True(handFlight <= Snowball.MaxInFlightPerPlayer, `main : {handFlight} en vol`)
		local pine, pineFlight = burst(PINE, 100, 10, SnowballRules.FlightTime(PINE))
		Equal(pine, 7, "lanceur : 1 tir toutes les 1,5 s")
		True(pineFlight <= Snowball.MaxInFlightPerPlayer)
	end)

	test("rafale = UN tir dans la cadence (3 boules comptées en vol et par minute)", function()
		local shots, inFlight, state = burst(GOLD, 100, 10, SnowballRules.FlightTime(GOLD))
		Equal(shots, 7, "7 rafales en 10 s, comme 7 tirs")
		True(inFlight <= Snowball.MaxInFlightPerPlayer, `{inFlight} en vol`)
		Equal(#state.recent, 21, "3 boules par rafale")
		-- Deux rafales collées : la seconde est refusée pour cadence, pas pour boules en vol.
		local s = SnowballRules.NewState()
		Nil(SnowballRules.TryThrow(s, GOLD, 0, 0, 0.8))
		Equal(SnowballRules.TryThrow(s, GOLD, 0.5, 0, 0.8), "Cooldown")
		Nil(SnowballRules.TryThrow(s, GOLD, 1.5, 0, 0.8))
	end)

	test("au plus 40 boules par minute ; la fenêtre glisse", function()
		local s = SnowballRules.NewState()
		local accepted = 0
		for t = 0, 59 do
			if SnowballRules.TryThrow(s, HAND, t, 0, 0.5) == nil then
				accepted += 1
			end
		end
		Equal(accepted, 40, "40 sur 60 demandes espacées d'1 s")
		Equal(SnowballRules.CheckCadence(s, HAND, 59.5, 0), "Minute")
		Nil(SnowballRules.TryThrow(s, HAND, 60.5, 0, 0.5), "la boule de t = 0 est sortie de la fenêtre")
		-- Une rafale qui dépasserait le plafond est refusée entière (pas de rafale partielle).
		local g = SnowballRules.NewState()
		for i = 1, 13 do
			Nil(SnowballRules.TryThrow(g, GOLD, i * 2, 0, 0.5), `rafale {i}`)
		end
		Equal(#g.recent, 39)
		Equal(SnowballRules.TryThrow(g, GOLD, 30, 0, 0.5), "Minute", "39 + 3 > 40")
	end)

	test("boules en vol : 6 par joueur, 60 par serveur", function()
		local s = SnowballRules.NewState()
		for t = 0, 5 do
			Nil(SnowballRules.TryThrow(s, HAND, t, 0, 100), `boule {t + 1}`)
		end
		Equal(SnowballRules.InFlight(s, 6), 6)
		Equal(SnowballRules.TryThrow(s, HAND, 6, 0, 100), "InFlight")
		local fresh = SnowballRules.NewState()
		Nil(SnowballRules.CheckCadence(fresh, HAND, 0, 59))
		Equal(SnowballRules.CheckCadence(fresh, HAND, 0, 60), "ServerFull")
		Equal(SnowballRules.CheckCadence(fresh, GOLD, 0, 58), "ServerFull", "une rafale de 3 demande 3 places")
		-- Les boules atterries libèrent leur place.
		SnowballRules.Prune(s, 200)
		Equal(#s.landing, 0)
	end)

	test(
		"zones sans boules : course (tous), construction, cinématique, dialogue, écran, intérieur, dameuse",
		function()
			Nil(SnowballRules.ZoneBlock(ctx()), "dehors, libre")
			Equal(SnowballRules.ZoneBlock(ctx({ raceRunning = true })), "Race")
			Equal(SnowballRules.ZoneBlock(ctx({ busy = BUSY.Build })), "Build")
			Equal(SnowballRules.ZoneBlock(ctx({ busy = BUSY.Cinematic })), "Cinematic")
			Equal(SnowballRules.ZoneBlock(ctx({ busy = BUSY.Dialogue })), "Dialogue")
			Equal(SnowballRules.ZoneBlock(ctx({ busy = BUSY.Screen })), "Screen")
			Equal(SnowballRules.ZoneBlock(ctx({ interior = true })), "Interior", "intérieurs, comptoirs, files")
			Equal(SnowballRules.ZoneBlock(ctx({ groomer = true })), "Groomer")
			Equal(SnowballRules.ZoneBlock(ctx({ busy = BUSY.Dialogue + BUSY.Build, interior = true })), "Build")
			-- États illisibles : ignorés (le client ne peut que se restreindre lui-même ; une valeur absurde ne bloque rien).
			Nil(SnowballRules.ZoneBlock(ctx({ busy = 99 })))
			Nil(SnowballRules.ZoneBlock(ctx({ busy = 0 / 0 })))
			True(SnowballRules.IsBusyFlags(Gadget.BusyMax))
			Equal(SnowballRules.IsBusyFlags(Gadget.BusyMax + 1), false)
			Equal(SnowballRules.IsBusyFlags(1.5), false)
			Equal(SnowballRules.IsBusyFlags("1"), false)
			-- Volume étiqueté (boîte orientée).
			local box = CFrame.new(10, 0, 0) * CFrame.Angles(0, math.rad(45), 0)
			True(SnowballRules.InsideBox(Vector3.new(10, 0, 0), box, Vector3.new(4, 4, 4)))
			Equal(SnowballRules.InsideBox(Vector3.new(13, 0, 0), box, Vector3.new(4, 4, 4)), false)
		end
	)

	test(
		"réglage de la cible : Tout le monde / Amis seulement (défaut) / Personne ; jamais soi-même ni en zone",
		function()
			Equal(SettingsRules.Defaults().social.snowballHits, HITS.Friends, "défaut : Amis seulement")
			True(SnowballRules.CanHit(HITS.Everyone, false, false, false))
			True(SnowballRules.CanHit(HITS.Friends, true, false, false))
			Equal(SnowballRules.CanHit(HITS.Friends, false, false, false), false, "inconnu, réglage Amis")
			Equal(SnowballRules.CanHit(HITS.Nobody, true, false, false), false, "Personne, même un ami")
			Equal(SnowballRules.CanHit(HITS.Everyone, true, true, false), false, "jamais soi-même")
			Equal(SnowballRules.CanHit(HITS.Everyone, true, false, true), false, "cible en zone sans boules")
			Equal(SnowballRules.CanHit(42, true, false, false), false, "valeur inconnue : Personne")
		end
	)

	test("intention : schéma exact (origine, direction), valeurs finies, direction non nulle", function()
		local origin, dir = Vector3.new(10, 20, 30), Vector3.new(0, 0.2, -1)
		True(SnowballRules.IsThrowRequest(origin, dir))
		Equal(SnowballRules.IsThrowRequest(origin), false, "argument manquant")
		Equal(SnowballRules.IsThrowRequest(origin, dir, 123456), false, "un joueur visé n'est jamais accepté")
		Equal(SnowballRules.IsThrowRequest(origin, Vector3.zero), false, "direction nulle")
		Equal(SnowballRules.IsThrowRequest(Vector3.new(0 / 0, 0, 0), dir), false, "NaN")
		Equal(SnowballRules.IsThrowRequest(Vector3.new(math.huge, 0, 0), dir), false, "infini")
		Equal(SnowballRules.IsThrowRequest(Vector3.new(2e6, 0, 0), dir), false, "hors du monde")
		Equal(SnowballRules.IsThrowRequest("x", dir), false)
		Equal(SnowballRules.IsThrowRequest(origin, { X = 0, Y = 0, Z = -1 }), false)
		True(SnowballRules.OriginOk(Vector3.new(0, 1.5, 0), Vector3.zero, Snowball.OriginMaxOffset))
		Equal(SnowballRules.OriginOk(Vector3.new(0, 0, 50), Vector3.zero, Snowball.OriginMaxOffset), false)
	end)

	test("trajet : segments continus, rafale déterministe, durée = portée / vitesse", function()
		local origin, velocity = Vector3.new(0, 5, 0), Vector3.new(0, 10, -60)
		local duration = SnowballRules.FlightTime(HAND)
		Equal(duration, HAND.range / HAND.speed)
		local segments = SnowballRules.Segments(origin, velocity, Snowball.Gravity, duration, Snowball.Samples)
		Equal(#segments, Snowball.Samples)
		Equal(segments[1].from, origin)
		for index = 2, #segments do
			Equal(segments[index].from, segments[index - 1].to, `segment {index} continu`)
		end
		local last = SnowballRules.PositionAt(origin, velocity, Snowball.Gravity, duration)
		True((segments[#segments].to - last).Magnitude < 1e-6, "fin du trajet")
		local dirs = SnowballRules.BurstDirections(Vector3.new(0, 0, -2), 3)
		Equal(#dirs, 3)
		True((dirs[1] - Vector3.new(0, 0, -1)).Magnitude < 1e-9, "1re boule droit devant")
		local again = SnowballRules.BurstDirections(Vector3.new(0, 0, -2), 3)
		for index = 1, 3 do
			True((dirs[index] - again[index]).Magnitude < 1e-12, "aucun hasard")
			True(math.abs(dirs[index].Magnitude - 1) < 1e-9, "unitaires")
		end
	end)

	test(
		"aucune conséquence : résultats et trajets sans argent, satisfaction, XP ni récompense ; 50 touches",
		function()
			-- 50 touches traversent la chaîne pure (résultat -> boule publiée) : seules les clés permises existent.
			local s = SnowballRules.NewState()
			local touches = 0
			for i = 0, 99 do
				if SnowballRules.TryThrow(s, HAND, i, 0, 0.5) == nil and touches < 50 then
					local outcome = SnowballRules.Outcome("Player", 1_000 + i, Vector3.new(i, 0, 0), 0.4)
					local ball = SnowballRules.FlightBall(Vector3.new(0, 0, -60), 0, outcome)
					for key in outcome do
						True(Gadget.OutcomeKeys[key] == true, `clé de résultat inattendue : {key}`)
					end
					for key in ball do
						True(Gadget.FlightBallKeys[key] == true, `clé de boule inattendue : {key}`)
					end
					touches += 1
				end
			end
			True(touches >= 40, `{touches} touches simulées`)
			Equal(
				SnowballRules.Outcome("World", 77, Vector3.zero, 1).target,
				0,
				"seul un joueur peut être « touché »"
			)
			Equal(
				SnowballRules.Outcome("Melt", 77, Vector3.zero, 1).target,
				0,
				"personnage de l'histoire : la boule fond"
			)
			-- Ni les règles, ni la Config, ni les types ne portent un champ d'argent, de satisfaction, d'XP ou d'arme.
			for name in SnowballRules :: any do
				Nil(forbiddenIn(name), `SnowballRules.{name}`)
			end
			for key in Snowball :: any do
				Nil(forbiddenIn(key), `Config/Snowball.{key}`)
			end
			for _, spec in Snowball.Gadgets do
				for key in spec :: any do
					Nil(forbiddenIn(key), `fiche {spec.id}.{key}`)
				end
			end
		end
	)

	test("Remotes : intention ToServer avec débit, trajet ToClient non fiable, aucun nom interdit", function()
		local throw = Network.Remotes.SnowballThrow
		Equal(throw.direction, "ToServer")
		Equal(throw.kind, "RemoteEvent")
		local rate = throw.rateLimit
		assert(rate, "débit")
		True(rate.capacity <= 3 and rate.refillPerSecond <= 2, "débit bas")
		Equal(Network.Remotes.SnowballBusy.direction, "ToServer")
		True(Network.Remotes.SnowballBusy.rateLimit ~= nil)
		local flight = Network.Remotes.SnowballFlight
		Equal(flight.direction, "ToClient")
		Equal(flight.kind, "UnreliableRemoteEvent")
		Nil(flight.rateLimit)
		for _, name in { "SnowballThrow", "SnowballBusy", "SnowballFlight" } do
			Equal(AlphaRequests.IsForbiddenName(name), false, name)
			Equal((Network.Names :: any)[name], name)
			Nil(forbiddenIn(name), name)
		end
	end)

	test("action ThrowSnowball : contexte Explore, R1 / T (libres en exploration, gardés par Build)", function()
		local owner: string? = nil
		local keys: { [string]: boolean } = {}
		for _, context in InputActions.Contexts do
			for _, action in context.actions do
				if action.name == "ThrowSnowball" then
					owner = context.name
					for _, binding in action.bindings do
						keys[`{binding.device}:{binding.key}`] = true
					end
				end
			end
		end
		Equal(owner, "Explore")
		True(keys["Gamepad:ButtonR1"] and keys["KeyboardMouse:T"], "R1 / T")
		-- En construction, le contexte Build (Sink, prioritaire) garde R1 : aucun lancer en construction.
		local buildKeepsR1 = false
		for _, context in InputActions.Contexts do
			if context.name == "Build" and context.sink then
				for _, action in context.actions do
					for _, binding in action.bindings do
						if binding.key == "ButtonR1" then
							buildKeepsR1 = true
						end
					end
				end
			end
		end
		True(buildKeepsR1, "Build garde R1")
	end)
	-- ===== Relecture QA du 2026-12-09 (DEC-097 point 27) =====

	test("M1 : la tolérance d'origine grandit avec la vitesse (skis), bornée ; vitesse illisible = base", function()
		Equal(SnowballRules.OriginTolerance(0), Snowball.OriginMaxOffset)
		local ski = SnowballRules.OriginTolerance(80)
		Equal(ski, Snowball.OriginMaxOffset + 80 * Snowball.OriginLagSeconds)
		True(ski >= 80 * 0.1 + Snowball.OriginMaxOffset, "retard de 0,1 s à 80 studs/s couvert")
		local capped = Snowball.OriginMaxOffset + Snowball.OriginMaxSpeed * Snowball.OriginLagSeconds
		Equal(SnowballRules.OriginTolerance(1e9), capped, "vitesse annoncée absurde : bornée")
		Equal(SnowballRules.OriginTolerance(0 / 0), Snowball.OriginMaxOffset)
		Equal(SnowballRules.OriginTolerance(-50), Snowball.OriginMaxOffset)
		True(capped <= 40, "jamais une origine lointaine")
	end)

	test("m1 : réciprocité (« Personne » ne lance pas) ; un lanceur reste touchable 3 s après son tir", function()
		Equal(SnowballRules.MayThrow(HITS.Everyone), true)
		Equal(SnowballRules.MayThrow(HITS.Friends), true)
		Equal(SnowballRules.MayThrow(HITS.Nobody), false)
		Equal(SnowballRules.MayThrow(99), false, "valeur inconnue : prudent")
		Equal(SnowballRules.Exposed(nil, 10), false, "jamais tiré")
		Equal(SnowballRules.Exposed(9, 10), true)
		Equal(SnowballRules.Exposed(10 - Snowball.ExposedSeconds, 10), false)
		-- Un joueur occupé (états déclarés) ne lance pas : ZoneBlock du lanceur.
		True(
			SnowballRules.ZoneBlock({ busy = BUSY.Dialogue, interior = false, groomer = false, raceRunning = false })
				~= nil
		)
	end)

	test("M4 : zone d'un Model étiqueté = boîte élargie sur les côtés et vers le haut seulement", function()
		local frame, size = SnowballRules.ZoneBox(CFrame.new(0, 1, 0), Vector3.new(10, 2, 6), 4, 12)
		Equal(size, Vector3.new(18, 14, 14))
		Equal(frame.Position, Vector3.new(0, 7, 0))
		True(SnowballRules.InsideBox(Vector3.new(8, 3, 0), frame, size), "à côté du comptoir")
		True(SnowballRules.InsideBox(Vector3.new(0, 13, 0), frame, size), "debout dans le chalet")
		Equal(SnowballRules.InsideBox(Vector3.new(0, -1, 0), frame, size), false, "pas sous le plancher")
		Equal(SnowballRules.InsideBox(Vector3.new(10, 3, 0), frame, size), false, "au-delà de la marge")
		True(Snowball.LiftQueueSize.X > 0 and Snowball.LiftQueueSize.Y > 0 and Snowball.LiftQueueSize.Z > 0)
	end)
end
