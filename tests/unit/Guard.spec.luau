--!strict
-- Guard.spec : tests des prédicats de validation (Guard) et du seau à jetons (RateLimiter) utilisés par Net. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Guard = require(ReplicatedStorage.Shared.Utilities.Guard)
local RateLimiter = require(ReplicatedStorage.Shared.Utilities.RateLimiter)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

return function(test: TestKit.TestFn)
	test("Guard.Integer : bornes, NaN, infini, non entier, mauvais type", function()
		True(Guard.Integer(1, 1, 32))
		True(Guard.Integer(32, 1, 32))
		Equal(Guard.Integer(0, 1, 32), false, "sous le min")
		Equal(Guard.Integer(33, 1, 32), false, "au-dessus du max")
		Equal(Guard.Integer(1.5, 1, 32), false, "non entier")
		Equal(Guard.Integer(0 / 0, 1, 32), false, "NaN")
		Equal(Guard.Integer(math.huge, 1, math.huge), false, "infini")
		Equal(Guard.Integer("1", 1, 32), false, "chaîne")
		Equal(Guard.Integer(nil, 1, 32), false, "nil")
		Equal(Guard.Integer({}, 1, 32), false, "table")
	end)

	test("Guard.FiniteNumber et Guard.String", function()
		True(Guard.FiniteNumber(-4096))
		Equal(Guard.FiniteNumber(-math.huge), false)
		True(Guard.String("abc", 1, 3))
		Equal(Guard.String("abcd", 1, 3), false)
		Equal(Guard.String("", 1, 3), false)
		Equal(Guard.String("\255", 1, 3), false, "UTF-8 invalide")
	end)

	test("RateLimiter : rafale de 2 puis recharge de 1 jeton par seconde (débit de TutorialAdvance)", function()
		local t = 0
		local limiter = RateLimiter.new(2, 1, function()
			return t
		end)
		-- `any` : un joueur factice suffit (le limiteur n'utilise que l'identité de la clé).
		local owner = {} :: any
		True(limiter:Consume(owner, "TutorialAdvance"))
		True(limiter:Consume(owner, "TutorialAdvance"))
		Equal(limiter:Consume(owner, "TutorialAdvance"), false, "seau vide")
		t = 0.5
		Equal(limiter:Consume(owner, "TutorialAdvance"), false, "demi-jeton seulement")
		t = 1.0
		True(limiter:Consume(owner, "TutorialAdvance"), "un jeton rechargé")
		t = 100
		True(limiter:Consume(owner, "TutorialAdvance"))
		True(limiter:Consume(owner, "TutorialAdvance"))
		Equal(limiter:Consume(owner, "TutorialAdvance"), false, "plafonné à la capacité")
	end)

	test("RateLimiter : seaux séparés par joueur et par clé, Clear", function()
		local t = 0
		local limiter = RateLimiter.new(1, 0, function()
			return t
		end)
		local a, b = {} :: any, {} :: any
		True(limiter:Consume(a, "X"))
		Equal(limiter:Consume(a, "X"), false)
		True(limiter:Consume(a, "Y"), "autre clé")
		True(limiter:Consume(b, "X"), "autre joueur")
		limiter:Clear(a)
		True(limiter:Consume(a, "X"), "après Clear")
	end)
end
