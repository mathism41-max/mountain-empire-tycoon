--!strict
-- RaritySkins (Config) : habillages de rareté des glisses (skis en bois, snowboard, luge, motoneige) : images envoyées le 2026-12-11 (65 Approved, fiche docs/reports/import-textures-rarete-2026-12-11.md, assets/textures/rarity_skins.json), couleurs des pièces sans image. Propriétaire : lead-luau-developer (valeurs visuelles : art-blender-artist).
--
-- Pose (fiche §2) :
-- - "TextureID" (Rare et Épique des skis et du snowboard) : une image dans MeshPart.TextureID, pièce en blanc. Le
--   code du jeu peut l'écrire (MeshPart.TextureID : aucune restriction).
-- - "Surface" (Légendaire et plus, toute la luge et toute la motoneige) : une SurfaceAppearance. ⚠ Ses cartes
--   (ColorMapContent, MetalnessMapContent, RoughnessMapContent, NormalMapContent, EmissiveMaskContent) ne s'écrivent
--   QUE depuis Studio (sécurité PluginSecurity, documentation du moteur relue le 2026-12-11) : elles sont préparées
--   une fois par tools/studio/BuildRaritySkins.luau dans ReplicatedStorage.<AssetsFolder>.<Holder>.<Famille>_<Look>,
--   puis CLONÉES par le jeu (Utilities/RaritySkinRules.Dress). Préparation absente : la pièce garde la peinture de
--   repli (couleur et matière), rien ne casse.
-- - Lueur : EmissiveStrength et EmissiveTint (écrits par le jeu, aucune restriction) ; Divin : AlphaMode Overlay, la
--   zone couleur montre MeshPart.Color (`tint`).
-- - Pièces sans image (bandes, chants, filets, sangles, ferrures) : couleur et matière (`parts`, nom de pièce qui
--   CONTIENT la clé). Motoneige : ses autres pièces restent dans Config/Snowmobile.Skins (recoloration B-2).
-- Familles et objets (DEC-154, DEC-156) : skis en bois Rare -> Divin (le Légendaire est SkisGoldLeaf) ; snowboard
-- Épique (RideBoardPine) -> Divin ; luge Rare (RideSledWood) -> Divin ; motoneige Épique (SnowmobFlames, flammes
-- violettes DEC-158) -> Divin (SnowmobileAurora) ; « Nuit d'or » (A5, aucun objet encore) gardé sous sa clé.
-- Purement visuel : aucun argent, aucune capacité.

export type Maps = {
	Color: string?,
	Metal: string?,
	Rough: string?,
	Normal: string?,
	Emissive: string?,
}

export type PartPaint = { color: Color3, material: Enum.Material }

export type Look = {
	rarity: string,
	mode: "TextureID" | "Surface",
	maps: Maps,
	tint: Color3?, -- MeshPart.Color de la pièce (zone couleur Divine, AlphaMode Overlay) ; nil : blanc
	overlay: boolean?, -- AlphaMode Overlay (Divin)
	emissiveTint: Color3?,
	emissiveStrength: number?,
	fallback: PartPaint, -- peinture de la pièce si la SurfaceAppearance préparée manque
	parts: { [string]: PartPaint }, -- autres pièces (nom qui contient la clé)
}

export type Family = {
	model: string, -- modèle de base (MET_Assets), déjà importé
	piece: string, -- suffixe de la pièce qui reçoit l'image (`<model>_<piece>`)
	looks: { [string]: Look },
	items: { [string]: string }, -- objet du catalogue -> clé de looks
}

export type RaritySkinsConfig = {
	AssetsFolder: string,
	Holder: string,
	Families: { [string]: Family },
}

