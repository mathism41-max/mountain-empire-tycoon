--!strict
-- CustomizeRules : règles PURES de la construction plus fine (palette de 3 couleurs par objet, objets recolorables, « touche personnelle », rotation au degré et rotation continue). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance ; Color3 seulement), testé par tests/unit/Customize.spec.
-- Référence : GDD v1.3 §10.4, critères §10.8 n° 10, 13 et 15. Valeurs : Config/Customization.
-- Le serveur DÉCIDE avec ces règles (ConstructionService, LiftService : couleurs et orientation enregistrées) ; le
-- client les applique pour l'aperçu et la rotation continue (BuildController), à titre indicatif.
--
-- Couleurs : 3 emplacements par objet (principal, secondaire, accent). Indice 0 = couleur d'origine du modèle ;
-- 1..#Palette = couleur de la palette. Une couleur hors palette (y compris un indice relu d'une sauvegarde au-delà de
-- la palette, 9..Limits.SchemaMaxColor) n'est JAMAIS acceptée d'un client et s'affiche comme la couleur d'origine.
-- Orientation : cran rot 0..23 (15°) + fineRot 0..14 degrés = degrés 0..359 ; « tour » fractionnaire pour la
-- géométrie : Turn = rot + fineRot / 15 (BuildGeometry.YawOf accepte un cran fractionnaire).

local Customization = require(script.Parent.Parent.Config.Customization)
local Limits = require(script.Parent.Parent.Config.Limits)

local PALETTE_SIZE = #Customization.Palette
local STEP_DEGREES = 360 / Limits.RotationSteps -- 15
local SLOTS = Limits.ColorSlots

local PALETTE_COLORS: { Color3 } = {}
for index, color in Customization.Palette do
	PALETTE_COLORS[index] = Color3.fromHex(color.hex)
end
table.freeze(PALETTE_COLORS)

local SLOT_SUFFIXES: { [string]: number } = table.freeze({ _Primary = 1, _Secondary = 2, _Accent = 3 })

local CustomizeRules = {}

CustomizeRules.PaletteSize = PALETTE_SIZE
CustomizeRules.Slots = SLOTS
CustomizeRules.SlotAttribute = "MET_ColorSlot" -- attribut d'une pièce recolorable (1..3)
CustomizeRules.BaseColorAttribute = "MET_BaseColor" -- couleur d'origine mémorisée sur la pièce (Color3)

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and math.floor(value) == value and value >= min and value <= max
end

-- ===== Couleurs =====

-- Indice de couleur ACCEPTABLE d'un client : entier 0..#Palette (0 = couleur d'origine).
function CustomizeRules.IsColorIndex(value: unknown): boolean
	return isInteger(value, 0, PALETTE_SIZE)
end

-- Les 3 emplacements d'une requête BuildPaint sont-ils tous dans la palette ? (critère 15 : hors palette = refus)
function CustomizeRules.IsValidColors(c1: unknown, c2: unknown, c3: unknown): boolean
	return CustomizeRules.IsColorIndex(c1) and CustomizeRules.IsColorIndex(c2) and CustomizeRules.IsColorIndex(c3)
end

-- Genre recolorable (BuildingKind ou "TBar") ?
function CustomizeRules.CanRecolor(kind: unknown): boolean
	return typeof(kind) == "string" and Customization.Recolorable[kind] == true
end

-- Couleurs « touche personnelle » : au moins un emplacement avec une couleur de la PALETTE (une valeur relue hors
-- palette ne compte pas : elle s'affiche comme la couleur d'origine).
function CustomizeRules.IsCustomized(colors: { number }?): boolean
	if colors == nil then
		return false
	end
	for slot = 1, SLOTS do
		local value = colors[slot]
		if isInteger(value, 1, PALETTE_SIZE) then
			return true
		end
	end
	return false
end

-- Couleur d'un indice de palette ; nil pour 0 (couleur d'origine) ou un indice hors palette.
function CustomizeRules.ColorOf(index: unknown): Color3?
	if isInteger(index, 1, PALETTE_SIZE) then
		return PALETTE_COLORS[index :: number]
	end
	return nil
end

-- Copie normalisée à 3 emplacements (valeur absente ou invalide -> 0).
function CustomizeRules.Normalize(colors: { number }?): { number }
	local result = table.create(SLOTS, 0)
	if colors then
		for slot = 1, SLOTS do
			local value = colors[slot]
			result[slot] = if isInteger(value, 0, Limits.SchemaMaxColor) then value :: number else 0
		end
	end
	return result
end

function CustomizeRules.Equal(a: { number }?, b: { number }?): boolean
	local na, nb = CustomizeRules.Normalize(a), CustomizeRules.Normalize(b)
	for slot = 1, SLOTS do
		if na[slot] ~= nb[slot] then
			return false
		end
	end
	return true
end

