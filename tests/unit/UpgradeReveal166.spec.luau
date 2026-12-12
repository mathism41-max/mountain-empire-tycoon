--!strict
-- UpgradeReveal166.spec : DEC-166 (créateur, 2026-12-12) : améliorations dévoilées du menu Améliorer (UI/UpgradeRevealRules) : 3 pastilles visibles, une carte « ? », le reste caché ; chaque achat dévoile la suivante ; ligne conseillée toujours visible ; aucune fiche réelle ne déborde des 5 places. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local EconomyProgression = require(ReplicatedStorage:WaitForChild("Shared").Config.EconomyProgression)

local TestKit = require(script.Parent.TestKit)

local Equal, Nil, True = TestKit.Equal, TestKit.Nil, TestKit.True

local MAX_LINES = 5 -- places de la fiche (UI/UpgradePanel)

local function clientModule(name: string): any
	-- ServerStorage.ClientUI (test.project.json), sinon StarterPlayerScripts.Client.UI (place servi par default.project.json).
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(
			`[UpgradeReveal166.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

-- Fiche d'essai (prix inventés pour le test, pas ceux de la Config).
local LINES = {
	{ id = "Poles", steps = { 500, 1520, 3500 } },
	{ id = "Motor", steps = { 700, 2210 } },
	{ id = "Cable", steps = { 1000, 5000 } },
	{ id = "Heated", steps = { 4000 } },
}

local function keys(R: any, slots: { any }): string
	local list = {}
	for _, slot in slots do
		table.insert(list, R.SlotKey(slot))
	end
	return table.concat(list, ",")
end

local function stateOf(plan: any, id: string): string?
	for _, line in plan.lines do
		if line.id == id then
			return line.state
		end
	end
	return nil
end

return function(test: TestKit.TestFn)
	local R = clientModule("UpgradeRevealRules")
	if R == nil then
		return
	end

	test("départ : les 3 moins chères visibles, la 4e en « ? », le reste caché", function()
		local plan = R.Plan(LINES, {})
		Equal(R.VisibleCount, 3, "3 visibles")
		Equal(keys(R, plan.visible), "Poles#1,Motor#1,Cable#1", "visibles")
		Equal(R.SlotKey(plan.mystery), "Poles#2", "carte « ? »")
		Equal(plan.hidden, 8 - 3 - 1, "cachées")
		Equal(stateOf(plan, "Poles"), "Open", "Poles ouverte")
		Equal(stateOf(plan, "Heated"), "Hidden", "ligne jamais commencée sans rien de visible : absente")
		Equal(plan.lines[1].total, 1, "Poles : 1 pastille dessinée (aucune achetée, 1 visible)")
	end)

	test("chaque achat dévoile la suivante", function()
		local before = R.Plan(LINES, {})
		local after = R.Plan(LINES, { Poles = 1 })
		Equal(keys(R, after.visible), "Motor#1,Cable#1,Poles#2", "l'ex-carte « ? » est visible")
		Equal(R.SlotKey(after.mystery), "Motor#2", "nouvelle carte « ? »")
		local revealed = R.Revealed(before, after)
		Equal(#revealed, 1, "une seule ligne se retourne")
		Equal(revealed[1], "Poles", "celle de la pastille dévoilée")
		Equal(#R.Revealed(nil, after), 0, "ouverture de la fiche : pas d'animation")
		Equal(#R.Revealed(after, after), 0, "rien acheté : rien ne bouge")
	end)

	test("ligne commencée dont la suite n'est pas visible : « ? », pastilles gardées", function()
		local plan = R.Plan(LINES, { Poles = 2 })
		Equal(keys(R, plan.visible), "Motor#1,Cable#1,Motor#2", "les moins chères d'abord")
		Equal(stateOf(plan, "Poles"), "Waiting", "Poles en attente")
		Equal(plan.lines[1].total, 2, "ses 2 pastilles achetées restent dessinées")
		True(not R.Buyable("Waiting"), "pas de bouton d'achat, pas de focus")
		True(R.Listed("Waiting"), "mais la ligne reste dans la fiche")
	end)

	test("ligne complète, fin de la fiche", function()
		local plan = R.Plan(LINES, { Heated = 1 })
		Equal(stateOf(plan, "Heated"), "Done", "complète")
		Equal(plan.lines[4].total, 1, "toutes ses pastilles dessinées")
		local all = R.Plan(LINES, { Poles = 3, Motor = 2, Cable = 2, Heated = 1 })
		Equal(#all.visible, 0, "plus rien à acheter")
		Nil(all.mystery, "plus de carte « ? »")
		Equal(all.hidden, 0, "rien de caché")
		local short = R.Plan({ { id = "A", steps = { 100 } } }, {})
		Equal(#short.visible, 1, "moins de 3 restantes : toutes visibles")
		Nil(short.mystery, "et pas de « ? »")
	end)

	test("ligne conseillée par le serveur toujours visible, en tête", function()
		local plan = R.Plan(LINES, {}, "Heated")
		Equal(keys(R, plan.visible), "Heated#1,Poles#1,Motor#1", "Heated d'abord, puis les moins chères")
		Equal(R.SlotKey(plan.mystery), "Cable#1", "carte « ? »")
		local done = R.Plan(LINES, { Heated = 1 }, "Heated")
		Equal(keys(R, done.visible), "Poles#1,Motor#1,Cable#1", "ligne conseillée complète : règle normale")
	end)

	test("valeurs méfiantes : comptes faux bornés, prix égaux dans l'ordre des lignes", function()
		local plan = R.Plan(LINES, { Poles = 0 / 0, Motor = -4, Cable = 99 } :: any)
		Equal(plan.lines[1].bought, 0, "NaN : 0")
		Equal(plan.lines[2].bought, 0, "négatif : 0")
		Equal(stateOf(plan, "Cable"), "Done", "trop grand : ligne complète")
		local tie = R.Plan({ { id = "B", steps = { 50 } }, { id = "A", steps = { 50 } } }, nil)
		Equal(keys(R, tie.visible), "B#1,A#1", "prix égaux : ordre de la Config")
	end)

	test("fiches réelles : jamais plus de 5 places (lignes listées + carte « ? »)", function()
		for kind, target in (EconomyProgression :: any).Upgrades do
			local inputs = {}
			for _, line in target.lines do
				table.insert(inputs, { id = line.id, steps = line.steps })
			end
			local plan = R.Plan(inputs, {})
			local listed = 0
			for _, line in plan.lines do
				if R.Listed(line.state) then
					listed += 1
				end
			end
			True(listed + (if plan.mystery then 1 else 0) <= MAX_LINES, `{kind} : place dans la fiche`)
			True(#plan.visible <= R.VisibleCount, `{kind} : au plus 3 visibles`)
		end
	end)
end
