--!strict
-- SaveBannerRules : règles PURES du bandeau « Sauvegarde en attente » (relecture QA SAV-02, 2026-12-11) : états du bandeau d'après l'attribut Player SavePending, et place à l'écran (dans la rangée du haut entre Paramètres et l'argent, sinon sous la bande du haut). Propriétaire : ui-ux.
-- Spécification : docs/ui/SAUVEGARDE_EN_ATTENTE.md. Affichage : UI/SaveBanner. Testé par tests/unit/SaveBanner.spec.
-- Contrat (Types/ClientContract, PlayerAttributes.SavePending) : true = en attente (2 écritures ratées de suite),
-- false = rétablie, absent = jamais en attente. Affichage seulement : le client ne décide rien.

local SaveBannerRules = {}

export type Phase = "Hidden" | "Pending" | "Saved"

-- Place du bandeau en unités de référence (écran 1280 × 720 sous l'UIScale de Components.scaledScreen).
export type Slot = {
	left: number, -- bord droit de Paramètres (médaillon et étiquette)
	right: number, -- bord gauche de la plaque d'argent
	top: number, -- haut de la plaque d'argent
}

export type Placement = {
	mode: "Full" | "Compact" | "Below",
	x: number, -- bord gauche
	y: number, -- bord haut
	w: number,
	h: number,
}

SaveBannerRules.SavedSeconds = 2.5 -- « Sauvegardé » reste ce temps, puis le bandeau repart
SaveBannerRules.FullWidth = 280 -- largeur minimale : titre + détail, une ligne chacun
SaveBannerRules.FullHeight = 72
SaveBannerRules.CompactWidth = 196 -- largeur minimale du titre seul (téléphone, Taille d'interface agrandie)
SaveBannerRules.CompactHeight = 40
SaveBannerRules.Gap = 12 -- écart avec Paramètres, l'argent et la bande du haut
SaveBannerRules.DefaultTop = 120 -- haut du bandeau si la bande du haut n'est pas mesurable (HUD pas monté)

-- Largeur selon les textes (Play du 2026-12-11, docs/reports/img/play-bandeau-sauvegarde.jpg) : à l'échelle 0,81
-- (fenêtre 1734 × 584), le détail « Tout est gardé, on réessaie. » passait sur 2 lignes dans une boîte de 36, le
-- plancher de lisibilité (14 px écran) l'empêchait de rétrécir et la 2e ligne était coupée. Les textes tiennent
-- maintenant sur UNE ligne, et le bandeau s'élargit pour les contenir à la taille réellement affichée.
SaveBannerRules.MinScreenText = 14 -- plancher en pixels écran (Components.MinText)
SaveBannerRules.TitleSize = 18 -- taille visée du titre manuscrit (référence 720)
SaveBannerRules.DetailSize = 16 -- taille visée du détail (référence 720)
SaveBannerRules.TitleEm = 0.56 -- largeur moyenne d'un caractère (Kalam, manuscrit), en fraction de la taille
SaveBannerRules.DetailEm = 0.5 -- largeur moyenne d'un caractère (Builder Sans)
SaveBannerRules.FullChrome = 84 -- disque, marges et écart du texte (bandeau complet)
SaveBannerRules.CompactChrome = 57 -- idem en titre seul

export type Sizes = { full: number, compact: number }

-- Nouvel état d'après la valeur de l'attribut (n'importe quelle valeur : seul `true` compte comme « en attente »).
-- false ou absent après « en attente » = rétablie -> « Sauvegardé » ; false à l'arrivée (attente levée avant
-- l'abonnement) -> rien à montrer.
function SaveBannerRules.Next(phase: Phase, attribute: any): Phase
	if attribute == true then
		return "Pending"
	end
	if phase == "Pending" then
		return "Saved"
	end
	return phase
end

-- Fin du « Sauvegardé » : le bandeau repart, sauf s'il est repassé en attente entre-temps.
function SaveBannerRules.AfterSaved(phase: Phase): Phase
	return if phase == "Saved" then "Hidden" else phase
end

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Taille affichée d'un texte en référence : sa taille visée, ou plus si l'écran la rendrait plus petite que le plancher.
function SaveBannerRules.TextSize(design: number, scale: number): number
	if not finite(scale) or scale <= 0 then
		return design
	end
	return math.max(design, SaveBannerRules.MinScreenText / scale)
end

-- Largeurs du bandeau (complet, titre seul) pour que chaque texte tienne sur une ligne. `scale` : échelle de l'écran
-- (UIScale, réglage Taille d'interface compris) ; `titleChars`, `detailChars` : longueur des textes (traductions
-- futures comprises). Jamais sous FullWidth / CompactWidth.
function SaveBannerRules.Sizes(scale: number, titleChars: number, detailChars: number): Sizes
	local title = if finite(titleChars) and titleChars > 0 then titleChars else 0
	local detail = if finite(detailChars) and detailChars > 0 then detailChars else 0
	local titleW = title * SaveBannerRules.TitleEm * SaveBannerRules.TextSize(SaveBannerRules.TitleSize, scale)
	local detailW = detail * SaveBannerRules.DetailEm * SaveBannerRules.TextSize(SaveBannerRules.DetailSize, scale)
	return {
		full = math.max(SaveBannerRules.FullWidth, math.ceil(SaveBannerRules.FullChrome + math.max(titleW, detailW))),
		compact = math.max(SaveBannerRules.CompactWidth, math.ceil(SaveBannerRules.CompactChrome + titleW)),
	}
end

-- Place du bandeau. `slot` : rangée du haut mesurée (nil si le HUD est caché ou pas monté) ; `bandBottom` : bas de la
-- bande du haut (planche du Réveil comprise) ; `rootWidth` : largeur de l'écran en référence.
-- Rangée assez large : bandeau complet, sinon titre seul, centré entre Paramètres et l'argent (jamais dessus).
-- Trop étroite ou inconnue : bandeau complet centré sous la bande du haut.
-- `sizes` (SaveBannerRules.Sizes) : largeurs selon les textes ; absent = FullWidth / CompactWidth.
function SaveBannerRules.Place(slot: Slot?, bandBottom: number?, rootWidth: number, sizes: Sizes?): Placement
	local gap = SaveBannerRules.Gap
	local fullW = SaveBannerRules.FullWidth
	local compactW = SaveBannerRules.CompactWidth
	if sizes ~= nil and finite(sizes.full) and finite(sizes.compact) then
		fullW = math.max(fullW, sizes.full)
		compactW = math.max(compactW, sizes.compact)
	end
	if slot ~= nil and finite(slot.left) and finite(slot.right) and finite(slot.top) then
		local from = slot.left + gap
		local space = slot.right - gap - from
		if space >= fullW then
			local w = fullW
			return {
				mode = "Full",
				x = math.floor(from + (space - w) / 2 + 0.5),
				y = math.floor(slot.top + 0.5),
				w = w,
				h = SaveBannerRules.FullHeight,
			}
		elseif space >= compactW then
			local w = compactW
			return {
				mode = "Compact",
				x = math.floor(from + (space - w) / 2 + 0.5),
				y = math.floor(slot.top + 0.5),
				w = w,
				h = SaveBannerRules.CompactHeight,
			}
		end
	end
	local top = if finite(bandBottom) then (bandBottom :: number) + gap else SaveBannerRules.DefaultTop
	local width = if finite(rootWidth) and rootWidth > 0 then rootWidth else 1280
	-- Jamais plus large que l'écran (téléphone, Taille d'interface 200 %) : le texte rétrécit alors (TextScaled).
	local w = math.max(SaveBannerRules.CompactWidth, math.min(fullW, width - 2 * gap))
	return {
		mode = "Below",
		x = math.floor((width - w) / 2 + 0.5),
		y = math.floor(top + 0.5),
		w = w,
		h = SaveBannerRules.FullHeight,
	}
end

return table.freeze(SaveBannerRules)
