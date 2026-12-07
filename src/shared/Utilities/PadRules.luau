--!strict
-- PadRules : règles PURES des boutons au sol du Réveil de la station (étude §4.1 à §4.3, DEC-040) : phase effective, boutons visibles (un chantier et un petit plus), état Locked / Open, contrôle d'achat, attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par PadService (serveur, autorité).
-- Configuration injectable ; par défaut Config/EconomyProgression.Pads (VIDE tant que l'économie ne l'a pas remplie :
-- aucun bouton, et la phase effective est alors "FreeBuild" pour ne bloquer aucun joueur).
-- DEC-048 (2026-12-07) : la « construction libre » devient une construction par EMPLACEMENTS prédéfinis (tâche à part) ;
-- le moment du déblocage (carnet d'Émile) et le nom de phase "FreeBuild" des contrats B1 restent jusque-là.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type PadSpec = Refonte.PadSpec
type OnboardingData = Refonte.OnboardingData

export type Visible = { Work: PadSpec?, Small: PadSpec? }

local PadRules = {}

local DEFAULT = EconomyProgression

function PadRules.Spec(id: string, config: ProgressionConfig?): PadSpec?
	for _, spec in (config or DEFAULT).Pads do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

-- Le Réveil est-il en cours (boutons au sol, construction bloquée) ? Faux si la Config n'a aucun bouton.
function PadRules.IsActive(onboarding: OnboardingData, config: ProgressionConfig?): boolean
	return onboarding.phase == "Awakening" and #(config or DEFAULT).Pads > 0
end

-- Phase publiée (attribut Phase) : "Awakening" seulement si le Réveil est réellement actif.
function PadRules.EffectivePhase(onboarding: OnboardingData, config: ProgressionConfig?): Refonte.Phase
	return if PadRules.IsActive(onboarding, config) then "Awakening" else "FreeBuild"
end

-- Condition d'un bouton : "" si ouvert, sinon la raison affichable ("Stars2" ou "Requires").
function PadRules.Condition(spec: PadSpec, onboarding: OnboardingData, stars: number): string
	local required = spec.requires
	if required then
		for _, id in required do
			if onboarding.pads[id] == nil then
				return "Requires"
			end
		end
	end
	if spec.stars ~= nil and stars < spec.stars then
		return `Stars{spec.stars}`
	end
	return ""
end

-- Boutons visibles : le PREMIER bouton non acheté de chaque voie, dans l'ordre de la Config. Rien hors du Réveil.
function PadRules.Visible(onboarding: OnboardingData, config: ProgressionConfig?): Visible
	local visible: Visible = {}
	if not PadRules.IsActive(onboarding, config) then
		return visible
	end
	for _, spec in (config or DEFAULT).Pads do
		if onboarding.pads[spec.id] == nil and (visible :: any)[spec.lane] == nil then
			(visible :: any)[spec.lane] = spec
		end
	end
	return visible
end

-- Achat d'un bouton : (accepté, refus, fiche). Refus : "Phase" (Réveil terminé), "Invalid" (inconnu), "Owned",
-- "Locked" (non visible : pas le premier de sa voie, ou condition non remplie).
function PadRules.CanBuy(
	id: string,
	onboarding: OnboardingData,
	stars: number,
	config: ProgressionConfig?
): (boolean, string?, PadSpec?)
	if not PadRules.IsActive(onboarding, config) then
		return false, "Phase", nil
	end
	local spec = PadRules.Spec(id, config)
	if spec == nil then
		return false, "Invalid", nil
	end
	if onboarding.pads[id] ~= nil then
		return false, "Owned", spec
	end
	local visible = PadRules.Visible(onboarding, config)
	if (visible :: any)[spec.lane] ~= spec or PadRules.Condition(spec, onboarding, stars) ~= "" then
		return false, "Locked", spec
	end
	return true, nil, spec
end

-- Attribut PadsVisible : « idChantier,idPetitPlus » ("" pour une voie vide).
function PadRules.VisibleAttribute(visible: Visible): string
	local work, small = visible.Work, visible.Small
	return `{if work then work.id else ""},{if small then small.id else ""}`
end

-- Boutons achetés parmi ceux de la Config (un identifiant retiré de la Config n'est pas compté).
function PadRules.BoughtCount(onboarding: OnboardingData, config: ProgressionConfig?): number
	local count = 0
	for _, spec in (config or DEFAULT).Pads do
		if onboarding.pads[spec.id] ~= nil then
			count += 1
		end
	end
	return count
end

return table.freeze(PadRules)
