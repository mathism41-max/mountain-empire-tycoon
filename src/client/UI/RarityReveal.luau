--!strict
-- RarityReveal : mise en scène du déblocage d'un objet de collection selon sa rareté (DEC-097 : de plus en plus satisfaisant à chaque rareté, vrai palier entre Rare et Épique, son propre à chaque rareté, ≈ 3 s Commun, 5 s Légendaire, 8 s Divine, toujours passable). Propriétaire : ui-ux.
-- Spécification : docs/ui/RARITY_REVEAL.md. Règles pures (durées, temps forts, lumière, particules, sons, vibrations) :
-- UI/RarityRevealRules (testées par tests/unit/RarityReveal.spec). Style « Carnet d'Émile » (DEC-076) pour la carte.
-- Prêt pour le lot coffres G3 : AUCUN écran d'ouverture n'existe encore ; le futur ChestController (Lead) appelle
-- RarityReveal.Play(...) avec le RÉSULTAT du tirage fait par le serveur (Types/Chest.ChestDraw), jamais avant.
-- Règles :
-- - Affichage seulement : aucun réseau, aucune donnée de jeu, aucun tirage. « Poser maintenant » (U10) appelle le
--   rappel `onPlace` fourni par l'appelant (le Lead décide de l'intention à envoyer).
-- - Toujours passable : Croix / clic / toucher / Espace / Rond sautent à la carte finale dès 0,35 s (l'appui qui a
--   ouvert le coffre ne passe rien) ; la carte attend « Super ! » (Croix) ou Rond : le joueur lit son objet.
-- - Temps de l'interface (os.clock), jamais celui du jeu ; « Réduire les mouvements » de Roblox, Effets visuels et
--   Confort (UI/Feedback.VisualOptions) adoucissent le plan (RarityRevealRules.Plan) ; sons et vibrations passent par
--   UI/Feedback (réglages Sons et Vibrations respectés, rien pendant une cinématique).
-- - Plusieurs déblocages d'affilée : file d'attente, un à la fois. Le déblocage ATTEND que les autres fenêtres soient
--   fermées (carte « Bon retour », carrousel, menus, cinématique : `deps.isBusy`, fourni par UI/Refonte).
-- - Mise en page (retours Play du 2026-12-09) : scène, titre crié et boutons accrochés au CENTRE de l'écran (cadre
--   « Center »), en colonne : titre, carte, boutons sous la carte avec une marge ; la colonne rétrécit pour tenir dans
--   la zone sûre (fenêtre basse, Taille de l'interface 120 %), quel que soit le format (16:9, 21:9, téléphone).
-- - Une seule instance : rien n'est construit hors du client ; un 2e exemplaire du module (barre de commande de
--   Studio) transmet ses déblocages à celui du jeu par l'événement « PlayRequest » au lieu de construire ses écrans.
-- - Jamais la couleur seule : nom de la rareté, losanges de rang (◆◆◆◇◇◇) et titre crié dès Légendaire.
-- - Carte v2 (ui-ux, 2026-12-09, DEC-097 points 13 à 17, docs/ui/SAC_ET_REVELATION.md §2) : bouton principal selon le
--   genre de l'objet (Poser maintenant / Équiper / Mettre dans le sac) SEULEMENT si l'appelant fournit le rappel
--   (onPlace / onEquip / onBag) ; sinon « Super ! » comme avant (rien d'allumé tant que le serveur n'est pas branché).
--   « Plus tard » toujours présent (Rond aussi). Bouton principal choisi d'office à la manette, actif après 0,4 s.
--   Doublon : étoiles (★★☆, 3 au plus) et éclats, aucun bouton principal. Givré / diamant givré : cartouche, cristaux,
--   givre sur la carte, son, durée en plus ; diamant : numéro de série, scintillement. Objet secret : « ??? » jusqu'à
--   0,6 s après l'éclatement. Sac plein : « Mettre dans le sac » ouvre UI/GadgetBag.PickSlot (échange, rien de perdu).
--
-- API :
--   RarityReveal.Init(deps)
--   RarityReveal.Play(item, callbacks?)   -- item : { rarity, name, icon?, image?, duplicate?, shards?, pity?, canPlace?,
--                                         --   category?, action?, stars?, starAdded?, variant?, serial?, secret?,
--                                         --   bagFull?, id? } ; callbacks : { onPlace?, onEquip?, onBag?(slot?), onClosed? }
--   RarityReveal.Skip()                   -- saute à la carte finale (si passable)
-- Ouverture des coffres (ui-ux, 2026-12-09, DEC-097 point 23, docs/ui/OUVERTURE_COFFRE.md) : item.fromChest = true
--   quand le coffre a déjà tremblé dans le monde (UI/ChestOpening) : la révélation commence à l'éclatement, sans le
--   coffre dessiné ; item.fast = true (Ouverture rapide) : plan court. Givré : l'écran gèle et craque ; diamant givré :
--   tout l'écran devient de la glace qui éclate (UI/FrostScreen), puis le numéro de série se grave sur la carte.
--   RarityReveal.Close()                  -- ferme (et vide la file)
--   RarityReveal.IsOpen(): boolean
--   RarityReveal.SetHold(on)              -- arène des coffres (DEC-133) : les autres déblocages attendent la fin de la
--                                         --   scène ; item.inArena = true : carte compacte en bas, titre en haut
-- Arène (DEC-160) : le son Reveal<Rareté> (et la cloche des hautes raretés) est joué par l'ARÈNE, calé sur l'explosion :
--   ici, rien n'est rejoué quand item.inArena (sinon il passait deux fois). Les sons du givre restent.
-- Lot dans l'arène (DEC-160 point 5) : item.chain = true (avec inArena) : la carte de chaque coffre s'affiche à l'instant
--   de ChestArenaController.ChestRevealed(n), sans bouton et sans « Passer » (Rond et Espace vont à UI/ChestArenaSkip, qui
--   passe au coffre suivant) ; la suivante la remplace (Play puis Close(true), sans clignotement) ; le résumé de fin
--   (UI/ChestStrips) donne les boutons Poser / Équiper / Sac.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local ChestArena = require(game:GetService("ReplicatedStorage").Shared.Config.ChestArena)
local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local ChestOpeningRules = require(script.Parent:WaitForChild("ChestOpeningRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local FrostScreen = require(script.Parent:WaitForChild("FrostScreen"))
local GadgetBag = require(script.Parent:WaitForChild("GadgetBag"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local RarityRevealRules = require(script.Parent:WaitForChild("RarityRevealRules"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local K = CarnetTheme.Colors
local F = CarnetTheme.Fonts
local R = Strings.Rarity
local make = Components.make

export type Item = {
	rarity: string, -- identifiant de Config/Rarities
	name: string, -- nom affiché de l'objet (déjà traduit par l'appelant)
	icon: string?, -- clé de UI/Icons (repli : cadeau)
	image: string?, -- image de l'objet (rbxassetid://…), prioritaire sur l'icône
	duplicate: boolean?, -- déjà possédé : converti en éclats
	shards: number?,
	pity: boolean?, -- rareté choisie par la garantie
	canPlace: boolean?, -- objet de décor : bouton « Poser maintenant » (U10) ; = action "Place"
	-- Carte v2 (DEC-097 points 13 à 17) : tout est facultatif, l'absence garde la carte d'avant.
	id: string?, -- identifiant de l'objet (fenêtre « Ranger dans le sac »)
	category: string?, -- Types/Chest.CatalogCategory ou catégorie de la liste v6 (Companion, Monument, Emote, Title…)
	action: string?, -- "Place" | "Equip" | "Bag" : force le bouton principal
	stars: number?, -- doublon : étoiles APRÈS ce tirage (0..3)
	starAdded: boolean?, -- doublon : ce tirage a donné une étoile
	variant: string?, -- "Frost" (givré) | "DiamondFrost" (diamant givré, dès Légendaire)
	serial: number?, -- diamant givré : numéro de série (donné par le serveur)
	secret: boolean?, -- objet secret : « ??? » jusqu'à l'éclatement
	bagFull: boolean?, -- objet à utiliser et sac plein : « Mettre dans le sac » ouvre le choix de la place
	-- Ouverture des coffres (DEC-097 point 23) :
	fromChest: boolean?, -- le coffre a tremblé dans le monde (UI/ChestOpening) : début à l'éclatement
	fast: boolean?, -- « Ouverture rapide » : plan court
	-- Arène 3D des coffres (DEC-133, UI/ChestOpening) : la grotte a fait le spectacle ; ici, le titre en haut, la carte
	-- compacte (sans image : l'objet est sur son socle) et les boutons en bas ; ni voile ni rayons par-dessus la scène
	-- (RarityRevealRules.ForArena). Passe devant la file et n'attend pas les autres fenêtres.
	inArena: boolean?,
	-- Lot dans l'arène (DEC-160 point 5, UI/ChestOpening) : carte d'information seulement (voir l'en-tête).
	chain: boolean?,
}

export type Callbacks = {
	onPlace: (() -> ())?,
	onEquip: (() -> ())?,
	onBag: ((slot: number?) -> ())?, -- slot nil : 1re place libre (décidée par le serveur)
	onClosed: (() -> ())?,
}

export type Deps = {
	input: any?, -- InputController : GetDevice()
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	isShort: (() -> boolean)?, -- réglage « Cinématiques courtes » (D12)
	isBusy: (() -> boolean)?, -- une autre fenêtre, une cinématique ou une fenêtre sur le point de s'ouvrir : attendre
}

local DISPLAY_ORDER = 30 -- au-dessus des fenêtres (12 à 20), sous rien d'autre du jeu
local CARD_SIZE = Vector2.new(360, 400)
-- Colonne centrée (référence 1280 × 720) : titre crié, marge, carte (agrandie selon la rareté), marge, boutons.
local SHOUT_H, SHOUT_GAP = 80, 8
local BUTTONS_W, BUTTONS_H, BUTTONS_GAP = 560, 56, 28
local WAIT_STEP = 0.3 -- relecture des fenêtres ouvertes pendant l'attente (s)
local RELAY = "PlayRequest"
local GOLD = Color3.fromHex("F0C85A")
local FROST = Color3.fromHex("BFE6FF") -- bleu glacier (givre)
local DIAMOND = Color3.fromHex("F4FBFF") -- blanc diamant
local PRIMARY_GUARD = 0.4 -- s : le bouton principal ne répond pas tout de suite (l'appui qui passe ne pose rien)
local TWINKLE_STEP = 0.14 -- s entre deux scintillements de la carte (diamant givré)
-- Arène 3D (DEC-133) : carte compacte sans image (nom, ruban, note remontés de ARENA_SHIFT), accrochée en bas avec les
-- boutons ; titre en haut ; ARENA_VIEW px de référence gardés libres au milieu pour l'objet sur son socle.
local ARENA_SHIFT = 188
local ARENA_CARD_H = CARD_SIZE.Y - ARENA_SHIFT
local ARENA_VIEW = 220
-- Storyboard du 2026-12-11 (téléphone) : dans l'arène, la rareté est le plus gros texte de l'écran (pixels de référence).
local ARENA_SHOUT_SIZE = 72

local RarityReveal = {}

type Entry = { item: Item, callbacks: Callbacks? }

local deps: Deps = {}
local built = false
local relayTo: BindableEvent? = nil -- 2e exemplaire du module : transmet au premier
local veilGui: ScreenGui
local fxGui: ScreenGui
local fxScale: UIScale
local center: Frame
local centerFit: UIScale
local cardY = 0 -- centre de la carte, relatif au centre de l'écran (référence)
local veil: Frame
local tint: Frame
local flash: Frame
local stage: Frame
local fx: Frame -- particules et anneaux (vidé à chaque déblocage)
local rays: Frame
local beam: Frame
local chest: Frame
local card: Frame
local cardScale: UIScale
local itemHolder: Frame
local nameLabel: TextLabel
local ribbon: Frame
local ribbonLabel: TextLabel
local ribbonStroke: UIStroke
local cardStroke: UIStroke
local noteLabel: TextLabel
local shout: TextLabel
local skipButton: TextButton
local buttons: Frame
local continueButton: TextButton
local placeButton: TextButton -- bouton principal : Poser maintenant / Équiper / Mettre dans le sac
local variantBadge: TextLabel -- « ❄ Givré » / « ◆ Diamant givré · N° 12 »
local starsLabel: TextLabel -- « ★★☆ » (doublons)
local frostSheen: Frame -- givre sur la carte
local secretMark: TextLabel -- « ? » à la place de l'objet (objet secret)
local primaryAction: RarityRevealRules.Action? = nil
local cardShownAt = 0
local nameShown = true
local twinkleClock = 0

local queue: { Entry } = {}
local current: Entry? = nil
local plan: RarityRevealRules.Plan? = nil
local startClock = 0
local burstDone = false
local cardShown = false
local rainLeft = 0
local rainClock = 0
local stepConnection: RBXScriptConnection? = nil
local inputConnection: RBXScriptConnection? = nil
local previousSelection: GuiObject? = nil
local waiting = false
local openedAt = 0 -- os.clock() de l'ouverture réelle (garde de « Passer », même si l'on commence à l'éclatement)
local frostOptions: any = nil
local engraveText: string? = nil -- diamant givré : numéro de série gravé caractère par caractère
local engraveBase = ""
local engraveFrom = 0
local engraveFor = 0
local arenaMode = false -- déblocage en cours venu de l'arène des coffres (carte compacte)
local chainMode = false -- carte d'un lot dans l'arène : information seulement, aucune touche, aucun bouton
local holdOthers = false -- RarityReveal.SetHold : les déblocages ordinaires attendent la fin de la scène

-- ===== Construction (une fois) =====

local function gamepad(): boolean
	return RefonteKit.Device(deps.input) == "Gamepad"
end

local function build(playerGui: Instance)
	local existing = playerGui:FindFirstChild("MET_RarityRevealVeil")
	if existing then
		local relay = existing:FindFirstChild(RELAY)
		if relay and relay:IsA("BindableEvent") then
			relayTo = relay :: BindableEvent -- les écrans du jeu existent déjà : on leur transmet, on n'en crée pas d'autres
			return
		end
		existing:Destroy()
		local stale = playerGui:FindFirstChild("MET_RarityReveal")
		if stale then
			stale:Destroy()
		end
	end
	veilGui = make("ScreenGui", {
		Name = "MET_RarityRevealVeil",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = DISPLAY_ORDER,
		Enabled = false,
	}) :: ScreenGui
	pcall(function()
		(veilGui :: any).ScreenInsets = Enum.ScreenInsets.None -- le voile couvre tout l'écran (rien d'interactif)
	end)
	veil = make("Frame", {
		Name = "Veil",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, veilGui) :: Frame
	tint = make("Frame", {
		Name = "Tint",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, veilGui) :: Frame
	make("UIGradient", { -- teinte plus forte au centre (lumière de l'objet)
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.7),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 0.7),
		}),
	}, tint)
	flash = make("Frame", {
		Name = "Flash",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, veilGui) :: Frame
	veilGui.Parent = playerGui

	local screen = Components.scaledScreen(
		playerGui,
		"MET_RarityReveal",
		DISPLAY_ORDER + 1,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	fxGui = screen.gui
	fxScale = screen.scale
	local root = screen.root
	-- Toucher ou cliquer n'importe où : passer (puis rien : la carte attend son bouton).
	local catcher = make("TextButton", {
		Name = "Catcher",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Text = "",
		Selectable = false,
		AutoButtonColor = false,
	}, root) :: TextButton
	catcher.Activated:Connect(function()
		RarityReveal.Skip()
	end)
	-- Centre de l'écran : la scène, le titre et les boutons s'y accrochent (positions relatives au centre).
	center = make("Frame", {
		Name = "Center",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
	}, root) :: Frame
	centerFit = make("UIScale", { Scale = 1 }, center) :: UIScale
	stage = make("Frame", {
		Name = "Stage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.fromOffset(900, 900),
		BackgroundTransparency = 1,
		SelectionGroup = true,
	}, center) :: Frame
	beam = make("Frame", {
		Name = "Beam",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(220, 900),
		BorderSizePixel = 0,
		BackgroundTransparency = 1,
		ZIndex = 1,
	}, stage) :: Frame
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, beam)
	rays = make("Frame", {
		Name = "Rays",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(900, 900),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, stage) :: Frame
	fx = make("Frame", {
		Name = "Fx",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, stage) :: Frame
	-- Coffre (médaillon de cuir à cœur de papier, icône Cadeau tant que l'Art n'a pas livré les coffres).
	chest = make("Frame", {
		Name = "Chest",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(170, 170),
		ZIndex = 4,
	}, stage) :: Frame
	CarnetKit.Leather(chest, 85, nil, true)
	local chestFace = make("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.74, 0.74),
		ZIndex = 4,
	}, chest) :: Frame
	CarnetKit.Paper(chestFace, 64, true)
	Icons.Make(chestFace, "Gift", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.62),
		ZIndex = 5,
	})
	-- Carte finale (papier bordé de cuir, liseré de la couleur de rareté).
	card = make("Frame", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y),
		Visible = false,
		ZIndex = 8,
	}, stage) :: Frame
	CarnetKit.Paper(card, 10)
	cardStroke = Components.stroke(card, K.Leather, 4, "RarityEdge")
	cardScale = make("UIScale", { Scale = 1 }, card) :: UIScale
	itemHolder = make("Frame", {
		Name = "Item",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 24),
		Size = UDim2.fromOffset(200, 200),
		BackgroundTransparency = 1,
		ZIndex = 9,
	}, card) :: Frame
	nameLabel = Components.label(card, {
		Name = "ItemName",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 232),
		Size = UDim2.new(1, -32, 0, 40),
		FontFace = F.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 9,
	}, 30)
	ribbon = make("Frame", {
		Name = "Ribbon",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 280),
		Size = UDim2.new(1, -40, 0, 50),
		ZIndex = 9,
	}, card) :: Frame
	CarnetKit.Leather(ribbon, 8, true)
	ribbonStroke = Components.stroke(ribbon, K.Brass, 3, "RarityRibbon")
	ribbonLabel = Components.label(ribbon, {
		Name = "Rarity",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 10,
	}, 30)
	noteLabel = Components.label(card, {
		Name = "Note",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 340),
		Size = UDim2.new(1, -32, 0, 44),
		FontFace = F.Body,
		TextColor3 = K.InkSoft,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 9,
	}, 22)
	-- Carte v2 : givre (dégradé blanc-bleu), cartouche de la version, étoiles des doublons, « ? » de l'objet secret.
	frostSheen = make("Frame", {
		Name = "Frost",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = FROST,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 8, -- sous l'objet, le nom et le ruban (qui restent lisibles)
		Visible = false,
	}, card) :: Frame
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, frostSheen)
	make("UIGradient", {
		Rotation = 135,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55),
			NumberSequenceKeypoint.new(0.35, 0.92),
			NumberSequenceKeypoint.new(0.7, 0.85),
			NumberSequenceKeypoint.new(1, 0.6),
		}),
	}, frostSheen)
	variantBadge = Components.label(card, {
		Name = "Variant",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(-10, 6),
		Size = UDim2.fromOffset(230, 34),
		BackgroundTransparency = 0,
		FontFace = F.Hand,
		TextColor3 = K.Stitch,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		ZIndex = 12,
	}, 22)
	CarnetKit.Cartouche(variantBadge, K.Brass, K.LeatherDark)
	starsLabel = Components.label(card, {
		Name = "Stars",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 10),
		Size = UDim2.fromOffset(110, 32),
		FontFace = F.BodyBold,
		TextColor3 = K.GoldInk,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
		ZIndex = 12,
	}, 28)
	secretMark = Components.label(itemHolder, {
		Name = "Secret",
		Size = UDim2.fromScale(1, 1),
		FontFace = F.Hand,
		TextColor3 = K.LeatherDark,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "?",
		Visible = false,
		ZIndex = 11,
	}, 160)
	shout = Components.label(center, {
		Name = "Shout",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(0, -CARD_SIZE.Y / 2 - SHOUT_GAP),
		Size = UDim2.fromOffset(900, SHOUT_H),
		FontFace = F.Hand,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = K.LeatherDark,
		TextStrokeTransparency = 0,
		Visible = false,
		ZIndex = 12,
	}, 72)
	-- « ◯ Passer » pendant l'animation (sélectionné à la manette : Croix passe aussi).
	skipButton = RefonteKit.Button(root, `◯ {R.Skip}`, K.PaperLight, {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -CarnetTheme.Sizes.SafeX, 1, -CarnetTheme.Sizes.SafeY),
		Size = UDim2.fromOffset(170, 48),
		ZIndex = 14,
	})
	CarnetKit.DressButton(skipButton)
	skipButton.Activated:Connect(function()
		RarityReveal.Skip()
	end)
	buttons = make("Frame", {
		Name = "Buttons",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(0, CARD_SIZE.Y / 2 + BUTTONS_GAP),
		Size = UDim2.fromOffset(BUTTONS_W, BUTTONS_H),
		BackgroundTransparency = 1,
		Visible = false,
		SelectionGroup = true,
		ZIndex = 14,
	}, center) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 16),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, buttons)
	continueButton = RefonteKit.Button(buttons, R.Continue, CarnetKit.ButtonColors.Go, {
		Name = "Continue",
		Size = UDim2.fromOffset(220, 56),
		LayoutOrder = 1,
		ZIndex = 15,
	})
	CarnetKit.DressButton(continueButton)
	continueButton.BackgroundColor3 = CarnetKit.ButtonColors.Go
	continueButton.Activated:Connect(function()
		Feedback.Play("UiConfirm")
		RarityReveal.Close(true)
	end)
	placeButton = RefonteKit.Button(buttons, R.PlaceNow, CarnetKit.ButtonColors.Primary, {
		Name = "PlaceNow",
		Size = UDim2.fromOffset(260, 56),
		LayoutOrder = 2,
		ZIndex = 15,
	})
	CarnetKit.DressButton(placeButton, true)
	placeButton.Activated:Connect(function()
		RarityReveal.Primary()
	end)
	fxGui.Enabled = false
	-- Relais : un autre exemplaire du module (barre de commande) passe par ici au lieu de construire ses écrans.
	local relay = make("BindableEvent", { Name = RELAY }, veilGui) :: BindableEvent
	relay.Event:Connect(function(item: any)
		if typeof(item) == "table" then
			RarityReveal.Play(item)
		end
	end)
	built = true
