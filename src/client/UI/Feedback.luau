--!strict
-- Feedback : sensation de jeu (DEC-020, GDD §4, critère 19). Propriétaire : ui-ux. Spécification : docs/ui/GAME_FEEL.md.
-- Un seul appel par événement : Feedback.Play(nom, contexte?) joue l'effet visuel (pop, secousse, texte flottant,
-- particules), le son court (SoundService) et la vibration de la manette (HapticEffect, repli HapticService:SetMotor).
-- Règles :
-- - Affichage seulement : n'envoie rien au serveur, ne décide rien, ne touche ni l'argent ni la sauvegarde.
-- - Ne plante jamais : chaque canal est protégé (pcall) ; son sans identifiant, API absente ou contexte vide = ignoré.
-- - Respecte les réglages (SetSettings, futur écran Paramètres) et « Réduire les mouvements » de Roblox
--   (GuiService.ReducedMotionEnabled : ni pop, ni secousse, ni montée du texte ; fondu simple).
-- - Vibration seulement quand la manette est l'entrée active (jamais sur téléphone au prototype).
-- Pas de Init/Start : ce module n'est pas lancé par Lifecycle ; il s'initialise au premier appel.

local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local HapticService = game:GetService("HapticService")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local FeedbackSounds = require(script.Parent:WaitForChild("FeedbackSounds"))
local OneCueRules = require(script.Parent:WaitForChild("OneCueRules"))

-- ===== Types publics =====

