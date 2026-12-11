--!strict
-- RaritySkins.spec : habillages de rareté des glisses (Config/RaritySkins, Utilities/RaritySkinRules ; images envoyées le 2026-12-11, fiche docs/reports/import-textures-rarete-2026-12-11.md) : Config cohérente, 59 images des familles + 6 d'effets (Config/RarityFx.Textures), objets du catalogue, repli de la motoneige identique à Config/Snowmobile.Skins, pose (image, SurfaceAppearance préparée, repli). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local RarityFx = require(Shared.Config.RarityFx)
local RaritySkinRules = require(Shared.Utilities.RaritySkinRules)
local RaritySkins = require(Shared.Config.RaritySkins)
local Snowmobile = require(Shared.Config.Snowmobile)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("Config cohérente : aucun problème, objets du catalogue à la bonne rareté", function()
		local problems = RaritySkinRules.Problems()
		Equal(#problems, 0, table.concat(problems, " ; "))
		local count = 0
		for _, family in RaritySkins.Families do
			for itemId in family.items do
				count += 1
				True(Catalog.ById[itemId] ~= nil, itemId)
			end
		end
		Equal(count, 18, "5 skis + 4 planches + 5 luges + 4 motoneiges")
		Equal(select(2, RaritySkinRules.LookFor("SkisGoldLeaf")), "Legendary", "le Légendaire des skis en bois")
		Equal(select(1, RaritySkinRules.LookFor("SnowmobEmber")), "Snowmob")
		Nil(RaritySkinRules.LookFor("PalTit"), "objet sans habillage")
		Nil(RaritySkinRules.LookFor(42), "identifiant invalide")
	end)

	test("65 images Approved : 59 dans les familles (sans doublon de clé) + 6 d'effets", function()
		local unique: { [string]: boolean } = {}
		local n = 0
		for _, family in RaritySkins.Families do
			for _, look in family.looks do
				for _, uri in look.maps :: { [string]: string } do
					if not unique[uri] then
						unique[uri] = true
						n += 1
					end
				end
			end
		end
		Equal(n, 59, "12 skis + 11 planche + 17 luge + 19 motoneige")
		for _, key in { "LavaCracks", "VioletWisp", "WispRibbon", "FrostLace", "CompanionHalo", "GoldTrail" } do
			local uri = RarityFx.Textures[key]
			True(typeof(uri) == "string" and string.match(uri, "^rbxassetid://%d+$") ~= nil, key)
			True(not unique[uri], `{key} : image distincte des familles`)
		end
	end)

	test("Problems : refuse identifiant invalide, carte en trop, lueur sans masque, rareté fausse", function()
		local bad = {
			AssetsFolder = "MET_Assets",
			Holder = "X",
			Families = {
				Skis = {
					model = "M",
					piece = "SkiTop",
					looks = {
						A = {
							rarity = "Rare",
							mode = "TextureID",
							maps = { Color = "rbxassetid://abc", Rough = "rbxassetid://1" },
							fallback = { color = Color3.new(), material = Enum.Material.Wood },
							parts = {},
						},
						B = {
							rarity = "Epic",
							mode = "Surface",
							maps = { Color = "rbxassetid://2" },
							emissiveStrength = 2,
							overlay = true,
							fallback = { color = Color3.new(), material = Enum.Material.Wood },
							parts = {},
						},
					},
					items = { SkisWoodRare = "B", Nope = "A", SkisWoodEpic = "Z" },
				},
			},
		}
		local text = table.concat(RaritySkinRules.Problems(bad :: any), "\n")
		True(string.find(text, "Skis.A.Color : identifiant invalide", 1, true) ~= nil, "identifiant")
		True(string.find(text, "TextureID ne porte qu'une image", 1, true) ~= nil, "carte en trop")
		True(string.find(text, "masque de lueur", 1, true) ~= nil, "lueur sans masque")
		True(string.find(text, "sans tint", 1, true) ~= nil, "zone couleur sans teinte")
		True(string.find(text, "SkisWoodRare : rareté Rare contre Epic", 1, true) ~= nil, "rareté")
		True(string.find(text, "Nope : absent de Config/Catalog", 1, true) ~= nil, "objet inconnu")
		True(string.find(text, "SkisWoodEpic : habillage Z inconnu", 1, true) ~= nil, "clé inconnue")
	end)

	test("Motoneige : peinture de repli = Config/Snowmobile.Skins.<id>.Red ; flammes violettes (DEC-158)", function()
		local family = RaritySkins.Families.Snowmob
		Equal(family.model, Snowmobile.ModelName)
		for itemId, key in family.items do
			local skin = Snowmobile.Skins[itemId]
			assert(skin, `{itemId} : peinture dans Config/Snowmobile.Skins`)
			local red = skin.Red
			assert(red, `{itemId}.Red`)
			Equal(red.color, family.looks[key].fallback.color, `{itemId} : même repli`)
			Equal(red.material, family.looks[key].fallback.material, `{itemId} : même matière`)
		end
		local flames = Snowmobile.Skins.SnowmobFlames
		True(flames.Red.color.B > flames.Red.color.G and flames.Light.color.B > 0.9, "violet")
	end)

	test("Dress : image (TextureID), SurfaceAppearance préparée clonée, repli sans préparation", function()
		local skis = RaritySkins.Families.Skis
		local piece = Instance.new("MeshPart")
		local old = Instance.new("SurfaceAppearance")
		old.Parent = piece
		Equal(RaritySkinRules.Dress(piece, skis.looks.Rare, nil), "Texture")
		Equal(piece.TextureID, skis.looks.Rare.maps.Color)
		Equal(piece.Color, Color3.new(1, 1, 1))
		Nil(piece:FindFirstChildOfClass("SurfaceAppearance"), "ancienne surface retirée")
		local divine = skis.looks.Divine
		local prepared = Instance.new("SurfaceAppearance")
		Equal(RaritySkinRules.Dress(piece, divine, prepared), "Surface")
		local placed = piece:FindFirstChildOfClass("SurfaceAppearance")
		assert(placed, "clone posé")
		True(placed ~= prepared, "la préparée reste dans le dossier")
		Equal(placed.AlphaMode, Enum.AlphaMode.Overlay, "zone couleur Divine")
		Equal(piece.Color, divine.tint, "zone couleur")
		local mythic = skis.looks.Mythic
		Equal(RaritySkinRules.Dress(piece, mythic, nil), "Fallback", "préparation absente")
		Equal(piece.Color, mythic.fallback.color)
		Equal(piece.Material, mythic.fallback.material)
		piece:Destroy()
		prepared:Destroy()
	end)

	test("PaintParts : pièces dont le nom contient la clé ; Holder et nom de la préparée", function()
		local model = Instance.new("Model")
		local stripe = Instance.new("Part")
		stripe.Name = "MET_Skis_Emile_Stripe_Red"
		stripe.Parent = model
		local side = Instance.new("Part")
		side.Name = "MET_Skis_Emile_SkiWood"
		side.Parent = model
		local other = Instance.new("Part")
		other.Name = "MET_Skis_Emile_Binding"
		other.Color = Color3.new(0, 0, 0)
		other.Parent = model
		local look = RaritySkins.Families.Skis.looks.Mythic
		Equal(RaritySkinRules.PaintParts(model, look), 2)
		Equal(stripe.Material, Enum.Material.Neon, "canal de lave")
		Equal(side.Color, look.parts.SkiWood.color)
		Equal(other.Color, Color3.new(0, 0, 0), "pièce sans clé gardée")
		model:Destroy()
		Equal(RaritySkinRules.AppearanceName("Snowmob", "Epic"), "Snowmob_Epic")
		local root = Instance.new("Folder")
		Nil(RaritySkinRules.Holder(root), "rien de préparé")
		local assets = Instance.new("Folder")
		assets.Name = RaritySkins.AssetsFolder
		assets.Parent = root
		local holder = Instance.new("Folder")
		holder.Name = RaritySkins.Holder
		holder.Parent = assets
		Equal(RaritySkinRules.Holder(root), holder)
		root:Destroy()
	end)
end
