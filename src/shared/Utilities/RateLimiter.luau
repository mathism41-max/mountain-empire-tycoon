--!strict
-- RateLimiter : seau à jetons par joueur et par clé (ex. nom de Remote). Propriétaire : lead-luau-developer.
-- Usage serveur : local limiter = RateLimiter.new(10, 5); if not limiter:Consume(player, "Build") then return end

export type RateLimiter = {
	-- Retourne true si un jeton a été consommé (appel autorisé), false sinon.
	Consume: (self: RateLimiter, owner: Player, key: string) -> boolean,
	-- Oublie tous les seaux d'un joueur (à appeler à PlayerRemoving).
	Clear: (self: RateLimiter, owner: Player) -> (),
}

type Bucket = { tokens: number, updatedAt: number }

local RateLimiter = {}

-- `clock` est injectable pour les tests unitaires (par défaut os.clock).
function RateLimiter.new(capacity: number, refillPerSecond: number, clock: (() -> number)?): RateLimiter
	assert(capacity >= 1 and capacity == capacity, "RateLimiter: capacity doit être >= 1")
	assert(refillPerSecond >= 0 and refillPerSecond == refillPerSecond, "RateLimiter: refill invalide")
	local now = clock or os.clock

	-- Clés faibles : un Player détruit sans Clear() n'est pas retenu en mémoire.
	-- `any` : setmetatable n'accepte pas directement une table typée par indexeur en mode strict.
	local buckets: { [Player]: { [string]: Bucket } } = setmetatable({} :: any, { __mode = "k" })

	local self = {} :: RateLimiter

	function self.Consume(_: RateLimiter, owner: Player, key: string): boolean
		local perOwner = buckets[owner]
		if perOwner == nil then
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

	return self
end

return RateLimiter
