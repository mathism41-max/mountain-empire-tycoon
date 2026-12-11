--!strict
-- StartKitRules : kit du début guidé (DEC-110, point-techniques-debut-2026-12-09 §1, §4, §5 ; technique 4 de l'oiseau) : ce qui est réveillé d'après les plaques achetées, trouvailles (clé de Steve, 3 secrets) et leur « déjà vu », portée d'inspection et de scintillement, battement d'ailes de l'oiseau, cadences des réveils. Pur. Propriétaire : lead-luau-developer.
--
-- Tout se lit dans l'état DÉJÀ répliqué (attributs Phase, PadsVisible, CinematicsSeen) : aucun nouveau champ sauvegardé,
-- aucune nouvelle Remote. Une trouvaille est un identifiant « déjà vu » (Config/Cinematics.SeenIds) envoyé par la Remote
-- CinematicSeen : aucun effet de jeu (ni argent, ni XP), même garantie que les aides du projecteur.
-- Plaques de la voie Work achetées : l'ordre de la voie est fixe (Config/EconomyProgression.Pads) et la plaque visible
-- est la 1re non achetée (PadRules.Visible) : toute plaque Work AVANT elle est achetée ; après le Réveil, toutes.
--
-- API :
--   StartKitRules.WorkBought(padId, visibleWork, phase): boolean
--   StartKitRules.Wake(visibleWork, phase): WakeState
--   StartKitRules.Finds / StartKitRules.SecretIds / StartKitRules.KeyId
--   StartKitRules.IsFind(id): boolean ; FoundCount(seen): number
--   StartKitRules.WordCount(line) ; LineAllowed(line): boolean  -- ≤ 6 mots, ni « grotte » ni « cristal »
--   StartKitRules.CanInspect(distance) ; CanSparkle(distance)
--   StartKitRules.WingAngle(t, reduced): number            -- radians, ± 35° à 3 battements / s ; 0 (plané) si réduit
--   StartKitRules.FoldAngle : number                        -- ailes repliées (posé)
--   StartKitRules.LetterTimes(text) ; BulbTimes(count)      -- instants du réveil de l'enseigne
--   StartKitRules.FlightSeconds(distance, reduced): number
--   StartKitRules.NearestIndex(points, target): number?      -- point le plus proche (bâche : panneau près de la plaque)
--   StartKitRules.GlanceTimeline(reduced): Glance            -- coup d'œil caméra sur la bâche (≈ 2,5 s)
--   StartKitRules.PivotNeedsFix(pivot, center, size): boolean -- pivot d'un modèle loin de ses pièces (WorldPivot non posé)
--   StartKitRules.GuideBirdShown(newStart): boolean        -- chocard guide posé ? (DEC-157 : jamais dans le nouveau début)
--   StartKitRules.ArrivalSpawnPoint(plate, spawn, distance): Vector2? -- apparition du 1er lancement près de la plaque
--   StartKitRules.SignVestige : string                     -- vestige du portique (Config/Heritage.Specs.StationSign)
--   StartKitRules.SignStanding(heritageAttribute): boolean  -- portique debout (client)
--   StartKitRules.WelcomeSignShown(states?): boolean        -- panneau d'accueil montré (serveur ; jamais avec le portique)
--   StartKitRules.WelcomeName(displayName, userName): string?  -- nom nettoyé, 20 caractères au plus
--   StartKitRules.WelcomeText(displayName, userName): string   -- « Bienvenue dans la station de <nom> »

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local HeritageRules = require(script.Parent.HeritageRules)
local HeritageTypes = require(script.Parent.Parent.Types.Heritage)
local StartKit = require(script.Parent.Parent.Config.StartKit)

export type WakeState = {
	tarpFallen: boolean, -- « Ouvrir la piste » : la bâche du panneau de départ est tombée
	signLit: boolean, -- « Venir 3 » : l'enseigne de la station est rallumée
	stepsCleared: number, -- « Venir 4 » à « Venir 7 » : couches de neige retirées de l'escalier (0..4)
	signSnowCleared: boolean, -- « Venir 8 » : la neige du toit de l'enseigne glisse (dernier palier de l'escalier)
}

local StartKitRules = {}

