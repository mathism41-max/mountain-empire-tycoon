--!strict
-- BootRules : règles PURES de la séquence au démarrage (UI/BootScreen) : qui voit l'avertissement et le bandeau « Nouveautés », progression RÉELLE du chargement, ordre des astuces, trajet du petit skieur sur la piste, résumé de la station d'un joueur qui revient, pluie de billets de la carte « Pendant ton absence ». Propriétaire : ui-ux.
-- Aucun service, aucune Instance : testé par tests/unit/BootSequence.spec.luau. Spécification : docs/ui/DEMARRAGE.md.
--
-- API :
--   BootRules.IsNewPlayer(seen): boolean                    -- arrivée jamais vue (même règle que CinematicController)
--   BootRules.NeedsWarning(seen, warningId): boolean         -- avertissement « flashs » jamais vu
--   BootRules.NewsDue(seen, newsId, newPlayer, declared): boolean
--   BootRules.MarksAfterBoot(seen, ids, newPlayer): { string } -- « déjà vu » à envoyer à la fin de la séquence
--   BootRules.Progress(state): number                        -- 0..1, somme pondérée d'étapes vérifiables
--   BootRules.Stage(state): Stage                            -- étiquette de l'étape en cours
--   BootRules.Step(shown, target, dt): number                -- barre affichée : ne recule jamais, vitesse bornée
--   BootRules.WarningAutoContinue(elapsed, touched, seconds): boolean
--   BootRules.WarningStep(visible, dt, maxStep): number       -- temps de lecture : images rendues seulement (gel exclu)
--   BootRules.WarningAcceptsInput(visible, guard): boolean    -- une pression ne ferme qu'après `guard` s de lecture
--   BootRules.WarningTimerFill(visible, seconds): number      -- minuteur 1 -> 0 d'après le temps lu
--   BootRules.SelectTips(defs, flags): { TipDef }            -- filtre par drapeaux (requires / untilOn)
--   BootRules.OrderTips(defs, seed): { TipDef }              -- mélange déterministe, alterne Astuce / Bientôt / Secret
--   BootRules.TipSeconds(text): number                       -- temps de lecture d'une astuce (6 à 7 s)
--   BootRules.TipsReadEnough(seen, currentFor, available, minTips, readSeconds): boolean -- assez d'astuces lues
--   BootRules.TimeCurve(elapsed, seconds): number            -- repli de la barre qui avance avec le temps (≤ 0,97)
--   BootRules.Target(lead, real, elapsed, seconds, handedOff): number -- cible de la barre (valeur du chargeur ou repli)
--   BootRules.LeadStage(value): Stage?                       -- étape donnée par le chargeur, si connue
--   BootRules.TrackPoint(t): (number, number)                -- point de la piste dans sa boîte (0..1, 0..1)
--   BootRules.TrackAngle(t, boxWidth, boxHeight): number     -- inclinaison du skieur (degrés)
--   BootRules.ReturnSummary(name, stars, skiers): Summary    -- valeurs assainies pour la carte de la station
--   BootRules.StarsGlyphs(stars): string                     -- « ★★★☆☆ » (toujours avec « 3 / 5 » à côté)
--   BootRules.BillRain(count, seed): { Bill }                -- billets de la carte d'absence (déterministe)

export type Stage = "Connect" | "Profile" | "Valley" | "Station" | "Ready"

export type LoadState = {
	gameLoaded: boolean, -- game:IsLoaded()
	dataLoaded: boolean, -- attribut DataState == "Loaded"
	settingsLoaded: boolean, -- SettingsController.IsLoaded()
	valleyReady: boolean, -- vallée présente chez le client ET occupée par ce joueur
	characterReady: boolean, -- personnage et HumanoidRootPart présents
	stationReady: boolean, -- dossier Station de sa vallée présent
	expectedModels: number?, -- attribut de vallée StationModels (nil : inconnu)
	presentModels: number, -- modèles de la station présents avec au moins une pièce
	queueMax: number, -- plus grande file de ContentProvider vue depuis le début
	queueNow: number, -- file actuelle de ContentProvider
	handedOff: boolean, -- le contrôleur d'arrivée a fini de charger la station
}

export type Summary = { name: string, stars: number, skiers: number }

export type Bill = {
	x: number, -- 0..1 : position horizontale de départ dans la carte
	delay: number, -- s avant de tomber
	fall: number, -- s de chute
	spin: number, -- degrés de rotation pendant la chute
	sway: number, -- -1..1 : dérive horizontale (part de la largeur)
	size: number, -- facteur de taille 0,8..1,2
}

type TipDef = { id: string, kind: string, requires: string?, untilOn: string? }

local BootRules = {}

