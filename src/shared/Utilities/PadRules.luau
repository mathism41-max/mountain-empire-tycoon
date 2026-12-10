--!strict
-- PadRules : règles PURES des boutons au sol du Réveil de la station (étude §4.1 à §4.3, DEC-040) : phase effective, boutons visibles (un chantier et un petit plus), état Locked / Open, contrôle d'achat, attributs. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/RefonteB2.spec. Appliqué par PadService (serveur, autorité).
-- Plaques montrées (2026-12-07, test PS5 du créateur) : la courante + les suivantes du parcours, 3 au plus (Shown) ;
-- leur position vient de Utilities/PadPlaces (à l'emplacement de l'objet acheté).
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

-- Plaque coupée par la Config (EconomyProgression.DisabledPads, 2026-12-10) : jamais visible, montrée ni achetable.
function PadRules.IsDisabled(spec: PadSpec, config: ProgressionConfig?): boolean
	local disabled = (config or DEFAULT).DisabledPads
	return disabled ~= nil and disabled[spec.id] == true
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
		if
			onboarding.pads[spec.id] == nil
			and (visible :: any)[spec.lane] == nil
			and not PadRules.IsDisabled(spec, config)
		then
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

-- ===== Plaques montrées : la courante + les suivantes du parcours (décision du créateur, test PS5 du 2026-12-07) =====
-- Parcours : les chantiers dans l'ordre de la Config, chaque petit plus inséré juste après le dernier bouton de son
-- `requires` (jamais avant le petit plus précédent) : l'ordre où ils deviennent achetables.
-- Montrées (au plus MaxShown) : les plaques COURANTES (achetables, panneau normal : le premier chantier non acheté, et
-- le premier petit plus non acheté si son `requires` est rempli), puis des APERÇUS (non achetables, prix discret) :
-- les boutons suivants du parcours, non achetés, jusqu'à MaxShown plaques. Les autres restent cachées.

PadRules.MaxShown = 3

export type ShownPad = { spec: PadSpec, preview: boolean }

function PadRules.Route(config: ProgressionConfig?): { PadSpec }
	local pads = (config or DEFAULT).Pads
	local key: { [string]: number } = {}
	local order: { [string]: number } = {}
	local workCount = 0
	for index, spec in pads do
		order[spec.id] = index
		if spec.lane == "Work" then
			workCount += 1
			key[spec.id] = workCount * 1000
		end
	end
	local previous = 0
	for _, spec in pads do
		if spec.lane ~= "Work" then
			local value = previous + 1
			for _, id in spec.requires or {} do
				local required = key[id]
				if required ~= nil then
					value = math.max(value, required + 1)
				end
			end
			key[spec.id] = value
			previous = value
		end
	end
	local route = table.clone(pads)
	table.sort(route, function(a: PadSpec, b: PadSpec): boolean
		local ka, kb = key[a.id], key[b.id]
		if ka ~= kb then
			return ka < kb
		end
		return order[a.id] < order[b.id]
	end)
	return route
end

local function requiresMet(spec: PadSpec, onboarding: OnboardingData): boolean
	for _, id in spec.requires or {} do
		if onboarding.pads[id] == nil then
			return false
		end
	end
	return true
end

-- Plaques à poser (courantes d'abord, puis aperçus dans l'ordre du parcours). Rien hors du Réveil.
function PadRules.Shown(onboarding: OnboardingData, config: ProgressionConfig?): { ShownPad }
	local shown: { ShownPad } = {}
	if not PadRules.IsActive(onboarding, config) then
		return shown
	end
	local visible = PadRules.Visible(onboarding, config)
	local current: { [string]: boolean } = {}
	local work, small = visible.Work, visible.Small
	if work then
		table.insert(shown, { spec = work, preview = false })
		current[work.id] = true
	end
	if small and requiresMet(small, onboarding) then
		table.insert(shown, { spec = small, preview = false })
		current[small.id] = true
	end
	for _, spec in PadRules.Route(config) do
		if #shown >= PadRules.MaxShown then
			break
		end
		if onboarding.pads[spec.id] == nil and not current[spec.id] and not PadRules.IsDisabled(spec, config) then
			table.insert(shown, { spec = spec, preview = true })
		end
	end
	return shown
end

-- Attribut PadsVisible : « idChantier,idPetitPlus » ("" pour une voie vide).
function PadRules.VisibleAttribute(visible: Visible): string
	local work, small = visible.Work, visible.Small
	return `{if work then work.id else ""},{if small then small.id else ""}`
end

-- Boutons achetés parmi ceux de la Config (un identifiant retiré de la Config n'est pas compté ; une plaque coupée,
-- DisabledPads, non plus : QA S1 du 2026-12-10, planche « x / 33 »).
function PadRules.BoughtCount(onboarding: OnboardingData, config: ProgressionConfig?): number
	local count = 0
	for _, spec in (config or DEFAULT).Pads do
		if onboarding.pads[spec.id] ~= nil and not PadRules.IsDisabled(spec, config) then
			count += 1
		end
	end
	return count
