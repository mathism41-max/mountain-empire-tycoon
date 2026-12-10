--!strict
-- CinematicV2.spec : tests du moteur pur des cinématiques v2 (Utilities/ShotRules) et des séquences de
-- Config/CinematicShots (ouverture et carnet d'Émile, tâche B4) : courbes, grille de 0,25 s, images à 12 i/s,
-- enchaînement des plans, fin exacte sur la caméra de jeu, mouvements réduits, sécurité des yeux (calques ≤ 70 %, au
-- plus 2 coupes par seconde, un seul flash coloré), ralentis et retour de temps, textes Rebond 12 / Mots 12.
-- Propriétaire : lead-luau-developer. docs/TechnicalArchitecture.md §8 vicies.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CinematicShots = require(ReplicatedStorage.Shared.Config.CinematicShots)
local ImageGrade = require(ReplicatedStorage.Shared.Config.ImageGrade)
local ImageGradeRules = require(ReplicatedStorage.Shared.Utilities.ImageGradeRules)
local ShotRules = require(ReplicatedStorage.Shared.Utilities.ShotRules)
local SpotRules = require(ReplicatedStorage.Shared.Utilities.SpotRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local SEQUENCE_IDS = { "Opening", "OpeningShort", "Notebook", "NotebookShort" }
local STEP = 1 / 120

local function sequence(id: string): ShotRules.Sequence
	local found = CinematicShots.Sequences[id]
	assert(found, `séquence {id} absente`)
	return found
end

-- Scène synthétique : vallée du sud, avatar près du point d'arrivée, regard vers une plaque à 36 m au nord-est.
local ORIGIN = CFrame.new(0, 4, -1552)
local FOCUS = Vector3.new(10, 9, -1800)
local FORWARD = Vector3.new(0.3, 0, -1).Unit
local GAME_CAMERA = CFrame.lookAt(FOCUS - (FORWARD + Vector3.new(0, 0.45, 0)).Unit * 12.5, FOCUS)

local function facing(position: Vector3, direction: Vector3): CFrame
	local flat = Vector3.new(direction.X, 0, direction.Z)
	return CFrame.lookAt(position, position + (if flat.Magnitude > 1e-6 then flat.Unit else -Vector3.zAxis))
end

local function stage(): ShotRules.Stage
	local land = facing(FOCUS, FORWARD)
	return {
		subjects = {
			Emile = CFrame.new(-395, 4, -1700),
			Summit = CFrame.new(0, 700, -500),
			Sign = CFrame.new(-390, 4, -1790),
			Seat = CFrame.new(-200, 26, -1750),
			-- Plan 3 (E2) : le long de la vieille ligne, puis vers le quai de Marcel.
			Line1 = CFrame.new(-150, 4, -1740),
			Line2 = CFrame.new(-100, 4, -1730),
			Line3 = CFrame.new(-40, 4, -1715),
			Marcel = facing(Vector3.new(20, 4, -1700), -Vector3.zAxis),
			Pad = facing(FOCUS + FORWARD * 230, FORWARD), -- 1re plaque à ~93 m du point d'apparition
			Meet = facing(FOCUS - Vector3.new(0, 3, 0), FORWARD),
			Build = facing(Vector3.new(-12, 4, -1640), Vector3.new(0, 0, 1)),
			Rental = CFrame.new(-12, 4, -1665),
			Counter = CFrame.new(50, 4, -1700),
			Land = land,
			Book = CFrame.new(20, 154, -1700),
			Front = CFrame.new(0, 4, -1700),
		},
		origin = ORIGIN,
		studsPerMeter = 2.5,
		groundAt = function(_x: number, _z: number): number?
			return 4
		end,
		gameCamera = GAME_CAMERA,
		gameFocus = FOCUS,
		defaultFov = 70,
	}
end

local function nearVector(actual: Vector3, expected: Vector3, tolerance: number, label: string)
	True((actual - expected).Magnitude <= tolerance, `{label} : écart {(actual - expected).Magnitude}`)
end

-- Plan fixe sur la caméra de jeu entre deux instants.
local function still(from: number, to: number): ShotRules.Move
	return {
		from = from,
		to = to,
		curve = { name = "Fixe" },
		kind = "Line",
		path = { { anchor = "GameCamera", x = 0, y = 0, z = 0 } },
		look = { { anchor = "GameFocus", x = 0, y = 0, z = 0 } },
	}
end

-- Séquence minimale conforme (pour vérifier que Check détecte chaque faute).
local function minimal(): ShotRules.Sequence
	return {
		id = "Test",
		duration = 2,
		shots = {
			{ name = "A", start = 0, cut = false, restAt = 0, moves = { still(0, 1) } },
			{ name = "B", start = 1, cut = true, restAt = 1, moves = { still(1, 2) } },
		},
		slows = { { from = 0.25, to = 0.5, rate = 0.5 } },
		flashes = { { at = 1, color = Color3.fromHex("6FD0FF"), alpha = 0.6 } },
		gusts = {},
		texts = { { id = "T", key = "Title", style = "Words", slot = "Low", at = 0.1, out = 0.9 } },
		letterbox = { { at = 0, value = 0.06 } },
		cues = {},
		beats = {},
	}
end

return function(test: TestKit.TestFn)
	-- ===== Courbes =====

	test("Courbes : bornes 0 et 1, Fixe immobile, Dérive linéaire", function()
		for _, name in { "Coup", "Glisse", "Derive" } :: { ShotRules.CurveName } do
			Near(ShotRules.Ease({ name = name }, 0), 0, 1e-9, `{name}(0)`)
			Near(ShotRules.Ease({ name = name }, 1), 1, 1e-9, `{name}(1)`)
			Near(ShotRules.Ease({ name = name }, -1), 0, 1e-9, `{name} borné en bas`)
			Near(ShotRules.Ease({ name = name }, 2), 1, 1e-9, `{name} borné en haut`)
		end
		Equal(ShotRules.Ease({ name = "Fixe" }, 0.7), 0)
		Near(ShotRules.Ease({ name = "Derive" }, 0.37), 0.37, 1e-9)
	end)

	test("Coup : 80 % du trajet dans le premier quart (et réglage share / at)", function()
		Near(ShotRules.Ease({ name = "Coup" }, 0.25), 0.8, 1e-4, "défaut 0,8 en 0,25")
		Near(ShotRules.Ease({ name = "Coup", share = 0.85, at = 0.5 }, 0.5), 0.85, 1e-4, "plan 3")
		Near(ShotRules.Ease({ name = "Coup", at = 0.12 / 0.45 }, 0.12 / 0.45), 0.8, 1e-4, "spirale du plan 5")
		-- Vitesse décroissante : chaque tranche avance moins que la précédente.
		local previousGain = math.huge
		local previous = 0
		for i = 1, 20 do
			local value = ShotRules.Ease({ name = "Coup" }, i / 20)
			local gain = value - previous
			True(gain > 0 and gain <= previousGain + 1e-9, `Coup décroissant en vitesse ({i})`)
			previousGain, previous = gain, value
		end
	end)

	test("Glisse : monotone, départ doux, vitesse continue à la jonction, freinage jusqu'à l'arrêt", function()
		local curve: ShotRules.Curve = { name = "Glisse" }
		local previous = 0
		for i = 1, 200 do
			local value = ShotRules.Ease(curve, i / 200)
			True(value >= previous - 1e-12, `Glisse monotone ({i})`)
			previous = value
		end
		local a = 0.2
		local h = 1e-5
		local left = (ShotRules.Ease(curve, a) - ShotRules.Ease(curve, a - h)) / h
		local right = (ShotRules.Ease(curve, a + h) - ShotRules.Ease(curve, a)) / h
		Near(left, right, 1e-2, "vitesse continue en a")
		Near(
			ShotRules.Ease(curve, a) - ShotRules.Ease(curve, a - h),
			ShotRules.Ease(curve, a + h) - ShotRules.Ease(curve, a),
			1e-6
		)
		local startSpeed = ShotRules.Ease(curve, h) / h
		local endSpeed = (1 - ShotRules.Ease(curve, 1 - h)) / h
		True(startSpeed < 0.01, "départ à vitesse nulle")
		True(endSpeed < 0.01, "arrivée à vitesse nulle")
	end)

	-- ===== Grille et images =====

	test("Grille de 0,25 s et images à 12 i/s", function()
		True(ShotRules.OnGrid(0))
		True(ShotRules.OnGrid(6.5))
		True(ShotRules.OnGrid(7.75))
		True(not ShotRules.OnGrid(0.3))
		True(not ShotRules.OnGrid(6.12))
		Equal(ShotRules.Frame(0), 0)
		Equal(ShotRules.Frame(1 / 12 - 0.001), 0)
		Equal(ShotRules.Frame(1 / 12), 1)
		Equal(ShotRules.Frame(0.5), 6)
		Equal(ShotRules.Frame(1), 12)
	end)

	-- ===== Séquences de la config =====

	test(
		"Séquences : conformes à Check, ouverture 21 s (10 s courte), carnet 8 s (3,5 s), plans sur la grille",
		function()
			for _, id in SEQUENCE_IDS do
				local s = sequence(id)
				local problems = ShotRules.Check(s)
				Equal(#problems, 0, `{id} : {table.concat(problems, " ; ")}`)
				for _, shot in s.shots do
					True(ShotRules.OnGrid(shot.start), `{id} {shot.name} sur la grille`)
				end
			end
			Equal(sequence("Opening").duration, 21)
			Equal(sequence("OpeningShort").duration, 10)
			Equal(sequence("Notebook").duration, 8)
			Equal(sequence("NotebookShort").duration, 3.5)
			Equal(sequence("Opening").seenId, "Arrival")
			Equal(sequence("OpeningShort").seenId, "Arrival")
			Nil(sequence("Notebook").seenId)
			-- Ouverture : plan en 7 temps validé par le créateur (2026-12-07) ; le montage (6a à 6d) sur 14 -> 18 s.
			local starts = {}
			local names = {}
			for _, shot in sequence("Opening").shots do
				table.insert(starts, shot.start)
				table.insert(names, string.sub(shot.name, 1, 2))
			end
			Equal(table.concat(starts, ","), "0,3,6,8,11,14,15,15.75,16.5,18,19.25")
			Equal(table.concat(names, ","), "1 ,2 ,3 ,4 ,5 ,6a,6b,6c,6d,7a,7b")
			local short = {}
			for _, shot in sequence("OpeningShort").shots do
				table.insert(short, shot.start)
			end
			Equal(table.concat(short, ","), "0,3,5,7.5")
			-- Sous-titres dans l'ordre du plan, un mot par temps du montage (« Construis ! », « Accueille ! », « Encaisse ! »).
			local keys = {}
			for _, text in sequence("Opening").texts do
				table.insert(keys, text.key)
			end
			Equal(table.concat(keys, ","), "Line1,Line2,Line3,Line4,WordBuild,WordWelcome,WordCash,Title")
			local function textAt(id: string): ShotRules.TextEvent
				for _, text in sequence("Opening").texts do
					if text.id == id then
						return text
					end
				end
				error(`texte {id} absent`)
			end
			True(textAt("Line1").at < 3 and textAt("Line2").at >= 3 and textAt("Line2").out <= 6, "plans 1 et 2")
			True(textAt("Line3").at >= 8 and textAt("Line3").out <= 11, "plan 4")
			True(textAt("Line4").at >= 11 and textAt("Line4").out <= 14, "plan 5")
			True(textAt("WordBuild").at >= 14 and textAt("WordCash").out <= 18, "montage")
			True(textAt("Logo").at >= 18, "titre au plan 7")
			-- Musique : une seule constante, jouée sur les deux ouvertures seulement.
			True(string.match(CinematicShots.MusicId, "^rbxassetid://%d+$") ~= nil, "identifiant de la musique")
			True(CinematicShots.MusicSequences.Opening == true and CinematicShots.MusicSequences.OpeningShort == true)
			Nil(CinematicShots.MusicSequences.Notebook)
			True(CinematicShots.MusicFadeOut > 0 and CinematicShots.MusicFadeOut < 21)
			True((CinematicShots.MusicStartAt.Opening or 0) >= 0)
			local notebook = {}
			for _, shot in sequence("Notebook").shots do
				table.insert(notebook, shot.start)
			end
			Equal(table.concat(notebook, ","), "0,1.5,4,6.5")
		end
	)

	test("Sécurité des yeux : au plus 2 coupes par seconde (toute fenêtre de 1 s)", function()
		for _, id in SEQUENCE_IDS do
			local s = sequence(id)
			local cuts = ShotRules.CutTimes(s)
			local t = 0
			while t <= s.duration do
				local count = 0
				for _, cut in cuts do
					if cut >= t - 1e-9 and cut < t + 1 - 1e-6 then
						count += 1
					end
				end
				True(count <= 2, `{id} : {count} coupes entre {t} et {t + 1}`)
				t += 0.05
			end
		end
	end)

	test("Sécurité des yeux : calques ≤ 70 %, flash ≤ 60 % et coloré, un seul flash, bandes ≤ 12 %", function()
		for _, id in SEQUENCE_IDS do
			local s = sequence(id)
			True(#s.flashes <= 1, `{id} : un flash au plus`)
			for _, reduced in { false, true } do
				local t = 0
				local peakFlash = 0
				while t <= s.duration do
					local o = ShotRules.Overlay(s, t, reduced)
					True(o.flashAlpha <= ShotRules.MaxFlashAlpha + 1e-9, `{id} flash à {t}`)
					True(o.gustAlpha <= ShotRules.MaxOverlayAlpha + 1e-9, `{id} rafale à {t}`)
					True(o.letterbox >= 0 and o.letterbox <= ShotRules.MaxLetterbox + 1e-9, `{id} bandes à {t}`)
					True(o.fade >= 0 and o.fade <= 1, `{id} fondu à {t}`)
					peakFlash = math.max(peakFlash, o.flashAlpha)
					t += STEP
				end
				if reduced then
					True(peakFlash <= ShotRules.ReducedFlashAlpha + 1e-9, `{id} flash réduit ≤ 40 %`)
				end
			end
		end
		-- Flash bleu de la Lueur (7 s) : 1 image pleine (60 %), puis fondu en 0,15 s ; jamais blanc (Check).
		local opening = sequence("Opening")
		Near(ShotRules.Overlay(opening, 7.0 + 0.01, false).flashAlpha, 0.6, 1e-9)
		Equal(ShotRules.Overlay(opening, 7.0 + ShotRules.FlashHold + ShotRules.FlashFade + 0.01, false).flashAlpha, 0)
		-- Bandes : 12 % la nuit, 6 % au jour, 0 à la fin (glissement pendant la descente sur le personnage).
		Near(ShotRules.Overlay(opening, 0.5, false).letterbox, 0.12, 1e-9)
		Near(ShotRules.Overlay(opening, 12, false).letterbox, 0.06, 1e-9)
		Near(ShotRules.Overlay(opening, 21, false).letterbox, 0, 1e-9)
		local mid = ShotRules.Overlay(opening, 20, false).letterbox
		True(mid > 0 and mid < 0.06, "bandes qui glissent pendant le plan 7b")
	end)

	-- ===== Ralentis et retour de temps =====

	test("Ralentis : 25 à 100 %, jamais sur la caméra, retour de temps en 0,1 s", function()
		for _, id in SEQUENCE_IDS do
			for _, slow in sequence(id).slows do
				True(slow.rate >= ShotRules.MinRate and slow.rate <= 1, `{id} vitesse {slow.rate}`)
			end
		end
		local slows: { ShotRules.Slow } = { { from = 1, to = 2, rate = 0.25 } }
		Equal(ShotRules.PropRate(slows, 0.5), 1)
		Equal(ShotRules.PropRate(slows, 1.5), 0.25)
		Near(ShotRules.PropRate(slows, 2.05), 0.625, 1e-9, "mi-retour")
		Equal(ShotRules.PropRate(slows, 2.1), 1)
		-- Temps des accessoires = intégrale de la vitesse.
		Near(ShotRules.PropTime(slows, 1), 1, 1e-9)
		Near(ShotRules.PropTime(slows, 2), 1.25, 1e-9)
		Near(ShotRules.PropTime(slows, 2.1), 1.25 + 0.1 - 0.75 * 0.05, 1e-9, "retour : moyenne de 0,625")
		Near(ShotRules.PropTime(slows, 3), 3 - 0.75 - 0.75 * 0.05, 1e-9)
		-- Monotone et continu ; vitesse numérique = PropRate.
		local previous = -1
		for i = 0, 300 do
			local t = i / 100
			local value = ShotRules.PropTime(slows, t)
			True(value >= previous, `PropTime croissant ({t})`)
			local speed = (ShotRules.PropTime(slows, t + 1e-4) - value) / 1e-4
			Near(speed, ShotRules.PropRate(slows, t), 2e-3, `vitesse à {t}`)
			previous = value
		end
		-- Action calée entre deux instants réels : 0 au début, 1 à la fin, ralentie dedans.
		Equal(ShotRules.PropProgress(slows, 0.5, 0.5, 2.5), 0)
		Near(ShotRules.PropProgress(slows, 2.5, 0.5, 2.5), 1, 1e-9)
		Equal(ShotRules.PropProgress(slows, 9, 0.5, 2.5), 1)
		local function gain(a: number, b: number): number
			return ShotRules.PropProgress(slows, b, 0.5, 2.5) - ShotRules.PropProgress(slows, a, 0.5, 2.5)
		end
		Near(gain(1.4, 1.6), gain(0.6, 0.8) * 0.25, 1e-9, "action 4 fois plus lente dans le ralenti")
	end)

	-- ===== Échantillonnage de la caméra =====

	test("Fin exacte sur la caméra de jeu (ouverture, carnet, version courte), normal et réduit", function()
		for _, id in SEQUENCE_IDS do
			local s = sequence(id)
			local built = ShotRules.Build(s, stage())
			for _, reduced in { false, true } do
				local frame = ShotRules.Sample(built, s.duration, reduced)
				nearVector(frame.position, GAME_CAMERA.Position, 1e-3, `{id} position finale (réduit={reduced})`)
				local look = ShotRules.CameraCFrame(frame).LookVector
				nearVector(look, GAME_CAMERA.LookVector, 1e-3, `{id} regard final (réduit={reduced})`)
				Near(frame.roll, 0, 1e-9, `{id} sans roulis à la fin`)
				Near(frame.fov, 70, 1e-9, `{id} angle de vue du jeu à la fin`)
				nearVector(frame.shake, Vector3.zero, 1e-9, `{id} sans secousse à la fin`)
			end
		end
		-- Ouverture : la descente arrive sur la caméra de jeu avant le plan fixe (20,75 s) : aucun saut, et la
		-- descente part exactement d'où était la vue lointaine (7a -> 7b sans coupe).
		local opening = ShotRules.Build(sequence("Opening"), stage())
		nearVector(ShotRules.Sample(opening, 20.75, false).position, GAME_CAMERA.Position, 1e-3, "descente -> fixe")
		local before = ShotRules.Sample(opening, 20.74, false).position
		True((before - GAME_CAMERA.Position).Magnitude < 0.05, "glissement presque arrêté juste avant 20,75 s")
		local seam = ShotRules.Sample(opening, 19.25 - 1e-4, false).position
		nearVector(ShotRules.Sample(opening, 19.25, false).position, seam, 0.05, "raccord 7a -> 7b")
		local shortOpening = ShotRules.Build(sequence("OpeningShort"), stage())
		nearVector(ShotRules.Sample(shortOpening, 9.75, false).position, GAME_CAMERA.Position, 1e-3, "courte -> fixe")
		-- Carnet : départ exact depuis la caméra de jeu (aucune coupe au début).
		local notebook = ShotRules.Build(sequence("Notebook"), stage())
		nearVector(ShotRules.Sample(notebook, 0, false).position, GAME_CAMERA.Position, 1e-3, "carnet : départ")
	end)

	test("Plans : changement de plan aux coupes, continuité à l'intérieur d'un plan", function()
		local s = sequence("Opening")
		local built = ShotRules.Build(s, stage())
		Equal(ShotRules.Sample(built, 0, false).shotIndex, 1)
		Equal(ShotRules.Sample(built, 2.99, false).shotIndex, 1)
		Equal(ShotRules.Sample(built, 3.0, false).shotIndex, 2)
		Equal(ShotRules.Sample(built, 14.0, false).shotIndex, 6)
		Equal(ShotRules.Sample(built, 19.25, false).shotIndex, 11)
		Equal(ShotRules.Sample(built, 21, false).shotIndex, 11)
		-- Pas de téléportation à l'intérieur d'un plan (échantillons à 120 i/s) : au plus 25 studs par pas, même dans la
		-- descente finale.
		for index, shot in s.shots do
			local stop = if s.shots[index + 1] then s.shots[index + 1].start else s.duration
			local previous = ShotRules.Sample(built, shot.start, false).position
			local t = shot.start + STEP
			while t < stop - 1e-6 do
				local position = ShotRules.Sample(built, t, false).position
				True(
					(position - previous).Magnitude < 25,
					`{shot.name} : saut de {(position - previous).Magnitude} à {t}`
				)
				previous = position
				t += STEP
			end
		end
		-- Plan 3 (la Lueur) : orbite lente autour du sommet (rayon constant), angle de vue 50 -> 40 pendant la poussée.
		local summit = stage().subjects.Summit.Position
		local r0 = (ShotRules.Sample(built, 6.0, false).position - summit).Magnitude
		local r1 = (ShotRules.Sample(built, 7.0, false).position - summit).Magnitude
		Near(r0, r1, 1e-3, "rayon constant de l'orbite")
		Near(ShotRules.Sample(built, 6.5, false).fov, 50, 1e-9)
		Near(ShotRules.Sample(built, 7.9, false).fov, 40, 1e-9)
		-- Plans émouvants (1 à 5) lents : au plus 120 studs/s (le montage et la descente finale vont plus vite).
		local previous = ShotRules.Sample(built, 0, false).position
		local t = STEP
		while t < 14 - 1e-6 do
			local position = ShotRules.Sample(built, t, false).position
			local shot = ShotRules.Sample(built, t, false).shotIndex
			local before = ShotRules.Sample(built, t - STEP, false).shotIndex
			if shot == before then
				local speed = (position - previous).Magnitude / STEP
				True(speed <= 120, `vitesse à {t} : {speed}`)
			end
			previous = position
			t += STEP
		end
		-- Roulis du montage : penché pendant 6a (5°) et 6b (-5°), droit à la fin.
		Near(ShotRules.Sample(built, 14.5, false).roll, 5, 1e-9)
		Near(ShotRules.Sample(built, 15.4, false).roll, -5, 1e-9)
		-- Secousse au choc du rideau (2,2 s) seulement.
		True(ShotRules.Sample(built, 2.25, false).shake.Magnitude > 0, "secousse au choc")
		Equal(ShotRules.Sample(built, 2.5, false).shake.Magnitude, 0)
	end)

	test("Réduire les mouvements : image fixe par plan, sans roulis ni secousse, fondus depuis le noir", function()
		for _, id in SEQUENCE_IDS do
			local s = sequence(id)
			local built = ShotRules.Build(s, stage())
			for index, shot in s.shots do
				local stop = if s.shots[index + 1] then s.shots[index + 1].start else s.duration
				local first = ShotRules.Sample(built, shot.start, true)
				local t = shot.start
				while t < stop - 1e-6 do
					local frame = ShotRules.Sample(built, t, true)
					nearVector(frame.position, first.position, 1e-9, `{id} {shot.name} immobile à {t}`)
					Equal(frame.roll, 0)
					Equal(frame.shake.Magnitude, 0)
					t += 0.05
				end
			end
		end
		-- Fondus des plans qui le demandent (2 : 0,4 s ; 7b : 0,4 s) ; aucun fondu hors mode réduit.
		local opening = sequence("Opening")
		Near(ShotRules.Overlay(opening, 3.0, true).fade, 1, 1e-9)
		Near(ShotRules.Overlay(opening, 3.2, true).fade, 0.5, 1e-9)
		Equal(ShotRules.Overlay(opening, 3.5, true).fade, 0)
		Near(ShotRules.Overlay(opening, 19.45, true).fade, 0.5, 1e-9)
		Equal(ShotRules.Overlay(opening, 3.0, false).fade, 0)
		-- Montage en mouvements réduits : coupes franches (aucun fondu), images fixes.
		Equal(ShotRules.Overlay(opening, 15.0, true).fade, 0)
		-- Flash réduit : fondu en triangle de 0,3 s, sommet 40 %.
		Near(ShotRules.Overlay(opening, 7.15, true).flashAlpha, 0.4, 1e-9)
		Near(ShotRules.Overlay(opening, 7.075, true).flashAlpha, 0.2, 1e-9)
	end)

	-- ===== Textes =====

	test("Rebond 12 : 120 % +4°, 92 % -2°, 100 % +1°, puis posé ; sortie sèche ou une image à 70 %", function()
		local bounce: ShotRules.TextEvent =
			{ id = "B", key = "WordBuild", style = "Bounce", slot = "High", at = 5, out = 6 }
		Nil(ShotRules.TextFrame(bounce, 4.99, 1, false))
		local expected = { { 1.2, 4 }, { 0.92, -2 }, { 1.0, 1 }, { 1.0, 0 }, { 1.0, 0 } }
		for frame, values in expected do
			local words = ShotRules.TextFrame(bounce, 5 + (frame - 1) / 12 + 0.001, 1, false)
			assert(words, "texte visible")
			Near(words[1].scale, values[1], 1e-9, `taille image {frame}`)
			Near(words[1].rotation, values[2], 1e-9, `rotation image {frame}`)
			Equal(words[1].alpha, 1)
		end
		local exiting = ShotRules.TextFrame(bounce, 6.01, 1, false)
		assert(exiting, "image de sortie")
		Near(exiting[1].scale, ShotRules.ExitScale, 1e-9)
		Nil(ShotRules.TextFrame(bounce, 6 + 1 / 12 + 0.001, 1, false))
		local dry = table.clone(bounce)
		dry.cutOut = true
		Nil(ShotRules.TextFrame(dry, 6.0, 1, false))
	end)

	test("Mots 12 : un mot par image ; mode réduit : tout en 2 images, sans rebond ni rotation", function()
		local words: ShotRules.TextEvent = { id = "W", key = "Line1", style = "Words", slot = "Low", at = 1, out = 3 }
		local frame0 = ShotRules.TextFrame(words, 1.001, 3, false)
		assert(frame0, "visible")
		Equal(frame0[1].alpha, 1)
		Equal(frame0[2].alpha, 0)
		Equal(frame0[3].alpha, 0)
		local frame1 = ShotRules.TextFrame(words, 1 + 1 / 12 + 0.001, 3, false)
		assert(frame1, "visible")
		Equal(frame1[2].alpha, 1)
		Near(frame1[2].scale, 1.2, 1e-9, "le mot qui arrive rebondit")
		Equal(frame1[3].alpha, 0)
		local reduced0 = ShotRules.TextFrame(words, 1.001, 3, true)
		local reduced1 = ShotRules.TextFrame(words, 1 + 1 / 12 + 0.001, 3, true)
		assert(reduced0 and reduced1, "visible en mode réduit")
		for index = 1, 3 do
			Equal(reduced0[index].alpha, 0.5)
			Equal(reduced1[index].alpha, 1)
			Equal(reduced0[index].scale, 1)
			Equal(reduced0[index].rotation, 0)
		end
	end)

	-- ===== Contrôles =====

	test("Check : une séquence minimale passe, chaque faute est détectée", function()
		Equal(#ShotRules.Check(minimal()), 0, table.concat(ShotRules.Check(minimal()), " ; "))
		local function fails(mutate: (ShotRules.Sequence) -> (), label: string)
			local s = minimal()
			mutate(s)
			True(#ShotRules.Check(s) > 0, label)
		end
		fails(function(s)
			s.shots[2].moves = { still(1, 1.25) }
			table.insert(s.shots, { name = "C", start = 1.25, cut = true, restAt = 1.25, moves = { still(1.25, 2) } })
		end, "deux coupes à 0,25 s d'écart")
		fails(function(s)
			s.shots[2].start = 1.1
			s.shots[2].restAt = 1.1
			s.shots[2].moves = { still(1.1, 2) }
		end, "plan hors de la grille (seule faute)")
		fails(function(s)
			table.insert(s.flashes, { at = 0.5, color = Color3.fromHex("6FD0FF"), alpha = 0.5 })
		end, "deux flashs")
		fails(function(s)
			s.flashes[1] = { at = 1, color = Color3.new(1, 1, 1), alpha = 0.5 }
		end, "flash blanc")
		fails(function(s)
			s.flashes[1] = { at = 1, color = Color3.fromHex("6FD0FF"), alpha = 0.8 }
		end, "flash trop fort")
		fails(function(s)
			s.gusts = { { from = 0, peak = 0.1, to = 0.2, alpha = 0.9 } }
		end, "rafale trop opaque")
		fails(function(s)
			s.slows = { { from = 0, to = 0.5, rate = 0.1 } }
		end, "ralenti sous 25 %")
		fails(function(s)
			s.slows = { { from = 0, to = 0.5, rate = 0.5 }, { from = 0.55, to = 0.8, rate = 0.5 } }
		end, "ralentis collés (retour de temps)")
		fails(function(s)
			table.insert(s.texts, { id = "U", key = "Title", style = "Bounce", slot = "High", at = 0.5, out = 0.8 })
		end, "deux lignes de texte")
		fails(function(s)
			s.letterbox = { { at = 0, value = 0.2 } }
		end, "bandes trop hautes")
		-- L'indice de touche (Hint) peut chevaucher un texte.
		local s = minimal()
		table.insert(s.texts, { id = "H", key = "BuildHint", style = "Bounce", slot = "Hint", at = 0.5, out = 0.9 })
		Equal(#ShotRules.Check(s), 0)
	end)

	test("Config : sons existants seulement, emplacements remplaçants, écart de 60 s, textes FR et EN", function()
		for _, id in SEQUENCE_IDS do
			for _, cue in sequence(id).cues do
				True(CinematicShots.Sounds[cue.sound] ~= nil, `{id} : son {cue.sound} relié à FeedbackSounds`)
			end
		end
		-- DEC-051 : seulement ce qui s'achète au carnet (petits commerces, luge, location), identifiants de B6 ; groupes
		-- tirés du gabarit (SpotRules.NotebookGroups), location posée sur Rental_A par le Réveil.
		local groups =
			SpotRules.NotebookGroups({ { id = 1, kind = "Rental", x = 0, z = 0, rot = 0, spot = "Rental_A" } })
		Nil((CinematicShots :: any).NotebookSpots, "plus de remplaçants dans la Config")
		Equal(#groups, 3)
		local allowed: { [string]: string } = { Shop = "Shop_", KidsSledRun = "Sled_", Rental = "Rental_" }
		local count = 0
		for _, group in groups do
			for _, spot in group do
				count += 1
				local prefix = allowed[spot.kind]
				True(prefix ~= nil, `genre {spot.kind} montré par le carnet`)
				True(spot.id ~= nil and prefix ~= nil and string.sub(spot.id, 1, #prefix) == prefix, `id {spot.id}`)
			end
		end
		Equal(count, 8)
		Equal(CinematicShots.MinGapSeconds, 60)
		-- Textes : vérifiés seulement si l'interface client est présente (place complet ; absente du place de tests).
		local starter = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = starter and starter:FindFirstChild("Client")
		local ui = client and client:FindFirstChild("UI")
		local stringsModule = ui and ui:FindFirstChild("Strings")
		if stringsModule and stringsModule:IsA("ModuleScript") then
			local Strings = require(stringsModule) :: any
			for _, pair in
				{
					{ "Opening", "Opening" },
					{ "OpeningShort", "Opening" },
					{ "Notebook", "Notebook" },
					{ "NotebookShort", "Notebook" },
				}
			do
				for _, event in sequence(pair[1]).texts do
					local fr = Strings.Cinematic[pair[2]][event.key]
					local en = Strings.CinematicEnglish[pair[2]][event.key]
					True(typeof(fr) == "string" and fr ~= "", `{pair[1]}.{event.key} en français`)
					True(typeof(en) == "string" and en ~= "", `{pair[1]}.{event.key} en anglais`)
				end
			end
		end
	end)
	test("Ouverture : plan 1 éclairci (Play du 2026-12-10), propre à la cinématique", function()
		local light = CinematicShots.ClosingLight
		True(light.exposure > 0.25 and light.exposure <= 1, "plus exposé qu'avant (+0,25), sans brûler la nuit")
		True(light.brightness >= 0 and light.brightness <= 0.15, "correction claire, mesurée")
		True(light.contrast >= 0 and light.contrast < 0.15, "moins contrasté que la nuit profonde (0,15)")
		True(light.saturation > -0.7 and light.saturation <= 0, "nuit adoucie, toujours froide")
		local tint = light.tint
		True(tint.B >= tint.R and tint.B >= tint.G, "teinte toujours bleutée (nuit)")
		True(math.min(tint.R, tint.G, tint.B) >= 175 / 255, "teinte plus légère que la nuit profonde")
		-- Le plan éclairci est bien le 1er : la tempête (StormEnd) finit à la 1re coupe.
		for _, id in { "Opening", "OpeningShort" } do
			local seq = sequence(id)
			local stormEnd = seq.beats.StormEnd
			True(typeof(stormEnd) == "number" and stormEnd > 0, `{id} : fin du plan 1`)
			True(
				#seq.shots >= 2 and math.abs(seq.shots[2].start - (stormEnd :: number)) < 1e-6,
				`{id} : coupe au plan 2`
			)
		end
	end)
	-- Play du 2026-12-10 : plans larges de l'ouverture tout flous (mise au point fixe à 28 ± 22 studs). Mise au point
	-- par image sur le point regardé (ImageGradeRules.CinematicFocus, appliquée par SequencePlayer).
	test("Ouverture : plans larges sans flou, sujet net sur les plans serrés", function()
		local built = ShotRules.Build(sequence("Opening"), stage())
		local function focusAt(t: number): (ImageGradeRules.Focus, number)
			local frame = ShotRules.Sample(built, t, false)
			local distance = (frame.look - frame.position).Magnitude
			return ImageGradeRules.CinematicFocus(distance), distance
		end
		-- 3 La Lueur, 4 La vallée au matin (« Aujourd'hui, la vallée t'attend »), 7a La vallée animée.
		for _, t in { 7.0, 8.5, 9.5, 10.75, 18.25, 19.0 } do
			local focus, distance = focusAt(t)
			Equal(focus.far, 0, `plan large à {t} s ({math.floor(distance)} studs) : aucun flou lointain`)
			Equal(focus.near, 0, `plan large à {t} s : aucun flou proche`)
		end
		-- 5 La lettre, 6a Construis : sujet dans la zone nette, flou léger seulement.
		for _, t in { 12.0, 13.5, 14.5 } do
			local focus, distance = focusAt(t)
			True(distance < ImageGrade.DepthOfField.WideFrom, `plan serré à {t} s ({math.floor(distance)} studs)`)
			True(math.abs(distance - focus.focus) <= focus.radius, `sujet net à {t} s`)
			True(focus.far > 0 and focus.far <= 0.15, `flou lointain léger à {t} s`)
		end
	end)
end