-- Poids des étapes de la progression (somme = 1). Chaque étape est vérifiable dans le client, jamais inventée.
BootRules.Weights = table.freeze({
	game = 0.15,
	data = 0.25,
	settings = 0.05,
	valley = 0.1,
	character = 0.05,
	station = 0.05,
	models = 0.25,
	content = 0.1,
})

-- Barre affichée : rattrape la cible en ~0,2 s, jamais plus vite que MaxSpeed (part / s), ne recule jamais.
BootRules.MaxSpeed = 1.4
BootRules.Catch = 7

local SEEN_ARRIVAL = "Arrival"

local function finite(value: any): number?
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end

function BootRules.IsNewPlayer(seen: { [string]: any }): boolean
	return seen[SEEN_ARRIVAL] == nil
end

function BootRules.NeedsWarning(seen: { [string]: any }, warningId: string): boolean
	return warningId ~= "" and seen[warningId] == nil
end

-- `declared` : l'identifiant est accepté par le serveur (Config/Cinematics.SeenIds). Sinon jamais de bandeau : il
-- reviendrait à chaque session.
function BootRules.NewsDue(seen: { [string]: any }, newsId: string, newPlayer: boolean, declared: boolean): boolean
	return declared and not newPlayer and newsId ~= "" and seen[newsId] == nil
end

-- « Déjà vu » à envoyer : l'avertissement (vu ou passé) et le bandeau de la version (lu par un joueur qui revient,
-- ou sans objet pour un nouveau joueur : il découvre tout). Jamais un identifiant déjà présent ni vide.
function BootRules.MarksAfterBoot(
	seen: { [string]: any },
	ids: {
		warningId: string,
		newsId: string,
		warned: boolean,
		newsShown: boolean,
		newsDeclared: boolean,
	},
	newPlayer: boolean
): { string }
	local marks: { string } = {}
	if ids.warned and ids.warningId ~= "" and seen[ids.warningId] == nil then
		table.insert(marks, ids.warningId)
	end
	if ids.newsDeclared and ids.newsId ~= "" and seen[ids.newsId] == nil and (ids.newsShown or newPlayer) then
		table.insert(marks, ids.newsId)
	end
	return marks
end

-- Progression réelle : somme des étapes franchies ; modèles de la station au prorata du compte annoncé par le serveur ;
-- file de ContentProvider au prorata de la plus grande file vue. Fin du chargement par le contrôleur : 1.
function BootRules.Progress(state: LoadState): number
	if state.handedOff then
		return 1
	end
	local w = BootRules.Weights
	local total = 0
	if state.gameLoaded then
		total += w.game
	end
	if state.dataLoaded then
		total += w.data
	end
	if state.settingsLoaded then
		total += w.settings
	end
	if state.valleyReady then
		total += w.valley
	end
	if state.characterReady then
		total += w.character
	end
	if state.stationReady then
		total += w.station
		local expected = finite(state.expectedModels)
		local present = math.max(0, finite(state.presentModels) or 0)
		if expected ~= nil and expected > 0 then
			total += w.models * math.clamp(present / expected, 0, 1)
		elseif expected ~= nil and expected <= 0 then
			total += w.models -- station vide (nouveau joueur) : rien à attendre
		else
			-- Compte inconnu : chaque modèle vu fait avancer, sans jamais atteindre la fin (le contrôleur la donne).
			total += w.models * (present / (present + 12)) * 0.9
		end
	end
	local queueMax = math.max(0, finite(state.queueMax) or 0)
	local queueNow = math.max(0, finite(state.queueNow) or 0)
	if queueMax > 0 then
		total += w.content * math.clamp(1 - queueNow / queueMax, 0, 1)
	elseif state.gameLoaded then
		total += w.content -- rien en file : rien à charger
	end
	-- Jamais 100 % avant la fin donnée par le contrôleur (la barre attend la vraie fin).
	return math.clamp(total, 0, 0.97)
end

function BootRules.Stage(state: LoadState): Stage
	if state.handedOff then
		return "Ready"
	elseif not state.dataLoaded then
		return "Connect"
	elseif not (state.valleyReady and state.characterReady) then
		return "Profile"
	elseif not state.stationReady then
		return "Valley"
	end
	return "Station"
end

function BootRules.Step(shown: number, target: number, dt: number): number
	local s = finite(shown) or 0
	local t = finite(target) or s
	local d = math.max(0, finite(dt) or 0)
	if t <= s then
		return s
	end
	local gap = t - s
	local move = math.min(gap * math.min(1, d * BootRules.Catch), BootRules.MaxSpeed * d)
	-- Petit plancher : la barre ne s'arrête jamais à un cheveu de la cible.
	move = math.max(move, math.min(gap, 0.02 * d))
	return math.clamp(s + move, 0, 1)
