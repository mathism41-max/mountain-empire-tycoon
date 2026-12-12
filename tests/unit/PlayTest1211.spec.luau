--!strict
-- PlayTest1211.spec : correctifs du test PS5 de 2 joueurs sur le nouveau début (2026-12-11) : chemin de pas continu jusqu'à la cible sans saut (Utilities/GuideTrailRules, Config/GuideUi), une seule invite (UI/UpgradeHintRules.YieldToBuy), panneaux de prix -30 %, présentation des boutons du HUD (SpotlightRules, GuideSeenRules, Config/NoveltyQueue, UI/HudRevealRules.NextForced), passants autour du grand sapin (Utilities/PathAround, VisitorPlaces). Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cinematics = require(Shared.Config.Cinematics)
local GuideSeenRules = require(Shared.Utilities.GuideSeenRules)
local GuideTrailRules = require(Shared.Utilities.GuideTrailRules)
local GuideUi = require(Shared.Config.GuideUi)
local NewStart = require(Shared.Config.NewStart)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NoveltyQueue = require(Shared.Config.NoveltyQueue)
local PathAround = require(Shared.Utilities.PathAround)
local PlazaLoopRules = require(Shared.Utilities.PlazaLoopRules)
local SpotlightRules = require(Shared.Utilities.SpotlightRules)
local VisitorPlaces = require(Shared.Utilities.VisitorPlaces)
local VisitorTypes = require(Shared.Types.Visitor)
local World = require(Shared.Config.World)

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local T = GuideUi.Trail
local S = World.StudsPerMeter
local TILE_HINTS = { "HintTileJournal", "HintTileMap", "HintTileStation", "HintTileBuild" }

