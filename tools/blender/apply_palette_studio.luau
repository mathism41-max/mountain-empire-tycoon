--!strict
-- apply_palette_studio.luau : GÉNÉRÉ par tools/blender/build_assets.py depuis met_kit.PALETTE (ne pas éditer à la main).
-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.
-- Usage (le propriétaire, dans MET_Sandbox) : sélectionner le ou les Models importés par le 3D Importer, puis coller ce
-- fichier dans la barre de commande de Studio et valider. Chaque MeshPart nommée <Modèle>_<Clé> reçoit Material, Color,
-- Anchored, CanTouch = false, CanCollide et CollisionFidelity. Annulable par Ctrl+Z (un seul pas d'historique).
-- Statut : généré, NON exécuté dans Studio à ce jour.
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

type Entry = { material: string, color: string, collide: boolean }
local PALETTE: { [string]: Entry } = {
	Snow = { material = "Snow", color = "F4F7FB", collide = false }, -- neige au soleil : toits, chapeaux de neige
	SnowShade = { material = "Snow", color = "C9D6EA", collide = false }, -- neige a l'ombre, congeres
	WoodDark = { material = "WoodPlanks", color = "6B4528", collide = true }, -- bardage de chalet
	WoodLight = { material = "Wood", color = "8A5A34", collide = true }, -- balcons, cadres, mobilier
	Timber = { material = "Wood", color = "4A3020", collide = true }, -- poutres, portes, poteaux sombres
	Bark = { material = "Wood", color = "4A3222", collide = true }, -- troncs, souches, buches
	Stone = { material = "Cobblestone", color = "8C8C88", collide = true }, -- soubassements, cheminees
	Plaster = { material = "Plaster", color = "ECE6DA", collide = true }, -- enduit blanc casse : chapelle, murs crepis
	Concrete = { material = "Concrete", color = "9A9A96", collide = true }, -- socles de pylones et de gares
	Roof = { material = "Slate", color = "3B3F46", collide = true }, -- rives et sous-faces de toit
	Glass = { material = "SmoothPlastic", color = "FFB65C", collide = false }, -- fenetres eclairees (Neon la nuit)
	GlassDark = { material = "Glass", color = "2B3A4F", collide = false }, -- vitrages eteints
	Light = { material = "Neon", color = "FFB65C", collide = false }, -- ampoules, bandeaux lumineux
	Steel = { material = "Metal", color = "8E959C", collide = true }, -- pylones, charpentes de gare (gris acier)
	Iron = { material = "Metal", color = "2A2D33", collide = true }, -- fer forge, poulies, quincaillerie
	Rubber = { material = "Rubber", color = "1C1C1E", collide = true }, -- pneus, galets de poulie
	Red = { material = "SmoothPlastic", color = "C8282E", collide = true }, -- rouge signaletique : filets, secours, enseignes
	Yellow = { material = "SmoothPlastic", color = "F2C230", collide = true }, -- canon a neige, signalisation
	Orange = { material = "SmoothPlastic", color = "E8772E", collide = true }, -- filets a neige, carotte
	White = { material = "SmoothPlastic", color = "F2F2EE", collide = false }, -- pictogrammes, bandes
	Accent = { material = "SmoothPlastic", color = "2F6FD6", collide = false }, -- couleur de la piste, posee par le code
	PisteGreen = { material = "SmoothPlastic", color = "2FA84F", collide = true }, -- panneau piste verte
	PisteBlue = { material = "SmoothPlastic", color = "2F6FD6", collide = true }, -- panneau piste bleue
	PisteRed = { material = "SmoothPlastic", color = "D63A3A", collide = true }, -- panneau piste rouge
	PisteBlack = { material = "SmoothPlastic", color = "1A1A1A", collide = true }, -- panneau piste noire
	Fabric = { material = "Fabric", color = "C8282E", collide = false }, -- toiles rouges : parasols, drapeaux, banderoles
	FabricCream = { material = "Fabric", color = "EDE3CF", collide = false }, -- toiles claires : transats, banderoles
	Fir = { material = "Grass", color = "1F3B2D", collide = false }, -- aiguilles de sapin
	Rock = { material = "Rock", color = "7A7D84", collide = true }, -- rochers, falaises proches
	RockFar = { material = "SmoothPlastic", color = "4E596B", collide = false }, -- roche lointaine (ardoise bleutee, DEC-046)
	SnowFar = { material = "SmoothPlastic", color = "DCE6F3", collide = false }, -- neige lointaine
	Ring = { material = "Neon", color = "6EE09A", collide = false }, -- anneau d'etat des plaques d'achat (couleur posee par le code)
	Cage = { material = "Metal", color = "2A2D33", collide = false }, -- cage de lanterne (fer, sans collision)
	Glow = { material = "Neon", color = "6FD0FF", collide = false }, -- Lueur de la charte : empreintes et fleche de guidage
	Night = { material = "SmoothPlastic", color = "1B2A4E", collide = false }, -- contour Nuit des empreintes (transparence 0,4 posee par le code)
	Paper = { material = "SmoothPlastic", color = "EDE3CF", collide = false }, -- papier creme du plan d'Emile (plaque d'emplacement)
	Pencil = { material = "SmoothPlastic", color = "4A4F57", collide = false }, -- traits de crayon (graphite) sur le plan d'Emile
	Skin = { material = "SmoothPlastic", color = "DEB296", collide = false }, -- peau des personnages (visage, oreilles, nez)
	Hair = { material = "SmoothPlastic", color = "D2CFC8", collide = false }, -- cheveux, sourcils et moustache blancs des anciens
	HairGrey = { material = "SmoothPlastic", color = "8F8B84", collide = false }, -- cheveux gris vus de dos (Emile, Marcel)
	WoolCharcoal = { material = "Fabric", color = "3A3A40", collide = false }, -- laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel
	WoolBrown = { material = "Fabric", color = "6B4528", collide = false }, -- gros manteau de laine brun de Marcel
	WoolNavy = { material = "Fabric", color = "2B3A55", collide = false }, -- laine bleu marine : bonnet et pantalon d'Emile
	Leather = { material = "Leather", color = "3B2A20", collide = false }, -- cuir sombre : bottes, gants, ceinture, boutons, carnet
	PaintFir = { material = "Wood", color = "3C6B4E", collide = false }, -- peinture vert sapin des objets d'epoque d'Emile (telesiege 1962)
	Rust = { material = "CorrodedMetal", color = "8B4A2B", collide = false }, -- fer rouille : pince et suspente du vieux siege
	SnowPack = { material = "Snow", color = "EEF3FA", collide = true }, -- neige damee SOLIDE : butte de la piste de luge (on marche dessus)
	Wine = { material = "SmoothPlastic", color = "5A1A26", collide = false }, -- vin chaud dans le chaudron
	Jacket = { material = "Fabric", color = "2F6FD6", collide = false }, -- veste des visiteurs (couleur posee par le code)
	Helmet = { material = "SmoothPlastic", color = "F2F2EE", collide = false }, -- casque des visiteurs (couleur posee par le code)
	Beanie = { material = "Fabric", color = "C8282E", collide = false }, -- bonnet et echarpe tricotes des visiteurs (couleur posee par le code)
	Gear = { material = "Fabric", color = "2B2D33", collide = false }, -- pantalon de ski, chaussures, gants, sangles, sac (sombre)
	Lens = { material = "SmoothPlastic", color = "2E3F66", collide = false }, -- ecran du masque de ski (bleu nuit reflechissant)
	SkiBase = { material = "SmoothPlastic", color = "1B2A4E", collide = false }, -- skis et fixations (couleur posee par le code)
	DownNight = { material = "Fabric", color = "1B2A4E", collide = false }, -- doudoune Nuit de Lea (accueil)
	HairBrown = { material = "SmoothPlastic", color = "5B3A29", collide = false }, -- cheveux chatains (Lea)
	FabricBlue = { material = "Fabric", color = "2F6FD6", collide = false }, -- fanions en toile bleus (version 3)
	FabricGreen = { material = "Fabric", color = "2FA84F", collide = false }, -- fanions en toile verts (version 3)
	Anchor = { material = "SmoothPlastic", color = "F4F7FB", collide = false }, -- repere d'origine invisible du grand chalet (boite commune des blocs)
	Cream = { material = "SmoothPlastic", color = "E6DCC3", collide = true }, -- peinture creme des voitures du petit train (village)
}

