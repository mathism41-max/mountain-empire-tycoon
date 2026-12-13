--!strict
-- RefonteRequests : schéma des arguments des Remotes client -> serveur de la refonte (boutons au sol, guichet, employés, pastilles, arbre, boosts, cadeau du jour) et ce que le serveur doit vérifier pour chacune. Propriétaire : lead-luau-developer.
-- Module PUR. Catalogue (débits, descriptions) : Types/Network. Tant que l'étape B2 n'a pas branché le service d'une
-- Remote, Services/AlphaGateService la refuse proprement ("Unavailable", rien n'est modifié). Testé :
-- tests/unit/Refonte.spec.
--
-- INTENTIONS seulement (skill roblox-security-review, R3 de l'alpha) : aucun prix, montant, XP, durée, position,
-- horodatage ni résultat n'est accepté du client. Nombre EXACT d'arguments (un argument en trop = rejet compté).
-- Rien ne se « réclame » : le cadeau du jour s'OUVRE quand le serveur l'a rendu prêt (20 h serveur), comme un coffre
-- (ChestOpen) ; son contenu et son montant sont décidés par le serveur.
--
-- Ce que le SERVEUR vérifie (B2), en plus du débit et du schéma appliqués par Net :
--   PadBuy(padId)            profil chargé ; vallée occupée par le joueur ; phase "Awakening" (sinon "Phase") ; bouton
--                            de la Config, VISIBLE (1er non acheté de sa voie, conditions remplies, sinon "Locked"),
--                            pas déjà acheté ("Owned") ; personnage à portée du bouton (distance serveur, "TooFar") ;
--                            prix de la Config ("Funds") ; « état avant argent » (inscrit puis débite, retire si échec) ;
--                            XP SmallPad / Step / Build selon l'effet, par la règle du record.
--   StepBuy(objectId, line)  objet de SA station (recherche dans sa station, "NotOwner" sinon) ; ligne connue pour ce
--                            genre ; pastille suivante existante ("Cap") ; niveau du bâtiment et étoiles requis
--                            ("Locked") ; prix Config × (1 − remise de l'arbre plafonnée) arrondi à 0,10 € ("Funds") ;
--                            quarantaine ("Maintenance") ; prix ajouté à `paid` de l'objet (remboursement) ; XP Step
--                            (record "<genre>#<rang>/<ligne>"). « Passer au niveau 2 » reste BuildUpgrade (barre pleine).
--   StepBuyAll(objectId, line) DEC-144 point 4 : StepBuy répété par le serveur sur CETTE ligne (mêmes contrôles, vrai
--                            prix de chaque pastille, sans remise de lot) tant qu'il réussit, au plus
--                            UpgradeRules.BuyAllMax (100) ; arrêt au premier refus (fonds, ligne pleine, tranche fermée).
--   StationBuyAll()          DEC-172 §4 (lot 4) : AUCUN argument. Profil chargé ("NotLoaded") ; vallée occupée par le
--                            joueur ("NotOwner") ; carnet acheté (Réveil : "Phase") ; pas de cinématique déclarée
--                            ("Busy") ; quarantaine ("Maintenance"). Pastilles de toute la station (UpgradeService
--                            .BuyAllStation), moins chère d'abord, chacune par BuyStep, au plus UpgradeRules.StationBuyMax
--                            (200), arrêt dès que le solde ne suffit plus. Jamais les plaques de nouveaux bâtiments.
--   PostHire(post)           poste ouvert (Rental : location niv. 2 ; Bar : comptoir réparé ; sinon "Locked") ; pas
--                            déjà embauché ("Owned") ; prix × (1 − HireDiscount) ("Funds") ; XP Build (record par poste).
--                            1re embauche : la patience du guichet passe de « infinie » à 60 s (Patience).
--   PostTrain(post, trait)   poste embauché ("Locked") ; pastille suivante ("Cap") ; prix × (1 − remise "Staff") ;
--                            XP Step (record "Crew#<poste>/<qualité>").
--   CounterServe(post)       comptoir construit dans SA vallée ; personnage sur le tapis de service (distance
--                            serveur) ; un client au comptoir (sinon AUCUNE réponse, aucun son) ; le client paie le prix
--                            calculé par le serveur (× Fête), crédit "Customer" ; XP ClientManual ; cadence par le seau
--                            (≈ 0,25 s entre deux pressions).
--   SkillUnlock(skillId)     SkillTreeRules.CanUnlock (TreeClosed, BranchClosed, Previous, Level, Points) ; aucun argent.
--   SkillRespec()            gratuit (aucun argent) : rend les ❄ des branches (pas la maîtrise), retire tous les effets.
--                            DEC-136 point 3 (SEC-06) : 1re tout de suite, puis 1 toutes les 20 h réelles (os.time
--                            serveur, progress.respecAt) ; trop tôt : "Cooldown" + waitSeconds ; rien à rendre : "Current".
--   MasteryBuy(branch)       branche complète ; 1 ❄ ; cosmétique seulement (aucun effet de simulation).
--   BoostActivate("Rush")    DEC-068 : Coup de feu au guichet : vallée du joueur ("NotOwner"), ni actif ("Busy") ni en
--                            attente ("NotReady") ; ×1,5, 120 s puis 600 s d'attente ; aucun argent ni stock.
--   BoostActivate(kind)      stock > 0 ("NoStock") ; reste après prolongation <= MaxRemainingSeconds ("Cap") ; Fête :
--                            plafond quotidien (jour réel serveur, "Cap") ; horodatages serveur seulement.
--   DailyGiftOpen()          os.time() >= lastAt + 20 h ("NotReady") ; jour suivant du cycle ; montant = minutes du
--                            revenu de référence enregistré par le serveur, plancher, arrondi à 0,50 € en dessous ;
--                            crédit par un payeur RÉSERVÉ (comme les primes d'objectif), jamais par Credit public.
--   SignatureUse(use)        arbre v2 (SignatureService) : compétence acquise ("Locked" : ACC_SB pour "Bell", REM_SB
--                            pour "Lever") ; vallée occupée par le joueur ("NotOwner") ; station ouverte
--                            ("Unavailable") ; recharge ("NotReady") ; geste déjà en cours ("Busy" : car en route,
--                            Heure de pointe active). Aucun argent ni XP ; refus comptés (SignatureService.GetRefusals).

local Guard = require(script.Parent.Guard)
local Limits = require(script.Parent.Parent.Config.Limits)
local Refonte = require(script.Parent.Parent.Types.Refonte)

export type Validator = (...unknown) -> boolean

-- Longueurs maximales des identifiants de catalogue envoyés par le client (format ^%a[%w_]*$).
local PAD_ID_MAX = 40 -- DEC-056 : plaques d'apparence « Look_<cible>_<version>_<id> » (LookRules.ParsePadId)
local LINE_ID_MAX = 16
local SKILL_ID_MAX = 16

local function count(...: unknown): number
	return select("#", ...)
end

local function isCatalogId(value: unknown, maxLength: number): boolean
	return typeof(value) == "string"
		and #value >= 1
		and #value <= maxLength
		and string.match(value, "^%a[%w_]*$") ~= nil
end

local function noArgument(...: unknown): boolean
	return count(...) == 0
end

-- (objectId: entier 1..MaxId, line: identifiant de ligne) : StepBuy et StepBuyAll.
local function stepTarget(...: unknown): boolean
	if count(...) ~= 2 then
		return false
	end
	local objectId, line = ...
	return Guard.Integer(objectId, 1, Limits.MaxId) and isCatalogId(line, LINE_ID_MAX)
end

local function postOnly(...: unknown): boolean
	return count(...) == 1 and Guard.OneOf((...), Refonte.StaffPosts)
end

local VALIDATORS: { [string]: Validator } = {
	PadBuy = function(...: unknown): boolean
		return count(...) == 1 and isCatalogId((...), PAD_ID_MAX)
	end,
	StepBuy = stepTarget,
	-- DEC-144 point 4 : « Tout acheter » : même schéma (objet, ligne), aucun nombre de pastilles ni montant du client.
	StepBuyAll = stepTarget,
	-- DEC-172 §4 (lot 4) : « Tout acheter » de la station : aucun argument (ni objet, ni nombre, ni montant).
	StationBuyAll = noArgument,
	PostHire = postOnly,
	PostTrain = function(...: unknown): boolean
		if count(...) ~= 2 then
			return false
		end
		local post, trait = ...
		return Guard.OneOf(post, Refonte.StaffPosts) and Guard.OneOf(trait, Refonte.StaffTraits)
	end,
	CounterServe = postOnly,
	SkillUnlock = function(...: unknown): boolean
		return count(...) == 1 and isCatalogId((...), SKILL_ID_MAX)
	end,
	SkillRespec = noArgument,
	MasteryBuy = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), Refonte.SkillBranches)
	end,
	BoostActivate = function(...: unknown): boolean
		-- DEC-068 : "Rush" = Coup de feu au guichet (hors de BoostKinds : ni réserve ni sauvegarde).
		return count(...) == 1 and (Guard.OneOf((...), Refonte.BoostKinds) or (...) == "Rush")
	end,
	DailyGiftOpen = noArgument,
	-- Arbre v2 (DEC-074) : un geste ("Bell" | "Lever"), rien d'autre (aucun instant, aucun nombre de skieurs).
	SignatureUse = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), Refonte.SignatureUseKinds)
	end,
}

local NAMES: { string } = {}
for name in VALIDATORS do
	table.insert(NAMES, name)
end
table.sort(NAMES)

local RefonteRequests = {}

RefonteRequests.Validators = table.freeze(VALIDATORS)
RefonteRequests.Names = table.freeze(NAMES)

function RefonteRequests.IsRefonteRemote(name: string): boolean
	return VALIDATORS[name] ~= nil
end

return table.freeze(RefonteRequests)