StartKitRules.TarpPad = "OpenSlope"
StartKitRules.SignPad = "Welcome3"
StartKitRules.StepPads = table.freeze({ "Welcome4", "Welcome5", "Welcome6", "Welcome7" }) -- couche A (bas) à D (haut)
StartKitRules.SignSnowPad = "Welcome8"
StartKitRules.KeyId = "SteveKey"
StartKitRules.SecretIds = table.freeze({ "SecretSnowman", "SecretCalendar", "SecretCarving" })
StartKitRules.Finds = table.freeze({ "SteveKey", "SecretSnowman", "SecretCalendar", "SecretCarving" })
StartKitRules.InspectRange = 8 -- studs : l'invite « Inspecter » apparaît (technique §1)
StartKitRules.SparkleRange = 20 -- studs : le scintillement discret d'un secret (§5)
StartKitRules.WingAmplitude = math.rad(35)
StartKitRules.WingHz = 3
StartKitRules.FoldAngle = math.rad(85)
StartKitRules.FlySpeed = 22 -- studs/s
StartKitRules.FlySpeedReduced = 12
StartKitRules.LetterStep = 0.12 -- s entre deux lettres de l'enseigne
StartKitRules.BulbStep = 0.18 -- s entre deux ampoules
StartKitRules.MaxLetters = 24

local WORK_ORDER: { [string]: number } = {}
do
	local index = 0
	for _, spec in EconomyProgression.Pads do
		if spec.lane == "Work" then
			index += 1
			WORK_ORDER[spec.id] = index
		end
	end
end

local FIND_SET: { [string]: boolean } = {}
for _, id in StartKitRules.Finds do
	FIND_SET[id] = true
end

function StartKitRules.WorkBought(padId: string, visibleWork: string?, phase: string?): boolean
	if phase ~= "Awakening" then
		return phase == "FreeBuild" -- profil pas encore publié (nil) : rien n'est réveillé
	end
	local mine = WORK_ORDER[padId]
	if mine == nil then
		return false
	end
	if visibleWork == nil or visibleWork == "" then
		return true -- voie Work vide pendant le Réveil : toutes ses plaques sont achetées
	end
	local current = WORK_ORDER[visibleWork]
	return current ~= nil and mine < current
end

function StartKitRules.Wake(visibleWork: string?, phase: string?): WakeState
	local cleared = 0
	for _, padId in StartKitRules.StepPads do
		if StartKitRules.WorkBought(padId, visibleWork, phase) then
			cleared += 1
		end
	end
	return {
		tarpFallen = StartKitRules.WorkBought(StartKitRules.TarpPad, visibleWork, phase),
		signLit = StartKitRules.WorkBought(StartKitRules.SignPad, visibleWork, phase),
		stepsCleared = cleared,
		signSnowCleared = StartKitRules.WorkBought(StartKitRules.SignSnowPad, visibleWork, phase),
	}
end

function StartKitRules.IsFind(id: unknown): boolean
	return typeof(id) == "string" and FIND_SET[id] == true
end

