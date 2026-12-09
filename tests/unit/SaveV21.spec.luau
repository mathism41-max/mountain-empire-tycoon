--!strict
-- SaveV21.spec : schéma v21 / v22 des modèles de station (DEC-098, MODELES_STATION §7 ; spec de migration dans docs/TechnicalArchitecture.md) : nouvelle paire de versions, chaînes 19 -> 21, 20 -> 22, 21 -> 22 et 17 -> 19 -> 21, refus d'un profil v21 / v22 par un serveur v19 / v20, champs md / mu / dk / dr (défauts, aller-retour, valeurs invalides corrigées), idempotence, pire cas mesuré sous 24 576 octets. Propriétaire : lead-luau-developer.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local Renown = require(ReplicatedStorage.Shared.Types.Renown)
local RenownRules = require(ReplicatedStorage.Shared.Utilities.RenownRules)
local CollectionSave = require(ReplicatedStorage.Shared.Utilities.CollectionSave)
local StationModelRules = require(ReplicatedStorage.Shared.Utilities.StationModelRules)
local StationModelSave = require(ReplicatedStorage.Shared.Utilities.StationModelSave)
local StationModels = require(ReplicatedStorage.Shared.Types.StationModels)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local BUDGET_BYTES = 24_576 -- DEC-065

local function json(value: any): any
	return HttpService:JSONDecode(HttpService:JSONEncode(value))
end

