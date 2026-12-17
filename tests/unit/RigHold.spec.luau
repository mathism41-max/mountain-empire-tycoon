--!strict
-- RigHold.spec : test PS5 du créateur (2026-12-10) sur « L'héritage » : accessoires des personnages R15 soudés au corps (Utilities/RigAccessories : « des écharpes qui volent en l'air »), clé tenue dans la paume, mâchoires vers le boulon (Utilities/HeldItemRules : « l'objet tenu ne fait pas une utilisation réaliste »), Steve jeune et âgé en vrais R15 (Config/CharacterRigs.Named). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterRigs = require(Shared.Config.CharacterRigs)
local HeldItemRules = require(Shared.Utilities.HeldItemRules)
local HeritageCinematic = require(Shared.Config.HeritageCinematic)
local RigAccessories = require(Shared.Utilities.RigAccessories)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function nearVector(a: Vector3, b: Vector3, tolerance: number, label: string)
	True((a - b).Magnitude <= tolerance, `{label} : écart {(a - b).Magnitude}`)
end

local function part(name: string, parent: Instance, cframe: CFrame): Part
	local made = Instance.new("Part")
	made.Name = name
	made.Size = Vector3.new(1, 1, 1)
	made.CFrame = cframe
	made.Anchored = false
	made.CanCollide = true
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

local function accessory(name: string, parent: Instance): Accessory
	local made = Instance.new("Accessory")
	made.Name = name
	made.Parent = parent
	return made
end

return function(test: TestKit.TestFn)
	test("RigAccessories : règle (garder, ressouder, retirer)", function()
		Equal(RigAccessories.Decide({ handle = true, welded = true, attachment = true }), "keep")
		Equal(RigAccessories.Decide({ handle = true, welded = true, attachment = false }), "keep")
		Equal(RigAccessories.Decide({ handle = true, welded = false, attachment = true }), "reweld")
		Equal(RigAccessories.Decide({ handle = true, welded = false, attachment = false }), "drop", "jamais libre")
		Equal(RigAccessories.Decide({ handle = false, welded = false, attachment = true }), "drop", "sans poignée")
	end)

	test("RigAccessories : poignée posée sur le repère du corps", function()
		local body = CFrame.new(3, 5, -2) * CFrame.Angles(0.3, 1.1, -0.4)
		local handleLocal = CFrame.new(0.1, -0.3, 0.25) * CFrame.Angles(0, 0.5, 0)
		local handle = RigAccessories.HandleCFrame(body, handleLocal)
		local joined = handle * handleLocal
		nearVector(joined.Position, body.Position, 1e-4, "repères confondus")
		nearVector(joined.LookVector, body.LookVector, 1e-4, "même orientation")
	end)

	-- Modèle construit : sans le contrôle, deux poignées restent libres (l'écharpe sans soudure, l'accessoire sans repère
	-- commun) ; après lui, aucune.
	test("RigAccessories : modèle R15 réduit, aucune poignée libre après Secure", function()
		local model = Instance.new("Model")
		local torso = part("UpperTorso", model, CFrame.new(0, 10, 0) * CFrame.Angles(0, math.rad(35), 0))
		local neck = attachment("NeckAttachment", torso, CFrame.new(0, 0.8, 0))
		local head = part("Head", model, CFrame.new(0, 11.5, 0))
		attachment("HatAttachment", head, CFrame.new(0, 0.6, 0))
		-- Écharpe sans soudure, loin du corps (cas des gabarits rendus hors du Workspace).
		local scarf = accessory("Scarf", model)
		local scarfHandle = part("Handle", scarf, CFrame.new(40, -20, 7))
		local scarfAttach = attachment("NeckAttachment", scarfHandle, CFrame.new(0, -0.2, 0.15))
		-- Chapeau déjà soudé à la tête.
		local hat = accessory("Hat", model)
		local hatHandle = part("Handle", hat, CFrame.new(0, 12.2, 0))
		attachment("HatAttachment", hatHandle, CFrame.new(0, -0.1, 0))
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hatHandle
		weld.Part1 = head
		weld.Parent = hatHandle
		-- Accessoire sans repère commun avec le corps, et accessoire sans poignée.
		local stray = accessory("Stray", model)
		local strayHandle = part("Handle", stray, CFrame.new(5, 5, 5))
		attachment("WaistBackAttachment", strayHandle, CFrame.identity)
		accessory("Empty", model)

		Equal(RigAccessories.Loose(model), 3, "avant : écharpe, accessoire sans repère, accessoire vide")
		local report = RigAccessories.Secure(model)
		Equal(report.kept, 1, "chapeau gardé")
		Equal(report.rewelded, 1, "écharpe ressoudée")
		Equal(report.dropped, 2, "sans repère commun ou sans poignée : retirés")
		Equal(RigAccessories.Loose(model), 0, "après : aucune poignée libre")
		True(scarf.Parent == model and hat.Parent == model, "écharpe et chapeau gardés")
		True(stray.Parent == nil, "accessoire impossible à souder retiré")
		local accessoryWeld = scarfHandle:FindFirstChild("AccessoryWeld")
		True(accessoryWeld ~= nil and accessoryWeld:IsA("Weld"), "Weld AccessoryWeld")
		Equal((accessoryWeld :: Weld).Part1, torso, "soudée au torse")
		nearVector(scarfAttach.WorldPosition, neck.WorldPosition, 1e-3, "écharpe posée au cou")
		True(scarfHandle.Massless and not scarfHandle.CanCollide, "sans masse ni collision")
		True(not scarfHandle.CanTouch and not scarfHandle.CanQuery, "sans contact ni rayon")
		-- Deuxième passage : rien ne change (idempotent).
		local again = RigAccessories.Secure(model)
		Equal(again.kept, 2)
		Equal(again.rewelded + again.dropped, 0)
		model:Destroy()
	end)

	test("HeldItemRules : point de prise à la longueur de l'outil, côté personnage", function()
		local bolt = Vector3.new(10, 4.5, -3)
		local steve = Vector3.new(10, 0, 2) -- devant le boulon, côté +Z
		local grip = HeldItemRules.GripTarget(bolt, steve, 1.35, 0.35)
		Near((grip - bolt).Magnitude, 1.35, 1e-4, "à la longueur de la clé")
		Near(grip.Y - bolt.Y, 0.35, 1e-4, "un peu au-dessus")
		True(grip.Z > bolt.Z, "côté personnage")
		Near(grip.X, bolt.X, 1e-4, "dans l'axe")
		local capped = HeldItemRules.GripTarget(bolt, steve, 1, 5)
		Near(capped.Y - bolt.Y, 0.9, 1e-4, "hauteur bornée")
		local same = HeldItemRules.GripTarget(bolt, bolt, 1, 0)
		Near((same - bolt).Magnitude, 1, 1e-4, "personnage sur le boulon : direction de secours")
		Equal(HeldItemRules.Length(Vector3.new(-0.4, 0.06, 0), Vector3.new(0.95, 0.07, 0)) > 1.3, true)
	end)

	test("HeldItemRules : prise dans la paume, mâchoires vers le boulon", function()
		local gripLocal = Vector3.new(-0.4, 0.06, 0) -- repères de MET_Story_SteveKey
		local jawLocal = Vector3.new(0.95, 0.07, 0)
		local length = HeldItemRules.Length(gripLocal, jawLocal)
		local bolt = Vector3.new(0, 4.5, 0)
		local palm = HeldItemRules.GripTarget(bolt, Vector3.new(0, 0, 3), length, 0.35)
		local pivot = HeldItemRules.HoldPivot(palm, bolt, gripLocal, jawLocal, Vector3.xAxis, length * 0.6)
		nearVector(pivot:PointToWorldSpace(gripLocal), palm, 1e-4, "prise dans la paume")
		nearVector(pivot:PointToWorldSpace(jawLocal), bolt, 1e-3, "mâchoires sur le boulon")
		-- Repère direct et orthonormé (aucun miroir, aucune déformation).
		nearVector(pivot.XVector:Cross(pivot.YVector), pivot.ZVector, 1e-4, "repère direct")
		True(pivot.YVector.Y > 0.5, "clé à plat, dessus vers le haut")
		-- Paume sur le boulon (animation) : la clé prolonge la main.
		local forward = Vector3.new(0, 0, -1)
		local onBolt = HeldItemRules.HoldPivot(bolt, bolt, gripLocal, jawLocal, forward, length * 0.6)
		nearVector(onBolt:PointToWorldSpace(gripLocal), bolt, 1e-4, "toujours dans la paume")
		local dir = (onBolt:PointToWorldSpace(jawLocal) - onBolt:PointToWorldSpace(gripLocal)).Unit
		True(dir:Dot(forward) > 0.999, "dans le prolongement de la main")
		-- Ancienne pose (paume posée sur le boulon + 0,2) : l'ancien calcul dressait la clé ; plus maintenant.
		local close = HeldItemRules.HoldPivot(bolt + Vector3.new(0, 0.2, 0), bolt, gripLocal, jawLocal, forward, 0.81)
		local closeDir = (close:PointToWorldSpace(jawLocal) - close:PointToWorldSpace(gripLocal)).Unit
		True(math.abs(closeDir.Y) < 0.1, "jamais dressée à la verticale")
	end)

	-- Play du 2026-12-10 (plan 2) : poing posé SUR le boulon par l'animation, clé dressée à la verticale (secours = avant
	-- de la main, vers le haut bras tendu). Maintenant : Steve reculé de la longueur de la clé, secours à l'horizontale.
	test("HeldItemRules : geste animé, poing à la longueur de la clé du boulon, jamais de clé dressée", function()
		local gripLocal = Vector3.new(-0.4, 0.06, 0)
		local jawLocal = Vector3.new(0.95, 0.07, 0)
		local length = HeldItemRules.Length(gripLocal, jawLocal)
		local hand = HeritageCinematic.BoltR15.BoltOffset
		local target = HeldItemRules.ReachTarget(hand, length)
		Near((target - hand).Magnitude, length, 1e-4, "cible à la longueur de la clé")
		Near(target.Y, hand.Y, 1e-6, "même hauteur : clé à l'horizontale")
		True(target.Z < hand.Z, "plus loin devant Steve (il recule d'autant)")
		local pivot = HeldItemRules.HoldPivot(hand, target, gripLocal, jawLocal, Vector3.new(0, 0, -1), length * 0.6)
		nearVector(pivot:PointToWorldSpace(gripLocal), hand, 1e-4, "prise dans le poing")
		nearVector(pivot:PointToWorldSpace(jawLocal), target, 1e-3, "mâchoires sur le boulon")
		local dir = (pivot:PointToWorldSpace(jawLocal) - pivot:PointToWorldSpace(gripLocal)).Unit
		True(math.abs(dir.Y) < 0.05, "clé à l'horizontale")
		-- Secours : avant du personnage à plat, même s'il regarde un peu vers le bas.
		local forward = HeldItemRules.Forward(Vector3.new(0, -0.7, -0.7))
		nearVector(forward, Vector3.new(0, 0, -1), 1e-4, "avant à plat")
		local onBolt = HeldItemRules.HoldPivot(hand, hand, gripLocal, jawLocal, forward, length * 0.6)
		local flatDir = (onBolt:PointToWorldSpace(jawLocal) - onBolt:PointToWorldSpace(gripLocal)).Unit
		True(math.abs(flatDir.Y) < 0.05, "poing sur le boulon : clé toujours à l'horizontale")
		local centered = HeldItemRules.ReachTarget(Vector3.new(0, 3, 0), 1)
		nearVector(centered, Vector3.new(0, 3, -1), 1e-4, "main au centre : devant")
	end)

	test("HeritageCinematic : clé tenue, réglages bornés", function()
		local bolt = HeritageCinematic.BoltR15
		True(bolt.KeyRise >= 0 and bolt.KeyRise < 1, "prise de Steve un peu au-dessus du boulon")
		True(bolt.PlayerKeyRise >= bolt.KeyRise and bolt.PlayerKeyRise < 1, "prise de l'avatar")
		True(bolt.KeyMinAim > 0 and bolt.KeyMinAim < 1, "seuil de visée")
	end)

	-- Retour du créateur : « Steve doit être un personnage Roblox » (DEC-115).
	test("CharacterRigs : Steve jeune et âgé en vrais R15 nommés, proportions du rig des animations", function()
		for _, key in { "EmileYoung", "EmileOld" } do
			local look = CharacterRigs.Named[key]
			assert(look, `apparence nommée {key}`)
			Equal(look.bodyType, 0, `{key} : proportions classiques (rig Blender)`)
			Equal(look.proportion, 0, `{key} : proportions classiques`)
			Equal(look.height, 1, `{key} : échelle 1`)
			-- Une écharpe rouge exactement ; depuis le 17/12 une coiffure est permise en plus (cheveux pour tous les
			-- PNJ), toujours ni bonnet ni masque.
			local scarves = 0
			for _, item in look.accessories do
				True(item.kind == "Neck" or item.kind == "Hair", `{key} : ni bonnet ni masque`)
				if item.kind == "Neck" then
					scarves += 1
					Equal(item.id, 99860652, `{key} : l'écharpe rouge`)
				end
			end
			Equal(scarves, 1, `{key} : une écharpe rouge`)
		end
	end)
end
