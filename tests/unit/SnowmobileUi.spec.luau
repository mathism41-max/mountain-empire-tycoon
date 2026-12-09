--!strict
-- SnowmobileUi.spec : interface de la motoneige (DEC-097 points 12, 14 et 27 ; relecture QA m6 ; docs/ui/MOTONEIGE_UI.md) : UI/SnowmobileUiRules (quel écran montrer, vitesse en km/h, aides de touches) et textes Strings.Snowmobile (mêmes clés que le repli de Controllers/SnowmobileController). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

local function clientModule(name: string): any
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	local folder: Instance? = mapped
	if folder == nil then
		local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[SnowmobileUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Clés lues par Controllers/SnowmobileController (FALLBACK) : elles doivent toutes exister dans Strings.Snowmobile.
local CONTROLLER_KEYS = {
	"Refused",
	"Locked",
	"Busy",
	"OutOfZone",
	"Overlap",
	"Full",
	"TooFar",
	"NotOwner",
	"Unavailable",
	"Driver",
	"Race",
}

return function(test: TestKit.TestFn)
	test("écran choisi : balade d'abord, « Monter derrière » si une place est proposée", function()
		local Rules = clientModule("SnowmobileUiRules")
		if Rules == nil then
			return
		end
		Equal(Rules.Mode(nil, false), "None")
		Equal(Rules.Mode({ state = "", boardTarget = 0 }, false), "None", "rien à proposer")
		Equal(Rules.Mode({ state = "", boardTarget = 12345 }, false), "Board", "place libre tout près")
		Equal(Rules.Mode({ state = "", boardTarget = 12345 }, true), "None", "fenêtre ouverte : pas d'invite")
		Equal(Rules.Mode({ state = "", boardTarget = 12345, pending = true }, false), "None", "demande en cours")
		Equal(Rules.Mode({ state = "Driving", boardTarget = 0 }, false), "Drive")
		Equal(Rules.Mode({ state = "Driving" }, true), "Drive", "la balade reste la balade (l'écran se cache)")
		Equal(Rules.Mode({ state = "Passenger" }, false), "Passenger")
	end)

	test("vitesse : km/h positifs (1 stud = 0,28 m), barre bornée", function()
		local Rules = clientModule("SnowmobileUiRules")
		if Rules == nil then
			return
		end
		Equal(Rules.KmH(0), 0)
		Equal(Rules.KmH(60), 60, "60 studs/s = 60 km/h (60,48)")
		Equal(Rules.KmH(80), 81)
		Equal(Rules.KmH(-12), 12, "marche arrière : valeur positive (le mot est écrit à côté)")
		Equal(Rules.KmH(0 / 0), 0)
		Equal(Rules.KmH(math.huge), 0)
		Equal(Rules.KmH("vite"), 0)
		Equal(Rules.SpeedShare(40, 80), 0.5)
		Equal(Rules.SpeedShare(200, 80), 1)
		Equal(Rules.SpeedShare(-20, 80), 0.25)
		Equal(Rules.SpeedShare(10, 0), 0)
	end)

	test("aides de touches : conduite (4), passager (descendre), invite (monter)", function()
		local Rules = clientModule("SnowmobileUiRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		Equal(#Rules.Hints("Drive"), 4)
		Equal(Rules.Hints("Passenger")[1].action, "SnowmobileExit")
		Equal(Rules.Hints("Board")[1].action, "SnowmobileSummon")
		Equal(#Rules.Hints("None"), 0)
		for _, mode in { "Drive", "Passenger", "Board" } do
			for _, hint in Rules.Hints(mode) do
				local word = Strings.Snowmobile[hint.word]
				True(typeof(word) == "string" and (utf8.len(word) :: number) <= 24, `mot {hint.word}`)
			end
		end
	end)

	test("textes : clés du contrôleur présentes, longueurs bornées", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local S = Strings.Snowmobile
		for _, key in CONTROLLER_KEYS do
			True(typeof(S[key]) == "string" and (utf8.len(S[key]) :: number) <= 60, `message {key}`)
		end
		for _, key in { "TouchThrottle", "TouchBrake", "TouchExit" } do
			True((utf8.len(S[key]) :: number) <= 12, `bouton tactile {key}`)
		end
		local board = Strings.Fill(S.Board, { name = "Léa" })
		Equal(board, "Monter derrière Léa")
		True(string.find(Strings.Fill(S.Speed, { n = 52 }), "52", 1, true) ~= nil, "vitesse écrite en chiffres")
	end)
end
