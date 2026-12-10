--!strict
-- BootConfig : version du jeu affichée et réglages de la séquence au démarrage (avertissement « flashs lumineux », écran de chargement, astuces, bouton « Jouer », bandeau « Nouveautés »). Propriétaire : ui-ux.
-- Spécification : docs/ui/DEMARRAGE.md (demande du créateur du 2026-12-10, DEC-122). Valeurs PURES (aucune Instance) :
-- lues par UI/BootScreen et UI/BootRules, contrôlées par tests/unit/BootSequence.spec.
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

local TIPS: { TipDef } = {
	-- Astuces de jeu (contenu présent au lancement).
	{ id = "T01", kind = "Tip" },
	{ id = "T02", kind = "Tip" },
	{ id = "T03", kind = "Tip" },
	{ id = "T04", kind = "Tip" },
	{ id = "T05", kind = "Tip" },
	{ id = "T06", kind = "Tip" },
	{ id = "T07", kind = "Tip" },
	{ id = "T08", kind = "Tip" },
	{ id = "T09", kind = "Tip" },
	{ id = "T10", kind = "Tip" },
	{ id = "T11", kind = "Tip" },
	{ id = "T12", kind = "Tip", requires = "Quests" },
	{ id = "T13", kind = "Tip" },
	{ id = "T14", kind = "Tip" },
	-- Secrets à trouver (vagues : rien de la bible §12, ni « grotte », ni « cristal », ni « Lueur »).
	{ id = "S01", kind = "Secret" },
	{ id = "S02", kind = "Secret" },
	{ id = "S03", kind = "Secret" },
	{ id = "S04", kind = "Secret" },
	{ id = "S05", kind = "Secret" },
	{ id = "S06", kind = "Secret" },
	-- Annonces « Bientôt » (DEC-118 « A » et « T », PLAN_ULTRA §3) : aucune date, aucun contenu payant.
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

for _, tip in TIPS do
	table.freeze(tip)
end

return table.freeze({
	-- Version affichée en bas à droite de l'écran de chargement (petit, discret).
	Version = "1.0.0",
	-- « Déjà vu » du bandeau « Nouveautés » de cette version (Config/Cinematics.SeenIds) et de l'avertissement.
	NewsId = "News1",
	WarningId = "FlashWarning",
	-- Avertissement : 3 s, puis la suite toute seule SAUF si le joueur a commencé à choisir (survol, sélection).
	WarningSeconds = 3,
	-- Noir de départ (le profil dit s'il faut l'avertissement) : au plus ce temps avant de montrer le chargement.
	DarkMaxSeconds = 1.2,
	-- Chargement visible au moins ce temps (titre et 1re astuce lisibles), sauf si le joueur passe (Croix, clic).
	MinLoadingSeconds = 1.6,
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
	Tips = table.freeze(TIPS),
})
