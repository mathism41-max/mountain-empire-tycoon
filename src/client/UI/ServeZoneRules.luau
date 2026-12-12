--!strict
-- ServeZoneRules : zone d'encaissement INVISIBLE autour de la caisse, côté joueur (« le joueur peut servir » : invite « [Carré] Encaisser » de UI/CounterPrompt). Règles PURES (aucune Instance). Propriétaire : ui-ux.
-- Test PS5 du créateur (2026-12-12, midi) : « pouvoir encaisser en étant près de la caisse ou du comptoir, pas
-- seulement debout sur la palette ». Avant : invite seulement à moins de 3 studs du centre du tapis (UI/CounterPrompt
-- MAT_RADIUS), alors que le serveur acceptait déjà 4 m (10 studs) autour du tapis (CounterService.MAT_REACH).
-- Règle :
-- - Disque de Radius studs (à plat) autour du centre du tapis de service, porté à Radius + Exit pour en sortir
--   (hystérésis : l'invite ne clignote pas au bord).
-- - Côté joueur seulement : on garde la moitié du disque située du côté du tapis par rapport au centre du guichet
--   (direction centre du guichet -> tapis), plus BackSlack studs vers le comptoir (le tapis entier compte). Le côté des
--   clients, au-delà du comptoir, n'encaisse pas. Tapis confondu avec le centre (repli) : disque entier.
-- - Sur le tapis (OnMat, MatRadius studs) : l'invite « Encaisser » passe avant tout (même sans client) ; ailleurs dans
--   la zone, seulement quand un client attend (UI/Refonte.chooseKind) : une plaque voisine garde son invite.
-- - Le serveur revérifie (CounterService : distance au tapis <= MAT_REACH, 5 m = 12,5 studs depuis le 2026-12-12, marge
--   de retard réseau au-dessus des Radius + Exit = 10 studs du client).
-- Tests : tests/unit/PlayTest1212Midi.spec.
--
-- API :
--   ServeZoneRules.Inside(feet, mat, counter, was): boolean   -- dans la zone d'encaissement (côté joueur)
--   ServeZoneRules.OnMat(feet, mat): boolean                  -- debout sur le tapis

local ServeZoneRules = {}

ServeZoneRules.Radius = 8.5 -- studs (environ 3,4 m) autour du centre du tapis
ServeZoneRules.Exit = 1.5 -- studs de plus pour sortir de la zone (hystérésis)
ServeZoneRules.BackSlack = 2.5 -- studs vers le comptoir (le tapis fait 4 × 3 studs)
ServeZoneRules.MatRadius = 3 -- studs : « sur le tapis » (règle d'avant)
ServeZoneRules.ServerReach = 12.5 -- studs : CounterService.MAT_REACH (5 m) ; doit rester > Radius + Exit

local function flat(v: Vector3): Vector2
	return Vector2.new(v.X, v.Z)
end

local function valid(v: Vector3): boolean
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < math.huge
end

function ServeZoneRules.OnMat(feet: Vector3, mat: Vector3): boolean
	if not valid(feet) or not valid(mat) then
		return false
	end
	return (flat(feet) - flat(mat)).Magnitude < ServeZoneRules.MatRadius
end

function ServeZoneRules.Inside(feet: Vector3, mat: Vector3, counter: Vector3?, was: boolean): boolean
	if not valid(feet) or not valid(mat) then
		return false
	end
	local offset = flat(feet) - flat(mat)
	local radius = ServeZoneRules.Radius + (if was then ServeZoneRules.Exit else 0)
	if offset.Magnitude > radius then
		return false
	end
	if counter == nil or not valid(counter) then
		return true
	end
	local side = flat(mat) - flat(counter)
	if side.Magnitude < 0.5 then
		return true -- tapis confondu avec le guichet : pas de côté connu, disque entier
	end
	return offset:Dot(side.Unit) >= -ServeZoneRules.BackSlack
end

return ServeZoneRules
