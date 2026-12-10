--!strict
-- OneCue.spec : 2e essai du créateur en partie neuve (2026-12-10) : UI/OneCueRules (bandeau à jour dès l'achat, même consigne que Marcel, Marcel puis message, message sous les bandeaux), UI/TextCaps (plafonds jamais sous leur base, planchers des textes fixes), BootConfig (boutons de l'avertissement ≥ texte), Strings.Spotlight (« Passer l'aide »). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Spécifications : docs/ui/PRISE_EN_MAIN_ULTRA.md §2.5, docs/ui/DEMARRAGE.md §3.
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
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
		warn(`[OneCue.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local R = clientModule("OneCueRules")
	local Caps = clientModule("TextCaps")
	local Config = clientModule("BootConfig")
	local Strings = clientModule("Strings")
	if R == nil or Caps == nil or Config == nil or Strings == nil then
		return
	end

	test("PadsVisible : plaques sorties = achetées", function()
		Equal(#R.VisibleIds("Cabin,Poster"), 2)
		Equal(#R.VisibleIds(""), 0)
		Equal(#R.VisibleIds(nil), 0, "attribut absent : rien")
		Equal(#R.VisibleIds(",Poster"), 1, "voie vide ignorée")
		local removed = R.RemovedPads("Cabin,Poster", "Ticket,Poster")
		Equal(#removed, 1)
		Equal(removed[1], "Cabin", "la cabane achetée sort de la liste")
		Equal(#R.RemovedPads("Cabin,Poster", "Cabin,Poster"), 0, "rien ne change : rien d'acheté")
		Equal(#R.RemovedPads("", "Cabin"), 0, "apparition : rien d'acheté")
	end)

	test("plaque achetée : plus jamais la consigne pendant la fenêtre", function()
		local bought = { Cabin = 100 }
		True(R.IsBought(bought, "Cabin", 100, 15), "à l'instant de l'achat")
		True(R.IsBought(bought, "Cabin", 114.9, 15))
		True(not R.IsBought(bought, "Cabin", 115, 15), "fenêtre passée : redevient visible")
		True(not R.IsBought(bought, "Poster", 100, 15), "autre plaque : non")
		True(not R.IsBought(bought, "Cabin", 99, 15), "horloge en arrière : non")
	end)

	test("même consigne que Marcel : « au comptoir » = bandeau « Encaisser »", function()
		for _, id in { "M5", "M6", "M7", "M8" } do
			True(R.CounterLine(id), `{id} envoie au guichet`)
		end
		for _, id in { "M1", "M2", "M3", "M4", "M10", "Summit", "" } do
			True(not R.CounterLine(id), `{id} n'envoie pas au guichet`)
		end
		True(not R.CounterLine(nil))
		True(R.CounterFirst("Counter", true, false, true), "Marcel dit comptoir : le guichet passe devant la plaque")
		True(not R.CounterFirst("Counter", false, true, false), "personne n'attend : pas de guichet")
		True(not R.CounterFirst(nil, true, true, true), "sans Marcel, une plaque abordable passe devant")
		True(R.CounterFirst(nil, true, true, false), "sans Marcel, rien d'abordable et attente longue : guichet")
		True(not R.CounterFirst(nil, true, false, false), "attente courte : pas encore")
	end)

	test("file : Marcel puis message, jamais ensemble", function()
		local first = R.FirstPass({}, false)
		True(first.Toast == true, "1re passe : le message attend")
		True(first.Voice ~= true, "1re passe : Marcel peut parler")
		local busy = R.FirstPass({}, true)
		True(busy.Voice == true, "un message ordinaire à l'écran : Marcel attend")
		local second = R.SecondPass({}, true)
		True(second.Toast == true, "Marcel à l'écran : le message attend")
		True(second.Voice == true, "2e passe : Marcel déjà traité")
		local free = R.SecondPass({}, false)
		True(free.Toast ~= true, "Marcel silencieux : le message passe")
		local gated = R.FirstPass({ Voice = true }, false)
		True(gated.Voice == true, "garde existante (cinématique) gardée")
		local gatedToast = R.SecondPass({ Toast = true }, false)
		True(gatedToast.Toast == true, "garde existante (fenêtre) gardée")
	end)

	test("message sous les bandeaux du haut", function()
		Equal(R.ClearTop(148, {}, 18), 148, "aucun bandeau : place habituelle")
		Equal(R.ClearTop(148, { 140 }, 18), 158, "bandeau plus bas : dessous avec l'écart")
		Equal(R.ClearTop(200, { 140 }, 18), 200, "déjà dessous : inchangé")
		Equal(R.ClearTop(100, { 120, 160, 0 / 0 }, 10), 170, "le plus bas compte, valeur absurde ignorée")
	end)

	test("TextCaps : plafonds jamais sous leur base, planchers des textes fixes", function()
		Equal(Caps.CapFactor(0.62), 1, "fenêtre 1734 × 507 : le plafond ne rétrécit plus")
		Equal(Caps.CapFactor(1.5), 1.5, "télé 1080p : × 1,5")
		Equal(Caps.CapFactor(0 / 0), 1)
		Equal(Caps.FloorSize(24, 18, 1.5), 24, "télé : la base suffit")
		Equal(Caps.FloorSize(24, 18, 0.5), 36, "téléphone : 36 de référence = 18 px écran")
		Equal(Caps.FloorSize(24, 18, 0.625), 29, "fenêtre basse : 29 × 0,625 ≥ 18")
		Equal(Caps.FloorSize(24, 0, 0.5), 24, "sans plancher : la base")
		Equal(Caps.FloorSize(24, 18, 0), 24, "échelle absurde : la base")
	end)

	test("avertissement : boutons jamais plus petits que le texte", function()
		local sizes, floors = Config.TextSizes, Config.TextFloors
		True(sizes.WarningButton >= sizes.WarningBody, "plafond du bouton ≥ texte (référence)")
		True(floors.WarningButton >= floors.WarningBody, "plancher du bouton ≥ texte (écran)")
		True(sizes.WarningTitle >= 1.4 * sizes.WarningBody, "titre ≥ 1,4 × texte")
		for _, scale in { 0.47, 0.62, 1, 1.5, 2 } do
			local body = Caps.FloorSize(sizes.WarningBody, floors.WarningBody, scale) * scale
			local button = math.max(sizes.WarningButton * Caps.CapFactor(scale), floors.WarningButton)
			True(button >= body - 0.5, `échelle {scale} : bouton {button} ≥ texte {body}`)
		end
		True(floors.WarningBody >= 18, "texte ≥ 18 px écran (règle PC de game-ui-design)")
	end)

	test("« Passer l'aide » dit ce qu'il passe", function()
		local S = Strings.Spotlight
		True(string.find(S.Skip, "aide", 1, true) ~= nil, S.Skip)
		True(string.find(S.SkipKeyboard, "aide", 1, true) ~= nil, S.SkipKeyboard)
		True(string.find(S.SkipKeyboard, "Retour arrière", 1, true) ~= nil, "touche du clavier écrite")
		True((utf8.len(S.SkipKeyboard) or 0) <= 32, "tient dans le bouton (330 px à 22 px)")
		True(S.English.Skip ~= "" and S.English.SkipKeyboard ~= "", "anglais présent")
	end)
end
