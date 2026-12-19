--!strict
-- CharacterRigs.spec : personnages Roblox R15 (DEC-115 ; Config/CharacterRigs, Utilities/R15Rules) : réglage et repli, apparences variées et stables, bornes de la HumanoidDescription, tenues de foule simples (DEC-117), clips et replis, budget d'animation (distance, plafond), vitesse de marche, clés de pool. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterRigs = require(Shared.Config.CharacterRigs)
local Economy = require(Shared.Config.Economy)
local R15Paint = require(Shared.Utilities.R15Paint)
local R15Rules = require(Shared.Utilities.R15Rules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

return function(test: TestKit.TestFn)
	test("CharacterRigs : réglage R15 par défaut, repli sur l'ancien système sans gabarit", function()
		True(CharacterRigs.VisitorRigs == "R15" or CharacterRigs.VisitorRigs == "Legacy", "valeur connue")
		Equal(R15Rules.Enabled("R15", 3), true)
		Equal(R15Rules.Enabled("R15", 0), false, "aucun gabarit : ancien système")
		Equal(R15Rules.Enabled("Legacy", 8), false)
		Equal(R15Rules.Enabled("R15", 0 / 0), false)
		Equal(R15Rules.Enabled(nil, 8), false)
	end)

	test("CharacterRigs : apparences dans les bornes de Roblox, tenues de foule simples", function()
		True(#CharacterRigs.Appearances >= 4, "assez d'apparences pour une foule variée")
		for index, look in CharacterRigs.Appearances do
			True(look.height >= 0.9 and look.height <= 1.05, `{index} : hauteur`)
			True(look.width >= 0.7 and look.width <= 1, `{index} : largeur`)
			True(look.bodyType >= 0 and look.bodyType <= 1, `{index} : type de corps`)
			True(look.proportion >= 0 and look.proportion <= 1, `{index} : proportion`)
			for _, id in { look.head, look.torso, look.leftArm, look.rightArm, look.leftLeg, look.rightLeg } do
				True(id >= 0 and id % 1 == 0, `{index} : identifiant de pièce entier`)
			end
			-- DEC-117 : tenue de foule simple (Shirt/Pants classiques, coiffure et écharpe rigides, jamais « layered »).
			True(look.shirtId >= 0 and look.shirtId % 1 == 0, `{index} : Shirt entier`)
			True(look.pantsId >= 0 and look.pantsId % 1 == 0, `{index} : Pants entier`)
			True(#look.accessories <= CharacterRigs.MaxAccessories, `{index} : coiffure et écharpe au plus`)
			for _, item in look.accessories do
				True(item.id > 0 and item.id % 1 == 0, `{index} : accessoire {item.name}`)
			end
		end
		-- deux apparences voisines ne portent pas la même veste
		local jackets: { [string]: boolean } = {}
		for _, look in CharacterRigs.Appearances do
			jackets[look.jacket:ToHex()] = true
		end
		local distinct = 0
		for _ in jackets do
			distinct += 1
		end
		Equal(distinct, #CharacterRigs.Appearances, "une veste par apparence")
	end)

	-- Créateur, 2026-12-17 : cheveux variés pour tous les PNJ ; ni bonnet, ni casque, ni masque.
	test("CharacterRigs : coiffures (0 ou 1 par PNJ, de la liste, sans bonnet ni masque, Léa à part)", function()
		Equal(CharacterRigs.MaxAccessories, 2, "coiffure + écharpe")
		local listed: { [number]: boolean } = {}
		for _, style in CharacterRigs.HairStyles do
			True(style.id > 0 and style.id % 1 == 0, `{style.name} : identifiant entier`)
			True(not listed[style.id], `{style.name} : identifiant en double`)
			listed[style.id] = true
			local lower = string.lower(style.name)
			for _, word in { "beanie", "helmet", "hat", "cap", "goggles", "mask", "headband" } do
				True(string.find(lower, word, 1, true) == nil, `{style.name} : ni bonnet ni casque ni masque`)
			end
		end
		True(#CharacterRigs.HairStyles >= 6 and #CharacterRigs.HairStyles <= 12, "6 à 12 coiffures")
		True(listed[CharacterRigs.LeaHair] == true, "la coiffure de Léa est dans la liste")
		-- 17/12 : les coiffures récentes (layered) sont retirées en jeu et laissent le PNJ chauve.
		for _, style in CharacterRigs.HairStyles do
			True(style.id < CharacterRigs.MaxRigidHairId, `{style.name} : coiffure rigide (d'avant 2021)`)
		end
		for _, layered in { 7193452166, 7193450455, 9244150641 } do
			True(listed[layered] == nil, `{layered} : coiffure layered retirée de la liste`)
		end
		local looks: { [string]: CharacterRigs.Appearance } = {}
		for index, look in CharacterRigs.Appearances do
			looks[tostring(index)] = look
		end
		for key, look in CharacterRigs.Named do
			looks[`Named_{key}`] = look
		end
		local bald, used, total = 0, {} :: { [number]: boolean }, 0
		for key, look in looks do
			total += 1
			local hairs = 0
			for _, item in look.accessories do
				True(item.kind == "Hair" or item.kind == "Neck", `{key} : cheveux ou écharpe seulement`)
				if item.kind == "Hair" then
					hairs += 1
					used[item.id] = true
					True(listed[item.id] == true, `{key} : coiffure {item.id} hors de la liste`)
					Equal(item.id == CharacterRigs.LeaHair, key == "Named_Lea", `{key} : coiffure de Léa`)
				end
			end
			True(hairs <= 1, `{key} : une coiffure au plus`)
			if hairs == 0 then
				bald += 1
			end
		end
		True(bald <= 2, `{bald} PNJ chauves (2 au plus)`)
		local lea = CharacterRigs.Named.Lea
		assert(lea, "apparence nommée Lea")
		local leaHair = 0
		for _, item in lea.accessories do
			if item.kind == "Hair" then
				leaHair = item.id
			end
		end
		Equal(leaHair, CharacterRigs.LeaHair, "Léa : sa coiffure fixe")
		local styles = 0
		for _ in used do
			styles += 1
		end
		True(styles >= 6, `{styles} coiffures différentes portées (6 au moins)`)
		True(total >= 8)
	end)

	-- Play du 2026-12-10 : Marcel (la lettre de l'ouverture) était en blocs ; vrai R15 à l'allure de notaire.
	test("CharacterRigs : Marcel nommé, manteau marron, ni bonnet ni masque, hors de la foule", function()
		local marcel = CharacterRigs.Named.Marcel
		assert(marcel, "apparence nommée Marcel")
		Equal(marcel.jacket:ToHex():lower(), "6b4528", "manteau marron")
		-- Décision du créateur du 2026-12-17 : des cheveux pour tous les PNJ, toujours ni bonnet ni masque.
		for _, item in marcel.accessories do
			Equal(item.kind, "Hair", "ni bonnet ni masque : une coiffure seulement")
		end
		True(marcel.height >= 0.9 and marcel.height <= 1.05, "hauteur dans les bornes")
		True(marcel.width >= 0.7 and marcel.width <= 1, "largeur dans les bornes")
		for _, look in CharacterRigs.Appearances do
			True(look ~= marcel, "jamais tiré pour un visiteur")
		end
	end)

	test("CharacterRigs : apparence stable par visiteur, bien répartie", function()
		local count = #CharacterRigs.Appearances
		local seen: { [number]: number } = {}
		for id = 1, 800 do
			local a = R15Rules.AppearanceOf(id, count)
			True(a >= 1 and a <= count and a % 1 == 0, "dans 1..count")
			Equal(R15Rules.AppearanceOf(id, count), a, "stable")
			seen[a] = (seen[a] or 0) + 1
		end
		for a = 1, count do
			True((seen[a] or 0) >= 800 / count / 2, `apparence {a} assez tirée ({seen[a] or 0})`)
		end
		local same = 0
		for id = 1, 200 do
			if R15Rules.AppearanceOf(id, count) == R15Rules.AppearanceOf(id + 1, count) then
				same += 1
			end
		end
		True(same < 60, `voisins rarement identiques ({same} / 200)`)
		Equal(R15Rules.AppearanceOf(5, 0), 1, "aucune apparence : 1")
		Equal(R15Rules.AppearanceOf(0 / 0, 4) >= 1, true, "identifiant invalide")
	end)

	test("CharacterRigs : clés de pool R15", function()
		Equal(R15Rules.Key(3), "R15:3")
		Equal(R15Rules.ParseKey("R15:3"), 3)
		Equal(R15Rules.ParseKey("R15:0"), nil)
		Equal(R15Rules.ParseKey("R15:1.5"), nil)
		Equal(R15Rules.ParseKey("Characters/MET_NPC_Skier_A"), nil, "modèle P9 : pas une clé R15")
		Equal(R15Rules.ParseKey("Blocks"), nil)
		Equal(R15Rules.ParseKey(42), nil)
	end)

	test("CharacterRigs : clip selon ce que fait le visiteur", function()
		local base = { seated = false, onSkis = false, walking = false, gesture = nil, queued = false }
		local function with(patch: { [string]: any }): R15Rules.ClipState
			local state = table.clone(base) :: any
			for key, value in patch do
				state[key] = value
			end
			return state
		end
		Equal(R15Rules.Clip(with({})), "Idle")
		Equal(R15Rules.Clip(with({ walking = true })), "Walk")
		Equal(R15Rules.Clip(with({ walking = true, running = true })), "Run", "visiteur pressé")
		Equal(R15Rules.Clip(with({ running = true })), "Idle", "pas de course sans marcher")
		Equal(R15Rules.Clip(with({ onSkis = true, walking = true, running = true })), "Ski")
		Equal(R15Rules.Clip(with({ onSkis = true, walking = true })), "Ski", "sur les skis : glisse")
		Equal(R15Rules.Clip(with({ seated = true, onSkis = true })), "Sit", "assis sur le télésiège")
		Equal(R15Rules.Clip(with({ queued = true })), "Queue")
		Equal(R15Rules.Clip(with({ queued = true, gesture = "Wave" })), "Wave")
		Equal(R15Rules.Clip(with({ queued = true, gesture = "Rub" })), "Queue", "geste sans clip propre")
	end)

	test("CharacterRigs : repli d'un clip absent (Blender pas encore livré)", function()
		Equal(R15Rules.Resolve("Walk", { Walk = true, Idle = true }), "Walk")
		Equal(R15Rules.Resolve("Ski", { Idle = true }), "Idle", "glisse : attente en attendant Blender")
		Equal(R15Rules.Resolve("Queue", { Idle = true, Walk = true }), "Idle")
		Equal(R15Rules.Resolve("Sit", { Idle = true }), "Idle")
		Equal(R15Rules.Resolve("Walk", {}), nil, "aucune animation : pose de repos")
		Equal(R15Rules.Resolve("Run", { Walk = true, Idle = true }), "Walk", "course : marche en attendant Blender")
		for clip, id in CharacterRigs.Clips :: { [string]: number } do
			local known = {
				"Idle",
				"Walk",
				"Run",
				"Sit",
				"Ski",
				"Wave",
				"Queue",
				-- lot 2 (2026-12-10 soir)
				"FallGetUp",
				"TBarRide",
				"ColdRubHands",
				"DrinkCocoa",
				"TicketHandover",
			}
			True(table.find(known, clip) ~= nil, `clip connu {clip}`)
			True(id >= 0 and id % 1 == 0, `{clip} : identifiant numérique (0 = pas publié)`)
		end
	end)

	test("CharacterRigs : animation seulement près de la caméra, plafond respecté", function()
		local near = CharacterRigs.AnimateStuds - 1
		Equal(R15Rules.Animated(near, 0), true)
		Equal(R15Rules.Animated(CharacterRigs.AnimateStuds + 1, 0), false, "au loin : figé")
		Equal(R15Rules.Animated(near, CharacterRigs.MaxAnimated), false, "plafond atteint")
		Equal(R15Rules.Animated(near, CharacterRigs.MaxAnimated - 1), true)
		Equal(R15Rules.Animated(0 / 0, 0), false)
		Equal(R15Rules.Animated(-1, 0), false)
		True(CharacterRigs.MaxAnimated >= 1 and CharacterRigs.MaxAnimated <= 15, "≤ figurants visibles (D3)")
	end)

	test("CharacterRigs : les plus proches de la caméra sont animés (Play du 2026-12-10)", function()
		local max = CharacterRigs.MaxAnimated
		local few: { number } = {}
		for index = 1, max do
			table.insert(few, index * 5)
		end
		Equal(R15Rules.Cutoff(few), CharacterRigs.AnimateStuds, "assez de place : limite de distance seule")
		local many: { number } = {}
		for index = max + 6, 1, -1 do
			table.insert(many, index * 5) -- ordre décroissant : le tri compte
		end
		local cutoff = R15Rules.Cutoff(many)
		Equal(cutoff, max * 5, "les MaxAnimated plus proches")
		Equal(R15Rules.Animated(7, 0, cutoff), true, "à 7 studs : animé même s'il vient en dernier")
		Equal(R15Rules.Animated(cutoff + 1, 0, cutoff), false, "plus loin que les MaxAnimated plus proches : figé")
		Equal(R15Rules.Cutoff({ 0 / 0, -1, CharacterRigs.AnimateStuds + 5 }), CharacterRigs.AnimateStuds)
	end)

	test("CharacterRigs : animations par défaut fixes (plus de lecture du script Animate)", function()
		local defaults = CharacterRigs.DefaultClips :: { [string]: string }
		for _, clip in { "Idle", "Walk", "Sit", "Wave" } do
			True(string.match(defaults[clip] or "", "^rbxassetid://%d+$") ~= nil, `{clip} : identifiant publié`)
		end
		local available: { [string]: boolean } = {}
		for clip in defaults do
			available[clip] = true
		end
		for _, clip in { "Idle", "Walk", "Run", "Sit", "Ski", "Wave", "Queue" } do
			True(R15Rules.Resolve(clip :: any, available) ~= nil, `{clip} joue quelque chose sans Blender`)
		end
	end)

	test("CharacterRigs : assis sur le coussin, pas au-dessus", function()
		Near(R15Rules.SeatHeight(1, 1), 1.5, 1e-9)
		True(R15Rules.SeatHeight(1, 1) < 3, "bien plus bas que la racine debout")
		Equal(R15Rules.SeatHeight(0 / 0, 1), 1.3, "repli")
		Equal(R15Rules.SeatHeight(10, 1), 1.3, "valeur absurde : repli")
	end)

	test("CharacterRigs : visiteurs lointains simplifiés (DEC-117)", function()
		local d = CharacterRigs.DetailStuds
		Equal(R15Rules.Detail(d - 1, true), true)
		Equal(R15Rules.Detail(d + 1, true), false, "au loin : skis et accessoires cachés")
		Equal(R15Rules.Detail(d - 1, false), false, "hystérésis : pas de clignotement")
		Equal(R15Rules.Detail(d * CharacterRigs.DetailHysteresis - 1, false), true)
		True(CharacterRigs.AnimateStuds <= d and d <= CharacterRigs.HideStuds, "ordre des seuils")
	end)

	test("CharacterRigs : plus de visiteurs montrés quand la station grandit (DEC-117)", function()
		local previous = 0
		for skiers = 0, 60 do
			local visible = R15Rules.VisibleFor(skiers)
			True(visible >= previous, `jamais moins dans une station plus grande ({skiers})`)
			True(visible <= skiers and visible <= CharacterRigs.VisibleMax, `plafonds ({skiers})`)
			previous = visible
		end
		True(R15Rules.VisibleFor(40) >= 30, "objectif 30 à 40 visibles dans une grande station")
		True(R15Rules.VisibleFor(10) == 10, "petite station : tout le monde est montré")
		Equal(R15Rules.VisibleFor(0 / 0), 0)
		Equal(R15Rules.VisibleBudget(false, 15, 40), 15, "ancien système : budget D3 inchangé")
		Equal(R15Rules.VisibleCeiling(15), math.max(15, CharacterRigs.VisibleMax))
	end)

	test("figurants visibles : 15 au plus sur tous les appareils tactiles, PC et console inchangés", function()
		local economyMax = Economy.Visitors.MaxVisible
		Equal(economyMax, 15)
		local function shown(device: string, touchOnly: boolean, lowQuality: boolean, skiers: number): number
			local budget = R15Rules.VisibleBudget(true, economyMax, skiers)
			local view = { device = device, touchOnly = touchOnly, lowQuality = lowQuality }
			return R15Rules.TouchBudget(budget, view, economyMax, 10)
		end
		for skiers = 0, 80 do
			True(shown("Touch", true, false, skiers) <= 15, `téléphone ({skiers})`)
			True(shown("Gamepad", true, false, skiers) <= 15, `téléphone avec manette ({skiers})`)
			True(shown("Touch", false, false, skiers) <= 15, `PC à écran tactile, au doigt ({skiers})`)
			True(shown("Touch", true, true, skiers) <= 10, `téléphone en qualité basse ({skiers})`)
			Equal(shown("Gamepad", false, false, skiers), R15Rules.VisibleFor(skiers), "PS5 inchangée")
			Equal(shown("KeyboardMouse", false, false, skiers), R15Rules.VisibleFor(skiers), "PC inchangé")
		end
		Equal(shown("Touch", true, false, 6), 6, "petite station : tout le monde est montré")
	end)

	test("CharacterRigs : animations Blender de l'Art (identifiants numériques, course)", function()
		Equal(R15Rules.ClipAsset(0), nil, "0 : pas publiée")
		Equal(R15Rules.ClipAsset(123456789), "rbxassetid://123456789")
		Equal(R15Rules.ClipAsset(1.5), nil)
		Equal(R15Rules.ClipAsset(0 / 0), nil)
		Equal(R15Rules.ClipAsset("12"), nil)
		Near(R15Rules.RunSpeed(CharacterRigs.RunClipSpeed), 1, 1e-9)
		Equal(R15Rules.RunSpeed(1000), 1.5)
		Equal(R15Rules.RunSpeed(0 / 0), 1)
		True(CharacterRigs.RunSpeedMin > CharacterRigs.WalkClipSpeed, "on court plus vite qu'on ne marche")
	end)

	test("CharacterRigs : vitesse du clip de marche bornée", function()
		Near(R15Rules.WalkSpeed(CharacterRigs.WalkClipSpeed), 1, 1e-9)
		Equal(R15Rules.WalkSpeed(0.1), 0.5)
		Equal(R15Rules.WalkSpeed(1000), 1.6)
		Equal(R15Rules.WalkSpeed(0 / 0), 1)
	end)
	test(
		"têtes R15 (Play du 2026-12-10 : blanches en bloc, sans visage) : peau, visage, couleurs par pièce",
		function()
			Equal(R15Paint.RoleOf("Head"), "skin")
			Equal(R15Paint.RoleOf("RightHand"), "jacket", "les mains suivent les bras (Config)")
			Equal(R15Paint.RoleOf("LowerTorso"), "jacket")
			Equal(R15Paint.RoleOf("LeftFoot"), "pants")
			Nil(R15Paint.RoleOf("HumanoidRootPart"), "racine invisible : jamais peinte")
			Nil(R15Paint.RoleOf("Handle"))
			local look = CharacterRigs.Named.Marcel
			local model = Instance.new("Model")
			local function part(name: string, class: string?, parent: Instance?): BasePart
				local p = Instance.new((class or "Part") :: any) :: BasePart
				p.Name = name
				p.Color = Color3.new(1, 1, 1)
				p.Parent = parent or model
				return p
			end
			local head = part("Head")
			local torso = part("UpperTorso")
			local foot = part("LeftFoot")
			local root = part("HumanoidRootPart")
			local accessory = Instance.new("Accessory")
			accessory.Parent = model
			local handle = part("Head", nil, accessory) -- accessoire au nom piège : jamais repeint
			local painted = R15Paint.Apply(model, look, CharacterRigs.FaceTexture)
			Equal(painted, 3)
			Equal(head.Color, look.skin, "tête couleur de peau, plus blanche")
			Equal(torso.Color, look.jacket)
			Equal(foot.Color, look.pants)
			Equal(root.Color, Color3.new(1, 1, 1))
			Equal(handle.Color, Color3.new(1, 1, 1))
			local mesh = head:FindFirstChildWhichIsA("SpecialMesh")
			True(mesh ~= nil and (mesh :: SpecialMesh).MeshType == Enum.MeshType.Head, "bloc -> forme de tête")
			local face = head:FindFirstChildOfClass("Decal")
			True(face ~= nil, "visage par défaut posé")
			Equal((face :: Decal).Face, Enum.NormalId.Front)
			Equal((face :: Decal).Texture, CharacterRigs.FaceTexture)
			-- 2e passage (client après le serveur) : rien n'est doublé.
			R15Paint.Apply(model, look, CharacterRigs.FaceTexture)
			local decals, meshes = 0, 0
			for _, child in head:GetChildren() do
				decals += if child:IsA("Decal") then 1 else 0
				meshes += if child:IsA("SpecialMesh") then 1 else 0
			end
			Equal(decals, 1)
			Equal(meshes, 1)
			-- Tête maillée texturée (tête « dynamique ») : texture retirée pour que la peau s'applique, visage posé.
			local textured = Instance.new("Model")
			local meshHead = Instance.new("MeshPart")
			meshHead.Name = "Head"
			meshHead.TextureID = "rbxassetid://1"
			meshHead.Parent = textured
			pcall(function() -- création permise aux scripts ; sinon le cas est simplement sauté
				local surface = Instance.new("SurfaceAppearance")
				surface.Parent = meshHead
			end)
			R15Paint.Apply(textured, look, CharacterRigs.FaceTexture)
			Equal(meshHead.TextureID, "")
			Nil(meshHead:FindFirstChildOfClass("SurfaceAppearance"))
			True(meshHead:FindFirstChildOfClass("Decal") ~= nil)
			Nil(meshHead:FindFirstChildWhichIsA("SpecialMesh"), "une tête maillée garde son maillage")
			model:Destroy()
			textured:Destroy()
		end
	)

	test("DEC-115 (2026-12-10) : tous les PNJ en personnages Roblox (gabarits nommés, clips, budget)", function()
		for _, key in { "Lea", "Lina", "Inspector", "Instructor", "Child", "Patrol", "Staff", "Marcel" } do
			True(CharacterRigs.Named[key] ~= nil, `gabarit nommé {key}`)
		end
		for _, key in CharacterRigs.NamedFirst do
			True(CharacterRigs.Named[key] ~= nil, `NamedFirst : {key}`)
		end
		local child = CharacterRigs.Named.Child
		True(child.scale ~= nil and child.scale < 1 and child.scale >= 0.5, "enfant : plus petit")
		for key, look in CharacterRigs.Named do
			local scale = look.scale
			True(scale == nil or (scale >= 0.5 and scale <= 1.2), `{key} : échelle`)
		end
		-- Couleurs : veste remplacée par copie, peau et pantalon de la fiche.
		local red = Color3.fromRGB(200, 40, 46)
		local lea = R15Rules.NamedLook("Lea", red)
		assert(lea, "Léa")
		True(lea.jacket == red and lea.skin == CharacterRigs.Named.Lea.skin)
		local plain = R15Rules.NamedLook("Lea")
		assert(plain, "Léa sans veste")
		True(plain.jacket == CharacterRigs.Named.Lea.jacket)
		Nil(R15Rules.NamedLook("Nope"))
		-- Clip du figurant posé par le serveur (attribut lu avec méfiance).
		Equal(R15Rules.NpcClip("Sit"), "Sit")
		Equal(R15Rules.NpcClip("Walk"), "Walk")
		Equal(R15Rules.NpcClip("Dance"), "Idle")
		Equal(R15Rules.NpcClip(nil), "Idle")
		Equal(R15Rules.NpcClip(42), "Idle")
		True(type(R15Rules.NpcTag) == "string" and R15Rules.NpcTag ~= "")
		-- Même distance d'animation que les visiteurs ; jamais avec « réduire les mouvements ».
		Equal(R15Rules.NpcAnimated(10, false), true)
		Equal(R15Rules.NpcAnimated(CharacterRigs.AnimateStuds + 1, false), false)
		Equal(R15Rules.NpcAnimated(10, true), false)
		Equal(R15Rules.NpcAnimated(0 / 0, false), false)
		Equal(R15Rules.NpcAnimated(-1, false), false)
	end)
end
