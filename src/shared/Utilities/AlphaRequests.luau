--!strict
-- AlphaRequests : schéma des arguments des Remotes client -> serveur de l'alpha (validateurs Guard) et réponse de refus tant qu'une fonctionnalité n'est pas branchée. Propriétaire : lead-luau-developer.
-- Module PUR. Catalogue (débits, descriptions) : Types/Network. Refus en jeu : Services/AlphaGateService. Testé :
-- tests/unit/AlphaSocle.spec.
--
-- Règle R3 (spec phase 4 §9) : INTENTIONS seulement. Aucun montant, prix, position 3D du monde, résultat de tirage,
-- note ou horodatage n'est accepté du client. AUCUNE Remote pour : primes, gains hors ligne, récompense de retour,
-- découvertes, notes du Guide (décisions serveur seulement ; `IsForbiddenName` le vérifie sur tout le catalogue).
-- Chaque validateur exige le nombre EXACT d'arguments (un argument en trop = rejet "invalid" compté par Net).

local Alpha = require(script.Parent.Parent.Types.Alpha)
local AlphaSave = require(script.Parent.AlphaSave)
local ClientContract = require(script.Parent.Parent.Types.ClientContract)
local Guard = require(script.Parent.Guard)
local Limits = require(script.Parent.Parent.Config.Limits)
local World = require(script.Parent.Parent.Config.World)

export type Validator = (...unknown) -> boolean

local MAX_USER_ID = 2 ^ 53

local function count(...: unknown): number
	return select("#", ...)
end

local function isId(value: unknown): boolean
	return Guard.Integer(value, 1, Limits.MaxId)
end

local function isValley(value: unknown): boolean
	return Guard.Integer(value, 1, World.ValleyCount)
end

local function isUserId(value: unknown): boolean
	return Guard.Integer(value, 1, MAX_USER_ID)
end

local function isRole(value: unknown): boolean
	return Guard.OneOf(value, Alpha.StaffRoles)
end

local function noArgument(...: unknown): boolean
	return count(...) == 0
end

local function roleOnly(...: unknown): boolean
	return count(...) == 1 and isRole((...))
end

local function idOnly(...: unknown): boolean
	return count(...) == 1 and isId((...))
end

local function valleyOnly(...: unknown): boolean
	return count(...) == 1 and isValley((...))
end