end

-- Colonne centrée : titre au-dessus de la carte, boutons dessous avec une marge (la carte grandit avec la rareté) ;
-- la colonne rétrécit si la zone sûre est trop basse ou trop étroite (jamais de chevauchement ni de coupure).
local function layout()
	if not built then
		return
	end
	local p = plan
	local cardScaleValue = if p then p.itemScale else 1
	local half = (if arenaMode then ARENA_CARD_H else CARD_SIZE.Y) / 2 * cardScaleValue
	local total = SHOUT_H + SHOUT_GAP + 2 * half + BUTTONS_GAP + BUTTONS_H
	local screenSize = fxGui.AbsoluteSize
	local uiScale = math.max(fxScale.Scale, 0.01)
	local fit = 1
	local availH = 0
	if screenSize.X > 0 and screenSize.Y > 0 then
		local sizes = CarnetTheme.Sizes
		availH = screenSize.Y / uiScale - 2 * sizes.SafeY
		local availW = screenSize.X / uiScale - 2 * sizes.SafeX
		local width = math.max(BUTTONS_W, CARD_SIZE.X * cardScaleValue)
		local needH = if arenaMode then total + ARENA_VIEW else total
		fit = math.clamp(math.min(1, availH / needH, availW / width), 0.4, 1)
	end
	if arenaMode and availH > 0 then
		-- Arène : titre en haut de la zone sûre, carte et boutons en bas, l'objet 3D reste visible au milieu.
		local h = availH / fit
		cardY = h / 2 - BUTTONS_H - BUTTONS_GAP - half
		-- Le titre reste AU-DESSUS du compteur « 1 sur X » (2026-12-18 : « Version givrée ! » s'écrivait sur le chiffre).
		local camera = workspace.CurrentCamera
		local viewH = if camera then camera.ViewportSize.Y else screenSize.Y
		local inset = GuiService:GetGuiInset()
		local counterTop = ChestArena.Counter.finalY * viewH - inset.Y - center.AbsolutePosition.Y
		shout.Position = UDim2.fromOffset(0, math.min(-h / 2 + SHOUT_H, counterTop / (uiScale * fit)))
	else
		cardY = -total / 2 + SHOUT_H + SHOUT_GAP + half
		shout.Position = UDim2.fromOffset(0, cardY - half - SHOUT_GAP)
	end
	stage.Position = UDim2.fromOffset(0, cardY)
	buttons.Position = UDim2.fromOffset(0, cardY + half + BUTTONS_GAP)
	centerFit.Scale = fit
end

-- Carte complète (image, nom, ruban, note) ou compacte pour l'arène (sans image : l'objet est sur son socle 3D).
local function cardGeometry(arena: boolean)
	local shift = if arena then ARENA_SHIFT else 0
	card.Size = UDim2.fromOffset(CARD_SIZE.X, if arena then ARENA_CARD_H else CARD_SIZE.Y)
	itemHolder.Visible = not arena
	nameLabel.Position = UDim2.new(0.5, 0, 0, 232 - shift)
	ribbon.Position = UDim2.new(0.5, 0, 0, 280 - shift)
	noteLabel.Position = UDim2.new(0.5, 0, 0, 340 - shift)
