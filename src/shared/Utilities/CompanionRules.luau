--!strict
-- CompanionRules : règles PURES des compagnons (modèle montré pour un équipement, allure selon la vitesse, vitesse de lecture des animations, place derrière le joueur, détail par distance). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (Vector3 / CFrame seulement). Testé par tests/unit/Companions.spec. Utilisé par
-- Services/CompanionService (modèle publié) et Controllers/CompanionController (suivi et animations).

local Companions = require(script.Parent.Parent.Config.Companions)

export type Gait = "Idle" | "Walk" | "Run" | "Fly"
export type Detail = "Animate" | "Still" | "Hidden"

local CompanionRules = {}

-- Clé de modèle (Config/Companions.Models) d'un objet équipé dans la place « Companion » ; nil : aucun ou inconnu.
function CompanionRules.ModelForItem(itemId: unknown): string?
	if typeof(itemId) ~= "string" then
		return nil
	end
	return Companions.Items[itemId]
end

-- Clé de modèle du chien de Steve porté (attribut Player LegacyDog = rareté) ; nil : aucun ou inconnu.
function CompanionRules.ModelForLegacyDog(rarity: unknown): string?
	if typeof(rarity) ~= "string" or rarity == "" then
		return nil
	end
	return Companions.LegacyDog[rarity]
end

-- Modèle publié pour un joueur : choix de debug (Studio, prioritaire), puis le chien de Steve s'il le porte (choix fait
-- par LegacyWear, DEC-147), sinon l'objet équipé de la collection ; nil si aucun.
function CompanionRules.Published(equipped: unknown, debugChoice: string?, legacyDog: unknown?): string?
	if debugChoice ~= nil and Companions.Models[debugChoice] ~= nil then
		return debugChoice
	end
	return CompanionRules.ModelForLegacyDog(legacyDog) or CompanionRules.ModelForItem(equipped)
end

-- Animation de repos : Sit si le compagnon a cette piste et reste immobile (Idle) depuis SitAfterSeconds.
function CompanionRules.RestPose(gait: Gait, idleFor: number, hasSit: boolean): "Idle" | "Sit" | "Move"
	if gait ~= "Idle" then
		return "Move"
	end
	if hasSit and idleFor == idleFor and idleFor >= Companions.SitAfterSeconds then
		return "Sit"
	end
	return "Idle"
end

-- Joy à l'ouverture d'un cadeau : la série de cadeaux (attribut DailyStreak) MONTE depuis une valeur connue (pas au
-- premier chargement, pas à une remise à zéro), et le dernier Joy date d'au moins JoyCooldown secondes.
function CompanionRules.ShouldJoy(previous: unknown, current: unknown, now: number, lastJoy: number?): boolean
	if typeof(previous) ~= "number" or typeof(current) ~= "number" then
		return false
	end
	if current <= previous then
		return false
	end
	return lastJoy == nil or now - lastJoy >= Companions.JoyCooldown
end

-- Allure d'après la vitesse du compagnon (studs/s), avec une petite hystérésis autour de chaque seuil pour ne pas
-- clignoter entre deux animations.
function CompanionRules.Gait(speed: number, flyer: boolean, previous: Gait?): Gait
	local margin = 0.15
	local walkFrom = Companions.WalkFrom * (if previous == "Idle" then 1 + margin else 1 - margin)
	local runFrom = Companions.RunFrom * (if previous == "Run" or previous == "Fly" then 1 - margin else 1 + margin)
	if speed ~= speed or speed < walkFrom then
		return "Idle"
	end
	if flyer then
		local flyFrom = Companions.FlyFrom * (if previous == "Fly" then 1 - margin else 1 + margin)
		if speed >= flyFrom then
			return "Fly"
		end
	end
	if speed >= runFrom then
		return "Run"
	end
	return "Walk"
end

-- Vitesse de lecture de l'animation de cette allure (bornée 0,5..2,5) ; 1 pour Idle et Fly.
function CompanionRules.PlaybackSpeed(gait: Gait, speed: number, spec: Companions.CompanionModel): number
	if gait == "Walk" then
		return math.clamp(speed / spec.walkStuds, 0.5, 2.5)
	elseif gait == "Run" then
		return math.clamp(speed / spec.runStuds, 0.5, 2.5)
	end
	return 1
end

-- Place visée derrière le joueur (plan horizontal) : décalage FollowOffset dans le repère du joueur, `slot` alterne
-- le côté (deux compagnons ne se superposent pas si un jour il y en a deux).
function CompanionRules.FollowPoint(owner: CFrame, slot: number?): Vector3
	local look = owner.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	local forward = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local offset = Companions.FollowOffset
	local side = if (slot or 1) % 2 == 0 then -1 else 1
	return owner.Position + right * (offset.X * side) - forward * offset.Z
end

-- Pas de suivi : nouvelle position (lissage exponentiel vers `target`), reposée directement au-delà de TeleportStuds.
function CompanionRules.Step(position: Vector3, target: Vector3, dt: number): Vector3
	if (target - position).Magnitude > Companions.TeleportStuds then
		return target
	end
	local alpha = 1 - math.exp(-Companions.CatchUpRate * math.max(0, dt))
	return position:Lerp(target, alpha)
end

-- Niveau de détail d'après la distance à la caméra (studs).
function CompanionRules.Detail(distance: number): Detail
	if distance ~= distance or distance > Companions.ShowStuds then
		return "Hidden"
	elseif distance > Companions.AnimateStuds then
		return "Still"
	end
	return "Animate"
end

return table.freeze(CompanionRules)
