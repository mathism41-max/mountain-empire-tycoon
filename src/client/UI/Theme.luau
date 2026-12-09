--!strict
-- Theme : palette et polices de la charte « Nuit de chalet » (docs/ui/STYLE_GUIDE.md §2 et §3). Propriétaire : ui-ux.
-- Charte propre à Mountain Empire (DEC-009) : panneaux bleu nuit translucides, accents chauds de lanterne.
-- Statut de la charte : proposition, à valider avec l'Art puis par le propriétaire.

local Theme = {}

Theme.Colors = table.freeze({
	Night = Color3.fromHex("1B2A4E"), -- fond des panneaux
	NightDeep = Color3.fromHex("0E1830"), -- ombres, fonds de lignes, voile des fenêtres modales
	Snow = Color3.fromHex("F4F7FB"), -- texte principal, icônes
	Frost = Color3.fromHex("C9D6EA"), -- texte secondaire, éléments inactifs
	Lantern = Color3.fromHex("FFB65C"), -- sélection manette (contour), accent chaud
	Gold = Color3.fromHex("FFC857"), -- récompenses
	Pine = Color3.fromHex("6EE09A"), -- validation
	-- Argent gagné (« +5,00 € », primes, encaissements, gains hors ligne) : vert billet (demande du créateur, 2026-12-09 :
	-- le jeu est passé aux billets). 8,1:1 sur le contour sombre des textes flottants (NightDeep), 6,5:1 sur Night.
	-- Sur le papier du carnet : CarnetTheme.FromNight.Money = ForestInk. À RELIRE par ui-ux.
	Money = Color3.fromHex("4CC765"),
	SignalText = Color3.fromHex("FF9A93"), -- texte de refus
	SignalStroke = Color3.fromHex("FF6B6B"), -- contour de refus
	Glacier = Color3.fromHex("8FD3FF"), -- informations
	-- Charte v0.3 de la refonte (docs/ui/REFONTE_UI.md §2) :
	Wood = Color3.fromHex("8A5A33"), -- cadre des icônes du HUD, des cartes et des fenêtres
	WoodLight = Color3.fromHex("B9824F"), -- reflet du bois
	SignRed = Color3.fromHex("C8282E"), -- enseigne des fenêtres, pastille de nouveauté (texte Neige)
	Glow = Color3.fromHex("6FD0FF"), -- Lueur d'Émile : empreintes, flèche de bord, chevron
	Locked = Color3.fromHex("7C879B"), -- gris des éléments verrouillés (toujours avec cadenas + condition)
})

-- Transparence des panneaux qui portent du texte (multipliée par GuiService.PreferredTransparency).
Theme.PanelTransparency = 0.1

Theme.Fonts = table.freeze({
	Bold = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold),
	Medium = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
})

-- Tailles de texte de référence (écran 1280 x 720, mises à l'échelle par UIScale). Plancher : 18.
Theme.TextSizes = table.freeze({
	Title = 34,
	Subtitle = 26,
	Body = 24,
	Small = 20,
	Floor = 18,
})

return table.freeze(Theme)
