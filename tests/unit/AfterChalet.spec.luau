--!strict
-- AfterChalet.spec : chalets 2 et 3 de l'après-chalet (DEC-092) : Config/AfterChalet, Config/EconomyAfterChalet (prix PROVISOIRES), Config/AfterChaletModels (généré), Utilities/AfterChaletRules (sauvegarde `ac` sur 29 bits, achats dans l'ordre, déblocage, styles, palette, chantier, sentier rapide, hors ligne, assainissement), Utilities/AfterChaletRequests (Remote ChaletStyle), contrats (Network, Economy, ClientContract) et schéma v17 (migration v16 -> v17, garde contre la re-migration). Propriétaire : lead-luau-developer.
-- Règles PURES : aucun service. La pose des modèles, la glace, les plaques et le sentier rapide (AfterChaletService) se
-- vérifient en Play (MET_Debug AfterChalet*). Écrite le 2026-12-09 ; exécutée en Play par le Studio Director (1139/1139). Tests « QA : » ajoutés par la revue QA du 2026-12-09, pas encore exécutés.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local AfterChalet = require(Shared.Config.AfterChalet)
local AfterChaletModels = require(Shared.Config.AfterChaletModels)
local AfterChaletRequests = require(Shared.Utilities.AfterChaletRequests)
local AfterChaletRules = require(Shared.Utilities.AfterChaletRules)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyAfterChalet = require(Shared.Config.EconomyAfterChalet)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local EconomySummit = require(Shared.Config.EconomySummit)
local EconomyTypes = require(Shared.Types.Economy)
local LookRules = require(Shared.Utilities.LookRules)
local MultPrices = require(Shared.Utilities.MultPrices)
local Network = require(Shared.Types.Network)
local PlayerData = require(Shared.Types.PlayerData)
local SummitRules = require(Shared.Utilities.SummitRules)
local TestKit = require(script.Parent.TestKit)
local V1Rules = require(Shared.Utilities.V1Rules)
local VillageRules = require(Shared.Utilities.VillageRules)

local Equal, True, Nil, Near = TestKit.Equal, TestKit.True, TestKit.Nil, TestKit.Near

local NOW = 1_800_000_000
local R = AfterChaletRules
local REFUGE, LAKE = 1, 2
local EXT, INT = 1, 2

local function call(...: any): boolean
	local ok, result = pcall(AfterChaletRequests.Validators.ChaletStyle, ...)
	return ok and result == true
end

local function fieldsOf(corrections: { PlayerData.Correction }): { [string]: number }
	local out: { [string]: number } = {}
	for _, correction in corrections do
		out[correction.field] = (out[correction.field] or 0) + 1
	end
	return out
end

local function refugeDone(): number
	return R.WithPieces(0, REFUGE, R.PieceCount(REFUGE))
end

