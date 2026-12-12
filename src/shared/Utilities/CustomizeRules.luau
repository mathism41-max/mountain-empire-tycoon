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
local Features = require(script.Parent.Parent.Config.Features)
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

-- DEC-166 : le choix des couleurs est-il ouvert au joueur (drapeau Config/Features.BuildingColors) ? `enabled`
-- remplace le drapeau (tests : les deux modes sont vérifiés).
function CustomizeRules.ColorsEnabled(enabled: boolean?): boolean
	local on = if enabled == nil then Features.BuildingColors else enabled
	return on == true
end

-- DEC-166 : le choix des couleurs est-il PROPOSÉ pour cet objet (touche R3 / C, bouton tactile « Couleurs ») ? Faux
-- quand le drapeau est éteint, quel que soit l'objet. `kind` accepte "Lift" (téléski visé, recoloré comme "TBar").
function CustomizeRules.ColorsOffered(kind: unknown, enabled: boolean?): boolean
	return CustomizeRules.ColorsEnabled(enabled) and CustomizeRules.CanRecolor(if kind == "Lift" then "TBar" else kind)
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

-- B6 (CONSTRUCTION_ENCADREE §4.5) : cran d'un décor, multiple de Customization.DecorStepCrans (45°).
function CustomizeRules.IsDecorRot(rot: unknown): boolean
	return isInteger(rot, 0, Limits.RotationSteps - 1) and (rot :: number) % Customization.DecorStepCrans == 0
end

-- B6 : appui sur L1 (-1) / R1 (+1) en pose de décor : 45° dans ce sens. Un cran hors de la grille de 45° (ancien
-- objet) est d'abord ramené au cran de 45° voisin dans ce sens. Renvoie un cran 0..23 multiple de DecorStepCrans.
function CustomizeRules.DecorRotate(rot: number, direction: number): number
	local stepCrans = Customization.DecorStepCrans
	local steps = Limits.RotationSteps
	local value = if rot == rot then math.floor(rot) % steps else 0
	local base = math.floor(value / stepCrans) * stepCrans
	if direction > 0 then
		return (base + stepCrans) % steps
	elseif direction < 0 then
		return if value ~= base then base else (base - stepCrans) % steps
	end
	return base
end

return table.freeze(CustomizeRules)
