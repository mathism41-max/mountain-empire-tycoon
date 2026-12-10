--!strict
-- CatalogOrder.spec : INSTANTANÉ de l'ordre figé du catalogue (Config/Catalog.Order v7, 122 places, COFFRES_V7 §11.1 ; remplacé UNE SEULE FOIS le 2026-12-09, DEC-100 : profils d'avant la v23 convertis par Utilities/CatalogRemap). La position de chaque identifiant est sauvegardée (bits de la collection, Utilities/CollectionSave) : échanger, retirer ou insérer une ligne ferait passer les possessions, étoiles, givrés, diamants et numéros de série d'un objet à un autre. Seul l'AJOUT À LA FIN est permis (relecture QA collection v6, M3 ; DEC-097 point 29). Propriétaire : lead-luau-developer.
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
	"StickerPeak", "StickerGroomer", "StickerCocoa", "StickerHeart",
	"EmoteWave", "EmoteThumb", "EmoteRubHands", "TitleSunday",
	"TitleMarmot", "TitleCocoa", "ImpactPof", "PotionLuckCocoa",
	"PalMarmot", "PalMarmotBeanie", "RideSledWood", "RideSledRed",
	"TrailFlakes", "TrailBlueMist", "TrailStars", "DanceChamois",
	"DanceWaltz", "DanceJig", "GadgetThermos", "GadgetShovel",
	"SnowmanSkier", "SnowmanFamily", "BigFirWool", "SignCarvedWood",
	"AuraFrost", "PotionSpeed", "PalOwlSnowy", "PalOwlLantern",
	"RideBoardPine", "RideBoardCarved", "SprayIce", "SprayStars",
	"EmoteCocoa", "EmoteSnowman", "GadgetCamera", "GadgetCowbell",
	"LauncherPine", "IglooLantern", "IglooForged", "BigFirLantern",
	"ChairWoodRetro", "ChairRed", "TBarFresco", "AuraFlurry",
	"AuraHearth", "SnowmobFlames", "SkisAuroraPaint", "ImpactSnowman",
	"RadioVintage", "PosterAdvert", "GearPogo", "PalFoxGold",
	"SkisGoldLeaf", "SkisIvoryGold", "StatueChamois", "ClockAutomaton",
	"FirGoldStar", "Carousel", "FireGolden", "FireGoldComet",
	"EmoteGoldRain", "TitleKeeper", "GadgetSkyLantern", "HornGold",
	"LauncherGold", "Groomer70s", "AuraPolarStar", "SnowmobChrome",
	"ImpactAvalanche", "RideSledTrain", "GearGrapple", "SnowCannonGold",
	"PalChamoisEmber", "RideDogSled", "Montgolfiere", "BrazierSummit",
	"ForgeEmber", "SnowWheel", "LandEmber", "GadgetTorch",
	"GadgetCompass", "LauncherEmber", "GroomerGold", "AuraBlizzard",
	"FrameEmberIce", "ImpactIceStatue", "GearParaglider", "PalAuroraSpirit",
	"SnowmobileAurora", "AuroraSpire", "GadgetAuroraWand", "LauncherAurora",
	"SkyAurora", "FrameAurora", "GearAuroraBoard", "LtdNoelLauncher",
	"LtdNoelSleigh", "LtdCarnivalFloat", "LtdFrameEclipse", "SecretLantern",
	"SecretSnowGlobe", "SecretIceKey",
	-- 123 : DEC-107 C (longue-vue en laiton, Épique à la place de la radio dans les coffres ; la radio garde le 69).
	-- Relecture QA m5 : renommée depuis « EpicPlaceholdV7 » avant tout profil réel (drapeaux Chests et ItemsV7 éteints).
	"SpyglassBrass",
	-- 124 : DEC-120, motoneige « Pionnier » (Divine, exclusive au pack Robux « Pionnier »).
	"SnowmobPioneer",
}

return function(test: TestKit.TestFn)
	test(
		"ordre figé : les 124 premières places sont identiques à l'instantané (ajout à la fin seulement)",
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
