--!strict
-- GreenMockup : positions de la MAQUETTE GRISE du palier vert (page PAGE_PALIER_VERT_18-12, fiche PC_ET_HOTEL_2_OPTIONS du 2026-12-19), avec 2 places pour le PC et 2 pour l'hôtel. Propriétaire : lead-luau-developer.
--
-- Maquette de comparaison, Studio seulement (Services/GreenMockupService) : rien ici n'est lu par le vrai jeu. Aucune
-- position n'est décidée : le créateur compare en Play puis tranche.
-- Repère local d'une vallée, en MÈTRES (× World.StudsPerMeter) : x en travers, z vers le haut des pistes.
-- ATTENTION : dans le jeu, face aux pistes (+Z), les x POSITIFS sont à GAUCHE : la page dessinée est en miroir. Les mots
-- du panneau (`places`) disent ce que le joueur voit en jeu, pas la page.
-- `yaw` en degrés (CFrame.Angles) : 0 = façade vers -Z (le bas) ; -90 = vers +X ; 60 = vers l'apparition depuis la droite.

export type Block = {
	label: string,
	center: Vector2,
	size: Vector2, -- largeur de façade, profondeur
	height: number,
	yaw: number,
	sign: string?, -- grand panneau posé devant la façade
}
export type Variant = "A" | "B"
export type ChoiceId = "Pc" | "Hotel"
export type Choice = { name: string, places: { [Variant]: string }, options: { [Variant]: Block } }

local function block(
	label: string,
	x: number,
	z: number,
	w: number,
	d: number,
	h: number,
	yaw: number,
	sign: string?
): Block
	return table.freeze({
		label = label,
		center = Vector2.new(x, z),
		size = Vector2.new(w, d),
		height = h,
		yaw = yaw,
		sign = sign,
	})
end

local HOTEL_SIGN = "HÔTEL EN RUINE\nprix à fixer"

local choices: { [ChoiceId]: Choice } = {
	Pc = {
		name = "PC",
		places = { A = "à côté du guichet", B = "au pied du téléski" },
		options = {
			A = block("PC (A)", 34, -46, 4, 3, 3, 0),
			B = block("PC (B)", 60, -28, 4, 3, 3, 0),
		},
	},
	Hotel = {
		name = "Hôtel",
		places = { A = "à droite (gauche du plan)", B = "devant à gauche (droite du plan)" },
		options = {
			-- Taille du vrai modèle MET_Hotel_1 : 64 × 66 × 44 studs.
			A = block("Hôtel (A)", -60, -85, 25.6, 17.6, 20, -90, HOTEL_SIGN),
			B = block("Hôtel (B)", 100, -40, 25.6, 17.6, 20, 60, HOTEL_SIGN),
		},
	},
}

return table.freeze({
	Spawn = Vector2.new(8, -80),
	Choices = choices,
	Buildings = {
		block("Guichet", 20, -52, 7.5, 4, 4, 0),
		block("Location", -5, -42, 12.8, 10.4, 7, 0),
		block("Buvette", 50, -69.5, 8, 5.6, 4, 0),
		block("Garage", -40, -38, 9.6, 12.8, 7, 0),
		block("Départ du téléski", 70, -4, 8, 4, 3, 0),
	},
	-- Surfaces plates au sol : centre, taille, couleur.
	Grounds = {
		{
			name = "Place",
			center = Vector2.new(22, -62),
			size = Vector2.new(92, 56),
			color = Color3.fromRGB(214, 203, 184),
		},
		{
			name = "Allée en travers",
			center = Vector2.new(22, -61.75),
			size = Vector2.new(92, 4),
			color = Color3.fromRGB(178, 178, 182),
		},
		{
			name = "Allée d'arrivée",
			center = Vector2.new(8, -80),
			size = Vector2.new(4, 36),
			color = Color3.fromRGB(178, 178, 182),
		},
		{
			name = "Aire de chaussage",
			center = Vector2.new(-2.5, -25),
			size = Vector2.new(55, 14),
			color = Color3.fromRGB(160, 170, 184),
		},
		{
			name = "Terrasse",
			center = Vector2.new(50, -77),
			size = Vector2.new(10, 3.4),
			color = Color3.fromRGB(150, 140, 128),
		},
	},
	Slope = {
		name = "Piste verte A",
		width = 16,
		points = {
			Vector2.new(-20, 2),
			Vector2.new(-12.5, 42),
			Vector2.new(-20, 68),
			Vector2.new(-27, 93),
			Vector2.new(-22, 134),
		},
	},
	Lift = { x = 70, fromZ = -4, toZ = 132, pylonEvery = 22 },
	Lots = {
		block("Terrain 1", -55, 22, 16, 12, 0.2, 0, "À VENDRE"),
		block("Terrain 2", 98, 25, 16, 12, 0.2, 0, "À VENDRE"),
	},
	-- Petits sapins (modèle existant de la forêt) et tas de neige, dans les vides entre les bâtiments.
	Trees = {
		Vector2.new(-22, -74),
		Vector2.new(-30, -58),
		Vector2.new(-25, -93),
		Vector2.new(-12, -84),
		Vector2.new(22, -88),
		Vector2.new(34, -80),
		Vector2.new(64, -82),
		Vector2.new(76, -66),
		Vector2.new(80, -90),
		Vector2.new(46, -30),
		Vector2.new(38, -20),
		Vector2.new(-56, -50),
		Vector2.new(-52, -22),
		Vector2.new(30, 10),
		Vector2.new(44, 34),
		Vector2.new(0, 60),
		Vector2.new(-45, 60),
		Vector2.new(20, 90),
		Vector2.new(48, 100),
		Vector2.new(-52, 110),
	},
	SnowPiles = {
		Vector2.new(-16, -56),
		Vector2.new(10, -46),
		Vector2.new(40, -58),
		Vector2.new(60, -58),
		Vector2.new(-28, -46),
	},
})