return function(test: TestKit.TestFn)
	-- ===== Config =====

	test("Config : gelées, 2 chalets (7 et 6 morceaux), prix provisoires en centimes, style 1 gratuit", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			True(
				table.isfrozen(AfterChalet) and table.isfrozen(EconomyAfterChalet) and table.isfrozen(AfterChaletModels)
			)
			Equal(table.concat(AfterChalet.Order, ","), "Refuge,Lake")
			Equal(R.ChaletCount, 2)
			Equal(R.PieceCount(REFUGE), 7)
			Equal(R.PieceCount(LAKE), 6)
			Equal(R.PieceCount(3), 0)
			Equal(EconomyAfterChalet.Provisional, true, "prix à confirmer par game-economy-designer")
			for _, id in AfterChalet.Order do
				local economy = EconomyAfterChalet.Chalets[id]
				local models = AfterChaletModels[id]
				Equal(#economy.pieces, #models.pieces, `{id} : un prix par morceau`)
				for piece, price in economy.pieces do
					True(price > 0 and price % 1 == 0, `{id} morceau {piece} : centimes entiers > 0`)
				end
				for _, list in { economy.exterior, economy.interior } do
					Equal(#list, 3)
					Equal(list[1], 0, `{id} : style 1 gratuit`)
					True(list[2] > 0 and list[3] > 0, `{id} : styles 2 et 3 payants`)
				end
				True(models.exterior[1].free and models.interior[1].free)
				for _, name in models.pieces do
					True(string.sub(name, 1, 4) == "MET_", `{name} : nom de modèle MET_*`)
				end
			end
			-- Liste v3 (euros x 100) : refuge 50 000 € -> 100 000 €, lac 150 000 € -> 220 000 €.
			Equal(R.Price(REFUGE, 1), 5_000_000)
			Equal(R.Price(REFUGE, 7), 10_000_000)
			Equal(R.Price(LAKE, 1), 15_000_000)
			Equal(R.Price(LAKE, 6), 22_000_000)
		end)
	end)

	test("Config : emplacements (terrasse à -10 m, de part et d'autre du village), repères et plaques", function()
		local refuge, lake = AfterChalet.Sites.Refuge, AfterChalet.Sites.Lake
		Equal(refuge.x, -125)
		Equal(lake.x, 125)
		Equal(refuge.z, lake.z, "même rangée")
		Equal(refuge.rot, 18, "façade vers +X (la Grand-Rue)")
		Equal(lake.rot, 6, "façade vers -X (la glace côté village)")
		for _, id in AfterChalet.Order do
			local site = AfterChalet.Sites[id]
			for k = 1, 4 do
				True(site.markers[`Scaffold_{k}`] ~= nil, `{id} : Scaffold_{k}`)
			end
			True(site.markers.Piles_1 ~= nil and site.markers.Piles_2 ~= nil, `{id} : tas`)
			True(site.markers[site.trailPostMarker] ~= nil, `{id} : repère du poteau`)
			Equal(#site.plateOfPiece, R.PieceCount(R.IndexOf(id) :: number), `{id} : une plaque par morceau`)
			for _, plate in site.plateOfPiece do
				True(plate == 1 or plate == 2)
			end
			True(site.exteriorPiece >= 1 and site.interiorPiece >= 1)
		end
		Equal(refuge.trailPostPiece, 7, "morceau 7 du refuge : poteau du sentier rapide")
		Equal(lake.trailPostPiece, 6, "morceau 6 du lac : salon et 3e poteau")
		True(AfterChalet.TrailArriveAhead > AfterChalet.TrailRadiusStuds, "arrivée hors de l'anneau")
		True(AfterChalet.TrailRearmStuds > AfterChalet.TrailRadiusStuds, "réarmement plus loin que l'anneau")
	end)

	test(
		"Config/AfterChaletModels : styles de l'Art (toit soulevé du Grand lodge, toit caché de la Maison de verre)",
		function()
			local refuge, lake = AfterChaletModels.Refuge, AfterChaletModels.Lake
			Equal(refuge.exterior[3].id, "GrandLodge")
			Near(refuge.exterior[3].roofLift, 9.6, 1e-9)
			Equal(refuge.exterior[3].liftModel, "MET_Refuge_03_Roof")
			Equal(lake.exterior[2].id, "GlassHouse")
			Equal(lake.exterior[2].hidePieces[1], "MET_LakeChalet_03_Roof")
			Equal(refuge.removeAtPiece, 3)
			Equal(lake.removeAtPiece, 3)
			Equal(refuge.pieces[7], "MET_Chalet_TrailPost")
			for _, id in AfterChalet.Order do
				for side, list in { AfterChaletModels[id].exterior, AfterChaletModels[id].interior } do
					Equal(#list, 3, `{id} côté {side} : 3 styles`)
				end
				for _, style in AfterChaletModels[id].interior do
					True(#style.items > 0, `{id} {style.id} : meubles`)
					for _, item in style.items do
						True(string.sub(item.asset, 1, 4) == "MET_", item.asset)
					end
				end
			end
		end
	)

	-- ===== Sauvegarde `ac` =====

	test("ac : 29 bits, morceaux des deux chalets indépendants, WithPieces exact", function()
		Equal(R.AcMax, 2 ^ 29 - 1)
		local ac = R.WithPiece(0, REFUGE, 1)
		True(R.Has(ac, REFUGE, 1))
		Equal(R.Has(ac, LAKE, 1), false, "bits séparés")
		ac = R.WithPiece(ac, LAKE, 6)
		Equal(R.Count(ac, REFUGE), 1)
		Equal(R.Count(ac, LAKE), 1)
		Equal(R.WithPiece(ac, LAKE, 6), ac, "idempotent")
		Equal(R.Has(ac, REFUGE, 0), false)
		Equal(R.Has(ac, REFUGE, 8), false)
		local full = R.WithPieces(0, REFUGE, 99)
		Equal(R.Count(full, REFUGE), 7, "borné à 7")
		True(R.IsComplete(full, REFUGE))
		Nil(R.NextPiece(full, REFUGE))
		Equal(R.WithPieces(full, REFUGE, 2), R.WithPieces(0, REFUGE, 2), "retire les morceaux au-delà de n")
		Equal(R.NextPiece(R.WithPieces(0, LAKE, 4), LAKE), 5)
		Equal(R.WithPieces(R.WithPieces(0, LAKE, 6), REFUGE, 0), R.WithPieces(0, LAKE, 6), "lac intact")
		True(R.WithPieces(R.WithPieces(0, REFUGE, 7), LAKE, 6) < 2 ^ 13, "morceaux : bits 0 à 12")
	end)

	test(
		"DEC-187 (Q5) : échelle allumée, le Refuge s'ouvre sans le grand chalet fini ; le Lac attend toujours le Refuge",
		function()
			MultPrices.WithEnabled(true, function()
				True(R.Unlocked(0, REFUGE, false), "refuge ouvert sans chalet fini")
				Equal(R.Unlocked(0, LAKE, false), false, "lac fermé tant que le refuge n'est pas complet")
			end)
		end
	)

	test("déblocage et plaques visibles : grand chalet achevé -> Refuge ; Refuge complet -> Lac", function()
		MultPrices.WithEnabled(false, function()
			Equal(#R.Visible(0, false), 0, "grand chalet inachevé : aucune plaque")
			Equal(R.Unlocked(0, REFUGE, false), false)
			local first = R.Visible(0, true)
			Equal(#first, 1)
			Equal(first[1].padId, "Refuge_1")
			Equal(first[1].price, R.Price(REFUGE, 1))
			local six = R.WithPieces(0, REFUGE, 6)
			Equal(R.Visible(six, true)[1].padId, "Refuge_7")
			Equal(R.Unlocked(six, LAKE, true), false, "lac fermé tant que le refuge n'est pas complet")
			local plates = R.Visible(refugeDone(), true)
			Equal(#plates, 1)
			Equal(plates[1].padId, "Lake_1")
			Equal(plates[1].chalet, LAKE)
			local all = R.WithPieces(refugeDone(), LAKE, 6)
			Equal(#R.Visible(all, true), 0, "tout construit : plus de plaque")
		end)
	end)

	test("identifiants de plaque : Refuge_<n> et Lake_<n>, sans collision avec les autres plaques", function()
		Equal(R.PadId(REFUGE, 3), "Refuge_3")
		Equal(R.PadId(LAKE, 6), "Lake_6")
		local c, p = R.ParsePadId("Lake_6")
		Equal(c, LAKE)
		Equal(p, 6)
		for _, bad in { "Lake_7", "Refuge_0", "Refuge_8", "Refuge_1_A", "Summit_1_A", "Village_1_A", "lake_1", "", 5 } do
			Equal(R.IsPadId(bad), false, `refusé : {tostring(bad)}`)
		end
		for _, id in { "Refuge_1", "Lake_1", "Refuge_7" } do
			True(R.IsPadId(id))
			Equal(SummitRules.IsPadId(id), false, `{id} : pas une plaque du grand chalet`)
			Equal(VillageRules.IsPadId(id), false, `{id} : pas une plaque du village`)
			Equal(V1Rules.IsPadId(id), false, `{id} : pas une plaque V1`)
			Equal(LookRules.IsPadId(id), false, `{id} : pas une plaque d'apparence`)
		end
	end)

	test("CheckBuy : ordre, déblocage, déjà possédé, fonds, arguments invalides", function()
		-- DEC-178 : règles d'avant l'échelle multiplicative (prix, bornes) : drapeau MultiplicativeBuys forcé éteint.
		MultPrices.WithEnabled(false, function()
			local rich = 10 ^ 12
			for _, bad in { { 0, 1 }, { 3, 1 }, { 1.5, 1 }, { "1", 1 }, { 1, 0 }, { 1, 8 }, { 2, 7 }, { 1, 0 / 0 } } do
				local ok, refusal = R.CheckBuy(0, bad[1], bad[2], true, rich)
				Equal(ok, false)
				Equal(refusal, "Invalid", `{tostring(bad[1])}, {tostring(bad[2])}`)
			end
			local ok, refusal, price = R.CheckBuy(0, REFUGE, 1, false, rich)
			Equal(ok, false)
			Equal(refusal, "Locked", "grand chalet inachevé")
			Equal(price, R.Price(REFUGE, 1))
			Equal(select(2, R.CheckBuy(0, REFUGE, 2, true, rich)), "Locked", "morceau 2 avant le 1")
			Equal(select(2, R.CheckBuy(R.WithPiece(0, REFUGE, 1), REFUGE, 1, true, rich)), "Owned")
			Equal(select(2, R.CheckBuy(0, LAKE, 1, true, rich)), "Locked", "lac avant le refuge complet")
			Equal(select(2, R.CheckBuy(0, REFUGE, 1, true, R.Price(REFUGE, 1) - 1)), "Funds")
			local okBuy, none, cost = R.CheckBuy(0, REFUGE, 1, true, R.Price(REFUGE, 1))
			True(okBuy)
			Nil(none)
			Equal(cost, R.Price(REFUGE, 1))
			True((R.CheckBuy(refugeDone(), LAKE, 1, false, rich)), "le lac ne dépend que du refuge")
		end)
	end)

	-- ===== Styles =====

	test("CheckStyle : verrou avant le morceau du style, style choisi « Owned », achat puis choix gratuit", function()
		local rich = 10 ^ 12
		local site = AfterChalet.Sites.Refuge
		local before = R.WithPieces(0, REFUGE, site.exteriorPiece - 1)
		Equal(select(2, R.CheckStyle(before, REFUGE, "Ext", 2, rich)), "Locked")
		local built = R.WithPieces(0, REFUGE, 7)
		Equal(R.Selected(built, REFUGE, EXT), 1, "style 1 choisi par défaut")
		local ok, refusal, action, price = R.CheckStyle(built, REFUGE, "Ext", 1, rich)
		Equal(ok, false)
		Equal(refusal, "Owned", "déjà choisi")
		ok, refusal, action, price = R.CheckStyle(built, REFUGE, "Ext", 2, rich)
		True(ok)
		Nil(refusal)
		Equal(action, "Buy")
		Equal(price, EconomyAfterChalet.Chalets.Refuge.exterior[2])
		Equal(select(2, R.CheckStyle(built, REFUGE, "Ext", 2, (price :: number) - 1)), "Funds")
		local owned = R.WithSelected(R.WithStyleOwned(built, REFUGE, EXT, 2), REFUGE, EXT, 2)
		Equal(R.Selected(owned, REFUGE, EXT), 2)
		Equal(R.Selected(owned, REFUGE, INT), 1, "intérieur intact")
		Equal(R.Selected(owned, LAKE, EXT), 1, "autre chalet intact")
		ok, refusal, action, price = R.CheckStyle(owned, REFUGE, "Ext", 1, 0)
		True(ok, "retour au style gratuit sans argent")
		Equal(action, "Select")
		Equal(price, 0)
		local back = R.WithSelected(owned, REFUGE, EXT, 1)
		ok, _, action, price = R.CheckStyle(back, REFUGE, "Ext", 2, 0)
		True(ok, "style déjà payé : choix gratuit")
		Equal(action, "Select")
		Equal(price, 0)
		for _, bad in
			{ { 0, "Ext", 1 }, { 3, "Ext", 1 }, { REFUGE, "Top", 1 }, { REFUGE, "Ext", 4 }, { REFUGE, "Ext", 0 } }
		do
			Equal(select(2, R.CheckStyle(built, bad[1], bad[2], bad[3], rich)), "Invalid")
		end
		Equal(R.StylePiece(REFUGE, EXT), site.exteriorPiece)
		Equal(R.StylePiece(LAKE, INT), AfterChalet.Sites.Lake.interiorPiece)
	end)

	test("rendu : Grand lodge soulève le toit du refuge, Maison de verre cache le toit du lac", function()
		local refuge = R.WithPieces(0, REFUGE, 7)
		Equal(R.LiftOf(refuge, REFUGE, 3), 0)
		local lodge = R.WithSelected(R.WithStyleOwned(refuge, REFUGE, EXT, 3), REFUGE, EXT, 3)
		Equal(R.ExteriorOf(lodge, REFUGE).id, "GrandLodge")
		Near(R.LiftOf(lodge, REFUGE, 3), 9.6, 1e-9)
		Equal(R.LiftOf(lodge, REFUGE, 2), 0, "seul le toit monte")
		local lake = R.WithPieces(refugeDone(), LAKE, 6)
		True(R.PieceShown(lake, LAKE, 3))
		local glass = R.WithSelected(R.WithStyleOwned(lake, LAKE, EXT, 2), LAKE, EXT, 2)
		Equal(R.ExteriorOf(glass, LAKE).id, "GlassHouse")
		Equal(R.PieceShown(glass, LAKE, 3), false, "toit caché")
		True(R.PieceShown(glass, LAKE, 2), "murs gardés")
		Equal(R.PieceShown(refuge, REFUGE, 7), false, "poteau : posé à son repère, pas au pivot du chalet")
		Equal(R.PieceShown(R.WithPieces(0, REFUGE, 2), REFUGE, 3), false, "morceau non acheté")
		Equal(R.InteriorOf(lake, LAKE).id, AfterChaletModels.Lake.interior[1].id)
	end)

	test("chantier : visible du morceau 1 jusqu'à l'achat du morceau 3 ; intérieur dès son morceau", function()
		Equal(R.SiteVisible(0, REFUGE), false)
		True(R.SiteVisible(R.WithPieces(0, REFUGE, 1), REFUGE))
		True(R.SiteVisible(R.WithPieces(0, REFUGE, 2), REFUGE))
		Equal(R.SiteVisible(R.WithPieces(0, REFUGE, 3), REFUGE), false, "retiré à l'achat du morceau 3")
		Equal(R.SiteVisible(R.WithPieces(0, LAKE, 3), LAKE), false)
		local piece = AfterChalet.Sites.Refuge.interiorPiece
		Equal(R.InteriorVisible(R.WithPieces(0, REFUGE, piece - 1), REFUGE), false)
		True(R.InteriorVisible(R.WithPieces(0, REFUGE, piece), REFUGE))
	end)

	test("palette : la 1re règle qui correspond gagne ; clé = dernier segment du nom", function()
		local rules = {
			{ match = "_Floor_WoodDark", tint = Color3.new(1, 0, 0) },
			{ match = "_WoodDark_", tint = Color3.new(0, 1, 0) },
		}
		local first = R.PaletteRule("MET_Refuge_01_Foundation_Floor_WoodDark", rules :: any)
		assert(first, "règle attendue")
		Equal(first.tint, Color3.new(1, 0, 0), "plancher : 1re règle")
		local second = R.PaletteRule("MET_Refuge_02_LogWalls_Beam_WoodDark", rules :: any)
		assert(second, "règle attendue")
		Equal(second.tint, Color3.new(0, 1, 0), "match testé sur nom .. « _ »")
		Nil(R.PaletteRule("MET_Refuge_02_LogWalls_Stone", rules :: any))
		Equal(R.KeyOf("MET_KitIn_Sofa_Plaid_LeatherTan"), "LeatherTan")
		Equal(R.KeyOf("Plaid"), "Plaid")
	end)

	-- ===== Sentier rapide, hors ligne =====

	test("sentier rapide : poteaux avec le morceau 7 du refuge (+ sommet), le lac au morceau 6 ; cycle", function()
		Equal(#R.Posts(R.WithPieces(0, REFUGE, 6)), 0)
		local two = R.Posts(refugeDone())
		Equal(table.concat(two, ","), "Summit,Refuge")
		Equal(R.Destination("Summit", two), "Refuge")
		Equal(R.Destination("Refuge", two), "Summit")
		Nil(R.Destination("Lake", two), "poteau absent")
		local three = R.Posts(R.WithPieces(refugeDone(), LAKE, 6))
		Equal(table.concat(three, ","), "Summit,Refuge,Lake")
		Equal(R.Destination("Summit", three), "Refuge")
		Equal(R.Destination("Refuge", three), "Lake")
		Equal(R.Destination("Lake", three), "Summit")
		Equal(#R.Posts(R.WithPieces(refugeDone(), LAKE, 5)), 2)
		Nil(R.Destination("Summit", { "Summit" }), "seul : aucune destination")
	end)

	test("hors ligne : + 15 min par chalet ouvert (valeur provisoire de la liste v3)", function()
		Equal(R.OfflineExtraSeconds(0), 0)
		local refugePiece = EconomyAfterChalet.Chalets.Refuge.offlineExtraPiece
		local lakePiece = EconomyAfterChalet.Chalets.Lake.offlineExtraPiece
		Equal(R.OfflineExtraSeconds(R.WithPieces(0, REFUGE, refugePiece - 1)), 0)
		Equal(R.OfflineExtraSeconds(R.WithPieces(0, REFUGE, refugePiece)), 900)
		Equal(R.OfflineExtraSeconds(R.WithPieces(refugeDone(), LAKE, lakePiece)), 1_800)
	end)

	-- ===== Assainissement =====

	test(
		"Sanitize : absent, type, bits en trop, orphelin GARDÉ, style choisi non possédé remis au gratuit",
		function()
			local value, issues = R.Sanitize(nil)
			Equal(value, 0)
			Equal(#issues, 0, "champ absent : pas une correction")
			for _, bad in { "x", -1, 1.5, 0 / 0, math.huge, {} } do
				local v, list = R.Sanitize(bad)
				Equal(v, 0)
				Equal(list[1], "type", tostring(bad))
			end
			local high, highIssues = R.Sanitize(2 ^ 29 + 1)
			Equal(high, 1)
			Equal(highIssues[1], "bits")
			local orphanValue = R.WithPiece(0, REFUGE, 2)
			local kept, orphanIssues = R.Sanitize(orphanValue)
			Equal(kept, orphanValue, "jamais de remboursement : morceau gardé")
			Equal(orphanIssues[1], "orphan")
			local built = R.WithPieces(0, REFUGE, 7)
			local stolen = R.WithSelected(built, REFUGE, EXT, 3) -- choisi sans l'avoir payé
			local fixed, styleIssues = R.Sanitize(stolen)
			Equal(fixed, built)
			Equal(styleIssues[1], "style")
			local forbidden = built + 3 * 2 ^ 21 -- champ codé 3
			local fixed3 = R.Sanitize(forbidden)
			Equal(fixed3, built)
			local good = R.WithSelected(R.WithStyleOwned(built, REFUGE, INT, 2), REFUGE, INT, 2)
			local same, none = R.Sanitize(good)
			Equal(same, good)
			Equal(#none, 0, "profil sain : aucune correction")
		end
	)

	-- ===== Remote, contrats =====

	test("Remote ChaletStyle : schéma exact (3 arguments, chalet, côté, style entier 1..3)", function()
		True(call("Refuge", "Ext", 1))
		True(call("Lake", "Int", 3))
		Equal(call("Refuge", "Ext"), false, "2 arguments")
		Equal(call("Refuge", "Ext", 2, 1), false, "4 arguments")
		Equal(call("Refuge", "Ext", nil), false, "nil explicite compté")
		Equal(call("Summit", "Ext", 1), false)
		Equal(call("Refuge", "Roof", 1), false)
		Equal(call("Refuge", "Ext", 0), false)
		Equal(call("Refuge", "Ext", 4), false)
		Equal(call("Refuge", "Ext", 1.5), false)
		Equal(call("Refuge", "Ext", 0 / 0), false)
		Equal(call(1, "Ext", 1), false)
		local spec = Network.Remotes.ChaletStyle
		Equal(spec.kind, "RemoteEvent")
		Equal(spec.direction, "ToServer")
		True(spec.rateLimit ~= nil, "débit limité")
		Equal(Network.Names.ChaletStyle, "ChaletStyle")
		True(EconomyTypes.DebitReasons.AfterChalet == true, "raison de débit AfterChalet")
		Equal(ClientContract.PlayerAttributes.AfterChaletState, "AfterChaletState")
	end)

	test(
		"schéma v17 : champ ac (défaut 0, aller-retour, migration v16 -> v17, garde contre la re-migration)",
		function()
			Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
			local original = PlayerData.Default(NOW - 100)
			Equal(original.ac, 0)
			original.startingBalanceGranted = true
			original.ac = R.WithSelected(R.WithStyleOwned(refugeDone(), REFUGE, EXT, 2), REFUGE, EXT, 2)
			local record = HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(original))) :: any
			Equal(record.ac, original.ac, "champ ac écrit")
			local reread, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
			Nil(err)
			assert(reread, "profil attendu")
			Equal(reread.ac, original.ac, "relu à l'identique")
			Nil(fieldsOf(corrections).ac, "aucune correction")
			-- Vrai profil v16 (sans `ac`) : ac = 0, aucune correction.
			local v16 = PlayerData.DeepCopy(record)
			v16.schemaVersion = 16
			v16.ac = nil
			local migrated, migErr, _, migCorrections, from = PlayerData.Migrate(v16, NOW)
			Nil(migErr)
			assert(migrated, "profil attendu")
			Equal(from, 16)
			Equal(migrated.schemaVersion, 23)
			Equal(migrated.ac, 0, "aucun gain rétroactif")
			Nil(fieldsOf(migCorrections).ac, "champ ajouté : pas une correction")
			-- v17 réétiqueté v16 (porte déjà `ac`) : REFUSÉ (achats payés protégés).
			local relabeled = PlayerData.DeepCopy(record)
			relabeled.schemaVersion = 16
			local refused, refusedErr = PlayerData.Migrate(relabeled, NOW)
			Nil(refused, "aucun profil : aucune écriture, Kick")
			Equal(refusedErr, "MigrationFailed")
			-- Valeur corrompue : corrigée et signalée.
			local corrupt = PlayerData.DeepCopy(record)
			corrupt.ac = "x"
			local fixedData, _, _, fixedCorrections = PlayerData.Migrate(corrupt, NOW)
			assert(fixedData, "profil attendu")
			Equal(fixedData.ac, 0)
			Equal(fieldsOf(fixedCorrections).ac, 1)
		end
	)

	-- ===== Revue QA du 2026-12-09 (2e relecture : argent, sauvegarde, Remote) =====

	test("QA : Sanitize idempotent et borné (balayage déterministe), seul « orphan » peut revenir", function()
		local rng = Random.new(20261209)
		local values: { number } = { 0, R.AcMax, R.AcMax + 1, 2 ^ 53 - 1, 2 ^ 29, 3 * 2 ^ 21, 2 ^ 28 + 2 ^ 13 }
		for _ = 1, 400 do
			table.insert(values, rng:NextInteger(0, 2 ^ 30))
		end
		for _, raw in values do
			local once = R.Sanitize(raw)
			True(once >= 0 and once <= R.AcMax and once % 1 == 0, `{raw} : entier 0..AcMax`)
			local twice, issues = R.Sanitize(once)
			Equal(twice, once, `{raw} : 2e passage identique`)
			for _, issue in issues do
				Equal(issue, "orphan", `{raw} : seul l'orphelin (gardé) est re-signalé`)
			end
			for chalet = 1, R.ChaletCount do
				for side = 1, 2 do
					True(
						R.OwnsStyle(once, chalet, side, R.Selected(once, chalet, side)),
						`{raw} : style choisi possédé`
					)
				end
			end
		end
	end)

	test("QA : un profil v17 relu deux fois n'est ni re-migré ni corrigé (aller-retour stable)", function()
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		local ac = R.WithPieces(refugeDone(), LAKE, 4)
		ac = R.WithSelected(R.WithStyleOwned(ac, LAKE, EXT, 3), LAKE, EXT, 3)
		ac = R.WithSelected(R.WithStyleOwned(ac, REFUGE, INT, 2), REFUGE, INT, 2)
		original.ac = ac
		local record = HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(original))) :: any
		local first, err1, _, corrections1, from1 = PlayerData.Migrate(PlayerData.DeepCopy(record), NOW)
		Nil(err1)
		assert(first, "profil attendu")
		local again = HttpService:JSONDecode(HttpService:JSONEncode(PlayerData.Encode(first))) :: any
		local second, err2, _, corrections2, from2 = PlayerData.Migrate(again, NOW)
		Nil(err2)
		assert(second, "profil attendu")
		Nil(from1, "déjà v17 : aucune migration")
		Nil(from2, "aucune migration au 2e chargement")
		Equal(second.schemaVersion, 23)
		Equal(second.ac, ac)
		Nil(fieldsOf(corrections1).ac)
		Nil(fieldsOf(corrections2).ac)
	end)

	test(
		"QA : styles du lac (verrou au morceau du style, achat, Maison de verre), côté intérieur séparé",
		function()
			local rich = 10 ^ 12
			local lakeSite = AfterChalet.Sites.Lake
			local base = refugeDone()
			Equal(
				select(2, R.CheckStyle(R.WithPieces(base, LAKE, lakeSite.exteriorPiece - 1), LAKE, "Ext", 2, rich)),
				"Locked"
			)
			Equal(
				select(2, R.CheckStyle(R.WithPieces(base, LAKE, lakeSite.interiorPiece - 1), LAKE, "Int", 2, rich)),
				"Locked"
			)
			local open = R.WithPieces(base, LAKE, math.max(lakeSite.exteriorPiece, lakeSite.interiorPiece))
			local ok, _, action, price = R.CheckStyle(open, LAKE, "Ext", 2, rich)
			True(ok)
			Equal(action, "Buy")
			Equal(price, EconomyAfterChalet.Chalets.Lake.exterior[2])
			local _, _, intAction, intPrice = R.CheckStyle(open, LAKE, "Int", 3, rich)
			Equal(intAction, "Buy")
			Equal(intPrice, EconomyAfterChalet.Chalets.Lake.interior[3])
			-- Un style du refuge payé ne donne rien au lac (bits par chalet et par côté).
			local refugePaid = R.WithStyleOwned(open, REFUGE, EXT, 2)
			Equal(select(3, R.CheckStyle(refugePaid, LAKE, "Ext", 2, rich)), "Buy", "style du lac toujours à payer")
			Equal(select(3, R.CheckStyle(refugePaid, REFUGE, "Ext", 2, 0)), "Select", "style du refuge déjà payé")
		end
	)

	test("QA : plafond d'absence au plus 3 h (base + grand chalet + 2 x 15 min), hypothèse de la courbe B", function()
		local everything = R.WithPieces(refugeDone(), LAKE, R.PieceCount(LAKE))
		local total = EconomyAlpha.Offline.MaxSeconds
			+ EconomySummit.OfflineExtraSeconds
			+ R.OfflineExtraSeconds(everything)
		Equal(total, 3 * 3600, "Limits.SchemaMaxQuestCount et economy_curve_b_sim.py supposent 180 min au plus")
		Equal(R.OfflineExtraSeconds(R.WithPieces(0, REFUGE, R.PieceCount(REFUGE))), 900, "refuge seul : 15 min")
	end)
end
