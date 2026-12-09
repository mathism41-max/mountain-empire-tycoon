--!strict
-- Settings.spec : tests des réglages du joueur (SettingsRules : défauts, validation stricte, fusion, codage compact ; PlayerData v4 : migration v3 -> v4). Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SettingsRules = require(ReplicatedStorage.Shared.Utilities.SettingsRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

type Settings = SettingsRules.Settings

local NOW = 1_800_000_000
local E = SettingsRules.Enums

-- Valide `raw` et renvoie la raison du refus (nil si accepté).
local function refusal(raw: unknown): string?
	local ok, result = SettingsRules.Validate(raw)
	return if ok then nil else result :: string
end

-- Copie modifiable des défauts (forme lisible, `any` : les tests y glissent des valeurs hors type exprès).
local function defaultsAny(): any
	return SettingsRules.Defaults()
end

-- Réglages « au plus large » : chaque champ à sa valeur la plus longue en caractères.
local function widest(): Settings
	local s = SettingsRules.Defaults()
	s.preset = E.Preset.Custom
	s.perf = true
	s.cinematics = E.Cinematics.Off
	s.geek = E.Geek.Detailed
	s.perfDeclines = 2
	s.graphics.snow = 100
	s.graphics.visitors = 15
	s.graphics.fov = 90
	s.graphics.brightness = -20
	s.ui.scale = { Gamepad = 3, KeyboardMouse = 3, Touch = 3 }
	s.controls.vibrationIntensity = 100
	s.controls.buildSensitivity = { Gamepad = 10, KeyboardMouse = 10, Touch = 10 }
	s.controls.invertY = true
	s.audio.music = 100
	s.audio.ambience = 100
	s.social.snowballHits = E.SnowballHits.Nobody
	s.chests.fastOpen = true
	s.assist.screenHints = false -- valeurs hors défaut : l'aller-retour prouve qu'elles sont gardées
	s.assist.simplePress = true
	return s
end

return function(test: TestKit.TestFn)
	test(
		"défauts valides et sûrs (vibrations activées 100 %, cinématiques complètes, volumes 80/80/100/100)",
		function()
			local defaults = SettingsRules.Defaults()
			local ok, cleaned = SettingsRules.Validate(defaults)
			True(ok, `défauts refusés : {cleaned}`)
			True(SettingsRules.Equal(cleaned :: Settings, defaults), "copie validée identique")
			Equal(defaults.v, SettingsRules.FORMAT_VERSION)
			Equal(defaults.preset, E.Preset.Proposed)
			Equal(defaults.perf, false)
			Equal(defaults.cinematics, E.Cinematics.Full)
			Equal(defaults.geek, E.Geek.Off)
			Equal(defaults.controls.vibration, true)
			Equal(defaults.controls.vibrationIntensity, 100)
			Equal(defaults.controls.buildSensitivity.Gamepad, 5)
			Equal(defaults.controls.invertY, false)
			Equal(defaults.audio.music, 80)
			Equal(defaults.audio.ambience, 80)
			Equal(defaults.audio.effects, 100)
			Equal(defaults.audio.interface, 100)
			Equal(defaults.audio.actionSounds, true)
			Equal(defaults.comfort.visualEffects, E.VisualEffects.Full)
			Equal(defaults.graphics.fov, 70)
			Equal(defaults.graphics.brightness, 0)
			Equal(defaults.ui.scale.Touch, E.UiScale.Auto)
			Equal(defaults.ui.keyHints, E.KeyHints.Start)
		end
	)

	test("Validate renvoie une copie neuve (aucune référence à la table du client)", function()
		local raw = defaultsAny()
		local ok, cleaned = SettingsRules.Validate(raw)
		True(ok)
		local settings = cleaned :: Settings
		raw.controls.vibration = false
		raw.ui.scale.Gamepad = 2
		Equal(settings.controls.vibration, true)
		Equal(settings.ui.scale.Gamepad, 0)
		True(settings.controls ~= raw.controls)
	end)

	test("tout champ inconnu est rejeté (premier niveau, section, famille d'appareil, clé numérique)", function()
		local top = defaultsAny()
		top.cheat = 1
		Equal(refusal(top), "Unknown:root")
		local numeric = defaultsAny()
		numeric[1] = 1
		Equal(refusal(numeric), "Unknown:root")
		local section = defaultsAny()
		section.graphics.extra = 1
		Equal(refusal(section), "Unknown:graphics")
		local cents = defaultsAny()
		cents.audio.cents = 999
		Equal(refusal(cents), "Unknown:audio")
		local family = defaultsAny()
		family.ui.scale.Console = 1
		Equal(refusal(family), "Invalid:ui.scale")
	end)

	test("champs manquants, types et version refusés", function()
		Equal(refusal(nil), "NotTable")
		Equal(refusal("1,0,0"), "NotTable")
		local missing = defaultsAny()
		missing.controls.vibration = nil
		Equal(refusal(missing), "Missing:controls.vibration")
		local noSection = defaultsAny()
		noSection.comfort = nil
		Equal(refusal(noSection), "Missing:comfort")
		local wrongType = defaultsAny()
		wrongType.perf = 1
		Equal(refusal(wrongType), "Invalid:perf")
		local boolAsNumber = defaultsAny()
		boolAsNumber.graphics.fov = true
		Equal(refusal(boolAsNumber), "Invalid:graphics.fov")
		local sectionScalar = defaultsAny()
		sectionScalar.audio = 5
		Equal(refusal(sectionScalar), "Invalid:audio")
		local version = defaultsAny()
		version.v = SettingsRules.FORMAT_VERSION + 1
		Equal(refusal(version), "Version")
		local oldFormat = defaultsAny()
		oldFormat.v = 1
		Equal(refusal(oldFormat), "Version", "la charge du client est toujours au format courant")
		local noSocial = defaultsAny()
		noSocial.social = nil
		Equal(refusal(noSocial), "Missing:social")
		local noChests = defaultsAny()
		noChests.chests = nil
		Equal(refusal(noChests), "Missing:chests", "format 3 : section chests obligatoire")
		local noAssist = defaultsAny()
		noAssist.assist = nil
		Equal(refusal(noAssist), "Missing:assist", "format 4 : section assist obligatoire")
		local extraAssist = defaultsAny()
		extraAssist.assist.seen = true
		Equal(refusal(extraAssist), "Unknown:assist", "aucun champ inconnu")
		local noDevice = defaultsAny()
		noDevice.controls.buildSensitivity.Touch = nil
		Equal(refusal(noDevice), "Invalid:controls.buildSensitivity.Touch")
	end)

	test(
		"bornes et énumérations (fov, luminosité, volumes, intensité 25/50/75/100, sensibilité, NaN, infini)",
		function()
			local function with(path: { string }, value: unknown): string?
				local s = defaultsAny()
				local t = s
				for index = 1, #path - 1 do
					t = t[path[index]]
				end
				t[path[#path]] = value
				return refusal(s)
			end
			Nil(with({ "graphics", "fov" }, 60))
			Nil(with({ "graphics", "fov" }, 90))
			Equal(with({ "graphics", "fov" }, 59), "Invalid:graphics.fov")
			Equal(with({ "graphics", "fov" }, 91), "Invalid:graphics.fov")
			Equal(with({ "graphics", "fov" }, 70.5), "Invalid:graphics.fov")
			Equal(with({ "graphics", "fov" }, 0 / 0), "Invalid:graphics.fov")
			Equal(with({ "graphics", "fov" }, math.huge), "Invalid:graphics.fov")
			Nil(with({ "graphics", "brightness" }, -20))
			Equal(with({ "graphics", "brightness" }, -21), "Invalid:graphics.brightness")
			Equal(with({ "graphics", "snow" }, 101), "Invalid:graphics.snow")
			Equal(with({ "graphics", "visitors" }, 16), "Invalid:graphics.visitors")
			Equal(with({ "audio", "music" }, -1), "Invalid:audio.music")
			Nil(with({ "audio", "music" }, 0))
			Nil(with({ "controls", "vibrationIntensity" }, 25))
			Equal(with({ "controls", "vibrationIntensity" }, 30), "Invalid:controls.vibrationIntensity")
			Equal(with({ "controls", "vibrationIntensity" }, 0), "Invalid:controls.vibrationIntensity")
			Equal(with({ "controls", "buildSensitivity", "Touch" }, 0), "Invalid:controls.buildSensitivity.Touch")
			Equal(with({ "controls", "buildSensitivity", "Gamepad" }, 11), "Invalid:controls.buildSensitivity.Gamepad")
			Nil(with({ "controls", "buildSensitivity", "Gamepad" }, 10))
			Equal(with({ "cinematics" }, 3), "Invalid:cinematics")
			Equal(with({ "preset" }, -1), "Invalid:preset")
			Nil(with({ "preset" }, E.Preset.Custom))
			Equal(with({ "perfDeclines" }, 3), "Invalid:perfDeclines")
			Equal(with({ "ui", "colorblind" }, 4), "Invalid:ui.colorblind")
			Equal(with({ "ui", "scale", "Touch" }, 4), "Invalid:ui.scale.Touch")
			Equal(with({ "comfort", "visualEffects" }, "Off"), "Invalid:comfort.visualEffects")
			Nil(with({ "social", "snowballHits" }, E.SnowballHits.Everyone))
			Nil(with({ "social", "snowballHits" }, E.SnowballHits.Nobody))
			Equal(with({ "social", "snowballHits" }, 3), "Invalid:social.snowballHits")
			Equal(with({ "social", "snowballHits" }, true), "Invalid:social.snowballHits")
			Nil(with({ "chests", "fastOpen" }, true))
			Equal(with({ "chests", "fastOpen" }, 1), "Invalid:chests.fastOpen")
			Nil(with({ "assist", "screenHints" }, false))
			Nil(with({ "assist", "simplePress" }, true))
			Equal(with({ "assist", "screenHints" }, 0), "Invalid:assist.screenHints")
			Equal(with({ "assist", "simplePress" }, "yes"), "Invalid:assist.simplePress")
		end
	)

	test("Merge : patch partiel appliqué, le reste inchangé ; champ inconnu ou hors bornes refusé", function()
		local base = SettingsRules.Defaults()
		local ok, result = SettingsRules.Merge(base, { controls = { vibration = false, vibrationIntensity = 50 } })
		True(ok, `fusion refusée : {result}`)
		local merged = result :: Settings
		Equal(merged.controls.vibration, false)
		Equal(merged.controls.vibrationIntensity, 50)
		Equal(merged.controls.invertY, false)
		Equal(merged.audio.music, 80)
		Equal(base.controls.vibration, true, "la table d'origine n'est pas modifiée")
		local okDevice, device = SettingsRules.Merge(base, { ui = { scale = { Touch = E.UiScale.Mobile } } })
		True(okDevice)
		Equal((device :: Settings).ui.scale.Touch, E.UiScale.Mobile)
		Equal((device :: Settings).ui.scale.Gamepad, E.UiScale.Auto)
		Equal(base.ui.scale.Touch, E.UiScale.Auto, "DeviceValues d'origine non modifiées")
		local okTop, top = SettingsRules.Merge(base, { perf = true, cinematics = E.Cinematics.Short })
		True(okTop)
		Equal((top :: Settings).perf, true)
		local okUnknown, reason = SettingsRules.Merge(base, { controls = { godMode = true } })
		Equal(okUnknown, false)
		Equal(reason, "Unknown:controls")
		local okRange, rangeReason = SettingsRules.Merge(base, { graphics = { fov = 120 } })
		Equal(okRange, false)
		Equal(rangeReason, "Invalid:graphics.fov")
		local okNotTable = SettingsRules.Merge(base, 5)
		Equal(okNotTable, false)
	end)

	test("codage compact : aller-retour, 41 entiers (format 4), moins de 300 octets", function()
		Equal(SettingsRules.FORMAT_VERSION, 4)
		Equal(SettingsRules.ENCODED_LENGTH, 41)
		Equal(SettingsRules.LENGTH_BY_VERSION[1], 37, "format 1 inchangé")
		Equal(SettingsRules.LENGTH_BY_VERSION[2], 38, "format 2 inchangé")
		Equal(SettingsRules.LENGTH_BY_VERSION[3], 39, "format 3 inchangé")
		local defaults = SettingsRules.Defaults()
		local encoded = SettingsRules.Encode(defaults)
		Equal(#encoded, SettingsRules.ENCODED_LENGTH)
		Equal(encoded[1], SettingsRules.FORMAT_VERSION)
		local decoded, corrections = SettingsRules.Decode(encoded)
		Equal(corrections, 0)
		True(SettingsRules.Equal(decoded, defaults))
		local wide = widest()
		True((SettingsRules.Validate(wide)), "réglages au plus large valides")
		local wideEncoded = SettingsRules.Encode(wide)
		local wideDecoded, wideCorrections = SettingsRules.Decode(wideEncoded)
		Equal(wideCorrections, 0)
		True(SettingsRules.Equal(wideDecoded, wide))
		Equal(wideDecoded.graphics.brightness, -20)
		Equal(wideDecoded.controls.invertY, true)
		Equal(wideDecoded.assist.screenHints, false, "format 4 : aides à l'écran gardées")
		Equal(wideDecoded.assist.simplePress, true)
		Equal(encoded[#encoded - 1], 1, "défaut : aides à l'écran Oui (avant-dernier entier)")
		Equal(encoded[#encoded], 0, "défaut : appui simple Non (dernier entier)")
		local size = SettingsRules.EncodedSize(wideEncoded)
		True(size < SettingsRules.MAX_ENCODED_BYTES, `taille {size} octets`)
		True(size < 300, `taille {size} octets (SETTINGS_SPEC §6)`)
		-- Contrôle croisé avec l'encodeur JSON de Roblox (celui du DataStore), s'il est disponible.
		local okJson, json = pcall(HttpService.JSONEncode, HttpService, wideEncoded)
		if okJson then
			Equal(#json, size, "EncodedSize = longueur JSON réelle")
		end
	end)

	test(
		"Decode tolérant (disque) : absent = défauts sans correction ; valeurs invalides bornées ou remplacées",
		function()
			local absent, absentFixed = SettingsRules.Decode(nil)
			Equal(absentFixed, 0)
			True(SettingsRules.Equal(absent, SettingsRules.Defaults()))
			local _, notTable = SettingsRules.Decode("x")
			Equal(notTable, 1)
			local wrongVersion = SettingsRules.Encode(SettingsRules.Defaults())
			wrongVersion[1] = 99
			local _, versionFixed = SettingsRules.Decode(wrongVersion)
			Equal(versionFixed, 1)
			-- Index de fov dans la forme compacte : 1 (version) + 5 scalaires + 8 champs graphiques avant fov + 1.
			local fovIndex = 1 + 5 + 8 + 1
			local outOfRange = SettingsRules.Encode(SettingsRules.Defaults())
			Equal(outOfRange[fovIndex], 70, "index de fov")
			outOfRange[fovIndex] = 200
			local clamped, clampedFixed = SettingsRules.Decode(outOfRange)
			Equal(clampedFixed, 1)
			Equal(clamped.graphics.fov, 90, "nombre fini hors bornes : borné")
			local badBool = SettingsRules.Encode(SettingsRules.Defaults())
			badBool[3] = 5 -- perf
			local boolFixed, boolCount = SettingsRules.Decode(badBool)
			Equal(boolCount, 1)
			Equal(boolFixed.perf, false)
			local truncated = SettingsRules.Encode(SettingsRules.Defaults())
			table.remove(truncated)
			local _, truncatedFixed = SettingsRules.Decode(truncated)
			True(truncatedFixed >= 1, "entrée manquante comptée")
			local intensity = SettingsRules.Encode(SettingsRules.Defaults())
			-- Index de vibrationIntensity, en partant de la fin : assist (2, format 4), chests (1, format 3), social (1,
			-- format 2), comfort (3), audio (6), invertY (1), buildSensitivity (3).
			local intensityIndex = SettingsRules.ENCODED_LENGTH - 2 - 1 - 1 - 3 - 6 - 1 - 3
			Equal(intensity[intensityIndex], 100, "index de vibrationIntensity")
			intensity[intensityIndex] = 40
			local intensityFixed = SettingsRules.Decode(intensity)
			Equal(intensityFixed.controls.vibrationIntensity, 100, "hors de l'ensemble 25/50/75/100 : défaut")
			local badHits = SettingsRules.Encode(SettingsRules.Defaults())
			badHits[SettingsRules.ENCODED_LENGTH - 3] = 7 -- social.snowballHits (avant chests et les 2 d'assist)
			local hitsFixed, hitsCount = SettingsRules.Decode(badHits)
			Equal(hitsCount, 1)
			Equal(hitsFixed.social.snowballHits, E.SnowballHits.Nobody, "hors bornes : borné à la dernière valeur")
			local badAssist = SettingsRules.Encode(SettingsRules.Defaults())
			badAssist[SettingsRules.ENCODED_LENGTH - 1] = 3 -- screenHints : ni 0 ni 1
			local assistFixed, assistCount = SettingsRules.Decode(badAssist)
			Equal(assistCount, 1)
			Equal(assistFixed.assist.screenHints, true, "booléen illisible : défaut Oui")
		end
	)

	test(
		"format 1 -> 2 (DEC-097 point 10) : un profil au format 1 est relu sans correction, réglage des boules par défaut",
		function()
			-- Un vrai format 1 : 37 entiers, version 1 en tête, valeurs choisies (pas les défauts).
			local wide = widest()
			local encoded = SettingsRules.Encode(wide)
			local formatOne = table.clone(encoded)
			formatOne[1] = 1
			table.remove(formatOne) -- retire la section assist (format 4, 2 entiers)
			table.remove(formatOne)
			table.remove(formatOne) -- retire la section chests (format 3)
			table.remove(formatOne) -- retire la section social (format 2)
			Equal(#formatOne, 37)
			local decoded, corrections = SettingsRules.Decode(formatOne)
			Equal(corrections, 0, "conversion, pas une anomalie")
			Equal(decoded.v, SettingsRules.FORMAT_VERSION)
			Equal(decoded.graphics.brightness, -20, "réglages du format 1 gardés")
			Equal(decoded.controls.invertY, true)
			Equal(decoded.audio.music, 100)
			Equal(decoded.social.snowballHits, E.SnowballHits.Friends, "défaut : Amis seulement")
			Equal(decoded.chests.fastOpen, false, "format 3 : ouverture rapide à Non")
			Equal(decoded.assist.screenHints, true, "format 4 : aides à l'écran Oui")
			Equal(decoded.assist.simplePress, false, "format 4 : appui simple Non")
			-- Format 2 (38 entiers) : relu sans correction, ouverture rapide à Non.
			local formatTwo = table.clone(encoded)
			formatTwo[1] = 2
			table.remove(formatTwo)
			table.remove(formatTwo)
			table.remove(formatTwo)
			Equal(#formatTwo, 38)
			local fromTwo, twoFixed = SettingsRules.Decode(formatTwo)
			Equal(twoFixed, 0)
			Equal(fromTwo.social.snowballHits, E.SnowballHits.Nobody, "réglage du format 2 gardé")
			Equal(fromTwo.chests.fastOpen, false)
			-- Format 3 (39 entiers) : relu sans correction, ouverture rapide gardée, aides par défaut.
			local formatThree = table.clone(encoded)
			formatThree[1] = 3
			table.remove(formatThree)
			table.remove(formatThree)
			Equal(#formatThree, 39)
			local fromThree, threeFixed = SettingsRules.Decode(formatThree)
			Equal(threeFixed, 0, "format 3 -> 4 : conversion, pas une anomalie")
			Equal(fromThree.chests.fastOpen, wide.chests.fastOpen, "réglage du format 3 gardé")
			Equal(fromThree.graphics.brightness, -20)
			Equal(fromThree.assist.screenHints, true)
			Equal(fromThree.assist.simplePress, false)
			-- Réécrit au format courant.
			local rewritten = SettingsRules.Encode(decoded)
			Equal(#rewritten, SettingsRules.ENCODED_LENGTH)
			Equal(rewritten[1], SettingsRules.FORMAT_VERSION)
			-- Format 1 trop long ou trop court : compté comme anomalie, rien de perdu.
			local longOne = table.clone(formatOne)
			table.insert(longOne, 1)
			local _, longFixed = SettingsRules.Decode(longOne)
			Equal(longFixed, 1)
			-- Attribut au format 1 (client qui relit avant la réécriture) : relu aussi.
			local parts: { string } = {}
			for index, value in formatOne do
				parts[index] = string.format("%d", value)
			end
			local text = table.concat(parts, ",")
			local fromAttr, attrFixed = SettingsRules.FromAttribute(text)
			Equal(attrFixed, 0)
			Equal(fromAttr.social.snowballHits, E.SnowballHits.Friends)
			-- Défaut du réglage (§16.5.6, choix du créateur) : Amis seulement.
			Equal(SettingsRules.Defaults().social.snowballHits, E.SnowballHits.Friends)
		end
	)

	test("QA m7 : un format plus récent (serveur pas à jour) garde nos réglages et sa queue inconnue", function()
		local wide = widest()
		local five = SettingsRules.Encode(wide)
		five[1] = SettingsRules.FORMAT_VERSION + 1
		table.insert(five, 1) -- 2 entiers d'une section future
		table.insert(five, 7)
		Equal(#five, SettingsRules.ENCODED_LENGTH + 2)
		local decoded, fixed = SettingsRules.Decode(five)
		Equal(fixed, 0, "pas une anomalie : rien n'est réécrit par défaut")
		Equal(decoded.graphics.brightness, -20, "réglages connus gardés")
		Equal(decoded.assist.simplePress, true)
		Equal(decoded.social.snowballHits, E.SnowballHits.Nobody)
		local rewritten = SettingsRules.Encode(decoded)
		Equal(#rewritten, #five, "queue gardée à la réécriture")
		for index, value in five do
			Equal(rewritten[index], value, `entier {index}`)
		end
		-- Réglages modifiés dans la session (Merge -> table neuve) : écrits au format courant, queue abandonnée.
		local ok, merged = SettingsRules.Merge(decoded, { audio = { music = 10 } })
		True(ok)
		local mergedEncoded = SettingsRules.Encode(merged :: any)
		Equal(#mergedEncoded, SettingsRules.ENCODED_LENGTH)
		Equal(mergedEncoded[1], SettingsRules.FORMAT_VERSION)
		-- Format futur trop court ou queue illisible : nos sections lues au mieux, comptées comme correction.
		local short = table.clone(five)
		for _ = 1, 4 do
			table.remove(short)
		end
		local _, shortFixed = SettingsRules.Decode(short)
		True(shortFixed >= 1)
		local badTail = table.clone(five)
		badTail[#badTail] = 0.5
		local badDecoded, badFixed = SettingsRules.Decode(badTail)
		Equal(badFixed, 1)
		Equal(badDecoded.graphics.brightness, -20)
		Equal(#SettingsRules.Encode(badDecoded), SettingsRules.ENCODED_LENGTH, "queue illisible abandonnée")
		-- Version beaucoup trop loin : défauts (comme avant).
		local far = table.clone(five)
		far[1] = 99
		local farDecoded, farFixed = SettingsRules.Decode(far)
		Equal(farFixed, 1)
		True(SettingsRules.Equal(farDecoded, SettingsRules.Defaults()))
	end)

	test("attribut Settings : aller-retour, valeur illisible -> défauts", function()
		local wide = widest()
		local text = SettingsRules.ToAttribute(wide)
		True(#text < 300, `attribut de {#text} caractères`)
		local back, fixed = SettingsRules.FromAttribute(text)
		Equal(fixed, 0)
		True(SettingsRules.Equal(back, wide))
		local garbage, garbageFixed = SettingsRules.FromAttribute("1,a,b")
		True(garbageFixed > 0)
		True(SettingsRules.Equal(garbage, SettingsRules.Defaults()))
		local _, nonString = SettingsRules.FromAttribute(12)
		Equal(nonString, 1)
		local _, tooLong = SettingsRules.FromAttribute(string.rep("1,", 300))
		Equal(tooLong, 1)
	end)

	test("préréglages (SETTINGS_SPEC §2) : Moyen = défauts graphiques ; fov et luminosité conservés", function()
		local defaults = SettingsRules.Defaults()
		local medium = SettingsRules.PresetGraphics(E.Preset.Medium, defaults.graphics)
		assert(medium, "préréglage Moyen")
		for key, value in defaults.graphics :: any do
			Equal((medium :: any)[key], value, key)
		end
		local base = table.clone(defaults.graphics)
		base.fov = 85
		local low = SettingsRules.PresetGraphics(E.Preset.Low, base)
		assert(low, "préréglage Bas")
		Equal(low.shadows, E.Shadows.Off)
		Equal(low.snow, 25)
		Equal(low.visitors, 10)
		Equal(low.fov, 85)
		Nil(SettingsRules.PresetGraphics(E.Preset.Custom, base))
		Nil(SettingsRules.PresetGraphics(E.Preset.Proposed, base))
	end)

	-- ===== PlayerData v4 =====

	test("PlayerData v4+ : profil neuf avec réglages par défaut", function()
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, 23)
		local data = PlayerData.Default(NOW)
		True(SettingsRules.Equal(data.settings, SettingsRules.Defaults()))
	end)

	test("migration v3 -> v4 : réglages par défaut, aucune correction, autres champs intacts", function()
		local data, err, dropped, corrections, migratedFrom = PlayerData.Migrate({
			schemaVersion = 3,
			cents = 12_345,
			startingBalanceGranted = true,
			reputation = 61.5,
			stars = 1,
			giftsPending = 1,
			createdAt = NOW - 100,
		}, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(migratedFrom, 3)
		Equal(dropped, 0)
		Equal(#corrections, 0)
		Equal(
			data.schemaVersion,
			PlayerData.CURRENT_SCHEMA_VERSION,
			"v3 -> v4 -> v5 -> v6 -> v7 -> v8 -> v9 -> v10 -> v11 -> v12 -> v13 -> v14 -> v15 -> v16 -> v17 -> v19 -> v21 -> v23"
		)
		True(SettingsRules.Equal(data.settings, SettingsRules.Defaults()))
		Equal(data.cents, 12_345)
		Equal(data.reputation, 61.5)
		Equal(data.stars, 1)
		Equal(data.giftsPending, 1)
	end)

	test("migration v3 -> v4 : la table lue n'est pas modifiée ; v1 -> v4 en chaîne", function()
		local record: { [string]: any } = { schemaVersion = 3, startingBalanceGranted = true }
		PlayerData.Migrate(record, NOW)
		Equal(record.schemaVersion, 3)
		Nil(record.settings)
		local fromV1 = PlayerData.Migrate({ schemaVersion = 1, euros = 0 }, NOW)
		assert(fromV1, "profil attendu")
		Equal(fromV1.schemaVersion, 23)
		True(SettingsRules.Equal(fromV1.settings, SettingsRules.Defaults()))
	end)

	test("v4 : aller-retour Encode -> Migrate des réglages modifiés ; forme disque compacte < 300 octets", function()
		local original = PlayerData.Default(NOW - 100)
		original.startingBalanceGranted = true
		original.settings = widest()
		local encoded = PlayerData.Encode(original)
		Equal(#encoded.settings, SettingsRules.ENCODED_LENGTH)
		True(SettingsRules.EncodedSize(encoded.settings) < 300)
		local data, err, _, corrections, migratedFrom = PlayerData.Migrate(encoded, NOW)
		Nil(err)
		Nil(migratedFrom)
		Equal(#corrections, 0)
		assert(data, "profil attendu")
		True(SettingsRules.Equal(data.settings, original.settings))
	end)

	test("v4 : réglages corrompus sur disque -> défauts champ par champ, une correction 'settings'", function()
		local encoded = PlayerData.Encode(PlayerData.Default(NOW))
		local settings = table.clone(encoded.settings)
		settings[2] = 99 -- preset hors bornes -> borné à Custom
		settings[3] = "x" :: any -- perf illisible -> défaut
		local record: { [string]: any } = table.clone(encoded :: any)
		record.settings = settings
		local data, err, _, corrections = PlayerData.Migrate(record, NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 1)
		Equal(corrections[1].field, "settings")
		Equal(data.settings.preset, E.Preset.Custom)
		Equal(data.settings.perf, false)
		local notTable: { [string]: any } = table.clone(encoded :: any)
		notTable.settings = "abc"
		local fallback, _, _, fallbackCorrections = PlayerData.Migrate(notTable, NOW)
		assert(fallback, "profil attendu")
		Equal(#fallbackCorrections, 1)
		True(SettingsRules.Equal(fallback.settings, SettingsRules.Defaults()))
	end)
end
