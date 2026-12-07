--!strict
-- SkillTreeRules : règles PURES de l'arbre « Savoir-faire d'Émile » (128 compétences) : achat d'une compétence, coût, ❄ disponibles, réattribution, maîtrise, totaux des effets plafonnés. Propriétaire : lead-luau-developer.
-- Aucun service ni Instance : testé par tests/unit/Refonte.spec. Le serveur (ProgressService, B2) décide de chaque
-- achat (Remote SkillUnlock : identifiant seulement). Référence : docs/design/ARBRE_COMPETENCES_XP.md §2 et §5.
-- Règle clé : aucune compétence ne donne d'argent ni d'XP, ni ne débloque un objet à construire ; chaque chiffre
-- est plafonné (Tree.Caps) quel que soit l'ensemble des compétences acquises.

local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local Refonte = require(script.Parent.Parent.Types.Refonte)
local XpRules = require(script.Parent.XpRules)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type SkillNodeSpec = Refonte.SkillNodeSpec
type SkillRefusal = Refonte.SkillRefusal

-- Contexte de l'achat (vu par le serveur).
export type UnlockContext = {
	level: number, -- niveau du joueur
	points: number, -- ❄ disponibles (SkillTreeRules.AvailablePoints)
	-- Phase du joueur : informative seulement. DEC-046 point 2 (« arbre ouvert au niveau 3, ≈ 4 min ») : l'arbre s'ouvre
	-- au niveau Tree.OpenLevel, PENDANT le Réveil aussi (le carnet d'Émile ouvre la construction libre, pas l'arbre).
	-- Correction B2 du contrat B1, qui exigeait aussi la phase "FreeBuild".
	phase: Refonte.Phase?,
	owned: { [string]: number }, -- compétences acquises (id -> os.time())
}

local SkillTreeRules = {}

local DEFAULT = EconomyProgression

-- Index des nœuds par identifiant, par configuration (les tests injectent la leur).
local indexCache: { [any]: { [string]: SkillNodeSpec } } = setmetatable({}, { __mode = "k" }) :: any

local function indexOf(config: ProgressionConfig): { [string]: SkillNodeSpec }
	local cached = indexCache[config]
	if cached then
		return cached
	end
	local map: { [string]: SkillNodeSpec } = {}
	for _, node in config.Tree.Nodes do
		map[node.id] = node
	end
	indexCache[config] = map
	return map
end

function SkillTreeRules.GetNode(id: string, config: ProgressionConfig?): SkillNodeSpec?
	if typeof(id) ~= "string" then
		return nil
	end
	return indexOf(config or DEFAULT)[id]
end

-- Coût en ❄ : 1 pour les étages, 2 pour les signatures.
function SkillTreeRules.Cost(node: SkillNodeSpec, config: ProgressionConfig?): number
	local c = config or DEFAULT
	return if node.stage == "SA" or node.stage == "SB" then c.Tree.Cost.Signature else c.Tree.Cost.Stage
end

