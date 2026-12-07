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

-- ===== Réarmement de l'achat côté client (affichage et intention seulement ; vu en Play le 2026-12-07) =====
-- Le bouton suivant peut apparaître EXACTEMENT sous les pieds du joueur : un changement d'identifiant ne réarme plus.
-- Après chaque tentative d'achat (en marchant, en maintenant ou par Carré / E), il faut :
-- - pour acheter en marchant ou en maintenant : sortir de la zone (aucun bouton sous les pieds ET loin de l'endroit
--   de la tentative) pendant au moins un passage ;
-- - pour acheter par la touche : la relâcher (aucun achat répété en la gardant enfoncée).
-- À la création, la marche est DÉSARMÉE (un joueur qui apparaît sur un bouton doit d'abord en sortir).

export type PadArming = { walk: boolean, key: boolean }

function PadRules.NewArming(): PadArming
	return { walk = false, key = true }
end

-- Un passage de la boucle : `inZone` = un bouton sous les pieds ou encore près de l'endroit de la dernière tentative
-- (personnage absent : compter comme dans la zone) ; `keyHeld` = touche d'achat encore enfoncée.
function PadRules.UpdateArming(state: PadArming, inZone: boolean, keyHeld: boolean)
	if not inZone then
		state.walk = true
	end
	if not keyHeld then
		state.key = true
	end
end

-- Tentative d'achat envoyée (quelle que soit la manière) : les deux voies sont désarmées.
function PadRules.Disarm(state: PadArming)
	state.walk = false
	state.key = false
end

return table.freeze(PadRules)
