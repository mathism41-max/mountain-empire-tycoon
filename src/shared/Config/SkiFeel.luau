--!strict
-- SkiFeel (Config) : réglages des sensations du ski du joueur (DEC-094) : animations, rotation lissée du corps, inclinaison dans les virages, genoux fléchis, saut, gerbe de neige et traces. Propriétaire : lead-luau-developer.
--
-- Lu par Utilities/SkiFeelRules (règles pures), Controllers/SkiController (rotation du corps, saut), Controllers/
-- SkiFeelController (animations, pose procédurale, effets) et Services/SkiService (contrôle serveur de la hauteur des
-- sauts). Valeurs PROPOSÉES par le Lead (réglages de sensation, réversibles), à valider en Play. Unités : studs,
-- secondes, radians (math.rad), studs/s.
-- Animations : générées et publiées le 2026-12-09 (docs/reports/animations-ski-2026-12-09.md, accord du créateur).
-- Gerbe de neige : image du projet `assets/textures/fx/MET_FX_Snowflake6.png`, envoyée le 2026-12-09 (DEC-025, fiche
-- docs/reports/import-catalog-rare-2026-12-09.md, asset 95975364325778) ; avant : texture du moteur smoke_main.dds.

export type SkiFeelConfig = {
	-- ===== Animations (Animator du Humanoid, AnimationTrack ; le script Animate n'est pas modifié) =====
	Animations: { Stance: string, Brake: string, Jump: string },
	AnimFade: number, -- s : fondu d'entrée et de sortie des pistes d'animation
	BrakeSmoothing: number, -- s : constante de temps du poids du chasse-neige (mélange position / chasse-neige)
	SnowplowRelease: number, -- 0..1 : poids du chasse-neige stick relâché (glisse qui ralentit seule)
	SnowplowMinSpeed: number, -- studs/s : sous cette vitesse, stick relâché = position (pas de chasse-neige)
	AnimLoadSeconds: number, -- s : animation toujours sans longueur après ce délai -> avertissement (droits, id)
	-- ===== Rotation du corps (AutoRotate coupé sur skis ; rotation lissée et bornée) =====
	MaxYawRate: number, -- rad/s : rotation maximale du personnage
	YawSmoothing: number, -- s : constante de temps du lissage de la rotation
	-- ===== Inclinaison dans les virages (Transform du joint Root, PreSimulation) =====
	LeanGain: number, -- inclinaison = atan(LeanGain × vitesse × taux de rotation / gravité)
	MaxLean: number, -- rad : borne de l'inclinaison (≈ 20°)
	LeanSmoothing: number, -- s : constante de temps
	LeanMinSpeed: number, -- studs/s : en dessous, pas d'inclinaison
	-- ===== Genoux plus fléchis à haute vitesse (hanches, genoux, chevilles, taille) =====
	KneeFromSpeed: number, -- studs/s : début de la flexion supplémentaire
	KneeFullSpeed: number, -- studs/s : flexion supplémentaire maximale
	KneeMaxExtra: number, -- rad : flexion supplémentaire maximale du genou
	KneeSmoothing: number, -- s
	KneeAxisSign: number, -- 1 ou -1 : sens de la flexion (à inverser si les genoux plient à l'envers en Play)
	LandingFlex: number, -- rad : flexion ajoutée à la réception d'un saut
	LandingSeconds: number, -- s : retour à zéro de la flexion de réception
	-- ===== Saut (Croix / Espace : saut du Humanoid, autorisé seulement au sol sur la neige ; appui livré par les contrôles
	-- du personnage ET par l'action SkiJump de SkiJumpController, active seulement sur skis) =====
	JumpHeight: number, -- studs : hauteur du saut sur skis (vitesse verticale imposée au décollage)
	JumpCooldown: number, -- s : écart minimal entre deux sauts
	LandSettle: number, -- s : temps au sol après une réception avant de pouvoir ressauter
	JumpFixSeconds: number, -- s : après le décollage, la vitesse verticale est encore corrigée pendant ce délai
	-- Contrôle serveur (SkiService) : hauteur au-dessus du dernier point d'appui.
	RiseTolerance: number, -- × JumpHeight
	RiseSlackStuds: number, -- marge fixe (bosses, élan sur une pente qui remonte, latence)
	JumpMinRise: number, -- studs : décollage compté comme un saut par le serveur au-delà de cette hauteur
	GroundedStuds: number, -- studs : pieds à moins de cette hauteur du sol lu = au sol (serveur)
	-- ===== Gerbe de neige et traces (une seule instance de chaque par skieur, objets LOCAUX) =====
	SprayTexture: string,
	SprayColor: Color3,
	SprayMaxRate: number, -- particules/s au maximum
	SprayMinSpeed: number, -- studs/s : en dessous, pas de gerbe de virage
	SprayTurnFrom: number, -- studs/s² : accélération latérale (vitesse × taux de rotation) où la gerbe commence
	SprayTurnFull: number, -- studs/s² : gerbe maximale
	SprayBrakeFrom: number, -- 0..1 : intensité de freinage où la gerbe commence
	SprayBrakeDecel: number, -- studs/s² : décélération observée d'un autre skieur jugée comme un freinage complet
	LandingBurst: number, -- particules émises d'un coup à la réception
	TrailLifetime: number, -- s
	TrailMinSpeed: number, -- studs/s
	TrailHalfWidth: number, -- studs : demi-largeur du ruban des traces
	TrailTransparency: number, -- 0..1 au départ du ruban (1 à la fin)
	FxRange: number, -- studs : effets coupés au-delà de cette distance de la caméra
	FxMaxSkiers: number, -- effets actifs pour au plus ce nombre de skieurs (les plus proches)
	-- ===== Diagnostic (attributs LOCAUX du Player, écrits par le client ; lisibles dans l'Explorer en vue Client) =====
	Diag: {
		YawRateMax: string,
		LeanMax: string,
		Jumps: string,
		Landings: string,
		Anims: string,
		FxActive: string,
		JumpBlock: string,
		JumpPresses: string,
	},
	DiagInterval: number, -- s : écriture des attributs au plus à ce rythme (seulement s'ils changent)
}

local SkiFeel: SkiFeelConfig = table.freeze({
	Animations = table.freeze({
		Stance = "rbxassetid://72447021325389", -- position de ski (boucle, genoux pliés)
		Brake = "rbxassetid://85650193280989", -- chasse-neige / freinage (boucle)
		Jump = "rbxassetid://117790672998609", -- saut avec réception (une fois)
	}),
	AnimFade = 0.2,
	BrakeSmoothing = 0.15,
	SnowplowRelease = 0.6,
	SnowplowMinSpeed = 8,
	AnimLoadSeconds = 6,
	MaxYawRate = math.rad(270),
	YawSmoothing = 0.07,
	LeanGain = 0.45,
	MaxLean = math.rad(20),
	LeanSmoothing = 0.15,
	LeanMinSpeed = 6,
	KneeFromSpeed = 40,
	KneeFullSpeed = 80,
	KneeMaxExtra = math.rad(14),
	KneeSmoothing = 0.3,
	KneeAxisSign = 1,
	LandingFlex = math.rad(12),
	LandingSeconds = 0.3,
	JumpHeight = 4.5,
	JumpCooldown = 0.6,
	LandSettle = 0.12,
	JumpFixSeconds = 0.1,
	RiseTolerance = 1.5,
	RiseSlackStuds = 6,
	JumpMinRise = 1,
	GroundedStuds = 0.8,
	SprayTexture = "rbxassetid://95975364325778", -- MET_FX_Snowflake6 (flocon à 6 branches)
	SprayColor = Color3.fromRGB(234, 246, 255), -- #EAF6FF (blanc bleuté, fiche TrailFlakes)
	SprayMaxRate = 60,
	SprayMinSpeed = 15,
	SprayTurnFrom = 70,
	SprayTurnFull = 160,
	SprayBrakeFrom = 0.3,
	SprayBrakeDecel = 30,
	LandingBurst = 14,
	TrailLifetime = 1.8,
	TrailMinSpeed = 6,
	TrailHalfWidth = 0.35,
	TrailTransparency = 0.55,
	FxRange = 160,
	FxMaxSkiers = 8,
	Diag = table.freeze({
		YawRateMax = "SkiFeelYawRateMax", -- number : plus grande vitesse de rotation du corps (°/s, attendu <= 270)
		LeanMax = "SkiFeelLeanMax", -- number : plus grande inclinaison appliquée (°, attendu <= 20)
		Jumps = "SkiFeelJumps", -- number : sauts sur skis
		Landings = "SkiFeelLandings", -- number : réceptions
		Anims = "SkiFeelAnims", -- string : état des 3 animations ("Stance=ok Brake=ok Jump=ok", "…=missing")
		FxActive = "SkiFeelFxActive", -- number : skieurs dont les effets sont actifs (<= FxMaxSkiers)
		-- string : porte du saut (SkiFeelRules.JumpBlock) : "Open" | "NotSkiing" | "Air" | "NoSnow" | "Cooldown" |
		-- "Landing" ; écrit par SkiController à chaque changement.
		JumpBlock = "SkiFeelJumpBlock",
		-- number : appuis Croix / Espace reçus sur skis par l'action SkiJump (SkiJumpController) ; 0 alors que la
		-- touche est pressée = l'Input Action System ne livre pas l'appui (contexte d'un menu prioritaire, liaison).
		JumpPresses = "SkiFeelJumpPresses",
	}),
	DiagInterval = 0.5,
})

assert(SkiFeel.MaxYawRate > 0 and SkiFeel.YawSmoothing >= 0, "[Config.SkiFeel] rotation : MaxYawRate > 0")
assert(SkiFeel.MaxLean > 0 and SkiFeel.MaxLean <= math.rad(35), "[Config.SkiFeel] inclinaison bornée (0..35°)")
assert(SkiFeel.KneeFullSpeed > SkiFeel.KneeFromSpeed, "[Config.SkiFeel] genoux : début < plein")
assert(SkiFeel.KneeAxisSign == 1 or SkiFeel.KneeAxisSign == -1, "[Config.SkiFeel] KneeAxisSign = 1 ou -1")
assert(
	SkiFeel.JumpHeight > 0 and SkiFeel.JumpHeight <= 10 and SkiFeel.JumpCooldown > 0,
	"[Config.SkiFeel] saut : 0 < hauteur <= 10 studs, délai > 0"
)
assert(
	SkiFeel.RiseTolerance >= 1 and SkiFeel.RiseSlackStuds > 0 and SkiFeel.JumpMinRise < SkiFeel.JumpHeight,
	"[Config.SkiFeel] contrôle serveur : tolérance >= 1, marge > 0, seuil de saut < hauteur"
)
assert(SkiFeel.SprayTurnFull > SkiFeel.SprayTurnFrom, "[Config.SkiFeel] gerbe : début < plein")
assert(SkiFeel.SprayMaxRate > 0 and SkiFeel.SprayMaxRate <= 120, "[Config.SkiFeel] gerbe : 0 < débit <= 120 /s")
assert(SkiFeel.FxMaxSkiers >= 1 and SkiFeel.FxRange > 0, "[Config.SkiFeel] effets : au moins 1 skieur, portée > 0")

return SkiFeel
