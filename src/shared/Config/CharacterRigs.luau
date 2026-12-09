--!strict
-- CharacterRigs (Config) : personnages Roblox R15 (DEC-115) : réglage des visiteurs (R15 ou ancien système), apparences des gabarits (couleurs du corps et proportions, pièces de corps gratuites de Roblox, aucun vêtement : DEC-100), animations (Blender plus tard, sinon celles par défaut de Roblox), budget d'animation par distance. Propriétaire : lead-luau-developer.
--
-- Gabarits : construits par le SERVEUR au démarrage (Services/CharacterRigService, Players:
-- CreateHumanoidModelFromDescriptionAsync, rig R15) dans ReplicatedStorage.<TemplateFolder>, répliqués UNE fois ; chaque
-- client en fait des copies locales (Characters/R15Rig : pool, AnimationController + Animator, aucune réplication).
-- Plan : docs/reports/plan-personnages-r15-2026-12-10.md.

export type RigMode = "R15" | "Legacy"

-- Une apparence = un gabarit. Couleurs du corps (BodyColors de la HumanoidDescription) : peau = tête ; « veste » =
-- torse et bras (les mains R15 font partie des bras pour les couleurs) ; jambes = pantalon. Couleurs CUITES dans le
-- gabarit : aucune recoloration à chaque visiteur (la doc Roblox conseille d'éviter les changements de propriétés sur
-- un avatar déjà créé : reconstruction des FastClusters).
-- Proportions : échelles de la HumanoidDescription (bornes de Roblox : Height 0,9..1,05 ; Width 0,7..1 ; Head 0,95..1 ;
-- BodyType 0..1 ; Proportion 0..1). Pièces de corps : identifiants de pièces GRATUITES du catalogue (0 = pièce par défaut
-- de Roblox) ; AUCUN vêtement (Shirt, Pants, accessoires de vêtement) sans accord du créateur (DEC-100).
export type Appearance = {
	skin: Color3, -- tête
	jacket: Color3, -- torse et bras
	pants: Color3, -- jambes
	height: number,
	width: number,
	bodyType: number,
	proportion: number,
	head: number, -- identifiant de pièce (0 = tête par défaut)
	torso: number,
	leftArm: number,
	rightArm: number,
	leftLeg: number,
	rightLeg: number,
}

-- Clips des personnages (clé -> identifiant d'animation publiée). "" = pas encore d'animation Blender : repli sur
-- l'animation par défaut de Roblox lue dans le script Animate du personnage du joueur (même clé), puis sur Idle.
export type ClipKey = "Idle" | "Walk" | "Sit" | "Ski" | "Wave" | "Queue"

export type CharacterRigsConfig = {
	VisitorRigs: RigMode,
	TemplateFolder: string, -- ReplicatedStorage.<TemplateFolder>.R15_<i>
	Appearances: { Appearance },
	Clips: { [string]: string },
	-- Repli de chaque clip quand il n'a ni animation Blender ni animation par défaut.
	ClipFallback: { [string]: string },
	FaceTexture: string, -- visage par défaut du moteur, posé si le gabarit n'en a pas
	AnimateStuds: number, -- au-delà : plus d'animation (pose figée), figurant toujours montré
	MaxAnimated: number, -- figurants animés en même temps au plus (les plus prioritaires : ordre de VisitorRules)
	WalkClipSpeed: number, -- studs/s pour lesquels le clip Walk joue à vitesse 1
	SkiThickness: number, -- studs : hauteur des skis sous les pieds
	SkiSize: Vector3,
	SkiColors: { Color3 },
}

local Config: CharacterRigsConfig = {
	-- DEC-115 : vrais personnages R15. "Legacy" = ancien système (modèles P9 soudés, blocs en secours).
	VisitorRigs = "R15",
	TemplateFolder = "MET_RigTemplates",
	-- 8 apparences (gabarits). PROVISOIRES : à valider en Play par le Studio Director et l'Art (DEC-115 : pièces de corps
	-- gratuites de Roblox ou les nôtres ; identifiants à choisir dans le catalogue, 0 en attendant).
	Appearances = {
		{
			skin = Color3.fromHex("EAC09E"),
			jacket = Color3.fromHex("C8282E"),
			pants = Color3.fromHex("2A2F3A"),
			height = 1,
			width = 0.95,
			bodyType = 0.3,
			proportion = 0.2,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("C68E64"),
			jacket = Color3.fromHex("1F6FB2"),
			pants = Color3.fromHex("33363D"),
			height = 1.03,
			width = 1,
			bodyType = 0.4,
			proportion = 0.3,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("F3D2B7"),
			jacket = Color3.fromHex("E8B840"),
			pants = Color3.fromHex("1B2A4E"),
			height = 0.95,
			width = 0.85,
			bodyType = 0.2,
			proportion = 0.5,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("8D5A3B"),
			jacket = Color3.fromHex("2F6B2A"),
			pants = Color3.fromHex("3B3F46"),
			height = 1.05,
			width = 1,
			bodyType = 0.5,
			proportion = 0.1,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("E0B08C"),
			jacket = Color3.fromHex("7C3E8C"),
			pants = Color3.fromHex("2A2F3A"),
			height = 0.97,
			width = 0.9,
			bodyType = 0.25,
			proportion = 0.6,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("5E3A26"),
			jacket = Color3.fromHex("E8772E"),
			pants = Color3.fromHex("1B2A4E"),
			height = 1.02,
			width = 0.95,
			bodyType = 0.35,
			proportion = 0.4,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("F1C9A5"),
			jacket = Color3.fromHex("F2F2EE"),
			pants = Color3.fromHex("C8282E"),
			height = 0.92,
			width = 0.8,
			bodyType = 0.1,
			proportion = 0.7,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
		{
			skin = Color3.fromHex("B97A56"),
			jacket = Color3.fromHex("245A86"),
			pants = Color3.fromHex("6E4326"),
			height = 1,
			width = 1,
			bodyType = 0.45,
			proportion = 0.25,
			head = 0,
			torso = 0,
			leftArm = 0,
			rightArm = 0,
			leftLeg = 0,
			rightLeg = 0,
		},
	},
	-- Animations Blender publiées (DEC-115) : à remplir par l'Art ("rbxassetid://..."). Vides : défauts de Roblox.
	Clips = {
		Idle = "",
		Walk = "",
		Sit = "",
		Ski = "", -- position de glisse (pas d'équivalent par défaut : Idle en attendant)
		Wave = "",
		Queue = "", -- piétinement dans la file (Idle en attendant)
	},
	ClipFallback = {
		Ski = "Idle",
		Queue = "Idle",
		Wave = "Idle",
	},
	FaceTexture = "rbxasset://textures/face.png",
	AnimateStuds = 140,
	MaxAnimated = 12,
	WalkClipSpeed = 8,
	SkiThickness = 0.15,
	SkiSize = Vector3.new(0.35, 0.12, 5.2),
	SkiColors = { Color3.fromHex("1B2A4E"), Color3.fromHex("C8282E"), Color3.fromHex("F2F2EE") },
}

-- `any` : parcours générique d'une table de configuration imbriquée.
local function deepFreeze(value: any)
	if typeof(value) == "table" and not table.isfrozen(value) then
		for _, item in value do
			deepFreeze(item)
		end
		table.freeze(value)
	end
end
deepFreeze(Config)

return Config
