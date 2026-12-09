--!strict
-- GroomerFx (Config) : réglages d'affichage de la dameuse réaliste (DEC-102) : neige devant la lame, traces de damage derrière la fraise, phares, gyrophares, son du moteur et bip de recul, Lina dans la cabine, détail selon la distance. Propriétaire : lead-luau-developer.
-- Valeurs d'AFFICHAGE seulement (aucun effet de jeu ; le serveur ne lit rien de ce module). Règles : Utilities/
-- GroomerFxRules (tests/unit/GroomerFx.spec) ; rendu : Controllers/GroomerFxController.
-- Budget (Art Bible §55.3, DEC-103) : au plus 40 segments de trace par dameuse, 4 lumières (2 phares, 2 gyrophares),
-- 2 émetteurs de particules, 2 sons ; rien au-delà de FarStuds de la caméra.

export type GroomerFxConfig = {
	-- Détail selon la distance de la caméra (studs) : tout en deçà de NearStuds ; lumières et traces seulement jusqu'à
	-- FarStuds ; au-delà, plus rien (traces déjà posées gardées, elles vieillissent).
	NearStuds: number,
	FarStuds: number,
	-- Neige devant la lame (particules) : débit maximal à la vitesse MaxSpeed, rien sous MinSpeed ni en marche arrière.
	BladeMinSpeed: number, -- studs/s
	BladeMaxSpeed: number, -- studs/s (≈ 8,4 m/s, vitesse plafond de la machine)
	BladeMaxRate: number, -- particules/s (poudre)
	ChunkMaxRate: number, -- particules/s (petits paquets qui roulent)
	ReducedRateFactor: number, -- effets « réduits » : débit multiplié
	-- Traces de damage (côtelé) derrière la fraise.
	TrailSegmentStuds: number, -- longueur d'un segment de repli (parts)
	TrailSegments: { [number]: number }, -- réglage « Traces dans la neige » (Off 0, Short 1, Normal 2, Long 3) -> segments
	TrailMaxSegments: number, -- plafond absolu par dameuse
	TrailHoldSeconds: number, -- trace pleinement visible
	TrailFadeSeconds: number, -- puis effacement lent
	TrailWearSpan: number, -- points de qualité de neige perdus pour un effacement complet (usure)
	TrailBaseAlpha: number, -- transparence de la bande (0 = opaque)
	TrailRibs: number, -- stries par segment (qualité complète) ; 0 en qualité basse
	TrailRibWidth: number, -- studs
	TrailRibHeight: number, -- studs
	TrailFadeHz: number, -- mises à jour par seconde du fondu
	-- Lumières.
	HeadlightRange: number,
	HeadlightAngle: number,
	HeadlightBrightness: number,
	HeadlightTiltDeg: number, -- inclinaison vers le sol
	BeaconRange: number,
	BeaconAngle: number,
	BeaconBrightness: number,
	BeaconTurnsPerSecond: number,
	BeaconSteadyBrightness: number, -- « réduire les mouvements » : lueur fixe, sans rotation ni clignotement
	-- Son (Sound classique dans le groupe « MET_Effects » de UI/Feedback : curseur Effets du joueur).
	EngineSoundId: string, -- "" = pas de son (aucune erreur)
	EngineVolumeIdle: number,
	EngineVolumeFull: number,
	EnginePitchIdle: number,
	EnginePitchFull: number,
	EngineRollOff: number, -- studs
	ReverseSoundId: string,
	ReverseVolume: number,
	ReversePitch: number,
	ReverseIntervalSeconds: number,
	ReverseMinSpeed: number, -- studs/s vers l'arrière pour déclencher le bip
	-- Lina au volant (cabine vitrée seulement).
	LinaModel: string, -- MET_Assets "<Dossier>/<Nom>" (assise, pivot aux hanches, face -Z) ; repli : silhouette en blocs
	LinaColors: { coat: Color3, pants: Color3, skin: Color3, hat: Color3, hair: Color3 },
}

local GroomerFx: GroomerFxConfig = {
	NearStuds = 260,
	FarStuds = 620,
	BladeMinSpeed = 1.5,
	BladeMaxSpeed = 30,
	BladeMaxRate = 70,
	ChunkMaxRate = 9,
	ReducedRateFactor = 0.4,
	TrailSegmentStuds = 8,
	TrailSegments = table.freeze({ [0] = 6, [1] = 16, [2] = 28, [3] = 40 }),
	TrailMaxSegments = 40,
	TrailHoldSeconds = 90,
	TrailFadeSeconds = 45,
	TrailWearSpan = 25,
	TrailBaseAlpha = 0.15,
	TrailRibs = 5,
	TrailRibWidth = 0.5,
	TrailRibHeight = 0.06,
	TrailFadeHz = 2,
	HeadlightRange = 60,
	HeadlightAngle = 70,
	HeadlightBrightness = 2.4,
	HeadlightTiltDeg = 12,
	BeaconRange = 32,
	BeaconAngle = 55,
	BeaconBrightness = 4,
	BeaconTurnsPerSecond = 1.4,
	BeaconSteadyBrightness = 0.9,
	-- Aucun son de moteur ni de bip dans le projet (2026-12-09) : identifiants à choisir dans la bibliothèque sous licence
	-- de la Creator Store (pas d'envoi par un agent ; voir le rapport DEC-102). Vides : la dameuse reste muette.
	EngineSoundId = "",
	EngineVolumeIdle = 0.25,
	EngineVolumeFull = 0.55,
	EnginePitchIdle = 0.8,
	EnginePitchFull = 1.25,
	EngineRollOff = 220,
	-- Repli provisoire : « ding » court du projet (UI/FeedbackSounds.GuideHint, « Synth Sparkle Tone High Pitch Bell
	-- Tone Ding », bibliothèque Roblox), joué plus aigu toutes les 0,6 s.
	ReverseSoundId = "rbxassetid://9126073001",
	ReverseVolume = 0.3,
	ReversePitch = 1.6,
	ReverseIntervalSeconds = 0.6,
	ReverseMinSpeed = 1,
	LinaModel = "Characters/MET_Char_Lina_Seated_A",
	LinaColors = table.freeze({
		coat = Color3.fromHex("C8282E"), -- rouge de la station (seule couleur vive)
		pants = Color3.fromHex("2B3A55"),
		skin = Color3.fromRGB(234, 192, 160),
		hat = Color3.fromHex("F4E9D8"),
		hair = Color3.fromHex("6B4528"),
	}),
}

assert(GroomerFx.NearStuds < GroomerFx.FarStuds, "[Config.GroomerFx] NearStuds < FarStuds")
assert(GroomerFx.BladeMinSpeed < GroomerFx.BladeMaxSpeed, "[Config.GroomerFx] vitesses de la lame")
for _, count in GroomerFx.TrailSegments do
	assert(count >= 1 and count <= GroomerFx.TrailMaxSegments, "[Config.GroomerFx] segments de trace bornés")
end

table.freeze(GroomerFx)
return GroomerFx
