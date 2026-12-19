--!strict
-- R15Rules : règles pures des personnages R15 (DEC-115) : réglage actif ou repli, apparence d'un visiteur (déterministe), clip à jouer selon ce qu'il fait, repli d'un clip absent, budget d'animation par distance et par nombre, vitesse du clip de marche, clés de pool. Propriétaire : lead-luau-developer.
--
-- API :
--   R15Rules.Enabled(mode, templateCount): boolean
--   R15Rules.AppearanceOf(id, count): number               -- 1..count, stable pour un même visiteur
--   R15Rules.Key(appearance): string ; R15Rules.ParseKey(key): number?
--   R15Rules.Clip(state): ClipKey                           -- Sit > Ski (hors file) > Run > Walk > geste > Queue > Idle
--   R15Rules.Priority(clip): ClipPriority                   -- priorité de lecture (Config ClipPriority, sinon Core)
--   R15Rules.Looped(clip): boolean                          -- tout en boucle sauf Wave (joué une fois)
--   R15Rules.ClipSources(clip): (string?, string?)          -- (animation à charger, repli si elle ne se charge pas)
--   R15Rules.LoadFailed(length, ageSeconds): boolean        -- piste toujours vide après LoadTimeoutSeconds
--   R15Rules.SkiSpeed(studsPerSecond): number               -- vitesse de lecture du clip Ski (0,75..1,3, pas de 0,05)
--   R15Rules.GestureAsset(name): (string?, GestureSpec?)    -- geste nommé (Config Gestures) : identifiant et réglage
--   R15Rules.ClipAsset(id): string?                         -- identifiant numérique publié -> "rbxassetid://n" (0 : nil)
--   R15Rules.RunSpeed(studsPerSecond): number               -- vitesse de lecture du clip Run (0,6..1,5)
--   R15Rules.Resolve(clip, available): ClipKey?             -- clip lui-même, sinon son repli, sinon Idle, sinon nil
--   R15Rules.Cutoff(distances): number                      -- distance d'animation de l'image : les MaxAnimated plus proches
--   R15Rules.Animated(distance, animatedSoFar, cutoff?): boolean -- animer ce figurant ? (distance, plus proches, plafond)
--   R15Rules.SeatHeight(rootToHip, thighThickness): number  -- assis : centre de la racine au-dessus du coussin
--   R15Rules.Detail(distance, wasDetailed): boolean        -- skis (et accessoires) montrés ? hystérésis DetailStuds
--   R15Rules.VisibleFor(skiers): number                     -- DEC-117 : figurants montrés selon la taille de la station
--   R15Rules.VisibleBudget(r15, economyMax, skiers): number -- R15 : VisibleFor ; ancien système : economyMax
--   R15Rules.TouchBudget(budget, view, touchMax, lowMax): number -- appareils tactiles : 15 au plus
--   R15Rules.VisibleCeiling(economyMax): number             -- plus grand nombre possible (pool, contrôle serveur)
--   R15Rules.WalkSpeed(studsPerSecond): number              -- vitesse de lecture du clip Walk (0,5..1,6)
--   R15Rules.NpcTag / NpcClipAttribute                      -- figurants fixes du serveur (CharacterRigService.NewFigure)
--   R15Rules.NpcClip(value): ClipKey                        -- clip lu dans l'attribut (inconnu : Idle)
--   R15Rules.NamedLook(key, jacket?): Look?                 -- couleurs d'un personnage nommé, veste remplacée
--   R15Rules.NpcAnimated(distance, reduced): boolean        -- PNJ animé ? (AnimateStuds ; jamais si mouvements réduits)

local CharacterRigs = require(script.Parent.Parent.Config.CharacterRigs)

export type ClipKey = CharacterRigs.ClipKey

export type ClipState = {
	seated: boolean,
	onSkis: boolean,
	walking: boolean,
	gesture: string?, -- "Wave" (VisitorMotion.QueueGesture) ; autre chose : ignoré
	queued: boolean,
	running: boolean?, -- à pied plus vite que CharacterRigs.RunSpeedMin (visiteur pressé)
}

local R15Rules = {}

R15Rules.KeyPrefix = "R15:"

local function finite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function R15Rules.Enabled(mode: unknown, templateCount: unknown): boolean
	return mode == "R15" and finite(templateCount) and (templateCount :: number) >= 1
end