-- Niveau minimal du nœud : max(ouverture de la branche, niveau de l'étage) ; signature : son niveau propre.
function SkillTreeRules.MinLevel(node: SkillNodeSpec, config: ProgressionConfig?): number
	local tree = (config or DEFAULT).Tree
	local open = tree.BranchOpenLevel[node.branch] or 0
	if node.stage == "SA" then
		return math.max(open, tree.SignatureLevel[node.branch][1])
	elseif node.stage == "SB" then
		return math.max(open, tree.SignatureLevel[node.branch][2])
	end
	return math.max(open, tree.StageLevel[node.stage] or 0)
end

-- Maillon qui doit être acquis avant : n - 1 dans la chaîne ; SA : maillon 6 ; SB : maillon 14 ; 1 : aucun.
function SkillTreeRules.Previous(node: SkillNodeSpec): string?
	if node.stage == "SA" then
		return `{node.branch}_06`
	elseif node.stage == "SB" then
		return `{node.branch}_14`
	elseif node.index > 1 then
		return string.format("%s_%02d", node.branch, node.index - 1)
	end
	return nil
end

-- La branche est-elle ouverte à ce niveau ? (Village : seulement si VillageAvailable.)
function SkillTreeRules.IsBranchOpen(branch: string, level: number, config: ProgressionConfig?): boolean
	local tree = (config or DEFAULT).Tree
	if branch == "VIL" and not tree.VillageAvailable then
		return false
	end
	local open = tree.BranchOpenLevel[branch]
	return open ~= nil and level >= math.max(open, tree.OpenLevel)
end

-- Peut-on acheter `id` ? Ordre des refus (stable, testé) : Unknown, Owned, TreeClosed, BranchClosed, Previous,
-- Level, Points. Ne modifie rien.
function SkillTreeRules.CanUnlock(
	id: string,
	context: UnlockContext,
	config: ProgressionConfig?
): (boolean, SkillRefusal?)
	local c = config or DEFAULT
	local node = SkillTreeRules.GetNode(id, c)
	if node == nil then
		return false, "Unknown"
	end
	if context.owned[id] ~= nil then
		return false, "Owned"
	end
	if context.level < c.Tree.OpenLevel then
		return false, "TreeClosed"
	end
	if not SkillTreeRules.IsBranchOpen(node.branch, context.level, c) then
		return false, "BranchClosed"
	end
	local previous = SkillTreeRules.Previous(node)
	if previous ~= nil and context.owned[previous] == nil then
		return false, "Previous"
	end
	if context.level < SkillTreeRules.MinLevel(node, c) then
		return false, "Level"
	end
	if context.points < SkillTreeRules.Cost(node, c) then
		return false, "Points"
	end
	return true, nil
end

-- ❄ dépensés dans les branches (compétences connues seulement ; une compétence retirée de la Config ne coûte rien).
function SkillTreeRules.PointsSpent(owned: { [string]: number }, config: ProgressionConfig?): number
	local c = config or DEFAULT
	local spent = 0
	for id in owned do
		local node = SkillTreeRules.GetNode(id, c)
		if node then
			spent += SkillTreeRules.Cost(node, c)
		end
	end
	return spent
end

-- ❄ dépensés en maîtrise (cosmétique, jamais rendus).
function SkillTreeRules.MasterySpent(mastery: { [string]: number }, config: ProgressionConfig?): number
	local c = config or DEFAULT
	local total = 0
	for _, count in mastery do
		if count == count and count > 0 then
			total += math.floor(count) * c.Tree.Cost.Mastery
		end
	end
	return total
end

-- ❄ disponibles = gagnés (niveaux + bonus de chapitres) − branches − maîtrise. Peut être négatif seulement sur une
-- sauvegarde corrompue : le service force alors une réattribution (Respec) au chargement.
function SkillTreeRules.AvailablePoints(
	level: number,
	pointsBonus: number,
	owned: { [string]: number },
	mastery: { [string]: number },
	config: ProgressionConfig?
): number
	local c = config or DEFAULT
	return XpRules.PointsEarned(level, c.Points)
		+ pointsBonus
		- SkillTreeRules.PointsSpent(owned, c)
		- SkillTreeRules.MasterySpent(mastery, c)
end

-- Réattribution (gratuite, sans limite) : renvoie les ❄ rendus (branches seulement, pas la maîtrise).
-- Le service vide ensuite `skills` ; la maîtrise reste.
function SkillTreeRules.RespecRefund(owned: { [string]: number }, config: ProgressionConfig?): number
	return SkillTreeRules.PointsSpent(owned, config)
end

-- Branche complète (16 / 16) : la maîtrise devient achetable (1 ❄ = 1 récompense cosmétique).
function SkillTreeRules.IsBranchComplete(
	branch: string,
	owned: { [string]: number },
	config: ProgressionConfig?
): boolean
	local c = config or DEFAULT
	local count = 0
	for _, node in c.Tree.Nodes do
		if node.branch == branch then
			if owned[node.id] == nil then
				return false
			end
			count += 1
		end
	end
	return count > 0
end

-- Somme BRUTE des effets des compétences acquises, par chiffre (sans plafond). `context` filtre les effets à portée
-- conditionnelle : "NoDayCycle" (repli de PIS_SB) compte seulement si `dayCycle` est faux.
function SkillTreeRules.RawTotals(
	owned: { [string]: number },
	dayCycle: boolean?,
	config: ProgressionConfig?
): { [string]: number }
	local c = config or DEFAULT
	local totals: { [string]: number } = {}
	for id in owned do
		local node = SkillTreeRules.GetNode(id, c)
		if node then
			for _, effect in node.effects do
				if not (effect.scope == "NoDayCycle" and dayCycle == true) then
					totals[effect.stat] = (totals[effect.stat] or 0) + effect.amount
				end
			end
		end
	end
	return totals
end

-- Totaux PLAFONNÉS (Tree.Caps). Un chiffre sans plafond déclaré vaut 0 (sécurité : jamais d'effet non borné).
function SkillTreeRules.Totals(
	owned: { [string]: number },
	dayCycle: boolean?,
	config: ProgressionConfig?
): { [string]: number }
	local c = config or DEFAULT
	local raw = SkillTreeRules.RawTotals(owned, dayCycle, c)
	local totals: { [string]: number } = {}
	for stat, value in raw do
		local cap = c.Tree.Caps[stat]
		totals[stat] = if cap == nil then 0 else math.min(value, cap)
	end
	return totals
end

-- Patience au guichet ajoutée par l'arbre (s) : permanente + (pendant une Fête) EVE_11, le tout dans le plafond
-- CounterPatience (40 s). ACC_SB (« NeverLeaves ») est une règle du service (patience infinie), pas un chiffre.
function SkillTreeRules.CounterPatienceBonus(
	totals: { [string]: number },
	partyActive: boolean,
	config: ProgressionConfig?
): number
	local c = config or DEFAULT
	local value = (totals.CounterPatience or 0) + (if partyActive then totals.PartyCounterPatience or 0 else 0)
	return math.min(value, c.Tree.Caps.CounterPatience)
end

-- La compétence porte-t-elle cette règle qualitative (signatures) ?
function SkillTreeRules.HasRule(
	owned: { [string]: number },
	rule: Refonte.SkillRule,
	config: ProgressionConfig?
): boolean
	local c = config or DEFAULT
	for id in owned do
		local node = SkillTreeRules.GetNode(id, c)
		if node and node.rule == rule then
			return true
		end
	end
	return false
end

return table.freeze(SkillTreeRules)