local VALIDATORS: { [string]: Validator } = {
	-- Employés (lot 4) : (role ∈ SnowGroomer | Waiter | Cashier). Salaire, prix de formation, grade : serveur.
	StaffHire = roleOnly,
	StaffFire = roleOnly,
	StaffTrain = roleOnly,
	-- Domaine (lot 3) : (item ∈ NightLights). Prix et déblocage (télésiège ouvert) : serveur.
	DomainPurchase = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), Alpha.DomainItems)
	end,
	-- Cabane (lot 6) : achat sans argument ; pose (item du catalogue de mobilier, x, y, z locaux à la cabane, cran) ;
	-- retrait (identifiant d'objet intérieur) ; point d'apparition ("Base" | "Chalet").
	ChaletBuy = noArgument,
	ChaletPlace = function(...: unknown): boolean
		if count(...) ~= 5 then
			return false
		end
		local item, x, y, z, rot = ...
		local limit = Limits.ChaletCoordinateLimit
		return AlphaSave.IsCatalogId(item)
			and Guard.NumberInRange(x, -limit, limit)
			and Guard.NumberInRange(y, -limit, limit)
			and Guard.NumberInRange(z, -limit, limit)
			and Guard.Integer(rot, 0, Limits.RotationSteps - 1)
	end,
	ChaletRemove = idOnly,
	SpawnChoose = function(...: unknown): boolean
		return count(...) == 1 and Guard.OneOf((...), Alpha.SpawnChoices)
	end,
	-- Coffre de rangement (lot 6) : ranger une décoration posée (identifiant) ; la reposer (emplacement du coffre, x, z
	-- locaux à la vallée, cran, degrés optionnels comme BuildPlace).
	DecorStore = idOnly,
	DecorRestore = function(...: unknown): boolean
		local n = count(...)
		if n ~= 4 and n ~= 5 then
			return false
		end
		local slot, x, z, rot, fineRot = ...
		return Guard.Integer(slot, 1, Limits.SchemaMaxStoredDecor)
			and Guard.NumberInRange(x, -Limits.CoordinateLimit, Limits.CoordinateLimit)
			and Guard.NumberInRange(z, -Limits.CoordinateLimit, Limits.CoordinateLimit)
			and Guard.Integer(rot, 0, Limits.RotationSteps - 1)
			and (n == 4 or Guard.Integer(fineRot, 0, Limits.FineRotationMax))
	end,
	-- Collection (lot 6) : appliquer une variante possédée à un objet de SA station ("" = apparence d'origine).
	CosmeticApply = function(...: unknown): boolean
		if count(...) ~= 2 then
			return false
		end
		local objectId, variant = ...
		return isId(objectId) and (variant == "" or AlphaSave.IsCatalogId(variant))
	end,
	-- Coffres (lot 6) : ouvrir un coffre en stock (tirage serveur AVANT l'animation) ; atelier : objet manquant choisi.
	ChestOpen = noArgument,
	ShardCraft = function(...: unknown): boolean
		return count(...) == 1 and AlphaSave.IsCatalogId((...))
	end,
	-- Serveurs (lot 7) : « Jouer seul » / retour public, sans argument (destination décidée par le serveur).
	SoloPlay = noArgument,
	PublicJoin = noArgument,
	-- Visites (lot 7) : entrée d'une vallée du serveur ; « j'aime » de la station d'une vallée.
	VisitTeleport = valleyOnly,
	StationLike = valleyOnly,
	-- Collaborateur (lot 7, D8) : proposer (UserId d'un joueur PRÉSENT, vérifié par le serveur) ; répondre (UserId du
	-- propriétaire qui a proposé, accepter ?) ; mettre fin (sans argument : l'un ou l'autre).
	CollabGrant = function(...: unknown): boolean
		return count(...) == 1 and isUserId((...))
	end,
	CollabRespond = function(...: unknown): boolean
		if count(...) ~= 2 then
			return false
		end
		local ownerUserId, accept = ...
		return isUserId(ownerUserId) and Guard.Boolean(accept)
	end,
	CollabRevoke = noArgument,
}

-- Ordre stable (tests, documentation, AlphaGateService).
local NAMES: { string } = {}
for name in VALIDATORS do
	table.insert(NAMES, name)
end
table.sort(NAMES)

-- Mots interdits dans le nom d'une Remote client -> serveur (R3) : rien ne se réclame.
local FORBIDDEN_WORDS = table.freeze({
	"Offline",
	"Return",
	"Reward",
	"Discover",
	"Guide",
	"Flake",
	"Note",
	"Bonus",
	"Objective",
	"Claim",
	"Prime",
	"Credit",
	"Income",
})

local AlphaRequests = {}

AlphaRequests.Validators = table.freeze(VALIDATORS)
AlphaRequests.Names = table.freeze(NAMES)
AlphaRequests.ForbiddenWords = FORBIDDEN_WORDS

function AlphaRequests.IsAlphaRemote(name: string): boolean
	return VALIDATORS[name] ~= nil
end

-- Nom de Remote client -> serveur qui laisserait réclamer une prime, un gain hors ligne, une récompense, une découverte
-- ou une note (R3) ?
function AlphaRequests.IsForbiddenName(name: string): boolean
	for _, word in FORBIDDEN_WORDS do
		if string.find(name, word, 1, true) ~= nil then
			return true
		end
	end
	return false
end

-- Réponse d'une intention dont le lot n'est pas branché : refus propre, rien n'est modifié ni débité.
function AlphaRequests.GatedReply(name: string): ClientContract.ActionResult
	return { action = name :: any, ok = false, error = "Unavailable" }
end

return table.freeze(AlphaRequests)