-- Première différence entre deux valeurs (tables comparées champ par champ, sans dépendre de l'ordre des clés).
local function diff(a: unknown, b: unknown, path: string): string?
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return if a == b then nil else `{path} : {tostring(a)} ~= {tostring(b)}`
	end
	local ta, tb = a :: { [any]: any }, b :: { [any]: any }
	for key, value in ta do
		local found = diff(value, tb[key], `{path}.{tostring(key)}`)
		if found then
			return found
		end
	end
	for key in tb do
		if ta[key] == nil then
			return `{path}.{tostring(key)} : absent à gauche`
		end
	end
	return nil
end

-- Profil v19 réel type : forme disque SANS les champs v21.
local function record19(): { [string]: any }
	local data = PlayerData.Default(NOW - 100)
	data.startingBalanceGranted = true
	data.cents = 77_700
	local encoded = json(PlayerData.Encode(data))
	encoded.schemaVersion = 19
	encoded.md, encoded.mu, encoded.dk, encoded.dr = nil, nil, nil, nil
	return encoded
end

local function sampleModels(): StationModels.ModelsData
	return {
		model = 4,
		seen = 2 ^ 0 + 2 ^ 3,
		decor = {
			Bench = {
				{ object = 3, base = 1, pinned = true },
				{ object = 0, base = 0, pinned = false },
				{ object = 0, base = 1, pinned = false },
			},
			Fir = { { object = 0, base = 3, pinned = false } },
		},
		reserve = { Fir = { 2, 0, 1 } },
	}
end

return function(test: TestKit.TestFn)
	test("versions : nouvelle paire 21 (sans courbe B) / 22 (courbe B), cibles et version courante", function()
		Equal(PlayerData.MODELS_SCHEMA_VERSION, 21)
		Equal(PlayerData.MODELS_CURVE_B_SCHEMA_VERSION, 22)
		Equal(PlayerData.CURRENT_SCHEMA_VERSION, if RenownRules.Enabled then 24 else 23)
		True(Renown.IsCurveB(22) and not Renown.IsCurveB(21))
		True(table.find(PlayerData.TARGET_VERSIONS, 21) ~= nil and table.find(PlayerData.TARGET_VERSIONS, 22) ~= nil)
		local fresh = PlayerData.Migrate(nil, NOW)
		assert(fresh, "profil neuf")
		Equal(fresh.models.model, 1, "profil neuf : modèle 1 (le Réveil)")
		Equal(fresh.models.seen, 0)
		Equal(next(fresh.models.decor), nil)
	end)

	test("19 -> 21 : champs vides ajoutés, md = 0 (à choisir), rien d'autre ne change", function()
		local raw = record19()
		local data, err, dropped, corrections, from = PlayerData.MigrateTo(PlayerData.DeepCopy(raw), NOW, 21)
		Nil(err)
		assert(data, "v19 -> v21")
		Equal(from, 19)
		Equal(dropped, 0)
		Equal(#corrections, 0, "aucune correction")
		Equal(data.schemaVersion, 21)
		Equal(data.models.model, 0, "modèle à choisir au premier chargement drapeau allumé")
		Equal(data.cents, 77_700, "argent inchangé")
		-- Idempotence : relire le v21 ne change rien.
		local encoded = json(PlayerData.Encode(data))
		local again, againErr = PlayerData.MigrateTo(PlayerData.DeepCopy(encoded), NOW, 21)
		Nil(againErr)
		assert(again)
		Nil(diff(json(PlayerData.Encode(again)), encoded, "v21"), "2e lecture identique")
		-- Enregistrement mal étiqueté (v19 qui porte déjà les champs) : gardés, jamais remis à zéro.
		local labeled = PlayerData.DeepCopy(encoded)
		labeled.schemaVersion = 19
		labeled.md = 7
		local kept = PlayerData.MigrateTo(labeled, NOW, 21)
		assert(kept)
		Equal(kept.models.model, 7, "md gardé")
	end)

	test("17 -> 19 -> 21 et 17 -> 19 -> 21 -> 22 (argent converti une seule fois, copie v21)", function()
		local v17 = record19()
		v17.schemaVersion = 17
		v17.collection.n = nil
		local data, err, _, _, from = PlayerData.MigrateTo(PlayerData.DeepCopy(v17), NOW, 21)
		Nil(err)
		assert(data, "v17 -> v21")
		Equal(from, 17)
		Equal(data.schemaVersion, 21)
		local curveB, curveErr = PlayerData.MigrateTo(PlayerData.DeepCopy(v17), NOW, 22)
		Nil(curveErr)
		assert(curveB and curveB.rn and curveB.rn.backup, "v17 -> v22 avec copie")
		Equal(curveB.schemaVersion, 22)
		Equal((curveB.rn :: any).backup.version, 21, "copie avec la version d'avant (21)")
		-- Restauration : v22 -> v21, argent d'origine.
		local restored = RenownRules.Restore(PlayerData.Encode(curveB) :: any)
		assert(restored, "restauration")
		Equal(restored.schemaVersion, 21)
		Equal(restored.cents, 77_700)
	end)

	test("20 -> 22 : courbe B déjà appliquée, rien n'est reconverti ; 21 -> 22 convertit", function()
		local v17 = record19()
		v17.schemaVersion = 17
		local v20 = PlayerData.MigrateTo(PlayerData.DeepCopy(v17), NOW, 20)
		assert(v20, "v17 -> v20")
		local v20Record = json(PlayerData.Encode(v20))
		v20Record.md, v20Record.mu, v20Record.dk, v20Record.dr = nil, nil, nil, nil
		local v22, err, _, _, from = PlayerData.MigrateTo(PlayerData.DeepCopy(v20Record), NOW + 60, 22)
		Nil(err)
		assert(v22, "v20 -> v22")
		Equal(from, 20)
		Equal(v22.cents, v20.cents, "solde v20 gardé")
		Equal(v22.models.model, 0)
		-- Un v21 réétiqueté qui porte déjà `rn` : 21 -> 22 refusé (jamais × F deux fois).
		local bad = json(PlayerData.Encode(v22))
		bad.schemaVersion = 21
		local none, badErr = PlayerData.MigrateTo(bad, NOW, 22)
		Nil(none)
		Equal(badErr, "MigrationFailed")
	end)

	test("refus : un serveur v19 / v20 ne lit jamais un profil v21 / v22 ; v22 refusé par une cible 21", function()
		local current = json(PlayerData.Encode(PlayerData.Migrate(nil, NOW) :: any))
		Equal(current.schemaVersion, PlayerData.CURRENT_SCHEMA_VERSION)
		for _, older in { 17, 18, 19, 20 } do
			local data, err = PlayerData.MigrateTo(PlayerData.DeepCopy(current), NOW, older)
			Nil(data, `cible {older}`)
			Equal(err, "NewerVersion", `v{current.schemaVersion} lu par une cible v{older}`)
		end
		local v22 = PlayerData.MigrateTo(nil, NOW, 22)
		assert(v22)
		local _, err22 = PlayerData.MigrateTo(json(PlayerData.Encode(v22)), NOW, 21)
		Equal(err22, "NewerVersion", "v22 lu en v21")
	end)

	test("champs md / mu / dk / dr : aller-retour exact par JSON, rangs vides de fin retirés", function()
		local data = PlayerData.Default(NOW)
		data.models = sampleModels()
		local encoded = json(PlayerData.Encode(data))
		Equal(encoded.md, 4)
		Equal(encoded.mu, 9)
		-- CollectionSave.PackInts retire les caractères nuls de fin (depuis b5072ca) : le 3e rang (objet 0, base 1) tient en
		-- 1 caractère, d'où 7 et non 9. L'exactitude est prouvée par la relecture ci-dessous.
		True(#encoded.dk.Bench <= 9, `3 rangs, 3 caractères au plus chacun ({#encoded.dk.Bench})`)
		local back, err, _, corrections = PlayerData.Migrate(encoded, NOW)
		Nil(err)
		assert(back)
		Equal(#corrections, 0)
		local m = back.models
		Equal(m.model, 4)
		Equal(m.seen, 9)
		Equal(#m.decor.Bench, 3)
		Equal(m.decor.Bench[1].object, 3)
		True(m.decor.Bench[1].pinned)
		Equal(m.decor.Bench[2].base, 0, "rang vide gardé au milieu")
		Equal(m.decor.Bench[3].base, 1)
		Equal(m.decor.Fir[1].base, 3)
		Equal(m.reserve.Fir[1], 2)
		Equal(m.reserve.Fir[3], 1)
		-- Rangs vides de fin : retirés au codage.
		data.models.decor.Lamp = { { object = 0, base = 1, pinned = false }, { object = 0, base = 0, pinned = false } }
		local trimmed = StationModelSave.Encode(data.models)
		True(#trimmed.dk.Lamp <= 3, `1 rang, rang vide de fin retiré ({#trimmed.dk.Lamp} caractères)`)
		local lamp = StationModelSave.Decode(1, 0, trimmed.dk, nil).decor.Lamp
		Equal(#lamp, 1, "relu : 1 rang")
		Equal(lamp[1].base, 1)
	end)

	test(
		"valeurs invalides corrigées et comptées : type inconnu, base hors type, objet en double, md hors bornes",
		function()
			local packed = StationModelSave.PackEntry({ object = 5, base = 1, pinned = false })
			-- Banc : base 3 (le banc n'en a qu'une) puis deux fois l'objet 5.
			local values = {
				StationModelSave.PackEntry({ object = 0, base = 3, pinned = false }),
				packed,
				packed,
			}
			local dk: { [string]: any } = {
				Unknown = "AAA",
				Bench = CollectionSave.PackInts(values, StationModelSave.EntryBits),
			}
			local models, fixes = StationModelSave.Decode(999, -1, dk, { Fir = { 2, 1e9, 0 / 0 } })
			-- md, mu, type inconnu, base hors type, doublon, réserve trop grande, NaN.
			Equal(fixes, 7, "corrections comptées")
			Equal(models.model, 1, "md invalide -> modèle 1")
			Equal(models.seen, 0)
			Equal(models.decor.Unknown, nil)
			Equal(models.decor.Bench[1].base, 0, "base hors type vidée")
			Equal(models.decor.Bench[2].object, 5)
			Equal(#models.decor.Bench, 2, "doublon vidé puis rangs vides de fin retirés")
			Equal(models.reserve.Fir[2], StationModels.MaxReservePerBase, "borné")
			Equal(models.reserve.Fir[3], 0, "NaN -> 0")
			local none, zero = StationModelSave.Decode(nil, nil, nil, nil)
			Equal(zero, 0, "champs absents : défauts sans correction")
			Equal(none.model, 1)
		end
	)

	test(
		"pire cas des champs v21 (271 rangs, réserves pleines) : mesuré, sous le budget avec le reste du profil",
		function()
			local worst = StationModelRules.WorstCase()
			local entries = 0
			for _, list in worst.decor do
				entries += #list
			end
			True(entries >= 271, `{entries} rangs`)
			local fields = StationModelSave.Encode(worst)
			local bytes = #HttpService:JSONEncode(fields)
			print(`[SaveV21] Pire cas des champs md/mu/dk/dr : {bytes} octets pour {entries} rangs`)
			-- Mesuré dans Studio le 2026-12-09 : 1 216 octets (l'estimation S1 de l'économie disait 937). La borne suit la
			-- mesure + 7 % ; le budget TOTAL (profil complet au pire cas, modèles compris) est vérifié par SaveV8.spec.
			True(bytes <= 1_300, `champs v21 : {bytes} octets (mesuré 1 216 le 2026-12-09 ; S1 de l'économie : 937)`)
			local data = PlayerData.Default(NOW)
			data.models = worst
			local total = #HttpService:JSONEncode(PlayerData.Encode(data))
			True(total < BUDGET_BYTES, `profil neuf + pire cas v21 : {total} octets`)
			-- Relecture du pire cas : aucune correction.
			local back, err, _, corrections = PlayerData.Migrate(json(PlayerData.Encode(data)), NOW)
			Nil(err)
			assert(back)
			Equal(#corrections, 0, "pire cas relu sans correction")
		end
	)
end
