--!strict
-- Mult (Types) : contrat des achats qui multiplient la recette (DEC-172, DEC-173 variante D(a)) : forme de Config/EconomyMult, clés d'achat, résultat de Utilities/MultRules. Propriétaire : lead-luau-developer.
--
-- Écrit AVANT que d'autres agents codent contre lui (lot 1 de docs/design/BRANCHEMENT_DEC172.md). Aucun service ne lit
-- encore MultRules : Features.MultiplicativeBuys = false.
--
-- Clés d'achat (chaînes, une par objet réel ; Opener et Keys de chaque palier de Config/EconomyMult) :
--   "CARNET"                    fin du Réveil (onboarding.phase = "FreeBuild"), comme RenownTier ;
--   "UP:<Genre>/<Ligne>#<n>"    au moins n pastilles sur la ligne ; installation fixe (WelcomeSign, Counter, SmallSpots,
--                               Groomer : UpgradeRules.FixtureIds) lue sous sa clé, sinon PREMIER objet du genre (plus
--                               petit identifiant), comme RenownTier. Niveaux du guichet : ligne "Level" ;
--   "LVL:<Genre>#<n>"           premier objet du genre (bâtiment ou remontée) au niveau n ou plus (téléski niv. 3...) ;
--   "CREW:<Poste>/Hire"         poste embauché ; "CREW:<Poste>/<Qualité>#<n>" au moins n pastilles (Speed, Kindness, Extra) ;
--   "BUILD:<Genre>"             au moins un bâtiment vivant de ce genre (petits endroits : un par genre) ;
--   "V1:<Plaque>"               plaque de la V1 (V1Save) ; "GC:<Bloc>" bloc du grand chalet (SummitRules) ;
--   "AC:<Refuge|Lake>#<n>"      morceau n d'un chalet de l'après-chalet (AfterChaletRules) ;
--   "VIL:<Plaque>"              plaque du village (VillageRules.HasId) ; "VLV:<Niveau>" niveau d'un commerce
--                               (VillageLevelRules) ; "LOT:<n>" lotissement n (VillageRules.HasLot).
-- Toute autre clé (apparences, styles, constructions libres) n'est PAS reconnue : jamais possédée (fermé par défaut).
-- Rien n'est sauvegardé en plus : tout se déduit du profil (aucune version de schéma).

-- Un palier de Config/EconomyMult. Opener et Keys sont ajoutés par le générateur de l'économie (lot 0, attribution aux
-- objets réels) ; absents : le palier reste FERMÉ et aucun achat n'y compte (facteur 1, aucun effet en jeu).
export type MultTierSpec = {
	Tier: number, -- 1..n, consécutifs
	Jump: number, -- saut de l'ouvreur sur toute la recette (> 1)
	Gain: number, -- bonus SEUL typique du palier (valeur de repli d'une clé absente de Gains) ; >= 0
	RealGain: number, -- gain visible visé, base du jeu comprise (information, jamais lu pour l'argent)
	Purchases: number, -- = #Prices
	OpenerPrice: number, -- prix de l'ouvreur (euros entiers, DEC-126)
	Prices: { number }, -- prix des achats du palier, croissants, entiers, <= MaxPrice
	Opener: string?, -- clé d'achat de l'ouvreur
	-- DEC-183 : palier SANS ouvreur, ouvert quand cette part (0..1] des achats hors chalet (clés GC: et AC: exclues) du palier
	-- d'avant est possédée ; Jump est alors offert à l'ouverture.
	OpenShare: number?,
	Keys: { string }?, -- clés d'achat alignées sur Prices (Keys[i] coûte Prices[i])
	-- Lot 0 bis (Config Version 2) : bonus SEUL de chaque clé (recette × (1 + Gains[clé])), calé objet par objet sur la
	-- croissance de la base du jeu ; >= 0. Clé absente : Gain du palier.
	Gains: { [string]: number }?,
}

export type EconomyMultConfig = {
	Version: number,
	Base: { Growth: number, SaturationPurchases: number },
	MaxPrice: number,
	Items: { NightAndVipUseBonus: boolean, IncomePerMinuteExcludesBonus: boolean },
	Tiers: { MultTierSpec },
	-- DEC-183 : étages du grand chalet, achats à part (×Multiplier chacun quand possédé), vendus à partir de SaleTier.
	Chalet: { MultChaletSpec }?,
}

export type MultChaletSpec = {
	Key: string,
	Price: number,
	Multiplier: number,
	SaleTier: number,
}

-- Place d'une clé dans la Config : palier, rang (0 = ouvreur, 1..Purchases = achat), prix, multiplicateur de recette
-- apporté (Jump pour l'ouvreur, 1 + Gain pour un achat) et part ajoutée (Jump − 1 ou Gain, lue telle quelle pour
-- l'affichage : pas de perte d'arrondi de « 1 + Gain − 1 »).
export type MultSlot = {
	tier: number,
	index: number,
	price: number,
	multiplier: number,
	bonus: number,
}

-- Résultat de MultRules.Compute (MET_Debug, attribut MultTier du lot 5).
export type MultInfo = {
	tier: number, -- dernier palier d'une suite consécutive d'ouvreurs possédés (0 au départ)
	factor: number, -- produit des Jump ouverts × produit des (1 + Gain) des achats possédés des paliers ouverts, [1, 1e12]
	owned: number, -- achats possédés comptés (ouvreurs non compris)
	floor: number, -- DEC-183 : plancher de prix (prix de l'échelle au rang actuel du palier ouvert ; 0 palier 0)
}

return {}
