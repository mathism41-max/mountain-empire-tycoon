--!strict
-- HeritageBoltRules : réparation JOUÉE du téléski de Steve (DEC-110 technique 1, point-techniques-debut §2) : maintien du grand bouton (anneau, crans, vibration qui monte), lanternes qui s'allument une à une, arguments de la Remote HeritageBolt. Pur. Propriétaire : lead-luau-developer.
--
-- Déroulé (U1, scénario validé DEC-108 / DEC-110) :
-- 1. le joueur paie la plaque 3/3 « Gare » (TBar6) : réparation EN ATTENTE (HeritageLiftRules.RepairPending) ;
-- 2. près du téléski, un grand bouton rond « Maintiens pour réparer » (manette : R2 ; clavier : F ; souris et tactile :
--    maintenir le bouton) ; l'anneau se remplit en HoldSeconds, par crans (« clac » métallique et petite vibration à
--    chaque cran), la vibration continue monte ; lâcher fait redescendre l'anneau doucement (rien n'est perdu) ;
-- 3. anneau plein : coup sec, l'INTENTION HeritageBolt part (aucun argument) ; le serveur restaure le téléski, marque et
--    sauvegarde « Heritage » vu, puis annonce les lanternes (ProgressEvent « HeritageRepaired », count = lanternes) ;
-- 4. les lanternes s'allument une à une en remontant la ligne (LampTimes), une note de piano à chacune ; puis le
--    serveur envoie l'ordre de la cinématique « L'héritage » (après LampTimes(count) secondes, la même règle).
--
-- API :
--   HeritageBoltRules.Tuning                                   -- réglages (secondes, crans, vibration, distances)
--   HeritageBoltRules.NewHold(): Hold
--   HeritageBoltRules.Step(hold, held, dt): (Hold, number?)    -- nouvel état, cran franchi en montant (1..Notches)
--   HeritageBoltRules.Rumble(progress): number                 -- intensité de la vibration continue 0..1
--   HeritageBoltRules.NotchPitch(notch): number                -- hauteur du « clac » du cran (monte)
--   HeritageBoltRules.LampTimes(count): ({ number }, number)   -- instants d'allumage, durée totale avant la cinématique
--   HeritageBoltRules.LampPitch(index): number                 -- note de piano de la lanterne `index` (gamme montante)
--   HeritageBoltRules.Offer(pending, free, distance?): "Button" | "Marker" | nil
--   HeritageBoltRules.ValidBoltArgs(...): boolean              -- Remote HeritageBolt : AUCUN argument

export type Hold = {
	progress: number, -- 0..1
	notch: number, -- crans atteints (0..Notches)
	done: boolean, -- anneau plein (définitif)
}

export type Offer = "Button" | "Marker"

local HeritageBoltRules = {}

