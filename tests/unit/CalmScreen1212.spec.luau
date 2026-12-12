--!strict
-- CalmScreen1212.spec : test PS5 du créateur (2026-12-12 midi, « trop de choses à l'écran ») : 1. casiers visibles seulement de près (UI/CloseLabelRules) ; 2. une seule bulle de visiteur à la fois, au moins 8 s entre deux, aucune pendant une réplique ou un écran grisé (UI/NpcBubbleRules). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")

local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local function clientModule(name: string): any
	-- ServerStorage.ClientUI (test.project.json), sinon StarterPlayerScripts.Client.UI (place servi par default.project.json).
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(
			`[CalmScreen1212.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local Close = clientModule("CloseLabelRules")
	local Bubble = clientModule("NpcBubbleRules")
	if Close == nil or Bubble == nil then
		return
	end

	-- ===== 1. Casiers : de près seulement =====

	test("casiers : étiquette à 12 studs, cachée au-delà et sans personnage", function()
		Equal(Close.Studs, 12, "portée d'environ 12 studs")
		True(Close.Shown("SkiLockers", 5), "juste devant")
		True(Close.Shown("SkiLockers", 12), "à la limite")
		True(not Close.Shown("SkiLockers", 12.5), "un pas plus loin : caché")
		True(not Close.Shown("SkiLockers", 90), "de loin : caché")
		True(not Close.Shown("SkiLockers", nil), "pas de personnage : caché")
		True(not Close.Shown("SkiLockers", 0 / 0), "distance invalide : caché")
	end)

	test("casiers : les autres objets gardent leur portée", function()
		True(Close.Shown("Cafe", 90), "buvette vue de loin")
		True(Close.Shown("Star", 300), "icône par défaut")
		True(Close.Shown(nil, 300), "genre inconnu")
		True(not Close.IsClose("PhotoSpot"), "point photo non concerné")
	end)

	-- ===== 2. Bulles des visiteurs =====

	local function c(id: number, distance: number, reply: boolean?): any
		return { id = id, distance = distance, reply = reply }
	end

	test("bulles : une seule à la fois, la plus proche", function()
		local s = Bubble.NewState()
		Equal(Bubble.Step(s, 0, true, { c(1, 50), c(2, 20), c(3, 80) }), 2, "la plus proche")
		Equal(Bubble.Step(s, 1, true, { c(1, 5), c(2, 20), c(3, 80) }), 2, "gardée même si un autre passe plus près")
	end)

	test("bulles : au moins 8 s sans bulle entre deux", function()
		local s = Bubble.NewState()
		local all = { c(1, 10), c(2, 20) }
		Equal(Bubble.Step(s, 0, true, all), 1, "1re bulle")
		Equal(Bubble.Step(s, Bubble.ShowSeconds - 0.01, true, all), 1, "encore à l'écran")
		local endAt = Bubble.ShowSeconds
		Nil(Bubble.Step(s, endAt, true, all), "fin de la bulle")
		Nil(Bubble.Step(s, endAt + Bubble.Gap - 0.01, true, all), "pause : rien")
		Equal(Bubble.Step(s, endAt + Bubble.Gap, true, all), 2, "après 8 s : un AUTRE visiteur d'abord")
		True(Bubble.Gap >= 8, "écart demandé : 8 s au moins")
	end)

	test("bulles : le visiteur qui perd sa bulle la ferme, la pause repart", function()
		local s = Bubble.NewState()
		Equal(Bubble.Step(s, 0, true, { c(1, 10) }), 1)
		Nil(Bubble.Step(s, 1, true, { c(2, 10) }), "le 1 n'a plus de bulle : rien tout de suite")
		Nil(Bubble.Step(s, 8.9, true, { c(2, 10) }), "pause depuis la fin (1 s)")
		Equal(Bubble.Step(s, 9, true, { c(2, 10) }), 2, "8 s après la fin")
	end)

	test("bulles : rien pendant une réplique ou un écran grisé", function()
		local s = Bubble.NewState()
		Nil(Bubble.Step(s, 0, false, { c(1, 10) }), "réplique de Marcel à l'écran")
		Equal(Bubble.Step(s, 0.1, true, { c(1, 10) }), 1, "aucune bulle avant : la règle ne retient rien")
		Nil(Bubble.Step(s, 1, false, { c(1, 10) }), "écran grisé : la bulle s'efface")
		Nil(Bubble.Step(s, 2, true, { c(1, 10) }), "puis la pause de 8 s")
		Equal(Bubble.Step(s, 9, true, { c(1, 10) }), 1, "seul visiteur : il peut revenir")
		Nil(Bubble.Step(Bubble.NewState(), 0, false, { c(1, 10, true) }), "même une réplique de visiteur attend")
	end)

	test("bulles : la réplique d'un visiteur touché passe avant la pause, toujours seule", function()
		local s = Bubble.NewState()
		Equal(Bubble.Step(s, 0, true, { c(1, 10) }), 1)
		Equal(Bubble.Step(s, 1, true, { c(1, 10), c(2, 30, true) }), 2, "la réplique prend la place unique")
		Nil(Bubble.Step(s, 2, true, { c(1, 10) }), "réplique finie : pause")
		Equal(Bubble.Step(s, 3, true, { c(1, 10), c(3, 40, true) }), 3, "réplique pendant la pause : montrée")
	end)

	test("bulles : trop loin, rien", function()
		local s = Bubble.NewState()
		Nil(Bubble.Step(s, 0, true, { c(1, Bubble.MaxStuds + 1) }), "hors de portée du BillboardGui")
		Nil(Bubble.Step(s, 0, true, {}), "aucun candidat")
	end)
end
