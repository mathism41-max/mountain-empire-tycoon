--!strict
-- BeautyUi : bannière au gain d'un palier de beauté (DEC-087, ProgressEvent « BeautyTier ») : titre « ★★★ Superbe ! », ce que le palier fait acheter, son et étincelles sur le lieu. Propriétaire : ui-ux.
-- Spécification : docs/design/BEAUTE_QUI_RAPPORTE.md §2.1 (moment visible), §3 (bannière) ; docs/ui/BEAUTE_PALIERS_UI.md.
-- Règles :
-- - Affichage seulement : le serveur (BeautyService) envoie l'événement au GAIN d'un palier en jeu (jamais au
--   chargement, jamais à la perte). Textes : UI/BeautyTierRules.Banner (pur, testé).
-- - Message d'une ligne de la file UI/Notices (famille Succès, priorité « Star ») : il attend la fin d'une cinématique
--   et ne se superpose jamais à un autre message. Deux paliers du même lieu de suite : fusionnés (même clé).
-- - Son et étincelles : effet « PlaceBeauty100 » existant (UI/Feedback ; vibration et secousses selon le Confort),
--   aucun nouveau son. Jamais la couleur seule : étoiles + nom du palier + phrase.
--
-- API (UI/Refonte) :
--   BeautyUi.Init(deps)
--   BeautyUi.OnProgress(event)    -- ProgressEvent « BeautyTier » { place, count = palier 1..4, points }

local BeautyTierRules = require(script.Parent:WaitForChild("BeautyTierRules"))
local Components = require(script.Parent:WaitForChild("Components"))
local Feedback = require(script.Parent:WaitForChild("Feedback"))
local Notices = require(script.Parent:WaitForChild("Notices"))
local StationView = require(script.Parent:WaitForChild("StationView"))

export type Deps = {
	hud: any?, -- UI/RefonteHud : TileGui
}

local BeautyUi = {}

local deps: Deps = {}

function BeautyUi.OnProgress(event: any)
	if typeof(event) ~= "table" or event.kind ~= "BeautyTier" or typeof(event.place) ~= "string" then
		return
	end
	local tier = BeautyTierRules.Clean(event.count)
	if tier <= 0 then
		return
	end
	local title, text = BeautyTierRules.Banner(event.place, tier, event.points)
	if text == "" then
		return -- lieu inconnu : rien plutôt qu'une phrase vide
	end
	Feedback.Play("PlaceBeauty100", {
		gui = Components.call(deps.hud, "TileGui", "Station"),
		worldPosition = if event.place ~= "Village" then StationView.PlacePosition(event.place) else nil,
		text = BeautyTierRules.Name(tier),
		strength = if tier >= BeautyTierRules.MaxTier then 1 else 0.6,
	})
	Notices.Toast(text, {
		key = `BeautyTier:{event.place}`,
		priority = Notices.Priority.Star,
		kind = "Success",
		title = title,
		icon = "Star",
	})
end

function BeautyUi.Init(dependencies: Deps)
	deps = dependencies
end

return BeautyUi