local function clientModule(name: string): any
	-- ServerStorage.ClientUI (test.project.json), sinon StarterPlayerScripts.Client.UI (place servi par default.project.json).
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[PlayTest1211.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Drapeau du nouveau début forcé pendant `body`, puis TOUJOURS rendu (même en cas d'échec).
local function with(on: boolean?, body: () -> ())
	local previous = NewStartLayout.GetTestOverride()
	NewStartLayout.SetTestOverride(on)
	local ok, err = pcall(body)
	NewStartLayout.SetTestOverride(previous)
	if not ok then
		error(err, 0)
	end
end

-- Pas indexés par numéro.
local function byKey(list: { GuideTrailRules.Station }): { [number]: GuideTrailRules.Station }
	local out: { [number]: GuideTrailRules.Station } = {}
	for _, station in list do
		out[station.key] = station
	end
	return out
end

return function(test: TestKit.TestFn)
	-- ===== 1. Pas bleus =====

	test("Pas : chaîne complète par les points de passage jusqu'à la cible", function()
		local waypoints = { Vector2.new(10, 0), Vector2.new(10, 10) }
		local target = Vector2.new(0, 10)
		local function step(from: Vector2): (Vector2, boolean)
			for _, point in waypoints do
				if (point - from).Magnitude > 1e-3 and (from.X < point.X - 1e-3 or from.Y < point.Y - 1e-3) then
					return point, false
				end
			end
			return target, true
		end
		local path = GuideTrailRules.Chain(step, Vector2.new(0, 0), target, 9)
		Equal(#path, 4, "pieds, 2 points de passage, cible")
		Equal(path[2], waypoints[1])
		Equal(path[3], waypoints[2])
		Equal(path[4], target, "le chemin va jusqu'à la cible")
		Near(GuideTrailRules.Length(path), 30, 1e-6)
		-- Garde-fous : point répété ou routage qui tourne en rond -> fin, cible ajoutée.
		local loop = GuideTrailRules.Chain(function(): (Vector2, boolean)
			return Vector2.new(5, 5), false
		end, Vector2.zero, target, 9)
		Equal(#loop, 3, "point répété : chaîne arrêtée")
		Equal(loop[3], target)
	end)

	test("Pas : posés jusqu'à la cible, intervalle fixe, flèche juste avant la plaque", function()
		local path = { Vector2.new(0, 0), Vector2.new(0, 40), Vector2.new(30, 40) } -- 70 studs, un coin
		local list = GuideTrailRules.Stations(path, T)
		True(#list >= 2, "plusieurs pas")
		local keys = byKey(list)
		local arrow = keys[0]
		assert(arrow, "flèche (n° 0) présente : le chemin va jusqu'au but")
		Near(arrow.fromEnd, T.EndGapStuds, 1e-6, "flèche à EndGap de la cible")
		Near((arrow.position - Vector2.new(30, 40)).Magnitude, T.EndGapStuds, 1e-6)
		for index = 2, #list do
			Near(list[index].fromEnd - list[index - 1].fromEnd, T.SpacingStuds, 1e-6, "intervalle fixe")
		end
		for _, station in list do
			True(station.fromStart >= T.StartGapStuds - 1e-6, "rien sous les pieds")
			Near(station.direction.Magnitude, 1, 1e-6, "direction unitaire")
		end
		-- Coin : un pas après le coin pointe vers +X, un pas avant pointe vers +Z.
		Near(arrow.direction.X, 1, 1e-6)
		local last = list[#list]
		Near(last.direction.Y, 1, 1e-6, "1er segment : vers +Z")
	end)

	test("Pas : immobiles quand le joueur avance (numérotés depuis la cible), au plus TrailMax", function()
		local target = Vector2.new(0, 200)
		local before = byKey(GuideTrailRules.Stations({ Vector2.new(0, 0), target }, T))
		local after = byKey(GuideTrailRules.Stations({ Vector2.new(0, 1.7), target }, T))
		local common = 0
		for key, station in after do
			local old = before[key]
			if old then
				common += 1
				Near((station.position - old.position).Magnitude, 0, 1e-3, `pas {key} immobile`) -- float32 des Vector2
			end
		end
		True(common >= T.TrailMax - 2, "presque tous les pas restent")
		local count = 0
		for _ in before do
			count += 1
		end
		Equal(count, T.TrailMax, "pool plafonné")
		Nil(before[0], "cible au-delà du pool : pas de flèche lointaine")
		-- Plus près que EndGap + StartGap : aucun pas.
		Equal(#GuideTrailRules.Stations({ Vector2.zero, Vector2.new(0, 6) }, T), 0)
	end)

	test("Pas : fondu au lieu d'un saut (Follow)", function()
		local want =
			{ key = 3, position = Vector2.new(0, 10), direction = Vector2.new(0, 1), fromEnd = 15, fromStart = 5 }
		-- Même pas, petit écart : il glisse.
		Equal(GuideTrailRules.Follow({ key = 3, position = Vector2.new(0.5, 10), alpha = 1 }, want, T), "Follow")
		-- Grand écart (route recalculée) : il s'efface d'abord…
		local far = { key = 3, position = Vector2.new(T.RelocateStuds + 1, 10), alpha = 0.5 }
		Equal(GuideTrailRules.Follow(far, want, T), "FadeOut")
		-- …puis, effacé, il prend sa nouvelle place.
		far.alpha = 0
		Equal(GuideTrailRules.Follow(far, want, T), "Place")
		-- Numéro changé : même règle.
		Equal(GuideTrailRules.Follow({ key = 4, position = Vector2.new(0, 10), alpha = 1 }, want, T), "FadeOut")
		-- Plus rien à montrer : effacé, puis libéré.
		Equal(GuideTrailRules.Follow({ key = 4, position = Vector2.zero, alpha = 0.25 }, nil, T), "FadeOut")
		Equal(GuideTrailRules.Follow({ key = 4, position = Vector2.zero, alpha = 0 }, nil, T), "Release")
		Equal(GuideTrailRules.Follow({ alpha = 0 }, nil, T), "Idle")
		-- Fondu d'au plus 0,5 s (boucle à 10 Hz).
		True(math.ceil(1 / T.FadeStep) * 0.1 <= 0.5 + 1e-6, "fondu court")
	end)

	test("Pas : vague vers la cible, hauteur au-dessus du relief rendu", function()
		for _, fromEnd in { 0, 7, 20, 33 } do
			for _, clock in { 0, 0.4, 1.3 } do
				local value = GuideTrailRules.Wave(fromEnd, clock, T)
				True(value >= 0 and value <= 1, "vague dans [0, 1]")
			end
		end
		-- La crête avance vers la cible : la même valeur se retrouve plus près de la cible un peu plus tard.
		local d = T.WavePeriodStuds * T.WaveWidth * 0.5
		Near(GuideTrailRules.Wave(d, 0, T), GuideTrailRules.Wave(d - T.WaveSpeedStuds * 0.25, 0.25, T), 1e-6)
		True(GuideTrailRules.Lift(0, T) >= 0.2, "au-dessus du relief rendu (avant : 0,05)")
		True(GuideTrailRules.Lift(1000, T) <= T.LiftMax + 1e-9, "plafond")
		True(GuideTrailRules.Lift(100, T) > GuideTrailRules.Lift(0, T), "plus haut au loin")
	end)

	test("Pas : tour de la place, chemin complet jusqu'au tapis du guichet", function()
		local loop, options = PlazaLoopRules.Scaled(NewStart.PlayerLoop, S)
		assert(loop, "tour construit")
		-- Devant le café, cible : le tapis du guichet (dans le sens du tour, par le passage location / guichet).
		local feet = Vector2.new(40, -60) * S
		local target = Vector2.new(20, -34) * S
		local path = GuideTrailRules.Chain(function(from: Vector2): (Vector2, boolean)
			local point, route = PlazaLoopRules.Route(loop, from, target, options)
			return point, route == "Direct"
		end, feet, target, T.MaxLegs)
		True(#path >= 3, `points de passage dans le chemin ({#path})`)
		Equal(path[#path], target, "jusqu'à la cible")
		local list = GuideTrailRules.Stations(path, T)
		local keys = byKey(list)
		True(keys[0] ~= nil, "flèche devant le tapis (chemin plus court que le pool)")
	end)

	-- ===== 2. Une seule invite =====

	test("Invite : l'achat proche passe avant « Améliorer »", function()
		local R = clientModule("UpgradeHintRules")
		if R == nil then
			return
		end
		local radius = GuideUi.BuyFirstStuds
		Equal(R.YieldToBuy(nil, 10, radius), false, "aucune plaque")
		Equal(R.YieldToBuy(8, 20, radius), true, "plaque plus proche que l'objet")
		Equal(R.YieldToBuy(12, 12, radius), true, "égalité : la plaque d'abord")
		Equal(R.YieldToBuy(15, 6, radius), false, "objet nettement plus proche : « Améliorer » reste")
		Equal(R.YieldToBuy(radius + 1, radius + 5, radius), false, "plaque trop loin")
		Equal(R.YieldToBuy(0 / 0, 10, radius), false, "NaN ignoré")
		Equal(R.YieldToBuy(5, math.huge, radius), true)
	end)

	-- ===== 3. Panneaux -30 % =====

	test("Panneaux de prix : -30 % par la Config", function()
		Near(GuideUi.PadCard.Shrink, 0.75 * 0.7, 1e-9, "0,75 -> 0,525")
		True(GuideUi.PadCard.MinScale < 0.75 and GuideUi.PadCard.MinScale >= 0.5, "plancher abaissé, lisible")
	end)

	-- ===== 4. Présentation des boutons du HUD =====

	test("Boutons du HUD : une aide d'interface par bouton, sauvegardée, jamais retardée d'une minute", function()
		for index, id in TILE_HINTS do
			local spec = SpotlightRules.Spec(id)
			assert(spec, `{id} déclarée`)
			Equal(spec.form, "Ui", `{id} : écran grisé`)
			Equal(spec.delay, SpotlightRules.FirstDelay)
			Equal(GuideSeenRules.IndexOf(id), 38 + index, `{id} : bit ajouté à la fin`)
			True(table.find(Cinematics.SeenIds, id) ~= nil, `{id} dans SeenIds (« Revoir les aides »)`)
			local entry = NoveltyQueue.Entries[id]
			assert(entry, `{id} réglée dans la file`)
			Equal(entry.paced, false, `{id} : suite de l'apparition du bouton`)
		end
		local exempt = NoveltyQueue.Entries.HintTileBuild.calmExempt
		True(exempt ~= nil and exempt.Notebook == true, "Construire : pas retenu par le calme du carnet")
		-- Les 7 premiers bits ne bougent pas.
		Equal(GuideSeenRules.IndexOf("HintPad"), 1)
		Equal(GuideSeenRules.IndexOf("Card8"), 38)
		local Strings = clientModule("Strings")
		if Strings then
			for _, id in TILE_HINTS do
				local text = Strings.Spotlight[id]
				True(typeof(text) == "string" and text ~= "", `{id} : une phrase`)
				local words = 0
				for _ in string.gmatch(text, "%S+") do
					words += 1
				end
				True(words <= 8, `{id} : 8 mots au plus`)
			end
		end
	end)

	test("Boutons du HUD : jamais trois d'un coup (délai de secours, un par un)", function()
		local Reveal = clientModule("HudRevealRules")
		if Reveal == nil then
			return
		end
		local state = Reveal.New()
		local function run(from: number, to: number, held: boolean)
			for now = from, to do
				Reveal.Update(state, {
					now = now,
					newStart = true,
					loaded = true,
					phase = "Awakening",
					welcomeOver = true,
					heritageSeen = true,
					held = held,
				})
			end
		end
		-- Décision « découvre » avant la fin de l'accueil.
		for now = 0, 2 do
			Reveal.Update(state, {
				now = now,
				newStart = true,
				loaded = true,
				phase = "Awakening",
				welcomeOver = false,
				heritageSeen = false,
			})
		end
		run(10, 10 + Reveal.ForceSeconds, false)
		local now = 10 + Reveal.ForceSeconds
		Equal(#Reveal.Overdue(state, now), 3, "trois en retard")
		local first = Reveal.NextForced(state, now)
		Equal(first, "Journal", "dans l'ordre de la file")
		Reveal.MarkShown(state, first, now)
		Nil(Reveal.NextForced(state, now + 0.2), "pas le 2e au passage suivant")
		Nil(Reveal.NextForced(state, now + Reveal.ForceSpacingSeconds - 1))
		Equal(Reveal.NextForced(state, now + Reveal.ForceSpacingSeconds), "Map", "le 2e après l'écart")
		-- Joueur absent = file retenue (posé par UI/Refonte) : le délai de secours ne court pas.
		local idle = Reveal.New()
		for t = 0, 2 do
			Reveal.Update(idle, {
				now = t,
				newStart = true,
				loaded = true,
				phase = "Awakening",
				welcomeOver = false,
				heritageSeen = false,
			})
		end
		state = idle
		run(10, 10 + Reveal.ForceSeconds + 30, true)
		Equal(#Reveal.Overdue(idle, 10 + Reveal.ForceSeconds + 30), 0, "absent : rien de forcé")
	end)

	-- ===== 5. Passants autour du grand sapin =====

	test("Passants : détour autour d'un disque, du côté où l'on passait", function()
		local disc = { center = Vector2.new(0, 0), radius = 2 }
		local path = PathAround.Detour({ Vector2.new(-0.5, -20), Vector2.new(0.3, 20) }, { disc }, 1)
		True(#path == 3, "un point de détour")
		True(PathAround.Clear(path, { disc }, 1), "chemin dégagé")
		-- Déjà dégagé : inchangé.
		local straight = PathAround.Detour({ Vector2.new(5, -20), Vector2.new(5, 20) }, { disc }, 1)
		Equal(#straight, 2)
		-- Bout dans le disque : laissé tel quel.
		Equal(#PathAround.Detour({ Vector2.new(0, 0.5), Vector2.new(0, 20) }, { disc }, 1), 2)
	end)

	test("Passants : la marche du nouveau début ne traverse plus le grand sapin ni le feu de camp", function()
		with(true, function()
			local discs, margin = NewStartLayout.WalkObstacles()
			assert(discs, "obstacles du nouveau début")
			local layout = NewStartLayout.Layout()
			local tree = layout.plazaTree.center * S
			local reach = (layout.plazaTree.radius + margin) * S
			local fire = layout.campfire.center * S
			local fireReach = (layout.campfire.radius + margin) * S
			local places = VisitorPlaces.Empty()
			places.slope = { Vector2.new(18, 300) * S, Vector2.new(4, 8) * S }
			local stages = VisitorTypes.Stages
			for _, stage in { stages.WalkIn, stages.WalkOut, stages.LeaveLost } do
				for step = 0, 200 do
					local point = VisitorPlaces.LocalPosition(places, stage, 0, step / 200, 1)
					True((point - tree).Magnitude >= reach - 0.05, `étape {stage} à {step / 200} : hors du sapin`)
					True((point - fire).Magnitude >= fireReach - 0.05, `étape {stage} à {step / 200} : hors du feu`)
				end
			end
			-- Les bouts ne bougent pas : même départ (navette), même arrivée (file du guichet) qu'avant.
			local entrance = NewStartLayout.VisitorEntrance() * S
			local queue = VisitorPlaces.LocalPosition(places, stages.TicketQueue, 3, 0, 1)
			Near((VisitorPlaces.LocalPosition(places, stages.WalkIn, 0, 0, 1) - entrance).Magnitude, 0, 1e-3, "départ")
			Near((VisitorPlaces.LocalPosition(places, stages.WalkIn, 0, 1, 1) - queue).Magnitude, 0, 1e-3, "arrivée")
			-- Cause du défaut : la ligne droite d'avant passait à moins d'un mètre du centre du sapin.
			True(PathAround.Distance(entrance, queue, tree) < reach, "l'ancienne ligne droite coupait le sapin")
		end)
		-- Drapeau éteint : aucun obstacle, ligne droite comme avant.
		with(false, function()
			local discs = NewStartLayout.WalkObstacles()
			Nil(discs, "ancien début inchangé")
		end)
	end)
end
