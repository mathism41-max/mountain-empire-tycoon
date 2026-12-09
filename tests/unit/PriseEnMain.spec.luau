--!strict
-- PriseEnMain.spec : règles PURES de la prise en main Ultra (phase U1, docs/ui/PRISE_EN_MAIN_ULTRA.md §1 et §2) : durée de lecture d'un message selon sa longueur et sa famille, famille déduite de la priorité, ordre histoire > objectif > argent, réponse immédiate qui passe devant, emplacement « Voice » (Marcel) indépendant du message du haut, attente pendant une fenêtre (120 s au plus), « déjà vu » du carrousel accepté par le serveur, longueur des textes (cartes ≤ 15 mots, messages ≤ 140 caractères). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local CinematicRules = require(ReplicatedStorage.Shared.Utilities.CinematicRules)
local Cinematics = require(ReplicatedStorage.Shared.Config.Cinematics)
local NoticeRules = require(ReplicatedStorage.Shared.Utilities.NoticeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

type Notice = NoticeRules.Notice

local P = NoticeRules.Priority

local function spec(slot: NoticeRules.Slot, text: string, extra: { [string]: any }?): NoticeRules.Spec
	local value: { [string]: any } = { slot = slot, text = text }
	for key, v in extra or {} do
		value[key] = v
	end
	return value :: any
end

local function currentText(queue: NoticeRules.Queue, slot: NoticeRules.Slot): string?
	local notice = NoticeRules.Current(queue, slot)
	return if notice then notice.text else nil
end

-- Strings (module client) : copié en ServerStorage.ClientStrings par test.project.json ; nil s'il manque.
local function clientStrings(): any
	local found: Instance? = ServerStorage:FindFirstChild("ClientStrings")
	if found == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		local ui = if client then client:FindFirstChild("UI") else nil
		found = if ui then ui:FindFirstChild("Strings") else nil
	end
	if found == nil or not found:IsA("ModuleScript") then
		return nil
	end
	return (require :: any)(found)
end

local function words(text: string): number
	local count = 0
	for _ in string.gmatch(text, "%S+") do
		count += 1
	end
	return count
end

return function(test: TestKit.TestFn)
	-- ===== Durée de lecture =====

	test("durée : 1,5 s + caractères / 18, bornée entre 2,5 et 7 s", function()
		Equal(NoticeRules.DurationFor("+6 skieurs !"), 2.5, "message court : plancher")
		Near(NoticeRules.DurationFor(string.rep("a", 80)), 1.5 + 80 / 18, 1e-9, "80 caractères")
		Equal(NoticeRules.DurationFor(string.rep("a", 113)), 7, "113 caractères : plafond")
		Equal(NoticeRules.DurationFor(string.rep("a", 400)), 7, "jamais plus de 7 s")
		Equal(NoticeRules.DurationFor(nil), 2.5, "sans texte")
		Equal(NoticeRules.DurationFor(""), 2.5, "texte vide")
	end)

	test("durée : caractères UTF-8 comptés un par un (accents, emoji)", function()
		-- 36 « é » = 72 octets mais 36 caractères : 1,5 + 2 = 3,5 s (et non 1,5 + 4).
		Near(NoticeRules.DurationFor(string.rep("é", 36)), 3.5, 1e-9)
	end)

	test("durée : planchers par famille (histoire 4 s, refus 3,5 s)", function()
		Equal(NoticeRules.DurationFor("Courte", "Story"), 4)
		Equal(NoticeRules.DurationFor("Courte", "Error"), 3.5)
		Equal(NoticeRules.DurationFor("Courte", "Money"), 2.5)
		Equal(NoticeRules.DurationFor(string.rep("a", 200), "Story"), 7, "le plafond reste 7 s")
	end)

	test("durée par défaut d'un message selon sa longueur ; la carte garde sa durée fixe", function()
		local q = NoticeRules.New()
		local long = string.rep("b", 80)
		NoticeRules.Push(q, spec("Toast", long), 0)
		NoticeRules.Tick(q, 0)
		Near((NoticeRules.Current(q, "Toast") :: Notice).duration, 1.5 + 80 / 18, 1e-9)
		NoticeRules.Push(q, spec("Card", "Find", { key = "Find" }), 0)
		NoticeRules.Tick(q, 0)
		Equal((NoticeRules.Current(q, "Card") :: Notice).duration, NoticeRules.Defaults.DefaultDuration.Card)
		local q2 = NoticeRules.New()
		NoticeRules.Push(q2, spec("Voice", "Hé !", { kind = "Story" }), 0)
		NoticeRules.Tick(q2, 0)
		Equal((NoticeRules.Current(q2, "Voice") :: Notice).duration, 4, "réplique courte : 4 s au moins")
		local q3 = NoticeRules.New()
		NoticeRules.Push(q3, spec("Toast", "Hé !", { duration = 1.2 }), 0)
		NoticeRules.Tick(q3, 0)
		Equal((NoticeRules.Current(q3, "Toast") :: Notice).duration, 1.2, "durée donnée : respectée")
	end)

	-- ===== Familles et priorités =====

	test("famille déduite : refus, réponse, puis selon la priorité", function()
		Equal(NoticeRules.KindFor(P.Action, true, "error"), "Error")
		Equal(NoticeRules.KindFor(P.Info, false, "error"), "Error", "un refus reste un refus")
		Equal(NoticeRules.KindFor(P.Action, true, nil), "Success")
		Equal(NoticeRules.KindFor(P.Story, true, "success"), "Success", "réponse immédiate d'abord")
		Equal(NoticeRules.KindFor(P.Story + 5), "Story")
		Equal(NoticeRules.KindFor(P.Story), "Story")
		Equal(NoticeRules.KindFor(P.Objective), "Objective")
		Equal(NoticeRules.KindFor(P.Level), "Progress")
		Equal(NoticeRules.KindFor(P.Star), "Progress")
		Equal(NoticeRules.KindFor(P.Progress), "Progress")
		Equal(NoticeRules.KindFor(P.Money), "Money")
		Equal(NoticeRules.KindFor(P.Info), "Info")
		Equal(NoticeRules.KindFor(0 / 0), "Info", "priorité absurde")
		Equal(NoticeRules.KindFor(nil), "Info")
	end)

	test("priorités : histoire > objectif > argent > info ; action au-dessus de tout", function()
		True(P.Story > P.Objective, "histoire > objectif")
		True(P.Objective > P.Level, "objectif > niveau")
		True(P.Progress > P.Money, "progrès > argent")
		True(P.Money > P.Info, "argent > info")
		True(P.Action > P.Story, "action > histoire")
	end)

	test("file : arrivés ensemble, l'histoire passe, puis l'objectif, puis l'argent", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Toast", "argent", { priority = P.Money, duration = 2 }), 0)
		NoticeRules.Push(q, spec("Toast", "objectif", { priority = P.Objective, duration = 2 }), 0)
		NoticeRules.Push(q, spec("Toast", "histoire", { priority = P.Story, duration = 2 }), 0)
		NoticeRules.Tick(q, 0)
		Equal(currentText(q, "Toast"), "histoire")
		NoticeRules.Tick(q, 2)
		Equal(currentText(q, "Toast"), "objectif")
		NoticeRules.Tick(q, 4)
		Equal(currentText(q, "Toast"), "argent")
	end)

	test("réponse immédiate : passe devant l'histoire, qui reprend avec son temps restant", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Toast", "histoire", { priority = P.Story, duration = 5, kind = "Story" }), 0)
		NoticeRules.Tick(q, 0)
		local result =
			NoticeRules.Push(q, spec("Toast", "Casiers construit !", { immediate = true, priority = P.Action }), 2)
		Equal(result, "Shown")
		Equal(currentText(q, "Toast"), "Casiers construit !")
		local now = 2 + (NoticeRules.Current(q, "Toast") :: Notice).duration
		NoticeRules.Tick(q, now)
		local resumed = NoticeRules.Current(q, "Toast") :: Notice
		Equal(resumed.text, "histoire", "l'histoire n'est jamais perdue")
		Near((resumed.endsAt :: number) - now, 3, 1e-9, "temps restant")
		Equal(resumed.kind, "Story", "famille gardée")
	end)

	test("famille : valeur inconnue ignorée ; doublon fusionné garde la dernière famille connue", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Toast", "x", { kind = "Nimporte" }), 0)
		NoticeRules.Tick(q, 0)
		Nil((NoticeRules.Current(q, "Toast") :: Notice).kind)
		local q2 = NoticeRules.New()
		NoticeRules.Push(q2, spec("Toast", "+6 skieurs !", { key = "Group", kind = "Info" }), 0)
		NoticeRules.Push(q2, spec("Toast", "+12 skieurs !", { key = "Group" }), 0)
		NoticeRules.Tick(q2, 0)
		local notice = NoticeRules.Current(q2, "Toast") :: Notice
		Equal(notice.count, 2)
		Equal(notice.text, "+12 skieurs !")
		Equal(notice.kind, "Info")
	end)

	-- ===== Emplacement « Voice » (Marcel) =====

	test("Marcel (Voice) et le message du haut (Toast) s'affichent en même temps, sans se gêner", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Toast", "Niveau 2 !", { priority = P.Level }), 0)
		NoticeRules.Push(q, spec("Voice", "Suis les empreintes bleues !", { priority = P.Story, kind = "Story" }), 0)
		local changes = NoticeRules.Tick(q, 0)
		Equal(#changes, 2)
		Equal(currentText(q, "Toast"), "Niveau 2 !")
		Equal(currentText(q, "Voice"), "Suis les empreintes bleues !")
		True(NoticeRules.Busy(q, "Voice"))
		True(not NoticeRules.Busy(q, "Card"))
	end)

	test("Voice : une réplique à la fois, la suivante attend la fin de la première", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Voice", "M1", { key = "Marcel:M1", kind = "Story" }), 0)
		NoticeRules.Push(q, spec("Voice", "M2", { key = "Marcel:M2", kind = "Story" }), 0)
		NoticeRules.Tick(q, 0)
		Equal(currentText(q, "Voice"), "M1")
		Equal(NoticeRules.Waiting(q, "Voice"), 1)
		NoticeRules.Tick(q, 4)
		Equal(currentText(q, "Voice"), "M2")
	end)

	test("Voice : gardée pendant une fenêtre, montrée ensuite ; abandonnée après 120 s d'attente", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Voice", "indice", { key = "Marcel:Summit", maxWait = 120 }), 0)
		NoticeRules.Tick(q, 0, { Voice = true })
		Nil(NoticeRules.Current(q, "Voice"), "fenêtre ouverte : rien")
		NoticeRules.Tick(q, 60, { Voice = true })
		Nil(NoticeRules.Current(q, "Voice"))
		NoticeRules.Tick(q, 61)
		Equal(currentText(q, "Voice"), "indice", "dite dès que l'écran est libre")
		local q2 = NoticeRules.New()
		NoticeRules.Push(q2, spec("Voice", "vieille", { maxWait = 120 }), 0)
		NoticeRules.Tick(q2, 121, { Voice = true })
		Equal(NoticeRules.Waiting(q2, "Voice"), 0, "périmée : abandonnée")
	end)

	test("Voice : fermée plus tôt (cinématique), la suivante attend le prochain Tick", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, spec("Voice", "A"), 0)
		NoticeRules.Push(q, spec("Voice", "B"), 0)
		NoticeRules.Tick(q, 0)
		local changes = NoticeRules.Dismiss(q, "Voice", 1)
		Equal(#changes, 1)
		Nil(NoticeRules.Current(q, "Voice"))
		NoticeRules.Tick(q, 1, { Voice = true })
		Nil(NoticeRules.Current(q, "Voice"), "cinématique : B attend")
		NoticeRules.Tick(q, 2)
		Equal(currentText(q, "Voice"), "B")
	end)

	-- ===== Carrousel : « déjà vu » =====

	test("« Onboarding » est un « déjà vu » accepté par le serveur (Config/Cinematics.SeenIds)", function()
		True(table.find(Cinematics.SeenIds, "Onboarding") ~= nil)
		True(CinematicRules.IsSeenId("Onboarding"))
		local set = CinematicRules.DecodeSeen(CinematicRules.EncodeSeen({ Arrival = 1, Onboarding = 1 })) -- horodatages (IsSeenValue, 5a5251c)
		True(set.Onboarding == true, "aller-retour de l'attribut CinematicsSeen")
	end)

	-- ===== Textes (si l'interface est présente) =====

	test("textes du carrousel : 4 cartes, 15 mots au plus, titres et boutons présents", function()
		local Strings = clientStrings()
		if Strings == nil then
			return -- place sans l'interface : rien à vérifier
		end
		local O = Strings.Onboarding
		Equal(#O.Cards, 4)
		for index, card in O.Cards do
			True(typeof(card.Title) == "string" and card.Title ~= "", `carte {index} : titre`)
			True(words(card.Text) <= 15, `carte {index} : {words(card.Text)} mots`)
			if card.TextNoSpeed then
				True(words(card.TextNoSpeed) <= 15, `carte {index} : texte sans vitesse`)
			end
			if card.WhereKey then
				True(typeof(O.Keys[card.WhereKey]) == "table", `carte {index} : touches de {card.WhereKey}`)
			end
		end
		for _, key in { "Next", "Previous", "Skip", "Go", "SkippedInfo" } do
			True(typeof(O[key]) == "string" and O[key] ~= "", key)
		end
		for _, kind in { "Story", "Objective", "Marcel" } do
			True(typeof(Strings.Messages.Titles[kind]) == "string", `titre {kind}`)
		end
		True(typeof(Strings.Settings.Rows.replayOnboarding) == "table", "ligne des Paramètres")
	end)

	test("répliques de Marcel : 140 caractères au plus (4 lignes de la carte)", function()
		local Strings = clientStrings()
		if Strings == nil then
			return
		end
		for id, line in Strings.Story.Marcel.Hint do
			local length = utf8.len(Strings.StoryText(line, "Joueur12345678901234")) or #line
			True(length <= 140, `{id} : {length} caractères`)
		end
		True(utf8.len(Strings.Onboarding.SkippedInfo) :: number <= 140)
	end)
end
