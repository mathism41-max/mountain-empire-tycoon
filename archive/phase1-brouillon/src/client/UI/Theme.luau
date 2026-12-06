--!strict
-- Theme : palette, polices, tailles et durées de l'interface (source unique du style UI). Propriétaire : ui-ux-designer.
-- Couleurs issues de docs/ART_BIBLE.md §2 et §15 ; contrastes et règles d'usage dans docs/ui/STYLE_GUIDE.md.

local Theme = {}

Theme.Colors = table.freeze({
	-- Fond des panneaux : bleu nuit de l'Art Bible, translucide (voir Transparency.Panel).
	PanelBackground = Color3.fromHex("#1B2A4E"),
	PanelStroke = Color3.fromHex("#FFFFFF"),
	TextPrimary = Color3.fromHex("#FFFFFF"),
	TextSecondary = Color3.fromHex("#C9D6EA"), -- neige à l'ombre : texte secondaire
	-- Accents d'état. Versions éclaircies de l'Art Bible pour garder un contraste >= 4,5:1 sur le panneau.
	Success = Color3.fromHex("#6EE09A"), -- gains, validation (vert)
	SuccessFlash = Color3.fromHex("#B8F5CF"), -- éclat bref quand le revenu augmente
	Reward = Color3.fromHex("#FFC857"), -- récompenses, bienvenue (or)
	Error = Color3.fromHex("#FF6B6B"), -- refus, fonds insuffisants (rouge) : barre d'accent, jamais seul porteur du sens
	Neutral = Color3.fromHex("#C9D6EA"),
	ButtonBackground = Color3.fromHex("#1E7B3C"), -- vert de validation assombri : texte blanc lisible (contraste ~5:1)
	ButtonText = Color3.fromHex("#FFFFFF"),
})

Theme.Transparency = table.freeze({
	Panel = 0.15, -- assez opaque pour rester lisible devant la neige (#F4F7FB)
	Stroke = 0.82,
})

Theme.Fonts = table.freeze({
	Bold = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold),
	SemiBold = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold),
	Regular = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Regular),
})

-- Tailles de texte en pixels (TextScaled borné par UITextSizeConstraint). Plancher accessibilité : 14 px.
Theme.TextSize = table.freeze({
	Min = 14,
	BalanceMax = 30,
	IncomeMax = 20,
	ToastTitleMax = 22,
	ToastBodyMax = 17,
	CardTitleMax = 28,
	CardBodyMax = 20,
	ButtonMax = 20,
})

Theme.Corner = table.freeze({
	Panel = UDim.new(0, 12),
	Toast = UDim.new(0, 10),
	Button = UDim.new(0, 10),
})

Theme.Spacing = table.freeze({
	ScreenMargin = 8, -- marge depuis la zone sûre
	Gap = 8, -- espace entre blocs empilés
	PaddingX = 12,
	PaddingY = 6,
	AccentBar = 5, -- largeur de la barre d'état d'un toast
})

-- Cible tactile minimale (px) : boutons et zones interactives.
Theme.MinTouchTarget = 44

Theme.Durations = table.freeze({
	ToastIn = 0.18,
	ToastOut = 0.2,
	ToastSuccess = 3,
	ToastError = 4.5,
	IncomeFlash = 0.9,
	CardIn = 0.22,
	WelcomeAutoClose = 15,
})

Theme.MaxToasts = 3

return table.freeze(Theme)