end

-- Nombre de boutons du Réveil (attribut PadsTotal) : ceux de la Config, sans les plaques coupées (DisabledPads).
function PadRules.Total(config: ProgressionConfig?): number
	local count = 0
	for _, spec in (config or DEFAULT).Pads do
		if not PadRules.IsDisabled(spec, config) then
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

-- ===== Plaques carrées (DEC-050, Art Bible §29 ; relecture ui-ux du 2026-12-07, constat 10) =====
-- Deux modèles de l'Art (lot P5) : MET_Pad_Small (dalle 6 × 6 studs, « petit plus » et achats simples ≤ 50 €) et
-- MET_Pad_Work (dalle 8 × 8 studs, chantier : construction, remontées, achats > 50 €). Le choix est fait par le
-- serveur (PadService, attribut PadSize) ; le client teste « sur la plaque » dans le REPÈRE de la plaque : carré de
-- demi-côté + ZoneMargin (1 stud), et non plus un cercle de 5 studs.

export type PadModelKind = "Small" | "Work"

local SIDE: { [string]: number } = { Small = 6, Work = 8 } -- studs : côté de la dalle
PadRules.Side = table.freeze(SIDE)
PadRules.ZoneMargin = 1 -- studs ajoutés au demi-côté pour « sur la plaque »
PadRules.WorkPriceAbove = 5000 -- centimes : au-delà de 50 €, plaque de chantier (achat maintenu 0,5 s)

-- Effets et cibles qui sont un chantier (construction, remontées) : grande plaque.
local WORK_EFFECTS: { [string]: boolean } = table.freeze({ Build = true, LevelUp = true, Notebook = true })
local WORK_TARGETS: { [string]: boolean } = table.freeze({ Slope = true, TBar = true, Chair = true })

-- Modèle de plaque d'un bouton : "Small" pour la voie du petit plus et les achats simples ≤ 50 € de la voie du
-- chantier (affiches, étapes) ; "Work" pour une construction, une remontée ou un achat > 50 €.
function PadRules.ModelKind(spec: PadSpec): PadModelKind
	if spec.lane == "Small" then
		return "Small"
	end
	if WORK_EFFECTS[spec.effect] or WORK_TARGETS[spec.target or ""] or spec.price > PadRules.WorkPriceAbove then
		return "Work"
	end
	return "Small"
end

-- Demi-côté (studs) d'une plaque de côté `side` (attribut PadSize) ; côté absent ou invalide : celui du genre.
function PadRules.HalfSide(side: unknown, kind: PadModelKind?): number
	if typeof(side) == "number" and side == side and side > 0 and side < 64 then
		return side / 2
	end
	return PadRules.Side[kind or "Small"] / 2
end

