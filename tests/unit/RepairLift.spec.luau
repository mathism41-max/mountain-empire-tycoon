--!strict
-- RepairLift.spec : réparation du téléski de la boucle du début (2026-12-18, Config/RepairLift, Utilities/RepairLiftRules) : décor montré (abîmé, réparé, aucun), même ligne que le vrai téléski, geste en 3 appuis (appuis en trop ignorés, pose continue), choc de caméra, réglages des cadres, câbles détendus, lampes. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config.RepairLift)
local Economy = require(Shared.Config.Economy)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local HandsOnTrack = require(Shared.Utilities.HandsOnTrack)
local HeritageBoltRules = require(Shared.Utilities.HeritageBoltRules)
local NewStart = require(Shared.Config.NewStart)
local RepairLiftRules = require(Shared.Utilities.RepairLiftRules)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local R = RepairLiftRules

local function stage(patch: { [string]: any }): string
	local input: any = { on = true, awakening = true, pending = false, repaired = false, lifts = 0 }
	for key, value in patch do
		input[key] = value
	end
	return R.Stage(input)
end

return function(test: TestKit.TestFn)
	test("RepairLift : décor abîmé seulement pendant l'attente, jamais avec un vrai téléski", function()
		Equal(stage({ pending = true }), "Rusty", "réparation en attente")
		Equal(stage({ repaired = true }), "Repaired", "réparé, téléski pas encore accordé")
		Equal(stage({}), "None", "ni en attente ni réparé")
		Equal(stage({ pending = true, on = false }), "None", "boucle éteinte")
		Equal(stage({ pending = true, awakening = false }), "None", "Réveil fini")
		Equal(stage({ repaired = true, lifts = 1 }), "None", "vrai téléski posé : pas de doublon")
		Equal(stage({ pending = true, lifts = 1 }), "None", "téléski déjà là")
		Equal(R.RuinName, "HeritageRuin", "nom convenu avec la cinématique d'ouverture")
	end)

	test("RepairLift : même ligne que le vrai téléski (raccourci ou entier)", function()
		local line = NewStart.Layout.liftLine
		local function real(path: { Vector2 }): Vector2
			return HandsOnTrack.LiftTop(
				path,
				line.bottom,
				line.top,
				HandsOnStart.LiftTopShare,
				Economy.Lift.MinLength,
				Economy.Slope.StationReach - 1
			)
		end
		local bottom, before = R.LineMeters(nil, line.bottom, line.top)
		Equal(bottom, line.bottom, "gare aval")
		Equal(before, real(HandsOnStart.GreenAPath), "avant la piste : la verte A du PC")
		True((before - bottom).Magnitude < (line.top - bottom).Magnitude, "ligne raccourcie")
		local old = NewStart.Layout.guideSlope
		local _, after = R.LineMeters(old, line.bottom, line.top)
		Equal(after, real(old), "ancien tracé : même règle que PadService")
	end)

	test("RepairLift : 3 appuis, ceux de trop sont ignorés", function()
		local gesture, click = R.Press(R.NewGesture(), 10, 0.28)
		Equal(click, 1, "1er appui")
		local same, extra = R.Press(gesture, 10.5)
		Nil(extra, "appui pendant l'animation")
		Equal(same, gesture, "état inchangé")
		local second, two = R.Press(gesture, 10.28 + Config.ClickSeconds + 0.001)
		Equal(two, 2, "2e appui après l'animation")
		local third, three = R.Press(second, 30)
		Equal(three, 3, "3e appui, même longtemps après : pas de rythme")
		local _, four = R.Press(third, 60)
		Nil(four, "jamais de 4e")
	end)

	test("RepairLift : le boulon tourne de trois quarts de tour, sans saut entre deux appuis", function()
		local quarter = math.pi / 2
		Equal(R.Pose(0, 0).turn, 0, "au repos")
		for click = 1, 3 do
			local first, last = R.Pose(click, 0), R.Pose(click, Config.ClickSeconds)
			Near(first.turn, (click - 1) * quarter, 1e-6, `départ de l'appui {click}`)
			Near(last.turn, click * quarter, 1e-6, `fin de l'appui {click}`)
			Near(first.pull, 0, 1e-6, "épaule au repos au départ")
			Near(last.pull, 0, 1e-6, "épaule au repos à la fin")
			Near(R.Pose(click, 60).turn, click * quarter, 1e-6, "la pose tient tant qu'on n'appuie pas")
			local strike = R.StrikeAt(click)
			True(strike > 0 and strike < Config.ClickSeconds, "temps fort pendant l'animation")
		end
		Near(R.Pose(1, Config.ClickSeconds).grip, 0, 1e-6, "le gant s'est replacé")
		Near(R.Pose(2, 0).grip, 0, 1e-6, "et repart de là")
		True(R.Pose(2, 0.3).pull > R.Pose(1, 0.3).pull, "le 2e est plus dur : l'épaule recule")
		True(R.Pose(2, 0.25).tremble > 0.5, "la clé tremble au 2e")
		Equal(R.Pose(1, 0.25).tremble, 0, "pas au 1er")
	end)

	test("RepairLift : petit choc de caméra, 2 à 3 pixels, amorti", function()
		local fov = 46
		local pixel = math.rad(fov) / 1080
		local biggest = 0
		for index = 0, 60 do
			local yaw, pitch = R.Shake(index / 100, Config.ShakePixels, fov)
			biggest = math.max(biggest, math.abs(yaw) / pixel, math.abs(pitch) / pixel)
		end
		True(biggest >= 2 and biggest <= 3, `{biggest} px`)
		Equal(R.Shake(Config.ShakeSeconds, Config.ShakePixels, fov), 0, "fini")
		Equal(R.Shake(-1, Config.ShakePixels, fov), 0, "pas avant le coup")
	end)

	test("RepairLift : bulle à 2 ou 3 pas, dans la portée du serveur, sans clignoter", function()
		True(R.Near(Config.OfferStuds, false), "à portée")
		True(not R.Near(Config.OfferStuds + 0.5, false), "trop loin pour apparaître")
		True(R.Near(Config.OfferStuds + 0.5, true), "déjà là : elle reste")
		True(not R.Near(Config.OfferLeaveStuds + 0.1, true), "puis disparaît")
		True(not R.Near(nil, true) and not R.Near(0 / 0, true), "distance inconnue")
		-- Le serveur refuse au-delà de ButtonDistance (+ marge) : la bulle ne peut pas être proposée hors de portée.
		True(Config.OfferLeaveStuds < HeritageBoltRules.Tuning.ButtonDistance, "portée du serveur")
	end)

	test("RepairLift : réglages des cadres (MET_Debug RepairView)", function()
		for _, key in R.TuneKeys do
			Equal(R.Default(key), (Config.View :: any)[key], key)
			Equal(R.Value(key, nil), R.Default(key), `{key} sans réglage`)
		end
		local count = 0
		for _ in Config.View :: any do
			count += 1
		end
		Equal(#R.TuneKeys, count, "chaque valeur du cadre se règle")
		Equal(R.Value("CloseFov", 5), 20, "champ borné")
		Equal(R.Value("BackZ", -30), -30, "valeur réglée")
		Equal(R.Value("BackZ", 0 / 0), R.Default("BackZ"), "nombre illisible")
		Nil(R.Default("Inconnu"), "réglage inconnu")
	end)

	test("RepairLift : câbles détendus, perches de travers", function()
		local a, b = Vector3.new(0, 10, 0), Vector3.new(0, 20, 40)
		local points = R.Sag(a, b, 3, 4)
		Equal(#points, 5, "segments + 1")
		Equal(points[1], a, "départ sur l'appui")
		Equal(points[5], b, "arrivée sur l'appui")
		Near(points[3].Y, 12, 1e-4, "3 studs plus bas au milieu")
		local ruin = Config.Ruin
		for index = 1, 12 do
			local roll = R.Tilt(index)
			True(
				math.abs(roll) >= math.rad(ruin.HangerTiltMin) and math.abs(roll) <= math.rad(ruin.HangerTiltMax),
				`perche {index}`
			)
		end
	end)

	test("RepairLift : lampes une à une pendant le recul, départ en douceur", function()
		local times = R.LampTimes(5)
		Equal(#times, 5, "5 lampes")
		Near(times[1], Config.LampFirstDelay, 1e-6, "première")
		for index = 2, #times do
			True(times[index] > times[index - 1], "l'une après l'autre")
		end
		True(times[5] <= Config.RecoilSeconds, "toutes allumées avant le retour")
		Equal(#R.LampTimes(0), 0, "aucune lampe")
		Equal(#R.LampTimes(1), 1, "une seule")
		Near(R.SpinUp(0), 0, 1e-6, "arrêté")
		Near(R.SpinUp(10), 1, 1e-6, "pleine vitesse")
		Equal(R.Fade(2), 1, "caché contre la caméra")
		Equal(R.Fade(12), 0, "visible de loin")
		local total = Config.CameraInSeconds
			+ Config.Clicks * Config.ClickSeconds
			+ Config.HoldAfterClacSeconds
			+ Config.RecoilSeconds
			+ Config.CameraOutSeconds
		True(total > 4 and total <= 6.5, `environ 6 s du gros plan au retour ({total})`)
		True(World.StudsPerMeter > 0, "échelle")
	end)

	test("RepairLift : 5 sons, aucun son par défaut", function()
		local names = { "Grincement1", "Grincement2", "Clac", "Moteur", "Lampes" }
		for _, name in names do
			True(Config.Sounds[name] ~= nil, name)
			Equal(typeof(Config.Sounds[name].id), "string", name)
		end
	end)
end
