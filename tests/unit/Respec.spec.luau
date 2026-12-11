--!strict
-- Respec.spec : DEC-136 point 3 (SEC-06) : redistribution des ❄ de l'arbre. 1re gratuite et tout de suite, puis une toutes les 20 h réelles (os.time serveur) ; date sauvegardée (clé disque `ra`, champ facultatif sans changement de schéma), profil d'avant lu comme « jamais » ; date dans le futur ramenée à maintenant au chargement (RESP-1) ; textes FR et EN du temps restant. Propriétaire : lead-luau-developer.
-- Références : docs/Decisions.md DEC-136, Utilities/SkillTreeRules (RespecWait, RespecReadyAt, CanRespec),
-- Utilities/RefonteSave (`ra`), Services/ProgressService (onSkillRespec), UI/Strings (SkillRespec, RespecTime).
-- À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local EconomyProgression = require(ReplicatedStorage.Shared.Config.EconomyProgression)
local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local RefonteSave = require(ReplicatedStorage.Shared.Utilities.RefonteSave)
local SkillTreeRules = require(ReplicatedStorage.Shared.Utilities.SkillTreeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local H20 = 20 * 3600
local OWNED = { ACC_01 = 1, ACC_02 = 1 }

-- Module client UI/Strings (ServerStorage.ClientStrings ou ClientUI dans test.project.json, sinon StarterPlayerScripts).
local function clientStrings(): any
	local found = ServerStorage:FindFirstChild("ClientStrings")
	if found == nil then
		local mapped = ServerStorage:FindFirstChild("ClientUI")
		found = if mapped then mapped:FindFirstChild("Strings") else nil
	end
	if found == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		local ui = if client then client:FindFirstChild("UI") else nil
		found = if ui then ui:FindFirstChild("Strings") else nil
	end
	if found == nil or not found:IsA("ModuleScript") then
		warn("[Respec.spec] UI/Strings introuvable : tests des textes ignorés")
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	test("Config : délai de 20 h réelles, réattribution sans argent", function()
		Equal(EconomyProgression.Tree.RespecCooldownSeconds, H20, "DEC-136 point 3 : 20 h")
		Equal(EconomyProgression.Tree.RespecFree, true, "aucun argent")
	end)

	test("1re redistribution : gratuite et tout de suite (jamais faite : nil ou 0)", function()
		Equal(SkillTreeRules.RespecWait(nil, NOW), 0)
		Equal(SkillTreeRules.RespecWait(0, NOW), 0)
		Equal(SkillTreeRules.RespecReadyAt(nil, NOW), 0, "attribut 0 = permise")
		local ok, refusal, wait = SkillTreeRules.CanRespec(OWNED, nil, NOW)
		True(ok, "1re permise")
		Nil(refusal)
		Equal(wait, 0)
	end)

	test("ensuite : une seule toutes les 20 h (refus avec le temps restant)", function()
		local ok, refusal, wait = SkillTreeRules.CanRespec(OWNED, NOW, NOW)
		Equal(ok, false, "juste après : refusée")
		Equal(refusal, "Wait")
		Equal(wait, H20, "20 h à attendre")
		Equal(SkillTreeRules.RespecWait(NOW, NOW + 3600), H20 - 3600, "1 h plus tard : 19 h")
		Equal(SkillTreeRules.RespecWait(NOW, NOW + H20 - 1), 1, "1 s avant la fin")
		Equal(SkillTreeRules.RespecWait(NOW, NOW + H20), 0, "pile 20 h : permise")
		Equal(SkillTreeRules.RespecWait(NOW, NOW + H20 + 86400), 0, "plus tard : permise")
		Equal(SkillTreeRules.RespecReadyAt(NOW, NOW + 60), NOW + H20, "attribut : heure serveur de la prochaine")
		local ok2 = SkillTreeRules.CanRespec(OWNED, NOW, NOW + H20)
		True(ok2, "après 20 h : permise")
	end)

	test("deux redistributions de suite : la 2e est refusée, puis permise 20 h après la 1re", function()
		-- Rejoue la règle du service : accepter pose respecAt = now ; refuser ne change rien.
		local respecAt: number? = nil
		local accepted = 0
		for _, t in { NOW, NOW + 10, NOW + 3600, NOW + H20 - 1, NOW + H20, NOW + H20 + 5 } do
			if SkillTreeRules.CanRespec(OWNED, respecAt, t) then
				respecAt = t
				accepted += 1
			end
		end
		Equal(accepted, 2, "la 1re (NOW) et celle de NOW + 20 h seulement")
		Equal(respecAt, NOW + H20)
	end)

	test("horloge : date dans le futur ramenée à maintenant (jamais plus de 20 h), valeurs absurdes", function()
		Equal(SkillTreeRules.RespecWait(NOW + 10 * 86400, NOW), H20, "autre serveur en avance : 20 h au plus")
		Equal(SkillTreeRules.RespecWait(math.huge, NOW), H20, "date infinie : 20 h au plus")
		Equal(SkillTreeRules.RespecWait(0 / 0, NOW), 0, "date NaN : comme jamais (le décodage la remet à 0)")
		Equal(SkillTreeRules.RespecWait(NOW, 0 / 0), H20, "now NaN : délai complet (prudent)")
		Equal(SkillTreeRules.RespecWait(NOW, NOW + 0.4), H20, "fraction de seconde arrondie au-dessus")
	end)

	test("RESP-1 : date dans le futur, 20 h au plus, même dans la durée", function()
		local future = NOW + 10 * 86400
		-- Sans correction au chargement : 20 h affichées à chaque appel, mais encore 20 h une heure plus tard (le
		-- joueur attendrait 10 jours et 20 h). C'est le défaut que RespecAtOnLoad ferme.
		Equal(SkillTreeRules.RespecWait(future, NOW + 3600), H20, "défaut d'origine : l'attente ne baisse pas")
		local loaded = SkillTreeRules.RespecAtOnLoad(future, NOW)
		Equal(loaded, NOW, "ramenée à maintenant au chargement")
		Equal(SkillTreeRules.RespecWait(loaded, NOW), H20, "au chargement : 20 h")
		Equal(SkillTreeRules.RespecWait(loaded, NOW + 3600), H20 - 3600, "1 h plus tard : 19 h")
		Equal(SkillTreeRules.RespecWait(loaded, NOW + H20), 0, "20 h plus tard : permise")
		Equal(SkillTreeRules.RespecAtOnLoad(math.huge, NOW), NOW, "date infinie : maintenant")
		-- Inchangée sinon (aucune écriture au chargement).
		Nil(SkillTreeRules.RespecAtOnLoad(nil, NOW), "jamais faite : nil")
		Equal(SkillTreeRules.RespecAtOnLoad(0, NOW), 0, "0 : jamais")
		Equal(SkillTreeRules.RespecAtOnLoad(NOW - 3600, NOW), NOW - 3600, "passé : gardée")
		Equal(SkillTreeRules.RespecAtOnLoad(NOW, NOW), NOW, "maintenant : gardée")
		Equal(SkillTreeRules.RespecAtOnLoad(future, 0 / 0), future, "now NaN : inchangée")
		local nan = SkillTreeRules.RespecAtOnLoad(0 / 0, NOW)
		True(nan ~= nan, "NaN : inchangée (RespecWait la lit comme jamais)")
	end)

	test("aucune compétence : refus « Empty », la redistribution n'est pas consommée", function()
		local ok, refusal = SkillTreeRules.CanRespec({}, nil, NOW)
		Equal(ok, false)
		Equal(refusal, "Empty")
		local _, refusal2 = SkillTreeRules.CanRespec({}, NOW, NOW + 1)
		Equal(refusal2, "Empty", "rien à rendre passe avant l'attente")
	end)

	test("config injectée : le délai suit Tree.RespecCooldownSeconds", function()
		local tree = table.clone(EconomyProgression.Tree) :: any
		tree.RespecCooldownSeconds = 60
		local config = table.clone(EconomyProgression) :: any
		config.Tree = tree
		Equal(SkillTreeRules.RespecWait(NOW, NOW + 30, config), 30)
		Equal(SkillTreeRules.RespecWait(NOW, NOW + 60, config), 0)
	end)

	test("sauvegarde : clé `ra` absente tant que jamais faite, écrite puis relue, bornée", function()
		local fields = RefonteSave.Defaults()
		Nil(fields.progress.respecAt, "profil neuf : jamais")
		local plain = RefonteSave.Encode(fields)
		Nil(plain.progress.ra, "clé absente (aucun octet de plus)")
		local decoded, fixes0 = RefonteSave.Decode(plain)
		Nil(decoded.progress.respecAt, "relu : jamais")
		Equal(#fixes0, 0, "aucune correction")
		fields.progress.respecAt = NOW
		local encoded = RefonteSave.Encode(fields)
		Equal(encoded.progress.ra, NOW)
		local back, fixes1 = RefonteSave.Decode(encoded)
		Equal(back.progress.respecAt, NOW)
		Equal(#fixes1, 0)
		encoded.progress.ra = -5
		local clamped, fixes2 = RefonteSave.Decode(encoded)
		Equal(clamped.progress.respecAt, 0, "négatif : 0 (= jamais)")
		True(#fixes2 >= 1, "correction comptée")
		encoded.progress.ra = "x"
		local bad, fixes3 = RefonteSave.Decode(encoded)
		Equal(bad.progress.respecAt, 0, "illisible : 0")
		True(#fixes3 >= 1, "correction comptée")
	end)

	test("profil d'avant (sans `ra`) : chargé sans migration ni correction, 1re redistribution permise", function()
		local original = PlayerData.Default(NOW - 100)
		original.progress.skills = { ACC_01 = 1 }
		local encoded = PlayerData.Encode(original) :: any
		Nil(encoded.progress.ra, "forme disque d'un profil d'avant DEC-136")
		local data, err, _, corrections, migratedFrom = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Nil(migratedFrom, "aucune migration (champ facultatif, schéma inchangé)")
		Equal(#corrections, 0, "aucune correction")
		Nil(data.progress.respecAt)
		True(SkillTreeRules.CanRespec(data.progress.skills, data.progress.respecAt, NOW), "1re permise")
	end)

	test("aller-retour du profil : la date survit à la reconnexion, et la 2e reste refusée", function()
		local original = PlayerData.Default(NOW - 100)
		original.progress.respecAt = NOW - 3600
		local encoded = PlayerData.Encode(original)
		local data, err, _, corrections = PlayerData.Migrate(PlayerData.DeepCopy(encoded), NOW)
		Nil(err)
		assert(data, "profil attendu")
		Equal(#corrections, 0)
		Equal(data.progress.respecAt, NOW - 3600)
		Equal(SkillTreeRules.RespecWait(data.progress.respecAt, NOW), H20 - 3600, "encore 19 h après reconnexion")
	end)

	test("textes : temps restant FR et EN, refus du serveur", function()
		local Strings = clientStrings()
		if Strings == nil then
			return
		end
		local S = Strings.SkillRespec
		True(typeof(S.English) == "table", "traduction anglaise présente")
		for key, value in S do
			if key ~= "English" then
				True(typeof(S.English[key]) == "string" and S.English[key] ~= "", `EN : {key}`)
				True(typeof(value) == "string" and value ~= "", `FR : {key}`)
			end
		end
		Equal(Strings.RespecTime(H20), "20 h")
		Equal(Strings.RespecTime(H20 - 3600 * 0.5), "19 h 30")
		Equal(Strings.RespecTime(H20 - 1), "20 h", "arrondi à la minute supérieure")
		Equal(Strings.RespecTime(3600 + 5 * 60), "1 h 05")
		Equal(Strings.RespecTime(12 * 60), "12 min")
		Equal(Strings.RespecTime(61), "2 min", "jamais « 0 min » pendant l'attente")
		Equal(Strings.RespecTime(40), "40 s")
		Equal(Strings.RespecTime(0 / 0), "0 s", "valeur absurde")
		Equal(Strings.RespecRefusal("Cooldown", 3600), "Prochaine redistribution dans 1 h")
		Equal(Strings.RespecRefusal("Current"), S.Empty)
		Equal(Strings.RespecRefusal("NotLoaded"), Strings.RefonteError("NotLoaded"), "autre refus : texte commun")
		True(string.find(S.Wait, "{time}", 1, true) ~= nil, "bouton : temps restant")
	end)
end
