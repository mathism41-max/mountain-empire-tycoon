--!strict
-- Renown : contrats de la courbe B « paliers de renommée » (DEC-093, DEC-095, DEC-096 ; docs/design/ARGENT_QUI_ACCELERE.md
-- v2.1 §17 à §26) : champ `rn` du profil au schéma v18, boosts gagnés, résultat de la migration. Propriétaire :
-- lead-luau-developer.
-- Le schéma v17 est pris par le champ `ac` (chalets 2 et 3, DEC-092) : la courbe B est le schéma v18, puis v20 depuis
-- le schéma v19 (collection v6 protégée : versions par paires, voir Renown.IsCurveB).
-- Le champ `rn` n'existe QUE dans un profil v18, et un profil n'est v18 QUE si Config/EconomyRenown.Enabled = true au
-- chargement (migration v17 -> v18 dans le même UpdateAsync). Avec Enabled = false, `rn` est nil et rien ne change.
-- Règles pures : Utilities/RenownRules (argent, migration, codage) et Utilities/RenownTier (palier, affluence).

-- Copie des 5 valeurs d'avant la migration (relecture QA MA4) : CENTIMES de la forme v17, plus le facteur appliqué
-- (sert à défaire la conversion des prix payés à la restauration, RenownRules.Restore).
export type RenownBackup = {
	cents: number, -- solde v17 (centimes)
	totalEarned: number, -- stats.totalEarned v17 (centimes)
	customerEarned: number, -- stats.customerEarned v17 (centimes)
	bonusEarned: number, -- stats.bonusEarned v17 (centimes)
	version: number, -- 17
	factor: number, -- F(t) appliqué au solde et aux prix payés (>= 1)
}

-- Restes en CENTIMES (0..99) des 3 cumuls tenus en EUROS entiers au schéma v18 (MA1, Guards.StatsUnitCents = 100).
export type EarnedRest = { total: number, customer: number, bonus: number }

-- Boosts gagnés en jeu ×3 / ×4 / ×5 (EconomyRenown.Boosts.Earned ; D11 : jamais vendus). Le plus fort en cours
-- s'applique ; les autres attendent en réserve. Au plus Boosts.DailyCapSeconds par jour UTC (en plus de la Fête).
export type EarnedBoosts = {
	stock: { number }, -- réserve, dans l'ordre de Boosts.Earned (×3, ×4, ×5), entiers 0..Refonte MaxBoostStock
	active: number, -- multiplicateur du boost gagné en cours (0 = aucun)
	endsAt: number, -- os.time() de fin du boost gagné en cours (0 = aucun)
	day: number, -- jour UTC (os.time() // 86 400) du compteur `used`
	used: number, -- secondes de boost gagné lancées ce jour-là (0..DailyCapSeconds)
}

-- Champ `rn` en mémoire (serveur). Propriétaires : EconomyService (rest, tier), BoostService (boosts), service des
-- niveaux sans fin (endless, lot de la bascule) ; migration : PlayerData (une seule fois).
export type RenownData = {
	migratedAt: number, -- os.time() de la migration v17 -> v18 (0 = profil créé directement en v18)
	backup: RenownBackup?, -- nil pour un profil créé en v18 (rien à restaurer)
	rest: EarnedRest,
	tier: number, -- palier AFFICHÉ (0..10), recalculé au chargement et après chaque achat, SANS autorité (m4)
	endless: { number }, -- niveaux sans fin achetés par ligne (ordre EconomyRenown.EndlessLines), entiers >= 0
	boosts: EarnedBoosts,
}

-- Valeurs d'argent d'un profil v17 (entrée de la migration) et v18 (sortie). Les cumuls de sortie sont en EUROS
-- entiers avec leur reste en centimes.
export type MoneyBefore = { cents: number, totalEarned: number, customerEarned: number, bonusEarned: number }

export type MoneyAfter = {
	cents: number, -- solde v18 (centimes), 0..Guards.MaxCents
	totalEarned: number, -- EUROS entiers
	customerEarned: number, -- EUROS entiers
	bonusEarned: number, -- EUROS entiers
	rest: EarnedRest,
	factor: number, -- F(t) (>= 1)
	minutes: number, -- t équivalent (minutes du joueur central), borné à la table
	totalCents: number, -- nouveau totalEarned en centimes (avant passage en euros)
}

-- Résultat d'une remontée du palier (RenownTier.Compute) : palier, renommée, affluence, après-chalet, facteur total.
export type TierInfo = {
	tier: number, -- 0..10 (ouvreurs consécutifs acquis)
	renown: number, -- Tiers[tier].affluence (multiplicateur de clients par skieur visible ; renommée SEULE, DEC-098 A)
	archLevel: number, -- niveau de l'arche (pastilles du panneau d'accueil, RenownTier.ArchLevel ; DEC-143)
	quarterPct: number, -- Q : % de visiteurs des quartiers ouverts PAR L'ARCHE (RenownTier.QuarterPct ; DEC-144)
	points: number, -- points d'affluence possédés (niveaux sans fin + achats d'après-chalet qui rapportent)
	afterChaletPct: number, -- + % de recette de l'après-chalet possédé
	-- renommée × (1 + Q / 100) × (1 + points) × (1 + afterChaletPct / 100) : multiplicateur de TOUTE recette client
	-- (jamais du taux d'arrivée) ; entre dans R_ref de la garde earnRate (EconomyRules.RenownReferenceCents)
	factor: number,
}

local Renown = {}

-- Version du schéma qui a introduit la courbe B (profils migrés avant le schéma v19).
Renown.SchemaVersion = 18
Renown.SchemaFrom = 17
-- Schéma v19 (collection v6 protégée, DEC-097 point 29) : les versions vont désormais PAR PAIRES. Impaire = économie
-- d'avant la courbe B (17, 19), paire >= 18 = courbe B (18, 20). Version courante : 19 si EconomyRenown.Enabled est
-- faux, 20 sinon. Schéma v21 / v22 (modèles de station, DEC-098) : nouvelle paire, version courante 21 ou 22.
-- Schéma v23 / v24 (catalogue v7, COFFRES_V7 §11.2) : nouvelle paire, version courante 23 ou 24.
-- CurrentSchemaFrom : plus haute version d'avant la courbe B qu'une copie `rn.b` peut porter (23 -> 24).
Renown.CurrentSchemaVersion = 24
Renown.CurrentSchemaFrom = 23

-- La version porte-t-elle la courbe B (`rn`, cumuls en euros, plafond Guards.MaxCents) ? 18, 20, 22…
function Renown.IsCurveB(version: number): boolean
	return version >= Renown.SchemaVersion and version % 2 == 0
end

return table.freeze(Renown)
