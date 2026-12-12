--!strict
-- HeritagePrompt : vestiges d'Émile à l'écran : invite près d'un vestige (« Réparer : 100,00 € » / « Dégager »), refus clairs, confirmation avant de dégager, résultat, repère au-dessus de la vieille buvette pendant la mission 1.2. Propriétaire : ui-ux.
-- Spécification : docs/ui/PHASE3_UI_HISTOIRE.md §4 ; GDD v1.4 §11.1 (réparer = prix du neuf, dégager = 0 €, irréversible ;
-- « Réparer » grisé avec la raison si un café existe) ; CHAPITRE_01_HERITAGE.md §5 (mission 1.2 : réparer ou café
-- neuf, au choix) et §7 ; DEC-018 (une action en une ou deux pressions, jamais bloqué sans savoir quoi faire) ; DEC-020.
--
-- Règles :
-- - Intentions seulement, par HeritageController (Lead Luau) : Nearest(), RequestRepair(id), RequestClear(id). Le
--   serveur décide (fonds, station ouverte, café unique, portée) ; les refus affichés AVANT la pression sont
--   indicatifs (attributs Cents et StationOpen, station répliquée) et ne remplacent jamais le serveur.
-- - Invite seulement à pied, en exploration, près du vestige (PROMPT_METERS ; la portée du serveur est plus grande),
--   hors menu, cinématique, journal et conduite de la dameuse. Une pression : Réparer, ou Dégager un vieux panneau
--   (l'action de la mission secrète). Dégager la clôture ou la buvette (perte définitive) : DEUX pressions de la même
--   touche, avec le texte de confirmation ; Rond, Retour arrière, s'éloigner ou 5 s d'attente annulent.
-- - Vieux télésiège : invite d'information seulement (« tu pourras le réparer au chapitre 3 »), 6 s par approche.
-- - La touche passe par l'action HeritageAction du Lead (contexte dédié, voir PHASE3_UI_HISTOIRE §7) qui appelle
--   Activate() ; sur tactile et à la souris, l'invite est elle-même un bouton.
--
-- API (branchement par le Lead Luau, UiController ; docs/ui/PHASE3_UI_HISTOIRE.md §7) :
--   HeritagePrompt.Init(deps: Deps)
--   HeritagePrompt.Activate()                       -- action HeritageAction (Carré / E) ou toucher de l'invite
--   HeritagePrompt.GetTarget(): string?             -- vestige actionnable proposé (nil : aucun ; le Lead active son contexte)
--   HeritagePrompt.TargetChanged : Signal<(string?)>
--   HeritagePrompt.ShowResult(result: ActionResult) -- réponse du serveur (HeritageRepair / HeritageClear), pour les refus
--
-- Prise en main Ultra (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §2.2) : le résultat (« Réparé », « Dégagé », refus du
-- serveur) passe par la file unique UI/Notices (réponse immédiate, carte UI/MessageCard en haut) au lieu de remplacer
-- l'invite pendant 3,5 s : plus de texte transitoire hors de la file, plus de chevauchement avec les autres messages.
--
-- Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 4) : invite en papier opaque bordé de laiton
-- (refus : rouge d'encre ; confirmation avant de dégager : or foncé), nom du vestige manuscrit à l'encre, glyphe de
-- touche sur une pastille de cuir (lisible sur le papier), raison du refus en rouge d'encre AVEC « Réparer : … »
-- (jamais la couleur seule) ; repère de la buvette en étiquette de papier bordée de cuir.
--
-- Invite au-dessus de l'objet (ui-ux, 2026-12-10, demande du créateur ; docs/ui/SOUS_TITRES_ET_INVITES.md §2) :
-- l'invite flotte au-dessus du vestige (UI/WorldPrompt, propriétaire « Heritage ») ; l'invite du bas de l'écran ne
-- revient que si elle ne tient pas (vestige hors champ, HUD, sous-titres). Jamais en même temps que l'invite de la
-- refonte (« Interact », prioritaire comme son contexte d'entrée) : une seule invite à l'écran.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Utilities = Shared:WaitForChild("Utilities")
local BuildGeometry = require(Utilities:WaitForChild("BuildGeometry"))
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Utilities:WaitForChild("Format"))
local Heritage = require(Config:WaitForChild("Heritage"))
local HeritageRules = require(Utilities:WaitForChild("HeritageRules"))
local NewStartLayout = require(Utilities:WaitForChild("NewStartLayout"))
local Signal = require(Utilities:WaitForChild("Signal"))
local World = require(Config:WaitForChild("World"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local H = Strings.Heritage
local ATTR = ClientContract.PlayerAttributes
local HATTR = ClientContract.HeritageAttributes
local DISPLAY_ORDER = 14 -- sous la dameuse (15) et les écrans modaux
local DEFAULT_ACTION = "HeritageAction" -- action proposée au Lead (Carré / E, contexte « Heritage »)
local PROMPT_METERS = 15 -- distance d'affichage de l'invite (le serveur accepte plus loin : Limits.MaxBuildReach)
local CONFIRM_SECONDS = 5
local LOCKED_SECONDS = 6 -- invite d'information (vieux télésiège), une fois par approche
local POLL_SECONDS = 0.25
local CONFIRM: { [string]: boolean } = { Buvette = true, Fence = true, StationSign = true } -- perte définitive : deux pressions
local MARKER_MISSION = "Ch01M2" -- « Une étoile au-dessus de la vallée » : réparer la buvette ou un café neuf

export type Deps = {
	heritage: any, -- HeritageController : Nearest(), RequestRepair(id), RequestClear(id), GetStates(), StatesChanged
	build: any?, -- BuildController : GetStatus() (mode), IsPaused(), StateChanged
	input: any?, -- InputController : GetDevice(), GetLabel(name, device), GetKeyImage(name), DeviceChanged
	story: any?, -- StoryController : GetMissions(), Changed (repère de la buvette pendant la mission 1.2)
	groomer: any?, -- GroomerController : IsDriving()
	cinematic: any?, -- CinematicController : IsPlaying()
	action: string?, -- action liée à Activate (défaut "HeritageAction")
	suppressed: (() -> boolean)?, -- vrai : aucune invite (refonte, phase Réveil : le guidage passe par les boutons)
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
}

type Offer = {
	id: string,
	action: "Repair" | "Clear" | "Locked",
	cost: number,
}

local HeritagePrompt = {}
HeritagePrompt.TargetChanged = Signal.new() :: Signal.Signal<string?>

local player = Players.LocalPlayer
local deps: Deps? = nil
local screen: Components.ScaledScreen? = nil
local invite: TextButton? = nil
local titleLabel: TextLabel? = nil
local actionHint: Components.KeyHint? = nil
local noteLabel: TextLabel? = nil
local marker: BillboardGui? = nil
local markerText: TextLabel? = nil

local offer: Offer? = nil
local lastTargetId: string? = nil
local armedId: string? = nil
local armedUntil = 0
local lockedShownFor: string? = nil
local lockedUntil = 0
local lastStates: { [string]: string } = {}
local QUIET_SECONDS = 3 -- après le chargement du profil : aucun « Dégagé ! » pour l'état relu de la sauvegarde
local quietUntil = 0

local function call(target: any, name: string, ...: any): any
	return Components.call(target, name, ...)
end

local function device(): string
	local value = call(deps and deps.input, "GetDevice")
	return if typeof(value) == "string" then value else "KeyboardMouse"
end

local function actionName(): string
	return if deps and deps.action then deps.action else DEFAULT_ACTION
end

local function num(name: string): number
	local value = player:GetAttribute(name)
	return if typeof(value) == "number" and value == value then value else 0
end

-- Modèle répliqué d'un vestige (Station/Heritage/Heritage_<Id>), nil s'il n'existe pas (dégagé ou pas encore posé).
local function vestigeModel(id: string): Model?
	local station = StationView.Folder()
	local folder = if station then station:FindFirstChild(Heritage.FolderName) else nil
	if folder == nil then
		return nil
	end
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute(HATTR.HeritageId) == id then
			return child
		end
	end
	local named = folder:FindFirstChild("Heritage_" .. id)
	return if named and named:IsA("Model") then named else nil
end

local function vestigePosition(id: string): Vector3?
	local model = vestigeModel(id)
	if model then
		return model:GetPivot().Position + Vector3.new(0, 6, 0)
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root.Position else nil
end

-- Le joueur est-il libre d'agir (à pied, en exploration, aucun écran par-dessus) ?
local function free(): boolean
	if player:GetAttribute(ATTR.DataState) ~= "Loaded" then
		return false
	end
	local suppressed = deps and deps.suppressed
	if suppressed then
		local ok, value = pcall(suppressed)
		if ok and value == true then
			return false
		end
	end
	if call(deps and deps.build, "IsPaused") == true then
		return false
	end
	local status = call(deps and deps.build, "GetStatus")
	if typeof(status) == "table" and status.mode == "Build" then
		return false
	end
	if call(deps and deps.groomer, "IsDriving") == true or call(deps and deps.cinematic, "IsPlaying") == true then
		return false
	end
	return true
end

-- Vestige verrouillé le plus proche (vieux télésiège : réparable plus tard), à moins de PROMPT_METERS.
local function nearestLocked(states: { [string]: string }): string?
	local origin = StationView.Origin()
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if origin == nil or root == nil or not root:IsA("BasePart") then
		return nil
	end
	local from = BuildGeometry.ToLocal(origin, root.Position)
	local reach = World.MetersToStuds(PROMPT_METERS)
	for _, id in Heritage.Order do
		local spec = Heritage.Specs[id]
		if spec.repairFromChapter ~= nil and spec.repair == nil and (states[id] or "Ruin") == "Ruin" then
			local distance =
				BuildGeometry.DistanceToRect(from, HeritageRules.Center(spec), spec.size, HeritageRules.Yaw(spec))
			if distance <= reach then
				return id
			end
		end
	end
	return nil
end

local function computeOffer(): Offer?
	if not free() then
		return nil
	end
	local target = call(deps and deps.heritage, "Nearest")
	if typeof(target) == "table" and typeof(target.id) == "string" then
		local spec = Heritage.Specs[target.id]
		local meters = if spec and spec.clearReach then math.min(spec.clearReach, PROMPT_METERS) else PROMPT_METERS
		if typeof(target.distance) == "number" and target.distance <= World.MetersToStuds(meters) then
			return {
				id = target.id,
				action = if target.action == "Repair" then "Repair" else "Clear",
				cost = if typeof(target.cost) == "number" then target.cost else 0,
			}
		end
	end
	local states = call(deps and deps.heritage, "GetStates")
	local locked = nearestLocked(if typeof(states) == "table" then states else {})
	if locked then
		return { id = locked, action = "Locked", cost = 0 }
	end
	return nil
end

-- Raison pour laquelle « Réparer » est grisé (indicatif ; le serveur décide), nil si rien ne l'empêche.
local function repairBlocked(cost: number): string?
	if player:GetAttribute(ATTR.StationOpen) ~= true then
		return H.RepairBlocked.Closed
	end
	local summary = StationView.Summarize()
	if (summary.counts.Cafe or 0) > 0 then
		return H.RepairBlocked.Cap
	end
	local cents = num(ATTR.Cents)
	if cents < cost then
		return Strings.Fill(H.RepairBlocked.Funds, { missing = Format.Money(cost - cents) })
	end
	return nil
end

local function keyText(word: string): (string?, string)
	local current = device()
	if current == "Touch" then
		return nil, word
	end
	local name = actionName()
	if current == "Gamepad" then
		local image = call(deps and deps.input, "GetKeyImage", name)
		if typeof(image) == "string" and image ~= "" then
			return image, word
		end
	end
	local label = call(deps and deps.input, "GetLabel", name, current)
	if typeof(label) == "string" and label ~= "?" then
		return nil, `{label} : {word}`
	end
	return nil, word
end

-- Seconde pression : « [icône] encore : confirmer », « E encore : confirmer » ou « Touche encore pour confirmer ».
local function confirmText(): (string?, string)
	local current = device()
	if current == "Touch" then
		return nil, H.ConfirmAgainTouch
	end
	local name = actionName()
	if current == "Gamepad" then
		local image = call(deps and deps.input, "GetKeyImage", name)
		if typeof(image) == "string" and image ~= "" then
			return image, H.ConfirmAgainIcon
		end
	end
	local label = call(deps and deps.input, "GetLabel", name, current)
	local key = if typeof(label) == "string" and label ~= "?" then label else ""
	return nil, if key ~= "" then Strings.Fill(H.ConfirmAgain, { key = key }) else H.ConfirmAgainTouch
end

local function cancelLabel(): string
	local current = device()
	if current == "Touch" then
		return ""
	end
	return Strings.Fill(H.ConfirmCancel, { key = if current == "Gamepad" then "Rond" else "Retour arrière" })
end

-- ===== Affichage =====

function HeritagePrompt.Refresh()
	local scaled, button, title, hint, note = screen, invite, titleLabel, actionHint, noteLabel
	if scaled == nil or button == nil or title == nil or hint == nil or note == nil then
		return
	end
	local now = os.clock()
	local current = offer
	if armedId and (current == nil or current.id ~= armedId or now > armedUntil) then
		armedId = nil
	end
	-- Place : en bas au centre à pied ; en haut (sous les messages du HUD) en construction, où la barre occupe le bas.
	local status = call(deps and deps.build, "GetStatus")
	if typeof(status) == "table" and status.mode == "Build" then
		button.AnchorPoint = Vector2.new(0.5, 0)
		button.Position = UDim2.new(0.5, 0, 0, 84)
	else
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(0.5, 0, 1, -176)
	end
	if current == nil or (current.action == "Locked" and now > lockedUntil) then
		WorldPrompt.Set("Heritage", nil)
		button.Visible = false
		scaled.gui.Enabled = false
		return
	end
	title.Text = Strings.HeritageName(current.id)
	title.TextColor3 = K.Ink
	local image: string?, label = nil, ""
	local noteText, noteColor = "", K.InkSoft
	local dim = false
	-- Invite au-dessus du vestige (UI/WorldPrompt, demande du créateur du 2026-12-10) : verbe sans le nom de la touche
	-- (la pastille montre Carré ou E), titre = nom du vestige, même note.
	local worldVerb = ""
	local worldNoKey = false
	if current.action == "Locked" then
		hint.frame.Visible = false
		noteText = (H.Locked :: any)[current.id] or H.NotClearable
		worldNoKey = true
	elseif current.action == "Repair" then
		worldVerb = Strings.HeritageRepairCost(Format.Money(current.cost))
		image, label = keyText(worldVerb)
		local blocked = repairBlocked(current.cost)
		if blocked then
			dim = true
			noteText, noteColor = H.RepairTitle .. blocked, K.RedInk
		end
	elseif armedId == current.id then
		image, label = confirmText()
		worldVerb = if device() == "Touch" then H.ConfirmAgainTouch else H.ConfirmAgainIcon
		noteText, noteColor = Strings.HeritageClearConfirm(current.id), K.GoldInk
		local cancel = cancelLabel()
		if cancel ~= "" then
			noteText ..= `  ·  {cancel}`
		end
	else
		local isSign = string.sub(current.id, 1, 7) == "OldSign"
		local word = if isSign then H.ClearSign else `{H.Clear} ({H.ClearFree})`
		worldVerb = word
		image, label = keyText(word)
	end
	local model = vestigeModel(current.id)
	local base = vestigePosition(current.id)
	WorldPrompt.Set("Heritage", {
		id = `Heritage:{current.id}:{current.action}`,
		anchor = if model and base then WorldPrompt.AnchorAbove(model, model:GetPivot().Position) else nil,
		title = if worldNoKey then nil else Strings.HeritageName(current.id),
		verb = if worldNoKey then Strings.HeritageName(current.id) else worldVerb,
		note = if noteText == "" then nil else noteText,
		noteColor = noteColor,
		ready = not dim,
		noKey = worldNoKey,
		padKey = Enum.KeyCode.ButtonX,
		letter = "E",
		edge = if noteColor == K.RedInk then K.RedInk elseif noteColor == K.GoldInk then K.GoldDeep else K.Brass,
		onPress = HeritagePrompt.Activate,
	})
	button.Visible = WorldPrompt.IsScreen("Heritage")
	scaled.gui.Enabled = button.Visible
	if current.action ~= "Locked" then
		hint.frame.Visible = true
		Components.setKeyHint(hint, image, label)
		hint.text.TextColor3 = if dim then K.LockedInk else K.Ink
		hint.text.TextTransparency = 0 -- gris verrou lisible (4,8:1) : plus de transparence sur le papier
	end
	note.Text = noteText
	note.TextColor3 = noteColor
	note.Visible = noteText ~= ""
	button.Size = UDim2.fromOffset(560, if note.Visible then 128 else 92)
	local stroke = button:FindFirstChild("Stroke")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = if noteColor == K.RedInk then K.RedInk elseif noteColor == K.GoldInk then K.GoldDeep else K.Brass
	end
end

-- Résultat (réparé, dégagé, refus du serveur) : message de la file unique, affiché sur-le-champ (réponse à une action).
local function showResult(text: string, kind: Notices.Kind)
	Notices.Toast(text, { immediate = true, kind = kind, tone = if kind == "Error" then "error" else "success" })
	HeritagePrompt.Refresh()
end

-- Repère au-dessus de la vieille buvette : mission 1.2 ouverte, buvette en ruine, aucun café, exploration.
local function refreshMarker()
	local billboard, label = marker, markerText
	if billboard == nil or label == nil then
		return
	end
	local missions = call(deps and deps.story, "GetMissions")
	local states = call(deps and deps.heritage, "GetStates")
	-- Nouveau début (DEC-163) : la plaque du café donne son prix ; l'ancien « Réparable : 10 000 € » le contredisait.
	local show = free()
		and not NewStartLayout.IsOn()
		and typeof(missions) == "table"
		and missions[MARKER_MISSION] == "Open"
		and typeof(states) == "table"
		and states.Buvette == "Ruin"
		and (StationView.Summarize().counts.Cafe or 0) == 0
		and (offer == nil or offer.id ~= "Buvette")
	local model = if show then vestigeModel("Buvette") else nil
	billboard.Adornee = model
	billboard.Enabled = model ~= nil
	local spec = Heritage.Specs.Buvette
	local cost = if spec and spec.repair then spec.repair.cost else 0
	label.Text = `{Strings.HeritageName("Buvette")}\n{Strings.Fill(H.Marker, { price = Format.Money(cost) })}`
end

-- Changement d'état d'un vestige (attribut Heritage, posé par le serveur) : résultat + retour d'action.
local function onStatesChanged(states: any)
	if typeof(states) ~= "table" then
		return
	end
	-- Au chargement (et juste après : migration, revalidation), les changements sont silencieux.
	local quiet = player:GetAttribute(ATTR.DataState) ~= "Loaded" or os.clock() < quietUntil
	for id, state in states do
		local before = lastStates[id]
		if quiet then
			continue
		elseif before == "Ruin" and state == "Repaired" then
			showResult(H.Repaired, "Success")
			local spec = Heritage.Specs[id]
			local cost = if spec and spec.repair then spec.repair.cost else 0
			Feedback.Play("Purchase", { worldPosition = vestigePosition(id), text = Format.Money(-cost), gui = invite })
		elseif before == "Ruin" and state == "Cleared" then
			showResult(Strings.Fill(H.Cleared, { name = Strings.HeritageName(id) }), "Success")
			Feedback.Play("Remove", { worldPosition = vestigePosition(id), gui = invite })
		end
	end
	lastStates = {}
	for id, state in states do
		lastStates[id] = state
	end
	refreshMarker()
end

function HeritagePrompt.ShowResult(result: any)
	if typeof(result) ~= "table" or result.ok == true then
		return
	end
	if result.action ~= "HeritageRepair" and result.action ~= "HeritageClear" then
		return
	end
	local code = if typeof(result.error) == "string" then result.error else "Invalid"
	local text = if code == "Funds" and typeof(result.cost) == "number"
		then Strings.FundsNeeded(Format.Money(result.cost))
		else (H.Errors :: any)[code] or H.Errors.Invalid
	showResult(H.RepairTitle .. text, "Error")
	Feedback.Play("Refuse", { gui = invite })
end

function HeritagePrompt.GetTarget(): string?
	local current = offer
	return if current and current.action ~= "Locked" then current.id else nil
end

function HeritagePrompt.Activate()
	local current = offer
	if current == nil or not free() then
		return
	end
	if current.action == "Locked" then
		Feedback.Play("Refuse", { gui = invite })
		return
	end
	if current.action == "Repair" then
		if repairBlocked(current.cost) then
			Feedback.Play("Refuse", { gui = invite })
			return
		end
		call(deps and deps.heritage, "RequestRepair", current.id)
		Feedback.Play("UiConfirm", { gui = invite })
		return
	end
	if CONFIRM[current.id] and armedId ~= current.id then
		armedId = current.id
		armedUntil = os.clock() + CONFIRM_SECONDS
		Feedback.Play("UiConfirm", { gui = invite })
		HeritagePrompt.Refresh()
		task.delay(CONFIRM_SECONDS + 0.05, HeritagePrompt.Refresh)
		return
	end
	armedId = nil
	call(deps and deps.heritage, "RequestClear", current.id)
	HeritagePrompt.Refresh()
end

local function poll()
	local next = computeOffer()
	local previous = offer
	offer = next
	-- Invite d'information : 6 s par approche.
	if next and next.action == "Locked" then
		if lockedShownFor ~= next.id then
			lockedShownFor = next.id
			lockedUntil = os.clock() + LOCKED_SECONDS
		end
	elseif next == nil then
		lockedShownFor = nil
	end
	local id = HeritagePrompt.GetTarget()
	if id ~= lastTargetId then
		lastTargetId = id
		HeritagePrompt.TargetChanged:Fire(id)
	end
	if previous ~= nil or next ~= nil then
		HeritagePrompt.Refresh()
	end
	refreshMarker()
end

-- ===== Construction =====

local function build(playerGui: Instance, current: Deps)
	local preference = current.getUiScalePreference or function(): number
		return 1
	end
	local scaled = Components.scaledScreen(playerGui, "MET_Heritage", DISPLAY_ORDER, preference, current.uiScaleChanged)
	screen = scaled
	local button = Components.make("TextButton", {
		Name = "HeritageInvite",
		Text = "",
		AutoButtonColor = true,
		Selectable = false,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -176), -- au-dessus du bouton « Damer la piste » (GroomerScreen, -110)
		Size = UDim2.fromOffset(560, 92),
		BorderSizePixel = 0,
		Visible = false,
	}, scaled.root) :: TextButton
	Components.corner(button, 0.2)
	Components.stroke(button, K.Brass, 3)
	button.AutoButtonColor = false
	CarnetKit.DressPanel(button, K.Brass, 3)
	Components.make("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, button)
	Components.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}, button)
	titleLabel = Components.make("TextLabel", {
		Name = "Title",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 34),
		FontFace = F.Hand,
		TextSize = 26,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Text = "",
	}, button)
	actionHint = Components.keyHint(button, { Name = "Action", LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 34) }, 24)
	local hint = actionHint :: Components.KeyHint
	hint.text.FontFace = F.BodyBold
	hint.text.TextColor3 = K.Ink
	hint.text.TextXAlignment = Enum.TextXAlignment.Left
	-- Glyphe de manette sur une pastille de cuir (les glyphes clairs ne se lisent pas sur le papier).
	hint.icon.BackgroundColor3 = K.LeatherDark
	hint.icon.BackgroundTransparency = 0
	Components.corner(hint.icon, 0.5)
	noteLabel = Components.make("TextLabel", {
		Name = "Note",
		LayoutOrder = 3,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 40),
		FontFace = F.Body,
		TextSize = 19,
		TextWrapped = true,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Visible = false,
	}, button)
	button.Activated:Connect(HeritagePrompt.Activate)
	invite = button

	-- Repère au-dessus de la vieille buvette (affiché localement, rien n'est envoyé).
	local billboard = Components.make("BillboardGui", {
		Name = "MET_BuvetteMarker",
		Size = UDim2.fromOffset(280, 64),
		StudsOffsetWorldSpace = Vector3.new(0, 16, 0),
		MaxDistance = 700,
		AlwaysOnTop = false,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Enabled = false,
	}, playerGui) :: BillboardGui
	local label = Components.make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = K.Paper,
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextSize = 20,
		TextColor3 = K.Ink,
		TextWrapped = true,
		Text = "",
	}, billboard) :: TextLabel
	Components.corner(label, 0.2)
	Components.stroke(label, K.Leather, 2)
	marker = billboard
	markerText = label