end

-- ===== Effets =====

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	TweenService
		:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
		:Play()
end

local function clearFx()
	for _, child in fx:GetChildren() do
		child:Destroy()
	end
	for _, child in rays:GetChildren() do
		child:Destroy()
	end
end

-- Couleur du moment : fixe, ou qui tourne (Divine : arc-en-ciel doré ; Limited : caméléon), sauf mouvements réduits.
local function colorAt(p: RarityRevealRules.Plan, t: number): Color3
	if not p.rainbow or p.raySpeed == 0 then
		return p.color
	end
	local hue = (t * 0.12) % 1
	if p.limited then
		return Color3.fromHSV(hue, 0.55, 0.75)
	end
	return GOLD:Lerp(Color3.fromHSV(hue, 0.6, 1), 0.55)
end

local function spark(color: Color3, from: Vector2, to: Vector2, seconds: number, size: number)
	local dot = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(from.X, from.Y),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Rotation = 45,
		ZIndex = 6,
	}, fx) :: Frame
	tween(dot, seconds, { Position = UDim2.fromOffset(to.X, to.Y), BackgroundTransparency = 1, Rotation = 225 })
	task.delay(seconds + 0.05, function()
		dot:Destroy()
	end)
end

-- Cristaux de givre (bleu glacier) ou éclats de diamant (blanc) en plus de l'éclatement (versions givrées).
local function frostBurst(p: RarityRevealRules.Plan)
	if p.frostParticles <= 0 then
		return
	end
	local center = Vector2.new(450, 450)
	local random = Random.new()
	for index = 1, p.frostParticles do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(120, 300)
		local target = center + Vector2.new(math.cos(angle), math.sin(angle)) * distance
		local color = if p.frost >= 2 and index % 2 == 0 then DIAMOND else FROST
		spark(color, center, target, random:NextNumber(0.8, 1.3), random:NextNumber(5, 9))
	end