export type EventName =
	"PlacePoint" -- étape locale de pose : fanion de départ / d'arrivée, gare du bas
	| "Place" -- pose acceptée par le serveur sans débit (décoration offerte)
	| "Purchase" -- pose payante acceptée par le serveur (piste, téléski, bâtiment, décoration)
	| "Refuse" -- refus (aperçu local ou réponse du serveur)
	| "Remove" -- démolition remboursée
	| "Upgrade" -- amélioration acceptée
	| "ObjectiveReward" -- prime d'objectif versée
	| "Star" -- nouvelle étoile de réputation
	| "Gift" -- décoration offerte reçue (palier)
	| "VisitorIncome" -- un client paie (forfait, location, chocolat)
	| "StationOpen" -- la station vient d'ouvrir
	| "UiConfirm" -- interface : valider (menus, Paramètres)
	| "UiBack" -- interface : retour
	-- Phase 3 (GDD v1.3 §10.2 à §10.4, critère 14 ; docs/ui/GAME_FEEL.md §2 bis) :
	| "GroomDone" -- piste entièrement damée (fin d'un passage complet)
	| "GroomRumble" -- dameuse qui avance : vibration douce et régulière, sans son ni visuel
	| "Recolor" -- couleurs d'un objet appliquées par le serveur
	| "PlaceBeauty100" -- un lieu atteint 100 de beauté (« Lieu magnifique ! »)
	-- Histoire (docs/ui/PHASE3_UI_HISTOIRE.md §5) :
	| "StoryFindMoney" -- trouvaille d'Émile : argent (enveloppe ouverte, pièces, montant)
	| "StoryFindSouvenir" -- trouvaille d'Émile : souvenir pour le musée
	| "StoryMission" -- nouvelle mission de l'histoire (ligne du HUD)
	-- Refonte des 10 premières minutes (docs/ui/REFONTE_UI.md §11 ; DEC-040 à DEC-048) :
	| "LevelUp" -- passage de niveau du joueur (badge, « Niveau 5 ! +1 ❄ »)
	| "Serve" -- le joueur encaisse un client au guichet (hauteur montante si on enchaîne : Context.pitch)
	| "PadAppear" -- un nouveau bouton au sol apparaît (pouf de neige + ding)
	| "PadReady" -- un bouton devient abordable (lanterne qui s'allume)
	| "PadHold" -- maintien sur un bouton > 50 € (ton qui monte)
	| "BuildRise" -- l'objet acheté sort de la neige
	| "Hire" -- embauche d'un employé
	| "BoostOn" -- boost activé
	| "BoostOff" -- boost terminé
	| "SkillUnlock" -- compétence de l'arbre débloquée
	| "DailyOpen" -- la fenêtre du cadeau du jour s'ouvre
	| "BoostGet" -- boost reçu (cadeau, objectif)
	| "GuideHint" -- indice de guidage (10 s sans achat alors qu'un bouton est abordable)
	| "UiMove" -- déplacement de la sélection
	| "UiTab" -- changement d'onglet (L1 / R1)
	| "UiOpen" -- ouverture d'une fenêtre
	| "UiClose" -- fermeture d'une fenêtre
	| "CoinLand" -- pièce arrivée sur le solde (« +5,00 € » en vert billet, son Coin discret) : gain d'une action du joueur
	| "CoinLandAuto" -- même pièce, SANS son : argent qui rentre tout seul (employés, petits endroits, cumul du solde)
	| "CoinRegister" -- 1re pièce d'une volée de gros gain arrivée (prime, cadeau, hors ligne) : son de caisse (UI/GainFx)
	| "XpFloat" -- « +14 XP » sous le badge de niveau (silencieux)
	| "HudPop" -- petit rebond silencieux d'un élément du HUD (message, skieurs)

export type Context = {
	gui: GuiObject?, -- élément d'interface qui « saute » (pop) ou se secoue (refus) ; sert aussi d'ancre au texte
	worldPosition: Vector3?, -- point du monde : texte flottant et particules à cet endroit
	text: string?, -- texte flottant déjà mis en forme par l'appelant (« −71,60 € », « Offert », « Niv. 2 »)
	strength: number?, -- 0..1, multiplie l'effet (ex. 0,5 pour un petit achat) ; 1 par défaut
	pitch: number?, -- hauteur du son (1 = normale, bornée 0,5..2) : encaissements enchaînés, sans variation aléatoire
	-- Clé de UI/FeedbackSounds jouée À LA PLACE du son de l'événement SI elle est déjà chargée (2026-12-17, gestes de la
	-- boucle du début) ; pas chargée (modération en cours, réseau) ou vide : le son habituel de l'événement.
	sound: string?,
	mute: boolean?, -- visuel et vibration sans le son : un autre événement du même geste le joue déjà
}

export type VisualLevel = "Full" | "Reduced" | "Off"

export type Settings = {
	vibration: boolean, -- vibrations de la manette
	vibrationIntensity: number, -- 0..1 (25, 50, 75, 100 % dans les Paramètres)
	sounds: boolean, -- sons d'action (les volumes viennent des groupes Effets et Interface)
	effectsVolume: number, -- 0..1
	interfaceVolume: number, -- 0..1
	visualEffects: VisualLevel, -- Complets : tout ; Réduits : pas de particules, pop léger ; Désactivés : rien
	reduceFlashes: boolean, -- Confort : particules sans lueur, moitié moins nombreuses
	reduceShake: boolean, -- Confort : pas de secousse d'interface
}

export type SettingsPatch = {
	vibration: boolean?,
	vibrationIntensity: number?,
	sounds: boolean?,
	effectsVolume: number?,
	interfaceVolume: number?,
	visualEffects: VisualLevel?,
	reduceFlashes: boolean?,
	reduceShake: boolean?,
}

-- ===== Profils des événements (valeurs de docs/ui/GAME_FEEL.md §2, à régler en jeu) =====

type Motor = "Large" | "Small"
type Pulse = { motor: Motor, intensity: number, ms: number, gapMs: number? }
type Profile = {
	visual: "Pop" | "Shake" | "None",
	pop: number, -- agrandissement du pop (0,12 = +12 %)
	floatColor: Color3,
	particles: number, -- nombre de particules au point du monde (0 = aucune)
	particleColor: Color3,
	sound: string, -- clé de FeedbackSounds
	group: "Effects" | "Interface",
	volume: number,
	pitchJitter: number, -- variation aléatoire de hauteur (évite la répétition), ± fraction
	cooldown: number, -- secondes minimum entre deux lectures du même événement
	haptic: { Pulse },
}

local GOLD = Color3.fromHex("FFC857")
local GREEN = Color3.fromHex("6EE09A")
-- Argent gagné (« +5,00 € » flottant, primes, encaissements, remboursements) : vert billet = Theme.Colors.Money
-- (2026-12-09, demande du créateur : le jeu est passé aux billets ; le contour sombre des textes flottants le garde
-- lisible sur la neige). L'or reste aux étoiles, niveaux, cadeaux et beauté. À RELIRE par ui-ux.
local MONEY = Color3.fromHex("4CC765")
local RED = Color3.fromHex("FF9A93") -- Signal (texte), STYLE_GUIDE §2
local SNOW = Color3.fromHex("F4F7FB")
local ICE = Color3.fromHex("8FD3FF")

local PROFILES: { [EventName]: Profile } = {
	PlacePoint = {
		visual = "Pop",
		pop = 0.06,
		floatColor = SNOW,
		particles = 6,
		particleColor = SNOW,
		sound = "Tick",
		group = "Effects",
		volume = 0.5,
		pitchJitter = 0.05,
		cooldown = 0.05,
		haptic = { { motor = "Small", intensity = 0.2, ms = 40 } },
	},
	Place = {
		visual = "Pop",
		pop = 0.1,
		floatColor = GOLD,
		particles = 14,
		particleColor = SNOW,
		sound = "Place",
		group = "Effects",
		volume = 0.7,
		pitchJitter = 0.04,
		cooldown = 0.1,
		haptic = { { motor = "Large", intensity = 0.35, ms = 80 } },
	},
	Purchase = {
		visual = "Pop",
		pop = 0.12,
		floatColor = SNOW,
		particles = 18,
		particleColor = SNOW,
		sound = "Purchase",
		group = "Effects",
		volume = 0.8,
		pitchJitter = 0.03,
		cooldown = 0.1,
		haptic = {
			{ motor = "Large", intensity = 0.45, ms = 90, gapMs = 50 },
			{ motor = "Small", intensity = 0.3, ms = 50 },
		},
	},
	Refuse = {
		visual = "Shake",
		pop = 0,
		floatColor = RED,
		particles = 0,
		particleColor = RED,
		sound = "Refuse",
		group = "Effects",
		volume = 0.55,
		pitchJitter = 0,
		cooldown = 0.4,
		haptic = {
			{ motor = "Small", intensity = 0.3, ms = 50, gapMs = 60 },
			{ motor = "Small", intensity = 0.3, ms = 50 },
		},
	},
	Remove = {
		visual = "Pop",
		pop = 0.08,
		floatColor = MONEY,
		particles = 12,
		particleColor = Color3.fromHex("C9D6EA"),
		sound = "Remove",
		group = "Effects",
		volume = 0.7,
		pitchJitter = 0.04,
		cooldown = 0.15,
		haptic = { { motor = "Large", intensity = 0.3, ms = 120 } },
	},
	Upgrade = {
		visual = "Pop",
		pop = 0.15,
		floatColor = GOLD,
		particles = 24,
		particleColor = ICE,
		sound = "Upgrade",
		group = "Effects",
		volume = 0.8,
		pitchJitter = 0,
		cooldown = 0.2,
		haptic = {
			{ motor = "Small", intensity = 0.3, ms = 60, gapMs = 40 },
			{ motor = "Large", intensity = 0.5, ms = 110 },
		},
	},
	ObjectiveReward = {
		visual = "Pop",
		pop = 0.18,
		floatColor = MONEY,
		particles = 20,
		particleColor = MONEY,
		sound = "Reward",
		group = "Effects",
		volume = 0.85,
		pitchJitter = 0,
		cooldown = 0.3,
		haptic = {
			{ motor = "Large", intensity = 0.5, ms = 90, gapMs = 60 },
			{ motor = "Small", intensity = 0.4, ms = 70 },
		},
	},
	Star = {
		visual = "Pop",
		pop = 0.22,
		floatColor = GOLD,
		particles = 40,
		particleColor = GOLD,
		sound = "Star",
		group = "Effects",
		volume = 0.9,
		pitchJitter = 0,
		cooldown = 1,
		haptic = {
			{ motor = "Large", intensity = 0.4, ms = 80, gapMs = 70 },
			{ motor = "Large", intensity = 0.6, ms = 80, gapMs = 70 },
			{ motor = "Large", intensity = 0.8, ms = 160 },
		},
	},
	Gift = {
		visual = "Pop",
		pop = 0.15,
		floatColor = GOLD,
		particles = 20,
		particleColor = GOLD,
		sound = "Gift",
		group = "Effects",
		volume = 0.8,
		pitchJitter = 0,
		cooldown = 0.5,
		haptic = {
			{ motor = "Small", intensity = 0.35, ms = 60, gapMs = 50 },
			{ motor = "Small", intensity = 0.35, ms = 60 },
		},
	},
	-- 2026-12-08 (retour PS5 du créateur : « le son de l'argent qui rentre est abusif, le couper quand on ne le fait
	-- pas manuellement ») : revenu automatique des visiteurs MUET (la pièce flottante reste) ; le son d'encaissement
	-- est réservé aux gestes du joueur (Serve, CoinLand).
	VisitorIncome = {
		visual = "None", -- la pièce flottante existe déjà (VisitorController) : ni son ni vibration
		pop = 0,
		floatColor = MONEY,
		particles = 0,
		particleColor = MONEY,
		sound = "",
		group = "Effects",
		volume = 0.35,
		pitchJitter = 0.08,
		cooldown = 0.25,
		haptic = {},
	},
	StationOpen = {
		visual = "Pop",
		pop = 0.2,
		floatColor = GREEN,
		particles = 50,
		particleColor = SNOW,
		sound = "StationOpen",
		group = "Effects",
		volume = 0.9,
		pitchJitter = 0,
		cooldown = 2,
		haptic = {
			{ motor = "Large", intensity = 0.6, ms = 200, gapMs = 100 },
			{ motor = "Small", intensity = 0.4, ms = 120 },
		},
	},
	UiConfirm = {
		visual = "Pop",
		pop = 0.05,
		floatColor = SNOW,
		particles = 0,
		particleColor = SNOW,
		sound = "UiConfirm",
		group = "Interface",
		volume = 0.5,
		pitchJitter = 0,
		cooldown = 0.05,
		haptic = { { motor = "Small", intensity = 0.15, ms = 30 } },
	},
	UiBack = {
		visual = "None",
		pop = 0,
		floatColor = SNOW,
		particles = 0,
		particleColor = SNOW,
		sound = "UiBack",
		group = "Interface",
		volume = 0.45,
		pitchJitter = 0,
		cooldown = 0.05,
		haptic = {},
	},
	-- Phase 3.
	GroomDone = {
		visual = "Pop",
		pop = 0.2,
		floatColor = ICE,
		particles = 40,
		particleColor = SNOW,
		sound = "GroomDone",
		group = "Effects",
		volume = 0.85,
		pitchJitter = 0,
		cooldown = 2,
		haptic = {
			{ motor = "Large", intensity = 0.45, ms = 120, gapMs = 80 },
			{ motor = "Small", intensity = 0.45, ms = 90 },
		},
	},
	GroomRumble = {
		visual = "None",
		pop = 0,
		floatColor = SNOW,
		particles = 0,
		particleColor = SNOW,
		sound = "", -- moteur : aucun son court ici (le bruit du moteur appartient au modèle de la dameuse)
		group = "Effects",
		volume = 0,
		pitchJitter = 0,
		cooldown = 0.45,
		haptic = { { motor = "Large", intensity = 0.15, ms = 160 } },
	},
	Recolor = {
		visual = "Pop",
		pop = 0.1,
		floatColor = GOLD,
		particles = 16,
		particleColor = ICE,
		sound = "Recolor",
		group = "Effects",
		volume = 0.7,
		pitchJitter = 0.03,
		cooldown = 0.2,
		haptic = { { motor = "Small", intensity = 0.3, ms = 70 } },
	},
	PlaceBeauty100 = {
		visual = "Pop",
		pop = 0.22,
		floatColor = GOLD,
		particles = 36,
		particleColor = GOLD,
		sound = "PlaceBeauty100",
		group = "Effects",
		volume = 0.85,
		pitchJitter = 0,
		cooldown = 1,
		haptic = {
			{ motor = "Small", intensity = 0.35, ms = 60, gapMs = 60 },
			{ motor = "Large", intensity = 0.55, ms = 140 },
		},
	},
	-- Histoire (docs/ui/PHASE3_UI_HISTOIRE.md §5, GDD v1.4 §11.3) : sons EXISTANTS seulement (aucun nouveau fichier).
	StoryFindMoney = {
		visual = "Pop",
		pop = 0.2,
		floatColor = MONEY,
		particles = 0,
		particleColor = MONEY,
		sound = "Reward", -- carillon + pièces
		group = "Effects",
		volume = 0.85,
		pitchJitter = 0,
		cooldown = 1,
		haptic = {
			{ motor = "Large", intensity = 0.5, ms = 90, gapMs = 60 },
			{ motor = "Small", intensity = 0.45, ms = 60, gapMs = 50 },
			{ motor = "Small", intensity = 0.35, ms = 60 },
		},
	},
	StoryFindSouvenir = {
		visual = "Pop",
		pop = 0.15,
		floatColor = GOLD,
		particles = 0,
		particleColor = GOLD,
		sound = "Gift", -- grelots : un trésor en soi, jamais un « dommage »
		group = "Effects",
		volume = 0.8,
		pitchJitter = 0,
		cooldown = 1,
		haptic = {
			{ motor = "Small", intensity = 0.35, ms = 60, gapMs = 70 },
			{ motor = "Large", intensity = 0.4, ms = 120 },
		},
	},
	StoryMission = {
		visual = "Pop",
		pop = 0.1,
		floatColor = SNOW,
		particles = 0,
		particleColor = SNOW,
		sound = "UiConfirm",
		group = "Interface",
		volume = 0.5,
		pitchJitter = 0,
		cooldown = 0.5,
		haptic = { { motor = "Small", intensity = 0.25, ms = 50 } },
	},
}

-- Refonte (REFONTE_UI §11) : profils compacts. Sons « neufs » de FeedbackSounds (chaîne vide = silence sans erreur).
local function simple(
	visual: "Pop" | "Shake" | "None",
	pop: number,
	floatColor: Color3,
	particles: number,
	sound: string,
	group: "Effects" | "Interface",
	volume: number,
	cooldown: number,
	haptic: { Pulse }
): Profile
	return {
		visual = visual,
		pop = pop,
		floatColor = floatColor,
		particles = particles,
		particleColor = floatColor,
		sound = sound,
		group = group,
		volume = volume,
		pitchJitter = 0,
		cooldown = cooldown,
		haptic = haptic,
	}
end

PROFILES.LevelUp = simple("Pop", 0.25, GOLD, 30, "LevelUp", "Effects", 0.9, 0.5, {
	{ motor = "Small", intensity = 0.3, ms = 60, gapMs = 40 },
	{ motor = "Large", intensity = 0.55, ms = 160 },
})
PROFILES.Serve = simple("Pop", 0.08, MONEY, 0, "Serve", "Effects", 0.75, 0.05, {
	{ motor = "Small", intensity = 0.22, ms = 40 },
})
PROFILES.PadAppear = simple("Pop", 0.1, SNOW, 16, "PadAppear", "Effects", 0.7, 0.3, {})
PROFILES.PadReady = simple("None", 0, GREEN, 0, "PadReady", "Effects", 0.5, 1.5, {})
PROFILES.PadHold = simple("None", 0, SNOW, 0, "PadHold", "Effects", 0.6, 0.3, {
	{ motor = "Small", intensity = 0.15, ms = 120 },
})
PROFILES.BuildRise = simple("Pop", 0.1, SNOW, 22, "BuildRise", "Effects", 0.8, 0.5, {
	{ motor = "Large", intensity = 0.3, ms = 80, gapMs = 120 },
	{ motor = "Large", intensity = 0.3, ms = 80 },
})
PROFILES.Hire = simple("Pop", 0.15, GOLD, 18, "Hire", "Effects", 0.85, 0.5, {
	{ motor = "Large", intensity = 0.4, ms = 100, gapMs = 60 },
	{ motor = "Small", intensity = 0.3, ms = 60 },
})
PROFILES.BoostOn = simple("Pop", 0.15, GOLD, 0, "BoostOn", "Effects", 0.8, 0.3, {
	{ motor = "Large", intensity = 0.4, ms = 140 },
})
PROFILES.BoostOff = simple("None", 0, SNOW, 0, "BoostOff", "Effects", 0.6, 0.5, {})
PROFILES.SkillUnlock = simple("Pop", 0.18, ICE, 0, "SkillUnlock", "Interface", 0.8, 0.15, {
	{ motor = "Small", intensity = 0.3, ms = 60, gapMs = 40 },
	{ motor = "Large", intensity = 0.45, ms = 110 },
})
PROFILES.DailyOpen = simple("None", 0, SNOW, 0, "DailyOpen", "Interface", 0.7, 0.5, {})
PROFILES.BoostGet = simple("Pop", 0.15, GOLD, 0, "BoostGet", "Effects", 0.8, 0.3, {
	{ motor = "Small", intensity = 0.3, ms = 80 },
})
PROFILES.GuideHint = simple("None", 0, ICE, 0, "GuideHint", "Effects", 0.5, 8, {})
PROFILES.UiMove = simple("None", 0, SNOW, 0, "UiMove", "Interface", 0.3, 0.04, {})
PROFILES.UiTab = simple("None", 0, SNOW, 0, "UiTab", "Interface", 0.5, 0.08, {
	{ motor = "Small", intensity = 0.12, ms = 30 },
})
PROFILES.UiOpen = simple("None", 0, SNOW, 0, "UiOpen", "Interface", 0.5, 0.1, {})
PROFILES.UiClose = simple("None", 0, SNOW, 0, "UiClose", "Interface", 0.45, 0.1, {})
PROFILES.CoinLand = simple("Pop", 0.1, MONEY, 0, "Coin", "Effects", 0.35, 0.03, {})
PROFILES.CoinLandAuto = simple("Pop", 0.1, MONEY, 0, "", "Effects", 0, 0.03, {}) -- 2026-12-08 : muet (gain automatique)
-- 2026-12-12 (règle n° 9 de l'audit des débuts, UI/GainFx) : volée d'un gros gain sans geste de caisse (prime, cadeau,
-- hors ligne, gain inconnu) : le son de caisse déjà choisi par le créateur (« Serve », Cash Register), plus doux.
PROFILES.CoinRegister = simple("Pop", 0.14, MONEY, 0, "Serve", "Effects", 0.6, 0.25, {
	{ motor = "Small", intensity = 0.25, ms = 50 },
})
PROFILES.XpFloat = simple("Pop", 0.08, ICE, 0, "", "Interface", 0, 0.2, {})
PROFILES.HudPop = simple("Pop", 0.08, SNOW, 0, "", "Interface", 0, 0.1, {})

-- ===== Constantes =====

-- "Effect" : HapticEffect (API recommandée par Roblox) avec repli automatique sur SetMotor si la création échoue.
-- "Motor" : HapticService:SetMotor seulement (API remplacée mais toujours présente). À basculer si le test PS5
-- montre que HapticEffect ne vibre pas (problème signalé sur le DevForum).
local HAPTIC_BACKEND: "Effect" | "Motor" = "Effect"
local MIN_HAPTIC = 0.12 -- en dessous de 0,1, certains clients ne vibrent pas (annonce Roblox, septembre 2025)
local HAPTIC_MIN_INTERVAL = 0.08 -- deux vibrations ne se chevauchent jamais
local MAX_FLOATS = 6 -- textes flottants simultanés
local FLOAT_SECONDS = 1.1
local FLOAT_RISE_PX = 70
local FLOAT_MARGIN_PX = 8 -- texte flottant jamais à moins de 8 px du bord de l'écran du retour
local FLOAT_BAND_GAP_PX = 10 -- écart sous le plus bas des bandeaux du haut (UI/OneCueRules.FloatTop)
local POP_SECONDS = 0.09
local SHAKE_DEGREES = 3
local BASE_SCALE_ATTR = "MET_FeedbackBaseScale"
local FOLDER_NAME = "MET_Feedback"

local DEFAULT_SETTINGS: Settings = table.freeze({
	vibration = true,
	vibrationIntensity = 1,
	sounds = true,
	effectsVolume = 1,
	interfaceVolume = 1,
	visualEffects = "Full" :: VisualLevel,
	reduceFlashes = false,
	reduceShake = false,
})

-- ===== État =====

local Feedback = {}

local settings: Settings = table.clone(DEFAULT_SETTINGS)
local lastPlayed: { [string]: number } = {}
local lastHaptic = 0
local hapticToken = 0
local effectSupported = HAPTIC_BACKEND == "Effect"
local activeFloats = 0
local random = Random.new()
local sounds: { [string]: Sound } = {}
local groups: { [string]: SoundGroup } = {}
local screenGui: ScreenGui? = nil
local worldFolder: Folder? = nil
local suppressed = false -- cinématique en cours : aucun retour de jeu (Feedback.SetSuppressed)
-- Arène des coffres (DEC-133, Feedback.SetSceneMode) : textes flottants cachés et retours de JEU coupés (« +3,00 € »,
-- « +1 XP », pièces), mais sons d'interface et mises en scène (PlayTone, PlayPulses) gardés : la scène a besoin d'eux.
local sceneMode = false
-- Bandeaux du haut visibles (Feedback.SetTopBands, fourni par UI/RefonteHud) : les gains flottants passent dessous.
local topBands: (() -> { GuiObject })? = nil

local function textFont(): Font
	local ok, font = pcall(Font.new, "rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
	return if ok then font else Font.fromEnum(Enum.Font.GothamBold)
end
local FONT = textFont()

-- ===== Lecture de l'environnement =====

local function reducedMotion(): boolean
	local ok, value = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return ok and value == true
end

-- Manette = entrée active (PreferredInput si disponible, sinon dernier type d'entrée).
local function gamepadInput(): Enum.UserInputType?
	local last = UserInputService:GetLastInputType()
	local isPadLast = string.sub(last.Name, 1, 7) == "Gamepad"
	local ok, preferred = pcall(function()
		return (UserInputService :: any).PreferredInput
	end)
	if ok and preferred ~= nil then
		local padPreferred = preferred == (Enum :: any).PreferredInput.Gamepad
		if not padPreferred then
			return nil
		end
		return if isPadLast then last else Enum.UserInputType.Gamepad1
	end
	return if isPadLast then last else nil
end

-- ===== Son =====

local function soundGroup(name: "Effects" | "Interface"): SoundGroup
	local existing = groups[name]
	if existing then
		return existing
	end
	local group = Instance.new("SoundGroup")
	group.Name = "MET_" .. name
	group.Volume = if name == "Effects" then settings.effectsVolume else settings.interfaceVolume
	group.Parent = SoundService
	groups[name] = group
	return group
end

local function soundFor(key: string, groupName: "Effects" | "Interface"): Sound?
	local cached = sounds[key]
	if cached then
		return cached
	end
	local id = (FeedbackSounds :: any)[key]
	if typeof(id) ~= "string" or id == "" then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.Name = "MET_" .. key
	sound.SoundId = id
	sound.SoundGroup = soundGroup(groupName)
	sound.Parent = SoundService
	sounds[key] = sound
	return sound
end

local function playSound(profile: Profile, strength: number, pitch: number?)
	if not settings.sounds then
		return
	end
	local sound = soundFor(profile.sound, profile.group)
	if sound == nil then
		return
	end
	-- Réglage propre à la clé (FeedbackSounds.Tuning) : un même son repris sous plusieurs clés reste distinct.
	local tuning: { volume: number, pitch: number }? = FeedbackSounds.Tuning[profile.sound]
	local tunedVolume = if tuning then tuning.volume else 1
	local tunedPitch = if tuning then tuning.pitch else 1
	sound.Volume = profile.volume * tunedVolume * math.clamp(0.6 + 0.4 * strength, 0, 1)
	local base = if pitch then pitch else 1 + (random:NextNumber() * 2 - 1) * profile.pitchJitter
	sound.PlaybackSpeed = math.clamp(base * tunedPitch, 0.5, 2)
	sound.TimePosition = 0
	sound:Play()
end

-- ===== Vibration =====

local function playMotors(input: Enum.UserInputType, pulses: { Pulse }, scale: number)
	hapticToken += 1
	local token = hapticToken
	task.spawn(function()
		for _, pulse in pulses do
			if hapticToken ~= token then
				return
			end
			local motor = if pulse.motor == "Large" then Enum.VibrationMotor.Large else Enum.VibrationMotor.Small
			local value = math.clamp(pulse.intensity * scale, MIN_HAPTIC, 1)
			pcall(HapticService.SetMotor, HapticService, input, motor, value)
			task.wait(pulse.ms / 1000)
			pcall(HapticService.SetMotor, HapticService, input, motor, 0)
			if pulse.gapMs then
				task.wait(pulse.gapMs / 1000)
			end
		end
	end)
end

-- HapticEffect « Custom » : une courbe (temps en millisecondes, intensité 0..1) construite à partir des impulsions.
-- Le choix du moteur (Large / Small) n'existe pas dans cette API : il ne sert qu'au repli SetMotor.
local function playEffect(pulses: { Pulse }, scale: number): boolean
	local ok = pcall(function()
		local keys = {}
		local t = 0
		for index, pulse in pulses do
			local value = math.clamp(pulse.intensity * scale, MIN_HAPTIC, 1)
			table.insert(keys, FloatCurveKey.new(t, value, Enum.KeyInterpolationMode.Constant))
			t += pulse.ms
			local gap = pulse.gapMs or 0
			if gap > 0 or index == #pulses then
				table.insert(keys, FloatCurveKey.new(t, 0, Enum.KeyInterpolationMode.Constant))
				t += gap
			end
		end
		local effect = Instance.new("HapticEffect") :: any
		effect.Type = (Enum :: any).HapticEffectType.Custom
		effect:SetWaveformKeys(keys)
		effect.Parent = Workspace
		effect:Play()
		Debris:AddItem(effect, t / 1000 + 0.5)
	end)
	return ok
end

local function playHaptic(profile: Profile, strength: number)
	if not settings.vibration or settings.vibrationIntensity <= 0 or #profile.haptic == 0 then
		return
	end
	local input = gamepadInput()
	if input == nil then
		return
	end
	local now = os.clock()
	if now - lastHaptic < HAPTIC_MIN_INTERVAL then
		return
	end
	lastHaptic = now
	local scale = settings.vibrationIntensity * strength
	if effectSupported and playEffect(profile.haptic, scale) then
		return
	end
	effectSupported = false -- HapticEffect indisponible : repli définitif sur SetMotor pour la session
	local supported = true
	pcall(function()
		supported = HapticService:IsVibrationSupported(input)
	end)
	if supported then
		playMotors(input, profile.haptic, scale)
	end
end

-- ===== Visuel : interface =====

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, reverses: boolean?)
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, reverses == true)
	TweenService:Create(instance, info, goal):Play()
end

-- Pop : agrandit brièvement l'élément puis revient (UIScale existant réutilisé, sa valeur d'origine est gardée).
local function pop(gui: GuiObject, amount: number)
	local scale = gui:FindFirstChildOfClass("UIScale")
	if scale == nil then
		local created = Instance.new("UIScale")
		created.Name = "MET_FeedbackScale"
		created.Parent = gui
		scale = created
	end
	local uiScale = scale :: UIScale
	local base = uiScale:GetAttribute(BASE_SCALE_ATTR)
	if typeof(base) ~= "number" then
		base = uiScale.Scale
		uiScale:SetAttribute(BASE_SCALE_ATTR, base)
	end
	local baseScale = base :: number
	uiScale.Scale = baseScale
	tween(uiScale, POP_SECONDS, { Scale = baseScale * (1 + amount) }, true)
end

-- Secousse de refus : petite rotation gauche-droite (n'interfère pas avec les UIListLayout).
local function shake(gui: GuiObject)
	local base = gui.Rotation
	task.spawn(function()
		for _, angle in { SHAKE_DEGREES, -SHAKE_DEGREES, SHAKE_DEGREES * 0.5, 0 } do
			if gui.Parent == nil then
				return
			end
			gui.Rotation = base + angle
			task.wait(0.05)
		end
		gui.Rotation = base
	end)
end

local function screen(): ScreenGui?
	if screenGui and screenGui.Parent then
		return screenGui
	end
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	if playerGui == nil then
		return nil
	end
	local created = Instance.new("ScreenGui")
	created.Name = "MET_Feedback"
	created.ResetOnSpawn = false
	created.IgnoreGuiInset = false -- mêmes repères que MET_Hud (AbsolutePosition comparables)
	created.DisplayOrder = 5
	created.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	created.Enabled = not (suppressed or sceneMode) -- créé pendant une cinématique ou l'arène : caché aussi
	pcall(function()
		(created :: any).ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
	end)
	created.Parent = playerGui
	screenGui = created
	return created
end

local function floatLabel(parent: Instance, text: string, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Float"
	label.BackgroundTransparency = 1
	label.FontFace = FONT
	label.Text = text
	label.TextColor3 = color
	label.TextScaled = true
	label.TextStrokeTransparency = 1
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromHex("0E1830")
	stroke.Thickness = 2
	stroke.Transparency = 0.2
	stroke.Parent = label
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = 18
	limit.MaxTextSize = 44
	limit.Parent = label
	label.Parent = parent
	return label
end

-- `downward` : le texte descend au lieu de monter (élément collé en haut de l'écran : il ne sort jamais de l'écran).
local function animateFloat(label: TextLabel, still: boolean, cleanup: Instance, downward: boolean?)
	activeFloats += 1
	local stroke = label:FindFirstChildOfClass("UIStroke")
	if not still then
		local rise = if downward then -FLOAT_RISE_PX * 0.6 else FLOAT_RISE_PX
		local target = label.Position - UDim2.fromOffset(0, rise)
		TweenService:Create(label, TweenInfo.new(FLOAT_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = target,
		}):Play()
	end
	task.delay(FLOAT_SECONDS * 0.55, function()
		local fade = TweenInfo.new(FLOAT_SECONDS * 0.45)
		TweenService:Create(label, fade, { TextTransparency = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		end
	end)
	task.delay(FLOAT_SECONDS + 0.05, function()
		activeFloats -= 1
		cleanup:Destroy()
	end)
end

-- Texte flottant à l'écran, sous l'élément `gui` s'il est donné, sinon au tiers haut de l'écran.
local function floatOnScreen(text: string, color: Color3, gui: GuiObject?, still: boolean)
	local root = screen()
	if root == nil then
		return
	end
	local holder = Instance.new("Frame")
	holder.Name = "FloatHolder"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromScale(1, 1)
	holder.Parent = root
	local label = floatLabel(holder, text, color)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Size = UDim2.fromScale(0.22, 0.07)
	local downward = false
	if gui and gui.Parent then
		-- Play du 2026-12-09 : « +N XP » sous la plaque de niveau (tout en haut) montait hors de l'écran. Positions
		-- relatives à l'écran du retour (zone sûre comprise) ; si la montée sortait de la zone visible (marge 8 px), le
		-- texte descend sous l'élément au lieu de monter, et reste dans l'écran sur les côtés.
		local origin = root.AbsolutePosition
		local area = root.AbsoluteSize
		local center = gui.AbsolutePosition + gui.AbsoluteSize / 2 - origin
		local top = gui.AbsolutePosition.Y + gui.AbsoluteSize.Y - origin.Y
		local height = area.Y * 0.07
		local halfWidth = area.X * 0.11
		downward = top - FLOAT_RISE_PX < FLOAT_MARGIN_PX
		local x = if area.X > 2 * (halfWidth + FLOAT_MARGIN_PX)
			then math.clamp(center.X, halfWidth + FLOAT_MARGIN_PX, area.X - halfWidth - FLOAT_MARGIN_PX)
			else center.X
		local y = math.clamp(top, FLOAT_MARGIN_PX, math.max(FLOAT_MARGIN_PX, area.Y - height - FLOAT_RISE_PX))
		-- 3e essai du créateur (2026-12-10) : « +5,00 € » et « +1 XP » passaient derrière le bandeau d'objectif. Même
		-- règle que les messages : sous le plus bas des bandeaux du haut qui croisent sa colonne (UI/OneCueRules).
		local reader = topBands
		if reader then
			local ok, list = pcall(reader)
			if ok and typeof(list) == "table" then
				local bands: { OneCueRules.Band } = {}
				for _, band in list do
					if typeof(band) == "Instance" and band:IsA("GuiObject") and band.Visible then
						local position = band.AbsolutePosition - origin
						table.insert(bands, {
							left = position.X,
							right = position.X + band.AbsoluteSize.X,
							bottom = position.Y + band.AbsoluteSize.Y,
						})
					end
				end
				y, downward = OneCueRules.FloatTop({
					y = y,
					anchorTop = gui.AbsolutePosition.Y - origin.Y,
					left = x - halfWidth,
					right = x + halfWidth,
					rise = FLOAT_RISE_PX,
					downward = downward,
				}, bands, FLOAT_BAND_GAP_PX)
			end
		end
		label.Position = UDim2.fromOffset(x, y)
	else
		label.Position = UDim2.fromScale(0.5, 0.3)
	end
	animateFloat(label, still, holder, downward)
end

-- ===== Visuel : monde =====

local function folder(): Folder
	if worldFolder and worldFolder.Parent then
		return worldFolder
	end
	local created = Instance.new("Folder")
	created.Name = FOLDER_NAME
	created.Parent = Workspace
	worldFolder = created
	return created
end

local function anchorPart(position: Vector3): Part
	local part = Instance.new("Part")
	part.Name = "FeedbackAnchor"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(position)
	part.Parent = folder()
	return part
end

-- Taille des particules proportionnelle à la distance de la caméra (la vue d'ensemble est à ~390 studs).
local function particleSize(position: Vector3): number
	local camera = Workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - position).Magnitude else 60
	return math.clamp(distance / 60, 0.6, 7)
end

local function burst(part: Part, profile: Profile, count: number)
	local size = particleSize(part.Position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.5, 0.9)
	emitter.Speed = NumberRange.new(size * 4, size * 7)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -size * 6, 0)
	emitter.Drag = 2
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Color = ColorSequence.new(profile.particleColor)
	emitter.LightEmission = if settings.reduceFlashes then 0 else 0.5
	emitter.Transparency = NumberSequence.new(0.1, 1)
	emitter.Parent = part
	emitter:Emit(count)
end

local function floatInWorld(part: Part, text: string, color: Color3, still: boolean)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "FeedbackText"
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.MaxDistance = 1200
	billboard.Size = UDim2.fromOffset(260, 150) -- taille fixe en pixels : lisible même en vue d'ensemble
	billboard.Adornee = part
	billboard.Parent = part
	local label = floatLabel(billboard, text, color)
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Size = UDim2.new(1, 0, 0, 48)
	label.Position = UDim2.new(0.5, 0, 1, -48)
	animateFloat(label, still, billboard)
end

local function playVisual(profile: Profile, context: Context?, strength: number)
	local level = settings.visualEffects
	if level == "Off" then
		return
	end
	local still = reducedMotion()
	local gui = context and context.gui
	if gui and not still then
		if profile.visual == "Pop" then
			local amount = profile.pop * strength * (if level == "Reduced" then 0.5 else 1)
			if amount > 0 then
				pop(gui, amount)
			end
		elseif profile.visual == "Shake" and not settings.reduceShake then
			shake(gui)
		end
	end
	local text = context and context.text
	local position = context and context.worldPosition
	if position then
		local count = if level == "Reduced" then 0 else math.floor(profile.particles * strength + 0.5)
		if settings.reduceFlashes then
			count = math.floor(count / 2)
		end
		local wantsText = text ~= nil and text ~= "" and activeFloats < MAX_FLOATS
		if count <= 0 and not wantsText then
			return
		end
		local part = anchorPart(position)
		Debris:AddItem(part, FLOAT_SECONDS + 1.2)
		if count > 0 then
			burst(part, profile, count)
		end
		if wantsText then
			floatInWorld(part, text :: string, profile.floatColor, still)
		end
	elseif text and text ~= "" and activeFloats < MAX_FLOATS then
		floatOnScreen(text, profile.floatColor, gui, still)
	end
end

-- ===== API publique =====

Feedback.Events = table.freeze({
	"PlacePoint",
	"Place",
	"Purchase",
	"Refuse",
	"Remove",
	"Upgrade",
	"ObjectiveReward",
	"Star",
	"Gift",
	"VisitorIncome",
	"StationOpen",
	"UiConfirm",
	"UiBack",
	"GroomDone",
	"GroomRumble",
	"Recolor",
	"PlaceBeauty100",
	"StoryFindMoney",
	"StoryFindSouvenir",
	"StoryMission",
	"LevelUp",
	"Serve",
	"PadAppear",
	"PadReady",
	"PadHold",
	"BuildRise",
	"Hire",
	"BoostOn",
	"BoostOff",
	"SkillUnlock",
	"DailyOpen",
	"BoostGet",
	"GuideHint",
	"UiMove",
	"UiTab",
	"UiOpen",
	"UiClose",
	"CoinLand",
	"CoinLandAuto",
	"CoinRegister",
	"XpFloat",
	"HudPop",
})

-- Un geste = un seul son de menu (2026-12-18) : ouvrir, fermer ou changer d'onglet l'emporte sur le « valider » ou le
-- « retour » du bouton pressé au même instant, quel que soit l'ordre des appels. L'effet visuel et la vibration restent.
local MENU_MOVE = { UiOpen = true, UiClose = true, UiTab = true }
local MENU_PRESS = { "UiConfirm", "UiBack", "UiMove" }
local GESTURE_SECONDS = 0.06
local lastMenuMove = -math.huge

local function menuSoundHeard(key: string): boolean
	local now = os.clock()
	if MENU_MOVE[key] then
		lastMenuMove = now
		for _, press in MENU_PRESS do
			local sound = sounds[press]
			if sound and now - (lastPlayed[press] or -math.huge) < GESTURE_SECONDS then
				sound:Stop()
			end
		end
		return true
	end
	return table.find(MENU_PRESS, key) == nil or now - lastMenuMove >= GESTURE_SECONDS
end

-- Joue l'effet complet d'un événement. Nom inconnu ou appel trop rapproché (cooldown) : ignoré sans erreur.
function Feedback.Play(eventName: EventName, context: Context?)
	local profile = PROFILES[eventName]
	if profile == nil or suppressed or (sceneMode and profile.group ~= "Interface") then
		return
	end
	local now = os.clock()
	local last = lastPlayed[eventName]
	if last and now - last < profile.cooldown then
		return
	end
	lastPlayed[eventName] = now
	local strength = 1
	if context and typeof(context.strength) == "number" then
		strength = math.clamp(context.strength, 0, 1)
	end
	local okVisual, visualError = pcall(playVisual, profile, context, strength)
	if not okVisual then
		warn(`[Feedback] visuel {eventName} : {visualError}`)
	end
	local pitch = if context and typeof(context.pitch) == "number" then context.pitch else nil
	local heard = profile
	local other = if context then context.sound else nil
	if typeof(other) == "string" and Feedback.ToneReady(other, profile.group) then
		heard = table.clone(profile)
		heard.sound = other
	end
	if not (context and context.mute) and menuSoundHeard(heard.sound) then
		pcall(playSound, heard, strength, pitch)
	end
	pcall(playHaptic, profile, strength)
end

-- La clé a-t-elle un son DÉJÀ chargé ? Le premier appel le crée (il se charge alors en arrière-plan) et répond faux.
-- Sert de repli : un son encore en modération ne se charge pas, l'appelant garde l'ancien. Jamais d'erreur.
function Feedback.ToneReady(key: string, group: ("Effects" | "Interface")?): boolean
	local ok, sound = pcall(soundFor, key, group or "Effects")
	return ok and sound ~= nil and sound.IsLoaded
end

-- Son seul (clé de UI/FeedbackSounds), avec les réglages du joueur (Sons, volume Effets ou Interface) : mises en scène
-- longues qui enchaînent plusieurs sons (UI/RarityReveal, DEC-097 ; UI/PurchaseJoy, DEC-095). `volume` 0..1,
-- `pitch` 0,5..2 (le Tuning de la clé s'applique en plus). Rien pendant une cinématique.
function Feedback.PlayTone(key: string, volume: number?, pitch: number?, group: ("Effects" | "Interface")?)
	if suppressed then
		return
	end
	local profile = {
		sound = key,
		group = group or "Effects",
		volume = math.clamp(volume or 1, 0, 1),
		pitchJitter = 0,
	}
	pcall(playSound, profile :: any, 1, pitch or 1)
end

-- Vibration seule (impulsions { motor, intensity, ms, gapMs? }), avec les réglages du joueur ; manette seulement.
function Feedback.PlayPulses(pulses: { any }, strength: number?)
	if suppressed or #pulses == 0 then
		return
	end
	pcall(playHaptic, { haptic = pulses } :: any, math.clamp(strength or 1, 0, 1))
end

export type VisualOptions = {
	visualEffects: VisualLevel,
	reduceFlashes: boolean,
	reduceShake: boolean,
	reducedMotion: boolean,
}

-- Réglages visuels lus par les mises en scène longues (UI/RarityReveal) : Effets visuels, Confort, Réduire les mouvements.
function Feedback.VisualOptions(): VisualOptions
	return {
		visualEffects = settings.visualEffects,
		reduceFlashes = settings.reduceFlashes,
		reduceShake = settings.reduceShake,
		reducedMotion = reducedMotion(),
	}
end

-- Cinématiques (CinematicController, 2026-12-07) : pendant qu'une cinématique joue, aucun retour de jeu (textes
-- flottants « +3,00 € », « +1 XP », particules, sons, vibrations) ; ceux déjà à l'écran sont cachés.
local function applyHidden()
	local hidden = suppressed or sceneMode
	local root = screenGui
	if root then
		root.Enabled = not hidden
	end
	local world = worldFolder
	if world then
		for _, descendant in world:GetDescendants() do
			if descendant:IsA("BillboardGui") then
				descendant.Enabled = not hidden
			elseif descendant:IsA("ParticleEmitter") and hidden then
				descendant:Clear()
			end
		end
	end
end

function Feedback.SetSuppressed(on: boolean)
	suppressed = on == true
	applyHidden()
end

-- Arène 3D des coffres (UI/ChestOpening, DEC-133) : pendant la scène, textes flottants (écran et monde) cachés et
-- retours de jeu ignorés (événements du groupe « Effects ») ; les sons d'interface (« Interface »), PlayTone et
-- PlayPulses jouent toujours (sons de l'arène et de la révélation). Indépendant de SetSuppressed (cinématiques).
function Feedback.SetSceneMode(on: boolean)
	sceneMode = on == true
	applyHidden()
end

-- Bandeaux du haut (planche, prochain achat, objectif) que les gains flottants ne doivent jamais recouvrir ni passer
-- dessous (3e essai du créateur, 2026-12-10). `read` renvoie les cadres ; seuls les visibles comptent. nil : aucun.
function Feedback.SetTopBands(read: (() -> { GuiObject })?)
	topBands = read
end

function Feedback.IsSuppressed(): boolean
	return suppressed
end

function Feedback.IsSceneMode(): boolean
	return sceneMode
end

-- Applique des réglages (écran Paramètres, données du joueur). Champs absents ou mal typés : ignorés.
function Feedback.SetSettings(patch: SettingsPatch)
	if typeof(patch.vibration) == "boolean" then
		settings.vibration = patch.vibration
	end
	if typeof(patch.vibrationIntensity) == "number" then
		settings.vibrationIntensity = math.clamp(patch.vibrationIntensity, 0, 1)
	end
	if typeof(patch.sounds) == "boolean" then
		settings.sounds = patch.sounds
	end
	if typeof(patch.effectsVolume) == "number" then
		settings.effectsVolume = math.clamp(patch.effectsVolume, 0, 1)
		if groups.Effects then
			groups.Effects.Volume = settings.effectsVolume
		end
	end
	if typeof(patch.interfaceVolume) == "number" then
		settings.interfaceVolume = math.clamp(patch.interfaceVolume, 0, 1)
		if groups.Interface then
			groups.Interface.Volume = settings.interfaceVolume
		end
	end
	local visual = patch.visualEffects
	if visual == "Full" or visual == "Reduced" or visual == "Off" then
		settings.visualEffects = visual
	end
	if typeof(patch.reduceFlashes) == "boolean" then
		settings.reduceFlashes = patch.reduceFlashes
	end
	if typeof(patch.reduceShake) == "boolean" then
		settings.reduceShake = patch.reduceShake
	end
	if not settings.vibration then
		hapticToken += 1 -- arrête une séquence SetMotor en cours
	end
end

function Feedback.GetSettings(): Settings
	return table.clone(settings)
end

function Feedback.DefaultSettings(): Settings
	return table.clone(DEFAULT_SETTINGS)
end

-- Précharge les sons renseignés (à appeler une fois au démarrage du client, hors chemin critique).
function Feedback.Preload()
	task.spawn(function()
		local list: { Instance } = {}
		for _, eventName in Feedback.Events do
			local profile = PROFILES[eventName :: EventName]
			local sound = soundFor(profile.sound, profile.group)
			if sound then
				table.insert(list, sound)
			end
		end
		if #list > 0 then
			pcall(ContentProvider.PreloadAsync, ContentProvider, list)
		end
	end)
end

return Feedback