end

function BootRules.WarningAutoContinue(elapsed: number, touched: boolean, seconds: number): boolean
	return not touched and (finite(elapsed) or 0) >= seconds
end

-- Test PS5 du créateur (2026-12-12, midi) : « l'avertissement reste moins d'une seconde ». Depuis le chargement allongé
-- (2026-12-11), il s'ouvre pendant que la carte se charge derrière : les images gèlent (2 à 3 s sans rendu) alors que
-- l'horloge avance, et les 3 s étaient écoulées avant d'avoir été VUES. Le temps lu ne compte donc que les images
-- rendues : chaque image ajoute au plus `maxStep` s (une image gelée de 2 s compte 0,1 s). Temps invalide : rien.
function BootRules.WarningStep(visible: number, dt: number, maxStep: number): number
	local v = math.max(0, finite(visible) or 0)
	local d = math.clamp(finite(dt) or 0, 0, math.max(0, finite(maxStep) or 0))
	return v + d
end

-- Une pression (Croix, Entrée, clic sur « Continuer ») ne ferme l'avertissement qu'après `guard` s de lecture : la
-- pression qui a passé l'écran précédent (ou un appui répété) ne le fait pas disparaître d'un coup.
function BootRules.WarningAcceptsInput(visible: number, guard: number): boolean
	return (finite(visible) or 0) >= (finite(guard) or 0)
end

-- Remplissage du minuteur (1 plein -> 0 vide) d'après le temps lu.
function BootRules.WarningTimerFill(visible: number, seconds: number): number
	local s = finite(seconds) or 0
	if s <= 0 then
		return 0
	end
	return math.clamp(1 - (finite(visible) or 0) / s, 0, 1)
end

function BootRules.SelectTips(defs: { TipDef }, flags: { [string]: any }): { TipDef }
	local kept: { TipDef } = {}
	for _, def in defs do
		local ok = true
		if def.requires ~= nil and flags[def.requires] ~= true then
			ok = false
		end
		if def.untilOn ~= nil and flags[def.untilOn] == true then
			ok = false
		end
		if ok then
			table.insert(kept, def)
		end
	end
	return kept
end

-- Générateur congruentiel (déterministe, sans math.random : même graine = même ordre, testable).
local function lcg(seed: number): () -> number
	local state = math.floor(math.abs(finite(seed) or 1)) % 2147483647
	if state == 0 then
		state = 1
	end
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function shuffled(list: { TipDef }, rand: () -> number): { TipDef }
	local copy = table.clone(list)
	for i = #copy, 2, -1 do
		local j = math.floor(rand() * i) + 1
		copy[i], copy[j] = copy[j], copy[i]
	end
	return copy
end

-- Ordre : Astuce, Bientôt, Astuce, Secret, puis on recommence ; une famille épuisée laisse sa place aux autres.
BootRules.Pattern = table.freeze({ "Tip", "Teaser", "Tip", "Secret" })

function BootRules.OrderTips(defs: { TipDef }, seed: number): { TipDef }
	local rand = lcg(seed)
	local byKind: { [string]: { TipDef } } = { Tip = {}, Teaser = {}, Secret = {} }
	for _, def in defs do
		local bucket = byKind[def.kind]
		if bucket then
			table.insert(bucket, def)
		end
	end
	for kind, bucket in byKind do
		byKind[kind] = shuffled(bucket, rand)
	end
	local ordered: { TipDef } = {}
	local cursor = 0
	while #ordered < #defs do
		local placed = false
		for _ = 1, #BootRules.Pattern do
			cursor = cursor % #BootRules.Pattern + 1
			local bucket = byKind[BootRules.Pattern[cursor]]
			if bucket and #bucket > 0 then
				table.insert(ordered, table.remove(bucket, 1) :: TipDef)
				placed = true
				break
			end
		end
		if not placed then
			break -- familles inconnues seulement : ignorées
		end
	end
	return ordered
end

-- Temps de lecture (demande du créateur du 2026-12-11 : « environ 6 à 7 s », chargement de 20 à 25 s) : 6 s, plus
-- 1 s pour 80 caractères au-delà de 40, plafonné à 7 s (UTF-8 compté en caractères).
BootRules.TipMinSeconds = 6
BootRules.TipMaxSeconds = 7

