--!strict
-- SkillVisuals : objet visible de chaque compétence du lot 1 de l'arbre v2 (DEC-074 : « que chaque achat se voie » ; ARBRE_COMPETENCES_XP v2 §2.3, §7.1 point 5) : nom du modèle de l'Art, emplacement fixe, forme provisoire. Propriétaire : lead-luau-developer.
-- Lu par Services/SkillVisualService (serveur) : un objet par compétence ACQUISE, posé dans Station/Skills.
-- Modèle de l'Art : ReplicatedStorage.MET_Assets.Skills.<model> (pivot au sol, avant vers -Z) ; absent -> forme
-- provisoire en Parts couleur bois (DEC-077 : bruns, un peu de pierre grise et de blanc, jamais de couleurs vives).
-- Emplacements (mètres, repère local de la vallée comme Config/ValleyTemplate) :
-- - "Fixed" : point (x, z) fixe ;
-- - "LiftBottom" : au pied de CHAQUE remontée posée ; `x` = écart sur le côté, `z` = écart le long de la ligne
--   (négatif = derrière la gare du bas) ;
-- - "SlopeLine" : le long de chaque piste valide, tous les `spacing` mètres, à `x` mètres du tracé (au plus
--   Limits.SlopeLineMax objets par station).
-- Formes provisoires (SkillVisualService) : Bench, Sign, Vehicle, Bus, Crate, Post, Person, Kiosk, Shelter, Fence,
-- Table, Cannon, Lamp, Lever, Beacon, Mound. `lit` : "Night" (allumé la nuit), "Lever" (pendant l'Heure de pointe).
-- Les emplacements sont PROVISOIRES : à vérifier en Play (aucun chevauchement avec allées, plaques, bâtiments).

export type Anchor = "Fixed" | "LiftBottom" | "SlopeLine"
export type Shape =
	"Bench"
	| "Sign"
	| "Vehicle"
	| "Bus"
	| "Crate"
	| "Post"
	| "Person"
	| "Kiosk"
	| "Shelter"
	| "Fence"
	| "Table"
	| "Cannon"
	| "Lamp"
	| "Lever"
	| "Beacon"
	| "Mound"

export type Visual = {
	model: string, -- nom du modèle de l'Art (MET_Assets/Skills/<model>)
	anchor: Anchor,
	x: number, -- mètres (voir l'en-tête)
	z: number,
	shape: Shape,
	lit: ("Night" | "Lever")?,
	spacing: number?, -- "SlopeLine" : mètres entre deux objets
}

local function v(model: string, anchor: Anchor, x: number, z: number, shape: Shape, lit: ("Night" | "Lever")?): Visual
	return { model = model, anchor = anchor, x = x, z = z, shape = shape, lit = lit }
end

local F: Anchor = "Fixed"
local L: Anchor = "LiftBottom"

local VISUALS: { [string]: { Visual } } = {
	-- ===== Accueil (guichet au point 20, -60 ; parking des véhicules z -108) =====
	ACC_01 = { v("MET_Skill_ACC01_BancLanterne", F, 27, -66, "Bench", "Night") },
	ACC_02 = { v("MET_Skill_ACC02_AffichesCol", F, -36, -100, "Sign") },
	ACC_03 = { v("MET_Skill_ACC03_MinibusClub", F, -75, -108, "Vehicle") },
	ACC_04 = { v("MET_Skill_ACC04_CaissePieces", F, 14, -62, "Crate") },
	ACC_05 = { v("MET_Skill_ACC05_ThermosThe", F, 27, -71, "Post") },
	ACC_06 = { v("MET_Skill_ACC06_Saisonnier", F, 24, -61, "Person") },
	ACC_SA = { v("MET_Skill_ACCSA_AutocarBleu", F, -53, -108, "Bus") },
	ACC_07 = { v("MET_Skill_ACC07_PanneauxRoute", F, -46, -96, "Sign") },
	ACC_08 = { v("MET_Skill_ACC08_PresentoirForfaits", F, 16, -58, "Crate") },
	ACC_09 = { v("MET_Skill_ACC09_KiosqueTourisme", F, -86, -100, "Kiosk") },
	ACC_10 = { v("MET_Skill_ACC10_BornesForfaits", F, 11, -65, "Post", "Night") },
	ACC_11 = { v("MET_Skill_ACC11_DrapeauxLangues", F, 20, -65, "Post") },
	ACC_12 = { v("MET_Skill_ACC12_BusJauneGare", F, -64, -108, "Bus") },
	ACC_13 = { v("MET_Skill_ACC13_DeuxiemeFile", F, 31, -64, "Fence") },
	ACC_14 = { v("MET_Skill_ACC14_BancChauffe", F, 31, -71, "Bench") },
	ACC_SB = {
		v("MET_Skill_ACCSB_CarRougeEmile", F, -42, -108, "Bus"),
		v("MET_Skill_ACCSB_ClocheGuichet", F, 17, -64, "Post"),
	},
	-- ===== Remontées (au pied de chaque remontée posée) =====
	REM_01 = { v("MET_Skill_REM01_PerchesRepeintes", L, 4, 1, "Post") },
	REM_02 = { v("MET_Skill_REM02_HautParleur", L, -4, -2, "Post") },
	REM_03 = { v("MET_Skill_REM03_PisteurDepart", L, 3, -2, "Person") },
	REM_04 = { v("MET_Skill_REM04_BidonHuile", L, 5, 3, "Crate") },
	REM_05 = { v("MET_Skill_REM05_AbriFile", L, 0, -8, "Shelter") },
	REM_06 = { v("MET_Skill_REM06_MoteurRevise", L, -5, 3, "Crate") },
	REM_SA = { v("MET_Skill_REMSA_PanneauFiles", L, -6, -7, "Sign") },
	REM_07 = { v("MET_Skill_REM07_TechnicienPylone", L, 2, 10, "Person") },
	REM_08 = { v("MET_Skill_REM08_PlansEmile", L, -7, 1, "Sign") },
	REM_09 = { v("MET_Skill_REM09_EcranCommande", L, -7, -1, "Post", "Night") },
	REM_10 = { v("MET_Skill_REM10_CoussinsRouges", L, 6, 5, "Crate") },
	REM_11 = { v("MET_Skill_REM11_CaissesPieces", L, 7, 7, "Crate") },
	REM_12 = { v("MET_Skill_REM12_CabaneMecaniciens", L, -11, 5, "Kiosk") },
	REM_13 = { v("MET_Skill_REM13_ChemineeGare", L, -9, -3, "Post") },
	REM_14 = { v("MET_Skill_REM14_RatelierPieces", L, 8, -4, "Fence") },
	REM_SB = {
		v("MET_Skill_REMSB_LevierRouge", L, 3, -5, "Lever"),
		v("MET_Skill_REMSB_Gyrophare", L, -3, -5, "Beacon", "Lever"),
	},
	-- ===== Restauration et petits endroits (buvette x 60, z -62 à -78 ; location -5, -45 ; boutique 0, -25) =====
	SER_01 = { v("MET_Skill_SER01_VapeurTasses", F, 60, -59, "Post") },
	SER_02 = { v("MET_Skill_SER02_RatelierSkis", F, 2, -45, "Fence") },
	SER_03 = { v("MET_Skill_SER03_TerrasseParasols", F, 71, -76, "Table") },
	SER_04 = { v("MET_Skill_SER04_Crepiere", F, 52, -64, "Crate") },
	SER_05 = { v("MET_Skill_SER05_CasiersRanges", F, 7, -25, "Crate") },
	SER_06 = { v("MET_Skill_SER06_Photographe", F, -7, -25, "Person") },
	SER_SA = { v("MET_Skill_SERSA_ArdoisePlat", F, 54, -59, "Sign") },
	SER_07 = { v("MET_Skill_SER07_CamionLivraison", F, 60, -92, "Vehicle") },
	SER_08 = { v("MET_Skill_SER08_EtagereCasques", F, -5, -38, "Crate") },
	SER_09 = { v("MET_Skill_SER09_ChaudronVinChaud", F, 66, -59, "Crate", "Night") },
	SER_10 = { v("MET_Skill_SER10_BancBraises", F, 73, -69, "Bench") },
	SER_11 = { v("MET_Skill_SER11_TamponRemise", F, 57, -61, "Crate") },
	SER_12 = { v("MET_Skill_SER12_LanternesLuge", F, 82, -50, "Lamp", "Night") },
	SER_13 = { v("MET_Skill_SER13_CarnetEmile", F, 63, -61, "Crate") },
	SER_14 = { v("MET_Skill_SER14_PalettesCaisses", F, 67, -88, "Crate") },
	SER_SB = { v("MET_Skill_SERSB_ServeurPlateau", F, 64, -67, "Person") },
	-- ===== Pistes et neige (piste d'Émile x 18, z 15 à 300 ; garage de la dameuse -40, -40) =====
	PIS_01 = { v("MET_Skill_PIS01_JalonsOrange", F, 24, 120, "Post") },
	PIS_02 = { v("MET_Skill_PIS02_NeigeTassee", F, 25, 25, "Post") },
	PIS_03 = { v("MET_Skill_PIS03_GyrophareDameuse", F, -33, -40, "Beacon", "Night") },
	PIS_04 = { v("MET_Skill_PIS04_PanneauPistesDamees", F, 9, 10, "Sign") },
	PIS_05 = { v("MET_Skill_PIS05_FiletsRouges", F, 26, 60, "Fence") },
	PIS_06 = { v("MET_Skill_PIS06_CanonsAppoint", F, 28, 150, "Cannon") },
	PIS_SA = {
		v("MET_Skill_PISSA_CanonCulture", F, 9, 220, "Cannon"),
		v("MET_Skill_PISSA_CanonCulture", F, 28, 262, "Cannon"),
	},
	PIS_07 = { v("MET_Skill_PIS07_EchappementDameuse", F, -47, -40, "Post") },
	PIS_08 = { v("MET_Skill_PIS08_JalonsEcartes", F, 11, 180, "Post") },
	PIS_09 = { v("MET_Skill_PIS09_TableOrientation", F, 27, 305, "Table") },
	PIS_10 = { v("MET_Skill_PIS10_TracesMatin", F, 13, 40, "Mound") },
	PIS_11 = { v("MET_Skill_PIS11_TreuilDameuse", F, -47, -34, "Crate") },
	PIS_12 = { v("MET_Skill_PIS12_CanonsCrete", F, 40, 320, "Cannon") },
	PIS_13 = { v("MET_Skill_PIS13_ChampBosses", F, 31, 200, "Mound") },
	PIS_14 = { v("MET_Skill_PIS14_PisteurSecouriste", F, 24, 80, "Person") },
	PIS_SB = {
		{
			model = "MET_Skill_PISSB_LampadairePiste",
			anchor = "SlopeLine",
			x = 6,
			z = 0,
			shape = "Lamp",
			lit = "Night",
			spacing = 40,
		},
	},
}

for _, list in VISUALS do
	for _, visual in list do
		table.freeze(visual)
	end
	table.freeze(list)
end

return table.freeze({
	Visuals = table.freeze(VISUALS),
	Folder = "Skills", -- Station/Skills
	AssetFolder = "Skills", -- ReplicatedStorage.MET_Assets.Skills
	Limits = table.freeze({ SlopeLineMax = 24 }),
})