-- Modèles sans aucune collision (décor fin, horizon) et fidélité de collision par famille (Box sinon).
local NO_COLLIDE: { [string]: boolean } = {
	MET_Lift_TBar_Extended = true,
	MET_Lift_TBar_Retracted = true,
	MET_Sign_Marker_A = true,
	MET_Sign_Pennant_A = true,
	MET_Sign_SlalomGate_A = true,
	MET_Sign_Stakes_A = true,
	MET_Horizon_Peak_A = true,
	MET_Horizon_Peak_B = true,
	MET_Horizon_Peak_C = true,
	MET_Horizon_Curtain_A = true,
	MET_Horizon_Curtain_B = true,
	MET_Horizon_Peak_D = true,
	MET_Horizon_Peak_E = true,
	MET_Horizon_FarRange_A = true,
	MET_Horizon_FarRange_B = true,
	MET_Pad_Footprint_A = true,
	MET_Pad_GuideArrow_A = true,
	MET_Char_Helmet_A = true,
	MET_Char_Goggles_A = true,
	MET_Char_Beanie_A = true,
	MET_Char_Emile_A = true,
	MET_Char_Marcel_A = true,
	MET_Lift_ChairSeat_A = true,
	MET_NPC_Skier_A = true,
	MET_NPC_Child_A = true,
	MET_NPC_Tourist_A = true,
	MET_NPC_Expert_A = true,
	MET_Char_Lea_A = true,
	MET_NPC_Instructor_A = true,
	MET_NPC_Inspector_A = true,
	MET_SummitChalet_01_Foundation = true, -- grand chalet : collisions par Parts simples (finish_summit_chalet_studio.luau)
	MET_SummitChalet_02_Frame = true, -- grand chalet : collisions par Parts simples (finish_summit_chalet_studio.luau)
	MET_SummitChalet_03_Ground = true, -- grand chalet : collisions par Parts simples (finish_summit_chalet_studio.luau)
}
local FIDELITY: { [string]: Enum.CollisionFidelity } = {
	MET_Building_Rental_L1 = Enum.CollisionFidelity.Default,
	MET_Building_Rental_L2 = Enum.CollisionFidelity.Default,
	MET_Building_Cafe_L1 = Enum.CollisionFidelity.Default,
	MET_Building_Cafe_L2 = Enum.CollisionFidelity.Default,
	MET_Building_TicketBooth_A = Enum.CollisionFidelity.Default,
	MET_Lift_StationBottom_A = Enum.CollisionFidelity.Default,
	MET_Lift_StationTop_A = Enum.CollisionFidelity.Default,
	MET_Lift_Pylon_A = Enum.CollisionFidelity.Default,
	MET_Nature_Rock_A = Enum.CollisionFidelity.Hull,
	MET_Nature_Rock_B = Enum.CollisionFidelity.Hull,
	MET_Nature_Rock_C = Enum.CollisionFidelity.Hull,
	MET_Nature_Rock_D = Enum.CollisionFidelity.Hull,
	MET_Nature_Rock_E = Enum.CollisionFidelity.Hull,
	MET_Nature_Stump_A = Enum.CollisionFidelity.Hull,
	MET_Nature_Stump_B = Enum.CollisionFidelity.Hull,
	MET_Building_PatrolHut_A = Enum.CollisionFidelity.Default,
	MET_Equip_SnowCannon_A = Enum.CollisionFidelity.Default,
	MET_Nature_Cliff_A = Enum.CollisionFidelity.Default,
	MET_Nature_Cliff_B = Enum.CollisionFidelity.Default,
	MET_Lift_QueueBarrier_A = Enum.CollisionFidelity.Default,
	MET_Lift_QueueGate_A = Enum.CollisionFidelity.Default,
	MET_Lift_QueueMat_A = Enum.CollisionFidelity.Default,
	MET_Lift_PylonPad_A = Enum.CollisionFidelity.Default,
	MET_Equip_WeatherStation_A = Enum.CollisionFidelity.Default,
	MET_Landmark_Cairn_A = Enum.CollisionFidelity.Default,
	MET_Landmark_Watchtower_A = Enum.CollisionFidelity.Default,
	MET_Landmark_Chapel_A = Enum.CollisionFidelity.Default,
	MET_Landmark_WelcomeArch_A = Enum.CollisionFidelity.Default,
	MET_Pad_Small = Enum.CollisionFidelity.Default,
	MET_Pad_Work = Enum.CollisionFidelity.Default,
	MET_Pad_Spot_A = Enum.CollisionFidelity.Default,
	MET_Bld_PhotoSpot_A = Enum.CollisionFidelity.Default,
	MET_Bld_SkiLockers_A = Enum.CollisionFidelity.Default,
	MET_Bld_SledRun_A = Enum.CollisionFidelity.Default,
	MET_Bld_MulledWine_A = Enum.CollisionFidelity.Default,
	MET_Bld_PhotoSpot_A_Look2 = Enum.CollisionFidelity.Default,
	MET_Bld_SkiLockers_A_Look2 = Enum.CollisionFidelity.Default,
	MET_Bld_SledRun_A_Look2 = Enum.CollisionFidelity.Default,
	MET_Bld_MulledWine_A_Look2 = Enum.CollisionFidelity.Default,
	MET_Building_GroomerGarage_A = Enum.CollisionFidelity.Default,
	MET_Building_GroomerGarage_A_Look2 = Enum.CollisionFidelity.Default,
}

