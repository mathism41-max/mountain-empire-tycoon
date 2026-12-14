--!strict
-- Village.spec : tests du village de montagne, lot 1 (DEC-062, DEC-063 ; docs/design/VILLAGE.md v1.1) : Config (25 plaques, prix, XP, poste de secours n° 6), aspect et positions de chaque plaque, codage `vg` (aller-retour, plafond), plaques visibles (3 achats, 4 plaques au plus, même hors de l'ordre), refus d'achat (§8, §11), identifiants de plaque forgés, déplacement, assainissement, Remote VillageMove (schéma, débit), +5 % d'arrivées avec la gare, 25 ventes / 50,00 € sur 100 clients avec la 1re boutique (Fête ×2), patience du poste de secours (60 -> 70, 75 -> 80, 90 -> 90, infinie), maisons réveillées, petit train, migration v11 -> v12. Propriétaire : lead-luau-developer.
-- Règles PURES (Utilities/VillageRules, VillageRequests, VisitorRules, CrewRules) : aucun service, aucun Studio. Le
-- service (Services/VillageService : plaques, bâtiments, décor, Remotes) se vérifie en Play (MET_Debug Village*).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local BeautyRules = require(Shared.Utilities.BeautyRules)
local CinematicRules = require(Shared.Utilities.CinematicRules)
local CinematicShots = require(Shared.Config.CinematicShots)
local CrewRules = require(Shared.Utilities.CrewRules)
local EconomyConfig = require(Shared.Config.Economy)
local Economy = require(Shared.Types.Economy)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyVillage = require(Shared.Config.EconomyVillage)
local MultPrices = require(Shared.Utilities.MultPrices)
local Network = require(Shared.Types.Network)
local PlayerData = require(Shared.Types.PlayerData)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local Settings = require(Shared.Types.Settings)
local ShotRules = require(Shared.Utilities.ShotRules)
local V1Types = require(Shared.Types.V1)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local Village = require(Shared.Config.Village)
local VillageRequests = require(Shared.Utilities.VillageRequests)
local VillageRules = require(Shared.Utilities.VillageRules)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local VisitorTypes = require(Shared.Types.Visitor)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local VILLAGE_IDS = { "VillageOpen", "VillageOpenShort", "VillageComplete", "VillageCompleteShort" }

-- Strings est un module CLIENT (src/client/UI) : test.project.json le copie en ServerStorage.ClientStrings ; dans le
-- place complet, il est sous StarterPlayerScripts.Client.UI. nil s'il manque (contrôle Python :
-- tools/studio/check_village_footprints.py, sections 7 et 9).
local function clientStrings(): any
	local found: Instance? = ServerStorage:FindFirstChild("ClientStrings")
	if found == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		local ui = if client then client:FindFirstChild("UI") else nil
		found = if ui then ui:FindFirstChild("Strings") else nil
	end
	if found == nil or not found:IsA("ModuleScript") then
		return nil
	end
	return (require :: any)(found)
end
local RICH = 1_000_000_000 -- centimes : assez pour toute plaque

local function idx(id: string): number
	return VillageRules.IndexOf(id) :: number
end

-- Village ouvert, plaques `ids` possédées ; `sites` : bâtiment -> site (2 = B).
local function state(ids: { string }, sites: { [string]: number }?): number
	local vg = VillageRules.WithOpen(0)
	for _, id in ids do
		vg = VillageRules.WithPlate(vg, idx(id))
	end
	for building, site in sites or {} do
		vg = VillageRules.WithSite(vg, building, site)
	end
	return vg
end

-- Toutes les plaques sauf `except`.
local function allBut(except: { string }): { string }
	local skip: { [string]: boolean } = {}
	for _, id in except do
		skip[id] = true
	end
	local out: { string } = {}
	for _, spec in EconomyVillage.Plates do
		if not skip[spec.id] then
			table.insert(out, spec.id)
		end
	end
	return out
end

local function padIds(vg: number): { [string]: boolean }
	local out: { [string]: boolean } = {}
	for _, entry in VillageRules.Visible(vg) do
		out[entry.padId] = true
	end
	return out
end

