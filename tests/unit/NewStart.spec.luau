--!strict
-- NewStart.spec : lot 0 du nouveau début (DEC-137, DEC-139, DEC-140) : drapeau Config/Features.NewStart éteint, contrat Types/NewStart chargeable et listes du contrat (ordre des 7 étapes des 3 premières minutes, 3 lignes de l'arche, 3 tailles de navette, 3 états de la flèche, 3 effets « +N »), plaques et lignes du contrat présentes dans la Config (mêmes identifiants sauvegardés). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TestKit = require(script.Parent.TestKit)

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyProgression = require(Shared.Config.EconomyProgression)
local Features = require(Shared.Config.Features)
local NewStart = require(Shared.Types.NewStart)

local Equal = TestKit.Equal
local True = TestKit.True

local function join(list: { string }): string
	return table.concat(list, ",")
end

return function(test: TestKit.TestFn)
	test("drapeau NewStart éteint (lot 0 : contrats seulement, rien de branché)", function()
		Equal(Features.NewStart, false, "Features.NewStart")
	end)

	test("listes du contrat", function()
		Equal(
			join(NewStart.StepOrder),
			"Arrive,OpenSlope,Welcome1,CafeRepair,Counter,Cinematic,LiftOpen",
			"ordre des étapes (Studio Director, 2026-12-11)"
		)
		Equal(join(NewStart.ArchLines), "Ads,Transport,Partners", "lignes de l'arche")
		Equal(join(NewStart.ShuttleSizes), "Minibus,Coach,RackTrain", "tailles de la navette (planche 224)")
		Equal(join(NewStart.HintStates), "Normal,Pulse,Grey", "états de la flèche (planche 225)")
		Equal(join(NewStart.GainKinds), "SkiersPerMinute,Beauty,Visitor", "effets « +N »")
		Equal(NewStart.ArchMaxVisibleLevel, 10, "10 niveaux visibles")
		Equal(NewStart.BadgeMax, 9, "pastille : 9 puis « 9+ »")
		True(table.isfrozen(NewStart) and table.isfrozen(NewStart.StepOrder), "contrat gelé")
	end)

	test("identifiants du contrat présents dans la Config (aucun nouvel identifiant sauvegardé)", function()
		local pads: { [string]: any } = {}
		for _, pad in EconomyProgression.Pads do
			pads[pad.id] = pad
		end
		for _, id in { "OpenSlope", "OpenTBar", "CafeCrepes", "RentalCabin", "HireTickets", "Notebook" } do
			True(pads[id] ~= nil, `plaque {id}`)
		end
		-- Les 10 niveaux de l'arche = Welcome1 à Welcome10, pastilles « Step » de WelcomeSign sur les 3 lignes.
		local perLine: { [string]: number } = {}
		for level = 1, NewStart.ArchMaxVisibleLevel do
			local pad = pads["Welcome" .. level]
			True(pad ~= nil, `plaque Welcome{level}`)
			if pad then
				Equal(pad.effect, "Step", `Welcome{level} : pastille`)
				Equal(pad.target, "WelcomeSign", `Welcome{level} : cible`)
				True(table.find(NewStart.ArchLines, pad.line) ~= nil, `Welcome{level} : ligne {pad.line}`)
				perLine[pad.line] = (perLine[pad.line] or 0) + 1
			end
		end
		local lines = EconomyProgression.Upgrades.WelcomeSign.lines
		Equal(#lines, 3, "WelcomeSign : 3 lignes")
		for _, line in lines do
			True(table.find(NewStart.ArchLines, line.id) ~= nil, `ligne {line.id}`)
			Equal(#line.steps, 20, `ligne {line.id} : 20 pastilles`)
		end
		Equal(
			(perLine.Ads or 0) + (perLine.Transport or 0) + (perLine.Partners or 0),
			10,
			"10 pastilles pour 10 niveaux"
		)
	end)
end
