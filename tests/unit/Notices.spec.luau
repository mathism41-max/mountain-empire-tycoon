--!strict
-- Notices.spec : tests de la file PURE des messages à l'écran (Utilities/NoticeRules) : une carte et un message au plus, priorités, ordre d'arrivée, fusion des doublons, retours immédiats jamais retardés (message ordinaire repoussé puis repris), gardes, abandon des informations périmées, file bornée, fermeture, place du message sous la carte ; et le point d'accroche du siège du vieux télésiège (HeritageModels.HangingChairPivot). Propriétaire : lead-luau-developer.
-- Références : docs/TechnicalArchitecture.md (file des messages, 2026-12-07) ; docs/narrative/CINEMATIQUE_OUVERTURE_V2.md
-- v2.2 §8 E2.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Heritage = require(ReplicatedStorage.Shared.Config.Heritage)
local HeritageModels = require(ReplicatedStorage.Shared.Utilities.HeritageModels)
local NoticeRules = require(ReplicatedStorage.Shared.Utilities.NoticeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

type Notice = NoticeRules.Notice

local function toast(text: string, extra: { [string]: any }?): NoticeRules.Spec
	local spec: { [string]: any } = { slot = "Toast", text = text }
	for key, value in extra or {} do
		spec[key] = value
	end
	return spec :: any
end

local function card(key: string, extra: { [string]: any }?): NoticeRules.Spec
	local spec: { [string]: any } = { slot = "Card", key = key, text = key }
	for key_, value in extra or {} do
		spec[key_] = value
	end
	return spec :: any
end

local function currentText(queue: NoticeRules.Queue, slot: NoticeRules.Slot): string?
	local notice = NoticeRules.Current(queue, slot)
	return if notice then notice.text else nil
end

return function(test: TestKit.TestFn)
	test("un seul message à la fois : le 2e attend la fin du 1er", function()
		local q = NoticeRules.New()
		Equal(NoticeRules.Push(q, toast("A", { duration = 2 }), 0), "Queued")
		Equal(NoticeRules.Push(q, toast("B", { duration = 2 }), 0), "Queued")
		Nil(NoticeRules.Current(q, "Toast"), "rien avant le premier Tick")
		local changes = NoticeRules.Tick(q, 0)
		Equal(#changes, 1)
		Equal(currentText(q, "Toast"), "A")
		Equal(NoticeRules.Waiting(q, "Toast"), 1)
		Equal(#NoticeRules.Tick(q, 1.9), 0, "A encore à l'écran")
		changes = NoticeRules.Tick(q, 2)
		Equal(#changes, 1)
		Equal((changes[1].hidden :: Notice).text, "A")
		Equal((changes[1].shown :: Notice).text, "B")
		NoticeRules.Tick(q, 4)
		Nil(NoticeRules.Current(q, "Toast"))
		True(not NoticeRules.Busy(q), "file vide")
	end)

	test("priorité d'abord, puis ordre d'arrivée", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, toast("info 1", { priority = 10 }), 0)
		NoticeRules.Push(q, toast("info 2", { priority = 10 }), 0.1)
		NoticeRules.Push(q, toast("Niveau 4 !", { priority = 30 }), 0.2)
		local order = {}
		local t = 0.2
		for _ = 1, 3 do
			NoticeRules.Tick(q, t)
			table.insert(order, currentText(q, "Toast") or "?")
			t += 3
		end
		Equal(table.concat(order, " | "), "Niveau 4 ! | info 1 | info 2")
	end)

	test("une carte et un message en même temps, jamais deux cartes", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, card("Find:Ch01M1", { duration = 7 }), 0)
		NoticeRules.Push(q, card("Chapter:2", { duration = 4 }), 0)
		NoticeRules.Push(q, toast("Niveau 4 ! +3 ❄"), 0)
		local changes = NoticeRules.Tick(q, 0)
		Equal(#changes, 2, "une carte et un message")
		Equal(currentText(q, "Card"), "Find:Ch01M1")
		Equal(currentText(q, "Toast"), "Niveau 4 ! +3 ❄")
		Equal(NoticeRules.Waiting(q, "Card"), 1)
		NoticeRules.Tick(q, 6.9)
		Equal(currentText(q, "Card"), "Find:Ch01M1", "la trouvaille garde ses 7 s")
		NoticeRules.Tick(q, 7)
		Equal(currentText(q, "Card"), "Chapter:2")
	end)

	test("doublons : fusion en attente, minuteur relancé à l'écran", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, toast("Premier"), 0)
		NoticeRules.Tick(q, 0)
		Equal(NoticeRules.Push(q, toast("Groupe de 2", { key = "Group" }), 0.5), "Queued")
		Equal(NoticeRules.Push(q, toast("Groupe de 3", { key = "Group" }), 0.6), "Merged")
		Equal(NoticeRules.Waiting(q, "Toast"), 1, "un seul « Groupe » en file")
		NoticeRules.Tick(q, 2.5)
		local shown = NoticeRules.Current(q, "Toast") :: Notice
		Equal(shown.text, "Groupe de 3", "le texte le plus récent")
		Equal(shown.count, 2)
		-- Même clé déjà affichée : rien de neuf en file, le minuteur repart.
		local result, changes = NoticeRules.Push(q, toast("Groupe de 4", { key = "Group", duration = 2.5 }), 4)
		Equal(result, "Refreshed")
		Equal(#changes, 1)
		True(changes[1].refreshed == true)
		Equal(NoticeRules.Waiting(q, "Toast"), 0)
		Near(shown.endsAt :: number, 6.5, 1e-9)
		Equal(shown.text, "Groupe de 4")
		NoticeRules.Tick(q, 5.5)
		Equal(currentText(q, "Toast"), "Groupe de 4", "toujours là après la fin d'origine (5 s)")
	end)

	test("fusion propre (niveaux enchaînés : dernier niveau, points cumulés)", function()
		local q = NoticeRules.New()
		local function levelUp(level: number, points: number): NoticeRules.Spec
			return toast(`Niveau {level} ! +{points} ❄`, {
				key = "LevelUp",
				priority = 30,
				data = { level = level, points = points },
				merge = function(old: Notice, incoming: Notice)
					local a, b = old.data, incoming.data
					local level_ = math.max(a.level, b.level)
					local points_ = a.points + b.points
					old.data = { level = level_, points = points_ }
					old.text = `Niveau {level_} ! +{points_} ❄`
				end,
			})
		end
		NoticeRules.Push(q, toast("Casiers construit !", { duration = 2 }), 0)
		NoticeRules.Tick(q, 0)
		NoticeRules.Push(q, levelUp(4, 3), 0.1)
		NoticeRules.Push(q, levelUp(5, 1), 0.2)
		NoticeRules.Tick(q, 2.5)
		Equal(currentText(q, "Toast"), "Niveau 5 ! +4 ❄")
	end)

	test("retour immédiat : jamais retardé, l'ordinaire est repoussé puis repris", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, toast("Niveau 4 !", { priority = 30, duration = 3 }), 0)
		NoticeRules.Tick(q, 0)
		local result, changes = NoticeRules.Push(q, toast("Casiers construit !", { immediate = true, duration = 2 }), 1)
		Equal(result, "Shown", "affiché dans Push, sans attendre un Tick")
		Equal(#changes, 1)
		Equal((changes[1].hidden :: Notice).text, "Niveau 4 !")
		Equal((changes[1].shown :: Notice).text, "Casiers construit !")
		Equal(currentText(q, "Toast"), "Casiers construit !")
		Equal(NoticeRules.Waiting(q, "Toast"), 1, "le niveau attend son tour")
		-- Même une garde fermée ne retarde pas un retour immédiat.
		local q2 = NoticeRules.New()
		Equal(NoticeRules.Push(q2, toast("Trop cher", { immediate = true }), 0), "Shown")
		NoticeRules.Tick(q2, 0.1, { Toast = true })
		Equal(currentText(q2, "Toast"), "Trop cher")
		-- Reprise : le niveau revient avec son temps restant (2 s).
		NoticeRules.Tick(q, 3.5)
		local resumed = NoticeRules.Current(q, "Toast") :: Notice
		Equal(resumed.text, "Niveau 4 !")
		Near(resumed.endsAt :: number, 5.5, 1e-9)
	end)

	test("retour immédiat : temps restant minimal et remplacement entre immédiats", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, toast("Info", { duration = 2.5 }), 0)
		NoticeRules.Tick(q, 0)
		NoticeRules.Push(q, toast("A construit !", { immediate = true }), 2.4)
		NoticeRules.Push(q, toast("B construit !", { immediate = true }), 2.6)
		Equal(currentText(q, "Toast"), "B construit !", "le plus récent remplace l'autre retour immédiat")
		Equal(NoticeRules.Waiting(q, "Toast"), 1, "seul « Info » attend (A n'est pas remis en file)")
		NoticeRules.Tick(q, 2.6 + 2.5)
		local resumed = NoticeRules.Current(q, "Toast") :: Notice
		Equal(resumed.text, "Info")
		Near((resumed.endsAt :: number) - (resumed.shownAt :: number), NoticeRules.Defaults.MinResume, 1e-9)
	end)

	test("gardes : la carte attend la fin de la cinématique ; ce qui est affiché finit son temps", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, card("Find:Ch01M2", { duration = 7 }), 0)
		Equal(#NoticeRules.Tick(q, 0, { Card = true }), 0)
		Nil(NoticeRules.Current(q, "Card"))
		NoticeRules.Tick(q, 30, { Card = true })
		Equal(NoticeRules.Waiting(q, "Card"), 1, "une trouvaille n'est jamais abandonnée (maxWait nil)")
		NoticeRules.Tick(q, 31)
		Equal(currentText(q, "Card"), "Find:Ch01M2")
		NoticeRules.Tick(q, 32, { Card = true })
		Equal(currentText(q, "Card"), "Find:Ch01M2", "déjà affichée : elle reste")
	end)

	test("informations périmées abandonnées (maxWait)", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, toast("Arrivées : 2,0 / min", { key = "Arrivals", maxWait = 6 }), 0)
		NoticeRules.Push(q, toast("Étoile !", { priority = 25 }), 0)
		NoticeRules.Tick(q, 7, { Toast = true })
		Equal(NoticeRules.Waiting(q, "Toast"), 1, "l'arrivée de 7 s est périmée")
		NoticeRules.Tick(q, 8)
		Equal(currentText(q, "Toast"), "Étoile !")
	end)

	test("file bornée : le moins prioritaire (le plus ancien) est abandonné", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, toast("i1", { priority = 10 }), 0)
		NoticeRules.Push(q, toast("i2", { priority = 10 }), 0)
		NoticeRules.Push(q, toast("p1", { priority = 20 }), 0)
		NoticeRules.Push(q, toast("p2", { priority = 20 }), 0)
		Equal(NoticeRules.Push(q, toast("p3", { priority = 20 }), 0), "Queued")
		Equal(NoticeRules.Waiting(q, "Toast"), NoticeRules.Defaults.MaxQueued)
		Equal(NoticeRules.Push(q, toast("i3", { priority = 5 }), 0), "Dropped", "le nouveau est le moins prioritaire")
		local order = {}
		local t = 0
		for _ = 1, 4 do
			NoticeRules.Tick(q, t)
			table.insert(order, currentText(q, "Toast") or "?")
			t += 3
		end
		Equal(table.concat(order, ","), "p1,p2,p3,i2")
	end)

	test("fermer la carte plus tôt (clic) ; la suivante attend le Tick", function()
		local q = NoticeRules.New()
		NoticeRules.Push(q, card("Find:Ch01M3"), 0)
		NoticeRules.Push(q, card("Chapter:2"), 0)
		NoticeRules.Tick(q, 0)
		Equal(#NoticeRules.Dismiss(q, "Card", 1, "Chapter:2"), 0, "autre clé : rien")
		local changes = NoticeRules.Dismiss(q, "Card", 1, "Find:Ch01M3")
		Equal(#changes, 1)
		Nil(NoticeRules.Current(q, "Card"))
		NoticeRules.Tick(q, 1)
		Equal(currentText(q, "Card"), "Chapter:2")
		True(NoticeRules.Busy(q, "Card"))
		True(not NoticeRules.Busy(q, "Toast"))
	end)

	test("entrées absurdes : défauts sûrs", function()
		local q = NoticeRules.New()
		Equal(NoticeRules.Push(q, { slot = "Ailleurs" } :: any, 0), "Dropped")
		Equal(NoticeRules.Push(q, toast("x"), 0 / 0), "Dropped")
		NoticeRules.Push(q, toast("nan", { duration = 0 / 0, priority = math.huge, maxWait = -1 }), 0)
		NoticeRules.Tick(q, 0)
		local notice = NoticeRules.Current(q, "Toast") :: Notice
		Equal(notice.duration, NoticeRules.Defaults.DefaultDuration.Toast)
		Equal(notice.priority, 0)
		Nil(notice.maxWait)
		NoticeRules.Push(q, card("long", { duration = 1e6 }), 0)
		NoticeRules.Tick(q, 0)
		Equal((NoticeRules.Current(q, "Card") :: Notice).duration, NoticeRules.Defaults.MaxDuration)
		Equal(#NoticeRules.Tick(q, 0 / 0), 0)
	end)

	test("le message se place sous la carte visible", function()
		Equal(NoticeRules.ToastTop(148, nil), 148, "sans carte : place habituelle")
		Equal(NoticeRules.ToastTop(148, 100, 12), 148, "carte plus haute que le message : rien ne bouge")
		Equal(NoticeRules.ToastTop(148, 300, 12), 312)
		Equal(NoticeRules.ToastTop(148, 300), 312, "écart par défaut 12")
		Equal(NoticeRules.ToastTop(148, 0 / 0), 148)
	end)

	test("vieux télésiège : siège pendu au câble de sa 2e portée, côté +X (E2)", function()
		local spec = Heritage.Specs.OldChairlift
		local pivot, topA, topB = HeritageModels.HangingChairPivot()
		True(pivot ~= nil and topA ~= nil and topB ~= nil, "point d'accroche calculé")
		local p = (pivot :: CFrame).Position
		local a, b = topA :: Vector3, topB :: Vector3
		Near(p.X, spec.size.X / 2 - 0.6, 1e-6, "câble côté +X")
		Near(a.X, p.X, 1e-6)
		Near(b.X, p.X, 1e-6)
		True(p.Z > a.Z and p.Z < b.Z, "entre deux pylônes")
		Near(p.Z, (a.Z + b.Z) / 2, 1e-6, "au milieu de la portée")
		Near(p.Y, (a.Y + b.Y) / 2, 1e-6, "sur le câble")
		Near(a.Y, spec.height - 1.2, 0.2, "sommet du pylône (sol plat, pylône penché ou non)")
		Near(b.Y, spec.height - 1.2, 0.2)
		Near((pivot :: CFrame).LookVector:Dot(Vector3.zAxis), 1, 1e-6, "face le long du câble")
		-- Le modèle greybox porte le siège dans « HangingChair », pivot (ChairPivot) au même point.
		local model = HeritageModels.Create("OldChairlift", false) :: Model
		local chair = model:FindFirstChild(HeritageModels.HangingChairName) :: Model
		True(chair ~= nil and chair:IsA("Model"), "sous-modèle HangingChair")
		local anchor = chair:FindFirstChild(HeritageModels.ChairPivotName) :: BasePart
		True(anchor ~= nil and anchor:IsA("BasePart"), "pièce ChairPivot")
		True((anchor.Position - p).Magnitude < 1e-3, "ChairPivot sur le point d'accroche")
		True(chair.PrimaryPart == anchor, "PrimaryPart = ChairPivot (le pivot suit le modèle)")
		local below = 0
		for _, part in chair:GetDescendants() do
			if part:IsA("BasePart") and part ~= anchor then
				True(part.Position.Y < p.Y, `{part.Name} pend sous le câble`)
				True(not part.CanCollide and not part.CanQuery and not part.CanTouch, `{part.Name} inerte`)
				below += 1
			end
		end
		True(below >= 1, "au moins une pièce de siège")
		-- Hauteur réelle du sol : le point suit les sommets des pylônes de la portée.
		local raised = HeritageModels.HangingChairPivot(function(_x: number, _z: number): number
			return 5
		end) :: CFrame
		Near(raised.Position.Y, p.Y + 5, 1e-6, "sol relevé de 5 : point relevé de 5")
		Near(raised.Position.Z, p.Z, 1e-6)
		model:Destroy()
	end)
end
