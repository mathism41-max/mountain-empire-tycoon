--!strict
-- Equipment (Config) : objets ÉQUIPABLES de la barre du bas (mains libres, skis d'Émile ; d'autres objets plus tard) : ordre des places, glyphe de repli, attribut de possession, choix automatique au gain (demande du créateur, 2026-12-09). Propriétaire : lead-luau-developer.
--
-- Demande du créateur (test sur PC, 2026-12-09) : « les skis dans notre petit inventaire du bas ; on peut équiper la
-- main ou le ski, ou d'autres objets que l'on pourrait mettre dans l'inventaire et les enlever à notre guise ».
-- - Une liste d'objets équipables, pas un cas spécial des skis : la place 1 est toujours les mains libres (`Default`),
--   les suivantes viennent dans l'ordre de `Items`, seulement si le joueur possède l'objet (attribut booléen du Player
--   posé par le serveur ; nil = toujours possédé). `MaxSlots` places au plus.
-- - `equipOnGain` : l'objet est choisi automatiquement quand le joueur le reçoit (skis : chaussés comme avant).
-- - Le choix n'est PAS sauvegardé : à chaque session, l'objet `equipOnGain` possédé est repris (skis chaussés).
-- Règles pures : Utilities/EquipRules (tests/unit/Equip.spec). Branchement : Controllers/EquipController (effet de
-- chaque objet : table EFFECTS) ; affichage : UI/EquipBar ; noms : UI/Strings.Equip.Items[id].
-- Ajouter un objet : une entrée ici (id unique), son nom dans Strings.Equip.Items, son effet dans EquipController.

export type ItemSpec = {
	id: string,
	glyph: string, -- repli tant que l'Art n'a pas d'icône (emoji)
	icon: string?, -- clé de UI/Icons (prioritaire sur le glyphe si elle existe)
	ownedAttribute: string?, -- attribut booléen du Player qui dit la possession (nil : toujours possédé)
	equipOnGain: boolean, -- choisi automatiquement quand le joueur le reçoit
}

export type EquipmentConfig = {
	Default: string, -- objet toujours présent en place 1 (mains libres)
	MaxSlots: number, -- places de la barre (touches 1 à 6 au clavier)
	-- QA M1 (2026-12-09) : au-dessus de cette vitesse de glisse (studs/s, skis chaussés), le joueur ne change pas
	-- d'objet (R2 est aussi « accélérer » de la dameuse et de la motoneige : un appui réflexe en pleine descente ne
	-- doit pas déchausser). Proche de la marche (Config/Movement.BaseWalkSpeed = 20) : 16 = 80 % ; à l'arrêt ou en
	-- glissant au pas, le choix passe. Règle : EquipRules.CanSwitch.
	SwitchMaxSpeed: number,
	Items: { ItemSpec },
}

local Equipment: EquipmentConfig = {
	Default = "Hand",
	MaxSlots = 6,
	SwitchMaxSpeed = 16,
	Items = {
		table.freeze({
			id = "Hand",
			glyph = "\u{270B}", -- main levée
			icon = nil,
			ownedAttribute = nil,
			equipOnGain = false,
		}),
		table.freeze({
			id = "Skis",
			glyph = "\u{1F3BF}", -- skis
			icon = "SkiRack",
			ownedAttribute = "SkisOwned", -- Types/ClientContract.PlayerAttributes.SkisOwned (SkiService)
			equipOnGain = true,
		}),
	},
}

table.freeze(Equipment.Items)
table.freeze(Equipment)

assert(Equipment.Items[1].id == Equipment.Default, "[Config.Equipment] place 1 = objet par défaut (mains libres)")
assert(#Equipment.Items <= Equipment.MaxSlots, "[Config.Equipment] plus d'objets que de places")
assert(Equipment.SwitchMaxSpeed > 0, "[Config.Equipment] vitesse de changement d'objet positive")

return Equipment
