--!strict
-- ChestBonus (types) : contrat des bonus des coffres (DEC-136 point 2, docs/design/BONUS_COFFRES.md) : un coffre ouvert = 1 objet + 1 bonus tiré dans la table du coffre ; tables, repli en éclats, plafond d'argent du jour, bon de réduction, état sauvegardé et vues envoyées au client. Propriétaire : lead-luau-developer.
-- Module PUR. Valeurs : Config/EconomyShop.ChestBonus (simulées par tools/validation/economy_chest_bonus_sim.py, contrôle
-- K5 = recopie exacte). Règles : Utilities/ChestBonusRules. Service : Services/ChestBonusService.
--
-- CONTRAT CLIENT (écran « Détails » et révélation de l'arène, ui-ux) :
-- - Types/Chest.OddsView.bonus : BonusView (liste DU JOUEUR, à cet instant : un bonus qui ne peut pas servir y est déjà
--   remplacé par ses éclats, avec la raison). Le tirage suit EXACTEMENT cette liste (mêmes règles, même état : le
--   contexte est pris AVANT l'écriture de l'objet du coffre, QA-B1 ; l'objet tiré ne change jamais le bonus). Seul
--   écart possible : un bonus de potion dont les charges, ajoutées à celles des objets du même lot, dépasseraient la
--   borne du format (15) devient son repli, raison "Full" (ChestBonusRules.FitPotion ; lot de 10, très improbable).
-- - Types/Chest.OpenPayload.bonuses : un BonusResult par coffre, dans l'ordre de `results`.
-- - Le client écrit les textes d'après les clés (UI/Strings) et les chiffres de Config/EconomyShop.ChestBonus ; il ne
--   calcule aucune chance et n'envoie jamais de bonus, de prix ni de montant.

-- Clé d'un bonus (clé de Config/EconomyShop.ChestBonus.Bonuses ; publiée au client : ne jamais renommer).
export type BonusKey = string

-- Effet d'un bonus :
--   "Boost"  : `amount` boosts gratuits `target` ("Party" | "Speed") rangés dans la réserve (BoostService, 5 au plus) ;
--              Grande Fête = 2 charges de Fête.
--   "Potion" : `amount` charges de la potion `target` (identifiant du catalogue), lancées hors du sac (Remote
--              ConsumableUse) ; la potion N'EST PAS marquée possédée (album et collection inchangés).
--   "Aurora" : une aurore boréale prête (charge offerte, une au plus), lancée par ConsumableUse("SkyAurora").
--   "Coupon" : bon de −CouponPct % sur la prochaine étape de bâtiment, CouponPlaySeconds de jeu en ligne.
--   "Shards" : `amount` éclats.
export type BonusEffect = "Boost" | "Potion" | "Aurora" | "Coupon" | "Shards"

export type BonusSpec = {
	effect: BonusEffect,
	target: string, -- "Party" | "Speed" (Boost), identifiant de potion (Potion), "" sinon
	amount: number, -- nombre de boosts, de charges ou d'éclats ; 1 pour Aurora et Coupon
	moneyTenths: number, -- dixièmes de minute de recette EN PLUS (plafond du jour) ; 0 = pas un bonus d'argent
	fallback: BonusKey?, -- bonus « Shards » donné à la place quand celui-ci ne peut pas servir (absent : Shards)
}

-- Ligne d'une table : clé du bonus et poids sur 1 000 (somme = 1 000 par table).
export type BonusLine = { bonus: BonusKey, weight: number }

-- Raison d'un remplacement par des éclats (affichée avant l'ouverture) :
--   "DailyCap" : plafond du jour des bonus d'argent atteint (DailyMoneyTenths) ;
--   "Ready"    : aurore déjà prête ;
--   "Active"   : un bon de réduction est déjà actif ;
--   "Full"     : réserve des boosts pleine, ou charges de potion au plafond ;
--   "Off"      : effet éteint pour ce joueur (Features.ItemsV7 pour potions et aurore ; bon éteint par la Config).
export type BonusReason = "DailyCap" | "Ready" | "Active" | "Full" | "Off"

-- Table à utiliser : genre affiché (Types/Chest.OddsViewKind) -> clé de Config/EconomyShop.ChestBonus.Tables.
export type TableKey = string

-- État sauvegardé (collection.chestBonus, sous-clé disque `cb` de Utilities/CollectionSave ; absent = défauts).
export type BonusState = {
	day: number, -- jour UTC (os.time() // 86 400) du compteur d'argent
	moneyTenths: number, -- dixièmes de minute de recette en plus déjà donnés par des bonus de coffre ce jour-là
	couponLeft: number, -- secondes de jeu EN LIGNE restantes au bon de réduction (0 = aucun bon)
	aurora: number, -- 1 = une aurore boréale offerte prête, 0 sinon
}

-- Contexte d'un joueur pour résoudre une ligne (ChestBonusRules.Resolve) : construit par le serveur à l'instant.
export type BonusContext = {
	now: number,
	state: BonusState,
	couponEnabled: boolean, -- Config ChestBonus.CouponEnabled (DEC-136 question c : éteint)
	itemsOn: boolean, -- FeatureGate « ItemsV7 » pour ce joueur (potions et aurore utilisables)
	auroraOwnedReady: boolean, -- aurore du catalogue possédée ET sa recharge prête (`au` <= now)
	boostRoom: { [string]: number }, -- places libres dans la réserve, par genre ("Party", "Speed")
	potionRoom: { [string]: number }, -- charges encore possibles, par potion (PotionStackMax - charges), AVANT l'objet
}

-- Ligne affichée (BonusView) : bonus de la table, chance, bonus réellement donné (éclats si remplacé) et raison.
export type BonusViewLine = {
	bonus: BonusKey, -- ligne de la table (ce que le coffre propose)
	pct: number, -- chance exacte en % (poids / 10 : un chiffre après la virgule au plus)
	give: BonusKey, -- ce que CE joueur recevrait à cet instant (= bonus, ou son repli en éclats)
	reason: BonusReason?, -- présent si remplacé
}

export type BonusView = {
	table: TableKey,
	lines: { BonusViewLine }, -- ordre de la Config ; somme des pct = 100
	moneyLeftTenths: number, -- reste du plafond du jour (dixièmes de minute)
	couponEnabled: boolean,
}

-- Résultat d'un coffre (OpenPayload.bonuses) : ligne tirée, bonus donné, raison du remplacement.
export type BonusResult = {
	bonus: BonusKey,
	give: BonusKey,
	reason: BonusReason?,
}

return {}
