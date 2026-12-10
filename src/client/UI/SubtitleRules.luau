--!strict
-- SubtitleRules : règles PURES des sous-titres façon cinéma (répliques de Marcel, de Steve et des personnages des missions en bas au centre) : nom du personnage, durée, largeur de la bande, hauteur au-dessus des éléments du bas. Propriétaire : ui-ux.
-- Spécification : docs/ui/SOUS_TITRES_ET_INVITES.md §1 (demande du créateur après son test PS5 du 2026-12-10 : « Je veux
-- absolument que les sous-titres soient au milieu, en bas, comme au cinéma »). Testé par tests/unit/SubtitlesPrompts.spec.
-- Aucune Instance : lisible par les tests. Pixels de référence 1280 × 720 (UIScale de l'écran, Components.scaledScreen).

local SubtitleRules = {}

-- Bande (pixels de référence).
SubtitleRules.MinWidth = 320
SubtitleRules.MaxWidth = 760
-- Bord gauche et bord droit gardés libres : marge TV 64 + panneau des skieurs 170 + écart 16 (UI/MarcelLine,
-- relecture du 2026-12-07 : la ligne ne touche jamais ce panneau jusqu'à la taille Télévision).
SubtitleRules.SideClear = 250
SubtitleRules.Margin = 36 -- marge du bas de la zone sûre TV (Utilities/HudLayout.MarginY)
SubtitleRules.Gap = 14 -- écart au-dessus d'un élément du bas (invite, barre d'objets, bouton de réparation)
SubtitleRules.MaxRise = 0.45 -- jamais plus haut que 45 % de l'écran (la bande reste « en bas »)
SubtitleRules.NameMax = 24 -- caractères au plus pour un nom de personnage (« Une cliente », « Marcel »)

-- Tailles de texte (pixels de référence 1280 × 720, multipliées par l'UIScale de l'écran) et planchers en pixels ÉCRAN.
-- Capture Play du 2026-12-10 à 1734 × 507 (docs/reports/img/play-soustitres-1-2026-12-10.jpg) : échelle ≈ 0,66,
-- onglet « Marcel » (Kalam 18) ≈ 12 px, presque illisible. Correctif : onglet 18 -> 20 (30 px à 1080p) et jamais sous
-- 16 px écran (au-dessus des 14 px demandés : Kalam paraît plus petite qu'une police droite à taille égale) ; ligne
-- 23 inchangée (35 px à 1080p, réduction de 15 % voulue par le créateur) mais jamais sous 18 px écran (plancher PC de
-- game-ui-design, au-dessus des chiffres du HUD à la même échelle : 26 × 0,66 ≈ 17 px ; HUD 1080p : 26 × 1,5 = 39 px
-- pour les chiffres, 18 × 1,5 = 27 px pour les étiquettes, ligne 35 px). Testé par SubtitlesPrompts.spec.
SubtitleRules.LineSize = 23
SubtitleRules.NameSize = 20
SubtitleRules.LineMinScreen = 18
SubtitleRules.NameMinScreen = 16
SubtitleRules.NamePadY = 10 -- hauteur de l'onglet = taille du nom + 10 (avant : 18 / 28)

-- Tailles de référence (ligne, nom) pour l'échelle `scale` de l'écran (UIScale, réglage « Taille de l'interface »
-- compris) : la taille de base, relevée pour que le texte affiché ne passe jamais sous son plancher en pixels écran.
function SubtitleRules.Sizes(scale: number): (number, number)
	local factor = if scale ~= scale or scale <= 0 or scale == math.huge then 1 else scale
	local line = math.max(SubtitleRules.LineSize, math.ceil(SubtitleRules.LineMinScreen / factor))
	local name = math.max(SubtitleRules.NameSize, math.ceil(SubtitleRules.NameMinScreen / factor))
	return line, name
end

-- Durée d'une réplique (inchangée, test PS5 du 2026-12-10) : 2 s + longueur / 14 caractères par seconde, entre 5 et
-- 10 s. Même règle que Notices.Voice et UI/StoryHud.sayLine.
SubtitleRules.DurationBase = 2
SubtitleRules.CharsPerSecond = 14
SubtitleRules.DurationMin = 5
SubtitleRules.DurationMax = 10

function SubtitleRules.Duration(text: string): number
	local length = utf8.len(text) or #text
	return math.clamp(
		SubtitleRules.DurationBase + length / SubtitleRules.CharsPerSecond,
		SubtitleRules.DurationMin,
		SubtitleRules.DurationMax
	)
end

-- Sépare « Marcel : Le vieux télésiège… » en ("Marcel", "Le vieux télésiège…"). Typographie française : espace avant
-- et après les deux-points. Pas de nom reconnu (texte sans « Nom : », nom trop long, guillemets, chiffres) : (nil, texte).
function SubtitleRules.Split(text: string): (string?, string)
	if typeof(text) ~= "string" then
		return nil, ""
	end
	local name, line = string.match(text, "^(.-)%s+:%s+(.+)$")
	if name == nil or line == nil then
		return nil, text
	end
	local trimmed = string.match(name, "^%s*(.-)%s*$") or name
	local length = utf8.len(trimmed) or #trimmed
	if
		length < 2
		or length > SubtitleRules.NameMax
		or string.find(trimmed, "«", 1, true)
		or string.find(trimmed, "%d")
		or string.find(trimmed, "[%.!%?]")
	then
		return nil, text
	end
	return trimmed, line
end

-- Largeur maximale de la bande pour une largeur d'écran (pixels de référence = largeur écran / UIScale).
function SubtitleRules.Width(rootWidth: number): number
	if rootWidth ~= rootWidth or rootWidth <= 0 then
		return SubtitleRules.MaxWidth
	end
	return math.clamp(
		math.floor(rootWidth - 2 * SubtitleRules.SideClear),
		SubtitleRules.MinWidth,
		SubtitleRules.MaxWidth
	)
end

export type Obstacle = { left: number, right: number, top: number } -- pixels écran (AbsolutePosition)

-- Hauteur du bas de la bande au-dessus du bas de l'écran (pixels de référence) : la marge du bas, ou juste au-dessus
-- du plus haut élément du bas qui croise la bande en largeur. `rootBottom` et les obstacles en pixels écran, `scale`
-- = UIScale de l'écran, `left` / `right` = bords de la bande en pixels écran, `rootHeight` en pixels de référence.
function SubtitleRules.Bottom(
	rootBottom: number,
	scale: number,
	left: number,
	right: number,
	obstacles: { Obstacle },
	rootHeight: number
): number
	local factor = if scale ~= scale or scale <= 0 then 1 else scale
	local bottom = SubtitleRules.Margin
	local gapScreen = SubtitleRules.Gap * factor
	for _, item in obstacles do
		if item.right > left - gapScreen and item.left < right + gapScreen and item.top < rootBottom then
			local needed = (rootBottom - item.top) / factor + SubtitleRules.Gap
			if needed > bottom then
				bottom = needed
			end
		end
	end
	local cap = if rootHeight == rootHeight and rootHeight > 0 then rootHeight * SubtitleRules.MaxRise else math.huge
	return math.floor(math.min(bottom, math.max(cap, SubtitleRules.Margin)) + 0.5)
end

-- Relecture QA S3-8 : rectangle (pixels écran) que la bande occupe entre sa place actuelle et sa place la plus basse
-- (marge seule, SubtitleRules.Margin). L'invite flottante se teste contre CE rectangle : si elle touche la bande posée
-- en bas, elle reste en bas de l'écran même quand la bande est montée au-dessus de l'invite du bas (sinon : invite
-- en bas -> bande qui monte -> invite qui remonte -> bande qui redescend -> l'invite saute toutes les 0,6 à 0,8 s).
-- `position` / `size` : AbsolutePosition / AbsoluteSize de la bande ; `rootBottom` en pixels écran ; `scale` = UIScale.
function SubtitleRules.SweptRect(
	position: Vector2,
	size: Vector2,
	rootBottom: number,
	scale: number
): (Vector2, Vector2)
	local factor = if scale ~= scale or scale <= 0 then 1 else scale
	local lowestBottom = rootBottom - SubtitleRules.Margin * factor
	local top = math.min(position.Y, lowestBottom - size.Y)
	local bottomY = math.max(position.Y + size.Y, lowestBottom)
	return Vector2.new(position.X, top), Vector2.new(position.X + size.X, bottomY)
end

return table.freeze(SubtitleRules)
