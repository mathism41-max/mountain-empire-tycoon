--!strict
-- SnowLife.spec : lot « monde vivant » (2026-12-10, DEC-103) : niveau d'effet selon les Paramètres, traces coupées en qualité basse et avec « Réduire les effets », surfaces de neige seulement, pool des traces (plafonds par joueur et au total, recyclage), effacement en 20 à 30 s, sapins frôlés (grille, recharge, tremblement, réduire les mouvements), fumée des cheminées (repères, soir, débit, plus proches). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Features = require(ReplicatedStorage.Shared.Config.Features)
local SnowLife = require(ReplicatedStorage.Shared.Config.SnowLife)
local SnowLifeRules = require(ReplicatedStorage.Shared.Utilities.SnowLifeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local F = SnowLife.Footprints
local T = SnowLife.TreeSnow
local S = SnowLife.Smoke

return function(test: TestKit.TestFn)
	test("Features : un drapeau par effet", function()
		Equal(typeof(Features.Footprints), "boolean", "Footprints")
		Equal(typeof(Features.TreeSnow), "boolean", "TreeSnow")
		Equal(typeof(Features.ChimneySmoke), "boolean", "ChimneySmoke")
	end)

	test("Level : Paramètres (effets visuels, performance, qualité basse)", function()
		Equal(SnowLifeRules.Level(0, false, false), "Full")
		Equal(SnowLifeRules.Level(1, false, false), "Reduced", "Réduire les effets")
		Equal(SnowLifeRules.Level(2, false, false), "Off", "effets coupés")
		Equal(SnowLifeRules.Level(0, true, false), "Reduced", "mode performance")
		Equal(SnowLifeRules.Level(0, false, true), "Reduced", "qualité basse")
		Equal(SnowLifeRules.Level(2, true, true), "Off", "coupé l'emporte")
		Equal(SnowLifeRules.Level(nil, nil, nil), "Full", "Paramètres pas encore chargés")
	end)

	test("FootprintsOn : coupées en qualité basse, avec Réduire les effets et Traces = Off", function()
		True(SnowLifeRules.FootprintsOn("Full", 1), "Short")
		True(SnowLifeRules.FootprintsOn("Full", 3), "Long")
		True(not SnowLifeRules.FootprintsOn("Full", 0), "Traces Off (préréglage Bas)")
		True(not SnowLifeRules.FootprintsOn("Reduced", 2), "Réduire les effets / qualité basse")
		True(not SnowLifeRules.FootprintsOn("Off", 2), "effets coupés")
		True(not SnowLifeRules.FootprintsOn("Full", 0 / 0), "NaN")
		True(not SnowLifeRules.FootprintsOn("Full", nil), "absent")
	end)

	test("PrintLife : 20 à 30 s en tout selon le réglage Traces", function()
		for tracks = 1, 3 do
			local hold, fade = SnowLifeRules.PrintLife(tracks)
			True(hold + fade >= 20 and hold + fade <= 30, `Traces {tracks} : {hold + fade} s`)
		end
		local shortHold = SnowLifeRules.PrintLife(1)
		local longHold = SnowLifeRules.PrintLife(3)
		True(longHold > shortHold, "Long dure plus que Short")
		Equal(SnowLifeRules.PrintLife(99), longHold, "borné à Long")
		Equal(SnowLifeRules.PrintLife(0 / 0), shortHold, "NaN : Short")
	end)

	test("PrintTransparency / PrintExpired : tenue, fondu, effacée", function()
		local base = F.BaseTransparency
		Equal(SnowLifeRules.PrintTransparency(0, 10, 8, base), base, "fraîche")
		Equal(SnowLifeRules.PrintTransparency(10, 10, 8, base), base, "fin de tenue")
		Near(SnowLifeRules.PrintTransparency(14, 10, 8, base), base + (1 - base) * 0.5, 1e-9, "mi-fondu")
		Equal(SnowLifeRules.PrintTransparency(18, 10, 8, base), 1, "effacée")
		Equal(SnowLifeRules.PrintTransparency(-1, 10, 8, base), 1, "âge négatif")
		Equal(SnowLifeRules.PrintTransparency(0 / 0, 10, 8, base), 1, "NaN")
		True(not SnowLifeRules.PrintExpired(17.9, 10, 8), "pas encore")
		True(SnowLifeRules.PrintExpired(18, 10, 8), "effacée à 18 s")
		True(SnowLifeRules.PrintExpired(0 / 0, 10, 8), "NaN : effacée")
	end)

	test(
		"Traces lisibles (Play du 2026-12-10) : plus sombres, au-dessus du relief, fraîches plus marquées",
		function()
			local base = F.BaseTransparency
			local fresh = base - F.FreshBoost
			Equal(SnowLifeRules.PrintTransparency(0, 10, 8, base, fresh, 3), fresh, "pose : plus marquée")
			Near(SnowLifeRules.PrintTransparency(1.5, 10, 8, base, fresh, 3), (fresh + base) / 2, 1e-9, "tassement")
			Equal(SnowLifeRules.PrintTransparency(3, 10, 8, base, fresh, 3), base, "tassée")
			Equal(
				SnowLifeRules.PrintTransparency(12, 10, 8, base, fresh, 3),
				base + (1 - base) * 0.25,
				"fondu inchangé"
			)
			Equal(SnowLifeRules.PrintTransparency(1, 10, 8, base, fresh, 0 / 0), base, "tassement NaN : base")
			True(F.LiftStuds >= 0.1 and F.LiftStuds <= 0.15, "dessous à 0,1-0,15 stud au-dessus du sol")
			True(F.BootSize.X >= 0.6 and F.BootSize.Z >= 1, "taille proche d'un pied R15 (0,8 × 1,2)")
			True(base <= 0.3 and fresh >= 0, "assez opaque pour se voir à 10-15 studs")
			-- Écart de luminance avec la neige du Terrain (#E3EAF4) : au moins 25 % (l'ancien #C7D4E4 en avait moins de 10 %).
			local function luma(c: Color3): number
				return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
			end
			local snow = luma(Color3.fromHex("E3EAF4"))
			True((snow - luma(F.BootColor)) / snow >= 0.25, "empreinte plus sombre que la neige")
			True((snow - luma(F.SkiColor)) / snow >= 0.2, "sillon plus sombre que la neige")
		end
	)

	test("HitVerdict : neige seulement (Terrain ou pièces Snow / Glacier)", function()
		Equal(SnowLifeRules.HitVerdict("Snow", true, true), "Accept", "terrain neige")
		Equal(SnowLifeRules.HitVerdict("Glacier", true, true), "Accept", "terrain glacier")
		Equal(SnowLifeRules.HitVerdict("Snow", false, false), "Accept", "ruban de piste (Snow, sans collision)")
		Equal(SnowLifeRules.HitVerdict("Snow", false, true), "Accept", "pièce Snow")
		Equal(SnowLifeRules.HitVerdict("Asphalt", true, true), "Reject", "route")
		Equal(SnowLifeRules.HitVerdict("Cobblestone", true, true), "Reject", "pavés")
		Equal(SnowLifeRules.HitVerdict("Slate", false, true), "Reject", "dalle")
		Equal(SnowLifeRules.HitVerdict("WoodPlanks", false, true), "Reject", "plancher / intérieur")
		Equal(SnowLifeRules.HitVerdict("Rock", true, true), "Reject", "roche")
		Equal(SnowLifeRules.HitVerdict("Grass", false, false), "Retry", "feuillage sans collision : traversé")
		Equal(SnowLifeRules.HitVerdict(nil, false, true), "Reject", "matière absente")
	end)

	test("TrackKind : skis, à pied, rien assis ou à l'arrêt", function()
		Equal(SnowLifeRules.TrackKind("Skis", false, 20), "Skis")
		Equal(SnowLifeRules.TrackKind("Foot", false, 10), "Boot")
		Equal(SnowLifeRules.TrackKind("Carry", false, 10), "Boot", "skis portés : empreintes")
		Equal(SnowLifeRules.TrackKind(nil, false, 10), "Boot", "état inconnu : empreintes")
		Equal(SnowLifeRules.TrackKind("Skis", true, 20), nil, "assis (télésiège)")
		Equal(SnowLifeRules.TrackKind("Foot", false, F.MinSpeed - 0.1), nil, "à l'arrêt")
		Equal(SnowLifeRules.TrackKind("Foot", false, 0 / 0), nil, "NaN")
	end)

	test("SkiSegment : longueur bornée selon la vitesse", function()
		Equal(SnowLifeRules.SkiSegment(0), F.SkiSegmentMin)
		Equal(SnowLifeRules.SkiSegment(1000), F.SkiSegmentMax)
		Equal(SnowLifeRules.SkiSegment(0 / 0), F.SkiSegmentMin, "NaN")
		local mid = SnowLifeRules.SkiSegment(30)
		True(mid >= F.SkiSegmentMin and mid <= F.SkiSegmentMax, "dans les bornes")
	end)

	test("Pool : plafond par joueur, réutilisation, plafond total", function()
		local pool = SnowLifeRules.NewPool(6, 4)
		local fresh = 0
		for i = 1, 4 do
			local _, isNew = SnowLifeRules.Take(pool, 1, i)
			if isNew then
				fresh += 1
			end
		end
		Equal(fresh, 4, "4 pièces créées")
		Equal(SnowLifeRules.Count(pool, 1), 4)
		-- 5e trace du joueur 1 : son plus ancien emplacement (posé à t = 1) est recyclé, aucune pièce créée.
		local slot, isNew, previous = SnowLifeRules.Take(pool, 1, 5)
		Equal(isNew, false, "recyclé")
		Equal(slot, 1, "le plus ancien")
		Equal(previous, 1)
		Equal(SnowLifeRules.Count(pool, 1), 4, "plafond par joueur")
		-- Joueur 2 : 2 nouvelles pièces (total 6), puis plafond total atteint.
		SnowLifeRules.Take(pool, 2, 6)
		SnowLifeRules.Take(pool, 2, 7)
		Equal(pool.size, 6, "plafond total")
		local _, isNew3, previous3 = SnowLifeRules.Take(pool, 3, 8)
		Equal(isNew3, false, "aucune pièce au-delà du total")
		Equal(previous3, 1, "pris au joueur qui en a le plus")
		Equal(SnowLifeRules.Count(pool), 6, "total constant")
		True(pool.size <= 6, "jamais plus de maxTotal pièces")
		-- Libération : l'emplacement libre est repris avant tout recyclage.
		SnowLifeRules.Release(pool, 6)
		Equal(SnowLifeRules.Count(pool), 5)
		local again = SnowLifeRules.Take(pool, 2, 9)
		Equal(again, 6, "emplacement libre repris")
	end)

	test("Pool : budget de la Config tenu sous charge", function()
		local pool = SnowLifeRules.NewPool(F.MaxTotal, F.MaxPerOwner)
		for i = 1, 2000 do
			SnowLifeRules.Take(pool, (i % 5) + 1, i)
		end
		True(pool.size <= F.MaxTotal, "pièces <= MaxTotal")
		for owner = 1, 5 do
			True(SnowLifeRules.Count(pool, owner) <= F.MaxPerOwner, `joueur {owner} <= MaxPerOwner`)
		end
		Equal(SnowLifeRules.Count(pool), F.MaxTotal, "pool plein")
	end)

	test("RankNearest : les plus proches dans la portée", function()
		local items = {
			{ item = "c", dist = 30 },
			{ item = "a", dist = 5 },
			{ item = "far", dist = 500 },
			{ item = "nan", dist = 0 / 0 },
			{ item = "b", dist = 10 },
		}
		local out = SnowLifeRules.RankNearest(items, 2, 100)
		Equal(#out, 2)
		Equal(out[1], "a")
		Equal(out[2], "b")
		Equal(#SnowLifeRules.RankNearest(items, 10, 100), 3, "hors portée et NaN écartés")
		Equal(#SnowLifeRules.RankNearest(items, 0, 100), 0, "aucune place")
	end)

	test("Grille des sapins : clés et voisinage", function()
		local cell = T.CellStuds
		Equal(SnowLifeRules.CellKey(1, 1, cell), SnowLifeRules.CellKey(cell - 0.01, cell - 0.01, cell), "même maille")
		True(SnowLifeRules.CellKey(-1, 1, cell) ~= SnowLifeRules.CellKey(1, 1, cell), "maille voisine (négatif)")
		True(SnowLifeRules.CellKey(1, cell, cell) ~= SnowLifeRules.CellKey(1, 0, cell), "z distingué")
		local around = SnowLifeRules.CellsAround(0, 0, cell)
		Equal(#around, 9)
		local seen: { [number]: boolean } = {}
		for _, key in around do
			True(not seen[key], "clés distinctes")
			seen[key] = true
		end
		True(seen[SnowLifeRules.CellKey(-cell, -cell, cell)] == true, "coin inclus")
		True(seen[SnowLifeRules.CellKey(5000, -12000, cell)] == nil, "loin exclu")
	end)

	test("Brushes : frôler en bougeant, à hauteur de la couronne", function()
		local speed = T.MinSpeed + 2
		True(SnowLifeRules.Brushes(3, 1, 4, 18, speed), "contre la couronne")
		True(not SnowLifeRules.Brushes(3, 1, 4, 18, T.MinSpeed - 0.5), "à l'arrêt")
		True(not SnowLifeRules.Brushes(4 * T.BrushFactor + T.BodyRadius + 0.5, 1, 4, 18, speed), "trop loin")
		True(not SnowLifeRules.Brushes(3, 30, 4, 18, speed), "au-dessus du sapin")
		True(not SnowLifeRules.Brushes(3, -10, 4, 18, speed), "en contrebas")
		True(not SnowLifeRules.Brushes(0 / 0, 1, 4, 18, speed), "NaN")
		True(not SnowLifeRules.Brushes(3, 1, 0, 18, speed), "rayon nul")
	end)

	test("Brushes : frôler à 3-4 studs du tronc suffit, même un petit sapin (finitions du 2026-12-11)", function()
		local speed = T.MinSpeed + 2
		True(T.BrushMinStuds >= 3 and T.BrushMinStuds <= 4, "portée minimale 3-4 studs")
		-- FirSnow_B (5,5 studs de large : couronne 2,75) : 0,75 × 2,75 + 1,2 = 3,26 -> portée relevée à 3,5.
		Equal(SnowLifeRules.BrushReach(2.75), T.BrushMinStuds)
		True(SnowLifeRules.Brushes(3.4, 1, 2.75, 6, speed), "petit sapin à 3,4 studs")
		True(not SnowLifeRules.Brushes(T.BrushMinStuds + 0.2, 1, 2.75, 6, speed), "petit sapin à 3,7 studs : non")
		-- Grand sapin (Fir_M, 10,4 de large) : sous les branches, portée gardée.
		Near(SnowLifeRules.BrushReach(5.2), 5.2 * T.BrushFactor + T.BodyRadius, 1e-9)
		True(SnowLifeRules.Brushes(4, 1, 5.2, 18, speed), "Fir_M à 4 studs")
		Equal(SnowLifeRules.BrushReach(0 / 0), T.BrushMinStuds, "NaN : portée minimale")
	end)

	test("Recharge, quantités et tremblement", function()
		True(SnowLifeRules.CooldownReady(10, nil), "jamais secoué")
		True(not SnowLifeRules.CooldownReady(10, 12), "en recharge")
		True(SnowLifeRules.CooldownReady(12, 12), "rechargé")
		local flakes, powder = SnowLifeRules.PuffCounts("Full")
		Equal(flakes, T.FlakesFull)
		Equal(powder, T.PowderFull)
		local rf = SnowLifeRules.PuffCounts("Reduced")
		True(rf >= 1 and rf < flakes, "réduit")
		local of, op = SnowLifeRules.PuffCounts("Off")
		Equal(of + op, 0, "coupé")
		Equal(SnowLifeRules.ShakeOffset(0.05, true), 0, "réduire les mouvements : aucun tremblement")
		Equal(SnowLifeRules.ShakeOffset(T.ShakeSeconds, false), 0, "fini")
		Equal(SnowLifeRules.ShakeOffset(-0.1, false), 0, "pas commencé")
		Equal(SnowLifeRules.ShakeOffset(0 / 0, false), 0, "NaN")
		local peak = 0
		for i = 0, 50 do
			peak = math.max(peak, math.abs(SnowLifeRules.ShakeOffset(i * T.ShakeSeconds / 50, false)))
		end
		True(peak > 0 and peak <= T.ShakeStuds + 1e-9, "amplitude bornée")
	end)

	test("Cheminées : repères, soir, débit, transparence, places", function()
		True(SnowLifeRules.IsChimneyMarker("Smoke_1"), "Smoke_1")
		True(SnowLifeRules.IsChimneyMarker("Smoke_12"), "Smoke_12")
		True(SnowLifeRules.IsChimneyMarker("ChimneySmoke"), "Chimney*")
		True(not SnowLifeRules.IsChimneyMarker("Smoke"), "Smoke sans numéro")
		True(not SnowLifeRules.IsChimneyMarker("Steam_1"), "vapeur")
		True(not SnowLifeRules.IsChimneyMarker(nil), "nil")
		-- Pièce « cheminée » d'un modèle de l'Art sans repère (finitions du 2026-12-11).
		True(SnowLifeRules.IsChimneyPartName("MET_Building_Rental_L2_Chimney"), "…_Chimney")
		True(SnowLifeRules.IsChimneyPartName("chimney_stone"), "casse ignorée")
		True(SnowLifeRules.IsChimneyPartName("Cheminee_A"), "cheminee")
		True(SnowLifeRules.IsChimneyPartName("Cheminée"), "cheminée")
		True(SnowLifeRules.IsChimneyPartName("Stovepipe"), "tuyau de poêle")
		True(not SnowLifeRules.IsChimneyPartName("Roof_Main"), "toit")
		True(not SnowLifeRules.IsChimneyPartName(42), "pas une chaîne")
		Equal(SnowLifeRules.EveningFactor(12), 0, "midi")
		Equal(SnowLifeRules.EveningFactor(21), 1, "nuit")
		Equal(SnowLifeRules.EveningFactor(2), 1, "nuit (après minuit)")
		Near(SnowLifeRules.EveningFactor(17.5), 0.5, 1e-9, "crépuscule")
		Near(SnowLifeRules.EveningFactor(7.5), 0.5, 1e-9, "aube")
		Equal(SnowLifeRules.EveningFactor(0 / 0), 0, "NaN")
		Equal(SnowLifeRules.EveningFactor(36), SnowLifeRules.EveningFactor(12), "modulo 24")
		True(SnowLifeRules.SmokeRate("Full", 1) > SnowLifeRules.SmokeRate("Full", 0), "plus dense le soir")
		Near(SnowLifeRules.SmokeRate("Reduced", 0), S.DayRate * S.ReducedFactor, 1e-9, "réduit")
		Equal(SnowLifeRules.SmokeRate("Off", 1), 0, "coupé")
		True(SnowLifeRules.SmokeTransparency(1) < SnowLifeRules.SmokeTransparency(0), "plus visible le soir")
		Equal(SnowLifeRules.SmokeSlots("Full"), S.MaxActive)
		Equal(SnowLifeRules.SmokeSlots("Reduced"), S.ReducedMaxActive)
		Equal(SnowLifeRules.SmokeSlots("Off"), 0)
	end)

	test("Sapins indexés par tranches (QA 2, S3-17)", function()
		True(T.IndexBudgetMs > 0 and T.IndexBudgetMs <= 4, "tranche sous 4 ms par image")
		True(T.IndexMinPerSlice >= 1, "avance garantie")
		Equal(SnowLifeRules.IndexContinue(0, 3500, 0, T.IndexBudgetMs, T.IndexMinPerSlice), true)
		Equal(
			SnowLifeRules.IndexContinue(T.IndexMinPerSlice, 100, T.IndexBudgetMs, T.IndexBudgetMs, T.IndexMinPerSlice),
			false,
			"budget atteint : image suivante"
		)
		Equal(
			SnowLifeRules.IndexContinue(0, 100, 50, T.IndexBudgetMs, T.IndexMinPerSlice),
			true,
			"minimum fait même au-delà du budget"
		)
		Equal(SnowLifeRules.IndexContinue(5, 0, 0, T.IndexBudgetMs, T.IndexMinPerSlice), false, "file vide")
		Equal(
			SnowLifeRules.IndexContinue(T.IndexMinPerSlice, 10, 0 / 0, T.IndexBudgetMs, T.IndexMinPerSlice),
			false,
			"temps illisible : arrêt"
		)
		-- 3 500 sapins à 0,05 ms chacun : nombre d'images, jamais plus de budget + un sapin par image.
		local left, frames, worst = 3500, 0, 0
		while left > 0 do
			local done, elapsed = 0, 0
			while SnowLifeRules.IndexContinue(done, left, elapsed, T.IndexBudgetMs, T.IndexMinPerSlice) do
				done += 1
				left -= 1
				elapsed += 0.05
			end
			worst = math.max(worst, elapsed)
			frames += 1
		end
		True(worst <= T.IndexBudgetMs + 0.05 + 1e-9, "tranche bornée")
		True(frames <= 200, "indexation finie en quelques secondes")
	end)
end
