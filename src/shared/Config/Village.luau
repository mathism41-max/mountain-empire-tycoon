--!strict
-- Village (Config) : aspect du village de montagne (docs/design/VILLAGE.md v1.1 §3.2, §6, §9) : modèle de l'Art de chaque étape, blocs de secours (greybox) en attendant l'Art, effet d'apparition, échafaudages, maisons endormies, portails du tunnel, voie, petit train. Propriétaire : lead-luau-developer.
--
-- Valeurs de jeu : Config/EconomyVillage ; positions et emprises : Config/ValleyTemplate.Village.
-- Repère d'un bâtiment (comme le grand chalet, VILLAGE.md §9) : origine = centre de l'emprise de son emplacement, au
-- sol (rayon sur le terrain), façade vers -Z local (cran du site), +Y vers le haut ; studs. Les étapes d'un bâtiment
-- partagent cette origine et S'AJOUTENT. Un modèle de l'Art `MET_Assets.Village.MET_Village_<Nom>` est posé par son
-- pivot sur l'origine de la pièce ; s'il manque, les boîtes grises de la pièce (sans collision) le remplacent.

export type VillageBox = {
	center: Vector3, -- studs, repère de la pièce
	size: Vector3,
	color: Color3?, -- gris par défaut
	neon: boolean?, -- lueur (fenêtres, croix du poste de secours)
}

-- Une pièce : un modèle de l'Art (chemin « Village/MET_Village_<Nom> ») posé en `at` (repère du bâtiment, tourné de
-- `yaw` degrés), ou ses boîtes grises.
export type VillagePiece = { asset: string, at: Vector3, yaw: number?, boxes: { VillageBox } }

-- "Rise" : sort de la neige (monte de sa hauteur) ; "Drop" : descend en place de 8 studs (étage, toit, verrière).
export type VillageAppear = "Rise" | "Drop"

export type VillageLook = {
	appear: VillageAppear,
	pieces: { VillagePiece },
	lamps: boolean?, -- éclairage : la pièce est répétée sur chaque lampadaire (ValleyTemplate.Village.Lamps)
}

export type TrainConfig = {
	-- Modèles de l'Art (docs/reports/import-village-train-2026-12-08.md) : pivot au milieu des bogies, au haut du rail,
	-- LookVector = sens de la marche ; attribut HalfLength (pivots chaînés à HalfLength(avant) + HalfLength(arrière),
	-- jeu 0). S'il en manque un : locomotive et voitures grises.
	LocoAsset: string,
	CarAsset: string,
	PeriodSeconds: number, -- un passage toutes les 90 s
	StopSeconds: number, -- arrêt si la gare existe (étape 1)
	SpeedStuds: number, -- vitesse de croisière (studs/s)
	BrakeStuds: number, -- distance de freinage et d'accélération autour de l'arrêt
	HideBehindStuds: number, -- voiture masquée dès qu'elle dépasse ce fond derrière la façade d'un portail
	VisibleStuds: number, -- train masqué au-delà de cette distance de la caméra
	CarsBase: number, -- voitures (2)…
	CarsAfterPlate: string, -- …une de plus après cette plaque (horloge de la gare)
	PhasePerValley: number, -- décalage (s) entre les trains des vallées voisines
	LocoSize: Vector3, -- greybox (X largeur, Y hauteur, Z longueur)
	CarSize: Vector3,
	Gap: number, -- studs entre deux voitures
}

local GREY = Color3.fromRGB(150, 150, 150)
local WOOD = Color3.fromRGB(140, 110, 85)
local ROOF = Color3.fromRGB(95, 85, 80)
local RED = Color3.fromRGB(200, 40, 46) -- #C8282E, signalétique des secours (Art Bible)
local WHITE = Color3.fromRGB(242, 242, 238) -- #F2F2EE
local ICE = Color3.fromRGB(190, 225, 240)
local FIR = Color3.fromRGB(60, 95, 70)
local WARM = Color3.fromRGB(255, 182, 92) -- #FFB65C : fenêtres chaudes
local STONE = Color3.fromRGB(125, 125, 130)

