--!strict
-- VisitorMotion : règles PURES des routines animées des visiteurs (file du télésiège par rangées de 4 alignées sur les places, piétinement dans les files, assis sur le siège, virages et inclinaison à ski, pause au café, détail par distance). Propriétaire : lead-luau-developer.
-- Aucun service ni Instance (Vector3 / CFrame seulement). Testé par tests/unit/VisitorMotion.spec. Utilisé par
-- Controllers/VisitorController (AFFICHAGE seulement : le serveur simule, VisitorService et VisitorRules ne changent pas).
--
-- DEC-099 point 3 : file d'attente animée, montée assise sur le télésiège (siège du cycle déterministe, Utilities/
-- ChairCycle), descente à ski en virages, pause au café. Les figurants n'ont pas d'Humanoid (budget : 15 au plus) :
-- les gestes sont faits en code (jambes soudées tournées à la hanche, balancement, inclinaison), sans AnimationTrack.

local ChairCycle = require(script.Parent.ChairCycle)

local VisitorMotion = {}

-- Assis : jambes tournées vers l'avant à la hanche (rad) et pivot (sol des pieds debout) sous la place du siège.
VisitorMotion.SitAngle = math.rad(78)
VisitorMotion.SeatHipDrop = 2.4 -- studs : place (coussin) -> pivot du corps ; à régler en Play sur les modèles P9
-- File du télésiège : rangées de 4 (une par siège), RowSpacing studs entre deux rangées, FirstRow studs derrière la ligne.
VisitorMotion.RowSpacing = 2.6
VisitorMotion.FirstRow = 2.2
-- Piétinement dans les files : rotation (rad) et petit pas de côté (studs), période en secondes.
VisitorMotion.SwayYaw = math.rad(9)
VisitorMotion.SwayStep = 0.18
VisitorMotion.SwayPeriod = 3.4
-- Ski : virages en S autour de l'axe de la piste (amplitude studs, longueur d'onde studs), inclinaison maximale.
VisitorMotion.CarveAmplitude = 3.2
VisitorMotion.CarveWavelength = 34
VisitorMotion.CarveRoll = math.rad(14)
-- Café : petite gorgée (le buste se penche), période en secondes.
VisitorMotion.SipPitch = math.rad(7)
VisitorMotion.SipPeriod = 4.5
-- Détail par distance de la caméra : au-delà de GestureStuds, plus de gestes (position seulement) ; au-delà de
-- HideStuds, figurant rangé.
VisitorMotion.GestureStuds = 220
VisitorMotion.HideStuds = 650

export type ChairPhase = "Waiting" | "Seated" | "Arrived"

-- Phase d'un visiteur dont le siège est à l'abscisse s : avant l'embarquement (le siège fait encore le demi-tour aval ou
-- n'est pas arrivé), assis (montée), arrivé (le siège a passé le débarquement, le visiteur attend en haut).
function VisitorMotion.ChairPhase(loop: ChairCycle.Loop, s: number): ChairPhase
	if s >= loop.boardS and s <= loop.unloadS then
		return "Seated"
	elseif s > loop.unloadS and s < loop.downEnd then
		return "Arrived"
	end
	return "Waiting"
end

-- Abscisse « théorique » d'un visiteur sur la montée (t : avancement 0..1 de son étape minutée par le serveur).
function VisitorMotion.ChairProgressDistance(loop: ChairCycle.Loop, t: number): number
	return loop.boardS + (loop.unloadS - loop.boardS) * math.clamp(t, 0, 1)
end

-- Place 1..4 libre pour un visiteur (première libre ; 0 si les 4 sont prises).
function VisitorMotion.FreePlace(used: { [number]: boolean }): number
	for place = 1, 4 do
		if not used[place] then
			return place
		end
	end
	return 0
end

-- Rang n (0 = tête) de la file du télésiège : décalage (studs) dans le repère du siège à l'embarquement (X = place,
-- Z = derrière la ligne). `placeX` : abscisse X des 4 places (Config/ChairLift.SeatPlaces).
function VisitorMotion.ChairQueueOffset(rank: number, placeX: { number }): Vector3
	local row, column = rank // 4, rank % 4
	local x = placeX[column + 1] or 0
	return Vector3.new(x, 0, VisitorMotion.FirstRow + row * VisitorMotion.RowSpacing)
end

