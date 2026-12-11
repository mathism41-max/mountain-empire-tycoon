--!strict
-- ChimneySmoke.spec : fumée des cheminées après le Play du 2026-12-11 (SmokeDump « 0/0 cheminées ») : point estimé des bâtiments sans repère (Config/SnowLife.Smoke.BuildingChimneys, SnowLifeRules.ChimneyPoint, ProbeOffsets) et maisons du village de la vallée du joueur (SnowLifeRules.VillageSmokeEligible). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local SnowLife = require(ReplicatedStorage.Shared.Config.SnowLife)
local SnowLifeRules = require(ReplicatedStorage.Shared.Utilities.SnowLifeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local CFG = SnowLife.Smoke

return function(test: TestKit.TestFn)
	test("BuildingChimneys : un point par genre de bâtiment existant, dans la hauteur du modèle", function()
		local count = 0
		for kind, point in CFG.BuildingChimneys do
			count += 1
			local spec = Buildings.Specs[kind]
			True(spec ~= nil, `genre inconnu : {kind}`)
			True(point.offset.Y > 0 and point.offset.Y < 40, `{kind} : hauteur`)
			-- Le point estimé tombe dans l'emprise du bâtiment (marge 2 studs).
			local half = spec.footprint / 2
			True(math.abs(point.offset.X) <= half.X + 2, `{kind} : X dans l'emprise`)
			True(math.abs(point.offset.Z) <= half.Y + 2, `{kind} : Z dans l'emprise`)
			True(#point.source > 0, `{kind} : source de l'estimation`)
		end
		True(count >= 2, "au moins la location et le café")
		True(CFG.BuildingChimneys.Rental ~= nil and CFG.BuildingChimneys.Cafe ~= nil)
		-- Décors : jamais de fumée.
		for _, decor in { "Bench", "Lamp", "Tree", "FirSmall", "Snowman" } do
			True(CFG.BuildingChimneys[decor] == nil, `pas de fumée sur {decor}`)
		end
	end)

	test("ChimneyPoint : sommet le plus haut, centre des points du dessus, relevé de lift", function()
		local hits = {
			Vector3.new(0, 12, 0), -- toit
			Vector3.new(1, 12.5, 0), -- toit
			Vector3.new(4, 15, 2), -- dessus de la cheminée
			Vector3.new(5, 15.2, 2), -- dessus de la cheminée
			Vector3.new(4.5, 14.9, 3), -- bord de la cheminée (dans la tolérance)
		}
		local p = SnowLifeRules.ChimneyPoint(hits, Vector3.new(9, 9, 9), 0.4, 0.4)
		Near(p.Y, 15.6, 1e-4) -- Vector3 en float32
		Near(p.X, 4.5, 1e-4)
		Near(p.Z, 7 / 3, 1e-4)
	end)

	test("ChimneyPoint : aucun point touché = point estimé relevé ; valeurs invalides ignorées", function()
		local p = SnowLifeRules.ChimneyPoint({}, Vector3.new(1, 14, 2), 0.4, 0.4)
		Near(p.Y, 14.4, 1e-4)
		Equal(p.X, 1)
		local q =
			SnowLifeRules.ChimneyPoint({ Vector3.new(0, 0 / 0, 0), Vector3.new(2, 10, 3) }, Vector3.zero, 0.5, 0.4)
		Near(q.Y, 10.5, 1e-4)
		Equal(q.X, 2)
	end)

	test("ProbeOffsets : grille carrée bornée à 9 x 9, centre compris", function()
		local grid = SnowLifeRules.ProbeOffsets(CFG.ProbeStuds, CFG.ProbeStep)
		local n = math.floor(CFG.ProbeStuds / CFG.ProbeStep) * 2 + 1
		Equal(#grid, n * n)
		local center = false
		for _, d in grid do
			if d == Vector2.zero then
				center = true
			end
			True(math.abs(d.X) <= CFG.ProbeStuds + 1e-9 and math.abs(d.Y) <= CFG.ProbeStuds + 1e-9)
		end
		True(center, "centre")
		Equal(#SnowLifeRules.ProbeOffsets(100, 1), 81, "borné")
		Equal(#SnowLifeRules.ProbeOffsets(3, 0), 1, "pas invalide : centre seul")
	end)

	test("VillageSmokeEligible : vallée du joueur, réveillée si exigé, jamais en double", function()
		Equal(SnowLifeRules.VillageSmokeEligible(true, true, true, false), true)
		Equal(SnowLifeRules.VillageSmokeEligible(false, true, true, false), false, "autre vallée")
		Equal(SnowLifeRules.VillageSmokeEligible(true, false, true, false), false, "endormie")
		Equal(SnowLifeRules.VillageSmokeEligible(true, false, false, false), true, "endormies permises")
		Equal(SnowLifeRules.VillageSmokeEligible(true, true, true, true), false, "déjà fumée (Life_Smoke)")
		Equal(CFG.VillageAwakeOnly, true, "réveil gardé comme signal (choix réversible)")
		True(SnowLifeRules.IsChimneyMarker("Smoke_1"), "repère des maisons")
	end)
end
