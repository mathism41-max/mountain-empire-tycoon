--!strict
-- RefonteHud : HUD à icônes de la refonte (maquette b) : colonne d'icônes à gauche, solde et gains par seconde en haut au centre, boosts à droite, planche « Réveil de la station » et prochain achat en haut, niveau et barre d'XP, une ligne de message, invite contextuelle en bas. Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §3, §7 ; ARBRE_COMPETENCES_XP.md §7 (badge de niveau, barre d'XP, son LevelUp).
-- Règles :
-- - Affichage seulement : lit les attributs du joueur (ClientContract.PlayerAttributes : Cents, IncomePerMinute, Level,
--   Xp, XpNeeded, Stars, Phase, PadsBought, PadsTotal, BoostStock, PartyEndsAt, SpeedEndsAt, DailyReadyAt). Attribut
--   absent (serveur pas encore branché) : élément caché ou valeur neutre, jamais d'erreur.
-- - Aucun élément n'est sélectionnable (touches directes, glyphe au coin) ; tactile et souris : les icônes sont des
--   boutons. Les rappels (cadeau, journal, Ma station, Paramètres, boost) sont fournis par Refonte (orchestrateur).
-- - Guidage permanent (retour du créateur, 2026-12-07) : le prochain achat est TOUJOURS écrit sous la planche
--   pendant le Réveil (icône, nom, prix).
-- - Pas de boucle par image : un minuteur à 1 Hz (boosts, cadeau) ; animations par Tween.
-- - Gains PAR SECONDE en grand sous l'argent (DEC-162 puis DEC-163 ; UI/IncomeLine, attribut IncomePerMinute ÷ 60),
--   compris dans le bas de la bande du haut. Créateur (2026-12-12) : plus de cartouche « N SKIEURS » ni de « +1 » sous
--   l'argent ; les skieurs se voient dans le monde, et leur nombre se lit dans Ma station, onglet Station.
-- - Retour du Studio Director (2026-12-07, corrigé par le Lead Luau) : colonne des boosts dans la zone sûre TV (5 %),
--   jamais « Gratuit ×0 » (boost épuisé : icône grisée + « Dans 19 h » / « Cadeau jour 6 ») ; tout gain du solde
--   se voit : pièce du guichet ou des employés (FlyCoin), sinon « +x € » au solde (Explain évite le doublon).
-- - Passe PS5 du Lead (relecture ui-ux du 2026-12-07, constats 1, 2, 3, 7, 8, 9, 13, 14 ; Utilities/HudLayout) :
--   marges uniques 64 / 36 sur tous les appareils ; colonne droite unique (étoiles, niveau DESSOUS, boosts) alignée
--   sur le bord droit ; planche du Réveil rétrécie au-delà de 110 % (jamais de chevauchement jusqu'à 120 %) ; plus de
--   pastilles de boosts actifs en bas (anneau doré + minuteur sur la tuile) ; étiquette de boost d'une ligne (120 px,
--   20 px, « Jour 2 » avec le cadeau) ; glyphe croix droite sur la tuile d'un boost en stock ; gains sans pièce du
--   joueur cumulés en un « +x € » toutes les 3 s au plus (pièces d'employés muettes) ; cadenas du carnet dans le cadre ;
--   XP en 20 px Neige.
-- - Retour PS5 du créateur (2026-12-07, photos de la télé) : les panneaux de prix au-dessus des plaques passaient
--   derrière la planche du haut. RefonteHud.Covers dit si un rectangle de l'écran touche un élément fixe du HUD
--   (UI/PadGuide cache alors le panneau) ; RefonteHud.TopBandBottom donne le bas de la planche et du prochain achat
--   (UI/StoryHud y place ses cartes au lieu de les poser dessus).
-- - Grand chalet (ui-ux, 2026-12-07) : ligne d'objectif long en haut au centre (RefonteHud.SetGoal), à la place de
--   la planche, jamais en même temps qu'elle (UI/SummitUi la pose au sommet seulement). Message d'une ligne à largeur
--   automatique (26 px fixes, 2 lignes au plus, 760 px) : les messages longs (« Le replat d'Émile : … ») restaient
--   réduits sous 20 px dans 420 px. Invite sans prix : le verbe prend toute la largeur (« Lancer la soirée »).
-- - Prise en main Ultra (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §2.3) : le message est une carte UI/MessageCard
--   (famille : couleur + icône + mot ; hauteur automatique, 4 lignes ; entrée et sortie animées) ; sans durée donnée,
--   il dure selon sa longueur (NoticeRules.DurationFor). RefonteHud.Info accepte une famille (Objective, Money…).
-- - Vitesse ×2 du début (ui-ux, 2026-12-09, PRISE_EN_MAIN_ULTRA §3, lot U1-UI-2) : tuile 👟 + badge « ×2 » dans la case
--   du boost « Vitesse » (BoostY(2)) tant que le ×2 est disponible (boost caché, stock gardé) ; Désactivée : cadre bois,
--   « Vitesse ×2 » en Givre ; Activée : anneau Sapin clair, traînées fixes, « Activée » en Sapin clair ; glyphe L1 / lettre
--   au coin (Config/InputActions). État confirmé par le serveur seulement (EarlySpeedOn / EarlySpeedAvailable, signal
--   Changed de SpeedController). Changement : son UiConfirm + pop (activée) ou UiBack (désactivée) ; 1re activation de la
--   session : « Vitesse ×2 activée. L1 pour revenir à la normale. » ; skis reçus : fondu vers la droite (0,4 s), message
--   Progrès, le boost revient. Règles pures : UI/SpeedTileRules.
-- - Carnet d'Émile, lot 1 (ui-ux, 2026-12-09, DEC-076, docs/ui/STYLE_CARNET_EMILE.md §4) : écran MET_CarnetHud sans
--   marge (repère de GuiService.TopbarInset) : Paramètres juste après les boutons de Roblox, même taille et même ligne
--   (console : médaillon dans la zone sûre) ; plaques papier-cuir-laiton en haut au centre : argent (pièce de laiton ;
--   cartouche « 21 SKIEURS » retiré le 2026-12-12), réputation (valeur, étoiles, petite barre vers la prochaine étoile, cartouche), niveau
--   (« NIV. 14 », petite barre d'XP, cartouche « 120 / 300 XP ») ; colonne gauche de médaillons à étiquette toujours
--   visible : Cadeaux (Boutique quand elle existera), Construire (verrouillé + raison avant le carnet), Carte (onglet
--   Guide de Ma station en attendant la carte), Améliorations (Ma station), Quêtes (journal). Mêmes touches qu'avant.
--   La planche du Réveil, le prochain achat, l'objectif et le message descendent sous la bande du haut. Règles pures :
--   UI/CarnetRules ; briques : UI/CarnetKit ; jetons : UI/CarnetTheme. Boosts, invite et message : lot 2.
-- - Carnet d'Émile, lot 2 (ui-ux, 2026-12-09, STYLE_CARNET_EMILE §7.1 n° 2) : planche du Réveil, prochain achat, ligne
--   d'objectif long, ligne du Guide des Neiges et invite « [Carré] Acheter · 20 € » en papier bordé de cuir
--   (CarnetKit.DressPanel ; prochain achat et invite : bord de laiton, ils invitent à agir), titres manuscrits à
--   l'encre, barres sur rail de papier (CarnetKit.DressTrack), prêt = encre verte, pas prêt = encre douce (le prix et le
--   verbe sont toujours écrits : jamais la couleur seule), pastille de touche en cuir, remplissage de l'appui long en or.
-- - 4e essai du créateur (PS5, 2026-12-10 ; docs/ui/HUD.md §9) : argent seul en haut au centre, plaque 320 × 60 et
--   chiffres 40 (60 px à 1080p ; les plafonds de texte suivent l'échelle : UI/TextCaps) ; réputation et niveau compacts
--   en haut à droite (CarnetRules.TopRow) ; planche du Réveil et prochain achat réunis sur UNE ligne fine (papier clair,
--   bord de cuir fin, 32 px, largeur selon le texte) sous l'argent ; l'objectif long prend la même ligne fine.
--   Médaillon « Carte » : R3 / M (Config/InputActions, action ToggleMap).
-- - Soirée de test (2026-12-10, décision du créateur, docs/ui/HUD.md §10) : la case 1 de la colonne (« Cadeaux »)
--   devient « Boutique » (icône de boutique du carnet), même place, même touche (croix droite / R) ; elle ouvre le menu
--   à onglets Cadeau du jour · Coffres (UI/ShopTabs). Pastille = cadeau prêt (1) + coffres en réserve
--   (RefonteHud.SetChests, depuis UI/ChestPicker.OnChanged) ; petit « pop » quand un coffre arrive. La tuile de la
--   Fête (cotillon, « Jour N ») de la colonne droite est retirée : la Fête se lance depuis la Boutique (onglet Cadeau
--   du jour, « Fête ×2 · Utiliser »). La Vitesse reste à sa place.
-- - Règle n° 9 de l'audit des débuts (décision du créateur, 2026-12-12 ; docs/ui/HUD.md §15) : à CHAQUE gain, chiffre
--   qui saute, son et pièces qui volent vers l'argent. Tout passe par UI/GainFx (réserve de 12 pièces, regroupement des
--   petits gains automatiques, filet de sécurité des gains sans source) ; FlyCoin, Explain, CoinBurst, TrickleFrom et
--   SetTrickleOrigin ne font que le relayer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local DailyRules = require(Shared:WaitForChild("Utilities"):WaitForChild("DailyRules"))
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local HudLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("HudLayout"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local NoticeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("NoticeRules"))
local WelcomeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("WelcomeRules"))

local CarnetKit = require(script.Parent:WaitForChild("CarnetKit"))
local CarnetRules = require(script.Parent:WaitForChild("CarnetRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local CartoonKit = require(script.Parent:WaitForChild("CartoonKit"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GainFx = require(script.Parent:WaitForChild("GainFx"))
local HudRevealRules = require(script.Parent:WaitForChild("HudRevealRules"))
local HandsOnRules = require(Shared:WaitForChild("Utilities"):WaitForChild("HandsOnRules"))
local ObjectivesBookUiRules = require(script.Parent:WaitForChild("ObjectivesBookUiRules"))
local StartMomentSignals = require(script.Parent.Parent:WaitForChild("Controllers"):WaitForChild("StartMomentSignals"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local MessageCard = require(script.Parent:WaitForChild("MessageCard"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))
local PhoneNotice = require(script.Parent:WaitForChild("PhoneNotice"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local SpeedTileRules = require(script.Parent:WaitForChild("SpeedTileRules"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local TextCaps = require(script.Parent:WaitForChild("TextCaps"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))

local C = Theme.Colors
local K = CarnetTheme.Colors
local Z = CarnetTheme.Sizes
local S = Strings.Refonte
local SC = Strings.Carnet
local ATTR = ClientContract.PlayerAttributes
local make = Components.make

local DISPLAY_ORDER = 7 -- au-dessus de MET_Hud, sous les fenêtres modales (Refonte : 12)
local MARGIN_X = HudLayout.MarginX -- 64 px, tous appareils (zone sûre TV 5 %)
local MARGIN_Y = HudLayout.MarginY -- 36 px
local TILE = HudLayout.Tile
local TOAST_BELOW_BAND = 44 -- place du message sous le haut de la ligne fine du Réveil (32 + 12)
local TOAST_GAP = 12 -- écart sous la carte (UI/Notices, NoticeRules.ToastTop)
local NAME_SECONDS = 2 -- nom affiché à côté d'une icône la première fois (REFONTE §3)
-- Colonne droite (étoiles, niveau, boosts) : même bord droit que tout le HUD ; étiquette d'une ligne sous la tuile,
-- alignée sur son bord droit.
local RIGHT_W = HudLayout.RightColumn
local BOOST_LABEL_W = HudLayout.BoostLabelWidth
local BOOST_LABEL_H = HudLayout.BoostLabelHeight
local BOOST_KINDS: { "Party" | "Speed" } = { "Party", "Speed" }
local BOOST_WARN_SECONDS = 10 -- dernières secondes d'un boost : anneau et minuteur en Lanterne

export type Deps = {
	input: any?, -- InputController : GetDevice(), DeviceChanged
	getUiScalePreference: (() -> number)?,
	uiScaleChanged: any?,
	onGift: (() -> ())?,
	onJournal: (() -> ())?,
	onStation: (() -> ())?,
	onSettings: (() -> ())?,
	onBuild: (() -> ())?, -- B6, partie 4 : médaillon « Construire » (menu encadré), ouvert après le carnet d'Émile
	onMap: (() -> ())?, -- DEC-076 : médaillon « Carte » (absent : médaillon caché, la colonne se resserre)
	onShop: (() -> ())?, -- DEC-076 : médaillon « Boutique » (absent : la case montre le cadeau du jour)
	onBoost: ((kind: string) -> ())?,
	-- Vitesse ×2 du début (PRISE_EN_MAIN_ULTRA §3, lot U1-UI-2) : tuile touchée (Refonte.ToggleSpeed, porte comprise) et
	-- contrôleur (Controllers/SpeedController : IsOn, IsAvailable, Changed) ; absent : attributs lus directement.
	onSpeed: (() -> ())?,
	speed: any?,
	autoLevelUp: boolean?, -- vrai si aucun ProgressEvent n'arrive : le passage de niveau se déduit de l'attribut Level
}

export type Prompt = {
	verb: string, -- « Acheter », « Encaisser », « Améliorer »
	price: number?, -- centimes (nil : pas de prix)
	ready: boolean, -- faux : prix en Givre (trop cher) ou invite grisée
	detail: string?, -- remplace le prix (« Encore 12,40 € », « Reste dessus… »)
	note: string?, -- 2026-12-10 : sous-titre sous le verbe et le prix (« Il te manque 16 € ») ; le prix reste affiché
	hold: number?, -- 0..1 : remplissage du maintien (bouton > 50 €)
	onPress: (() -> ())?, -- tactile / souris : toucher l'invite
	-- Invite au-dessus de l'objet (demande du créateur, 2026-12-10, docs/ui/SOUS_TITRES_ET_INVITES.md §2) : point au-dessus
	-- de l'objet et identité de la cible. Sans `anchor` : invite du bas de l'écran comme avant.
	anchor: Vector3?,
	id: string?,
}

export type NextInfo = { icon: string, name: string, price: number?, ready: boolean }

-- Ligne d'objectif long (grand chalet) : titre (« Grand chalet 4 / 11 »), détail (« Toit enneigé · 9 400 / 24 000 € »),
-- remplissage 0..1, prêt (détail en Sapin).
export type GoalInfo = { icon: string, title: string, detail: string, share: number, ready: boolean }

local TOAST_MAX_W = 760
local PROMPT_VERB_W = 180
local PROMPT_VERB_WIDE = 320

local player = Players.LocalPlayer

local RefonteHud = {}

local deps: Deps = {}
local screen: Components.ScaledScreen? = nil
local tiles: { [string]: RefonteKit.IconTile } = {}
local namesShown: { [string]: boolean } = {}
-- Carnet d'Émile (lot 1) : écran sans marge, plaques du haut, médaillons (étiquettes toujours visibles : « pinned »).
local carnet: CarnetKit.Screen? = nil
local carnetReady = false
local moneyPlate: CarnetKit.Plate
local repPlate: CarnetKit.Plate
local levelPlate: CarnetKit.Plate
local repValue: TextLabel
local medallions: { [string]: CarnetKit.Medallion } = {}
local medallionStates: { [string]: CarnetRules.MedallionState } = {}
-- Nouveau début (UI/HudRevealRules, posé par UI/Refonte) : false = élément pas encore apparu ; nil = montré.
local revealed: { [string]: boolean } = {}
local revealPrimed = false
local handlers: { [string]: (() -> ())? } = {}
local columnKeys: { string } = {}
local pinned: { [string]: boolean } = {}
local chestStock = 0 -- coffres en réserve (RefonteHud.SetChests ; 0 si les coffres sont éteints) : pastille Boutique
local bandTop = MARGIN_Y -- haut de la planche du Réveil (repère de la racine du HUD), sous la bande du haut
local toastTop = MARGIN_Y + TOAST_BELOW_BAND

local balanceFrame: Frame
local balanceText: TextLabel
local balanceTarget = 0 -- dernier solde visé par le compteur (centimes) ; la valeur affichée vient de Motion
local boostLabels: { [string]: TextLabel } = {}
-- Éléments posés par d'autres écrans dans le coin droit (bandeau des soirs, minuteurs des potions) : la pile des petites
-- notifications (UI/PhoneNotice) passe dessous (RefonteHud.AddPhoneAvoid, 2026-12-11).
local phoneAvoid: { () -> GuiObject? } = {}
local boostGifts: { [string]: Frame } = {}
local rushChip: TextLabel? = nil -- DEC-068 : « Coup de feu 1:42 », sous les tuiles de boosts, seulement pendant l'effet
local guideChip: Frame? = nil -- lot V1-G : « Le Guide des Neiges est dans ta station » (attribut GuideVisitLeft)
-- Vitesse ×2 du début (lot U1-UI-2) : tuile à la place du boost « Vitesse » (même case), étiquette, traînées.
local earlyTile: RefonteKit.IconTile? = nil
local earlyLabel: TextLabel? = nil
local earlyTrails: Frame? = nil
local earlyState: SpeedTileRules.TileState? = nil -- nil : état du serveur pas encore lu (rien à fêter)
local earlyFirstOn = false -- 1re activation de la session : message « {touche} pour revenir à la normale »
local earlyRetiring = false -- animation de disparition en cours (skis reçus)
local board: Frame
local boardFill: Frame
local boardCount: TextLabel
local nextChip: Frame
local nextIcon: Frame
local nextText: TextLabel
local goalChip: Frame
local goalIcon: Frame
local goalTitle: TextLabel
local goalDetail: TextLabel
local goalFill: Frame
local goalInfo: GoalInfo? = nil -- objectif du sommet (UI/SummitUi)
local storyGoal: GoalInfo? = nil -- objectif de l'histoire (lot U0-B : « Pistes damées n / N », mission 7.2)
local toast: MessageCard.Card
local levelFrame: Frame
local levelText: TextLabel
local xpText: TextLabel
local starsText: TextLabel
local starsFrame: Frame
local promptButton: TextButton
local promptKey: RefonteKit.KeyBadge
local promptVerb: TextLabel
local promptPrice: TextLabel
local promptNote: TextLabel
local promptHold: Frame
-- Anneau de l'encaissement à la main (DEC-110 B, WelcomeRules.HandServeSeconds) : 12 points autour de la touche, allumés
-- un à un pendant 2,5 s après chaque client servi ; plein = le client suivant peut être servi.
local serveRing: Frame
local serveDots: { Frame } = {}
local serveTween: Tween? = nil
local serveValue: NumberValue? = nil
local SERVE_DOTS = 12
local currentPrompt: Prompt? = nil

local lastLevel = 0
local visible = true
local lastCents: number? = nil -- dernier solde vu depuis le chargement du profil (nil : pas encore chargé)

-- ===== Utilitaires =====

local function device(): RefonteKit.Device
	return RefonteKit.Device(deps.input)
end

local function root(): Frame?
	return if screen then screen.root else nil
end

-- Texte affiché à la pression d'un médaillon verrouillé (jamais bloquer sans dire quoi faire, DEC-018).
local LOCKED_TEXT: { [string]: string } = { Build = SC.BuildLocked }

-- Play du 2026-12-09 : boosts, Vitesse ×2 et Coup de feu (colonne droite) étaient encore au style « Nuit de chalet ».
-- Habillage Carnet (DEC-076) des tuiles existantes, sans changer leur place ni leur comportement : disque de cuir,
-- anneau de laiton (UIStroke « Wood », recoloré par refreshBoosts / paintEarly), papier sous l'icône, nom au survol
-- sur papier à l'encre, pastille de touche sur cuir foncé.
local function carnetTile(entry: RefonteKit.IconTile)
	local button = entry.button
	button.AutoButtonColor = false
	button.BackgroundColor3 = CartoonKit.Tones.Cream.base
	button.BackgroundTransparency = 0
	local corner = (button:FindFirstChildOfClass("UICorner") or make("UICorner", {}, button)) :: UICorner
	corner.CornerRadius = UDim.new(0.5, 0)
	local ring = button:FindFirstChild("Wood") :: UIStroke?
	if ring then
		ring.Color = CartoonKit.Ink
		ring.Thickness = 4
	end
	local paper = make("Frame", {
		Name = "Paper",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.86, 0.86),
		BackgroundColor3 = CartoonKit.Tones.Cream.light,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, button) :: Frame
	Components.corner(paper, 0.5)
	entry.icon.ZIndex = 2
	entry.name.BackgroundColor3 = K.Paper
	entry.name.BackgroundTransparency = 0
	entry.name.TextColor3 = K.Ink
	entry.name.FontFace = CartoonKit.Title
	Components.stroke(entry.name, CartoonKit.Ink, 3, "Edge")
	entry.key.frame.BackgroundColor3 = CartoonKit.Ink
	entry.dot.BackgroundColor3 = K.RedInk
end

-- Étiquette papier de la colonne droite (stock d'un boost, Vitesse ×2, Coup de feu) : face papier, bord de cuir.
local function carnetLabel(label: TextLabel)
	label.BackgroundColor3 = K.Paper
	label.BackgroundTransparency = 0
	label.TextColor3 = K.Ink
	label.FontFace = CarnetTheme.Fonts.BodyBold
	Components.stroke(label, CartoonKit.Ink, 2.5, "Edge")
end

-- Médaillon du carnet (écran MET_CarnetHud) : étiquette toujours visible, glyphe de la touche au coin, verrou.
local function medallion(key: string, iconKey: string, padKey: Enum.KeyCode?, letter: string?): CarnetKit.Medallion
	local parent = (carnet :: CarnetKit.Screen).root
	local label = (SC.Medallions :: any)[key]
	local created =
		CarnetKit.Medallion(parent, key, iconKey, padKey, letter, if typeof(label) == "string" then label else key)
	created.button.Activated:Connect(function()
		if medallionStates[key] == "Locked" then
			Feedback.Play("Refuse", { gui = created.button })
			Notices.Toast(LOCKED_TEXT[key] or SC.BuildLocked, { immediate = true, tone = "error" })
			return
		end
		Feedback.Play("UiConfirm", { gui = created.button })
		local press = handlers[key]
		if press then
			press()
		end
	end)
	tiles[key] = created :: any
	medallions[key] = created
	pinned[key] = true
	return created
end

-- Nom à côté de l'icône la première fois qu'elle apparaît (2 s), puis icône seule.
local function introduce(key: string)
	local entry = tiles[key]
	if entry == nil or namesShown[key] then
		return
	end
	namesShown[key] = true
	if pinned[key] then
		return -- médaillon du carnet : étiquette toujours visible
	end
	entry.name.Visible = true
	task.delay(NAME_SECONDS, function()
		entry.name.Visible = false
	end)
end

-- Glyphe croix droite sur la tuile d'un boost : seulement s'il est en stock (constat 8).
local function refreshBoostKeys()
	local current = device()
	local stock = RefonteView.BoostStock()
	for _, kind in BOOST_KINDS do
		local entry = tiles[kind]
		if entry then
			entry.key.set(current)
			if (stock[kind] or 0) <= 0 then
				entry.key.frame.Visible = false
			end
		end
	end
end

local function refreshKeys()
	local current = device()
	for _, entry in tiles do
		entry.key.set(current)
	end
	promptKey.set(current)
	refreshBoostKeys()
end

-- ===== Solde (montant qui roule, rebond à chaque gain) =====

local function refreshBalance()
	local cents = RefonteView.Number(ATTR.Cents)
	-- Gain depuis le dernier solde vu (jamais au chargement du profil : on part du solde chargé).
	if player:GetAttribute(ATTR.DataState) ~= "Loaded" or typeof(player:GetAttribute(ATTR.Cents)) ~= "number" then
		lastCents = nil
	else
		local before = lastCents
		lastCents = cents
		if before ~= nil and cents > before then
			-- 2026-12-12 (règle n° 9 de l'audit des débuts) : pièces qui volent, son, rebond (UI/GainFx).
			GainFx.OnBalanceGain(cents - before)
		end
	end
	-- Lot G2 : le solde défile (UI/Motion.CountUp, Format.Money) depuis la valeur DÉJÀ affichée (jamais de saut si
	-- un 2e gain arrive pendant le défilement) ; premier solde et « Réduire les mouvements » : valeur directe.
	local previous = Motion.CountShown(balanceText) or balanceTarget
	if math.abs(cents - balanceTarget) < 0.5 then
		return
	end
	local gained = cents - balanceTarget -- ce gain seul (pas le retard du défilement)
	balanceTarget = cents
	-- Créateur, 2026-12-19 : quand l'argent rentre tout seul grâce à Léa, le solde monte en CONTINU, au rythme des €/s
	-- affichés. La raison du gain (HandsOnPaidKind) est posée juste après le solde : lue à la fin de l'image.
	if cents > previous and player:GetAttribute("HandsOnLeaCashed") == true then
		task.defer(function()
			if balanceTarget ~= cents then
				return -- un autre changement est passé entre-temps
			end
			local seconds = HandsOnRules.SteadySeconds(
				cents - previous,
				player:GetAttribute("HandsOnIncomePerMinute"),
				-- Une prime (chapitre, coffre…) laisse la raison du paiement d'avant : le montant doit aussi correspondre.
				if player:GetAttribute("HandsOnPaidCents") == gained
					then player:GetAttribute("HandsOnPaidKind")
					else nil
			)
			Motion.CountUp(balanceText, Motion.CountShown(balanceText) or previous, cents, {
				format = Format.Money,
				duration = seconds,
				linear = seconds ~= nil,
			})
		end)
		return
	end
	Motion.CountUp(balanceText, previous, cents, {
		format = Format.Money,
		duration = if previous == 0 then 0 else nil,
	})
end

-- ===== Niveau et XP =====

-- Nouvelle boucle du début, lot 4 (Lead, 2026-12-17, Features.HandsOnStart éteint par défaut ; décision du créateur :
-- ni XP ni flocons montrés avant l'arbre de compétences) : boucle active pour le joueur (attribut Player « HandsOn »
-- de Services/HandsOnService, absent quand l'interrupteur est éteint), la jauge de niveau, les « +XP » et l'annonce de
-- niveau ne s'affichent pas. Rien d'autre ne change ; l'XP elle-même n'est pas touchée.
local HANDS_ON_ATTR = "HandsOn"

local function handsOnLoop(): boolean
	return player:GetAttribute(HANDS_ON_ATTR) == true
end

local function refreshLevel()
	local level = RefonteView.Number(ATTR.Level)
	-- DEC-110 C : la jauge de niveau reste cachée tant que le serveur n'a pas posé LevelVisible (3:30 de jeu ou fin de
	-- l'accueil, Utilities/WelcomeRules.LevelVisible).
	local shown = level > 0 and player:GetAttribute(ATTR.LevelVisible) == true and not handsOnLoop()
	levelFrame.Visible = shown
	if not shown then
		lastLevel = level -- aucune fête de niveau rattrapée au moment où la jauge apparaît
		return
	end
	if level <= 0 then
		return
	end
	levelText.Text = Strings.Fill(SC.Level, { level = level })
	local xp = RefonteView.Number(ATTR.Xp)
	local needed = RefonteView.Number(ATTR.XpNeeded)
	local share, known = CarnetRules.Level(xp, needed)
	CarnetKit.SetBar(levelPlate.bar :: CarnetKit.Bar, share)
	xpText.Text = if known then Strings.Fill(SC.Tabs.Xp, { xp = xp, needed = needed }) else SC.Tabs.XpUnknown
	if lastLevel > 0 and level > lastLevel and deps.autoLevelUp then
		RefonteHud.LevelUp(level, nil)
	end
	lastLevel = level
end

-- Plaque de réputation (DEC-076) : valeur, étoiles gagnées (DEC-068 : 5), petite barre vers la prochaine étoile.
local function refreshStars()
	local progress = CarnetRules.Reputation(
		player:GetAttribute(ATTR.Reputation),
		player:GetAttribute(ATTR.Stars),
		Economy.Reputation.Stars
	)
	repValue.Text = tostring(progress.value)
	starsText.Text = string.rep("★", progress.stars) .. string.rep("☆", progress.total - progress.stars)
	CarnetKit.SetBar(repPlate.bar :: CarnetKit.Bar, progress.share)
end

-- ===== Planche « Réveil de la station » =====

local function refreshBoard()
	local total = RefonteView.Number(ATTR.PadsTotal)
	local bought = RefonteView.Number(ATTR.PadsBought)
	local awakening = RefonteView.Phase() == "Awakening" and total > 0
	nextChip.Visible = nextChip.Visible and awakening
	-- Avant le 1er achat il n'y a que le prochain achat à montrer : sans lui, pas de pastille vide (vu en jeu, 18/12).
	board.Visible = awakening and visible and (bought > 0 or nextChip.Visible)
	if goalChip then
		goalChip.Visible = (goalInfo ~= nil or storyGoal ~= nil) and visible and not board.Visible
	end
	if not awakening then
		return
	end
	-- DEC-190 : « Réveil 0 / 25 » ne veut rien dire avant le 1er achat : lanterne, titre, compte et barre cachés ;
	-- le prochain achat (nextChip) reste.
	for _, child in board:GetChildren() do
		if child:IsA("GuiObject") and child ~= nextChip then
			child.Visible = bought > 0
		end
	end
	boardCount.Text = `{bought} / {total}`
	Components.tween(boardFill, 0.4, { Size = UDim2.fromScale(math.clamp(bought / total, 0, 1), 1) })
end

-- ===== Boosts (colonne droite, pastilles actives en bas à gauche) =====

-- Attente courte et lisible : « 19 h », « 45 min », « 30 s » (arrondie au-dessus sous l'heure).
local function shortWait(seconds: number): string
	local total = math.max(0, math.ceil(seconds))
	if total >= 3600 then
		return Strings.Fill(S.Hud.Hours, { n = total // 3600 })
	elseif total >= 60 then
		return Strings.Fill(S.Hud.Minutes, { n = math.ceil(total / 60) })
	end
	return Strings.Fill(S.Hud.Seconds, { n = total })
end

-- Boost épuisé : quand il revient, d'après le cycle du cadeau du jour (DailyRules.GiftsUntilBoost) ; vide si le
-- cadeau n'est pas encore publié par le serveur (on ne promet rien). 2e valeur : vrai pour « Jour 2 » (pictogramme
-- cadeau devant, constat 7).
local function emptyBoostText(kind: "Party" | "Speed"): (string, boolean)
	if player:GetAttribute(ATTR.DailyStreak) == nil or player:GetAttribute(ATTR.DailyReadyAt) == nil then
		return "", false
	end
	-- DEC-146 : lu au numéro du cadeau (série : 1re semaine, 2e, puis semaine générée).
	local offset, day = DailyRules.GiftsUntilBoost(RefonteView.Number(ATTR.DailyStreak), kind)
	if offset == nil or day == nil then
		return "", false
	end
	if offset > 0 then
		return Strings.Fill(S.Hud.BoostDay, { day = day }), true
	end
	-- Relecture QA du 2026-12-12 : 1er cadeau retenu par le serveur (DailyHeld) : « Bientôt », jamais un minuteur
	-- (l'heure publiée est repoussée sans fin : le compte à rebours bouclait de 10:00 à 1:00).
	if player:GetAttribute(ATTR.DailyHeld) == true then
		return S.Hud.BoostSoon, false
	end
	local wait = RefonteView.GiftWait() -- au plus 10 min pendant l'accueil (DEC-110)
	if wait <= 0 then
		return S.Hud.BoostInGift, false
	end
	return Strings.Fill(S.Hud.BoostIn, { time = shortWait(wait) }), false
end

-- Vitesse ×2 du début affichée (ou en train de partir) : la tuile du boost « Vitesse » et son étiquette laissent la
-- place (stock gardé, rien n'est consommé : PRISE_EN_MAIN_ULTRA §3.1).
local function earlyShown(): boolean
	return earlyState == "Off" or earlyState == "On" or earlyRetiring
end

local function refreshBoosts()
	local stock = RefonteView.BoostStock()
	for _, kind in BOOST_KINDS do
		local left = RefonteView.BoostLeft(kind)
		local count = stock[kind] or 0
		local available = count > 0 or left > 0
		local label = boostLabels[kind]
		local dayText = false
		if left > 0 then
			label.Text = RefonteView.Clock(left) -- pendant l'effet : minuteur (plus de pastille en bas, constat 3)
		elseif count > 0 then
			label.Text = Strings.Fill(S.Hud.StockFree, { n = count })
		else
			label.Text, dayText = emptyBoostText(kind) -- jamais « Gratuit ×0 »
		end
		-- Play du 2026-12-10 : pendant l'accueil, réserve 0 = tuile cachée (WelcomeRules.ShowBoostTile).
		-- 2026-12-10 (créateur) : plus de tuile Fête à droite (elle se lance depuis la Boutique, cadeau du jour).
		local replaced = kind == "Party"
			or (kind == "Speed" and earlyShown())
			or not WelcomeRules.ShowBoostTile(available, player:GetAttribute(ATTR.WelcomeOver))
		tiles[kind].button.Visible = not replaced
		label.Visible = label.Text ~= "" and not replaced
		label.TextColor3 = if left > 0 and left <= BOOST_WARN_SECONDS
			then K.RedInk
			elseif available then K.GoldInk
			else K.LockedInk
		boostGifts[kind].Visible = dayText
		local padding = label:FindFirstChildOfClass("UIPadding")
		if padding then
			padding.PaddingLeft = UDim.new(0, if dayText then 28 else 6) -- place du pictogramme cadeau
		end
		-- Pendant l'effet : anneau doré sur la tuile (encre rouge les 10 dernières secondes), sinon laiton (Carnet).
		local entry = tiles[kind]
		local ring = entry.button:FindFirstChild("Wood") :: UIStroke?
		if ring then
			ring.Color = if left > 0 and left <= BOOST_WARN_SECONDS
				then K.RedInk
				elseif left > 0 then K.Gold
				else CartoonKit.Ink
		end
		-- Épuisé : icône estompée (cuir plus clair), en plus du texte « quand il revient ».
		entry.button.BackgroundColor3 = if available then K.Leather else K.LeatherLight
		local faded = if available then 0 else 0.55
		for _, child in entry.icon:GetChildren() do
			if child:IsA("TextLabel") then
				child.TextTransparency = faded
			elseif child:IsA("ImageLabel") then
				child.ImageTransparency = faded
			end
		end
	end
	refreshBoostKeys()
	-- Coup de feu (DEC-068) : minuteur « 1:42 » pendant l'effet ; en Lanterne les dernières secondes, en Givre si la Fête
	-- (×2) est active en même temps (c'est elle qui compte).
	local chip = rushChip
	if chip then
		local state, left = RefonteView.RushState()
		local active = state == "Active"
		if active then
			chip.Text = Strings.Fill(S.Hud.RushChip, { time = RefonteView.MinSec(left) })
			chip.TextColor3 = if left <= BOOST_WARN_SECONDS
				then K.RedInk
				elseif RefonteView.BoostLeft("Party") > 0 then K.InkSoft
				else K.GoldInk
		end
		if chip.Visible ~= active then
			chip.Visible = active
			if active then
				Feedback.Play("HudPop", { gui = chip })
			end
		end
	end
	-- Fête : contour doré de la plaque d'argent pendant l'effet (REFONTE §7).
	local stroke = balanceFrame:FindFirstChild("Edge") :: UIStroke?
	if stroke then
		local party = RefonteView.BoostLeft("Party") > 0
		stroke.Color = if party then K.Gold else K.LeatherDark
		stroke.Thickness = if party then 3 else CarnetTheme.Strokes.LeatherEdge
	end
end

-- ===== Vitesse ×2 du début (PRISE_EN_MAIN_ULTRA §3, lot U1-UI-2) =====

-- État CONFIRMÉ par le serveur : contrôleur s'il est là, sinon les mêmes attributs. Attribut EarlySpeedAvailable
-- absent (serveur pas prêt) : état inconnu, tuile cachée, aucun retour (SpeedTileRules.State).
local function readEarlySpeed(): SpeedTileRules.TileState
	local known = player:GetAttribute(ATTR.EarlySpeedAvailable) ~= nil
	local available = Components.call(deps.speed, "IsAvailable")
	if typeof(available) ~= "boolean" then
		available = player:GetAttribute(ATTR.EarlySpeedAvailable) ~= false
	end
	local on = Components.call(deps.speed, "IsOn")
	if typeof(on) ~= "boolean" then
		on = player:GetAttribute(ATTR.EarlySpeedOn) == true
	end
	return SpeedTileRules.State(known, available :: boolean, on :: boolean)
end

local function earlyKeyText(): string
	return SpeedTileRules.KeyText(device(), S.Hud.EarlySpeedTouch)
end

-- Apparence selon l'état : anneau Sapin clair + traînées + « Activée » (On), cadre bois + « Vitesse ×2 » (Off).
local function paintEarly(state: SpeedTileRules.TileState)
	local entry, label, trails = earlyTile, earlyLabel, earlyTrails
	if entry == nil or label == nil or trails == nil then
		return
	end
	local on = state == "On"
	local ring = entry.button:FindFirstChild("Wood") :: UIStroke?
	if ring then
		ring.Color = if on then K.LevelFill else CartoonKit.Ink
	end
	trails.Visible = on
	label.Text = if on then S.Hud.EarlySpeedOn else S.Hud.EarlySpeed
	label.TextColor3 = if on then K.ForestInk else K.Ink
end

local function setEarlyVisible(value: boolean)
	local entry, label = earlyTile, earlyLabel
	if entry == nil or label == nil then
		return
	end
	entry.button.Visible = value
	label.Visible = value
	if value then
		entry.button.Position = UDim2.new(1, -MARGIN_X, 0, HudLayout.BoostY(2))
		entry.button.BackgroundTransparency = 0 -- disque de cuir (Carnet)
	end
end

-- Skis reçus : fondu et glissement vers la droite (0,4 s), puis le boost « Vitesse » revient à sa place.
local function retireEarly()
	local entry = earlyTile
	if entry == nil then
		return
	end
	if Components.reducedMotion() or not visible then
		setEarlyVisible(false)
		refreshBoosts()
		return
	end
	earlyRetiring = true
	local info = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local tween = TweenService:Create(entry.button, info, {
		Position = UDim2.new(1, -MARGIN_X + 80, 0, HudLayout.BoostY(2)),
		BackgroundTransparency = 1,
	})
	tween.Completed:Connect(function()
		earlyRetiring = false
		if earlyState == "Hidden" then
			setEarlyVisible(false)
		end
		refreshBoosts()
	end)
	if earlyLabel then
		(earlyLabel :: TextLabel).Visible = false
	end
	tween:Play()
end

-- Relu à chaque changement d'attribut (ou signal Changed du contrôleur) : affichage + retour à la pression.
local EARLY_SPEED_PADS = 2

local function refreshEarlySpeed()
	if earlyTile == nil then
		return
	end
	-- Nouvelle boucle du début active : tuile « Vitesse ×2 » de l'ancien début cachée, sans annonce (constat du 17/12).
	-- Boucle éteinte : la tuile revient d'elle-même à la lecture suivante.
	if handsOnLoop() then
		earlyState = nil
		setEarlyVisible(false)
		refreshBoosts()
		return
	end
	local state = readEarlySpeed()
	-- DEC-190 (textes des 5 premières minutes) : tuile « Vitesse ×2 » montrée seulement quand le joueur doit marcher
	-- loin (à partir de la 3e plaque, EARLY_SPEED_PADS achats faits) ; la vitesse elle-même marche déjà avant.
	if
		state ~= "Hidden"
		and (earlyState == nil or earlyState == "Hidden")
		and RefonteView.Number(ATTR.PadsBought) < EARLY_SPEED_PADS
	then
		state = "Hidden"
	end
	local change = SpeedTileRules.ChangeOf(earlyState, state)
	earlyState = state
	if state == "Hidden" then
		if change == "Retire" then
			retireEarly()
			Notices.Toast(S.Hud.EarlySpeedSkis, {
				key = "EarlySpeedSkis",
				priority = Notices.Priority.Progress,
				maxWait = 20,
				kind = "Progress",
			})
		elseif not earlyRetiring then
			setEarlyVisible(false)
		end
		refreshBoosts()
		return
	end
	setEarlyVisible(true)
	paintEarly(state)
	refreshBoosts()
	introduce("EarlySpeed") -- nom à côté de la tuile la 1re fois qu'elle se montre (2 s)
	local button = (earlyTile :: RefonteKit.IconTile).button
	if change == "On" then
		-- Pop (pas sur la tuile si mouvements réduits : Feedback s'en charge), son, petite vibration.
		Feedback.Play("UiConfirm", { gui = button, strength = 2 })
		if not earlyFirstOn then
			earlyFirstOn = true
			Notices.Toast(Strings.Fill(S.Hud.EarlySpeedFirst, { key = earlyKeyText() }), {
				key = "EarlySpeedFirst",
				immediate = true,
				kind = "Info",
			})
		end
	elseif change == "Off" then
		Feedback.Play("UiBack")
		Feedback.Play("HudPop", { gui = button })
	end
end

-- Pulsation de l'icône du cadeau (fin de l'accueil, DEC-110 : le 1er cadeau ne s'ouvre pas tout seul, l'icône
-- respire jusqu'à ce que le joueur l'ouvre). Seul élément qui respire du HUD ; rien avec « Réduire les mouvements ».
local giftPulseWanted = false
local giftPulse: Tween? = nil

local function refreshGiftPulse(ready: boolean)
	local gift = tiles.Gift
	if gift == nil then
		return
	end
	local on = giftPulseWanted and ready and not Components.reducedMotion()
	if on == (giftPulse ~= nil) then
		return
	end
	local scale = gift.button:FindFirstChild("GiftPulse") :: UIScale?
	if scale == nil then
		scale = make("UIScale", { Name = "GiftPulse", Scale = 1 }, gift.button) :: UIScale
	end
	local target = scale :: UIScale
	if on then
		local tween = TweenService:Create(
			target,
			TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ Scale = 1.12 }
		)
		giftPulse = tween
		tween:Play()
	else
		local tween = giftPulse
		giftPulse = nil
		if tween then
			tween:Cancel()
		end
		target.Scale = 1
	end
end

local function refreshGiftDot()
	local readyAt = RefonteView.Number(ATTR.DailyReadyAt)
	local known = player:GetAttribute(ATTR.DailyReadyAt) ~= nil
	local ready = known and readyAt <= RefonteView.ServerNow()
	local gift = tiles.Gift
	if gift then
		RefonteKit.SetDot(gift, (if ready then 1 else 0) + chestStock) -- Boutique : cadeau prêt + coffres en réserve
	end
	refreshGiftPulse(ready)
end

-- ===== Guide des Neiges : ligne discrète pendant la visite (lot V1-G, CONTENU_V1 §3.10) =====

-- Visible tant que le serveur dit qu'une visite est en cours (GuideVisitLeft > 0 : ne bouge pas station fermée).
local function refreshGuide()
	local chip = guideChip
	if chip == nil then
		return
	end
	local left = player:GetAttribute(ATTR.GuideVisitLeft)
	chip.Visible = player:GetAttribute(ATTR.DataState) == "Loaded"
		and typeof(left) == "number"
		and left == left
		and left > 0
end

-- ===== Message (carte UI/MessageCard) : vue de la file unique UI/Notices =====

-- Une seule file pour tout l'écran (UI/Notices) : ce module ne fait qu'afficher le message choisi, sous la carte
-- visible s'il y en a une (« Mission réussie », chapitre…). Largeur mesurée et hauteur calculée par MessageCard : le
-- texte passe à la ligne, il n'est jamais coupé (vidéo PS5 du 2026-12-08).
local function showToast(text: string, tone: Notices.Tone?, info: Notices.MessageInfo?)
	toast.show({
		text = text,
		kind = if info then info.kind else (if tone == "error" then "Error" else nil),
		title = if info then info.title else nil,
		icon = if info then info.icon else nil,
		tone = tone,
	})
end

-- 2e essai du créateur (2026-12-10) : « Niveau 2 ! » recouvrait le bandeau du prochain achat. Le message se place
-- toujours SOUS le plus bas des bandeaux visibles du haut (planche, prochain achat, objectif), mesurés à l'écran,
-- avec un écart plus grand que sa chute d'entrée (MessageCard : 12 px) : il ne les touche jamais, même en entrant.
local function placeToast(cardBottom: number?)
	local current = screen
	if current == nil then
		return
	end
	local scale = math.max(current.scale.Scale, 0.01)
	local origin = current.root.AbsolutePosition.Y
	local bottom: number? = nil
	if cardBottom then
		bottom = (cardBottom - origin) / scale
	end
	local bottoms: { number } = {}
	for _, chip in { board, nextChip, goalChip } do
		if chip and chip.Visible then
			table.insert(bottoms, (chip.AbsolutePosition.Y + chip.AbsoluteSize.Y - origin) / scale)
		end
	end
	local clear = OneCueRules.ClearTop(toastTop, bottoms, TOAST_GAP + 6)
	toast.setPosition(UDim2.new(0.5, 0, 0, NoticeRules.ToastTop(clear, bottom, TOAST_GAP)))
end

-- ===== Carnet d'Émile : bande du haut, colonne de médaillons (DEC-076, lot 1) =====

-- Bas de la bande du haut (repère AbsolutePosition, le même pour les deux écrans) : plaques, cartouches, Paramètres
-- et son étiquette. nil : carnet pas encore posé.
local function carnetBottom(): number?
	if not carnetReady then
		return nil
	end
	local best: number? = nil
	local objects: { GuiObject } = { moneyPlate.frame, repPlate.frame, levelPlate.frame }
	local income = moneyPlate.frame:FindFirstChild("Income") -- DEC-162 : ligne des gains sous l'argent (UI/IncomeLine)
	if income and income:IsA("GuiObject") then
		table.insert(objects, income)
	end
	local settings = medallions.Settings
	if settings and settings.button.Visible then
		table.insert(objects, settings.button)
		table.insert(objects, settings.name)
	end
	for _, object in objects do
		if object.Visible and object.AbsoluteSize.Y > 0 then
			local bottom = object.AbsolutePosition.Y + object.AbsoluteSize.Y
			best = if best then math.max(best, bottom) else bottom
		end
	end
	return best
end

-- Planche du Réveil, objectif, prochain achat et message : sous la bande du haut (repère de la racine du HUD).
local function layoutBand()
	local current = screen
	local bottom = carnetBottom()
	if current == nil or bottom == nil or board == nil or goalChip == nil or nextChip == nil then
		return
	end
	local scale = math.max(current.scale.Scale, 0.01)
	local localBottom = (bottom - current.root.AbsolutePosition.Y) / scale
	bandTop = math.max(MARGIN_Y, math.floor(localBottom + Z.LineGap + 0.5))
	board.Position = UDim2.new(0.5, 0, 0, bandTop)
	goalChip.Position = UDim2.new(0.5, 0, 0, bandTop)
	toastTop = bandTop + TOAST_BELOW_BAND
	Notices.PlaceToast() -- la bande a bougé : le message à l'écran suit
end

-- Paramètres, plaques et colonne (CarnetRules) : à chaque changement d'échelle, d'écran ou de barre de Roblox.
local function layoutCarnet()
	local current = carnet
	if current == nil or not carnetReady then
		return
	end
	local size = current.gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	local scale = math.max(current.scale.Scale, 0.01)
	local row = CarnetRules.TopRow(size.X, size.Y, scale, CarnetKit.TopbarRect())
	moneyPlate.frame.Position = UDim2.fromOffset(row.money.x, row.money.y)
	repPlate.frame.Position = UDim2.fromOffset(row.reputation.x, row.reputation.y)
	levelPlate.frame.Position = UDim2.fromOffset(row.level.x, row.level.y)
	local settings = medallions.Settings
	if settings then
		CarnetKit.SizeMedallion(settings, row.settings.w, row.settings.w / Z.Medallion)
		settings.button.Position = UDim2.fromOffset(row.settings.x, row.settings.y)
	end
	local shown: { string } = {}
	for _, key in columnKeys do
		if medallionStates[key] ~= "Hidden" then
			table.insert(shown, key)
		end
	end
	-- Sous la bande du haut et sous la fenêtre du chat de Roblox (PC, mobile) ; diamètre réduit si l'écran est bas.
	local top = CarnetRules.ColumnTop(row, scale, CarnetKit.ChatBottomReal(size.Y))
	local column = CarnetRules.Column(shown, top, size.Y / scale)
	local x = CarnetRules.ColumnCenterX() - column.diameter / 2
	for key, y in column.tops do
		CarnetKit.SizeMedallion(medallions[key], column.diameter)
		medallions[key].button.Position = UDim2.fromOffset(x, y)
	end
	-- Les positions absolues se recalculent au prochain rendu : la bande suit (signal AbsolutePosition + différé).
	task.defer(layoutBand)
end

-- États des médaillons (CarnetRules.MedallionState) ; la colonne se resserre si un médaillon apparaît ou disparaît.
local function refreshBuildTile()
	local phase = RefonteView.Phase()
	-- DEC-156 point 5 : Boutique cachée jusqu'au 1er cadeau ouvert (DailyStreak), puis UNE seule lueur à son apparition.
	local streak = player:GetAttribute(ATTR.DailyStreak)
	local opened = if typeof(streak) == "number" then streak else nil
	-- Test PS5 du 2026-12-12 : cadeau prêt (pas encore ouvert) -> Boutique montrée, pour rouvrir la fenêtre fermée.
	local giftReady = player:GetAttribute(ATTR.DailyReadyAt) ~= nil
		and RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow()
	local moved = false
	for key, entry in medallions do
		local state = CarnetRules.MedallionState(key, handlers[key] ~= nil, phase, opened, revealed[key], giftReady)
		-- Nouvelle boucle du début (Lead, 2026-12-17) : boucle active, le bouton Améliorations de l'ancien menu reste
		-- caché (les améliorations se font au PC), et le bouton Construire aussi (constat du 17/12 : montré après une
		-- reconnexion ; HUD décidé par le créateur à ce stade : l'argent seulement). Boucle éteinte : rien ne change.
		if (key == "Station" or key == "Build") and handsOnLoop() then
			state = "Hidden"
		end
		-- Menu Objectifs (créateur, 2026-12-19) : dans la boucle, le bouton Quêtes attend le chapitre 1 (vers 3 min).
		if key == "Journal" and ObjectivesBookUiRules.Waiting(player) then
			state = "Hidden"
		end
		local before = medallionStates[key]
		if state ~= before then
			moved = moved or before == nil or (state == "Hidden") ~= (before == "Hidden")
			medallionStates[key] = state
			CarnetKit.SetMedallionState(entry, state)
			if key == "Gift" and before == "Hidden" and state ~= "Hidden" then
				Feedback.Play("HudPop", { gui = entry.button })
				StartMomentSignals.FireShopShown() -- signal de la file unique des nouveautés du début
			end
		end
	end
	if moved then
		layoutCarnet()
	end
end

-- ===== Construction =====

-- Ligne fine du haut (4e essai du créateur, 2026-12-10) : papier clair, bord de cuir fin, hauteur 32, largeur selon le
-- contenu, centrée ; aucun élément sélectionnable.
local function thinLine(parent: Instance, name: string): Frame
	local line = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, MARGIN_Y),
		Size = UDim2.fromOffset(0, Z.LineHeight),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = K.Paper,
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Visible = false,
	}, parent) :: Frame
	line:SetAttribute(Components.BlocksPointer, true)
	Components.corner(line, 0.5)
	Components.stroke(line, K.Leather, 1.5, "Edge")
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 14),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	}, line)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, line)
	return line
end

-- Texte d'une ligne fine : taille fixe 18 de référence, plancher 18 px écran (UI/TextCaps.Floor), jamais coupé.
local function lineText(parent: Instance, name: string, order: number, font: Font?): TextLabel
	local label = make("TextLabel", {
		Name = name,
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		FontFace = font or CarnetTheme.Fonts.BodyBold,
		TextSize = Z.LineText,
		TextColor3 = K.Ink,
		TextWrapped = false,
		Text = "",
	}, parent) :: TextLabel
	TextCaps.Floor(label, Z.LineText)
	return label
end

-- Petite barre d'une ligne fine (72 × 8, rail de papier) ; renvoie le remplissage.
local function lineTrack(parent: Instance, order: number): Frame
	local track = make("Frame", {
		Name = "Track",
		LayoutOrder = order,
		Size = UDim2.fromOffset(72, 8),
		BackgroundColor3 = C.NightDeep,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, parent) :: Frame
	Components.corner(track, 0.5)
	local fill = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = C.Gold,
		BorderSizePixel = 0,
	}, track) :: Frame
	Components.corner(fill, 0.5)
	CarnetKit.DressTrack(track, fill, K.RepFill)
	return fill
end

local function build(playerGui: Instance)
	-- QA m-5 (2026-12-12) : nouveau début allumé -> les éléments gérés par UI/HudRevealRules naissent cachés (avant, ils
	-- naissaient visibles, puis UI/Refonte les cachait jusqu'à la décision, puis les remontrait : clignotement d'un
	-- ancien profil au chargement). Seulement au 1er montage : un bouton déjà apparu le reste.
	if not revealPrimed then
		revealPrimed = true
		if NewStartLayout.IsOn() then
			for _, key in HudRevealRules.Keys do
				if revealed[key] == nil then
					revealed[key] = false
				end
			end
		end
	end
	local created = Components.scaledScreen(
		playerGui,
		"MET_RefonteHud",
		DISPLAY_ORDER,
		deps.getUiScalePreference or function(): number
			return 1
		end,
		deps.uiScaleChanged
	)
	screen = created
	local parent = created.root

	-- Carnet d'Émile (DEC-076, lot 1) : écran sans marge (repère de GuiService.TopbarInset), à l'échelle du HUD.
	local sheet =
		CarnetKit.Screen(playerGui, "MET_CarnetHud", DISPLAY_ORDER, deps.getUiScalePreference or function(): number
			return 1
		end, deps.uiScaleChanged, layoutCarnet)
	carnet = sheet
	local croot = sheet.root
	-- Plaques du haut : argent (sans cartouche depuis le 2026-12-12), réputation (barre vers la prochaine étoile), niveau (barre d'XP).
	-- 4e essai du créateur (2026-12-10) : argent plus grand, seul au centre ; réputation et niveau en haut à droite.
	moneyPlate = CarnetKit.Plate(croot, "Money", Z.MoneyWidth, "MoneyCoin", nil, {
		height = Z.MoneyHeight,
		text = Z.MoneyText,
		noTab = true, -- créateur (2026-12-12) : plus de « N SKIEURS » sous l'argent (Ma station, onglet Station)
	})
	repPlate =
		CarnetKit.Plate(croot, "Reputation", Z.ReputationWidth, "Star", { fill = K.RepFill, light = K.RepFillLight })
	levelPlate = CarnetKit.Plate(croot, "Level", Z.LevelWidth, nil, { fill = K.LevelFill, light = K.LevelFillLight })
	levelPlate.frame.Visible = false
	repPlate.frame.Visible = revealed.Reputation ~= false -- nouveau début : pas encore apparue (RefonteHud.SetRevealed)
	-- Plafonds de texte des plaques à l'échelle de l'écran (piège UIScale : 26 restait 26 px à la télé).
	for _, plate in { moneyPlate, repPlate, levelPlate } do
		TextCaps.Follow(plate.frame, sheet.scale)
	end
	repPlate.tabText.Text = SC.Tabs.Reputation
	repValue = repPlate.value
	repValue.Size = UDim2.new(0, 44, 1, -(Z.BarHeight + 4))
	starsText = Components.label(repPlate.face, {
		Name = "Stars",
		Position = UDim2.fromOffset(88, 2),
		Size = UDim2.new(1, -94, 1, -(Z.BarHeight + 8)),
		FontFace = CarnetTheme.Fonts.BodyBold,
		TextColor3 = K.GoldInk,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, 20)
	starsFrame = repPlate.frame
	levelFrame = levelPlate.frame
	levelText = levelPlate.value
	xpText = levelPlate.tabText
	balanceFrame = moneyPlate.plate
	balanceText = moneyPlate.value
	balanceText.Text = Format.Money(0)
	balanceTarget = 0 -- nouveau texte : le prochain solde lu s'affiche directement
	-- Play du 2026-12-10 : chiffre qui remplit sa plaque (taille fixe, réduite seulement si trop long). Largeur de
	-- référence (CarnetKit.Plate) : papier = largeur - 8 ; chiffre après l'icône (6 + (h - 16) + 6) et 6 à droite.
	CarnetKit.FillText(balanceText, Z.MoneyText, Z.MoneyWidth - 8 - (6 + (Z.MoneyHeight - 16) + 6) - 6, 14)
	-- DEC-162 puis DEC-163 (2026-12-12) : gains PAR SECONDE en grand juste sous l'argent (« +2,4 €/s », vert, petit
	-- effet quand ils montent ; UI/IncomeLine). Toujours là, comme l'argent : pas dans UI/HudRevealRules. Require local :
	-- ce module est au bord de la limite des locales de premier niveau (tools/code/check_top_locals.py).
	require(script.Parent:WaitForChild("IncomeLine")).Mount(moneyPlate.frame)

	-- Paramètres (croix bas / P) : juste après les boutons de Roblox, posé par layoutCarnet.
	handlers.Settings = deps.onSettings
	medallion("Settings", "Settings", Enum.KeyCode.DPadDown, "P")
	-- Colonne gauche (planche 101) : Cadeaux (Boutique quand elle existera), Construire, Carte, Améliorations, Quêtes.
	-- Mêmes touches qu'avant : croix droite / R, Triangle / B, croix haut / N, croix gauche / J ; Carte (4e essai du
	-- créateur, 2026-12-10) : R3 / M (action ToggleMap ; M lié aussi à la touche M de l'AZERTY, KeyCode Semicolon).
	handlers.Shop = deps.onShop
	handlers.Gift = deps.onGift
	handlers.Build = deps.onBuild
	handlers.Map = deps.onMap
	handlers.Station = deps.onStation
	handlers.Journal = deps.onJournal
	columnKeys = CarnetRules.ColumnKeys(deps.onShop ~= nil)
	local looks: { [string]: { icon: string, pad: Enum.KeyCode?, letter: string? } } = {
		Shop = { icon = "Boutique" },
		-- 2026-12-10 (créateur) : « Boutique » (cadeau du jour + coffres), même touche qu'avant.
		Gift = { icon = "Boutique", pad = Enum.KeyCode.DPadRight, letter = "R" },
		Build = { icon = "Build", pad = Enum.KeyCode.ButtonY, letter = "B" },
		Map = { icon = "Map", pad = Enum.KeyCode.ButtonSelect, letter = "M" }, -- DEC-179 : pavé tactile
		Station = { icon = "Station", pad = Enum.KeyCode.DPadUp, letter = "N" },
		Journal = { icon = "Journal", pad = Enum.KeyCode.DPadLeft, letter = "J" },
	}
	for _, key in columnKeys do
		local look = looks[key]
		medallion(key, look.icon, look.pad, look.letter)
	end
	carnetReady = true
	moneyPlate.frame:GetPropertyChangedSignal("AbsolutePosition"):Connect(layoutBand)
	CarnetKit.OnChatChanged(layoutCarnet) -- la colonne suit la fenêtre du chat de Roblox
	refreshBuildTile() -- états des médaillons, puis mise en page
	layoutCarnet()

	-- Lot V1-G : ligne discrète « Le Guide des Neiges est dans ta station » pendant la visite de l'inspecteur (3 min de
	-- station ouverte). À droite de la colonne d'icônes, au-dessus des skieurs : ni l'invite du bas ni la planche du haut.
	-- Flocon + deux lignes de 20 px : lisible à 2-3 m, jamais sélectionnable, aucune touche.
	local guide = Components.panel(parent, {
		Name = "GuideVisit",
		AnchorPoint = Vector2.new(0, 1),
		-- DEC-076 : à droite de la colonne de médaillons (64 + 150 + 16) et au-dessus de la ligne de l'invite du bas.
		Position = UDim2.new(0, MARGIN_X + Z.MedallionLabelWidth + 16, 1, -(MARGIN_Y + 80)),
		Size = UDim2.fromOffset(300, 56),
		BackgroundTransparency = 0.25,
		Visible = false,
	})
	CarnetKit.DressPanel(guide)
	Icons.Make(guide, "Flake", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(36, 36),
	})
	Components.label(guide, {
		Name = "Text",
		Position = UDim2.fromOffset(56, 4),
		Size = UDim2.new(1, -66, 1, -8),
		FontFace = CarnetTheme.Fonts.BodyBold,
		TextColor3 = K.Ink,
		Text = Strings.SnowGuide.Visit,
	}, 20)
	guideChip = guide

	-- Plus de pastilles de boosts actifs en bas (elles passaient sous l'invite, constat 3) : la tuile du boost à droite
	-- porte l'anneau doré et le minuteur.

	-- Colonne droite : boosts gratuits (Fête ×2 et Vitesse) ; toucher = utiliser un boost du stock.
	for index, kind in BOOST_KINDS do
		local y = HudLayout.BoostY(index)
		-- Glyphe croix droite / R (même touche que le cadeau) : montré seulement si le boost est en stock (constat 8).
		local entry = RefonteKit.IconTile(parent, kind, Enum.KeyCode.DPadRight, "R", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -MARGIN_X, 0, y),
			Size = UDim2.fromOffset(TILE, TILE),
		})
		entry.name.AnchorPoint = Vector2.new(1, 0.5)
		entry.name.Position = UDim2.new(0, -12, 0.5, 0)
		entry.name.Text = (S.Hud :: any)[kind]
		entry.button.Activated:Connect(function()
			if deps.onBoost then
				deps.onBoost(kind)
			end
		end)
		entry.button.MouseEnter:Connect(function()
			entry.name.Visible = true
		end)
		entry.button.MouseLeave:Connect(function()
			entry.name.Visible = false
		end)
		carnetTile(entry)
		tiles[kind] = entry
		-- Étiquette d'une ligne sous l'icône (120 × 26, 20 px), alignée sur son bord droit (constat 7) ; pictogramme
		-- cadeau devant « Jour 2 ».
		local label = Components.label(parent, {
			Name = kind .. "Stock",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -MARGIN_X, 0, y + TILE + 4),
			Size = UDim2.fromOffset(BOOST_LABEL_W, BOOST_LABEL_H),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.15,
			FontFace = Theme.Fonts.Bold,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, 20)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 28),
			PaddingRight = UDim.new(0, 8),
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 2),
		}, label)
		Components.corner(label, 0.4)
		carnetLabel(label)
		boostGifts[kind] = Icons.Make(label, "Gift", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -24, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
			Visible = false,
		})
		boostLabels[kind] = label
	end

	-- Vitesse ×2 du début (PRISE_EN_MAIN_ULTRA §3, lot U1-UI-2) : MÊME case que le boost « Vitesse » (BoostY(2)), qui
	-- laisse la place tant que le ×2 est disponible : aucune mise en page nouvelle, aucun chevauchement. Glyphe et
	-- lettre lus dans Config/InputActions (action SpeedToggle : L1 / G aujourd'hui). Toucher ou cliquer = la touche.
	do
		local y = HudLayout.BoostY(2)
		local entry = RefonteKit.IconTile(parent, "Speed", SpeedTileRules.PadKeyCode(), SpeedTileRules.KeyLetter(), {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -MARGIN_X, 0, y),
			Size = UDim2.fromOffset(TILE, TILE),
			Visible = false,
		})
		entry.button.Name = "EarlySpeed"
		entry.name.AnchorPoint = Vector2.new(1, 0.5)
		entry.name.Position = UDim2.new(0, -12, 0.5, 0)
		entry.name.Text = S.Hud.EarlySpeed
		entry.button.Activated:Connect(function()
			if deps.onSpeed then
				deps.onSpeed()
			end
		end)
		entry.button.MouseEnter:Connect(function()
			entry.name.Visible = true
		end)
		entry.button.MouseLeave:Connect(function()
			entry.name.Visible = false
		end)
		-- Petit badge « ×2 » (bas gauche ; la touche est en bas à droite, la pastille en haut à droite).
		local badge = Components.label(entry.button, {
			Name = "Times2",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.14, 0.86),
			Size = UDim2.fromScale(0.46, 0.34),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.05,
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.Gold,
			TextXAlignment = Enum.TextXAlignment.Center,
			Text = S.Hud.EarlySpeedBadge,
			ZIndex = 3,
		}, 18)
		Components.corner(badge, 0.4)
		-- Traînées de vitesse dessinées (fixes, aucune animation) à gauche du pictogramme, seulement si activée.
		local trails = make("Frame", {
			Name = "Trails",
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.04, 0.3),
			Size = UDim2.fromScale(0.22, 0.4),
			Visible = false,
			ZIndex = 2,
		}, entry.button) :: Frame
		for index, width in { 0.9, 0.6, 0.9 } do
			local line = make("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.fromScale(1, (index - 1) * 0.4 + 0.1),
				Size = UDim2.new(width, 0, 0, 3),
				BackgroundColor3 = K.LevelFillLight,
				BackgroundTransparency = 0.15,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, trails)
			Components.corner(line :: GuiObject, 0.5)
		end
		-- Étiquette d'une ligne sous la tuile (120 × 26, 20 px), comme celles des boosts.
		local label = Components.label(parent, {
			Name = "EarlySpeedState",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -MARGIN_X, 0, y + TILE + 4),
			Size = UDim2.fromOffset(BOOST_LABEL_W, BOOST_LABEL_H),
			BackgroundColor3 = C.NightDeep,
			BackgroundTransparency = 0.15,
			FontFace = Theme.Fonts.Bold,
			TextColor3 = C.Frost,
			TextWrapped = false,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = S.Hud.EarlySpeed,
			Visible = false,
		}, 20)
		make("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 8),
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 2),
		}, label)
		Components.corner(label, 0.4)
		carnetLabel(label)
		carnetTile(entry)
		badge.BackgroundColor3 = K.LeatherDark
		tiles.EarlySpeed = entry
		earlyTile = entry
		earlyLabel = label
		earlyTrails = trails
	end
	-- DEC-068 : Coup de feu au guichet (boost gratuit sans tuile : il se lance depuis le guichet). Compteur de la même
	-- forme que les étiquettes de boosts, sous la dernière ; caché hors effet.
	local chip = Components.label(parent, {
		Name = "RushChip",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -MARGIN_X, 0, HudLayout.BoostY(#BOOST_KINDS + 1)),
		Size = UDim2.fromOffset(RIGHT_W, BOOST_LABEL_H + 4),
		BackgroundColor3 = C.NightDeep,
		BackgroundTransparency = 0.15,
		FontFace = Theme.Fonts.Bold,
		TextColor3 = C.Gold,
		TextWrapped = false,
		TextXAlignment = Enum.TextXAlignment.Right,
		Visible = false,
	}, 20)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
		PaddingTop = UDim.new(0, 2),
		PaddingBottom = UDim.new(0, 2),
	}, chip)
	Components.corner(chip, 0.4)
	carnetLabel(chip)
	chip.TextColor3 = K.GoldInk
	rushChip = chip

	-- 4e essai du créateur (2026-12-10) : « la grande quête au milieu de l'écran est beaucoup trop grande ». Planche du
	-- Réveil et prochain achat réunis sur UNE ligne fine sous l'argent : lanterne, « Réveil », « 12 / 43 », petite barre,
	-- puis le prochain achat (icône, nom, prix ; prêt = encre verte, le prix reste écrit). Avant : planche 600 × 56 et
	-- bandeau 360 × 40 dessous. Largeur selon le texte, textes 18 (27 px à 1080p, plancher 18 px écran : UI/TextCaps).
	board = thinLine(parent, "Board")
	Icons.Make(board, "Lantern", { Size = UDim2.fromOffset(22, 22), LayoutOrder = 1 })
	lineText(board, "Title", 2, CarnetTheme.Fonts.Hand).Text = S.Hud.AwakeningShort
	boardCount = lineText(board, "Count", 3, CarnetTheme.Fonts.Numbers)
	boardFill = lineTrack(board, 4)
	nextChip = make("Frame", {
		Name = "Next",
		LayoutOrder = 5,
		BackgroundTransparency = 1,
		Size = UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		Visible = false,
	}, board) :: Frame
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}, nextChip)
	make("Frame", { -- séparateur : un trait de cuir (pas de glyphe : police)
		Name = "Separator",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(2, 18),
		BackgroundColor3 = K.Leather,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
	}, nextChip)
	nextIcon = Icons.Make(nextChip, "Star", { Size = UDim2.fromOffset(22, 22), LayoutOrder = 2 })
	nextText = lineText(nextChip, "Text", 3, nil)
	nextChip:GetPropertyChangedSignal("Visible"):Connect(refreshBoard)

	-- Ligne d'objectif long (grand chalet au sommet, objectif de l'histoire) : même ligne fine, à la place du Réveil,
	-- jamais en même temps (titre manuscrit or, petite barre, détail).
	goalChip = thinLine(parent, "Goal")
	goalIcon = Icons.Make(goalChip, "Chalet", { Size = UDim2.fromOffset(22, 22), LayoutOrder = 1 })
	goalTitle = lineText(goalChip, "Title", 2, CarnetTheme.Fonts.Hand)
	goalTitle.TextColor3 = K.GoldInk
	goalFill = lineTrack(goalChip, 3)
	goalDetail = lineText(goalChip, "Detail", 4, nil)
	for _, line in { board, goalChip } do
		TextCaps.Follow(line, created.scale)
	end

	-- Message (sous le prochain achat) : carte à largeur et hauteur automatiques (MessageCard), 4 lignes au plus.
	toast = MessageCard.new(parent, {
		name = "Toast",
		anchor = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, toastTop),
		maxWidth = TOAST_MAX_W,
		zIndex = 5,
		storyScale = 0.85, -- test PS5 du créateur (2026-12-10) : répliques (famille Story) 15 % plus petites
	})
	-- Un bandeau du haut apparaît ou disparaît pendant qu'un message est à l'écran : le message se replace dessous.
	for _, chip in { board, nextChip, goalChip } do
		chip:GetPropertyChangedSignal("Visible"):Connect(function()
			Notices.PlaceToast()
		end)
	end
	-- 3e essai du créateur (2026-12-10) : les gains flottants (« +5,00 € », « +1 XP ») partent sous ces mêmes bandeaux.
	Feedback.SetTopBands(function(): { GuiObject }
		return { board, nextChip, goalChip }
	end)
	-- Demande du créateur (2026-12-10) : messages d'information en petites notifications en haut à droite, jamais sur
	-- les plaques (argent, réputation, niveau) ni sur les bandeaux (planche, prochain achat, objectif).
	PhoneNotice.Init({
		getUiScalePreference = deps.getUiScalePreference,
		uiScaleChanged = deps.uiScaleChanged,
		avoid = function(): { GuiObject }
			local list: { GuiObject } =
				{ moneyPlate.frame, repPlate.frame, levelPlate.frame, board, nextChip, goalChip }
			local income = moneyPlate.frame:FindFirstChild("Income") -- DEC-162 / DEC-163 : gains par seconde
			if income and income:IsA("GuiObject") then
				table.insert(list, income)
			end
			for _, read in phoneAvoid do
				local ok, object = pcall(read)
				if ok and typeof(object) == "Instance" and object:IsA("GuiObject") then
					table.insert(list, object)
				end
			end
			return list
		end,
		-- 4e essai (2026-12-10) : la pile descend sous réputation et niveau ; jamais sur la colonne des boosts.
		below = function(): { GuiObject }
			local list: { GuiObject } = {}
			for _, key in { "Party", "Speed", "EarlySpeed" } do
				local entry = tiles[key]
				if entry then
					table.insert(list, entry.button)
				end
			end
			for _, label in boostLabels do
				table.insert(list, label)
			end
			return list
		end,
	})

	-- Invite contextuelle (bas centre) : « [Carré] Acheter · 20 € ». Tactile : l'invite est un bouton.
	promptButton = make("TextButton", {
		Name = "Prompt",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -MARGIN_Y),
		Size = UDim2.fromOffset(400, 68),
		BackgroundColor3 = C.Night,
		BackgroundTransparency = Components.panelTransparency(),
		BorderSizePixel = 0,
		AutoButtonColor = true,
		Text = "",
		Selectable = false,
		Visible = false,
	}, parent) :: TextButton
	Components.corner(promptButton, 0.3)
	Components.stroke(promptButton, C.Lantern, 3, "Lantern")
	-- Carnet (lot 2) : papier, bord de laiton épais (l'invite appelle une touche), plus de fond Nuit.
	promptButton.AutoButtonColor = false
	CarnetKit.DressPanel(promptButton, CartoonKit.Ink, 4)
	promptButton:SetAttribute(Components.BlocksPointer, true)
	promptKey = RefonteKit.KeyBadge(promptButton, Enum.KeyCode.ButtonX, "E", {
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(48, 48),
	})
	CarnetKit.DressKeyBadge(promptKey)
	serveRing = make("Frame", {
		Name = "ServeRing",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.fromOffset(48, 48),
		Visible = false,
		ZIndex = promptButton.ZIndex + 3,
	}, promptButton) :: Frame
	for index = 1, SERVE_DOTS do
		local angle = (index - 1) / SERVE_DOTS * math.pi * 2
		local dot = make("Frame", {
			Name = `Dot{index}`,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, math.sin(angle) * 30, 0.5, -math.cos(angle) * 30),
			Size = UDim2.fromOffset(7, 7),
			BackgroundColor3 = K.PaperShade,
			BorderSizePixel = 0,
			ZIndex = promptButton.ZIndex + 3,
		}, serveRing) :: Frame
		Components.corner(dot, 0.5)
		serveDots[index] = dot
	end
	promptVerb = Components.label(promptButton, {
		Name = "Verb",
		Position = UDim2.fromOffset(70, 8),
		Size = UDim2.fromOffset(180, 52),
		FontFace = CartoonKit.Title,
		TextColor3 = K.Ink,
	}, 32)
	promptPrice = Components.label(promptButton, {
		Name = "Price",
		Position = UDim2.fromOffset(250, 8),
		Size = UDim2.fromOffset(140, 52),
		FontFace = CartoonKit.Title,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, 30)
	-- Sous-titre (« Il te manque 16 € ») : même cadre, sous le verbe et le prix (aucun chevauchement nouveau).
	promptNote = Components.label(promptButton, {
		Name = "Note",
		Position = UDim2.fromOffset(70, 40),
		Size = UDim2.fromOffset(320, 22),
		FontFace = CarnetTheme.Fonts.BodyBold,
		TextColor3 = K.RedInk,
		Visible = false,
	}, 20)
	local holdTrack = make("Frame", {
		Name = "Hold",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 6),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, promptButton) :: Frame
	promptHold = make("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = K.GoldDeep,
		BorderSizePixel = 0,
	}, holdTrack) :: Frame
	promptButton.Activated:Connect(function()
		local prompt = currentPrompt
		if prompt and prompt.onPress then
			prompt.onPress()
		end
	end)
