--!strict
-- Snowmobile (Config) : motoneige que le joueur conduit (vitesses, pentes, virage, intentions, places, zone de conduite, déblocage PROVISOIRE). Propriétaire : lead-luau-developer (forme et anti-triche) ; déblocage et vitesses de jeu : game-economy-designer.
--
-- Décisions : DEC-097 point 12 (au lancement), 14 (voie B : bonus hors course, égalité en course), 15 (motoneige
-- Divine +25 %, Passager et Grimpe). Contrats : Types/Ride. Règles : Utilities/SnowmobileRules. Service :
-- Services/SnowmobileService (ÉTEINT tant que Config/Features.Snowmobile = false).
-- Unités : STUDS et secondes (comme Config/Movement : marche 20, skis 55 à 80 studs/s). Distances locales au plan de
-- la vallée ; zone de conduite en MÈTRES (comme Config/ValleyTemplate).
--
-- Déblocage (M4 de l'audit qa-pret-lancement-2026-12-10 ; règle du Lead du 2026-12-10, à valider par le Studio
-- Director : aucune décision ne fixait le moment, DEC-097 point 12 dit seulement « au lancement ») :
--   1. par la progression : palier de renommée >= Unlock.Tier (3 « Station locale », ≈ 1 h pour le joueur central :
--      fin typique de la 1re session ; la radio est donnée au palier 2, DEC-107 C : une satisfaction par palier).
--      Le palier se déduit des OUVREURS possédés (RenownTier.TierOf, jamais du temps), sur les deux courbes ;
--   2. OU par la possession d'un objet de motoneige : identifiant dans Unlock.ItemIds, ou objet du catalogue équipé à
--      un emplacement de Unlock.ItemEquips (habillages de motoneige). La motoneige « Pionnier » du pack (DEC-107,
--      DEC-118) entre ici : son acheteur la conduit tout de suite, quel que soit son palier.
-- ⚠ PROVISOIRE : les valeurs de conduite (vitesse, pentes, virage : à régler en Play sur PS5).

export type UnlockConfig = {
	Tier: number, -- palier de renommée (Config/EconomyRenown.Tiers[*].id) à partir duquel la motoneige est disponible
	ItemIds: { string }, -- objets de la collection qui débloquent la motoneige dès qu'ils sont POSSÉDÉS
	ItemEquips: { string }, -- emplacements d'équipement (Catalog : champ `equip`) dont tout objet possédé débloque
	Provisional: boolean,
}

export type AreaRect = { min: Vector2, max: Vector2 } -- mètres, repère local de la vallée

-- Habillage (relecture QA B-2, 2026-12-10) : recoloration des pièces EXISTANTES du modèle MET_Vehicle_Snowmobile (aucun
-- nouveau modèle 3D). Clé = suffixe de la MeshPart (`MET_Vehicle_Snowmobile_<Suffixe>` : Red, Steel, Iron, Rubber,
-- Glass, Light ; fiche docs/reports/import-vehicles-station-2026-12-09.md) ; une pièce absente garde sa couleur d'origine.
export type PartPaint = { color: Color3, material: Enum.Material }
export type SkinSpec = { [string]: PartPaint }

