--!strict
-- EquipRules : règles PURES de la barre d'objets équipables (places possédées, objet choisi, touches, objet suivant, choix automatique au gain, visibilité, texte de l'aide). Propriétaire : lead-luau-developer.
-- Données : Config/Equipment. Testé par tests/unit/Equip.spec. Aucun service, aucune Instance.
-- Le choix est local au client (affichage et intention) : l'effet passe par les contrôleurs, qui n'envoient au serveur
-- que des intentions déjà validées par lui (skis : SkisWear, SkiService).

local Equipment = require(script.Parent.Parent.Config.Equipment)

export type ItemSpec = Equipment.ItemSpec
export type Slots = { string }
export type HintVerb = "Equip" | "Unequip"

local EquipRules = {}

local function finiteInteger(value: unknown): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	if math.floor(value) ~= value then
		return nil
	end
	return value
end

-- Places de la barre, dans l'ordre de `items` : l'objet par défaut toujours (place 1), puis chaque objet possédé
-- (`owns(spec)`), au plus `maxSlots`. Identifiants en double ignorés.
function EquipRules.Slots(items: { ItemSpec }, owns: (ItemSpec) -> boolean, default: string?, maxSlots: number?): Slots
	local fallback = default or Equipment.Default
	local limit = finiteInteger(maxSlots) or Equipment.MaxSlots
	local slots: Slots = { fallback }
	local seen: { [string]: boolean } = { [fallback] = true }
	for _, spec in items do
		if #slots >= limit then
			break
		end
		if not seen[spec.id] and owns(spec) then
			seen[spec.id] = true
			table.insert(slots, spec.id)
		end
	end
	return slots
end

function EquipRules.IndexOf(id: string?, slots: Slots): number?
	if id == nil then
		return nil
	end
	return table.find(slots, id)
end

-- Objet de la place `index` (1..#slots), ou nil (place vide, index illisible).
function EquipRules.AtIndex(slots: Slots, index: unknown): string?
	local n = finiteInteger(index)
	if n == nil or n < 1 or n > #slots then
		return nil
	end
	return slots[n]
end

-- Objet choisi, ramené à une place existante : `current` s'il est encore possédé, sinon l'objet par défaut.
function EquipRules.Resolve(current: string?, slots: Slots, default: string?): string
	if current ~= nil and table.find(slots, current) then
		return current
	end
	return default or Equipment.Default
end

-- Objet suivant (`step` = 1) ou précédent (-1), en boucle. Une seule place : elle-même.
function EquipRules.Next(current: string?, slots: Slots, step: number?): string
	local count = #slots
	if count == 0 then
		return Equipment.Default
	end
	local index = EquipRules.IndexOf(current, slots) or 1
	local delta = if step == -1 then -1 else 1
	return slots[((index - 1 + delta) % count) + 1]
end

-- Objets apparus entre deux listes de places (gagnés), dans l'ordre de `nextSlots`.
function EquipRules.Gained(previous: Slots, nextSlots: Slots): Slots
	local gained: Slots = {}
	for _, id in nextSlots do
		if not table.find(previous, id) then
			table.insert(gained, id)
		end
	end
	return gained
end

-- Objet choisi après un changement de possession : le dernier objet `equipOnGain` gagné (skis reçus : chaussés),
-- sinon le choix actuel s'il est encore possédé, sinon l'objet par défaut. Renvoie (objet, choisi automatiquement).
function EquipRules.AfterOwnership(
	current: string?,
	previous: Slots,
	nextSlots: Slots,
	items: { ItemSpec },
	default: string?
): (string, boolean)
	local auto: string? = nil
	for _, id in EquipRules.Gained(previous, nextSlots) do
		for _, spec in items do
			if spec.id == id and spec.equipOnGain then
				auto = id
			end
		end
	end
	if auto then
		return auto, true
	end
	return EquipRules.Resolve(current, nextSlots, default), false
end

-- La barre se montre quand il y a un vrai choix (au moins 2 places) et que le joueur est libre dehors (à pied, hors
-- menu, construction, cinématique, dameuse, motoneige).
function EquipRules.BarVisible(slots: Slots, free: boolean): boolean
	return free and #slots >= 2
end

-- Aide de la touche « objet suivant » : objet visé et verbe. Vers les mains libres : « Déchausser / Ranger » l'objet
-- actuel ; vers un objet : « Chausser / Prendre » cet objet. nil s'il n'y a qu'une place.
function EquipRules.Hint(current: string?, slots: Slots, default: string?): (string?, HintVerb)
	if #slots < 2 then
		return nil, "Equip"
	end
	local fallback = default or Equipment.Default
	local selected = EquipRules.Resolve(current, slots, fallback)
	local nextId = EquipRules.Next(selected, slots, 1)
	if nextId == fallback then
		return selected, "Unequip"
	end
	return nextId, "Equip"
end

-- Garde de la glisse (QA M1, 2026-12-09) : le joueur peut-il changer d'objet maintenant ? Non seulement s'il glisse
-- skis chaussés (`mode` = "Skis", SkiController.GetMode) plus vite que `maxSpeed` (Config/Equipment.SwitchMaxSpeed) :
-- un R2 réflexe en pleine descente ne déchausse plus. À pied, skis à l'épaule ou au pas : toujours permis. Vitesse
-- illisible (NaN) : permis (la garde est un confort, elle ne bloque jamais la barre) ; vitesse infinie : refusé.
function EquipRules.CanSwitch(mode: string?, speed: number, maxSpeed: number?): boolean
	if mode ~= "Skis" then
		return true
	end
	if typeof(speed) ~= "number" or speed ~= speed then
		return true
	end
	local limit = maxSpeed or Equipment.SwitchMaxSpeed
	return math.abs(speed) <= limit
end

-- Skis voulus par le joueur (SkiRules.NextMode, champ `wanted`) : vrai seulement si les skis sont l'objet choisi.
function EquipRules.WantsSkis(selected: string?): boolean
	return selected == "Skis"
end

-- Nom d'Enum.KeyCode de la place `index` au clavier (1 à 6), nil au-delà.
local DIGITS = { "One", "Two", "Three", "Four", "Five", "Six" }
function EquipRules.KeyboardKey(index: number): string?
	return DIGITS[index]
end

-- Chiffre affiché sur la place `index` au clavier.
function EquipRules.KeyLabel(index: number): string
	return if DIGITS[index] then tostring(index) else ""
end

return EquipRules
