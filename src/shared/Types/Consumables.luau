--!strict
-- Consumables (types) : contrat du contrôleur client des objets à lancer (potions, aurore, radio ; COFFRES_V7 §4, §5, §7, DEC-136 point 2) : vue (view-model) lue par l'interface et résultat d'une demande. Propriétaire : lead-luau-developer.
-- Module PUR. Construction : Utilities/ConsumableViewRules.Build (testé par tests/unit/ConsumableView.spec).
-- Contrôleur : Controllers/ConsumablesController (Use, GetView, Changed, Result, RadioGifted). Serveur :
-- Services/ItemsV7Service (Remote ConsumableUse, attributs), Services/ChestBonusService (AuroraGift).
--
-- CONTRAT POUR L'INTERFACE (ui-ux) :
-- - Tout vient d'attributs publiés par le serveur : la vue est un AFFICHAGE. `canUse` / `blocked` reprennent les règles
--   du serveur (PotionRules.Drink, AuroraRules.CanStart) : un refus local évite un aller-retour, mais seul le serveur
--   décide (ActionResult). Les textes sont écrits d'après les codes (UI/Strings), jamais envoyés par le serveur.
-- - Heures : secondes UNIX du SERVEUR (os.time()). Comparer avec ConsumablesController.Now()
--   (Workspace:GetServerTimeNow()). `remaining` est figé à la construction de la vue : pour un compte à rebours fluide,
--   recalculer `endsAt - Now()` à l'affichage.

-- Code d'un refus (local ou du serveur) :
--   "Unavailable" : ItemsV7 éteint pour ce joueur ; "NoCharge" : aucune charge ; "CupsFull" : déjà 2 tasses ;
--   "AtMax" : effet déjà à 30 min ; "Recharging" : aurore du joueur en recharge (4 h) ; "Active" : une aurore brille déjà
--   sur le serveur ; "SkyResting" : ciel calme après une aurore (20 min) ; "Empty" : rien à lancer (aurore ni offerte ni
--   possédée) ; "Pending" : une demande attend déjà sa réponse (local seulement) ; "Busy" : trop de demandes (serveur) ;
--   "NotLoaded" : profil pas encore chargé (serveur) ; "UnknownPotion" / "Invalid" : identifiant refusé.
export type UseRefusal = string

-- Une potion du catalogue (ordre figé : chocolat, thermos, affiche).
export type PotionView = {
	id: string, -- "PotionLuckCocoa" | "PotionSpeed" | "PosterAdvert"
	effect: "Cocoa" | "Speed" | "Poster",
	charges: number, -- charges possédées (0..15)
	active: boolean, -- effet en cours (chocolat : au moins une tasse)
	endsAt: number, -- fin de l'effet (chocolat : la tasse qui finit le plus tard), 0 = aucun
	remaining: number, -- secondes restantes à la construction de la vue (0 = aucun)
	stepSeconds: number, -- durée ajoutée par une charge (10 min chocolat et thermos, 15 min affiche)
	maxSeconds: number, -- durée maximale cumulée (chocolat : une tasse = 10 min ; thermos, affiche : 30 min)
	canUse: boolean, -- une charge serait acceptée maintenant (mêmes règles que le serveur)
	blocked: UseRefusal?, -- raison si canUse = false
}

-- Minuteur d'un effet actif (pour le HUD), trié par fin croissante.
export type TimerView = {
	id: string, -- identifiant de la potion
	effect: "Cocoa" | "Speed" | "Poster",
	cup: number?, -- chocolat : tasse 1 ou 2
	endsAt: number,
	remaining: number,
	totalSeconds: number, -- pour une jauge : durée d'une charge (chocolat) ou durée maximale (thermos, affiche)
}

export type AuroraView = {
	owned: boolean, -- aurore du catalogue possédée (SkyAurora)
	gift: boolean, -- une aurore OFFERTE par un coffre est prête (lancée en premier)
	rechargeEndsAt: number, -- retour de la charge du catalogue (0 = prête ou non possédée)
	skyActive: boolean, -- une aurore brille sur le serveur
	skyEndsAt: number, -- fin de l'aurore du serveur (0 = aucune)
	calmUntil: number, -- fin du ciel calme (aucune nouvelle aurore avant)
	ownerName: string, -- DisplayName de qui a lancé l'aurore en cours ("" = aucune ; "?" = joueur parti)
	canLaunch: boolean,
	blocked: UseRefusal?,
	waitSeconds: number, -- secondes avant de pouvoir lancer (0 = maintenant ou jamais)
}

export type RadioView = {
	owned: boolean, -- radio de la station possédée : les clients paient +10 %
	giftAt: number?, -- heure serveur du DON par la progression, pendant la session du don seulement
	spendFactor: number, -- facteur affiché de la recette des clients (radio × affiche × soir × passes), 1 sinon
}

export type ViewModel = {
	available: boolean, -- ItemsV7 allumé pour ce joueur (attributs publiés) ; false : tout le reste est vide / faux
	now: number, -- heure serveur de construction
	potions: { PotionView }, -- toujours les 3, ordre figé
	owned: { PotionView }, -- celles qui ont au moins une charge
	timers: { TimerView },
	cocoaCups: number, -- tasses actives (0..2)
	aurora: AuroraView,
	radio: RadioView,
}

-- Entrée de Build : valeurs BRUTES des attributs (non vérifiées ; Build les nettoie).
export type Snapshot = {
	potionCharges: unknown, -- Player PotionCharges (string « a|b|c »), absent = ItemsV7 éteint
	cocoaEnds: unknown, -- Player CocoaEnds (« e1|e2 »)
	speedEnds: unknown, -- Player SpeedPotionEnds
	posterEnds: unknown, -- Player PosterEnds
	auroraNext: unknown, -- Player AuroraNext
	auroraOwned: unknown, -- Player AuroraOwned
	auroraGift: unknown, -- Player AuroraGift (ChestBonusService)
	radioOwned: unknown, -- Player RadioOwned
	radioGiftAt: unknown, -- Player RadioGiftAt
	spendFactor: unknown, -- Player SpendFactor
	skyUntil: unknown, -- Workspace AuroraUntil
	skyCalmUntil: unknown, -- Workspace AuroraCalmUntil
	skyOwner: unknown, -- Workspace AuroraOwner
}

-- Réponse du serveur à une demande (signal ConsumablesController.Result), ou refus local (Use).
export type UseResult = {
	item: string?, -- absent pour "Busy" (seau de Net : la demande n'a pas été lue)
	ok: boolean,
	error: UseRefusal?,
	endsAt: number?, -- fin du nouvel effet (potion) ou de l'aurore lancée
	waitSeconds: number?, -- refus d'aurore : secondes avant de réessayer
}

return {}
