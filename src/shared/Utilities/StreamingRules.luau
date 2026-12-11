--!strict
-- StreamingRules : règles PURES des correctifs du chargement par morceaux (audit docs/reports/perf-chargement-fable-2026-12-11.md) : hauteur des visiteurs sans cache d'échec, foule R15, téléports serveur, garde-fou des réglages du place, compteur d'instances par station, arrivée élargie, apparitions étalées et fondues. Propriétaire : lead-luau-developer.
--
-- Aucun service, aucune Instance : testé par tests/unit/Streaming.spec. Valeurs : Config/Streaming.
--
-- API :
--   StreamingRules.Ground(hitY, fallbackY, firstMissAt, now, config?): GroundResult       -- C-03
--   StreamingRules.CrowdMode(wantR15, count, preloaded, sinceStart, config?): CrowdMode   -- C-05
--   StreamingRules.ShouldPrestream(from, to, config?): boolean                            -- C-04
--   StreamingRules.WaitDeadline(acceptedAt, config?): number                              -- C-04
--   StreamingRules.ValueText(value): string                                               -- C-01
--   StreamingRules.SettingsDiff(read, expected): { string }                               -- C-01
--   StreamingRules.SettingsLine(read, order, diffs): string                               -- C-01
--   StreamingRules.StationAlert(wasOver, count, limit): ("Over" | "Back" | "None", boolean) -- C-14
--   StreamingRules.IsTouchOnly(touch, keyboard, gamepad): boolean                         -- C-02, C-16
--   StreamingRules.LoadTimeout(touchOnly, config?): number                                -- C-02, C-16
--   StreamingRules.FocusPoints(root, look, config?): { Vector3 }                          -- C-02
--   StreamingRules.Within(a, b, studs): boolean                                           -- C-02 (distance à plat)
--   StreamingRules.SliceContinue(done, elapsedMs, budgetMs): boolean                      -- C-06
--   StreamingRules.BudgetMs(touchOnly, config?): number                                   -- C-06
--   StreamingRules.FadeSeconds(reduced, config?): number                                  -- C-06
--   StreamingRules.FadeIn(t, duration): number    -- LocalTransparencyModifier d'un modèle qui apparaît (1 -> 0)

local Streaming = require(script.Parent.Parent.Config.Streaming)

export type GroundResult = {
	height: number, -- hauteur à utiliser cette image
	cache: boolean, -- vrai seulement pour un vrai point du terrain (jamais un échec)
	hide: boolean, -- figurant à ranger (sol pas encore chargé, délai de grâce en cours)
	firstMissAt: number?, -- premier échec à cette case (nil : sol trouvé)
	retryAt: number?, -- prochain rayon permis à cette case (nil : sol trouvé)
}

export type CrowdMode = "Hold" | "R15" | "Legacy"
export type StationAlert = "Over" | "Back" | "None"

local StreamingRules = {}

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and math.abs(value) < math.huge
end