-- Secrets trouvés (« Trouvailles x / 3 », la clé n'est pas un secret).
function StartKitRules.FoundCount(seen: { [string]: any }): number
	local count = 0
	for _, id in StartKitRules.SecretIds do
		if seen[id] ~= nil then
			count += 1
		end
	end
	return count
end

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Mots d'une ligne d'inspection (§5 : 6 au plus) ; ponctuation seule ignorée (guillemets, points de suspension et
-- tirets typographiques retirés d'abord : leurs octets UTF-8 compteraient sinon comme une lettre).
local PUNCTUATION = { "«", "»", "…", "—", "–" }
function StartKitRules.WordCount(line: string): number
	local count = 0
	local cleaned = line
	for _, mark in PUNCTUATION do
		cleaned = string.gsub(cleaned, mark, " ")
	end
	for word in string.gmatch(cleaned, "%S+") do
		if string.find(word, "[%w\128-\255]") then
			count += 1
		end
	end
	return count
end

-- Bible §12 : jamais ces mots dans une ligne de secret.
StartKitRules.ForbiddenWords = table.freeze({ "grotte", "cristal" })

function StartKitRules.LineAllowed(line: unknown): boolean
	if typeof(line) ~= "string" or line == "" then
		return false
	end
	local lower = string.lower(line)
	for _, word in StartKitRules.ForbiddenWords do
		if string.find(lower, word, 1, true) then
			return false
		end
	end
	return StartKitRules.WordCount(line) <= 6
end

function StartKitRules.CanInspect(distance: number): boolean
	return finite(distance) and distance >= 0 and distance <= StartKitRules.InspectRange
end

function StartKitRules.CanSparkle(distance: number): boolean
	return finite(distance) and distance >= 0 and distance <= StartKitRules.SparkleRange
end

-- Angle d'une aile (radians) au temps `t` : sinus de ± 35° à 3 battements par seconde ; plané (0) si « Réduire les
-- mouvements ». L'aile droite prend l'opposé.
function StartKitRules.WingAngle(t: number, reduced: boolean): number
	if reduced or not finite(t) then
		return 0
	end
	return StartKitRules.WingAmplitude * math.sin(t * StartKitRules.WingHz * 2 * math.pi)
end

-- Durée d'un vol (s) : distance à vitesse constante, au moins 0,6 s, au plus 6 s.
function StartKitRules.FlightSeconds(distance: number, reduced: boolean): number
	if not finite(distance) or distance <= 0 then
		return 0.6
	end
	local speed = if reduced then StartKitRules.FlySpeedReduced else StartKitRules.FlySpeed
	return math.clamp(distance / speed, 0.6, 6)
end

-- Instants d'apparition des lettres (UTF-8 : une lettre accentuée compte pour une ; espaces sautés sans délai).
function StartKitRules.LetterTimes(text: string): { number }
	local times: { number } = {}
	if typeof(text) ~= "string" then
		return times
	end
	local t = 0
	local count = 0
	for _, code in utf8.codes(text) do
		count += 1
		if count > StartKitRules.MaxLetters then
			break
		end
		table.insert(times, t)
		if code ~= 32 then
			t += StartKitRules.LetterStep
		end
	end
	return times
end

function StartKitRules.BulbTimes(count: number, startAt: number?): { number }
	local times: { number } = {}
	local n = if finite(count) then math.clamp(math.floor(count), 0, 32) else 0
	local start = if startAt and finite(startAt) then startAt else 0
	for index = 1, n do
		table.insert(times, start + (index - 1) * StartKitRules.BulbStep)
	end
	return times
end

-- Play du 2026-12-10 : la bâche se posait sur le panneau du premier Slope_<id> trouvé, au HAUT d'une piste loin de la
-- plaque OpenSlope. Index du point le plus proche de `target` (premier en cas d'égalité ; NaN ignorés ; nil si vide).
function StartKitRules.NearestIndex(points: { Vector3 }, target: Vector3): number?
	local best: number? = nil
	local bestDistance = math.huge
	for index, point in points do
		local distance = (point - target).Magnitude
		if distance == distance and distance < bestDistance then
			best, bestDistance = index, distance
		end
	end
	return best
end

-- Coup d'œil caméra au haut de la piste à l'achat d'OpenSlope (décision du Studio Director, 2026-12-10), compté depuis
-- l'achat vu (même instant que le départ de la bâche) :
-- - normal : aller en fondu de caméra `goIn` s, tenue jusqu'à `backAt`, retour `back` s ; la glissade de la bâche
--   (TarpHoldSeconds .. + TarpSlideSeconds) tombe dans la tenue, avec `afterFall` s pour voir la bâche au sol ;
-- - Réduire les mouvements : plan FIXE, coupes sous un fondu au noir de `fade` s (aller et retour), aucun mouvement.
-- `total` ≈ 2,5 s. Passable à tout moment (Carré / E, toucher la ligne).
export type Glance = {
	reduced: boolean,
	goIn: number, -- normal : durée de l'aller (caméra) ; réduit : 0 (coupe)
	fade: number, -- réduit : fondu au noir avant chaque coupe ; normal : 0
	arriveAt: number, -- caméra posée sur le panneau
	backAt: number, -- début du retour
	back: number, -- durée du retour (normal) ; réduit : 0 (coupe)
	total: number,
	afterFall: number, -- s de tenue après la chute de la bâche
}

StartKitRules.GlanceGoIn = 0.6
StartKitRules.GlanceBack = 0.4
StartKitRules.GlanceFade = 0.25
StartKitRules.GlanceAfterFall = 0.6

function StartKitRules.GlanceTimeline(reduced: boolean, tarpHold: number?, tarpSlide: number?): Glance
	local fallAt = (tarpHold or 0.9) + (tarpSlide or 0.6)
	if reduced then
		local fade = StartKitRules.GlanceFade
		local backAt = fallAt + StartKitRules.GlanceAfterFall
		return {
			reduced = true,
			goIn = 0,
			fade = fade,
			arriveAt = fade,
			backAt = backAt,
			back = 0,
			total = backAt + 2 * fade,
			afterFall = StartKitRules.GlanceAfterFall,
		}
	end
	local backAt = fallAt + StartKitRules.GlanceAfterFall
	return {
		reduced = false,
		goIn = StartKitRules.GlanceGoIn,
		fade = 0,
		arriveAt = StartKitRules.GlanceGoIn,
		backAt = backAt,
		back = StartKitRules.GlanceBack,
		total = backAt + StartKitRules.GlanceBack,
		afterFall = StartKitRules.GlanceAfterFall,
	}
end

-- DEC-157 point 2 et point 5 (créateur, 2026-12-11) : le chocard guide ne sert à rien dans le nouveau début (les pas au
-- sol guident déjà) : il en est RETIRÉ (code gardé, rien de supprimé) et passe à une mise à jour (guide facultatif vers
-- les trouvailles et secrets de Steve). Ancien début (drapeau éteint) : inchangé.
StartKitRules.GuideBirdInNewStart = false

function StartKitRules.GuideBirdShown(newStart: boolean): boolean
	if newStart then
		return StartKitRules.GuideBirdInNewStart
	end
	return true
end

-- Même Play : le chocard (GuideBird) avait son pivot à l'origine du monde (WorldPivot jamais posé sur l'oiseau). Vrai
-- si le pivot est hors de la boîte des pièces agrandie de moitié (centre `center`, taille `size`).
function StartKitRules.PivotNeedsFix(pivot: Vector3, center: Vector3, size: Vector3): boolean
	local offset = pivot - center
	local half = size * 0.75 + Vector3.new(0.5, 0.5, 0.5)
	return math.abs(offset.X) > half.X or math.abs(offset.Y) > half.Y or math.abs(offset.Z) > half.Z
end

-- Apparition du premier lancement (Play du 2026-12-10 : 232 studs jusqu'à la 1re plaque). Point du plan local
-- (studs) à `distance` studs de `plate`, du côté de `spawn` (le joueur vient de là, la caméra posée derrière lui voit
-- la plaque) ; jamais au-delà du Spawn lui-même. nil si une entrée n'est pas finie ou si `distance` <= 0.
function StartKitRules.ArrivalSpawnPoint(plate: Vector2, spawn: Vector2, distance: number): Vector2?
	local values = { plate.X, plate.Y, spawn.X, spawn.Y, distance }
	for _, value in values do
		if value ~= value or value == math.huge or value == -math.huge then
			return nil
		end
	end
	if distance <= 0 then
		return nil
	end
	local away = spawn - plate
	local length = away.Magnitude
	if length < 1e-3 then
		return plate + Vector2.new(0, -distance) -- Spawn sur la plaque (gabarit cassé) : côté -Z, vers le village
	end
	return plate + away.Unit * math.min(distance, length)
end

-- ===== Portique « STATION DE STEVE », vestige à retirer (décision du créateur, 2026-12-10) =====
-- Vestige StationSign de Config/Heritage (dégagé comme la clôture). Debout : le portique est dessiné
-- (StartKitController) et le panneau d'accueil est caché ; retiré : plus de portique, le panneau d'accueil porte
-- « Bienvenue dans la station de <nom> » (CounterService). Jamais les deux à la fois.

StartKitRules.SignVestige = "StationSign"
StartKitRules.WelcomeNameMax = 20 -- caractères (DisplayName Roblox : 20 au plus)

-- Portique debout ? Lu dans l'attribut Heritage du propriétaire de la vallée (lecture méfiante : absent ou illisible =
-- debout, comme une ruine jamais touchée).
function StartKitRules.SignStanding(heritageAttribute: unknown): boolean
	return HeritageRules.FromAttribute(heritageAttribute)[StartKitRules.SignVestige] ~= "Cleared"
end

-- Panneau d'accueil montré ? (serveur : états sauvegardés ; nil = profil pas chargé -> caché, le portique est là).
function StartKitRules.WelcomeSignShown(states: HeritageTypes.SavedStates?): boolean
	if states == nil then
		return false
	end
	return (HeritageRules.StateOf(states, StartKitRules.SignVestige)) == "Cleared"
end

-- Nom affiché sur le panneau : caractères de contrôle retirés, espaces resserrés, UTF-8 valide, 20 caractères au plus.
-- Le DisplayName est déjà modéré par Roblox (skill roblox-text : aucun filtrage TextService pour un nom d'utilisateur) ;
-- repli sur le nom d'utilisateur, puis nil (texte sans nom).
function StartKitRules.WelcomeName(displayName: unknown, userName: unknown): string?
	for _, value in { displayName, userName } do
		if typeof(value) == "string" and utf8.len(value) ~= nil then
			local clean = string.gsub(string.gsub(value, "%c", " "), "%s+", " ")
			clean = string.match(clean, "^%s*(.-)%s*$") or ""
			if clean ~= "" then
				local out: { string } = {}
				for _, code in utf8.codes(clean) do
					if #out >= StartKitRules.WelcomeNameMax then
						break
					end
					table.insert(out, utf8.char(code))
				end
				return table.concat(out)
			end
		end
	end
	return nil
end

-- Texte du panneau d'accueil (Config/StartKit.WelcomeText, modèle « {name} » ; sans nom : WelcomeTextNoName).
function StartKitRules.WelcomeText(displayName: unknown, userName: unknown): string
	local name = StartKitRules.WelcomeName(displayName, userName)
	if name == nil then
		return StartKit.WelcomeTextNoName
	end
	-- gsub avec une fonction : un « % » dans le nom n'est jamais lu comme un motif.
	return (string.gsub(StartKit.WelcomeText, "{name}", function()
		return name
	end))
end

return table.freeze(StartKitRules)
