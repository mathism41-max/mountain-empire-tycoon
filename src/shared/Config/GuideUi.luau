--!strict
-- GuideUi (Config) : réglages d'AFFICHAGE du guidage au sol et des panneaux au-dessus des plaques (test PS5 des 2 joueurs du 2026-12-11 : pas bleus visibles sur 2-3 m puis invisibles, qui « laguent » et se téléportent ; panneaux trop gros). Propriétaire : lead-luau-developer (valeurs réglables avec ui-ux).
-- Lu par UI/PadGuide (rendu) et Utilities/GuideTrailRules (règles pures, tests/unit/PlayTest1211.spec). Aucun effet de
-- jeu : le serveur ne lit rien de ce module.
--
-- Chemin de pas (référence : flèches de guidage des tycoons populaires, un chemin toujours visible jusqu'au but qui
-- défile doucement) :
-- - les pas sont posés le long de TOUT le chemin jusqu'à la cible (tour de la place compris), à intervalle fixe mesuré
--   DEPUIS LA CIBLE : un pas ne bouge pas quand le joueur marche, il s'efface derrière lui ;
-- - un pas qui doit changer de place s'efface d'abord, puis réapparaît en fondu à sa nouvelle place (jamais de saut) ;
-- - une vague lumineuse parcourt les pas vers la cible (« Réduire les mouvements » : pas de vague) ;
-- - pool de TrailMax empreintes (plus la flèche de fin), créées une fois puis réutilisées : rien n'est créé par image.
-- Budget PS5 (Art Bible §55.3) : boucle de PadGuide à 10 Hz, aucune boucle par image ; écritures seulement quand une
-- valeur change.

export type TrailConfig = {
	SpacingStuds: number, -- entre deux pas, le long du chemin
	EndGapStuds: number, -- dernier pas (la flèche) à cette distance de la cible : juste avant la plaque
	StartGapStuds: number, -- 1er pas au moins à cette distance devant les pieds
	TrailMax: number, -- empreintes au plus (les plus proches du joueur) ; la flèche de fin en plus
	MaxLegs: number, -- points de passage du tour au plus dans un chemin
	FadeStep: number, -- part d'opacité gagnée ou perdue à chaque tick (0,1 s) : fondu de 0,1 / FadeStep s
	RelocateStuds: number, -- un pas qui doit bouger de plus que cela s'efface puis réapparaît (sinon il glisse)
	FollowShare: number, -- part du chemin restant parcourue à chaque tick par un pas qui glisse (0..1)
	SnapStuds: number, -- en deçà, le pas est posé directement
	LiftStuds: number, -- dessous du pas au-dessus du sol touché par le rayon (rendu du Terrain plus haut)
	LiftPerStud: number, -- hausse par stud d'éloignement des pieds (relief du Terrain plus grossier au loin)
	LiftMax: number,
	LiftWriteStuds: number, -- écart de hauteur en deçà duquel un pas immobile n'est pas réécrit
	Transparency: { Normal: number, Pale: number, Hint: number }, -- 1 = invisible
	WaveSpeedStuds: number, -- vitesse de la vague vers la cible (studs/s)
	WavePeriodStuds: number, -- distance entre deux vagues
	WaveWidth: number, -- part de la période allumée (0..1)
	WaveBoost: number, -- baisse de transparence au sommet de la vague
}

export type CardConfig = {
	-- Panneau de prix au-dessus d'une plaque : échelle = échelle de l'écran (Components.worldScale) × Shrink, jamais sous
	-- MinScale. 4e essai du créateur (2026-12-10) : 0,75 (-25 %) ; test PS5 du 2026-12-11 : encore -30 % (0,525).
	Shrink: number,
	MinScale: number,
}

export type GuideUiConfig = {
	Trail: TrailConfig,
	PadCard: CardConfig,
	-- Doublons à l'écran (test PS5 du 2026-12-11) : l'invite « Améliorer » et la flèche verte se taisent tant qu'une
	-- plaque à acheter est à moins de cette distance (studs, à plat) du joueur.
	BuyFirstStuds: number,
}

local GuideUi: GuideUiConfig = {
	Trail = table.freeze({
		SpacingStuds = 3.5,
		EndGapStuds = 4.5,
		StartGapStuds = 2.5,
		TrailMax = 36, -- 126 studs (50 m) de pas devant le joueur
		MaxLegs = 9,
		FadeStep = 0.25, -- fondu de 0,4 s
		RelocateStuds = 2.5,
		FollowShare = 0.5,
		SnapStuds = 0.3,
		LiftStuds = 0.25,
		LiftPerStud = 0.006,
		LiftMax = 0.9,
		LiftWriteStuds = 0.08,
		Transparency = table.freeze({ Normal = 0.25, Pale = 0.45, Hint = 0.05 }),
		WaveSpeedStuds = 12,
		WavePeriodStuds = 35,
		WaveWidth = 0.3,
		WaveBoost = 0.22,
	}) :: TrailConfig,
	PadCard = table.freeze({
		Shrink = 0.525,
		MinScale = 0.55,
	}) :: CardConfig,
	BuyFirstStuds = 30,
}

local T = GuideUi.Trail
assert(T.SpacingStuds > 0 and T.TrailMax >= 4, "[Config.GuideUi] pas : intervalle et nombre")
assert(T.FadeStep > 0 and T.FadeStep <= 1, "[Config.GuideUi] fondu : 0 < FadeStep <= 1")
assert(T.RelocateStuds > T.SnapStuds, "[Config.GuideUi] RelocateStuds > SnapStuds")
assert(T.WaveWidth > 0 and T.WaveWidth < 1, "[Config.GuideUi] vague : 0 < WaveWidth < 1")
assert(T.Transparency.Hint - T.WaveBoost >= -0.5, "[Config.GuideUi] vague trop forte")
assert(GuideUi.PadCard.MinScale > 0 and GuideUi.PadCard.Shrink > 0, "[Config.GuideUi] panneaux")

return table.freeze(GuideUi)