-- C-03 : un rayon qui rate le terrain ne met JAMAIS de hauteur en cache. Tant que le sol manque depuis moins de
-- MissGraceSeconds, le figurant est rangé ; ensuite il est posé à la hauteur de repli (aucun figurant perdu pour la
-- session si une case n'a vraiment pas de terrain), toujours sans cache : un nouvel essai a lieu après RetrySeconds.
function StreamingRules.Ground(
	hitY: number?,
	fallbackY: number,
	firstMissAt: number?,
	now: number,
	config: Streaming.GroundConfig?
): GroundResult
	local cfg = config or Streaming.Ground
	if hitY ~= nil and finite(hitY) then
		return { height = hitY, cache = true, hide = false, firstMissAt = nil, retryAt = nil }
	end
	local first = if firstMissAt ~= nil and finite(firstMissAt) and firstMissAt <= now then firstMissAt else now
	local waiting = now - first < cfg.MissGraceSeconds
	return {
		height = fallbackY,
		cache = false,
		hide = waiting,
		firstMissAt = first,
		retryAt = now + cfg.RetrySeconds,
	}
end

-- C-05 : foule montrée en R15 seulement quand un gabarit existe ET que les gabarits sont préchargés ; au démarrage, la
-- foule attend au plus HoldSeconds (plus de bascule blocs -> R15 sous les yeux). Après ce délai : R15 dès qu'un
-- gabarit existe (préchargement trop long : on montre quand même), sinon l'ancien système.
function StreamingRules.CrowdMode(
	wantR15: boolean,
	count: number,
	preloaded: boolean,
	sinceStart: number,
	config: Streaming.CrowdConfig?
): CrowdMode
	if not wantR15 then
		return "Legacy"
	end
	local cfg = config or Streaming.Crowd
	local ready = finite(count) and count >= 1
	if ready and preloaded then
		return "R15"
	end
	if finite(sinceStart) and sinceStart < cfg.HoldSeconds then
		return "Hold"
	end
	return if ready then "R15" else "Legacy"
end

-- C-04 : préchargement de l'arrivée seulement pour un vrai voyage (au-delà de MinStuds) ; position de départ inconnue :
-- on précharge (prudence).
function StreamingRules.ShouldPrestream(from: Vector3?, to: Vector3, config: Streaming.TeleportConfig?): boolean
	local cfg = config or Streaming.Teleport
	if from == nil then
		return true
	end
	local gap = (to - from).Magnitude
	return gap ~= gap or gap > cfg.MinStuds
end

-- C-04 : heure (os.clock) au-delà de laquelle le personnage est déplacé même si le préchargement n'est pas fini.
function StreamingRules.WaitDeadline(acceptedAt: number, config: Streaming.TeleportConfig?): number
	local cfg = config or Streaming.Teleport
	return acceptedAt + cfg.MaxWaitSeconds
end

-- C-01 : texte d'une valeur lue (Enum par son nom, nombres arrondis, absent = « ? »).
function StreamingRules.ValueText(value: unknown): string
	if value == nil then
		return "?"
	end
	if typeof(value) == "EnumItem" then
		return (value :: EnumItem).Name
	end
	if typeof(value) == "number" then
		if value ~= value then
			return "NaN"
		end
		if math.abs(value) < 1e9 and value == math.floor(value) then
			return string.format("%d", value)
		end
		return string.format("%.2f", value)
	end
	return tostring(value)
end

-- C-01 : écarts entre les valeurs lues (texte) et attendues, triés par nom ; propriété illisible = écart.
function StreamingRules.SettingsDiff(
	read: { [string]: string },
	expected: { [string]: Streaming.ExpectedValue }
): { string }
	local names: { string } = {}
	for name in expected do
		table.insert(names, name)
	end
	table.sort(names)
	local diffs: { string } = {}
	for _, name in names do
		local want = StreamingRules.ValueText(expected[name])
		local got = read[name] or "?"
		if got ~= want then
			table.insert(diffs, `{name} = {got} (attendu {want})`)
		end
	end
	return diffs
end

-- C-01 : ligne de diagnostic `[Streaming]` (valeurs lues dans l'ordre donné, puis bilan des écarts).
function StreamingRules.SettingsLine(read: { [string]: string }, order: { string }, diffs: { string }): string
	local parts: { string } = {}
	for _, name in order do
		table.insert(parts, `{name}={read[name] or "?"}`)
	end
	local verdict = if #diffs == 0 then "conforme" else `{#diffs} écart(s) : {table.concat(diffs, " ; ")}`
	return `[Streaming] réglages du place : {table.concat(parts, ", ")} ; {verdict}`
end

-- C-14 : alerte au passage du plafond (une fois en montant, une fois en redescendant), pas à chaque compte.
-- Renvoie l'événement et le nouvel état « au-delà ».
function StreamingRules.StationAlert(wasOver: boolean, count: number, limit: number): (StationAlert, boolean)
	local over = finite(count) and count > limit
	if over and not wasOver then
		return "Over", true
	elseif wasOver and not over then
		return "Back", false
	end
	return "None", over
end

-- C-16 : téléphone ou tablette = tactile sans clavier ni manette (une manette branchée compte comme une console).
function StreamingRules.IsTouchOnly(touch: boolean, keyboard: boolean, gamepad: boolean): boolean
	return touch and not keyboard and not gamepad
end

function StreamingRules.LoadTimeout(touchOnly: boolean, config: Streaming.ArrivalConfig?): number
	local cfg = config or Streaming.Arrival
	return if touchOnly then cfg.LoadTimeoutTouch else cfg.LoadTimeout
end

-- C-02 : points lointains demandés au moteur avant la levée du voile, dans le champ de la caméra de jeu (derrière
-- l'avatar, regard à plat) : pour chaque distance, un point par écart d'angle. `look` nul : aucun point.
function StreamingRules.FocusPoints(root: Vector3, look: Vector3, config: Streaming.ArrivalConfig?): { Vector3 }
	local cfg = config or Streaming.Arrival
	local flat = Vector3.new(look.X, 0, look.Z)
	local points: { Vector3 } = {}
	if flat.Magnitude < 1e-3 then
		return points
	end
	local forward = flat.Unit
	for _, distance in cfg.FocusDistances do
		for _, angle in cfg.FocusAnglesDeg do
			local dir = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(forward)
			table.insert(points, root + dir * distance)
		end
	end
	return points
end

-- Distance à plat (X, Z) inférieure ou égale à `studs`.
function StreamingRules.Within(a: Vector3, b: Vector3, studs: number): boolean
	local dx, dz = a.X - b.X, a.Z - b.Z
	return dx * dx + dz * dz <= studs * studs
end

-- C-06 : travail étalé sur plusieurs images. Au moins un élément par image (jamais bloqué), puis tant que le temps
-- passé reste sous le budget.
function StreamingRules.SliceContinue(done: number, elapsedMs: number, budgetMs: number): boolean
	if done < 1 then
		return true
	end
	return finite(elapsedMs) and elapsedMs < budgetMs
end

function StreamingRules.BudgetMs(touchOnly: boolean, config: Streaming.AppearConfig?): number
	local cfg = config or Streaming.Appear
	return if touchOnly then cfg.BudgetMsTouch else cfg.BudgetMs
end

function StreamingRules.FadeSeconds(reduced: boolean, config: Streaming.AppearConfig?): number
	local cfg = config or Streaming.Appear
	return if reduced then cfg.FadeReducedSeconds else cfg.FadeSeconds
end

-- LocalTransparencyModifier d'un modèle qui apparaît : 1 (invisible) au départ, 0 à la fin, adouci (smoothstep).
-- Durée nulle ou temps invalide après le départ : visible tout de suite.
function StreamingRules.FadeIn(t: number, duration: number): number
	if not finite(t) or t >= duration or duration <= 0 then
		return 0
	end
	if t <= 0 then
		return 1
	end
	local u = t / duration
	return 1 - u * u * (3 - 2 * u)
end

return table.freeze(StreamingRules)
