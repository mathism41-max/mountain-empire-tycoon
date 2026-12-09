--!strict
-- CatalogOrder.spec : INSTANTANÉ de l'ordre figé du catalogue (Config/Catalog.Order, 113 places au 2026-12-09). La position de chaque identifiant est sauvegardée (bits de la collection, Utilities/CollectionSave) : échanger, retirer ou insérer une ligne ferait passer les possessions, étoiles, givrés, diamants et numéros de série d'un objet à un autre. Seul l'AJOUT À LA FIN est permis (relecture QA collection v6, M3 ; DEC-097 point 29). Propriétaire : lead-luau-developer.
-- Ajouter des objets : les écrire à la fin de ORDER, puis les ajouter à la fin de SNAPSHOT ci-dessous. Ne JAMAIS modifier
-- une ligne existante de SNAPSHOT.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Shared.Config.Catalog)
local TestKit = require(script.Parent.TestKit)

local Equal, True = TestKit.Equal, TestKit.True

-- stylua: ignore
local SNAPSHOT: { string } = {
	"PalPtarmigan", "PalStoat", "BenchCastIron", "LampCrown",
	"PathLightLantern", "LightsGolden", "DeckchairPlaid", "ParasolStripe",
	"FlagGold", "ArchLantern", "SkiRackPainted", "FirRibbon",
	"RentalShutRed", "CafeAwnStripe", "RestoChalet", "InnGoldSign",
	"PinFlake", "PinChamois", "PinChairlift", "PinEdelweiss",
	"StickerPeak", "StickerGroomer", "StickerCocoa", "StickerHeart",
	"EmoteWave", "EmoteThumb", "EmoteRubHands", "TitleSunday",
	"TitleMarmot", "TitleCocoa", "PalMarmot", "PalMarmotBeanie",
	"RideSledWood", "RideSledRed", "BeaniePompom", "BeanieNordic",
	"BeanieEarflap", "ScarfStripe", "ScarfTartan", "MittensKnit",
	"MittensLeather", "GogglesRetro", "GogglesAmber", "TrailFlakes",
	"TrailBlueMist", "TrailStars", "DanceChamois", "DanceWaltz",
	"DanceJig", "GadgetThermos", "GadgetShovel", "SnowmanSkier",
	"SnowmanFamily", "BigFirWool", "PalOwlSnowy", "PalOwlLantern",
	"RideBoardPine", "RideBoardCarved", "HatFur", "PackGuide",
	"PackSnowshoe", "PackIceAxe", "SprayIce", "SprayStars",
	"EmoteCocoa", "EmoteSnowman", "GadgetCamera", "GadgetCowbell",
	"LauncherPine", "IglooLantern", "IglooForged", "BigFirLantern",
	"PalFoxGold", "SkisGoldLeaf", "SkisIvoryGold", "StatueChamois",
	"ClockAutomaton", "FirGoldStar", "Carousel", "CoatLoden",
	"HatTyrol", "FireGolden", "FireGoldComet", "EmoteGoldRain",
	"TitleKeeper", "GadgetSkyLantern", "HornGold", "LauncherGold",
	"PalChamoisEmber", "RideDogSled", "Montgolfiere", "BrazierSummit",
	"ForgeEmber", "SnowWheel", "CrownRockCrystal", "BootsEmber",
	"LandEmber", "GadgetTorch", "GadgetCompass", "LauncherEmber",
	"PalAuroraSpirit", "SnowmobileAurora", "AuroraSpire", "CapeAurora",
	"GadgetAuroraWand", "LauncherAurora", "LtdNoelLauncher", "LtdNoelSleigh",
	"LtdCarnivalMask", "LtdCarnivalFloat", "SecretLantern", "SecretSnowGlobe",
	"SecretIceKey",
}

return function(test: TestKit.TestFn)
	test(
		"ordre figé : les 113 premières places sont identiques à l'instantané (ajout à la fin seulement)",
		function()
			True(#Catalog.Order >= #SNAPSHOT, `l'ordre a perdu des places : {#Catalog.Order} < {#SNAPSHOT}`)
			for position, id in SNAPSHOT do
				Equal(Catalog.Order[position], id, `place {position} : jamais déplacée ni remplacée`)
			end
		end
	)

	test("ordre figé : places ajoutées uniques et connues du catalogue", function()
		local seen: { [string]: boolean } = {}
		for position, id in Catalog.Order do
			True(seen[id] == nil, `{id} deux fois (place {position})`)
			seen[id] = true
			Equal(Catalog.Index[id], position, `{id} : Index cohérent`)
		end
	end)
end
