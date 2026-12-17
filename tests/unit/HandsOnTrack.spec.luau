--!strict
-- HandsOnTrack.spec : storyboard de la boucle du début (2026-12-17, Utilities/HandsOnTrack) : téléski du début raccourci et toujours relié à la verte A, couloir réservé autour du téléski (aucune verte dedans, la verte B n'est plus posée sur lui), vertes A, B et C qui ne se croisent pas, 1er skieur = dernier client servi, planque du PC (place, porte, vue 1re personne). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Economy = require(Shared.Config.Economy)
local HandsOnRules = require(Shared.Utilities.HandsOnRules)
local HandsOnShapes = require(Shared.Utilities.HandsOnShapes)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local HandsOnTrack = require(Shared.Utilities.HandsOnTrack)
local NewStart = require(Shared.Config.NewStart)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local T = HandsOnTrack
local C = HandsOnStart
local BOTTOM, TOP = NewStart.Layout.liftLine.bottom, NewStart.Layout.liftLine.top
local REACH = Economy.Slope.StationReach - 1 -- même marge que PadService
local HALF = C.LiftCorridorStuds / World.StudsPerMeter -- couloir réservé, en mètres
local PATHS: { [string]: { Vector2 } } = { A = C.GreenAPath, B = C.GreenBPath, C = C.GreenCPath }

local function shortTop(): Vector2
	return T.ShortLift(BOTTOM, TOP, C.LiftTopShare, Economy.Lift.MinLength)
end

return function(test: TestKit.TestFn)
	test("HandsOnTrack : distances entre segments et couloir réservé (règle pure)", function()
		local a, b = Vector2.new(0, 0), Vector2.new(10, 0)
		Equal(T.SegmentGap(a, b, Vector2.new(5, -5), Vector2.new(5, 5)), 0, "croix")
		Equal(T.SegmentGap(a, b, Vector2.new(10, 0), Vector2.new(20, 5)), 0, "bout commun")
		Near(T.SegmentGap(a, b, Vector2.new(0, 3), Vector2.new(10, 3)), 3, 1e-9, "parallèles")
		Near(T.SegmentGap(a, b, Vector2.new(13, 4), Vector2.new(20, 4)), 5, 1e-9, "bout à bout")
		Equal(T.SegmentGap(a, b, Vector2.new(2, 0), Vector2.new(5, 0)), 0, "alignés, l'un sur l'autre")
		-- Le couloir compte les POINTS et les SEGMENTS : un tracé qui traverse la ligne entre deux points est refusé.
		local across = { Vector2.new(5, 20), Vector2.new(5, -20) }
		True(not T.ClearOfLift(across, a, b, 1), "segment qui traverse")
		True(not T.ClearOfLift({ Vector2.new(5, 20), Vector2.new(5, 0.5) }, a, b, 1), "point dans le couloir")
		True(T.ClearOfLift({ Vector2.new(5, 20), Vector2.new(5, 1.5) }, a, b, 1), "hors du couloir")
		True(
			T.ClearOfLift({ Vector2.new(12, 0), Vector2.new(20, 0) }, a, b, 1),
			"dans l'axe, au-delà de la gare amont"
		)
		True(not T.ClearOfLift({ Vector2.new(5, 20) }, a, b, 1), "un seul point : pas un tracé")
		Equal(T.PathsGap(across, { a, b }), 0)
		Near(T.PathsGap({ Vector2.new(0, 4), Vector2.new(10, 4) }, { a, b }), 4, 1e-9)
	end)

	test("HandsOnTrack : aucune verte (A, B, C) dans le couloir du téléski ; elles ne se croisent pas", function()
		True(C.LiftCorridorStuds >= 10, "couloir d'au moins 10 studs de chaque côté")
		local short = shortTop()
		for name, path in PATHS do
			-- Ligne ENTIÈRE (ancien profil) et ligne raccourcie (boucle du début) : la courte est une partie de l'entière.
			True(T.ClearOfLift(path, BOTTOM, TOP, HALF), `verte {name} : hors du couloir (ligne entière)`)
			True(T.ClearOfLift(path, BOTTOM, short, HALF), `verte {name} : hors du couloir (ligne courte)`)
			True(not HandsOnShapes.Crosses(path, { BOTTOM, TOP }), `verte {name} : ne croise pas le téléski`)
		end
		-- La forme « droite douce » de la verte A non plus.
		True(
			T.ClearOfLift(HandsOnShapes.Points(C.GreenAPath, "Soft"), BOTTOM, TOP, HALF),
			"verte A douce : hors du couloir"
		)
		-- Entre elles : aucun croisement, et deux rubans (14 studs de large) ne se touchent pas.
		local ribbon = 14 / World.StudsPerMeter
		for _, pair in { { "A", "B" }, { "A", "C" }, { "B", "C" } } do
			local gap = T.PathsGap(PATHS[pair[1]], PATHS[pair[2]])
			True(not HandsOnShapes.Crosses(PATHS[pair[1]], PATHS[pair[2]]), `{pair[1]} et {pair[2]} ne se croisent pas`)
			True(gap > ribbon, `{pair[1]} et {pair[2]} : {gap} m entre les tracés (plus d'un ruban)`)
		end
		-- Constat du 17/12 : l'ancienne fin de la verte B (20 ; 16) était SUR la ligne du téléski.
		local oldB = { Vector2.new(70, 270), Vector2.new(78, 170), Vector2.new(52, 80), Vector2.new(20, 16) }
		True(not T.ClearOfLift(oldB, BOTTOM, TOP, HALF), "l'ancienne verte B est bien refusée par la règle")
	end)

	test("HandsOnTrack : téléski du début raccourci, la verte A le suit (reliée aux deux gares)", function()
		local short = shortTop()
		local full = (TOP - BOTTOM).Magnitude
		local kept = (short - BOTTOM).Magnitude
		True(kept < full, "plus court que la ligne fixe")
		Near(kept, math.max(full * C.LiftTopShare, Economy.Lift.MinLength + T.MinLengthSlack), 1e-6)
		True(kept >= Economy.Lift.MinLength + T.MinLengthSlack, "jamais sous la longueur minimale d'un téléski")
		True(kept <= Economy.Lift.MaxLength, "jamais au-delà de la longueur maximale")
		-- Sur la ligne fixe : même direction, gare aval inchangée.
		Near((short - BOTTOM).Unit:Dot((TOP - BOTTOM).Unit), 1, 1e-9, "dans l'axe")
		-- Réglages limites : ligne entière, ou longueur minimale.
		Equal(T.ShortLift(BOTTOM, TOP, 1, Economy.Lift.MinLength), TOP)
		Near((T.ShortLift(BOTTOM, TOP, 0.01, Economy.Lift.MinLength) - BOTTOM).Magnitude, 160, 1e-6)
		Equal(T.ShortLift(BOTTOM, TOP, 0 / 0, Economy.Lift.MinLength), TOP, "réglage invalide : ligne entière")
		-- La verte A est reliée à la ligne courte (mêmes règles que StationRules.IsLinked, avec 1 m de marge) ...
		True(T.Linked(C.GreenAPath, BOTTOM, short, REACH), "verte A reliée aux deux gares de la ligne courte")
		True(T.Linked(HandsOnShapes.Points(C.GreenAPath, "Soft"), BOTTOM, short, REACH), "forme douce aussi")
		Equal(T.LiftTop(C.GreenAPath, BOTTOM, TOP, C.LiftTopShare, Economy.Lift.MinLength, REACH), short)
		-- ... longue d'au moins la longueur minimale d'une piste (à plat ; le relief l'allonge encore) ...
		True(
			HandsOnShapes.Length(C.GreenAPath) >= Economy.Slope.MinLength + 10,
			`verte A : {HandsOnShapes.Length(C.GreenAPath)} m à plat`
		)
		-- ... dans la zone des pistes, hors des bâtiments, et elle descend.
		local slope, building = false, false
		for _, zone in ValleyTemplate.Zones do
			if zone.kind == "Slope" and HandsOnShapes.Inside(C.GreenAPath, zone.min, zone.max) then
				slope = true
			end
			if zone.kind == "Building" then
				for _, point in C.GreenAPath do
					building = building or HandsOnShapes.Inside({ point }, zone.min, zone.max)
				end
			end
		end
		True(slope and not building, "verte A : zone des pistes, aucun point dans les bâtiments")
		for index = 2, #C.GreenAPath do
			True(C.GreenAPath[index].Y < C.GreenAPath[index - 1].Y, `verte A : descente, point {index}`)
		end
		-- Ancien tracé (profil d'avant la boucle) : pas relié à la ligne courte, le téléski garde la ligne entière.
		Equal(T.LiftTop(NewStart.Layout.guideSlope, BOTTOM, TOP, C.LiftTopShare, Economy.Lift.MinLength, REACH), TOP)
		Equal(T.LiftTop(nil, BOTTOM, TOP, C.LiftTopShare, Economy.Lift.MinLength, REACH), TOP, "aucune piste")
		-- Studs : même tracé × l'échelle, table gelée gardée.
		local studs = T.GreenAStuds(World.StudsPerMeter)
		True(table.isfrozen(studs) and studs == T.GreenAStuds(World.StudsPerMeter))
		Equal(studs[1], C.GreenAPath[1] * World.StudsPerMeter)
		True(T.GreenA() ~= C.GreenAPath and T.GreenA()[1] == C.GreenAPath[1], "copie")
	end)

	test("HandsOnTrack : 1er skieur = le dernier client servi, une fois, s'il est encore là", function()
		local keep = C.FirstSkierKeepSeconds
		Equal(T.FirstSkier({ id = 7, at = 100 }, 100, keep), 7, "servi à l'instant")
		Equal(T.FirstSkier({ id = 7, at = 100 }, 100 + keep, keep), 7, "au bout du délai")
		Nil(T.FirstSkier({ id = 7, at = 100 }, 100 + keep + 0.1, keep), "trop tard : skieurs ordinaires")
		Nil(T.FirstSkier(nil, 100, keep), "personne de servi (verte A)")
		Nil(T.FirstSkier({ id = 7, at = 100 }, 99, keep), "horloge qui recule")
		Nil(T.FirstSkier({ id = 0 / 0, at = 100 }, 100, keep))
	end)

	test("HandsOnTrack : planque du PC (place, porte vers le tapis, PC sur le bureau, vue 1re personne)", function()
		-- Nouveau début : guichet (20 ; -38), tapis (20 ; -34), location (36 ; -36).
		local counter, mat, rental = Vector2.new(20, -38), Vector2.new(20, -34), Vector2.new(36, -36)
		local p = HandsOnRules.Places(counter, mat, rental)
		Near(p.room.X, 20 - C.PcRoom.sideMeters, 1e-9, "du côté opposé à la location")
		Near(p.room.Y, -38 + C.PcRoom.backMeters, 1e-9, "derrière le comptoir, côté employé")
		Equal(p.roomDoor, Vector2.new(1, 0), "porte vers le tapis, alignée sur le guichet")
		Near((p.room - p.pc).Magnitude, C.PcRoom.ScreenBackStuds / World.StudsPerMeter, 1e-9, "PC sur le bureau")
		True((p.pc - p.room):Dot(p.roomDoor) < 0, "bureau contre le mur du fond")
		-- La pièce ne prend la place de personne : ni Léa, ni les clients servis qui partent, ni les allées N2 / N3b.
		local half = (C.PcRoom.InsideStuds / 2 + 0.4) / World.StudsPerMeter
		local function outside(point: Vector2, margin: number): boolean
			return math.abs(point.X - p.room.X) > half + margin or math.abs(point.Y - p.room.Y) > half + margin
		end
		True(outside(p.lea, 1), "Léa attend hors de la pièce")
		True(outside(p.leaveGive, 3) and outside(p.give, 3) and outside(p.stamp, 3), "service et départ dégagés")
		True(p.room.X + half < 20 - 3, "allée N2 (guichet -> gare aval) dégagée")
		True(p.room.X - half > 8 + 3, "allée N3b dégagée")
		-- Le PC s'ouvre depuis le milieu de la pièce (et pas depuis le service).
		True(C.PcReachStuds >= C.PcRoom.InsideStuds / 2, "PC à portée depuis la pièce")
		local where = HandsOnRules.Where(
			p.room * World.StudsPerMeter,
			p.stamp * World.StudsPerMeter,
			p.rack * World.StudsPerMeter,
			p.pc * World.StudsPerMeter,
			nil,
			p.give * World.StudsPerMeter
		)
		True(where.atPc == true and not where.atCounter and not where.atRack, "au milieu de la pièce : le PC")
		-- Boîte de la pièce (règle du client).
		local box = CFrame.new(10, 4.5, 10)
		local size = Vector3.new(10, 9, 10)
		True(T.InRoom(box, size, Vector3.new(12, 3, 8), 0), "dedans")
		True(not T.InRoom(box, size, Vector3.new(15.4, 3, 10), 0), "juste dehors")
		True(T.InRoom(box, size, Vector3.new(15.4, 3, 10), 0.6), "juste dehors, déjà dedans : on n'en sort pas")
		True(not T.InRoom(box, size, Vector3.new(12, 12, 8), 0), "sur le toit")
		-- Vue : 1re personne dedans, rendue ailleurs ; un autre tient la caméra (écran du PC) : bornes rendues sans pousser.
		Equal(T.RoomMode(true, true, true, false), "First")
		Equal(T.RoomMode(true, true, true, true), "Soft")
		Equal(T.RoomMode(true, true, false, false), "Normal", "sortie de la pièce")
		Equal(T.RoomMode(true, false, true, false), "Normal", "mort")
		Equal(T.RoomMode(false, true, true, false), "Normal", "boucle éteinte")
		Equal(T.ZoomBack(nil), 12)
		Equal(T.ZoomBack(0.5), 6, "jamais collé au personnage")
		Equal(T.ZoomBack(100), 24)
		-- Caméra de l'écran du PC : en recul, dans la pièce.
		True(C.PcView.PcBackStuds > 5.5, "un peu plus loin qu'avant (5,5 studs)")
		True(
			C.PcView.PcBackStuds < C.PcRoom.InsideStuds / 2 + C.PcRoom.ScreenBackStuds,
			"la caméra reste dans la pièce"
		)
	end)
end