end

local function onInputBegan(input: InputObject, processed: boolean)
	if armedId == nil then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonB or (key == Enum.KeyCode.Backspace and not processed) then
		armedId = nil
		Feedback.Play("UiBack")
		HeritagePrompt.Refresh()
	end
end

function HeritagePrompt.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui, dependencies)
	quietUntil = os.clock() + QUIET_SECONDS
	player:GetAttributeChangedSignal(ATTR.DataState):Connect(function()
		if player:GetAttribute(ATTR.DataState) == "Loaded" then
			quietUntil = os.clock() + QUIET_SECONDS
		end
	end)
	local initial = call(dependencies.heritage, "GetStates")
	if typeof(initial) == "table" then
		for id, state in initial do
			lastStates[id] = state
		end
	end
	Components.connect(dependencies.heritage, "StatesChanged", onStatesChanged)
	Components.connect(dependencies.heritage, "ResultReceived", HeritagePrompt.ShowResult)
	Components.connect(dependencies.input, "DeviceChanged", HeritagePrompt.Refresh)
	-- Invite au-dessus du vestige ou en bas de l'écran (UI/WorldPrompt) : relire la place quand elle change.
	WorldPrompt.Changed:Connect(function()
		local button, scaled = invite, screen
		if button and scaled then
			button.Visible = offer ~= nil and WorldPrompt.IsScreen("Heritage")
			scaled.gui.Enabled = button.Visible
		end
	end)
	Components.connect(dependencies.build, "StateChanged", poll)
	Components.connect(dependencies.story, "Changed", refreshMarker)
	UserInputService.InputBegan:Connect(onInputBegan)
	task.spawn(function()
		while screen ~= nil do
			local ok, err = pcall(poll)
			if not ok then
				warn(`[HeritagePrompt] {err}`)
			end
			task.wait(POLL_SECONDS)
		end
	end)
end

-- Invite du bas de l'écran quand elle est affichée, sinon nil (lecture seule : obstacle des sous-titres).
function HeritagePrompt.Gui(): GuiObject?
	local button, scaled = invite, screen
	if button == nil or scaled == nil or not button.Visible or not scaled.gui.Enabled then
		return nil
	end
	return button
end

return HeritagePrompt
