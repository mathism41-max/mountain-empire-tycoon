--!strict
-- R15Rig : personnages Roblox R15 côté client (DEC-115) : copies locales des gabarits du serveur (ReplicatedStorage.<TemplateFolder>), AnimationController + Animator à la place du Humanoid, racine ancrée déplacée par le code, skis hors de la hiérarchie de l'avatar, clips Blender (Config/CharacterRigs.Clips) ou animations par défaut de Roblox, pose figée au loin. Propriétaire : lead-luau-developer.
--
-- Conseils de la doc Roblox suivis (docs/reports/plan-personnages-r15-2026-12-10.md §3) : animations des PNJ jouées
-- sur le CLIENT (Animator créé localement : aucune réplication), AnimationController plutôt qu'un Humanoid pour des PNJ
-- déplacés par le code, réutilisation par pool (aucune création ni destruction pendant la partie : c'est l'appelant
-- qui garde les rigs), animations seulement près de la caméra, aucun changement de taille ni de hiérarchie après la
-- création, pièces attachées (skis) HORS du modèle de l'avatar.
-- Animations : clip Blender non vide de Config/CharacterRigs.Clips, sinon animation R15 par défaut publiée par Roblox
-- (CharacterRigs.DefaultClips : identifiants fixes, les mêmes pour tous les joueurs ; correctif du Play du 2026-12-10,
-- plus de lecture du script Animate du joueur). Sans aucune animation : pose de repos.
-- Les pistes ne se chargent qu'une fois le rig dans le Workspace (Animator:LoadAnimation le demande).
-- Play du 2026-12-10 (têtes blanches en bloc, sans visage) : chaque copie est peinte AVANT sa mise dans le monde
-- (Utilities/R15Paint : couleurs de son apparence pièce par pièce, tête couleur de peau, visage par défaut).
-- Pose figée (au loin) : pistes arrêtées PUIS articulations remises au repos (Motor6D.Transform), sinon le dernier
-- instant d'un clip (bras levé du salut) reste affiché.
-- Test PS5 du créateur (2026-12-10, « des écharpes qui volent en l'air ») : chaque copie passe par
-- Utilities/RigAccessories.Secure AVANT de perdre son Humanoid : poignée de chaque accessoire soudée au corps (ou
-- ressoudée sur son repère), sinon l'accessoire est retiré ; plus aucune poignée libre lâchée à la physique du client.
-- Bilan dans Diagnose (accessoires gardés / ressoudés / retirés).
-- Animations R15 de l'Art branchées (2026-12-10, fiche docs/reports/import-animations-r15-2026-12-10.md) : chaque clip
-- garde la priorité écrite dans son fichier (Config ClipPriority : Ski et Walk Movement, Idle, Queue et Sit Idle, Wave
-- Action ; plus de Core imposé). Clip Blender refusé par le préchargement (ContentProvider) ou toujours sans durée après
-- LoadTimeoutSeconds : animation par défaut de Roblox (DefaultClips), sinon ClipFallback ; les rigs rechargent la piste.
-- Relecture QA du 2026-12-10 (docs/reports/qa-lots-soir-2026-12-10.md) :
-- - S2-1 : un clip qui bascule (repli, ou retour du clip de l'Art) est REJOUÉ aussitôt sur les rigs qui le jouent ou le
--   demandent (R15Rules.ShouldReplay), même s'ils ne reçoivent qu'un seul Play (file de « L'héritage », ouverture,
--   Lina assise) ; chaque piste vide est aussi surveillée sans attendre un nouveau Play.
-- - S2-2 : préchargement suivi par clip ; « TimedOut » (connexion lente) = nouvel essai plus tard
--   (CharacterRigs.PreloadRetrySeconds), jamais un abandon pour la session ; le délai d'une piste vide part de la fin
--   du préchargement et ne court pas tant qu'il est en cours ; un repli dû à un délai est TEMPORAIRE : un essai réussi
--   rétablit le clip de l'Art. Seul « Failure » (refus : droits, modération) est définitif.
-- - S3-10 : geste nommé refusé au préchargement : NamedGesture renvoie nil (l'appelant sait qu'il n'est pas joué) ;
--   SetPhase décale une piste dès qu'elle est chargée (skieurs de la file).
-- Relecture QA 2 du 2026-12-10 (même rapport, « Relecture 2 ») :
-- - S2-3 : une piste toujours vide dont le délai est déjà constaté est PÉRIMÉE (R15Rules.StaleTrack) : détruite et
--   rechargée au prochain Play, jamais reprise ; le retour du clip de l'Art recharge les pistes vides des rigs qui le
--   jouent (queueReplay(clip, true) dans les deux branches de restoreClip).
-- - S3-11 : « TimedOut » au préchargement pose aussitôt le repli temporaire (R15Rules.TimedOutAction) ; les tours de
--   surveillance passés pendant le préchargement ne comptent pas (R15Rules.WatchRound) ; compteur d'essais remis à
--   zéro après un succès.
-- Salut par-dessus une marche (Gesture « Wave » pendant Walk, Run ou Ski) : animation par défaut de Roblox, car
-- Wave_R15 écrit aussi les jambes (au repos : à jouer à l'arrêt) et figerait la marche.
--
-- API :
--   R15Rig.Count(): number                        -- gabarits prêts (0 : ancien système)
--   R15Rig.Ready(): boolean                       -- réglage "R15" et au moins un gabarit
--   R15Rig.New(appearance): Rig?                  -- copie locale (nil si le gabarit manque)
--   R15Rig.NewNamed(key, paint?): Rig?             -- personnage nommé (Named_<clé>, 2026-12-10), couleurs de la copie
--   R15Rig.HasNamed(key): boolean                  -- gabarit nommé prêt (sinon : ancien modèle du PNJ)
--   R15Rig.RemoveSkis(rig)                         -- PNJ à pied ou assis
--   R15Rig.Adopt(model): Rig?                      -- figurant fixe du serveur (CharacterRigService.NewFigure) :
--                                                     AnimationController + Animator LOCAUX
--   R15Rig.Gesture(rig, clip)                      -- geste ponctuel (Wave) par-dessus le clip courant
--   R15Rig.NamedGesture(rig, name): AnimationTrack? -- geste nommé (Config Gestures : Marcel), Action, pose tenue ou
--                                                     arrêt au bout de maxSeconds ; nil s'il n'est pas jouable
--   R15Rig.StopGesture(rig, name, fade?)          -- arrête un geste nommé
--   R15Rig.NewNamedModel(key): Model?              -- même personnage, avatar SEUL (sans skis), pivot aux pieds :
--                                                     scènes qui le posent par PivotTo (PoseRig, AnimationBank)
--   R15Rig.Place(rig, ground: CFrame, onSkis)     -- pivot au sol (LookVector = face), skis montrés sur les skis
--   R15Rig.PlaceSeated(rig, cushion: CFrame)       -- assis : racine au-dessus du coussin (R15Rules.SeatHeight)
--   R15Rig.SetDetail(rig, detailed)               -- au loin : skis et accessoires cachés (figurant simplifié)
--   R15Rig.Diagnose(): Diagnosis                   -- Studio : rigs actifs, pistes jouées, clips non chargés
--   R15Rig.Play(rig, clip, speed)                 -- clip voulu (repli R15Rules.Resolve), vitesse de lecture
--   R15Rig.SetPhase(rig, seconds)                 -- piste courante décalée (modulo sa durée) dès qu'elle est chargée
--   R15Rig.SetProp(rig, "Cup" | "Ticket", shown)  -- lot 2 : gobelet (CupGrip) ou forfait (TicketGrip) dans la main
--   R15Rig.SetHanger(rig, stemLength?)            -- lot 2 : perche du téléski (nil : cachée)
--   R15Rig.GestureTime(rig, clip): number?         -- temps écoulé d'un geste joué une fois (nil : ne joue pas)
--   R15Rig.Freeze(rig)                            -- plus d'animation (au loin, ou rangé)
--   R15Rig.Available(): { [string]: boolean }     -- clips jouables
--   R15Rig.PreloadTemplates()                     -- audit C-05 : précharge les gabarits (corps, vêtements), une fois
--   R15Rig.TemplatesPreloaded(): boolean           -- premier lot préchargé (ou délai TemplatePreloadSeconds passé)
--   R15Rig.WarmUp()                               -- chargement du début (2026-12-11) : gabarits + clips, une fois
--   R15Rig.WarmState(): (boolean, boolean)        -- (gabarits VRAIMENT préchargés, clips de l'Art préchargés)

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CharacterRigs = require(Shared:WaitForChild("Config"):WaitForChild("CharacterRigs"))
local R15Paint = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Paint"))
local R15Rules = require(Shared:WaitForChild("Utilities"):WaitForChild("R15Rules"))
local RigAccessories = require(Shared:WaitForChild("Utilities"):WaitForChild("RigAccessories"))
local Streaming = require(Shared:WaitForChild("Config"):WaitForChild("Streaming"))

export type Rig = {
	appearance: number,
	holder: Model, -- enveloppe : avatar + skis (ce que l'appelant range ou montre)
	avatar: Model,
	root: BasePart, -- HumanoidRootPart, seule pièce ancrée
	rootHeight: number, -- du sol (dessous des pieds) au centre de la racine, pose de repos
	seatHeight: number, -- assis : du coussin au centre de la racine
	joints: { Motor6D }, -- articulations de l'avatar (remises au repos quand la pose est figée)
	top: number, -- du sol au haut de la tête
	head: BasePart?,
	torso: BasePart?, -- UpperTorso (« veste »)
	skis: { BasePart },
	skisShown: boolean,
	detailed: boolean, -- près de la caméra : skis (et accessoires) montrés ; au loin : figurant simplifié
	accessories: { BasePart }, -- poignées des accessoires (cachées au loin)
	animator: Animator,
	tracks: { [string]: AnimationTrack },
	sources: { [string]: Animation }, -- Animation de chaque piste chargée (rechargée si le clip est passé au repli)
	current: string?, -- clip joué (après repli)
	wanted: string?, -- clip demandé au dernier Play (avant repli) : rejoué quand le clip de l'Art revient
	speed: number,
}

export type Diagnosis = {
	rigs: number, -- rigs dans le Workspace
	playing: number, -- pistes jouées (Animator:GetPlayingAnimationTracks)
	unloaded: { string }, -- clips dont la piste n'a toujours pas de durée (asset non chargé)
	failed: { string }, -- clips dont LoadAnimation a échoué
	clips: { string }, -- clips jouables
	accessories: RigAccessories.Report, -- depuis le début : poignées gardées soudées, ressoudées, accessoires retirés
}

local FADE = 0.2
local GESTURE_STOP_FADE = 0.2
local OVERLAY_WAVE = "Wave:Overlay" -- piste du salut par-dessus une marche (animation par défaut de Roblox)
local MOVING: { [string]: boolean } = { Walk = true, Run = true, Ski = true }
local PRIORITY: { [string]: Enum.AnimationPriority } = {
	Core = Enum.AnimationPriority.Core,
	Idle = Enum.AnimationPriority.Idle,
	Movement = Enum.AnimationPriority.Movement,
	Action = Enum.AnimationPriority.Action,
}

local R15Rig = {}

local animations: { [string]: Animation } = {} -- clé de clip -> Animation partagée par tous les rigs
local backups: { [string]: string } = {} -- clé de clip -> animation par défaut de Roblox si le clip Blender échoue
local originals: { [string]: Animation } = {} -- clé de clip -> Animation d'origine (Art, sinon défaut de Roblox)
local defaults: { [string]: Animation } = {} -- clé de clip -> Animation de repli (défaut de Roblox), créée au besoin
local artIds: { [string]: string } = {} -- identifiant de l'asset de l'Art -> clé de clip (préchargés)
local gestureIds: { [string]: string } = {} -- identifiant d'un geste nommé -> nom
local preloadPending: { [string]: boolean } = {} -- clip en cours de préchargement
local preloadDoneAt: { [string]: number } = {} -- fin du dernier préchargement (os.clock)
local refused: { [string]: boolean } = {} -- refus définitif (Failure) : plus d'essai
local retries: { [string]: number } = {} -- essais de préchargement déjà prévus
local retryWaiting: { [string]: boolean } = {}
local replayQueued: { [string]: boolean } = {}
local gestureRefused: { [string]: boolean } = {}
local overlayWave: Animation? = nil -- salut par défaut de Roblox, joué par-dessus une marche
local gestureAnimations: { [string]: Animation } = {} -- gestes nommés (Config Gestures)
local trackBorn: { [AnimationTrack]: number } = setmetatable({}, { __mode = "k" }) :: any
local gestureRuns: { [AnimationTrack]: number } = setmetatable({}, { __mode = "k" }) :: any -- dernier lancement
local available: { [string]: boolean } = {}
local failed: { [string]: boolean } = {}
local clipsRead = false
local accessoryTally: RigAccessories.Report = { kept = 0, rewelded = 0, dropped = 0 }
-- Transparence d'origine des accessoires cachés au loin (SetDetail ; clés faibles : un rig détruit disparaît).
local accessoryBase: { [BasePart]: number } = setmetatable({}, { __mode = "k" }) :: any
-- Diagnostic seulement (clés faibles : un rig détruit disparaît). `any` : setmetatable perd le type de la table.
local created: { [Rig]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function templates(): Instance?
	return ReplicatedStorage:FindFirstChild(CharacterRigs.TemplateFolder)
end

function R15Rig.Count(): number
	local holder = templates()
	local count = if holder then holder:GetAttribute("Count") else nil
	return if typeof(count) == "number" then count else 0
end

function R15Rig.Ready(): boolean
	return R15Rules.Enabled(CharacterRigs.VisitorRigs, R15Rig.Count())
end

local function newAnimation(name: string, id: string): Animation
	local made = Instance.new("Animation")
	made.Name = name
	made.AnimationId = id
	return made
end

local preloadClips: (clips: { string }) -> ()

-- Rejoue (au prochain tour, hors de tout Play en cours) les rigs qui jouent ou demandent `clip` (QA S2-1).
-- `reloadEmpty` : leur piste encore vide de ce clip est rechargée (asset arrivé après coup).
local function queueReplay(clip: string, reloadEmpty: boolean?)
	if replayQueued[clip] then
		return
	end
	replayQueued[clip] = true
	task.defer(function()
		replayQueued[clip] = nil
		for rig in created do
			if not R15Rules.ShouldReplay(rig.current, rig.wanted, clip) or not rig.holder:IsDescendantOf(game) then
				continue
			end
			local loaded = rig.tracks[clip]
			if reloadEmpty and loaded and loaded.Length <= 0 then
				loaded:Stop(0)
				loaded:Destroy()
				rig.tracks[clip] = nil
				rig.sources[clip] = nil
			end
			local ok, err = pcall(R15Rig.Play, rig, (rig.wanted or rig.current) :: any, rig.speed)
			if not ok then
				warn(`[R15Rig] clip {clip} : rig non rejoué ({err})`)
			end
		end
	end)
end

-- Nouvel essai de préchargement d'un clip de l'Art (QA S2-2), après PreloadRetrySeconds[n] ; plus rien après le
-- dernier (le repli reste pour la session, journalisé).
local function scheduleRetry(clip: string)
	if retryWaiting[clip] or refused[clip] or originals[clip] == nil then
		return
	end
	local attempt = (retries[clip] or 0) + 1
	local delay = R15Rules.PreloadRetryDelay(attempt)
	if delay == nil then
		warn(`[R15Rig] clip {clip} : plus de nouvel essai de chargement (repli gardé)`)
		return
	end
	retries[clip] = attempt
	retryWaiting[clip] = true
	task.delay(delay, function()
		retryWaiting[clip] = nil
		preloadClips({ clip })
	end)
end

-- Clip qui ne se charge pas : animation par défaut de Roblox s'il en a une, sinon clip retiré (repli
-- R15Rules.Resolve : ClipFallback, puis Idle). `retry` : repli TEMPORAIRE (délai, connexion lente), le clip de l'Art est
-- rechargé plus tard et rétabli s'il arrive. Les rigs concernés sont rejoués aussitôt (QA S2-1).
local function giveUp(clip: string, reason: string, retry: boolean)
	local current = animations[clip]
	if current == nil then
		return
	end
	local backup = backups[clip]
	local later = if retry then ", nouvel essai plus tard" else ""
	if current == originals[clip] and backup ~= nil then
		local fallback = defaults[clip]
		if fallback == nil then
			fallback = newAnimation(`R15_{clip}_Default`, backup)
			defaults[clip] = fallback
		end
		animations[clip] = fallback
		warn(`[R15Rig] clip {clip} ({reason}) : animation par défaut de Roblox{later}`)
	else
		animations[clip] = nil
		available[clip] = nil
		warn(`[R15Rig] clip {clip} ({reason}) : repli sur un autre clip{later}`)
	end
	failed[clip] = true
	if retry then
		scheduleRetry(clip)
	end
	queueReplay(clip)
end

-- Le clip de l'Art est enfin chargé : il remplace son repli temporaire, rigs rejoués.
local function restoreClip(clip: string)
	local original = originals[clip]
	if original == nil or refused[clip] then
		return
	end
	if animations[clip] == original then
		-- Réussite sans repli posé : pistes restées vides (asset arrivé après coup) rechargées (QA 2, S2-3 : dans les
		-- deux branches ; une piste vide déjà créée ne se remplit pas toujours seule).
		queueReplay(clip, true)
		return
	end
	animations[clip] = original
	available[clip] = true
	failed[clip] = nil
	print(`[R15Rig] clip {clip} chargé : animation de l'Art rétablie`)
	queueReplay(clip, true)
end

local function onPreloaded(contentId: string, status: Enum.AssetFetchStatus)
	local verdict = R15Rules.PreloadVerdict(status.Name)
	if verdict == "Pending" then
		return
	end
	local clip = artIds[contentId]
	if clip then
		preloadPending[clip] = nil
		preloadDoneAt[clip] = os.clock()
		if verdict == "Loaded" then
			retries[clip] = nil -- QA 2, S3-11 : compteur d'essais remis à zéro après un succès
			restoreClip(clip)
		elseif verdict == "Refused" then
			refused[clip] = true
			if animations[clip] == originals[clip] then
				giveUp(clip, "préchargement refusé", false)
			end
		else
			-- QA 2, S3-11 : le repli est posé tout de suite (temporaire), sans attendre la surveillance des pistes.
			local onOriginal = animations[clip] ~= nil and animations[clip] == originals[clip]
			if R15Rules.TimedOutAction(onOriginal, refused[clip] == true) == "Fallback" then
				giveUp(clip, "préchargement trop long", true)
			else
				warn(`[R15Rig] clip {clip} : préchargement trop long, nouvel essai plus tard`)
				scheduleRetry(clip)
			end
		end
		return
	end
	local gesture = gestureIds[contentId]
	if gesture and verdict == "Refused" and not gestureRefused[gesture] then
		gestureRefused[gesture] = true
		warn(`[R15Rig] geste {gesture} : préchargement refusé (geste ignoré)`)
	end
end

-- Préchargement (ContentProvider) des animations données ; `clips` : clips de l'Art suivis (préchargement en cours).
local function runPreload(items: { Instance }, clips: { string })
	if #items == 0 then
		return
	end
	for _, clip in clips do
		preloadPending[clip] = true
	end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(items, onPreloaded)
		end)
		if not ok then
			warn(`[R15Rig] préchargement des clips : {err}`)
		end
		-- Clip sans statut final (rappel absent) : le préchargement est terminé quand même.
		for _, clip in clips do
			if preloadPending[clip] then
				preloadPending[clip] = nil
				preloadDoneAt[clip] = os.clock()
			end
		end
	end)
end

preloadClips = function(clips: { string })
	local items: { Instance } = {}
	local kept: { string } = {}
	for _, clip in clips do
		local original = originals[clip]
		if original and not refused[clip] then
			table.insert(items, original)
			table.insert(kept, clip)
		end
	end
	runPreload(items, kept)
end

-- Identifiants des clips : Blender (Config.Clips) d'abord, sinon défauts R15 de Roblox (Config.DefaultClips). Lu une
-- fois. Les clips Blender sont préchargés : un refus passe le clip à son repli (giveUp) avant même son 1er Play.
local function readClips()
	if clipsRead then
		return
	end
	clipsRead = true
	local preload: { Instance } = {}
	local preloaded: { string } = {}
	for clip in CharacterRigs.Clips :: { [string]: number } do
		local primary, backup = R15Rules.ClipSources(clip)
		if primary then
			local made = newAnimation(`R15_{clip}`, primary)
			animations[clip] = made
			originals[clip] = made
			available[clip] = true
			if backup then
				backups[clip] = backup
			end
			if R15Rules.ClipAsset((CharacterRigs.Clips :: { [string]: number })[clip]) then
				artIds[primary] = clip
				table.insert(preload, made)
				table.insert(preloaded, clip)
			end
		end
	end
	local defaultWave = (CharacterRigs.DefaultClips :: { [string]: string }).Wave
	if defaultWave and defaultWave ~= "" then
		overlayWave = newAnimation("R15_WaveOverlay", defaultWave)
	end
	for name, spec in CharacterRigs.Gestures do
		local id = R15Rules.ClipAsset(spec.id)
		if id then
			local made = newAnimation(`R15_Gesture_{name}`, id)
			gestureAnimations[name] = made
			gestureIds[id] = name
			table.insert(preload, made)
		end
	end
	runPreload(preload, preloaded)
end

function R15Rig.Available(): { [string]: boolean }
	readClips()
	return available
end

local function setupPart(part: BasePart, anchored: boolean)
	part.Anchored = anchored
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = not anchored
end

local function fromTemplate(template: Instance?, appearance: number, wrapperName: string, look: R15Paint.Look?): Rig?
	if template == nil or not template:IsA("Model") then
		return nil
	end
	local ok, copy = pcall(function(): Instance
		return template:Clone()
	end)
	if not ok or copy == nil or not copy:IsA("Model") then
		return nil
	end
	local avatar = copy :: Model
	-- Apparence de la Config : celle donnée (personnage nommé), sinon l'attribut Appearance posé par le serveur.
	local index = template:GetAttribute("Appearance")
	local paint: R15Paint.Look? = look
		or (if typeof(index) == "number" then CharacterRigs.Appearances[index] else nil)
		or CharacterRigs.Appearances[appearance]
	if paint then
		pcall(R15Paint.Apply, avatar, paint, CharacterRigs.FaceTexture)
	end
	-- Accessoires soudés au corps AVANT le retrait du Humanoid (plus personne ne les ressoudera ensuite).
	local okSecure, secured = pcall(RigAccessories.Secure, avatar)
	if okSecure then
		accessoryTally.kept += secured.kept
		accessoryTally.rewelded += secured.rewelded
		accessoryTally.dropped += secured.dropped
	else
		warn(`[R15Rig] contrôle des accessoires impossible : {secured}`)
	end
	local rootFound = avatar:FindFirstChild("HumanoidRootPart")
	if rootFound == nil or not rootFound:IsA("BasePart") then
		avatar:Destroy()
		return nil
	end
	local root = rootFound :: BasePart
	-- Hauteurs mesurées en pose de repos, AVANT de retirer le Humanoid.
	local pivot = root.CFrame
	local low, high = math.huge, -math.huge
	for _, item in avatar:GetDescendants() do
		if item:IsA("BasePart") then
			setupPart(item, item == root)
			if item ~= root then
				local half = item.Size / 2
				local cf = pivot:ToObjectSpace(item.CFrame)
				-- demi-hauteur de la boîte orientée, le long de l'axe vertical de la racine
				local extent = math.abs(cf.RightVector.Y) * half.X
					+ math.abs(cf.UpVector.Y) * half.Y
					+ math.abs(cf.LookVector.Y) * half.Z
				low = math.min(low, cf.Position.Y - extent)
				high = math.max(high, cf.Position.Y + extent)
			end
		elseif item:IsA("LuaSourceContainer") then
			item:Destroy()
		end
	end
	root.Transparency = 1
	-- Assis : distance racine -> hanche (articulation LeftHip) et épaisseur de la cuisse, mesurées en pose de repos.
	local seatHeight = R15Rules.SeatHeight(0 / 0, 0)
	local hip = avatar:FindFirstChild("LeftHip", true)
	local thigh = avatar:FindFirstChild("LeftUpperLeg")
	if hip and hip:IsA("Motor6D") and hip.Part0 and thigh and thigh:IsA("BasePart") then
		local hipAt = pivot:PointToObjectSpace(((hip.Part0 :: BasePart).CFrame * hip.C0).Position)
		seatHeight = R15Rules.SeatHeight(-hipAt.Y, math.min(thigh.Size.X, thigh.Size.Z))
	end
	local joints: { Motor6D } = {}
	local accessories: { BasePart } = {}
	for _, item in avatar:GetDescendants() do
		if item:IsA("Motor6D") then
			table.insert(joints, item)
		elseif item:IsA("BasePart") and item.Parent and item.Parent:IsA("Accessory") then
			table.insert(accessories, item)
		end
	end
	local humanoid = avatar:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Destroy() -- PNJ déplacé par le code : AnimationController (doc Roblox, « Humanoids »)
	end
	local controller = Instance.new("AnimationController")
	controller.Name = "AnimationController"
	local animator = Instance.new("Animator")
	animator.Parent = controller
	controller.Parent = avatar
	avatar.PrimaryPart = root
	avatar.Name = "Avatar"
	local wrapper = Instance.new("Model")
	wrapper.Name = wrapperName
	avatar.Parent = wrapper
	-- Play du 2026-12-10 : sans PrimaryPart, le pivot de l'enveloppe restait là où le gabarit avait été copié
	-- (Named_R15_Child:GetPivot() à ~970 studs, Y 539) ; il suit maintenant la racine (code qui mesure par pivot).
	wrapper.PrimaryPart = root
	-- Skis : hors de la hiérarchie de l'avatar, soudés aux pieds (suivent l'animation), cachés à pied.
	local skis: { BasePart } = {}
	local skiColor = CharacterRigs.SkiColors[(appearance - 1) % #CharacterRigs.SkiColors + 1]
	for _, footName in { "LeftFoot", "RightFoot" } do
		local foot = avatar:FindFirstChild(footName, true)
		if foot and foot:IsA("BasePart") then
			local ski = Instance.new("Part")
			ski.Name = `Ski_{footName}`
			ski.Size = CharacterRigs.SkiSize
			ski.Color = skiColor
			ski.Material = Enum.Material.SmoothPlastic
			ski.Transparency = 1
			setupPart(ski, false)
			local footBottom = foot.Size.Y / 2 + CharacterRigs.SkiSize.Y / 2
			ski.CFrame = foot.CFrame * CFrame.new(0, -footBottom, -0.6)
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = foot
			weld.Part1 = ski
			weld.Parent = ski
			ski.Parent = wrapper
			table.insert(skis, ski)
		end
	end
	local head = avatar:FindFirstChild("Head")
	local torso = avatar:FindFirstChild("UpperTorso")
	local rootHeight = if low < math.huge then -low else 3
	local rig: Rig = {
		appearance = appearance,
		holder = wrapper,
		avatar = avatar,
		root = root,
		rootHeight = rootHeight,
		seatHeight = seatHeight,
		joints = joints,
		top = if high > -math.huge then high + rootHeight else 5.5,
		head = if head and head:IsA("BasePart") then head else nil,
		torso = if torso and torso:IsA("BasePart") then torso else nil,
		skis = skis,
		skisShown = false,
		detailed = true,
		accessories = accessories,
		animator = animator,
		tracks = {},
		sources = {},
		current = nil,
		wanted = nil,
		speed = 1,
	}
	created[rig] = true
	return rig
end

-- ===== Préchargement des gabarits (audit C-05, 2026-12-11) =====
-- Avant : seules les animations passaient par ContentProvider ; les corps (maillages R15, chemise, pantalon, visage)
-- arrivaient au premier figurant montré : corps gris puis vêtements. Maintenant : dès le démarrage du client (pendant
-- le voile), les gabarits présents sont préchargés en un lot ; « prêt » une fois ce lot fini ou après
-- Streaming.Crowd.TemplatePreloadSeconds (jamais bloquant). Gabarits ajoutés ensuite par le serveur : préchargés en
-- arrière-plan, sans retenir la foule.
local templatePreloadStarted = false
local templatesPreloaded = false
-- Chargement du début (2026-12-11) : vrai seulement quand le préchargement a fini (ou qu'il n'y a aucun gabarit), jamais
-- au simple délai TemplatePreloadSeconds (qui ne sert qu'à ne pas retenir la foule).
local templatesLoaded = false
local templateSeen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function preloadTemplates(items: { Instance }, onDone: (() -> ())?)
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(items)
		end)
		if not ok then
			warn(`[R15Rig] préchargement des gabarits : {err}`)
		end
		if onDone then
			onDone()
		end
	end)
end

local function freshTemplates(holder: Instance): { Instance }
	local fresh: { Instance } = {}
	for _, child in holder:GetChildren() do
		if child:IsA("Model") and not templateSeen[child] then
			templateSeen[child] = true
			table.insert(fresh, child)
		end
	end
	return fresh
end

function R15Rig.TemplatesPreloaded(): boolean
	return templatesPreloaded
end

function R15Rig.PreloadTemplates()
	if templatePreloadStarted then
		return
	end
	templatePreloadStarted = true
	task.spawn(function()
		local crowd = Streaming.Crowd
		local startedAt = os.clock()
		local holder: Instance? = templates()
		-- Gabarits pas encore construits par le serveur : attente au plus HoldSeconds (la foule attend autant).
		while (holder == nil or #holder:GetChildren() == 0) and os.clock() - startedAt < crowd.HoldSeconds do
			task.wait(0.1)
			holder = templates()
		end
		if holder == nil then
			templatesPreloaded = true -- aucun gabarit : la foule suit l'ancien système (StreamingRules.CrowdMode)
			templatesLoaded = true
			return
		end
		local folder = holder :: Instance
		local first = freshTemplates(folder)
		local finishedAt = os.clock()
		if #first == 0 then
			templatesPreloaded = true
			templatesLoaded = true
		else
			preloadTemplates(first, function()
				templatesLoaded = true
				if not templatesPreloaded then
					templatesPreloaded = true
					print(
						`[R15Rig] {#first} gabarit(s) préchargé(s) en {string.format("%.2f", os.clock() - finishedAt)} s`
					)
				end
			end)
			task.delay(crowd.TemplatePreloadSeconds, function()
				if not templatesPreloaded then
					templatesPreloaded = true
					warn(
						`[R15Rig] préchargement des gabarits : plus de {crowd.TemplatePreloadSeconds} s, foule montrée`
					)
				end
			end)
		end
		folder.ChildAdded:Connect(function(child)
			task.defer(function()
				local later = freshTemplates(folder)
				if #later > 0 and child.Parent == folder then
					preloadTemplates(later, nil)
				end
			end)
		end)
	end)
end

-- Chargement du début (consigne du créateur du 2026-12-11, client/Cinematic/ArrivalLoader) : gabarits et clips
-- préchargés derrière l'écran de démarrage, avant le premier figurant. Sans effet la 2e fois.
function R15Rig.WarmUp()
	R15Rig.PreloadTemplates()
	readClips()
end

function R15Rig.WarmState(): (boolean, boolean)
	return templatesLoaded, clipsRead and next(preloadPending) == nil
end

function R15Rig.New(appearance: number): Rig?
	local holder = templates()
	return fromTemplate(
		if holder then holder:FindFirstChild(`R15_{appearance}`) else nil,
		appearance,
		`Visitor_R15_{appearance}`
	)
end

-- Personnage nommé d'une cinématique (Config/CharacterRigs.Named, gabarit Named_<clé>) ; nil si le gabarit manque
-- (serveur pas encore prêt, ou rendu impossible) : la scène garde alors son remplaçant.
-- `paint` (2026-12-10) : couleurs de cette copie (veste des élèves, du personnel) ; nil : celles de la Config.
function R15Rig.NewNamed(key: string, paint: R15Paint.Look?): Rig?
	local holder = templates()
	return fromTemplate(
		if holder then holder:FindFirstChild(`Named_{key}`) else nil,
		1,
		`Named_R15_{key}`,
		paint or CharacterRigs.Named[key]
	)
end

-- Gabarit nommé prêt (répliqué) ? Les PNJ gardent leur ancien modèle tant qu'il ne l'est pas.
function R15Rig.HasNamed(key: string): boolean
	local holder = templates()
	local template = if holder then holder:FindFirstChild(`Named_{key}`) else nil
	return template ~= nil and template:IsA("Model")
end

-- PNJ à pied ou assis sans skis (Lina, inspecteur, école à pied) : skis retirés de l'enveloppe.
function R15Rig.RemoveSkis(rig: Rig)
	for _, ski in rig.skis do
		ski:Destroy()
	end
	table.clear(rig.skis)
	rig.skisShown = false
end

-- Figurant fixe posé par le SERVEUR (Services/CharacterRigService.NewFigure : sans Humanoid ni Animator) : rig local
-- autour du modèle répliqué, avec un AnimationController + Animator LOCAUX (rien n'est répliqué). nil : pas de racine.
function R15Rig.Adopt(model: Model): Rig?
	local rootFound = model:FindFirstChild("HumanoidRootPart")
	if rootFound == nil or not rootFound:IsA("BasePart") then
		return nil
	end
	local root = rootFound :: BasePart
	local controller = model:FindFirstChild("MET_LocalAnim")
	if controller == nil or not controller:IsA("AnimationController") then
		local made = Instance.new("AnimationController")
		made.Name = "MET_LocalAnim"
		Instance.new("Animator").Parent = made
		made.Parent = model
		controller = made
	end
	local animator = (controller :: Instance):FindFirstChildOfClass("Animator")
	if animator == nil then
		return nil
	end
	local joints: { Motor6D } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Motor6D") then
			table.insert(joints, item)
		end
	end
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso")
	local rootHeight = -root.PivotOffset.Position.Y
	local rig: Rig = {
		appearance = 1,
		holder = model,
		avatar = model,
		root = root,
		rootHeight = rootHeight,
		seatHeight = R15Rules.SeatHeight(0 / 0, 0),
		joints = joints,
		top = rootHeight + 2.5,
		head = if head and head:IsA("BasePart") then head else nil,
		torso = if torso and torso:IsA("BasePart") then torso else nil,
		skis = {},
		skisShown = false,
		detailed = true,
		accessories = {},
		animator = animator,
		tracks = {},
		sources = {},
		current = nil,
		wanted = nil,
		speed = 1,
	}
	created[rig] = true
	return rig
end

-- Personnage nommé seul (sans enveloppe ni skis), pivot aux pieds (racine.PivotOffset), face = LookVector : posé par
-- Model:PivotTo comme les rigs de l'Art (PoseRig, AnimationBank). L'appelant le range et le détruit (Props.ClearAll).
function R15Rig.NewNamedModel(key: string): Model?
	local rig = R15Rig.NewNamed(key)
	if rig == nil then
		return nil
	end
	created[rig] = nil
	for _, ski in rig.skis do
		ski:Destroy()
	end
	local avatar = rig.avatar
	avatar.Parent = nil
	rig.holder:Destroy()
	avatar.Name = `Named_R15_{key}`
	rig.root.PivotOffset = CFrame.new(0, -rig.rootHeight, 0)
	return avatar
end

local function showSkis(rig: Rig, shown: boolean)
	if rig.skisShown ~= shown then
		rig.skisShown = shown
		for _, ski in rig.skis do
			ski.Transparency = if shown then 0 else 1
		end
	end
end

function R15Rig.Place(rig: Rig, ground: CFrame, onSkis: boolean)
	local lift = if onSkis then CharacterRigs.SkiThickness else 0
	rig.root.CFrame = ground * CFrame.new(0, rig.rootHeight + lift, 0)
	showSkis(rig, onSkis and rig.detailed)
end

-- Figurant lointain simplifié (R15Rules.Detail) : skis et accessoires cachés ; changé seulement au passage du seuil.
function R15Rig.SetDetail(rig: Rig, detailed: boolean)
	if rig.detailed == detailed then
		return
	end
	rig.detailed = detailed
	-- 2026-12-11 (écharpes qui volent, encore) : Transparency, jamais LocalTransparencyModifier. Avant, un visiteur caché
	-- par « L'héritage » (LocalTransparencyModifier = 1 sur chaque pièce) qui se rapprochait de la caméra de la scène
	-- retrouvait ses accessoires à 0 : corps caché, écharpe montrée seule (Utilities/RigAccessories.SetShown).
	RigAccessories.SetShown(rig.accessories, accessoryBase, detailed)
	if not detailed then
		showSkis(rig, false)
	end
end

function R15Rig.PlaceSeated(rig: Rig, cushion: CFrame)
	rig.root.CFrame = cushion * CFrame.new(0, rig.seatHeight, 0)
	showSkis(rig, rig.detailed)
end

local function loadTrack(rig: Rig, key: string, animation: Animation): AnimationTrack?
	if not rig.holder:IsDescendantOf(game) then
		return nil
	end
	local ok, made = pcall(function(): AnimationTrack
		return rig.animator:LoadAnimation(animation)
	end)
	if not ok or made == nil then
		warn(`[R15Rig] piste {key} illisible : {made}`)
		return nil
	end
	trackBorn[made] = os.clock()
	rig.tracks[key] = made
	rig.sources[key] = animation
	return made
end

local watchTrack: (rig: Rig, clip: string, loaded: AnimationTrack, round: number) -> ()
local WATCH_ROUNDS = 8 -- vérifications au plus d'une piste vide (≈ 8 × LoadTimeoutSeconds)

-- Piste toujours vide LoadTimeoutSeconds après sa création ou la fin du préchargement (jamais pendant) : le clip passe à
-- son repli, temporaire pour un clip de l'Art (nouvel essai plus tard). "Pending" : on ne peut pas encore conclure.
local function checkLoaded(rig: Rig, clip: string, loaded: AnimationTrack): "Done" | "Pending"
	local born = trackBorn[loaded]
	if born == nil then
		return "Done"
	end
	if loaded.Length > 0 then
		trackBorn[loaded] = nil -- chargée : plus rien à surveiller
		return "Done"
	end
	local pending = preloadPending[clip] == true
	if not R15Rules.TrackTimedOut(loaded.Length, os.clock(), born, pending, preloadDoneAt[clip]) then
		return "Pending"
	end
	trackBorn[loaded] = nil
	local animation = animations[clip]
	if animation ~= nil and rig.sources[clip] == animation then
		local fromArt = animation == originals[clip] and artIds[animation.AnimationId] ~= nil
		giveUp(clip, `sans durée après {CharacterRigs.LoadTimeoutSeconds} s`, fromArt and not refused[clip])
	end
	return "Done"
end

-- Surveillance d'une piste neuve sans attendre un nouveau Play (QA S2-1 : rigs qui ne reçoivent qu'un seul Play).
watchTrack = function(rig: Rig, clip: string, loaded: AnimationTrack, round: number)
	task.delay(CharacterRigs.LoadTimeoutSeconds + 0.25, function()
		if rig.tracks[clip] ~= loaded or trackBorn[loaded] == nil or not rig.holder:IsDescendantOf(game) then
			return
		end
		-- QA 2, S3-11 : les tours passés pendant le préchargement ne comptent pas.
		if checkLoaded(rig, clip, loaded) == "Pending" and round < WATCH_ROUNDS then
			watchTrack(rig, clip, loaded, R15Rules.WatchRound(round, preloadPending[clip] == true))
		end
	end)
end

-- Piste d'un clip (priorité de son fichier, boucle sauf Wave). Clip passé au repli depuis le chargement : ancienne
-- piste arrêtée et remplacée.
local function track(rig: Rig, clip: string): AnimationTrack?
	local animation = animations[clip]
	local loaded = rig.tracks[clip]
	-- QA 2, S2-3 : piste toujours vide dont le délai est déjà constaté = périmée : rechargée, jamais reprise.
	if
		loaded
		and rig.sources[clip] == animation
		and not R15Rules.StaleTrack(loaded.Length, trackBorn[loaded] ~= nil)
	then
		return loaded
	end
	if loaded then
		loaded:Stop(0)
		loaded:Destroy()
		rig.tracks[clip] = nil
		rig.sources[clip] = nil
	end
	if animation == nil or not rig.holder:IsDescendantOf(game) then
		return nil
	end
	local made = loadTrack(rig, clip, animation)
	if made == nil then
		giveUp(clip, "LoadAnimation refusé", false)
		return nil
	end
	made.Looped = R15Rules.Looped(clip)
	made.Priority = PRIORITY[R15Rules.Priority(clip)] or Enum.AnimationPriority.Core
	watchTrack(rig, clip, made, 1)
	return made
end

function R15Rig.Play(rig: Rig, clip: R15Rules.ClipKey, speed: number)
	rig.wanted = clip
	local resolved = R15Rules.Resolve(clip, R15Rig.Available())
	if resolved == nil then
		R15Rig.Freeze(rig)
		return
	end
	local wanted = track(rig, resolved)
	if wanted == nil then
		return
	end
	checkLoaded(rig, resolved, wanted)
	if rig.current ~= resolved then
		local previous = if rig.current then rig.tracks[rig.current :: string] else nil
		if previous and previous ~= wanted then
			previous:Stop(FADE)
		end
		rig.current = resolved
		wanted:Play(FADE)
		rig.speed = speed
		wanted:AdjustSpeed(speed)
	elseif not wanted.IsPlaying then
		wanted:Play(FADE)
		rig.speed = speed
		wanted:AdjustSpeed(speed) -- piste rechargée (repli) ou geste Wave rejoué
	end
	if math.abs(rig.speed - speed) > 0.02 then
		rig.speed = speed
		wanted:AdjustSpeed(speed)
	end
end

-- Décale la piste courante à `seconds` (modulo sa durée) : tout de suite si elle est chargée, sinon dès qu'elle l'est
-- (au plus 2 × LoadTimeoutSeconds, vérifié 5 fois par seconde). QA S3-10 : décalage de phase des skieurs de la file,
-- perdu quand la piste venait d'être chargée (durée encore nulle au 1er Play).
function R15Rig.SetPhase(rig: Rig, seconds: number)
	local clip = rig.current
	if clip == nil or typeof(seconds) ~= "number" or seconds ~= seconds or math.abs(seconds) == math.huge then
		return
	end
	local playing = rig.tracks[clip]
	if playing == nil then
		return
	end
	if playing.Length > 0 then
		playing.TimePosition = seconds % playing.Length
		return
	end
	task.spawn(function()
		local deadline = os.clock() + 2 * CharacterRigs.LoadTimeoutSeconds
		while os.clock() < deadline do
			task.wait(0.2)
			if rig.current ~= clip or rig.tracks[clip] ~= playing then
				return
			end
			if playing.Length > 0 then
				playing.TimePosition = seconds % playing.Length
				return
			end
		end
	end)
end

-- Geste ponctuel (Wave : piste non bouclée, priorité Action) joué PAR-DESSUS le clip courant (marche), sans le
-- remplacer ; rien s'il joue déjà ou s'il n'existe pas. Pendant une marche (Walk, Run, Ski) : salut par défaut de
-- Roblox (OVERLAY_WAVE), Wave_R15 écrivant aussi les jambes.
function R15Rig.Gesture(rig: Rig, clip: R15Rules.ClipKey)
	local clips = R15Rig.Available()
	local moving = rig.current ~= nil and MOVING[rig.current :: string] == true
	local wanted: AnimationTrack? = nil
	if clip == "Wave" and moving and overlayWave then
		wanted = rig.tracks[OVERLAY_WAVE]
		if wanted == nil then
			local made = loadTrack(rig, OVERLAY_WAVE, overlayWave :: Animation)
			if made then
				made.Looped = false
				made.Priority = Enum.AnimationPriority.Action
			end
			wanted = made
		end
	elseif clips[clip] then
		wanted = track(rig, clip)
	end
	if wanted and not wanted.IsPlaying then
		wanted:Play(FADE)
	end
end

-- Geste nommé (Config Gestures : Marcel_Point, Marcel_OfferChest, Marcel_Clap), Action, par-dessus le clip courant.
-- `hold` : pose tenue à ce temps (AdjustSpeed(0)) ; `maxSeconds` : arrêt en fondu (boucle). Relancé s'il joue déjà.
-- nil : geste inconnu, rig hors du monde ou asset illisible (l'appelant garde sa scène sans geste).
function R15Rig.NamedGesture(rig: Rig, name: string): AnimationTrack?
	readClips()
	local _, spec = R15Rules.GestureAsset(name)
	local animation = gestureAnimations[name]
	if spec == nil or animation == nil or gestureRefused[name] then
		return nil -- QA S3-10 : un geste refusé au préchargement n'est pas annoncé comme joué
	end
	local key = `Gesture:{name}`
	local wanted = rig.tracks[key]
	if wanted == nil then
		local made = loadTrack(rig, key, animation)
		if made == nil then
			return nil
		end
		made.Looped = spec.looped
		made.Priority = Enum.AnimationPriority.Action
		wanted = made
	end
	local playing = wanted :: AnimationTrack
	local run = (gestureRuns[playing] or 0) + 1
	gestureRuns[playing] = run -- un lancement plus récent annule la pose tenue et l'arrêt des précédents
	playing:Play(FADE)
	playing:AdjustSpeed(1)
	local hold = spec.hold
	if hold then
		task.delay(hold, function()
			if gestureRuns[playing] == run and playing.IsPlaying then
				local length = playing.Length
				playing.TimePosition = if length > 0 then math.min(hold, length - 1 / 60) else hold
				playing:AdjustSpeed(0)
			end
		end)
	end
	local maxSeconds = spec.maxSeconds
	if maxSeconds then
		task.delay(maxSeconds, function()
			if gestureRuns[playing] == run and playing.IsPlaying then
				playing:Stop(GESTURE_STOP_FADE)
			end
		end)
	end
	return playing
end

function R15Rig.StopGesture(rig: Rig, name: string, fade: number?)
	local playing = rig.tracks[`Gesture:{name}`]
	if playing and playing.IsPlaying then
		playing:Stop(fade or GESTURE_STOP_FADE)
	end
end

function R15Rig.Freeze(rig: Rig)
	if rig.current == nil then
		return
	end
	for _, loaded in rig.tracks do
		if loaded.IsPlaying then
			loaded:Stop(0)
		end
	end
	rig.current = nil
	-- Pose de repos : l'Animator n'écrit plus rien une fois toutes les pistes arrêtées.
	for _, joint in rig.joints do
		joint.Transform = CFrame.identity
	end
end

-- ===== Lot 2 (2026-12-10 soir) : objets tenus et perche du téléski =====

export type PropKind = "Cup" | "Ticket"

-- Objets créés au besoin, une fois par rig (clés faibles : un rig détruit les libère avec son enveloppe).
local propsOf: { [Rig]: { [string]: BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local hangerOf: { [Rig]: { bar: BasePart, stem: BasePart, barWeld: Weld, stemWeld: Weld, length: number } } = setmetatable(
	{},
	{ __mode = "k" }
) :: any

local function looseProp(name: string, size: Vector3, color: Color3, holder: Instance): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	setupPart(part, false)
	part.Transparency = 1
	part.Parent = holder
	return part
end

-- Objet tenu dans la main droite (fiche « Lot 2 ») : gobelet sur le repère CupGrip (Drink_Cocoa), forfait sur
-- TicketGrip (Staff_TicketHandover). Créé une fois HORS de l'avatar (dans l'enveloppe), soudé à RightHand (Weld,
-- C0 = repère de la fiche), puis seulement montré ou caché. Sans main droite : rien.
function R15Rig.SetProp(rig: Rig, kind: PropKind, shown: boolean): BasePart?
	local props = propsOf[rig]
	if props == nil then
		props = {}
		propsOf[rig] = props
	end
	local list = props :: { [string]: BasePart }
	local part = list[kind]
	if part == nil then
		if not shown then
			return nil
		end
		local hand = rig.avatar:FindFirstChild("RightHand", true)
		if hand == nil or not hand:IsA("BasePart") then
			return nil
		end
		local lot2 = CharacterRigs.Lot2
		local grip: CFrame
		local inside: CFrame
		local made: BasePart
		if kind == "Cup" then
			-- Gobelet : cylindre (axe X des cylindres Roblox) couché sur l'axe « haut » (+Y) du repère du gobelet.
			local size = lot2.Cup.Size
			made = looseProp("MET_Cup", Vector3.new(size.Y, size.X, size.Z), lot2.Cup.Color, rig.holder)
			made.Shape = Enum.PartType.Cylinder
			grip = lot2.Cup.Grip
			inside = CFrame.Angles(0, 0, -math.pi / 2)
		else
			made = looseProp("MET_Ticket", lot2.Ticket.Size, lot2.Ticket.Color, rig.holder)
			grip = lot2.Ticket.Grip
			inside = CFrame.identity
		end
		local attachment = Instance.new("Attachment")
		attachment.Name = if kind == "Cup" then "CupGrip" else "TicketGrip"
		attachment.CFrame = grip
		attachment.Parent = hand
		local weld = Instance.new("Weld")
		weld.Name = "GripWeld"
		weld.Part0 = hand
		weld.Part1 = made
		weld.C0 = grip
		weld.C1 = inside
		weld.Parent = made
		list[kind] = made
		part = made
	end
	local p = part :: BasePart
	local transparency = if shown and rig.detailed then 0 else 1
	if p.Transparency ~= transparency then
		p.Transparency = transparency
	end
	return p
end

local function hangerPart(name: string, color: Color3, rig: Rig): (BasePart, Weld)
	local part = looseProp(name, Vector3.one, color, rig.holder)
	local weld = Instance.new("Weld")
	weld.Part0 = rig.root
	weld.Part1 = part
	weld.Parent = part
	return part, weld
end

-- Perche du téléski (TBar_Ride) soudée à la racine : barre sous les fesses au repère de la fiche (PivotOffset,
-- tige inclinée de TiltDegrees vers l'amont), tige de `stemLength` studs jusqu'au câble. nil : perche cachée.
function R15Rig.SetHanger(rig: Rig, stemLength: number?)
	local hanger = hangerOf[rig]
	if stemLength == nil then
		if hanger then
			hanger.bar.Transparency = 1
			hanger.stem.Transparency = 1
		end
		return
	end
	local cfg = CharacterRigs.Lot2.TBar
	if hanger == nil then
		local bar, barWeld = hangerPart("MET_TBarBar", cfg.BarColor, rig)
		local stem, stemWeld = hangerPart("MET_TBarStem", cfg.StemColor, rig)
		bar.Size = cfg.BarSize
		hanger = { bar = bar, stem = stem, barWeld = barWeld, stemWeld = stemWeld, length = -1 }
		hangerOf[rig] = hanger
	end
	local h = hanger :: { bar: BasePart, stem: BasePart, barWeld: Weld, stemWeld: Weld, length: number }
	local pivot = cfg.PivotOffset * CFrame.Angles(math.rad(-cfg.TiltDegrees), 0, 0)
	local length = stemLength :: number
	if math.abs(h.length - length) > 0.05 then
		h.length = length
		h.barWeld.C0 = pivot
		h.stem.Size = Vector3.new(cfg.StemWidth, length, cfg.StemWidth)
		h.stemWeld.C0 = pivot * CFrame.new(0, length / 2, 0)
	end
	if h.bar.Transparency ~= 0 then
		h.bar.Transparency = 0
		h.stem.Transparency = 0
	end
end

-- Piste d'un geste joué une fois (Gesture) : temps écoulé dans le clip, nil s'il ne joue pas.
function R15Rig.GestureTime(rig: Rig, clip: string): number?
	local playing = rig.tracks[clip]
	if playing and playing.IsPlaying then
		return playing.TimePosition
	end
	return nil
end

local function sorted(set: { [string]: boolean }): { string }
	local out: { string } = {}
	for key in set do
		table.insert(out, key)
	end
	table.sort(out)
	return out
end

function R15Rig.Diagnose(): Diagnosis
	local rigs, playing = 0, 0
	local unloaded: { [string]: boolean } = {}
	for rig in created do
		if rig.holder:IsDescendantOf(workspace) then
			rigs += 1
			playing += #rig.animator:GetPlayingAnimationTracks()
			for clip, loaded in rig.tracks do
				if loaded.Length <= 0 then
					unloaded[clip] = true
				end
			end
		end
	end
	return {
		rigs = rigs,
		playing = playing,
		unloaded = sorted(unloaded),
		failed = sorted(failed),
		clips = sorted(available),
		accessories = table.clone(accessoryTally),
	}
end

return R15Rig
