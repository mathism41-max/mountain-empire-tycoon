--!strict
-- VisitorHit.spec : coffres v7, suite (COFFRES_V7 §2, §5.2, §8) : lieux et positions des visiteurs partagés client / serveur (VisitorPlaces), boule qui touche un visiteur (VisitorHitRules), résultat "Visitor", Remote VisitorReply, thermos (MovementRules.PotionSpeed), auras et impacts portés (WornRules, Config/WornFx, échelle DEC-097). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Features = require(ReplicatedStorage.Shared.Config.Features)
local Gadget = require(ReplicatedStorage.Shared.Types.Gadget)
local ItemCapabilities = require(ReplicatedStorage.Shared.Config.ItemCapabilities)
local MovementRules = require(ReplicatedStorage.Shared.Utilities.MovementRules)
local Network = require(ReplicatedStorage.Shared.Types.Network)
local SnowballRules = require(ReplicatedStorage.Shared.Utilities.SnowballRules)
local VisitorHitRules = require(ReplicatedStorage.Shared.Utilities.VisitorHitRules)
local VisitorPlaces = require(ReplicatedStorage.Shared.Utilities.VisitorPlaces)
local VisitorTypes = require(ReplicatedStorage.Shared.Types.Visitor)
local World = require(ReplicatedStorage.Shared.Config.World)
local WornFx = require(ReplicatedStorage.Shared.Config.WornFx)
local WornRules = require(ReplicatedStorage.Shared.Utilities.WornRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil
local S = VisitorTypes.Stages

local function places(): VisitorPlaces.Places
	local p = VisitorPlaces.Empty()
	p.liftBottom, p.liftTop = Vector2.new(0, 0), Vector2.new(0, 100)
	p.liftAway = Vector2.new(0, -1)
	p.slope = { Vector2.new(10, 100), Vector2.new(10, 0) }
	p.cafeFront, p.cafeOut = Vector2.new(40, 0), Vector2.new(0, -1)
	p.rentalFront, p.rentalOut = Vector2.new(-40, 0), Vector2.new(0, -1)
	return p
end

return function(test: TestKit.TestFn)
	test("drapeau ItemsV7 éteint", function()
		Equal(Features.ItemsV7, false)
	end)

	test("VisitorPlaces : trajets (piste, file du téléski, café, marche) sans Instance", function()
		local p = places()
		Equal(VisitorPlaces.PathLength(p.slope), 100)
		local mid = VisitorPlaces.AlongPath(p.slope, 0.5)
		Near(mid.X, 10, 1e-9)
		Near(mid.Y, 50, 1e-9)
		local start, onSkis = VisitorPlaces.LocalPosition(p, S.Descent, 0, 0, 7)
		True(onSkis, "à ski sur la piste")
		Near(start.Y, 100, 1e-9)
		local queue = VisitorPlaces.LocalPosition(p, S.LiftQueue, 2, 0, 1)
		-- Vector2 stocke des flottants 32 bits : -8.8 est relu -8.800000190734863 ; 1e-5 stud reste bien plus fin que
		-- tout écart visible (les autres composantes comparées à 1e-9 ici sont des entiers, exacts en 32 bits).
		Near(queue.Y, -(4 + 2 * VisitorPlaces.QueueSpacing), 1e-5, "file au-delà de la gare aval")
		local cafe, cafeSkis = VisitorPlaces.LocalPosition(p, S.Cafe, 0, 0, 1)
		Equal(cafeSkis, false)
		Near((cafe - Vector2.new(40, 0)).Magnitude, 0, 1e-9)
		local walk = VisitorPlaces.LocalPosition(p, S.WalkOut, 0, 1, 1)
		Near((walk - World.VisitorExit).Magnitude, 0, 1e-5, "sortie au bout de la marche (Vector2 = float32)")
		-- Virage : nul aux deux bouts, borné par l'amplitude au milieu.
		local _, offsetStart = VisitorPlaces.CarvePoint(p, S.Descent, 3, 0, start, nil)
		Near(offsetStart, 0, 1e-9)
		local _, offsetMid = VisitorPlaces.CarvePoint(p, S.Descent, 3, 0.5, mid, nil)
		True(math.abs(offsetMid) <= 3.2 + 1e-9)
		-- Avancement extrapolé (même formule que l'affichage).
		Near(VisitorPlaces.Progress(128, 10, 2, 1), 128 / 255 + 0.2, 1e-12)
		Equal(VisitorPlaces.Progress(128, 0, 2, 1), 0)
	end)

	test("VisitorHitRules : étapes permises (ni files des remontées ni guichet ni siège), clé", function()
		for _, stage in { S.LiftQueue, S.ChairQueue, S.TicketQueue, S.Lift, S.Chair } do
			Equal(VisitorHitRules.Eligible(stage), false, `étape {stage}`)
		end
		for _, stage in { S.WalkIn, S.Descent, S.ChairDescent, S.Cafe, S.Terrace, S.CafeQueue, S.WalkOut } do
			True(VisitorHitRules.Eligible(stage), `étape {stage}`)
		end
		Equal(VisitorHitRules.Key(123, 45), "123:45")
	end)

	test("VisitorHitRules.SegmentHit : entrée, manque à côté, au-dessus et en dessous", function()
		local base = Vector3.new(0, 10, 0)
		local fraction = VisitorHitRules.SegmentHit(Vector3.new(-10, 12, 0), Vector3.new(10, 12, 0), base, 0.6)
		assert(fraction, "touché de face")
		True(fraction > 0.3 and fraction < 0.5, `entrée avant le centre ({fraction})`)
		Nil(VisitorHitRules.SegmentHit(Vector3.new(-10, 12, 8), Vector3.new(10, 12, 8), base, 0.6), "à côté")
		Nil(VisitorHitRules.SegmentHit(Vector3.new(-10, 30, 0), Vector3.new(10, 30, 0), base, 0.6), "au-dessus")
		Nil(VisitorHitRules.SegmentHit(Vector3.new(-10, 2, 0), Vector3.new(10, 2, 0), base, 0.6), "sous le sol")
		-- Boule qui tombe à la verticale sur la tête.
		local fall = VisitorHitRules.SegmentHit(Vector3.new(0.5, 30, 0), Vector3.new(0.5, 0, 0), base, 0.6)
		True(fall ~= nil, "chute sur le visiteur")
		-- Départ dans le cylindre : fraction 0.
		Equal(VisitorHitRules.SegmentHit(Vector3.new(0, 12, 0), Vector3.new(10, 12, 0), base, 0.6), 0)
	end)

	test("VisitorHitRules.SegmentHit : chutes verticales et presque verticales (QA J2), sortie du cercle", function()
		local base = Vector3.new(0, 10, 0)
		-- Rayon 1,4 + 1,2 + 0,6 = 3,2 ; hauteur de 8,9 (pieds) à 16,6 (tête), boule comprise.
		local fall = VisitorHitRules.SegmentHit(Vector3.new(0.5, 30, 0), Vector3.new(0.5, 0, 0), base, 0.6)
		assert(fall, "chute à pic : touché")
		Near(fall, (30 - 16.6) / 30, 1e-9, "touché au sommet du casque")
		Nil(
			VisitorHitRules.SegmentHit(Vector3.new(5, 30, 0), Vector3.new(5, 0, 0), base, 0.6),
			"chute à pic à côté"
		)
		Nil(
			VisitorHitRules.SegmentHit(Vector3.new(0, 30, 0), Vector3.new(0, 20, 0), base, 0.6),
			"chute arrêtée au-dessus de la tête"
		)
		Nil(
			VisitorHitRules.SegmentHit(Vector3.new(0, 5, 0), Vector3.new(0, 0, 0), base, 0.6),
			"sous les pieds (dans la neige)"
		)
		-- Presque verticale, qui s'éloigne du centre (point le plus proche borné au départ, à 30 de haut) : l'ancien
		-- contrôle la laissait passer ; elle traverse la tête à x ≈ 1,6, dans le cercle.
		local drift = VisitorHitRules.SegmentHit(Vector3.new(0.5, 30, 0), Vector3.new(3, 0, 0), base, 0.6)
		assert(drift, "presque verticale qui s'éloigne : touché")
		Near(drift, (30 - 16.6) / 30, 1e-9, `entrée par le haut ({drift})`)
		-- Diagonale qui traverse le cercle au-dessus puis ressort avant d'atteindre la hauteur du visiteur.
		Nil(
			VisitorHitRules.SegmentHit(Vector3.new(-4, 40, 0), Vector3.new(30, 0, 0), base, 0.6),
			"traverse le cercle trop haut, retombe plus loin"
		)
		-- Le cercle est au-delà de la fin du segment : jamais touché (pas d'extrapolation).
		Nil(
			VisitorHitRules.SegmentHit(Vector3.new(-20, 12, 0), Vector3.new(-10, 12, 0), base, 0.6),
			"s'arrête avant le visiteur"
		)
		-- Ballon horizontal en face : fraction d'ENTRÉE, pas du point le plus proche.
		local front = VisitorHitRules.SegmentHit(Vector3.new(-10, 12, 0), Vector3.new(10, 12, 0), base, 0.6)
		assert(front)
		Near(front, 0.5 - 3.2 / 20, 1e-9, "entrée analytique")
	end)

	test("résultat Visitor : identifiant gardé, clés permises, Remote VisitorReply ToClient seulement", function()
		local outcome = SnowballRules.Outcome("Visitor", 321, Vector3.zero, 0.5)
		Equal(outcome.target, 321)
		for key in outcome do
			True(Gadget.OutcomeKeys[key] == true, key)
		end
		Equal(SnowballRules.Outcome("World", 321, Vector3.zero, 0.5).target, 0)
		local reply = Network.Remotes.VisitorReply
		Equal(reply.direction, "ToClient")
		Equal(reply.kind, "UnreliableRemoteEvent")
		Nil(reply.rateLimit)
		Equal((Network.Names :: any).VisitorReply, "VisitorReply")
		for name, spec in Network.Remotes do
			if spec.direction ~= "ToClient" then
				Nil(string.find(name, "Visitor", 1, true), `aucune Remote client -> serveur des visiteurs : {name}`)
			end
		end
	end)

	test("thermos : +10 % à pied, à la course et sur les skis ; le x2 ne se cumule pas ; plafond +50 %", function()
		local pct = ItemCapabilities.WalkCapPct
		Near(MovementRules.PotionSpeed(20, 20, 0.1, pct), 22, 1e-9)
		Near(MovementRules.PotionSpeed(32, 32, 0.1, pct), 35.2, 1e-9)
		Equal(MovementRules.PotionSpeed(20, 40, 0.1, pct), 40, "x2 du début : le plus fort")
		Near(MovementRules.PotionSpeed(80, 80, 0.1, ItemCapabilities.RideCapPct), 88, 1e-9)
		Near(MovementRules.PotionSpeed(80, 80, 0.9, 50), 120, 1e-9, "plafond +50 % : 120 studs/s")
		Equal(MovementRules.PotionSpeed(20, 20, 0, pct), 20, "course : bonus 0")
		Equal(MovementRules.PotionSpeed(20, 20, 0 / 0, pct), 20, "NaN")
		Equal(MovementRules.PotionSpeed(20, 20, math.huge, pct), 20, "infini")
		Equal(MovementRules.PotionSpeed(20, 20, -1, pct), 20, "négatif")
	end)

	test("WornRules : possédé, bonne place, connu du rendu ; debug prioritaire si connu", function()
		local owned = { AuraFrost = true, ImpactIceStatue = true }
		Equal(WornRules.Published("AuraFrost", owned, "Aura", WornFx.Auras, nil), "AuraFrost")
		Nil(WornRules.Published("AuraBlizzard", owned, "Aura", WornFx.Auras, nil), "non possédé")
		Nil(WornRules.Published("ImpactIceStatue", owned, "Aura", WornFx.Auras, nil), "mauvaise place")
		Nil(WornRules.Published("AuraFrost", nil, "Aura", WornFx.Auras, nil), "collection absente")
		Nil(WornRules.Published(42, owned, "Aura", WornFx.Auras, nil), "type")
		Equal(WornRules.Published(nil, owned, "Aura", WornFx.Auras, "AuraBlizzard"), "AuraBlizzard")
		Nil(WornRules.Published(nil, owned, "Aura", WornFx.Auras, "Inconnue"))
		Equal(WornRules.Published("ImpactIceStatue", owned, "Impact", WornFx.Impacts, nil), "ImpactIceStatue")
	end)

	test(
		"WornFx : échelle de prestige DEC-097 (fixe sous Légendaire, mouvement et particules au-dessus), 2 s",
		function()
			local order = { Rare = 1, Epic = 2, Legendary = 3, Mythic = 4 }
			for id, spec in WornFx.Auras do
				local rank = order[spec.rarity]
				assert(rank, id)
				if rank <= 2 then
					Equal(spec.spin, 0, id)
					Equal(spec.particles, 0, id)
				else
					True(spec.spin > 0 or spec.star, `{id} : mouvement`)
					True(spec.particles > 0, `{id} : particules`)
				end
			end
			True(
				WornFx.Auras.AuraBlizzard.light > WornFx.Auras.AuraPolarStar.light,
				"Mythique au-dessus de Légendaire"
			)
			True(WornFx.Auras.AuraPolarStar.light > WornFx.Auras.AuraHearth.light, "Légendaire au-dessus d'Épique")
			True(WornFx.Auras.AuraHearth.rings > WornFx.Auras.AuraFrost.rings, "Épique au-dessus de Rare")
			for id, spec in WornFx.Impacts do
				True(spec.seconds <= 2, id)
			end
			Equal(WornFx.Impacts.ImpactIceStatue.rarity, "Mythic")
			Equal(WornFx.Impacts.ImpactAvalanche.rarity, "Legendary")
			True(WornFx.MaxAuras <= 8 and WornFx.ParticleStuds <= 80, "budget PS5 et mobile")
		end
	)
end
