--!strict
-- Cinematic.spec : tests de l'outil de caméra des cinématiques (Config/Cinematics, Utilities/CinematicRules : choix selon le réglage, durées, plans, courbe, mouvements réduits, hauteur, « déjà vu ») et du schéma v5 (cinématiques vues). Propriétaire : lead-luau-developer.
-- docs/TechnicalArchitecture.md §8 decies. Le sol des tests est le relief du gabarit (Config/ValleyTemplate) ; la carte
-- réelle (massif au-delà du gabarit) n'est mesurée qu'en jeu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local ENUM = Settings.Enums.Cinematics
local NOW = 1_800_000_000
local STEP = 1 / 60

-- Vallée du sud (versant vers +Z) et du nord (tournée de 180°), comme BuildMountain.
local SOUTH = CFrame.new(0, 4, -1552)
local NORTH = CFrame.new(0, 4, 1552) * CFrame.Angles(0, math.pi, 0)

local function groundFor(origin: CFrame): (number, number) -> number?
	return function(x: number, z: number): number?
		local relative = origin:PointToObjectSpace(Vector3.new(x, origin.Y, z))
		return origin.Y + ValleyTemplate.HeightMeters(relative.X / S, relative.Z / S) * S
	end
end

local function spawnCFrame(origin: CFrame): CFrame
	local spawn = ValleyTemplate.Spawn * S
	return origin * CFrame.new(spawn.X, 3, spawn.Y) * CFrame.Angles(0, math.pi, 0)
end

local function context(origin: CFrame, character: CFrame?): CinematicRules.Context
	return {
		studsPerMeter = S,
		origin = origin,
		character = character,
		characterFallback = spawnCFrame(origin),
		stationCenter = nil,
		stationFallback = Vector2.new(0, -57.5 * S),
		massif = nil,
		groundAt = groundFor(origin),
	}
end

local function plan(id: string): Cinematics.Plan
	local found = Cinematics.Plans[id]
	assert(found, `plan {id} absent`)
	return found
end

local function lookDirection(frame: CinematicRules.Frame): Vector3
	return (frame.look - frame.position).Unit
end

