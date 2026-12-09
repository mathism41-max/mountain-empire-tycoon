--!strict
-- Movement (Config) : vitesses de déplacement de l'avatar à pied (marche, course), détection de la course sans bouton, montée douce de la vitesse et vitesse ×2 du début (DEC-061, DEC-071 point 3). Propriétaire : lead-luau-developer.
--
-- DEC-061 (2026-12-07, réglages réversibles) : marche 16 -> 20 ; boost Vitesse ×2
-- (Config/EconomyProgression.Boosts.Speed.Multiplier : 40 pendant le boost, la course n'ajoute rien).
-- DEC-071 point 3 (2026-12-09, lot U0-A) : PAS de bouton pour courir. Manette et tactile : stick (ou joystick tactile)
-- poussé au maximum (amplitude >= RunStartMagnitude) ; clavier : déplacement maintenu KeyboardRunDelay s. Course
-- = marche + 60 % (32). Vitesse ×2 du début : gratuite, activable à volonté tant que l'outil `EarlySpeedUntil` n'est
-- pas débloqué (nil = toujours disponible ; les skis du chapitre 2 ne sont pas encore codés).
-- Lu par Utilities/MovementRules (vitesse effective, course voulue, rampe), Services/MovementService (seul écrivain
-- de Humanoid.WalkSpeed côté serveur), Controllers/MovementController (intention de course),
-- Controllers/SpeedController (vitesse ×2 du début) et Controllers/BuildController (repli quand la marche est rendue
-- après un gel). Unités : studs par seconde ; durées en secondes ; amplitudes 0..1.

export type MovementConfig = {
	BaseWalkSpeed: number, -- marche de base (DEC-061 : 20 ; Roblox par défaut : 16)
	SprintSpeed: number, -- course (DEC-071 : marche + 60 % = 32), à pied seulement ; ignorée pendant un ×2
	SprintSendInterval: number, -- écart minimal entre deux intentions SprintSet envoyées par le client (le seau
	-- serveur de Types/Network est plus large : un client honnête n'est jamais rejeté)
	-- DEC-071 : course sans bouton.
	RunStartMagnitude: number, -- manette / tactile : amplitude du stick qui fait courir (0,9)
	RunStopMagnitude: number, -- manette / tactile : sous cette amplitude, on repasse à la marche (hystérésis : 0,8)
	KeyboardRunDelay: number, -- clavier : déplacement maintenu ce temps avant de courir (0,6 s)
	MoveDeadzone: number, -- amplitude sous laquelle le personnage est considéré à l'arrêt
	SpeedRampPerSecond: number, -- montée / descente douce de la vitesse (studs/s par seconde ; 20 -> 32 en 1/3 s)
	SpeedRampStep: number, -- pas de la rampe côté serveur (s) : une écriture de WalkSpeed par pas, seulement en transition
	-- DEC-071 : vitesse ×2 du début.
	EarlySpeedUntil: string?, -- outil de déplacement qui retire le ×2 du début (nil : toujours disponible ; "Skis" plus tard)
	EarlySpeedSendInterval: number, -- écart minimal entre deux demandes EarlySpeedSet du client (seau serveur 4, 2 / s)
	-- Lot G1 (DEC-089 point 3, ECONOMIE_BOUTIQUE_V2 §8) : skis du joueur, offerts par Marcel à la fin du chapitre 2.
	-- CONTRAT seulement : aucun code ne lit ce bloc avant le lot des skis (MovementRules, MovementService).
	Skis: SkisConfig,
}

export type SkisConfig = {
	FlatSpeed: number, -- sur le plat, sans pas de patineur (36)
	CruiseSpeed: number, -- croisière en descente (55)
	MaxSpeedGentle: number, -- maximum sur piste verte ou bleue (70)
	MaxSpeedSteep: number, -- maximum sur piste rouge ou noire (80)
	CarryWalkSpeed: number, -- montée raide : skis à l'épaule, marche (20)
	CarryRunSpeed: number, -- montée raide : skis à l'épaule, course (32)
	-- En attente du créateur (ECONOMIE_BOUTIQUE_V2 §14 point 2) : vrai = la vitesse ×2 du début reste à pied hors des
	-- pistes (rues du village, intérieurs) après les skis ; faux = les skis retirent le ×2 partout (DEC-071).
	KeepEarlySpeedOnFoot: boolean,
}

local Movement: MovementConfig = table.freeze({
	BaseWalkSpeed = 20,
	SprintSpeed = 32,
	SprintSendInterval = 0.25,
	RunStartMagnitude = 0.9,
	RunStopMagnitude = 0.8,
	KeyboardRunDelay = 0.6,
	MoveDeadzone = 0.05,
	SpeedRampPerSecond = 36,
	SpeedRampStep = 0.05,
	EarlySpeedUntil = nil,
	EarlySpeedSendInterval = 0.5,
	Skis = table.freeze({
		FlatSpeed = 36,
		CruiseSpeed = 55,
		MaxSpeedGentle = 70,
		MaxSpeedSteep = 80,
		CarryWalkSpeed = 20,
		CarryRunSpeed = 32,
		KeepEarlySpeedOnFoot = true, -- recommandation de l'économie (§14 point 2), à confirmer par le créateur
	}),
})

assert(Movement.BaseWalkSpeed > 0, "[Config.Movement] BaseWalkSpeed > 0")
assert(Movement.SprintSpeed >= Movement.BaseWalkSpeed, "[Config.Movement] la course ne ralentit pas")
assert(Movement.SprintSendInterval > 0, "[Config.Movement] SprintSendInterval > 0")
assert(
	Movement.RunStopMagnitude > Movement.MoveDeadzone
		and Movement.RunStopMagnitude <= Movement.RunStartMagnitude
		and Movement.RunStartMagnitude <= 1,
	"[Config.Movement] seuils de course : zone morte < arrêt <= départ <= 1"
)
assert(Movement.KeyboardRunDelay >= 0, "[Config.Movement] KeyboardRunDelay >= 0")
assert(Movement.SpeedRampPerSecond > 0 and Movement.SpeedRampStep > 0, "[Config.Movement] rampe > 0")
assert(Movement.EarlySpeedSendInterval > 0, "[Config.Movement] EarlySpeedSendInterval > 0")
assert(
	Movement.Skis.FlatSpeed > 0
		and Movement.Skis.CruiseSpeed >= Movement.Skis.FlatSpeed
		and Movement.Skis.MaxSpeedGentle >= Movement.Skis.CruiseSpeed
		and Movement.Skis.MaxSpeedSteep >= Movement.Skis.MaxSpeedGentle,
	"[Config.Movement] skis : plat <= croisière <= maximum vert/bleu <= maximum rouge/noir"
)

return Movement