-- Multiplication modulo 2^32 sans perte (les doubles sont exacts jusqu'à 2^53 : produit coupé en deux moitiés).
local function mul32(a: number, b: number): number
	local high = ((a // 65536) * b) % 65536
	return (high * 65536 + (a % 65536) * b) % 4294967296
end

-- Apparence d'un visiteur : hachage entier « lowbias32 » (bit32) de son identifiant, stable et bien mélangé (deux
-- visiteurs voisins ont des apparences indépendantes, quel que soit le nombre de gabarits).
function R15Rules.AppearanceOf(id: number, count: number): number
	if not finite(count) or count < 1 then
		return 1
	end
	local n = math.floor(count)
	local x = (if finite(id) then math.abs(math.floor(id)) else 0) % 4294967296
	x = bit32.bxor(x, bit32.rshift(x, 16))
	x = mul32(x, 0x7feb352d)
	x = bit32.bxor(x, bit32.rshift(x, 15))
	x = mul32(x, 0x846ca68b)
	x = bit32.bxor(x, bit32.rshift(x, 16))
	return x % n + 1
end

function R15Rules.Key(appearance: number): string
	return `{R15Rules.KeyPrefix}{math.max(1, math.floor(appearance))}`
end

function R15Rules.ParseKey(key: unknown): number?
	if typeof(key) ~= "string" or string.sub(key, 1, #R15Rules.KeyPrefix) ~= R15Rules.KeyPrefix then
		return nil
	end
	local value = tonumber(string.sub(key, #R15Rules.KeyPrefix + 1))
	if value == nil or value < 1 or value % 1 ~= 0 then
		return nil
	end
	return value
end

-- Sur les skis DANS une file (téléski, télésiège : VisitorController, étapes de file) : piétinement Queue (ou le
-- salut), pas la position de glisse ; Ski seulement en glisse (pistes, remontée).
function R15Rules.Clip(state: ClipState): ClipKey
	if state.seated then
		return "Sit"
	elseif state.onSkis then
		if not state.queued then
			return "Ski"
		end
		return if state.gesture == "Wave" then "Wave" else "Queue"
	elseif state.walking and state.running == true then
		return "Run"
	elseif state.walking then
		return "Walk"
	elseif state.gesture == "Wave" then
		return "Wave"
	elseif state.queued then
		return "Queue"
	end
	return "Idle"
end

-- `available[clip]` vrai si une animation (Blender ou défaut de Roblox) existe pour ce clip.
function R15Rules.Resolve(clip: ClipKey, available: { [string]: boolean }): ClipKey?
	if available[clip] then
		return clip
	end
	local fallback = (CharacterRigs.ClipFallback :: { [string]: string })[clip]
	if fallback and available[fallback] then
		return fallback :: ClipKey
	end
	if available.Idle then
		return "Idle"
	end
	return nil
end

-- Distance limite d'animation pour cette image : les MaxAnimated figurants les plus PROCHES de la caméra (distances de
-- l'image précédente), jamais au-delà d'AnimateStuds. Moins de MaxAnimated figurants près : AnimateStuds.
function R15Rules.Cutoff(distances: { number }): number
	local near: { number } = {}
	for _, distance in distances do
		if finite(distance) and distance >= 0 and distance <= CharacterRigs.AnimateStuds then
			table.insert(near, distance)
		end
	end
	if #near <= CharacterRigs.MaxAnimated then
		return CharacterRigs.AnimateStuds
	end
	table.sort(near)
	return near[CharacterRigs.MaxAnimated]
end

function R15Rules.Animated(distance: number, animatedSoFar: number, cutoff: number?): boolean
	if not finite(distance) or distance < 0 then
		return false
	end
	local limit = CharacterRigs.AnimateStuds
	if cutoff ~= nil and finite(cutoff) and cutoff >= 0 then
		limit = math.min(limit, cutoff)
	end
	return distance <= limit and animatedSoFar < CharacterRigs.MaxAnimated
end

-- Assis (clip Sit : cuisses à l'horizontale, buste droit) : la racine est au-dessus du coussin de la distance racine ->
-- hanche plus une demi-épaisseur de cuisse. Valeurs absurdes : 1,3 stud (R15 par défaut).
function R15Rules.SeatHeight(rootToHip: number, thighThickness: number): number
	if not finite(rootToHip) or not finite(thighThickness) or thighThickness < 0 then
		return 1.3
	end
	local height = rootToHip + thighThickness / 2
	if height < 0.3 or height > 3 then
		return 1.3
	end
	return height
end

-- Détail d'un figurant lointain (skis, accessoires) : caché au-delà de DetailStuds, remontré en deçà de
-- DetailStuds * DetailHysteresis (pas de clignotement à la limite).
function R15Rules.Detail(distance: number, wasDetailed: boolean): boolean
	if not finite(distance) or distance < 0 then
		return wasDetailed
	end
	if wasDetailed then
		return distance <= CharacterRigs.DetailStuds
	end
	return distance <= CharacterRigs.DetailStuds * CharacterRigs.DetailHysteresis
end

-- DEC-117 : figurants montrés selon le nombre de skieurs de la station (courbe CharacterRigs.VisibleCurve, linéaire
-- entre les points, constante après le dernier), jamais plus que les skieurs ni que VisibleMax (plafond PS5).
function R15Rules.VisibleFor(skiers: number): number
	if not finite(skiers) or skiers <= 0 then
		return 0
	end
	local curve = CharacterRigs.VisibleCurve
	local value = curve[#curve].visible
	for index, point in curve do
		if skiers <= point.skiers then
			if index == 1 then
				value = point.visible
			else
				local before = curve[index - 1]
				local k = (skiers - before.skiers) / (point.skiers - before.skiers)
				value = before.visible + (point.visible - before.visible) * k
			end
			break
		end
	end
	return math.max(0, math.min(math.floor(value + 1e-9), math.floor(skiers), CharacterRigs.VisibleMax))
end

function R15Rules.VisibleBudget(r15: boolean, economyMax: number, skiers: number): number
	if r15 then
		return R15Rules.VisibleFor(skiers)
	end
	return economyMax
end

-- Décision du créateur (2026-12-17) : sur appareil tactile, `touchMax` figurants au plus, même avec une manette branchée
-- à un téléphone (`touchOnly` : écran tactile sans souris) ; qualité basse : `lowMax`. PC et console : budget inchangé.
export type TouchView = { device: string, touchOnly: boolean, lowQuality: boolean }
function R15Rules.TouchBudget(budget: number, view: TouchView, touchMax: number, lowMax: number): number
	if view.device ~= "Touch" and not view.touchOnly then
		return budget
	end
	return math.min(budget, if view.lowQuality then lowMax else touchMax)
end

function R15Rules.VisibleCeiling(economyMax: number): number
	return math.max(economyMax, CharacterRigs.VisibleMax)
end

function R15Rules.ClipAsset(id: unknown): string?
	if not finite(id) or (id :: number) <= 0 or (id :: number) % 1 ~= 0 then
		return nil
	end
	return `rbxassetid://{string.format("%d", id :: number)}`
end

function R15Rules.RunSpeed(studsPerSecond: number): number
	if not finite(studsPerSecond) or studsPerSecond <= 0 then
		return 1
	end
	return math.clamp(studsPerSecond / CharacterRigs.RunClipSpeed, 0.6, 1.5)
end

-- Clip Ski : glisse sur place ; seul le rythme du balancement suit la vitesse (SkiClipSpeed), borné et arrondi au
-- 0,05 (pas d'AdjustSpeed à chaque image pour un bruit de vitesse).
function R15Rules.SkiSpeed(studsPerSecond: number): number
	if not finite(studsPerSecond) or studsPerSecond <= 0 then
		return 1
	end
	local speed = math.clamp(studsPerSecond / CharacterRigs.SkiClipSpeed, 0.75, 1.3)
	return math.floor(speed * 20 + 0.5) / 20
end

local PRIORITIES: { [string]: boolean } = { Core = true, Idle = true, Movement = true, Action = true }

function R15Rules.Priority(clip: string): CharacterRigs.ClipPriority
	local value = (CharacterRigs.ClipPriority :: { [string]: string })[clip]
	if value ~= nil and PRIORITIES[value] then
		return value :: CharacterRigs.ClipPriority
	end
	return "Core"
end

-- Gestes joués une fois (Wave et les gestes Action du lot 2) ; tout le reste en boucle.
function R15Rules.Looped(clip: string): boolean
	return CharacterRigs.Lot2.OneShots[clip] == nil
end

-- (animation à charger, repli si elle ne se charge pas) : clip Blender d'abord, animation par défaut de Roblox en
-- repli ; sans clip Blender, l'animation par défaut directement (aucun repli de plus) ; rien : (nil, nil).
function R15Rules.ClipSources(clip: string): (string?, string?)
	local blender = R15Rules.ClipAsset((CharacterRigs.Clips :: { [string]: number })[clip])
	local default: string? = (CharacterRigs.DefaultClips :: { [string]: string })[clip]
	if default == "" then
		default = nil
	end
	if blender then
		return blender, default
	end
	return default, nil
end

-- Piste toujours sans durée (asset refusé ou introuvable) après LoadTimeoutSeconds : chargement raté.
function R15Rules.LoadFailed(length: number, ageSeconds: number): boolean
	if not finite(ageSeconds) then
		return false
	end
	return (not finite(length) or length <= 0) and ageSeconds >= CharacterRigs.LoadTimeoutSeconds
end

export type PreloadVerdict = "Loaded" | "Refused" | "Retry" | "Pending"

-- Relecture QA S2-2 (2026-12-10) : statut du préchargement (ContentProvider, nom de Enum.AssetFetchStatus) d'un clip
-- de l'Art : "Loaded" (Success) ; "Refused" (Failure : refus définitif, droits ou modération) ; "Retry" (TimedOut :
-- connexion lente, nouvel essai plus tard, jamais un abandon pour la session) ; "Pending" (autre statut).
function R15Rules.PreloadVerdict(statusName: unknown): PreloadVerdict
	if statusName == "Success" then
		return "Loaded"
	elseif statusName == "Failure" then
		return "Refused"
	elseif statusName == "TimedOut" then
		return "Retry"
	end
	return "Pending"
end

-- Piste toujours vide : chargement raté ? Jamais tant que le préchargement du clip est en cours ; sinon le délai
-- LoadTimeoutSeconds part de la plus tardive des deux dates (piste créée, préchargement terminé).
function R15Rules.TrackTimedOut(
	length: number,
	now: number,
	bornAt: number,
	preloadPending: boolean,
	preloadDoneAt: number?
): boolean
	if preloadPending or not finite(now) or not finite(bornAt) then
		return false
	end
	local from = bornAt
	if preloadDoneAt ~= nil and finite(preloadDoneAt) and preloadDoneAt > from then
		from = preloadDoneAt
	end
	return R15Rules.LoadFailed(length, now - from)
end

-- Délai (s) avant le `attempt`-ième nouvel essai de préchargement (1 = premier) ; nil : plus d'essai.
function R15Rules.PreloadRetryDelay(attempt: number): number?
	if not finite(attempt) or attempt < 1 then
		return nil
	end
	return CharacterRigs.PreloadRetrySeconds[math.floor(attempt)]
end

-- Relecture QA 2, S2-3 (2026-12-10) : piste PÉRIMÉE = toujours vide (`length` <= 0) alors que sa surveillance est
-- finie (`watched` faux : le délai a déjà été constaté). À détruire et recharger au prochain Play, jamais reprise telle
-- quelle (un clip de l'Art rétabli après un repli ne doit pas rejouer l'ancienne piste vide).
function R15Rules.StaleTrack(length: number, watched: boolean): boolean
	if watched then
		return false
	end
	return not finite(length) or length <= 0
end

-- Relecture QA 2, S3-11 : tour suivant de la surveillance d'une piste vide. Les tours passés pendant le préchargement
-- du clip ne comptent pas (sinon la surveillance s'épuisait avant le verdict d'un préchargement long).
function R15Rules.WatchRound(round: number, preloadPending: boolean): number
	if preloadPending then
		return round
	end
	return round + 1
end

-- Relecture QA 2, S3-11 : préchargement « TimedOut ». Clip encore sur l'animation de l'Art (et pas refusé) :
-- "Fallback" = repli TEMPORAIRE tout de suite (giveUp avec nouvel essai) ; sinon "Retry" seul (repli déjà posé).
function R15Rules.TimedOutAction(onOriginal: boolean, isRefused: boolean): "Fallback" | "Retry"
	if onOriginal and not isRefused then
		return "Fallback"
	end
	return "Retry"
end

-- Relecture QA S2-1 (2026-12-10) : un clip qui bascule (repli, ou retour du clip de l'Art) est rejoué sur les rigs qui
-- le jouent (`current`) ou le demandent (`wanted`, joué par son repli), même s'ils ne reçoivent qu'un seul Play.
function R15Rules.ShouldReplay(current: string?, wanted: string?, clip: string): boolean
	return current ~= nil and (current == clip or wanted == clip)
end

-- ===== Lot 2 (2026-12-10 soir) : chute, téléski, mains froides, chocolat, guichetier =====

local function smoothstep(x: number): number
	local c = math.clamp(x, 0, 1)
	return c * c * (3 - 2 * c)
end

-- Clip d'un visiteur selon son étape : à la perche du téléski -> TBarRide ; à la buvette, à l'arrêt -> DrinkCocoa ;
-- sinon le clip de base (R15Rules.Clip). Assis (télésiège) : toujours Sit.
function R15Rules.StageClip(base: ClipKey, onTBar: boolean, atCocoa: boolean): ClipKey
	if base == "Sit" then
		return base
	elseif onTBar then
		return "TBarRide"
	elseif atCocoa and (base == "Idle" or base == "Queue") then
		return "DrinkCocoa"
	end
	return base
end

-- Une chute commence-t-elle ? `roll` 0..1 tiré une fois par descente ; `t` avancement 0..1 ; `stageSeconds` durée de
-- la descente. Il faut qu'il reste le temps de tomber, de se relever et de rattraper sa place avant le bas.
function R15Rules.FallStarts(roll: number, t: number, stageSeconds: number): boolean
	local cfg = CharacterRigs.Lot2.Fall
	if not finite(roll) or not finite(t) or not finite(stageSeconds) or stageSeconds <= 0 then
		return false
	end
	if roll >= cfg.ChanceShare or t < cfg.FromProgress or t > cfg.ToProgress then
		return false
	end
	local needed = CharacterRigs.Lot2.OneShots.FallGetUp + cfg.RecoverSeconds + cfg.MarginSeconds
	return (1 - t) * stageSeconds >= needed
end

-- Relecture QA 2, S3-16 : part de l'étape restante (après la chute) à partir de laquelle le skieur rattrape sa place
-- quoi qu'il arrive : si la descente accélère (boost), l'écart est rattrapé AVANT la fin de l'étape (plus de saut).
local FALL_CATCHUP_FROM = 0.6

-- Avancement MONTRÉ pendant et après une chute : figé à `startT` pendant la chute (il est assis dans la neige), puis il
-- repart et rattrape doucement l'avancement réel `t` en RecoverSeconds. Hors chute : `t`.
-- QA 2, S3-16 : rattrapage aussi selon l'avancement : quand `t` a parcouru plus de FALL_CATCHUP_FROM de ce qui restait
-- après `startT`, l'écart se referme pour être nul à la fin de l'étape (t = 1), même si l'étape a accéléré. Continu.
function R15Rules.FallShownProgress(t: number, startT: number, elapsed: number): number
	local fall = CharacterRigs.Lot2.OneShots.FallGetUp
	local recover = CharacterRigs.Lot2.Fall.RecoverSeconds
	if not finite(elapsed) or elapsed < 0 or not finite(startT) or not finite(t) then
		return t
	end
	if t <= startT then
		return t
	end
	local span = 1 - startT
	local p = if span > 1e-3 then math.clamp((t - startT) / span, 0, 1) else 1
	local byProgress = smoothstep((p - FALL_CATCHUP_FROM) / (1 - FALL_CATCHUP_FROM))
	if elapsed < fall then
		return startT + (t - startT) * byProgress
	end
	local byTime = smoothstep((elapsed - fall) / math.max(recover, 1e-3))
	return startT + (t - startT) * math.max(byTime, byProgress)
end

-- Relecture QA 2, S3-16 : une chute ne commence que sur un rig R15 ANIMÉ (clip courant joué) : un rig proche mais gelé
-- par le budget (MaxAnimated, coupure de l'image précédente) s'arrêterait 3,2 s sans geste.
function R15Rules.CanFall(hasRig: boolean, animated: boolean, near: boolean, clipAvailable: boolean): boolean
	return hasRig and animated and near and clipAvailable
end

-- Hauteur du câble du téléski au-dessus de la neige à `along` studs de la gare aval (ligne de `length` studs) :
-- StationCable aux gares, PylonCable entre les pylônes, passage linéaire sur RampStuds.
function R15Rules.TBarCableHeight(along: number, length: number): number
	local cfg = CharacterRigs.Lot2.TBar
	if not finite(along) or not finite(length) or length <= 0 then
		return cfg.PylonCable
	end
	local fromEnd = math.min(math.max(along, 0), math.max(length - along, 0))
	local k = math.clamp(fromEnd / math.max(cfg.RampStuds, 1e-3), 0, 1)
	return cfg.StationCable + (cfg.PylonCable - cfg.StationCable) * k
end

-- Longueur de la tige de la perche : du bas de la barre (à `pivotHeight` au-dessus de la neige) au câble, inclinée de
-- TiltDegrees (fiche : longueur = (câble - pivot) / cos 36°), bornée.
function R15Rules.TBarStemLength(cableHeight: number, pivotHeight: number): number
	local cfg = CharacterRigs.Lot2.TBar
	if not finite(cableHeight) or not finite(pivotHeight) then
		return cfg.MinStem
	end
	local length = (cableHeight - pivotHeight) / math.cos(math.rad(cfg.TiltDegrees))
	return math.clamp(length, cfg.MinStem, cfg.MaxStem)
end

-- Forfait tenu par le guichetier : visible de ShowFrom à ShowTo (TimePosition du clip TicketHandover).
function R15Rules.TicketShown(timePosition: number): boolean
	local cfg = CharacterRigs.Lot2.Ticket
	return finite(timePosition) and timePosition >= cfg.ShowFrom and timePosition < cfg.ShowTo
end

-- Repères ponctuels (bouffées de neige, buée) franchis entre deux lectures du clip : instants de `marks` dans ]from, to].
function R15Rules.MarksBetween(marks: { number }, from: number, to: number): { number }
	local out: { number } = {}
	if not finite(from) or not finite(to) or to <= from then
		return out
	end
	for index, at in marks do
		if at > from and at <= to then
			table.insert(out, index)
		end
	end
	return out
end

function R15Rules.GestureAsset(name: string): (string?, CharacterRigs.GestureSpec?)
	local spec = CharacterRigs.Gestures[name]
	if spec == nil then
		return nil, nil
	end
	return R15Rules.ClipAsset(spec.id), spec
end

function R15Rules.WalkSpeed(studsPerSecond: number): number
	if not finite(studsPerSecond) or studsPerSecond <= 0 then
		return 1
	end
	return math.clamp(studsPerSecond / CharacterRigs.WalkClipSpeed, 0.5, 1.6)
end

-- ===== PNJ nommés (règle du créateur, DEC-115 rappelée le 2026-12-10 : tous les PNJ en personnages Roblox) =====

-- Figurants fixes posés par le SERVEUR (Services/CharacterRigService.NewFigure) : tag et attribut du clip, lus par le
-- client (Controllers/NpcRigController).
R15Rules.NpcTag = "MET_R15Npc"
R15Rules.NpcClipAttribute = "NpcClip"

local CLIP_SET: { [string]: boolean } = {
	Idle = true,
	Walk = true,
	Run = true,
	Sit = true,
	Ski = true,
	Wave = true,
	Queue = true,
	FallGetUp = true,
	TBarRide = true,
	ColdRubHands = true,
	DrinkCocoa = true,
	TicketHandover = true,
}

-- Clip d'un figurant du serveur (lecture méfiante de l'attribut) : un clip connu, sinon Idle.
function R15Rules.NpcClip(value: unknown): ClipKey
	if typeof(value) == "string" and CLIP_SET[value] then
		return value :: ClipKey
	end
	return "Idle"
end

-- Couleurs d'un personnage nommé (Config/CharacterRigs.Named), veste remplacée si `jacket` est donnée (enfants de
-- l'école, personnel de l'arbre v2 : une copie repeinte une seule fois avant sa mise dans le monde). nil : clé inconnue.
function R15Rules.NamedLook(key: string, jacket: Color3?): { skin: Color3, jacket: Color3, pants: Color3 }?
	local look = CharacterRigs.Named[key]
	if look == nil then
		return nil
	end
	return { skin = look.skin, jacket = jacket or look.jacket, pants = look.pants }
end

-- Figurant d'un PNJ : animé seulement près de la caméra (AnimateStuds, comme les visiteurs) et jamais avec « réduire
-- les mouvements » (pose de repos figée) ; distance absurde : non animé.
function R15Rules.NpcAnimated(distance: number, reduced: boolean): boolean
	if reduced or not finite(distance) or distance < 0 then
		return false
	end
	return distance <= CharacterRigs.AnimateStuds
end

return table.freeze(R15Rules)
