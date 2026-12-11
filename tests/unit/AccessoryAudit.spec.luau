--!strict
-- AccessoryAudit.spec : « des écharpes qui volent » pendant « L'héritage » (test PS5 du 2026-12-10, redit le 2026-12-11 : « des PNJ disparaissent, mais pas leurs écharpes ») : Utilities/RigAccessories.SetShown (le détail à distance ne touche jamais LocalTransparencyModifier, propriété des scènes qui cachent un personnage entier) et RigAccessories.Audit (poignées libres, orphelines, figées, visibles sans leur corps ; rien d'orphelin après un Destroy). Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RigAccessories = require(ReplicatedStorage.Shared.Utilities.RigAccessories)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function part(name: string, parent: Instance, cframe: CFrame): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = Vector3.new(1, 1, 1)
	made.CFrame = cframe
	made.Anchored = false
	made.CanCollide = false
	made.Parent = parent
	return made
end

local function attachment(name: string, parent: Instance, cframe: CFrame): Attachment
	local made = Instance.new("Attachment")
	made.Name = name
	made.CFrame = cframe
	made.Parent = parent
	return made
end

-- Personnage réduit : racine invisible, torse, tête, écharpe (accessoire Neck) soudée au torse par Secure.
local function character(parent: Instance): (Model, BasePart, BasePart)
	local model = Instance.new("Model")
	model.Name = "Visitor_R15_1"
	local root = part("HumanoidRootPart", model, CFrame.new(0, 3, 0))
	root.Transparency = 1
	root.Anchored = true
	local torso = part("UpperTorso", model, CFrame.new(0, 4, 0))
	attachment("NeckAttachment", torso, CFrame.new(0, 0.8, 0))
	local joint = Instance.new("Motor6D")
	joint.Name = "Waist"
	joint.Part0 = root
	joint.Part1 = torso
	joint.Parent = torso
	part("Head", model, CFrame.new(0, 5.5, 0))
	local scarf = Instance.new("Accessory")
	scarf.Name = "CrimsonWinterScarf"
	scarf.Parent = model
	local handle = part("Handle", scarf, CFrame.new(30, -10, 4))
	attachment("NeckAttachment", handle, CFrame.new(0, -0.2, 0.1))
	RigAccessories.Secure(model)
	model.Parent = parent
	return model, torso, handle
end

-- Ce que fait « L'héritage » (visitorsGroup) : LocalTransparencyModifier = 1 sur CHAQUE pièce du personnage.
local function hideAll(model: Instance)
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.LocalTransparencyModifier = 1
		end
	end
end

local function count(findings: { RigAccessories.Finding }, kind: RigAccessories.FindingKind): number
	local total = 0
	for _, finding in findings do
		if finding.kind == kind then
			total += 1
		end
	end
	return total
end

