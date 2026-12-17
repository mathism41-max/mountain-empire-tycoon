--!strict
-- HandsOnShapes.spec : les 2 formes prédéfinies de la 1re piste verte (Utilities/HandsOnShapes, interrupteur de
-- session « HandsOnShapes », 2026-12-17) : mêmes extrémités, deux fois moins sinueux, dans la zone des pistes, loin
-- des bâtiments, sans croiser le téléski ni les vertes B et C ; validateur de la Remote ; étapes de la Carte.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local HandsOnShapes = require(Shared.Utilities.HandsOnShapes)
local HandsOnStart = require(Shared.Config.HandsOnStart)
local MapSketchRules = require(Shared.Utilities.MapSketchRules)
local Network = require(Shared.Types.Network)
local NewStart = require(Shared.Config.NewStart)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local H = HandsOnShapes
local GUIDES: { [string]: { Vector2 } } = {
	["nouveau début"] = NewStart.Layout.guideSlope,
	["ancien début"] = ValleyTemplate.GuideSlope,
	["boucle du début (verte A, 17/12)"] = HandsOnStart.GreenAPath,
}

return function(test: TestKit.TestFn)
	test("HandsOnShapes : liste fermée de 2 formes, validateur strict de la Remote", function()
		Equal(table.concat(H.Ids, ","), "S,Soft")
		Equal(H.Default, "S")
		True(table.isfrozen(H.Ids))
		True(H.Valid("S") and H.Valid("Soft"))
		for _, bad in { "", "s", "soft", "Soft ", "GreenSlope", 1, true, {}, Vector2.zero } :: { any } do
			True(not H.Valid(bad), `refusé : {tostring(bad)}`)
			True(not H.ValidArgs(bad), `argument refusé : {tostring(bad)}`)
		end
		True(not H.Valid(nil) and not H.ValidArgs() and not H.ValidArgs(nil))
		True(H.ValidArgs("S") and H.ValidArgs("Soft"))
		True(not H.ValidArgs("S", "Soft"), "un seul argument")
		True(not H.ValidArgs("S", nil), "un seul argument, même vide")
		Equal(H.Other("S"), "Soft")
		Equal(H.Other("Soft"), "S")
		Equal(H.Other("?"), "S")
		-- Remote au catalogue : client -> serveur, débit bas.
		local spec = Network.Remotes[Network.Names.HandsOnShape]
		Equal(spec.direction, "ToServer")
		True(spec.rateLimit ~= nil and spec.rateLimit.capacity <= 2 and spec.rateLimit.refillPerSecond <= 1)
	end)

	test(
		"HandsOnShapes : « en S » = le tracé actuel ; « droite douce » = mêmes bouts, 2 fois moins sinueuse",
		function()
			for label, guide in GUIDES do
				local s, soft = H.Points(guide, "S"), H.Points(guide, "Soft")
				True(s ~= guide and soft ~= guide, `{label} : copies`)
				Equal(#s, #guide, label)
				Equal(#soft, #guide, label)
				for index, point in guide do
					Equal(s[index], point, `{label} : S point {index}`)
				end
				Equal(soft[1], guide[1], `{label} : même départ`)
				Equal(soft[#soft], guide[#guide], `{label} : même arrivée`)
				Near(H.Sinuosity(soft), H.Sinuosity(guide) * 0.5, 1e-6, `{label} : sinuosité divisée par 2`)
				True(H.Sinuosity(guide) > 10, `{label} : le tracé actuel est bien sinueux`)
				-- Longueur plausible : entre la ligne droite et le tracé actuel, à moins de 10 % de celui-ci.
				local chord = (guide[#guide] - guide[1]).Magnitude
				True(H.Length(soft) >= chord and H.Length(soft) < H.Length(guide), `{label} : longueur`)
				True(H.Length(soft) > H.Length(guide) * 0.9, `{label} : longueur proche du tracé actuel`)
				-- Toujours en descente sur le plan (z décroît), comme le tracé actuel.
				for index = 2, #soft do
					True(soft[index].Y < soft[index - 1].Y, `{label} : descente, point {index}`)
				end
				-- Forme inconnue : le tracé actuel.
				Equal(H.Points(guide, "?")[2], guide[2])
				Equal(H.Points(guide, nil)[2], guide[2])
			end
			-- Tracé de 2 points : rien à adoucir.
			local two = { Vector2.new(0, 10), Vector2.new(0, 0) }
			Equal(H.Points(two, "Soft")[1], two[1])
			Equal(H.Points(two, "Soft")[2], two[2])
		end
	)

	test(
		"HandsOnShapes : dans la zone des pistes, hors des bâtiments, sans croiser téléski ni vertes B et C",
		function()
			for label, guide in GUIDES do
				for _, id in H.Ids do
					local points = H.Points(guide, id)
					local inSlope, inBuilding = false, false
					for _, zone in ValleyTemplate.Zones do
						if zone.kind == "Slope" and H.Inside(points, zone.min, zone.max) then
							inSlope = true
						end
						if zone.kind == "Building" then
							for _, point in points do
								inBuilding = inBuilding or H.Inside({ point }, zone.min, zone.max)
							end
						end
					end
					True(inSlope, `{label} {id} : tout le tracé dans une zone de piste`)
					True(not inBuilding, `{label} {id} : aucun point dans la zone des bâtiments`)
					True(not H.Crosses(points, HandsOnStart.GreenBPath), `{label} {id} : ne croise pas la verte B`)
					True(not H.Crosses(points, HandsOnStart.GreenCPath), `{label} {id} : ne croise pas la verte C`)
				end
			end
			-- Téléski réparé (ligne fixe du nouveau début) : jamais croisé, et « droite douce » n'en est pas plus près
			-- aux deux gares (mêmes bouts).
			local line = { NewStart.Layout.liftLine.bottom, NewStart.Layout.liftLine.top }
			local guide = NewStart.Layout.guideSlope
			local soft = H.Points(guide, "Soft")
			True(not H.Crosses(guide, line) and not H.Crosses(soft, line), "téléski non croisé")
			Near(H.Distance(soft, line[1]), H.Distance(guide, line[1]), 1e-6, "gare aval : même distance")
			True(H.Distance(soft, NewStart.Layout.counterMat) > 30, "loin du guichet")
		end
	)

	test(
		"HandsOnShapes : la forme d'une piste posée se retrouve par ses points (aucun champ de sauvegarde)",
		function()
			for label, guide in GUIDES do
				local studs = table.create(#guide)
				for index, point in guide do
					studs[index] = point * 2.5
				end
				Equal(H.Identify(studs, H.Points(studs, "S"), 1), "S", label)
				Equal(H.Identify(studs, H.Points(studs, "Soft"), 1), "Soft", label)
				-- Points arrondis au dixième de stud (comme la sauvegarde) : toujours reconnus.
				local rounded = H.Points(studs, "Soft")
				for index, point in rounded do
					rounded[index] = Vector2.new(math.round(point.X * 10) / 10, math.round(point.Y * 10) / 10)
				end
				Equal(H.Identify(studs, rounded, 1), "Soft", label)
				-- Autre tracé, autre nombre de points : ni l'une ni l'autre.
				local moved = H.Points(studs, "S")
				moved[2] += Vector2.new(20, 0)
				Nil(H.Identify(studs, moved, 1), label)
				Nil(H.Identify(studs, { studs[1], studs[#studs] }, 1), label)
				Nil(H.Identify({}, {}, 1), label)
			end
		end
	)

	test("HandsOnShapes : outils de géométrie (croisement, distance, rectangle)", function()
		local a = { Vector2.new(0, 0), Vector2.new(10, 10) }
		True(H.Crosses(a, { Vector2.new(0, 10), Vector2.new(10, 0) }), "croix")
		True(H.Crosses(a, { Vector2.new(10, 10), Vector2.new(20, 0) }), "bout commun")
		True(not H.Crosses(a, { Vector2.new(0, 5), Vector2.new(4, 9) }), "parallèle à côté")
		True(not H.Crosses(a, { Vector2.new(20, 0), Vector2.new(30, 10) }), "loin")
		Near(H.Distance(a, Vector2.new(0, 10)), math.sqrt(50), 1e-6)
		Near(H.Distance(a, Vector2.new(13, 14)), 5, 1e-6)
		Equal(H.Length({ Vector2.new(0, 0), Vector2.new(3, 4), Vector2.new(3, 10) }), 11)
		True(H.Inside(a, Vector2.new(0, 0), Vector2.new(10, 10)))
		True(not H.Inside(a, Vector2.new(1, 0), Vector2.new(10, 10)))
		True(not H.Inside({}, Vector2.new(0, 0), Vector2.new(10, 10)))
	end)

	test("MapSketchRules : étape « Forme » seulement quand elle est demandée", function()
		Equal(table.concat(MapSketchRules.Steps, ","), "Choose,Confirm")
		Equal(MapSketchRules.NextStep("Choose"), "Confirm")
		Equal(MapSketchRules.NextStep("Choose", false), "Confirm")
		Nil(MapSketchRules.NextStep("Confirm"))
		Equal(table.concat(MapSketchRules.ShapeSteps, ","), "Choose,Shape")
		Equal(MapSketchRules.NextStep("Choose", true), "Shape")
		Nil(MapSketchRules.NextStep("Shape", true), "valider la forme envoie l'achat")
		Nil(MapSketchRules.NextStep("Shape"), "étape inconnue de la liste courte : rien après")
	end)
end
