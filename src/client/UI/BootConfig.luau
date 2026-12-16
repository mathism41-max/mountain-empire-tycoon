--!strict
-- BootConfig : version du jeu affichée et réglages de la séquence au démarrage (avertissement « flashs lumineux », écran de chargement, conseils de jeu, bouton « Jouer », bandeau « Nouveautés ») et contenu de la page « Nouveautés » (annonces « Bientôt », secrets de la vallée). Propriétaire : ui-ux.
-- Spécification : docs/ui/DEMARRAGE.md (demande du créateur du 2026-12-10, DEC-122). Valeurs PURES (aucune Instance) :
-- lues par UI/BootScreen, UI/BootRules, UI/NewsPage et UI/NewsRules, contrôlées par tests/unit/BootSequence.spec et
-- tests/unit/NewsPage.spec.
--
-- Nouvelle mise à jour publiée : changer `Version`, écrire la ligne `Strings.Boot.News[NewsId]` (+ anglais), puis
-- donner un NOUVEL identifiant `NewsId` (« News2 », « News3 »…) que le Lead déclare dans Config/Cinematics.SeenIds
-- (le serveur n'enregistre que les identifiants déclarés). Tant que `NewsId` n'est pas déclaré, le bandeau ne
-- s'affiche pas (BootRules.NewsDue le vérifie) : jamais un bandeau qui revient à chaque session.

export type TipKind = "Tip" | "Secret" | "Teaser"

-- Une astuce : texte dans Strings.Boot.Tips[id] (et Strings.Boot.English.Tips[id]).
-- `requires` : nom d'un drapeau de Config/Features qui doit être ALLUMÉ (astuce sur une fonction du jeu).
-- `untilOn` : nom d'un drapeau de Config/Features ; l'annonce « Bientôt » disparaît dès qu'il est allumé.
export type TipDef = {
	id: string,
	kind: TipKind,
	requires: string?,
	untilOn: string?,
}

-- Écran de chargement : SEULEMENT les conseils de jeu (décision du créateur du 2026-12-10 : « on garde que les
-- astuces conseils de jeu »). Les annonces « Bientôt » et les secrets vont dans la page « Nouveautés » (UI/NewsPage).
-- 2026-12-11 (chargement de 20 à 25 s voulu par le créateur, au moins 2 astuces lues) : 12 astuces au plus, dans la
-- voix du carnet de Steve, aucune révélation de l'histoire ; chacune reste 6 à 7 s (BootRules.TipSeconds).
local TIPS: { TipDef } = {
	{ id = "T01", kind = "Tip" }, -- bouton au sol qui s'allume
	{ id = "T02", kind = "Tip" }, -- traces de pas
	{ id = "T03", kind = "Tip" }, -- courir
	{ id = "T04", kind = "Tip" }, -- carnet de Steve : décorer l'accueil
	{ id = "T05", kind = "Tip" }, -- améliorer le téléski
	{ id = "T06", kind = "Tip" }, -- gains pendant l'absence
	{ id = "T07", kind = "Tip" }, -- embaucher au guichet
	{ id = "T08", kind = "Tip" }, -- étoiles de réputation
	{ id = "T09", kind = "Tip" }, -- carnet de Steve : la dameuse
	{ id = "T10", kind = "Tip" }, -- flocons et arbre de compétences
	{ id = "T11", kind = "Tip" }, -- cadeau du jour
	{ id = "T12", kind = "Tip", requires = "Quests" }, -- quêtes du jour
}

-- Page « Nouveautés », section « Bientôt » (DEC-118 « A » et « T », PLAN_ULTRA §3) : aucune date, aucun contenu payant.
-- Une annonce disparaît d'elle-même quand son drapeau `untilOn` est allumé (la fonction est sortie).
local TEASERS: { TipDef } = {
	{ id = "B01", kind = "Teaser" }, -- Grande montagne (MàJ 3)
	{ id = "B02", kind = "Teaser" }, -- sommet immense (MàJ 4)
	{ id = "B03", kind = "Teaser", untilOn = "Companions" },
	{ id = "B04", kind = "Teaser", untilOn = "Races" },
	{ id = "B05", kind = "Teaser" }, -- pannes à réparer avec cinématique
	{ id = "B06", kind = "Teaser" }, -- vue à la première personne dans les bâtiments
	{ id = "B07", kind = "Teaser", untilOn = "Evenings" },
	{ id = "B08", kind = "Teaser", untilOn = "Snowballs" },
	{ id = "B09", kind = "Teaser", untilOn = "Leaderboards" },
}

-- Page « Nouveautés », section « Secrets de la vallée » (vagues : rien de la bible §12, ni « grotte », ni « cristal »,
-- ni « Lueur »).
local SECRETS: { TipDef } = {
	{ id = "S01", kind = "Secret" },
	{ id = "S02", kind = "Secret" },
	{ id = "S03", kind = "Secret" },
	{ id = "S04", kind = "Secret" },
	{ id = "S05", kind = "Secret" },
	{ id = "S06", kind = "Secret" },
}

for _, list in { TIPS, TEASERS, SECRETS } do
	for _, tip in list do
		table.freeze(tip)
	end
end

return table.freeze({
	-- Version affichée en bas à droite de l'écran de chargement (petit, discret).
	Version = "1.0.0",
	-- « Déjà vu » du bandeau « Nouveautés » de cette version (Config/Cinematics.SeenIds) et de l'avertissement.
	NewsId = "News1",
	WarningId = "FlashWarning",
	-- Avertissement : 3 s, puis la suite toute seule SAUF si le joueur a commencé à choisir (survol, sélection).
	WarningSeconds = 3,
	-- Test PS5 du 2026-12-12 (midi) : l'avertissement « clignotait » (moins d'une seconde à l'écran, la carte se
	-- chargeait derrière et gelait les images). Les 3 s sont du temps VU (BootRules.WarningStep) : une image compte au
	-- plus WarningMaxFrameStep s ; le compte part une fois le fondu d'entrée fini. Une pression ne ferme qu'après
	-- WarningInputGuard s de lecture. Fondus d'entrée et de sortie de la carte (« Réduire les mouvements » : 0,15 s).
	WarningMaxFrameStep = 0.1,
	WarningInputGuard = 0.75,
	WarningFadeIn = 0.4,
	WarningFadeOut = 0.35,
	-- Noir de départ (le profil dit s'il faut l'avertissement) : au plus ce temps avant de montrer le chargement.
	DarkMaxSeconds = 1.2,
	-- Chargement visible au moins ce temps (titre et 1re astuce lisibles), sauf si le joueur passe (Croix, clic).
	MinLoadingSeconds = 1.6,
	-- Astuce à l'écran lisible au moins ce temps avant la fin du chargement (retour PS5 du créateur, 2026-12-10 :
	-- « trop rapide pour lire les astuces ») ; compté depuis qu'elle est visible (voile levé) ; la Croix passe.
	TipReadSeconds = 3,
	-- Astuces lues avant la fin du chargement (créateur, 2026-12-11 : « au moins 2 astuces ») : HandOff attend que la
	-- 2e astuce soit restée TipReadSeconds à l'écran (au plus MinTipsRead × 7 + 1 s ; la Croix passe toujours).
	-- Avec le chargement de 20 à 25 s du Lead, c'est déjà le cas : ce n'est qu'un filet pour un chargement court.
	MinTipsRead = 2,
	ShowTips = false, -- DEC-190 : aucune astuce au chargement (logo et barre seulement)
	-- Fondus d'une astuce à l'autre (papier calme, skill motion-design) : sortie Sine In, entrée Sine Out avec une
	-- montée de quelques pixels. « Réduire les mouvements » : fondus de 0,15 s, sans montée.
	TipFadeOut = 0.35,
	TipFadeIn = 0.5,
	TipRise = 6,
	-- Progression du chargement (contrat proposé au Lead, docs/ui/DEMARRAGE.md, « Progression du chargement ») :
	-- attribut LOCAL du joueur, number 0..1, posé par le chargeur d'arrivée ; facultatif : un attribut string d'étape
	-- (une clé de Strings.Boot.Stages). Si ClientContract.PlayerAttributes déclare ces noms, ils priment.
	-- Sans valeur du Lead : la barre suit les étapes réelles, jamais plus vite qu'une courbe de LoadSeconds s.
	ProgressAttribute = "ArrivalProgress",
	StageAttribute = "ArrivalStage",
	LoadSeconds = 22,
	-- Bouton « Jouer » : la partie démarre toute seule après ce temps (le jeu ne bloque jamais, DEC-018).
	PlayAutoSeconds = 20,
	-- Garde-fou : l'écran s'efface de lui-même si personne ne l'a relâché (contrôleur en échec).
	SafetySeconds = 60,
	-- Rendu de nuit de la station par l'Art (planche « vitrine C ») une fois envoyé sur Roblox : "rbxassetid://…".
	-- Vide : décor dessiné par l'interface (ciel, montagnes, sapins, chalets, télésiège, neige).
	BackdropImage = "",
	-- Musique : piano de nuit déjà utilisé par Controllers/MusicController (aucun son nouveau). Volumes × réglage Musique.
	MusicId = "rbxassetid://71143564740436",
	MusicLow = 0.12,
	MusicHigh = 0.3,
	-- Sons au « Jouer » (clés de UI/FeedbackSounds, déjà présentes) : cloche de remontée puis souffle qui monte.
	PlayBell = "StationOpen",
	PlayRise = "BoostOn",
	-- Tailles de texte (pixels de référence 1280 × 720 ; × 1,5 sur une télé 1080p). Play du 2026-12-10 : titre de
	-- l'avertissement plus petit que son texte, « Bon retour ! » et le nom de la station minuscules. Règles
	-- (tests/unit/BootSequence.spec) : titre ≥ 1,4 × texte ; à 1080p, aucun texte de la carte de retour sous 26 px.
	TextSizes = table.freeze({
		WarningTitle = 40,
		WarningBody = 24,
		WarningNote = 20,
		-- 2e essai du créateur (2026-12-10) : libellés des boutons jamais plus petits que le texte (plafond de
		-- référence 26 ≥ 24, plancher écran 20 ≥ 18 : vrai à toutes les échelles).
		WarningButton = 26,
		Welcome = 40, -- « Bon retour ! »
		StationName = 52, -- « La station de … » (plafond : le nom long rétrécit dans sa boîte)
		Stars = 36, -- ★★★☆☆
		ReturnLine = 26, -- « 3 / 5 étoiles », « 42 skieurs sur les pistes »
		NewsLine = 24, -- ligne du bandeau « NOUVEAU »
	}),
	-- Planchers de lisibilité en pixels ÉCRAN (UI/TextCaps.Floor ; boutons : UITextSizeConstraint.MinTextSize) : sur un
	-- petit écran (fenêtre Studio 1734 × 507, téléphone), l'avertissement garde un texte lisible au lieu de rétrécir
	-- avec l'échelle (2e essai du créateur, 2026-12-10 : texte et boutons « minuscules »). Bouton ≥ texte.
	TextFloors = table.freeze({
		WarningTitle = 26,
		WarningBody = 18,
		WarningNote = 15,
		WarningButton = 20,
		-- 3e essai du créateur (2026-12-10) : carte « Bon retour ! » du chargement encore minuscule dans la fenêtre
		-- 1734 × 507. Même règle que l'avertissement : « Bon retour ! » et le nom jamais sous le titre (26), étoiles et
		-- lignes jamais sous le texte (18), bandeau « Nouveautés » jamais sous la note (15). Textes ajustés à leur
		-- boîte : plancher posé en MinTextSize, boîtes de la plaque agrandies pour le tenir (BootScreen.buildReturn).
		Welcome = 26,
		StationName = 26,
		Stars = 18,
		ReturnLine = 18,
		NewsLine = 15,
	}),
	-- Textes des trois listes : Strings.Boot.Tips[id] (identifiants T, B et S ; anglais dans Strings.Boot.English.Tips).
	Tips = table.freeze(TIPS),
	Teasers = table.freeze(TEASERS),
	Secrets = table.freeze(SECRETS),
})
