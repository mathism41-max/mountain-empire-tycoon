--!strict
-- MenuBlurRules : règles pures du flou derrière les menus (UI/MenuBlur). Propriétaire : ui-ux.
-- Demande du créateur (2026-12-11, obligatoire avant la sortie) : le léger flou vu autour de la carte « Pendant ton
-- absence » derrière TOUS les menus (Boutique, Construire, Carte, Améliorations, Quêtes, Paramètres, coffres, cadeau du
-- jour, Ma station…). Spécification : docs/ui/MENU_BLUR.md.
-- - Taille : la même quel que soit le nombre de menus ouverts (jamais d'empilement) ; plus léger sur téléphone ; aucun
--   flou si les effets visuels sont « Désactivés » (Paramètres > Confort).
-- - Fondu : 0,25 s ; instantané si « Réduire les mouvements » (Roblox ou Paramètres, MotionRules.IsCalm).
-- - Garde-fou : un menu dont l'écran n'est plus visible deux contrôles de suite (0,5 s d'écart) rend son flou.
-- Testé par tests/unit/MenuBlur.spec.luau.

local MenuBlurRules = {}

export type Platform = "Phone" | "Default"

-- BlurEffect.Size (0 = net ; Roblox par défaut 24, beaucoup trop fort pour un menu). À régler au test PS5.
MenuBlurRules.Sizes = table.freeze({
	Default = 8,
	Phone = 5,
})
MenuBlurRules.FadeSeconds = 0.25
MenuBlurRules.CalmFadeSeconds = 0
MenuBlurRules.GuardSeconds = 0.5 -- intervalle du garde-fou (seulement tant qu'un menu tient le flou)
MenuBlurRules.MissesToRelease = 2 -- contrôles ratés de suite avant de rendre le flou d'un menu
MenuBlurRules.PhoneShortSide = 600 -- petit côté de l'écran (ViewportSize) sous lequel un écran tactile est un téléphone
MenuBlurRules.VeilOpaqueBelow = 0.95 -- voile de fenêtre plus opaque que ça : le menu cache le jeu, donc flou

-- Téléphone = entrée tactile ET petit écran (une tablette garde le flou normal). `preferredInput` : nom de
-- l'Enum.PreferredInput (« Touch », « Gamepad », « KeyboardAndMouse »…).
function MenuBlurRules.Platform(preferredInput: string?, viewport: Vector2?): Platform
	if preferredInput ~= "Touch" then
		return "Default"
	end
	if viewport == nil then
		return "Phone"
	end
	local short = math.min(viewport.X, viewport.Y)
	if short ~= short or short <= 0 then
		return "Phone"
	end
	return if short < MenuBlurRules.PhoneShortSide then "Phone" else "Default"
end

-- Taille visée : 0 sans menu ou effets visuels « Off » ; sinon la taille de la plateforme, sans empilement.
function MenuBlurRules.Size(openMenus: number, platform: Platform?, visualEffects: string?): number
	if typeof(openMenus) ~= "number" or openMenus ~= openMenus or openMenus < 1 then
		return 0
	end
	if visualEffects == "Off" then
		return 0
	end
	return if platform == "Phone" then MenuBlurRules.Sizes.Phone else MenuBlurRules.Sizes.Default
end

-- Durée du fondu (aller et retour).
function MenuBlurRules.Fade(calm: boolean): number
	return if calm then MenuBlurRules.CalmFadeSeconds else MenuBlurRules.FadeSeconds
end

-- Un contrôle du garde-fou : nouveau nombre d'échecs de suite, et vrai s'il faut rendre le flou de ce menu.
function MenuBlurRules.GuardStep(misses: number, shown: boolean): (number, boolean)
	if shown then
		return 0, false
	end
	local count = math.max(0, if typeof(misses) == "number" and misses == misses then misses else 0) + 1
	return count, count >= MenuBlurRules.MissesToRelease
end

-- Fenêtre RefonteKit.Window : flou seulement si son voile est montré et assez opaque (panneau collé à droite des
-- sous-améliorations : voile transparent, le bâtiment reste net ; carrousel en bandeau : voile effacé, pas de flou).
function MenuBlurRules.VeilBlurs(visible: boolean, transparency: number): boolean
	return visible == true
		and typeof(transparency) == "number"
		and transparency == transparency
		and transparency < MenuBlurRules.VeilOpaqueBelow
end

return table.freeze(MenuBlurRules)