-- Point (x, z) DANS LE REPÈRE DE LA PLAQUE (centre de la dalle à l'origine) : sur la plaque si |x| et |z| ≤
-- demi-côté + marge. NaN ou infini : jamais sur la plaque.
function PadRules.InSquare(x: number, z: number, halfSide: number, margin: number?): boolean
	local limit = halfSide + (margin or PadRules.ZoneMargin)
	if x ~= x or z ~= z or limit ~= limit then
		return false
	end
	return math.abs(x) <= limit and math.abs(z) <= limit
end

-- Aspect local d'une plaque selon l'état d'AFFICHAGE (RefonteView.PadClientState + "Holding") ; fiche de l'Art
-- pad_small / pad_work : anneau `_Ring` (Neon), bois `_WoodLight`, lanterne `_Light` (+ une PointLight).
-- `breathe` : l'anneau respire entre `transparency` et 0,35 (1,6 s), sauf mouvements réduits.
export type RingLook = {
	ring: string, -- couleur hexadécimale de l'anneau
	transparency: number, -- 1 = anneau masqué
	breathe: boolean,
	wood: string, -- couleur du bois
	lit: boolean, -- lanterne allumée (Neon + PointLight) ou éteinte (verre sombre)
}

local LOOKS: { [string]: RingLook } = table.freeze({
	Locked = table.freeze({ ring = "7C879B", transparency = 1, breathe = false, wood = "7C879B", lit = false }),
	TooExpensive = table.freeze({ ring = "FFC857", transparency = 0.6, breathe = false, wood = "8A5A34", lit = false }),
	Ready = table.freeze({ ring = "6EE09A", transparency = 0.1, breathe = true, wood = "8A5A34", lit = true }),
	Holding = table.freeze({ ring = "FFB65C", transparency = 0, breathe = false, wood = "8A5A34", lit = true }),
})

function PadRules.RingLook(state: string): RingLook
	return LOOKS[state] or LOOKS.Locked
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

-- Bug du 2026-12-07 (test PS5 du créateur) : un poste embauché par le menu Équipe laissait son bouton d'embauche au
-- sol à acheter (refus « Owned ») et bloquait la suite du Réveil. Rend la NOUVELLE table `pads` où chaque bouton
-- « Hire » dont le poste est déjà tenu (`isHired(post)`) est marqué fait à `now`, ou nil si rien ne change. Gratuit :
-- l'embauche a déjà été payée par le menu.
function PadRules.MarkHiredPads(
	onboarding: OnboardingData,
	isHired: (post: string) -> boolean,
	now: number,
	config: ProgressionConfig?
): { [string]: number }?
	local cfg = config or DEFAULT
	local pads: { [string]: number }? = nil
	for _, spec in cfg.Pads do
		local post = spec.post
		if spec.effect == "Hire" and post ~= nil and onboarding.pads[spec.id] == nil and isHired(post) then
			local marked: { [string]: number } = pads or table.clone(onboarding.pads)
			marked[spec.id] = now
			pads = marked
		end
	end
	return pads
end

-- Bug du 2026-12-08 (test PS5 du créateur, « Navette de la gare » refusée « Au maximum pour aujourd'hui ») : les
-- pastilles d'une ligne (panneau d'accueil, téléski, guichet…) s'achètent AUSSI par le panneau d'amélioration, ouvert
-- pendant le Réveil. Le bouton « Step » achetait alors la pastille SUIVANTE de la ligne : moins chère que prévu tant
-- que la ligne n'était pas pleine, puis refus "Cap" (ligne pleine) qui bloquait la voie des chantiers. Chaque bouton
-- Step / LevelUp / Renfort représente désormais une pastille PRÉCISE : son rang parmi les boutons de même effet, même
-- cible, même ligne et même poste, dans l'ordre de la Config (Welcome4, 6, 7, 9 = pastilles 1 à 4 de « Transport »).

local RANKED_EFFECTS: { [string]: boolean } = table.freeze({ Step = true, LevelUp = true, Renfort = true })

local function sameTrack(a: PadSpec, b: PadSpec): boolean
	return a.effect == b.effect and a.target == b.target and a.line == b.line and a.post == b.post
end

-- Rang (1..n) du bouton parmi ceux de sa piste de progression (Step, LevelUp, Renfort) ; nil pour les autres effets
-- ou un bouton absent de la Config.
function PadRules.Rank(spec: PadSpec, config: ProgressionConfig?): number?
	if not RANKED_EFFECTS[spec.effect] then
		return nil
	end
	local rank = 0
	for _, other in (config or DEFAULT).Pads do
		if sameTrack(other, spec) then
			rank += 1
			if other.id == spec.id then
				return rank
			end
		end
	end
	return nil
end

-- Rend la NOUVELLE table `pads` où chaque bouton Step / LevelUp / Renfort déjà obtenu autrement (progression actuelle
-- `progressOf(spec)` >= son rang : pastilles de la ligne, niveau du bâtiment − 1, renforts du poste) est marqué fait à
-- `now`, ou nil si rien ne change. Gratuit : la pastille a déjà été payée par le panneau ou le menu Équipe.
-- `progressOf` renvoie nil si l'objet visé n'existe pas (bouton laissé tel quel).
function PadRules.MarkDonePads(
	onboarding: OnboardingData,
	progressOf: (spec: PadSpec) -> number?,
	now: number,
	config: ProgressionConfig?
): { [string]: number }?
	local cfg = config or DEFAULT
	local pads: { [string]: number }? = nil
	for _, spec in cfg.Pads do
		if onboarding.pads[spec.id] == nil and RANKED_EFFECTS[spec.effect] then
			local rank = PadRules.Rank(spec, cfg)
			local progress = progressOf(spec)
			if rank ~= nil and progress ~= nil and progress >= rank then
				local marked: { [string]: number } = pads or table.clone(onboarding.pads)
				marked[spec.id] = now
				pads = marked
			end
		end
	end
	return pads
end

-- QA O1 (qa-argent-accueil-2026-12-09) : plaques « Offert » dont l'objet a disparu pendant le Réveil (piste retirée au
-- chargement après un changement du gabarit, par exemple) : à désinscrire pour que le joueur les reprenne (toujours à
-- 0 €, primes déjà versées une seule fois). Sinon OpenTBar répond « NoSlope » sans fin et la construction par menu est
-- fermée (« Phase ») : partie bloquée. Liste vide hors de ce cas.
function PadRules.LostGifts(pads: { [string]: number }, slopeCount: number, liftCount: number): { string }
	local lost: { string } = {}
	if pads.OpenSlope ~= nil and slopeCount <= 0 then
		table.insert(lost, "OpenSlope")
	end
	if pads.OpenTBar ~= nil and liftCount <= 0 then
		table.insert(lost, "OpenTBar")
	end
	return lost
end

return table.freeze(PadRules)
