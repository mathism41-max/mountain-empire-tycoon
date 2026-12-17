--!strict
-- Audit1712.spec : correctifs de l'audit de sécurité du 2026-12-17 (Fable, accord du créateur le 17/12).
--   Point A : un coffre ne retombe plus au prix minimum quand la recette en direct n'est pas encore publiée (retour
--             d'un joueur, station à l'arrêt) : le prix suit aussi la référence sauvegardée (away.refCents).
--   Point B : la référence hors ligne est relue intacte (même plafond à la relecture qu'au calcul) : plus de gains
--             hors ligne rabotés à 15 000 €/min après un rechargement.
-- Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlphaSave = require(ReplicatedStorage.Shared.Utilities.AlphaSave)
local ChestRules = require(ReplicatedStorage.Shared.Utilities.ChestRules)
local EconomyShop = require(ReplicatedStorage.Shared.Config.EconomyShop)
local Limits = require(ReplicatedStorage.Shared.Config.Limits)
local MultPrices = require(ReplicatedStorage.Shared.Utilities.MultPrices)
local OfflineRules = require(ReplicatedStorage.Shared.Utilities.OfflineRules)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

-- 14 600 €/s (repère de l'économie à 17 min) en centimes par minute.
local REF_17_MIN = 14_600 * 100 * 60

-- Relit des champs v8 dont seule l'absence est renseignée. Renvoie la référence relue et le nombre de corrections.
local function reread(refCents: number): (number, number)
	local fields = AlphaSave.Defaults()
	fields.away = { departedAt = 1_000, refCents = refCents, roles = 3, wasOpen = true, teleport = false }
	local decoded, fixes = AlphaSave.Decode(AlphaSave.Encode(fields) :: any)
	local awayFixes = 0
	for _, fix in fixes do
		if fix.field == "away" then
			awayFixes += fix.fixed
		end
	end
	return decoded.away.refCents, awayFixes
end

return function(test: TestKit.TestFn)
	-- ===== Point B =====

	test("B : un seul plafond de référence hors ligne, 8 h d'absence sous Limits.MaxCents", function()
		local cap = MultPrices.OfflineRefCap()
		Equal(cap, math.floor(Limits.MaxCents / (8 * 60)))
		True(cap > Limits.MaxOfflineRefCents, "au-dessus de l'ancien garde-fou (15 000 €/min)")
		True(cap * 8 * 60 <= Limits.MaxCents, "8 h au taux de 100 % ne dépassent pas le plafond d'argent")
	end)

	test("B : économie multiplicative : la référence sauvegardée est relue intacte, 0 correction", function()
		MultPrices.WithEnabled(true, function()
			for _, ref in { 1, Limits.MaxOfflineRefCents, REF_17_MIN, 1_000_000_000, MultPrices.OfflineRefCap() } do
				local back, fixes = reread(ref)
				Equal(back, ref, `référence {ref} relue`)
				Equal(fixes, 0, `aucune correction pour {ref}`)
			end
		end)
	end)

	test("B : économie multiplicative : au-delà du plafond, bornée au plafond du calcul", function()
		MultPrices.WithEnabled(true, function()
			local back, fixes = reread(MultPrices.OfflineRefCap() * 10)
			Equal(back, MultPrices.OfflineRefCap())
			True(fixes > 0, "la correction est comptée")
		end)
	end)

	test("B : drapeau éteint : relecture inchangée (ancien plafond)", function()
		MultPrices.WithEnabled(false, function()
			local back = reread(REF_17_MIN)
			Equal(back, math.min(REF_17_MIN, RenownRules.OfflineRefDecodeCap()))
		end)
	end)

	test("B : après un rechargement, 2 h d'absence paient sur la vraie référence", function()
		MultPrices.WithEnabled(true, function()
			local back = reread(REF_17_MIN)
			local away = { departedAt = 1_000, teleport = false, wasOpen = true, roles = 3, refCents = back }
			local result = OfflineRules.Settle(
				away :: any,
				1_000 + 2 * 3600,
				7200,
				OfflineRules.MultConfig(),
				MultPrices.OfflineRefCap(),
				nil,
				true
			)
			-- 10 % x 120 min x référence (DEC-185).
			Equal(result.cents, REF_17_MIN * 12, "gain hors ligne calculé sur 14 600 €/s, pas sur 250 €/s")
		end)
	end)

	-- ===== Point A =====

	test("A : recette du prix = la plus grande de la recette en direct et de la référence sauvegardée", function()
		Nil(ChestRules.PriceIncome(nil, nil), "joueur neuf : rien de lisible")
		Nil(ChestRules.PriceIncome(0, 0))
		Nil(ChestRules.PriceIncome(-5, 0 / 0))
		Nil(ChestRules.PriceIncome("abc", {}))
		Equal(ChestRules.PriceIncome(nil, 900), 900, "retour d'un joueur : référence sauvegardée")
		Equal(ChestRules.PriceIncome(1_200, nil), 1_200)
		Equal(ChestRules.PriceIncome(1_200, 900), 1_200)
		Equal(ChestRules.PriceIncome(300, 900), 900, "station à l'arrêt : la référence tient le prix")
		Equal(ChestRules.PriceIncome(math.huge, 900), 900, "infini ignoré")
		Equal(ChestRules.PriceIncome(2 ^ 60, nil), 2 ^ 53 - 1, "borné aux entiers exacts")
	end)

	test("A : joueur riche qui revient : le coffre n'est plus au prix minimum", function()
		local kind = EconomyShop.SingleChest.Kind
		local floor = ChestRules.PriceCents(kind, 0, nil)
		assert(floor, "prix de base attendu")
		-- Avant le correctif : recette en direct absente -> prix de base.
		local returning = ChestRules.PriceCents(kind, 0, ChestRules.PriceIncome(nil, REF_17_MIN))
		local playing = ChestRules.PriceCents(kind, 0, REF_17_MIN)
		assert(returning and playing, "prix attendus")
		Equal(returning, playing, "même prix au retour qu'en jeu")
		True(returning > floor * 100, "très au-dessus du prix minimum")
		-- Joueur neuf (aucune recette, aucune référence) : prix de base, inchangé.
		Equal(ChestRules.PriceCents(kind, 0, ChestRules.PriceIncome(nil, 0)), floor)
	end)
end
