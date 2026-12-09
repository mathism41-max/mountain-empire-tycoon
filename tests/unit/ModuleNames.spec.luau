--!strict
-- ModuleNames.spec : chaque module et dossier partagé est joignable par son nom (`parent.Nom`). Un nom égal à une propriété, un événement ou une méthode d'Instance (Name, Parent, Capabilities, Sandboxed, Clone…) renvoie ce membre au lieu de l'enfant : `require` échoue et les services qui en dépendent ne démarrent pas (constaté le 2026-12-09 avec Config/Capabilities, renommé ItemCapabilities). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TestKit = require(script.Parent.TestKit)

local True = TestKit.True

local function reachable(child: Instance): boolean
	local parent = child.Parent
	if parent == nil then
		return false
	end
	local ok, value = pcall(function(): any
		return (parent :: any)[child.Name]
	end)
	return ok and value == child
end

return function(test: TestKit.TestFn)
	test("modules et dossiers de Shared et des tests : aucun nom de membre d'Instance", function()
		local checked = 0
		for _, root in { ReplicatedStorage:FindFirstChild("Shared"), script.Parent } do
			if root then
				for _, child in root:GetDescendants() do
					if child:IsA("ModuleScript") or child:IsA("Folder") then
						checked += 1
						True(reachable(child), `{child:GetFullName()} : nom pris par un membre d'Instance`)
					end
				end
			end
		end
		True(checked > 100, `{checked} modules et dossiers contrôlés`)
	end)
end
