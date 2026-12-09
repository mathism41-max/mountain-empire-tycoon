--!strict
-- ChairLine.spec : mission 2.1 (DEC-098, point 6.8 ; docs/narrative/CHAPITRE_02_PREMIERS_CLIENTS.md §9) : ligne unique EmileChair du télésiège d'Émile, grandeur ChairBuilt, BuildKind("Chair") accepté, migration v19 -> v21 / v20 -> v22 des télésièges posés ailleurs (gares remises sur la ligne, niveau, prix payé, couleurs et identifiant gardés, ordre de la liste, idempotence, rien d'autre ne bouge). Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChairLine = require(ReplicatedStorage.Shared.Utilities.ChairLine)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local StationModelRequests = require(ReplicatedStorage.Shared.Utilities.StationModelRequests)
local StoryFacts = require(ReplicatedStorage.Shared.Utilities.StoryFacts)
local StoryTypes = require(ReplicatedStorage.Shared.Types.Story)
local ValleyTemplate = require(ReplicatedStorage.Shared.Config.ValleyTemplate)
local World = require(ReplicatedStorage.Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000

local function json(value: any): any
	return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

local function lift(id: number, kind: string, bottom: Vector2, top: Vector2, level: number?, paid: number?): any
	return { id = id, kind = kind, bottom = bottom, top = top, level = level or 1, paid = paid or 120_000 }
end

-- Profil v19 (forme disque) avec les remontées données.
local function record19(lifts: { any }): { [string]: any }
	local data = PlayerData.Default(NOW - 100)
	data.startingBalanceGranted = true
	data.station.lifts = lifts
	data.station.nextId = 100
	local encoded = json(PlayerData.Encode(data))
	encoded.schemaVersion = 19
	encoded.md, encoded.mu, encoded.dk, encoded.dr = nil, nil, nil, nil
	return encoded
end

local ELSEWHERE_B, ELSEWHERE_T = Vector2.new(-100, 40), Vector2.new(-100, 700)

return function(test: TestKit.TestFn)
	test("ligne EmileChair : gares en studs, test « sur la ligne », ChairBuilt", function()
		local line = ValleyTemplate.Lines.EmileChair
		Equal(ChairLine.Bottom(), (line.bottom :: Vector2) * World.StudsPerMeter)
		Equal(ChairLine.Top(), (line.top :: Vector2) * World.StudsPerMeter)
		True(ChairLine.IsOnLine(ChairLine.Bottom(), ChairLine.Top()))
		True(ChairLine.IsOnLine(ChairLine.Bottom() + Vector2.new(0.5, 0), ChairLine.Top()), "arrondi au demi-stud")
		True(not ChairLine.IsOnLine(ELSEWHERE_B, ELSEWHERE_T))
		Equal(ChairLine.Built({}), 0)
		Equal(ChairLine.Built({ lift(5, "Chair", ELSEWHERE_B, ELSEWHERE_T) }), 0, "ailleurs : pas compté")
		Equal(ChairLine.Built({ lift(5, "TBar", ChairLine.Bottom(), ChairLine.Top()) }), 0, "téléski : pas compté")
		Equal(ChairLine.Built({ lift(5, "Chair", ChairLine.Bottom(), ChairLine.Top()) }), 1)
		True(table.find(StoryTypes.FactIds, "ChairBuilt") ~= nil, "grandeur déclarée")
		Equal(StoryTypes.FactIds[#StoryTypes.FactIds], "ChairBuilt", "ajoutée à la fin")
		local data = PlayerData.Default(NOW)
		Equal(StoryFacts.Of(data, NOW).ChairBuilt, 0)
		data.station.lifts = { lift(5, "Chair", ChairLine.Bottom(), ChairLine.Top()) }
		Equal(StoryFacts.Of(data, NOW).ChairBuilt, 1)
	end)

	test("BuildKind accepte « Chair » (onglet Bâtir) ; aucun autre genre de remontée", function()
		local V = StationModelRequests.Validators
		True(V.BuildKind("Chair"))
		True(not V.BuildKind("TBar"), "le téléski garde son bouton")
		True(not V.BuildKind("Chair", 1), "argument en trop")
	end)

	test("MigrateRaw : le 1er télésiège revient sur la ligne, en tête des télésièges ; idempotente", function()
		local bx2, bz2 = math.round(ChairLine.Bottom().X * 2), math.round(ChairLine.Bottom().Y * 2)
		local tx2, tz2 = math.round(ChairLine.Top().X * 2), math.round(ChairLine.Top().Y * 2)
		local raw = {
			{ 3, "TBar", 0, 0, 0, 400, 1, 5_000, 0, 0, 0 },
			{ 9, "Chair", -200, 80, -200, 1400, 1, 120_000, 1, 2, 3 },
			{ 7, "Chair", 100, 80, 100, 1400, 1, 120_000, 0, 0, 0 },
		}
		local frozen = table.clone(raw)
		local out, changed = ChairLine.MigrateRaw(raw)
		True(changed)
		Equal(#out, 3)
		Equal(out[1][1], 3, "le téléski ne bouge pas")
		Equal(out[2][1], 7, "le plus petit identifiant passe en tête des télésièges")
		Equal(out[2][3], bx2)
		Equal(out[2][4], bz2)
		Equal(out[2][5], tx2)
		Equal(out[2][6], tz2)
		Equal(out[3][1], 9, "le télésiège en trop reste où il est (retiré et remboursé à la reconstruction)")
		Equal(out[3][3], -200)
		Equal(raw[2], frozen[2], "entrée jamais modifiée")
		Equal(raw[2][3], -200)
		local again, changedAgain = ChairLine.MigrateRaw(out)
		True(not changedAgain, "2e passage : rien")
		Equal(again[2][3], bx2)
		local none, noChange = ChairLine.MigrateRaw({ { 3, "TBar", 0, 0, 0, 400, 1, 5_000 } })
		True(not noChange)
		Equal(#none, 1)
		local _, bad = ChairLine.MigrateRaw("corrompu")
		True(not bad, "entrée mal formée : rien")
	end)

	test("19 -> 21 : télésiège posé ailleurs remis sur EmileChair, niveau, prix, couleurs et id gardés", function()
		local chair = lift(42, "Chair", ELSEWHERE_B, ELSEWHERE_T, 1, 120_000)
		chair.colors = { 2, 0, 1 }
		local raw = record19({ lift(3, "TBar", Vector2.new(0, 0), Vector2.new(0, 200), 1, 5_000), chair })
		local data, err = PlayerData.MigrateTo(PlayerData.DeepCopy(raw), NOW, 21)
		Nil(err)
		assert(data, "v19 -> v21")
		local moved: any = nil
		for _, entry in data.station.lifts do
			if entry.kind == "Chair" then
				moved = entry
			end
		end
		assert(moved, "télésiège gardé")
		Equal(moved.id, 42)
		True(ChairLine.IsOnLine(moved.bottom, moved.top), "sur la ligne EmileChair")
		Equal(moved.paid, 120_000)
		Equal(moved.level, 1)
		Equal((moved.colors :: any)[1], 2, "couleurs gardées")
		Equal(data.station.lifts[1].bottom, Vector2.new(0, 0), "téléski inchangé")
		-- Sans télésiège : la migration ne touche pas la station.
		local plain = record19({})
		local plainData = PlayerData.MigrateTo(PlayerData.DeepCopy(plain), NOW, 21)
		assert(plainData)
		Equal(#plainData.station.lifts, 0)
		-- Chemin 20 -> 22 : même règle.
		local v20 = record19({ chair })
		v20.schemaVersion = 17
		local curveB, curveErr = PlayerData.MigrateTo(PlayerData.DeepCopy(v20), NOW, 22)
		Nil(curveErr)
		assert(curveB, "v17 -> v22")
		True(ChairLine.IsOnLine(curveB.station.lifts[1].bottom, curveB.station.lifts[1].top), "v22 : sur la ligne")
	end)
end