-- Piétinement (file d'attente, terrasse) : (rotation autour de +Y, pas de côté) à l'heure `now` pour ce visiteur.
function VisitorMotion.Sway(now: number, id: number): (number, number)
	local phase = (now / VisitorMotion.SwayPeriod + (id % 7) / 7) * 2 * math.pi
	return VisitorMotion.SwayYaw * math.sin(phase), VisitorMotion.SwayStep * math.sin(phase * 0.5)
end

-- Virage à ski : (décalage latéral en studs, inclinaison en rad) à la distance `along` (studs) parcourue sur la
-- piste ; nul aux deux bouts (départ et arrivée dans l'axe). `total` : longueur de la piste.
function VisitorMotion.Carve(along: number, total: number, id: number): (number, number)
	if total <= 0 or along ~= along then
		return 0, 0
	end
	local fade = math.clamp(math.min(along, total - along) / 12, 0, 1)
	local phase = (along / VisitorMotion.CarveWavelength + (id % 5) / 5) * 2 * math.pi
	local offset = VisitorMotion.CarveAmplitude * math.sin(phase) * fade
	-- Penché vers l'intérieur du virage : signe opposé à la courbure (dérivée seconde du décalage).
	local roll = -VisitorMotion.CarveRoll * math.sin(phase) * fade
	return offset, roll
end

-- Gorgée au café : inclinaison du buste (rad) à l'heure `now`.
function VisitorMotion.Sip(now: number, id: number): number
	local phase = (now / VisitorMotion.SipPeriod + (id % 3) / 3) % 1
	-- Courte gorgée (20 % de la période), puis repos.
	if phase > 0.2 then
		return 0
	end
	return VisitorMotion.SipPitch * math.sin(phase / 0.2 * math.pi)
end

-- ===== DEC-103 : petits gestes dans la file (affichage seulement) =====
-- Chaque visiteur a un geste à lui (tiré de son identifiant) : salut de la main, mains frottées contre le froid, ou
-- rien ; il le fait de temps en temps (GestureSeconds toutes les GesturePeriod secondes, décalé par visiteur).
-- « Réduire les mouvements » : aucun geste (l'appelant passe reduced = true).
VisitorMotion.GesturePeriod = 11
VisitorMotion.GestureSeconds = 2.4
VisitorMotion.WaveRaise = math.rad(150) -- bras levé (rotation autour de l'axe avant, à l'épaule)
VisitorMotion.WaveSwing = math.rad(22) -- amplitude du salut
VisitorMotion.WaveHz = 2.2
VisitorMotion.RubPitch = math.rad(65) -- avant-bras ramenés devant le buste
VisitorMotion.RubJitter = math.rad(7) -- petit frottement alterné
VisitorMotion.RubHz = 3.5
VisitorMotion.ShiverYaw = math.rad(2.5) -- frisson du corps (modèles sans bras séparés)

export type Gesture = "None" | "Wave" | "Rub"

-- Geste propre à ce visiteur (identifiant entier) : un tiers salue, un tiers se frotte les mains, un tiers rien.
function VisitorMotion.GestureKind(id: number): Gesture
	local n = math.floor(math.abs(id)) % 3
	return if n == 0 then "Wave" elseif n == 1 then "Rub" else "None"
end

-- Geste en cours à l'heure `now` : (geste, avancement 0..1 dans la fenêtre) ; "None" hors fenêtre ou si réduit.
function VisitorMotion.QueueGesture(now: number, id: number, reduced: boolean): (Gesture, number)
	if reduced or now ~= now then
		return "None", 0
	end
	local kind = VisitorMotion.GestureKind(id)
	if kind == "None" then
		return "None", 0
	end
	local offset = (math.floor(math.abs(id)) % 11) / 11 * VisitorMotion.GesturePeriod
	local within = (now + offset) % VisitorMotion.GesturePeriod
	if within > VisitorMotion.GestureSeconds then
		return "None", 0
	end
	return kind, within / VisitorMotion.GestureSeconds
end

-- Enveloppe douce d'un geste (0 au début et à la fin, 1 au milieu) : le bras monte, salue, redescend.
function VisitorMotion.GestureEnvelope(progress: number): number
	local p = math.clamp(progress, 0, 1)
	return math.clamp(math.min(p, 1 - p) / 0.2, 0, 1)
end

-- Angles du bras qui salue (repère de l'épaule : rotation autour de l'axe avant) à l'heure `now`.
function VisitorMotion.WaveAngle(progress: number, now: number): number
	local envelope = VisitorMotion.GestureEnvelope(progress)
	local swing = VisitorMotion.WaveSwing * math.sin(now * VisitorMotion.WaveHz * 2 * math.pi)
	return envelope * (VisitorMotion.WaveRaise + swing)
end

-- Mains frottées : (inclinaison des avant-bras vers l'avant, frottement alterné) ; modèles sans bras : frisson.
function VisitorMotion.RubAngles(progress: number, now: number): (number, number)
	local envelope = VisitorMotion.GestureEnvelope(progress)
	local jitter = VisitorMotion.RubJitter * math.sin(now * VisitorMotion.RubHz * 2 * math.pi)
	return envelope * VisitorMotion.RubPitch, envelope * jitter
end

function VisitorMotion.Shiver(progress: number, now: number): number
	local envelope = VisitorMotion.GestureEnvelope(progress)
	return envelope * VisitorMotion.ShiverYaw * math.sin(now * VisitorMotion.RubHz * 2 * math.pi)
end

return table.freeze(VisitorMotion)
