--!strict
-- EconomyNewStart (Config) : valeurs d'économie du nouveau début (DEC-137, DEC-139, DEC-140) pour un NOUVEAU départ.
-- Propriétaire : game-economy-designer (valeurs) ; lead-luau-developer (forme, branchement au lot 4).
--
-- DERRIÈRE LE DRAPEAU : lu seulement si Config/Features.NewStart = true (lot 1 : OpeningSkiers, PadSkiers, Cinematic,
-- EquippedBeforeRental par WelcomeRules, NewStartRules et VisitorService ; Quarters : lu par rien) ;
-- drapeau éteint = les valeurs de Config/Economy et Config/EconomyProgression restent seules en vigueur (anciens
-- profils compris). VALIDÉ par le créateur le 2026-12-11 (DEC-143 : buvette 9 000 €, prime du café 1 500 € et
-- +2 500 € à l'embauche de Léa, quartiers par l'arche avec leurs % de visiteurs) : plus provisoire.
-- Quartiers : contrôle Config <-> simulation dans tools/validation/economy_newstart_quarters_sim.py (N1 à N5).
--
-- Contrôle Config <-> simulation : tools/validation/economy_onboarding_sim.py (section « NOUVEAU DÉBUT » :
-- ce fichier doit être exactement NS_PROPOSAL). Changer une valeur ici = changer NS_PROPOSAL et relancer le script.
-- Montants en euros entiers (DEC-126, même unité que Config/Economy) ; durées en secondes.
--
-- Règles tenues (DEC-137 point 4, DEC-139) : AUCUN prix de l'arche ne change (Welcome1 à Welcome10 restent ceux
-- d'EconomyProgression.Pads) ; mêmes identifiants sauvegardés ; aucune nouvelle Remote.

local EconomyNewStart = {
	Provisional = false, -- DEC-143 (créateur, 2026-12-11) : « oui aux 3 questions sur les prix du nouveau début »

	-- Argent de départ : inchangé (option c du plan écartée, NOUVEAU_DEBUT_ECONOMIE §3).
	StartingBalance = 1_000,

	-- Prix de pose pour un nouveau départ (les autres plaques gardent leur prix de la Config).
	PadPrices = {
		CafeCrepes = 2_500, -- inchangé (option b écartée)
		MulledWineStand = 9_000, -- la buvette de droite (Config actuelle 30 000 €) ; validé : DEC-143 point 1
	},

	-- Primes des objectifs pour un nouveau départ (total 6 000 €, le même qu'Economy.Objectives : déplacées, pas
	-- ajoutées). BuildCafe 4 000 -> 1 500 € (salve lissée, §4) ; HireFirst = nouvel objectif « Embauche ta 1re
	-- employée » (+2 500 €, à créer par le Lead ; repli simulé sans lui : variante R0). Validé : DEC-143 point 2.
	Objectives = {
		TraceSlope = 500,
		OpenStation = 1_000,
		BuildRental = 500,
		BuildCafe = 1_500,
		HireFirst = 2_500,
	},

	-- Clients envoyés (WelcomeRules) : skieurs de l'ouverture lancés par Welcome1 (au lieu d'OpenTBar), 4e à 36 s
	-- (au lieu de 38 s) ; un skieur envoyé par la réparation du café (20 s de marche).
	OpeningSkiers = { 6, 14, 22, 36 },
	PadSkiers = {
		Welcome3 = { 8 },
		CafeCrepes = { 20 },
	},

	-- Déclencheur de la cinématique (Types/NewStart.CinematicTrigger) : 2e client encaissé après le café, au plus tard
	-- 40 s après le café, et dans tous les cas à 2:10 de session.
	Cinematic = {
		ServedAfter = 2,
		LatestSecondsAfter = 40,
		LatestSessionSeconds = 130,
	},

	-- Avant la location : les skieurs arrivent avec leurs skis (forfait seul), comme ceux de l'ouverture (§6).
	EquippedBeforeRental = true,

	-- Ordre conseillé (plaque au sol ou flèche qui pulse). Avant la fin de la cinématique, seules les plaques de
	-- BeforeLift existent. « Buvette » = MulledWineStand sur la place (Layout.buvette). LookCounter (apparence du
	-- guichet) reste proposée 20 s après Léa, comme aujourd'hui.
	BeforeLift = { "OpenSlope", "Welcome1", "CafeCrepes" },
	Order = {
		"OpenSlope",
		"Welcome1",
		"CafeCrepes",
		"RentalCabin",
		"Welcome2",
		"Welcome3",
		"TBar1",
		"Welcome4",
		"TBar2",
		"TBar3",
		"Welcome5",
		"TBar4",
		"Welcome6",
		"TBar5",
		"Welcome7",
		"CafeCounter",
		"Welcome8",
		"NewSkis",
		"TBar7",
		"TBar8",
		"TBar6",
		"Buvette",
		"CafeStove",
		"Welcome9",
		"RentalLevel2",
		"HireTickets",
		"CashRegister",
		"SecondCounter",
		"PayTerminal",
		"Welcome10",
		"Notebook",
	},
	-- Après le carnet seulement (« dameuse hors du début », plan précis §1 point 13).
	AfterNotebook = { "Garage", "GroomerRestart" },

	-- Quartiers de renommée 6 à 10 (DEC-143 point 3 ; NOUVEAU_DEBUT_ECONOMIE §11). Chaque quartier (8 maisons, gratuit)
	-- sort de la neige quand l'arche atteint archLevel = nombre de pastilles achetées sur les 3 lignes de
	-- Upgrades.WelcomeSign (Welcome1 à Welcome10 comprises ; 60 au plus). Il se déduit des pastilles sauvegardées :
	-- aucun nouveau champ de sauvegarde. Il amène visitorsPct % de visiteurs en plus ; les % s'ADDITIONNENT
	-- (+25 % au niveau 60) et multiplient toute recette client, jamais le taux d'arrivée (MODELES_STATION §8).
	-- Mêmes % et même ordre que EconomyRenown.Quarters ; ils n'ont d'effet qu'avec la courbe B allumée.
	Quarters = {
		{ archLevel = 48, visitorsPct = 3 },
		{ archLevel = 51, visitorsPct = 4 },
		{ archLevel = 54, visitorsPct = 5 },
		{ archLevel = 57, visitorsPct = 6 },
		{ archLevel = 60, visitorsPct = 7 },
	},
	-- GARDE-FOU LEVÉ (DEC-144, réponse A : ARCHE-R). Config/EconomyRenown est recalée : renommée du palier 6 divisée
	-- par 1,12, des paliers 7 à 10 par 1,25 (Tiers[p].quarterVisitorsPct = Q de PARTAGE, plus le facteur des visiteurs).
	-- Le Lead peut brancher les % : facteur des visiteurs = 1 + (somme des visitorsPct des quartiers dont archLevel <=
	-- niveau de l'arche) / 100, sur toute recette client et dans R_ref. Avec l'ancienne renommée, ces % accéléraient
	-- l'argent (4 contrôles de la courbe B en échec, NOUVEAU_DEBUT_ECONOMIE §11.2) : contrôle N3.
	QuartersNeedRenownResplit = false,
}

local function deepFreeze<T>(value: T): T
	if typeof(value) == "table" and not table.isfrozen(value :: any) then
		for _, item in value :: any do
			deepFreeze(item)
		end
		table.freeze(value :: any)
	end
	return value
end

return deepFreeze(EconomyNewStart)
