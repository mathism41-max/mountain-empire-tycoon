--!strict
-- AutoServeRules : encaissement AUTOMATIQUE derrière le guichet (DEC-179, test du 14/12 matin ; correction du créateur le même jour : ralentissement après 150 s sans bouger). Règles pures (aucune Instance), appliquées par le SERVEUR (Services/CounterService) ; le client ne fait que montrer le geste (Controllers/AutoServeController). Propriétaire : lead-luau-developer.
--
-- Règles :
-- - Zone : disque de Radius studs (à plat, plan local de la vallée) autour du centre du tapis de service, porté à
--   Radius + Exit pour en sortir (hystérésis) ; côté joueur seulement (moitié du disque du côté du tapis par rapport au
--   centre du guichet, plus BackSlack studs vers le comptoir). Mêmes valeurs que la zone affichée du client
--   (UI/ServeZoneRules) ; c'est maintenant le serveur, avec SA position du personnage, qui décide.
-- - Cadence : un client toutes les Seconds (2,5 s, WelcomeRules.HandServeSeconds) ; aucune touche.
-- - Immobilité (correction du créateur) : le personnage reste à moins de IdleMoveStuds (2 studs) de son point de repos
--   plus de IdleSeconds (150 s) -> cadence IdleServeSeconds (5 s, gains divisés par 2). Un déplacement de 2 studs ou
--   plus repose le repère : cadence normale tout de suite. Sortir de la zone efface le repère.
-- - Créneaux : un client servi à moins de Catchup s de son créneau compte pour le créneau (lastAt + intervalle), pas
--   pour l'instant de la boucle : la cadence ne glisse pas avec le pas de la boucle du serveur (Tick).
-- Tests : tests/unit/AutoServe.spec.
--
-- API :
--   AutoServeRules.Inside(feet, mat, counter?, was): boolean
--   AutoServeRules.Track(idle?, feet, now): Idle        -- repère d'immobilité mis à jour (nouvelle table si reposé)
--   AutoServeRules.IsIdle(idle?, now): boolean
--   AutoServeRules.Interval(idle?, now): number         -- 2,5 s ou 5 s
--   AutoServeRules.Due(lastAt?, now, interval): boolean
--   AutoServeRules.Slot(lastAt?, now, interval): number -- `lastAt` à retenir après un client servi
--   AutoServeRules.SwingAngles(t, reduced): (number, number) -- geste du bras (épaule, rotation vers l'intérieur), rad

local WelcomeRules = require(script.Parent.WelcomeRules)

local AutoServeRules = {}

AutoServeRules.Enabled = true -- DEC-179 : plus d'invite « Encaisser » ni de Remote CounterServe acceptée
AutoServeRules.Seconds = WelcomeRules.HandServeSeconds -- 2,5 s
AutoServeRules.IdleSeconds = 150
AutoServeRules.IdleServeSeconds = 5
AutoServeRules.IdleMoveStuds = 2
AutoServeRules.Radius = 8.5 -- studs (= UI/ServeZoneRules.Radius)
AutoServeRules.Exit = 1.5 -- studs (= UI/ServeZoneRules.Exit)
AutoServeRules.BackSlack = 2.5 -- studs (= UI/ServeZoneRules.BackSlack)
AutoServeRules.Tick = 0.1 -- s : pas de la boucle du serveur
AutoServeRules.Catchup = 0.25 -- s : retard toléré sur le créneau (plus que le pas de la boucle)
-- Geste « coup dans le vide » (client) : bras levé vers l'avant puis rabattu, en SwingSeconds.
AutoServeRules.SwingSeconds = 0.35
AutoServeRules.SwingLift = math.rad(95) -- épaule : bras levé vers l'avant au sommet
AutoServeRules.SwingChop = math.rad(25) -- épaule : bras encore un peu levé à la fin du coup
AutoServeRules.SwingInward = math.rad(-20) -- rotation vers le centre du corps pendant le coup
AutoServeRules.ReducedScale = 0.5 -- « Réduire les mouvements » : geste deux fois plus petit

export type Idle = { anchor: Vector2, since: number }

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function valid(v: Vector2?): boolean
	return v ~= nil and finite(v.X) and finite(v.Y)
end

function AutoServeRules.Inside(feet: Vector2, mat: Vector2, counter: Vector2?, was: boolean): boolean
	if not valid(feet) or not valid(mat) then
		return false
	end
	local offset = feet - mat
	local radius = AutoServeRules.Radius + (if was == true then AutoServeRules.Exit else 0)
	if offset.Magnitude > radius then
		return false
	end
	if counter == nil or not valid(counter) then
		return true
	end
	local side = mat - counter
	if side.Magnitude < 0.5 then
		return true -- tapis confondu avec le guichet : pas de côté connu, disque entier
	end
	return offset:Dot(side.Unit) >= -AutoServeRules.BackSlack
end

function AutoServeRules.Track(idle: Idle?, feet: Vector2, now: number): Idle
	if idle ~= nil and valid(feet) and (feet - idle.anchor).Magnitude < AutoServeRules.IdleMoveStuds then
		return idle
	end
	return { anchor = feet, since = now }
end

function AutoServeRules.IsIdle(idle: Idle?, now: number): boolean
	return idle ~= nil and finite(now) and finite(idle.since) and now - idle.since > AutoServeRules.IdleSeconds
end

function AutoServeRules.Interval(idle: Idle?, now: number): number
	return if AutoServeRules.IsIdle(idle, now) then AutoServeRules.IdleServeSeconds else AutoServeRules.Seconds
end

function AutoServeRules.Due(lastAt: number?, now: number, interval: number): boolean
	if not finite(now) then
		return false
	end
	if lastAt == nil or not finite(lastAt) then
		return true
	end
	return now >= lastAt + interval
end

function AutoServeRules.Slot(lastAt: number?, now: number, interval: number): number
	if lastAt == nil or not finite(lastAt) then
		return now
	end
	local slot = lastAt + interval
	if now >= slot and now - slot <= AutoServeRules.Catchup then
		return slot
	end
	return math.max(now, slot)
end

local function smooth(a: number): number
	local x = math.clamp(a, 0, 1)
	return x * x * (3 - 2 * x)
end

-- `t` en secondes depuis le début du geste. (épaule, rotation vers l'intérieur) en radians ; (0, 0) hors du geste.
-- Montée rapide (30 % du geste), coup rabattu (30 %), retour au repos (40 %).
function AutoServeRules.SwingAngles(t: number, reduced: boolean): (number, number)
	local total = AutoServeRules.SwingSeconds
	if not finite(t) or t <= 0 or t >= total then
		return 0, 0
	end
	local u = t / total
	local lift, chop = AutoServeRules.SwingLift, AutoServeRules.SwingChop
	local shoulder: number
	local inward: number
	if u < 0.3 then
		local a = smooth(u / 0.3)
		shoulder, inward = lift * a, 0
	elseif u < 0.6 then
		local a = smooth((u - 0.3) / 0.3)
		shoulder, inward = lift + (chop - lift) * a, AutoServeRules.SwingInward * a
	else
		local a = smooth((u - 0.6) / 0.4)
		shoulder, inward = chop * (1 - a), AutoServeRules.SwingInward * (1 - a)
	end
	local scale = if reduced then AutoServeRules.ReducedScale else 1
	return shoulder * scale, inward * scale
end

return table.freeze(AutoServeRules)
