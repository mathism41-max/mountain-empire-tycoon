--!strict
-- Heritage.spec : tests des vestiges d'Émile (Config/Heritage, Utilities/HeritageRules) : positions sûres (tracé et téléski conseillés, Spawn, entrée des visiteurs, zones), dégager, réparer, chevauchement à la pose, revalidation au chargement, sauvegarde, attribut et requêtes forgées. Propriétaire : lead-luau-developer.
-- Références : GDD v1.4 §11.1, DEC-018 (station ouvrable en 6 pressions), DEC-030, DEC-031.
-- Tolérances : pas de 1e-6 sur des Vector2 / Vector3 (flottants 32 bits).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildGeometry = require(ReplicatedStorage.Shared.Utilities.BuildGeometry)
local Buildings = require(ReplicatedStorage.Shared.Config.Buildings)
local ConstructionRules = require(ReplicatedStorage.Shared.Utilities.ConstructionRules)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local HeritageModels = require(ReplicatedStorage.Shared.Utilities.HeritageModels)
local HeritageRules = require(ReplicatedStorage.Shared.Utilities.HeritageRules)
local HeritageTypes = require(ReplicatedStorage.Shared.Types.Heritage)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local SpotRules = require(ReplicatedStorage.Shared.Utilities.SpotRules)
local StartKit = require(ReplicatedStorage.Shared.Config.StartKit)
local StartKitRules = require(ReplicatedStorage.Shared.Utilities.StartKitRules)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local World = require(ReplicatedStorage.Shared.Config.World)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local S = World.StudsPerMeter
local CLEARED = HeritageTypes.CLEARED

type Placed = { id: number, kind: string, x: number, z: number, rot: number, fineRot: number? }

local function building(id: number, kind: string, x: number, z: number): Placed
	return { id = id, kind = kind, x = x, z = z, rot = 0, fineRot = 0 }
end

local function station(buildings: { Placed }?, slopes: { any }?, lifts: { any }?): HeritageRules.StationLike
	return { buildings = buildings or {}, slopes = slopes or {}, lifts = lifts or {} } :: any
end

-- Zone du gabarit en studs (Zone de BuildGeometry).
local function zone(kind: string, grow: number?): BuildGeometry.Zone
	for _, spec in ValleyTemplate.Zones do
		if spec.kind == kind then
			local margin = grow or 0
			return {
				center = (spec.min + spec.max) / 2 * S,
				half = (spec.max - spec.min) / 2 * S + Vector2.new(margin, margin),
				yaw = 0,
			}
		end
	end
	error(`zone {kind} absente du gabarit`)
end

local function touchesZone(spec: Heritage.VestigeSpec, z: BuildGeometry.Zone): boolean
	return HeritageRules.TouchesRect(spec, z.center, z.half * 2, z.yaw)
end

local function distanceTo(spec: Heritage.VestigeSpec, pointMeters: Vector2): number
	return BuildGeometry.DistanceToRect(pointMeters * S, HeritageRules.Center(spec), spec.size, HeritageRules.Yaw(spec))
end

