--!strict
-- KidPass (Config) : enfant qui court vers le joueur pour lui montrer son forfait (lot Lead « monde vivant 2 », 2026-12-10, approuvé par le créateur ; DEC-103) : cadence RARE, conditions d'exclusion, vitesses, distances, apparence, animations à publier. Propriétaire : lead-luau-developer.
--
-- Consigne du créateur : « il ne faudra pas que l'enfant soit là tout le temps ». Règles (Utilities/KidPassRules,
-- tests/unit/LivingWorld2.spec) : au plus une fois toutes les IntervalMin..IntervalMax s de session ; jamais avant
-- FirstMinSeconds de session (temps de SESSION <= temps de jeu cumulé : la règle « jamais dans les 10 premières
-- minutes du joueur » est donc tenue sans rien demander au serveur) ; jamais pendant une cinématique, l'arène des
-- coffres, la construction, un menu ou une fenêtre, une remontée, la dameuse, la motoneige, une inspection ou une aide.
-- Lu par Controllers/KidPassController (CLIENT seulement : aucune Remote, rien de sauvegardé). Éteint tant que
-- Config/Features.KidPass = false. Fiche de l'Art : docs/reports/import-monde-vivant-2026-12-10.md §3.

export type KidClips = {
	RunEager: number, -- identifiant NUMÉRIQUE ; 0 = pas encore publié (repli : Run du jeu, ralenti)
	ShowPass: number, -- 0 = repli : bras levé par le code
}

export type KidLook = { skin: Color3, jacket: Color3, pants: Color3 }

