--!strict
-- StationCodec.spec : tests du codage compact de la station, format v2 (aller-retour, demi-stud, niveau/prix payé/offerte, décodage défensif, plafonds). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function sampleStation(): Station.StationData
	return {
		nextId = 5,
		buildings = {
			{ id = 1, kind = "Rental", x = 10.5, z = -20, rot = 0, level = 2, paid = 16_500, gifted = false },
			{ id = 2, kind = "Cafe", x = -4095.5, z = 4096, rot = 23, level = 1, paid = 10_000, gifted = false },
		},
		slopes = {
			{
				id = 3,
				width = 12.5,
				paid = 6_500,
				points = { Vector2.new(0, 0), Vector2.new(30.5, -60), Vector2.new(50, -120) },
			},
		},
		lifts = {
			{
				id = 4,
				kind = "TBar",
				bottom = Vector2.new(5, -110),
				top = Vector2.new(2.5, 10),
				level = 2,
				paid = 25_000,
			},
		},
	}
end

return function(test: TestKit.TestFn)
	test("aller-retour exact pour des coordonnées au demi-stud", function()
		local original = sampleStation()
		local encoded, droppedEncode = StationCodec.Encode(original)
		Equal(droppedEncode, 0, "rien écarté au codage")
		local decoded, droppedDecode = StationCodec.Decode(encoded)
		Equal(droppedDecode, 0, "rien écarté au décodage")
		Equal(decoded.nextId, 5)
		Equal(#decoded.buildings, 2)
		Equal(decoded.buildings[1].kind, "Rental")
		Equal(decoded.buildings[1].x, 10.5)
		Equal(decoded.buildings[1].z, -20)
		Equal(decoded.buildings[2].x, -4095.5)
		Equal(decoded.buildings[2].rot, 23)
		Equal(decoded.buildings[1].level, 2)
		Equal(decoded.buildings[1].paid, 16_500)
		Equal(decoded.buildings[1].gifted, false)
		Equal(#decoded.slopes, 1)
		Equal(decoded.slopes[1].width, 12.5)
		Equal(decoded.slopes[1].paid, 6_500)
		Equal(#decoded.slopes[1].points, 3)
		Equal(decoded.slopes[1].points[2], Vector2.new(30.5, -60))
		Equal(decoded.lifts[1].kind, "TBar")
		Equal(decoded.lifts[1].bottom, Vector2.new(5, -110))
		Equal(decoded.lifts[1].top, Vector2.new(2.5, 10))
		Equal(decoded.lifts[1].level, 2)
		Equal(decoded.lifts[1].paid, 25_000)
	end)

	test("décoration offerte : indicateur conservé, codé 0 | 1", function()
		local station = Station.Empty()
		station.nextId = 3
		station.buildings = {
			{ id = 1, kind = "Tree", x = 0, z = 0, rot = 1, level = 1, paid = 0, gifted = true },
			{ id = 2, kind = "Lamp", x = 4, z = 0, rot = 0, level = 1, paid = 800, gifted = false },
		}
		local encoded, dropped = StationCodec.Encode(station)
		Equal(dropped, 0)
		Equal(encoded.b[1][8], 1, "offerte -> 1")
		Equal(encoded.b[2][8], 0)
		local decoded = StationCodec.Decode(encoded)
		Equal(decoded.buildings[1].gifted, true)
		Equal(decoded.buildings[1].paid, 0)
		Equal(decoded.buildings[2].gifted, false)
		Equal(decoded.buildings[2].paid, 800)
	end)

	test("forme codée compacte conforme au §5 (entiers, demi-stud)", function()
		local encoded = StationCodec.Encode(sampleStation())
		Equal(encoded.n, 5)
		local b = encoded.b[1]
		Equal(b[1], 1)
		Equal(b[2], "Rental")
		Equal(b[3], 21, "x2 = 10,5 * 2")
		Equal(b[4], -40)
		Equal(b[5], 0)
		Equal(b[6], 2, "niveau")
		Equal(b[7], 16_500, "prix payé (centimes)")
		Equal(b[8], 0, "non offert")
		local s = encoded.s[1]
		Equal(#s, 3 + 3 * 2, "id, width2, paid puis 3 points")
		Equal(s[2], 25, "width2 = 12,5 * 2")
		Equal(s[3], 6_500, "prix payé")
		Equal(s[6], 61, "x2 du 2e point")
		local l = encoded.l[1]
		Equal(l[2], "TBar")
		Equal(l[3], 10)
		Equal(l[6], 20)
		Equal(l[7], 2, "niveau")
		Equal(l[8], 25_000, "prix payé")
	end)

	test("quantification au demi-stud le plus proche", function()
		local station = Station.Empty()
		station.buildings =
			{ { id = 1, kind = "Cafe", x = 1.26, z = -1.24, rot = 3, level = 1, paid = 0, gifted = false } }
		station.nextId = 2
		local decoded = StationCodec.Decode((StationCodec.Encode(station)))
		Equal(decoded.buildings[1].x, 1.5)
		Equal(decoded.buildings[1].z, -1)
		Equal(StationCodec.Snap(7.3), 7.5)
		Equal(StationCodec.Snap(-7.2), -7)
	end)

	test("nil ou valeur non table -> station vide", function()
		local fromNil, droppedNil = StationCodec.Decode(nil)
		Equal(#fromNil.buildings + #fromNil.slopes + #fromNil.lifts, 0)
		Equal(fromNil.nextId, 1)
		Equal(droppedNil, 0)
		local fromString, droppedString = StationCodec.Decode("corrompu")
		Equal(#fromString.buildings, 0)
		Equal(droppedString, 1)
	end)

	test("entrées invalides écartées une par une, les valides conservées", function()
		local nan = 0 / 0
		local decoded, dropped = StationCodec.Decode({
			n = 10,
			b = {
				{ 1, "Rental", 0, 0, 0, 1, 4_500, 0 }, -- valide
				{ 2, "Hôtel !", 0, 0, 0, 1, 0, 0 }, -- genre hors catalogue et mal formé (pas un genre futur gardé, lot 2)
				{ 3, "Cafe", nan, 0, 0, 1, 0, 0 }, -- NaN
				{ 4, "Cafe", 0, 8193, 0, 1, 0, 0 }, -- hors bornes (±4096 studs)
				{ 5, "Cafe", 0, 0, 24, 1, 0, 0 }, -- rot hors 0..23
				{ 6, "Cafe", 0.5, 0, 0, 1, 0, 0 }, -- x2 non entier
				{ 1, "Cafe", 2, 2, 0, 1, 0, 0 }, -- identifiant en double
				{ 0, "Cafe", 2, 2, 0, 1, 0, 0 }, -- identifiant 0
				"pas une table",
				{ 14, "Cafe", 2, 2, 0, 0, 0, 0 }, -- niveau 0
				{ 15, "Cafe", 2, 2, 0, 1, -100, 0 }, -- prix payé négatif
				{ 16, "Tree", 2, 2, 0, 1, 0, 2 }, -- indicateur offerte hors 0 | 1
				{ 17, "Cafe", 2, 2, 0 }, -- forme v1 (sans niveau ni prix) : jamais lue en v2
			},
			s = {
				{ 7, 20, 0, 0, 0 }, -- un seul point
				{ 8, 20, 0, 0, 0, 10 }, -- nombre impair de coordonnées
				{ 9, 0, 0, 0, 0, 10, 10 }, -- largeur 0
				{ 10, 20, 1.5, 0, 0, 10, 10 }, -- prix payé non entier
			},
			l = {
				{ 11, "TBar", 4, 4, 4, 4, 1, 0 }, -- gares confondues
				{ 12, "Gondola-1", 0, 0, 10, 10, 1, 0 }, -- genre inconnu mal formé (lot 2 : "Chair" est connu)
				{ 13, "TBar", 0, 0, 10, 10, 1, 10_000 }, -- valide
				{ 18, "TBar", 0, 0, 20, 20, 9, 0 }, -- niveau > SchemaMaxLevel
			},
		})
		Equal(#decoded.buildings, 1, "un bâtiment valide")
		Equal(decoded.buildings[1].id, 1)
		Equal(decoded.buildings[1].paid, 4_500)
		Equal(#decoded.slopes, 0)
		Equal(#decoded.lifts, 1)
		Equal(decoded.lifts[1].id, 13)
		Equal(dropped, 12 + 4 + 3, "12 bâtiments, 4 pistes, 3 téléskis écartés")
		Equal(decoded.nextId, 14, "nextId jamais inférieur au plus grand id + 1")
	end)

	test("listes non tables comptées comme écartées", function()
		local decoded, dropped = StationCodec.Decode({ n = 1, b = "x", s = 5 })
		Equal(#decoded.buildings + #decoded.slopes + #decoded.lifts, 0)
		Equal(dropped, 2)
	end)

	test("nextId invalide réparé", function()
		local decoded = StationCodec.Decode({ n = -3, b = { { 7, "Cafe", 0, 0, 0, 1, 0, 0 } } })
		Equal(decoded.nextId, 8)
		local fresh = StationCodec.Decode({ n = 0 / 0 })
		Equal(fresh.nextId, 1)
	end)

	test("plafond du format : bâtiments au-delà de SchemaMaxBuildings écartés", function()
		local list = {}
		for i = 1, Limits.SchemaMaxBuildings + 5 do
			table.insert(list, { i, "Cafe", i, 0, 0, 1, 0, 0 })
		end
		local decoded, dropped = StationCodec.Decode({ n = 1, b = list })
		Equal(#decoded.buildings, Limits.SchemaMaxBuildings)
		Equal(dropped, 5)
	end)

	test("piste : nombre de points borné par MaxSlopePoints", function()
		local ok = { 1, 20, 0 }
		for i = 1, Limits.MaxSlopePoints do
			table.insert(ok, i)
			table.insert(ok, -i)
		end
		local tooMany = table.clone(ok)
		tooMany[1] = 2
		table.insert(tooMany, 999)
		table.insert(tooMany, 999)
		local decoded, dropped = StationCodec.Decode({ n = 1, s = { ok, tooMany } })
		Equal(#decoded.slopes, 1)
		Equal(#decoded.slopes[1].points, Limits.MaxSlopePoints)
		Equal(dropped, 1)
	end)

	test("Encode écarte une valeur NaN ou hors bornes (rien d'invalide sur disque)", function()
		local station = Station.Empty()
		station.nextId = 3
		station.buildings = {
			{ id = 1, kind = "Cafe", x = 0 / 0, z = 0, rot = 0, level = 1, paid = 0, gifted = false },
			{ id = 2, kind = "Rental", x = 5000, z = 0, rot = 0, level = 1, paid = 0, gifted = false },
			{ id = 3, kind = "Rental", x = 0, z = 0, rot = 0, level = 1, paid = 0 / 0, gifted = false },
		}
		local encoded, dropped = StationCodec.Encode(station)
		Equal(#encoded.b, 0)
		Equal(dropped, 3)
	end)

	test("taille codée : 60 bâtiments + piste de 32 points + téléski", function()
		local station = Station.Empty()
		for i = 1, 60 do
			table.insert(station.buildings, {
				id = i,
				kind = "Rental",
				x = i * 10.5,
				z = -i * 7,
				rot = i % 24,
				level = 2,
				paid = 16_500,
				gifted = false,
			})
		end
		local points = {}
		for i = 1, 32 do
			table.insert(points, Vector2.new(i * 12.5, -i * 20))
		end
		table.insert(station.slopes, { id = 61, width = 16, paid = 8_000, points = points })
		table.insert(station.lifts, {
			id = 62,
			kind = "TBar",
			bottom = Vector2.new(0, -600),
			top = Vector2.new(0, 0),
			level = 2,
			paid = 25_000,
		})
		station.nextId = 63
		local encoded, dropped = StationCodec.Encode(station)
		Equal(dropped, 0)
		local decoded, droppedDecode = StationCodec.Decode(encoded)
		Equal(droppedDecode, 0)
		Equal(#decoded.buildings, 60)
		Equal(#decoded.slopes[1].points, 32)
		True(decoded.nextId == 63)
	end)
end
