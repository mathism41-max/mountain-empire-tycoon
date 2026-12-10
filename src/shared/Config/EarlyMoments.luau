--!strict
-- EarlyMoments : valeurs des deux moments uniques qui comblent le creux d'achats entre ~13 et ~17 min de jeu (plan U1) : coffre offert par Marcel (DEC-111 n° 8) et navette « waouh » (DEC-110 n° 6). Propriétaire : lead-luau-developer (valeurs : game-economy-designer).
--
-- Choix du Studio quand les décisions ne précisent rien (les plus simples et réversibles, notés dans le rapport) :
-- - temps = temps de jeu CUMULÉ du profil (PlayerDataService.GetPlayTime), pas l'heure de la session ;
-- - coffre : le coffre de base existant (« Pine », gagné, rien de payant, D11), mis dans la réserve du joueur ; il
--   l'ouvre avec l'ouverture existante (menu des coffres). Coffres éteints (Features.Chests) : le coffre attend, rien
--   n'est marqué donné ; il arrive dès que les coffres s'allument (ou à la reconnexion) ;
-- - navette : une seule, 20 clients RÉELS en plus (ils paient normalement, D11), au plus tôt à 21:00 de jeu, toujours
--   après le carnet (2e guichet : PROFILS_JOUEURS_30MIN §4.3, Léa seule perdrait 5 clients) et à 3 min au moins du
--   coffre ; au-delà de LatestSeconds sans navette (profils anciens), elle ne vient plus jamais (pas de « waouh » à
--   10 h de jeu) ;
-- - rien pendant la grande réparation ni sa cinématique : l'accueil doit être fini ET « L'héritage » vu depuis
--   CalmAfterHeritageSeconds ; à la connexion, SettleSeconds de calme d'abord (cinématique d'arrivée, carte de retour).
--   Les autres cinématiques sont gérées par le client (la réplique de Marcel et la rafale de caisse attendent).

-- Musique de la navette (DEC-110 n° 6 « la musique change », client/Controllers/MusicController) : pendant la rafale
-- (RushSeconds + ExtraSeconds, au plus la longueur de la piste), la musique d'ambiance descend en FadeInSeconds et une
-- piste plus entraînante DÉJÀ dans le jeu monte ; FadeOutSeconds avant la fin, fondu enchaîné retour vers l'ambiance.
-- Repli « Swell » (piste vide, pas chargée à temps, ou « réduire les mouvements ») : l'ambiance monte doucement
-- (x SwellVolume), sans changer de piste. Réglage « Musique » à 0 : rien. Règles pures : EarlyMomentRules.RushMusic*.
export type ShuttleMusic = {
	TrackId: string, -- "rbxassetid://…" déjà utilisée dans le jeu ; "" = repli Swell
	Volume: number, -- 0..1 avant le réglage « Musique » du joueur (ambiance : 0,3)
	ExtraSeconds: number, -- secondes après la rafale de caisse
	FadeInSeconds: number,
	FadeOutSeconds: number,
	LoadWaitSeconds: number, -- piste pas chargée après ce délai : repli Swell
	SwellVolume: number, -- repli : multiplicateur du volume d'ambiance (1 = rien)
}

export type Config = {
	CheckSeconds: number, -- période de contrôle du serveur
	SettleSeconds: number, -- secondes de session avant tout moment (arrivée, carte « Bon retour »)
	CalmAfterHeritageSeconds: number, -- secondes après « L'héritage » vu (fin de la grande réparation)
	MinGapSeconds: number, -- écart minimal entre les deux moments (temps de jeu)
	Chest: {
		AtSeconds: number, -- temps de jeu cumulé à partir duquel Marcel offre le coffre
		Kind: string, -- genre de coffre gagné (Types/Chest.ChestKind) : le coffre de base
	},
	Shuttle: {
		AtSeconds: number, -- temps de jeu cumulé au plus tôt
		LatestSeconds: number, -- au-delà, la navette ne vient plus (profils anciens)
		Skiers: number, -- clients débarqués d'un coup (DEC-110 : 15 à 20)
		Vehicle: string, -- véhicule existant (Types/Refonte.GroupVehicle) animé par SkillVisualService s'il est posé
		RushSeconds: number, -- client : durée de la rafale de caisse après l'arrivée
		Music: ShuttleMusic,
	},
}

local EarlyMoments: Config = {
	CheckSeconds = 1,
	SettleSeconds = 20,
	CalmAfterHeritageSeconds = 60,
	MinGapSeconds = 180,
	Chest = table.freeze({
		AtSeconds = 18 * 60,
		Kind = "Pine",
	}),
	Shuttle = table.freeze({
		AtSeconds = 21 * 60,
		LatestSeconds = 60 * 60,
		Skiers = 20,
		Vehicle = "ClubShuttle",
		RushSeconds = 30,
		-- « Returning Hope (30a) », 31 s (APMOfficial, bibliothèque sous licence de Roblox), déjà jouée par
		-- l'ouverture et la fin de « L'héritage » (Config/CinematicShots, Config/HeritageCinematic) : le thème de
		-- l'espoir revient quand la station se remplit. Aucun nouvel asset. À écouter en Play.
		Music = table.freeze({
			TrackId = "rbxassetid://9045879466",
			Volume = 0.4,
			ExtraSeconds = 5,
			FadeInSeconds = 2,
			FadeOutSeconds = 4,
			LoadWaitSeconds = 3,
			SwellVolume = 1.3,
		}),
	}),
}

return table.freeze(EarlyMoments)
