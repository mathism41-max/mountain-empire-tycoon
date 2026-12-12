--!strict
-- GainFx.spec : règle n° 9 de l'audit des débuts de 20 jeux (décision du créateur, 2026-12-12 ; docs/ui/HUD.md §15) : règles PURES des pièces qui volent vers l'argent (UI/GainFxRules) : genre d'un gain sans source (filet de sécurité), nombre de pièces d'une volée, plafond de 12 pièces, regroupement des petits gains automatiques (une petite pièce toutes les 1,75 s au plus), mode calme et HUD caché, plan de la volée. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Module client cherché dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function rulesModule(): any
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild("GainFxRules") else nil
	if found == nil or not found:IsA("ModuleScript") then
		error("UI/GainFxRules introuvable (src/client/UI doit être mappé dans test.project.json)")
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = rulesModule()

	test(
		"valeurs du créateur : 12 pièces au plus, volée de 3 à 6, une petite pièce toutes les 1,5 à 2 s",
		function()
			Equal(R.MaxCoins, 12)
			Equal(R.MinBurst, 3)
			Equal(R.MaxBurst, 6)
			True(R.TrickleSeconds >= 1.5 and R.TrickleSeconds <= 2, "regroupement entre 1,5 et 2 s")
			True(R.StaggerSeconds * (R.MaxBurst - 1) < 0.5, "cascade d'une volée < 0,5 s (skill motion-design)")
		end
	)

	test("gain sans source : rien, petit (regroupé) ou gros (volée) selon le revenu", function()
		Equal(R.Classify(0, 0), "None")
		Equal(R.Classify(0.5, 0), "None", "moins d'une unité : rien")
		Equal(R.Classify(-40, 10), "None", "baisse : rien")
		Equal(R.Classify(0 / 0, 10), "None", "NaN : rien")
		Equal(R.Classify(math.huge, 10), "None", "infini : rien")
		Equal(R.Classify(30, 0), "Small", "1er client sans revenu connu : petite pièce")
		Equal(R.Classify(99, 0), "Small")
		Equal(R.Classify(100, 0), "Big", "100 € au moins sans revenu : volée")
		-- 18 €/s (navette lancée) : seuil = 20 s de revenu = 360 €.
		Equal(R.Classify(300, 18), "Small", "part automatique de plusieurs secondes : regroupée")
		Equal(R.Classify(360, 18), "Big")
		Equal(R.Classify(1500, 18), "Big", "prime du café")
		Equal(R.Classify(2500, 0 / 0), "Big", "revenu illisible : seuil minimal seulement")
		-- Retour en centimes (MoneyDisplay.UnitsPerEuro = 100) : le seuil minimal suit l'unité.
		Equal(R.Classify(9_999, 0, 100), "Small")
		Equal(R.Classify(10_000, 0, 100), "Big")
	end)

	test("volée : 3 pièces sous 1 000 €, puis une de plus par facteur 10, jamais plus de 6", function()
		Equal(R.BurstCount(5), 3, "encaisser 5 €")
		Equal(R.BurstCount(999), 3)
		Equal(R.BurstCount(1000), 4)
		Equal(R.BurstCount(9_999), 4)
		Equal(R.BurstCount(10_000), 5)
		Equal(R.BurstCount(100_000), 6)
		Equal(R.BurstCount(1e12), 6, "jamais plus de 6")
		Equal(R.BurstCount(0), 3)
		Equal(R.BurstCount(0 / 0), 3)
		Equal(R.BurstCount(100_000, 100), 4, "1 000 € en centimes")
	end)

	test("plafond : jamais plus de 12 pièces à l'écran, la petite pièce laisse la place d'une volée", function()
		Equal(R.Take(6, 0), 6)
		Equal(R.Take(6, 8), 4, "8 en vol : 4 de plus")
		Equal(R.Take(6, 12), 0)
		Equal(R.Take(6, 40), 0)
		Equal(R.Take(-2, 0), 0)
		Equal(R.Take(6, 0 / 0), 0, "nombre en vol illisible : prudence")
		Equal(R.Take(6, 2, 5), 3, "plafond donné")
		True(R.TrickleAllowed(0))
		True(R.TrickleAllowed(8))
		Equal(R.TrickleAllowed(9), false, "9 en vol : la place d'une volée minimale (3) reste libre")
		Equal(R.TrickleAllowed(12), false)
		-- Pire cas : volées enchaînées + petites pièces : la somme reste sous le plafond.
		local active = 0
		for _ = 1, 10 do
			if R.TrickleAllowed(active) then
				active += 1
			end
			active += R.Take(R.MaxBurst, active)
			True(active <= R.MaxCoins, `jamais plus de {R.MaxCoins} pièces (vu {active})`)
		end
	end)

	test("regroupement : gains chaque seconde pendant 20 s -> au plus une petite pièce toutes les 1,75 s", function()
		Equal(R.TrickleWait(10, nil), 0, "1re petite pièce : tout de suite")
		Near(R.TrickleWait(10, 9), 0.75, 1e-9)
		Equal(R.TrickleWait(11, 9), 0)
		Near(R.TrickleWait(10, 9, 2), 1, 1e-9, "intervalle donné")
		Equal(R.TrickleWait(0 / 0, 9), 0)
		-- Simulation : part automatique + Léa à chaque seconde (t = 0..19), pièce dès que l'attente est nulle, sinon
		-- une seule pièce reportée (UI/GainFx : une seule attente programmée à la fois).
		local coins: { number } = {}
		local last: number? = nil
		local planned: number? = nil
		for t = 0, 19 do
			if planned and planned <= t then
				table.insert(coins, planned)
				last = planned
				planned = nil
			end
			local wait = R.TrickleWait(t, last)
			if wait == 0 then
				table.insert(coins, t)
				last = t
			elseif planned == nil then
				planned = t + wait
			end
		end
		True(#coins <= math.ceil(20 / R.TrickleSeconds) + 1, `trop de pièces : {#coins}`)
		True(#coins >= 8, `assez de pièces pour voir l'argent rentrer : {#coins}`)
		for i = 2, #coins do
			True(coins[i] - coins[i - 1] >= R.TrickleSeconds - 1e-9, `écart {coins[i] - coins[i - 1]} s`)
		end
	end)

	test("modes : HUD caché = rien (cinématique), mouvements réduits = teinte et chiffre seulement", function()
		Equal(R.Mode(false, false), "Off")
		Equal(R.Mode(false, true), "Off")
		Equal(R.Mode(true, true), "Calm")
		Equal(R.Mode(true, false), "Full")
	end)

	test(
		"plan de la volée : départs décalés < 0,35 s, 1re pièce au point de départ et plus grosse, déterministe",
		function()
			local plan = R.BurstPlan(6, 1.2)
			Equal(#plan, 6)
			Equal(plan[1].delay, 0)
			Equal(plan[1].offset, Vector2.zero, "1re pièce : du point de départ exact")
			Equal(plan[1].size, 40)
			for i = 2, #plan do
				True(plan[i].delay > plan[i - 1].delay, "départs dans l'ordre")
				True(plan[i].offset.Magnitude >= 18 and plan[i].offset.Magnitude <= 26.001, "couronne de 18 à 26 px")
				True(plan[i].size < plan[1].size)
			end
			True(plan[#plan].delay < 0.35, "cascade courte")
			for _, coin in plan do
				True(coin.duration >= 0.4 and coin.duration <= 0.6, "vol de 0,4 à 0,6 s")
				True(coin.arc >= 100 and coin.arc <= 200, "arc lisible")
			end
			local again = R.BurstPlan(6, 1.2)
			for i = 1, 6 do
				Equal(again[i].offset, plan[i].offset, "même graine, même plan")
			end
			Equal(#R.BurstPlan(9, 0), 6, "jamais plus de 6")
			Equal(#R.BurstPlan(0, 0), 0)
			Equal(#R.BurstPlan(0 / 0, 0), 0)
		end
	)
end
