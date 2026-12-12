--!strict
-- NoveltyQueue : valeurs de la file d'attente UNIQUE des nouveautés du début (DEC-157 point 5, DEC-158) : écart entre deux nouveautés, calme après les grands moments, absence, priorités par nouveauté. Propriétaire : lead-luau-developer (valeurs réglables avec ui-ux et game-economy-designer).
--
-- Lu par Utilities/NoveltyQueueRules (pur, tests/unit/NoveltyQueue.spec) et Controllers/NoveltyQueue (client).
-- Rien ici ne touche l'argent, les prix ni le rythme des achats (DEC-158) : seules les APPARITIONS des nouveautés sont
-- décalées. Une nouveauté qui attend ne bloque jamais le jeu (le bouton reste utilisable, la plaque reste achetable).
--
-- Identifiants : « Famille:Nom » ou nom simple. Réglage cherché d'abord par identifiant exact (Entries), puis par
-- famille (texte avant « : », Families), sinon Default.
-- - Guides du projecteur (Utilities/SpotlightRules.Notions) : leur identifiant tel quel (« HintPad »…).
-- - Guides (Utilities/GuideSeenRules.Ids) : leur identifiant (« GuideBuild », « TabCrew »…).
-- - « Carousel » : carrousel de prise en main (UI/Onboarding) ; « Card:<n> » : cartes du carrousel au bon moment (à venir).
-- - « Marcel:<id> » : répliques de Marcel (M1 à M10, MarcelChest, Summit) ; « Reveal:<clé> » : bouton révélé du HUD.
-- - « DailyGift » : ouverture automatique du cadeau du jour (×2) ; « MarcelChest » : réplique + scène du coffre de Marcel.
-- - « StartKitSecrets » : la clé et les 3 secrets de Steve se signalent (scintillement, clochette, reflet) ;
--   « Help:<situation> » : aides futures quand le joueur est bloqué (lueur, manette dessinée ; DEC-157 point 6).
--
-- Choix (DEC-158, message du coordinateur du 2026-12-11, déroulé des 5 premières minutes validé) :
-- - une nouveauté « rythmée » (paced) par minute au plus (MinGapSeconds = 60) ;
-- - calme de 60 s après la cinématique de l'héritage, le coffre de Marcel et le carnet (bas de la fourchette 60-90 s
--   de DEC-158 : « une minute de calme » validée, 2:08-3:08 dans le nouveau début ; garde-fou du joueur rapide tenu,
--   NoveltyQueue.spec) ;
-- - les GESTES de base du début (plaque, guichet) et les 2es étapes d'un même guide ne sont pas rythmés : ils ne
--   sont pas des « nouveautés à espacer », ce sont les seules actions possibles à cet instant ; ils restent seuls à
--   l'écran et jamais pendant la réparation, la cinématique ni un calme ;
-- - joueur absent (aucune entrée depuis AbsentSeconds, ou fenêtre du jeu en arrière-plan) : file en pause.

export type Entry = {
	priority: number, -- plus grand = passe d'abord
	paced: boolean, -- compte dans l'écart d'une minute et le respecte
	hold: number?, -- s : la place se libère toute seule après ce temps (réplique, bouton révélé : pas de Finish)
	maxWait: number?, -- s d'attente au-delà desquelles l'écart d'une minute ne s'applique plus (jamais le calme)
	follows: string?, -- identifiant dont celle-ci est l'étape suivante : pas d'écart si elle vient juste après
	calmAfter: string?, -- source de calme lancée quand elle se termine (Finish), ex. « Chest »
	calmExempt: { [string]: boolean }?, -- sources de calme qui ne la retiennent pas (ex. Construire après le carnet)
}