local function box(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number, color: Color3?): VillageBox
	return table.freeze({ center = Vector3.new(cx, cy, cz), size = Vector3.new(sx, sy, sz), color = color })
end

local function glow(cx: number, cy: number, cz: number, sx: number, sy: number, sz: number, color: Color3): VillageBox
	return table.freeze({ center = Vector3.new(cx, cy, cz), size = Vector3.new(sx, sy, sz), color = color, neon = true })
end

local function piece(name: string, at: Vector3?, boxes: { VillageBox }, yaw: number?): VillagePiece
	return table.freeze({
		asset = `Village/MET_Village_{name}`,
		at = at or Vector3.zero,
		yaw = yaw,
		boxes = table.freeze(boxes),
	})
end

local function look(appear: VillageAppear, pieces: { VillagePiece }, lamps: boolean?): VillageLook
	return table.freeze({ appear = appear, pieces = table.freeze(pieces), lamps = lamps })
end

-- Igloos : disposition de l'Art (docs/reports/import-village-igloo-2026-12-08.md, « Disposition proposée ») : étape 1
-- en arc au fond de l'emprise, entrées vers le centre ; étape 2 : bar au centre (comptoir côté rue) et 2 igloos.
local function igloo(x: number, z: number, yaw: number): VillagePiece
	return piece("Igloo", Vector3.new(x, 0, z), { box(0, 3.5, 0, 9, 7, 9, WHITE) }, yaw)
end