local hex = Color3.fromHex
local WOOD_NORMAL = "rbxassetid://140660829758146" -- MET_Luge_Wood_Normal (luge : Rare, Épique, Légendaire, Divin)
local FLAKE_NORMAL = "rbxassetid://72355313955681" -- MET_Snowmob_Flake_Normal (motoneige : Épique, Divin, Nuit d'or)

local function id(n: string): string
	return "rbxassetid://" .. n
end

local function paint(color: string, material: Enum.Material): PartPaint
	return { color = hex(color), material = material }
end

local RaritySkins: RaritySkinsConfig = {
	AssetsFolder = "MET_Assets",
	Holder = "MET_RaritySkins",
	Families = {
		-- Skis en bois (fiche §4) : pièce MET_Skis_Emile_SkiTop ; bande `Stripe`, côtés `SkiWood`.
		Skis = {
			model = "MET_Skis_Emile",
			piece = "SkiTop",
			looks = {
				Rare = {
					rarity = "Rare",
					mode = "TextureID",
					maps = { Color = id("90718575822121") },
					fallback = paint("C89A66", Enum.Material.Wood),
					parts = {
						Stripe = paint("6E4428", Enum.Material.Wood),
						SkiWood = paint("8A5733", Enum.Material.Wood),
					},
				},
				Epic = {
					rarity = "Epic",
					mode = "TextureID",
					maps = { Color = id("127717886568075") },
					fallback = paint("8E6A9E", Enum.Material.Wood),
					parts = {
						Stripe = paint("7A4FA8", Enum.Material.SmoothPlastic),
						SkiWood = paint("7C5340", Enum.Material.Wood),
					},
				},
				Legendary = {
					rarity = "Legendary",
					mode = "Surface",
					maps = {
						Color = id("84851733710752"),
						Metal = id("123176232015220"),
						Rough = id("93882327970950"),
					},
					fallback = paint("D9B04E", Enum.Material.Metal),
					parts = {
						Stripe = paint("E2B03C", Enum.Material.Metal),
						SkiWood = paint("D2A245", Enum.Material.Metal),
					},
				},
				Mythic = {
					rarity = "Mythic",
					mode = "Surface",
					maps = {
						Color = id("112078076336614"),
						Rough = id("124074210587057"),
						Emissive = id("118157480040610"),
					},
					emissiveTint = hex("FF7A2A"),
					emissiveStrength = 2,
					fallback = paint("2E1A12", Enum.Material.Wood),
					parts = {
						Stripe = paint("FF7A2A", Enum.Material.Neon),
						SkiWood = paint("2A1810", Enum.Material.Wood),
					},
				},
				Divine = {
					rarity = "Divine",
					mode = "Surface",
					maps = {
						Color = id("117175066683269"),
						Metal = id("109339922743224"),
						Rough = id("121843187578300"),
						Emissive = id("126535696309614"),
					},
					tint = hex("A8E8D4"),
					overlay = true,
					emissiveTint = hex("A8E8D4"),
					emissiveStrength = 1,
					fallback = paint("EFE6D2", Enum.Material.SmoothPlastic),
					parts = {
						Stripe = paint("CDB8EE", Enum.Material.Neon),
						SkiWood = paint("EFE6D2", Enum.Material.SmoothPlastic),
					},
				},
			},
			items = {
				SkisWoodRare = "Rare",
				SkisWoodEpic = "Epic",
				SkisGoldLeaf = "Legendary",
				SkisWoodMyth = "Mythic",
				SkisWoodDiv = "Divine",
			},
		},
		-- Snowboard (fiche §5) : pièce MET_Glisse_Snowboard_A_BoardTop ; filet des chants `Light`.
		Board = {
			model = "MET_Glisse_Snowboard_A",
			piece = "BoardTop",
			looks = {
				Epic = {
					rarity = "Epic",
					mode = "TextureID",
					maps = { Color = id("124200003452199") },
					fallback = paint("B98F5E", Enum.Material.Wood),
					parts = { Light = paint("C77DFF", Enum.Material.Neon) },
				},
				Legendary = {
					rarity = "Legendary",
					mode = "Surface",
					maps = {
						Color = id("136249613383945"),
						Metal = id("81057604487758"),
						Rough = id("110904332526182"),
					},
					fallback = paint("D9B04E", Enum.Material.Metal),
					parts = { Light = paint("FFD86B", Enum.Material.Neon) },
				},
				Mythic = {
					rarity = "Mythic",
					mode = "Surface",
					maps = {
						Color = id("106981814150258"),
						Rough = id("92700584622475"),
						Emissive = id("81106806114149"),
					},
					emissiveTint = hex("FF7A2A"),
					emissiveStrength = 2,
					fallback = paint("2E1A12", Enum.Material.Wood),
					parts = { Light = paint("FF7A2A", Enum.Material.Neon) },
				},
				Divine = {
					rarity = "Divine",
					mode = "Surface",
					maps = {
						Color = id("81719852642946"),
						Metal = id("109933499005801"),
						Rough = id("111349310592734"),
						Emissive = id("83268225262817"),
					},
					tint = hex("A8E8D4"),
					overlay = true,
					emissiveTint = hex("A8E8D4"),
					emissiveStrength = 1,
					fallback = paint("EFE6D2", Enum.Material.SmoothPlastic),
					parts = { Light = paint("CDB8EE", Enum.Material.Neon) },
				},
			},
			items = {
				RideBoardPine = "Epic",
				BoardLegend = "Legendary",
				BoardMyth = "Mythic",
				BoardDiv = "Divine",
			},
		},
		-- Luge (fiche §6) : pièce MET_Glisse_Luge_A_Primary (bois) ; sangles `Secondary`, ferrures `Iron`.
		Sled = {
			model = "MET_Glisse_Luge_A",
			piece = "Primary",
			looks = {
				Rare = {
					rarity = "Rare",
					mode = "Surface",
					maps = {
						Color = id("89180022065476"),
						Rough = id("131642483487378"),
						Normal = WOOD_NORMAL,
					},
					fallback = paint("C8A27A", Enum.Material.Wood),
					parts = {
						Secondary = paint("3F6FA8", Enum.Material.Fabric),
						Iron = paint("2A2D33", Enum.Material.Metal),
					},
				},
				Epic = {
					rarity = "Epic",
					mode = "Surface",
					maps = {
						Color = id("91044779957587"),
						Rough = id("107789738846487"),
						Emissive = id("140218025665149"),
						Normal = WOOD_NORMAL,
					},
					emissiveTint = hex("C77DFF"),
					emissiveStrength = 1.5,
					fallback = paint("6E4A8E", Enum.Material.Wood),
					parts = {
						Secondary = paint("6A3FA0", Enum.Material.Fabric),
						Iron = paint("2A2D33", Enum.Material.Metal),
					},
				},
				Legendary = {
					rarity = "Legendary",
					mode = "Surface",
					maps = {
						Color = id("84339870183795"),
						Metal = id("111703067658356"),
						Rough = id("119468574262859"),
						Normal = WOOD_NORMAL,
					},
					fallback = paint("D9B04E", Enum.Material.Metal),
					parts = {
						Secondary = paint("F1E4C2", Enum.Material.Fabric),
						Iron = paint("E2B03C", Enum.Material.Metal),
					},
				},
				Mythic = {
					rarity = "Mythic",
					mode = "Surface",
					maps = {
						Color = id("139173764846540"),
						Normal = id("70429824942287"),
						Rough = id("129900087762042"),
						Emissive = id("111634961378546"),
					},
					emissiveTint = hex("FF7A2A"),
					emissiveStrength = 2,
					fallback = paint("2E1A12", Enum.Material.Wood),
					parts = {
						Secondary = paint("2A1A14", Enum.Material.Fabric),
						Iron = paint("1A1A1C", Enum.Material.Metal),
					},
				},
				Divine = {
					rarity = "Divine",
					mode = "Surface",
					maps = {
						Color = id("98465724530814"),
						Metal = id("78048252685140"),
						Rough = id("120617371068675"),
						Emissive = id("89153983166748"),
						Normal = WOOD_NORMAL,
					},
					tint = hex("A8E8D4"),
					overlay = true,
					emissiveTint = hex("A8E8D4"),
					emissiveStrength = 1,
					fallback = paint("FFF6E6", Enum.Material.SmoothPlastic),
					parts = {
						Secondary = paint("FFF6E6", Enum.Material.Fabric),
						Iron = paint("F3E2B0", Enum.Material.Metal),
					},
				},
			},
			items = {
				RideSledWood = "Rare",
				RideSledEpic = "Epic",
				RideSledGold = "Legendary",
				RideSledEmber = "Mythic",
				RideSledAurora = "Divine",
			},
		},
		-- Motoneige (fiche §7) : pièce MET_Vehicle_Snowmobile_Red (capot, carénages). Les autres pièces (Steel, Iron,
		-- Light) : Config/Snowmobile.Skins, dont la peinture `Red` sert aussi de repli (`fallback` ci-dessous identique).
		Snowmob = {
			model = "MET_Vehicle_Snowmobile",
			piece = "Red",
			looks = {
				-- DEC-158 : laque violette nuit, flammes violettes (créateur, 10:49 UTC).
				Epic = {
					rarity = "Epic",
					mode = "Surface",
					maps = {
						Color = id("72237786163325"),
						Metal = id("125146025700044"),
						Rough = id("114990857753643"),
						Normal = FLAKE_NORMAL,
					},
					fallback = paint("4A2A78", Enum.Material.SmoothPlastic),
					parts = {},
				},
				Legendary = {
					rarity = "Legendary",
					mode = "Surface",
					maps = {
						Color = id("88612246694698"),
						Normal = id("75833118066641"),
						Metal = id("135787535170065"),
						Rough = id("123761926010660"),
					},
					fallback = paint("D6DCE4", Enum.Material.Foil),
					parts = {},
				},
				Mythic = {
					rarity = "Mythic",
					mode = "Surface",
					maps = {
						Color = id("97128094988667"),
						Normal = id("72214787886633"),
						Rough = id("127027991270912"),
						Emissive = id("123530340808807"),
					},
					emissiveTint = hex("FF7A2A"),
					emissiveStrength = 2,
					fallback = paint("2A2220", Enum.Material.SmoothPlastic),
					parts = {},
				},
				Divine = {
					rarity = "Divine",
					mode = "Surface",
					maps = {
						Color = id("140155548189961"),
						Metal = id("72417883550533"),
						Rough = id("91417697159463"),
						Emissive = id("78768325786093"),
						Normal = FLAKE_NORMAL,
					},
					tint = hex("4FA8FF"),
					overlay = true,
					emissiveTint = hex("4FA8FF"),
					emissiveStrength = 1,
					fallback = paint("4FA8FF", Enum.Material.SmoothPlastic),
					parts = {},
				},
				NuitOr = {
					rarity = "Legendary",
					mode = "Surface",
					maps = {
						Color = id("137614725526255"),
						Metal = id("103224590260381"),
						Rough = id("78540017148526"),
						Normal = FLAKE_NORMAL,
					},
					fallback = paint("1A2240", Enum.Material.SmoothPlastic),
					parts = {},
				},
			},
			items = {
				SnowmobFlames = "Epic",
				SnowmobChrome = "Legendary",
				SnowmobEmber = "Mythic",
				SnowmobileAurora = "Divine",
			},
		},
	},
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

return deepFreeze(RaritySkins)
