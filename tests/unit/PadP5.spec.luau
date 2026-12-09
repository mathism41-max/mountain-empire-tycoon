--!strict
-- PadP5.spec : passe PS5 du 2026-12-07 (relecture ui-ux, modèles P5 de l'Art, DEC-050) : choix du modèle de plaque, zone carrée « sur la plaque », aspect de l'anneau selon l'état (PadRules), pose d'une plaque et des repères de guidage avec ou sans l'Art (PadModels), couvre-chefs par métier (StaffOutfits), mise en page du HUD (HudLayout). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyProgression = require(Shared.Config.EconomyProgression)
local HudLayout = require(Shared.Utilities.HudLayout)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local Refonte = require(Shared.Types.Refonte)
local StaffOutfits = require(Shared.Utilities.StaffOutfits)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True = TestKit.Equal, TestKit.Near, TestKit.True

local function spec(fields: { [string]: any }): Refonte.PadSpec
	local base: { [string]: any } = {
		id = "X",
		lane = "Work",
		price = 500,
		effect = "Step",
		spot = "PadWork",
		holdSeconds = 0,
	}
	for key, value in fields do
		base[key] = value
	end
	return (base :: any) :: Refonte.PadSpec
end

return function(test: TestKit.TestFn)
	-- ===== PadRules : modèle de plaque =====

	test("ModelKind : petit plus, achats simples ≤ 50 €, chantier (construction, remontée, > 50 €)", function()
		Equal(PadRules.ModelKind(spec({ lane = "Small", price = 9000, effect = "Build" })), "Small", "voie Small")
		Equal(PadRules.ModelKind(spec({ effect = "Step", target = "WelcomeSign", price = 300 })), "Small", "affiche")
		Equal(
			PadRules.ModelKind(spec({ effect = "Step", target = "WelcomeSign", price = 5000 })),
			"Small",
			"50 € pile"
		)
		Equal(PadRules.ModelKind(spec({ effect = "Step", target = "WelcomeSign", price = 5001 })), "Work", "> 50 €")
		Equal(PadRules.ModelKind(spec({ effect = "Step", target = "TBar", price = 500 })), "Work", "remontée")
		Equal(PadRules.ModelKind(spec({ effect = "Build", target = "Rental", price = 800 })), "Work", "construction")
		Equal(PadRules.ModelKind(spec({ effect = "LevelUp", target = "Rental", price = 4500 })), "Work", "LevelUp")
		Equal(PadRules.ModelKind(spec({ effect = "Notebook", price = 0 })), "Work", "carnet")
		Equal(PadRules.ModelKind(spec({ effect = "Hire", post = "Tickets", price = 3000 })), "Small", "embauche")
	end)

	test("ModelKind : chaque bouton de la Config a un modèle et un côté de 6 ou 8 studs", function()
		True(#EconomyProgression.Pads > 0, "Config remplie")
		for _, pad in EconomyProgression.Pads do
			local kind = PadRules.ModelKind(pad)
			True(kind == "Small" or kind == "Work", `genre de {pad.id}`)
			local side = PadRules.Side[kind]
			True(side == 6 or side == 8, `côté de {pad.id}`)
			if pad.lane == "Small" then
				Equal(kind, "Small", `petit plus {pad.id}`)
			end
			if pad.effect == "Build" then
				Equal(kind, "Work", `chantier {pad.id}`)
			end
		end
		Equal(PadRules.ModelKind(assert(PadRules.Spec("OpenSlope"))), "Work", "piste d'Émile")
		Equal(PadRules.ModelKind(assert(PadRules.Spec("OpenTBar"))), "Work", "téléski d'Émile")
	end)

	-- ===== PadRules : zone carrée =====

	test("HalfSide : attribut PadSize, sinon côté du genre ; valeurs absurdes écartées", function()
		Equal(PadRules.HalfSide(6, "Work"), 3, "6 studs")
		Equal(PadRules.HalfSide(8, "Small"), 4, "8 studs")
		Equal(PadRules.HalfSide(nil, "Small"), 3, "absent petit plus")
		Equal(PadRules.HalfSide(nil, "Work"), 4, "absent chantier")
		Equal(PadRules.HalfSide(nil, nil), 3, "rien du tout")
		Equal(PadRules.HalfSide(0 / 0, "Work"), 4, "NaN")
		Equal(PadRules.HalfSide(-6, "Small"), 3, "négatif")
		Equal(PadRules.HalfSide(math.huge, "Small"), 3, "infini")
		Equal(PadRules.HalfSide("8", "Small"), 3, "chaîne")
	end)

	test("InSquare : demi-côté + 1 stud, carré (coins compris), plus de cercle de 5 studs", function()
		Equal(PadRules.ZoneMargin, 1, "marge")
		-- Petite plaque 6 × 6 : limite 4 studs sur chaque axe.
		True(PadRules.InSquare(0, 0, 3), "centre")
		True(PadRules.InSquare(4, -4, 3), "coin exact")
		True(PadRules.InSquare(3.9, 3.9, 3), "coin à 5,5 studs du centre (l'ancien cercle de 5 le ratait)")
		True(not PadRules.InSquare(4.01, 0, 3), "à côté de la petite plaque")
		True(not PadRules.InSquare(4.5, 0, 3), "4,5 studs : l'ancien cercle de 5 achetait ici")
		-- Plaque de chantier 8 × 8 : limite 5 studs, coins à 7 studs du centre compris.
		True(PadRules.InSquare(4.9, -4.9, 4), "coin du chantier (l'ancien cercle le ratait)")
		True(not PadRules.InSquare(5.1, 0, 4), "à côté du chantier")
		True(not PadRules.InSquare(0, 5.1, 4), "à côté du chantier (z)")
		-- Marge explicite et entrées invalides.
		True(PadRules.InSquare(3.4, 0, 3, 0.5), "marge 0,5")
		True(not PadRules.InSquare(3.6, 0, 3, 0.5), "marge 0,5 dépassée")
		True(not PadRules.InSquare(0 / 0, 0, 3), "NaN x")
		True(not PadRules.InSquare(0, 0 / 0, 3), "NaN z")
		True(not PadRules.InSquare(math.huge, 0, 3), "infini")
	end)

	-- ===== PadRules : aspect de l'anneau =====

	test("RingLook : vert Sapin qui respire, Or faible, Lanterne au maintien, masqué si verrouillé", function()
		local ready = PadRules.RingLook("Ready")
		Equal(ready.ring, "6EE09A", "disponible")
		Near(ready.transparency, 0.1, 1e-9, "disponible : transparence")
		True(ready.breathe and ready.lit, "disponible : respire et lanterne allumée")
		local expensive = PadRules.RingLook("TooExpensive")
		Equal(expensive.ring, "FFC857", "trop cher")
		Near(expensive.transparency, 0.6, 1e-9, "trop cher : faible")
		True(not expensive.breathe and not expensive.lit, "trop cher : fixe et éteinte")
		local holding = PadRules.RingLook("Holding")
		Equal(holding.ring, "FFB65C", "maintien")
		Equal(holding.transparency, 0, "maintien opaque")
		True(holding.lit and not holding.breathe, "maintien")
		local locked = PadRules.RingLook("Locked")
		Equal(locked.transparency, 1, "verrouillé : masqué")
		Equal(locked.wood, "7C879B", "verrouillé : bois gris")
		True(not locked.lit, "verrouillé : éteinte")
		Equal(PadRules.RingLook("???"), locked, "état inconnu = verrouillé")
		for _, state in { "Ready", "TooExpensive", "Holding", "Locked" } do
			local look = PadRules.RingLook(state)
			True(Color3.fromHex(look.ring) ~= nil and Color3.fromHex(look.wood) ~= nil, `couleurs valides {state}`)
		end
	end)

	-- ===== PadModels =====

	test("CreatePad : pivot au centre de la dalle au sol, avec l'Art ou en repli carré", function()
		local ground = CFrame.new(10, 5, -20) * CFrame.Angles(0, math.rad(30), 0)
		local kinds: { PadRules.PadModelKind } = { "Small", "Work" }
		for _, kind in kinds do
			local model, art = PadModels.CreatePad(kind, ground)
			local pivot = model:GetPivot()
			Near((pivot.Position - ground.Position).Magnitude, 0, 1e-3, `pivot {kind}`)
			Near(pivot.LookVector:Dot(ground.LookVector), 1, 1e-3, `orientation {kind}`)
			if art then
				local wood = PadModels.FindPiece(model, "WoodLight")
				True(wood ~= nil, `bois de {kind}`)
				local relative = ground:PointToObjectSpace((wood :: BasePart).Position)
				Near(relative.X, 0, 0.05, `dalle centrée x {kind}`)
				Near(relative.Z, 0, 0.05, `dalle centrée z {kind}`)
				True(PadModels.FindPiece(model, "Ring") ~= nil, `anneau de {kind}`)
			else
				local plate = model:FindFirstChild("Plate") :: Part
				True(plate ~= nil, `repli {kind}`)
				Equal(plate.Size.X, PadRules.Side[kind], `côté x {kind}`)
				Equal(plate.Size.Z, PadRules.Side[kind], `côté z (carré) {kind}`)
				True(not plate.CanCollide and plate.Anchored, `repli sans collision {kind}`)
			end
			model:Destroy()
		end
	end)

	test("plaque sculptée (lot E, DEC-079) d'abord, repli sur les plaques P5 puis sur la dalle grise", function()
		Equal(PadModels.PadAssets.Small, "Pads/MET_Pad_Ornate_Small")
		Equal(PadModels.PadAssets.Work, "Pads/MET_Pad_Ornate_Work")
		Equal(PadModels.PadFallbackAssets.Small, "Pads/MET_Pad_Small")
		Equal(PadModels.PadFallbackAssets.Work, "Pads/MET_Pad_Work")
		-- Clés du code présentes dans le modèle sculpté : _Light ne prend pas _WoodLight.
		local model = Instance.new("Model")
		for _, name in { "MET_Pad_Ornate_Small_WoodLight", "MET_Pad_Ornate_Small_Light", "MET_Pad_Ornate_Small_Ring" } do
			local part = Instance.new("Part")
			part.Name = name
			part.Parent = model
		end
		Equal((PadModels.FindPiece(model, "Light") :: BasePart).Name, "MET_Pad_Ornate_Small_Light")
		Equal((PadModels.FindPiece(model, "WoodLight") :: BasePart).Name, "MET_Pad_Ornate_Small_WoodLight")
		model:Destroy()
	end)

	test("FindPiece : nom exact ou suffixe ; _Light ne prend pas _WoodLight", function()
		local model = Instance.new("Model")
		for _, name in { "MET_Pad_Small_WoodLight", "MET_Pad_Small_Light", "MET_Pad_Small_Ring" } do
			local part = Instance.new("Part")
			part.Name = name
			part.Parent = model
		end
		Equal((PadModels.FindPiece(model, "Light") :: BasePart).Name, "MET_Pad_Small_Light", "lanterne")
		Equal((PadModels.FindPiece(model, "WoodLight") :: BasePart).Name, "MET_Pad_Small_WoodLight", "bois")
		Equal((PadModels.FindPiece(model, "Ring") :: BasePart).Name, "MET_Pad_Small_Ring", "anneau")
		Equal(PadModels.FindPiece(model, "Cage"), nil, "absente")
		model:Destroy()
	end)

	test("NewMarker : empreinte et flèche cachées à la création, sans collision ni rayon", function()
		local folder = Instance.new("Folder")
		local kinds: { PadModels.MarkerKind } = { "Footprint", "Arrow" }
		for _, kind in kinds do
			local marker = PadModels.NewMarker(kind, folder)
			True(#marker.glow > 0, `lueur {kind}`)
			for _, part in marker.glow do
				Equal(part.Transparency, 1, `cachée {kind}`)
				True(not part.CanCollide and not part.CanQuery and not part.CanTouch, `sans contact {kind}`)
			end
			PadModels.SetMarkerTransparency(marker, 0.3)
			Near(marker.glow[1].Transparency, 0.3, 1e-6, `visible {kind}`)
			for _, part in marker.night do
				Near(part.Transparency, PadModels.NightTransparency, 1e-6, `contour {kind}`)
			end
			local at = CFrame.lookAt(Vector3.new(1, 2, 3), Vector3.new(1, 2, 10))
			PadModels.PlaceMarker(marker, at)
			local root = marker.root
			local placed = if root:IsA("Model") then root:GetPivot() else (root :: BasePart).CFrame
			Near((placed.Position - at.Position).Magnitude, 0, 1e-3, `posée {kind}`)
		end
		folder:Destroy()
	end)

	-- ===== StaffOutfits =====

	test(
		"StaffOutfits : un couvre-chef par métier, masque toujours sur un casque, crayon pour Léa seulement",
		function()
			local tickets = StaffOutfits.ForRole("Tickets")
			Equal(#tickets, 1, "guichet")
			Equal(tickets[1].piece, "Beanie", "guichet : bonnet")
			Equal(tickets[1].pencil, true, "crayon de Léa")
			for _, role in { "Rental", "Bar" } do
				local list = StaffOutfits.ForRole(role)
				Equal(list[1].piece, "Beanie", `{role} : bonnet`)
				True(list[1].pencil ~= true, `{role} : pas de crayon`)
			end
			for _, role in { "Instructor", "Lift" } do
				Equal(StaffOutfits.ForRole(role)[1].piece, "Helmet", `{role} : casque`)
			end
			local patrol = StaffOutfits.ForRole("Patrol")
			Equal(patrol[1].piece, "Helmet", "pisteur : casque")
			Equal(patrol[2].piece, "Goggles", "pisteur : masque")
			Equal(#StaffOutfits.ForRole("Inconnu"), 0, "métier inconnu")
			for _, role in { "Tickets", "Rental", "Bar", "Instructor", "Lift", "Patrol", "Groomer" } do
				local helmet = false
				for _, wear in StaffOutfits.ForRole(role) do
					if wear.piece == "Helmet" then
						helmet = true
					elseif wear.piece == "Goggles" then
						True(helmet, `{role} : masque sans casque (sangle qui flotte)`)
					end
					if wear.color then
						True(Color3.fromHex(wear.color) ~= nil, `couleur {role}`)
					end
				end
			end
		end
	)

	test("PadModels.PriceText (QA m2) : 0 € -> « Offert », miroir de Strings.Refonte.Prompt.Offered", function()
		Equal(PadModels.PriceText(0), "Offert")
		Equal(PadModels.PriceText(0), PadModels.OfferedText)
		True(PadModels.PriceText(800) ~= PadModels.OfferedText, "prix payant : le montant")
		-- Textes du client : vérifiés seulement si l'interface est présente (absente du place de tests).
		local starter = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = starter and starter:FindFirstChild("Client")
		local ui = client and client:FindFirstChild("UI")
		local stringsModule = ui and ui:FindFirstChild("Strings")
		if stringsModule and stringsModule:IsA("ModuleScript") then
			local Strings = require(stringsModule) :: any
			Equal(PadModels.OfferedText, Strings.Refonte.Prompt.Offered, "même texte que l'invite du client")
		end
	end)

	test("StaffOutfits : repères de la fiche cohérents (HatAttachment + décalage = haut de la tête R15)", function()
		for name, piece in StaffOutfits.Pieces do
			local top = piece.hatAttachment + piece.headOffset
			Near(top.X, 0, 1e-6, `{name} x`)
			Near(top.Y, 0.6, 1e-6, `{name} y`)
			Near(top.Z, 0, 1e-6, `{name} z`)
		end
		-- Sans l'Art (place de tests) : aucun accessoire, aucune erreur.
		if ReplicatedStorage:FindFirstChild("MET_Assets") == nil then
			Equal(StaffOutfits.MakeAccessory({ piece = "Helmet" }), nil, "Art absent")
			local rig = Instance.new("Model")
			Equal(StaffOutfits.Apply(rig, "Patrol"), 0, "rien posé")
			rig:Destroy()
		end
	end)

	-- ===== HudLayout =====

	test("HudLayout : marges 64 / 36, colonne droite unique, planche jamais sur la colonne jusqu'à 120 %", function()
		Equal(HudLayout.MarginX, 64, "marge x")
		Equal(HudLayout.MarginY, 36, "marge y")
		Equal(HudLayout.LevelTop(), 100, "niveau sous les étoiles")
		Equal(HudLayout.BoostY(1), 220, "1er boost")
		Equal(HudLayout.BoostY(2), 352, "2e boost")
		True(HudLayout.LevelTop() + 56 <= HudLayout.BoostY(1), "boosts sous le niveau")
		for _, uiScale in { 1, 1.1, 1.2 } do
			local usable = 1280 / uiScale
			local board = HudLayout.Board(usable)
			local columnLeft = usable - HudLayout.MarginX - HudLayout.RightColumn
			local boardRight = usable / 2 + board.width / 2
			True(columnLeft - boardRight >= 16 - 1e-6, `écart planche / colonne à {uiScale}`)
			Equal(board.goalX + 40 + 12, board.width, `segments de la planche à {uiScale}`)
			True(board.count >= 50, `compteur lisible à {uiScale}`)
		end
		Equal(HudLayout.Board(1280).width, 600, "100 %")
		Equal(HudLayout.Board(1280 / 1.1).width, 600, "110 % (manette Auto)")
		Equal(HudLayout.Board(1280 / 1.2).width, 526, "120 %")
		local narrow = HudLayout.Board(800)
		Equal(narrow.width, 480, "plancher")
		Equal(narrow.title, 180, "titre au plancher")
		Equal(narrow.bar, 120, "barre au plancher")
		Equal(HudLayout.Board(0 / 0).width, 600, "NaN")
	end)
end
