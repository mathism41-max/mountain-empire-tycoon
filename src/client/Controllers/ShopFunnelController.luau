--!strict
-- ShopFunnelController : intentions d'analyse du parcours d'achat (A8, DEC-148 point 3) : boutique ouverte, produit regardé, envoyées par la Remote ShopFunnel (mesure seulement, aucun effet de jeu). Propriétaire : lead-luau-developer.
--
-- Contrat pour l'écran de la boutique (bouton Boutique, UI/RobuxShopView) :
--   ShopFunnelController.Opened()            -- à l'ouverture de la boutique (une fois par ouverture)
--   ShopFunnelController.Viewed(product)     -- offre mise en avant ou sélectionnée ; product : nom d'analyse de
--                                            --   Config/Monetization (Analytics = "PackPioneer", "Vip", "Money2x"),
--                                            --   liste fermée Config/Analytics.ShopProducts
-- Le serveur valide tout (FunnelRules.ValidShopIntent, boutique ouverte pour ce joueur, débit 3 puis 1 par 5 s) ; ce
-- module ne fait que limiter les doublons (un même produit une fois par ouverture). Sans appel, l'achat lancé est
-- quand même compté : TelemetryService ouvre alors la visite côté serveur.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FunnelRules = require(Shared:WaitForChild("Utilities"):WaitForChild("FunnelRules"))
local Net = require(Shared:WaitForChild("Net"))
local Network = require(Shared:WaitForChild("Types"):WaitForChild("Network"))

local ShopFunnelController = {}

local viewed: { [string]: boolean } = {}

function ShopFunnelController.Opened()
	viewed = {}
	pcall(Net.FireServer, Network.Names.ShopFunnel, "Open")
end

function ShopFunnelController.Viewed(product: string)
	if FunnelRules.ShopProductSet[product] ~= true or viewed[product] then
		return
	end
	viewed[product] = true
	pcall(Net.FireServer, Network.Names.ShopFunnel, "View", product)
end

function ShopFunnelController.Init() end

function ShopFunnelController.Start() end

return ShopFunnelController
