--!strict
-- CarnetTheme : jetons de la charte « Carnet d'Émile » (DEC-076, planche 101) : couleurs, polices, tailles, contours, coins, textures attendues de l'Art. Propriétaire : ui-ux.
-- Spécification : docs/ui/STYLE_CARNET_EMILE.md §2 à §5. Remplace peu à peu la charte « Nuit de chalet » (UI/Theme),
-- écran par écran (ordre de migration : STYLE_CARNET_EMILE §7). Valeurs PURES (aucune Instance) : lisibles par les tests.
-- - Matières : papier crème, cuir brun surpiqué, laiton brossé, encre. Tant que les textures de l'Art ne sont pas là
--   (`Assets` vides), UI/CarnetKit les imite avec des dégradés, des contours et des coins.
-- - Contrastes (formule WCAG, calculés, non mesurés en jeu) : Encre sur Papier 12,2:1 ; Encre douce 7,0:1 ;
--   Or d'encre 5,8:1 (assombri le 2026-12-09 : 4,48:1 refusé par Carnet1.spec) ; Vert d'encre 5,1:1 ; Rouge d'encre 5,5:1 ; Gris verrou 4,8:1 ; Fil sur Cuir 5,9:1 ;
--   Or sur Cuir 4,6:1 ; Cuir sur la neige 7,8:1 (le papier seul sur la neige : 1,2:1, d'où le bord de cuir partout).
-- - Jamais la couleur seule (STYLE_GUIDE §1) : verrou = gris + cadenas + raison ; barres = barre + mot du cartouche.

local CarnetTheme = {}

CarnetTheme.Colors = table.freeze({
	-- Papier (faces des plaques, intérieur des médaillons, cartouches)
	Paper = Color3.fromHex("F2E4C4"),
	PaperLight = Color3.fromHex("FAF1DC"), -- haut du dégradé (lumière)
	PaperShade = Color3.fromHex("E2CDA0"), -- bas du dégradé, fond des barres
	PaperEdge = Color3.fromHex("C9AE7C"), -- liseré intérieur du papier
	-- Cuir (bords, médaillons, onglets)
	Leather = Color3.fromHex("6E4326"),
	LeatherLight = Color3.fromHex("8C5833"),
	LeatherDark = Color3.fromHex("45281A"),
	Stitch = Color3.fromHex("EBD7A8"), -- fil de la surpiqûre, texte crème sur le cuir
	-- Laiton brossé (coins, anneaux, rivets)
	Brass = Color3.fromHex("B8924A"),
	BrassLight = Color3.fromHex("E6CC80"),
	BrassDark = Color3.fromHex("7C5C26"),
	-- Encres (texte sur le papier)
	Ink = Color3.fromHex("2F2216"), -- chiffres et titres
	InkSoft = Color3.fromHex("5C4632"), -- texte secondaire
	GoldInk = Color3.fromHex("74500C"), -- chiffres dorés sur le papier (texte : primes, étoiles) ; décor : Brass
	ForestInk = Color3.fromHex("2F6B2A"), -- gains, validation (« +5,00 € »)
	RedInk = Color3.fromHex("A3322A"), -- refus (toujours avec « Impossible : » et l'icône)
	LockedInk = Color3.fromHex("6B6255"), -- éléments verrouillés (toujours avec cadenas + condition)
	-- Dorés (sur le cuir, icônes)
	Gold = Color3.fromHex("E8B840"),
	GoldDeep = Color3.fromHex("C08A22"),
	-- Barres de progression
	RepFill = Color3.fromHex("D9A531"), -- réputation : or
	RepFillLight = Color3.fromHex("F0CB62"),
	LevelFill = Color3.fromHex("4E8A3E"), -- niveau : vert sapin
	LevelFillLight = Color3.fromHex("78B060"),
	-- Sélection manette (fenêtres, lot 3) : contour 3 px + agrandissement 5 %
	Selection = Color3.fromHex("FFD27A"),
	-- Informations (ancien Glacier) sur le papier : bleu d'encre, 5,8:1 sur le Papier (formule WCAG, calculé).
	BlueInk = Color3.fromHex("245A86"),
})

-- Migration des écrans « Nuit de chalet » (STYLE_CARNET_EMILE §7.1 n° 9 et 10, 2026-12-09) : MÊMES clés que
-- UI/Theme.Colors, valeurs du carnet. Un écran migré remplace `local C = Theme.Colors` par
-- `local C = CarnetTheme.FromNight` : les fonds sombres deviennent du papier, les textes clairs de l'encre, les accents
-- des encres foncées (lisibles sur le papier ET comme fond sous un texte papier clair). Les couples fond sombre / texte
-- clair qui restent (enseignes, onglet actif) sont repris à la main ; ce qui n'a pas de couleur explicite (défauts de
-- Components.label, panneaux) est habillé par CarnetKit.DressLive.
local Colors = CarnetTheme.Colors
CarnetTheme.FromNight = table.freeze({
	Night = Colors.Paper,
	NightDeep = Colors.PaperLight,
	Snow = Colors.Ink,
	Frost = Colors.InkSoft,
	Lantern = Colors.GoldInk,
	Gold = Colors.GoldInk,
	Pine = Colors.ForestInk,
	Money = Colors.ForestInk, -- argent gagné : vert d'encre sur le papier (2026-12-09, À RELIRE par ui-ux)
	SignalText = Colors.RedInk,
	SignalStroke = Colors.RedInk,
	Glacier = Colors.BlueInk,
	Wood = Colors.Leather,
	WoodLight = Colors.LeatherLight,
	SignRed = Colors.Leather,
	Glow = Colors.Brass,
	Locked = Colors.LockedInk,
})

-- Menus v2, direction B « panneau de la cabane du gardien » (DEC-113, MENUS_V2 §3) : planches, plaque émaillée,
-- vis, punaises, voyants, ardoise. Contrastes calculés (formule WCAG, non mesurés en jeu) : Fil (Stitch) sur Planche
-- 5,8:1 ; Laiton clair (Colors.BrassLight, « rapporte », lieu mis en avant) sur Planche 5,2:1 (l'Or seul : 4,45:1, refusé) ; titre crème cerné de sombre (Stitch + contour Engrave) sur la planche du haut (HeaderPlank) 5,1:1 (Play du 2026-12-09 ; l'ancien titre sombre gravé faisait 4,0:1 et paraissait flou) ;
-- Craie sur Ardoise 11:1 ; Fil sur le cartouche rouge (Alert) 4,6:1 ; Encre sur Émail 13:1.
-- Aucune valeur n'est égale à une couleur de UI/Theme (CarnetKit.DressLive ne les touche donc jamais).
CarnetTheme.Board = table.freeze({
	Plank = Color3.fromHex("6E4526"), -- planches du tableau (texte Fil, Or)
	PlankAlt = Color3.fromHex("754A29"), -- une planche sur deux, un peu plus claire
	PlankLight = Color3.fromHex("8B5B35"), -- reflet haut des planches
	PlankGap = Color3.fromHex("3A2312"), -- joints entre les planches
	Frame = Color3.fromHex("3E2614"), -- cadre extérieur
	HeaderPlank = Color3.fromHex("7A4D2A"), -- planche du titre, un peu plus claire (titre crème cerné : 5,1:1)
	Engrave = Color3.fromHex("2A170B"), -- lettres gravées
	EngraveLight = Color3.fromHex("C89A63"), -- reflet sous les lettres gravées
	TabWood = Color3.fromHex("5A3820"), -- flèche de direction inactive (texte Fil)
	TabShadow = Color3.fromHex("2E1B0D"),
	Enamel = Color3.fromHex("F6EEDC"), -- plaque émaillée, flèche active
	EnamelShade = Color3.fromHex("E6D8B8"),
	EnamelEdge = Color3.fromHex("3B2A1C"),
	Screw = Color3.fromHex("BFB8A8"),
	ScrewDark = Color3.fromHex("6F675A"),
	Pin = Color3.fromHex("C0392B"), -- tête de punaise
	PinLight = Color3.fromHex("E8665A"),
	Ticket = Color3.fromHex("F3E6C4"), -- forfait, note épinglée
	Tag = Color3.fromHex("E2C98F"), -- étiquette de bagage
	Slate = Color3.fromHex("2F3534"), -- ardoise
	SlateFrame = Color3.fromHex("5A3A20"),
	Chalk = Color3.fromHex("EEEBE2"),
	ChalkYellow = Color3.fromHex("F2DC8A"), -- craie jaune (ce qui demande d'agir)
	ChalkGreen = Color3.fromHex("BDE3A8"), -- craie verte (fait, piste damée)
	SegOff = Color3.fromHex("2B1A0E"), -- voyant éteint
	SegOn = Color3.fromHex("5DBB4C"), -- voyant vert
	SegOnLight = Color3.fromHex("8BD877"),
	SegGold = Color3.fromHex("E9B949"), -- lieu mis en avant, palier maximal
	SegRed = Color3.fromHex("D9534A"), -- critère le plus faible
	Alert = Color3.fromHex("A8302A"), -- cartouche « à améliorer » (texte Fil)
	FocusBand = Color3.fromHex("C08A22"), -- bande du lieu mis en avant (translucide)
	InkSoftLight = Color3.fromHex("D9C79C"), -- texte secondaire sur les planches
})

-- Encres claires (texte posé sur un fond sombre : cuir, encre or, vert d'encre), même rôle que les encres foncées.
CarnetTheme.LightInks = table.freeze({
	Ink = Colors.Stitch,
	InkSoft = Color3.fromHex("D9C79C"),
	GoldInk = Colors.Gold,
	ForestInk = Color3.fromHex("A8D98F"),
	RedInk = Color3.fromHex("F2A39A"),
	BlueInk = Color3.fromHex("A9CFF0"),
	LockedInk = Color3.fromHex("C9C0B0"),
})

-- Polices gratuites de Roblox (aucun import, STYLE_CARNET_EMILE §3) :
-- - Hand : Kalam Bold, écriture manuscrite lisible (titres, étiquettes, cartouches). Repli de la famille : Patrick Hand.
-- - Numbers : Merriweather Bold, chiffres d'imprimerie à l'encre (argent, réputation, niveau).
-- - Body : Builder Sans Medium (texte courant, déjà utilisé partout : lisible à 2-3 m).
CarnetTheme.Fonts = table.freeze({
	Hand = Font.new("rbxasset://fonts/families/Kalam.json", Enum.FontWeight.Bold),
	Numbers = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold),
	Body = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
	BodyBold = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold),
	-- Menus v2 (DEC-113) : titres gravés du tableau de bois (Oswald) ; tampons et étiquettes tapées (Special Elite).
	Engraved = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
	Stamp = Font.new("rbxasset://fonts/families/SpecialElite.json", Enum.FontWeight.Regular),
})

-- Tailles de texte (référence 1280 × 720, UIScale). Plancher 18 (lisible à 2-3 m sur télé 1080p).
CarnetTheme.TextSizes = table.freeze({
	Number = 26, -- argent, réputation, niveau
	Label = 18, -- étiquettes des médaillons, cartouches
	Title = 30, -- titres manuscrits des fenêtres (lot 3)
	Body = 22,
	Floor = 18,
})

-- Contours et coins (pixels de référence).
CarnetTheme.Strokes = table.freeze({
	LeatherEdge = 2, -- bord extérieur du cuir (Cuir sombre)
	Stitch = 1, -- surpiqûre provisoire (trait continu translucide en attendant la texture)
	StitchTransparency = 0.35,
	BrassRing = 0.08, -- anneau de laiton des médaillons : part du diamètre (disque de laiton sous le cuir, rien hors cadre)
	Track = 1, -- contour des barres
})

CarnetTheme.Corners = table.freeze({
	Plate = 8, -- coin du cuir des plaques (px)
	Paper = 4, -- coin du papier intérieur (px)
	Tab = 5, -- cartouches et étiquettes (px)
	BrassCorner = 10, -- côté d'un coin de laiton (px)
})

-- Dimensions du HUD (pixels de référence) : volontairement PLUS PETITES que la planche (choix du créateur).
-- 4e essai du créateur (PS5, 2026-12-10) : argent seul en haut au centre, nettement plus grand (plaque 320 × 60, chiffres
-- 40 = 60 px à 1080p) ; réputation et niveau compacts en haut à droite (44 px) ; Réveil et prochain achat sur UNE ligne
-- fine (32) sous l'argent.
CarnetTheme.Sizes = table.freeze({
	PlateHeight = 44, -- réputation, niveau
	MoneyWidth = 320, -- avant : 212 × 44, chiffres 26 plafonnés à 26 px écran (trop petit à la télé)
	-- Test PS5 du créateur (2026-12-10, « l'argent est l'info n° 1 ») : plaque 60 -> 68 de haut (même largeur : sinon
	-- réputation et niveau passent sur une 2e rangée sur PC), chiffre en taille FIXE 52 (76 % de la plaque, 78 px à
	-- 1080p ; CarnetKit.FillText : réduit seulement si le montant est trop long).
	MoneyHeight = 68,
	MoneyText = 52,
	-- Cartouche des skieurs sous l'argent (« 125 SKIEURS », info n° 2) : 22 -> 34 de haut, texte fixe 26 (au niveau
	-- des chiffres de la réputation ; le cartouche des autres plaques garde TabHeight).
	MoneyTabHeight = 34,
	MoneyTabText = 26,
	-- Gains par minute sous l'argent (DEC-162, test PS5 des cousins, 2026-12-12) : « +12 €/min » en grand, vert
	-- (UI/IncomeLine) ; papier bordé de cuir, sous le cartouche des skieurs. Texte 30 = 45 px à 1080p.
	IncomeHeight = 40,
	IncomeText = 30,
	IncomeGap = 4, -- écart entre le cartouche des skieurs et la ligne des gains
	ReputationWidth = 196,
	LevelWidth = 140,
	PlateGap = 12,
	LineHeight = 32, -- ligne fine du Réveil (et de l'objectif long) sous l'argent
	LineText = 18, -- plancher TV (27 px à 1080p)
	LineGap = 6, -- écart entre la bande du haut et la ligne fine
	TabHeight = 22, -- cartouche sous une plaque (« RÉPUTATION », « 21 SKIEURS », « 120 / 300 XP »)
	TabOverlap = 6, -- le cartouche passe sous le bas de la plaque
	BarHeight = 6, -- petite barre qui se remplit (réputation, niveau)
	Medallion = 64, -- diamètre d'un médaillon (colonne gauche, Paramètres sur console) ; Play du 2026-12-09 : 54 trop petit
	-- Colonne gauche (Boutique, Construire, Carte, Ma station, Quêtes) : test PS5 du créateur (2026-12-10) : +12,5 %
	-- (64 -> 72) ; elle rétrécit encore jusqu'à MedallionMin si l'écran est bas (CarnetRules.Column).
	ColumnMedallion = 72,
	MedallionMin = 48, -- écran bas (chat ouvert, fenêtre courte) : la colonne rétrécit jusqu'à ce diamètre
	MedallionLabelWidth = 150,
	MedallionLabelHeight = 22,
	MedallionLabelGap = 0.1, -- étiquette SOUS le médaillon, à 10 % du diamètre (plus de chevauchement)
	ColumnSpacing = 10, -- écart entre le bas d'une étiquette et le médaillon suivant
	ColumnSpacingMin = 4,
	ColumnBottomFree = 24, -- bas gauche laissé libre sous la colonne (la ligne du Guide des Neiges est à droite)
	ChatGap = 12, -- écart sous la fenêtre du chat de Roblox (PC, mobile)
	SafeX = 64, -- zone sûre télé (5 % de 1280)
	SafeY = 36, -- zone sûre télé (5 % de 720)
	BandGap = 10, -- écart entre la bande du haut et ce qui se pose dessous (planche du Réveil, cartes)
	RobloxButton = 44, -- taille réelle (px écran) des boutons de la barre de Roblox, à confirmer en Play
	RobloxGap = 12, -- écart réel (px écran) après la zone des boutons de Roblox
})

-- Textures à recevoir de l'Art (STYLE_CARNET_EMILE §6). Vide : matière imitée par UI/CarnetKit. Renseigner l'id suffit.
-- `slice` : SliceCenter (pixels de l'image) pour les images étirées en 9 parties.
CarnetTheme.Assets = table.freeze({
	Paper = table.freeze({ image = "", slice = Rect.new(24, 24, 232, 232) }), -- papier crème 256 × 256, bords nets
	Leather = table.freeze({ image = "", slice = Rect.new(20, 20, 236, 236) }), -- cuir surpiqué 256 × 256
	BrassCorner = table.freeze({ image = "" }), -- coin de laiton 64 × 64 (haut gauche ; tourné pour les 3 autres)
	-- Médaillon vide de l'Art (MET_Icon_Medallion.png, 512 × 512, livré le 2026-12-09, commit ab176a8 de prototype-d3) :
	-- cuir surpiqué, rivets, filet de laiton, disque de papier utile 66 %. Icône posée dessus à 58 % du diamètre.
	Medallion = table.freeze({ image = "" }),
	Tab = table.freeze({ image = "", slice = Rect.new(12, 12, 116, 52) }), -- étiquette papier 128 × 64
})

return table.freeze(CarnetTheme)
