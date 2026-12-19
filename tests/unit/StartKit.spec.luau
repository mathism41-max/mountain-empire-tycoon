--!strict
-- StartKit.spec : kit du début guidé (DEC-110 ; Utilities/StartKitRules, Config/StartKit) : réveil lu dans les plaques achetées (bâche, enseigne, escalier, neige de l'enseigne), trouvailles déclarées « déjà vues » au serveur sans effet de jeu, lignes d'inspection (6 mots au plus, ni « grotte » ni « cristal »), portées 8 et 20 studs, battement d'ailes ± 35° et plané si « Réduire les mouvements », cadence de l'enseigne, contexte d'entrée Inspect. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Cinematics = require(Shared.Config.Cinematics)
local Economy = require(Shared.Types.Economy)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local InputActions = require(Shared.Config.InputActions)
local Limits = require(Shared.Config.Limits)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local StartKit = require(Shared.Config.StartKit)
local StartKitRules = require(Shared.Utilities.StartKitRules)
local TrackModels = require(Shared.Utilities.TrackModels)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

-- Plaques de la voie Work dans l'ordre de la Config.
local function workOrder(): { string }
	local list = {}
	for _, spec in EconomyProgression.Pads do
		if spec.lane == "Work" then
			table.insert(list, spec.id)
		end
	end
	return list
end

local function after(id: string): string?
	local list = workOrder()
	local index = table.find(list, id)
	return if index then list[index + 1] else nil
end

return function(test: TestKit.TestFn)
	test("StartKit : les plaques du réveil existent dans la voie Work, dans l'ordre", function()
		local list = workOrder()
		local tarp = table.find(list, StartKitRules.TarpPad)
		local sign = table.find(list, StartKitRules.SignPad)
		local snow = table.find(list, StartKitRules.SignSnowPad)
		assert(tarp and sign and snow, "plaques connues")
		True(tarp < sign and sign < snow, "bâche, enseigne, neige du toit")
		local previous = sign
		for _, id in StartKitRules.StepPads do
			local index = table.find(list, id)
			assert(index, `marche {id}`)
			True(index > previous, `{id} après la précédente`)
			previous = index
		end
		True(previous < snow, "les 4 marches avant Venir 8")
	end)

	test("StartKit : réveil lu dans la plaque visible (rien avant, tout après le Réveil)", function()
		local first = workOrder()[1]
		local none = StartKitRules.Wake(first, "Awakening")
		Equal(none.tarpFallen, false, "1re plaque visible : rien")
		Equal(none.signLit, false)
		Equal(none.stepsCleared, 0)
		Equal(none.signSnowCleared, false)
		local afterTarp = StartKitRules.Wake(after(StartKitRules.TarpPad), "Awakening")
		Equal(afterTarp.tarpFallen, true, "piste ouverte : la bâche est tombée")
		Equal(afterTarp.signLit, false)
		local afterSign = StartKitRules.Wake(after(StartKitRules.SignPad), "Awakening")
		Equal(afterSign.signLit, true, "Venir 3 acheté : enseigne allumée")
		Equal(afterSign.stepsCleared, 0)
		for count, id in StartKitRules.StepPads do
			Equal(StartKitRules.Wake(after(id), "Awakening").stepsCleared, count, `après {id}`)
		end
		local all = StartKitRules.Wake("", "Awakening")
		Equal(all.stepsCleared, 4, "voie Work vide : tout est réveillé")
		Equal(all.signSnowCleared, true)
		local free = StartKitRules.Wake(nil, "FreeBuild")
		True(free.tarpFallen and free.signLit and free.signSnowCleared, "après le Réveil : tout")
		Equal(free.stepsCleared, 4)
		local unknown = StartKitRules.Wake(nil, nil)
		Equal(unknown.tarpFallen, false, "profil pas publié : rien")
		Equal(unknown.stepsCleared, 0)
		Equal(StartKitRules.WorkBought("PlaqueInconnue", "", "Awakening"), false, "plaque inconnue")
	end)

	test(
		"StartKit : trouvailles déclarées au serveur, sous la limite, jamais oubliées par « Revoir les aides »",
		function()
			for _, id in StartKitRules.Finds do
				True(table.find(Cinematics.SeenIds, id) ~= nil, `{id} dans Cinematics.SeenIds`)
				True(not SpotlightRules.IsNotion(id), `{id} n'est pas une aide du projecteur`)
				True(StartKitRules.IsFind(id))
			end
			True(#Cinematics.SeenIds <= Limits.SchemaMaxCinematics, `{#Cinematics.SeenIds} identifiants ≤ limite`)
			Equal(#StartKitRules.SecretIds, 3)
			Equal(StartKitRules.IsFind("Heritage"), false)
			Equal(StartKitRules.IsFind(42), false)
			Equal(StartKitRules.FoundCount({ SecretSnowman = 1, SteveKey = 1 }), 1, "la clé n'est pas un secret")
			Equal(StartKitRules.FoundCount({ SecretSnowman = 1, SecretCalendar = 2, SecretCarving = 3 }), 3)
		end
	)

	test("StartKit : lignes d'inspection courtes, sans « grotte » ni « cristal », Marcel affiché", function()
		local lines = StartKit.Lines :: { [string]: string }
		for _, id in StartKitRules.Finds do
			local line = lines[id]
			assert(line, `ligne de {id}`)
			True(StartKitRules.LineAllowed(line), `{id} : « {line} »`)
		end
		True(StartKitRules.LineAllowed(StartKit.CalendarNote))
		True(string.find(lines.SteveKey, "Marcel", 1, true) ~= nil, "DEC-193 : Marcel affiché")
		True(string.find(lines.SteveKey, "Émile", 1, true) == nil, "aucun « Émile » affiché")
		Equal(StartKitRules.WordCount("Gravé au couteau. Vers le haut."), 6)
		Equal(StartKitRules.WordCount("Il est tout frais…"), 4)
		Equal(StartKitRules.WordCount("  « Ce soir. »  "), 2, "guillemets seuls ignorés")
		Equal(StartKitRules.LineAllowed("Une grotte au sommet"), false)
		Equal(StartKitRules.LineAllowed("Un CRISTAL"), false)
		Equal(StartKitRules.LineAllowed("un deux trois quatre cinq six sept"), false, "7 mots")
		Equal(StartKitRules.LineAllowed(""), false)
	end)

	test("StartKit : portées d'inspection (8) et de scintillement (20)", function()
		True(StartKitRules.CanInspect(0) and StartKitRules.CanInspect(8))
		Equal(StartKitRules.CanInspect(8.01), false)
		Equal(StartKitRules.CanInspect(0 / 0), false, "NaN")
		Equal(StartKitRules.CanInspect(-1), false)
		True(StartKitRules.CanSparkle(20))
		Equal(StartKitRules.CanSparkle(20.5), false)
		Equal(StartKitRules.CanSparkle(math.huge), false)
	end)

	test("StartKit : ailes ± 35° à 3 battements / s, plané si « Réduire les mouvements »", function()
		local amplitude = math.rad(35)
		Near(StartKitRules.WingAngle(1 / 12, false), amplitude, 1e-6, "quart de battement : en haut")
		Near(StartKitRules.WingAngle(3 / 12, false), -amplitude, 1e-6, "trois quarts : en bas")
		Near(StartKitRules.WingAngle(1 / 3, false), 0, 1e-6, "un battement entier")
		local maxSeen = 0
		for step = 0, 300 do
			maxSeen = math.max(maxSeen, math.abs(StartKitRules.WingAngle(step / 97, false)))
		end
		True(maxSeen <= amplitude + 1e-9, "jamais au-delà de 35°")
		Equal(StartKitRules.WingAngle(1 / 12, true), 0, "plané")
		Equal(StartKitRules.WingAngle(0 / 0, false), 0, "temps invalide")
		Near(StartKitRules.FoldAngle, math.rad(85), 1e-9, "ailes repliées")
	end)

	test("StartKit : vols bornés, plus lents si « Réduire les mouvements »", function()
		Equal(StartKitRules.FlightSeconds(0, false), 0.6)
		Equal(StartKitRules.FlightSeconds(1e6, false), 6)
		True(StartKitRules.FlightSeconds(60, true) > StartKitRules.FlightSeconds(60, false))
		Equal(StartKitRules.FlightSeconds(0 / 0, false), 0.6)
	end)

	test("StartKit : enseigne lettre par lettre (espaces sans délai), ampoules une à une", function()
		local times = StartKitRules.LetterTimes("AB C")
		Equal(#times, 4)
		Near(times[1], 0, 1e-9)
		Near(times[2], StartKitRules.LetterStep, 1e-9)
		Near(times[3], 2 * StartKitRules.LetterStep, 1e-9, "l'espace")
		Near(times[4], 2 * StartKitRules.LetterStep, 1e-9, "aucun délai après l'espace")
		Equal(#StartKitRules.LetterTimes("ÉÉ"), 2, "une lettre accentuée compte pour une")
		Equal(#StartKitRules.LetterTimes(string.rep("A", 40)), StartKitRules.MaxLetters)
		local text = StartKit.SignText
		True(utf8.len(text) ~= nil and (utf8.len(text) :: number) <= StartKitRules.MaxLetters, "nom de l'enseigne")
		local letters = StartKitRules.LetterTimes(text)
		True(letters[#letters] <= 3, "toutes les lettres en 3 s au plus (réveil 1 à 2 s + ampoules)")
		local bulbs = StartKitRules.BulbTimes(9, 1)
		Equal(#bulbs, 9)
		Near(bulbs[1], 1, 1e-9)
		Near(bulbs[9], 1 + 8 * StartKitRules.BulbStep, 1e-9)
		Equal(#StartKitRules.BulbTimes(-3), 0)
	end)

	test("StartKit : calendrier cohérent, places des secrets à moins de 60 studs du départ", function()
		True(StartKit.CalendarDay >= 1 and StartKit.CalendarDay <= StartKit.CalendarDays)
		True(StartKit.CalendarFirstColumn >= 1 and StartKit.CalendarFirstColumn <= 7)
		True(StartKit.CalendarFirstColumn - 1 + StartKit.CalendarDays <= 42, "6 lignes de 7")
		local snowman = StartKit.Snowman
		Equal(snowman.from, "Spawn")
		True(math.sqrt(snowman.x ^ 2 + snowman.z ^ 2) <= 60, "bonhomme à moins de 60 studs du départ")
	end)

	test("StartKit : contexte Inspect (Carré / E, Sink, entre Heritage et Interact, inactif au départ)", function()
		local contexts: { [string]: InputActions.ContextSpec } = {}
		for _, context in InputActions.Contexts do
			contexts[context.name] = context
		end
		local inspect, heritage, interact = contexts.Inspect, contexts.Heritage, contexts.Interact
		assert(inspect and heritage and interact, "contextes")
		Equal(inspect.enabledAtStart, false)
		Equal(inspect.sink, true)
		True(inspect.priority > heritage.priority and inspect.priority < interact.priority, "entre les deux")
		local keys: { [string]: boolean } = {}
		for _, action in inspect.actions do
			Equal(action.name, "Inspect")
			for _, binding in action.bindings do
				keys[`{binding.device}:{binding.key}`] = true
			end
		end
		True(keys["Gamepad:ButtonX"] and keys["KeyboardMouse:E"], "Carré / E")
		for _, context in InputActions.Contexts do
			if context.name ~= "Inspect" then
				True(context.priority ~= inspect.priority, `priorité unique ({context.name})`)
			end
		end
	end)

	test("Play du 2026-12-10 : bâche sur le panneau le plus proche de la plaque, pivot du chocard", function()
		local pad = Vector3.new(-955, 6, -1514)
		local top = Vector3.new(-935, 130, -823)
		local near = Vector3.new(-940, 8, -1490)
		Equal(StartKitRules.NearestIndex({ top, near }, pad), 2, "pas le premier trouvé")
		Equal(StartKitRules.NearestIndex({ near, top }, pad), 1)
		Equal(StartKitRules.NearestIndex({ top }, pad), 1, "un seul panneau")
		Equal(StartKitRules.NearestIndex({}, pad), nil, "aucun panneau")
		Equal(StartKitRules.NearestIndex({ Vector3.new(0 / 0, 0, 0), top }, pad), 2, "NaN ignoré")
		local center, size = Vector3.new(-950, 10, -1500), Vector3.new(2, 1.5, 1.2)
		Equal(StartKitRules.PivotNeedsFix(Vector3.zero, center, size), true, "pivot à l'origine du monde")
		Equal(StartKitRules.PivotNeedsFix(center - Vector3.new(0, 0.75, 0), center, size), false, "pied de l'oiseau")
		Equal(StartKitRules.PivotNeedsFix(center, center, size), false, "centre")
	end)

	test("DEC-157 : chocard guide retiré du nouveau début, gardé dans l'ancien", function()
		Equal(StartKitRules.GuideBirdInNewStart, false, "réglage du nouveau début")
		Equal(StartKitRules.GuideBirdShown(true), false, "nouveau début : pas d'oiseau")
		Equal(StartKitRules.GuideBirdShown(false), true, "ancien début : inchangé")
		True(typeof(StartKit.Assets.Bird) == "string", "modèle du chocard gardé dans la Config (mise à jour)")
	end)

	test("Coup d'œil sur la bâche (OpenSlope, 2026-12-10) : ≈ 2,5 s, la glissade tombe dans la tenue", function()
		local fallAt = StartKit.TarpHoldSeconds + StartKit.TarpSlideSeconds
		for _, reduced in { false, true } do
			local plan = StartKitRules.GlanceTimeline(reduced, StartKit.TarpHoldSeconds, StartKit.TarpSlideSeconds)
			local label = if reduced then "réduit" else "normal"
			Equal(plan.reduced, reduced)
			True(plan.total >= 2.2 and plan.total <= 2.8, `{label} : total {plan.total} s ≈ 2,5 s`)
			True(plan.arriveAt <= StartKit.TarpHoldSeconds, `{label} : caméra posée avant que la bâche bouge`)
			True(plan.backAt >= fallAt + 0.5, `{label} : bâche au sol vue au moins 0,5 s`)
			Near(plan.backAt - fallAt, plan.afterFall, 1e-6)
			True(plan.backAt <= plan.total, label)
		end
		local normal = StartKitRules.GlanceTimeline(false, StartKit.TarpHoldSeconds, StartKit.TarpSlideSeconds)
		Near(normal.total, 2.5, 1e-6, "0,9 attente + 0,6 glissade + 0,6 tenue + 0,4 retour")
		Equal(normal.fade, 0, "normal : aucun fondu au noir")
		True(normal.goIn > 0 and normal.back > 0, "normal : aller et retour de caméra")
		local reduced = StartKitRules.GlanceTimeline(true, StartKit.TarpHoldSeconds, StartKit.TarpSlideSeconds)
		Equal(reduced.goIn, 0, "Réduire les mouvements : coupe, pas de déplacement")
		Equal(reduced.back, 0)
		True(reduced.fade > 0 and reduced.fade <= 0.3, "fondu au noir court")
		local line = (StartKit.Lines :: { [string]: string }).TarpGlance
		assert(line, "ligne du coup d'œil")
		True(StartKitRules.LineAllowed(line), `« {line} »`)
		True(StartKit.GlanceWindowSeconds > fallAt, "fenêtre de déclenchement")
	end)

	-- Play du 2026-12-10 : 232 studs de neige vide entre l'apparition et la 1re plaque (OpenSlope).
	test("Apparition du 1er lancement : 1re plaque à ≤ 60 studs, hors de sa portée, sol plat", function()
		local S = World.StudsPerMeter
		local first = EconomyProgression.Pads[1]
		Equal(first.id, "OpenSlope", "1re plaque du Réveil")
		local place = PadPlaces.Place(first)
		assert(place, "place de la 1re plaque")
		local plate = PadPlaces.Studs(place)
		local spawn = ValleyTemplate.Spawn * S
		True((spawn - plate).Magnitude > 60, "constat : le Spawn habituel est loin de la plaque")
		local point = StartKitRules.ArrivalSpawnPoint(plate, spawn, StartKit.ArrivalSpawnStuds)
		assert(point, "point d'apparition")
		local gap = (point - plate).Magnitude
		Near(gap, StartKit.ArrivalSpawnStuds, 1e-3, "distance réglée en Config (Vector3 en float32)")
		True(gap <= 60, "≤ 60 studs (≤ 3 s à la marche de 20 studs/s)")
		True(gap > World.MetersToStuds(6) + 1, "hors de la portée d'achat (pas d'achat sans le vouloir)")
		local height = ValleyTemplate.HeightFn(S)
		local hPoint, hPlate = height(point), height(plate)
		True(hPoint ~= nil and hPlate ~= nil and math.abs(hPoint - hPlate) < 3, "même replat que la plaque")
		-- Côté du Spawn : la caméra posée derrière le personnage regarde la plaque, pas le vide.
		True((point - plate):Dot(spawn - plate) > 0, "du côté du Spawn")
		-- Hors des emplacements de construction (aucun bâtiment ne sort de la neige sous le joueur).
		for id, spot in ValleyTemplate.Emplacements do
			-- Taille en studs avant rotation (cran 6 / 18 : axes échangés) : demi-côté le plus grand, des deux côtés.
			local half = math.max(spot.size.X, spot.size.Y) / 2 + 2
			local center = Vector2.new(spot.x, spot.z) * S
			local inside = math.abs(point.X - center.X) < half and math.abs(point.Y - center.Y) < half
			True(not inside, `hors de l'emplacement {id}`)
		end
		-- Bornes et entrées invalides.
		Near((StartKitRules.ArrivalSpawnPoint(plate, plate + Vector2.new(10, 0), 28) :: Vector2).X, plate.X + 10, 1e-6)
		True(StartKitRules.ArrivalSpawnPoint(plate, spawn, 0) == nil, "distance nulle refusée")
		True(StartKitRules.ArrivalSpawnPoint(Vector2.new(0 / 0, 0), spawn, 28) == nil, "NaN refusé")
	end)

	test(
		"décision du créateur (2026-12-10) : portique de départ des pistes éteint, panneau et bâche gardés",
		function()
			Equal(
				World.SlopeStartGate,
				false,
				"portique de départ retiré, DEC-078 abandonné (TrackModels.CreateSlope)"
			)
			True(StartKitRules.TarpPad ~= nil, "la bâche du panneau de départ reste")
		end
	)

	test(
		"DEC-132 : portique coupé = rien posé, rien qui bloque le départ, aucune raison d'argent pour un portique",
		function()
			-- Code gardé pour les courses (World.SlopeStartGate = false) : on construit une vraie piste et on regarde
			-- ce qui est posé au départ.
			local samples: { Vector2 } = {}
			local heights: { number } = {}
			for k = 0, 10 do
				table.insert(samples, Vector2.new(0, 30 * k))
				table.insert(heights, 100 - 3 * k)
			end
			local width = World.SlopeMinWidth
			local model = TrackModels.CreateSlope(CFrame.identity, {
				samples = samples,
				heights = heights,
				points = { Vector2.new(0, 0), Vector2.new(0, 300) },
				pointHeights = { 100, 70 },
				difficulty = "Blue",
				width = width,
			})
			for _, descendant in model:GetDescendants() do
				local name = descendant.Name
				True(
					name ~= "StartGate" and name ~= "StartPost" and name ~= "StartBanner",
					`aucun morceau de portique posé ({descendant:GetFullName()})`
				)
			end
			local ends = model:FindFirstChild("Ends")
			True(ends ~= nil, "groupe Ends présent")
			local children = (ends :: Instance):GetChildren()
			Equal(#children, 1, "au départ : le panneau de difficulté seul")
			Equal(children[1].Name, "PisteSign", "panneau de difficulté gardé (sa bâche s'y accroche)")
			-- Rien de solide en travers du ruban au départ : toute pièce qui collisionne est hors de la demi-largeur
			-- (la piste descend le long de Z, l'écart latéral est X).
			local half = TrackModels.RibbonWidth(width, 6, 300) / 2
			for _, part in (ends :: Instance):GetDescendants() do
				if part:IsA("BasePart") and part.CanCollide then
					local r = part.CFrame
					local extentX = math.abs(r.RightVector.X) * part.Size.X / 2
						+ math.abs(r.UpVector.X) * part.Size.Y / 2
						+ math.abs(r.LookVector.X) * part.Size.Z / 2
					True(
						math.abs(part.Position.X) - extentX >= half - 0.01,
						`{part:GetFullName()} hors du ruban (ne bloque pas le départ)`
					)
				end
			end
			model:Destroy()
			-- Aucun paiement possible au portique : aucune raison de débit ni de crédit ne le concerne (le forfait
			-- reste vendu au guichet d'accueil, raison "Customer").
			for _, reasons in { Economy.DebitReasons, Economy.CreditReasons } do
				for reason in reasons do
					local lower = string.lower(reason)
					for _, word in { "gate", "turnstile", "portique", "toll", "queuepost" } do
						True(
							string.find(lower, word, 1, true) == nil,
							`raison d'argent "{reason}" liée à un portique`
						)
					end
				end
			end
		end
	)
end
