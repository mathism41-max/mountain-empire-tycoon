--!strict
-- TreehouseService : avantages de la cabane dans les arbres FINIE (lot V1-3 bis, DEC-066 point 4 ; CONTENU_V1 §3.4) : coffre de rangement des décorations (Remotes DecorStore / DecorRestore) et chocolat d'Émile (boost Vitesse x2 de 5 min offert une fois par jour UTC en entrant dans la cabane). Propriétaire : lead-luau-developer.
--
-- Garanties (skill roblox-security-review) :
-- - Le client n'envoie que des INTENTIONS : DecorStore(id) et DecorRestore(slot, x, z, rot, fineRot?), déjà validées par
--   Net (Utilities/AlphaRequests : types, bornes, nombre d'arguments ; seaux 3 / 1 par s). Aucun prix, aucun genre,
--   aucune couleur ne vient du client : tout sort du profil du joueur.
-- - Seulement SA station et SON coffre : le profil est celui de l'appelant et ConstructionService refuse un objet qui
--   n'est pas dans sa vallée occupée ("NotOwner" / "Invalid"). Un visiteur ou un collaborateur n'y touche pas (D8).
-- - Cabane FINIE exigée ("Locked" sinon), coffre de Limits.Alpha.MaxStoredDecor (20) places au plus ("Cap"), seulement
--   des décorations (catégorie "Decor" du catalogue ; "Invalid" sinon). Pas de portée exigée (le coffre se vide et se
--   remplit depuis le mode construction) : toutes les actions ne touchent que les données du joueur.
-- - Argent : AUCUN mouvement. Ranger garde le prix payé (et l'état « offert ») dans le coffre, reposer le rend à
--   l'identique : ni argent créé ni détruit, jamais de remboursement (ConstructionService.DetachDecor /
--   PlaceStoredDecor). Rangement en un pas SYNCHRONE : objet retiré de la station puis écrit dans le coffre, sans yield.
--   Repose : l'entrée est retirée du coffre AVANT la pose et remise au même rang si la pose est refusée (« état avant
--   récompense » : jamais deux exemplaires).
-- - Apparence gardée (M2) : couleurs de palette (`colors`) ET variante de collection (`variant`, retirée de
--   `collection.applied` au rangement, rendue au nouvel identifiant à la repose si toujours possédée). Aucun octet de
--   plus : les deux plafonds (coffre, variantes appliquées) sont déjà au pire cas de SaveV8.spec.
-- - Champ `chalet.stored` du schéma v8 (déjà au pire cas de SaveV8.spec, aucun octet de plus) ; il n'est gardé au
--   chargement que si `chalet.ownedAt` > 0 : posé (horodatage serveur) au 1er rangement. Seul écrivain de
--   `chalet.stored` ; `chalet.spawn` reste à SummitService.
-- - Chocolat : jour UTC écrit dans `v1` par V1Service.ClaimChocolate AVANT que le boost soit donné ; boost par
--   BoostService.GrantFree (Vitesse seulement, durée Config/EconomyAlpha.V1.Treehouse.ChocolateBoostSeconds, plafond
--   des boosts respecté). Présence : position du personnage lue par le SERVEUR dans le repère de SA cabane finie
--   (V1Look.Cabin ; lot 11 : boîte orientée `InsideZone` du chalet dans l'arbre, V1Service.GetTreehouseInside).
--   Aucun argent, aucun Robux (D11). Une téléportation « Jouer seul » ne le redonne pas (jour sauvegardé).
--
-- API publique (serveur) :
--   TreehouseService.GetDebugState(player): { [string]: any }      -- MET_Debug "Chest"
--   TreehouseService.ClaimChocolateForDebug(player): (boolean, number?)  -- Studio : sans contrôle de présence
-- Remotes : DecorStore, DecorRestore (réponse : ActionResult). ProgressEvent { kind = "Chocolate", seconds, endsAt }.
-- Attributs Player : ChocolateReady (boolean), ChestContents (string : genres rangés, séparés par « , », dans l'ordre
-- des places ; "" si vide).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Alpha = require(Shared.Types.Alpha)
local AlphaRequests = require(Shared.Utilities.AlphaRequests)
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyAlpha = require(Shared.Config.EconomyAlpha)
local Limits = require(Shared.Config.Limits)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local V1Look = require(Shared.Config.V1Look)
local V1Rules = require(Shared.Utilities.V1Rules)
local V1Save = require(Shared.Utilities.V1Save)

local BoostService = require(script.Parent.BoostService)
local ConstructionService = require(script.Parent.ConstructionService)
local MovementService = require(script.Parent.MovementService)
local PlayEvents = require(script.Parent.PlayEvents)
local PlayerDataService = require(script.Parent.PlayerDataService)
local V1Service = require(script.Parent.V1Service)

type StoredDecor = Alpha.StoredDecor

local PATTR = ClientContract.PlayerAttributes
local IS_STUDIO = RunService:IsStudio()

local TreehouseService = {}

-- Dernière valeur publiée par joueur (attributs écrits seulement s'ils changent).
local published: { [Player]: { ready: boolean, contents: string } } = {}

-- ===== Outils =====

local function sendResult(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

local function dataOf(player: Player): any
	local profile = PlayerDataService.GetProfile(player)
	return if profile then profile.Data else nil
end

-- Remplace le coffre (copie : le profil ne partage jamais une table avec un autre module) ; la cabane devient « possédée »
-- au sens du schéma (sans quoi le coffre ne survit pas au chargement, AlphaSave.decodeChalet).
local function writeStored(player: Player, data: any, stored: { StoredDecor })
	local chalet = table.clone(data.chalet)
	chalet.stored = stored
	if chalet.ownedAt <= 0 then
		chalet.ownedAt = math.max(1, os.time())
	end
	data.chalet = chalet
	PlayerDataService.MarkDirty(player)
end

-- `collection.applied` remplacé par une copie (relecture M2) ; sauvegarde demandée par l'appelant.
local function writeCollection(data: any, applied: { V1Rules.AppliedVariant })
	local collection = table.clone(data.collection)
	collection.applied = applied
	data.collection = collection
end

local function contentsOf(data: any): string
	local kinds: { string } = {}
	for _, entry in data.chalet.stored do
		table.insert(kinds, entry.kind)
	end
	return table.concat(kinds, ",")
end

local function publish(player: Player, data: any)
	local ready = V1Rules.ChocolateReady(data.v1, V1Rules.UtcDay(os.time()))
	local contents = contentsOf(data)
	local last = published[player]
	if last == nil then
		last = { ready = not ready, contents = contents .. "#" }
		published[player] = last
	end
	if last.ready ~= ready then
		last.ready = ready
		player:SetAttribute(PATTR.ChocolateReady, ready)
	end
	if last.contents ~= contents then
		last.contents = contents
		player:SetAttribute(PATTR.ChestContents, contents)
	end
end

-- ===== Coffre =====

local function onStore(player: Player, idArg: unknown)
	local id = idArg :: number -- schéma déjà vérifié par Net (AlphaRequests.DecorStore)
	local data = dataOf(player)
	if data == nil then
		sendResult(player, { action = "DecorStore", ok = false, error = "NotLoaded" })
		return
	end
	-- La décoration doit être dans SA station et être une décoration du catalogue.
	local isDecor = false
	for _, record in ConstructionService.GetBuildings(player) or {} do
		if record.id == id then
			local spec = Buildings.Specs[record.kind]
			isDecor = spec ~= nil and spec.category == "Decor"
			break
		end
	end
	local refusal = V1Rules.StoreRefusal(data.v1, isDecor, #data.chalet.stored, Limits.Alpha.MaxStoredDecor)
	if refusal ~= nil then
		sendResult(player, { action = "DecorStore", ok = false, error = refusal :: any, id = id })
		return
	end
	local ok, why, record = ConstructionService.DetachDecor(player, id)
	if not ok or record == nil then
		sendResult(player, { action = "DecorStore", ok = false, error = why or "Invalid", id = id })
		return
	end
	-- Aucun yield depuis ici : l'objet n'est plus dans la station, il entre dans le coffre dans le même pas.
	-- M2 (relecture sécurité V1) : la variante de collection appliquée à l'objet part avec lui dans le coffre (retirée
	-- de `collection.applied`) ; les couleurs de palette (Paint) voyagent dans `colors`.
	local variant, rest = V1Rules.TakeVariant(data.collection.applied, id)
	local stored = table.clone(data.chalet.stored)
	table.insert(stored, {
		kind = record.kind,
		paid = record.paid,
		gifted = record.gifted,
		variant = variant,
		colors = table.clone(record.colors),
	})
	writeCollection(data, rest)
	writeStored(player, data, stored)
	publish(player, data)
	print(`[Treehouse] {player.UserId} : {record.kind} #{id} rangé (coffre {#stored}/{Limits.Alpha.MaxStoredDecor})`)
	sendResult(player, {
		action = "DecorStore",
		ok = true,
		id = id,
		kind = record.kind,
		slot = #stored,
		stored = #stored,
	})
end

local function onRestore(player: Player, slotArg: unknown, x: unknown, z: unknown, rot: unknown, fineRot: unknown)
	local slot = slotArg :: number -- schéma déjà vérifié par Net (AlphaRequests.DecorRestore)
	local data = dataOf(player)
	if data == nil then
		sendResult(player, { action = "DecorRestore", ok = false, error = "NotLoaded" })
		return
	end
	if not V1Rules.IsDone(data.v1, "Treehouse") then
		sendResult(player, { action = "DecorRestore", ok = false, error = "Locked", slot = slot })
		return
	end
	local entry: StoredDecor? = data.chalet.stored[slot]
	if entry == nil then
		sendResult(player, { action = "DecorRestore", ok = false, error = "Invalid", slot = slot })
		return
	end
	-- Retiré du coffre AVANT la pose ; remis au même rang si elle est refusée.
	local without = table.clone(data.chalet.stored)
	table.remove(without, slot)
	writeStored(player, data, without)
	-- pcall : une erreur dans la pose ne doit pas faire perdre la décoration (relecture sécurité V1, M1).
	local called, ok, why, record = pcall(ConstructionService.PlaceStoredDecor, player, entry, x, z, rot, fineRot)
	if not called then
		warn(`[Treehouse] {player.UserId} : erreur à la repose : {ok}`)
		ok, why, record = false, "Invalid", nil
	end
	if not ok or record == nil then
		local back = table.clone(data.chalet.stored)
		table.insert(back, math.min(slot, #back + 1), entry)
		writeStored(player, data, back)
		publish(player, data)
		sendResult(
			player,
			{ action = "DecorRestore", ok = false, error = why or "Invalid", slot = slot, kind = entry.kind }
		)
		return
	end
	-- M2 : variante rendue au nouvel identifiant (si toujours possédée ; sinon apparence d'origine, sans refus).
	writeCollection(
		data,
		V1Rules.GiveVariant(
			data.collection.applied,
			record.id,
			entry.variant,
			data.collection.owned,
			Limits.SchemaMaxApplied
		)
	)
	PlayerDataService.MarkDirty(player)
	publish(player, data)
	print(`[Treehouse] {player.UserId} : {record.kind} reposé #{record.id} depuis la place {slot} (gratuit)`)
	sendResult(player, {
		action = "DecorRestore",
		ok = true,
		id = record.id,
		kind = record.kind,
		slot = slot,
		stored = #data.chalet.stored,
		gifted = record.gifted,
		fineRot = record.fineRot,
	})
end

-- ===== Chocolat d'Émile =====

-- Donne le chocolat du jour : jour écrit d'abord (V1Service), boost ensuite. Renvoie (donné, fin du boost).
local function giveChocolate(player: Player): (boolean, number?)
	local today = V1Rules.UtcDay(os.time())
	if not V1Service.ClaimChocolate(player, today) then
		return false, nil
	end
	PlayEvents.Emit(player, "CabinChocolate") -- lot G1 : chocolat d'Émile du jour (QUETES_V2 QJ08, QH05)
	local seconds = EconomyAlpha.V1.Treehouse.ChocolateBoostSeconds or 300
	local endsAt = BoostService.GrantFree(player, "Speed", seconds)
	if endsAt == nil then
		warn(`[Treehouse] {player.UserId} : chocolat du jour marqué mais boost refusé (profil absent ?)`)
		return true, nil
	end
	Net.FireClient(Network.Names.ProgressEvent, player, { kind = "Chocolate", seconds = seconds, endsAt = endsAt })
	local data = dataOf(player)
	if data then
		publish(player, data)
	end
	print(`[Treehouse] {player.UserId} : chocolat d'Émile (Vitesse x2, {seconds} s, jour {today})`)
	return true, endsAt
end

-- Le personnage est-il dans la cabane finie de SA vallée ? Mesuré par le serveur.
local function inCabin(player: Player): boolean
	local frame = V1Service.GetTreehouseFrame(player)
	local root = if player.Character then player.Character:FindFirstChild("HumanoidRootPart") else nil
	-- S2-1 / S2-2 (QA du lot 8a37d72) : position fiable exigée (relevé suivant sinon).
	if frame == nil or root == nil or not root:IsA("BasePart") or not MovementService.IsPositionTrusted(player) then
		return false
	end
	local cabin = V1Look.Cabin
	-- Lot 11 (chalet dans l'arbre, plancher à 22 studs) : boîte orientée InsideZone × InsideSize quand le modèle la porte.
	local zone, size = V1Service.GetTreehouseInside(player)
	if zone and size then
		return V1Rules.InCabinBox(zone:PointToObjectSpace(root.Position), size, cabin.InsideMarginStuds)
	end
	return V1Rules.InCabinZone(
		frame:PointToObjectSpace(root.Position),
		cabin.ChocolateRadiusStuds,
		cabin.ChocolateMinHeight,
		cabin.ChocolateMaxHeight
	)
end

local function tick()
	local today = V1Rules.UtcDay(os.time())
	for _, player in Players:GetPlayers() do
		local data = dataOf(player)
		if data == nil then
			continue
		end
		publish(player, data)
		if V1Rules.ChocolateReady(data.v1, today) and inCabin(player) then
			giveChocolate(player)
		end
	end
end

-- ===== Studio (MET_Debug) =====

function TreehouseService.GetDebugState(player: Player): { [string]: any }
	local data = dataOf(player)
	if data == nil then
		return { ok = false, error = "profil non chargé" }
	end
	local today = V1Rules.UtcDay(os.time())
	local entries: { string } = {}
	for slot, entry in data.chalet.stored do
		local variant = if entry.variant ~= "" then `, variante {entry.variant}` else ""
		local look = `couleurs {table.concat(entry.colors, "/")}{variant}`
		table.insert(
			entries,
			`{slot}: {entry.kind} payé {entry.paid} c{if entry.gifted then " (offert)" else ""}, {look}`
		)
	end
	return {
		ok = true,
		treehouseDone = V1Rules.IsDone(data.v1, "Treehouse"),
		stored = entries,
		capacity = Limits.Alpha.MaxStoredDecor,
		chaletOwnedAt = data.chalet.ownedAt,
		chocolateDay = V1Save.Decode(data.v1).chocolateDay,
		today = today,
		chocolateReady = V1Rules.ChocolateReady(data.v1, today),
		inCabin = inCabin(player),
		speedEndsAt = player:GetAttribute(PATTR.SpeedEndsAt),
		attributes = {
			ChocolateReady = player:GetAttribute(PATTR.ChocolateReady),
			ChestContents = player:GetAttribute(PATTR.ChestContents),
		},
	}
end

-- Studio : donne le chocolat sans contrôle de présence (le jour du jour est marqué ; "Chocolate reset" le rend).
function TreehouseService.ClaimChocolateForDebug(player: Player): (boolean, number?)
	if not IS_STUDIO or not PlayerDataService.CanResetProfile() or dataOf(player) == nil then
		return false, nil
	end
	return giveChocolate(player)
end

-- ===== Cycle de vie =====

function TreehouseService.Init() end

function TreehouseService.Start()
	Net.OnServerEvent(Network.Names.DecorStore, AlphaRequests.Validators.DecorStore, onStore)
	Net.OnServerEvent(Network.Names.DecorRestore, AlphaRequests.Validators.DecorRestore, onRestore)
	Players.PlayerRemoving:Connect(function(player: Player)
		published[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(V1Look.Cabin.PollSeconds)
			local ok, err = pcall(tick)
			if not ok then
				warn(`[Treehouse] {err}`)
			end
		end
	end)
end

return TreehouseService
