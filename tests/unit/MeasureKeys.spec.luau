--!strict
-- MeasureKeys.spec : lecture de la liste d'achats de MET_Debug « MeasureBase » (clés de Types/Mult, formes de l'inventaire du simulateur, actions hors échelle, CSV collé). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyMult = require(ReplicatedStorage.Shared.Config.EconomyMult)
local MeasureKeys = require(ReplicatedStorage.Shared.Utilities.MeasureKeys)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

return function(test: TestKit.TestFn)
	test("toutes les clés de Config/EconomyMult passent telles quelles", function()
		local seen = 0
		for _, tier in (EconomyMult :: any).Tiers do
			for _, key in { tier.Opener, table.unpack(tier.Keys or {}) } do
				Equal(MeasureKeys.NormalizeKey(key), key, key)
				seen += 1
			end
		end
		True(seen > 100, "échelle lue")
	end)

	test("formes de l'inventaire du simulateur : même conversion que mult_key", function()
		Equal(MeasureKeys.NormalizeKey("Lift/ChairPose"), "LVL:Chair#1")
		Equal(MeasureKeys.NormalizeKey("Counter/Level2"), "UP:Counter/Level#1")
		Equal(MeasureKeys.NormalizeKey("TBar/Level2"), "LVL:TBar#2")
		Equal(MeasureKeys.NormalizeKey("Staff/Bar/Hire"), "CREW:Bar/Hire")
		Equal(MeasureKeys.NormalizeKey("Staff/Tickets/Speed#3"), "CREW:Tickets/Speed#3")
		Equal(MeasureKeys.NormalizeKey("Build/PhotoSpot"), "BUILD:PhotoSpot")
		Equal(MeasureKeys.NormalizeKey("V1/Hotel1"), "V1:Hotel1")
		Equal(MeasureKeys.NormalizeKey("GC/Found"), "GC:Found")
		Equal(MeasureKeys.NormalizeKey("AC/Refuge/piece3"), "AC:Refuge#3")
		Equal(MeasureKeys.NormalizeKey("Village/Lot2"), "LOT:2")
		Equal(MeasureKeys.NormalizeKey("Village/Gate"), "VIL:Gate")
		Equal(MeasureKeys.NormalizeKey("VillageLevel/Shop2"), "VLV:Shop2")
		Equal(MeasureKeys.NormalizeKey("WelcomeSign/Ads#5"), "UP:WelcomeSign/Ads#5")
		Equal(MeasureKeys.NormalizeKey("CARNET"), "CARNET")
	end)

	test("actions hors échelle et 2e piste", function()
		Equal(MeasureKeys.NormalizeKey("Pads:Notebook"), "PADS:Notebook")
		Equal(MeasureKeys.NormalizeKey("pads:"), "PADS:Notebook")
		Equal(MeasureKeys.NormalizeKey("Slope:0,300, 10,200,0,20"), "SLOPE:0,300, 10,200,0,20")
		Equal(MeasureKeys.NormalizeKey("obj:Welcome100Skiers"), "OBJ:Welcome100Skiers")
		Equal(MeasureKeys.NormalizeKey("STEP:1200"), "STEP:1200")
		Equal(MeasureKeys.NormalizeKey("Slope2"), "SLOPE2")
		Equal(MeasureKeys.NormalizeKey("Build/Slope2"), "SLOPE2")
		Equal(MeasureKeys.NormalizeKey("BUILD:Slope2"), "SLOPE2")
	end)

	test("refus : rien n'est deviné", function()
		Nil(MeasureKeys.NormalizeKey("key"))
		Nil(MeasureKeys.NormalizeKey("12.5"))
		Nil(MeasureKeys.NormalizeKey("up:WelcomeSign/Ads#5"), "préfixe de l'échelle en majuscules")
		Nil(MeasureKeys.NormalizeKey("FOO:Bar"))
		Nil(MeasureKeys.NormalizeKey(""))
		Nil(MeasureKeys.NormalizeKey(42))
	end)

	test("CSV collé : en-tête, colonne key, base prévue, commentaires", function()
		local text = "# trajectoire A\nt_s,key,price,base_prevue\n0,CARNET,0,544\n31,UP:WelcomeSign/Ads#5,15600,546.5\n\n"
			.. "62,Lift/ChairPose,120000,600\n90,inconnu,1,1\n"
		local entries, errors = MeasureKeys.ParseList(text)
		Equal(#entries, 3)
		Equal(entries[1].key, "CARNET")
		Equal(entries[1].planned, 544)
		Equal(entries[2].key, "UP:WelcomeSign/Ads#5")
		Equal(entries[2].planned, 546.5)
		Equal(entries[3].key, "LVL:Chair#1")
		Equal(entries[3].raw, "Lift/ChairPose")
		Equal(#errors, 1, "ligne inconnue signalée, pas devinée")
	end)

	test("CSV au point-virgule, virgule décimale, clé SLOPE entre guillemets", function()
		local text = 'cle;base\r\nUP:Rental/Gear#1;544,25\r\n"SLOPE:0,300,0,20";600\r\n'
		local entries, errors = MeasureKeys.ParseList(text)
		Equal(#errors, 0)
		Equal(#entries, 2)
		Equal(entries[1].planned, 544.25)
		Equal(entries[2].key, "SLOPE:0,300,0,20")
	end)

	test("CSV sans en-tête : premier champ reconnu ; table de clés ou de lignes", function()
		local entries = MeasureKeys.ParseList("1,UP:Rental/Gear#2\n2,BUILD:SkiLockers")
		Equal(#entries, 2)
		Equal(entries[2].key, "BUILD:SkiLockers")
		local listed, errors =
			MeasureKeys.ParseList({ "CARNET", { key = "GC/Frame", planned = 700 }, { "VIL:Gate", "12" }, 5 })
		Equal(#listed, 3)
		Equal(listed[2].key, "GC:Frame")
		Equal(listed[2].planned, 700)
		Equal(listed[3].planned, 12)
		Equal(#errors, 1)
		local _, bad = MeasureKeys.ParseList(nil)
		Equal(#bad, 1)
	end)

	test("champs CSV : guillemets doublés", function()
		local fields = MeasureKeys.SplitCsv('a,"b,c","d""e",', ",")
		Equal(#fields, 4)
		Equal(fields[2], "b,c")
		Equal(fields[3], 'd"e')
		Equal(fields[4], "")
	end)
end