return function(test: TestKit.TestFn)
	-- ===== Choix selon le réglage =====

	test("Choose : complètes / courtes / désactivées, premier lancement ou retour", function()
		-- Premier lancement : séquence v2 « Opening » (21 s ; « OpeningShort » en courtes) ; retours : ArrivalReturn.
		local id, short = CinematicRules.Choose("Arrival", true, ENUM.Full)
		Equal(id, "Opening")
		Equal(short, false)
		id, short = CinematicRules.Choose("Arrival", false, ENUM.Full)
		Equal(id, "ArrivalReturn")
		Equal(short, false)
		id, short = CinematicRules.Choose("Arrival", true, ENUM.Short)
		Equal(id, "OpeningShort") -- version de 10 s de l'ouverture de 21 s (2026-12-07)
		Equal(short, true)
		id, short = CinematicRules.Choose("Arrival", false, ENUM.Short)
		Equal(id, "ArrivalReturn")
		Equal(short, true)
		Nil((CinematicRules.Choose("Arrival", true, ENUM.Off)))
		Nil((CinematicRules.Choose("Arrival", false, ENUM.Off)))
		-- Carnet d'Émile : 8 s en complètes, 3,5 s en courtes, rien en désactivées.
		Equal((CinematicRules.Choose("Notebook", true, ENUM.Full)), "Notebook")
		Equal((CinematicRules.Choose("Notebook", true, ENUM.Short)), "NotebookShort")
		Nil((CinematicRules.Choose("Notebook", true, ENUM.Off)))
		-- Réglage par défaut du joueur : complètes.
		Equal(SettingsRules.Defaults().cinematics, ENUM.Full)
	end)

	test("IsReduced : réglage Roblox OU « réduire les secousses » du joueur", function()
		local settings = SettingsRules.Defaults()
		Equal(CinematicRules.IsReduced(false, settings), false)
		Equal(CinematicRules.IsReduced(true, settings), true)
		Equal(CinematicRules.IsReduced(false, nil), false)
		settings.comfort.reduceShake = true
		Equal(CinematicRules.IsReduced(false, settings), true)
	end)

	-- ===== Plans =====

	test("durées D12 : premier lancement 20-40 s, retour 5-8 s ; versions courtes plus brèves", function()
		local first = CinematicRules.Duration(plan("ArrivalFirst"), false)
		local firstShort = CinematicRules.Duration(plan("ArrivalFirst"), true)
		local back = CinematicRules.Duration(plan("ArrivalReturn"), false)
		local backShort = CinematicRules.Duration(plan("ArrivalReturn"), true)
		True(first >= 20 and first <= 40, `premier lancement {first} s`)
		True(back >= 5 and back <= 8, `retour {back} s`)
		True(firstShort < first and firstShort >= 5, `premier lancement court {firstShort} s`)
		True(backShort < back and backShort > 0, `retour court {backShort} s`)
	end)

	test(
		"plans : première clé à 0, hauteurs sous le plafond de rendu, fin derrière le personnage, « déjà vu » déclaré",
		function()
			for id, entry in Cinematics.Plans do
				Equal(entry.id, id, "identifiant")
				True(#entry.keys >= 2, `{id} : au moins 2 clés`)
				Equal(entry.keys[1].duration, 0, `{id} : première clé`)
				for index, key in entry.keys do
					if index > 1 then
						True(key.duration > 0, `{id} #{index} : durée`)
					end
					if
						key.camera.anchor == "Valley"
						or key.camera.anchor == "Station"
						or key.camera.anchor == "Vestiges"
					then
						True(key.camera.above >= Cinematics.MinClearance, `{id} #{index} : trop bas`)
						True(key.camera.above <= Cinematics.MaxAboveGround, `{id} #{index} : au-dessus du plafond`)
					end
				end
				for _, short in { false, true } do
					local variant = CinematicRules.Variant(entry, short)
					True(#variant >= 2, `{id} ({short}) : au moins 2 clés`)
					Equal(variant[1].duration, 0, `{id} ({short}) : départ à 0`)
					Equal(
						variant[#variant].key.camera.anchor,
						"Character",
						`{id} ({short}) : se termine sur le personnage`
					)
				end
				if entry.seenId ~= nil then
					True(CinematicRules.IsSeenId(entry.seenId), `{id} : seenId déclaré`)
				end
			end
			True(Cinematics.MaxAboveGround <= 300, "plafond sous ~300 studs (le terrain disparaît au-delà)")
		end
	)

	-- ===== Résolution des points =====

	test("Resolve : vallée du sud et du nord (tournée de 180°) donnent la même position relative", function()
		local point: Cinematics.Point = { anchor = "Valley", x = -40, z = 120, above = 50 }
		local south = CinematicRules.Resolve(point, context(SOUTH, nil))
		local north = CinematicRules.Resolve(point, context(NORTH, nil))
		local relSouth, relNorth = SOUTH:PointToObjectSpace(south), NORTH:PointToObjectSpace(north)
		Near(relSouth.X, -40 * S, 1e-3) -- Vector3 en flottants 32 bits
		Near(relSouth.Z, 120 * S, 1e-3) -- Vector3 en flottants 32 bits
		Near((relSouth - relNorth).Magnitude, 0, 1e-4)
		-- Hauteur : sol du gabarit + above.
		Near(south.Y, SOUTH.Y + ValleyTemplate.HeightMeters(-40, 120) * S + 50, 1e-3) -- Vector3 en flottants 32 bits
		-- Le nord est bien de l'autre côté du massif.
		True(north.Z > 0 and south.Z < 0)
	end)

	test(
		"Resolve : ancre Vestiges = repère de la vallée décalé du centre des vestiges (Config/Heritage)",
		function()
			local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
			local center = Heritage.ViewCenter
			local point: Cinematics.Point = { anchor = "Vestiges", x = 10, z = -5, above = 30 }
			local same: Cinematics.Point = { anchor = "Valley", x = center.X + 10, z = center.Y - 5, above = 30 }
			local a = CinematicRules.Resolve(point, context(SOUTH, nil))
			local b = CinematicRules.Resolve(same, context(SOUTH, nil))
			Near((a - b).Magnitude, 0, 1e-3) -- Vector3 en flottants 32 bits
			-- Le premier lancement passe par les vestiges (DEC-030), hors de la version courte.
			local found = false
			for _, key in Cinematics.Plans.ArrivalFirst.keys do
				if key.camera.anchor == "Vestiges" then
					found = true
					Equal(key.shortDuration, nil, "survol des vestiges : version longue seulement")
				end
			end
			True(found, "ArrivalFirst passe par les vestiges")
			True(CinematicRules.IsSeenId("FirstGlow"), "FirstGlow accepté (mission 1.3)")
		end
	)

	test(
		"Resolve : personnage (derrière lui, à droite, au-dessus) ; repli Spawn ; centre de station ; massif de repli",
		function()
			local character = CFrame.lookAt(Vector3.new(10, 20, 30), Vector3.new(20, 20, 30)) -- regarde vers +X
			local behind =
				CinematicRules.Resolve({ anchor = "Character", x = 2, z = 14, above = 5 }, context(SOUTH, character))
			Near(behind.X, 10 - 14, 1e-4)
			Near(behind.Y, 25, 1e-4)
			Near(behind.Z, 30 + 2, 1e-4, "droite du personnage = +Z quand il regarde +X")
			local fallback =
				CinematicRules.Resolve({ anchor = "Character", x = 0, z = 10, above = 0 }, context(SOUTH, nil))
			local spawn = spawnCFrame(SOUTH)
			Near((fallback - (spawn.Position - spawn.LookVector * 10)).Magnitude, 0, 1e-4)
			True(SOUTH:PointToObjectSpace(fallback).Z < ValleyTemplate.Spawn.Y * S, "derrière = vers l'aval")
			local ctx = context(SOUTH, nil)
			ctx.stationCenter = Vector2.new(100, 200)
			local station = CinematicRules.Resolve({ anchor = "Station", x = 4, z = -2, above = 10 }, ctx)
			local rel = SOUTH:PointToObjectSpace(station)
			Near(rel.X, 100 + 4 * S, 1e-4)
			Near(rel.Z, 200 - 2 * S, 1e-4)
			local massif = CinematicRules.Resolve({ anchor = "Massif", x = 0, z = 0, above = 0 }, context(SOUTH, nil))
			Near((massif - (SOUTH * CFrame.new(Cinematics.MassifFallbackLocal)).Position).Magnitude, 0, 1e-4)
			ctx.massif = Vector3.new(1, 2, 3)
			Near(
				(CinematicRules.Resolve({ anchor = "Massif", x = 0, z = 0, above = 5 }, ctx) - Vector3.new(1, 7, 3)).Magnitude,
				0,
				1e-6
			)
		end
	)

	-- ===== Courbe =====

	test(
		"Build + Sample : départ et arrivée exacts, vitesse nulle aux extrémités, aucun saut, fondu d'entrée",
		function()
			local character = spawnCFrame(SOUTH)
			for _, id in { "ArrivalFirst", "ArrivalReturn" } do
				for _, short in { false, true } do
					local timeline = CinematicRules.Build(plan(id), short, context(SOUTH, character), false)
					Near(timeline.duration, CinematicRules.Duration(plan(id), short), 1e-9, "durée")
					for index = 2, #timeline.keys do
						True(timeline.keys[index].time > timeline.keys[index - 1].time, `{id} : temps croissants`)
					end
					local first, last = timeline.keys[1], timeline.keys[#timeline.keys]
					local start = CinematicRules.Sample(timeline, 0)
					Near((start.position - first.position).Magnitude, 0, 1e-6, `{id} : départ`)
					Equal(start.fade, 1, "noir au départ")
					Equal(CinematicRules.Sample(timeline, Cinematics.FadeIn + 0.01).fade, 0, "fondu d'entrée fini")
					local finish = CinematicRules.Sample(timeline, timeline.duration)
					Near((finish.position - last.position).Magnitude, 0, 1e-6, `{id} : arrivée`)
					Near(finish.fov, last.fov, 1e-6)
					-- Vitesse nulle aux extrémités (tangentes nulles) : 50 ms -> moins d'un stud.
					True(
						(CinematicRules.Sample(timeline, 0.05).position - first.position).Magnitude < 1,
						`{id} : départ doux`
					)
					True(
						(CinematicRules.Sample(timeline, timeline.duration - 0.05).position - last.position).Magnitude
							< 1,
						`{id} : arrivée douce`
					)
					-- Aucun saut : moins de 8 studs par image à 60 i/s (480 studs/s).
					local previous = start.position
					local t = STEP
					while t <= timeline.duration do
						local frame = CinematicRules.Sample(timeline, t)
						True((frame.position - previous).Magnitude < 8, `{id} ({short}) : saut à {t} s`)
						previous = frame.position
						t += STEP
					end
				end
			end
		end
	)

	test("hauteur : la courbe reste sous le plafond de rendu (sol du gabarit) ; ClampHeight borne", function()
		local ground = groundFor(SOUTH)
		local timeline = CinematicRules.Build(plan("ArrivalFirst"), false, context(SOUTH, spawnCFrame(SOUTH)), false)
		local highest = -math.huge
		local t = 0
		while t <= timeline.duration do
			local frame = CinematicRules.Sample(timeline, t)
			local g = ground(frame.position.X, frame.position.Z) :: number
			highest = math.max(highest, frame.position.Y - g)
			local clamped = CinematicRules.ClampHeight(frame.position, g)
			True(clamped.Y - g <= Cinematics.MaxAboveGround + 1e-6)
			True(clamped.Y - g >= Cinematics.MinClearance - 1e-6)
			t += 0.25
		end
		True(highest <= Cinematics.MaxAboveGround + 40, `courbe à {highest} studs du sol (plafond appliqué en jeu)`)
		local p = Vector3.new(1, 1000, 2)
		Equal(CinematicRules.ClampHeight(p, 0).Y, Cinematics.MaxAboveGround)
		Equal(CinematicRules.ClampHeight(Vector3.new(1, -5, 2), 0).Y, Cinematics.MinClearance)
		Equal(CinematicRules.ClampHeight(p, nil), p)
	end)

	test(
		"mouvements réduits : vitesse et rotation de pointe sous les plafonds hors fondus, champ de vision fixe",
		function()
			local character = spawnCFrame(SOUTH)
			for _, id in { "ArrivalFirst", "ArrivalReturn" } do
				local timeline = CinematicRules.Build(plan(id), false, context(SOUTH, character), true)
				True(timeline.reduced)
				local fov = timeline.keys[1].fov
				local previous = CinematicRules.Sample(timeline, 0)
				local cuts = 0
				for _, key in timeline.keys do
					if key.cut then
						cuts += 1
					end
				end
				local t = STEP
				while t <= timeline.duration do
					local frame = CinematicRules.Sample(timeline, t)
					Equal(frame.fov, fov, `{id} : champ de vision fixe`)
					if math.max(frame.fade, previous.fade) < 0.9 then
						local speed = (frame.position - previous.position).Magnitude / STEP
						local turn = math.deg(
							math.acos(math.clamp(lookDirection(frame):Dot(lookDirection(previous)), -1, 1))
						) / STEP
						True(speed <= Cinematics.ReducedMaxSpeed * 1.05, `{id} : {speed} studs/s à {t} s`)
						True(turn <= Cinematics.ReducedMaxTurn * 1.05, `{id} : {turn} °/s à {t} s`)
					end
					previous = frame
					t += STEP
				end
				if id == "ArrivalFirst" then
					True(cuts >= 1, "les vols rapides de l'arrivée deviennent des fondus")
				end
				-- Dernière image : derrière le personnage, sans fondu.
				local finish = CinematicRules.Sample(timeline, timeline.duration)
				Equal(finish.fade, 0)
				Near((finish.position - timeline.keys[#timeline.keys].position).Magnitude, 0, 1e-6)
			end
		end
	)

	test("Ease et Smooth : bornes 0 et 1, milieu à 0,5, monotones", function()
		for _, f in { CinematicRules.Ease, CinematicRules.Smooth } do
			Near(f(0), 0, 1e-12)
			Near(f(1), 1, 1e-12)
			Near(f(0.5), 0.5, 1e-12)
			Near(f(-1), 0, 1e-12)
			Near(f(2), 1, 1e-12)
			local last = -1
			for i = 0, 20 do
				local v = f(i / 20)
				True(v >= last)
				last = v
			end
		end
	end)

	test("StationCenter : moyenne des objets, nil si station vide", function()
		Nil(CinematicRules.StationCenter({}))
		local center = CinematicRules.StationCenter({ Vector2.new(0, 0), Vector2.new(10, 20), Vector2.new(20, -20) })
		assert(center, "centre attendu")
		Near(center.X, 10, 1e-9)
		Near(center.Y, 0, 1e-9)
	end)

	-- ===== « Déjà vu » : réseau, attribut, schéma v5 =====

	test(
		"déjà vu : identifiants déclarés seulement ; attribut trié, aller-retour, entrées invalides ignorées",
		function()
			True(CinematicRules.IsSeenId("Arrival"))
			Equal(CinematicRules.IsSeenId("Inconnu"), false)
			Equal(CinematicRules.IsSeenId(""), false)
			Equal(CinematicRules.IsSeenId(5), false)
			Equal(CinematicRules.IsSeenId(string.rep("A", 40)), false)
			Equal(CinematicRules.EncodeSeen({}), "")
			Equal(CinematicRules.EncodeSeen({ Zeta = 1, Arrival = 2 }), "Arrival,Zeta")
			local set = CinematicRules.DecodeSeen("Arrival,Zeta,,1bad,ok_2")
			True(set.Arrival == true and set.Zeta == true and set.ok_2 == true)
			Nil(set["1bad"])
			Nil(next(CinematicRules.DecodeSeen(nil)))
			Nil(next(CinematicRules.DecodeSeen(42)))
		end
	)

	test("Remote CinematicSeen (ToServer, débit bas) et contexte Cinematic (Sink, au-dessus de Build)", function()
		local remote = Network.Remotes.CinematicSeen
		assert(remote, "Remote déclarée")
		Equal(remote.direction, "ToServer")
		Equal(remote.kind, "RemoteEvent")
		local limit = remote.rateLimit
		assert(limit, "débit limité")
		True(limit.capacity <= 2 and limit.refillPerSecond <= 0.2)
		local build: InputActions.ContextSpec?, cinematic: InputActions.ContextSpec? = nil, nil
		for _, spec in InputActions.Contexts do
			if spec.name == "Build" then
				build = spec
			elseif spec.name == "Cinematic" then
				cinematic = spec
			end
		end
		assert(build and cinematic, "contextes Build et Cinematic")
		True(cinematic.sink and not cinematic.enabledAtStart and not cinematic.studioOnly)
		True(cinematic.priority > build.priority)
		Equal(cinematic.actions[1].name, "SkipCinematic")
		local devices: { [string]: boolean } = {}
		for _, binding in cinematic.actions[1].bindings do
			devices[binding.device] = true
		end
		True(devices.Gamepad and devices.KeyboardMouse, "manette et clavier-souris (tactile : bouton Passer)")
	end)

	test("schéma v5 : profil neuf sans cinématique vue ; v4 -> v5 marque l'arrivée vue ; aller-retour", function()
		True(PlayerData.CURRENT_SCHEMA_VERSION >= 5, "schéma v5 ou suivant (v6 : phase 3, tranche A)")
		Nil(next(PlayerData.Default(NOW).cinematicsSeen))
		local record: { [string]: any } = {
			schemaVersion = 4,
			startingBalanceGranted = true,
			reputation = 40,
			stars = 0,
			giftsPending = 0,
			settings = SettingsRules.Encode(SettingsRules.Defaults()),
		}
		local data, err, _, corrections, migratedFrom = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 4)
		Equal(#corrections, 0)
		Equal(data.cinematicsSeen.Arrival, 0, "profil déjà chargé avant : arrivée longue déjà « vue »")
		Nil(record.cinematicsSeen, "table lue non modifiée")
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		original.cinematicsSeen.Arrival = NOW - 50
		local again, againErr, _, againCorrections = PlayerData.Migrate(PlayerData.Encode(original), NOW)
		Nil(againErr)
		assert(again, "profil attendu")
		Equal(#againCorrections, 0)
		Equal(again.cinematicsSeen.Arrival, NOW - 50)
	end)

	test("schéma v5 : cinématiques vues corrompues -> entrées invalides écartées, une correction", function()
		local encoded = PlayerData.Encode(PlayerData.Default(NOW)) :: any
		encoded.startingBalanceGranted = true
		-- -1 est l'oubli de « Revoir les aides » (CinematicRules.Forgotten) : -2 est invalide.
		encoded.cinematicsSeen = { Arrival = -2, ["1bad"] = 5, Ok = 3, Frac = 1.5 }
		local data, err, _, corrections = PlayerData.Migrate(encoded, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 1)
		Equal(corrections[1].field, "cinematicsSeen")
		Equal(data.cinematicsSeen.Ok, 3)
		Nil(data.cinematicsSeen.Arrival)
		Nil(data.cinematicsSeen.Frac)
		encoded.cinematicsSeen = "x"
		local fallback, _, _, fallbackCorrections = PlayerData.Migrate(encoded, NOW)
		assert(fallback, "profil attendu")
		Equal(#fallbackCorrections, 1)
		Nil(next(fallback.cinematicsSeen))
		local many: { [string]: number } = {}
		for i = 1, Limits.SchemaMaxCinematics + 5 do
			many[`C{i}`] = i
		end
		encoded.cinematicsSeen = many
		local capped, _, _, cappedCorrections = PlayerData.Migrate(encoded, NOW)
		assert(capped, "profil attendu")
		local count = 0
		for _ in capped.cinematicsSeen do
			count += 1
		end
		Equal(count, Limits.SchemaMaxCinematics)
		Equal(#cappedCorrections, 1)
	end)
end
