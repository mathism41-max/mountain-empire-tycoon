--!strict
-- Summit.spec : tests du grand chalet du sommet (DEC-057, DEC-059, DEC-060 ; docs/design/GRAND_CHALET.md v1.1) : Config (ordre, prix, prérequis, total 255 000 €), codage `gc` (aller-retour, plafond), assainissement, plaques visibles (2 au plus), refus d'achat, identifiants de plaque, découverte, indice de Marcel, trajets, déplacement, soirée, avantages, schéma des 4 Remotes, géométrie du relief (aucune zone touchée, pente, largeur), migration v10 -> v11. Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/SummitRules, Utilities/SummitGeometry, Utilities/SummitRequests) : aucun service, aucun
-- Studio. Le service (Services/SummitService : relief, modèles, plaques, Remotes) se vérifie en Play (MET_Debug).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySummit = require(Shared.Config.EconomySummit)
local MultPrices = require(Shared.Utilities.MultPrices)
local Network = require(Shared.Types.Network)
local PlayerData = require(Shared.Types.PlayerData)
local Summit = require(Shared.Config.Summit)
local SummitGeometry = require(Shared.Utilities.SummitGeometry)
local SummitRequests = require(Shared.Utilities.SummitRequests)
local SummitRules = require(Shared.Utilities.SummitRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local TODAY = SummitRules.UtcDay(NOW)
local S = World.StudsPerMeter
local RICH = 1_000_000_000 -- centimes : assez pour tout bloc
local TEMPLATE_TOP_METERS = 432 -- bord haut des zones du gabarit (pistes, remontées)

local function idx(id: string): number
	return SummitRules.IndexOf(id) :: number
end

-- Site découvert, blocs `ids` posés, site `site` (1 par défaut).
local function state(ids: { string }, site: number?): number
	local gc = SummitRules.WithSite(SummitRules.WithDiscovered(0), site or 1)
	for _, id in ids do
		gc = SummitRules.WithBlock(gc, idx(id))
	end
	return gc
end

local function visibleIds(gc: number): { string }
	local out: { string } = {}
	for _, entry in SummitRules.Visible(gc) do
		table.insert(out, entry.padId)
	end
	return out
end

-- Rejoue l'ordre du joueur central : toujours la plaque visible la moins chère.
local function buyAllCheapest(): ({ string }, number)
	local gc = state({})
	local order: { string } = {}
	local spent = 0
	for _ = 1, 20 do
		local entry = SummitRules.Cheapest(gc)
		if entry == nil then
			break
		end
		local ok, refusal, price, site = SummitRules.CheckBuy(gc, entry.index, entry.site, RICH)
		assert(ok and price and site, `achat refusé : {refusal}`)
		gc = SummitRules.WithBlock(SummitRules.WithSite(gc, site), entry.index)
		spent += price
		table.insert(order, entry.block.id)
	end
	return order, spent
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test(
		"config : 11 blocs, prix v1.1 croissants (3 000 € à 42 000 €), total 255 000 €, prérequis antérieurs",
		function()
			local blocks = EconomySummit.Blocks
			Equal(#blocks, 11)
			Equal(SummitRules.BlockCount, 11)
			local expected = { 3000, 9000, 12000, 16000, 20000, 24000, 27000, 30000, 34000, 38000, 42000 }
			local total = 0
			for index, block in blocks do
				Equal(block.price, expected[index] * 100, `prix du bloc {index} ({block.id})`)
				total += block.price
				for _, required in block.requires do
					True(idx(required) < index, `{block.id} : prérequis {required} antérieur`)
				end
			end
			Equal(total, 25_500_000, "255 000 € en centimes")
			Equal(blocks[3].perk, "Spawn")
			Equal(blocks[4].perk, "Spyglass")
			Equal(blocks[9].perk, "Party")
			Equal(blocks[10].perk, "Complete")
			Equal(blocks[11].perk, "Vip")
			Equal(table.concat(blocks[7].requires, ","), "Terrace,Roof", "bain : blocs 4 et 6")
			Equal(table.concat(blocks[11].requires, ","), "Lounge,Glass", "suite : blocs 9 et 10")
			Equal(EconomySummit.MaxVisiblePlates, 2)
			Equal(EconomySummit.HintAfterSeconds, 1200, "indice de Marcel à 20 min")
			Equal(EconomySummit.DiscoverRadiusStuds, 15)
			for _, block in blocks do
				True(Summit.Blocks[block.id] ~= nil, `géométrie du bloc {block.id}`)
			end
		end
	)

	-- ===== Codage gc =====

	test("gc : aller-retour (blocs, site B, découvert, jour de soirée), plafond 2^31 - 1", function()
		local gc = state({ "Found", "Frame", "Ground" }, 2)
		gc = SummitRules.WithPartyDay(gc, TODAY)
		local decoded = SummitRules.Decode(gc)
		Equal(decoded.mask, 7)
		True(decoded.siteB, "site B")
		True(decoded.discovered, "découvert")
		Equal(decoded.partyDay, TODAY)
		Equal(SummitRules.Encode(decoded), gc, "aller-retour exact")
		Equal(SummitRules.Count(gc), 3)
		Equal(SummitRules.Site(gc), 2)
		True(SummitRules.HasId(gc, "Ground"), "rez possédé")
		True(not SummitRules.HasId(gc, "Roof"), "toit absent")
		-- Plafond : tout au maximum = 2^31 - 1 (entier exact en JSON).
		local full = SummitRules.Encode({ mask = 2 ^ 11 - 1, siteB = true, discovered = true, partyDay = 2 ^ 18 - 1 })
		Equal(full, SummitRules.GcMax)
		Equal(SummitRules.GcMax, 2 ^ 31 - 1)
		Equal(SummitRules.Decode(0).discovered, false)
		Equal(SummitRules.WithoutBlock(gc, idx("Ground")), state({ "Found", "Frame" }, 2) + TODAY * 2 ^ 13)
	end)

	test("gc : assainissement (type, bits, découvert forcé, jour futur, orphelin gardé)", function()
		local value, issues = SummitRules.Sanitize(nil, NOW)
		Equal(value, 0)
		Equal(#issues, 0, "champ absent : aucun problème")
		for _, bad in { "x", -1, 1.5, 0 / 0, 2 ^ 31, math.huge } :: { any } do
			local fixed, list = SummitRules.Sanitize(bad, NOW)
			Equal(fixed, 0, `valeur {tostring(bad)} -> 0`)
			Equal(list[1], "type")
		end
		-- Bloc sans le bit « découvert » : découverte forcée.
		local fixed, list = SummitRules.Sanitize(1, NOW)
		True(SummitRules.IsDiscovered(fixed), "découvert forcé")
		Equal(list[1], "discovered")
		-- Jour de soirée dans le futur : remis à 0.
		local future = SummitRules.WithPartyDay(state({ "Found" }), TODAY + 30)
		local noDay, dayIssues = SummitRules.Sanitize(future, NOW)
		Equal(SummitRules.PartyDay(noDay), 0)
		Equal(dayIssues[1], "day")
		-- Orphelin (toit sans étages) : gardé, signalé, jamais retiré.
		local orphan = state({ "Found", "Frame", "Ground", "Roof" })
		local kept, orphanIssues = SummitRules.Sanitize(orphan, NOW)
		Equal(kept, orphan, "aucun achat retiré")
		Equal(orphanIssues[1], "orphan")
		-- Valeur saine : inchangée.
		local healthy = SummitRules.WithPartyDay(state({ "Found", "Frame" }, 2), TODAY)
		local same, none = SummitRules.Sanitize(healthy, NOW)
		Equal(same, healthy)
		Equal(#none, 0)
	end)

	-- ===== Plaques et achat =====

	test(
		"plaques : rien avant la découverte, fondation sur A et B, puis 2 au plus (gros œuvre + aménagement)",
		function()
			Equal(#SummitRules.Visible(0), 0, "secret jusqu'à la découverte")
			Equal(table.concat(visibleIds(state({})), ","), "Summit_Found_A,Summit_Found_B")
			Equal(table.concat(visibleIds(state({ "Found" }, 2)), ","), "Summit_Frame_B", "site B retenu")
			Equal(
				table.concat(visibleIds(state({ "Found", "Frame", "Ground" })), ","),
				"Summit_Floors_A,Summit_Terrace_A"
			)
			-- Toujours 2 au plus, même tout ouvert.
			local gc = state({ "Found", "Frame", "Ground", "Floors", "Roof", "Chimneys" })
			True(#SummitRules.Visible(gc) <= 2, "2 plaques au plus")
			Equal(table.concat(visibleIds(gc), ","), "Summit_Glass_A,Summit_Terrace_A")
			-- Chalet complet : aucune plaque.
			local all: { string } = {}
			for _, block in EconomySummit.Blocks do
				table.insert(all, block.id)
			end
			Equal(#SummitRules.Visible(state(all)), 0)
			True(SummitRules.IsComplete(state(all)), "achevé")
		end
	)

	test("ordre du joueur central (toujours la moins chère) : les 11 blocs, 255 000 €", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			local order, spent = buyAllCheapest()
			Equal(#order, 11)
			Equal(spent, 25_500_000)
			Equal(order[1], "Found")
			Equal(order[2], "Frame")
			Equal(order[3], "Ground")
			Equal(order[11], "Suite")
		end)
	end)

	test(
		"achat : refus Invalid, Locked (non découvert, prérequis, plaque cachée), Owned, Funds ; prix de la Config",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				local ok, refusal = SummitRules.CheckBuy(state({}), 0, 1, RICH)
				True(not ok)
				Equal(refusal, "Invalid", "bloc 0")
				Equal(select(2, SummitRules.CheckBuy(state({}), 12, 1, RICH)), "Invalid", "bloc 12")
				Equal(select(2, SummitRules.CheckBuy(state({}), 1.5, 1, RICH)), "Invalid", "bloc non entier")
				Equal(select(2, SummitRules.CheckBuy(state({}), 1, 3, RICH)), "Invalid", "site 3 pour la fondation")
				Equal(select(2, SummitRules.CheckBuy(0, 1, 1, RICH)), "Locked", "site non découvert")
				Equal(select(2, SummitRules.CheckBuy(state({ "Found" }), 1, 1, RICH)), "Owned")
				Equal(select(2, SummitRules.CheckBuy(state({ "Found" }), idx("Roof"), 1, RICH)), "Locked", "prérequis")
				-- Prérequis remplis mais plaque cachée (2 au plus) : le bain attend la terrasse et le toit ; ici le gros
				-- œuvre suivant et la terrasse sont montrés, le bain non.
				local gc = state({ "Found", "Frame", "Ground", "Floors", "Roof", "Terrace", "Chimneys" })
				local okSpa = SummitRules.CheckBuy(gc, idx("Spa"), 1, RICH)
				True(okSpa, "bain montré (aménagement le moins cher)")
				local okFunds, funds, price, site = SummitRules.CheckBuy(state({}), 1, 2, 299_999)
				True(not okFunds)
				Equal(funds, "Funds")
				Equal(price, 300_000, "prix de la Config renvoyé")
				Equal(site, 2)
				local okBuy, none, cost, chosen = SummitRules.CheckBuy(state({}), 1, 2, 300_000)
				True(okBuy)
				Nil(none)
				Equal(cost, 300_000)
				Equal(chosen, 2, "fondation : site choisi")
				-- Après la fondation, le site demandé est ignoré : celui du chalet.
				local _, _, _, kept = SummitRules.CheckBuy(state({ "Found" }, 2), idx("Frame"), 1, RICH)
				Equal(kept, 2)
			end)
		end
	)

	test("identifiants de plaque : Summit_<bloc>_<A|B>, lecture stricte", function()
		Equal(SummitRules.PadId(1, 1), "Summit_Found_A")
		Equal(SummitRules.PadId(11, 2), "Summit_Suite_B")
		True(SummitRules.IsPadId("Summit_Found_A"))
		True(not SummitRules.IsPadId("Look_Bench_2"))
		True(not SummitRules.IsPadId(42))
		local index, site = SummitRules.ParsePadId("Summit_Glass_B")
		Equal(index, 10)
		Equal(site, 2)
		for _, bad in { "Summit_Glass_C", "Summit_Nope_A", "Summit_Glass_A_x", "summit_Glass_A", string.rep("S", 40) } do
			local i, s = SummitRules.ParsePadId(bad)
			Nil(i, bad)
			Nil(s, bad)
		end
		for index = 1, SummitRules.BlockCount do
			for site = 1, 2 do
				local i, s = SummitRules.ParsePadId(SummitRules.PadId(index, site))
				Equal(i, index)
				Equal(s, site)
			end
		end
	end)

	-- ===== Découverte, indice =====

	test(
		"découverte : sentier ouvert (3 sections), sa vallée, 15 studs à plat de la pierre, une seule fois",
		function()
			True(not SummitRules.TrailOpen(nil))
			True(not SummitRules.TrailOpen(2))
			True(SummitRules.TrailOpen(3))
			local base = { trailOpen = true, discovered = false, ownValley = true, horizontal = 10, vertical = 0 }
			True(SummitRules.CanDiscover(base))
			local function with(key: string, value: any): boolean
				local input = table.clone(base) :: any
				input[key] = value
				return SummitRules.CanDiscover(input)
			end
			True(not with("trailOpen", false), "sentier fermé")
			True(not with("discovered", true), "déjà découvert")
			True(not with("ownValley", false), "vallée d'un autre")
			True(with("horizontal", 15), "15 studs : oui")
			True(not with("horizontal", 15.1), "au-delà de 15 studs")
			True(not with("horizontal", 0 / 0), "NaN")
			True(not with("vertical", 30), "trop haut (saut, vol)")
			True(not with("vertical", -30), "trop bas")
		end
	)

	test("indice de Marcel : 20 min sentier ouvert, une fois, jamais après la découverte", function()
		True(not SummitRules.HintDue(1199, false, false))
		True(SummitRules.HintDue(1200, false, false))
		True(not SummitRules.HintDue(5000, true, false), "déjà découvert")
		True(not SummitRules.HintDue(5000, false, true), "déjà dit")
	end)

	-- ===== Trajets, déplacement, soirée, avantages =====

	test("trajets, déplacement, soirée : refus et délais", function()
		local travel = { ownValley = true, discovered = true, busy = false, now = 100, lastAt = nil }
		True(SummitRules.CheckTravel(travel))
		local function travelWith(key: string, value: any): string?
			local input = table.clone(travel) :: any
			input[key] = value
			local _, refusal = SummitRules.CheckTravel(input)
			return refusal
		end
		Equal(travelWith("ownValley", false), "NotOwner")
		Equal(travelWith("discovered", false), "Locked")
		Equal(travelWith("busy", true), "Busy")
		Equal(travelWith("lastAt", 95), "Busy", "délai de 10 s")
		Nil(travelWith("lastAt", 90), "10 s écoulées")
		-- Déplacement : au moins un bloc, autre site.
		Equal(select(2, SummitRules.CheckMove(state({}), 2)), "Locked")
		Equal(select(2, SummitRules.CheckMove(state({ "Found" }, 1), 1)), "Invalid", "même site")
		Equal(select(2, SummitRules.CheckMove(state({ "Found" }, 1), 3)), "Invalid")
		True(SummitRules.CheckMove(state({ "Found" }, 1), 2))
		-- Soirée : salon possédé, dans le salon, une par jour UTC.
		local lounge = state({ "Found", "Frame", "Ground", "Floors", "Roof", "Chimneys", "Lounge" })
		Equal(select(2, SummitRules.CheckParty(state({ "Found" }), TODAY, true)), "Locked")
		Equal(select(2, SummitRules.CheckParty(lounge, TODAY, false)), "TooFar")
		True(SummitRules.CheckParty(lounge, TODAY, true))
		Equal(select(2, SummitRules.CheckParty(SummitRules.WithPartyDay(lounge, TODAY), TODAY, true)), "Owned")
		True(SummitRules.CheckParty(SummitRules.WithPartyDay(lounge, TODAY - 1), TODAY, true), "lendemain")
		Equal(SummitRules.PartyReputation(50), 53)
		Equal(SummitRules.PartyReputation(99), 100, "plafond")
		Equal(SummitRules.PartyReputation(100), 100)
	end)

	test("avantages : apparition au sommet (rez), échafaudages jusqu'au bloc 10, plafond hors ligne", function()
		True(not SummitRules.SpawnAllowed(state({ "Found", "Frame" })))
		True(SummitRules.SpawnAllowed(state({ "Found", "Frame", "Ground" })))
		True(not SummitRules.TemporariesVisible(state({})), "rien avant le 1er bloc")
		True(SummitRules.TemporariesVisible(state({ "Found" })))
		local glass = state({ "Found", "Frame", "Ground", "Floors", "Roof", "Chimneys", "Glass" })
		True(not SummitRules.TemporariesVisible(glass), "retirés avec la baie (bloc 10)")
		Equal(SummitRules.OfflineMaxSeconds(state({ "Found" }), 7200), 7200)
		Equal(SummitRules.OfflineMaxSeconds(glass, 7200), 9000, "2 h -> 2 h 30")
	end)

	-- ===== Remotes =====

	test("Remotes : schéma exact (SummitBuy, SummitTravel, SummitMove, SummitParty), débit, ToServer", function()
		local v = SummitRequests.Validators
		True(v.SummitBuy(1, 1))
		True(v.SummitBuy(11, 2))
		True(not v.SummitBuy(1), "1 argument")
		True(not v.SummitBuy(1, 1, 1), "3 arguments")
		True(not v.SummitBuy(0, 1))
		True(not v.SummitBuy(12, 1))
		True(not v.SummitBuy(1, 3))
		True(not v.SummitBuy("1", 1))
		True(not v.SummitBuy(0 / 0, 1))
		True(v.SummitTravel("Up"))
		True(v.SummitTravel("Down"))
		True(not v.SummitTravel("Sideways"))
		True(not v.SummitTravel("Up", 1))
		True(v.SummitMove(2))
		True(not v.SummitMove(0))
		True(not v.SummitMove())
		True(v.SummitParty())
		True(not v.SummitParty(1))
		for _, name in SummitRequests.Names do
			local spec = Network.Remotes[name]
			assert(spec, `{name} au catalogue`)
			Equal(spec.direction, "ToServer", name)
			True(spec.rateLimit ~= nil, `{name} : débit limité`)
		end
	end)

	-- ===== Géométrie =====

	test(
		"relief : aucune opération dans le gabarit (z > 432 m), replat qui contient sites, pierre et arrivée",
		function()
			for valley = 1, World.ValleyCount do
				local ops = SummitGeometry.ReliefOps(S, valley)
				True(#ops > 0, "relief activé")
				for _, op in ops do
					for _, corner in SummitGeometry.FootprintCorners(op) do
						True(corner.Y / S > TEMPLATE_TOP_METERS, `V{valley} {op.tag} : z = {corner.Y / S} m`)
					end
				end
			end
			local relief = Summit.Relief
			local function onPlateau(p: Vector2): boolean
				return p.X >= relief.PlateauMin.X
					and p.X <= relief.PlateauMax.X
					and p.Y >= relief.PlateauMin.Y
					and p.Y <= relief.PlateauMax.Y
			end
			for _, spotId in Summit.Sites do
				local spot = ValleyTemplate.Emplacements[spotId]
				assert(spot, spotId)
				local halfX, halfZ = spot.size.X / 2 / S, spot.size.Y / 2 / S
				True(onPlateau(Vector2.new(spot.x - halfX, spot.z - halfZ)), `{spotId} : coin bas`)
				True(onPlateau(Vector2.new(spot.x + halfX, spot.z + halfZ)), `{spotId} : coin haut`)
			end
			True(onPlateau(Summit.Cairn), "pierre d'Émile")
			True(onPlateau(Summit.Arrival), "arrivée « Y aller »")
			True(onPlateau(Summit.Trail[#Summit.Trail]), "fin du sentier")
			-- Pierre entre les deux emplacements, hors des emprises.
			True(math.abs(Summit.Cairn.X) < 30, "pierre au centre")
		end
	)

	test("sentier : rampe de 10 studs de large au moins, pente <= 20 %, jalons réguliers", function()
		True(Summit.Relief.TrailWidthStuds >= 10)
		for valley = 1, World.ValleyCount do
			local grade = SummitGeometry.RampGrade(valley)
			True(grade > 0, "le sentier monte")
			True(grade <= Summit.Relief.MaxGrade, `V{valley} : pente {grade}`)
		end
		local total, ramp = SummitGeometry.TrailLength()
		True(total > ramp and ramp > 0)
		local poles = SummitGeometry.Poles(S, 1)
		True(#poles >= 12 and #poles <= 30, `{#poles} jalons`)
		for k = 2, #poles do
			local gap = (poles[k].at - poles[k - 1].at).Magnitude
			True(gap <= Summit.PoleSpacingMeters + 8, `écart entre jalons {k - 1} et {k} : {gap} m`)
		end
		-- Repère du chalet : centre de l'emprise de l'emplacement, au sol donné.
		local frame = SummitGeometry.ChaletLocalFrame(1, 240, S) :: CFrame
		local spot = ValleyTemplate.Emplacements.Summit_A :: any
		Equal(frame.Position, Vector3.new(spot.x * S, 240, spot.z * S))
		Nil(SummitGeometry.ChaletLocalFrame(3, 0, S), "site inconnu")
		True(SummitGeometry.InBox(Summit.LoungeBox, Summit.LoungeBox.center), "centre du salon")
	end)

	-- ===== Sauvegarde =====

	test("migration v10 -> v11 : gc = 0 (aucun gain), garde contre la re-migration", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23) -- v12 : village (Village.spec)
		Equal(PlayerData.Default(NOW).gc, 0)
		local record = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
		record.schemaVersion = 10
		record.gc = nil
		record.vg = nil -- champ v12 (village)
		record.v1 = nil -- champ v13 (V1)
		record.vl = nil -- champ v14 (lotissements)
		record.vn = nil -- champ v15 (niveaux des commerces du village)
		record.chestPity, record.chestStock, record.shop, record.quests, record.races, record.legends =
			nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
		record.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
		local data, err, _, _, from = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(from, 10)
		Equal(data.gc, 0)
		-- Un v11 réétiqueté v10 (champ gc présent) : refusé, rien n'est écrit.
		local relabeled = PlayerData.DeepCopy(record)
		relabeled.gc = state({ "Found" })
		local none, refused = PlayerData.Migrate(relabeled, NOW)
		Nil(none)
		Equal(refused, "MigrationFailed")
		-- Aller-retour v11 : gc identique, aucune correction.
		local original = PlayerData.Default(NOW - 100)
		original.gc = SummitRules.WithPartyDay(state({ "Found", "Frame", "Ground" }, 2), TODAY)
		original.chalet.spawn = "Summit"
		local back, backErr, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(original)), NOW)
		Nil(backErr)
		assert(back, "profil attendu")
		Equal(back.gc, original.gc)
		Equal(back.chalet.spawn, "Summit")
		Equal(#corrections, 0)
		-- Apparition « Sommet » sans le rez : ramenée au front de neige (correction).
		local early = PlayerData.Default(NOW - 100)
		early.gc = state({ "Found" })
		early.chalet.spawn = "Summit"
		local fixed = PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(early)), NOW)
		assert(fixed, "profil attendu")
		Equal(fixed.chalet.spawn, "Base")
	end)

	-- ===== Textes (seulement si l'interface client est présente : place complet) =====

	test("textes : un nom par bloc, avantages alignés sur la Config, nom de plaque", function()
		local starter = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = starter and starter:FindFirstChild("Client")
		local ui = client and client:FindFirstChild("UI")
		local stringsModule = ui and ui:FindFirstChild("Strings")
		if stringsModule == nil or not stringsModule:IsA("ModuleScript") then
			return
		end
		local Strings = require(stringsModule) :: any
		for _, block in EconomySummit.Blocks do
			True(typeof(Strings.Summit.Blocks[block.id]) == "string", `nom du bloc {block.id}`)
			Equal(Strings.Summit.BlockPerks[block.id], block.perk, `avantage du bloc {block.id}`)
		end
		Equal(Strings.PadName("Summit_Ground_A"), "Rez · apparition")
		Equal(Strings.PadName("Summit_Frame_B"), "Charpente")
		True(typeof(Strings.Story.Marcel.Hint.Summit) == "string", "réplique de Marcel")
	end)
end