end

-- ===== API =====

function RefonteHud.Init(dependencies: Deps)
	if screen then
		return
	end
	deps = dependencies
	local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui")
	build(playerGui)
	local scaled = screen :: Components.ScaledScreen
	local gui = scaled.gui
	gui.Enabled = true
	if carnet then
		carnet.gui.Enabled = true
	end
	GainFx.Init({
		root = function(): GuiObject?
			return root()
		end,
		scale = function(): number
			return scaled.scale.Scale
		end,
		balance = function(): GuiObject?
			return balanceFrame
		end,
		visible = function(): boolean
			return visible and scaled.gui.Enabled
		end,
	})
	Notices.SetToastView({
		show = showToast,
		hide = function()
			toast.hide()
		end,
		place = placeToast,
	})
	-- Bande du haut (carnet) : la planche, l'objectif, le prochain achat et le message restent dessous.
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutBand)
	scaled.scale:GetPropertyChangedSignal("Scale"):Connect(layoutBand)
	scaled.root:GetPropertyChangedSignal("AbsolutePosition"):Connect(layoutBand)
	layoutBand()

	local watched: { [string]: () -> () } = {
		[ATTR.Cents] = refreshBalance,
		[ATTR.DataState] = function() -- point de départ des gains (aucun « +x € » au chargement) ; ligne du Guide
			refreshBalance()
			refreshGuide()
		end,
		[ATTR.Level] = refreshLevel,
		[ATTR.LevelVisible] = refreshLevel, -- DEC-110 C : jauge cachée tant qu'il est absent
		-- Nouvelle boucle du début : jauge et bouton Améliorations cachés tant qu'elle est active.
		[HANDS_ON_ATTR] = function()
			refreshLevel()
			refreshBuildTile()
			refreshEarlySpeed()
		end,
		[ATTR.Xp] = refreshLevel,
		[ATTR.XpNeeded] = refreshLevel,
		[ATTR.Stars] = refreshStars,
		[ATTR.Reputation] = refreshStars, -- DEC-076 : barre vers la prochaine étoile
		[ATTR.Phase] = function()
			refreshBoard()
			refreshBuildTile()
		end,
		[ATTR.PadsBought] = function()
			refreshBoard()
			refreshEarlySpeed() -- DEC-190 : tuile Vitesse ×2 à partir de la 3e plaque
		end,
		[ATTR.PadsTotal] = refreshBoard,
		[ATTR.BoostStock] = refreshBoosts,
		[ATTR.PartyEndsAt] = refreshBoosts,
		[ATTR.SpeedEndsAt] = refreshBoosts,
		[ATTR.RushEndsAt] = refreshBoosts,
		[ATTR.DailyReadyAt] = function()
			refreshGiftDot()
			refreshBuildTile() -- test PS5 du 2026-12-12 : Boutique montrée dès que le 1er cadeau est prêt
		end,
		[ATTR.DailyNextDay] = refreshBoosts, -- « Cadeau jour 6 » d'un boost épuisé
		[ATTR.DailyHeld] = refreshBoosts, -- 1er cadeau retenu : « Bientôt » au lieu du minuteur
		[ATTR.DailyStreak] = function()
			refreshBoosts() -- DEC-146 : le contenu se lit à la série
			refreshBuildTile() -- DEC-156 : Boutique montrée après le 1er cadeau
		end,
		[ATTR.GuideVisitLeft] = refreshGuide, -- lot V1-G : visite du Guide des Neiges en cours
	}
	-- Vitesse ×2 du début : signal Changed du contrôleur s'il est là, sinon les attributs (mêmes valeurs).
	if typeof(deps.speed) == "table" and deps.speed.Changed ~= nil then
		Components.connect(deps.speed, "Changed", refreshEarlySpeed)
	else
		watched[ATTR.EarlySpeedOn] = refreshEarlySpeed
		watched[ATTR.EarlySpeedAvailable] = refreshEarlySpeed
	end
	for name, refresh in watched do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refreshEarlySpeed() -- avant refreshBoosts : la case du boost « Vitesse » est peut-être prise
	refreshBalance()
	refreshLevel()
	lastLevel = RefonteView.Number(ATTR.Level)
	refreshStars()
	refreshBoard()
	refreshBuildTile()
	refreshBoosts()
	refreshGiftDot()
	refreshKeys()
	refreshGuide()
	Components.connect(deps.input, "DeviceChanged", refreshKeys)
	-- Invite au-dessus de l'objet (UI/WorldPrompt) : jamais sur un élément fixe du HUD ; l'invite du bas ne se montre que
	-- quand l'invite flottante ne tient pas (WorldPrompt.IsScreen).
	WorldPrompt.Init({ getUiScalePreference = deps.getUiScalePreference, uiScaleChanged = deps.uiScaleChanged })
	WorldPrompt.AddObstacle(function(minPoint: Vector2, maxPoint: Vector2, margin: number): boolean
		return RefonteHud.Covers(minPoint, maxPoint, margin)
	end)
	WorldPrompt.Changed:Connect(function()
		if promptButton then
			promptButton.Visible = currentPrompt ~= nil and WorldPrompt.IsScreen("Interact")
		end
	end)
	for _, key in { "Gift", "Journal", "Station", "Settings", "Speed" } do
		introduce(key)
	end
	-- Minuteurs (boosts, cadeau prêt) : 1 fois par seconde, pas de boucle par image.
	task.spawn(function()
		local giftWasReady = false
		while screen ~= nil do
			task.wait(1)
			local ok, err = pcall(function()
				refreshBoosts()
				refreshGiftDot()
				-- Test PS5 du 2026-12-12 : l'heure du cadeau passe sans changer d'attribut -> médaillon Boutique revu au
				-- passage seulement (CarnetRules.MedallionState, `giftReady`).
				local readyNow = player:GetAttribute(ATTR.DailyReadyAt) ~= nil
					and RefonteView.Number(ATTR.DailyReadyAt) <= RefonteView.ServerNow()
				if readyNow ~= giftWasReady then
					giftWasReady = readyNow
					refreshBuildTile()
				end
			end)
			if not ok then
				warn(`[RefonteHud] {err}`)
			end
		end
	end)
