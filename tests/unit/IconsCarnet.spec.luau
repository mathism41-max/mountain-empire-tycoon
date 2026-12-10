--!strict
-- IconsCarnet.spec : branchement des 59 icônes « Carnet de Steve » (DEC-076, envoyées le 2026-12-10, ids :
-- docs/reports/icones-carnet-ids-2026-12-10.txt) dans UI/Icons, et taille des images (demande du créateur : « logos
-- pas énormes », jamais plus gros que l'ancien pictogramme). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function clientModule(name: string): any
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	local folder: Instance? = mapped
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[IconsCarnet.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Les 59 clés de la fiche d'import (24 sans dessin + 35 qui partageaient un dessin).
local CARNET_KEYS = {
	"ACC",
	"AltBar",
	"Beacon",
	"Bench",
	"Bunting",
	"Chair",
	"Chalet",
	"Counter",
	"EQU",
	"EVE",
	"FirLarge",
	"FirSmall",
	"FirSnow",
	"Groomer",
	"GroomerMachine",
	"Hearth",
	"Hire",
	"Hotel",
	"KidsSledRun",
	"Lamp",
	"Lantern",
	"Marcel",
	"MulledWineStand",
	"OldSignBlue",
	"OldSignGreen",
	"OldStation",
	"PIS",
	"Pack",
	"Pass",
	"REM",
	"Rental",
	"School",
	"SkiLockers",
	"SkiRack",
	"Skier",
	"Sled",
	"SledWood",
	"Slope",
	"SmallSpots",
	"Snack",
	"Snowman",
	"Station",
	"Summit",
	"TBar",
	"Tickets",
	"TraitExtra",
	"Tree",
	"Treehouse",
	"VIL",
	"Village",
	"VillageGate",
	"VillageIgloo",
	"VillageInn",
	"VillageLodge",
	"VillageStation",
	"VillageTree",
	"WelcomeArch",
	"WelcomeSign",
	"Woodpile",
}

return function(test: TestKit.TestFn)
	test("icônes du carnet : une image distincte par clé", function()
		local Icons = clientModule("Icons")
		if Icons == nil then
			return
		end
		Equal(#CARNET_KEYS, 59, "59 clés")
		local seen: { [string]: string } = {}
		for _, key in CARNET_KEYS do
			True(Icons.Has(key), `clé {key}`)
			local image = Icons.Get(key).image
			True(string.match(image, "^rbxassetid://%d+$") ~= nil, `image de {key} : rbxassetid://<nombre>`)
			True(seen[image] == nil, `image de {key} distincte (déjà prise par {seen[image] or "?"})`)
			seen[image] = key
		end
		-- Le billet vert n'a pas changé (image de l'Art + billet dessiné en repli).
		local money = Icons.Get("MoneyCoin")
		Equal(money.image, "rbxassetid://108817597489004", "billet vert de l'argent")
		Equal(money.drawn, "Banknote", "billet dessiné en repli")
		-- Aucune clé ne reste vide (image, dessin ou glyphe).
		for _, key in Icons.Keys() do
			local spec = Icons.Get(key)
			True(spec.image ~= "" or spec.drawn ~= nil or spec.glyph ~= "", `clé {key} affichable`)
		end
	end)

	test("icônes du carnet : image centrée, plus petite que son cadre", function()
		local Icons = clientModule("Icons")
		if Icons == nil then
			return
		end
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(64, 64)
		local frame = Icons.Make(holder, "Lantern")
		local image = frame:FindFirstChild("Image")
		True(image ~= nil and image:IsA("ImageLabel"), "ImageLabel créée")
		if image and image:IsA("ImageLabel") then
			True(image.Visible, "image visible")
			True(image.Size.X.Scale <= 0.9 and image.Size.Y.Scale <= 0.9, "image réduite (≤ 90 % du cadre)")
			Equal(image.AnchorPoint, Vector2.new(0.5, 0.5), "image centrée")
			Equal(image.ScaleType, Enum.ScaleType.Fit, "image jamais déformée ni hors du cadre")
		end
		local glyph = frame:FindFirstChild("Glyph")
		True(glyph == nil or (glyph:IsA("GuiObject") and not glyph.Visible), "emoji caché sous l'image")
		-- Passage à une clé sans image (emoji) puis au billet : l'image se cache, puis reprend tout le cadre.
		Icons.Set(frame, "Flake")
		True(image == nil or not (image :: ImageLabel).Visible, "Flake : image cachée")
		Icons.Set(frame, "MoneyCoin")
		if image and image:IsA("ImageLabel") then
			Equal(image.Size, UDim2.fromScale(1, 1), "billet : tout le cadre")
		end
		holder:Destroy()
	end)
end
