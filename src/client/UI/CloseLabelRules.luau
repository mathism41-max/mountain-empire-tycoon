--!strict
-- CloseLabelRules : règle PURE des objets dont l'étiquette ne se montre que de près (test PS5 du créateur, 2026-12-12 midi : « trop de choses à l'écran », le casier se voyait de loin). Propriétaire : ui-ux.
-- Lue par UI/UpgradeArrows (flèche verte au-dessus de l'objet), UI/UpgradePanel (invite « [Carré] Améliorer ») et
-- UI/PadGuide (panneau de prix d'une plaque dont l'icône est celle de l'objet, ex. « Casiers · Bois »).
-- Distance mesurée À PLAT depuis les pieds du joueur (RefonteView.Flat), pas depuis la caméra : la caméra est à
-- 12-15 studs derrière le personnage, un BillboardGui.MaxDistance de 12 ne s'afficherait donc jamais.
-- Testé par tests/unit/CalmScreen1212.spec. Aucune Instance.

local CloseLabelRules = {}

CloseLabelRules.Studs = 12 -- ≈ 3,4 m : l'objet est juste devant le joueur

-- Genres de bâtiment (BuildingKind, attribut Kind) et clés d'icône concernés.
CloseLabelRules.Kinds = table.freeze({
	SkiLockers = true, -- casiers à skis (armoire bleue)
} :: { [string]: boolean })

-- Vrai : ce genre n'a d'étiquette que de près.
function CloseLabelRules.IsClose(kind: string?): boolean
	return kind ~= nil and CloseLabelRules.Kinds[kind] == true
end

-- L'étiquette de cet objet peut-elle se montrer à cette distance (studs, à plat) ? Les autres genres ne sont pas
-- concernés (vrai). Distance inconnue (pas de personnage) : caché pour un genre « de près ».
function CloseLabelRules.Shown(kind: string?, distance: number?): boolean
	if not CloseLabelRules.IsClose(kind) then
		return true
	end
	return distance ~= nil and distance == distance and distance <= CloseLabelRules.Studs
end

return CloseLabelRules