end

-- Cache tout le HUD (cinématique, fenêtre modale) ; les données continuent d'être suivies.
function RefonteHud.SetVisible(value: boolean)
	visible = value
	if screen then
		screen.gui.Enabled = value
	end
	if carnet then
		carnet.gui.Enabled = value
	end
	refreshBoard()
end

-- Invite contextuelle du bas (nil : cachée).
function RefonteHud.SetPrompt(prompt: Prompt?)
	currentPrompt = prompt
	if prompt == nil then
		WorldPrompt.Set("Interact", nil)
		promptButton.Visible = false
		return
	end
	-- Invite au-dessus de l'objet (UI/WorldPrompt) : même texte, même touche (Carré / E), même toucher. Elle est montrée
	-- à la place de l'invite du bas quand l'objet est connu et que l'invite flottante tient dans l'écran.
	local priceText: string? = if prompt.detail
		then prompt.detail
		elseif prompt.price then (if prompt.price <= 0
			then S.Prompt.Offered
			else RefonteView.MoneyShort(prompt.price))
		else nil
	WorldPrompt.Set("Interact", {
		id = prompt.id or prompt.verb,
		anchor = prompt.anchor,
		verb = prompt.verb,
		price = priceText,
		note = prompt.note,
		ready = prompt.ready,
		hold = prompt.hold,
		padKey = Enum.KeyCode.ButtonX,
		letter = "E",
		onPress = prompt.onPress,
	})
	promptButton.Visible = WorldPrompt.IsScreen("Interact")
	promptVerb.Text = prompt.verb
	if prompt.detail then
		promptPrice.Text = prompt.detail
	elseif prompt.price then
		promptPrice.Text = if prompt.price <= 0 then S.Prompt.Offered else RefonteView.MoneyShort(prompt.price)
	else
		promptPrice.Text = ""
	end
	-- Sans prix ni détail : le verbe prend toute la largeur (« Lancer la soirée » lisible en 32 px).
	local wide = promptPrice.Text == ""
	-- Sous-titre : le verbe et le prix montent dans le haut du cadre (36 px), la note prend le bas (22 px).
	local note = prompt.note
	local hasNote = note ~= nil and note ~= ""
	local rowY, rowH = if hasNote then 4 else 8, if hasNote then 36 else 52
	promptVerb.Position = UDim2.fromOffset(70, rowY)
	promptPrice.Position = UDim2.fromOffset(250, rowY)
	promptVerb.Size = UDim2.fromOffset(if wide then PROMPT_VERB_WIDE else PROMPT_VERB_W, rowH)
	promptPrice.Size = UDim2.fromOffset(140, rowH)
	promptNote.Visible = hasNote
	promptNote.Text = if hasNote then note :: string else ""
	promptPrice.Visible = not wide
	promptPrice.TextColor3 = if prompt.ready then K.ForestInk else K.InkSoft
	promptVerb.TextColor3 = if prompt.ready then K.Ink else K.InkSoft
	promptHold.Size = UDim2.fromScale(math.clamp(prompt.hold or 0, 0, 1), 1)
	promptKey.set(device())
	if prompt.verb ~= S.Prompt.Serve then
		serveRing.Visible = false -- l'anneau n'appartient qu'à l'invite du guichet
	end