-- Une entrée par plaque de Config/EconomyVillage.Plates (même identifiant ; Village.spec le vérifie).
local PLATES: { [string]: VillageLook } = {
	Gate = look("Rise", {
		piece("Gate", nil, {
			box(-16, 7, 0, 4, 14, 6, WOOD),
			box(16, 7, 0, 4, 14, 6, WOOD),
			box(0, 12.5, 0, 36, 3, 8, ROOF),
		}),
	}),
	Station1 = look("Rise", {
		piece("Station_1", nil, { box(0, 0.5, 4, 64, 1, 20, STONE), box(0, 6, 8, 24, 10, 8, WOOD) }),
	}),
	Station2 = look("Drop", { piece("Station_2", nil, { box(0, 9, -4, 40, 18, 14, WOOD) }) }),
	Station3 = look("Drop", {
		piece("Station_3", nil, { box(0, 23, -4, 6, 10, 6, ROOF), box(0, 12, 8, 40, 1, 12, ICE) }),
	}),
	-- Boutiques : maison commune MET_Village_Shop + vitrine propre à chaque plaque, au même pivot (fiche de l'Art).
	Shop1 = look("Rise", {
		piece("Shop", nil, { box(0, 8, 0, 22, 16, 18, WOOD) }),
		piece("ShopVitrine_Souvenirs", nil, {}),
	}),
	Shop2 = look("Rise", { piece("Shop", nil, { box(0, 8, 0, 22, 16, 18, WOOD) }), piece("ShopVitrine_Ski", nil, {}) }),
	Shop3 = look("Rise", {
		piece("Shop", nil, { box(0, 8, 0, 22, 16, 18, WOOD) }),
		piece("ShopVitrine_Cheese", nil, {}),
	}),
	Lodge1 = look("Rise", { piece("Lodge", nil, { box(0, 10, 0, 22, 20, 22, WOOD) }) }),
	Lodge2 = look("Rise", { piece("Lodge", nil, { box(0, 10, 0, 22, 20, 22, WOOD) }) }),
	Lodge3 = look("Rise", { piece("Lodge", nil, { box(0, 10, 0, 22, 20, 22, WOOD) }) }),
	Cafe = look("Rise", {
		piece("Cafe", nil, { box(0, 8, 3, 26, 16, 14, WOOD), box(0, 0.5, -7, 26, 1, 8, WOOD) }),
	}),
	-- Poste de secours (DEC-063) : façade rouge, pastille à croix blanche sur le toit (lisible du dessus).
	Rescue = look("Rise", {
		piece("Rescue", nil, {
			box(0, 7, 0, 22, 14, 18, RED),
			glow(0, 14.3, 0, 6, 0.6, 2, WHITE),
			glow(0, 14.3, 0, 2, 0.6, 6, WHITE),
		}),
	}),
	Fountain = look("Rise", {
		piece("Fountain", nil, { box(0, 1.5, 0, 14, 3, 14, STONE), box(0, 5, 0, 3, 6, 3, ICE) }),
	}),
	XmasTree = look("Rise", { piece("Tree", nil, { box(0, 2, 0, 2, 4, 2, WOOD), box(0, 17, 0, 9, 26, 9, FIR) }) }),
	Bandstand = look("Rise", {
		piece("Bandstand", nil, {
			box(0, 1, 0, 20, 2, 20, WOOD),
			box(0, 6, 0, 2, 8, 2, WOOD),
			box(0, 11, 0, 20, 2, 20, ROOF),
		}),
	}),
	Resto1 = look("Rise", { piece("Resto_1", nil, { box(0, 9, 2, 38, 18, 26, WOOD) }) }),
	Resto2 = look("Drop", {
		piece("Resto_2", nil, { box(0, 0.5, -13, 38, 1, 6, WOOD), box(14, 22, 6, 4, 8, 4, STONE) }),
	}),
	Rink1 = look("Rise", { piece("Rink_1", nil, { box(-6, 0.3, 0, 56, 0.6, 44, ICE) }) }),
	Rink2 = look("Rise", { piece("Rink_2", nil, { box(29, 7, 0, 12, 14, 20, WOOD) }) }),
	Inn1 = look("Rise", { piece("Inn_1", nil, { box(0, 7, 0, 54, 14, 38, WOOD) }) }),
	Inn2 = look("Drop", { piece("Inn_2", nil, { box(0, 19, 0, 54, 10, 38, WOOD) }) }),
	Inn3 = look("Drop", { piece("Inn_3", nil, { box(0, 28, 0, 56, 8, 40, ROOF) }) }),
	Igloo1 = look("Rise", { igloo(-15, 8, -28), igloo(0, 12, 0), igloo(15, 8, 28) }),
	Igloo2 = look("Rise", {
		piece("IceBar", Vector3.new(0, 0, -7), { glow(0, 3.5, 0, 16, 7, 12, ICE) }),
		igloo(-17, -10, -15),
		igloo(17, -10, 15),
	}),
	-- Éclairage : un lampadaire par position de ValleyTemplate.Village.Lamps (repère de la vallée, pas du bâtiment).
	StreetLights = look("Rise", {
		piece("StreetLamp", nil, { box(0, 5, 0, 0.8, 10, 0.8, ROOF), glow(0, 10.3, 0, 1.6, 1, 1.6, WARM) }),
	}, true),
}

local Village = {
	FolderName = "Village", -- Station/Village (bâtiments du joueur) et Valley_<i>/Village (décor fixe de la vallée)
	Plates = table.freeze(PLATES),
	AppearSeconds = 0.4, -- « sortie de neige » (effet joué par les clients, Controllers/VillageController)
	AppearDropStuds = 8,
	AppearWindowSeconds = 2.5, -- un client ne joue l'effet que si l'achat date de moins de 2,5 s
	-- Échafaudages et tas (§3.2 point 4) : visibles dès la 1re étape d'un bâtiment à plusieurs étapes, retirés à sa
	-- dernière ; positions dans le repère du bâtiment. 2026-12-08 : modules du grand chalet réutilisés (fiches de
	-- l'auberge et du restaurant) ; si le modèle de la 1re étape porte des repères `Scaffold_<n>` / `Pile_<n>`, ils
	-- remplacent `Scaffolds` (Utilities/VillageMarkers, VillageArtRules.ScaffoldLayout), tas n° n = ScaffoldPiles[n].
	Scaffold = table.freeze({
		asset = "Buildings/MET_SummitChalet_Scaffold_A",
		at = Vector3.zero,
		boxes = table.freeze({ box(0, 10, 0, 8, 20, 3.64, WOOD) }),
	}) :: VillagePiece,
	Pile = table.freeze({
		asset = "Buildings/MET_SummitChalet_Piles_A",
		at = Vector3.zero,
		boxes = table.freeze({ box(0, 1.2, 0, 8.6, 2.4, 6.9, STONE) }),
	}) :: VillagePiece,
	ScaffoldPiles = table.freeze({
		Default = table.freeze({ "Buildings/MET_SummitChalet_Piles_A", "Buildings/MET_SummitChalet_Piles_B" }),
		Inn = table.freeze({ "Buildings/MET_SummitChalet_Piles_A", "Buildings/MET_SummitChalet_Piles_B" }), -- pierres, rondins
		Resto = table.freeze({ "Buildings/MET_SummitChalet_Piles_B" }), -- rondins sur la future terrasse
	}) :: { [string]: { string } },
	Scaffolds = table.freeze({
		Station = table.freeze({ Vector3.new(-26, 0, 10), Vector3.new(26, 0, 10) }),
		Rink = table.freeze({ Vector3.new(29, 0, -14), Vector3.new(29, 0, 14) }),
		Resto = table.freeze({ Vector3.new(-21, 0, 12), Vector3.new(21, 0, 12) }),
		Inn = table.freeze({ Vector3.new(-30, 0, 16), Vector3.new(30, 0, 16) }),
		Igloo = table.freeze({ Vector3.new(-20, 0, 0), Vector3.new(20, 0, 0) }),
	}) :: { [string]: { Vector3 } },
	-- Maison endormie (§3.2 point 6) : volets clos ; réveillée = fenêtres chaudes (`Windows`, lueur #FFB65C).
	House = piece("HouseSleeping", nil, {
		box(0, 8, 0, 22, 16, 22, WOOD),
		box(0, 18, 0, 24, 4, 24, ROOF),
	}),
	-- Maisons de lotissement (DEC-068, décision du créateur : reprendre les maisons d'habitation DÉJÀ FAITES, pas de repli gris).
	-- Deux modèles existants, même emprise 24 x 24 studs : la maison endormie (1 800 triangles) et le chalet d'hôtes
	-- (3 208). `LotLodges` : numéros de maison (1 à 6) d'un lotissement qui prennent le chalet, pour que les lotissements ne
	-- se ressemblent pas ; 4 chalets en tout. Budget : 118 800 + 32 x 1 800 + 4 x 3 208 = 189 232 triangles <= 190 000 (le
	-- QA mesure sur PS5 ; repli : lotissements 5 et 6 coupés au-delà de 350 studs).
	HouseLot = piece("HouseSleeping", nil, {
		box(0, 8, 0, 22, 16, 22, WOOD),
		box(0, 18, 0, 24, 4, 24, ROOF),
	}),
	LodgeLot = piece("Lodge", nil, { box(0, 10, 0, 22, 20, 22, WOOD) }),
	LotLodges = table.freeze({
		Lot2 = table.freeze({ 2 }),
		Lot4 = table.freeze({ 5 }),
		Lot5 = table.freeze({ 2 }),
		Lot6 = table.freeze({ 5 }),
	}) :: { [string]: { number } },
	HouseWindows = box(0, 8, -11.2, 14, 4, 0.4, Color3.fromRGB(70, 60, 55)),
	HouseWindowsAwakeColor = WARM,
	-- Portail du tunnel (asset 116039524445648, docs/reports/import-village-tunnel-portal-2026-12-08.md) : pivot = milieu
	-- du bas de l'ouverture, dans le plan de la façade, LookVector côté village. Terrain creusé (FillBlock Air) dans la
	-- boîte CarveCenter / CarveSize (attributs du modèle ; repli : valeurs de la fiche) AVANT la pose.
	PortalAsset = "Village/MET_Village_TunnelPortal_A",
	PortalCarveCenter = Vector3.new(0, 11.85, 14.05),
	PortalCarveSize = Vector3.new(21, 23.7, 20.1),
	PortalGreybox = table.freeze({
		box(-16.5, 15.15, 1.4, 15, 30.3, 5.2, STONE),
		box(16.5, 15.15, 1.4, 15, 30.3, 5.2, STONE),
		box(0, 26.15, 1.75, 18, 8.3, 4.5, STONE),
	}),
	-- Voie (greybox, décor : 2 rails le long de Sculpt.RailFrom -> RailTo) tant que MET_Village_TrackTunnel manque.
	RailGauge = 4, -- studs entre les rails (écartement des modèles du train de l'Art, attribut Gauge)
	RailSize = Vector2.new(0.6, 0.6), -- section d'un rail (studs)
	Train = table.freeze({
		LocoAsset = "Village/MET_Village_Train_Loco",
		CarAsset = "Village/MET_Village_Train_Car",
		PeriodSeconds = 90,
		StopSeconds = 12,
		SpeedStuds = 25,
		BrakeStuds = 50,
		HideBehindStuds = 24,
		VisibleStuds = 800,
		CarsBase = 2,
		CarsAfterPlate = "Station3",
		PhasePerValley = 13,
		LocoSize = Vector3.new(10, 10, 16),
		CarSize = Vector3.new(10, 8.5, 14),
		Gap = 1.5, -- greybox seulement (modèles de l'Art : 0)
	}) :: TrainConfig,
	PlaceholderColor = GREY,
	-- Détails des modèles de l'Art (2026-12-08, client seul : Controllers/VillageDetailsController ; aucun réseau).
	-- Repères et pièces : fiches docs/reports/import-village-*-2026-12-08.md.
	Details = table.freeze({
		TickSeconds = 0.25, -- horloge, nuit, patineurs : contrôle 4 fois par seconde
		CutStuds = 300, -- au-delà de la caméra : rien n'est mis à jour (horloge, patineurs, assis)
		-- Horloge de la gare (étape 3) : aiguilles `_HourHand` / `_MinuteHand` autour de `ClockAxis` (heure du cycle).
		ClockStart = 12.25, -- heure montrée par l'Art (12 h 15)
		-- Cloche (`Bell`) : un coup toutes les BellEveryHours heures du cycle (1 h de jeu ≈ 50 s), si la caméra est à
		-- moins de BellCutStuds. Identifiant vide = silence.
		BellSoundId = "rbxassetid://9114826593", -- cloche de remontée (UI/FeedbackSounds.StationOpen)
		BellEveryHours = 3,
		BellVolume = 0.5,
		BellCutStuds = 200,
		-- Grand sapin : guirlandes (`*Garland*`) et étoile (`*Star*`) allumées la nuit (Neon), éteintes le jour.
		TreeDayColor = Color3.fromRGB(70, 60, 45),
		-- Fontaine : `*_Frozen_*` (stalactites) en fondu à l'achat.
		FrozenFadeSeconds = 0.6,
		-- Poste de secours : `*_Cross_*` en Neon (croix allumée, attribut CrossLit). Pas de PointLight en plus : budget
		-- des lumières du village (Life.MaxLights, §10) tenu par VillageLifeController.
		-- Kiosque : son au repère `Music` (portée ≤ 150 studs, §10). Identifiant vide = silence (accepté).
		MusicSoundId = "",
		MusicVolume = 0.4,
		MusicRollOff = 150,
		-- Patinoire : patineurs (silhouettes locales) sur des cercles autour de `Center`, un par repère `Skate_<n>`.
		SkaterSpeed = 9, -- studs/s
		MaxSkaters = 6,
		-- Clients assis (silhouettes locales) aux repères `Seat_<n>` : au plus SeatedPerPlate[plaque].
		SeatedPerPlate = table.freeze({ Cafe = 3, Resto2 = 4, Igloo2 = 4 }) :: { [string]: number },
		Colors = table.freeze({
			Color3.fromRGB(70, 90, 140),
			Color3.fromRGB(150, 60, 50),
			Color3.fromRGB(60, 110, 80),
			Color3.fromRGB(200, 160, 60),
			Color3.fromRGB(110, 90, 70),
			Color3.fromRGB(170, 80, 130),
		}),
	}),
	-- Cinématiques « Le village se réveille » / « Le village renaît » (CINEMATIQUES_VILLAGE §5.1) : pendant ce temps
	-- après VillageOpened et après le 25e achat, le SERVEUR refuse achats et déplacements du village ("Busy"), comme
	-- le sommet (fenêtre fixe : le serveur ne sait pas si le client a passé la cinématique).
	CinematicLockSeconds = 14, -- 8 s + attente de la fumée du dernier bâtiment (≈ 2,9 s, VillageLifeController) + chargement (≤ 3 s)
	-- Effets vivants (VILLAGE.md §3.1 dernière colonne, §6, §10 ; lot 2) : CLIENT seul (VillageLifeController), aucun
	-- réseau. Repères de l'Art (§9) : `Sign` (enseigne), `Smoke_*` (fumée), `Lights_*` (lumières chaudes),
	-- `Garland*` (guirlandes du sapin), `ShuttersClosed` / `ShuttersOpen` (maison endormie) ; sans eux, repli greybox.
	Life = table.freeze({
		ShowSeconds = 10, -- l'effet vivant d'un achat se joue dans les 10 s
		-- Enseignes : textes dans Strings.Village.Signs (ui-ux, clé = plaque qui pose l'enseigne), posées en SurfaceGui.
		SignSize = Vector2.new(10, 2.4), -- studs (repli sans repère `Sign` : en haut de la façade)
		SignTextColor = WARM,
		SignBackColor = Color3.fromRGB(58, 44, 34),
		-- Fumée de cheminée (budget : 8 émetteurs par village, priorité aux plaques puis aux maisons).
		Smoke = table.freeze({
			Lodge1 = true,
			Lodge2 = true,
			Lodge3 = true,
			Cafe = true,
			Resto1 = true,
			Resto2 = true,
			Inn1 = true,
			School3 = true, -- V1-2 : cheminée de l'école (repère Smoke_1), Station/V1
			Hotel3 = true, -- V1-4 : cheminées de l'hôtel (repères Smoke_1 / Smoke_2), Station/V1
			AltBar2 = true, -- V1-3 : poêle du bar d'altitude (repère Smoke_1), Station/V1
			Treehouse2 = true, -- V1-3 : poêle de la cabane (repère Smoke_1), Station/V1
		}) :: { [string]: boolean },
		SmokeRate = 4, -- particules / s (≤ 10, §10)
		-- Fenêtres chaudes : lumières aux repères `Lights_*` de l'Art ; repli greybox : bande lumineuse sur la façade.
		Warm = table.freeze({
			Station2 = true,
			Shop1 = true,
			Shop2 = true,
			Shop3 = true,
			Lodge1 = true,
			Lodge2 = true,
			Lodge3 = true,
			Cafe = true,
			Rescue = true,
			Resto1 = true,
			Inn1 = true,
			Inn2 = true,
			Igloo1 = true,
			Igloo2 = true,
			School2 = true, -- V1-2 : accueil de l'école (repères Lights_3 / Lights_4), Station/V1
			School3 = true,
			Hotel2 = true, -- V1-4 : porte-fenêtres (repères Lights_3 / Lights_4), Station/V1
			Hotel3 = true, -- V1-4 : porche, balcons, lanternes (repères Lights_5 à Lights_10)
			AltBar2 = true, -- V1-3 : guichet et lanternes du bar (repères Lights_2 à Lights_4), Station/V1
			Treehouse2 = true, -- V1-3 : fenêtres chaudes de la cabane (repères Lights_2 / Lights_3), Station/V1
		}) :: { [string]: boolean },
		WarmColor = WARM,
		-- « Chez Mamie Jo » (CINEMATIQUES_VILLAGE C5, décision du Studio Director) : une seule fenêtre chaude, dès le
		-- début, dans la maison endormie la plus proche de la place (ValleyTemplate.Village.Houses[6], (13,8 ; -263,2) depuis DEC-068, côté est) ;
		-- lueur seule (ni fumée ni volets), client seul, 0 octet, hors du compte des maisons réveillées.
		GrandmaHouse = 6,
		MaxLights = 24, -- PointLight par village (§10), sans ombre
		-- M2 (revue QA) : quotas de lumières par genre (somme = MaxLights), lumières des modèles de l'Art comprises ; au
		-- plus une lumière par étape (Plates), par lampadaire sur LampLightEvery (Lamps), par maison réveillée (Houses).
		-- Revue QA éclairage du 2026-12-09 (M2) : lanternes des plaques (UI/PadGuide, une PointLight par plaque
		-- disponible) dans le même budget : quota Pads pris sur Plates (12 -> 8). Rien d'autre n'allume de PointLight
		-- dans une vallée côté client (Utilities/LightQuota).
		LightQuota = table.freeze({ Plates = 8, Pads = 4, Lamps = 4, Houses = 6, Tree = 1, Grandma = 1 }),
		MaxEmitters = 8, -- émetteurs de particules par village (§10)
		LightRange = 14, -- studs (≤ 16, §10)
		LightBrightness = 1.2,
		LightsCutStuds = 300, -- lumières coupées au-delà (§10)
		ParticlesCutStuds = 600, -- particules coupées au-delà (§10)
		-- Lampadaires : allumés un par un en descendant la rue ; une lumière sur LampLightEvery (budget des lumières).
		LampStepSeconds = 0.5,
		LampLightEvery = 4, -- M2 (revue QA) : 4 lumières pour 16 lampadaires (quota Lamps)
		-- Grand sapin : guirlande allumée de bas en haut, étoile au sommet (repli greybox : ampoules en spirale).
		Garland = table.freeze({
			Bulbs = 24,
			Turns = 3,
			Seconds = 3,
			BulbSize = 0.7,
			Colors = table.freeze({ WARM, Color3.fromRGB(220, 60, 60), Color3.fromRGB(240, 240, 220) }),
			StarColor = Color3.fromRGB(255, 220, 120),
		}),
		-- Voyageurs du train (§6) : silhouettes côté client, au plus 4 par vallée (2 + étapes de la gare), coupées au-delà
		-- de 400 studs ; sortent par la façade de la gare (côté village), rejoignent la Grand-Rue (x = 0) et la montent
		-- jusqu'à la porte, puis disparaissent.
		Travellers = table.freeze({
			Max = 4,
			Base = 2, -- + étapes de la gare possédées
			SpeedStuds = 12,
			SpawnGapSeconds = 0.8,
			CutStuds = 400,
			DoorMeters = -342, -- z de la sortie : 2,2 m devant la façade de la gare (site à -349,8 m, 28 studs de fond : -344,2 m)
			GateMeters = -132, -- z où ils disparaissent (porte du village, -130 m)
			-- Place ronde : contournement de la fontaine (x = 0) par x = +5,5 m, entre la fontaine et le kiosque, de
			-- 12 m avant à 12 m après son centre (ValleyTemplate.Village.PlazaCenter).
			PlazaDetourMeters = 5.5,
			PlazaDetourSpanMeters = 12,
			SampleStuds = 12, -- pas des rayons sur le terrain (hauteur du chemin, mise en cache par vallée et gare)
			Colors = table.freeze({
				Color3.fromRGB(70, 90, 140),
				Color3.fromRGB(150, 60, 50),
				Color3.fromRGB(60, 110, 80),
				Color3.fromRGB(110, 90, 70),
			}),
		}),
	}),
}

assert(Village.AppearSeconds > 0 and Village.AppearWindowSeconds > Village.AppearSeconds, "[Config.Village] apparition")
local train = Village.Train
assert(
	train.PeriodSeconds > train.StopSeconds and train.SpeedStuds > 0 and train.BrakeStuds > 0,
	"[Config.Village] train : période > arrêt, vitesse et freinage > 0"
)

local life = Village.Life
assert(life.MaxLights <= 24 and life.MaxEmitters <= 8 and life.LightRange <= 16, "[Config.Village] budgets du §10")
local quota = 0
for _, n in life.LightQuota do
	quota += n
end
assert(quota == life.MaxLights, "[Config.Village] quotas de lumières = MaxLights")
assert(life.SmokeRate <= 10 and life.Travellers.Max <= 4, "[Config.Village] fumée ≤ 10 / s, voyageurs ≤ 4")
assert(life.GrandmaHouse >= 1 and life.GrandmaHouse <= 12, "[Config.Village] maison de Mamie Jo : 1..12")
assert(Village.CinematicLockSeconds >= 8, "[Config.Village] verrou ≥ durée des cinématiques (8 s)")

return table.freeze(Village)
