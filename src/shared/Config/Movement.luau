--!strict
-- Movement (Config) : vitesses de déplacement de l'avatar à pied (marche, sprint) et cadence d'envoi de l'intention de sprint (DEC-061). Propriétaire : lead-luau-developer.
--
-- DEC-061 (2026-12-07, réglages réversibles) : marche 16 -> 20 ; sprint maintenu 28, sans jauge ; boost Vitesse ×2
-- (Config/EconomyProgression.Boosts.Speed.Multiplier : 40 pendant le boost, le sprint n'ajoute rien).
-- Lu par Utilities/MovementRules (vitesse effective), Services/MovementService (seul écrivain de Humanoid.WalkSpeed
-- côté serveur), Controllers/MovementController (intention de sprint) et Controllers/BuildController (repli quand la
-- marche est rendue après un gel). Unités : studs par seconde ; durées en secondes.

export type MovementConfig = {
	BaseWalkSpeed: number, -- marche de base (DEC-061 : 20 ; Roblox par défaut : 16)
	SprintSpeed: number, -- sprint maintenu (DEC-061 : 28), à pied seulement ; ignoré pendant le boost Vitesse
	SprintSendInterval: number, -- écart minimal entre deux intentions SprintSet envoyées par le client (le seau
	-- serveur de Types/Network est plus large : un client honnête n'est jamais rejeté)
	SprintTouchAction: string, -- nom de l'action ContextActionService du bouton tactile (mobile)
}

local Movement: MovementConfig = table.freeze({
	BaseWalkSpeed = 20,
	SprintSpeed = 28,
	SprintSendInterval = 0.25,
	SprintTouchAction = "MET_Sprint",
})

assert(Movement.BaseWalkSpeed > 0, "[Config.Movement] BaseWalkSpeed > 0")
assert(Movement.SprintSpeed >= Movement.BaseWalkSpeed, "[Config.Movement] le sprint ne ralentit pas")
assert(Movement.SprintSendInterval > 0, "[Config.Movement] SprintSendInterval > 0")

return Movement
