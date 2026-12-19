--!strict
-- RepairLift (Config) : réparation du téléski de la « nouvelle boucle du début » (Features.HandsOnStart, storyboard du 18/12, DEC-192) : geste en 3 appuis « clic, clic, CLAC », cadres de caméra, recul sur le téléski qui repart, décor abîmé « HeritageRuin », sons. Interrupteur éteint : rien de tout cela n'est lu. Propriétaire : lead-luau-developer.
--
-- Repère des cadres (View) : celui du kit du téléski (Utilities/HeritageLiftRules), en STUDS depuis le pied de la gare
-- aval : X = à droite vu depuis l'aval, Y = hauteur, Z NÉGATIF = vers l'aval (côté du joueur), positif = vers le haut de
-- la ligne. Tête du boulon : (0 ; 4,37 ; -3,55).
-- Réglage à l'œil en Studio : MET_Debug « RepairView » (Services/RepairLiftService), valeurs à recopier ici.

export type View = {
	CloseX: number, -- gros plan : place de la caméra
	CloseY: number,
	CloseZ: number,
	CloseLookX: number, -- point regardé
	CloseLookY: number,
	CloseLookZ: number,
	CloseFov: number, -- champ (degrés)
	BackX: number, -- fin du recul : place de la caméra
	BackY: number,
	BackZ: number,
	BackLookX: number,
	BackLookY: number,
	BackLookZ: number,
	BackFov: number,
	ToolScale: number, -- taille du gant et de la clé dans le gros plan (1 = clé de l'ouverture)
}

-- Son d'un temps fort : id VIDE = emplacement libre (les petits sons de UI/Feedback jouent à la place).
export type SoundSlot = { id: string, volume: number }

local Config = {
	TaskVerb = "Resserrer", -- tâche facultative du boulon (Config/StartGoals)
	Verb = "Serrer", -- seul texte de la bulle (storyboard : aucun autre texte, ni flèche, ni barre)

	Clicks = 3,
	ClickSeconds = 0.6, -- animation d'un appui : les appuis en trop sont ignorés pendant ce temps
	OfferStuds = 8, -- la bulle apparaît à 2 ou 3 pas du boulon (à plat)
	OfferLeaveStuds = 10.5, -- et ne disparaît qu'un peu plus loin (pas de clignotement)
	ReplySeconds = 2, -- sans réponse du serveur : caméra rendue, la bulle revient
	IdleSeconds = 12, -- sans appui au milieu du geste : la caméra est rendue toute seule
	CooldownSeconds = 0.6, -- après une sortie ou un refus, avant de reproposer la bulle

	CameraInSeconds = 0.35,
	HoldAfterClacSeconds = 0.3, -- le coup sec reste à l'image avant le recul
	RecoilSeconds = 2,
	CameraOutSeconds = 0.55, -- retour dans le dos du joueur

	ShakePixels = 2.5, -- petit choc de caméra du CLAC (hauteur d'écran de 1080)
	ShakeSeconds = 0.22,

	View = table.freeze({
		CloseX = 1.3,
		CloseY = 5.75,
		CloseZ = -6.1,
		CloseLookX = 0,
		CloseLookY = 4.95,
		CloseLookZ = -3.55,
		CloseFov = 46,
		BackX = 4.5,
		BackY = 8.5,
		BackZ = -23,
		BackLookX = 1.5,
		BackLookY = 6.5,
		BackLookZ = 20,
		BackFov = 62,
		ToolScale = 1,
	}) :: View,

	-- Recul : le moteur démarre en douceur, les lampes s'allument une à une pendant les 2 s.
	SpinUpSeconds = 1.2,
	LineSpeedStuds = 5, -- vitesse du câble (perches) ; la poulie tourne à la même vitesse au bord
	MotionStuds = 220, -- au-delà de cette distance de la caméra, rien ne bouge (performance)
	LampFirstDelay = 0.35,
	LampLast = 1.7, -- dernière lampe allumée avant la fin du recul

	-- Décor abîmé (Model « HeritageRuin »), visible tant que la réparation attend.
	Ruin = table.freeze({
		RustColor = Color3.fromHex("7A4A2E"),
		RustShare = 0.55, -- part de rouille dans la couleur des pylônes, perches et gare du haut
		LampColor = Color3.fromHex("2B2D30"), -- lampe éteinte
		KeepHangerEvery = 2, -- une perche sur deux est restée accrochée
		HangerTiltMin = 10, -- degrés
		HangerTiltMax = 26,
		SagUp = 2.2, -- affaissement du câble des perches au milieu d'une portée (studs)
		SagDown = 4.5, -- affaissement de l'autre câble
		SagSegments = 5,
	}),

	-- 5 emplacements de sons (candidats ElevenLabs à juger par le créateur, assets/audio/candidats/boulon-elevenlabs).
	-- Aucun son de la bibliothèque Roblox ; id vide = les retours actuels de UI/Feedback.
	Sounds = {
		Grincement1 = { id = "rbxassetid://71552438146923", volume = 0.8 },
		Grincement2 = { id = "rbxassetid://85895041490035", volume = 0.85 },
		Clac = { id = "rbxassetid://80278052211401", volume = 1 },
		Moteur = { id = "rbxassetid://129453207485953", volume = 0.8 }, -- version B choisie par le créateur (19/12) ; joué une fois, au début du recul
		Lampes = { id = "rbxassetid://136985592260452", volume = 0.8 }, -- joué une fois, avec la 1re lampe
	} :: { [string]: SoundSlot },
}

for _, slot in Config.Sounds do
	table.freeze(slot)
end
table.freeze(Config.Sounds)

assert(Config.Clicks == 3, "[Config.RepairLift] le geste compte 3 appuis")
assert(Config.OfferLeaveStuds > Config.OfferStuds, "[Config.RepairLift] OfferLeaveStuds doit dépasser OfferStuds")
assert(Config.LampLast <= Config.RecoilSeconds, "[Config.RepairLift] les lampes finissent pendant le recul")

return table.freeze(Config)