end

-- Anneau de l'encaissement à la main : se remplit en `seconds` (un client servi vient de partir). Les points
-- s'allument un à un (aucune boucle par image : un seul Tween sur une valeur) ; plein, l'anneau s'efface.
function RefonteHud.ServeRing(seconds: number)
	if serveRing == nil or seconds ~= seconds or seconds <= 0 then
		return
	end
	if serveTween then
		serveTween:Cancel()
	end
	local value = serveValue
	if value == nil then
		local created = Instance.new("NumberValue")
		created.Changed:Connect(function(progress: number)
			local lit = math.floor(progress * SERVE_DOTS + 1e-6)
			for index, dot in serveDots do
				dot.BackgroundColor3 = if index <= lit then K.GoldDeep else K.PaperShade
			end
			if progress >= 1 then
				serveRing.Visible = false
			end
		end)
		serveValue = created
		value = created
	end
	local number = value :: NumberValue
	number.Value = 0
	serveRing.Visible = true
	for _, dot in serveDots do
		dot.BackgroundColor3 = K.PaperShade
	end
	local tween = TweenService:Create(number, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Value = 1 })
	serveTween = tween
	tween:Play()
end

-- Secousse de l'invite (achat refusé : trop cher).
function RefonteHud.ShakePrompt()
	Feedback.Play("Refuse", { gui = WorldPrompt.Gui() or promptButton })
