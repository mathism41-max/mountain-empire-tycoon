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
-- DEC-162 (2026-12-12) : coup de pouce de l'ouverture (WelcomeBoost), prix de 7 bâtiments (PadPrices) et buvette avancée
-- dans Order. Le Lead doit brancher WelcomeBoost et appliquer TOUT PadPrices (aujourd'hui seule MulledWineStand est lue).
-- Léa vers 6 min (créateur, 2026-12-12, NOUVEAU_DEBUT_ECONOMIE §13.8) : Léa (HireTickets) et Welcome8 avancées avant la
-- buvette dans Order ; Léa 7 000 €, location niveau 2 9 500 €, 2e guichet 13 000 € (PadPrices).
-- DEC-165 (test PS5 du créateur, 2026-12-12 midi) : TBar1 (1re amélioration du téléski, 500 €, débit +25 %) avancée
-- juste après Welcome2, en PLAQUE AU SOL ; location 4 750 €, 2e guichet 14 500 € (NOUVEAU_DEBUT_ECONOMIE §13.9).
-- DEC-166 (créateur, 2026-12-12 13 h 27) : TBar2 à TBar8 hors de Order (menu de la fiche) ; 2e guichet juste après le
-- carnet ; aucun prix changé. Le carnet avance de 2:34 (12:12 -> 9:38, joueur moyen) : NOUVEAU_DEBUT_ECONOMIE §13.10.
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

	-- DEC-162 (test PS5 des cousins, 2026-12-12 : « argent ×2 au début ») : COUP DE POUCE DE L'OUVERTURE. Facteur sur la
	-- recette de chaque client (raison "Customer" : forfait, location, café, buvette ; jamais les primes), lu au NIVEAU DE
	-- L'ARCHE (Utilities/RenownTier.ArchLevel : pastilles achetées sur les 3 lignes de Upgrades.WelcomeSign, donc Welcome1
	-- à Welcome10). Index = niveau de l'arche + 1 : niveau 0 -> 2,0 ... niveau 10 -> 1,0 ; au-delà de 10 et dès que le
	-- carnet (plaque Notebook) est acheté : 1. Il ne baisse QU'À l'achat d'une plaque de l'arche, et chaque achat garde un
	-- gain net >= +5 % de recette (arrivées × facteur) : le compteur « par minute » ne recule jamais. Aucun champ de
	-- sauvegarde (déduit des pastilles), aucun temps. « Le plus fort s'applique » avec la Fête et les boosts (un seul
	-- multiplicateur de dépense temporaire, compté par la garde earnRate comme le boost actif). Drapeau éteint : 1.
	-- Contrôle Config <-> simulation : tools/validation/economy_onboarding_sim.py (NS_PROPOSAL["welcome"]).
	-- Accélération du 2026-12-12 soir (créateur, après le test à 3 : « gagner plus dès le début ») : la baisse disparaît,
	-- le ×2 du début vient maintenant de SpendFactor (ci-dessous) et reste ×2 après le carnet. Avant : { 2.0, 2.0, 1.9,
	-- 1.8, 1.72, 1.65, 1.5, 1.35, 1.2, 1.1, 1.0 }. Tant que SpendFactor n'est pas branché, ce tableau à 1 RETIRE le ×2 du
	-- début : les deux vont ensemble (economy_onboarding_sim, NOUVEAU_DEBUT_ECONOMIE §15).
	WelcomeBoost = { 2.0, 2.0, 1.9, 1.8, 1.72, 1.65, 1.5, 1.35, 1.2, 1.1, 1.0 },

	-- Accélération du 2026-12-12 soir (créateur : « ×2 après le carnet », validé) : facteur PERMANENT sur la recette de
	-- chaque client (raison "Customer" : forfait, location, café, buvette, part automatique comprise ; jamais les primes),
	-- avant ET après le carnet, en PRODUIT (pas dans le groupe « le plus fort s'applique » : la Fête, le coup de pouce, le
	-- pourboire et le car doré s'appliquent par-dessus). Aucun champ de sauvegarde, aucun temps. Compté dans R_ref (garde
	-- earnRate) comme un facteur permanent, à la manière de la radio. Drapeau NewStart éteint ou valeur hors de [1, 2] : 1.
	-- À BRANCHER par le Lead (CustomerSpend.Factor et CustomerSpend.Permanent) : non lu avant. Contrôle Config <->
	-- simulation : economy_onboarding_sim (NS_PROPOSAL["spend"]). Courbe B / A' allumée : à remettre à 1 (ou prix B ×2 et
	-- nouvelle passe des simulateurs de la courbe), sinon le contenu du lancement passe sous 27 h.
	SpendFactor = 2,

	-- DEC-163 (2026-12-12, « l'argent rentre tout seul dès la 1re plaque, servir devient un bonus ») : PART AUTOMATIQUE
	-- de la recette d'un client au guichet (forfait + location, × coup de pouce et Fête, comme TicketPrice). Elle est
	-- versée quand le client ARRIVE au guichet, même si personne ne sert ; l'encaissement (joueur ou employé) verse le
	-- reste (recette - part). Avant la 1re embauche du guichet (Léa) : les arrivées ne sont plus mises en pause par la
	-- file ; quand la file dépasse Patience.QueueVisibleMax (12), le plus ancien client part skier avec la seule part
	-- automatique (départ normal, satisfaction normale : il n'est pas « perdu »). Après Léa : elle sert tout, donc 100 %.
	-- Servir un client rapporte 1 / 0,4 = ×2,5 sa part automatique. Fourchette du créateur : 30 à 40 %.
	-- Drapeau NewStart éteint : non lu (tout au service, comme avant). Contrôle : economy_onboarding_sim (NS_PROPOSAL["auto"]).
	AutoShare = 0.4,

	-- DEC-163 : « +X €/s » des plaques avant l'achat. Gain de recette par SECONDE qu'ajoute la plaque à la station, dans
	-- l'unité stockée du jeu (MoneyDisplay.UnitsPerEuro = 1 : 1 = 1 €), fractions au dixième permises, SANS le coup de
	-- pouce (WelcomeBoost) : arrivées/min × dépense d'un client, quand chaque client est servi (joueur ou Léa), joueur
	-- moyen qui suit l'ordre conseillé. Welcome1 lance la navette (0 -> débit de base). HireTickets (Léa) = la part du
	-- guichet qui devient automatique : (1 - AutoShare) × recette au moment de l'embauche (Léa vers 6 min, après Welcome8 :
	-- 133,6 -> 84,9 €/s, la recette est plus petite à 5:55 qu'à 10:21). Plaques sans recette directe
	-- (téléski TBar*, OpenSlope, caisse, terminal, 2e guichet, apparence, carnet, garage, dameuse) : absentes = 0.
	-- Retour du Play (2026-12-12) : RETIRÉES les plaques remboursées en plus de 10 min (prix / gain, sans coup de pouce),
	-- qui montrent leur prix seul : café 1,1 €/s pour 3 000 € (45 min), location 5,4 pour 5 000 € (15 min), buvette
	-- 14,8 pour 11 500 € (13 min), poêle 7,4 pour 8 000 € (18 min), location niv. 2 5,9 pour 10 000 € (28 min).
	-- Effets indirects vérifiés, aucun débit en plus : satisfaction du café (1re étoile plus tôt = prime unique), skieurs
	-- équipés avant la location (aucun client perdu à rattraper).
	-- Contrôle Config <-> simulation : economy_onboarding_sim (ns_pad_income).
	PadIncomePerSecond = { -- accélération du 12/12 au soir : × SpendFactor (2) ; location, buvette et poêle reviennent
		-- (remboursées en moins de 10 min) ; valeurs d'avant : Welcome1 18,1 ... Welcome10 57,7, HireTickets 84,9
		Welcome1 = 36.2,
		RentalCabin = 10.9,
		Welcome2 = 22.2,
		Welcome3 = 32.2,
		Welcome4 = 11.0,
		Welcome5 = 12.2,
		Welcome6 = 32.9,
		Welcome7 = 41.4,
		CafeCounter = 23.7,
		Welcome8 = 58.3,
		HireTickets = 169.8,
		Buvette = 37.2, -- identifiant de la plaque de la buvette (HeritagePrompt, offer.id)
		NewSkis = 9.3,
		CafeStove = 14.9,
		Welcome9 = 89.3,
		Welcome10 = 115.5,
	},

	-- Prix de pose pour un nouveau départ (les autres plaques gardent leur prix de la Config ; aucun prix de l'arche ni
	-- d'une pastille de ligne ne change : Welcome1-10, TBar1-8, CashRegister, PayTerminal, CafeCounter, NewSkis).
	-- DEC-162 : les clients paient jusqu'à 2 fois plus au début ; les bâtiments d'après absorbent ce surplus pour garder le
	-- rythme des achats et le carnet à la même heure (la courbe B démarre au même endroit). Café : 3 clients au lieu de 5.
	PadPrices = {
		CafeCrepes = 3_000, -- 2 500 € (DEC-143) ; acheté vers 0:43 (3 clients payés double)
		RentalCabin = 4_750, -- 800 € (Config) ; DEC-162 2 500 € ; DEC-163 5 000 € (la part automatique arrive avant le
		-- service) ; DEC-165 4 750 € (paie la moitié de TBar1, avancée juste après Welcome2)
		MulledWineStand = 11_500, -- la buvette de droite : 9 000 € (DEC-143 point 1) ; placée après CafeCounter
		CafeStove = 8_000, -- 4 500 € ; DEC-162 8 500 € ; DEC-163 8 000 € (attente avant la buvette < 45 s)
		RentalLevel2 = 9_500, -- 5 500 € ; DEC-162 10 000 € ; Léa vers 6 min : 9 500 € (attente devant elle < 45 s)
		-- Léa : 3 000 € ; DEC-162 11 500 € (10-12 min, DEC-137 point 8) ; créateur 2026-12-12 « un tout petit peu plus
		-- tôt » : 7 000 €, vers 6 min pour le joueur moyen qui sert (le plus gros achat depuis le début : une vraie étape).
		HireTickets = 7_000,
		SecondCounter = 14_500, -- 6 000 € ; DEC-162 14 500 € ; Léa vers 6 min 13 000 € ; DEC-165 14 500 € (TBar1 avancée :
		-- sans lui, le flâneur prend son carnet trop tôt ; attente devant lui 48 -> 52 s, NOUVEAU_DEBUT_ECONOMIE §13.9)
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

	-- Déclencheur de la cinématique (Types/NewStart.CinematicTrigger) : 3e client encaissé après le café (DEC-163 ; 2e avant), au plus tard
	-- 40 s après le café, et dans tous les cas à 2:10 de session.
	Cinematic = {
		ServedAfter = 3, -- DEC-163 : 2 -> 3 (la part automatique du 3e client paie le café avant qu'il soit servi)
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
		"TBar1", -- DEC-165 : 1re amélioration du téléski, PLAQUE AU SOL à la gare aval, vers 2:40 (après Welcome3 avant)
		-- DEC-166 : TBar1 est la SEULE plaque du téléski. TBar2 à TBar8 (réparation TBar7, TBar8, TBar6 comprise) sont
		-- retirées ENSEMBLE (rangs de ligne gardés) : menu Améliorer de la fiche, à sa guise (NewStartProgression).
		"Welcome3",
		"Welcome4",
		"Welcome5",
		"Welcome6",
		"Welcome7",
		"CafeCounter",
		"Welcome8", -- Léa vers 6 min (2026-12-12) : avant la buvette (après elle avant)
		"HireTickets", -- Léa vers 6 min (créateur, 2026-12-12) : avancée (après RentalLevel2 avant : 10:21 -> 5:55)
		"Buvette", -- DEC-162 : avancée (après la réparation avant) ; elle prend le surplus du coup de pouce
		"NewSkis",
		"CafeStove",
		"Welcome9",
		"RentalLevel2",
		"CashRegister",
		"PayTerminal",
		"Welcome10",
		"Notebook",
		-- DEC-166 : 2e guichet JUSTE APRÈS le carnet (plaque, pendant la Fête x2) : plus de temps mort vers 11 min.
		"SecondCounter",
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