export type Config = {
	MinGapSeconds: number, -- écart minimal entre deux nouveautés rythmées
	FollowWindowSeconds: number, -- « étape suivante » : au plus ce temps après la fin de la précédente
	SettleSeconds: number, -- une demande attend au moins ce temps (toutes les demandes du même instant sont vues)
	StaleSeconds: number, -- demande non renouvelée depuis ce temps : retirée (l'écran ne la veut plus)
	MaxHoldSeconds: number, -- une nouveauté à l'écran depuis ce temps libère la place (jamais de file bloquée)
	AbsentSeconds: number, -- aucune entrée depuis ce temps : joueur absent, file en pause
	RepairTailSeconds: number, -- après « HeritageRepaired » (lanternes), la réparation compte encore ce temps au plus
	Calm: { [string]: number }, -- source -> secondes de calme (Heritage, Chest, Notebook)
	Default: Entry,
	Families: { [string]: Entry },
	Entries: { [string]: Entry },
}

local function entry(value: Entry): Entry
	if value.calmExempt then
		table.freeze(value.calmExempt :: any)
	end
	return table.freeze(value) :: Entry
end

local NoveltyQueue: Config = {
	MinGapSeconds = 60,
	FollowWindowSeconds = 30,
	SettleSeconds = 0.5,
	StaleSeconds = 2,
	MaxHoldSeconds = 120,
	AbsentSeconds = 60,
	RepairTailSeconds = 25,
	Calm = table.freeze({
		Heritage = 60, -- fin de la cinématique « L'héritage » (cap de la réparation)
		Chest = 60, -- fin de la scène du coffre de Marcel
		Notebook = 60, -- carnet de Steve (construction libre ouverte)
	}),
	Default = entry({ priority = 40, paced = true }),
	Families = table.freeze({
		-- Répliques de Marcel : jamais retardées d'une minute (elles accompagnent un geste), une à la fois.
		Marcel = entry({ priority = 20, paced = false, hold = 7 }),
		-- Bouton du HUD révélé (nom affiché 2 s) : nouveauté rythmée.
		Reveal = entry({ priority = 45, paced = true, hold = 3 }),
		-- 1re ouverture d'un onglet (projecteur sur la page) : rythmée (« jamais deux projecteurs de suite »).
		Tab = entry({ priority = 50, paced = true }),
		-- Cartes du carrousel au bon moment (à venir) : rythmées.
		Card = entry({ priority = 30, paced = true }),
		-- Aides quand le joueur est bloqué (à venir) : elles répondent à un blocage, pas d'écart d'une minute.
		Help = entry({ priority = 95, paced = false }),
	}),
	Entries = table.freeze({
		-- Gestes de base (guides obligatoires 1 et 2, DEC-157 point 7).
		HintPad = entry({ priority = 100, paced = false }),
		HintServe = entry({ priority = 100, paced = false }),
		GuideFirstBuy = entry({ priority = 90, paced = false }), -- 1er achat avec l'argent des clients (à venir)
		-- Arbre des Améliorations (guide obligatoire 6) : bouton Ma station, puis 1re branche (étape suivante).
		HintSkillOpen = entry({ priority = 70, paced = true }),
		HintSkill = entry({ priority = 90, paced = false, follows = "HintSkillOpen" }),
		-- Construire au carnet (guide obligatoire 5) : c'est la suite du carnet, le calme du carnet ne le retient pas.
		GuideBuild = entry({ priority = 70, paced = true, calmExempt = { Notebook = true } }),
		GuideBuildPlace = entry({
			priority = 90,
			paced = false,
			follows = "GuideBuild",
			calmExempt = { Notebook = true },
		}),
		-- Tuile « Construire » révélée au carnet (nom + pastille) : même moment que le carnet, ni écart ni calme.
		["Reveal:Build"] = entry({ priority = 75, paced = false, hold = 3, calmExempt = { Notebook = true } }),
		-- Nouveau début, interface bouton par bouton (UI/HudRevealRules, docs/ui/NOUVEAU_DEBUT_INTERFACE.md §5) : après
		-- l'accueil, Quêtes d'abord (DEC-158 : « vers 3:00 la 1re quête »), avant le carrousel (55) ; Carte et
		-- Améliorations gardent la famille Reveal (45), une par minute.
		["Reveal:Journal"] = entry({ priority = 56, paced = true, hold = 3 }),
		-- Test PS5 du 2026-12-11 : présentation du bouton qui vient d'apparaître (écran grisé, une phrase) : c'est la suite
		-- de son apparition, pas une nouveauté de plus (ni écart d'une minute, ni calme du carnet pour Construire).
		HintTileJournal = entry({ priority = 85, paced = false }),
		HintTileMap = entry({ priority = 85, paced = false }),
		HintTileStation = entry({ priority = 85, paced = false }),
		HintTileBuild = entry({ priority = 85, paced = false, calmExempt = { Notebook = true } }),
		-- Coffre de Marcel (guide obligatoire 4) : réplique puis scène ; 60 s de calme ensuite.
		MarcelChest = entry({ priority = 80, paced = true, calmAfter = "Chest" }),
		-- Autres guides du projecteur existants (seulement juste à temps).
		HintHire = entry({ priority = 50, paced = true }),
		HintUpgrade = entry({ priority = 50, paced = true }),
		HintCapacity = entry({ priority = 50, paced = true }),
		-- Fenêtres qui s'ouvrent seules : cadeau ×2 (attend au plus 2 min l'écart), carrousel.
		DailyGift = entry({ priority = 60, paced = true, maxWait = 120 }),
		Carousel = entry({ priority = 55, paced = true }),
		-- Clé et secrets de Steve : signalés après 3:00 (DEC-158, carte point 1) ; la place est rendue après 5 s.
		StartKitSecrets = entry({ priority = 35, paced = true, hold = 5 }),
	}),
}

return table.freeze(NoveltyQueue)