end

-- Message d'une ligne. Sans `options` : réponse à une action du joueur (achat, construction, refus) affichée sur-le-
-- champ (UI/Notices, `immediate`). Les informations passent par RefonteHud.Info.
function RefonteHud.Toast(text: string, options: Notices.ToastOptions?)
	Notices.Toast(text, options or { immediate = true })
end

-- Refus d'une action du joueur (famille Refus : contour Signal, icône « ! », 3,5 s au moins) : affiché sur-le-champ.
function RefonteHud.Refuse(text: string)
	Notices.Toast(text, { immediate = true, tone = "error" })
end

-- Information (arrivées, palier, boost terminé…) : attend son tour dans la file ; fusionnée avec la précédente de
-- même `key` ; abandonnée après `maxWait` s d'attente (nil : jamais). `kind` : famille (nil : selon la priorité) ;
-- durée selon la longueur du texte (NoticeRules.DurationFor).
function RefonteHud.Info(text: string, key: string, priority: number?, maxWait: number?, kind: Notices.Kind?)
	Notices.Toast(text, {
		key = key,
		priority = priority or Notices.Priority.Progress,
		maxWait = maxWait,
		kind = kind,
	})
end

-- Dernier prochain achat conseillé (même caché derrière une fenêtre) : carte 4 du carrousel (UI/Onboarding).
local lastNext: NextInfo? = nil
function RefonteHud.GetNext(): NextInfo?
	return if RefonteView.Phase() == "Awakening" then lastNext else nil
