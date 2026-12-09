--!strict
-- VillageLevels (Types) : contrat des niveaux 2 et 3 des commerces du village (DEC-087, docs/design/VILLAGE_NIVEAUX.md) entre VillageService (serveur, autorité), la simulation et l'interface (ui-ux, lecture seule). Propriétaire : lead-luau-developer.
--
-- Valeurs : Config/EconomyVillage.Levels (12 plaques, ordre = bits du champ `vn`, schéma v15). Règles pures :
-- Utilities/VillageLevelRules. Aspect : Config/Village.Levels (pièces du kit village, blocs de secours).
--
-- Sauvegarde : `vn` = un entier 0..4095 (bit n − 1 = plaque de niveau n). Écrit par VillageService SEULEMENT.
-- Plaque au sol : Model Station/Pad_Village_N<n> (mêmes attributs que les plaques du village, ClientContract.
-- PadAttributes) : PadId « Village_N<n> », Price (centimes), State "Open" | "Locked", Condition "" | "Clients<N>"
-- (« 45 000 clients », texte de l'ui-ux) | "Needs" (niveau d'avant pas fini : jamais montré), Icon "Village",
-- VillageLevel = identifiant de la plaque (Config/EconomyVillage.Levels[n].id). Achat par la Remote PadBuy(padId).
-- Attribut Player : VillageLevels (`vn`). ProgressEvent : « VillageLevel » (plate = identifiant, count = plaques de
-- niveau possédées 1..12, level = niveau atteint par le commerce s'il est fini, sinon nil).

-- Plaque de niveau visible (VillageLevelRules.Visible) : une seule par commerce (le prochain niveau ou la prochaine
-- étape), grise tant que le N-ième client n'est pas atteint.
export type LevelPlate = {
	index: number, -- rang dans Config/EconomyVillage.Levels (bit n − 1 de `vn`)
	id: string, -- Config/EconomyVillage.Levels[index].id
	building: string, -- commerce : "Cafe" | "Shop1" | "Shop2" | "Shop3" | "Resto"
	padId: string, -- « Village_N<index> »
	price: number, -- CENTIMES (Config)
	state: "Open" | "Locked",
	condition: string, -- "" (ouverte) | "Clients<N>"
}

-- Niveau atteint par un commerce (VillageLevelRules.LevelOf) : 0 = pas construit, 1 = construit (toutes les étapes du
-- village), 2 ou 3 = niveau acheté et FINI (2e étape comprise).
export type ShopLevel = number

-- Refus d'un achat de niveau (ActionResult / réponse PadBuy) : "NotLoaded", "NotOwner", "Maintenance", "Busy",
-- "Invalid" (identifiant), "Owned", "Locked" (niveau d'avant pas fini ou N-ième client pas atteint), "Funds", "TooFar".
export type LevelRefusal = string

return {}
