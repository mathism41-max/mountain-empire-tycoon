--!strict
-- PadGuide : boutons d'achat au sol (« plaques d'Émile ») et guidage par la Lueur (empreintes, chevron, flèche au bord de l'écran, prochain achat). Propriétaire : ui-ux.
-- Spécification : docs/ui/REFONTE_UI.md §5 et §6 (maquettes b et b bis) ; DEC-040, DEC-041 ; retour du créateur du
-- 2026-12-07 (guidage permanent et évident dès la 1re seconde). Contrats : ClientContract.PadAttributes (Model
-- Station/Pad_<PadId>), PlayerAttributes (Cents, IncomePerMinute, Phase, PadsVisible), Types/Refonte (PadClientState).
-- Règles :
-- - Affichage et intention seulement : l'état « trop cher / disponible », le remplissage et « encore 18 s » sont
--   calculés ici pour l'affichage ; l'achat n'envoie que l'identifiant (PadBuy) par le rappel `send` de Refonte. Le
--   serveur revérifie tout (portée, prix, ordre).
-- - Achat en marchant : ≤ 50 € immédiat ; au-delà, rester HoldSeconds (0,5 s) sur le bouton (anneau Lanterne). Une
--   seule tentative par passage sur le bouton (il faut en ressortir). Carré face au bouton (Refonte.Interact) : immédiat.
--   Correctif du 2026-12-07 (achats en chaîne : le bouton suivant apparaît sous les pieds) : après TOUTE tentative,
--   il faut quitter la zone (aucune plaque sous les pieds et loin de l'endroit acheté) pour racheter en marchant, et
--   relâcher Carré / E pour racheter à la touche (PadRules.NewArming / UpdateArming / Disarm). Le serveur ignore en
--   plus un 2e achat à moins de 0,4 s (PadService).
-- - Guidage (UI/GuideTargetRules, test PS5 du 2026-12-12) : cible = bouton PAYABLE (chantier d'abord) ou guichet où
--   un client attend sans personne pour le servir ; gardée tant qu'elle reste valide ; jamais un bouton trop cher ;
--   tracé tout droit. Recalcul 2 fois par
--   seconde ; boucle à 10 Hz (maintien, flèche de bord) ; aucune boucle par image.
-- - Test PS5 des 2 joueurs (2026-12-11, Lead Luau, À RELIRE par ui-ux) : chemin de pas CONTINU jusqu'à la cible
--   (Utilities/GuideTrailRules, Config/GuideUi.Trail) : pas numérotés depuis la cible (immobiles quand le joueur marche),
--   fondu d'entrée et de sortie au lieu d'un saut, levés au-dessus du relief rendu du Terrain, vague lumineuse vers la
--   cible (sauf « Réduire les mouvements »), pool de TrailMax empreintes réutilisées (stepTrail, 10 Hz). Panneaux de
--   prix -30 % (Config/GuideUi.PadCard). Plaque à acheter la plus proche exposée (NearestBuyDistance) : « Améliorer »
--   lui cède la place.
-- - Caché pendant une fenêtre, une cinématique, la construction ou la conduite (deps.isBlocked). Mouvements réduits :
--   chevron fixe, pièces sans animation.
-- - Rien n'existe (attributs ou boutons absents, serveur B2 pas branché) : rien n'est affiché, aucune erreur.
-- Passe PS5 du Lead (2026-12-07, relecture ui-ux constats 10, 11, 12 ; modèles P5 de l'Art, DEC-050) :
-- - « Sur la plaque » = CARRÉ dans le repère de la plaque : |x| et |z| ≤ demi-côté + 1 stud (PadRules.InSquare ;
--   demi-côté 3 ou 4 lu dans l'attribut PadSize), au lieu d'un cercle de 5 studs. Même test pour le réarmement.
-- - Anneau `_Ring` de la plaque de l'Art coloré LOCALEMENT selon l'état (PadRules.RingLook) : vert Sapin #6EE09A
--   qui respire (1 Tween par plaque) si abordable, Or faible si trop cher, Lanterne pendant le maintien, masqué si
--   verrouillé ; bois et lanterne (une PointLight par plaque) suivent. Repli greybox : rien à colorer.
-- - Empreintes MET_Pad_Footprint_A et flèche MET_Pad_GuideArrow_A (dernier pas avant la plaque) ; repli : pièces Neon.
-- - Panneaux flottants mis à l'échelle de l'écran (Components.worldScale : hauteur / 720 × Taille d'interface).
-- - Invite au-dessus de l'objet (ui-ux, 2026-12-10, docs/ui/SOUS_TITRES_ET_INVITES.md §2) : un panneau de prix qui
--   toucherait l'invite flottante « [Carré] Acheter · 20 € » (UI/WorldPrompt.Covers) est caché, comme derrière le HUD.
-- - Bouton suivant apparu sous les pieds (marche désarmée) : statut « Carré ou fais un pas ».
-- Retour PS5 du créateur (2026-12-07, photos de la télé) :
-- - Un panneau de prix (« 5 € +1 », « Luge en bois · Bientôt ») qui tomberait derrière un élément fixe du HUD
--   (planche du haut, prochain achat, étoiles, niveau, colonnes d'icônes) est caché tant qu'il y serait
--   (RefonteHud.Covers, 10 Hz, avec hystérésis de 12 px) : il réapparaît dès que le joueur s'approche ou tourne la
--   caméra. Le prochain achat reste écrit sous la planche. Taille, hauteur et portée des panneaux inchangées (lisibles
--   depuis le canapé).
-- - Flèche de bord : bornée hors des colonnes du HUD (icônes à gauche, boosts à droite), sous la planche et le prochain
--   achat, au-dessus du solde et des skieurs (marges de UI/RefonteHud via Utilities/HudLayout).
-- Grand chalet (DEC-059, lot 2, 2026-12-07) : une plaque du sommet n'est JAMAIS choisie comme cible du guidage
-- (empreintes, chevron, flèche de bord, prochain achat) quand SummitController.GuideAllows(id, position) est faux
-- (rien avant la découverte, rien depuis la vallée : secret, D9). Sans contrôleur : jamais guidée. Icône « Chalet ».
-- Plaques d'apparence : « +4 beauté » dans la ligne d'état quand la plaque est prête (le nom reste court). Relecture
-- QA M4 (attributs LookPlace / LookOpensTier de la plaque) : « +4 beauté → Superbe » ou « Look seulement », prête OU
-- trop chère (comme le village) ; sinon (palier qui ne bouge pas encore, serveur sans ces attributs) comme avant.
-- Village (DEC-062, revue QA A3, 2026-12-08) : plaque « Village_<n>_<A|B> » = nom court (« Gare : quai »), prix, et
-- l'effet en clair dans la ligne d'état (« +5 % clients » ; poste de secours : effet réel du moment), prête OU trop
-- chère (la barre dorée montre l'épargne) ; icône par bâtiment (UI/VillageText). « Montrer » (onglet Village) :
-- PadGuide.Focus(padId, secondes, repli) guide vers CETTE plaque (empreintes, chevron, flèche de bord) même hors du
-- Réveil, jusqu'à 3 m de la plaque, son achat, sa disparition ou la fin du délai.
-- Lotissements (DEC-068) : « Village_Lot<n> » = nom du lotissement (« Les Mélèzes »), prix et « +0,5 % de clients »
-- dans la ligne d'état ; icône des chalets d'hôtes ; listée par l'onglet « Guide » comme toute plaque répliquée.
-- Niveaux des commerces (DEC-087) : « Village_N<n> » = nom court (« Café : terrasse »), prix, « 30 sur 100 · 2,50 € »
-- (UI/VillageLevelText) ; grise : « 15 000 clients » ; icône du commerce ; refus « Locked » : le N-ième client à atteindre.
-- Carnet d'Émile (ui-ux, 2026-12-09, DEC-076, STYLE_CARNET_EMILE §7.1 n° 3) : panneau de prix en papier opaque, contour
-- d'état (vert sapin = prête, or foncé = maintien, laiton = trop chère, gris verrou = verrouillée : toujours avec le
-- mot de la ligne d'état et le cadenas), prix à l'encre (prête : sur vert clair), barre sur rail de papier ; flèche de
-- bord en médaillon de cuir cerclé de laiton à cœur de papier, flèche or foncé ; chevron or cerclé de cuir. Les pas au
-- sol ne changent pas.
-- Argent par seconde (DEC-163, 2026-12-12) : sous le prix, « +0,5 €/s » à l'encre verte (gains verts, DEC-112), deux
-- lignes serrées (prix 32, gain 22, nom et état 18 : même cadre 240 × 96). Valeur : EconomyNewStart.PadIncomePerSecond
-- [id] (unités par seconde, contrat avec l'agent économie), seulement quand le nouveau début est allumé. Table absente,
-- entrée absente ou nulle : pas de ligne de gain, mise en page d'avant (prix seul). Plaque verrouillée : gain en gris.
-- DEC-165 (2026-12-12) : la plaque de débit du téléski (TBar1, au sol devant la gare aval) dit « Téléski +25 % ».
-- DEC-172 / DEC-173 (lot 5, docs/ui/HUD.md §14.6) : drapeau Features.MultiplicativeBuys allumé ET carnet reçu, une
-- plaque dont l'achat multiplie la recette (V1, grand chalet, après-chalet, village, lotissements, niveaux des commerces :
-- UI/MultDisplayRules.KeyForPad) dit « +X €/s · +x % » sous son prix, dans la ligne verte du gain (mise en page serrée,
-- comme DEC-163). Gain = € par seconde affichés (× MultFactor) × m, arrondi vers le bas. Les « encore 18 s » comptent
-- aussi le facteur (RefonteView.Income). Drapeau éteint ou avant le carnet : panneau d'avant (PadIncomePerSecond).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local EconomyNewStart = require(Shared:WaitForChild("Config"):WaitForChild("EconomyNewStart"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))
local InputActions = require(Shared:WaitForChild("Config"):WaitForChild("InputActions"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local GuideTrailRules = require(Shared:WaitForChild("Utilities"):WaitForChild("GuideTrailRules"))
local GuideUi = require(Shared:WaitForChild("Config"):WaitForChild("GuideUi"))
local HudLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("HudLayout"))
local PadModels = require(Shared:WaitForChild("Utilities"):WaitForChild("PadModels"))
local PadRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PadRules"))
local NewStartLayout = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartLayout"))
local NewStartProgression = require(Shared:WaitForChild("Utilities"):WaitForChild("NewStartProgression"))
local MultPrices = require(Shared:WaitForChild("Utilities"):WaitForChild("MultPrices"))
local PlazaLoopRules = require(Shared:WaitForChild("Utilities"):WaitForChild("PlazaLoopRules"))
local World = require(Shared:WaitForChild("Config"):WaitForChild("World"))
local SummitRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SummitRules"))

local BeautyTierRules = require(script.Parent:WaitForChild("BeautyTierRules"))
local CarnetTheme = require(script.Parent:WaitForChild("CarnetTheme"))
local CloseLabelRules = require(script.Parent:WaitForChild("CloseLabelRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GuideTargetRules = require(script.Parent:WaitForChild("GuideTargetRules"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local IncomeLineRules = require(script.Parent:WaitForChild("IncomeLineRules"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))
local PadBurst = require(script.Parent:WaitForChild("PadBurst"))
local RefonteKit = require(script.Parent:WaitForChild("RefonteKit"))
local RefonteView = require(script.Parent:WaitForChild("RefonteView"))
local Spotlight = require(script.Parent:WaitForChild("Spotlight"))
local StationView = require(script.Parent:WaitForChild("StationView"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local SubtitleBar = require(script.Parent:WaitForChild("SubtitleBar"))
local WorldPrompt = require(script.Parent:WaitForChild("WorldPrompt"))
local Theme = require(script.Parent:WaitForChild("Theme"))
local VillageLevelText = require(script.Parent:WaitForChild("VillageLevelText"))
local VillageText = require(script.Parent:WaitForChild("VillageText"))
local UpgradeHintRules = require(script.Parent:WaitForChild("UpgradeHintRules"))

local K = CarnetTheme.Colors
local S = Strings.Refonte
local ATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local make = Components.make

local TICK = 0.1 -- s : maintien, flèche de bord
local GUIDE_EVERY = 5 -- ticks : recalcul du guidage (2 fois par seconde)
local PAD_HEIGHT = 8 -- studs : écart vertical toléré
local OFFER_RADIUS = 14 -- studs : invite « [Carré] Acheter » face au bouton
local CARD_MAX_DISTANCE = 100 -- studs : panneau visible jusqu'à 40 m (REFONTE §6)
local CARD_SIZE = Vector2.new(240, 96) -- pixels de référence 720 (mis à l'échelle de l'écran)
-- 4e essai du créateur (PS5, 2026-12-10) : « diminuer un petit peu la taille des petites bulles au-dessus des plaques ».
-- Test PS5 des 2 joueurs (2026-12-11) : encore trop gros, -30 % : Config/GuideUi.PadCard (échelle de l'écran × 0,525,
-- plancher 0,55 ; à 1080p, cadre 189 × 76 px au lieu de 270 × 108, prix à 28 px).
local CARD_SHRINK = GuideUi.PadCard.Shrink
local CARD_MIN_SCALE = GuideUi.PadCard.MinScale
local CARD_OFFSET = Vector3.new(0, 8, 0) -- studs au-dessus de la plaque (StudsOffsetWorldSpace)
local HUD_HYSTERESIS = 12 -- px : un panneau caché par le HUD ne revient qu'une fois bien dégagé (pas de clignotement)
-- Flèche de bord : demi-taille (84 px) et écarts au HUD en pixels de référence 720 (Utilities/HudLayout).
local EDGE_HALF = 42
local EDGE_GAP = 16
local EDGE_LEFT = HudLayout.MarginX + HudLayout.Tile + EDGE_GAP -- colonne d'icônes
local EDGE_RIGHT = HudLayout.MarginX + HudLayout.BoostLabelWidth + EDGE_GAP -- boosts et leurs étiquettes
local EDGE_TOP = HudLayout.MarginY + 64 + 40 + EDGE_GAP -- planche (56) + prochain achat (40)
local EDGE_BOTTOM = HudLayout.MarginY + 72 + 10 + 44 + EDGE_GAP -- solde (72) + skieurs (44)
local TRAIL = GuideUi.Trail -- chemin de pas (test PS5 du 2026-12-11) : Utilities/GuideTrailRules
local CLOSE_ENOUGH = PlazaLoopRules.FootprintsClearMeters * World.StudsPerMeter -- 7,5 studs (3 m) : les empreintes s'effacent, le bouton suffit
local HINT_SECONDS = 10 -- sans achat alors qu'un bouton est abordable : indice (REFONTE §5)
local PENDING_SECONDS = 2.5 -- attente de la réponse du serveur
local EDGE_MARGIN = 0.07 -- part de l'écran : flèche de bord dans la zone sûre de la télévision
local FOLDER_NAME = "MET_RefonteClient"
local BREATHE_LOW = 0.35 -- transparence basse de la respiration de l'anneau (fiche pad_small : 0,1 <-> 0,35, 1,6 s)
local BREATHE_SECONDS = 0.8 -- demi-période
local LANTERN_ON = Color3.fromHex("FFB65C")
local LANTERN_OFF = Color3.fromHex("2B3A4F")

export type Deps = {
	send: (name: string, ...any) -> boolean, -- intention vers le serveur ; faux si la Remote n'est pas branchée
	isBlocked: () -> boolean, -- fenêtre, cinématique, construction, conduite
	hud: any?, -- RefonteHud : SetNext, Toast, ShakePrompt, SpendNote (billet de l'achat, lot G2)
	guideToCounterSeconds: number?,
	input: any?, -- InputController : GetDevice() (statut « Carré ou fais un pas »)
	getUiScalePreference: (() -> number)?, -- réglage « Taille de l'interface » (panneaux flottants)
	-- Grand chalet : SummitController.GuideAllows (faux : la plaque n'est pas une cible du guidage).
	guideAllows: ((padId: string, position: Vector3) -> boolean)?,
	-- Sujet de la réplique de Marcel à l'écran (UI/MarcelLine.Topic) : « Counter » = il envoie au comptoir ; le
	-- bandeau et les empreintes vont alors au guichet (une seule consigne à la fois, 2e essai du 2026-12-10).
	voiceTopic: (() -> string?)?,
	-- Controllers/HeritageBoltController : GetBoltSpot() -> Vector3? (gare aval tant que le dernier boulon attend).
	bolt: any?,
}

export type Offer = { id: string, price: number, ready: boolean, position: Vector3 }

-- Pièces de la plaque de l'Art (nil : repli greybox ou pièce absente), retrouvées si le modèle est recréé.
type PadArt = {
	model: Instance,
	ring: BasePart?,
	wood: BasePart?,
	light: BasePart?,
	pointLight: PointLight?,
	breathe: Tween?,
	look: string, -- dernier état appliqué
}

type PadView = {
	info: RefonteView.PadInfo,
	anchor: Part,
	card: BillboardGui,
	panel: Frame,
	icon: Frame,
	price: TextLabel,
	name: TextLabel,
	status: TextLabel,
	gain: TextLabel?, -- « +0,5 €/s » au-dessus du nom (DEC-163) ; caché (mise en page d'avant) sans gain à dire
	staticGain: string, -- DEC-163 / DEC-165 : gain fixe avant le carnet ("" : aucun)
	multKey: string?, -- lot 5 : clé d'achat (Types/Mult) de la plaque, nil : jamais de « +x % »
	tight: boolean, -- mise en page serrée (prix + ligne de gain) appliquée
	fill: Frame,
	stroke: UIStroke,
	state: string,
	shown: string,
	art: PadArt?,
	hudHidden: boolean, -- caché parce qu'il tomberait derrière le HUD (RefonteHud.Covers)
}

local player = Players.LocalPlayer

local PadGuide = {}

local deps: Deps
local started = false
local folder: Folder? = nil
local views: { [string]: PadView } = {}
local firstSync = true
local pending: { [string]: number } = {}
local standingOn: string? = nil
local holdTime = 0
-- Réarmement (PadRules.UpdateArming) : sortir de la zone après une tentative pour acheter en marchant, relâcher la
-- touche pour acheter par Carré / E. Un nouveau bouton apparu sous les pieds ne se réarme plus tout seul.
local arming = PadRules.NewArming()
local attemptFrame: CFrame? = nil -- repère du bouton de la dernière tentative (zone carrée de réarmement)
local attemptHalf = 0
local holdSoundPlayed = false
local lastPurchase = os.clock()
local hintPlayed = false
local offer: Offer? = nil
local nearBuy: number? = nil -- distance (studs, à plat) de la plaque à acheter la plus proche ; nil : aucune
local tickCount = 0
local cardScale = 1
-- Consigne toujours à jour (2e essai du créateur, 2026-12-10 : « Cabane de location · 8 € » restait affiché plusieurs
-- secondes après l'achat) : une plaque achetée (réponse PadBuy ok, ou sortie de l'attribut PadsVisible) n'est plus
-- jamais une cible ni un panneau, même si son modèle reste un instant dans le monde ; `dirty` relance le choix de la
-- cible au tick suivant (0,1 s) au lieu d'attendre le recalcul des 0,5 s. `topic` : sujet de la réplique de Marcel à
-- l'écran (« Counter » : le bandeau dit « Encaisser », même consigne que Marcel).
local fresh = {
	bought = {} :: { [string]: number },
	dirty = false,
	topic = nil :: string?,
	visible = "",
}
local BOUGHT_SECONDS = 15 -- au-delà, une plaque encore répliquée redevient visible (refus tardif, rejeu)

-- Guidage
local guideTarget: Vector3? = nil
-- Cible gardée tant qu'elle reste valide (UI/GuideTargetRules : hystérésis, jamais d'aller-retour).
local guideState: GuideTargetRules.State = { key = nil, invalidSince = nil }
local guideIcon = "Star"
local guidePale = false
local chevron: BillboardGui? = nil
local chevronAnchor: Part? = nil
-- Chemin de pas (test PS5 du 2026-12-11, Utilities/GuideTrailRules) : cible voulue (posée 2 fois par seconde par le
-- choix de la cible), pool d'emplacements (empreintes, puis la flèche de fin), animé à 10 Hz par stepTrail.
type TrailSlot = {
	marker: PadModels.Marker?,
	key: number?,
	position: Vector2?, -- position à plat posée
	cframe: CFrame?,
	alpha: number, -- opacité 0..1 (fondu)
	written: number, -- dernière transparence écrite
	groundAt: Vector2?, -- point du dernier rayon vers le sol, hauteur et normale trouvées
	groundY: number?,
	normal: Vector3?,
}
local trail = {
	target = nil :: Vector3?,
	hint = false,
	slots = {} :: { TrailSlot },
	arrow = { alpha = 0, written = 1 } :: TrailSlot,
}
local edgeGui: ScreenGui? = nil
local edgeArrow: Frame? = nil
local edgeIcon: Frame? = nil
-- « Montrer » (onglet Village) : plaque visée, fin du guidage (os.clock()), position de repli tant que la plaque
-- n'est pas répliquée.
-- `pinned` : repère posé depuis l'onglet « Guide » de Ma station (aucun délai : il tient jusqu'à l'arrivée, l'achat ou
-- le retrait ; un seul repère à la fois, comme « Montrer » qu'il remplace).
type Focus = {
	id: string,
	untilAt: number,
	fallback: Vector3?,
	icon: string,
	seen: boolean,
	pinned: boolean,
	arch: boolean?, -- nouveau début, lot 3 : repère posé sur la suggestion de l'arche (aucune plaque au sol)
	point: boolean?, -- DEC-181 : repère sur un objet de la station (« Y aller » d'un menu bloqué), sans plaque
	name: string?, -- DEC-181 : nom écrit sur la planche « prochain achat » pour un repère `point`
}
local focus: Focus? = nil
-- DEC-166 (Play du 2026-12-12) : plaque d'après le carnet (2e guichet, NewStartProgression.TailPad) déjà guidée une
-- fois dans la session (comme « Montrer » : jusqu'à 3 m, son achat ou TAIL_FOCUS_SECONDS).
local tailFocused: { [string]: boolean } = {}
local TAIL_FOCUS_SECONDS = 90

-- ===== Monde =====

local function clientFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	folder = created
	return created
end

local function invisiblePart(name: string, position: Vector3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(position)
	part.Parent = clientFolder()
	return part
end

local function iconFor(info: RefonteView.PadInfo): string
	if SummitRules.IsPadId(info.id) then
		return "Chalet"
	end
	local _, villageSpec = VillageText.PlateOf(info.id)
	if villageSpec then
		return VillageText.IconFor(villageSpec)
	end
	local levelIndex = VillageLevelText.IndexOf(info.id)
	if levelIndex then
		return VillageLevelText.Icon(levelIndex) -- DEC-087 : niveau d'un commerce, icône du commerce (pas « Village »)
	end
	if VillageText.LotOf(info.id) then
		return VillageText.LotIcon() -- lotissement (DEC-068) : chalets d'hôtes
	end
	local v1Plate = VillageText.V1PlateOf(info.id)
	if v1Plate then
		return VillageText.V1IconFor(v1Plate) -- école de ski (V1-2) : icônes déjà dessinées, pas l'attribut Icon
	end
	-- Lot 4 : la plaque « Buvette » n'existe que dans le parcours du nouveau début (NewStartProgression).
	local spec = NewStartProgression.Spec(info.id, NewStartLayout.IsOn())
	-- Embauche et renfort AVANT l'attribut Icon (qui vaut le poste, « Tickets ») : pictogramme d'embauche (lot U1-UI-2,
	-- l'étoile s'affichait faute de clé « Tickets »).
	if spec and (spec.effect == "Hire" or spec.effect == "Renfort") then
		return "Hire"
	end
	if info.icon ~= "" and Icons.Has(info.icon) then
		return info.icon
	end
	if spec then
		if spec.effect == "Notebook" then
			return "Notebook"
		end
		if spec.target and Icons.Has(spec.target) then
			return spec.target
		end
	end
	-- Clé inconnue : l'attribut tel quel (Icons.Get prévient en Studio et montre l'étoile).
	return if info.icon ~= "" then info.icon else (if spec and spec.target then spec.target else "Star")
end

-- ===== Panneau flottant d'un bouton (BillboardGui à taille fixe à l'écran, à l'échelle de l'écran) =====

-- Échelle du panneau : celle de l'écran (cardScale, qui sert aussi aux marges de la flèche de bord) × Config/GuideUi.
local function cardSize(): number
	return math.max(CARD_MIN_SCALE, cardScale * CARD_SHRINK)
end

-- DEC-163 : « +0,5 €/s » d'une plaque avant l'achat ; "" (prix seul) si la table, l'entrée ou le nouveau début manque.
-- DEC-165 : plaque de débit du téléski (TBar1) : « Téléski +25 % » à la place (aucune recette : les clients paient au
-- guichet) ; valeur de la Config (NewStartProgression.LiftGainPercent), même ligne verte que le gain en €/s.
local function padGainText(id: string): string
	local on = NewStartLayout.IsOn()
	if not on then
		return ""
	end
	local source = (EconomyNewStart :: any).PadIncomePerSecond
	local text = IncomeLineRules.PadGainText(IncomeLineRules.PadGain(source, id))
	if text ~= "" then
		return text
	end
	local pct = NewStartProgression.LiftGainPercent(id, on)
	if pct <= 0 then
		return ""
	end
	local shown = if pct % 1 == 0
		then string.format("%d", pct)
		else (string.gsub(string.format("%.1f", pct), "%.", ","))
	return Strings.Fill(Strings.Carnet.Income.LiftGain, { pct = shown })
end

local function createView(info: RefonteView.PadInfo): PadView
	local anchor = invisiblePart("PadAnchor_" .. info.id, info.position)
	local card = make("BillboardGui", {
		Name = "PadCard",
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = CARD_MAX_DISTANCE,
		Size = UDim2.fromOffset(CARD_SIZE.X * cardSize(), CARD_SIZE.Y * cardSize()),
		StudsOffsetWorldSpace = CARD_OFFSET,
		ResetOnSpawn = false,
	}, anchor) :: BillboardGui
	local panel = make("Frame", {
		Name = "Panel",
		Size = UDim2.fromOffset(CARD_SIZE.X, CARD_SIZE.Y), -- pixels de référence ; UIScale WorldScale
		BackgroundColor3 = K.Paper, -- papier opaque (Carnet) : lisible sur la neige comme sur la roche
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	}, card) :: Frame
	Components.corner(panel, 0.16)
	make("UIGradient", { Color = ColorSequence.new(K.PaperLight, K.PaperShade), Rotation = 90 }, panel)
	local stroke = Components.stroke(panel, K.LevelFill, 3, "State")
	Components.scaleBillboard(card, panel, CARD_SIZE, cardSize())
	local iconBox = make("Frame", {
		Name = "IconBox",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = K.PaperLight,
		BorderSizePixel = 0,
	}, panel) :: Frame
	Components.corner(iconBox, 0.2)
	Components.stroke(iconBox, K.Leather, 1.5, "Edge")
	local icon = Icons.Make(iconBox, iconFor(info), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.72),
	})
	-- DEC-163 : gain par seconde sous le prix (deux lignes serrées) quand la Config le donne ; sinon mise en page d'avant.
	-- Lot 5 : la ligne de gain existe toujours (cachée sans gain) : « +X €/s · +x % » peut apparaître après le carnet.
	local gainText = padGainText(info.id)
	local tight = gainText ~= ""
	local price = Components.label(panel, {
		Name = "Price",
		Position = UDim2.fromOffset(80, if tight then 4 else 6),
		Size = UDim2.fromOffset(150, if tight then 32 else 42),
		FontFace = CarnetTheme.Fonts.Numbers,
		TextColor3 = K.Ink,
		BackgroundColor3 = K.LevelFillLight, -- prête : prix à l'encre sur vert clair (6:1)
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, if tight then 32 else 36)
	Components.corner(price, 0.25)
	local gain = Components.label(panel, {
		Name = "Gain",
		Position = UDim2.fromOffset(80, 36),
		Size = UDim2.fromOffset(150, 22),
		FontFace = CarnetTheme.Fonts.Numbers,
		TextColor3 = K.ForestInk, -- gains verts (DEC-112) sur le papier (5,6:1)
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = gainText,
		Visible = tight,
	}, 22)
	local name = Components.label(panel, {
		Name = "Name",
		Position = UDim2.fromOffset(80, if tight then 58 else 50),
		Size = UDim2.fromOffset(150, if tight then 18 else 20),
		FontFace = CarnetTheme.Fonts.Hand,
		TextColor3 = K.Ink,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 18)
	local status = Components.label(panel, {
		Name = "Status",
		Position = UDim2.fromOffset(80, if tight then 76 else 70),
		Size = UDim2.fromOffset(150, if tight then 18 else 20),
		FontFace = CarnetTheme.Fonts.BodyBold,
		TextColor3 = K.GoldInk,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 18)
	local track = make("Frame", {
		Name = "Fill",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -4),
		Size = UDim2.new(0, 64, 0, 6),
		BackgroundColor3 = K.PaperShade,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, panel) :: Frame
	Components.stroke(track, K.LeatherDark, CarnetTheme.Strokes.Track, "Edge")
	local fill = make("Frame", {
		Name = "Bar",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = K.RepFill,
		BorderSizePixel = 0,
	}, track) :: Frame
	name.Text = Strings.PadName(info.id)
	return {
		info = info,
		anchor = anchor,
		card = card,
		panel = panel,
		icon = icon,
		price = price,
		name = name,
		status = status,
		gain = gain,
		staticGain = gainText,
		multKey = MultDisplayRules.KeyForPad(info.id),
		tight = tight,
		fill = fill,
		stroke = stroke,
		state = "",
		shown = "",
		hudHidden = false,
	}
end

local function conditionText(condition: string): string
	return Strings.PadCondition(condition)
end

-- ===== Plaque de l'Art : anneau, bois et lanterne colorés localement (PadRules.RingLook) =====

local function stopBreathe(art: PadArt)
	local tween = art.breathe
	if tween then
		tween:Cancel()
		art.breathe = nil
	end
end

-- Pièces de la plaque (une recherche par copie du modèle, pas à chaque passage).
local function artOf(view: PadView): PadArt?
	local model = view.info.model
	local art = view.art
	if art and art.model == model and model.Parent ~= nil then
		return art
	end
	if art then
		stopBreathe(art)
	end
	local fresh: PadArt = {
		model = model,
		ring = PadModels.FindPiece(model, "Ring"),
		wood = PadModels.FindPiece(model, "WoodLight"),
		light = PadModels.FindPiece(model, "Light"),
		pointLight = nil,
		breathe = nil,
		look = "",
	}
	view.art = fresh
	return fresh
end

-- Revue QA éclairage du 2026-12-09 (M2, branchement du Lead) : la PointLight de la lanterne passe par le quota « Pads »
-- de Controllers/VillageLifeController.PadLight (≤ 24 lumières par vallée, nuit seulement, néon seul en mode bas), qui la
-- tient ensuite à jour. Contrôleur retrouvé à la demande (déjà chargé par Lifecycle ; il ne requiert pas PadGuide).
-- Sans contrôleur : aucune lumière (le néon de la lanterne reste). Aspect de la plaque inchangé.
local padLightController: any? = nil
local function padLightAllowed(point: PointLight, lit: boolean): boolean
	if padLightController == nil then
		local client = script.Parent.Parent
		local controllers = if client then client:FindFirstChild("Controllers") else nil
		local module = if controllers then controllers:FindFirstChild("VillageLifeController") else nil
		if module and module:IsA("ModuleScript") then
			local ok, result = pcall(require, module)
			padLightController = if ok then result else nil
		end
	end
	local controller = padLightController
	if controller == nil or typeof(controller.PadLight) ~= "function" then
		return false
	end
	local ok, allowed = pcall(controller.PadLight, point, lit)
	return ok and allowed == true
end

local function applyArt(view: PadView, state: string)
	local art = artOf(view)
	if art == nil or art.look == state then
		return
	end
	art.look = state
	stopBreathe(art)
	local look = PadRules.RingLook(state)
	local ring = art.ring
	if ring then
		ring.Color = Color3.fromHex(look.ring)
		ring.Material = Enum.Material.Neon
		ring.Transparency = look.transparency
		if look.breathe and not Components.reducedMotion() then
			local tween = TweenService:Create(
				ring,
				TweenInfo.new(BREATHE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Transparency = BREATHE_LOW }
			)
			tween:Play()
			art.breathe = tween
		end
	end
	local wood = art.wood
	if wood then
		wood.Color = Color3.fromHex(look.wood)
	end
	local light = art.light
	if light then
		light.Material = if look.lit then Enum.Material.Neon else Enum.Material.Glass
		light.Color = if look.lit then LANTERN_ON else LANTERN_OFF
		-- Une seule PointLight par plaque (fiche : #FFB65C, portée 12, luminosité 1,5), créée à la 1re lumière.
		local point = art.pointLight
		if point == nil and look.lit then
			point = make("PointLight", {
				Name = "MET_PadLight",
				Color = LANTERN_ON,
				Range = 12,
				Brightness = 1.5,
				Shadows = false,
			}, light) :: PointLight
			art.pointLight = point
		end
		if point then
			point.Enabled = padLightAllowed(point, look.lit)
		end
	end
end

-- Touche d'achat écrite dans le statut « Carré ou fais un pas » (selon l'appareil actif).
local function buyKeyName(): string
	local names = S.Pads.KeyName :: any
	local value = names[RefonteKit.Device(deps.input)]
	return if typeof(value) == "string" then value else names.Gamepad
end

-- QA M4 : ligne d'état d'une plaque d'apparence à beauté selon le palier qu'elle ouvre (UI/BeautyTierRules.LookStatus) ;
-- nil : pas une plaque d'apparence à beauté, ou rien de plus à dire que « +4 beauté ».
local function lookStatus(info: RefonteView.PadInfo): string?
	local points = EconomyProgression.Looks.BeautyPerVersion
	if Strings.LookBeauty(info.id, points) == nil then
		return nil
	end
	local place = info.model:GetAttribute(PADATTR.LookPlace)
	local tierAttr = if typeof(place) == "string" then (ATTR :: any)[`BeautyTier{place}`] else nil
	local tierNow = if typeof(tierAttr) == "string" then player:GetAttribute(tierAttr) else nil
	return BeautyTierRules.LookStatus(points, place, info.model:GetAttribute(PADATTR.LookOpensTier), tierNow)
end

-- Lot 5 : mise en page serrée (prix 32 + ligne de gain 22) ou d'avant (prix 36 seul) ; mêmes valeurs que createView.
local function setTight(view: PadView, tight: boolean)
	if view.tight == tight then
		return
	end
	view.tight = tight
	view.price.Position = UDim2.fromOffset(80, if tight then 4 else 6)
	view.price.Size = UDim2.fromOffset(150, if tight then 32 else 42)
	local cap = view.price:FindFirstChildOfClass("UITextSizeConstraint")
	if cap then
		cap.MaxTextSize = if tight then 32 else 36
	end
	view.name.Position = UDim2.fromOffset(80, if tight then 58 else 50)
	view.name.Size = UDim2.fromOffset(150, if tight then 18 else 20)
	view.status.Position = UDim2.fromOffset(80, if tight then 76 else 70)
	view.status.Size = UDim2.fromOffset(150, if tight then 18 else 20)
	if view.gain then
		view.gain.Visible = tight
	end
end

-- Lot 5 : palier publié par le serveur si l'affichage « +x % » est actif (drapeau allumé, carnet reçu), nil sinon.
-- Lu une fois par tick (step) pour tous les panneaux.
local multTier: number? = nil

local function readMultTier(): number?
	local tier = player:GetAttribute(ATTR.MultTier)
	if not MultDisplayRules.Active(MultPrices.Enabled(), RefonteView.Phase(), tier) then
		return nil
	end
	return tier :: number
end

-- Met à jour un panneau ; renvoie l'état d'affichage (Locked, TooExpensive, Ready, Holding). `rearm` : le joueur est
-- sur ce bouton mais la marche est désarmée (bouton apparu sous ses pieds) : « Carré ou fais un pas ».
local function renderView(view: PadView, cents: number, income: number, holding: number?, rearm: boolean): string
	local info = view.info
	-- Lot 5 : « +X €/s · +x % » après le carnet (clé reconnue, palier ouvert) ; sinon le gain fixe d'avant.
	local gainText = view.staticGain
	if multTier ~= nil and view.multKey ~= nil and info.price > 0 then
		local line = MultDisplayRules.Line(income, view.multKey, multTier)
		if line ~= "" then
			gainText = line
		end
	end
	local state: string = RefonteView.PadClientState(info.serverState, info.price, cents)
	if holding and state == "Ready" then
		state = "Holding"
	end
	local priceText = if info.price <= 0 then S.Prompt.Offered else RefonteView.MoneyShort(info.price)
	local status = ""
	-- Village : l'effet en clair (A3) remplace « dans 1:20 » et « Prête » (la barre dorée montre l'épargne) ; de même
	-- pour une plaque d'apparence qui ouvre un palier ou n'est qu'un look (QA M4).
	local villageEffect = if state == "TooExpensive" or state == "Ready"
		then VillageText.PadEffect(info.id) or lookStatus(info)
		else nil
	-- DEC-185 (liste de nuit du 2026-12-15, demande du créateur) : la plaque dit seulement ce que c'est (nom) et ce que
	-- ça rapporte (€/s) ; verrouillée : ce qui manque. Plus de « dans 1:20 », « Prête » ni d'effet en plus du gain. L'effet
	-- du village ne s'affiche que s'il n'y a aucun gain en €/s à montrer. Les consignes d'achat (maintenir, recommencer)
	-- restent : elles répondent à un geste du joueur.
	if state == "Locked" then
		status = conditionText(info.condition)
		gainText = ""
	elseif state == "Holding" then
		status = S.Pads.Hold
	elseif state == "Ready" and rearm then
		status = Strings.Fill(S.Pads.StepOff, { key = buyKeyName() })
	elseif gainText == "" then
		status = villageEffect or (S.Pads.Effects :: any)[info.id] or ""
	end
	local key = `{state}|{priceText}|{status}|{holding or 0}|{gainText}`
	if key == view.shown then
		return state
	end
	view.shown = key
	setTight(view, gainText ~= "")
	if view.gain then
		view.gain.Text = gainText
	end
	view.price.Text = priceText
	view.status.Text = status
	view.price.BackgroundTransparency = if state == "Ready" or state == "Holding" then 0 else 1
	view.price.TextColor3 = if state == "Locked"
		then K.LockedInk
		elseif state == "TooExpensive" then K.InkSoft
		else K.Ink
	view.name.TextColor3 = if state == "Locked" then K.LockedInk else K.Ink
	local gainLabel = view.gain
	if gainLabel then
		gainLabel.TextColor3 = if state == "Locked" then K.LockedInk else K.ForestInk
	end
	view.stroke.Color = if state == "Ready"
		then K.LevelFill
		elseif state == "Holding" then K.GoldDeep
		elseif state == "TooExpensive" then K.Brass
		else K.LockedInk
	view.status.TextColor3 = if state == "Ready" and not rearm
		then K.ForestInk
		elseif state == "Locked" then K.LockedInk
		else K.GoldInk
	if state == "Locked" then
		Icons.Set(view.icon, "Lock")
	else
		Icons.Set(view.icon, iconFor(info))
	end
	local share = if state == "Holding"
		then math.clamp(holding or 0, 0, 1)
		elseif info.price > 0 then math.clamp(cents / info.price, 0, 1)
		else 1
	view.fill.Size = UDim2.fromScale(share, 1)
	view.fill.BackgroundColor3 = if state == "Holding"
		then K.GoldDeep
		elseif state == "Ready" then K.LevelFill
		else K.RepFill
	return state
end

-- ===== Achat =====

local function buy(id: string): boolean
	local now = os.clock()
	local since = pending[id]
	if since and now - since < PENDING_SECONDS then
		return false
	end
	pending[id] = now
	local sent = deps.send("PadBuy", id)
	if not sent then
		pending[id] = nil
		Feedback.Play("Refuse")
		Components.call(deps.hud, "Refuse", Strings.Errors.Unavailable)
	end
	return sent
end

-- Tentative d'achat (marche, maintien ou touche) : désarme les deux voies jusqu'à la sortie de la zone et au
-- relâchement de la touche.
local function attempt(id: string, position: Vector3)
	PadRules.Disarm(arming)
	local view = views[id]
	attemptFrame = if view then view.info.cframe else CFrame.new(position)
	attemptHalf = if view then view.info.half else PadRules.Side.Small / 2
	holdTime = 0
	buy(id)
end

-- Touches de l'action Interact (Config/InputActions : Carré, E), lues une fois.
local keyboardKeys: { Enum.KeyCode } = {}
local gamepadKeys: { Enum.KeyCode } = {}
for _, context in InputActions.Contexts do
	for _, action in context.actions do
		if action.name == "Interact" then
			for _, binding in action.bindings do
				local key = binding.key
				local ok, code = pcall(function(): any
					return (Enum.KeyCode :: any)[key :: string]
				end)
				if key and ok and typeof(code) == "EnumItem" then
					table.insert(
						if binding.device == "Gamepad" then gamepadKeys else keyboardKeys,
						code :: Enum.KeyCode
					)
				end
			end
		end
	end
end

local function interactKeyHeld(): boolean
	for _, code in keyboardKeys do
		if UserInputService:IsKeyDown(code) then
			return true
		end
	end
	for _, gamepad in UserInputService:GetConnectedGamepads() do
		for _, code in gamepadKeys do
			if UserInputService:IsGamepadButtonDown(gamepad, code) then
				return true
			end
		end
	end
	return false
end

-- ===== Guidage : chemin de pas, chevron, flèche de bord =====

-- Test PS5 des 2 joueurs (2026-12-11) : « les pas bleus étaient visibles sur 2-3 m puis invisibles, ils laguent, se
-- téléportent ». Causes et règles : Utilities/GuideTrailRules. Les pas vont maintenant jusqu'à la cible (tout droit
-- depuis le 2026-12-12, plus par le tour de la place), restent immobiles quand le joueur marche, s'effacent et réapparaissent en fondu, posés au-dessus du
-- relief RENDU du Terrain ; une vague lumineuse les parcourt vers la cible (« Réduire les mouvements » : sans vague).

local trailParams = RaycastParams.new()
trailParams.FilterType = Enum.RaycastFilterType.Exclude

-- Sol sous (x, z) : hauteur et normale (repli : `fallback`, verticale).
local function groundAt(x: number, z: number, fallback: number): (number, Vector3)
	local exclude: { Instance } = { clientFolder() }
	if player.Character then
		table.insert(exclude, player.Character)
	end
	trailParams.FilterDescendantsInstances = exclude
	local result = Workspace:Raycast(Vector3.new(x, fallback + 25, z), Vector3.new(0, -80, 0), trailParams)
	if result then
		return result.Position.Y, result.Normal
	end
	return fallback, Vector3.yAxis
end

-- Marqueur d'un emplacement (MET_Pad_Footprint_A, MET_Pad_GuideArrow_A ou repli Neon), créé une fois puis réutilisé.
local function slotMarker(slot: TrailSlot, kind: PadModels.MarkerKind): PadModels.Marker
	local existing = slot.marker
	if existing and existing.root.Parent then
		return existing
	end
	local created = PadModels.NewMarker(kind, clientFolder())
	slot.marker = created
	slot.written = 1
	slot.cframe = nil -- marqueur recréé : reposé au prochain passage
	return created
end

-- Cible du chemin de pas (nil : les pas s'effacent en fondu). Appelée 2 fois par seconde par le guidage.
local function drawFootprints(target: Vector3?, hint: boolean)
	trail.target = target
	trail.hint = hint
end

local function hideFootprints()
	trail.target = nil
end

local function flat(point: Vector3): Vector2
	return Vector2.new(point.X, point.Z)
end

-- Chemin à plat des pieds à la cible : TOUT DROIT (test PS5 du créateur, 2026-12-12 midi : « les pas font un V à
-- plusieurs endroits »). Cause : les pas suivaient le tour à sens unique de la place (DEC-137 point 1, Config/NewStart
-- .PlayerLoop, Utilities/PlazaLoopRules.Route enchaîné par GuideTrailRules.Chain) ; le 1er point de passage du tour
-- (gare aval du téléski, café, buvette…) n'est pas sur la ligne joueur -> cible, d'où une branche vers ce point puis
-- une autre vers la cible. Le créateur veut un tracé droit vers ce qui fait avancer : le tour n'est plus utilisé par
-- les pas. L'effet qu'il aime est gardé : pas numérotés depuis la cible (GuideTrailRules.Stations) qui pivotent et
-- glissent (Follow) quand il se déplace, vague lumineuse vers la cible.
local function trailPath(target: Vector3, feet: Vector3): { Vector2 }
	return { flat(feet), flat(target) }
end

-- Repère au sol d'un pas : pointe vers la cible, posé sur la pente, levé au-dessus du relief rendu. Le sol (un rayon)
-- est gardé par emplacement tant que le pas ne bouge pas (aucun rayon par tick pour un pas immobile).
local function stationFrame(
	slot: TrailSlot,
	station: GuideTrailRules.Station,
	position: Vector2,
	footY: number,
	isArrow: boolean
): CFrame
	local side = Vector3.new(station.direction.X, 0, station.direction.Y):Cross(Vector3.yAxis)
	local offset = if isArrow then 0 elseif station.key % 2 == 0 then 0.6 else -0.6
	local spot = Vector2.new(position.X + side.X * offset, position.Y + side.Z * offset)
	local cached = slot.groundAt
	if cached == nil or (cached - spot).Magnitude > 0.05 or slot.groundY == nil then
		local y, normal = groundAt(spot.X, spot.Y, footY - 2.5)
		slot.groundAt, slot.groundY, slot.normal = spot, y, normal
	end
	local y = slot.groundY :: number
	local normal = slot.normal or Vector3.yAxis
	local lift = GuideTrailRules.Lift(station.fromStart, TRAIL)
	local forward = Vector3.new(station.direction.X, 0, station.direction.Y)
	-- Sur la pente : avant projeté sur le plan du sol (repli : à plat).
	local along = forward - normal * forward:Dot(normal)
	if along.Magnitude < 1e-3 or normal.Y < 0.5 then
		along, normal = forward, Vector3.yAxis
	end
	local base = Vector3.new(spot.X, y, spot.Y) + normal * lift
	return CFrame.lookAt(base, base + along.Unit, normal)
end

-- Un emplacement à ce tick : fondu, glissement ou nouvelle place (GuideTrailRules.Follow), puis transparence.
local function stepSlot(
	slot: TrailSlot,
	want: GuideTrailRules.Station?,
	kind: PadModels.MarkerKind,
	footY: number,
	base: number,
	wave: boolean,
	clock: number
)
	local action = GuideTrailRules.Follow(slot :: any, want, TRAIL)
	if action == "Idle" then
		return
	end
	local marker = slotMarker(slot, kind)
	if action == "Follow" and want then
		local placed = slot.position :: Vector2
		local gap = (want.position - placed).Magnitude
		local moved = gap > TRAIL.SnapStuds
		local nextPosition = if moved then placed:Lerp(want.position, TRAIL.FollowShare) else want.position
		local frame = stationFrame(slot, want, nextPosition, footY, kind == "Arrow")
		local current = slot.cframe
		if
			current == nil
			or (current.Position - frame.Position).Magnitude > TRAIL.LiftWriteStuds
			or current.LookVector:Dot(frame.LookVector) < 0.995
		then
			PadModels.PlaceMarker(marker, frame)
			slot.cframe = frame
		end
		slot.position = nextPosition
		slot.alpha = math.min(1, slot.alpha + TRAIL.FadeStep)
	elseif action == "FadeOut" then
		slot.alpha = math.max(0, slot.alpha - TRAIL.FadeStep)
	elseif action == "Place" and want then
		local frame = stationFrame(slot, want, want.position, footY, kind == "Arrow")
		PadModels.PlaceMarker(marker, frame)
		slot.key, slot.position, slot.cframe = want.key, want.position, frame
		slot.alpha = TRAIL.FadeStep
	elseif action == "Release" then
		slot.key, slot.position, slot.cframe = nil, nil, nil
	end
	-- Transparence : de 1 (caché) à `base` selon l'opacité, plus claire sur la crête de la vague.
	local glow = base
	if wave and want and slot.key == want.key then
		glow -= TRAIL.WaveBoost * GuideTrailRules.Wave(want.fromEnd, clock, TRAIL)
	end
	local transparency = 1 - slot.alpha * (1 - math.clamp(glow, 0, 1))
	if math.abs(transparency - slot.written) >= 0.01 or (transparency >= 1 and slot.written < 1) then
		PadModels.SetMarkerTransparency(marker, transparency)
		slot.written = transparency
	end
end

-- 10 Hz : chemin recalculé depuis les pieds (les pas restent où ils sont : numérotés depuis la cible).
local function stepTrail()
	local feet = RefonteView.CharacterPosition()
	local target = trail.target
	local wanted: { [number]: GuideTrailRules.Station } = {}
	local arrowWant: GuideTrailRules.Station? = nil
	local pool = math.max(4, math.floor(TRAIL.TrailMax))
	if target and feet and (flat(target) - flat(feet)).Magnitude >= CLOSE_ENOUGH then
		for _, station in GuideTrailRules.Stations(trailPath(target, feet), TRAIL) do
			if station.key == 0 then
				arrowWant = station
			else
				wanted[station.key % pool + 1] = station
			end
		end
	end
	local base = if trail.hint
		then TRAIL.Transparency.Hint
		elseif guidePale then TRAIL.Transparency.Pale
		else TRAIL.Transparency.Normal
	local wave = not Components.reducedMotion()
	local clock = os.clock()
	local footY = if feet then feet.Y else 0
	for index = 1, pool do
		local slot = trail.slots[index]
		if slot == nil then
			if wanted[index] == nil then
				continue -- jamais servi : rien à créer
			end
			slot = { alpha = 0, written = 1 }
			trail.slots[index] = slot
		end
		stepSlot(slot, wanted[index], "Footprint", footY, base, wave, clock)
	end
	stepSlot(trail.arrow, arrowWant, "Arrow", footY, base, wave, clock)
end

local function ensureChevron(): BillboardGui
	if chevron and chevron.Parent and chevronAnchor and chevronAnchor.Parent then
		return chevron
	end
	local anchor = invisiblePart("GuideChevron", Vector3.zero)
	chevronAnchor = anchor
	local gui = make("BillboardGui", {
		Name = "Chevron",
		Adornee = anchor,
		AlwaysOnTop = true,
		LightInfluence = 0,
		Size = UDim2.fromOffset(60, 60),
		StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0),
		Enabled = false,
	}, anchor) :: BillboardGui
	local label = Components.label(gui, {
		Name = "Arrow",
		Size = UDim2.fromScale(1, 1),
		FontFace = Theme.Fonts.Bold,
		Text = "⌄",
		TextColor3 = K.Gold,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, 60)
	Components.stroke(label, K.LeatherDark, 2.5, "Outline").ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	if not Components.reducedMotion() then
		TweenService:Create(gui, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
			StudsOffsetWorldSpace = Vector3.new(0, 5, 0),
		}):Play()
	end
	chevron = gui
	return gui
end

local function ensureEdge(): (Frame, Frame)
	if edgeGui and edgeGui.Parent and edgeArrow and edgeIcon then
		return edgeArrow, edgeIcon
	end
	local playerGui = player:FindFirstChildOfClass("PlayerGui") :: PlayerGui
	local gui = make("ScreenGui", {
		Name = "MET_RefonteGuide",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, playerGui) :: ScreenGui
	local holder = make("Frame", {
		Name = "Edge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(84, 84),
		BackgroundColor3 = K.Leather, -- médaillon de cuir cerclé de laiton, cœur de papier (Carnet)
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
	}, gui) :: Frame
	Components.corner(holder, 0.5)
	Components.stroke(holder, K.Brass, 3, "Glow")
	local core = make("Frame", {
		Name = "Paper",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.76, 0.76),
		BackgroundColor3 = K.Paper,
		BorderSizePixel = 0,
	}, holder) :: Frame
	Components.corner(core, 0.5)
	local arrowHolder = make("Frame", {
		Name = "ArrowHolder",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.7, 1.7),
	}, holder) :: Frame
	local arrow = Components.arrow(arrowHolder, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.fromScale(1.02, 0.5),
		Size = UDim2.fromScale(0.3, 0.3),
	})
	Components.setArrow(arrow, "Flat", K.GoldDeep)
	local icon = Icons.Make(holder, "Star", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.6),
		ZIndex = 2, -- au-dessus du cœur de papier
	})
	edgeGui = gui
	edgeArrow = holder
	edgeIcon = icon
	return holder, icon
end

-- Flèche au bord de l'écran quand la cible est hors champ (bornée à la zone sûre).
local function updateEdge(target: Vector3?)
	local holder, icon = ensureEdge()
	local camera = Workspace.CurrentCamera
	if target == nil or camera == nil then
		holder.Visible = false
		return
	end
	local viewport = camera.ViewportSize
	local point, onScreen = camera:WorldToViewportPoint(target + Vector3.new(0, 4, 0))
	local marginX, marginY = viewport.X * EDGE_MARGIN, viewport.Y * EDGE_MARGIN
	local inside = onScreen
		and point.Z > 0
		and point.X > marginX
		and point.X < viewport.X - marginX
		and point.Y > marginY
		and point.Y < viewport.Y - marginY
	if inside then
		holder.Visible = false
		return
	end
	local center = viewport / 2
	local direction = Vector2.new(point.X - center.X, point.Y - center.Y)
	if point.Z < 0 then
		direction = -direction
	end
	if direction.Magnitude < 1 then
		direction = Vector2.new(0, 1)
	end
	-- Place de la flèche : zone sûre de la télévision ET hors des éléments fixes du HUD (le HUD est dessiné sous la
	-- barre de Roblox : son haut est décalé de l'encart).
	local s = cardScale
	local inset = GuiService:GetGuiInset()
	local left = math.max(marginX, EDGE_LEFT * s + EDGE_HALF)
	local right = math.max(marginX, EDGE_RIGHT * s + EDGE_HALF)
	local top = math.max(marginY, inset.Y + EDGE_TOP * s + EDGE_HALF)
	local bottom = math.max(marginY, EDGE_BOTTOM * s + EDGE_HALF)
	local limitX = math.max(if direction.X < 0 then center.X - left else viewport.X - right - center.X, 1)
	local limitY = math.max(if direction.Y < 0 then center.Y - top else viewport.Y - bottom - center.Y, 1)
	local t = math.min(limitX / math.max(math.abs(direction.X), 1e-3), limitY / math.max(math.abs(direction.Y), 1e-3))
	local position = center + direction * t
	Icons.Set(icon, guideIcon)
	local arrowHolder = holder:FindFirstChild("ArrowHolder") :: Frame
	arrowHolder.Rotation = math.deg(math.atan2(direction.Y, direction.X))
	local goal = UDim2.fromOffset(position.X, position.Y)
	if holder.Visible and not Components.reducedMotion() then
		TweenService:Create(holder, TweenInfo.new(TICK, Enum.EasingStyle.Linear), { Position = goal }):Play()
	else
		holder.Position = goal
	end
	holder.Visible = true
end

local function hideGuide()
	guideTarget = nil
	hideFootprints()
	if chevron then
		chevron.Enabled = false
	end
	if edgeArrow then
		edgeArrow.Visible = false
	end
	Components.call(deps.hud, "SetNext", nil)
end

-- Plaque du sommet : guidée seulement si SummitController.GuideAllows le permet (secret, D9) ; sans contrôleur ou en
-- erreur : jamais. Les autres plaques : toujours.
local function guideAllowed(info: RefonteView.PadInfo): boolean
	if not SummitRules.IsPadId(info.id) then
		return true
	end
	local allows = deps.guideAllows
	if allows == nil then
		return false
	end
	local ok, value = pcall(allows, info.id, info.position)
	return ok and value == true
end

-- ===== Nouveau début, lot 3 : suggestion de l'arche (Welcome2 à Welcome10, aucune plaque au sol) =====

-- Suggestion répliquée par le serveur sur l'arche (attributs Hint*, CounterService) : c'est la plaque COURANTE de la voie
-- Chantier (PadService.ArchHint). `position` : pied de l'arche (cible des empreintes) ; `ready` : payable maintenant.
type ArchHint = { id: string, model: Model, position: Vector3, price: number, ready: boolean }
local archModel: Model? = nil

local function readArch(model: Model): ArchHint?
	local hint = UpgradeHintRules.Read(function(name: string): any
		return model:GetAttribute(name)
	end)
	if hint == nil then
		return nil
	end
	return {
		id = hint.pad,
		model = model,
		position = model:GetPivot().Position,
		price = hint.cents,
		ready = RefonteView.Number(ATTR.Cents) >= hint.cents,
	}
end

local function archHint(): ArchHint?
	if not NewStartLayout.IsOn() then
		return nil
	end
	local cached = archModel
	if cached and cached.Parent and cached:GetAttribute("HintPad") ~= nil then
		return readArch(cached)
	end
	archModel = nil
	local station = StationView.Folder()
	if station == nil then
		return nil
	end
	for _, child in station:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("HintPad") ~= nil then
			local owner = child:GetAttribute(PADATTR.OwnerUserId)
			if owner == nil or owner == player.UserId then
				archModel = child
				return readArch(child)
			end
		end
	end
	return nil
end

local ARCH_ICON = "WelcomeSign"
local ARCH_REACHED = 14 -- studs : sous l'arche (passage de 13 m), le repère s'efface

-- Choix de la cible (test PS5 du créateur, 2026-12-12 midi : « les pas font un V ») : UI/GuideTargetRules. Les pas ne
-- vont QUE vers une action utile et payable : plaque payable (chantier d'abord ; la suggestion de l'arche payable compte
-- comme la plaque du chantier), ou le guichet quand un client attend sans personne pour le servir (Marcel y envoie, ou
-- rien n'est payable). Plus jamais vers une plaque trop chère (avant : pas pâles vers « la plus tôt abordable », le
-- téléski au début). Cible GARDÉE tant qu'elle reste valide (hystérésis, grâce de GuideTargetRules.Grace s) : plus
-- d'aller-retour guichet <-> plaque quand le joueur monte sur le tapis ou entre deux clients. Sans cible : le bandeau
-- « prochain achat » montre toujours la plaque la plus tôt abordable (et son délai), sans pas ni chevron.
local function chooseTarget(states: { [string]: string }, cents: number, income: number)
	local clock = os.clock()
	local where: { [string]: { position: Vector3, icon: string, view: PadView? } } = {}
	local gone: { [string]: boolean } = {}
	local payableWork: { string } = {}
	local payableOther: { string } = {}
	local soonest: PadView? = nil
	local soonestEta = math.huge
	for id, view in views do
		local key = GuideTargetRules.Key("Pad", id)
		-- Plaque non guidable, ou déjà achetée (modèle encore là un instant) : jamais une cible.
		if not guideAllowed(view.info) or OneCueRules.IsBought(fresh.bought, id, clock, BOUGHT_SECONDS) then
			gone[key] = true
			continue
		end
		where[key] = { position = view.info.position, icon = iconFor(view.info), view = view }
		local state = states[id]
		if state == "Ready" or state == "Holding" then
			table.insert(if view.info.lane == "Work" then payableWork else payableOther, key)
		elseif state == "TooExpensive" then
			local eta = RefonteView.EtaSeconds(view.info.price, cents, income) or (math.huge / 2)
			if eta < soonestEta or (eta == soonestEta and view.info.lane == "Work") then
				soonest, soonestEta = view, eta
			end
		end
	end
	-- Ordre stable entre deux recalculs (la table `views` n'a pas d'ordre) : seul le 1er choix en dépend.
	table.sort(payableWork)
	table.sort(payableOther)
	-- Nouveau début : suggestion de l'arche (plaque courante de la voie Chantier).
	local arch = archHint()
	local archSoonest = false
	if arch then
		local key = GuideTargetRules.Key("Arch", arch.id)
		if OneCueRules.IsBought(fresh.bought, arch.id, clock, BOUGHT_SECONDS) then
			gone[key] = true
		else
			where[key] = { position = arch.position, icon = ARCH_ICON, view = nil }
			if arch.ready then
				table.insert(payableWork, 1, key) -- passe devant un petit plus (comme la plaque du chantier)
			elseif #payableWork == 0 and #payableOther == 0 then
				local eta = RefonteView.EtaSeconds(arch.price, cents, income) or (math.huge / 2)
				if eta <= soonestEta then
					archSoonest = true
				end
			end
		end
	end
	local payable: { string } = payableWork
	for _, key in payableOther do
		table.insert(payable, key)
	end
	-- Guichet à servir : un client attend et personne ne le sert (plus d'attente de 10 s ni de « hors du tapis » : sur
	-- le tapis, les pas s'effacent d'eux-mêmes à moins de 3 m).
	local counterKey: string? = nil
	for _, counter in RefonteView.Counters() do
		local key = GuideTargetRules.Key("Counter", counter.post)
		where[key] = { position = counter.mat or counter.position, icon = "Counter", view = nil }
		if counterKey == nil and counter.frontAt > 0 and not counter.staffed then
			counterKey = key
		end
	end
	-- Clé courante disparue du monde (plaque remplacée, guichet absent) : lâchée tout de suite.
	local current = guideState.key
	if current and where[current] == nil then
		gone[current] = true
	end
	guideState = GuideTargetRules.Step(guideState, {
		now = clock,
		payable = payable,
		counter = counterKey,
		marcelCounter = fresh.topic == "Counter",
		gone = gone,
		grace = GuideTargetRules.Grace,
	})
	local key = guideState.key
	local spot = if key then where[key] else nil
	local archReady = arch ~= nil and arch.ready
	local ready = #payable > 0
	if key and spot and spot.icon == "Counter" then
		guideTarget, guideIcon, guidePale = spot.position, "Counter", false
		Components.call(deps.hud, "SetNext", { icon = "Counter", name = S.Prompt.Serve, ready = true })
	elseif key and spot then
		local view = spot.view
		local isArch = view == nil and arch ~= nil
		guideTarget, guideIcon, guidePale = spot.position, spot.icon, false
		Components.call(deps.hud, "SetNext", {
			icon = spot.icon,
			name = Strings.PadName(if view then view.info.id elseif arch then arch.id else ""),
			price = if view then view.info.price elseif arch then arch.price else 0,
			ready = if isArch then archReady else true,
		})
	else
		-- Rien d'utile ni de payable : pas de pas ; le bandeau dit quel achat vient ensuite (et quand).
		guideTarget = nil
		if archSoonest and arch then
			Components.call(deps.hud, "SetNext", {
				icon = ARCH_ICON,
				name = Strings.PadName(arch.id),
				price = arch.price,
				ready = false,
			})
		elseif soonest then
			Components.call(deps.hud, "SetNext", {
				icon = iconFor(soonest.info),
				name = Strings.PadName(soonest.info.id),
				price = soonest.info.price,
				ready = false,
			})
		else
			Components.call(deps.hud, "SetNext", nil)
		end
	end
	local archChosen = key ~= nil and string.sub(key, 1, 5) == "Arch:"
	local counterChosen = key ~= nil and string.sub(key, 1, 8) == "Counter:"
	-- Indice temporisé : 10 s sans achat alors qu'un bouton est abordable.
	local idle = os.clock() - lastPurchase
	local hint = ready and idle >= HINT_SECONDS
	if hint and not hintPlayed then
		hintPlayed = true
		Feedback.Play("GuideHint")
	end
	drawFootprints(guideTarget, hint)
	local gui = ensureChevron()
	if guideTarget and chevronAnchor and not archChosen then
		chevronAnchor.CFrame = CFrame.new(guideTarget + Vector3.new(0, if counterChosen then 6 else 12, 0))
		gui.Enabled = true
	else
		gui.Enabled = false
	end
end

-- ===== Panneaux derrière le HUD =====

-- Vrai si le panneau du bouton tomberait (en partie) derrière un élément fixe du HUD. Hystérésis : un panneau déjà
-- caché doit être dégagé de HUD_HYSTERESIS px pour revenir.
local function behindHud(view: PadView): boolean
	local camera = Workspace.CurrentCamera
	if camera == nil or deps.hud == nil then
		return false
	end
	-- Même repère que AbsolutePosition (WorldToScreenPoint tient compte de l'encart de la barre de Roblox).
	local point, onScreen = camera:WorldToScreenPoint(view.anchor.Position + CARD_OFFSET)
	if not onScreen or point.Z <= 0 then
		return false -- hors champ : le panneau n'est pas dessiné
	end
	local half = Vector2.new(view.card.Size.X.Offset, view.card.Size.Y.Offset) / 2
	local center = Vector2.new(point.X, point.Y)
	local margin = if view.hudHidden then HUD_HYSTERESIS else 0
	-- Invite au-dessus de l'objet (UI/WorldPrompt, demande du créateur du 2026-12-10 : « faut juste pas qu'ils se
	-- chevauchent ») : le panneau de prix s'efface derrière l'invite flottante, qui redit le verbe et le prix.
	if WorldPrompt.Covers(center - half, center + half, margin) then
		return true
	end
	return Components.call(deps.hud, "Covers", center - half, center + half, margin) == true
end

-- ===== Boucle (10 Hz) =====

local function sync(): { RefonteView.PadInfo }
	local list = RefonteView.Pads()
	local seen: { [string]: boolean } = {}
	for _, info in list do
		seen[info.id] = true
		local view = views[info.id]
		if view == nil then
			view = createView(info)
			views[info.id] = view
			if not firstSync then
				Feedback.Play("PadAppear", { worldPosition = info.position })
			end
		else
			view.info = info
			view.anchor.CFrame = CFrame.new(info.position)
		end
	end
	for id, view in views do
		if not seen[id] then
			if view.art then
				stopBreathe(view.art)
			end
			view.anchor:Destroy()
			views[id] = nil
			pending[id] = nil
			fresh.bought[id] = nil
		end
	end
	firstSync = false
	return list
end

-- Pieds sur la plaque : carré de demi-côté + 1 stud dans le repère de la plaque (PadRules.InSquare), écart
-- vertical toléré PAD_HEIGHT.
local function onPlate(frame: CFrame, half: number, feet: Vector3): boolean
	local relative = frame:PointToObjectSpace(feet)
	return math.abs(relative.Y) < PAD_HEIGHT and PadRules.InSquare(relative.X, relative.Z, half)
end

-- Cible de « Montrer » (nil : aucune, ou guidage terminé : délai écoulé, plaque achetée ou disparue, joueur à 3 m).
local PIN_STREAM_SAFE = 200 -- studs : en deçà, une plaque absente est vraiment partie (StreamingMinRadius 64)

local function focusTarget(feet: Vector3?): Vector3?
	local current = focus
	if current == nil then
		return nil
	end
	-- Nouveau début : repère sur la suggestion de l'arche (« Y aller » de Welcome2 à Welcome10). Fini quand la suggestion
	-- change (pastille achetée), disparaît (drapeau, fin du Réveil) ou quand le joueur passe sous l'arche.
	if current.arch then
		local arch = archHint()
		local reached = arch ~= nil and feet ~= nil and RefonteView.Flat(feet, arch.position) < ARCH_REACHED
		if arch == nil or arch.id ~= current.id or reached then
			focus = nil
			Components.call(deps.hud, "SetNext", nil)
			if reached then
				Feedback.Play("UiConfirm")
				Components.call(deps.hud, "Toast", Strings.Guide.Arrived)
			end
			return nil
		end
		guideIcon = current.icon
		return arch.position
	end
	-- DEC-181 : repère sur un objet (télésiège…) : fini à l'arrivée (CLOSE_ENOUGH) ou retiré à la main.
	if current.point then
		local spot = current.fallback
		if spot == nil or (feet ~= nil and RefonteView.Flat(feet, spot) < CLOSE_ENOUGH) then
			focus = nil
			Components.call(deps.hud, "SetNext", nil)
			if spot ~= nil then
				Feedback.Play("UiConfirm")
				Components.call(deps.hud, "Toast", Strings.Guide.Arrived)
			end
			return nil
		end
		guideIcon = current.icon
		return spot
	end
	local view = views[current.id]
	if view then
		current.seen = true
		-- 15/12 (Play du créateur : « Y aller » sans pas) : une plaque lointaine sort du streaming et son panneau
		-- disparaît ; le repère posé garde sa dernière position connue et les pas continuent d'y mener.
		if current.pinned then
			current.fallback = view.info.position
		end
	end
	local target = if view then view.info.position else current.fallback
	local reached = view ~= nil and feet ~= nil and RefonteView.Flat(feet, view.info.position) < CLOSE_ENOUGH
	-- Plaque du sommet redevenue non guidable (secret, D9) : le repère se retire sans rien dire.
	local forbidden = current.pinned and view ~= nil and not guideAllowed(view.info)
	-- Panneau disparu : vraie disparition (achetée, retirée) seulement si le joueur est assez près pour que la plaque
	-- soit forcément chargée ; plus loin, c'est le streaming : le repère reste.
	local gone = current.seen
		and view == nil
		and (
			not current.pinned
			or current.fallback == nil
			or (feet ~= nil and RefonteView.Flat(feet, current.fallback :: Vector3) < PIN_STREAM_SAFE)
		)
	if os.clock() > current.untilAt or gone or reached or target == nil or forbidden then
		focus = nil
		if current.pinned then
			Components.call(deps.hud, "SetNext", nil)
			if reached then
				Feedback.Play("UiConfirm")
				Components.call(deps.hud, "Toast", Strings.Guide.Arrived)
			end
		end
		return nil
	end
	guideIcon = current.icon
	return target
end

local function step()
	tickCount += 1
	sync()
	local blocked = deps.isBlocked()
	local cents = RefonteView.Number(ATTR.Cents)
	local income = RefonteView.Income()
	multTier = readMultTier() -- lot 5 : nil drapeau éteint ou avant le carnet
	local feet = RefonteView.CharacterPosition()
	-- Panneaux flottants à l'échelle de l'écran (constat 12) : recalcul seulement si le facteur change.
	local scale = Components.worldScale(deps.getUiScalePreference)
	if math.abs(scale - cardScale) >= 0.01 then
		cardScale = scale
		for _, view in views do
			Components.scaleBillboard(view.card, view.panel, CARD_SIZE, cardSize())
		end
	end

	-- Bouton sous les pieds (même quand l'interface bloque : la sortie de zone se mesure toujours) et maintien.
	local underRaw: PadView? = nil
	local nearest: PadView? = nil
	local nearestDistance = OFFER_RADIUS
	-- Doublons (test PS5 du 2026-12-11) : plaque à acheter la plus proche (ouverte, pas achetée) ; l'invite « Améliorer »
	-- et la flèche verte lui cèdent la place (UpgradeHintRules.YieldToBuy, lu par UI/Refonte et UI/UpgradeArrows).
	local buyDistance: number? = nil
	if feet then
		local clock = os.clock()
		for id, view in views do
			local distance = RefonteView.Flat(feet, view.info.position)
			if onPlate(view.info.cframe, view.info.half, feet) then
				underRaw = view
			end
			if not blocked and distance < nearestDistance and view.info.serverState == "Open" then
				nearest, nearestDistance = view, distance
			end
			if
				not blocked
				and view.info.serverState == "Open"
				and not OneCueRules.IsBought(fresh.bought, id, clock, BOUGHT_SECONDS)
				and (buyDistance == nil or distance < buyDistance)
			then
				buyDistance = distance
			end
		end
	end
	nearBuy = buyDistance
	local under = if blocked then nil else underRaw
	-- Réarmement : hors de toute plaque ET loin de l'endroit de la dernière tentative (le bouton acheté peut
	-- disparaître une image avant que le suivant apparaisse au même endroit) ; touche relâchée.
	local lastFrame = attemptFrame
	local inZone = feet == nil
		or underRaw ~= nil
		or (lastFrame ~= nil and onPlate(lastFrame, attemptHalf, feet :: Vector3))
	PadRules.UpdateArming(arming, inZone, interactKeyHeld())
	local underId = if under then under.info.id else nil
	if underId ~= standingOn then
		standingOn = underId
		holdTime = 0
		holdSoundPlayed = false
	end
	local states: { [string]: string } = {}
	for id, view in views do
		local holding: number? = nil
		if under == view and arming.walk then
			local info = view.info
			if RefonteView.PadClientState(info.serverState, info.price, cents) == "Ready" then
				if info.holdSeconds <= 0 then
					attempt(id, info.position)
				else
					holdTime += TICK
					if not holdSoundPlayed then
						holdSoundPlayed = true
						Feedback.Play("PadHold")
					end
					holding = holdTime / info.holdSeconds
					if holdTime >= info.holdSeconds then
						attempt(id, info.position)
					end
				end
			end
		end
		local previous = view.state
		local rearm = under == view and not arming.walk and pending[id] == nil
		local state = renderView(view, cents, income, holding, rearm)
		applyArt(view, state)
		if previous == "TooExpensive" and state == "Ready" then
			Feedback.Play("PadReady", { worldPosition = view.info.position })
		end
		view.state = state
		states[id] = state
		view.hudHidden = not blocked and behindHud(view)
		-- Plaque achetée dont le modèle reste un instant : son panneau de prix disparaît tout de suite.
		local gone = OneCueRules.IsBought(fresh.bought, id, os.clock(), BOUGHT_SECONDS)
		-- Test PS5 du 2026-12-12 midi (« trop de choses à l'écran ») : panneau d'une plaque des casiers (icône d'un genre
		-- « de près », ex. « Casiers · Bois ») seulement à CloseLabelRules.Studs du joueur (à plat).
		local close =
			CloseLabelRules.Shown(iconFor(view.info), if feet then RefonteView.Flat(feet, view.info.position) else nil)
		view.card.Enabled = not blocked and not view.hudHidden and not gone and close
	end

	-- Invite « [Carré] Acheter » face au bouton le plus proche.
	if nearest then
		local info = nearest.info
		offer = {
			id = info.id,
			price = info.price,
			ready = states[info.id] == "Ready" or states[info.id] == "Holding",
			position = info.position,
		}
	else
		offer = nil
	end

	if blocked then
		hideGuide()
		return
	end
	-- DEC-166 : après le carnet (guidage du Réveil fini), la plaque du 2e guichet est guidée une fois, comme « Montrer ».
	-- Relecture UI : jamais pendant un écran grisé (Spotlight) ni un sous-titre (une seule consigne à la fois) ; les 90 s
	-- ne démarrent qu'ensuite.
	if
		focus == nil
		and RefonteView.Phase() ~= "Awakening"
		and NewStartLayout.IsOn()
		and Spotlight.Current() == nil
		and not SubtitleBar.IsShown()
	then
		for id in views do
			if not tailFocused[id] and NewStartProgression.IsTailPad(id, true) then
				tailFocused[id] = true
				PadGuide.Focus(id, TAIL_FOCUS_SECONDS)
				break
			end
		end
	end
	-- « Montrer » (onglet Village) : guidage vers la plaque demandée, dans toutes les phases.
	local focusAt = focusTarget(feet)
	if focusAt then
		guideTarget, guidePale = focusAt, false
		if tickCount % GUIDE_EVERY == 0 then
			drawFootprints(focusAt, false)
			local gui = ensureChevron()
			if chevronAnchor then
				chevronAnchor.CFrame = CFrame.new(focusAt + Vector3.new(0, 12, 0))
			end
			gui.Enabled = true
			-- Repère posé : la planche « prochain achat » dit où l'on va (nom, prix), même hors du Réveil.
			local current = focus
			if current and current.pinned then
				local view = views[current.id]
				local arch = if current.arch then archHint() else nil
				Components.call(deps.hud, "SetNext", {
					icon = current.icon,
					name = Strings.Fill(Strings.Guide.Marker, { name = current.name or Strings.PadName(current.id) }),
					price = if arch then arch.price elseif view then view.info.price elseif current.point then nil else 0,
					ready = if arch then arch.ready else view ~= nil and states[current.id] == "Ready",
				})
			end
			-- Repère sur l'arche : la flèche verte (UI/UpgradeArrows) la marque déjà, pas de chevron en plus.
			if current and current.arch and chevron then
				chevron.Enabled = false
			end
		end
		updateEdge(focusAt)
		return
	end
	-- 2026-12-10 (test PS5) : plaque TBar6 payée, dernier boulon pas encore serré : les pas vont à la gare aval du
	-- téléski de Steve (HeritageBoltController.GetBoltSpot), plus vers la buvette. Le grand bouton et son repère
	-- (UI/RepairButton) disent quoi faire : pas de chevron ni de bandeau « prochain achat » pendant ce temps.
	-- DEC-145 (nouveau début) : la réparation du téléski lance « L'héritage » après le café : le bandeau le dit aussi.
	local boltAt = Components.call(deps.bolt, "GetBoltSpot")
	if typeof(boltAt) == "Vector3" then
		guideTarget, guidePale = boltAt, false
		if tickCount % GUIDE_EVERY == 0 then
			drawFootprints(boltAt, false)
			if chevron then
				chevron.Enabled = false
			end
			Components.call(
				deps.hud,
				"SetNext",
				if NewStartLayout.IsOn()
					then { icon = "TBar", name = Strings.HeritageBolt.Next, price = nil, ready = true }
					else nil
			)
		end
		updateEdge(boltAt)
		return
	end
	-- Guidage (pendant le Réveil seulement ; DEC-048 : après le carnet, le menu de construction prend le relais).
	if RefonteView.Phase() ~= "Awakening" then
		hideGuide()
		return
	end
	-- Sujet de Marcel changé, achat confirmé ou plaques remplacées : choix relancé tout de suite (pas 0,5 s plus tard).
	local topic = if deps.voiceTopic then deps.voiceTopic() else nil
	if topic ~= fresh.topic then
		fresh.topic = topic
		fresh.dirty = true
	end
	if fresh.dirty or tickCount % GUIDE_EVERY == 0 then
		fresh.dirty = false
		chooseTarget(states, cents, income)
	end
	updateEdge(guideTarget)
end

-- ===== API =====

-- « Montrer » : guide vers la plaque `padId` pendant `seconds` au plus (empreintes, chevron, flèche de bord), même
-- après le Réveil ; `fallback` (position dans le monde) tant que la plaque n'est pas encore répliquée. Renvoie vrai
-- si la plaque est déjà répliquée.
function PadGuide.Focus(padId: string, seconds: number, fallback: Vector3?): boolean
	local view = views[padId]
	local _, spec = VillageText.PlateOf(padId)
	local v1Plate = VillageText.V1PlateOf(padId)
	focus = {
		id = padId,
		untilAt = os.clock() + math.max(1, seconds),
		fallback = fallback,
		icon = if view
			then iconFor(view.info)
			elseif VillageText.LotOf(padId) then VillageText.LotIcon()
			elseif VillageLevelText.IsPad(padId) then VillageLevelText.Icon(VillageLevelText.IndexOf(padId))
			elseif v1Plate then VillageText.V1IconFor(v1Plate)
			else VillageText.IconFor(spec),
		seen = view ~= nil,
		pinned = false,
	}
	return view ~= nil
end

-- ===== Repère (onglet « Guide » de Ma station) =====

export type GuideEntry = {
	id: string,
	name: string,
	icon: string,
	price: number,
	state: string, -- Locked, TooExpensive, Ready (RefonteView.PadClientState)
	condition: string,
	position: Vector3,
}

-- Plaques répliquées que le guidage a le droit de montrer (plaques du sommet : seulement après la découverte, D9).
-- Même source que les panneaux flottants : RefonteView.Pads, déjà lue 10 fois par seconde.
function PadGuide.List(): { GuideEntry }
	local list: { GuideEntry } = {}
	local cents = RefonteView.Number(ATTR.Cents)
	for _, view in views do
		local info = view.info
		if guideAllowed(info) then
			table.insert(list, {
				id = info.id,
				name = Strings.PadName(info.id),
				icon = iconFor(info),
				price = info.price,
				state = RefonteView.PadClientState(info.serverState, info.price, cents),
				condition = info.condition,
				position = info.position,
			})
		end
	end
	-- Nouveau début : la pastille conseillée de l'arche (Welcome2 à Welcome10) n'a plus de plaque au sol ; elle reste
	-- dans la liste, « Y aller » mène à l'arche.
	local arch = archHint()
	if arch and views[arch.id] == nil then
		table.insert(list, {
			id = arch.id,
			name = Strings.PadName(arch.id),
			icon = ARCH_ICON,
			price = arch.price,
			state = if arch.ready then "Ready" else "TooExpensive",
			condition = "",
			position = arch.position,
		})
	end
	return list
end

-- Pose le repère sur la plaque `padId` (remplace tout repère ou « Montrer » en cours) : empreintes au sol, chevron et
-- flèche de bord jusqu'à l'arrivée (3 m), l'achat ou le retrait. Renvoie faux si la plaque n'est pas guidable.
function PadGuide.Pin(padId: string): boolean
	local view = views[padId]
	-- Nouveau début : « Y aller » sur la pastille conseillée de l'arche (aucune plaque au sol) -> repère sur l'arche.
	local arch = if view == nil then archHint() else nil
	if arch and arch.id == padId then
		focus = {
			id = padId,
			untilAt = math.huge,
			fallback = arch.position,
			icon = ARCH_ICON,
			seen = true,
			pinned = true,
			arch = true,
		}
		return true
	end
	if view == nil or not guideAllowed(view.info) then
		return false
	end
	focus = {
		id = padId,
		untilAt = math.huge,
		fallback = nil,
		icon = iconFor(view.info),
		seen = true,
		pinned = true,
	}
	return true
end

-- DEC-181 : repère sur un point du monde (objet de la station sans plaque : télésiège…), avec son nom pour la planche
-- « prochain achat ». Remplace tout repère en cours ; se retire à l'arrivée (3 m) ou par « Retirer le repère ».
function PadGuide.PinPoint(id: string, name: string, position: Vector3, icon: string?): boolean
	if typeof(position) ~= "Vector3" then
		return false
	end
	focus = {
		id = id,
		untilAt = math.huge,
		fallback = position,
		icon = icon or ARCH_ICON,
		seen = true,
		pinned = true,
		point = true,
		name = name,
	}
	return true
end

-- Id de la plaque repérée (nil : aucun repère).
function PadGuide.GetPin(): string?
	local current = focus
	return if current and current.pinned then current.id else nil
end

function PadGuide.ClearPin()
	local current = focus
	if current and current.pinned then
		focus = nil
		Components.call(deps.hud, "SetNext", nil)
	end
end

-- Position dans le monde d'une plaque répliquée (nil sinon).
function PadGuide.PadPosition(padId: string): Vector3?
	local view = views[padId]
	if view then
		return view.info.position
	end
	local arch = archHint()
	return if arch and arch.id == padId then arch.position else nil
end

function PadGuide.Init(dependencies: Deps)
	if started then
		return
	end
	started = true
	deps = dependencies
	-- Plaques sorties de PadsVisible = achetées (ou remplacées) : plus jamais la consigne, même avant la réponse PadBuy.
	local owner = Players.LocalPlayer
	local current = owner:GetAttribute(ATTR.PadsVisible)
	fresh.visible = if typeof(current) == "string" then current else ""
	owner:GetAttributeChangedSignal(ATTR.PadsVisible):Connect(function()
		local value = owner:GetAttribute(ATTR.PadsVisible)
		local text = if typeof(value) == "string" then value else ""
		for _, id in OneCueRules.RemovedPads(fresh.visible, text) do
			fresh.bought[id] = os.clock()
		end
		fresh.visible = text
		fresh.dirty = true
	end)
	task.spawn(function()
		-- Test PS5 du créateur (2026-12-10) : empreintes absentes jusqu'à une relance, cause inconnue. Erreur de step()
		-- avec sa pile (xpcall), au plus une ligne toutes les 10 s (avec le nombre d'erreurs tues entre-temps).
		local lastWarn = -math.huge
		local muted = 0
		while started do
			local ok, err = xpcall(step, debug.traceback)
			-- Chemin de pas : animé à chaque tick, même quand step() a rendu la main tôt (fondu de sortie compris).
			if ok then
				ok, err = xpcall(stepTrail, debug.traceback)
			else
				pcall(stepTrail)
			end
			if not ok then
				local now = os.clock()
				if now - lastWarn >= 10 then
					warn(`[PadGuide] step() en erreur (tick {tickCount}, {muted} erreur(s) tue(s) avant) : {err}`)
					lastWarn = now
					muted = 0
				else
					muted += 1
				end
			end
			task.wait(TICK)
		end
	end)
end

-- Bouton proposé à l'invite (le plus proche, ouvert), nil sinon.
function PadGuide.GetOffer(): Offer?
	return offer
end

-- Distance à plat (studs) de la plaque à acheter la plus proche (ouverte, pas encore achetée), nil s'il n'y en a pas
-- ou si l'interface est bloquée. Test PS5 du 2026-12-11 : l'achat passe avant « Améliorer » (UpgradeHintRules.YieldToBuy).
function PadGuide.NearestBuyDistance(): number?
	return nearBuy
end

-- Carré face au bouton : achat immédiat, ou refus clair si trop cher (« Encore 12,40 € »).
function PadGuide.Activate()
	local current = offer
	if current == nil then
		return
	end
	if current.ready then
		-- Une pression = un achat : la touche doit être relâchée avant le suivant (PadRules.UpdateArming).
		if arming.key then
			attempt(current.id, current.position)
		end
		return
	end
	local missing = current.price - RefonteView.Number(ATTR.Cents)
	Feedback.Play("Refuse")
	Components.call(deps.hud, "ShakePrompt")
	Components.call(deps.hud, "Refuse", Strings.Fill(S.Prompt.Missing, { amount = Format.Money(missing) }))
end

-- Réponse du serveur à PadBuy.
function PadGuide.OnResult(result: any)
	local id = if typeof(result.padId) == "string" then result.padId else nil
	if id then
		pending[id] = nil
	else
		table.clear(pending)
	end
	local view = if id then views[id] else nil
	local position = if view then view.info.position else RefonteView.CharacterPosition()
	if result.ok then
		lastPurchase = os.clock()
		hintPlayed = false
		-- La consigne change dès l'achat (bandeau du prochain achat, empreintes, panneau) : 2e essai du 2026-12-10.
		if id then
			fresh.bought[id] = os.clock()
		end
		fresh.dirty = true
		local cost = if typeof(result.cost) == "number" then result.cost else 0
		-- Un geste = un son (2026-12-18) : l'objet est déjà là, son son part tout de suite ; la neige de 0,4 s est muette.
		Feedback.Play("Purchase", {
			worldPosition = position,
			sound = "BuildRise",
			text = if cost > 0 then `-{Format.Money(cost)}` else nil,
		})
		-- Nouveau début, lot 3 (DEC-141 point 3, planche 229) : la plaque achetée disparaît dans des étincelles
		-- (calme : simple éclat vert). Drapeau éteint : rien ne change.
		if view and NewStartLayout.IsOn() then
			local info = view.info
			local ok, err = pcall(PadBurst.Play, info.cframe, info.half, info.model)
			if not ok then
				warn(`[PadGuide] étincelles de {info.id} : {err}`)
			end
		end
		-- Lot G2 : un billet part du solde vers la plaque achetée (seulement si elle est à l'écran ; mêmes repères que
		-- le guichet : point du viewport moins l'encart de Roblox).
		local camera = Workspace.CurrentCamera
		if cost > 0 and position and camera then
			local point, onScreen = camera:WorldToViewportPoint(position + Vector3.new(0, 2, 0))
			if onScreen and point.Z > 0 then
				local screenPoint = Vector2.new(point.X, point.Y) - GuiService:GetGuiInset()
				Components.call(deps.hud, "SpendNote", screenPoint, cost)
			end
		end
		task.delay(0.4, function()
			Feedback.Play("BuildRise", { worldPosition = position, mute = true })
		end)
	else
		Feedback.Play("Refuse")
		if result.error == "Funds" then
			Components.call(deps.hud, "ShakePrompt")
		end
		-- Plaque V1 grise : dit quoi faire (« accueille 1 500 clients »), comme les refus lisibles de DEC-064.
		-- DEC-087 : plaque de niveau grise : « accueille 45 000 clients pour ouvrir ce niveau ».
		local levelCount = if result.error == "Locked"
				and id ~= nil
				and VillageLevelText.IsPad(id)
				and view
			then string.match(view.info.condition, "^Clients(%d+)$")
			else nil
		local text = if levelCount
			then Strings.Fill(
				Strings.VillageLevels.NeedClients,
				{ count = VillageText.Count(tonumber(levelCount) or 0) }
			)
			elseif result.error == "Locked" and id ~= nil and VillageText.V1PlateOf(id) ~= nil then Strings.V1Locked(
				if view then view.info.condition else nil
			)
			else Strings.RefonteError(result.error)
		Components.call(deps.hud, "Refuse", text)
	end
end

return PadGuide