export type KidPassConfig = {
	Template: string, -- gabarit R15 nommé réutilisé (Config/CharacterRigs.Named.Child : même taille, échelle 0,75)
	Look: KidLook, -- apparence « KidPass » de la fiche §3.1 (veste orange vif, pantalon bleu nuit), peinte sur la copie
	PassModel: string, -- ReplicatedStorage.MET_Assets.Characters.<PassModel>
	PassFolder: string,
	RigScale: number, -- échelle du gabarit (forfait : ScaleTo(RigScale), HandOffset × RigScale)
	LegScale: number, -- jambes du gabarit réduit (fiche : 0,675) : vitesses des clips
	LocalFolderName: string,
	FirstMinSeconds: number,
	IntervalMinSeconds: number,
	IntervalMaxSeconds: number,
	RetrySeconds: number, -- conditions pas réunies à l'heure prévue : nouvel essai après ce temps
	StillSeconds: number, -- le joueur doit être (presque) à l'arrêt depuis ce temps
	StillSpeed: number, -- studs/s : « à l'arrêt »
	SpawnMinStuds: number,
	SpawnMaxStuds: number,
	SpawnMinAngle: number, -- degrés de part et d'autre du regard de la caméra (au bord de l'écran)
	SpawnMaxAngle: number,
	SpawnTries: number,
	MaxSlopeDegrees: number, -- sol de départ trop raide : refusé
	RunSpeed: number, -- studs/s (fiche : ~3,7 à l'échelle 0,75)
	RunEagerClipSpeed: number, -- studs/s de RunEager à vitesse 1, rig à l'échelle 1 (fiche : 5,5)
	StopStuds: number,
	GiveUpStuds: number, -- le joueur s'éloigne au-delà : l'enfant renonce
	ApproachMaxSeconds: number,
	ShowHoldAt: number, -- ShowPass : pose tenue à ce temps (fiche : 2,45)
	PromptAfterSeconds: number, -- invite après le début de ShowPass
	ShowSeconds: number, -- invite proposée ce temps (sans inspection)
	AfterViewSeconds: number, -- après la fermeture de la vue : il repart
	ViewMaxSeconds: number, -- vue fermée d'elle-même au bout de ce temps
	LeaveSeconds: number, -- course de départ avant de disparaître
	FadeSeconds: number,
	AbortFadeSeconds: number, -- disparition rapide (cinématique, menu…)
	ReducedFadeSeconds: number, -- « Réduire les mouvements » : ShowPass posé directement, fondu
	ShowFadeSeconds: number,
	StepStuds: number, -- distance entre deux appuis (crissement, poudre)
	PuffFull: number,
	SoundId: string,
	SoundVolume: number,
	SoundPitch: number,
	SoundRollOff: number,
	Names: { string }, -- prénom écrit sur le forfait (au hasard)
	Clips: KidClips,
	LoadTimeoutSeconds: number,
	-- Repli de ShowPass sans animation (degrés, tangage autour de X : > 0 = le bras monte vers l'avant)
	FallbackShoulder: number,
	FallbackElbow: number,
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

local KidPass: KidPassConfig = deepFreeze({
	Template = "Child",
	Look = {
		skin = Color3.fromHex("EAC09E"),
		jacket = Color3.fromHex("F2701D"),
		pants = Color3.fromHex("1B2A4E"),
	},
	PassModel = "MET_Prop_SkiPass_A",
	PassFolder = "Characters",
	RigScale = 0.75,
	LegScale = 0.675,
	LocalFolderName = "MET_KidPass",
	FirstMinSeconds = 600, -- jamais dans les 10 premières minutes
	IntervalMinSeconds = 600, -- au plus une fois toutes les 10 à 15 min
	IntervalMaxSeconds = 900,
	RetrySeconds = 20,
	StillSeconds = 3,
	StillSpeed = 4,
	SpawnMinStuds = 24,
	SpawnMaxStuds = 30,
	SpawnMinAngle = 25,
	SpawnMaxAngle = 55,
	SpawnTries = 8,
	MaxSlopeDegrees = 28,
	RunSpeed = 3.7,
	RunEagerClipSpeed = 5.5,
	StopStuds = 4,
	GiveUpStuds = 45,
	ApproachMaxSeconds = 16,
	ShowHoldAt = 2.45,
	PromptAfterSeconds = 0.8,
	ShowSeconds = 9,
	AfterViewSeconds = 1.2,
	ViewMaxSeconds = 12,
	LeaveSeconds = 4,
	FadeSeconds = 0.6,
	AbortFadeSeconds = 0.3,
	ReducedFadeSeconds = 0.3,
	ShowFadeSeconds = 0.2,
	StepStuds = 1,
	PuffFull = 2,
	-- Même toc feutré que les chamois (UI/FeedbackSounds.Place, gratuit, déjà dans le projet), plus aigu et très bas.
	SoundId = "rbxassetid://9119310905",
	SoundVolume = 0.08,
	SoundPitch = 1.8,
	SoundRollOff = 40,
	Names = { "Léo", "Jules", "Chloé", "Nina", "Hugo", "Inès", "Tom", "Zoé", "Noé", "Manon", "Lou", "Arthur" },
	-- À REMPLIR après la publication des animations (assets/animations/monde_vivant/Kid_RunEager.rbxm et
	-- Kid_ShowPass.rbxm). 0 = repli (Run du jeu ralenti ; bras levé par le code).
	Clips = {
		RunEager = 0, -- Kid_RunEager (0,533 s, boucle, Movement)
		ShowPass = 0, -- Kid_ShowPass (2,5 s, une fois, Action ; pose tenue à 2,45 s)
	},
	LoadTimeoutSeconds = 8,
	FallbackShoulder = 80,
	FallbackElbow = 45,
} :: KidPassConfig)

assert(KidPass.IntervalMinSeconds <= KidPass.IntervalMaxSeconds, "[Config.KidPass] intervalle")
assert(KidPass.FirstMinSeconds >= 600, "[Config.KidPass] jamais dans les 10 premières minutes")
assert(KidPass.SpawnMinStuds <= KidPass.SpawnMaxStuds, "[Config.KidPass] distance d'apparition")
assert(KidPass.StopStuds < KidPass.SpawnMinStuds, "[Config.KidPass] arrêt avant l'apparition")
assert(#KidPass.Names > 0, "[Config.KidPass] prénoms")
for name, id in KidPass.Clips :: { [string]: number } do
	assert(id >= 0 and id % 1 == 0, `[Config.KidPass] clip {name} : identifiant entier >= 0`)
end

return KidPass
