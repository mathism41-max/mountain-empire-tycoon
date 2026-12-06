--!strict
-- Construction.spec : tests des règles pures de construction (ordre des refus, déblocage, plafonds, zone, chevauchement, portée E3-06, fonds, remboursement, revalidation et quarantaine au chargement E3-03), du codage d'un bâtiment posé et de la règle d'ouverture de la station. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Station = require(ReplicatedStorage.Shared.Types.Station)
local StationCodec = require(ReplicatedStorage.Shared.Utilities.StationCodec)
local StationRules = require(ReplicatedStorage.Shared.Utilities.StationRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

-- Zone "Building" du gabarit greybox (tools/studio/BuildGreybox.luau) : X [-150, 150] x Z [-112, -8].
local ZONE: BuildGeometry.Zone = { center = Vector2.new(0, -60), half = Vector2.new(150, 52), yaw = 0 }

local function context(overrides: { [string]: any }?): ConstructionRules.PlacementContext
	local ctx: { [string]: any } = { zones = { ZONE }, buildings = {}, stationOpen = true, balance = 18_000 }
	if overrides then
		for key, value in overrides do
			ctx[key] = value
		end
	end
	return ctx :: any
end

local function record(id: number, kind: Station.BuildingKind, x: number, z: number, rot: number): Station.BuildingRecord
	local spec = Buildings.Specs[kind]
	return { id = id, kind = kind, x = x, z = z, rot = rot, level = 1, paid = spec.cost, gifted = false }
end

return function(test: TestKit.TestFn)
	-- ===== Catalogue =====

	test("catalogue : 5 genres, prix = Config/Economy, tous débloqués à l'ouverture (GDD §5)", function()
		Equal(#Buildings.Order, 5)
		Equal(Buildings.Specs.Rental.cost, Economy.Rental.Cost)
		Equal(Buildings.Specs.Cafe.cost, Economy.Cafe.Cost)
		Equal(Buildings.Specs.Tree.cost, Economy.Decor.Tree)
		Equal(Buildings.Specs.Bench.cost, Economy.Decor.Bench)
		Equal(Buildings.Specs.Lamp.cost, Economy.Decor.Lamp)
		for _, kind in Buildings.Order do
			True(Station.BuildingKinds[kind], `{kind} dans le catalogue Station`)
			True(Buildings.Specs[kind].requiresOpen, `{kind} verrouillé avant l'ouverture`)
		end
		Equal(Buildings.Specs.Rental.objective, "BuildRental")
		Equal(Buildings.Specs.Cafe.objective, "BuildCafe")
		Nil(Buildings.Specs.Tree.objective, "aucune prime pour une décoration (anti-exploitation, GDD §5)")
	end)

	-- ===== Intention et ordre des refus =====

	test("intention mal formée -> Invalid (genre, NaN, infini, bornes, cran)", function()
		local ctx = context()
		local bad: { { any } } = {
			{ "Hotel", 0, -60, 0 },
			{ 42, 0, -60, 0 },
			{ "Rental", 0 / 0, -60, 0 },
			{ "Rental", math.huge, -60, 0 },
			{ "Rental", Limits.CoordinateLimit + 1, -60, 0 },
			{ "Rental", 0, -60, 24 },
			{ "Rental", 0, -60, -1 },
			{ "Rental", 0, -60, 1.5 },
			{ "Rental", "0", -60, 0 },
		}
		for index, args in bad do
			local ok, refusal, price = ConstructionRules.CheckPlacement(ctx, args[1], args[2], args[3], args[4])
			Equal(ok, false, `cas {index}`)
			Equal(refusal, "Invalid", `cas {index}`)
			Nil(price, `cas {index} : aucun prix`)
		end
	end)

	test("pose valide : accepté, prix de la Config", function()
		local ok, refusal, price = ConstructionRules.CheckPlacement(context(), "Rental", 0, -60, 0)
		True(ok)
		Nil(refusal)
		Equal(price, 4_500)
	end)

	test("station fermée -> Locked (avant tout autre contrôle de jeu)", function()
		local ok, refusal, price =
			ConstructionRules.CheckPlacement(context({ stationOpen = false, balance = 0 }), "Tree", 999, 999, 0)
		Equal(ok, false)
		Equal(refusal, "Locked", "verrou prioritaire sur zone et fonds")
		Equal(price, 300)
	end)

	test("plafond par genre (1 location) et plafond global -> Cap", function()
		local ctx = context({ buildings = { record(1, "Rental", -100, -60, 0) } })
		local _, refusal = ConstructionRules.CheckPlacement(ctx, "Rental", 100, -60, 0)
		Equal(refusal, "Cap", "une seule location au prototype")
		True((ConstructionRules.CheckPlacement(ctx, "Cafe", 100, -60, 0)), "le café reste possible")
		local many = {}
		for i = 1, Limits.MaxBuildings do
			table.insert(many, record(i, "Lamp", 1000 + i * 10, 0, 0))
		end
		local _, refusalGlobal = ConstructionRules.CheckPlacement(context({ buildings = many }), "Cafe", 0, -60, 0)
		Equal(refusalGlobal, "Cap", "plafond global Limits.MaxBuildings")
	end)

	test("hors zone -> OutOfZone (emprise qui déborde, rotation comprise)", function()
		local _, outside = ConstructionRules.CheckPlacement(context(), "Tree", 0, 50, 0)
		Equal(outside, "OutOfZone", "dans le couloir de piste")
		-- Café 24 x 16 contre le bord Z = -8 : centre à -16 tient (bord à -8), à -15 déborde.
		True((ConstructionRules.CheckPlacement(context(), "Cafe", 0, -16, 0)), "pile au bord")
		local _, edge = ConstructionRules.CheckPlacement(context(), "Cafe", 0, -15, 0)
		Equal(edge, "OutOfZone")
		-- Tourné de 90° : 24 de profondeur -> le centre à -16 déborde.
		local _, rotated = ConstructionRules.CheckPlacement(context(), "Cafe", 0, -16, 6)
		Equal(rotated, "OutOfZone")
	end)

	test("chevauchement -> Overlap ; côte à côte accepté", function()
		local ctx = context({ buildings = { record(1, "Cafe", 0, -60, 0) } })
		local _, overlap = ConstructionRules.CheckPlacement(ctx, "Tree", 10, -60, 0)
		Equal(overlap, "Overlap", "sapin dans le café")
		True((ConstructionRules.CheckPlacement(ctx, "Tree", 15, -60, 0)), "sapin collé au mur (bords en contact)")
		Equal(
			ConstructionRules.FindOverlap(ctx.buildings, "Tree", Vector2.new(10, -60), 0, 1),
			nil,
			"ignoreId : objet déplacé"
		)
		Equal(ConstructionRules.FindOverlap(ctx.buildings, "Tree", Vector2.new(10, -60), 0, nil), 1)
	end)

	test("fonds insuffisants -> Funds (en dernier), solde inconnu -> non vérifié", function()
		local _, refusal, price = ConstructionRules.CheckPlacement(context({ balance = 9_999 }), "Cafe", 0, -60, 0)
		Equal(refusal, "Funds")
		Equal(price, 10_000)
		True((ConstructionRules.CheckPlacement(context({ balance = 10_000 }), "Cafe", 0, -60, 0)), "solde exact")
		local unknownBalance: ConstructionRules.PlacementContext =
			{ zones = { ZONE }, buildings = {}, stationOpen = true }
		True((ConstructionRules.CheckPlacement(unknownBalance, "Cafe", 0, -60, 0)), "fonds non vérifiés")
	end)

	test("portée (E3-06) : TooFar au-delà de Limits.MaxBuildReach, sans personnage, avant Funds", function()
		local near = context({ checkReach = true, reachFrom = Vector2.new(0, -100) })
		True((ConstructionRules.CheckPlacement(near, "Rental", 0, -60, 0)), "à 40 studs")
		local far = context({ checkReach = true, reachFrom = Vector2.new(0, -60 + Limits.MaxBuildReach + 1) })
		local ok, refusal = ConstructionRules.CheckPlacement(far, "Rental", 0, -60, 0)
		Equal(ok, false)
		Equal(refusal, "TooFar")
		local _, noCharacter = ConstructionRules.CheckPlacement(context({ checkReach = true }), "Rental", 0, -60, 0)
		Equal(noCharacter, "TooFar", "pas de personnage : hors de portée")
		local _, poorAndFar = ConstructionRules.CheckPlacement(
			context({ checkReach = true, reachFrom = Vector2.new(0, 2000), balance = 0 }),
			"Rental",
			0,
			-60,
			0
		)
		Equal(poorAndFar, "TooFar", "TooFar avant Funds")
		local _, unchecked =
			ConstructionRules.CheckPlacement(context({ reachFrom = Vector2.new(0, 4000) }), "Rental", 0, -60, 0)
		Nil(unchecked, "checkReach absent : portée non vérifiée")
		True(ConstructionRules.WithinReach(Vector2.new(0, 0), { Vector2.new(0, 500), Vector2.new(0, 10) }, 20), "ligne")
		Equal(ConstructionRules.WithinReach(nil, { Vector2.new(0, 0) }), false)
	end)

	-- ===== Démolition =====

	test("remboursement : 100 % du prix payé (améliorations comprises), 0 pour un objet offert", function()
		Equal(ConstructionRules.RefundFor({ kind = "Rental", level = 1, paid = 4_500, gifted = false }), 4_500)
		Equal(
			ConstructionRules.RefundFor({ kind = "Rental", level = 2, paid = 16_500, gifted = false }),
			16_500,
			"location niv. 2 : 45 + 120 €"
		)
		Equal(
			ConstructionRules.RefundFor({ kind = "Tree", level = 1, paid = 500, gifted = true }),
			0,
			"décoration offerte"
		)
		Equal(ConstructionRules.RefundFor({ kind = "Bench", level = 1, paid = 0, gifted = false }), 0)
		-- Poser puis démolir ne crée ni ne détruit de valeur (GDD §5 : valeur nette constante).
		for _, kind in Buildings.Order do
			local spec = Buildings.Specs[kind]
			Equal(ConstructionRules.RefundFor(record(1, kind, 0, -60, 0)), spec.cost, kind)
		end
	end)

	-- ===== Revalidation au chargement =====

	test("revalidation : hors zone, chevauchement et plafond retirés, le reste gardé dans l'ordre", function()
		local records = {
			record(1, "Rental", -100, -60, 0),
			record(2, "Tree", 0, 200, 0), -- hors zone (versant)
			record(3, "Bench", -100, -60, 3), -- dans la location
			record(4, "Rental", 100, -60, 0), -- 2e location : plafond
			record(5, "Lamp", 50, -30, 0),
		}
		local kept, removed = ConstructionRules.Revalidate(records, { ZONE })
		Equal(#kept, 2)
		Equal(kept[1].id, 1)
		Equal(kept[2].id, 5)
		Equal(#removed, 3)
		local reasons: { [number]: string } = {}
		for _, removal in removed do
			reasons[removal.record.id] = removal.reason
		end
		Equal(reasons[2], "OutOfZone")
		Equal(reasons[3], "Overlap")
		Equal(reasons[4], "Cap")
		Equal(#records, 5, "la liste d'entrée n'est pas modifiée")
		local keptAll = ConstructionRules.Revalidate({ record(1, "Cafe", 0, -60, 0) }, { ZONE })
		Equal(#keptAll, 1)
		local none = ConstructionRules.Revalidate({ record(1, "Cafe", 0, -60, 0) }, {})
		Equal(#none, 0, "aucune zone (carte changée) : tout est retiré")
	end)

	test(
		"quarantaine au chargement (E3-03) : carte en erreur, aucune zone, terrain manquant, démolition en masse",
		function()
			local base = { mapError = false, zoneCount = 1, total = 5, removed = 0, groundMissing = 0 }
			local function with(overrides: { [string]: any }): ConstructionRules.QuarantineInput
				local input = table.clone(base) :: { [string]: any }
				for key, value in overrides do
					input[key] = value
				end
				return input :: any
			end
			Equal((ConstructionRules.ShouldQuarantine(with({}))), false, "rien à retirer")
			Equal(
				(ConstructionRules.ShouldQuarantine(with({ removed = 1 }))),
				false,
				"1 objet invalide : retrait normal"
			)
			Equal((ConstructionRules.ShouldQuarantine(with({ removed = 2 }))), false, "2 sur 5 : retrait normal")
			local _, mass = ConstructionRules.ShouldQuarantine(with({ removed = 3 }))
			Equal(mass, "massRemoval", "3 sur 5")
			local _, mapError = ConstructionRules.ShouldQuarantine(with({ mapError = true }))
			Equal(mapError, "mapError")
			local _, noZones = ConstructionRules.ShouldQuarantine(with({ zoneCount = 0 }))
			Equal(noZones, "noZones")
			Equal((ConstructionRules.ShouldQuarantine(with({ zoneCount = 0, total = 0 }))), false, "station vide")
			local _, noGround = ConstructionRules.ShouldQuarantine(with({ groundMissing = 1 }))
			Equal(noGround, "noGround")
		end
	)

	-- ===== Codage =====

	test("codage : un bâtiment posé (demi-stud) relu à l'identique", function()
		local p = BuildGeometry.SnapPoint(Vector2.new(12.26, -47.74))
		local placed: Station.BuildingRecord = {
			id = 7,
			kind = "Bench",
			x = p.X,
			z = p.Y,
			rot = BuildGeometry.RotateStep(0, -1),
			level = 1,
			paid = Economy.Decor.Bench,
			gifted = false,
		}
		local station: Station.StationData = { nextId = 8, buildings = { placed }, slopes = {}, lifts = {} }
		local encoded, droppedEncode = StationCodec.Encode(station)
		Equal(droppedEncode, 0)
		local decoded, droppedDecode = StationCodec.Decode(encoded)
		Equal(droppedDecode, 0)
		local back = decoded.buildings[1]
		Equal(back.x, 12.5)
		Equal(back.z, -47.5)
		Equal(back.rot, 23)
		Equal(back.paid, 500)
		Equal(back.gifted, false)
		Equal(decoded.nextId, 8)
		True((ConstructionRules.CheckPlacement(context(), back.kind, back.x, back.z, back.rot)), "toujours valide relu")
	end)

	-- ===== Ouverture de la station =====

	test("station ouverte : piste reliée aux deux gares du téléski, sinon fermée", function()
		Equal(StationRules.IsOpen(Station.Empty()), false, "station vide")
		local lift: Station.LiftRecord = {
			id = 1,
			kind = "TBar",
			bottom = Vector2.new(70, 10),
			top = Vector2.new(70, 400),
			level = 1,
			paid = 10_000,
		}
		local slope: Station.SlopeRecord = {
			id = 2,
			width = 20,
			paid = 6_500,
			points = { Vector2.new(50, 400), Vector2.new(-60, 200), Vector2.new(50, 20) },
		}
		True(StationRules.IsOpen({ nextId = 3, buildings = {}, slopes = { slope }, lifts = { lift } }))
		Equal(
			StationRules.IsOpen({ nextId = 3, buildings = {}, slopes = { slope }, lifts = {} }),
			false,
			"piste sans téléski"
		)
		Equal(
			StationRules.IsOpen({ nextId = 3, buildings = {}, slopes = { slope }, lifts = { lift } }, 10),
			false,
			"trop loin"
		)
		True(StationRules.ReachStuds > 0)
	end)
end
