--!strict
-- V1 (types) : contrats du contenu de la V1 (DEC-066, docs/design/CONTENU_V1.md) : plaques sauvegardées dans l'entier `v1` du profil, gains hors ligne et leur carte de retour. Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Écrit au lot V1-1, AVANT le code des lots V1-2 à V1-6.
-- Codage de `v1` : Utilities/V1Save. Gains hors ligne : Utilities/OfflineRules et OfflineService. Valeurs :
-- Config/EconomyAlpha.V1 et Config/EconomyAlpha.Offline.
--
-- Règles communes : montants en CENTIMES entiers (D11) ; horodatages = os.time() du SERVEUR ; identifiants
-- SAUVEGARDÉS (rang du bit) : ne jamais réordonner V1_PLATES.

-- ===== Plaques de la V1 (CONTENU_V1 §3.2 à §3.6, §3.9) =====

-- Une plaque = une étape d'un bâtiment (DEC-060). Rang dans V1_PLATES = bit 0..13 de `v1`.
export type V1PlateId =
	"School1" -- école : terrain des débutants et tapis
	| "School2" -- école : chalet de l'école
	| "School3" -- école : enseigne, moniteurs, 1er cours
	| "AltBar1" -- bar d'altitude : terrasse et comptoir
	| "AltBar2" -- bar d'altitude : chalet, poêle, ouverture
	| "Treehouse1" -- cabane : plateforme et échelle
	| "Treehouse2" -- cabane : cabane, toit et lanterne
	| "Hotel1" -- hôtel : fondations et rez
	| "Hotel2" -- hôtel : étages et balcons
	| "Hotel3" -- hôtel : toit, enseigne, 1re nuit
	| "SchoolL2_1" -- école niv. 2 : 2e tapis et jardin des neiges
	| "SchoolL2_2" -- école niv. 2 : club des moniteurs
	| "HotelL2_1" -- hôtel niv. 2 : aile des suites
	| "HotelL2_2" -- hôtel niv. 2 : spa et salon panoramique

-- Bâtiment par étapes de la V1 (clé de Config/EconomyAlpha.V1).
export type V1Building = "School" | "AltBar" | "Treehouse" | "Hotel" | "SchoolL2" | "HotelL2"

-- État décodé de `v1` (Utilities/V1Save.Decode).
export type V1State = {
	plates: number, -- masque des 14 plaques (bit n-1 = V1_PLATES[n])
	schoolSiteB: boolean, -- bit 14 : école sur School_B (sinon School_A)
	hotelSiteB: boolean, -- bit 15 : hôtel sur Hotel_B (sinon Hotel_A)
	barSite: number, -- bits 16-17 : 0 = AltBar_A, 1 = AltBar_B, 2 = AltBar_C
	treehouseSite: number, -- bits 18-19 : 0 = Treehouse_A, 1 = Treehouse_B, 2 = Treehouse_C
	spawnTreehouse: boolean, -- bit 20 : apparition à la cabane (cabane achevée seulement)
}

-- ===== Gains hors ligne (CONTENU_V1 §3.7, PHASE4 B1, DEC-066 point 8) =====

-- Issue d'un règlement au chargement (OfflineRules.Settle). "Paid" seulement verse de l'argent.
export type OfflineOutcome =
	"Paid"
	| "None" -- rien à verser : déjà versé (horodatage consommé) ou profil sans départ connu
	| "Teleport" -- départ par « Jouer seul » / retour public : ce n'est pas une absence
	| "Closed" -- station fermée au départ
	| "Future" -- date de départ dans le futur (horloge incohérente) : 0 €, aucune erreur
	| "TooShort" -- absence de moins de Offline.MinAbsenceSeconds (5 min)
	| "NoReference" -- aucun revenu de référence (jamais 60 s de station ouverte)

export type OfflineSettlement = {
	outcome: OfflineOutcome,
	cents: number, -- centimes versés (0 sauf "Paid")
	seconds: number, -- absence COMPTÉE (bornée par le plafond : 2 h, 2 h 30 avec le grand chalet)
	absenceSeconds: number, -- absence réelle (0 si inconnue ou future)
	ratePct: number, -- taux en points de pourcentage (15 + 5 par poste, au plus 25)
}

-- CONTRAT pour ui-ux (carte « Pendant ton absence, tes skieurs ont rapporté X € », son de caisse) :
-- Remote "Notice" (Types/Network, serveur -> client, RemoteEvent fiable, affichage seulement), UN argument de forme
-- Types/Alpha.Notice restreinte à :
--   { kind = "OfflineIncome", cents = <centimes versés, entier > 0>, minutes = <absence comptée, minutes entières> }
-- Envoyée au plus UNE fois par session, juste après le chargement du profil (avant DataState = "Loaded" : Roblox garde
-- l'événement en file jusqu'à la connexion du premier écouteur client de "Notice"). Jamais envoyée pour 0 €.
-- Repli (carte montrée après une cinématique, ou écouteur branché tard) : attributs Player OfflineIncomeCents et
-- OfflineIncomeMinutes (ClientContract.PlayerAttributes), posés en même temps, 0 sinon ; lecture seule. Le client ne
-- répond rien (aucune Remote de réclamation : R3).
export type OfflineIncomeNotice = { kind: "OfflineIncome", cents: number, minutes: number }

-- ===== Listes fermées =====

local V1_PLATES: { V1PlateId } = table.freeze({
	"School1",
	"School2",
	"School3",
	"AltBar1",
	"AltBar2",
	"Treehouse1",
	"Treehouse2",
	"Hotel1",
	"Hotel2",
	"Hotel3",
	"SchoolL2_1",
	"SchoolL2_2",
	"HotelL2_1",
	"HotelL2_2",
} :: { V1PlateId })

-- Bâtiment et rang d'étape de chaque plaque (même ordre que V1_PLATES).
local PLATE_BUILDING: { [string]: V1Building } = table.freeze({
	School1 = "School",
	School2 = "School",
	School3 = "School",
	AltBar1 = "AltBar",
	AltBar2 = "AltBar",
	Treehouse1 = "Treehouse",
	Treehouse2 = "Treehouse",
	Hotel1 = "Hotel",
	Hotel2 = "Hotel",
	Hotel3 = "Hotel",
	SchoolL2_1 = "SchoolL2",
	SchoolL2_2 = "SchoolL2",
	HotelL2_1 = "HotelL2",
	HotelL2_2 = "HotelL2",
} :: { [string]: V1Building })

local PLATE_STEP: { [string]: number } = table.freeze({
	School1 = 1,
	School2 = 2,
	School3 = 3,
	AltBar1 = 1,
	AltBar2 = 2,
	Treehouse1 = 1,
	Treehouse2 = 2,
	Hotel1 = 1,
	Hotel2 = 2,
	Hotel3 = 3,
	SchoolL2_1 = 1,
	SchoolL2_2 = 2,
	HotelL2_1 = 1,
	HotelL2_2 = 2,
})

return table.freeze({
	Plates = V1_PLATES,
	PlateBuilding = PLATE_BUILDING,
	PlateStep = PLATE_STEP,
})