end

-- Scintillement de la carte (diamant givré) : petits losanges blancs qui naissent et s'éteignent sur la carte.
local function twinkle()
	local random = Random.new()
	local x = 450 + random:NextNumber(-170, 170)
	local y = 450 + random:NextNumber(-190, 190)
	spark(DIAMOND, Vector2.new(x, y), Vector2.new(x, y - 10), 0.5, random:NextNumber(4, 8))
end

local function burstSparks(p: RarityRevealRules.Plan)
	local center = Vector2.new(450, 450)
	local random = Random.new()
	for index = 1, p.particles do
		local angle = (index / math.max(1, p.particles)) * math.pi * 2 + random:NextNumber(-0.2, 0.2)
		local distance = random:NextNumber(160, 260 + 12 * p.rank)
		local target = center + Vector2.new(math.cos(angle), math.sin(angle)) * distance
		local color = if index % 3 == 0 then K.PaperLight else p.color
		spark(color, center, target, random:NextNumber(0.6, 1.1), random:NextNumber(6, 10 + p.rank))
	end
end

local function shockwaves(p: RarityRevealRules.Plan)
	for index = 1, p.shockwave do
		task.delay((index - 1) * 0.12, function()
			local ring = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(120, 120),
				BackgroundTransparency = 1,
				ZIndex = 5,
			}, fx) :: Frame
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
			local edge = Components.stroke(ring, p.color, 6, "Ring")
			local size = 520 + 80 * index
			tween(ring, 0.7, { Size = UDim2.fromOffset(size, size) })
			tween(edge, 0.7, { Transparency = 1, Thickness = 1 })
			task.delay(0.75, function()
				ring:Destroy()
			end)
		end)
	end
