--!strict
-- ProgressService : XP, niveau, points ❄, arbre de compétences et maîtrise du joueur (refonte B2, ARBRE §1 et §2, DEC-046). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies) :
-- - SEUL écrivain du champ `progress`. Aucune Remote ne donne d'XP : l'XP vient des actions vérifiées par le
--   serveur (règles pures Utilities/XpRules ; montants Config/EconomyProgression.Xp).
-- - Règle du record (ARBRE §1.3) : les compteurs (copies par genre, pastilles par genre/rang/ligne, niveaux, postes
--   d'employé, paliers de recettes, beauté) sont RECALCULÉS depuis l'état du profil (Refresh) ; seule la part
--   au-dessus du record paie. Démolir puis reconstruire ne rapporte rien.
-- - Au chargement : les records sont ALIGNÉS EN SILENCE sur la station existante (profil migré v8 -> v9 : aucune
--   XP rétroactive, DEC-047), de même pour la 1re beauté reçue de la session.
-- - ❄ disponibles DÉRIVÉS (SkillTreeRules.AvailablePoints), jamais stockés ; un total négatif au chargement force
--   une réattribution (compétences rendues, maîtrise gardée).
-- - Arbre ouvert au niveau Tree.OpenLevel PENDANT le Réveil aussi (DEC-046 point 2 ; correction B2 du contrat B1).
-- - Mutations synchrones ; le champ est remplacé par une table neuve (jamais « progress.level = »).
--
-- API publique (serveur) :
--   ProgressService.Refresh(player): number                 -- recompte les records, donne l'XP nouvelle ; renvoie l'XP
--   ProgressService.AwardFixed(player, source, times?): number  -- ClientStaff, ClientManual, SmallPad, Star, Objective…
--   ProgressService.AwardShare(player, share): number       -- lot G5 : part du niveau en cours (quêtes)
--   ProgressService.FreshCount(player): number              -- lot G5 : pastilles / niveaux au-dessus du record (session)
--   ProgressService.GetLevel(player): number?
--   ProgressService.GetTreeTotals(player): { [string]: number }  -- effets de l'arbre, plafonnés (vide si absent)
--   ProgressService.HasRule(player, rule): boolean
--   ProgressService.GetSkills(player): { [string]: number }   -- compétences acquises (copie ; vide si absent)
--   ProgressService.SkillsChanged : Signal<(Player)>         -- arbre v2 : achat, réattribution, chargement
--   ProgressService.SetLevelForDebug(player, level): boolean  -- Studio
--   ProgressService.AlignRecordsForDebug(player): boolean    -- Studio : records alignés sans XP
-- Remotes : SkillUnlock(skillId), SkillRespec(), MasteryBuy(branch). Remote serveur -> client : ProgressEvent.
-- SkillRespec (DEC-136 point 3, SEC-06) : 1re tout de suite, puis 1 toutes les 20 h réelles (progress.respecAt, os.time).
--   Au chargement, une date dans le futur est ramenée à os.time() et sauvegardée (RESP-1 : jamais plus de 20 h).
-- Attributs Player : Level, Xp, XpNeeded, SkillPoints, Skills, Mastery, RespecReadyAt.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local LookRules = require(Shared.Utilities.LookRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local RenownRules = require(Shared.Utilities.RenownRules)
local SkillTreeRules = require(Shared.Utilities.SkillTreeRules)
local Signal = require(Shared.Utilities.Signal)
local SummitRules = require(Shared.Utilities.SummitRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local XpRules = require(Shared.Utilities.XpRules)

local BeautyService = require(script.Parent.BeautyService)
local ConstructionService = require(script.Parent.ConstructionService)
local LiftService = require(script.Parent.LiftService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local SlopeService = require(script.Parent.SlopeService)
local StoryService = require(script.Parent.StoryService)

type ProgressData = Refonte.ProgressData
type ActionResult = ClientContract.ActionResult

local PATTR = ClientContract.PlayerAttributes
local CONFIG = EconomyProgression
local XP_FLUSH_SECONDS = 1
local MAX_DEBUG_LEVEL = 200

-- fresh (lot G5, QA G1 M1) : pastilles et niveaux AU-DESSUS du record comptés pendant la session (jamais sauvegardé) ;
-- un achat qui ne le fait pas monter (racheté après une démolition remboursée) ne compte pas pour une quête.
type Session = { beautySeen: boolean, pendingXp: number, totals: { [string]: number }, fresh: number }

local ProgressService = {}

-- Arbre v2 (DEC-074) : compétences changées (achat, réattribution, chargement) : objets visibles (SkillVisualService),
-- gestes des signatures (SignatureService). Aucun effet d'argent.
ProgressService.SkillsChanged = Signal.new() :: Signal.Signal<Player>

local sessions: { [Player]: Session } = {}

local function sendResult(player: Player, result: ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function fireEvent(player: Player, event: Refonte.ProgressEvent)
	Net.FireClient(Network.Names.ProgressEvent, player, event)
end

local function sortedKeys(map: { [string]: number }): string
	local keys: { string } = {}
	for key in map do
		table.insert(keys, key)
	end
	table.sort(keys)
	return table.concat(keys, ",")
end

local function availablePoints(p: ProgressData): number
	return SkillTreeRules.AvailablePoints(p.level, p.pointsBonus, p.skills, p.mastery)
end

local function publish(player: Player, p: ProgressData)
	player:SetAttribute(PATTR.Level, p.level)
	player:SetAttribute(PATTR.Xp, p.xp)
	player:SetAttribute(PATTR.XpNeeded, XpRules.LevelRequired(p.level))
	player:SetAttribute(PATTR.SkillPoints, availablePoints(p))
	player:SetAttribute(PATTR.Skills, sortedKeys(p.skills))
	local mastery: { string } = {}
	for _, branch in Refonte.BranchOrder do
		local count = p.mastery[branch]
		if count and count > 0 then
			table.insert(mastery, `{branch}={count}`)
		end
	end
	player:SetAttribute(PATTR.Mastery, table.concat(mastery, ","))
	player:SetAttribute(PATTR.RespecReadyAt, SkillTreeRules.RespecReadyAt(p.respecAt, os.time()))
end

-- Remplace le champ `progress` par une copie modifiée (aucune écriture « .level = » : check_field_ownership).
local function replace(data: any, p: ProgressData, changes: { [string]: any }): ProgressData
	local out: ProgressData = {
		level = if changes.level ~= nil then changes.level else p.level,
		xp = if changes.xp ~= nil then changes.xp else p.xp,
		xpTotal = if changes.xpTotal ~= nil then changes.xpTotal else p.xpTotal,
		pointsBonus = if changes.pointsBonus ~= nil then changes.pointsBonus else p.pointsBonus,
		skills = changes.skills or p.skills,
		mastery = changes.mastery or p.mastery,
		records = p.records,
		respecAt = if changes.respecAt ~= nil then changes.respecAt else p.respecAt,
	}
	data.progress = out
	return out
end

local function recomputeTotals(player: Player, p: ProgressData)
	local session = sessions[player]
	if session then
		session.totals = SkillTreeRules.Totals(p.skills)
	end
end

-- Ajoute `amount` XP (entier > 0) : niveaux, ❄, attributs, événements. Renvoie l'XP ajoutée.
local function addXp(player: Player, amount: number): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or amount <= 0 then
		return 0
	end
	local data = profile.Data
	local p = data.progress
	local gain = XpRules.AddXp(p.level, p.xp, p.xpTotal, math.floor(amount))
	p = replace(data, p, { level = gain.level, xp = gain.xp, xpTotal = gain.xpTotal })
	publish(player, p)
	local session = sessions[player]
	if session then
		session.pendingXp += math.floor(amount)
	end
	if gain.levelsGained > 0 then
		fireEvent(player, { kind = "LevelUp", level = gain.level, points = availablePoints(p) })
		PlayerDataService.MarkDirty(player)
	end
	return math.floor(amount)
end

-- Records recalculés depuis le profil. `silent` : alignement sans XP (chargement).
local function scan(player: Player, silent: boolean): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return 0
	end
	local data = profile.Data
	local p = data.progress
	local records = p.records
	local level = p.level
	local builds, steps, levels = 0, 0, 0
	-- Objets de la station groupés par genre, rangés par identifiant croissant (rang 1 = le plus ancien).
	local byKind: { [string]: { { id: number, level: number } } } = {}
	local function add(kind: string, id: number, objectLevel: number)
		local list = byKind[kind]
		if list == nil then
			list = {}
			byKind[kind] = list
		end
		table.insert(list, { id = id, level = objectLevel })
	end
	for _, building in data.station.buildings do
		add(building.kind, building.id, building.level)
	end
	for _, lift in data.station.lifts do
		add(lift.kind, lift.id, lift.level)
	end
	for kind, list in byKind do
		table.sort(list, function(a, b): boolean
			return a.id < b.id
		end)
		-- Décors et repères : pas d'XP « Build » (nouvel objet = bâtiment, remontée, piste, section, embauche).
		local spec = Buildings.Specs[kind]
		local category = if spec then spec.category else nil
		if category ~= "Decor" and category ~= "Landmark" then
			builds += XpRules.RecordCopies(records, kind, #list)
		end
		for rank, object in list do
			levels += XpRules.RecordLevel(records, kind, rank, object.level)
			local lines = data.upgrades[`o{object.id}`]
			if lines then
				for line, count in lines do
					steps += XpRules.RecordSteps(records, XpRules.StepKey(kind, rank, line), count)
				end
			end
		end
	end
	builds += XpRules.RecordCopies(records, "Slope", #data.station.slopes)
	-- Installations fixes (guichet, panneau d'accueil) : rang 1.
	for kind in UpgradeRules.FixtureIds do
		local lines = data.upgrades[kind]
		local fixtureTarget = UpgradeRules.Target(kind)
		-- DEC-085 : cible sans XP (dameuse améliorable, `xp = false`) : aucune pastille ne rapporte d'XP.
		if lines and not (fixtureTarget and fixtureTarget.xp == false) then
			for line, count in lines do
				-- DEC-068 : la ligne "Level" est le niveau du guichet (XP « niveau » ci-dessous), pas une pastille.
				if line ~= UpgradeRules.LevelLine then
					steps += XpRules.RecordSteps(records, XpRules.StepKey(kind, 1, line), count)
				end
			end
			local target = UpgradeRules.Target(kind)
			if target and #target.levels > 0 then
				levels += XpRules.RecordLevel(records, kind, 1, UpgradeRules.FixtureLevel(target, lines))
			end
		end
	end
	-- DEC-056 : apparences partagées (genre de décor ; DEC-058 : plus de PNJ) : une pastille chacune, rang 1 (record :
	-- payées une seule fois sur toute la vie du profil). Celles des objets et des installations sont comptées plus haut.
	for _, target in LookRules.Targets() do
		if LookRules.IsSharedKey(target.id) then
			local count = LookRules.Count(data.upgrades, target.id)
			if count > 0 then
				steps += XpRules.RecordSteps(records, XpRules.StepKey(target.id, 1, LookRules.Line), count)
			end
		end
	end
	-- Employés : l'embauche compte comme un nouvel objet (record par poste), les qualités comme des pastilles.
	for post, record in data.crew do
		if record.hired then
			builds += XpRules.Bump(records.copies, `Crew#{post}`, 1, 1)
		end
		for trait, count in record.traits do
			steps += XpRules.RecordSteps(records, `Crew#{post}/{trait}`, count)
		end
	end
	-- Grand chalet (GRAND_CHALET §4.1) : chaque bloc paie l'XP d'un nouvel objet, une seule fois (record « Summit » =
	-- blocs possédés ; aucun bloc ne se démolit). Une seule clé de record (12 octets au pire dans la sauvegarde).
	builds += XpRules.Bump(records.copies, "Summit", SummitRules.Count(data.gc), SummitRules.BlockCount)
	-- Courbe B (profil v18) : cumul tenu en euros, lu en CENTIMES (plafonné à 2^53 - 1).
	local milestones = XpRules.RecordRevenue(records, RenownRules.EarnedCents(data, "customerEarned"))
	if silent then
		return 0
	end
	local session = sessions[player]
	if session then
		session.fresh += steps + levels
	end
	local amount = builds * XpRules.SourceXp("Build", level)
		+ steps * XpRules.SourceXp("Step", level)
		+ levels * XpRules.SourceXp("BuildingLevel", level)
		+ milestones * XpRules.SourceXp("RevenueMilestone", level)
	if milestones > 0 then
		fireEvent(player, { kind = "Milestone", cents = XpRules.RevenueMilestoneCents(records.revenue) })
	end
	if amount > 0 then
		PlayerDataService.MarkDirty(player)
	end
	return addXp(player, amount)
end

-- ===== API publique =====

function ProgressService.Refresh(player: Player): number
	return scan(player, false)
end

-- XP d'une source sans record (fixe ou « % » au niveau actuel), `times` fois (1 par défaut).
function ProgressService.AwardFixed(player: Player, source: Refonte.XpSource, times: number?): number
	local profile = PlayerDataService.GetProfile(player)
	local count = math.floor(times or 1)
	if profile == nil or count <= 0 then
		return 0
	end
	local amount = XpRules.SourceXp(source, profile.Data.progress.level) * count
	return addXp(player, amount)
end

-- Lot G5 (quêtes, part du niveau, Config/EconomyShop.Quests.Rewards[...].xpShare) : XP = XpRules.PercentXp(share, niveau
-- actuel). share dans ]0 ; 1] ; 0 sinon. Renvoie l'XP ajoutée.
function ProgressService.AwardShare(player: Player, share: number): number
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil or typeof(share) ~= "number" or share ~= share or share <= 0 or share > 1 then
		return 0
	end
	return addXp(player, XpRules.PercentXp(share, profile.Data.progress.level))
end

-- Lot G5 (QA G1 M1) : compteur de session des pastilles et niveaux qui ont fait monter un record (Refresh). Un service
-- lit la valeur avant et après un achat : la différence dit si l'achat était « neuf ». 0 sans session.
function ProgressService.FreshCount(player: Player): number
	local session = sessions[player]
	return if session then session.fresh else 0
end

function ProgressService.GetLevel(player: Player): number?
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data.progress.level else nil
end

function ProgressService.GetTreeTotals(player: Player): { [string]: number }
	local session = sessions[player]
	return if session then session.totals else {}
end

function ProgressService.GetSkills(player: Player): { [string]: number }
	local profile = PlayerDataService.GetProfile(player)
	return if profile then table.clone(profile.Data.progress.skills) else {}
end

function ProgressService.HasRule(player: Player, rule: Refonte.SkillRule): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and SkillTreeRules.HasRule(profile.Data.progress.skills, rule)
end

-- Studio : niveau forcé (XP du niveau remise à 0), pour tester l'arbre (MET_Debug "Level").
function ProgressService.SetLevelForDebug(player: Player, level: unknown): boolean
	local profile = PlayerDataService.GetProfile(player)
	if not RunService:IsStudio() or profile == nil or typeof(level) ~= "number" then
		return false
	end
	if level ~= level or level < 1 or level > MAX_DEBUG_LEVEL or level ~= math.floor(level) then
		return false
	end
	local p = replace(profile.Data, profile.Data.progress, { level = level, xp = 0 })
	publish(player, p)
	PlayerDataService.MarkDirty(player)
	return true
end

-- Studio : records alignés sur le profil SANS XP (même passe que le chargement) ; sert aux commandes MET_Debug « sans
-- XP » (ex. SummitBlocksNoXp) : les objets ajoutés par la commande ne paieront jamais d'XP ensuite.
function ProgressService.AlignRecordsForDebug(player: Player): boolean
	if not RunService:IsStudio() or PlayerDataService.GetProfile(player) == nil then
		return false
	end
	scan(player, true)
	PlayerDataService.MarkDirty(player)
	return true
end

-- ===== Remotes de l'arbre =====

local REFUSAL_ERROR: { [string]: string } = {
	Unknown = "Invalid",
	Owned = "Owned",
	TreeClosed = "Locked",
	BranchClosed = "Locked",
	Previous = "Locked",
	Level = "Locked",
	Points = "Points",
}

local function onSkillUnlock(player: Player, skillIdArg: unknown)
	local skillId = skillIdArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		sendResult(player, { action = "SkillUnlock", ok = false, error = "NotLoaded" })
		return
	end
	local data = profile.Data
	local p = data.progress
	local ok, refusal = SkillTreeRules.CanUnlock(skillId, {
		level = p.level,
		points = availablePoints(p),
		phase = nil,
		owned = p.skills,
	})
	if not ok then
		sendResult(player, {
			action = "SkillUnlock",
			ok = false,
			error = (REFUSAL_ERROR[refusal or "Unknown"] or "Invalid") :: any,
			refusal = refusal,
		})
		return
	end
	local skills = table.clone(p.skills)
	skills[skillId] = os.time()
	p = replace(data, p, { skills = skills })
	recomputeTotals(player, p)
	publish(player, p)
	PlayerDataService.MarkDirty(player)
	sendResult(player, { action = "SkillUnlock", ok = true, skill = skillId, points = availablePoints(p) })
	ProgressService.SkillsChanged:Fire(player)
end

-- DEC-136 point 3 (SEC-06) : 1re réattribution tout de suite, puis 1 toutes les Tree.RespecCooldownSeconds (20 h
-- réelles, os.time() du serveur). Trop tôt : "Cooldown" + waitSeconds ; aucune compétence : "Current" (rien n'est
-- consommé). La date est posée dans le même remplacement du champ que les compétences vidées (une seule sauvegarde).
local function onSkillRespec(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		sendResult(player, { action = "SkillRespec", ok = false, error = "NotLoaded" })
		return
	end
	local now = os.time()
	local current = profile.Data.progress
	local ok, refusal, wait = SkillTreeRules.CanRespec(current.skills, current.respecAt, now)
	if not ok then
		sendResult(player, {
			action = "SkillRespec",
			ok = false,
			error = (if refusal == "Wait" then "Cooldown" else "Current") :: any, -- Station.ActionError
			waitSeconds = if refusal == "Wait" then wait else nil,
		})
		return
	end
	local p = replace(profile.Data, current, { skills = {}, respecAt = now })
	recomputeTotals(player, p)
	publish(player, p)
	PlayerDataService.MarkDirty(player)
	sendResult(player, { action = "SkillRespec", ok = true, points = availablePoints(p) })
	ProgressService.SkillsChanged:Fire(player)
end

local function onMasteryBuy(player: Player, branchArg: unknown)
	local branch = branchArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		sendResult(player, { action = "MasteryBuy", ok = false, error = "NotLoaded" })
		return
	end
	local p = profile.Data.progress
	if not SkillTreeRules.IsBranchComplete(branch, p.skills) then
		sendResult(player, { action = "MasteryBuy", ok = false, error = "Locked" })
		return
	end
	if availablePoints(p) < CONFIG.Tree.Cost.Mastery then
		sendResult(player, { action = "MasteryBuy", ok = false, error = "Points" })
		return
	end
	local mastery = table.clone(p.mastery)
	mastery[branch] = (mastery[branch] or 0) + 1
	p = replace(profile.Data, p, { mastery = mastery })
	publish(player, p)
	PlayerDataService.MarkDirty(player)
	sendResult(player, { action = "MasteryBuy", ok = true, points = availablePoints(p) })
end

-- ===== Cycle de vie =====

local function onProfileLoaded(player: Player, profile: PlayerDataService.Profile)
	if PlayerDataService.GetProfile(player) ~= profile or sessions[player] then
		return
	end
	local data = profile.Data
	local p = data.progress
	-- Sauvegarde corrompue (❄ négatifs) : réattribution forcée, maîtrise gardée.
	if availablePoints(p) < 0 then
		warn(`[Progress] ❄ négatifs pour {player.UserId} : réattribution forcée`)
		p = replace(data, p, { skills = {} })
		PlayerDataService.MarkDirty(player)
	end
	-- RESP-1 (QA du 2026-12-11) : date de redistribution dans le futur ramenée à maintenant et sauvegardée (20 h au plus
	-- dans la durée, pas « jusqu'à la date + 20 h »).
	local now = os.time()
	local respecAt = SkillTreeRules.RespecAtOnLoad(p.respecAt, now)
	if respecAt ~= nil and respecAt ~= p.respecAt then
		warn(`[Progress] date de redistribution dans le futur pour {player.UserId} : ramenée à maintenant`)
		p = replace(data, p, { respecAt = respecAt })
		PlayerDataService.MarkDirty(player)
	end
	sessions[player] = { beautySeen = false, pendingXp = 0, totals = SkillTreeRules.Totals(p.skills), fresh = 0 }
	scan(player, true)
	publish(player, data.progress)
	ProgressService.SkillsChanged:Fire(player)
end

local function onBeautyChanged(player: Player, beauty: number)
	local session = sessions[player]
	local profile = PlayerDataService.GetProfile(player)
	if session == nil or profile == nil then
		return
	end
	local points = XpRules.RecordBeauty(profile.Data.progress.records, "Base", beauty)
	if not session.beautySeen then
		session.beautySeen = true -- 1re valeur de la session : alignement silencieux
		return
	end
	if points > 0 then
		ProgressService.AwardFixed(player, "BeautyPoint", points)
	end
end

local function flushXp()
	for player, session in sessions do
		if session.pendingXp > 0 then
			fireEvent(player, { kind = "Xp", xp = session.pendingXp })
			session.pendingXp = 0
		end
	end
end

function ProgressService.Init() end

function ProgressService.Start()
	local validators = RefonteRequests.Validators
	Net.OnServerEvent(Network.Names.SkillUnlock, validators.SkillUnlock, onSkillUnlock)
	Net.OnServerEvent(Network.Names.SkillRespec, validators.SkillRespec, onSkillRespec)
	Net.OnServerEvent(Network.Names.MasteryBuy, validators.MasteryBuy, onMasteryBuy)
	PlayerDataService.ProfileLoaded:Connect(onProfileLoaded)
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
	end)
	ConstructionService.BuildingsChanged:Connect(function(player: Player)
		scan(player, false)
	end)
	SlopeService.SlopesChanged:Connect(function(player: Player)
		scan(player, false)
	end)
	LiftService.LiftsChanged:Connect(function(player: Player)
		scan(player, false)
	end)
	BeautyService.BeautyChanged:Connect(onBeautyChanged)
	ObjectiveService.ObjectiveCompleted:Connect(function(player: Player)
		ProgressService.AwardFixed(player, "Objective")
	end)
	StoryService.MissionCompleted:Connect(function(player: Player)
		ProgressService.AwardFixed(player, "Mission")
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			onProfileLoaded(player, profile)
		end
	end
	task.spawn(function()
		while true do
			task.wait(XP_FLUSH_SECONDS)
			local ok, err = pcall(flushXp)
			if not ok then
				warn(`[Progress] Envoi de l'XP impossible : {err}`)
			end
		end
	end)
end

return ProgressService