function BootRules.TipSeconds(text: string): number
	local count = if typeof(text) == "string" then (utf8.len(text) or #text) else 0
	return math.clamp(
		BootRules.TipMinSeconds + math.max(0, count - 40) / 80,
		BootRules.TipMinSeconds,
		BootRules.TipMaxSeconds
	)
end

-- Assez d'astuces lues pour finir le chargement : `seen` astuces montrées à l'écran (celle en cours comprise), la
-- dernière depuis `currentFor` s. Il en faut `minTips` (moins s'il y en a moins de disponibles), la dernière lue au
-- moins `readSeconds`. Aucune astuce disponible : rien à attendre.
function BootRules.TipsReadEnough(
	seen: number,
	currentFor: number,
	available: number,
	minTips: number,
	readSeconds: number
): boolean
	local count = math.max(0, finite(available) or 0)
	local need = math.min(math.max(0, finite(minTips) or 0), count)
	if need <= 0 then
		return true
	end
	local shown = finite(seen) or 0
	if shown > need then
		return true
	end
	return shown >= need and (finite(currentFor) or 0) >= (finite(readSeconds) or 0)
end

-- Courbe de repli de la barre (pas encore de valeur du chargeur) : avance avec le temps, vite au début puis en douceur
-- (ease-out quadratique), 0,97 au bout de `seconds` ; jamais 100 % (la vraie fin vient du contrôleur).
function BootRules.TimeCurve(elapsed: number, seconds: number): number
	local t = finite(elapsed) or 0
	local total = finite(seconds) or 0
	if total <= 0 then
		return 0.97
	end
	local x = math.clamp(t / total, 0, 1)
	return 0.97 * (1 - (1 - x) * (1 - x))
end

-- Cible de la barre. `lead` : valeur du chargeur d'arrivée (attribut, 0..1) ; absente ou invalide : étapes réelles
-- (`real`, BootRules.Progress) bornées par la courbe du temps (la barre ne file pas à 90 % puis ne s'arrête pas).
-- `handedOff` : fin connue -> 1.
function BootRules.Target(lead: any, real: number, elapsed: number, seconds: number, handedOff: boolean): number
	if handedOff then
		return 1
	end
	local given = finite(lead)
	if given ~= nil then
		return math.clamp(given, 0, 1)
	end
	return math.clamp(math.min(finite(real) or 0, BootRules.TimeCurve(elapsed, seconds)), 0, 0.97)
end

-- Étape donnée par le chargeur (attribut string) : seulement une étape connue, sinon nil (on garde la nôtre).
function BootRules.LeadStage(value: any): Stage?
	if value == "Connect" or value == "Profile" or value == "Valley" or value == "Station" or value == "Ready" then
		return value
	end
	return nil
end

-- Piste : descend de gauche à droite (haut à gauche -> bas à droite) avec deux petites bosses. Toujours en descente
-- (dérivée de y > 0) : 0,6 + 0,04 × 4π × cos(…) >= 0,6 - 0,51 > 0.
function BootRules.TrackPoint(t: number): (number, number)
	local a = math.clamp(finite(t) or 0, 0, 1)
	local y = 0.18 + 0.6 * a + 0.04 * math.sin(4 * math.pi * a)
	return a, y
end

function BootRules.TrackAngle(t: number, boxWidth: number, boxHeight: number): number
	local a = math.clamp(finite(t) or 0, 0, 1)
	local dy = 0.6 + 0.04 * 4 * math.pi * math.cos(4 * math.pi * a)
	local w = math.max(1, finite(boxWidth) or 1)
	local h = math.max(0, finite(boxHeight) or 0)
	return math.deg(math.atan2(dy * h, w))
end

function BootRules.ReturnSummary(name: any, stars: any, skiers: any): Summary
	local cleanName = if typeof(name) == "string" then string.gsub(name, "[%c]", "") else ""
	if utf8.len(cleanName) == nil then
		cleanName = ""
	end
	local s = finite(stars) or 0
	local k = finite(skiers) or 0
	return {
		name = cleanName,
		stars = math.clamp(math.floor(s), 0, 5),
		skiers = math.clamp(math.floor(k), 0, 999999),
	}
end

function BootRules.StarsGlyphs(stars: number): string
	local n = math.clamp(math.floor(finite(stars) or 0), 0, 5)
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

-- Pluie de billets : `count` billets (borné 0..40), départs étalés sur 0,6 s, chutes de 0,9 à 1,4 s.
function BootRules.BillRain(count: number, seed: number): { Bill }
	local n = math.clamp(math.floor(finite(count) or 0), 0, 40)
	local rand = lcg(seed)
	local bills: { Bill } = {}
	for i = 1, n do
		table.insert(bills, {
			x = 0.06 + 0.88 * ((i - 0.5) / n * 0.6 + rand() * 0.4),
			delay = rand() * 0.6,
			fall = 0.9 + rand() * 0.5,
			spin = (rand() - 0.5) * 120,
			sway = (rand() - 0.5) * 0.16,
			size = 0.8 + rand() * 0.4,
		})
	end
	return bills
end

return table.freeze(BootRules)