return function(test: TestKit.TestFn)
	-- ===== Catalogue et positions =====

	test(
		"catalogue : 9 vestiges, ordre = Specs, la buvette a l'emprise du café et le prix de Config/Economy",
		function()
			Equal(#Heritage.Order, 9)
			for _, id in Heritage.Order do
				True(HeritageRules.IsVestigeId(id), id)
				local spec = Heritage.Specs[id]
				True(
					spec.x >= ValleyTemplate.BoundsMin.X and spec.x <= ValleyTemplate.BoundsMax.X,
					`{id} : x dans le gabarit`
				)
				True(
					spec.z >= ValleyTemplate.BoundsMin.Y and spec.z <= ValleyTemplate.BoundsMax.Y,
					`{id} : z dans le gabarit`
				)
			end
			local buvette = Heritage.Specs.Buvette
			local repair = buvette.repair
			assert(repair, "buvette réparable")
			Equal(repair.kind, "Cafe")
			Equal(repair.cost, Economy.Heritage.BuvetteRepairCost)
			Equal(Economy.Heritage.BuvetteRepairCost, 10_000, "100 € (GDD v1.4 §11)")
			Equal(Economy.Heritage.ClearCost, 0)
			Equal(Economy.Heritage.ClearRefund, 0)
			True(buvette.size == Buildings.Specs.Cafe.footprint, "même emprise que le café")
			-- Remboursement de la buvette réparée = prix payé (plafond historique du café >= 100 €).
			Equal(
				ConstructionRules.RefundFor({ kind = "Cafe", level = 1, paid = repair.cost, gifted = false }),
				repair.cost
			)
			Equal(Heritage.Specs.OldChairlift.clearable, false)
			Equal(Heritage.Specs.OldChairlift.repairFromChapter, 3, "vieux télésiège réparé au chapitre 3")
			Equal(#HeritageRules.MissionVestiges("Ch01MS"), 3, "trois vieux panneaux pour la mission secrète")
		end
	)

	test(
		"DEC-018 : aucun vestige sur le tracé conseillé, le couloir de remontée, le Spawn ni l'entrée des visiteurs",
		function()
			local guide: { Vector2 } = {}
			for _, point in ValleyTemplate.GuideSlope do
				table.insert(guide, point * S)
			end
			local widest = 0
			for _, width in World.SlopeWidths do
				widest = math.max(widest, width)
			end
			local slopeZone = zone("Slope")
			local liftZone = zone("Lift", Heritage.LiftHalfWidth)
			for _, id in Heritage.Order do
				local spec = Heritage.Specs[id]
				True(not HeritageRules.TouchesPath(spec, guide, widest / 2 + 2), `{id} touche le tracé conseillé`)
				-- DEC-051 : le vieux télésiège est une ligne AÉRIENNE sur la ligne EmileChair (x ≈ -125 m), dans le
				-- couloir des pistes : une piste passe dessous (test « ligne aérienne » ci-dessous).
				True(spec.role == "Chairlift" or not touchesZone(spec, slopeZone), `{id} dans la zone de piste`)
				True(
					not touchesZone(spec, liftZone),
					`{id} dans le couloir de remontée (+ demi-largeur d'un téléski)`
				)
				True(distanceTo(spec, ValleyTemplate.Spawn) > World.SpawnClearRadius + 10 * S, `{id} près du Spawn`)
				True(distanceTo(spec, ValleyTemplate.VisitorEntrance) > 10 * S, `{id} près de l'entrée des visiteurs`)
				True(distanceTo(spec, ValleyTemplate.VisitorExit) > 10 * S, `{id} près de la sortie des visiteurs`)
			end
			-- Le vieux pylône de l'ancien décor (70, 60) m était dans le couloir : le vieux télésiège n'y est plus.
			True(not touchesZone(Heritage.Specs.OldChairlift, zone("Lift")), "vieux télésiège hors du 1er couloir")
		end
	)

	test(
		"vestiges NON dégageables : hors de toutes les zones constructibles (une pose ne peut jamais les toucher)",
		function()
			local zones = { zone("Building"), zone("Slope"), zone("Lift") }
			for _, id in Heritage.Order do
				local spec = Heritage.Specs[id]
				-- DEC-051 : exception du vieux télésiège (ligne aérienne, voir le test « ligne aérienne »).
				if not spec.clearable and spec.role ~= "Chairlift" then
					for _, z in zones do
						True(not touchesZone(spec, z), `{id} touche une zone constructible`)
					end
				end
			end
			-- Les vestiges dégageables de la zone des bâtiments (buvette, clôture) y sont entièrement.
			local buildingZone = zone("Building")
			for _, id in { "Buvette", "Fence" } do
				local spec = Heritage.Specs[id]
				local ok = BuildGeometry.FootprintInZones(
					{ buildingZone },
					HeritageRules.Center(spec),
					spec.size,
					HeritageRules.Yaw(spec)
				)
				True(ok, `{id} dans la zone des bâtiments`)
			end
		end
	)

	test(
		"DEC-051 : vieux télésiège sur la ligne EmileChair, aérien : ni piste ni remontée ne le dégage",
		function()
			local spec = Heritage.Specs.OldChairlift
			Equal(spec.x, -125)
			Equal(spec.clearable, false)
			local line = ValleyTemplate.Lines.EmileChair
			assert(line.bottom and line.top, "ligne EmileChair à gares fixes")
			Equal(line.bottom.X, spec.x)
			Equal(line.top.X, spec.x)
			True(not touchesZone(spec, zone("Building")), "hors du front de neige")
			local center = HeritageRules.Center(spec)
			local under = station(
				{},
				{ { width = 30, points = { center + Vector2.new(0, 100), center - Vector2.new(0, 100) } } },
				{ { bottom = center - Vector2.new(0, 200), top = center + Vector2.new(0, 200) } }
			)
			Equal(HeritageRules.TouchedByStation(spec, under, nil), false, "piste dessous, remontée sur la ligne")
			local states = HeritageRules.Revalidate({}, under)
			Nil(states.OldChairlift, "reste en ruine (réparé au chapitre 3)")
			-- Un bâtiment posé dessus le toucherait encore (garde-fou ; aucun emplacement n'y est).
			for _, emplacement in ValleyTemplate.EmplacementList do
				local rect = SpotRules.Center(emplacement)
				True(
					not HeritageRules.TouchesRect(spec, rect, emplacement.size, SpotRules.Yaw(emplacement)),
					`{emplacement.id} sous le vieux télésiège`
				)
			end
		end
	)

	test("B6 : un café ramené exactement à la place de la buvette la répare au chargement (sans argent)", function()
		local _, x, z, rot, fineRot = HeritageRules.RepairPlacement(Heritage.Specs.Buvette)
		local withCafe = station({ { id = 7, kind = "Cafe", x = x, z = z, rot = rot, fineRot = fineRot } })
		local states, changes = HeritageRules.Revalidate({}, withCafe)
		Equal(states.Buvette, 7, "réparée par le café 7")
		Equal(#changes, 1)
		Equal(changes[1].reason, "adopted")
		local again, none = HeritageRules.Revalidate(states, withCafe)
		Equal(again.Buvette, 7)
		Equal(#none, 0, "idempotent")
		-- Café ailleurs : la buvette n'est pas réparée (règle d'avant).
		local elsewhere = station({ building(8, "Cafe", x + 200, z) })
		Equal((HeritageRules.Revalidate({}, elsewhere)).Buvette, nil)
	end)

	test("la réparation de la buvette est une pose de café VALIDE dans une station vide (zone, Spawn)", function()
		local kind, x, z, rot, fineRot = HeritageRules.RepairPlacement(Heritage.Specs.Buvette)
		Equal(kind, "Cafe")
		local center = HeritageRules.Center(Heritage.Specs.Buvette)
		Equal(x, center.X)
		Equal(z, center.Y)
		local ok, refusal = ConstructionRules.CheckPlacement({
			zones = { zone("Building") },
			buildings = {},
			stationOpen = true,
			balance = nil,
			spawnPoint = ValleyTemplate.Spawn * S,
			avatars = {},
		}, kind, x, z, rot, fineRot)
		True(ok, `refus {tostring(refusal)}`)
	end)

	-- ===== Dégager =====

	test("dégager : identifiant, état, chapitre, portée (MaxBuildReach ; panneaux 12 m)", function()
		local states: HeritageTypes.SavedStates = {}
		local fence = Heritage.Specs.Fence
		local near = HeritageRules.Center(fence) + Vector2.new(0, 10)
		local far = HeritageRules.Center(fence) + Vector2.new(0, Limits.MaxBuildReach + 20)
		local ok, refusal = HeritageRules.CheckClear(states, "Fence", near)
		True(ok, tostring(refusal))
		Equal(select(2, HeritageRules.CheckClear(states, "Fence", far)), "TooFar")
		Equal(select(2, HeritageRules.CheckClear(states, "Fence", nil)), "TooFar", "personnage absent")
		Equal(select(2, HeritageRules.CheckClear(states, "Nope", near)), "Invalid")
		Equal(select(2, HeritageRules.CheckClear(states, 42, near)), "Invalid")
		Equal(select(2, HeritageRules.CheckClear(states, "OldStation", near)), "Invalid", "gare : jamais")
		Equal(select(2, HeritageRules.CheckClear(states, "OldChairlift", near)), "Locked", "chapitre 3")
		local sign = Heritage.Specs.OldSignGreen
		local signCenter = HeritageRules.Center(sign)
		True((HeritageRules.CheckClear(states, "OldSignGreen", signCenter + Vector2.new(10 * S, 0))), "à 10 m")
		Equal(
			select(2, HeritageRules.CheckClear(states, "OldSignGreen", signCenter + Vector2.new(14 * S, 0))),
			"TooFar",
			"à 14 m (portée 12 m)"
		)
		HeritageRules.SetState(states, "Fence", "Cleared")
		Equal(states.Fence, CLEARED)
		Equal(select(2, HeritageRules.CheckClear(states, "Fence", near)), "Invalid", "déjà dégagé : irréversible")
		Equal(HeritageRules.ClearedCount(states, { "Fence", "Buvette" }), 1)
	end)

	test(
		"décision du créateur (2026-12-10) : portique de Steve = vestige à retirer comme la clôture, panneau d'accueil après",
		function()
			local spec = Heritage.Specs.StationSign
			Equal(spec.role, "Gateway")
			Equal(spec.clearable, true)
			Nil(spec.repair, "jamais réparé")
			Equal(spec.clientDrawn, true, "dessiné par le client (réveil lettre par lettre)")
			-- Même place que le portique du kit du début (Config/StartKit.Sign, studs derrière le panneau d'accueil).
			local welcome = ValleyTemplate.Spots.WelcomeSign
			Equal(StartKit.Sign.from, "WelcomeSign")
			True(math.abs(spec.x - (welcome.x + StartKit.Sign.x / S)) < 0.05, "x du portique")
			True(math.abs(spec.z - (welcome.z + StartKit.Sign.z / S)) < 0.05, "z du portique")
			Equal(Heritage.Order[#Heritage.Order], "StationSign", "ajouté à la fin : ordre de l'attribut gardé")
			-- Dégager : gratuit (ClearCost), portée 10 m, irréversible.
			local states: HeritageTypes.SavedStates = {}
			local center = HeritageRules.Center(spec)
			True((HeritageRules.CheckClear(states, "StationSign", center + Vector2.new(0, -8 * S))), "à 8 m")
			Equal(
				select(2, HeritageRules.CheckClear(states, "StationSign", center + Vector2.new(0, -14 * S))),
				"TooFar"
			)
			-- Jamais les deux panneaux d'entrée à la fois.
			True(StartKitRules.SignStanding(HeritageRules.ToAttribute(states)), "en ruine : portique debout")
			Equal(StartKitRules.WelcomeSignShown(states), false, "portique debout : panneau d'accueil caché")
			Equal(StartKitRules.WelcomeSignShown(nil), false, "profil pas chargé : caché")
			True(StartKitRules.SignStanding(nil), "attribut absent : debout")
			True(StartKitRules.SignStanding("n'importe quoi"), "attribut illisible : debout")
			HeritageRules.SetState(states, "StationSign", "Cleared")
			Equal(StartKitRules.SignStanding(HeritageRules.ToAttribute(states)), false, "retiré : plus de portique")
			Equal(StartKitRules.WelcomeSignShown(states), true, "retiré : panneau d'accueil montré")
			Equal(select(2, HeritageRules.CheckClear(states, "StationSign", center)), "Invalid", "irréversible")
		end
	)

	test(
		"panneau d'accueil : « Bienvenue dans la station de <nom> », nom nettoyé, 20 caractères au plus",
		function()
			Equal(StartKitRules.WelcomeText("Mathieu", "math_1"), "Bienvenue dans la station de\nMathieu")
			Equal(StartKitRules.WelcomeText("", "math_1"), "Bienvenue dans la station de\nmath_1", "repli : nom Roblox")
			Equal(StartKitRules.WelcomeText(nil, 42), StartKit.WelcomeTextNoName, "sans nom")
			Equal(
				StartKitRules.WelcomeText("  A\n\tB  ", nil),
				"Bienvenue dans la station de\nA B",
				"contrôles retirés"
			)
			Equal(StartKitRules.WelcomeText("100%", nil), "Bienvenue dans la station de\n100%", "% gardé tel quel")
			Equal(StartKitRules.WelcomeName("Élodie", nil), "Élodie", "accents (UTF-8)")
			Equal(StartKitRules.WelcomeName(string.rep("é", 30), nil), string.rep("é", 20), "20 caractères au plus")
			Equal(StartKitRules.WelcomeName("\255\254", "ok"), "ok", "UTF-8 invalide : repli")
		end
	)

	-- ===== Réparer =====

	test(
		"réparer : seulement la buvette en ruine ; vieux télésiège verrouillé ; état réparé = objet de remplacement",
		function()
			local states: HeritageTypes.SavedStates = {}
			local ok, refusal, repair = HeritageRules.CheckRepair(states, "Buvette")
			True(ok, tostring(refusal))
			assert(repair, "réparation")
			Equal(repair.cost, Economy.Heritage.BuvetteRepairCost)
			Equal(select(2, HeritageRules.CheckRepair(states, "Fence")), "Invalid")
			Equal(select(2, HeritageRules.CheckRepair(states, "OldChairlift")), "Locked")
			Equal(select(2, HeritageRules.CheckRepair(states, "Bogus")), "Invalid")
			Equal(select(2, HeritageRules.CheckRepair(states, nil)), "Invalid")
			HeritageRules.SetState(states, "Buvette", "Repaired", 7)
			local state, objectId = HeritageRules.StateOf(states, "Buvette")
			Equal(state, "Repaired")
			Equal(objectId, 7)
			Equal(select(2, HeritageRules.CheckRepair(states, "Buvette")), "Invalid", "déjà réparée")
			Equal(
				select(2, HeritageRules.CheckClear(states, "Buvette", HeritageRules.Center(Heritage.Specs.Buvette))),
				"Invalid"
			)
			HeritageRules.SetState(states, "Buvette", "Ruin")
			Nil(states.Buvette, "ruine = entrée absente")
		end
	)

	-- ===== Pose qui chevauche =====

	test(
		"pose sur un vestige dégageable en ruine : dégagé à la même pression ; non dégageable : bloquant",
		function()
			local states: HeritageTypes.SavedStates = {}
			local fence = HeritageRules.Center(Heritage.Specs.Fence)
			local cleared = HeritageRules.ClearedByPlacement(states, "Tree", fence.X, fence.Y, 0)
			Equal(#cleared, 1)
			Equal(cleared[1], "Fence")
			Equal(#HeritageRules.ClearedByPlacement(states, "Rental", 0, -150, 0), 0, "loin de tout vestige")
			Equal(#HeritageRules.ClearedByPlacement(states, "Bogus", fence.X, fence.Y, 0), 0)
			states.Fence = CLEARED
			Equal(#HeritageRules.ClearedByPlacement(states, "Tree", fence.X, fence.Y, 0), 0, "déjà dégagé")
			local buvette = HeritageRules.Center(Heritage.Specs.Buvette)
			Equal(HeritageRules.ClearedByPlacement({}, "Cafe", buvette.X, buvette.Y, 0)[1], "Buvette")
			Nil(HeritageRules.BlockingPlacement(states, "Tree", fence.X, fence.Y, 0))
			local old = HeritageRules.Center(Heritage.Specs.OldStation)
			Equal(HeritageRules.BlockingPlacement(states, "Tree", old.X, old.Y, 0), "OldStation", "garde-fou")
			-- Rotation : un banc tourné de 90° le long de la clôture la touche aussi.
			Equal(HeritageRules.ClearedByPlacement({}, "Bench", fence.X + 12, fence.Y, 6)[1], "Fence")
		end
	)

	-- ===== Chargement =====

	test(
		"migration / chargement : vestige touché par un objet construit = dégagé (0 €) ; réparé sans café = ruine",
		function()
			Equal(next(HeritageRules.InitialStates(station())), nil, "station vide : tout en ruine")
			local fence = HeritageRules.Center(Heritage.Specs.Fence)
			local initial = HeritageRules.InitialStates(station({ building(1, "Rental", fence.X, fence.Y) }))
			Equal(initial.Fence, CLEARED)
			Nil(initial.Buvette)
			-- Piste ancienne qui passe sur un vieux panneau (sauvegarde d'avant la règle).
			local sign = HeritageRules.Center(Heritage.Specs.OldSignGreen)
			local slopeStates = HeritageRules.InitialStates(
				station(nil, { { width = 40, points = { sign + Vector2.new(0, 60), sign - Vector2.new(0, 60) } } })
			)
			Equal(slopeStates.OldSignGreen, CLEARED)
			Nil(slopeStates.OldSignBlue)
			-- Téléski ancien sous le vieux télésiège : ligne aérienne depuis B6, il n'est plus dégagé (DEC-051).
			local chair = HeritageRules.Center(Heritage.Specs.OldChairlift)
			local liftStates =
				HeritageRules.InitialStates(station(nil, nil, { { bottom = chair - Vector2.new(0, 50), top = chair } }))
			Nil(liftStates.OldChairlift)

			local buvette = HeritageRules.Center(Heritage.Specs.Buvette)
			local repaired: HeritageTypes.SavedStates = { Buvette = 5 }
			local kept, keptChanges =
				HeritageRules.Revalidate(repaired, station({ building(5, "Cafe", buvette.X, buvette.Y) }))
			Equal(kept.Buvette, 5, "café de la buvette présent : réparée")
			Equal(#keptChanges, 0)
			local lost, lostChanges = HeritageRules.Revalidate(repaired, station())
			Nil(lost.Buvette, "café démoli : ruine")
			Equal(#lostChanges, 1)
			Equal(lostChanges[1].to, "Ruin")
			Equal(repaired.Buvette, 5, "table d'entrée non modifiée")
			local replaced = HeritageRules.Revalidate(repaired, station({ building(9, "Cafe", buvette.X, buvette.Y) }))
			-- Buvette non dégageable (DEC-052) : un nouveau café posé dessus la reprend (raison "adopted").
			Equal(replaced.Buvette, 9, "café démoli puis nouveau café posé dessus : réparée par ce café")
		end
	)

	-- ===== Sauvegarde, attribut, requêtes =====

	test("assainissement, forme disque, attribut (lecture méfiante)", function()
		local states, invalid = HeritageRules.Sanitize({
			Fence = -1,
			Buvette = 12,
			OldSignGreen = 0,
			OldSignRed = 0.5,
			OldSignBlue = "x",
			Bogus = -1,
			[1] = 3,
			OldStation = Limits.MaxId + 1,
		})
		Equal(states.Fence, CLEARED)
		Equal(states.Buvette, 12)
		Nil(states.OldSignGreen, "0 = ruine (absente)")
		Nil(states.OldSignRed)
		Nil(states.OldSignBlue)
		Nil(states.OldStation)
		Equal(invalid, 5)
		Equal(select(2, HeritageRules.Sanitize("bad")), 1)
		Equal(select(2, HeritageRules.Sanitize(nil)), 0)
		local encoded = HeritageRules.Encode({ Fence = CLEARED, Buvette = 0 })
		Equal(encoded.Fence, CLEARED)
		Nil(encoded.Buvette)
		local text = HeritageRules.ToAttribute({ Fence = CLEARED, Buvette = 4 })
		Equal(
			text,
			"OldStation=Ruin,ClosedSign=Ruin,Buvette=Repaired,Fence=Cleared,OldChairlift=Ruin,"
				.. "OldSignGreen=Ruin,OldSignBlue=Ruin,OldSignRed=Ruin,StationSign=Ruin"
		)
		local parsed = HeritageRules.FromAttribute(text)
		Equal(parsed.Buvette, "Repaired")
		Equal(parsed.Fence, "Cleared")
		local junk = HeritageRules.FromAttribute("Fence=Exploded,Nope=Cleared,Buvette=Cleared")
		Equal(junk.Fence, "Ruin", "état inconnu ignoré")
		Nil(junk.Nope)
		Equal(junk.Buvette, "Cleared")
		Equal(HeritageRules.FromAttribute(42).Fence, "Ruin")
		local back = HeritageRules.StatesFromAttribute(text)
		Equal(back.Fence, CLEARED)
		True(back.Buvette ~= nil and back.Buvette > 0, "réparée")
	end)

	test("requêtes forgées : HeritageRepair / HeritageClear n'acceptent qu'UN identifiant du catalogue", function()
		True(HeritageRules.IsValidRequest("Fence"))
		True(HeritageRules.IsValidRequest("Buvette"))
		Equal(HeritageRules.IsValidRequest("Fence", 1), false, "argument en trop (prix, position)")
		Equal(HeritageRules.IsValidRequest("Fence", nil), false, "nil explicite en trop")
		Equal(HeritageRules.IsValidRequest(nil), false)
		Equal(HeritageRules.IsValidRequest(3), false)
		Equal(HeritageRules.IsValidRequest({ id = "Fence" }), false)
		Equal(HeritageRules.IsValidRequest("fence"), false, "casse exacte")
		Equal(HeritageRules.IsValidRequest(string.rep("A", 200)), false)
		Equal(HeritageRules.IsValidRequest("__index"), false)
		-- Remotes déclarées avec un débit borné ; StoryEvent descend seulement.
		local repair = Network.Remotes.HeritageRepair
		local clear = Network.Remotes.HeritageClear
		Equal(repair.direction, "ToServer")
		Equal(clear.direction, "ToServer")
		True(repair.rateLimit ~= nil and clear.rateLimit ~= nil, "débit limité")
		Equal(Network.Remotes.StoryEvent.direction, "ToClient")
	end)

	test(
		"modèles greybox : un par vestige, pièces sans collision ni contact, gare et panneau suivent l'ouverture",
		function()
			for _, id in Heritage.Order do
				local model = HeritageModels.Create(id, false)
				assert(model, `modèle {id}`)
				Equal(model.Name, `Heritage_{id}`)
				local parts = 0
				for _, descendant in model:GetDescendants() do
					if descendant:IsA("BasePart") then
						parts += 1
						Equal(descendant.Anchored, true, `{id} : ancré`)
						Equal(descendant.CanCollide, false, `{id} : sans collision`)
						Equal(descendant.CanTouch, false, `{id} : sans contact`)
					end
				end
				True(parts > 0, `{id} : pièces`)
				model:Destroy()
			end
			Nil(HeritageModels.Create("Bogus", false))
			local stationModel = HeritageModels.Create("OldStation", false)
			assert(stationModel, "gare")
			local curtain = stationModel:FindFirstChild("Curtain", true) :: BasePart?
			assert(curtain, "rideau")
			Equal(curtain.Transparency, 0, "fermée : rideau baissé")
			HeritageModels.SetOpen(stationModel, true)
			Equal(curtain.Transparency, 1, "ouverte : rideau levé")
			Equal(stationModel:GetAttribute("Open"), true)
			stationModel:Destroy()
			Equal(HeritageModels.SignText(false), "STATION FERMÉE")
			Equal(HeritageModels.SignText(true), "STATION OUVERTE")
		end
	)
end