end

-- Prochain achat conseillé (guidage permanent), nil : caché.
function RefonteHud.SetNext(info: NextInfo?)
	if info ~= nil then
		lastNext = info
	end
	if info == nil or RefonteView.Phase() ~= "Awakening" then
		nextChip.Visible = false
		return
	end
	Icons.Set(nextIcon, info.icon)
	local cents = info.price
	if cents == nil then
		nextText.Text = info.name
	else
		local price = if cents <= 0 then S.Prompt.Offered else RefonteView.MoneyShort(cents)
		nextText.Text = `{info.name} · {price}`
	end
	nextText.TextColor3 = if info.ready then K.ForestInk else K.Ink
	nextChip.Visible = visible
end

-- Objectif affiché : celui du sommet (SetGoal, UI/SummitUi) passe devant celui de l'histoire (SetStoryGoal).
local function shownGoal(): GoalInfo?
	return goalInfo or storyGoal
end

local function applyGoal()
	if goalChip == nil then
		return
	end
	local info = shownGoal()
	if info then
		Icons.Set(goalIcon, info.icon)
		goalTitle.Text = info.title
		goalDetail.Text = info.detail
		goalDetail.TextColor3 = if info.ready then K.ForestInk else K.Ink
		goalFill.BackgroundColor3 = if info.ready then K.LevelFill else K.RepFill
		goalFill.Size = UDim2.fromScale(math.clamp(info.share, 0, 1), 1)
	end
	goalChip.Visible = info ~= nil and visible and not board.Visible