end

local function makeRays(p: RarityRevealRules.Plan)
	local bars = math.max(0, math.floor(p.rays / 2))
	for index = 1, bars do
		local bar = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(26, 900),
			BackgroundColor3 = p.color,
			BorderSizePixel = 0,
			Rotation = (index - 1) * 180 / bars,
			ZIndex = 2,
		}, rays) :: Frame
		make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.4, 0.55),
				NumberSequenceKeypoint.new(0.5, 0.35),
				NumberSequenceKeypoint.new(0.6, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, bar)
	end
end

local function setItem(item: Item)
	for _, child in itemHolder:GetChildren() do
		if child ~= secretMark then
			child:Destroy()
		end
	end
	if typeof(item.image) == "string" and item.image ~= "" then
		make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = item.image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 9,
		}, itemHolder)
	else
		Icons.Make(itemHolder, if Icons.Has(item.icon) then item.icon else "Gift", { ZIndex = 9 })
	end
end

local function note(item: Item): string
	local parts: { string } = {}
	if item.duplicate then
		table.insert(
			parts,
			RarityRevealRules.DuplicateNote({ stars = item.stars, starAdded = item.starAdded, shards = item.shards }, R)
		)
	else
		table.insert(parts, R.New)
	end
	if item.pity then
		table.insert(parts, R.Pity)
	end
	return table.concat(parts, " · ")
end

-- ===== Temps forts =====

