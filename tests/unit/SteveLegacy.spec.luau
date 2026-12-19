--!strict
-- SteveLegacy.spec : DEC-147 (créateur, 2026-12-11 ; CALENDRIER_SEMAINES v3.0, chien Mythique ; DEC-148 : cadeaux gratuits, aucune piste payante) : famille « Héritage de Steve » : échelles des skins dans la Config, remise unique, montée des rangs, choix du skin porté, sauvegarde hors de l'ordre des coffres et migration, rattrapage, aucune famille Héritage dans les coffres, la vitrine ni les produits, place de la cabine-œuf, textes de l'écran du cadeau. Propriétaire : lead-luau-developer.
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua` et `rojo build`
-- seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local Catalog = require(Shared.Config.Catalog)
local DailyOpenRules = require(Shared.Utilities.DailyOpenRules)
local DailyRules = require(Shared.Utilities.DailyRules)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local EconomyShop = require(Shared.Config.EconomyShop)
local Heritage = require(Shared.Config.Heritage)
local LegacyRules = require(Shared.Utilities.LegacyRules)
local Monetization = require(Shared.Config.Monetization)
local Rarities = require(Shared.Config.Rarities)
local Refonte = require(Shared.Types.Refonte)
local RefonteSave = require(Shared.Utilities.RefonteSave)
local SteveLegacy = require(Shared.Config.SteveLegacy)
local TestKit = require(script.Parent.TestKit)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local COOLDOWN = EconomyProgression.Daily.CooldownSeconds

local function daily(streak: number, legacy: Refonte.LegacyData?): Refonte.DailyData
	return {
		nextDay = streak % 7 + 1,
		cycle = streak // 7,
		streak = streak,
		lastAt = NOW - COOLDOWN,
		refCentsPerMin = 0,
		decorsOwed = {},
		legacy = legacy,
	}
end

-- Ouvre le cadeau suivant (DailyOpenRules, comme DailyGiftService) ; renvoie (réponse, nouvel état prêt 20 h après).
local function open(state: Refonte.DailyData): (Refonte.DailyGiftResult?, Refonte.DailyData)
	local stored = state
	local outcome = DailyOpenRules.Open({
		before = state,
		now = NOW,
		chestsOn = true,
		store = function(d: Refonte.DailyData)
			stored = d
		end,
		current = function(): Refonte.DailyData
			return stored
		end,
		openIce = function(_floor: string): (boolean, string?)
			return true, nil
		end,
		pay = function(_cents: number): boolean
			return true
		end,
		log = function(_message: string) end,
	})
	local nextState = table.clone(stored)
	nextState.lastAt = NOW - COOLDOWN -- 20 h plus tard : le cadeau suivant est prêt
	return outcome.gift, nextState
end

-- Héritage d'un joueur qui a ouvert les cadeaux 4 et 5 (skis Rare et Épique).
local function Grant4(): Refonte.LegacyData
	return LegacyRules.Grant(nil, { "SteveSkisRare", "SteveSkisEpic" }) :: Refonte.LegacyData
end

local function count(set: { [string]: boolean }?): number
	local n = 0
	for _ in set or {} do
		n += 1
	end
	return n
end

local function rankOf(rarity: string): number
	for index, spec in Rarities.List do
		if spec.id == rarity then
			return index
		end
	end
	return 0
end

-- Cherche, dans une table de Config (récursivement), une chaîne égale à un identifiant de la famille Héritage.
local function findLegacyString(value: unknown, seen: { [any]: boolean }, path: string): string?
	if typeof(value) == "string" then
		return if LegacyRules.IsLegacy(value) then `{path} = {value}` else nil
	end
	if typeof(value) ~= "table" or seen[value] then
		return nil
	end
	seen[value] = true
	for key, item in value :: { [any]: any } do
		if typeof(key) == "string" and LegacyRules.IsLegacy(key) then
			return `{path}.{key} (clé)`
		end
		local found = findLegacyString(item, seen, `{path}.{tostring(key)}`)
		if found then
			return found
		end
	end
	return nil
end

local function uiModule(name: string): any
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	local folder: Instance? = mapped
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[SteveLegacy.spec] UI/{name} introuvable : tests d'interface ignorés`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	test("DEC-147 Config : 11 objets, échelles des skins lues dans la Config, chien Mythique", function()
		Equal(#SteveLegacy.Items, 11, "11 identifiants (5 skis, 4 traînées, cabine, chien)")
		-- Cadeau -> cosmétiques, lus dans EconomyProgression.Daily (rien d'écrit en dur dans le code du jeu).
		local byGift: { [number]: { string } } = {}
		for n = 1, 14 + 7 * 3 do
			local ids = LegacyRules.CosmeticsOf(DailyRules.SpecFor(n))
			if #ids > 0 then
				byGift[n] = ids
			end
			if n > 14 then
				Equal(#ids, 0, `cadeau {n} : aucun cosmétique dans la semaine générée`)
			end
		end
		-- Échelles (rang de Config/Rarities) strictement croissantes, dans l'ordre des cadeaux.
		local ladders: { [string]: { { gift: number, rank: number } } } = {}
		local seen: { [string]: boolean } = {}
		for n = 1, 14 do
			for _, id in byGift[n] or {} do
				True(not seen[id], `{id} donné une seule fois`)
				seen[id] = true
				local spec = LegacyRules.Spec(id) :: SteveLegacy.LegacyItem
				if spec.rarity then
					ladders[spec.object] = ladders[spec.object] or {}
					table.insert(ladders[spec.object], { gift = n, rank = LegacyRules.RankOf(id) })
				end
			end
		end
		Equal(count(seen), 11, "les 11 objets sont dans le calendrier")
		for object, ladder in ladders do
			for index = 2, #ladder do
				True(
					ladder[index].rank > ladder[index - 1].rank,
					`{object} : rang plus haut au cadeau {ladder[index].gift}`
				)
			end
		end
		-- DEC-147 : skis 4 Rare -> 5 Épique -> 6 Légendaire -> 7 Mythique -> 14 Divin ; traînée 9 Épique -> 11 -> 13 -> 14
		-- Divin ; cabine 8 ; chien 14 MYTHIQUE (pas Divin).
		local function rarityAt(n: number, object: string): string?
			for _, id in byGift[n] or {} do
				local spec = LegacyRules.Spec(id) :: SteveLegacy.LegacyItem
				if spec.object == object then
					return spec.rarity or "Monument"
				end
			end
			return nil
		end
		Equal(rarityAt(4, "SteveSkis"), "Rare")
		Equal(rarityAt(5, "SteveSkis"), "Epic")
		Equal(rarityAt(6, "SteveSkis"), "Legendary")
		Equal(rarityAt(7, "SteveSkis"), "Mythic", "jour 7 : skis Mythiques")
		Equal(rarityAt(14, "SteveSkis"), "Divine", "jour 14 : skis Divins")
		Equal(rarityAt(8, "SteveEggCabin"), "Monument", "jour 8 : cabine-œuf, sans skin")
		Equal(rarityAt(9, "SteveTrail"), "Epic")
		Equal(rarityAt(11, "SteveTrail"), "Legendary")
		Equal(rarityAt(13, "SteveTrail"), "Mythic")
		Equal(rarityAt(14, "SteveTrail"), "Divine")
		Equal(rarityAt(14, "SteveDog"), "Mythic", "DEC-147 : chien de Steve Mythique")
		-- Pack Pionnier : aucun Divin du calendrier avant le cadeau 8.
		for n = 1, 7 do
			for _, id in byGift[n] or {} do
				True(LegacyRules.RankOf(id) < rankOf("Divine"), `cadeau {n} : rien de Divin la 1re semaine`)
			end
		end
		-- Skins de rareté sur les cosmétiques PORTÉS seulement ; le monument n'en a pas.
		for _, entry in SteveLegacy.Items do
			local kind = SteveLegacy.Objects[entry.object].kind
			Equal(entry.rarity == nil, kind == "Monument", `{entry.id} : rareté seulement sur un cosmétique porté`)
		end
		Equal(#LegacyRules.Ladder("SteveSkis"), 5)
		Equal(#LegacyRules.Ladder("SteveTrail"), 4)
	end)

	test("DEC-147 remise unique : écrite avec l'état du cadeau, jamais redonnée", function()
		local gift4, after4 = open(daily(3))
		local first = gift4 :: Refonte.DailyGiftResult
		Equal(table.concat(first.cosmetics or {}, ","), "SteveSkisRare", "4e cadeau : skis de Steve Rare")
		True(
			(after4.legacy :: Refonte.LegacyData).owned.SteveSkisRare == true,
			"dans l'état du cadeau (même écriture)"
		)
		-- Même demande aussitôt (double clic, autre serveur) : refusée, rien de redonné.
		local again = DailyOpenRules.Open({
			before = (function(): Refonte.DailyData
				local s = table.clone(after4)
				s.lastAt = NOW
				return s
			end)(),
			now = NOW,
			chestsOn = true,
			store = function(_d: Refonte.DailyData) end,
			current = function(): Refonte.DailyData
				return after4
			end,
			openIce = function(_f: string): (boolean, string?)
				return true, nil
			end,
			pay = function(_c: number): boolean
				return true
			end,
			log = function(_m: string) end,
		})
		Equal(again.ok, false, "pas prêt")
		Nil(again.gift)
		-- Série remise en arrière (MET_Debug DailySet) puis 4e cadeau rouvert : le skin n'est PAS redonné.
		local back = table.clone(after4)
		back.streak = 3
		local reopened = open(back)
		Nil((reopened :: Refonte.DailyGiftResult).cosmetics, "déjà possédé : rien de neuf")
		-- Grant direct : un objet déjà possédé, un inconnu, un doublon dans la liste.
		local legacy, granted =
			LegacyRules.Grant(after4.legacy, { "SteveSkisRare", "Nope", "SteveSkisEpic", "SteveSkisEpic" })
		Equal(table.concat(granted, ","), "SteveSkisEpic", "seulement le neuf, une fois")
		Equal(count((legacy :: Refonte.LegacyData).owned), 2)
		True((after4.legacy :: Refonte.LegacyData).owned.SteveSkisEpic == nil, "entrée intacte (copie)")
		local same, none = LegacyRules.Grant(legacy, { "SteveSkisEpic" })
		Equal(#none, 0)
		True(rawequal(same, legacy), "rien de neuf : même état")
		-- État rétabli par l'ouverture (plafond de la caisse au 6e cadeau, qui a de l'argent) = cosmétique PAS donné : il
		-- viendra avec le prochain essai.
		local before = daily(5, Grant4())
		local restored = before
		local refusedOpen = DailyOpenRules.Open({
			before = before,
			now = NOW,
			chestsOn = true,
			store = function(d: Refonte.DailyData)
				restored = d
			end,
			current = function(): Refonte.DailyData
				return restored
			end,
			openIce = function(_f: string): (boolean, string?)
				return true, nil
			end,
			pay = function(_c: number): boolean
				return false -- plafond de la caisse
			end,
			log = function(_m: string) end,
		})
		Equal(refusedOpen.ok, false, "6e cadeau refusé (Cap)")
		True(rawequal(restored, before), "état rétabli")
		Nil((restored.legacy :: Refonte.LegacyData).owned.SteveSkisLegendary, "skis Légendaires pas donnés")
	end)

	test(
		"DEC-147 montée des rangs : le skin plus haut remplace le précédent ; 14e : tout en Divin, chien Mythique",
		function()
			local state = daily(3)
			local wornSkis: { string } = {}
			for _ = 4, 7 do
				local _, nextState = open(state)
				state = nextState
				table.insert(wornSkis, LegacyRules.Publish(state.legacy).skis)
			end
			Equal(
				table.concat(wornSkis, ","),
				"Rare,Epic,Legendary,Mythic",
				"jours 4 à 7 : un rang de plus chaque jour"
			)
			for _ = 8, 14 do
				local _, nextState = open(state)
				state = nextState
			end
			local shown = LegacyRules.Publish(state.legacy)
			Equal(shown.skis, "Divine", "14e : skis Divins portés")
			Equal(shown.trail, "Divine", "14e : traînée Divine portée")
			Equal(shown.dog, "Mythic", "14e : chien Mythique")
			True(shown.cabin, "cabine-œuf possédée")
			Equal(count((state.legacy :: Refonte.LegacyData).owned), 11, "les 11 objets")
			local _, progressTotal = LegacyRules.Progress(state.legacy, "SteveSkis")
			Equal(progressTotal, 5)
			Equal((LegacyRules.Progress(state.legacy, "SteveSkis")), 5, "barre des skis : 5/5")
		end
	)

	test("DEC-147 choix du skin porté : parmi ceux possédés, « rangé », jamais un skin non possédé", function()
		local legacy =
			LegacyRules.Grant(nil, { "SteveSkisRare", "SteveSkisEpic", "SteveSkisLegendary", "SteveEggCabin" })
		Equal(LegacyRules.Worn(legacy, "SteveSkis"), "SteveSkisLegendary", "par défaut : le plus haut")
		local ok, err, chosen = LegacyRules.Choose(legacy, "SteveSkis", "SteveSkisRare")
		True(ok)
		Nil(err)
		Equal(LegacyRules.Worn(chosen, "SteveSkis"), "SteveSkisRare", "Rare choisi")
		Equal(LegacyRules.Publish(chosen).skis, "Rare", "attribut : Rare (vu par les autres joueurs)")
		local okOff, _, off = LegacyRules.Choose(chosen, "SteveSkis", LegacyRules.Off)
		True(okOff)
		Nil(LegacyRules.Worn(off, "SteveSkis"), "rangé : rien porté")
		Equal(LegacyRules.Publish(off).skis, "")
		-- Refus.
		local function refused(object: string, choice: string, want: string)
			local accepted, refusal, out = LegacyRules.Choose(legacy, object, choice)
			Equal(accepted, false, `{object} / {choice} refusé`)
			Equal(refusal, want, `{object} / {choice} : {want}`)
			Nil(out)
		end
		refused("SteveSkis", "SteveSkisMythic", "NotOwned")
		refused("SteveSkis", "SteveTrailEpic", "Invalid")
		refused("SteveTrail", "SteveTrailEpic", "NotOwned") -- aucune traînée possédée
		refused("SteveEggCabin", "SteveEggCabin", "Invalid") -- monument : rien à choisir
		refused("Nope", "SteveSkisRare", "Invalid")
		-- Choisir le plus haut = automatique (rien de sauvegardé).
		local _, _, best = LegacyRules.Choose(chosen, "SteveSkis", "SteveSkisLegendary")
		Nil((best :: Refonte.LegacyData).worn.SteveSkis, "le plus haut : choix automatique")
		-- Un skin plus haut reçu ensuite remplace le choix (sauf « rangé »).
		local upgraded = LegacyRules.Grant(chosen, { "SteveSkisMythic" })
		Equal(LegacyRules.Worn(upgraded, "SteveSkis"), "SteveSkisMythic", "Mythique reçu : il remplace le Rare choisi")
		local stillOff = LegacyRules.Grant(off, { "SteveSkisMythic" })
		Nil(LegacyRules.Worn(stillOff, "SteveSkis"), "rangé : le joueur l'a voulu, ça reste rangé")
		-- Forme de l'intention (Net) : deux chaînes courtes, objet connu.
		True(LegacyRules.IsValidWearRequest("SteveSkis", "SteveSkisRare"))
		True(LegacyRules.IsValidWearRequest("SteveTrail", "Off"))
		Equal(LegacyRules.IsValidWearRequest("SteveSkis"), false)
		Equal(LegacyRules.IsValidWearRequest("SteveSkis", "SteveSkisRare", 1), false)
		Equal(LegacyRules.IsValidWearRequest("Money", "SteveSkisRare"), false)
		Equal(LegacyRules.IsValidWearRequest("SteveSkis", 5), false)
		Equal(LegacyRules.IsValidWearRequest("SteveSkis", string.rep("a", 40)), false)
		Equal(LegacyRules.IsValidWearRequest("SteveSkis", "a,b"), false)
	end)

	test("DEC-147 sauvegarde hors de l'ordre des coffres, migration et rattrapage, budget DEC-065", function()
		-- Profil d'avant (clés absentes) : aucun héritage, aucune correction.
		local fields, fixes = RefonteSave.Decode({ daily = { nd = 4, cy = 0, sr = 3, la = NOW, rr = 0, dw = {} } })
		Nil(fields.daily.legacy, "profil d'avant : rien")
		Equal(#fixes, 0)
		-- Aller-retour.
		local legacy = LegacyRules.Grant(nil, { "SteveSkisRare", "SteveSkisEpic", "SteveDogMythic", "SteveEggCabin" })
		local _, _, chosen = LegacyRules.Choose(legacy, "SteveSkis", "SteveSkisRare")
		local _, _, offDog = LegacyRules.Choose(chosen, "SteveDog", "Off")
		local fieldsIn = RefonteSave.Defaults()
		fieldsIn.daily = daily(14, offDog)
		local encoded = RefonteSave.Encode(fieldsIn)
		local disk = encoded.daily
		Equal(disk.lo, 1 + 2 + 512 + 1024, "bits : rang dans Config/SteveLegacy.Items")
		local decoded = RefonteSave.Decode({ daily = disk })
		local back = decoded.daily.legacy :: Refonte.LegacyData
		Equal(count(back.owned), 4)
		Equal(back.worn.SteveSkis, "SteveSkisRare")
		Equal(back.worn.SteveDog, "Off")
		-- Rien possédé : clés absentes sur le disque.
		local empty = RefonteSave.Encode(RefonteSave.Defaults())
		Nil(empty.daily.lo)
		Nil(empty.daily.lw)
		-- Valeurs abîmées : bits inconnus écartés, choix d'un skin non possédé ou d'un autre objet écarté (comptés).
		local high = 2 ^ (#SteveLegacy.Items + 2)
		local bad, badFixes =
			LegacyRules.Decode(1 + high, { SteveSkis = "SteveSkisMythic", SteveTrail = "SteveSkisRare", Nope = "Off" })
		Equal(count((bad :: Refonte.LegacyData).owned), 1, "bit inconnu écarté")
		Equal(next((bad :: Refonte.LegacyData).worn), nil, "choix invalides écartés")
		True(badFixes >= 4, "corrections comptées")
		Nil((LegacyRules.Decode(0 / 0, nil)), "NaN : rien")
		Nil((LegacyRules.Decode(-3, nil)), "négatif : rien")
		Nil((LegacyRules.Decode("12", nil)), "texte : rien")
		-- Jamais dans la collection des coffres (ordre figé) : identifiants hors de Config/Catalog.
		for _, entry in SteveLegacy.Items do
			Nil(Catalog.ById[entry.id], `{entry.id} hors du catalogue des coffres`)
			Nil(Catalog.Index[entry.id], `{entry.id} hors de l'ordre figé`)
		end
		-- Migration : un joueur qui a déjà ouvert 8 cadeaux reçoit skis Rare à Mythique et la cabine, une fois.
		local migrated, changed = DailyRules.Migrate(daily(8))
		True(changed)
		local owned = (migrated.legacy :: Refonte.LegacyData).owned
		Equal(count(owned), 5, "cadeaux 4 à 8 : 4 skins de skis + cabine")
		True(owned.SteveEggCabin == true)
		Nil(owned.SteveTrailEpic, "9e pas encore ouvert : pas de traînée")
		local _, changedAgain = DailyRules.Migrate(migrated)
		Equal(changedAgain, false, "rattrapage une seule fois")
		local _, retro3 = DailyRules.RetroLegacy(nil, 3)
		Equal(#retro3, 0, "3 cadeaux ouverts : rien à rattraper")
		-- Budget DEC-065 : le champ ajouté au pire cas (11 objets, 3 choix) pèse moins de 160 octets.
		local all: { string } = {}
		for _, entry in SteveLegacy.Items do
			table.insert(all, entry.id)
		end
		local full = LegacyRules.Grant(nil, all)
		local _, _, w1 = LegacyRules.Choose(full, "SteveSkis", "SteveSkisLegendary")
		local _, _, w2 = LegacyRules.Choose(w1, "SteveTrail", "SteveTrailLegendary")
		local _, _, w3 = LegacyRules.Choose(w2, "SteveDog", "Off")
		local bits, worn = LegacyRules.Encode(w3)
		local bytes = #HttpService:JSONEncode({ lo = bits, lw = worn })
		print(`[SteveLegacy] champ « Héritage de Steve » au pire cas : {bytes} octets`)
		True(bytes < 160, `pire cas {bytes} octets < 160`)
	end)

	test(
		"DEC-147 : aucune famille Héritage dans les coffres, la vitrine, les produits ni les compagnons de collection",
		function()
			for _, entry in SteveLegacy.Items do
				Nil(Catalog.ById[entry.id], `{entry.id} : pas dans la collection des coffres`)
			end
			Nil(findLegacyString(EconomyShop, {}, "EconomyShop"), "coffres, vitrine, pages de l'album, chances")
			Nil(findLegacyString(Monetization, {}, "Monetization"), "produits Robux (pack, passes)")
			Nil(findLegacyString(Catalog, {}, "Catalog"), "catalogue v7")
			local companions = Shared.Config:FindFirstChild("Companions")
			if companions and companions:IsA("ModuleScript") then
				Nil(findLegacyString((require :: any)(companions), {}, "Companions"), "compagnons de la collection")
			end
			-- Le pack Pionnier garde son Divin (motoneige) : ce n'est pas un objet Héritage.
			Equal(LegacyRules.IsLegacy(Monetization.Pack.SledItemId), false)
		end
	)

	test(
		"DEC-147 cabine-œuf : place fixe hors des emplacements, allées, vestiges, objets fixes et du Spawn",
		function()
			local s = World.StudsPerMeter
			local cabin = SteveLegacy.Cabin
			local half = Vector2.new(cabin.size.X, cabin.size.Y) / s / 2 -- carré : la rotation ne change rien
			Equal(cabin.size.X, cabin.size.Y, "emprise carrée")
			local center = Vector2.new(cabin.x, cabin.z)
			local function gapTo(otherCenter: Vector2, otherHalf: Vector2): number
				local dx = math.abs(center.X - otherCenter.X) - (half.X + otherHalf.X)
				local dz = math.abs(center.Y - otherCenter.Y) - (half.Y + otherHalf.Y)
				return math.max(dx, dz)
			end
			-- Zone Building (marge 2 m).
			local inside = false
			for _, zone in ValleyTemplate.Zones do
				if
					zone.kind == "Building"
					and center.X - half.X >= zone.min.X + 2
					and center.X + half.X <= zone.max.X - 2
					and center.Y - half.Y >= zone.min.Y + 2
					and center.Y + half.Y <= zone.max.Y - 2
				then
					inside = true
				end
			end
			True(inside, "dans la zone Building")
			-- Emplacements (2 m ; crans 6 et 18 : largeur le long de Z).
			for _, spot in ValleyTemplate.EmplacementList do
				local turned = spot.rot % 12 == 6
				local sx = (if turned then spot.size.Y else spot.size.X) / s / 2
				local sz = (if turned then spot.size.X else spot.size.Y) / s / 2
				True(gapTo(Vector2.new(spot.x, spot.z), Vector2.new(sx, sz)) >= 2, `écart >= 2 m avec {spot.id}`)
			end
			-- Objets fixes du Réveil (guichet, panneau, sapin, coin détente) : 2 m (petits objets, 2 m de demi-côté).
			for name, spot in ValleyTemplate.Spots do
				True(gapTo(Vector2.new(spot.x, spot.z), Vector2.new(2, 2)) >= 2, `écart >= 2 m avec {name}`)
			end
			-- Vestiges d'Émile (2 m ; emprise tournée de 90° si besoin).
			for id, spec in Heritage.Specs do
				local turned = math.abs(spec.rotDeg % 180) == 90
				local sx = (if turned then spec.size.Y else spec.size.X) / s / 2
				local sz = (if turned then spec.size.X else spec.size.Y) / s / 2
				True(gapTo(Vector2.new(spec.x, spec.z), Vector2.new(sx, sz)) >= 2, `écart >= 2 m avec le vestige {id}`)
			end
			-- Terrain des débutants.
			local ground = ValleyTemplate.SchoolGround
			True(
				gapTo(Vector2.new(ground.x, ground.z), Vector2.new(ground.size.X, ground.size.Y) / s / 2) >= 2,
				"hors du terrain des débutants"
			)
			-- Allées des skieurs : 1 m du bord (distance au centre moins la demi-diagonale : prudent).
			local diag = half.Magnitude
			for _, alley in ValleyTemplate.Alleys do
				local ab = alley.b - alley.a
				local t = math.clamp((center - alley.a):Dot(ab) / ab:Dot(ab), 0, 1)
				local distance = (alley.a + ab * t - center).Magnitude
				True(distance - diag >= ValleyTemplate.AlleyHalfWidth + 1, `écart >= 1 m avec l'allée {alley.id}`)
			end
			-- Disque libre du Spawn (12 m).
			True((center - ValleyTemplate.Spawn).Magnitude - diag >= 12, "hors du disque du Spawn")
		end
	)

	test("DEC-147 écran du cadeau : nom, pastille, « Demain », barre, choix du skin, « Nouveau ! »", function()
		local R = uiModule("DailyGiftRules")
		local Strings = uiModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		local D = Strings.Refonte.Daily
		local L = D.Legacy
		local names = Strings.Rarity.Names
		for _, key in { "Title", "Item", "Tomorrow", "Later", "Progress", "Wear", "Off", "New", "Refused" } do
			True(typeof(L[key]) == "string" and L[key] ~= "", `Daily.Legacy.{key}`)
		end
		for _, object in SteveLegacy.ObjectOrder do
			True(typeof(L.Objects[object]) == "string", `nom de {object}`)
		end
		Equal(R.CosmeticName("SteveSkisEpic", L, names), "Skis de Marcel · Épique")
		Equal(R.CosmeticName("SteveDogMythic", L, names), "Chien de Marcel · Mythique")
		Equal(R.CosmeticName("SteveEggCabin", L, names), "Cabine-œuf de Marcel", "monument : sans rareté")
		Nil(R.CosmeticName("Nope", L, names))
		-- 4e cadeau : la pastille des skis en tête, puis les coffres et les chocolats.
		local chestNames = Strings.Chest.Kinds
		local icon, text, items = R.Describe(DailyRules.SpecFor(4), D, nil, chestNames, true, nil, names)
		Equal(icon, "LegacySkis")
		local cocoa = string.gsub(D.CocoaMany, "{n}", "2")
		Equal(text, `Skis de Marcel · Rare + {chestNames.Pine} + {chestNames.Alpine} + {cocoa}`)
		Equal(items[1].icon, "LegacySkis")
		-- « Demain » : prochain cosmétique.
		local giftNumber, id = DailyRules.NextCosmetic(5)
		Equal(giftNumber, 5)
		Equal(id, "SteveSkisEpic")
		Equal(R.UpcomingText(0, "Skis de Marcel · Épique", L), "Demain : Skis de Marcel · Épique")
		Equal(R.UpcomingText(2, "X", L), "Dans 3 cadeaux : X")
		Nil(DailyRules.NextCosmetic(15), "après le 14e : plus de cosmétique")
		-- Choix du skin porté : skins possédés, puis « rangé », puis retour au premier.
		local owned = LegacyRules.Grant(nil, { "SteveSkisRare", "SteveSkisEpic" })
		local choices = LegacyRules.Choices(owned, "SteveSkis")
		Equal(table.concat(choices, ","), "SteveSkisRare,SteveSkisEpic,Off")
		Equal(R.NextWear(choices, "SteveSkisEpic"), "Off")
		Equal(R.NextWear(choices, nil), "SteveSkisRare", "rangé -> le 1er skin")
		Equal(R.NextWear(choices, "SteveSkisRare"), "SteveSkisEpic")
		Nil(R.NextWear({}, nil))
		Equal(R.WornId("SteveSkis", "Epic"), "SteveSkisEpic")
		Nil(R.WornId("SteveSkis", ""))
		-- Attribut lu par le client : identifiants inconnus écartés.
		local parsed = LegacyRules.ParseOwned("SteveSkisRare,Nope,SteveEggCabin")
		Equal(count((parsed :: Refonte.LegacyData).owned), 2)
		-- Après « Récupérer ».
		Equal(R.NewCosmeticsText({ cosmetics = { "SteveSkisRare" } }, D, names), "Nouveau ! Skis de Marcel · Rare")
		Nil(R.NewCosmeticsText({ cents = 0 }, D, names))
	end)
end