end

-- Ligne d'objectif long en haut au centre (grand chalet au sommet), nil : cachée. Jamais avec la planche du Réveil.
function RefonteHud.SetGoal(info: GoalInfo?)
	goalInfo = info
	applyGoal()
end

-- Lot U0-B (P3) : objectif de l'histoire sur la même ligne (« Pistes damées 1 / 3 » pendant la mission 7.2, UI/Refonte),
-- nil : rien. Le sommet passe devant ; aucune nouvelle place à l'écran.
function RefonteHud.SetStoryGoal(info: GoalInfo?)
	storyGoal = info
	applyGoal()
end

-- Fait respirer l'icône du cadeau tant qu'il est prêt (`on`), ou l'arrête (cadeau ouvert).
function RefonteHud.PulseGift(on: boolean)
	giftPulseWanted = on
	refreshGiftDot()
end

-- Coffres (2026-12-10) : la pastille de la Boutique ajoute les coffres en réserve (`count` ; coffres éteints : 0) ;
-- petit pop si `arrived` (un coffre vient d'entrer en réserve ; Feedback ne bouge rien avec « Réduire les mouvements »).
function RefonteHud.SetChests(on: boolean, count: number, arrived: boolean?)
	chestStock = if on and count == count then math.max(0, math.floor(count)) else 0
	refreshGiftDot()
	local entry = tiles.Gift
	if entry and on and arrived then
		Feedback.Play("HudPop", { gui = entry.button })
	end
end

function RefonteHud.SetDot(key: string, count: number)
	local entry = tiles[key]
	if entry then
		RefonteKit.SetDot(entry, count)
	end
end

-- Nouveau début (point 5 du 2026-12-11, docs/ui/NOUVEAU_DEBUT_INTERFACE.md §5) : un élément apparaît (on) ou reste
-- caché (off). Clés : médaillons de la colonne ("Journal", "Map", "Station", "Build"…) et "Reputation" (plaque du haut à
-- droite). `animate` : petit rebond depuis 60 % (Back Out, 0,35 s) et son d'ouverture ; « Réduire les mouvements » :
-- apparition directe, son seul. Paramètres n'est jamais caché.
function RefonteHud.SetRevealed(key: string, on: boolean, animate: boolean?)
	if key == "Settings" or revealed[key] == (if on then nil else false) then
		return
	end
	revealed[key] = if on then nil else false
	local gui: GuiObject? = nil
	if key == "Reputation" then
		if repPlate then
			repPlate.frame.Visible = on
			gui = repPlate.frame
		end
	else
		refreshBuildTile()
		local entry = medallions[key]
		gui = if entry then entry.button else nil
	end
	if not (on and animate and gui) then
		return
	end
	local target = gui :: GuiObject
	Feedback.Play("UiOpen", { gui = target })
	if Motion.IsCalm() then
		return
	end
	local scaler = target:FindFirstChild("MET_RevealScale") :: UIScale?
	if scaler == nil then
		scaler = make("UIScale", { Name = "MET_RevealScale", Scale = 1 }, target) :: UIScale
	end
	local current = scaler :: UIScale
	current.Scale = 0.6
	TweenService:Create(current, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	Feedback.Play("HudPop", { gui = target })
end

function RefonteHud.Introduce(key: string)
	local entry = tiles[key]
	if pinned[key] and entry then
		Feedback.Play("HudPop", { gui = entry.button })
		return
	end
	introduce(key)
end

-- Éléments fixes du HUD qu'un panneau flottant (BillboardGui) ne doit pas chevaucher : planche et prochain achat,
-- message, étoiles, niveau, colonnes d'icônes et étiquettes des boosts. Le bas de l'écran (solde, invite) n'en fait
-- pas partie : le panneau du bouton tout proche y passe sans gêner.
local function obstacles(): { GuiObject }
	local list: { GuiObject } = { board, nextChip, goalChip, toast.frame, starsFrame, levelFrame }
	if carnetReady then
		table.insert(list, moneyPlate.frame)
		local income = moneyPlate.frame:FindFirstChild("Income") -- DEC-162 / DEC-163 : gains par seconde (UI/IncomeLine)
		if income and income:IsA("GuiObject") then
			table.insert(list, income)
		end
	end
	for _, entry in tiles do
		table.insert(list, entry.button)
	end
	for _, entry in medallions do
		table.insert(list, entry.name) -- étiquette sous le médaillon (hors du cadre du bouton)
	end
	for _, label in boostLabels do
		table.insert(list, label)
	end
	if rushChip then
		table.insert(list, rushChip)
	end
	if earlyLabel then
		table.insert(list, earlyLabel)
	end
	return list
end

-- Vrai si le rectangle [minPoint, maxPoint] (pixels écran, repère de AbsolutePosition et de
-- Camera:WorldToScreenPoint) touche un élément fixe visible du HUD, agrandi de `margin` pixels.
function RefonteHud.Covers(minPoint: Vector2, maxPoint: Vector2, margin: number?): boolean
	local current = screen
	if current == nil or not visible or not current.gui.Enabled then
		return false
	end
	local pad = margin or 0
	for _, object in obstacles() do
		if object and object.Visible then
			local position, size = object.AbsolutePosition, object.AbsoluteSize
			if
				size.X > 0
				and size.Y > 0
				and maxPoint.X > position.X - pad
				and minPoint.X < position.X + size.X + pad
				and maxPoint.Y > position.Y - pad
				and minPoint.Y < position.Y + size.Y + pad
			then
				return true
			end
		end
	end
	return false
end

-- Bas de la bande du haut (pixels écran, repère de AbsolutePosition) : plaques du carnet et Paramètres (DEC-076),
-- plus la planche « Réveil de la station » et la place du prochain achat pendant le Réveil. nil si le HUD est caché
-- ou pas monté.
function RefonteHud.TopBandBottom(): number?
	local current = screen
	if current == nil or not visible then
		return nil
	end
	local bottom = carnetBottom()
	if board.Visible then
		-- La place du prochain achat compte même s'il est caché un instant (pas de carte qui saute).
		local reveil = math.max(
			board.AbsolutePosition.Y + board.AbsoluteSize.Y,
			nextChip.AbsolutePosition.Y + nextChip.AbsoluteSize.Y
		)
		bottom = if bottom then math.max(bottom, reveil) else reveil
	end
	return bottom
end

-- Place libre de la rangée du haut entre Paramètres (médaillon ET étiquette) et la plaque d'argent (pixels écran,
-- repère de AbsolutePosition) : bandeau « Sauvegarde en attente » (UI/SaveBanner, SAV-02, 2026-12-11). nil si le HUD
-- est caché, pas monté ou sans Paramètres.
function RefonteHud.TopRowSlot(): { left: number, right: number, top: number }?
	local current = screen
	local settings = medallions.Settings
	if current == nil or not visible or not carnetReady or settings == nil or not settings.button.Visible then
		return nil
	end
	local plate = moneyPlate.frame
	if not plate.Visible or plate.AbsoluteSize.X <= 0 then
		return nil
	end
	local left = settings.button.AbsolutePosition.X + settings.button.AbsoluteSize.X
	if settings.name.Visible and settings.name.AbsoluteSize.X > 0 then
		left = math.max(left, settings.name.AbsolutePosition.X + settings.name.AbsoluteSize.X)
	end
	return { left = left, right = plate.AbsolutePosition.X, top = plate.AbsolutePosition.Y }
end

-- Bord droit et bas des plaques Niveau et Réputation (cartouches compris ; pixels écran, repère de AbsolutePosition) :
-- bandeau des soirs (UI/EveningBadge, DEC-105, 2026-12-11) posé juste dessous, aligné à droite. nil si le HUD est
-- caché (fenêtre, cinématique), pas monté ou sans plaque visible.
-- Élément d'un autre écran dans le coin droit (lu à chaque placement) : les petites notifications passent dessous.
function RefonteHud.AddPhoneAvoid(read: () -> GuiObject?)
	table.insert(phoneAvoid, read)
end

function RefonteHud.RightPlatesBottom(): { right: number, bottom: number }?
	local current = screen
	if current == nil or not visible or not carnetReady or not current.gui.Enabled then
		return nil
	end
	local right, bottom = -math.huge, -math.huge
	for _, plate in { repPlate, levelPlate } do
		local frame = plate.frame
		if frame.Visible and frame.AbsoluteSize.X > 0 then
			right = math.max(right, frame.AbsolutePosition.X + frame.AbsoluteSize.X)
			bottom = math.max(bottom, frame.AbsolutePosition.Y + frame.AbsoluteSize.Y)
		end
	end
	if right == -math.huge then
		return nil
	end
	return { right = right, bottom = bottom }
end

-- Cadre du solde (cible des pièces qui volent, pop des gains).
function RefonteHud.BalanceGui(): GuiObject?
	return balanceFrame
end

function RefonteHud.TileGui(key: string): GuiObject?
	local entry = tiles[key]
	return if entry then entry.button else nil
end

-- Invite contextuelle du bas quand elle est à l'écran (HUD visible), sinon nil. Lecture seule : UI/EquipBar se place
-- au-dessus d'elle (barre d'objets, 2026-12-09, ajout du Lead Luau : À RELIRE par ui-ux).
function RefonteHud.PromptGui(): GuiObject?
	local current = screen
	if current == nil or not visible or not current.gui.Enabled or promptButton == nil or not promptButton.Visible then
		return nil
	end
	return promptButton
