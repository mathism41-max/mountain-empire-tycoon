--!strict
-- Settings : contrat des réglages du joueur (écran Paramètres, docs/ui/SETTINGS_SPEC.md §6). Propriétaire : lead-luau-developer.
-- Forme LISIBLE, en mémoire (serveur : profile.Data.settings ; client : SettingsController.Get()) et charge de la
-- Remote SettingsSave. Sur disque et dans l'attribut Player "Settings" : forme COMPACTE (Utilities/SettingsRules).
-- Règle : aucun réglage n'a d'effet sur la simulation, l'économie ou la portée de construction (SETTINGS_SPEC §1).
-- Toutes les valeurs sont des entiers ou des booléens ; énumérations = petits entiers (constantes ci-dessous).

-- Valeur propre à une famille d'appareils (SETTINGS_SPEC §1 : taille d'interface, sensibilité).
export type DeviceValues = {
	Gamepad: number,
	KeyboardMouse: number,
	Touch: number,
}

export type Graphics = {
	shadows: number, -- Enums.Shadows
	post: number, -- Enums.Post (post-traitement)
	snow: number, -- densité des flocons et de la météo, % entier 0..100
	distance: number, -- Enums.Distance (décor lointain ; la silhouette reste toujours)
	tracks: number, -- Enums.Tracks (traces dans la neige)
	visitors: number, -- visiteurs visibles dans sa vallée, entier 0..15 (budget D3)
	aurora: number, -- Enums.Detail (aurores et feux d'artifice)
	materials: number, -- Enums.Detail (matériaux du décor lointain et des intérieurs)
	fov: number, -- champ de vision en exploration, degrés entiers 60..90
	brightness: number, -- luminosité, % entier -20..20
}

export type Ui = {
	scale: DeviceValues, -- Enums.UiScale, par famille d'appareils
	keyHints: number, -- Enums.KeyHints
	notifications: number, -- Enums.Notifications
	colorblind: number, -- Enums.Colorblind
}

export type Controls = {
	vibration: boolean, -- vibrations de la manette (DEC-020)
	vibrationIntensity: number, -- % : 25 | 50 | 75 | 100
	buildSensitivity: DeviceValues, -- sensibilité de la caméra de construction 1..10, par famille d'appareils
	invertY: boolean, -- inverser l'axe vertical
}

export type Audio = {
	music: number, -- volumes en % entiers 0..100
	ambience: number,
	effects: number,
	interface: number,
	actionSounds: boolean, -- sons d'action (DEC-020)
	visualAlerts: boolean, -- alertes visuelles des sons importants
}

export type Comfort = {
	visualEffects: number, -- Enums.VisualEffects (effets visuels d'action)
	reduceShake: boolean,
	reduceFlashes: boolean,
}

-- Format 2 (liste v5, DEC-097 point 10 ; ECONOMIE_BOUTIQUE_V2 §16.5.6) : réglages sociaux. Exception à la règle « aucun
-- réglage lu par le serveur » : snowballHits est LU par Services/SnowballService pour décider si une boule peut toucher
-- ce joueur (protection du joueur lui-même ; aucun effet sur la simulation, l'économie ou la construction).
export type Social = {
	snowballHits: number, -- Enums.SnowballHits : « Les boules de neige peuvent me toucher » (défaut : Amis seulement)
}

-- Format 3 (collection v6, docs/ui/OUVERTURE_COFFRE.md §8) : « Ouverture rapide » des coffres (Paramètres >
-- Cinématiques, défaut Non). Lu par le client seulement (UI/ChestOpening.SetPreferences).
export type Chests = {
	fastOpen: boolean,
}

-- Format 4 (nouveau début, DEC-108 ; Paramètres > Aides, docs/ui/ de l'ui-ux) : aides du début. Lu par le client
-- seulement (SpotlightController, HeritageBoltController/RepairButton).
export type Assist = {
	screenHints: boolean, -- « Aides à l'écran » : le projecteur (Spotlight) montre les notions ; défaut Oui
	simplePress: boolean, -- « Appui simple au lieu de maintenir » (réparation jouée, accessibilité) ; défaut Non
}

export type Settings = {
	v: number, -- version du format des réglages (FORMAT_VERSION), indépendante du schemaVersion du profil
	preset: number, -- Enums.Preset ; Proposed = pas encore choisi (le client propose d'après le niveau Roblox)
	perf: boolean, -- Mode performance (Bas + effets Réduits appliqués par le client ; preset et graphics gardés)
	cinematics: number, -- Enums.Cinematics (D12)
	geek: number, -- Enums.Geek (infos techniques)
	perfDeclines: number, -- assistant de performance (§5) : nombre de « Plus tard », 0..2 (2 = ne plus proposer)
	graphics: Graphics, -- font foi seulement si preset = Custom ; sinon le client applique la table du préréglage
	ui: Ui,
	controls: Controls,
	audio: Audio,
	comfort: Comfort,
	social: Social, -- format 2 ; un profil au format 1 reçoit les défauts (SettingsRules.Decode, sans correction)
	chests: Chests, -- format 3 ; un profil au format 1 ou 2 reçoit les défauts (sans correction)
	assist: Assist, -- format 4 ; un profil au format 1 à 3 reçoit les défauts (sans correction)
}

-- Énumérations (valeurs enregistrées ; ne jamais renuméroter : ajouter à la fin et migrer si besoin).
local Enums = table.freeze({
	Preset = table.freeze({ Proposed = 0, Low = 1, Medium = 2, High = 3, Ultra = 4, Custom = 5 }),
	Cinematics = table.freeze({ Full = 0, Short = 1, Off = 2 }),
	Geek = table.freeze({ Off = 0, Compact = 1, Detailed = 2 }),
	Shadows = table.freeze({ Off = 0, Simple = 1, Full = 2 }),
	Post = table.freeze({ None = 0, Glow = 1, GlowRays = 2, All = 3 }),
	Distance = table.freeze({ Short = 0, Medium = 1, Long = 2, Max = 3 }),
	Tracks = table.freeze({ Off = 0, Short = 1, Normal = 2, Long = 3 }),
	Detail = table.freeze({ Simplified = 0, Detailed = 1 }),
	UiScale = table.freeze({ Auto = 0, TV = 1, PC = 2, Mobile = 3 }),
	KeyHints = table.freeze({ Always = 0, Start = 1, Never = 2 }),
	Notifications = table.freeze({ Top = 0, Bottom = 1 }),
	Colorblind = table.freeze({ None = 0, Protanopia = 1, Deuteranopia = 2, Tritanopia = 3 }),
	VisualEffects = table.freeze({ Full = 0, Reduced = 1, Off = 2 }),
	-- Format 2 : « Les boules de neige peuvent me toucher » : Tout le monde / Amis seulement / Personne.
	SnowballHits = table.freeze({ Everyone = 0, Friends = 1, Nobody = 2 }),
})

-- Familles d'appareils (clés de DeviceValues), dans l'ordre du codage compact.
local DEVICE_FAMILIES: { string } = table.freeze({ "Gamepad", "KeyboardMouse", "Touch" })

return table.freeze({
	-- 2 (2026-12-09) : section `social` ajoutée À LA FIN du codage compact ; le format 1 reste lu (SettingsRules.Decode).
	-- 3 (2026-12-09, collection v6) : section `chests` (fastOpen) ajoutée À LA FIN ; les formats 1 et 2 restent lus.
	-- 4 (2026-12-09, nouveau début DEC-108) : section `assist` (screenHints, simplePress) ajoutée À LA FIN ; formats
	-- 1 à 3 relus (défauts : aides à l'écran Oui, appui simple Non).
	FORMAT_VERSION = 4,
	Enums = Enums,
	DeviceFamilies = DEVICE_FAMILIES,
	VibrationIntensities = table.freeze({ 25, 50, 75, 100 }),
})