local function doBurst(p: RarityRevealRules.Plan)
	if burstDone then
		return
	end
	burstDone = true
	chest.Visible = false
	if p.flash > 0 then
		flash.BackgroundTransparency = 1 - p.flash
		tween(flash, 0.45, { BackgroundTransparency = 1 })
	end
	burstSparks(p)
	shockwaves(p)
	rainLeft = p.sparkleRain
	-- Dans l'arène (DEC-160) : le son de la rareté (et la cloche) est joué par l'arène, calé sur l'explosion ; le rejouer
	-- ici le faisait passer deux fois. Écoute du 17/12 : l'ancien ding du givre (variantSound) passait par-dessus les sons
	-- choisis ; dans l'arène il se tait aussi (son neuf du givré et du diamant à choisir).
	if not arenaMode then
		Feedback.PlayTone(p.sound, p.soundVolume, p.soundPitch)
		local extra = p.extraSound
		if extra then
			task.delay(0.25, function()
				if plan == p then
					Feedback.PlayTone(extra, p.soundVolume * 0.8, 1)
				end
			end)
		end
	end
	local variantSound = p.variantSound
	if variantSound and not arenaMode then
		task.delay(0.15, function()
			if plan == p then
				Feedback.PlayTone(variantSound, p.soundVolume, 1)
			end
		end)
	end
	frostBurst(p)
	if p.frost > 0 then
		-- Givré : l'écran gèle et craque ; diamant givré : la glace couvre tout l'écran et éclate (UI/FrostScreen).
		local frostPlan = FrostScreen.Play(p.frost, frostOptions, arenaMode)
		if engraveText then
			engraveFrom = os.clock() + (if frostPlan and frostPlan.engraveAt >= 0 then frostPlan.engraveAt else 0.4)
			engraveFor = if frostPlan then frostPlan.engrave else 0.6
		end
	end
	Feedback.PlayPulses(p.haptic, 1)
	card.Visible = true
	cardScale.Scale = if p.raySpeed > 0 then 0.6 else p.itemScale
	tween(cardScale, 0.4, { Scale = p.itemScale }, Enum.EasingStyle.Back)
	ribbonLabel.TextSize = p.titleSize
	if p.titleShout then
		shout.Visible = true
		shout.TextTransparency = 1
		tween(shout, 0.35, { TextTransparency = 0 })
	end
	if p.beam then
		beam.BackgroundTransparency = 0.15
	end
end

-- Objet secret : le nom et l'image remplacent « ??? » (petit pop, sauf mouvements réduits).
local function revealName()
	if nameShown then
		return
	end
	nameShown = true
	local entry = current
	if entry == nil then
		return
	end
	secretMark.Visible = false
	setItem(entry.item)
	nameLabel.Text = entry.item.name
	if not Components.reducedMotion() then
		nameLabel.TextTransparency = 1
		tween(nameLabel, 0.3, { TextTransparency = 0 })
	end
end

local PRIMARY_TEXT: { [string]: string } = {
	Place = R.PlaceNow,
	Equip = R.Equip,
	Bag = R.ToBag,
}

