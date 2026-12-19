--!strict
-- InputActions : définition déclarative des contextes, actions et liaisons de l'Input Action System (D6). Propriétaire : lead-luau-developer.
-- Lu par Client/Controllers/InputController, qui crée les instances au démarrage. docs/TechnicalArchitecture.md §7.
-- Jalon 3 : contextes Explore et Build (manette d'abord, puis clavier-souris ; tactile = boutons du HUD liés
-- par InputController.BindUIButton). Touches provisoires jusqu'à la skill d'interface (phase 2).
-- Jalon 5 : action Upgrade (Build) sur la croix haut / U.
-- Guide de prise en main (§8 sexies) : action ToggleAdvanced (Build) sur la croix bas / V : mode avancé (piste
-- point par point, téléski gare par gare) <-> mode simple (départ + arrivée, piste et téléski conseillés).
-- V (« vue avancée ») plutôt que M : même position en AZERTY et en QWERTY (docs/ui/HUD.md §3 point 7 ; KeyCode.M
-- est la touche « , » en AZERTY). À éviter pour la même raison : A, Q, Z, W, M.
-- Phase 2 (écran Paramètres) : action OpenSettings (contexte Explore) : clavier P (même place en AZERTY et
-- QWERTY ; Échap est réservé à Roblox), actif aussi en construction ; manette : croix bas, en EXPLORATION
-- seulement ; tactile : bouton engrenage du HUD (InputController.BindUIButton, repli MenuController.Toggle).
-- Options / Start (ButtonStart) est réservé : constaté en Studio le 2026-12-06, il ouvre le menu Roblox
-- (GuiService.MenuIsOpen) et n'arrive jamais au jeu. En construction, la croix bas est ToggleAdvanced : le
-- contexte Build (prioritaire, Sink) la garde, et MenuController ignore en plus OpenSettings venant de la manette
-- en construction ou quand l'écran est ouvert (la croix y sert à naviguer) : un appui ne déclenche jamais deux
-- actions.
--
-- Les touches sont données par NOM d'Enum.KeyCode (chaînes) et résolues à l'exécution sous pcall : un nom
-- absent de la version de Roblox (ex. "MouseLeftButton", "MouseWheel", à vérifier en Studio) désactive cette
-- seule liaison (avertissement), jamais tout le module. Les KeyCode clavier désignent la POSITION de la touche
-- (disposition QWERTY) : le HUD affiche la lettre de la disposition du joueur (UserInputService:GetStringForKeyCode).
-- Le pointeur (position de la souris ou du toucher) n'est pas une action : BuildController le LIT
-- (UserInputService:GetMouseLocation), sans liaison de gameplay ; la manette vise le centre de l'écran.
-- Phase 3 (cinématiques, D12) : contexte Cinematic (prioritaire, Sink), activé par CinematicController seulement pendant
-- une cinématique : action SkipCinematic (passer d'une touche) sur Croix ou Rond, Espace, Entrée ou clic gauche ;
-- tactile : bouton « Passer » de la cinématique (InputController.BindUIButton, repli CinematicController.Skip).
-- Phase 3, tranche B (dameuse, GDD v1.3 §10.2) : contexte Groomer (prioritaire, Sink), activé par GroomerController
-- seulement pendant un passage : GroomerThrottle (accélérateur maintenu : R2 ; Z / flèche haut au clavier, KeyCode W
-- = position de Z en AZERTY), GroomerSteer (stick gauche ; Q / D, flèches gauche / droite : décalage latéral visuel),
-- GroomerExit (Rond ; X ou Retour arrière). Tactile : boutons « Avancer » et « Quitter » de l'écran de conduite
-- (ui-ux, InputController.BindUIButton ; repli GroomerController.SetThrottle / RequestExit).
-- Départ « Damer la piste » (une pression) : action GroomerStart du contexte Explore (Carré ; E au clavier, même
-- place en AZERTY), prise en compte par GroomerController seulement près de SON garage (sinon ignorée) ; en
-- construction, le contexte Build (Sink) garde Carré (démolir) et E (pivoter). Tactile : bouton de l'ui-ux
-- (repli GroomerController.RequestStart).
-- Phase 3 (branchement des écrans de l'ui-ux, docs/ui/PHASE3_UI.md §6) :
-- - GroomerStart est accepté loin du garage dès que le garage existe (GDD v1.3 §10.2 : « depuis le garage ou le
--   panneau de la station, une pression ») ; sans garage, il reste ignoré.
-- - ToggleStationPanel (contexte Explore) : panneau de la station replié <-> complet ; manette croix haut (libre en
--   exploration ; en construction le contexte Build garde la croix haut pour Upgrade), clavier N (même place en
--   AZERTY et QWERTY ; Tab est pris par la liste des joueurs de Roblox). Tactile : toucher l'en-tête du panneau.
-- - Customize (contexte Build) : nuancier de l'objet visé ; manette R3 (clic du stick droit, libre), clavier C (même
--   place en AZERTY et QWERTY). Tactile : bouton « Couleurs » du HUD (repli UiController.Customize).
-- Phase 3, histoire et vestiges (docs/ui/PHASE3_UI_HISTOIRE.md §7 points 1 et 2) :
-- - ToggleJournal (contexte Explore) : journal de l'histoire (UiController -> UI/StoryJournal.Toggle) ; manette croix
--   gauche (libre en exploration ; en construction, le contexte Build la garde pour SelectPrev : journal en
--   exploration seulement, comme les Paramètres), clavier J (même place en AZERTY et QWERTY). Tactile : toucher la
--   ligne de mission du HUD (UI/StoryHud).
-- - Contexte Heritage (priorité 1 500, entre Explore et Build, Sink, inactif au départ) : activé par UiController
--   seulement quand UI/HeritagePrompt propose un vestige actionnable (TargetChanged). Action HeritageAction : manette
--   Carré, clavier E (mêmes touches que GroomerStart, que le Sink retient : un appui près d'un vestige ne lance pas
--   aussi la dameuse). Tactile : l'invite elle-même est un bouton.
-- Refonte, branchement de l'interface B3 (docs/ui/REFONTE_UI.md §14 point 1 et §15.2) :
-- - Contexte Interact (priorité 1 600 : au-dessus de Heritage, sous Build ; Sink ; inactif au départ) : activé par
--   UiController seulement quand UI/Refonte propose une invite (InteractTargetChanged : "Serve" | "Pad" |
--   "Upgrade"). Action Interact : manette Carré, clavier E (mêmes touches que HeritageAction et GroomerStart, que le
--   Sink retient : priorité tapis de service > bouton au sol > bâtiment > vestige > dameuse).
-- - ToggleRewards (contexte Explore) : cadeau du jour et boosts (UI/Refonte.ToggleRewards) ; manette croix droite
--   (libre en exploration ; en construction le contexte Build la garde pour SelectNext), clavier R (même place en
--   AZERTY et QWERTY ; en construction, R est le zoom du contexte Build, qui le garde).
-- - ToggleStationPanel ouvre « Ma station » (Arbre · Équipe · Tableau) quand UI/Refonte est monté (UiController).
-- Construction encadrée (B6, partie 4 ; docs/ui/REFONTE_UI.md §9 et §16.3 point 1) : contexte Tray (priorité 2 100 :
-- au-dessus de Build ; Sink ; inactif au départ), activé par GuidedBuildController seulement pendant le plateau
-- « Construire », le choix de l'emplacement et les tracés de piste (PAS pendant la pose de décor, qui garde le contexte
-- Build). Contexte distinct de Build (écart à §16.3 point 1, qui proposait de simplifier Build) : les actions de Build
-- restent branchées sur l'ancien BuildController (rotation, tracé point par point) et se déclencheraient aussi ;
-- Modify prend Carré (Remove dans Build) et F (zoom dans Build) sans conflit. Le Sink retient Triangle (ToggleBuild),
-- la croix (journal, cadeau) et Carré (Interact) pendant le menu.
--   TrayConfirm Croix / Entrée · TrayBack Rond / X, Retour arrière · TrayClose Triangle / B · TrayPrev / TrayNext croix
--   gauche / droite, flèches · TrayTabPrev / TrayTabNext L1 / R1, Q / E (onglets ; retirer / ajouter un virage en mode
--   Modifier) · TrayModify Carré / F (mode Modifier des tracés ; même place en AZERTY et QWERTY) · TrayStick stick gauche,
--   WASD (ZQSD en AZERTY) : cartes et emplacements (répétition), virage choisi en mode Modifier.
-- DEC-071 point 3 (lot U0-A) : plus de bouton pour courir (action Sprint L3 / Maj retirée ; course au stick poussé au
-- maximum ou au déplacement maintenu : Client/Controllers/MovementController). SpeedToggle (contexte Explore) : entrée
-- TEMPORAIRE de test de la vitesse ×2 du début (Client/Controllers/SpeedController), manette L1 (libre en exploration),
-- clavier G (même place en AZERTY et QWERTY), en attendant le bouton du HUD de l'ui-ux.
-- DEC-097 point 10 (liste v5, ECONOMIE_BOUTIQUE_V2 §16.5.6) : ThrowSnowball (contexte Explore) : lancer une boule de
-- neige (Client/Controllers/SnowballController), manette R1, clavier T ; tactile : bouton de l'ui-ux
-- (InputController.BindUIButton, repli SnowballController.Throw). Inactif tant que Config/Features.Snowballs est éteint.
-- DEC-097 point 12 (motoneige du joueur, Client/Controllers/SnowmobileController ; inactif tant que
-- Config/Features.Snowmobile est éteint : l'attribut SnowmobileReady reste faux) :
-- - SnowmobileSummon (contexte Explore) : prendre sa motoneige, ou monter derrière un ami tout proche dont la motoneige
--   a une place (capacité Passager) ; manette Rond (DEC-097 point 24 : L2 et R2 vont au sac), clavier H (même place
--   en AZERTY et QWERTY). Touches PROVISOIRES (l'ui-ux peut les déplacer : la croix est réservée au sac, point 18).
-- - Contexte Snowmobile (priorité 2 200 comme Groomer, Sink ; jamais actif en même temps que la dameuse), activé par
--   SnowmobileController seulement pendant une balade : SnowmobileThrottle (R2 ; Z / flèche haut), SnowmobileBrake
--   (L2 ; S / flèche bas : freine puis recule), SnowmobileSteer (stick gauche ; Q / D, flèches gauche / droite),
--   SnowmobileExit (Rond ; X ou Retour arrière), SnowmobileSeat (Triangle ; K : le conducteur ouvre ou ferme sa place
--   passager, DEC-097 point 27), SnowmobileAbility (Carré ; E : capacité de l'habillage, élan des flammes ou klaxon
--   de la chromée, 2026-12-11), SnowmobileSkins (croix haut ; L : écran des habillages, 2026-12-11 ; ignorée tant que
--   l'écran est ouvert : la croix y navigue). Tactile : boutons de l'ui-ux (repli SnowmobileController.SetTouch*,
--   ToggleSeat, RequestAbility, OpenSkins).
-- Collection v6, point 6 (sac, docs/ui/SAC_ET_REVELATION.md §1, mode Hold de UI/GadgetBagRules ; Controllers/
-- BagController ; inactif tant que Config/Features.Bag est éteint : l'attribut BagOn reste absent) :
-- - Contexte BagHold (priorité 1 100, sans Sink, inactif au départ ; activé par BagController quand le sac est proposé
--   en exploration) : BagModifier = L2 maintenu (libre en exploration ; la motoneige est sur Rond).
-- - Contexte Bag (priorité 1 700 : au-dessus d'Interact, sous Build ; Sink ; inactif au départ) : BagSlot1..4 = croix
--   haut, droite, bas, gauche ; BagSlot5 = R2 ; clavier 1 à 5. Activé par BagController seulement pendant que L2 est
--   maintenu (manette : la croix seule garde Ma station, Paramètres, Quêtes et Cadeaux) ou quand l'appareil n'est pas
--   une manette (clavier 1 à 5 directs). Les noms d'action sont uniques : une seule liaison par contexte pour 1..5.
--   Tactile : toucher la place (UI/GadgetBag). En construction, Build (Sink) garde L2 et R2 : pas de sac.
-- Barre d'objets équipables (demande du créateur, 2026-12-09 : « déséquiper le ski » ; Config/Equipment,
-- Controllers/EquipController, UI/EquipBar) : contexte Equip (priorité 1 050 : au-dessus d'Explore, SOUS le sac ; sans
-- Sink ; inactif au départ), activé par EquipController seulement quand la barre est proposée (au moins 2 objets : les
-- mains libres et les skis ; joueur libre dehors : ni menu, ni construction, ni cinématique, ni dameuse, ni motoneige).
-- - EquipNext : objet suivant (mains libres <-> skis), manette R2 : libre en exploration (aucune action d'Explore,
--   d'Heritage ni d'Interact ; GadgetBag.spec le vérifie). La croix seule est prise (Ma station, Paramètres, Quêtes,
--   Cadeaux), L1 (vitesse ×2), R1 (boules de neige), L3 (laissé libre, pas de bouton pour courir, Movement.spec),
--   Triangle, Carré, Rond et Croix aussi. L2 + R2 reste la 5e place du sac (contexte Bag, Sink, prioritaire, actif
--   seulement L2 maintenu). Pendant la dameuse et la motoneige, R2 accélère (contextes Sink prioritaires).
-- - EquipSlot1..6 : clavier 1 à 6 (même place en AZERTY et QWERTY ; les chiffres de la rangée du haut). Quand le sac
--   sera allumé (Config/Features.Bag), son contexte Bag (Sink, 1 700) garde 1 à 5 au clavier : les deux barres seront
--   à fusionner avant (ui-ux + Lead). Tactile et souris : toucher / cliquer la place (UI/EquipBar).

export type ContextName =
	"Explore"
	| "Heritage"
	| "Interact"
	| "Build"
	| "Tray"
	| "Cinematic"
	| "Groomer"
	| "Snowmobile"
	| "Debug"
	| "Admin"
	| "BagHold"
	| "Bag"
	| "Equip"
	| "Repair"
	| "Spotlight"
	| "SpotlightUi"
	| "Inspect"
	| "KidPass"
	| "KidPassView"
export type ActionName =
	"AdminMenu"
	| "AdminSpeed"
	| "AdminNight"
	| "AdminClose"
	| "AdminParty"
	| "AdminMission"
	| "AdminFilter"
	| "ToggleBuild"
	| "Confirm"
	| "Cancel"
	| "RotateLeft"
	| "RotateRight"
	| "SelectPrev"
	| "SelectNext"
	| "Remove"
	| "Upgrade"
	| "ToggleAdvanced"
	| "OpenSettings"
	| "CameraPan"
	| "CameraZoom"
	| "SkipCinematic"
	| "GroomerStart"
	| "GroomerThrottle"
	| "GroomerSteer"
	| "GroomerExit"
	| "ToggleStationPanel"
	| "Customize"
	| "ToggleJournal"
	| "HeritageAction"
	| "Interact"
	| "ToggleRewards"
	| "ToggleMap"
	| "ViewToggle"
	| "TrayConfirm"
	| "TrayBack"
	| "TrayClose"
	| "TrayPrev"
	| "TrayNext"
	| "TrayTabPrev"
	| "TrayTabNext"
	| "TrayModify"
	| "TrayStick"
	| "SpeedToggle"
	| "ThrowSnowball"
	| "SnowmobileSummon"
	| "SnowmobileThrottle"
	| "SnowmobileBrake"
	| "SnowmobileSteer"
	| "SnowmobileExit"
	| "SnowmobileSeat"
	| "SnowmobileAbility"
	| "SnowmobileSkins"
	| "BagModifier"
	| "BagSlot1"
	| "BagSlot2"
	| "BagSlot3"
	| "BagSlot4"
	| "BagSlot5"
	| "EquipNext"
	| "EquipSlot1"
	| "EquipSlot2"
	| "EquipSlot3"
	| "EquipSlot4"
	| "EquipSlot5"
	| "EquipSlot6"
	| "RepairHold"
	| "SpotlightSkip"
	| "SpotlightSkipKeys"
	| "SpotlightTileKey"
	| "Inspect"
	| "KidPassInspect"
	| "KidPassClose"
	| "DebugShowEconomy"
	| "DebugGreenMockup"
-- Noms des valeurs de Enum.InputActionType.
export type ActionType = "Bool" | "Direction1D" | "Direction2D" | "Direction3D" | "ViewportPosition"

-- Une liaison : soit `key` (touche, bouton ou stick), soit une composition up/down/left/right (Direction1D :
-- up/down ; Direction2D : les quatre). `device` sert à l'affichage des aides et aux tests.
export type BindingSpec = {
	device: "Gamepad" | "KeyboardMouse",
	key: string?,
	up: string?,
	down: string?,
	left: string?,
	right: string?,
}

export type ActionSpec = {
	name: ActionName,
	type: ActionType,
	bindings: { BindingSpec },
}

export type ContextSpec = {
	name: ContextName,
	priority: number, -- plus grand = prioritaire
	sink: boolean, -- bloque les entrées liées pour les contextes de priorité inférieure
	enabledAtStart: boolean,
	studioOnly: boolean, -- jamais créé hors Studio
	actions: { ActionSpec },
}

export type InputActionsConfig = {
	FolderName: string, -- dossier local au client sous ReplicatedStorage
	RemoveHoldSeconds: number, -- démolir = maintenir Remove (GDD §7 : Carré maintenu)
	Contexts: { ContextSpec },
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

local InputActions: InputActionsConfig = deepFreeze({
	FolderName = "Inputs",
	RemoveHoldSeconds = 0.6,
	Contexts = {
		{
			name = "Explore",
			priority = 1000,
			sink = false,
			enabledAtStart = false, -- activé par BuildController quand le profil est chargé
			studioOnly = false,
			actions = {
				{
					name = "ToggleBuild",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonY" }, -- Triangle
						{ device = "KeyboardMouse", key = "B" },
					},
				},
				{
					-- Phase 2 : ouvrir / fermer l'écran Paramètres (MenuController).
					name = "OpenSettings",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadDown" }, -- croix bas, exploration seulement (Options réservé)
						{ device = "KeyboardMouse", key = "P" },
					},
				},
				{
					-- Phase 3, tranche B : « Damer la piste » (GroomerController : partout dès que le garage existe).
					-- 2026-12-10 (test PS5 du créateur) : plus de liaison manette. Carré faisait sortir la dameuse la
					-- nuit, partout ; à la manette, le départ passe par « Ma station » > Tableau (bouton « Damer la
					-- piste ») ou par l'invite cliquable devant le garage (UI/GroomerScreen).
					name = "GroomerStart",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "E" },
					},
				},
				{
					-- Phase 3 : panneau de la station replié <-> complet (UiController -> UI/StationPanel.Toggle).
					name = "ToggleStationPanel",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadUp" }, -- croix haut, exploration seulement
						{ device = "KeyboardMouse", key = "N" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					-- Phase 3, histoire : journal (UiController -> UI/StoryJournal.Toggle), exploration seulement.
					name = "ToggleJournal",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadLeft" }, -- croix gauche (SelectPrev en construction)
						{ device = "KeyboardMouse", key = "J" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					-- Refonte : cadeau du jour et boosts (UiController -> UI/Refonte.ToggleRewards), exploration seulement.
					name = "ToggleRewards",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadRight" }, -- croix droite (SelectNext en construction)
						{ device = "KeyboardMouse", key = "R" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					-- 4e essai du créateur (2026-12-10) : la Carte (UI/MapBook) n'avait pas de touche. UiController ->
					-- UI/Refonte.ToggleMap ; exploration seulement (le contexte Build garde R3 pour Customize).
					name = "ToggleMap",
					type = "Bool",
					bindings = {
						-- DEC-179 (2026-12-14, créateur) : la Carte passe sur le pavé tactile (ButtonSelect sur PS5) ; R3 = vue.
						{ device = "Gamepad", key = "ButtonSelect" },
						{ device = "KeyboardMouse", key = "M" }, -- M en QWERTY (touche « , » en AZERTY)
						{ device = "KeyboardMouse", key = "Semicolon" }, -- touche M de l'AZERTY (position du « ; » QWERTY)
					},
				},
				{
					-- DEC-179 (2026-12-14, créateur) : vue 1re / 3e personne (UiController.toggleView), exploration
					-- seulement (le contexte Build garde R3 pour Customize). Clavier : la molette suffit.
					name = "ViewToggle",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR3" }, -- clic du stick droit
					},
				},
				{
					-- DEC-071 (lot U0-A) : entrée TEMPORAIRE de la vitesse ×2 du début (SpeedController -> EarlySpeedSet).
					name = "SpeedToggle",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonL1" },
						{ device = "KeyboardMouse", key = "G" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					-- DEC-097 point 10 (liste v5) : lancer une boule de neige (Controllers/SnowballController -> SnowballThrow).
					-- Sans effet tant que le serveur ne publie pas SnowballsOn (Config/Features.Snowballs éteint). R1 est
					-- libre en exploration ; en construction, le contexte Build (Sink) le garde pour RotateRight, donc
					-- aucun lancer en construction. T : même place en AZERTY et QWERTY.
					name = "ThrowSnowball",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR1" },
						{ device = "KeyboardMouse", key = "T" },
					},
				},
				{
					name = "SnowmobileSummon",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" }, -- Rond (DEC-097 point 24 : L2 et R2 vont au sac ; Rond sert aussi à descendre)
						{ device = "KeyboardMouse", key = "H" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					-- 2026-12-08 : mini menu admin (AdminController, compte du créateur seulement ; ignoré sinon).
					name = "AdminMenu",
					type = "Bool",
					bindings = {
						-- 2026-12-10 : plus de touche manette (R3 ouvre la Carte, L3 réservé, DEC-071) ; en attente d'un R3 maintenu.
						{ device = "KeyboardMouse", key = "F6" },
					},
				},
			},
		},
		{
			-- Collection v6, point 6 : L2 maintenu = sac déplié (BagController), exploration seulement.
			name = "BagHold",
			priority = 1100,
			sink = false,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "BagModifier",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonL2" },
					},
				},
			},
		},
		{
			-- 2026-12-09 (demande du créateur) : barre d'objets équipables (EquipController -> UI/EquipBar) : mains libres
			-- ou skis. Actif seulement quand la barre est proposée ; sous le sac (Bag, Sink) qui garde L2 + R2 et 1 à 5.
			name = "Equip",
			priority = 1050,
			sink = false,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "EquipNext",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR2" }, -- gâchette droite : objet suivant
					},
				},
				{
					name = "EquipSlot1",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "One" },
					},
				},
				{
					name = "EquipSlot2",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "Two" },
					},
				},
				{
					name = "EquipSlot3",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "Three" },
					},
				},
				{
					name = "EquipSlot4",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "Four" },
					},
				},
				{
					name = "EquipSlot5",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "Five" },
					},
				},
				{
					name = "EquipSlot6",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "Six" },
					},
				},
			},
		},
		{
			-- Collection v6, point 6 : places du sac (BagController -> UI/GadgetBag.UseSlot). Sink : L2 + croix n'ouvre
			-- pas aussi Ma station, les Paramètres, les Quêtes ou les Cadeaux.
			name = "Bag",
			priority = 1700,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "BagSlot1",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadUp" },
						{ device = "KeyboardMouse", key = "One" },
					},
				},
				{
					name = "BagSlot2",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadRight" },
						{ device = "KeyboardMouse", key = "Two" },
					},
				},
				{
					name = "BagSlot3",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadDown" },
						{ device = "KeyboardMouse", key = "Three" },
					},
				},
				{
					name = "BagSlot4",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadLeft" },
						{ device = "KeyboardMouse", key = "Four" },
					},
				},
				{
					name = "BagSlot5",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR2" }, -- 5e place (sac de guide équipé)
						{ device = "KeyboardMouse", key = "Five" },
					},
				},
			},
		},
		{
			-- Phase 3, vestiges d'Émile : actif seulement quand UI/HeritagePrompt propose un vestige (UiController).
			-- Sink : Carré / E ne lancent pas aussi GroomerStart (contexte Explore, même touches).
			name = "Heritage",
			priority = 1500,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "HeritageAction",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré
						{ device = "KeyboardMouse", key = "E" }, -- même place en AZERTY et QWERTY
					},
				},
			},
		},
		{
			-- Refonte : actif seulement quand UI/Refonte propose une invite (UiController, InteractTargetChanged).
			-- Sink : Carré / E ne déclenchent ni HeritageAction (1 500) ni GroomerStart (Explore).
			name = "Interact",
			priority = 1600,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "Interact",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré
						{ device = "KeyboardMouse", key = "E" }, -- même place en AZERTY et QWERTY
					},
				},
			},
		},
		{
			-- U1 (DEC-110, point-techniques-debut §1 et §5) : « Inspecter » la clé de Steve ou un secret du départ
			-- (Controllers/StartKitController). Actif SEULEMENT quand l'invite est à l'écran (trouvaille à moins de 8 studs,
			-- joueur libre) ET qu'aucune invite d'Interact (plaque, guichet) ni de vestige (Heritage) n'est active : le
			-- contrôleur ne l'allume pas sinon. Priorité 1 550 : entre Heritage (1 500) et Interact (1 600), Sink : Carré / E
			-- ne lancent ni le vestige ni la dameuse. Pendant le gros plan, un 2e appui le passe. Tactile : l'invite elle-même.
			name = "Inspect",
			priority = 1550,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "Inspect",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré
						{ device = "KeyboardMouse", key = "E" }, -- même place en AZERTY et QWERTY
					},
				},
			},
		},
		{
			-- Monde vivant 2 (2026-12-10, Controllers/KidPassController) : « Voir son forfait » quand l'enfant le montre.
			-- Actif SEULEMENT quand son invite est la seule montrée (ou la petite vue du forfait ouverte) : aucune invite
			-- d'Interact ni de vestige à l'écran (UI/WorldPrompt), aucune invite « Inspecter » ni de skis ; le contrôleur
			-- ne l'allume pas sinon. Play du 2026-12-10 : à 1 520, un contexte Interact allumé SANS invite visible
			-- prenait Carré / E (et coupait l'invite de l'enfant) ; priorité 1 650 (au-dessus d'Interact 1 600, sous le
			-- sac 1 700) : quand l'invite de l'enfant est la seule à l'écran, c'est elle que Carré / E déclenche. Sink.
			-- 2e appui : ferme la vue. Tactile : l'invite et la vue elles-mêmes.
			name = "KidPass",
			priority = 1650,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "KidPassInspect",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré
						{ device = "KeyboardMouse", key = "E" }, -- même place en AZERTY et QWERTY
					},
				},
			},
		},
		{
			-- Finitions du 2026-12-11 (proposition QA de ui-ux) : fermer la vue du forfait (UI/KidPassView). Actif
			-- SEULEMENT pendant que la vue est ouverte (Controllers/KidPassController) ; contexte à part pour que Rond reste
			-- libre pendant l'invite (la motoneige vient toujours). Sink, priorité 1 660 (juste au-dessus de KidPass 1 650,
			-- sous le sac 1 700) : Rond ferme la carte sans faire venir la motoneige, sans dépendre de la sélection
			-- d'interface. Clavier : Retour arrière (Échap est réservé par Roblox). Tactile : la carte, le voile.
			name = "KidPassView",
			priority = 1660,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "KidPassClose",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" }, -- Rond
						{ device = "Gamepad", key = "ButtonA" }, -- Croix (spec : Croix ferme aussi ; pas de saut)
						{ device = "KeyboardMouse", key = "Backspace" },
					},
				},
			},
		},
		{
			-- U1 (DEC-110 technique 1) : réparation jouée du téléski de Steve (Controllers/HeritageBoltController). Actif
			-- SEULEMENT quand le grand bouton « Maintiens pour réparer » est à l'écran (réparation en attente, joueur libre,
			-- près de la gare aval). Sink et priorité 1 800 (au-dessus du sac 1 700, d'Interact 1 600 et de la barre
			-- d'objets 1 050) : R2 serre le boulon et ne change PAS d'objet (EquipNext) ni de place du sac ; F ne déclenche
			-- rien d'autre. Sous Build (2 000) : jamais actif en construction (le contrôleur le coupe). Souris et tactile :
			-- maintenir le bouton lui-même (UI/RepairButton).
			name = "Repair",
			priority = 1800,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "RepairHold",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR2" }, -- R2 maintenu (vibration qui monte)
						{ device = "KeyboardMouse", key = "F" }, -- même place en AZERTY et QWERTY
					},
				},
			},
		},
		{
			-- U1 (DEC-108, projecteur) : aide à l'écran (UI/Spotlight, Controllers/SpotlightController). Actif SEULEMENT
			-- pendant qu'une aide est montrée. Passer d'UN appui (DEC-156 point 5, PLAN_AIDES §7.0, 2026-12-11) : Croix à
			-- la manette, Espace ou Entrée au clavier (Échap est réservé par Roblox), bouton « Compris » au tactile et à la
			-- souris. Sink, priorité 2 400 (sous la cinématique 2 500) : Croix ne fait PAS sauter et Espace non plus
			-- pendant l'aide (même principe que la cinématique et la vue du forfait).
			name = "Spotlight",
			priority = 2400,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "SpotlightSkip",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonA" }, -- Croix
						{ device = "KeyboardMouse", key = "Space" },
						{ device = "KeyboardMouse", key = "Return" },
					},
				},
			},
		},
		{
			-- 2026-12-11 (PLAN_AIDES §7.0) : aide d'INTERFACE sur un bouton (écran grisé, trou autour du bouton). À la
			-- manette, la sélection est tenue sur le bouton éclairé : Croix l'active (un seul appui fait l'action et ferme
			-- l'aide), donc Croix n'est PAS pris ici. Clavier : Espace ou Entrée passent ; souris : clic dans le trou =
			-- l'action, clic sur le voile = passer. Sink, juste sous « Spotlight ».
			name = "SpotlightUi",
			priority = 2390,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "SpotlightSkipKeys",
					type = "Bool",
					bindings = {
						{ device = "KeyboardMouse", key = "Space" },
						{ device = "KeyboardMouse", key = "Return" },
					},
				},
				{
					-- 2026-12-13 (tests du 12/12, « seule la Croix marche ») : bouton du HUD présenté (HintTile*). AUCUNE
					-- liaison fixe : Controllers/SpotlightController lie à l'affichage la touche dessinée, Croix et la
					-- lettre du clavier (Utilities/SpotlightRules.TileKeyNames, InputController.SetRuntimeKeys) et les
					-- retire à la fermeture ; l'appui fait l'action du bouton (ToggleMap, ToggleJournal…).
					name = "SpotlightTileKey",
					type = "Bool",
					bindings = {},
				},
			},
		},
		{
			name = "Build",
			priority = 2000,
			sink = true, -- bloque saut (Croix) et déplacement du personnage pendant la construction
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "Confirm",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonA" }, -- Croix
						{ device = "KeyboardMouse", key = "MouseLeftButton" }, -- à vérifier en Studio
						{ device = "KeyboardMouse", key = "Return" },
					},
				},
				{
					name = "Cancel",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" }, -- Rond
						{ device = "KeyboardMouse", key = "X" },
					},
				},
				{
					name = "RotateLeft",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonL1" },
						{ device = "KeyboardMouse", key = "Q" }, -- « A » en AZERTY
					},
				},
				{
					name = "RotateRight",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR1" },
						{ device = "KeyboardMouse", key = "E" },
					},
				},
				{
					name = "SelectPrev",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadLeft" },
						{ device = "KeyboardMouse", key = "Left" },
					},
				},
				{
					name = "SelectNext",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadRight" },
						{ device = "KeyboardMouse", key = "Right" },
					},
				},
				{
					name = "Remove",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré (maintenu)
						{ device = "KeyboardMouse", key = "Delete" },
						{ device = "KeyboardMouse", key = "Backspace" },
					},
				},
				{
					-- Jalon 5 : améliorer l'objet survolé (location, café, téléski) au niveau suivant.
					name = "Upgrade",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadUp" }, -- Triangle reste « quitter la construction »
						{ device = "KeyboardMouse", key = "U" },
					},
				},
				{
					-- Guide de prise en main : mode avancé (points un par un) <-> mode simple (tracé calculé).
					name = "ToggleAdvanced",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadDown" },
						{ device = "KeyboardMouse", key = "V" }, -- même touche en AZERTY et QWERTY
					},
				},
				{
					-- Phase 3 : nuancier de l'objet visé (UiController -> UI/PaletteScreen.Open).
					name = "Customize",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR3" }, -- clic du stick droit
						{ device = "KeyboardMouse", key = "C" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					name = "CameraPan",
					type = "Direction2D",
					bindings = {
						{ device = "Gamepad", key = "Thumbstick1" },
						{ device = "KeyboardMouse", up = "W", down = "S", left = "A", right = "D" }, -- ZQSD en AZERTY
					},
				},
				{
					name = "CameraZoom",
					type = "Direction1D",
					bindings = {
						{ device = "Gamepad", up = "ButtonR2", down = "ButtonL2" },
						{ device = "KeyboardMouse", up = "R", down = "F" },
						{ device = "KeyboardMouse", key = "MouseWheel" }, -- à vérifier en Studio
					},
				},
			},
		},
		{
			-- B6, partie 4 : plateau « Construire », choix de l'emplacement, tracés de piste (GuidedBuildController).
			name = "Tray",
			priority = 2100,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "TrayConfirm",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonA" }, -- Croix
						{ device = "KeyboardMouse", key = "Return" },
					},
				},
				{
					name = "TrayBack",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" }, -- Rond
						{ device = "KeyboardMouse", key = "X" },
						{ device = "KeyboardMouse", key = "Backspace" },
					},
				},
				{
					name = "TrayClose",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonY" }, -- Triangle
						{ device = "KeyboardMouse", key = "B" },
					},
				},
				{
					name = "TrayPrev",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadLeft" },
						{ device = "KeyboardMouse", key = "Left" },
					},
				},
				{
					name = "TrayNext",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadRight" },
						{ device = "KeyboardMouse", key = "Right" },
					},
				},
				{
					name = "TrayTabPrev",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonL1" },
						{ device = "KeyboardMouse", key = "Q" }, -- « A » en AZERTY (comme RotateLeft)
					},
				},
				{
					name = "TrayTabNext",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR1" },
						{ device = "KeyboardMouse", key = "E" },
					},
				},
				{
					name = "TrayModify",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré
						{ device = "KeyboardMouse", key = "F" }, -- même place en AZERTY et QWERTY
					},
				},
				{
					name = "TrayStick",
					type = "Direction2D",
					bindings = {
						{ device = "Gamepad", key = "Thumbstick1" },
						{ device = "KeyboardMouse", up = "W", down = "S", left = "A", right = "D" }, -- ZQSD en AZERTY
					},
				},
			},
		},
		{
			-- Phase 3 : pendant une cinématique seulement (CinematicController). Sink : Croix, Espace, Entrée et clic ne
			-- vont ni à la construction ni au personnage (figé de toute façon).
			name = "Cinematic",
			priority = 2500,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "SkipCinematic",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonA" }, -- Croix
						{ device = "Gamepad", key = "ButtonB" }, -- Rond
						{ device = "KeyboardMouse", key = "Space" },
						{ device = "KeyboardMouse", key = "Return" },
						{ device = "KeyboardMouse", key = "MouseLeftButton" }, -- à vérifier en Studio
					},
				},
			},
		},
		{
			-- Phase 3, tranche B : pendant un passage de la dameuse seulement (GroomerController). Sink : l'accélérateur et
			-- la sortie ne vont ni à la construction ni au personnage (assis et ancré dans la cabine par le serveur).
			name = "Groomer",
			priority = 2200,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "GroomerThrottle",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR2" },
						{ device = "KeyboardMouse", key = "W" }, -- Z en AZERTY
						{ device = "KeyboardMouse", key = "Up" },
					},
				},
				{
					name = "GroomerSteer",
					type = "Direction2D",
					bindings = {
						{ device = "Gamepad", key = "Thumbstick1" },
						{ device = "KeyboardMouse", left = "A", right = "D" }, -- Q / D en AZERTY
						{ device = "KeyboardMouse", left = "Left", right = "Right" },
					},
				},
				{
					name = "GroomerExit",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" }, -- Rond
						{ device = "KeyboardMouse", key = "X" },
						{ device = "KeyboardMouse", key = "Backspace" },
					},
				},
			},
		},
		{
			-- DEC-097 point 12 : pendant une balade en motoneige seulement (SnowmobileController). Sink : gâchettes, stick
			-- et sortie ne vont ni au personnage (assis et ancré par le serveur) ni à la construction.
			name = "Snowmobile",
			priority = 2200,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "SnowmobileThrottle",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR2" },
						{ device = "KeyboardMouse", key = "W" }, -- Z en AZERTY
						{ device = "KeyboardMouse", key = "Up" },
					},
				},
				{
					name = "SnowmobileBrake",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonL2" },
						{ device = "KeyboardMouse", key = "S" },
						{ device = "KeyboardMouse", key = "Down" },
					},
				},
				{
					name = "SnowmobileSteer",
					type = "Direction2D",
					bindings = {
						{ device = "Gamepad", key = "Thumbstick1" },
						{ device = "KeyboardMouse", left = "A", right = "D" }, -- Q / D en AZERTY
						{ device = "KeyboardMouse", left = "Left", right = "Right" },
					},
				},
				{
					name = "SnowmobileExit",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" }, -- Rond
						{ device = "KeyboardMouse", key = "X" },
						{ device = "KeyboardMouse", key = "Backspace" },
					},
				},
				{
					-- DEC-097 point 27 : le conducteur ouvre ou ferme sa place passager (sans effet pour un passager).
					name = "SnowmobileSeat",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonY" }, -- Triangle
						{ device = "KeyboardMouse", key = "K" }, -- libre partout (P ouvre les Paramètres)
					},
				},
				{
					-- 2026-12-11 (exception du créateur à DEC-161) : capacité de l'habillage (élan, klaxon d'appel) ; le
					-- serveur décide (SnowmobileAbility). Carré / E : la touche « action » des autres contextes, que
					-- celui-ci (Sink, au-dessus d'Interact, Build et Tray) garde pendant la balade.
					name = "SnowmobileAbility",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" }, -- Carré
						{ device = "KeyboardMouse", key = "E" },
					},
				},
				{
					-- 2026-12-11 : écran des habillages de la motoneige (UI/SnowmobileUi), depuis l'écran de conduite.
					-- Croix haut (Ma station, en exploration, reste à pied) ; L : libre partout, même place en AZERTY.
					name = "SnowmobileSkins",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "DPadUp" },
						{ device = "KeyboardMouse", key = "L" },
					},
				},
			},
		},
		{
			-- 2026-12-08 : menu admin ouvert (AdminController) : Carré vitesse x2, Triangle nuit / jour, Rond ou R3 ferme.
			name = "Admin",
			priority = 3500,
			sink = true,
			enabledAtStart = false,
			studioOnly = false,
			actions = {
				{
					name = "AdminSpeed",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonX" },
						{ device = "KeyboardMouse", key = "One" },
					},
				},
				{
					name = "AdminNight",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonY" },
						{ device = "KeyboardMouse", key = "Two" },
					},
				},
				{
					name = "AdminParty",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonA" },
						{ device = "KeyboardMouse", key = "Three" },
					},
				},
				{
					name = "AdminMission",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonL1" },
						{ device = "KeyboardMouse", key = "Four" },
					},
				},
				{
					-- DEC-104 : filtre d'image suivant (ImageGradeController, affichage local seulement).
					name = "AdminFilter",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonR1" },
						{ device = "KeyboardMouse", key = "Five" },
					},
				},
				{
					name = "AdminClose",
					type = "Bool",
					bindings = {
						{ device = "Gamepad", key = "ButtonB" },
						{ device = "KeyboardMouse", key = "F6" },
					},
				},
			},
		},
		{
			name = "Debug",
			priority = 3000,
			sink = false,
			enabledAtStart = true,
			studioOnly = true,
			actions = {
				{
					name = "DebugShowEconomy",
					type = "Bool",
					bindings = { { device = "KeyboardMouse", key = "F7" } },
				},
				{ -- Studio : maquette grise du palier vert (Controllers/GreenMockupController)
					name = "DebugGreenMockup",
					type = "Bool",
					bindings = { { device = "KeyboardMouse", key = "F4" } },
				},
			},
		},
	},
} :: InputActionsConfig)

return InputActions