-- Matière lue par son nom (repli SmoothPlastic si une matière n'existe pas dans cette version de Studio).
local function materialOf(name: string): Enum.Material
	local ok, value = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and value then value else Enum.Material.SmoothPlastic
end

local recording = ChangeHistoryService:TryBeginRecording("MET : palette du kit")
local done, unknown = 0, {} :: { string }
for _, root in Selection:Get() do
	local parts = root:GetDescendants()
	table.insert(parts, root)
	for _, inst in parts do
		if inst:IsA("MeshPart") then
			local model, key = string.match(inst.Name, "^(.+)_(%a+)$")
			local entry = if key then PALETTE[key] else nil
			if entry and model then
				inst.Material = materialOf(entry.material)
				inst.Color = Color3.fromHex(entry.color)
				inst.Anchored = true
				inst.CanTouch = false
				local collide = entry.collide and not NO_COLLIDE[model]
				inst.CanCollide = collide
				inst.CanQuery = collide
				if collide then
					inst.CollisionFidelity = FIDELITY[model] or Enum.CollisionFidelity.Box
				end
				done += 1
			else
				table.insert(unknown, inst:GetFullName())
			end
		elseif inst:IsA("BasePart") then
			inst.Anchored = true
		end
	end
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Palette appliquée à {done} MeshPart(s) ; sans clé reconnue : {#unknown}`)
for _, name in unknown do
	warn(`[MET] Clé de palette inconnue : {name}`)
end