end

-- Vrai si le HUD est monté mais caché (cinématique, fenêtre, réglage) : UI/EquipBar se cache aussi (même ajout).
function RefonteHud.IsHidden(): boolean
	local current = screen
	return current ~= nil and (not visible or not current.gui.Enabled)
end

-- Gain du solde déjà montré par une volée (guichet, cadeau, bilan) : ni petite pièce, ni « +x € » une 2e fois.
function RefonteHud.Explain(cents: number)
	GainFx.Explain(cents)
end

-- Pièce(s) qui volent de `from` (pixels AbsolutePosition) vers le solde (UI/GainFx, règle n° 9 de l'audit des débuts,
-- 2026-12-12). Gros gain : volée de 3 à 6 pièces, « +x € », rebond ; son de pièce à l'arrivée (le geste a joué la
-- caisse), son de caisse si `register`. `small` : argent d'un employé (Léa) : `from` devient seulement le départ de la
-- prochaine petite pièce automatique, regroupée (au plus une toutes les 1,75 s, muette). Mouvements réduits : teinte
-- et chiffre seulement ; HUD caché (cinématique) : rien.
function RefonteHud.FlyCoin(from: Vector2, cents: number, small: boolean?, register: boolean?)
	if small then
		GainFx.TrickleFrom(from)
		return
	end
	GainFx.Burst(from, cents, { register = register == true })
end

-- Volée d'un gros gain (UI/GainFx) depuis `from` (nil : au-dessus du joueur). Options : register (son de caisse),
-- counted = false (argent déjà dans le solde avant : gains hors ligne), text = false (pas de « +x € »).
function RefonteHud.CoinBurst(from: Vector2?, cents: number, options: GainFx.BurstOptions?)
	GainFx.Burst(from, cents, options)
end

-- Départ par défaut des petites pièces automatiques (Refonte : guichet à l'écran) ; nil : au-dessus du joueur.
function RefonteHud.SetTrickleOrigin(provider: (() -> Vector2?)?)
	GainFx.SetTrickleOrigin(provider)
end

-- Départ de la prochaine petite pièce automatique (café ou buvette qui vient de vendre), pixels AbsolutePosition.
function RefonteHud.TrickleFrom(from: Vector2?)
	GainFx.TrickleFrom(from)
end

-- Lot G2 : achat payé (plaque au sol) : un billet quitte le solde et vole vers l'objet acheté (`to`, pixels écran
-- absolus) en rapetissant, pendant que le solde défile vers le bas (Motion.CountUp). Silencieux : son et vibration
-- restent ceux de Feedback « Purchase ». Mode calme, HUD caché ou objet hors de l'écran : rien (le « -x € » flotte
-- déjà sur l'objet).
function RefonteHud.SpendNote(to: Vector2, cents: number)
	local parent = root()
	if parent == nil or not visible or typeof(cents) ~= "number" or cents <= 0 or Motion.IsCalm() then
		return
	end
	local scale = (screen :: Components.ScaledScreen).scale.Scale
	local origin = parent.AbsolutePosition
	local balancePoint = balanceFrame.AbsolutePosition + Vector2.new(26, balanceFrame.AbsoluteSize.Y / 2)
	local start = Motion.ToLocal(balancePoint, origin, scale)
	local note = Icons.Make(parent, "MoneyCoin", { -- DEC-076 : même billet vert que la plaque d'argent
		Name = "SpentNote",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(start.X, start.Y),
		Size = UDim2.fromOffset(40, 40),
		ZIndex = 30,
	})
	Motion.FlyTo(note, start, Motion.ToLocal(to, origin, scale), {
		duration = 0.45,
		arc = 120,
		accelerate = false, -- part vite du solde, se pose en douceur sur l'objet
		shrink = 0.5,
		onArrive = function()
			note:Destroy()
		end,
	})
end

-- « +14 XP » qui monte sous le badge de niveau.
function RefonteHud.FloatXp(xp: number)
	if xp <= 0 or not levelFrame.Visible or handsOnLoop() then
		return
	end
	Feedback.Play("XpFloat", { gui = levelFrame, text = Strings.Fill(S.Hud.XpGain, { xp = xp }) })
end

-- Passage de niveau : badge qui saute, son LevelUp, « Niveau 5 ! +1 ❄ ».
function RefonteHud.LevelUp(level: number, points: number?)
	refreshLevel()
	lastLevel = math.max(lastLevel, level)
	if handsOnLoop() then
		return -- nouvelle boucle du début : aucune annonce de niveau ni de flocon
	end
	Feedback.Play("LevelUp", { gui = levelFrame })
	-- Niveaux enchaînés pendant qu'un autre message est à l'écran : un seul « Niveau 5 ! +4 ❄ » (dernier niveau,
	-- points cumulés).
	local function levelText(data: { level: number, points: number }): string
		return if data.points > 0
			then Strings.Fill(S.Hud.LevelUp, { level = data.level, points = data.points })
			else Strings.Fill(S.Hud.LevelUpPlain, { level = data.level })
	end
	local data = { level = level, points = if points and points > 0 then points else 0 }
	Notices.Toast(levelText(data), {
		key = "LevelUp",
		priority = Notices.Priority.Level,
		data = data,
		merge = function(old, incoming)
			local a = (old.data :: any).payload
			local b = (incoming.data :: any).payload
			if typeof(a) == "table" and typeof(b) == "table" then
				local merged = { level = math.max(a.level, b.level), points = a.points + b.points }
				old.data = incoming.data
				old.data.payload = merged
				old.text = levelText(merged)
			else
				old.text = incoming.text
				old.data = incoming.data
			end
		end,
	})
end

return RefonteHud
