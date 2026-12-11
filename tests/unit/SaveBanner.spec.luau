--!strict
-- SaveBanner.spec : bandeau « Sauvegarde en attente » (UI/SaveBannerRules, UI/Strings.SaveBanner ; relecture QA SAV-02) : états d'après l'attribut SavePending (true, false, absent, valeur étrange), retour « Sauvegardé » puis départ, place dans la rangée du haut (complet, compact, sous la bande), largeur selon les textes (une ligne chacun), jamais sur Paramètres ni sur l'argent, textes bornés. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-11, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function uiFolder(): Instance?
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	if mapped then
		return mapped
	end
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	return if client then client:FindFirstChild("UI") else nil
end

local function clientModule(name: string): any
	local folder = uiFolder()
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[SaveBanner.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = clientModule("SaveBannerRules")
	local Strings = clientModule("Strings")
	if R == nil or Strings == nil then
		return
	end

	test("SaveBanner : attribut absent ou false à l'arrivée : rien", function()
		Equal(R.Next("Hidden", nil), "Hidden")
		Equal(R.Next("Hidden", false), "Hidden")
	end)

	test("SaveBanner : true = en attente, quel que soit l'état", function()
		Equal(R.Next("Hidden", true), "Pending")
		Equal(R.Next("Pending", true), "Pending")
		Equal(R.Next("Saved", true), "Pending")
	end)

	test("SaveBanner : en attente puis false ou absent = Sauvegardé", function()
		Equal(R.Next("Pending", false), "Saved")
		Equal(R.Next("Pending", nil), "Saved")
		Equal(R.Next("Saved", false), "Saved")
	end)

	test("SaveBanner : seule la valeur true compte (valeur étrange = pas en attente)", function()
		Equal(R.Next("Hidden", 1), "Hidden")
		Equal(R.Next("Hidden", "true"), "Hidden")
		Equal(R.Next("Pending", 1), "Saved")
	end)

	test("SaveBanner : fin du Sauvegardé = départ, sauf retour en attente", function()
		Equal(R.AfterSaved("Saved"), "Hidden")
		Equal(R.AfterSaved("Pending"), "Pending")
		Equal(R.AfterSaved("Hidden"), "Hidden")
		True(R.SavedSeconds >= 1.5 and R.SavedSeconds <= 4, "Sauvegardé court")
	end)

	test("SaveBanner : rangée large = bandeau complet entre Paramètres et l'argent", function()
		-- Télé 1080p (référence 1280 × 720) : Paramètres jusqu'à 150, argent à partir de 480.
		local p = R.Place({ left = 150, right = 480, top = 36 }, 130, 1280)
		Equal(p.mode, "Full")
		Equal(p.w, R.FullWidth)
		Equal(p.y, 36)
		True(p.x >= 150 + R.Gap, "pas sur Paramètres")
		True(p.x + p.w <= 480 - R.Gap, "pas sur l'argent")
	end)

	test("SaveBanner : rangée moyenne = titre seul, toujours entre les deux", function()
		local p = R.Place({ left = 300, right = 540, top = 4 }, 90, 1457)
		Equal(p.mode, "Compact")
		Equal(p.w, R.CompactWidth)
		Equal(p.h, R.CompactHeight)
		True(p.x >= 300 + R.Gap and p.x + p.w <= 540 - R.Gap, "entre Paramètres et l'argent")
	end)

	test("SaveBanner : rangée trop étroite ou inconnue = sous la bande du haut, centré", function()
		local p = R.Place({ left = 400, right = 520, top = 4 }, 110, 1280)
		Equal(p.mode, "Below")
		Equal(p.y, 110 + R.Gap)
		Equal(p.x, (1280 - R.FullWidth) / 2)
		local q = R.Place(nil, nil, 1280)
		Equal(q.mode, "Below")
		Equal(q.y, R.DefaultTop)
	end)

	test("SaveBanner : mesures absurdes = repli sous la bande", function()
		local p = R.Place({ left = 0 / 0, right = 480, top = 36 }, 0 / 0, 0)
		Equal(p.mode, "Below")
		Equal(p.y, R.DefaultTop)
		Equal(p.x, (1280 - R.FullWidth) / 2)
		local q = R.Place({ left = 150, right = math.huge, top = 36 }, 100, 1280)
		Equal(q.mode, "Below")
	end)

	test("SaveBanner : largeur selon les textes, une ligne chacun (Play du 2026-12-11, détail coupé)", function()
		local S = Strings.SaveBanner
		local title = math.max(utf8.len(S.Pending) or 0, utf8.len(S.Saved) or 0)
		local detail = utf8.len(S.PendingDetail) or 0
		-- Fenêtre de la capture (1734 × 584) : échelle 0,81 ; le plancher de 14 px écran grossit le texte en référence.
		local small = R.Sizes(0.81, title, detail)
		local size = R.TextSize(R.DetailSize, 0.81)
		True(size >= 14 / 0.81 - 1e-6, "plancher de lisibilité appliqué")
		True(small.full >= R.FullChrome + detail * R.DetailEm * size, "le détail tient sur une ligne")
		True(small.full >= R.FullChrome + title * R.TitleEm * R.TextSize(R.TitleSize, 0.81), "le titre aussi")
		-- Télé 1080p (échelle 1,5) : taille visée, bandeau moins large qu'en petite fenêtre, jamais sous le minimum.
		local tv = R.Sizes(1.5, title, detail)
		Equal(R.TextSize(R.DetailSize, 1.5), R.DetailSize)
		True(tv.full <= small.full and tv.full >= R.FullWidth, "télé : largeur bornée")
		True(tv.compact >= R.CompactWidth and tv.compact <= tv.full, "titre seul plus étroit")
		-- Mesures absurdes : minimums.
		local odd = R.Sizes(0 / 0, -3, 0 / 0)
		Equal(odd.full, R.FullWidth)
		Equal(odd.compact, R.CompactWidth)
	end)

	test("SaveBanner : la place suit la largeur des textes, jamais plus large que l'écran", function()
		local sizes = { full = 330, compact = 230 }
		local p = R.Place({ left = 150, right = 520, top = 36 }, 130, 1280, sizes)
		Equal(p.mode, "Full")
		Equal(p.w, 330)
		True(p.x >= 150 + R.Gap and p.x + p.w <= 520 - R.Gap, "entre Paramètres et l'argent")
		local q = R.Place({ left = 150, right = 480, top = 36 }, 130, 1280, sizes)
		Equal(q.mode, "Compact")
		Equal(q.w, 230)
		local narrow = R.Place(nil, 100, 300, { full = 600, compact = 400 })
		Equal(narrow.mode, "Below")
		True(narrow.w <= 300 - 2 * R.Gap or narrow.w == R.CompactWidth, "pas plus large que l'écran")
	end)

	test("SaveBanner : textes présents et courts (bandeau compact, 2 lignes au plus)", function()
		local S = Strings.SaveBanner
		True(typeof(S) == "table", "Strings.SaveBanner")
		for key, limit in { Pending = 22, PendingDetail = 34, Saved = 14 } do
			local text = S[key]
			True(typeof(text) == "string" and text ~= "", `texte {key}`)
			True((utf8.len(text) or #text) <= limit, `{key} ≤ {limit} caractères`)
		end
	end)
end
