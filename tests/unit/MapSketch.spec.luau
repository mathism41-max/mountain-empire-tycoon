--!strict
-- MapSketch.spec : plan schématique de la Carte (nouvelle boucle du début, lot 3) : mise à l'échelle dans [0 ; 1], montagne en haut, brouillard par palier, un seul élément sélectionnable, étapes de l'achat. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapSketchRules = require(ReplicatedStorage.Shared.Utilities.MapSketchRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local R = MapSketchRules

return function(test: TestKit.TestFn)
	local slope = { Vector2.new(18, 300), Vector2.new(-40, 200), Vector2.new(-20, 100), Vector2.new(4, 8) }
	local items = R.StartItems(Vector2.new(20, -38), Vector2.new(20, -34), Vector2.new(36, -36), slope)

	test("Carte : tout tient dans le carré, même échelle, montagne en haut", function()
		local shapes = R.Fit(items, 0.1)
		Equal(#shapes, 4)
		for _, shape in shapes do
			for _, p in shape.points do
				True(p.X >= 0.1 - 1e-6 and p.X <= 0.9 + 1e-6, `{shape.id} : x dans la marge`)
				True(p.Y >= 0.1 - 1e-6 and p.Y <= 0.9 + 1e-6, `{shape.id} : y dans la marge`)
			end
		end
		local green = R.Selectable(shapes, "GreenSlope")
		True(green ~= nil, "la piste verte est sur la Carte")
		local g = green :: MapSketchRules.Shape
		Equal(#g.points, 4)
		True(g.points[1].Y < g.points[4].Y, "le haut de la piste est en haut de l'écran")
		Near(g.points[1].Y, 0.1, 1e-6, "le point le plus haut touche la marge")
		-- Même échelle sur les deux axes : 338 m de haut pour 0,8 ; 16 m entre guichet et location.
		local counter, rental = shapes[2], shapes[3]
		Near(rental.points[1].X - counter.points[1].X, 16 * 0.8 / 338, 1e-6)
		True(counter.points[1].Y > g.points[4].Y, "la place est sous le bas de la piste")
	end)

	test("Carte : cas vides et valeurs invalides", function()
		Equal(#R.Fit({}), 0)
		local odd = R.Fit({ { id = "A", kind = "Place", points = { Vector2.new(0 / 0, 1) }, stage = 0 } })
		Equal(#odd, 0, "un point invalide est écarté")
		local one = R.Fit({ { id = "A", kind = "Place", points = { Vector2.new(5, 5) }, stage = 0 } })
		Near(one[1].points[1].X, 0.5, 1e-6, "un seul point : au centre")
		Near(one[1].points[1].Y, 0.5, 1e-6)
		Equal(#R.StartItems(Vector2.zero, Vector2.zero, Vector2.zero, {}), 3, "sans tracé : pas de piste")
		-- Lot 5 : les tracés des vertes B et C s'ajoutent, un tracé d'un seul point est ignoré.
		local more = R.StartItems(Vector2.zero, Vector2.zero, Vector2.zero, {}, {
			{ id = "GreenB", points = { Vector2.new(0, 10), Vector2.new(5, 0) } },
			{ id = "GreenC", points = { Vector2.new(1, 1) } },
		})
		Equal(#more, 4)
		Equal(more[4].id, "GreenB")
		Equal(more[4].kind, "Slope")
	end)

	test("Carte : « toi » placé à partir de deux repères du monde", function()
		-- Plan tourné d'un quart de tour et agrandi 2,5 fois (mètres -> studs), décalé de (1000 ; -400).
		local function toWorld(p: Vector2): Vector2
			return Vector2.new(1000 - p.Y * 2.5, -400 + p.X * 2.5)
		end
		local a, b = slope[1], slope[4]
		local me = Vector2.new(26, -28)
		local found = R.Locate(toWorld(a), toWorld(b), a, b, toWorld(me))
		True(found ~= nil, "placé")
		Near((found :: Vector2).X, 26, 1e-6)
		Near((found :: Vector2).Y, -28, 1e-6)
		Nil(R.Locate(toWorld(a), toWorld(a), a, b, toWorld(me)), "repères confondus : pas de point")
		Nil(R.Locate(toWorld(a), toWorld(b), a, b, Vector2.new(0 / 0, 0)), "position invalide : pas de point")
		-- Projection dans le carré : le même calcul que les formes ; hors du plan : ramené au bord.
		local shapes, project = R.Fit(items, 0.1)
		local counter = project(Vector2.new(20, -38))
		True(counter ~= nil and (counter - shapes[2].points[1]).Magnitude < 1e-6, "même place que le guichet")
		local far = project(Vector2.new(5000, 5000))
		True(far ~= nil and far.X <= 1 and far.Y >= 0, "hors du plan : au bord")
		local _, none = R.Fit({})
		Nil(none(Vector2.zero), "plan vide : aucun point")
	end)

	test("Carte : brouillard par palier, un seul élément sélectionnable, étapes", function()
		local shapes = R.Fit(items)
		True(R.Lit(shapes[1], 0), "palier 0 : la place est en couleur")
		Equal(R.Lit({ id = "Later", kind = "Building", points = {}, stage = 2 }, 0), false, "le reste : brouillard")
		Nil(R.Selectable(shapes, nil), "rien à vendre : rien à choisir")
		Nil(R.Selectable(shapes, "Unknown"))
		Equal(R.Steps[1], "Choose")
		Equal(R.NextStep("Choose"), "Confirm", "un appui choisit, le suivant valide")
		Nil(R.NextStep("Confirm"), "après Valider : l'achat part au serveur")
	end)
end