-- Attribut répliqué « c1,c2,c3 » (BuildingAttributes.Colors, LiftAttributes.Colors).
function CustomizeRules.ColorsText(colors: { number }?): string
	local values = CustomizeRules.Normalize(colors)
	local parts = table.create(SLOTS, "0")
	for slot = 1, SLOTS do
		parts[slot] = tostring(values[slot])
	end
	return table.concat(parts, ",")
end

-- Lecture méfiante de l'attribut « c1,c2,c3 » (client) : tout ce qui n'est pas un entier valide vaut 0.
function CustomizeRules.ParseColors(text: unknown): { number }
	local result = table.create(SLOTS, 0)
	if typeof(text) ~= "string" or #text > 64 then
		return result
	end
	local slot = 0
	for token in string.gmatch(text, "[^,]+") do
		slot += 1
		if slot > SLOTS then
			break
		end
		local value = tonumber(token)
		result[slot] = if isInteger(value, 0, Limits.SchemaMaxColor) then value :: number else 0
	end
	return result
end

-- Emplacement d'une pièce d'après son nom (convention de l'Art : suffixe _Primary / _Secondary / _Accent), nil sinon.
function CustomizeRules.SlotOfName(name: string): number?
	for suffix, slot in SLOT_SUFFIXES do
		if #name > #suffix and string.sub(name, -#suffix) == suffix then
			return slot
		end
	end
	return nil
end

-- Couleur à afficher pour une pièce de l'emplacement `slot` : couleur de palette choisie, sinon la couleur d'origine.
function CustomizeRules.DisplayColor(colors: { number }?, slot: number, original: Color3): Color3
	local value = if colors then colors[slot] else nil
	return CustomizeRules.ColorOf(value) or original
end

-- ===== Orientation au degré =====

-- Degrés ajoutés au cran : entier 0..Limits.FineRotationMax (absent = 0 : intention d'avant la tranche B).
function CustomizeRules.IsFineRot(value: unknown): boolean
	return value == nil or isInteger(value, 0, Limits.FineRotationMax)
end

local function normalizeDegrees(degrees: number): number
	if degrees ~= degrees or degrees == math.huge or degrees == -math.huge then
		return 0
	end
	return math.round(degrees) % 360
end

-- Orientation en degrés entiers 0..359.
function CustomizeRules.Degrees(rot: number, fineRot: number?): number
	return normalizeDegrees(rot * STEP_DEGREES + (fineRot or 0))
end

-- Degrés -> (cran 0..23, degrés ajoutés 0..14). Arrondi au degré.
function CustomizeRules.Split(degrees: number): (number, number)
	local value = normalizeDegrees(degrees)
	local rot = math.floor(value / STEP_DEGREES)
	return rot, value - rot * STEP_DEGREES
end

-- Cran fractionnaire pour la géométrie (BuildGeometry.YawOf, ObjectCFrame) : rot + fineRot / 15.
function CustomizeRules.Turn(rot: number, fineRot: number?): number
	return rot + (fineRot or 0) / STEP_DEGREES
end

-- Cran fractionnaire d'un objet posé (enregistrement serveur ou attributs lus par le client).
function CustomizeRules.TurnOf(placed: { rot: number, fineRot: number? }): number
	return CustomizeRules.Turn(placed.rot, placed.fineRot)
end

-- Appui bref sur L1 (-1) / R1 (+1) : cran de 15° suivant dans ce sens (une orientation fine est ramenée au cran
-- voisin : 37° -> 45° vers la droite, 30° vers la gauche). Renvoie des degrés 0..359.
function CustomizeRules.TapRotate(degrees: number, direction: number): number
	local value = normalizeDegrees(degrees)
	local notch = math.floor(value / STEP_DEGREES) * STEP_DEGREES
	if direction > 0 then
		return normalizeDegrees(notch + STEP_DEGREES)
	end
	if value ~= notch then
		return notch
	end
	return normalizeDegrees(notch - STEP_DEGREES)
end

-- Maintien de L1 / R1 : rien pendant Customization.HoldDelaySeconds, puis rotation continue de
-- FineSpeedDegreesPerSecond depuis `baseDegrees` (orientation au moment de l'appui, après le cran), arrondie au
-- FineStepDegrees. Renvoie des degrés 0..359.
function CustomizeRules.HoldRotate(baseDegrees: number, heldSeconds: number, direction: number): number
	local delay = Customization.HoldDelaySeconds
	if heldSeconds ~= heldSeconds or heldSeconds <= delay or direction == 0 then
		return normalizeDegrees(baseDegrees)
	end
	local sign = if direction > 0 then 1 else -1
	local turned = baseDegrees + sign * Customization.FineSpeedDegreesPerSecond * (heldSeconds - delay)
	local step = Customization.FineStepDegrees
	return normalizeDegrees(math.round(turned / step) * step)
end

-- Le maintien a-t-il dépassé le délai (rotation continue en cours) ?
function CustomizeRules.IsHolding(heldSeconds: number): boolean
	return heldSeconds > Customization.HoldDelaySeconds
end

return table.freeze(CustomizeRules)