return function(test: TestKit.TestFn)
	test("AccessoryAudit : personnage sain, 0 problème", function()
		local folder = Instance.new("Folder")
		character(folder)
		local findings = RigAccessories.Audit(folder)
		Equal(#findings, 0, RigAccessories.Describe(findings))
		Equal(RigAccessories.Describe(findings), "0 problème")
		folder:Destroy()
	end)

	-- Cause principale (2026-12-11) : un figurant caché par la scène qui repasse « près » de la caméra.
	test(
		"AccessoryAudit : détail à distance sans toucher LocalTransparencyModifier (corps caché, écharpe cachée)",
		function()
			local folder = Instance.new("Folder")
			local _, _, handle = character(folder)
			handle.Transparency = 0.25 -- transparence d'origine d'un article, rendue à l'identique
			local base: { [BasePart]: number } = {}
			RigAccessories.SetShown({ handle }, base, false)
			Equal(handle.Transparency, 1, "au loin : caché")
			Equal(handle.LocalTransparencyModifier, 0, "au loin : LocalTransparencyModifier non touché")
			hideAll(folder) -- la cinématique cache tout le personnage
			RigAccessories.SetShown({ handle }, base, true) -- le figurant se rapproche de la caméra de la scène
			Equal(handle.Transparency, 0.25, "transparence d'origine rendue")
			Equal(handle.LocalTransparencyModifier, 1, "toujours caché par la scène")
			Equal(count(RigAccessories.Audit(folder), "alone"), 0, "aucune écharpe seule")
			-- Ancien comportement (LocalTransparencyModifier = 0 au rapprochement) : le contrôle le voit.
			handle.LocalTransparencyModifier = 0
			local findings = RigAccessories.Audit(folder)
			Equal(count(findings, "alone"), 1, RigAccessories.Describe(findings))
			True(string.find(findings[1].path, "Handle", 1, true) ~= nil, "chemin de la poignée")
			-- Deuxième passage au loin : l'origine notée n'est pas écrasée par le 1 déjà posé.
			RigAccessories.SetShown({ handle }, base, false)
			RigAccessories.SetShown({ handle }, base, false)
			RigAccessories.SetShown({ handle }, base, true)
			Equal(handle.Transparency, 0.25, "origine gardée")
			folder:Destroy()
		end
	)

	test("AccessoryAudit : poignée libre, figée, orpheline", function()
		local folder = Instance.new("Folder")
		local model, torso, handle = character(folder)
		-- Figée : poignée ancrée tenue par un torse libre (elle resterait en l'air quand le corps bouge).
		handle.Anchored = true
		local findings = RigAccessories.Audit(folder)
		Equal(count(findings, "anchored"), 1, RigAccessories.Describe(findings))
		handle.Anchored = false
		-- Libre : soudure retirée.
		for _, item in handle:GetDescendants() do
			if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
				item:Destroy()
			end
		end
		findings = RigAccessories.Audit(folder)
		Equal(count(findings, "loose"), 1, RigAccessories.Describe(findings))
		-- Orphelin : accessoire sorti du personnage, puis poignée sortie de l'accessoire.
		local accessory = handle.Parent :: Instance
		accessory.Parent = folder
		findings = RigAccessories.Audit(folder)
		Equal(count(findings, "orphan"), 1, RigAccessories.Describe(findings))
		handle.Parent = folder
		findings = RigAccessories.Audit(folder)
		Equal(count(findings, "orphan"), 2, "accessoire vide hors personnage + poignée seule")
		True(torso.Parent == model, "le corps reste")
		folder:Destroy()
	end)

	-- Mannequin en pièces simples (client/Cinematic/Props.Mannequin) : écharpe Scarf et ScarfEnd dans le modèle.
	test("AccessoryAudit : écharpe de mannequin cachée avec lui, rien d'orphelin après Destroy", function()
		local folder = Instance.new("Folder")
		local mannequin = Instance.new("Model")
		mannequin.Name = "Prop_EmileYoung"
		for _, name in { "Torso", "Head", "LeftArm", "RightArm", "Scarf", "ScarfEnd" } do
			local piece = part(name, mannequin, CFrame.identity)
			piece.Anchored = true
		end
		mannequin.Parent = folder
		Equal(#RigAccessories.Audit(folder), 0, "mannequin visible")
		hideAll(mannequin)
		Equal(#RigAccessories.Audit(folder), 0, "mannequin caché en entier")
		-- Corps caché, écharpe non : le contrôle voit les deux pièces.
		for _, name in { "Scarf", "ScarfEnd" } do
			(mannequin:FindFirstChild(name) :: BasePart).LocalTransparencyModifier = 0
		end
		Equal(count(RigAccessories.Audit(folder), "alone"), 2)
		-- Écharpe laissée seule dans le dossier : orpheline.
		local scarf = mannequin:FindFirstChild("Scarf") :: BasePart
		scarf.Parent = folder
		Equal(count(RigAccessories.Audit(folder), "orphan"), 1)
		scarf.Parent = mannequin
		mannequin:Destroy()
		Equal(#RigAccessories.Audit(folder), 0, "après Destroy : 0 problème")
		Equal(#folder:GetDescendants(), 0, "après Destroy : aucune pièce restante")
		folder:Destroy()
	end)

	test("AccessoryAudit : personnage R15 détruit, aucune poignée orpheline", function()
		local folder = Instance.new("Folder")
		local model, _, handle = character(folder)
		model:Destroy()
		Equal(#RigAccessories.Audit(folder), 0)
		True(handle.Parent == nil, "poignée partie avec son accessoire")
		Equal(#folder:GetDescendants(), 0)
		folder:Destroy()
	end)
end
