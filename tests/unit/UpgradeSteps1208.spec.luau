--!strict
-- UpgradeSteps1208.spec : test PS5 du 2026-12-08, menu « Téléski d'Émile · Niv. 1 » : la pastille payée (Perches) restait à 0 / 15. Cause : l'attribut Steps n'était publié que sur le modèle d'un BÂTIMENT, jamais sur celui d'une remontée, ni à la création d'un modèle (chargement, niveau, version d'apparence). UpgradeRules.StepsFor donne désormais l'attribut de tout objet depuis le champ `upgrades`. Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomyProgression = require(Shared.Config.EconomyProgression)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

-- Lecture côté client (même format que RefonteView.ParseCounts) : « ligne=n,… » -> table.
local function parse(text: string): { [string]: number }
	local counts: { [string]: number } = {}
	for line, count in string.gmatch(text, "([%w_]+)=(%d+)") do
		counts[line] = tonumber(count) :: number
	end
	return counts
end

-- Achat simulé comme UpgradeService.BuyStep : clé KeyFor(id), ligne +1, champ `upgrades` remplacé.
local function buy(upgrades: { [string]: { [string]: number } }, id: number, line: string)
	local key = UpgradeRules.KeyFor(id)
	local lines = table.clone(upgrades[key] or {})
	lines[line] = (lines[line] or 0) + 1
	upgrades[key] = lines
end

return function(test: TestKit.TestFn)
	test("Téléski d'Émile (remontée #3) : Perches achetée -> attribut Steps « Poles=1 », lu 1 / 15", function()
		local tbar = UpgradeRules.Target("TBar")
		True(tbar ~= nil, "Config Upgrades.TBar présente")
		local poles = UpgradeRules.Line(tbar :: any, "Poles")
		True(poles ~= nil, "ligne Poles du téléski")
		local upgrades: { [string]: { [string]: number } } = {}
		Equal(UpgradeRules.StepsFor(upgrades, "TBar", 3), "", "aucune pastille avant l'achat")
		buy(upgrades, 3, "Poles")
		local text = UpgradeRules.StepsFor(upgrades, "TBar", 3)
		Equal(text, "Poles=1")
		Equal(parse(text).Poles, 1, "le panneau lit 1 pastille (le bug : 0)")
	end)

	test("Télésiège : même clé o<id>, pastilles des autres objets séparées", function()
		local upgrades: { [string]: { [string]: number } } = {}
		buy(upgrades, 4, "Poles")
		buy(upgrades, 9, "Sections")
		buy(upgrades, 9, "Sections")
		Equal(UpgradeRules.StepsFor(upgrades, "Chair", 9), "Sections=2")
		Equal(UpgradeRules.StepsFor(upgrades, "TBar", 4), "Poles=1")
		Equal(UpgradeRules.StepsFor(upgrades, "TBar", 5), "", "autre téléski : rien")
	end)

	test("Rechargement : l'attribut se recalcule depuis la sauvegarde seule (création du modèle)", function()
		local saved: { [string]: { [string]: number } } = { o3 = { Poles = 2, Motor = 1 } }
		Equal(UpgradeRules.StepsFor(saved, "TBar", 3), "Motor=1,Poles=2", "trié, sans dépendre d'un achat en session")
		Equal(UpgradeRules.StepsFor(nil, "TBar", 3), "", "profil absent : vide, pas d'erreur")
	end)

	test("Petit endroit : la ligne commune « SmallSpots » est lue, pas la clé de l'objet", function()
		local spots = EconomyProgression.SmallSpots
		local kind: string? = nil
		for name in spots do
			kind = name
			break
		end
		True(kind ~= nil, "au moins un petit endroit dans la Config")
		local upgrades: { [string]: { [string]: number } } = { SmallSpots = { Common = 2 }, o12 = { Other = 1 } }
		Equal(UpgradeRules.StepsFor(upgrades, kind :: string, 12), "Common=2")
	end)

	test("Installations fixes : identifiant réservé -> clé du genre (guichet)", function()
		local upgrades: { [string]: { [string]: number } } = { Counter = { Speed = 1 } }
		Equal(UpgradeRules.StepsFor(upgrades, "Counter", UpgradeRules.FixtureIds.Counter), "Speed=1")
	end)
end
