--!strict
-- EarlyMoments.spec : moments uniques des 30 premières minutes (plan U1) : coffre de bienvenue offert par Marcel vers 10 min (DEC-111 n° 8, DEC-130 §2 : coffre de glace Épique ou mieux) et navette « waouh » de 20 clients (DEC-110 n° 6) ; règles pures Utilities/EarlyMomentRules, Config/EarlyMoments, drapeau sauvegardé `mo` (Utilities/RefonteSave), groupe réel (VisitorRules.AddGroup). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ChestRules = require(Shared.Utilities.ChestRules)
local EarlyMomentRules = require(Shared.Utilities.EarlyMomentRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local EconomyShop = require(Shared.Config.EconomyShop)
local RefonteSave = require(Shared.Utilities.RefonteSave)
local VisitorRules = require(Shared.Utilities.VisitorRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local CHEST_AT = EarlyMoments.Chest.AtSeconds
local SHUTTLE_AT = EarlyMoments.Shuttle.AtSeconds

-- Joueur « normal » : accueil fini, carnet atteint, « L'héritage » vu il y a 10 min, coffres allumés, 5 min de session.
local function input(overrides: { [string]: any }): EarlyMomentRules.Input
	local base: { [string]: any } = {
		played = CHEST_AT,
		sessionSeconds = 300,
		flags = 0,
		welcomeOver = true,
		awakening = false,
		heritageSeenAt = 10000 - 600,
		now = 10000,
		chestsOn = true,
		lastMomentPlayed = nil,
	}
	for key, value in overrides do
		base[key] = value
	end
	if overrides.noHeritage then -- une valeur nil ne passe pas dans une table : drapeau dédié
		base.heritageSeenAt = nil
		base.noHeritage = nil
	end
	return base :: any
end

return function(test: TestKit.TestFn)
	test(
		"EarlyMoments : valeurs de la Config dans les décisions (8-10 min, 15-30 min, 15-20 clients, écart)",
		function()
			True(CHEST_AT >= 8 * 60 and CHEST_AT <= 10 * 60, "DEC-130 §2 : coffre de bienvenue vers 8-10 min")
			True(SHUTTLE_AT >= 15 * 60 and SHUTTLE_AT <= 30 * 60, "DEC-110 n° 6 : navette entre 15 et 30 min")
			True(EarlyMoments.MinGapSeconds >= 120, "au moins 2 min entre les deux moments")
			True(SHUTTLE_AT - CHEST_AT >= EarlyMoments.MinGapSeconds, "navette après le coffre, écart tenu")
			local skiers = EarlyMoments.Shuttle.Skiers
			True(skiers >= 15 and skiers <= 20, "15 à 20 clients")
			True(skiers <= VisitorRules.GroupRoom(VisitorRules.NewState(50, 0)), "le groupe entier tient (GROUP_MAX)")
			Equal(
				EarlyMoments.Chest.IceFloor,
				"Legendary",
				"DEC-156 point 2 : coffre de Marcel Légendaire ou mieux (DEC-130 : Épique)"
			)
			Equal(
				ChestRules.IceWeights(EarlyMoments.Chest.IceFloor),
				EconomyShop.IceChestOdds,
				"DEC-156 : mêmes chances que la clé de glace (IceChestOdds, affichées par « IceKey »)"
			)
			for rarity in ChestRules.IceWeights(EarlyMoments.Chest.IceFloor) :: any do
				True(rarity ~= "Common" and rarity ~= "Rare" and rarity ~= "Epic", `Légendaire ou mieux : {rarity}`)
			end
			True(EarlyMoments.Shuttle.LatestSeconds > SHUTTLE_AT)
			Equal(EarlyMomentRules.MaxEncoded, 3, "même borne que RefonteSave (MaxMoments)")
		end
	)

	test("EarlyMoments : drapeau (bits, idempotent, valeurs cassées bornées)", function()
		Equal(EarlyMomentRules.Clean(nil), 0)
		Equal(EarlyMomentRules.Clean(0 / 0), 0, "NaN")
		Equal(EarlyMomentRules.Clean(-4), 0)
		Equal(EarlyMomentRules.Clean(99), 3)
		Equal(EarlyMomentRules.Clean(2.7), 2)
		local flags = EarlyMomentRules.With(nil, "Chest")
		True(EarlyMomentRules.Has(flags, "Chest"))
		True(not EarlyMomentRules.Has(flags, "Shuttle"))
		Equal(EarlyMomentRules.With(flags, "Chest"), flags, "idempotent")
		Equal(EarlyMomentRules.With(flags, "Shuttle"), 3)
	end)

	test("EarlyMoments : coffre de bienvenue à 10:00 de jeu, une seule fois, et seulement coffres allumés", function()
		Nil(EarlyMomentRules.Due(input({ played = CHEST_AT - 1 })), "9:59 : rien")
		Equal(EarlyMomentRules.Due(input({})), "Chest", "10:00")
		-- Profil qui a déjà reçu l'ancien coffre en pin (bit 1, avant DEC-130) : rien de plus, à aucun temps de jeu.
		Nil(
			EarlyMomentRules.Due(input({ played = 12 * 60, flags = EarlyMomentRules.ChestBit })),
			"ancien coffre en pin"
		)
		Nil(EarlyMomentRules.Due(input({ flags = EarlyMomentRules.ChestBit })), "déjà donné : jamais rejoué")
		Nil(EarlyMomentRules.Due(input({ chestsOn = false })), "coffres éteints : il attend")
		-- Retour après coup (temps de jeu cumulé) : donné à la reconnexion, après le calme de début de session.
		Nil(EarlyMomentRules.Due(input({ played = 40 * 60, sessionSeconds = 5 })), "20 premières secondes : rien")
		Equal(
			EarlyMomentRules.Due(input({ played = 40 * 60, sessionSeconds = 25 })),
			"Chest",
			"reçu à la reconnexion"
		)
	end)

	test("EarlyMoments : coffre de bienvenue perdu (bit posé, aucun coffre de glace ouvert) rendu une fois", function()
		local bit = EarlyMomentRules.ChestBit
		local function entry(kind: string): { [string]: any }
			return { at = 1, kind = kind, item = "PalTit", variant = "Normal", serial = 0 }
		end
		local lost = EarlyMomentRules.ChestLost
		-- Test PS5 du 2026-12-14 : profil réel du créateur : bit posé ET une entrée "Glow" -> donné, rien à rendre.
		True(not lost(bit, { entry("Glow") }, 20, "Glow"), "coffre de glace ouvert : jamais de doublon")
		True(not lost(0, {}, 20, "Glow"), "bit absent : c'est le chemin normal (Due), pas un coffre perdu")
		True(lost(bit, {}, 20, "Glow"), "bit posé, historique vide : perdu")
		True(lost(bit, { entry("Pine"), entry("Alpine") }, 20, "Glow"), "autres coffres seulement : perdu")
		local full: { any } = {}
		for _ = 1, 20 do
			table.insert(full, entry("Pine"))
		end
		True(not lost(bit, full, 20, "Glow"), "historique plein : une ouverture a pu en sortir, rien n'est rendu")
		True(not lost(bit, { 42 :: any }, 20, "Glow"), "entrée illisible : prudence")
		True(not lost(bit, nil, 20, "Glow"), "historique absent : rien")
		-- Due : le coffre perdu repasse par le chemin normal (mêmes gardes : calme, coffres allumés, 10:00).
		Equal(EarlyMomentRules.Due(input({ flags = bit, chestLost = true })), "Chest", "rendu")
		Nil(EarlyMomentRules.Due(input({ flags = bit, chestLost = false })), "pas perdu : jamais rejoué")
		Nil(EarlyMomentRules.Due(input({ flags = bit, chestLost = true, chestsOn = false })), "coffres éteints")
		Nil(EarlyMomentRules.Due(input({ flags = bit, chestLost = true, welcomeOver = false })), "accueil en cours")
		-- Une fois rendu, l'entrée "Glow" écrite par OpenIce rend la règle fausse (idempotent).
		True(not lost(EarlyMomentRules.With(bit, "Chest"), { entry("Glow") }, 20, "Glow"), "après le rendu : fini")
	end)

	test("EarlyMoments : jamais pendant la grande réparation ni sa cinématique", function()
		Nil(EarlyMomentRules.Due(input({ welcomeOver = false })), "accueil en cours")
		Nil(EarlyMomentRules.Due(input({ heritageSeenAt = 10000 - 30 })), "cinématique vue il y a 30 s")
		Equal(EarlyMomentRules.Due(input({ heritageSeenAt = 10000 - 60 })), "Chest", "60 s après")
		-- Joueur absent puis revenu (le passif) : réparation pas faite à 10:00 -> attend.
		Nil(EarlyMomentRules.Due(input({ noHeritage = true, awakening = true })), "réparation pas faite")
		-- Profil d'avant la cinématique : carnet atteint, jamais « vue » : la réparation est faite.
		Equal(EarlyMomentRules.Due(input({ noHeritage = true, awakening = false })), "Chest")
		-- Réparé, mais pas encore au carnet : le coffre oui, la navette non.
		Equal(EarlyMomentRules.Due(input({ awakening = true, played = SHUTTLE_AT })), "Chest")
		Nil(
			EarlyMomentRules.Due(input({ awakening = true, played = SHUTTLE_AT, flags = 1 })),
			"navette : jamais avant le carnet (Léa seule perdrait des clients)"
		)
	end)

	test("EarlyMoments : navette à 21:00 de jeu, après le carnet, une fois, écartée du coffre", function()
		Nil(EarlyMomentRules.Due(input({ played = SHUTTLE_AT - 1, flags = 1 })), "20:59 : rien")
		Equal(EarlyMomentRules.Due(input({ played = SHUTTLE_AT, flags = 1 })), "Shuttle")
		Nil(EarlyMomentRules.Due(input({ played = SHUTTLE_AT, flags = 3 })), "déjà arrivée : jamais rejouée")
		-- Les deux dus en même temps (reconnexion à 40 min) : le coffre d'abord, la navette 3 min de jeu plus tard.
		local played = 40 * 60
		Equal(EarlyMomentRules.Due(input({ played = played })), "Chest")
		Nil(
			EarlyMomentRules.Due(input({ played = played + 60, flags = 1, lastMomentPlayed = played })),
			"1 min après le coffre : rien"
		)
		Equal(
			EarlyMomentRules.Due(
				input({ played = played + EarlyMoments.MinGapSeconds, flags = 1, lastMomentPlayed = played })
			),
			"Shuttle",
			"3 min après"
		)
		-- Coffres éteints (ou réserve pleine) : la navette n'est pas retenue par le coffre en attente.
		Equal(EarlyMomentRules.Due(input({ played = SHUTTLE_AT, chestsOn = false })), "Shuttle")
		-- Et le coffre qui arrive après la navette respecte aussi l'écart.
		Nil(EarlyMomentRules.Due(input({ played = SHUTTLE_AT + 30, flags = 2, lastMomentPlayed = SHUTTLE_AT })))
		-- Profil ancien (au-delà de LatestSeconds) : pas de « waouh » à 10 h de jeu ; le coffre, lui, reste dû.
		Nil(EarlyMomentRules.Due(input({ played = EarlyMoments.Shuttle.LatestSeconds + 1, flags = 1 })))
		Nil(EarlyMomentRules.Due(input({ played = 0 / 0 })), "temps NaN : rien")
	end)

	test(
		"EarlyMoments : les clients de la navette sont réels (non empruntés) et le groupe entier est accepté",
		function()
			local state = VisitorRules.NewState(50, 0)
			local skiers = EarlyMoments.Shuttle.Skiers
			Equal(VisitorRules.AddGroup(state, skiers, EarlyMoments.Shuttle.Vehicle, false), skiers)
			Equal(VisitorRules.ArrivalDebt(state), 0, "aucun client repris sur les arrivées suivantes")
		end
	)

	test("EarlyMoments : drapeau `mo` sauvegardé (aller-retour, absent, borné)", function()
		local fields = RefonteSave.Defaults()
		Nil(RefonteSave.Encode(fields).onboarding.mo, "0 / absent : clé non écrite")
		fields.onboarding.moments = 3
		local encoded = RefonteSave.Encode(fields)
		Equal(encoded.onboarding.mo, 3)
		local decoded = RefonteSave.Decode(encoded :: any)
		Equal(decoded.onboarding.moments, 3, "aller-retour")
		local raw = RefonteSave.Encode(RefonteSave.Defaults()) :: any
		raw.onboarding.mo = 1e9
		Equal(RefonteSave.Decode(raw).onboarding.moments, 3, "hors bornes : borné")
		raw.onboarding.mo = nil
		Nil(RefonteSave.Decode(raw).onboarding.moments, "absent : nil")
	end)

	test("EarlyMoments : rafale de caisse (1 à 3 sons, hauteur qui monte puis plafonne)", function()
		Equal(EarlyMomentRules.RushDings(nil), 0)
		Equal(EarlyMomentRules.RushDings(0 / 0), 0)
		Equal(EarlyMomentRules.RushDings(1), 1)
		Equal(EarlyMomentRules.RushDings(7), EarlyMomentRules.RushDingsMax)
		Equal(EarlyMomentRules.RushPitch(1), 1)
		True(EarlyMomentRules.RushPitch(5) > EarlyMomentRules.RushPitch(1))
		Equal(EarlyMomentRules.RushPitch(1000), EarlyMomentRules.RushPitchMax)
	end)

	test("EarlyMoments : musique de la navette (mode, durée tenue, fondu fini avec la piste)", function()
		local music = EarlyMoments.Shuttle.Music
		local track = music.TrackId
		Equal(EarlyMomentRules.RushMusicMode(0, false, track), "None", "réglage Musique à 0 : rien")
		Equal(EarlyMomentRules.RushMusicMode(0 / 0, false, track), "None", "NaN : rien")
		Equal(EarlyMomentRules.RushMusicMode(0.8, false, track), if track == "" then "Swell" else "Track")
		Equal(EarlyMomentRules.RushMusicMode(0.8, true, track), "Swell", "réduire les mouvements : montée douce")
		Equal(EarlyMomentRules.RushMusicMode(0.8, false, ""), "Swell", "pas de piste : montée douce")
		local window = EarlyMoments.Shuttle.RushSeconds + music.ExtraSeconds
		Equal(EarlyMomentRules.RushMusicHold(nil), window - music.FadeOutSeconds, "longueur inconnue")
		Equal(EarlyMomentRules.RushMusicHold(0), window - music.FadeOutSeconds)
		Equal(EarlyMomentRules.RushMusicHold(0 / 0), window - music.FadeOutSeconds)
		Equal(EarlyMomentRules.RushMusicHold(31), 31 - music.FadeOutSeconds, "piste de 31 s : le fondu finit avec elle")
		Equal(EarlyMomentRules.RushMusicHold(600), window - music.FadeOutSeconds, "piste longue : rafale + marge")
		Equal(EarlyMomentRules.RushMusicHold(1), music.FadeInSeconds, "jamais moins que le fondu d'entrée")
		True(window > EarlyMoments.Shuttle.RushSeconds, "la musique dure plus que la rafale")
		True(music.SwellVolume >= 1 and music.Volume > 0 and music.Volume <= 1, "volumes bornés")
	end)
end
