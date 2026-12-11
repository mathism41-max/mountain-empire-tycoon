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
SaveBannerRules.FullWidth = 280 -- titre + détail sur 2 lignes
SaveBannerRules.FullHeight = 72
SaveBannerRules.CompactWidth = 196 -- titre seul (téléphone, Taille d'interface agrandie)
SaveBannerRules.CompactHeight = 40
SaveBannerRules.Gap = 12 -- écart avec Paramètres, l'argent et la bande du haut
SaveBannerRules.DefaultTop = 120 -- haut du bandeau si la bande du haut n'est pas mesurable (HUD pas monté)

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

-- Place du bandeau. `slot` : rangée du haut mesurée (nil si le HUD est caché ou pas monté) ; `bandBottom` : bas de la
-- bande du haut (planche du Réveil comprise) ; `rootWidth` : largeur de l'écran en référence.
-- Rangée assez large : bandeau complet, sinon titre seul, centré entre Paramètres et l'argent (jamais dessus).
-- Trop étroite ou inconnue : bandeau complet centré sous la bande du haut.
function SaveBannerRules.Place(slot: Slot?, bandBottom: number?, rootWidth: number): Placement
	local gap = SaveBannerRules.Gap
	if slot ~= nil and finite(slot.left) and finite(slot.right) and finite(slot.top) then
		local from = slot.left + gap
		local space = slot.right - gap - from
		if space >= SaveBannerRules.FullWidth then
			local w = SaveBannerRules.FullWidth
			return {
				mode = "Full",
				x = math.floor(from + (space - w) / 2 + 0.5),
				y = math.floor(slot.top + 0.5),
				w = w,
				h = SaveBannerRules.FullHeight,
			}
		elseif space >= SaveBannerRules.CompactWidth then
			local w = SaveBannerRules.CompactWidth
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
	local w = SaveBannerRules.FullWidth
	return {
		mode = "Below",
		x = math.floor((width - w) / 2 + 0.5),
		y = math.floor(top + 0.5),
		w = w,
		h = SaveBannerRules.FullHeight,
	}
end

return table.freeze(SaveBannerRules)