-- Capacités actives des habillages (exception du créateur à DEC-161, 2026-12-11 ; Utilities/SnowmobileRules.AbilityOf,
-- UseAbility). Les valeurs de l'OBJET (bonus, durée, recharge) viennent de Config/Catalog ; celles-ci les BORNENT et
-- complètent ce que le catalogue ne dit pas. ⚠ PROVISOIRE : à régler en Play sur PS5.
export type AbilityConfig = {
	DashKick: number, -- studs/s ajoutés d'un coup à l'élan (jamais au-delà de la vitesse max de l'élan)
	DashFadeSeconds: number, -- fin de l'élan : le surplus de vitesse max retombe en douceur sur ce temps
	DashMaxPct: number, -- borne du bonus d'élan (%), quel que soit le catalogue
	MaxSeconds: number, -- borne de la durée d'une capacité (s)
	MinCooldownSeconds: number, -- plancher de recharge (s), quel que soit le catalogue
	CallCooldownSeconds: number, -- « Appel de la montagne » : le catalogue ne fixe pas de recharge
}

export type SnowmobileConfig = {
	Unlock: UnlockConfig,
	AssetsFolder: string, -- ReplicatedStorage.<AssetsFolder>.<VehiclesFolder>.<ModelName>
	VehiclesFolder: string,
	ModelName: string,
	-- Conduite (studs/s, studs/s², pente = dénivelé / distance à plat)
	BaseSpeed: number, -- vitesse maximale en avant, sans bonus
	ReverseSpeed: number, -- marche arrière maximale
	Accel: number, -- accélération (gâchette à fond)
	Brake: number, -- freinage (gâchette arrière en roulant)
	Coast: number, -- ralentissement sans gâchette
	Gravity: number, -- effet de la pente : Gravity × sinus de la pente (ralentit en montée, pousse en descente)
	HardMaxSpeed: number, -- plafond absolu, bonus compris (jamais dépassé)
	MaxSpeedBonus: number, -- bonus de glisse maximal (Divine : +25 %, DEC-097 point 15)
	-- DEC-174 (2026-12-13) : conduite arcade, plus de capacité Grimpe : TOUTES les motoneiges montent jusqu'à ClimbGrade
	-- (pistes 26 %, flancs des crêtes), en ralentissant ; au-delà (mur, falaise), arrêt « Climb ».
	ClimbGrade: number, -- pente montante maximale de toutes les motoneiges (dénivelé / distance)
	UphillSpeedLoss: number, -- en montée, vitesse de pointe × (1 − UphillSpeedLoss × sinus de la pente)
	TurnRateDegrees: number, -- virage, stick à fond, à pleine vitesse de virage
	TurnFullSpeed: number, -- studs/s : au-dessous, le virage diminue (à l'arrêt, on ne tourne pas)
	ProbeStuds: number, -- distance de mesure de la pente devant et derrière (inclinaison du modèle)
	-- Intentions du client (comme la dameuse : GroomerRules.ThrottleHoldSeconds / ResendSeconds)
	IntentHoldSeconds: number, -- une intention tient au plus ce temps : un client muet s'arrête tout seul
	ResendSeconds: number, -- le client renvoie l'intention tenue à ce rythme
	MinSendSeconds: number, -- écart minimal entre deux envois provoqués par un changement
	MaxStepSeconds: number, -- un pas serveur n'avance jamais de plus que ce temps de conduite
	-- Obstacles : rayons horizontaux à cette hauteur au-dessus du sol, à ± ObstacleHalfWidth du centre
	-- (et au centre), plus une rangée basse à ObstacleLowHeight (bancs, barrières, murets : QA m4)
	ObstacleHeight: number,
	ObstacleLowHeight: number,
	ObstacleHalfWidth: number,
	-- Bug du 2026-12-11 (motoneige bloquée devant la plaque d'apparition) : une pièce touchée par un rayon n'est un
	-- obstacle que si son DESSUS dépasse le sol de plus de ObstacleStepHeight studs à l'endroit touché ; plus bas
	-- (dalle d'une plaque, quai, rails, ballast, plancher), la motoneige passe (Utilities/SnowmobileObstacle).
	ObstacleStepHeight: number,
	HalfLength: number, -- studs : demi-longueur du modèle (attribut HalfLength de l'Art : 5,75)
	-- Places (repère du pivot du modèle ; pivot au sol, avant vers -Z) : repère `Seat` de l'Art, plus la hauteur du
	-- HumanoidRootPart d'un avatar assis (à vérifier en Play)
	DriverSeat: Vector3,
	PassengerSeat: Vector3,
	SeatRootLift: number,
	-- Monter, descendre, sortir
	SummonAhead: number, -- studs devant le joueur où la motoneige apparaît (jamais ailleurs : pas de téléportation)
	BoardDistance: number, -- studs : un passager monte s'il est à moins de cette distance de la motoneige
	-- QA M5 : écart de hauteur maximal entre les pieds du personnage et le sol de la vallée sous lui (départ) ou sous la
	-- motoneige (passager) ; au-delà (toit, rocher, saut), refus "Busy" : jamais de téléportation verticale.
	SummonMaxDrop: number,
	ExitSide: number, -- studs à gauche (conducteur) ou à droite (passager) où l'avatar est reposé
	ExitLift: number, -- studs au-dessus du sol
	MovedTolerance: number, -- studs : personnage déplacé d'au moins ça par un autre service = balade terminée ("Moved")
	SpeedPublishSeconds: number, -- s entre deux publications de l'attribut SnowmobileSpeed
	Areas: { AreaRect }, -- zone de conduite (union de rectangles, mètres) : gabarit de la vallée et village
	-- Habillages (B-2) : identifiant du catalogue -> peinture des pièces. Habillages de motoneige (emplacement
	-- "SkinSnowmob" : SnowmobFlames, SnowmobChrome, SnowmobPioneer) et motoneige de l'aurore (objet de glisse "Ride").
	-- Choix de l'habillage : Utilities/SnowmobileRules.SkinOf ; pose : Services/SnowmobileService (au départ).
	Skins: { [string]: SkinSpec },
	-- Choix AUTOMATIQUE (aucun habillage choisi par le joueur, ou choix « le plus rare » de l'écran des habillages) : un
	-- habillage POSSÉDÉ s'applique quand rien n'est équipé : premier de cette liste (rareté décroissante).
	OwnedSkinOrder: { string },
	-- Écran des habillages (2026-12-11, Utilities/SnowmobileSkinRules, Remote SnowmobileSkinEquip) : LISTE FERMÉE des
	-- choix, dans l'ordre des cartes. OriginSkin = la motoneige d'origine (toujours possédée, sans peinture) ; les autres
	-- identifiants ont une peinture dans Skins. Le choix est sauvegardé dans collection.snowSkin (sous-clé `ms`).
	OriginSkin: string,
	SkinCards: { string },
	Ability: AbilityConfig,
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

local Snowmobile: SnowmobileConfig = deepFreeze({
	Unlock = {
		Tier = 3, -- « Station locale » (ouvreur : 1re étape de l'école de ski)
		-- Motoneige de l'aurore (Divine, coffres). La motoneige « Pionnier » du pack (DEC-120, SnowmobPioneer, Divine)
		-- débloque par son habillage "SkinSnowmob" (ItemEquips), comme les habillages des coffres.
		ItemIds = { "SnowmobileAurora" },
		ItemEquips = { "SkinSnowmob" },
		Provisional = false,
	},
	AssetsFolder = "MET_Assets",
	VehiclesFolder = "Vehicles",
	ModelName = "MET_Vehicle_Snowmobile",
	BaseSpeed = 60,
	ReverseSpeed = 12,
	Accel = 30,
	Brake = 60,
	Coast = 12,
	Gravity = 50,
	HardMaxSpeed = 80,
	MaxSpeedBonus = 0.25,
	ClimbGrade = 0.9, -- DEC-174 : la valeur qu'avait la capacité Grimpe, pour toutes
	UphillSpeedLoss = 0.5, -- piste de 26 % : ≈ −12 % de vitesse de pointe ; 90 % : ≈ −33 %
	TurnRateDegrees = 100,
	TurnFullSpeed = 15,
	ProbeStuds = 6,
	IntentHoldSeconds = 0.5,
	ResendSeconds = 0.2,
	MinSendSeconds = 0.15,
	MaxStepSeconds = 0.25,
	ObstacleHeight = 2.5,
	ObstacleLowHeight = 0.8,
	ObstacleHalfWidth = 1.6,
	ObstacleStepHeight = 1, -- dalle des plaques 0,3 (0,9 au bord aval d'une pente de 15 %) ; poteaux des plaques 1,2
	HalfLength = 5.75,
	DriverSeat = Vector3.new(0, 2.55, 0.8),
	PassengerSeat = Vector3.new(0, 2.75, 2.9),
	SeatRootLift = 1.6,
	SummonAhead = 7,
	BoardDistance = 14,
	SummonMaxDrop = 6,
	ExitSide = 4,
	ExitLift = 3,
	MovedTolerance = 12,
	SpeedPublishSeconds = 0.25,
	Areas = {
		{ min = Vector2.new(-200, -120), max = Vector2.new(200, 440) }, -- gabarit (Config/ValleyTemplate.BoundsMin/Max)
		{ min = Vector2.new(-190, -375), max = Vector2.new(190, -118) }, -- village (ValleyTemplate.Village), raccordé
	},
	-- Couleurs PROVISOIRES du Lead (à valider par l'Art en Play, éclairage Realistic) ; matières Roblox de base, aucune
	-- texture ici (images de rareté : Config/RaritySkins). Vitres (Glass) gardées partout : lisibilité de nuit.
	Skins = {
		-- Pack « Pionnier » (DEC-120) : « rouge et bois » : capot rouge profond, carénages et galerie en bois chaud,
		-- châssis en bois sombre, laiton sur rien d'autre (sobre, premium).
		SnowmobPioneer = {
			Red = { color = Color3.fromRGB(168, 28, 32), material = Enum.Material.SmoothPlastic },
			Steel = { color = Color3.fromRGB(142, 96, 56), material = Enum.Material.Wood },
			Iron = { color = Color3.fromRGB(86, 56, 34), material = Enum.Material.Wood },
		},
		-- Textures de rareté (2026-12-11, fiche docs/reports/import-textures-rarete-2026-12-11.md §7) : la pièce `Red`
		-- reçoit la SurfaceAppearance préparée (Config/RaritySkins.Families.Snowmob) ; la peinture `Red` ci-dessous est son
		-- REPLI (même valeur que RaritySkins), les autres pièces suivent la fiche.
		-- Flammes (Épique) : laque violette nuit à paillettes, flammes violettes (DEC-158), phares violets.
		SnowmobFlames = {
			Red = { color = Color3.fromHex("4A2A78"), material = Enum.Material.SmoothPlastic },
			Steel = { color = Color3.fromHex("1E1A24"), material = Enum.Material.Metal },
			Iron = { color = Color3.fromHex("2A2D33"), material = Enum.Material.Metal },
			Light = { color = Color3.fromHex("C77DFF"), material = Enum.Material.Neon },
		},
		-- Chrome (Légendaire) : chrome doré champagne, brossage fin.
		SnowmobChrome = {
			Red = { color = Color3.fromHex("D6DCE4"), material = Enum.Material.Foil },
			Steel = { color = Color3.fromHex("D5D9DE"), material = Enum.Material.Metal },
			Iron = { color = Color3.fromHex("B08D57"), material = Enum.Material.Metal },
			Light = { color = Color3.fromHex("FFD86B"), material = Enum.Material.Neon },
		},
		-- Braise (Mythique, DEC-156) : noir charbon satiné, veines de lave, braises ; phares de braise.
		SnowmobEmber = {
			Red = { color = Color3.fromHex("2A2220"), material = Enum.Material.SmoothPlastic },
			Steel = { color = Color3.fromHex("1C1A19"), material = Enum.Material.Metal },
			Iron = { color = Color3.fromHex("2A1A14"), material = Enum.Material.Metal },
			Light = { color = Color3.fromHex("FF7A2A"), material = Enum.Material.Neon },
		},
		-- Motoneige de l'aurore (Divine, objet de glisse) « Feu bleu » : nacre ivoire, langues de flamme bleu feu.
		SnowmobileAurora = {
			Red = { color = Color3.fromHex("4FA8FF"), material = Enum.Material.SmoothPlastic },
			Steel = { color = Color3.fromHex("F3E2B0"), material = Enum.Material.Metal },
			Iron = { color = Color3.fromHex("EFE6D2"), material = Enum.Material.Metal },
			Light = { color = Color3.fromHex("8FD3FF"), material = Enum.Material.Neon },
		},
	},
	OwnedSkinOrder = { "SnowmobileAurora", "SnowmobEmber", "SnowmobChrome", "SnowmobFlames" },
	OriginSkin = "Origin",
	-- Cartes : origine, puis rareté croissante (Épique, Légendaire, Mythique, Divin des coffres, Divin du pack).
	SkinCards = { "Origin", "SnowmobFlames", "SnowmobChrome", "SnowmobEmber", "SnowmobileAurora", "SnowmobPioneer" },
	Ability = {
		DashKick = 14,
		DashFadeSeconds = 0.6,
		DashMaxPct = 25,
		MaxSeconds = 30,
		MinCooldownSeconds = 10,
		CallCooldownSeconds = 60,
	},
} :: SnowmobileConfig)

assert(Snowmobile.BaseSpeed * (1 + Snowmobile.MaxSpeedBonus) <= Snowmobile.HardMaxSpeed, "[Config.Snowmobile] plafond")
assert(
	Snowmobile.ObstacleStepHeight > 0 and Snowmobile.ObstacleStepHeight < Snowmobile.ObstacleHeight,
	"[Config.Snowmobile] marche franchissable : sous la rangée haute (murs, façades)"
)
-- DEC-174 : remplace « Grimpe doit monter plus raide » (MaxClimbGrade retiré avec la capacité).
assert(
	Snowmobile.ClimbGrade >= 0.26 and Snowmobile.ClimbGrade < 1,
	"[Config.Snowmobile] DEC-174 : toute motoneige monte les pistes (26 %), jamais un mur (< 100 %)"
)
assert(
	Snowmobile.UphillSpeedLoss >= 0 and Snowmobile.UphillSpeedLoss < 1,
	"[Config.Snowmobile] DEC-174 : la montée ralentit sans jamais arrêter (0 <= UphillSpeedLoss < 1)"
)
assert(
	Snowmobile.Unlock.Tier >= 1 and math.floor(Snowmobile.Unlock.Tier) == Snowmobile.Unlock.Tier,
	"[Config.Snowmobile] Unlock.Tier : palier entier >= 1 (jamais pendant le Réveil)"
)
for _, id in Snowmobile.OwnedSkinOrder do
	assert(Snowmobile.Skins[id] ~= nil, `[Config.Snowmobile] OwnedSkinOrder : {id} sans peinture`)
end
for index, id in Snowmobile.SkinCards do
	assert(
		(index == 1 and id == Snowmobile.OriginSkin) or (index > 1 and Snowmobile.Skins[id] ~= nil),
		`[Config.Snowmobile] SkinCards : {id} (origine en tête, puis des habillages peints)`
	)
end
assert(Snowmobile.Skins[Snowmobile.OriginSkin] == nil, "[Config.Snowmobile] l'origine n'a pas de peinture")
assert(
	Snowmobile.Ability.MinCooldownSeconds > 0 and Snowmobile.Ability.DashKick > 0,
	"[Config.Snowmobile] capacités : recharge et élan positifs"
)
assert(
	Snowmobile.IntentHoldSeconds > Snowmobile.ResendSeconds,
	"[Config.Snowmobile] renvoi plus fréquent que la tenue"
)

return Snowmobile
