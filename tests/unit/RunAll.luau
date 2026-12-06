--!strict
-- RunAll : exécute toutes les specs "<Nom>.spec" de ce dossier et affiche le bilan dans la sortie Studio. Propriétaire : lead-luau-developer.
-- Usage (barre de commande Studio, place construite depuis test.project.json) :
--   require(game.ServerStorage.UnitTests.RunAll)()
-- Renvoie true si tous les tests passent.

local TestKit = require(script.Parent.TestKit)

return function(): boolean
	local specs: { { name: string, spec: TestKit.Spec } } = {}
	local children = script.Parent:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)
	for _, child in children do
		if child:IsA("ModuleScript") and child.Name:sub(-5) == ".spec" then
			local ok, spec = pcall(require, child)
			if ok and typeof(spec) == "function" then
				table.insert(specs, { name = child.Name, spec = spec :: TestKit.Spec })
			else
				warn(`[UnitTests] Spec illisible {child.Name} : {spec}`)
				table.insert(specs, {
					name = child.Name,
					spec = function(test: TestKit.TestFn)
						test("chargement", function()
							error(tostring(spec))
						end)
					end,
				})
			end
		end
	end

	local result = TestKit.Run(specs)
	for _, failure in result.failures do
		warn(`[UnitTests] ÉCHEC {failure}`)
	end
	print(`[UnitTests] {#specs} spec(s) : {result.passed} réussi(s), {result.failed} échoué(s)`)
	return result.failed == 0
end
