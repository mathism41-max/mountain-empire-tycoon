--!strict
-- Economy : table de valeurs de l'économie de la phase 1 (données seulement, aucune logique). Propriétaire : economy-designer.
-- Référence et règles d'utilisation (arrondis, multiplicateur, hors ligne) : docs/ECONOMY_DESIGN.md.
-- Toute modification de valeur doit être suivie de : py -I tools/validation/economy_sim.py (le script lit ce fichier).
-- Montants en euros entiers. Levels[n] décrit le niveau n (1 = remis en état, 2 = rénové) ; le niveau 0 (abandonné)
-- ne rapporte rien. IncomePerMinute est le revenu TOTAL de l'élément à ce niveau (pas un supplément).
-- IncomeMultiplier (optionnel, 1 par défaut) multiplie le revenu total de la station, revenu de base compris.

export type ElementKind = "Income" | "Multiplier" | "Cosmetic"

export type ElementLevel = {
	Cost: number,
	IncomePerMinute: number,
	IncomeMultiplier: number?,
}

export type ElementConfig = {
	DisplayName: string,
	Kind: ElementKind,
	Levels: { ElementLevel },
}

export type OfflineIncomeConfig = {
	Rate: number,
	MaxSeconds: number,
}

export type EconomyConfig = {
	StartingBalance: number,
	BaseIncomePerMinute: number,
	IncomeIntervalSeconds: number,
	OfflineIncome: OfflineIncomeConfig,
	ElementOrder: { string },
	Elements: { [string]: ElementConfig },
}

local Economy: EconomyConfig = table.freeze({
	StartingBalance = 150,
	BaseIncomePerMinute = 10,
	IncomeIntervalSeconds = 2,
	OfflineIncome = table.freeze({
		Rate = 0.25,
		MaxSeconds = 7200,
	}),
	ElementOrder = table.freeze({
		"ticketBooth",
		"snackBar",
		"rentalShop",
		"surfaceLift",
		"parkingLot",
		"entranceSign",
	}),
	Elements = table.freeze({
		ticketBooth = table.freeze({
			DisplayName = "Guichet des forfaits",
			Kind = "Income" :: ElementKind,
			Levels = table.freeze({
				table.freeze({ Cost = 100, IncomePerMinute = 25 }),
				table.freeze({ Cost = 600, IncomePerMinute = 70 }),
			}),
		}),
		snackBar = table.freeze({
			DisplayName = "Buvette d'altitude",
			Kind = "Income" :: ElementKind,
			Levels = table.freeze({
				table.freeze({ Cost = 100, IncomePerMinute = 30 }),
				table.freeze({ Cost = 1800, IncomePerMinute = 125 }),
			}),
		}),
		rentalShop = table.freeze({
			DisplayName = "Cabane de location",
			Kind = "Income" :: ElementKind,
			Levels = table.freeze({
				table.freeze({ Cost = 350, IncomePerMinute = 60 }),
				table.freeze({ Cost = 3000, IncomePerMinute = 195 }),
			}),
		}),
		surfaceLift = table.freeze({
			DisplayName = "Vieux téléski",
			Kind = "Income" :: ElementKind,
			Levels = table.freeze({
				table.freeze({ Cost = 1500, IncomePerMinute = 170 }),
				table.freeze({ Cost = 7500, IncomePerMinute = 460 }),
			}),
		}),
		parkingLot = table.freeze({
			DisplayName = "Parking enneigé",
			Kind = "Multiplier" :: ElementKind,
			Levels = table.freeze({
				table.freeze({ Cost = 600, IncomePerMinute = 0, IncomeMultiplier = 1.1 }),
				table.freeze({ Cost = 3000, IncomePerMinute = 0, IncomeMultiplier = 1.25 }),
			}),
		}),
		entranceSign = table.freeze({
			DisplayName = "Panneau d'entrée",
			Kind = "Cosmetic" :: ElementKind,
			Levels = table.freeze({
				table.freeze({ Cost = 50, IncomePerMinute = 0 }),
			}),
		}),
	}),
})

return Economy