-- Contrôle commun : au plus OpenOffers achats ouverts et MaxPlates plaques, aucune plaque possédée.
local function checkVisible(vg: number, label: string)
	local list = VillageRules.Visible(vg)
	local offers: { [number]: boolean } = {}
	local count = 0
	for _, entry in list do
		True(not VillageRules.Has(vg, entry.index), `{label} : {entry.padId} déjà possédée`)
		True(VillageRules.PreviousOwned(vg, entry.index), `{label} : {entry.padId} sans l'étape précédente`)
		if not offers[entry.index] then
			offers[entry.index] = true
			count += 1
		end
	end
	True(#list <= EconomyVillage.MaxPlates, `{label} : {#list} plaques`)
	True(count <= EconomyVillage.OpenOffers, `{label} : {count} achats ouverts`)
end

-- Simulation au guichet (comme RefonteB2.spec) : arrivées sans pause, personne n'encaisse sauf `staff`.
local function counterEnv(staff: number?, multiplier: number?): VisitorTypes.CounterEnv
	local value: { [string]: any } = {
		arrivalsPerMinute = 60,
		staffPerMinute = staff or 0,
		patienceSeconds = 0,
		spendMultiplier = multiplier or 1,
		rentalPrice = 300,
	}
	return value :: any
end

local function stationEnv(counter: VisitorTypes.CounterEnv, vg: number?): VisitorTypes.StationEnv
	local env = VisitorRules.EmptyEnv()
	env.open = true
	env.liftLevel = 1
	env.liftLengthMeters = 290
	env.slopeLengthMeters = 315.8
	env.rentalLevel = 1
	env.counter = counter
	if vg then
		env.village = VillageRules.Env(vg) :: any
	end
	return env
end

local function run(state: VisitorTypes.SimState, env: VisitorTypes.StationEnv, steps: number): VisitorTypes.StepReport
	local report = VisitorRules.NewReport()
	for _ = 1, steps do
		VisitorRules.Step(state, env, report)
	end
	return report
end

local function corrected(corrections: { PlayerData.Correction }, field: string): PlayerData.Correction?
	for _, correction in corrections do
		if correction.field == field then
			return correction
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config : 25 plaques, prix croissants, poste de secours n° 6, valeurs de VILLAGE.md", function()
		local plates = EconomyVillage.Plates
		Equal(#plates, 25)
		Equal(VillageRules.PlateCount, 25)
		Equal(plates[1].id, "Gate")
		Equal(plates[1].price, 15_000, "portail : 150 €")
		Equal(plates[2].id, "Station1")
		Equal(plates[2].arrivalsPct, 5, "gare : +5 % de clients")
		Equal(plates[3].id, "Shop1")
		Equal((plates[3].shop :: any).sharePoints, 25)
		Equal((plates[3].shop :: any).priceCents, 200)
		Equal(plates[6].id, "Rescue", "DEC-063 : poste de secours = plaque 6 (bit 5)")
		Equal(plates[6].patienceSeconds, EconomyVillage.RescuePatienceSeconds)
		Equal(EconomyVillage.RescuePatienceSeconds, 10)
		Equal(EconomyVillage.RescuePatienceCap, 80)
		Equal(plates[25].id, "Inn3")
		Equal(plates[25].price, 525_000)
		Equal(EconomyVillage.UnlockClients, 1_000)
		Equal(EconomyVillage.OpenOffers, 3)
		Equal(EconomyVillage.MaxPlates, 4)
		Equal(EconomyVillage.PlateReachStuds, 12)
		Equal(EconomyVillage.XpPct, EconomyProgression.Xp.Pct.Build, "XP 15 % = source Build")
		Equal(EconomyVillage.XpPctDecor, EconomyProgression.Xp.Pct.Step, "XP 5 % = source Step")
		local seen: { [string]: boolean } = {}
		for k, spec in plates do
			True(not seen[spec.id], `identifiant unique : {spec.id}`)
			seen[spec.id] = true
			True(spec.price % 5_000 == 0 and spec.price > 0, `{spec.id} : prix multiple de 50 €`)
			if k > 1 then
				True(spec.price > plates[k - 1].price, `{spec.id} : prix croissant`)
			end
			local decor = spec.building == "Fountain"
				or spec.building == "Tree"
				or spec.building == "Bandstand"
				or spec.building == "Lights"
			Equal(spec.xp, if decor then "Step" else "Build", `{spec.id} : XP 5 % pour un décor, 15 % sinon`)
			True(Village.Plates[spec.id] ~= nil, `{spec.id} : aspect dans Config/Village`)
			local building = ValleyTemplate.Village.Buildings[spec.building]
			True(building ~= nil, `{spec.id} : bâtiment {spec.building} placé dans ValleyTemplate.Village`)
			local twoSites = VillageRules.TwoSiteRank(spec.building) ~= nil
			Equal(#building.sites, if twoSites then 2 else 1, `{spec.building} : emplacements`)
			True(VillageRules.PreviousOwned(state({}), k) == (spec.step == 1), `{spec.id} : étape {spec.step}`)
		end
		-- VILLAGE.md §4 : total 59 450 €, commerces 3,50 € par client encaissé, beauté +50 (v1.2, relecture QA M2 :
		-- +5 aussi sur Station3, Resto2, Inn2, Rink2, Inn3), satisfaction +4.
		local total = 0
		for _, spec in plates do
			total += spec.price
		end
		Equal(total, 5_945_000)
		local full = VillageRules.Effects(state(allBut({})))
		local perClient = 0
		for _, shop in full.shops do
			perClient += shop.sharePoints * shop.priceCents / 100
		end
		Near(perClient, 350, 1e-9, "3,50 € par client")
		Equal(full.beauty, 50)
		Equal(
			VillageRules.BeautyLeft(state(allBut({}))),
			0,
			"village complet : plus aucune beauté de plaque à gagner"
		)
		Equal(VillageRules.BeautyLeft(state({})), 50, "village vide : 50 à gagner")
		Equal(VillageRules.BeautyLeft(state({ "Gate", "Fountain" })), 45, "fontaine achetée : 45")
		Equal(full.satisfaction, 4)
		Equal(full.patienceSeconds, 10)
		-- Genres des commerces du village : jamais celui d'un petit endroit (crédits séparés dans la simulation).
		for _, shop in VillageRules.Effects(state(allBut({}))).shops do
			True((EconomyProgression.SmallSpots :: any)[shop.kind] == nil, `{shop.kind} : genre propre au village`)
		end
	end)

	-- ===== Codage `vg` =====

	test("codage vg : aller-retour, plafond 2^31 - 1, 25 plaques + 5 sites B + ouvert", function()
		local full = VillageRules.Decode(VillageRules.VgMax)
		Equal(full.mask, 2 ^ 25 - 1)
		Equal(full.sitesB, 31)
		Equal(full.open, true)
		Equal(VillageRules.Encode(full), VillageRules.VgMax)
		Equal(VillageRules.Count(VillageRules.VgMax), 25)
		Equal(VillageRules.VgMax, 2_147_483_647)
		local vg = state({ "Gate", "Station1", "Rescue" }, { Station = 2 })
		Equal(VillageRules.Encode(VillageRules.Decode(vg)), vg)
		Equal(VillageRules.SiteOf(vg, "Station"), 2)
		Equal(VillageRules.SiteOf(vg, "Rink"), 1)
		Equal(VillageRules.SiteOf(vg, "Gate"), 1, "place fixe : site 1")
		True(VillageRules.HasId(vg, "Rescue"))
		Equal((vg // 2 ^ 5) % 2, 1, "poste de secours = bit 5")
		Equal(VillageRules.Count(vg), 3)
		Equal(VillageRules.WithoutPlate(vg, idx("Rescue")), state({ "Gate", "Station1" }, { Station = 2 }))
		Equal(VillageRules.Decode(-1).mask, 0, "valeur hors bornes : 0")
		Equal(VillageRules.Decode(0 / 0).open, false)
		Equal(#tostring(VillageRules.VgMax), 10, "10 chiffres au plus dans la sauvegarde")
	end)

	-- ===== Plaques visibles =====

	test("plaques visibles : rien avant l'ouverture, 3 achats et 4 plaques au plus, même hors de l'ordre", function()
		Equal(#VillageRules.Visible(0), 0, "village fermé")
		Equal(#VillageRules.Visible(state({ "Gate" }) - 2 ^ 30), 0, "plaques sans bit ouvert : rien")
		local first = padIds(state({}))
		True(
			first.Village_1_A and first.Village_2_A and first.Village_2_B and first.Village_3_A,
			"portail, gare A/B, boutique"
		)
		Equal(#VillageRules.Visible(state({})), 4)
		local afterGate = padIds(state({ "Gate" }))
		True(
			afterGate.Village_2_A and afterGate.Village_2_B and afterGate.Village_3_A and afterGate.Village_4_A,
			"gare A/B, boutique, chambres"
		)
		-- Une 2e étape suit le site de la 1re.
		local station =
			padIds(state({ "Gate", "Station1", "Shop1", "Lodge1", "Cafe", "Rescue", "Fountain" }, { Station = 2 }))
		True(station.Village_8_B == true and station.Village_8_A == nil, "2e étape de la gare sur le site B")
		-- Hors de l'ordre : deux 1res étapes à 2 emplacements remplissent les 4 plaques, la 3e offre est sautée.
		local holes =
			state(allBut({ "Rink1", "Rink2", "Resto1", "Resto2", "Inn1", "Inn2", "Inn3", "Igloo1", "Igloo2" }))
		local ids = padIds(holes)
		True(ids.Village_9_A and ids.Village_9_B and ids.Village_13_A and ids.Village_13_B, "patinoire et restaurant")
		Equal(#VillageRules.Visible(holes), 4)
		Nil(ids.Village_16_A, "auberge : sautée (5 plaques sinon)")
		checkVisible(holes, "trous")
		-- Balayage pseudo-aléatoire (déterministe) de profils ouverts : jamais plus de 3 achats ni 4 plaques.
		local seed = 12_345
		for _ = 1, 400 do
			seed = (seed * 1_103_515_245 + 12_345) % 2 ^ 31
			local mask = seed % 2 ^ 25
			local sites = (seed // 2 ^ 25) % 32
			checkVisible(VillageRules.Encode({ mask = mask, sitesB = sites, open = true }), `profil {seed}`)
		end
		checkVisible(VillageRules.VgMax, "tout acheté")
		Equal(#VillageRules.Visible(VillageRules.VgMax), 0)
		Equal((VillageRules.Cheapest(state({})) :: any).spec.id, "Gate")
	end)

	-- ===== Achat (§8, §11) =====

	test(
		"achat : refus (fermé, déjà acheté, étape précédente, pas visible, site, fonds), prix de la Config",
		function()
			-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
			MultPrices.WithEnabled(false, function()
				local ok, refusal, price, site = VillageRules.CheckBuy(0, 1, 1, RICH)
				True(not ok)
				Equal(refusal, "Locked", "village fermé")
				ok, refusal, price, site = VillageRules.CheckBuy(state({}), 1, 1, RICH)
				True(ok)
				Nil(refusal)
				Equal(price, 15_000, "prix de la Config, jamais du client")
				Equal(site, 1)
				_, refusal = VillageRules.CheckBuy(state({}), 1, 1, 14_999)
				Equal(refusal, "Funds")
				_, refusal = VillageRules.CheckBuy(state({ "Gate" }), 1, 1, RICH)
				Equal(refusal, "Owned")
				_, refusal = VillageRules.CheckBuy(state({ "Gate" }), idx("Station2"), 1, RICH)
				Equal(refusal, "Locked", "2e étape sans la 1re")
				_, refusal = VillageRules.CheckBuy(state({}), idx("Cafe"), 1, RICH)
				Equal(refusal, "Locked", "plaque pas encore visible")
				ok, _, _, site = VillageRules.CheckBuy(state({ "Gate" }), idx("Station1"), 2, RICH)
				True(ok, "1re étape de la gare sur B")
				Equal(site, 2)
				_, refusal = VillageRules.CheckBuy(state({ "Gate" }), idx("Shop1"), 2, RICH)
				Equal(refusal, "Locked", "place fixe : site B inexistant")
				local stationA = state({ "Gate", "Station1", "Shop1", "Lodge1", "Cafe", "Rescue", "Fountain" })
				True((VillageRules.CheckBuy(stationA, idx("Station2"), 1, RICH)), "2e étape sur le site de la 1re")
				_, refusal = VillageRules.CheckBuy(stationA, idx("Station2"), 2, RICH)
				Equal(refusal, "Locked", "2e étape sur l'autre site : refusée")
				for _, bad in { { 0, 1 }, { 26, 1 }, { 1, 0 }, { 1, 3 }, { 1.5, 1 }, { 1, 1.5 }, { 0 / 0, 1 } } do
					_, refusal = VillageRules.CheckBuy(state({}), bad[1], bad[2], RICH)
					Equal(refusal, "Invalid", `({bad[1]}, {bad[2]})`)
				end
				_, refusal = VillageRules.CheckBuy(state({}), "1" :: any, 1, RICH)
				Equal(refusal, "Invalid", "index texte")
				_, refusal = VillageRules.CheckBuy(state({}), 1, 1, 0 / 0)
				Equal(refusal, "Funds", "solde NaN")
			end)
		end
	)

	test("identifiants de plaque : Village_<n>_<A|B>, identifiants forgés refusés", function()
		Equal(VillageRules.PadId(1, 1), "Village_1_A")
		Equal(VillageRules.PadId(25, 2), "Village_25_B")
		local index, site = VillageRules.ParsePadId("Village_6_A")
		Equal(index, 6)
		Equal(site, 1)
		index, site = VillageRules.ParsePadId("Village_25_B")
		Equal(index, 25)
		Equal(site, 2)
		for _, bad in
			{
				"Village_0_A",
				"Village_01_A",
				"Village_26_A",
				"Village_1_C",
				"Village_1_AA",
				"village_1_A",
				"Village_1_A ",
				"Village__A",
				"Village_100_A",
				"Village_1",
				"Summit_1_A",
				"",
			}
		do
			Nil((VillageRules.ParsePadId(bad)), bad)
		end
		Nil((VillageRules.ParsePadId(12 :: any)), "nombre")
		True(VillageRules.IsPadId("Village_3_A"))
		True(not VillageRules.IsPadId("Summit_3_A"))
		True(not VillageRules.IsPadId(nil))
		-- Le schéma de PadBuy laisse passer les identifiants du village (les contrôles sont dans VillageService).
		True(RefonteRequests.Validators.PadBuy("Village_25_B"), "PadBuy accepte Village_25_B")
		for _, entry in VillageRules.Visible(state({})) do
			local i, s = VillageRules.ParsePadId(entry.padId)
			Equal(i, entry.index, entry.padId)
			Equal(s, entry.site, entry.padId)
		end
	end)

	test("déplacement : 1re étape possédée, site différent, bâtiment 1..5", function()
		local vg = state({ "Gate", "Station1" })
		True((VillageRules.CheckMove(vg, 1, 2)))
		local _, refusal = VillageRules.CheckMove(vg, 1, 1)
		Equal(refusal, "Invalid", "même site")
		_, refusal = VillageRules.CheckMove(vg, 2, 2)
		Equal(refusal, "Locked", "patinoire pas commencée")
		for _, bad in { { 0, 2 }, { 6, 2 }, { 1, 3 }, { 1.5, 2 } } do
			_, refusal = VillageRules.CheckMove(vg, bad[1], bad[2])
			Equal(refusal, "Invalid", `({bad[1]}, {bad[2]})`)
		end
		local moved = VillageRules.WithSite(vg, "Station", 2)
		Equal(VillageRules.SiteOf(moved, "Station"), 2)
		Equal(VillageRules.Count(moved), 2, "aucune plaque perdue")
		Equal(VillageRules.TwoSiteBuilding(1), "Station")
		Equal(VillageRules.TwoSiteBuilding(5), "Igloo")
		Nil(VillageRules.TwoSiteBuilding(6))
	end)

	test("Remote VillageMove : schéma exact, ToServer, débit 1 / 0,1 s ; raison de débit Village", function()
		local v = VillageRequests.Validators
		True(v.VillageMove(1, 1))
		True(v.VillageMove(5, 2))
		True(not v.VillageMove(0, 1))
		True(not v.VillageMove(6, 1))
		True(not v.VillageMove(1, 3))
		True(not v.VillageMove(1), "1 argument")
		True(not v.VillageMove(1, 1, 1), "3 arguments")
		True(not v.VillageMove("1", 1))
		True(not v.VillageMove(0 / 0, 1))
		True(not v.VillageMove(1.5, 1))
		for _, name in VillageRequests.Names do
			local spec = Network.Remotes[name]
			assert(spec, `{name} au catalogue`)
			Equal(spec.direction, "ToServer", name)
			local limit = spec.rateLimit :: any
			True(limit ~= nil, `{name} : débit limité`)
			Equal(limit.capacity, 1)
			Equal(limit.refillPerSecond, 0.1)
		end
		Equal(Economy.DebitReasons.Village, true)
	end)

	-- ===== Assainissement =====

	test("assainissement : type, bits, site sans bâtiment, intro, étape orpheline gardée", function()
		local vg, issues = VillageRules.Sanitize(nil)
		Equal(vg, 0)
		Equal(#issues, 0)
		local bads: { any } = { "x", -1, 1.5, 0 / 0, true, 2 ^ 53, math.huge }
		for _, bad in bads do
			vg, issues = VillageRules.Sanitize(bad)
			Equal(vg, 0, tostring(bad))
			Equal(issues[1], "type", tostring(bad))
		end
		-- A2 (revue QA, §7) : un entier au-delà du format garde ses 31 bits bas (bits 31 et plus écartés, « bits »).
		local gate = state({ "Gate" })
		vg, issues = VillageRules.Sanitize(2 ^ 31 + gate)
		Equal(vg, gate, "2^31 + vg : vg gardé")
		Equal(issues[1], "bits")
		vg, issues = VillageRules.Sanitize(2 ^ 40 + 2 ^ 31 + 3)
		Equal(vg, VillageRules.Sanitize(3), "bits 31 et plus écartés")
		Equal(issues[1], "bits")
		vg, issues = VillageRules.Sanitize(2 ^ 31)
		Equal(vg, 0)
		Equal(issues[1], "bits")
		vg, issues = VillageRules.Sanitize(VillageRules.WithSite(state({ "Gate" }), "Rink", 2))
		Equal(vg, state({ "Gate" }), "site B sans patinoire : retiré")
		Equal(issues[1], "site")
		vg, issues = VillageRules.Sanitize(state({ "Gate" }) - 2 ^ 30)
		Equal(vg, state({ "Gate" }), "plaques sans bit ouvert : ouvert")
		Equal(issues[1], "intro")
		local orphan = state({ "Gate", "Station2" })
		vg, issues = VillageRules.Sanitize(orphan)
		Equal(vg, orphan, "étape orpheline GARDÉE (aucun achat retiré)")
		Equal(issues[1], "orphan")
		vg, issues = VillageRules.Sanitize(VillageRules.VgMax)
		Equal(vg, VillageRules.VgMax)
		Equal(#issues, 0, "tout acheté : rien à corriger")
	end)

	-- ===== Effets sur la station (§5) =====

	test("arrivées : +5 % avec la gare (taux du guichet et affichage), rien sans village", function()
		local station = state({ "Station1" })
		Equal(VillageRules.Env(station).arrivalsPct, 5)
		Near(VisitorRules.VillageArrivalFactor(stationEnv(counterEnv(), station)), 1.05, 1e-9)
		Equal(VisitorRules.VillageArrivalFactor(stationEnv(counterEnv())), 1, "sans village")
		local plain = run(VisitorRules.NewState(50, 0), stationEnv(counterEnv()), 600)
		local boosted = run(VisitorRules.NewState(50, 0), stationEnv(counterEnv(), station), 600)
		Equal(plain.arrivals, 600, "60 / min pendant 10 min")
		Near(boosted.arrivals, 630, 1, "+5 %")
		-- Arbre « arrivées du village » : multiplie le % du village.
		Near(VillageRules.Env(station, 0.1).arrivalsPct, 5.5, 1e-9)
		local sum = 0
		for _, spec in EconomyVillage.Plates do
			sum += spec.arrivalsPct or 0
		end
		Equal(sum, 33, "VILLAGE.md : +33 % de clients avec les 25 plaques")
		Equal(VillageRules.Env(state(allBut({}))).arrivalsPct, sum, "total des 25 plaques")
	end)

	test(
		"commerces : 25 ventes / 50,00 € sur 100 clients avec la 1re boutique, Fête ×2, dans le paiement",
		function()
			local shop = state({ "Gate", "Station1", "Shop1" })
			local env = stationEnv(counterEnv(), shop)
			local shops = (env.village :: any).shops
			Equal(#shops, 1)
			local kind = shops[1].kind
			Equal(kind, "VillageShop1")
			local simState = VisitorRules.NewState(50, 0)
			local report = VisitorRules.NewReport()
			local total = 0
			for _ = 1, 100 do
				total += VisitorRules.VillageShopSales(simState, env, report)
			end
			Equal(report.villageSales[kind], 25)
			Equal(total, 5_000, "25 × 2,00 €")
			Equal(report.villageCents, 5_000)
			Equal(report.smallCents, 0, "aucune vente de petit endroit")
			local party = stationEnv(counterEnv(nil, 2), shop)
			local partyState, partyReport = VisitorRules.NewState(50, 0), VisitorRules.NewReport()
			local partyTotal = 0
			for _ = 1, 100 do
				partyTotal += VisitorRules.VillageShopSales(partyState, party, partyReport)
			end
			Equal(partyTotal, 10_000, "Fête ×2")
			Equal(
				VisitorRules.VillageShopSales(
					VisitorRules.NewState(50, 0),
					stationEnv(counterEnv()),
					VisitorRules.NewReport()
				),
				0
			)
			-- Simulation complète : les ventes suivent les clients encaissés et sont comprises dans le revenu.
			local served = run(VisitorRules.NewState(50, 0), stationEnv(counterEnv(30), shop), 300)
			True(served.passes > 0, "clients encaissés")
			Equal(served.villageSales[kind] or 0, served.passes // 4, "une vente tous les 4 clients")
			Equal(served.villageCents, 200 * (served.villageSales[kind] or 0))
			True(served.villageCents <= served.earned, "compris dans earned")
			-- Arbre « part des boutiques » : points ajoutés, plafonnés à 100.
			Equal(VillageRules.Env(shop, nil, 5).shops[1].sharePoints, 30)
			Equal(VillageRules.Env(shop, nil, 500).shops[1].sharePoints, 100)
			-- 2e étape du restaurant : remplace la 1re (un seul genre par bâtiment).
			local resto = VillageRules.Effects(
				state(allBut({ "Resto2", "Shop3", "Inn2", "Rink2", "StreetLights", "Igloo1", "Igloo2", "Inn3" }))
			).shops
			for _, entry in resto do
				if entry.kind == "VillageResto" then
					Equal(entry.priceCents, 400)
				end
			end
			local resto2 = VillageRules.Effects(state(allBut({}))).shops
			for _, entry in resto2 do
				if entry.kind == "VillageResto" then
					Equal(entry.priceCents, 450, "terrasse : 20 % × 4,50 €")
					Equal(entry.sharePoints, 20)
				end
			end
		end
	)

	test("poste de secours : 60 -> 70, 75 -> 80, 90 -> 90, patience infinie inchangée", function()
		Equal(CrewRules.RescueBonus(60, 10), 10)
		Equal(CrewRules.RescueBonus(75, 10), 5)
		Equal(CrewRules.RescueBonus(90, 10), 0)
		Equal(CrewRules.RescueBonus(0, 10), 0, "patience infinie")
		Equal(CrewRules.RescueBonus(60, nil), 0, "sans poste")
		Equal(CrewRules.RescueBonus(60, 0 / 0), 0)
		local base = EconomyProgression.Patience.AfterHireSeconds
		local rescue = VillageRules.Env(state({ "Gate", "Station1", "Shop1", "Lodge1", "Cafe", "Rescue" }))
		Equal(rescue.counterPatienceSeconds, 10)
		Equal(VillageRules.Env(state({ "Gate" })).counterPatienceSeconds, 0, "sans poste")
		for _, case in { { 60, 70 }, { 75, 80 }, { 90, 90 } } do
			local target, expected = case[1], case[2]
			if target >= base then
				local patience = CrewRules.CounterPatience({
					everHired = true,
					neverLeaves = false,
					kindness = 0,
					upgradeSeconds = target - base,
					treeSeconds = 0,
					villageSeconds = rescue.counterPatienceSeconds,
				})
				Equal(patience, expected, `{target} s`)
			end
		end
		local function infinite(everHired: boolean, neverLeaves: boolean): number
			return CrewRules.CounterPatience({
				everHired = everHired,
				neverLeaves = neverLeaves,
				kindness = 0,
				upgradeSeconds = 0,
				treeSeconds = 0,
				villageSeconds = 10,
			})
		end
		Equal(infinite(false, false), 0, "avant la 1re embauche : infinie")
		Equal(infinite(true, true), 0, "ACC_SB : infinie")
	end)

	test("maisons réveillées : min(12, plaques ÷ 2) ; train : voitures, trajet, arrêt", function()
		Equal(VillageRules.HousesAwake(0), 0)
		Equal(VillageRules.HousesAwake(state({ "Gate", "Station1", "Shop1" })), 1)
		Equal(VillageRules.HousesAwake(state(allBut({ "Inn3" }))), 12, "24 plaques")
		Equal(VillageRules.HousesAwake(VillageRules.VgMax), 12, "25 plaques")
		Equal(VillageRules.TrainCars(state({ "Station1" }), 2, "Station3"), 2)
		Equal(VillageRules.TrainCars(state(allBut({})), 2, "Station3"), 3)
		local motion: VillageRules.TrainMotion = { speed = 25, brake = 50, stopSeconds = 12 }
		Equal((VillageRules.TrainDistance(10, 1_000, nil, motion)), 250)
		Equal((VillageRules.TrainDistance(10, 1_000, 500, motion)), 250)
		Equal((VillageRules.TrainDistance(18, 1_000, 500, motion)), 450, "début du freinage")
		local at, stopped = VillageRules.TrainDistance(23, 1_000, 500, motion)
		Equal(at, 500)
		True(stopped, "à quai")
		local after = VillageRules.TrainDistance(38, 1_000, 500, motion)
		Near(after, 550, 1e-9, "fin de l'accélération")
		Equal(VillageRules.TrainDuration(1_000, 500, motion), 56)
		Near((VillageRules.TrainDistance(56, 1_000, 500, motion)), 1_000, 1e-9)
		local previous = 0
		for t = 0, 60, 0.5 do
			local d = VillageRules.TrainDistance(t, 1_000, 500, motion)
			True(d >= previous - 1e-9, `jamais en arrière ({t} s)`)
			previous = d
		end
		local train = Village.Train
		True(
			VillageRules.TrainDuration(2 * (185 * 2.5 + train.HideBehindStuds + 60), 400, motion) < train.PeriodSeconds,
			"un passage tient dans la période"
		)
	end)

	-- ===== Lot 2 : beauté, satisfaction, interface, effets vivants =====

	test(
		"lot 2 : beauté du village ajoutée à la station (bornée à 25, BEAUTE v0.2 M3), plafond 100, entrée non modifiée",
		function()
			local base = BeautyRules.Compute({}, {})
			Equal(base.station, 0)
			local none = BeautyRules.WithVillage(base, nil)
			Equal(none.station, 0)
			Nil(none.village, "sans village : aucun lieu « Village »")
			Nil(BeautyRules.WithVillage(base, 0).village)
			Nil(BeautyRules.WithVillage(base, 0 / 0).village, "NaN ignoré")
			local full = VillageRules.Effects(state(allBut({}))).beauty
			Equal(full, 50, "10 plaques à +5 (fontaine, sapin, kiosque, éclairage, bar de glace + 5 étapes v1.2)")
			local result = BeautyRules.WithVillage(base, full)
			Equal(result.village, 50, "le lieu « Village » garde sa beauté complète (paliers)")
			Equal(result.station, 25, "la station n'en reçoit que 25 (Beauty.VillageStationCap)")
			Equal(base.station, 0, "résultat d'entrée intact")
			Nil(base.village)
			local high = { places = base.places, station = 90, assigned = base.assigned }
			Equal(BeautyRules.WithVillage(high :: any, full).station, 100, "plafond de la station")
			Equal(BeautyRules.WithVillage(base, 500).village, EconomyConfig.Beauty.PlaceCap, "plafond du lieu")
			-- Terme de satisfaction : toujours plafonné à BeautyMax.
			True(VisitorRules.BeautyBonus(stationEnv(counterEnv())) <= EconomyConfig.Satisfaction.BeautyMax)
			local decorOnly = VillageRules.Effects(state({ "Gate", "Fountain", "XmasTree" })).beauty
			Equal(decorOnly, 10, "2 décors : +10")
		end
	)

	test("lot 2 : satisfaction +1 patinoire (x2), kiosque, bar de glace, dans le plafond 0..100", function()
		local record: { [string]: any } = {
			id = 1,
			stage = VisitorTypes.Stages.Descent,
			timer = 10,
			duration = 40,
			needsRental = false,
			lapsLeft = 1,
			wait = 0,
			satExtra = 0,
			noCafe = false,
		}
		local visitor = record :: any
		local without = VisitorRules.Satisfaction(visitor, stationEnv(counterEnv()))
		local fullVg = state(allBut({}))
		Equal(VillageRules.Env(fullVg).satisfaction, 4)
		Equal(VisitorRules.Satisfaction(visitor, stationEnv(counterEnv(), fullVg)), without + 4)
		local rinkOnly = state({ "Gate", "Station1", "Shop1", "Rink1" })
		Equal(VillageRules.Env(rinkOnly).satisfaction, 1)
		Equal(VisitorRules.Satisfaction(visitor, stationEnv(counterEnv(), rinkOnly)), without + 1)
		Equal(VisitorRules.VillageSatisfaction(stationEnv(counterEnv())), 0, "sans village")
		record.satExtra = 200
		Equal(VisitorRules.Satisfaction(visitor, stationEnv(counterEnv(), fullVg)), 100, "plafond 100")
	end)

	test("lot 2 : ordre de l'onglet Village (Strings.Village.Order) = ordre des 25 plaques", function()
		local Strings = clientStrings()
		if Strings == nil then
			print("[Village.spec] Strings absent : ordre vérifié par check_village_footprints.py")
			return
		end
		local order = Strings.Village.Order
		Equal(#order, 25)
		for i, spec in EconomyVillage.Plates do
			Equal(order[i], spec.id, `Order[{i}]`)
		end
	end)

	test("lot 2 : effets vivants dans les budgets du §10, enseignes et fumées sur des plaques connues", function()
		local life = Village.Life
		True(life.MaxLights <= 24 and life.MaxEmitters <= 8, "budgets")
		True(life.LightRange <= 16 and life.SmokeRate <= 10, "portée, particules")
		Equal(life.LightsCutStuds, 300)
		Equal(life.ParticlesCutStuds, 600)
		Equal(life.Travellers.Max, 4)
		Nil((life :: any).Signs, "lot 3 : enseignes dans Strings.Village.Signs")
		-- V1-2 : les étapes de la V1 (Types/V1.PlateBuilding) partagent ces effets (Station/V1).
		local function known(id: string): boolean
			return VillageRules.IndexOf(id) ~= nil or V1Types.PlateBuilding[id] ~= nil
		end
		for id in life.Smoke do
			True(known(id), `fumée : {id}`)
		end
		for id in life.Warm do
			True(known(id), `fenêtres : {id}`)
		end
		-- M2 (revue QA) : quotas de lumières (somme = MaxLights) ; lampadaires (1 sur LampLightEvery) dans leur quota ;
		-- une lumière par étape « chaude » au plus.
		local quota = 0
		for _, n in life.LightQuota do
			quota += n
		end
		Equal(quota, life.MaxLights, "quotas")
		True(#ValleyTemplate.Village.Lamps // life.LampLightEvery <= life.LightQuota.Lamps, "lampadaires")
		Equal(life.LightQuota.Tree, 1)
		Equal(life.LightQuota.Grandma, 1)
		True(#ValleyTemplate.Village.Lamps * life.LampStepSeconds <= life.ShowSeconds, "lampadaires en 10 s")
		True(Village.AppearSeconds + life.Garland.Seconds + 1 <= life.ShowSeconds, "guirlande en 10 s")
		local doorZ = life.Travellers.DoorMeters
		local station = ValleyTemplate.Village.Buildings.Station.sites[1]
		True(
			doorZ > station.z + station.size.Y / 2 / ValleyTemplate.SpotStudsPerMeter,
			"sortie devant la façade de la gare"
		)
		True(life.Travellers.GateMeters < ValleyTemplate.Village.StreetTop, "porte dans la rue")
	end)

	-- ===== Lot 3 : cinématiques, verrou, voyageurs, Mamie Jo, modèles de l'Art =====

	test(
		"lot 3 : 4 séquences du village conformes à Check, 8 s / 4 s, fin sur la caméra de jeu, textes connus",
		function()
			local Strings = clientStrings()
			for _, id in VILLAGE_IDS do
				local found = CinematicShots.Sequences[id]
				True(found ~= nil, id)
				local s = found :: ShotRules.Sequence
				local problems = ShotRules.Check(s)
				Equal(#problems, 0, `{id} : {table.concat(problems, " ; ")}`)
				Equal(s.duration, if string.sub(id, -5) == "Short" then 4 else 8, id)
				-- Ouverture : accusé « VillageOpen » (rattrapage au chargement, 2026-12-08) ; fin : aucun.
				Equal(s.seenId, if string.sub(id, 1, 11) == "VillageOpen" then "VillageOpen" else nil, id)
				for _, shot in s.shots do
					True(ShotRules.OnGrid(shot.start), `{id} {shot.name} sur la grille`)
				end
				local last = s.shots[#s.shots]
				local final = last.moves[#last.moves]
				Equal(final.to, s.duration, `{id} : dernier mouvement jusqu'à la fin`)
				Equal((final.path :: { ShotRules.Point })[1].anchor, "GameCamera", `{id} : fin sur la caméra de jeu`)
				Equal(s.letterbox[#s.letterbox].value, 0)
				True(#s.texts >= 1, `{id} : titre`)
				for _, event in s.texts do
					if Strings then
						True(typeof(Strings.Cinematic.Village[event.key]) == "string", `{id} : texte {event.key}`)
						True(
							typeof(Strings.CinematicEnglish.Village[event.key]) == "string",
							`{id} : anglais {event.key}`
						)
					end
				end
				for _, cue in s.cues do
					True(CinematicShots.Sounds[cue.sound] ~= nil, `{id} : son {cue.sound}`)
				end
			end
			-- Beats lus par client/Cinematic/VillageScene.
			local open = CinematicShots.Sequences.VillageOpen :: ShotRules.Sequence
			for _, beat in { "Coin", "CoinTo", "TrainFrom", "TrainPass", "TrainTo", "PlatesGate", "PlatesShop" } do
				True(open.beats[beat] ~= nil, `VillageOpen : beat {beat}`)
			end
			local complete = CinematicShots.Sequences.VillageComplete :: ShotRules.Sequence
			for _, beat in
				{ "LastBuilt", "LastBuiltTo", "ScaffoldOff", "SignOn", "TrainFrom", "TrainStop", "DoorsOpen" }
			do
				True(complete.beats[beat] ~= nil, `VillageComplete : beat {beat}`)
			end
			True(complete.beats.TrainFrom < complete.beats.TrainStop, "le train freine avant de s'arrêter")
			local short = CinematicShots.Sequences.VillageCompleteShort :: ShotRules.Sequence
			Nil(short.beats.TrainFrom, "version courte : ni train ni voyageurs")
		end
	)

	test("lot 3 : choix selon le réglage, verrou du serveur ≥ durée de la cinématique", function()
		local ENUM = Settings.Enums.Cinematics
		for _, kind in { "VillageOpen", "VillageComplete" } do
			local id, short = CinematicRules.Choose(kind :: any, true, ENUM.Full)
			Equal(id, kind)
			Equal(short, false)
			id, short = CinematicRules.Choose(kind :: any, true, ENUM.Short)
			Equal(id, `{kind}Short`)
			Equal(short, true)
			Nil((CinematicRules.Choose(kind :: any, true, ENUM.Off)))
		end
		True(Village.CinematicLockSeconds >= CinematicShots.Sequences.VillageOpen.duration)
		True(Village.CinematicLockSeconds >= CinematicShots.Sequences.VillageComplete.duration)
		True(Village.CinematicLockSeconds <= 15, "fenêtre courte")
	end)

	test("lot 3 : aucun voyageur avant la 1re étape de la gare ; jamais d'arrêt sans gare", function()
		Equal(VillageRules.TravellersAtStop(0, 2, 4), 0, "village fermé")
		Equal(VillageRules.TravellersAtStop(state({ "Gate" }), 2, 4), 0, "sans gare")
		Equal(VillageRules.TravellersAtStop(state({ "Gate", "Station1" }), 2, 4), 3)
		Equal(VillageRules.TravellersAtStop(state(allBut({})), 2, 4), 4, "plafond")
		local motion: VillageRules.TrainMotion = { speed = 25, brake = 50, stopSeconds = 12 }
		for t = 0, 90, 0.25 do
			local _, stopped = VillageRules.TrainDistance(t, 1_000, nil, motion)
			True(not stopped, `sans gare : jamais à quai ({t} s)`)
		end
	end)

	test("lot 3 : maison de Mamie Jo = maison endormie la plus proche de la place, côté est (DEC-068)", function()
		local plaza = ValleyTemplate.Village.PlazaCenter
		local best, distance = 0, math.huge
		for k, house in ValleyTemplate.Village.Houses do
			-- DEC-068 : les n° 5 et 6 sont symétriques (même distance) ; Mamie Jo habite côté est (n° 6).
			local d = (Vector2.new(house.x, house.z) - plaza).Magnitude
			if house.x > 0 and d < distance then
				best, distance = k, d
			end
		end
		Equal(Village.Life.GrandmaHouse, best)
	end)

	test(
		"lot 3 : modèles de l'Art (train en 2 modèles, écartement 4, quai le long de la voie, porte 36, vitrines)",
		function()
			local train = Village.Train
			Equal(train.LocoAsset, "Village/MET_Village_Train_Loco")
			Equal(train.CarAsset, "Village/MET_Village_Train_Car")
			Equal(Village.RailGauge, 4)
			-- Gare : axe de la voie du modèle à 20,4 studs du pivot, côté quai (opposé à la façade, cran 12 : -Z).
			local railZ = ValleyTemplate.Sculpt.RailFrom.Y
			for _, site in ValleyTemplate.Village.Buildings.Station.sites do
				Near(site.z - 20.4 / ValleyTemplate.SpotStudsPerMeter, railZ, 0.5, "quai le long de la voie")
			end
			Equal(ValleyTemplate.Village.Buildings.Gate.sites[1].size.X, 36)
			local vitrines = { Shop1 = "Souvenirs", Shop2 = "Ski", Shop3 = "Cheese" }
			for id, name in vitrines do
				local pieces = Village.Plates[id].pieces
				Equal(pieces[1].asset, "Village/MET_Village_Shop", id)
				Equal(pieces[2].asset, `Village/MET_Village_ShopVitrine_{name}`, id)
				Equal(#pieces[2].boxes, 0, `{id} : vitrine sans greybox`)
			end
		end
	)

	test("lot 3 : enseignes (Strings.Village.Signs) sur des plaques connues, bulles de Léa", function()
		local Strings = clientStrings()
		if Strings == nil then
			print("[Village.spec] Strings absent : enseignes vérifiées par check_village_footprints.py")
			return
		end
		local count = 0
		for id, text in Strings.Village.Signs do
			-- V1 (CONTENU_V1 §3.2 à §3.5) : enseignes de l'école, du bar d'altitude et de l'hôtel, plaques V1 hors du village
			True(
				VillageRules.IndexOf(id) ~= nil
					or id == "School3"
					or id == "SchoolGround"
					or id == "AltBar2"
					or id == "Hotel3",
				`enseigne : {id}`
			)
			True(typeof(text) == "string" and #text > 0, `enseigne : {id}`)
			count += 1
		end
		True(count >= 5)
		Equal(Strings.Village.Signs.Station2, "Gare")
		True(typeof(Strings.Village.LeaOpen) == "string" and typeof(Strings.Village.LeaComplete) == "string")
	end)

	-- ===== Sauvegarde =====

	test("migration v11 -> v12 : vg = 0 (aucun gain), garde, aller-retour, corrections", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
		Equal(PlayerData.Default(NOW).vg, 0)
		local record = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
		record.schemaVersion = 11
		record.vg = nil
		record.v1 = nil -- champ v13 (V1)
		record.vl = nil -- champ v14 (lotissements)
		record.vn = nil -- champ v15 (niveaux des commerces du village)
		record.chestPity, record.chestStock, record.shop, record.quests, record.races, record.legends =
			nil, nil, nil, nil, nil, nil -- champs v16 (lot G1, DEC-089)
		record.ac = nil -- champ v17 (chalets 2 et 3, DEC-092)
		local data, err, _, _, from = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(from, 11)
		Equal(data.vg, 0, "aucune plaque ni ouverture rétroactive (VillageService ouvre à la seconde suivante)")
		local relabeled = PlayerData.DeepCopy(record)
		relabeled.vg = state({ "Gate" })
		local none, refused = PlayerData.Migrate(relabeled, NOW)
		Nil(none)
		Equal(refused, "MigrationFailed", "v12 réétiqueté v11 : refusé")
		local original = PlayerData.Default(NOW - 100)
		original.vg = state({ "Gate", "Station1", "Shop1", "Rescue" }, { Station = 2 })
		local back, backErr, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(PlayerData.Encode(original)), NOW)
		Nil(backErr)
		assert(back, "profil attendu")
		Equal(back.vg, original.vg)
		Nil(corrected(corrections, "vg"), "aucune correction")
		-- Valeur forgée : 0 et correction ; étape orpheline : gardée et signalée.
		local forged = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
		forged.vg = "9999"
		local fixed, _, _, fixes = PlayerData.Migrate(forged, NOW)
		assert(fixed, "profil attendu")
		Equal(fixed.vg, 0)
		True(corrected(fixes, "vg") ~= nil, "correction vg")
		local orphanRecord = PlayerData.Encode(PlayerData.Default(NOW - 100)) :: any
		orphanRecord.vg = state({ "Gate", "Station2" })
		local kept, _, _, orphanFixes = PlayerData.Migrate(orphanRecord, NOW)
		assert(kept, "profil attendu")
		Equal(kept.vg, state({ "Gate", "Station2" }), "rien n'est retiré")
		local note = corrected(orphanFixes, "vg") :: PlayerData.Correction
		Equal(note.original, "villageOrphan")
	end)
end
