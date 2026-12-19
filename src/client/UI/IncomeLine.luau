--!strict
-- IncomeLine : gains en grand sous l'argent, PAR SECONDE (« +2,4 €/s », vert ; DEC-163, avant « €/min » de DEC-162), avec un petit effet satisfaisant quand ils montent et le badge « ×2 » du coup de pouce de l'ouverture (test PS5 des cousins, 2026-12-12). Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §14. Règles pures : UI/IncomeLineRules (testées par IncomeLine.spec).
-- Règles :
-- - Affichage seulement : lit l'attribut serveur IncomePerMinute (ClientContract.PlayerAttributes ; même valeur que la
--   ligne « revenu X €/min » du journal MET_Debug), divisé par 60 pour l'affichage (IncomeLineRules.Text). Rien n'est
--   envoyé au serveur. DEC-172 / DEC-173 (lot 5) : multiplié par l'attribut MultFactor (UI/MultDisplayRules.Scaled ;
--   absent drapeau éteint : valeur inchangée) ; un achat qui change le facteur relance l'affichage (hausse fêtée).
-- - Toujours là, comme l'argent (pas dans UI/HudRevealRules) : « 0 €/s » au tout début, le compteur part de zéro au
--   premier client qui paie.
-- - Posée juste sous la plaque d'argent (cartouche des skieurs retiré le 2026-12-12) (enfant de la plaque : elle la suit partout) ; UI/RefonteHud
--   la compte dans le bas de la bande du haut (planche du Réveil, cartes, notifications dessous) et UI/CarnetRules.TopRow
--   passe la 2e rangée (réputation, niveau) dessous quand l'écran est étroit.
-- - Hausse fêtée (IncomeLineRules.Step) : le chiffre défile (UI/Motion.CountUp), petit rebond (UIScale du papier, pas du
--   cadre : le bas de la bande ne bouge pas), « +Y €/s » qui monte et s'efface à droite, éclat vert derrière, teinte
--   verte qui s'éteint. Baisse ou petite hausse : mise à jour discrète, sans effet.
-- - « Réduire les mouvements » (réglage de Roblox) ou Confort du joueur (UI/Motion.IsCalm) : ni défilement, ni rebond,
--   ni texte qui flotte, ni éclat : valeur directe et fondu de la teinte verte seulement.
-- - Aucun son (accord du créateur nécessaire pour un son nouveau ; le revenu automatique est muet, UI/Feedback), aucune
--   vibration (l'effet peut revenir toutes les 2,5 s).
-- - Pas de boucle par image : signal de l'attribut + tweens (le défilement de Motion.CountUp dure < 1 s).
-- - Badge « ×2 » (DEC-162, coup de pouce de l'ouverture, IncomeLineRules.BoostText) : étiquette de cuir à chiffres
--   dorés posée en biais sur le coin droit du papier (elle rebondit avec lui) ; « ×1,8 »… quand le coup de pouce
--   décroît, absente à ×1. Valeur : attribut joueur ClientContract.PlayerAttributes.WelcomeBoost, lu SEULEMENT si le
--   contrat déclare cette clé (le client n'a pas le profil : NewStartRules.WelcomeBoostOf est incalculable ici). Sans
--   la clé ou sans valeur : pas de badge. Apparition : petit « pop » (rien en mouvements réduits).
-- - Nouvelle boucle du début (2026-12-17, décision du créateur ; ajout du Lead Luau, À RELIRE par ui-ux) : tant que la
--   boucle est active (attribut joueur HandsOn) et que Léa n'a pas encore encaissé seule (HandsOnLeaCashed), la ligne
--   est CACHÉE (règle pure Utilities/HandsOnRules.IncomeShown) ; elle apparaît à sa 1re encaisse, avec une étiquette
--   « Nouveau ! » pendant NEW_SECONDS si Léa vient d'être embauchée (HandsOnIncomeNew). Boucle éteinte : rien ne change.
--
-- API :
--   IncomeLine.Mount(plate: GuiObject)   -- pose la ligne sous `plate` (cadre de la plaque d'argent) et la branche
--   IncomeLine.Gui(): GuiObject?          -- cadre fixe de la ligne (taille stable, pour les calculs de chevauchement)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ClientContract =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyProgression =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("EconomyProgression"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local Components = require(script.Parent:WaitForChild("Components"))
local HandsOnRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("HandsOnRules"))
local IncomeLineRules = require(script.Parent:WaitForChild("IncomeLineRules"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local PartyMomentRules =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utilities"):WaitForChild("PartyMomentRules"))
local PartyState = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("PartyState"))

local K = CarnetTheme.Colors
local Z = CarnetTheme.Sizes
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local WIDTH = 210 -- moins large que la plaque (320) ; un texte long se réduit tout seul
local BADGE_TEXT = 22
local BADGE_HEIGHT = 28
local BADGE_SHIFT = 34 -- px : le « +Y €/s » qui flotte part plus à droite quand le badge est là
-- DEC-162 : attribut du coup de pouce de l'ouverture, seulement s'il est déclaré au contrat (à poser par le Lead).
local BOOST_KEY = (ClientContract.PlayerAttributes :: any).WelcomeBoost
local BOOST_ATTR: string? = if typeof(BOOST_KEY) == "string" then BOOST_KEY else nil
local FLOAT_TEXT = 24
local COUNTDOWN_INK = Color3.fromHex("FF8A78") -- rouge clair, lisible sur le cuir
local GAIN_INK = CartoonKit.Tones.Gold.light -- éclat doré du chiffre pendant la hausse, puis retour au blanc

-- Nouvelle boucle du début : attributs de session posés par Services/HandsOnService.
local HANDS_ON_ATTRS = { "HandsOn", "HandsOnLeaCashed" }
local HANDS_ON_NEW = "HandsOnIncomeNew"
local HANDS_ON_INCOME = "HandsOnIncomePerMinute"
local NEW_TEXT = "Nouveau !" -- provisoire (boucle du début), comme les textes de Controllers/HandsOnPcController
local NEW_SECONDS = 8

local player = Players.LocalPlayer

local IncomeLine = {}

local handsOnConnections: { RBXScriptConnection } = {}
local loopShown = false -- la ligne est apparue pendant la boucle du début (elle y reste)
local shownOnce: boolean? = nil -- dernière visibilité posée (nil : pas encore)

local holder: Frame? = nil
local face: Frame? = nil
local value: TextLabel? = nil
local pop: UIScale? = nil
local glow: Frame? = nil
local floating: TextLabel? = nil
local connection: RBXScriptConnection? = nil
local multConnection: RBXScriptConnection? = nil
local boostConnection: RBXScriptConnection? = nil
local partyConnection: RBXScriptConnection? = nil -- test PS5 du 14/12 : badge « Fête ×2 · 4:32 »
local partyTicker = 0 -- numéro du montage : l'horloge d'un ancien montage s'arrête d'elle-même
local badge: TextLabel? = nil
local badgePop: UIScale? = nil
local state: IncomeLineRules.State = IncomeLineRules.New()
local active: { Tween } = {}

local function play(
	object: Instance,
	seconds: number,
	goal: { [string]: any },
	style: Enum.EasingStyle?,
	delay: number?
): Tween
	local tween = TweenService:Create(
		object,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delay or 0),
		goal
	)
	table.insert(active, tween)
	tween.Completed:Once(function()
		local index = table.find(active, tween)
		if index then
			table.remove(active, index)
		end
	end)
	tween:Play()
	return tween
end

-- Arrête l'effet en cours (une nouvelle hausse repart d'un état propre, jamais deux rebonds empilés).
local function stopEffects()
	for _, tween in table.clone(active) do
		tween:Cancel()
	end
	table.clear(active)
	if floating then
		floating:Destroy()
		floating = nil
	end
	if pop then
		pop.Scale = 1
	end
	if glow then
		glow.BackgroundTransparency = 1
	end
end

-- Mise à jour discrète : si le chiffre défile encore vers le haut, il continue vers la nouvelle valeur ; sinon valeur
-- directe (Motion.CountUp de durée 0 annule un défilement en cours).
local function showQuiet(to: number)
	local label = value
	if label == nil then
		return
	end
	local current = Motion.CountShown(label)
	if current ~= nil and to > current then
		Motion.CountUp(label, current, to, { format = IncomeLineRules.Text })
	else
		Motion.CountUp(label, to, to, { format = IncomeLineRules.Text, duration = 0 })
	end
end

local function celebrate(change: IncomeLineRules.Change)
	local label, paper, scale, halo, frame = value, face, pop, glow, holder
	if label == nil or paper == nil or scale == nil or halo == nil or frame == nil then
		return
	end
	stopEffects()
	local look = IncomeLineRules.Look(Motion.IsCalm())
	-- Chiffre : défile depuis la valeur DÉJÀ affichée (jamais de saut) ; calme : valeur directe (Motion le gère aussi).
	local from = Motion.CountShown(label) or change.from
	Motion.CountUp(label, from, change.to, {
		format = IncomeLineRules.Text,
		duration = if look.count then nil else 0,
	})
	-- Teinte dorée qui s'éteint (seul retour en mode calme).
	label.TextColor3 = GAIN_INK
	play(label, look.tintSeconds, { TextColor3 = CartoonKit.White }, Enum.EasingStyle.Sine)
	-- Rebond : monte vite (0,1 s), redescend en « Back » (registre Playful de motion-design, gains).
	if look.bounce > 1 and look.bounceSeconds > 0 then
		local up = look.bounceSeconds * 0.35
		-- Enchaîné à la fin de la montée (deux tweens du même Scale lancés ensemble : le 2e annulerait le 1er).
		play(scale, up, { Scale = look.bounce }, Enum.EasingStyle.Quad).Completed:Once(
			function(status: Enum.PlaybackState)
				if status == Enum.PlaybackState.Completed then
					play(scale, look.bounceSeconds - up, { Scale = 1 }, Enum.EasingStyle.Back)
				end
			end
		)
	end
	-- Éclat vert : pastille derrière le papier qui s'élargit et s'efface.
	if look.glow and look.glowSeconds > 0 then
		halo.Size = UDim2.new(1, 8, 1, 8)
		halo.BackgroundTransparency = 0.45
		play(halo, look.glowSeconds, { Size = UDim2.new(1, 30, 1, 22), BackgroundTransparency = 1 })
	end
	-- « +Y €/s » à droite de la ligne (après le badge « ×2 ») : monte de quelques pixels et s'efface (petit papier).
	local text = IncomeLineRules.GainText(change.gain)
	if look.float and look.floatSeconds > 0 and text ~= "" then
		local shift = if badge and badge.Visible then BADGE_SHIFT else 0
		local chip = make("TextLabel", {
			Name = "Gain",
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, 10 + shift, 0.5, 0),
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = K.Paper,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			FontFace = CarnetTheme.Fonts.Numbers,
			TextSize = FLOAT_TEXT,
			TextColor3 = K.ForestInk,
			Text = text,
			ZIndex = 5,
		}, frame) :: TextLabel
		make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, chip)
		Components.corner(chip, 0.3)
		local edge = Components.stroke(chip, K.Leather, 1.5, "Edge")
		floating = chip
		play(
			chip,
			look.floatSeconds,
			{ Position = UDim2.new(1, 10 + shift, 0.5, -look.floatRise) },
			Enum.EasingStyle.Cubic
		)
		local fadeDelay = look.floatSeconds * 0.45
		local fade = look.floatSeconds - fadeDelay
		play(chip, fade, { TextTransparency = 1, BackgroundTransparency = 1 }, Enum.EasingStyle.Quad, fadeDelay)
		local last = play(edge, fade, { Transparency = 1 }, Enum.EasingStyle.Quad, fadeDelay)
		last.Completed:Once(function()
			if floating == chip then
				floating = nil
			end
			chip:Destroy()
		end)
	end
end

-- Valeur à écrire, en unités par minute. Boucle du début active (attribut HandsOn) : ce que Léa encaisse seule
-- (HandsOnIncomePerMinute, posé par Services/HandsOnService ; montants crédités tels quels, sans multiplicateur).
-- Sinon, comme avant : IncomePerMinute × MultFactor.
local function shownRate(): any
	if player:GetAttribute("HandsOn") == true then
		return player:GetAttribute(HANDS_ON_INCOME)
	end
	return MultDisplayRules.Scaled(player:GetAttribute(ATTR.IncomePerMinute), player:GetAttribute(ATTR.MultFactor))
end

local function refresh()
	if value == nil then
		return
	end
	-- DEC-172 / DEC-173 (lot 5) : € par seconde affichés = IncomePerMinute × MultFactor. Drapeau éteint : MultFactor
	-- n'est jamais posé, Scaled rend la valeur telle quelle (rien ne change).
	local raw = shownRate()
	if typeof(raw) ~= "number" and state.shown == nil then
		return -- serveur pas encore branché : « 0 €/s » reste écrit, la 1re vraie valeur ne sera pas fêtée
	end
	local nextState, change = IncomeLineRules.Step(state, raw, os.clock())
	state = nextState
	if change.kind == "Rise" then
		local ok, err = pcall(celebrate, change)
		if not ok then
			warn(`[IncomeLine] effet : {err}`)
			showQuiet(change.to)
		end
	elseif change.kind == "First" then
		Motion.CountUp(value :: TextLabel, change.to, change.to, { format = IncomeLineRules.Text, duration = 0 })
	elseif change.kind == "Quiet" then
		showQuiet(change.to)
	end
end

-- Badge « ×2 » du coup de pouce de l'ouverture : texte à jour, caché à ×1, petit « pop » quand il apparaît.
local function refreshBoost()
	local chip, chipScale = badge, badgePop
	if chip == nil or chipScale == nil then
		return
	end
	-- Boucle du début : le « €/s » est ce que Léa encaisse seule, crédité sans multiplicateur. Pas de badge « ×2 »
	-- à côté d'un revenu qui n'est pas doublé.
	if player:GetAttribute("HandsOn") == true then
		chip.Visible = false
		return
	end
	-- Test PS5 du 14/12 : la Fête (×2 comptée dans les €/s, VisitorRules.TicketPrice) passe avant le coup de pouce ; sa
	-- fin fait baisser les €/s, le badge le dit avant.
	local text = IncomeLineRules.PartyText(
		player:GetAttribute(ATTR.PartyEndsAt),
		workspace:GetServerTimeNow(),
		EconomyProgression.Boosts.Party.Multiplier
	)
	if text == "" then
		local raw = if BOOST_ATTR then player:GetAttribute(BOOST_ATTR) else nil
		text = IncomeLineRules.BoostText(raw)
	end
	local countdown: number? = nil
	if PartyState.IsActive() then
		countdown = PartyMomentRules.Countdown(player:GetAttribute(ATTR.PartyEndsAt), workspace:GetServerTimeNow())
	end
	if text == "" or (PartyState.holdBadge and PartyState.IsActive()) then
		chip.Visible = false
		return
	end
	chip.TextColor3 = if countdown then COUNTDOWN_INK else K.Gold
	local appearing = not chip.Visible
	chip.Text = text
	chip.Visible = true
	if (appearing or countdown) and not Motion.IsCalm() then
		chipScale.Scale = if appearing then 0.6 else 0.85
		TweenService:Create(chipScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	else
		chipScale.Scale = 1
	end
end

-- Étiquette « Nouveau ! » : DROITE, à gauche de la ligne, à sa hauteur, sans rien chevaucher (ni le solde au-dessus
-- ni le badge « ×2 » du bord droit) ; petit « pop », reste NEW_SECONDS, s'efface.
local function showNew(frame: Frame)
	local chip = make("TextLabel", {
		Name = "New",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(0, -8, 0.5, 0),
		Size = UDim2.fromOffset(0, BADGE_HEIGHT),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = K.LevelFill,
		BorderSizePixel = 0,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextSize = BADGE_TEXT,
		TextColor3 = Color3.new(1, 1, 1),
		Text = NEW_TEXT,
		ZIndex = 6,
	}, frame) :: TextLabel
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, chip)
	Components.corner(chip, 0.3)
	local chipScale = make("UIScale", { Scale = 1 }, chip) :: UIScale
	if not Motion.IsCalm() then
		chipScale.Scale = 0.5
		TweenService:Create(chipScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end
	task.delay(NEW_SECONDS, function()
		if chip.Parent == nil then
			return
		end
		local fade = TweenService:Create(
			chip,
			TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ TextTransparency = 1, BackgroundTransparency = 1 }
		)
		fade.Completed:Once(function()
			chip:Destroy()
		end)
		fade:Play()
	end)
end

-- Visibilité de la ligne selon la boucle du début (voir l'en-tête).
local function refreshShown()
	local frame = holder
	if frame == nil then
		return
	end
	-- Une fois apparue dans la boucle, la ligne reste (un creux à 0 ne la fait pas clignoter).
	local on = player:GetAttribute("HandsOn")
	local rate = shownRate()
	-- (Le verrou ne vaut que pour une apparition DANS la boucle : la ligne visible avant que la boucle démarre est
	-- bien cachée à son démarrage.)
	if on ~= true then
		loopShown = false
	end
	local shown = loopShown or HandsOnRules.IncomeShown(on, player:GetAttribute("HandsOnLeaCashed"), rate)
	loopShown = on == true and shown
	local appearing = shown and shownOnce == false
	shownOnce = shown
	frame.Visible = shown
	if appearing and player:GetAttribute(HANDS_ON_NEW) == true then
		showNew(frame)
	end
end

function IncomeLine.Mount(plate: GuiObject)
	for _, link in handsOnConnections do
		link:Disconnect()
	end
	table.clear(handsOnConnections)
	shownOnce = nil
	loopShown = false
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if boostConnection then
		boostConnection:Disconnect()
		boostConnection = nil
	end
	if partyConnection then
		partyConnection:Disconnect()
		partyConnection = nil
	end
	if multConnection then
		multConnection:Disconnect()
		multConnection = nil
	end
	stopEffects()
	if holder then
		holder:Destroy()
	end
	state = IncomeLineRules.New()
	-- Cadre FIXE (aucune échelle dessus) : sa taille ne bouge jamais pendant le rebond.
	local frame = make("Frame", {
		Name = "Income",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, Z.IncomeGap),
		Size = UDim2.fromOffset(WIDTH, Z.IncomeHeight),
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, plate) :: Frame
	frame:SetAttribute(Components.BlocksPointer, true)
	local halo = make("Frame", {
		Name = "Glow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 8, 1, 8),
		BackgroundColor3 = K.LevelFillLight,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, frame) :: Frame
	Components.corner(halo, 0.5)
	local paper = make("Frame", {
		Name = "Face",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		ZIndex = 2,
	}, frame) :: Frame
	-- Style cartoon (DEC-197) : étiquette verte épaisse, chiffres blancs cernés, un peu de travers.
	paper.Rotation = 1.5
	paper.BackgroundColor3 = CartoonKit.White
	local green = CartoonKit.Tones.Green
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(green.light, green.base) }, paper)
	CartoonKit.Outline(paper, 4)
	Components.corner(paper, 0.5)
	local scale = make("UIScale", { Name = "IncomePop", Scale = 1 }, paper) :: UIScale
	local label = make("TextLabel", {
		Name = "Value",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -28, 1, -4),
		BackgroundTransparency = 1,
		FontFace = CartoonKit.Title,
		TextColor3 = CartoonKit.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextWrapped = false,
		Text = IncomeLineRules.Text(0),
		ZIndex = 3,
	}, paper) :: TextLabel
	CartoonKit.Outline(label, 3)
	CarnetKit.FillText(label, Z.IncomeText, WIDTH - 28, 14)
	-- Badge « ×2 » : étiquette de cuir en biais sur le coin droit du papier (hors du texte centré, qui ne dépasse pas
	-- ~225 px sur 280) ; or sur cuir (4,5:1, gros chiffres), chiffres 22 (33 px à 1080p). Le badge ne vit qu'au début, quand le texte est court.
	local chip = make("TextLabel", {
		Name = "Boost",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -2, 0.5, 0),
		Size = UDim2.fromOffset(0, BADGE_HEIGHT),
		AutomaticSize = Enum.AutomaticSize.X,
		Rotation = -8,
		BackgroundColor3 = K.Leather,
		BorderSizePixel = 0,
		FontFace = CarnetTheme.Fonts.Numbers,
		TextSize = BADGE_TEXT,
		TextColor3 = K.Gold,
		Text = "",
		Visible = false,
		ZIndex = 4,
	}, paper) :: TextLabel
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, chip)
	Components.corner(chip, 0.3)
	Components.stroke(chip, K.Brass, 1.5, "Edge")
	local chipScale = make("UIScale", { Name = "BoostPop", Scale = 1 }, chip) :: UIScale
	holder, face, value, pop, glow = frame, paper, label, scale, halo
	badge, badgePop = chip, chipScale
	connection = player:GetAttributeChangedSignal(ATTR.IncomePerMinute):Connect(refresh)
	multConnection = player:GetAttributeChangedSignal(ATTR.MultFactor):Connect(refresh) -- lot 5 : un achat fait monter
	refresh() -- valeur initiale (un signal ne rejoue pas l'état) : « 0 €/s » si l'attribut n'est pas encore posé
	for _, name in HANDS_ON_ATTRS do
		table.insert(handsOnConnections, player:GetAttributeChangedSignal(name):Connect(refreshShown))
	end
	-- La ligne n'apparaît qu'avec une valeur au-dessus de zéro : la valeur aussi la fait apparaître.
	for _, name in { ATTR.IncomePerMinute, ATTR.MultFactor, HANDS_ON_INCOME } do
		table.insert(handsOnConnections, player:GetAttributeChangedSignal(name):Connect(refreshShown))
	end
	-- La valeur de la boucle (et l'entrée ou la sortie de la boucle) récrit le chiffre.
	for _, name in { HANDS_ON_INCOME, "HandsOn" } do
		table.insert(handsOnConnections, player:GetAttributeChangedSignal(name):Connect(refresh))
	end
	table.insert(handsOnConnections, player:GetAttributeChangedSignal("HandsOn"):Connect(refreshBoost))
	refreshShown()
	if BOOST_ATTR then
		boostConnection = player:GetAttributeChangedSignal(BOOST_ATTR):Connect(refreshBoost)
	end
	partyConnection = player:GetAttributeChangedSignal(ATTR.PartyEndsAt):Connect(refreshBoost)
	refreshBoost()
	-- Temps restant de la Fête : une mise à jour par seconde tant que ce montage vit (texte seulement, aucun mouvement).
	partyTicker += 1
	local ticket = partyTicker
	task.spawn(function()
		while partyTicker == ticket and holder ~= nil and holder.Parent ~= nil do
			task.wait(1)
			if partyTicker == ticket then
				refreshBoost()
			end
		end
	end)
end

-- Moment Fête ×2 (Controllers/PartyMomentController) : badge relu tout de suite, et rebond quand du temps s'ajoute.
function IncomeLine.RefreshBadge()
	refreshBoost()
end

function IncomeLine.BounceBadge()
	local scale = badgePop
	if scale and not Motion.IsCalm() then
		scale.Scale = 1.35
		TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
end

function IncomeLine.Gui(): GuiObject?
	return holder
end

return IncomeLine
