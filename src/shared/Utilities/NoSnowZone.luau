--!strict
-- NoSnowZone : marque un lieu « sans boules de neige » ou un personnage de l'histoire (intérieurs, comptoirs, files des remontées ; ECONOMIE_BOUTIQUE_V2 §16.5.6, QA M4 du 2026-12-09) en posant l'étiquette Config/Snowball.NoSnowTag sur son Model. Propriétaire : lead-luau-developer.
-- Appelé par les services qui construisent ces lieux (CounterService, LiftService, AfterChaletService), AVANT de
-- ranger le modèle dans le monde (la zone est lue par SnowballService quand l'étiquette apparaît). Aucune pièce n'est
-- ajoutée au modèle (sa boîte englobante reste celle de l'Art) ; rien n'est sauvegardé. Sans effet visible : seul
-- SnowballService lit cette étiquette, et il est éteint tant que Config/Features.Snowballs = false.

local CollectionService = game:GetService("CollectionService")

local Snowball = require(script.Parent.Parent.Config.Snowball)

local NoSnowZone = {}

-- Marque `model`. Sans `frame` ni `size` : sa boîte englobante (élargie par SnowballService). Avec : cette boîte-là
-- (repère monde, taille en studs), par exemple la file au pied d'une remontée.
function NoSnowZone.Mark(model: Model, frame: CFrame?, size: Vector3?)
	if frame ~= nil and size ~= nil then
		model:SetAttribute(Snowball.NoSnowFrameAttribute, frame)
		model:SetAttribute(Snowball.NoSnowSizeAttribute, size)
	end
	CollectionService:AddTag(model, Snowball.NoSnowTag)
end

-- Marque un personnage de l'histoire (Émile, Marcel, Léa) : une boule qui le rencontre fond ("Melt"). Ses pièces
-- sans requête (CanQuery = false) sont de toute façon traversées.
function NoSnowZone.MarkStoryCharacter(model: Model)
	CollectionService:AddTag(model, Snowball.StoryCharacterTag)
end

return table.freeze(NoSnowZone)