HeritageBoltRules.Tuning = table.freeze({
	HoldSeconds = 3, -- maintien complet (point-techniques-debut §2 : « Le maintien (3 s) »)
	ReleaseSeconds = 1.5, -- anneau plein -> vide quand on lâche (redescend « doucement »)
	Notches = 6, -- crans de la clé (un « clac » et une petite vibration chacun)
	MaxStep = 0.25, -- s : pas de temps borné (image lente, onglet en arrière-plan)
	RumbleMin = 0.12, -- vibration continue au début du maintien
	RumbleMax = 0.85, -- juste avant le coup sec final (intensité 1)
	RumbleEvery = 0.12, -- s entre deux impulsions de la vibration continue
	ButtonDistance = 45, -- studs (à plat) de la gare aval : le grand bouton s'affiche
	MarkerDistance = 400, -- studs : au-delà du bouton et en deçà, repère discret au-dessus du téléski
	LampFirstDelay = 0.8, -- s entre l'annonce du serveur et la 1re lanterne (le moteur toussote)
	LampStep = 0.45, -- s entre deux lanternes
	LampTail = 1.2, -- s après la dernière lanterne, avant l'ordre de la cinématique
	MaxLampSeconds = 7, -- durée totale bornée (lignes très longues : pas raccourci)
	MaxLamps = 24, -- borne de lecture (le serveur n'annonce jamais plus)
	CameraFovDrop = 10, -- degrés : la caméra « s'approche » pendant le maintien (rien si « Réduire les mouvements »)
	ResendSeconds = 6, -- s sans réponse du serveur : le bouton revient (intention perdue)
})

local T = HeritageBoltRules.Tuning

-- Gamme montante (demi-tons : do majeur) pour les crans et les lanternes.
local SCALE = { 0, 2, 4, 5, 7, 9, 11, 12, 14, 16, 17, 19 }

function HeritageBoltRules.NewHold(): Hold
	return { progress = 0, notch = 0, done = false }
end

local function finite(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

-- Avance le maintien de `dt` secondes. Renvoie le nouvel état (table neuve) et le cran franchi EN MONTANT (nil sinon).
-- Une fois plein, l'état ne bouge plus. `dt` non fini ou négatif : 0 ; borné à MaxStep.
function HeritageBoltRules.Step(hold: Hold, held: boolean, dt: number): (Hold, number?)
	if hold.done then
		return hold, nil
	end
	local step = if typeof(dt) == "number" and finite(dt) then math.clamp(dt, 0, T.MaxStep) else 0
	local rate = if held then 1 / T.HoldSeconds else -1 / T.ReleaseSeconds
	local progress = math.clamp(hold.progress + rate * step, 0, 1)
	local notch = math.clamp(math.floor(progress * T.Notches + 1e-9), 0, T.Notches)
	local crossed: number? = if notch > hold.notch then notch else nil
	return { progress = progress, notch = notch, done = progress >= 1 }, crossed
end

-- Vibration continue : légère au début, forte à la fin (courbe en puissance 1,5) ; 0 quand l'anneau est vide.
function HeritageBoltRules.Rumble(progress: number): number
	if typeof(progress) ~= "number" or not finite(progress) or progress <= 0 then
		return 0
	end
	local p = math.clamp(progress, 0, 1)
	return T.RumbleMin + (T.RumbleMax - T.RumbleMin) * p ^ 1.5
end

local function semitone(index: number): number
	local i = math.clamp(math.floor(index), 1, #SCALE)
	return 2 ^ (SCALE[i] / 12)
end

-- « Clac » du cran `notch` (1..Notches) : 0,9 puis monte d'une note par cran (borné 0,5..2 par Feedback).
function HeritageBoltRules.NotchPitch(notch: number): number
	return math.min(2, 0.9 * semitone(notch)) -- borne de Feedback (0,5..2) : plus de 9 crans restent à 2
end

-- Note de piano de la lanterne `index` : gamme montante en remontant la ligne (0,8 au pied).
function HeritageBoltRules.LampPitch(index: number): number
	return math.min(2, 0.8 * semitone(index)) -- 24 lanternes au plus : le haut de la gamme plafonne à 2
end

-- Instants d'allumage des `count` lanternes (depuis l'annonce du serveur) et durée totale avant l'ordre de la
-- cinématique. Pas raccourci pour tenir dans MaxLampSeconds. count invalide ou nul : aucune lanterne, LampTail seul.
function HeritageBoltRules.LampTimes(count: number): ({ number }, number)
	local n = if typeof(count) == "number" and finite(count) then math.clamp(math.floor(count), 0, T.MaxLamps) else 0
	if n == 0 then
		return {}, T.LampFirstDelay + T.LampTail
	end
	local step = T.LampStep
	local room = T.MaxLampSeconds - T.LampFirstDelay - T.LampTail
	if n > 1 and (n - 1) * step > room then
		step = math.max(0.1, room / (n - 1))
	end
	local times: { number } = {}
	for index = 1, n do
		times[index] = T.LampFirstDelay + (index - 1) * step
	end
	return times, times[n] + T.LampTail
end

-- Ce que le client propose : grand bouton (près de la gare aval), repère discret (plus loin), rien (pas en attente,
-- joueur occupé, distance inconnue ou trop loin).
function HeritageBoltRules.Offer(pending: boolean, free: boolean, distance: number?): Offer?
	if not pending or not free or typeof(distance) ~= "number" or not finite(distance) or distance < 0 then
		return nil
	end
	if distance <= T.ButtonDistance then
		return "Button"
	elseif distance <= T.MarkerDistance then
		return "Marker"
	end
	return nil
end

-- Remote HeritageBolt (validation Net, sous pcall) : l'intention ne porte AUCUN argument.
function HeritageBoltRules.ValidBoltArgs(...: unknown): boolean
	return select("#", ...) == 0
end

return table.freeze(HeritageBoltRules)