local function showCard()
	if cardShown then
		return
	end
	cardShown = true
	cardShownAt = os.clock()
	revealName()
	skipButton.Visible = false
	if chainMode then
		return -- lot dans l'arène : carte d'information, aucun bouton (le résumé de fin les donne)
	end
	buttons.Visible = true
	local entry = current
	local callbacks: Callbacks = if entry and entry.callbacks then entry.callbacks else {}
	local choice = RarityRevealRules.Buttons(if entry then entry.item :: any else {}, {
		Place = callbacks.onPlace ~= nil,
		Equip = callbacks.onEquip ~= nil,
		Bag = callbacks.onBag ~= nil,
	})
	primaryAction = choice.primary
	placeButton.Visible = choice.primary ~= nil
	placeButton.Text = if choice.primary then PRIMARY_TEXT[choice.primary] or "" else ""
	continueButton.Text = if choice.secondary == "Later" then R.Later else R.Continue
	if entry and entry.item.duplicate and entry.item.starAdded and (entry.item.stars or 0) >= 3 then
		-- 3e étoile : petit saut des étoiles et fanfare (l'effet en plus est débloqué).
		if not arenaMode then -- écoute du 17/12 : ancienne fanfare coupée dans l'arène (son à choisir)
			Feedback.PlayTone("JoyFanfare", 0.7, 1.05)
		end
		if not Components.reducedMotion() then
			local scale = starsLabel:FindFirstChildOfClass("UIScale") or make("UIScale", { Scale = 1 }, starsLabel)
			scale.Scale = 1.6
			tween(scale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
	if gamepad() then
		GuiService.SelectedObject = if choice.primary then placeButton else continueButton
	end
end

local function step()
	local p = plan
	if p == nil then
		return
	end
	local t = os.clock() - startClock
	local phase = RarityRevealRules.Phase(p, t)
	local color = colorAt(p, t)
	if phase == "Build" then
		local share = math.clamp(t / math.max(0.01, p.build), 0, 1)
		veil.BackgroundTransparency = 1 - (1 - p.veil) * share
		tint.BackgroundTransparency = 1 - p.tint * share
		if p.chestShakes > 0 then
			-- Le coffre tremble de plus en plus fort : `chestShakes` coups pendant l'anticipation.
			local wobble = math.sin(share * p.chestShakes * math.pi * 2) * (4 + 10 * share)
			chest.Rotation = wobble
		end
		if p.beam then
			beam.BackgroundTransparency = 1 - 0.5 * share
		end
	else
		doBurst(p)
		veil.BackgroundTransparency = p.veil
		tint.BackgroundTransparency = 1 - p.tint
		if p.screenShake > 0 and phase == "Burst" then
			local left = 1 - (t - p.build) / math.max(0.01, p.burst)
			local amount = p.screenShake * math.max(0, left)
			stage.Position =
				UDim2.fromOffset(math.random(-100, 100) / 100 * amount, cardY + math.random(-100, 100) / 100 * amount)
		else
			stage.Position = UDim2.fromOffset(0, cardY)
		end
		if p.raySpeed > 0 then
			rays.Rotation = (t * p.raySpeed) % 360
		end
		if p.itemMotion then
			-- Légendaire et plus seulement (DEC-097 point 5) : l'objet flotte et se balance.
			itemHolder.Rotation = math.sin(t * 1.6) * 6
			itemHolder.Position = UDim2.new(0.5, 0, 0, 24 + math.sin(t * 2.2) * 6)
		end
		if rainLeft > 0 and os.clock() - rainClock > 0.06 then
			rainClock = os.clock()
			rainLeft -= 1
			local x = math.random(150, 750)
			spark(
				if rainLeft % 2 == 0 then color else GOLD,
				Vector2.new(x, 40),
				Vector2.new(x + math.random(-40, 40), 860),
				1.6,
				7
			)
		end
		if not nameShown and RarityRevealRules.NameVisible(p, t) then
			revealName()
		end
		local engraving = engraveText
		if engraving and os.clock() >= engraveFrom then
			local share = if engraveFor <= 0 then 1 else (os.clock() - engraveFrom) / engraveFor
			variantBadge.Text = `{engraveBase} · {ChestOpeningRules.Engrave(engraving, share)}`
			if share >= 1 then
				engraveText = nil
			end
		end
		if p.twinkle and os.clock() - twinkleClock > TWINKLE_STEP then
			twinkleClock = os.clock()
			twinkle()
		end
		if phase == "Card" then
			showCard()
		end
	end
	tint.BackgroundColor3 = color
	beam.BackgroundColor3 = color
	cardStroke.Color = if p.frost > 0 then color:Lerp(FROST, 0.45) else color
	ribbonStroke.Color = color
	shout.TextColor3 = if p.limited then K.Stitch else color
	for _, bar in rays:GetChildren() do
		if bar:IsA("Frame") then
			bar.BackgroundColor3 = color
		end
	end
end

-- ===== Entrées =====

local function onInput(input: InputObject, processed: boolean)
	if current == nil or chainMode then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.ButtonB or (key == Enum.KeyCode.Backspace and not processed) then
		if cardShown then
			RarityReveal.Close(true)
		else
			RarityReveal.Skip()
		end
	elseif (key == Enum.KeyCode.Space or key == Enum.KeyCode.Return) and not processed then
		if cardShown then
			RarityReveal.Close(true)
		else
			RarityReveal.Skip()
		end
	end
end

-- ===== Déroulé =====

local function start(entry: Entry)
	current = entry
	local options = Feedback.VisualOptions()
	local short = false
	local isShort = deps.isShort
	if isShort then
		local ok, value = pcall(isShort)
		short = ok and value == true
	end
	short = short or entry.item.fast == true
	frostOptions = {
		reducedMotion = options.reducedMotion,
		visualEffects = options.visualEffects,
		reduceFlashes = options.reduceFlashes,
		reduceShake = options.reduceShake,
		short = short,
	}
	local p = RarityRevealRules.Plan(
		entry.item.rarity,
		frostOptions,
		{ variant = entry.item.variant, secret = entry.item.secret }
	)
	arenaMode = entry.item.inArena == true
	chainMode = arenaMode and entry.item.chain == true
	if arenaMode then
		p = RarityRevealRules.ForArena(p)
	end
	cardGeometry(arenaMode)
	plan = p
	burstDone, cardShown = false, false
	rainLeft, rainClock = 0, 0
	clearFx()
	makeRays(p)
	rays.Rotation = 0
	beam.BackgroundTransparency = 1
	veil.BackgroundTransparency = 1
	tint.BackgroundTransparency = 1
	flash.BackgroundTransparency = 1
	chest.Visible = true
	chest.Rotation = 0
	card.Visible = false
	shout.Visible = false
	local variant = RarityRevealRules.Variant(p.rarity, entry.item.variant)
	shout.Text = if p.secret
		then R.Secret.Shout
		elseif variant then (R.VariantShout :: any)[variant]
		else (R.Shout :: any)[p.rarity] or ""
	shout.TextSize = if arenaMode then math.max(p.titleSize + 8, ARENA_SHOUT_SIZE) else p.titleSize + 8
	layout()
	itemHolder.Rotation = 0
	itemHolder.Position = UDim2.new(0.5, 0, 0, 24)
	primaryAction = nil
	nameShown = not p.secret
	twinkleClock = 0
	secretMark.Visible = p.secret
	nameLabel.TextTransparency = 0
	if p.secret then
		setItem({ rarity = p.rarity, name = "" } :: any)
		for _, child in itemHolder:GetChildren() do
			if child ~= secretMark and child:IsA("GuiObject") then
				child.Visible = false
			end
		end
		nameLabel.Text = R.Secret.Hidden
	else
		setItem(entry.item)
		nameLabel.Text = entry.item.name
	end
	if variant then
		local text = (R.Variant :: any)[variant] or ""
		local serial = entry.item.serial
		engraveText = nil
		if variant == "DiamondFrost" and typeof(serial) == "number" and serial == serial and serial >= 1 then
			-- Le numéro se grave après l'éclatement de la glace (step) ; d'ici là, la cartouche seule.
			engraveBase = text
			engraveText = Strings.Fill(R.Serial, { serial = math.floor(serial) })
			engraveFrom = math.huge
		end
		variantBadge.Text = text
		variantBadge.Visible = true
		frostSheen.Visible = true
		frostSheen.BackgroundTransparency = if variant == "DiamondFrost" then 0.35 else 0.5
	else
		variantBadge.Visible = false
		frostSheen.Visible = false
	end
	local stars = entry.item.stars
	starsLabel.Visible = entry.item.duplicate == true and typeof(stars) == "number"
	starsLabel.Text = RarityRevealRules.StarsText(stars)
	ribbonLabel.Text = `{RarityRevealRules.Name(p.rarity, R)}  {RarityRevealRules.Pips(p.rarity)}`
	noteLabel.Text = note(entry.item)
	cardStroke.Thickness = 2 + p.rank + p.frost
	skipButton.Visible = not chainMode
	buttons.Visible = false
	veilGui.Enabled = true
	fxGui.Enabled = true
	local fromChest = entry.item.fromChest == true
	if p.riseSound and not fromChest then
		Feedback.PlayTone(p.riseSound, p.soundVolume * 0.7, 1)
	end
	openedAt = os.clock()
	-- Coffre déjà secoué dans le monde (UI/ChestOpening) : on commence à l'éclatement, sans le coffre dessiné.
	startClock = if fromChest then os.clock() - p.build else os.clock()
	chest.Visible = not fromChest
	if gamepad() and not chainMode then
		GuiService.SelectedObject = skipButton
	end
end

local function busy(): boolean
	local check = deps.isBusy
	if check == nil then
		return false
	end
	local ok, value = pcall(check)
	return ok and value == true
end

local function openSession()
	if stepConnection == nil then
		previousSelection = GuiService.SelectedObject
		stepConnection = RunService.RenderStepped:Connect(function()
			local ok, err = pcall(step)
			if not ok then
				warn(`[RarityReveal] {err}`)
				RarityReveal.Close()
			end
		end)
	end
	if inputConnection == nil then
		inputConnection = UserInputService.InputBegan:Connect(onInput)
	end
end

local function closeSession()
	veilGui.Enabled = false
	fxGui.Enabled = false
	if stepConnection then
		stepConnection:Disconnect()
		stepConnection = nil
	end
	if inputConnection then
		inputConnection:Disconnect()
		inputConnection = nil
	end
	local selected = GuiService.SelectedObject
	if selected == nil or selected:IsDescendantOf(fxGui) then
		GuiService.SelectedObject = if previousSelection and previousSelection.Parent then previousSelection else nil
	end
	previousSelection = nil
end

-- Lance le prochain déblocage de la file dès que plus rien d'autre n'est ouvert (relu toutes les 0,3 s).
local function pump()
	if current ~= nil or #queue == 0 then
		return
	end
	-- La révélation de l'arène (en tête de file) n'attend rien : l'arène tient l'écran pour elle.
	if queue[1].item.inArena ~= true and (holdOthers or busy()) then
		if not waiting then
			waiting = true
			task.delay(WAIT_STEP, function()
				waiting = false
				pump()
			end)
		end
		return
	end
	local entry = table.remove(queue, 1) :: Entry
	openSession()
	start(entry)
end

function RarityReveal.Init(dependencies: Deps)
	deps = dependencies
	if built or relayTo ~= nil then
		return
	end
	-- Jamais hors du client (barre de commande côté serveur, Studio en édition) : pas d'écrans en double.
	local localPlayer = Players.LocalPlayer
	if not RunService:IsClient() or localPlayer == nil then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui") or localPlayer:WaitForChild("PlayerGui")
	build(playerGui)
	if built then
		fxGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
		fxScale:GetPropertyChangedSignal("Scale"):Connect(layout)
		layout()
	end
end

function RarityReveal.Play(item: Item, callbacks: Callbacks?)
	if typeof(item) ~= "table" or typeof(item.name) ~= "string" then
		return
	end
	if not built and relayTo == nil then
		RarityReveal.Init(deps)
	end
	local relay = relayTo
	if relay then
		-- Les rappels (fonctions) ne traversent pas un BindableEvent entre deux exemplaires : objet seulement.
		relay:Fire({
			rarity = item.rarity,
			name = item.name,
			icon = item.icon,
			image = item.image,
			duplicate = item.duplicate,
			shards = item.shards,
			pity = item.pity,
			category = item.category,
			stars = item.stars,
			starAdded = item.starAdded,
			variant = item.variant,
			serial = item.serial,
			secret = item.secret,
			fromChest = item.fromChest,
			fast = item.fast,
			inArena = item.inArena,
			chain = item.chain,
		})
		return
	end
	if not built then
		return
	end
	if item.inArena == true then
		table.insert(queue, 1, { item = item, callbacks = callbacks }) -- la scène de l'arène l'attend
	else
		table.insert(queue, { item = item, callbacks = callbacks })
	end
	pump()
end

-- Saute à la carte finale (sons de la rareté joués s'ils ne l'ont pas encore été).
function RarityReveal.Skip()
	local p = plan
	if p == nil or cardShown then
		return
	end
	if not RarityRevealRules.CanSkip(p, os.clock() - openedAt) then
		return
	end
	startClock = os.clock() - p.duration
	doBurst(p)
	-- Après l'éclatement (qui lance la glace s'il ne l'a pas encore fait) : la glace s'efface, le numéro est gravé.
	FrostScreen.Finish()
	local engraving = engraveText
	if engraving then
		variantBadge.Text = `{engraveBase} · {engraving}`
		engraveText = nil
	end
	revealName()
	rainLeft = 0
	cardScale.Scale = p.itemScale
	shout.TextTransparency = 0
	step()
end

-- Bouton principal de la carte : Poser maintenant (onPlace), Équiper (onEquip), Mettre dans le sac (onBag ; sac plein :
-- choix de la place par UI/GadgetBag.PickSlot, l'ancien objet retourne dans la Collection). Ignoré dans les 0,4 s qui
-- suivent l'apparition de la carte (l'appui qui a passé l'animation ne pose rien par erreur).
function RarityReveal.Primary()
	local entry = current
	local action = primaryAction
	if entry == nil or action == nil or not cardShown or os.clock() - cardShownAt < PRIMARY_GUARD then
		return
	end
	local callbacks: Callbacks = entry.callbacks or {}
	Feedback.Play("UiConfirm")
	if action == "Bag" then
		local maybeBag = callbacks.onBag
		if maybeBag == nil then
			return
		end
		local onBag: (slot: number?) -> () = maybeBag
		local item = entry.item
		if item.bagFull == true and GadgetBag.IsEnabled() then
			-- La fenêtre s'ouvre AVANT la fermeture : le déblocage suivant de la file attend qu'elle soit fermée.
			GuiService.SelectedObject = nil
			GadgetBag.PickSlot({
				id = item.id or item.name,
				name = item.name,
				icon = item.icon,
				image = item.image,
				rarity = item.rarity,
			}, function(slot: number)
				onBag(slot)
			end)
			RarityReveal.Close(true)
		else
			RarityReveal.Close(true)
			task.spawn(onBag, nil)
		end
		return
	end
	RarityReveal.Close(true)
	local callback = if action == "Place" then callbacks.onPlace elseif action == "Equip" then callbacks.onEquip else nil
	if callback then
		task.spawn(callback)
	end
end

-- `advance` : passe au déblocage suivant de la file (sinon la file est vidée).
function RarityReveal.Close(advance: boolean?)
	local entry = current
	if entry == nil then
		return
	end
	current = nil
	plan = nil
	primaryAction = nil
	engraveText = nil
	FrostScreen.Finish()
	clearFx()
	if advance == true and #queue > 0 and (queue[1].item.inArena == true or not (holdOthers or busy())) then
		start(table.remove(queue, 1) :: Entry)
	else
		if advance ~= true then
			table.clear(queue)
		end
		closeSession()
		pump() -- file gardée : reprend quand les autres fenêtres sont fermées
	end
	local callback = if entry.callbacks then entry.callbacks.onClosed else nil
	if callback then
		task.spawn(callback)
	end
end

function RarityReveal.IsOpen(): boolean
	return current ~= nil
end

-- Arène des coffres (UI/ChestOpening, DEC-133) : vrai pendant toute la scène ; les déblocages ordinaires (missions,
-- cadeaux) attendent la fin et reprennent ensuite. La révélation de l'arène elle-même (item.inArena) passe.
function RarityReveal.SetHold(on: boolean)
	holdOthers = on == true
	if not holdOthers then
		pump()
	end
end

return RarityReveal
