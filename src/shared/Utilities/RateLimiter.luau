--!strict
-- RateLimiter : seau à jetons par joueur et par clé (ex. nom de Remote). Propriétaire : lead-luau-developer.
-- Usage serveur : local limiter = RateLimiter.new(10, 5); if not limiter:Consume(player, "Build") then return end

export type RateLimiter = {
	-- Retourne true si un jeton a été consommé (appel autorisé), false sinon.
	Consume: (self: RateLimiter, owner: Player, key: string) -> boolean,
	-- Oublie tous les seaux d'un joueur (à appeler à PlayerRemoving).
	Clear: (self: RateLimiter, owner: Player) -> (),
	-- m4 : oublie les seaux des joueurs partis (Instance sans parent) ; renvoie le nombre de joueurs oubliés.
	Purge: (self: RateLimiter) -> number,
	-- Nombre de joueurs suivis (diagnostic, tests).
	Count: (self: RateLimiter) -> number,
}

type Bucket = { tokens: number, updatedAt: number }

-- m4 (revue QA éclairage du 2026-12-09) : purge automatique des joueurs partis tous les PURGE_EVERY nouveaux joueurs
-- (filet de sécurité si Clear n'est pas appelé ; Net l'appelle à PlayerRemoving).
local PURGE_EVERY = 32

local RateLimiter = {}

-- `clock` est injectable pour les tests unitaires (par défaut os.clock).
function RateLimiter.new(capacity: number, refillPerSecond: number, clock: (() -> number)?): RateLimiter
	assert(capacity >= 1 and capacity == capacity, "RateLimiter: capacity doit être >= 1")
	assert(refillPerSecond >= 0 and refillPerSecond == refillPerSecond, "RateLimiter: refill invalide")
	local now = clock or os.clock

	-- m4 (revue QA) : références FORTES. Sous Roblox, une Instance gardée seulement comme clé faible peut quitter la table
	-- alors qu'elle existe encore (seau remis à zéro au hasard du ramasse-miettes : débit contourné). Purge explicite :
	-- Clear (PlayerRemoving, Net) et Purge (joueurs partis), appelée aussi tous les PURGE_EVERY nouveaux joueurs.
	local buckets: { [Player]: { [string]: Bucket } } = {}
	local added = 0

	local self = {} :: RateLimiter

	function self.Consume(_: RateLimiter, owner: Player, key: string): boolean
		local perOwner = buckets[owner]
		if perOwner == nil then
			added += 1
			if added % PURGE_EVERY == 0 then
				self:Purge()
			end
			perOwner = {}
			buckets[owner] = perOwner
		end
		local t = now()
		local bucket = perOwner[key]
		if bucket == nil then
			bucket = { tokens = capacity, updatedAt = t }
			perOwner[key] = bucket
		else
			local elapsed = math.max(0, t - bucket.updatedAt)
			bucket.tokens = math.min(capacity, bucket.tokens + elapsed * refillPerSecond)
			bucket.updatedAt = t
		end
		if bucket.tokens >= 1 then
			bucket.tokens -= 1
			return true
		end
		return false
	end

	function self.Clear(_: RateLimiter, owner: Player)
		buckets[owner] = nil
	end

	function self.Purge(_: RateLimiter): number
		local removed = 0
		for owner in buckets do
			-- Joueurs factices des tests (tables) : jamais purgés.
			if typeof(owner) == "Instance" and owner.Parent == nil then
				buckets[owner] = nil
				removed += 1
			end
		end
		return removed
	end

	function self.Count(_: RateLimiter): number
		local count = 0
		for _ in buckets do
			count += 1
		end
		return count
	end

	return self
end

return RateLimiter
