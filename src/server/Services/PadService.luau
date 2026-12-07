--!strict
-- PadService : Réveil de la station (boutons au sol, « plaques d'Émile ») : phase du joueur, deux plaques visibles (un chantier, un petit plus), achat d'un bouton et son effet, fin du Réveil par le carnet d'Émile (refonte B2, étude §4.1 à §4.3, DEC-040, DEC-048). Propriétaire : lead-luau-developer.
--
-- Garanties (docs/TechnicalArchitecture.md §8 novodecies ; skill roblox-security-review) :
-- - SEUL écrivain du champ `onboarding` (table neuve). Phase effective : PadRules.EffectivePhase (Réveil seulement
--   si la Config a des boutons).
-- - PadBuy(padId) : profil chargé ; vallée OCCUPÉE ; Réveil en cours ("Phase") ; bouton de la Config visible et
--   ouvert ("Locked"), pas déjà acheté ("Owned") ; personnage à portée de la plaque de sa voie (distance SERVEUR,
--   "TooFar") ; prix de la Config ("Funds") ; aucun prix ni position ne vient du client. Deux achats acceptés
--   sont séparés d'au moins 0,4 s (le second, trop tôt, est ignoré sans réponse ni compteur de triche).
-- - « État avant argent » : le bouton est inscrit AVANT l'effet (qui débite), désinscrit si l'effet échoue.
-- - Effets (fiche Config) : Build / Decor -> pose à l'emplacement fixe (Config/ValleyTemplate.Spots ; bâtiment :
--   emplacement Rental_A / Groomer_A du gabarit, B6, ConstructionService.PlaceAtSpotForPad ; piste =
--   tracé conseillé, téléski = gares conseillées, buvette = réparation du vestige) par les services propriétaires,
--   au prix du bouton (débit "Pad") ; Step -> UpgradeService.BuyStep ; LevelUp -> ConstructionService.UpgradeForPad ;
--   Hire / Renfort -> CrewService ; Notebook -> phase "FreeBuild". Genre sans modèle ni catalogue (GroomerMachine,
--   Bunting, SledWood, FlagPole, Deckchair, vestiges OldSign* / OldStation) : bouton inscrit et payé (débit "Pad"),
--   aucun objet posé (à brancher quand l'Art et la construction par emplacements, DEC-048, les fourniront).
-- - XP : SmallPad pour un petit plus (une fois par bouton, ensemble onboarding.pads) ; les autres par la règle du
--   record (ProgressService.Refresh, appelé par les services des effets).
--
-- API publique (serveur) :
--   PadService.IsAwakening(player): boolean
--   PadService.CountServedByHand(player)          -- CounterService : client encaissé par le joueur
--   PadService.NextForDebug(player): (PadSpec?, string?)   -- Studio : prochain bouton du parcours (ordre de la Config)
--   PadService.BuyForDebug(player, padId): (ok, refus, prix) -- Studio : achat SANS contrôle de portée (MET_Debug PadsUntil)
-- Remote : PadBuy. Attributs Player : Phase, PadsVisible, PadsBought, PadsTotal. Modèles Station/Pad_<PadId> : copie de
-- MET_Assets.Pads.MET_Pad_Small ou MET_Pad_Work (PadRules.ModelKind, attribut PadSize = côté en studs), repli greybox
-- carré si l'Art est absent ; pivot au centre de la dalle, au sol (PadModels.CreatePad). Aucun texte ALPIKA (DEC-050).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local Buildings = require(Shared.Config.Buildings)
local ClientContract = require(Shared.Types.ClientContract)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local LiftRules = require(Shared.Utilities.LiftRules)
local Net = require(Shared.Net)
local Network = require(Shared.Types.Network)
local PadModels = require(Shared.Utilities.PadModels)
local PadRules = require(Shared.Utilities.PadRules)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)
local SlopeRules = require(Shared.Utilities.SlopeRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)

local ConstructionService = require(script.Parent.ConstructionService)
local CrewService = require(script.Parent.CrewService)
local EconomyService = require(script.Parent.EconomyService)
local HeritageService = require(script.Parent.HeritageService)
local LiftService = require(script.Parent.LiftService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local ProgressService = require(script.Parent.ProgressService)
local SlopeService = require(script.Parent.SlopeService)
local UpgradeService = require(script.Parent.UpgradeService)
local ValleyService = require(script.Parent.ValleyService)

type PadSpec = Refonte.PadSpec
type OnboardingData = Refonte.OnboardingData

local PATTR = ClientContract.PlayerAttributes
local PADATTR = ClientContract.PadAttributes
local PAD_REACH = World.MetersToStuds(6) -- personnage -> centre de la plaque (studs, plan local)
-- Achats en chaîne (vu en Play le 2026-12-07 : le bouton suivant apparaît sous les pieds) : un 2e achat accepté moins
-- de MIN_BUY_INTERVAL s après le précédent est ignoré sans réponse. Ce n'est pas une triche (aucun compteur).
local MIN_BUY_INTERVAL = 0.4
local lastBuyAt: { [Player]: number } = {}
-- Genre du catalogue Config/Buildings posé pour un genre de bouton (noms de la Config économique).
local KIND_ALIAS: { [string]: string } = table.freeze({ FirSmall = "Tree" })
local LANE_SPOT: { [string]: string } = table.freeze({ Work = "PadWork", Small = "PadSmall" })
-- B6 (CONSTRUCTION_ENCADREE §5.1) : places des fiches de la Config économique (noms gardés) -> emplacements du
-- gabarit. Un bâtiment (placement "Spot") se pose sur son emplacement ; un décor reste à sa place fixe.
local SPOT_ALIAS: { [string]: string } = table.freeze({ RentalCabin = "Rental_A", Garage = "Groomer_A" })

local PadService = {}

local plaques: { [Player]: { [string]: Model } } = {}

local function studs(spot: ValleyTemplate.Spot): Vector2
	return Vector2.new(World.MetersToStuds(spot.x), World.MetersToStuds(spot.z))
end

local function setOnboarding(data: any, changes: { [string]: any }): OnboardingData
	local current: OnboardingData = data.onboarding
	local out: OnboardingData = {
		phase = changes.phase or current.phase,
		pads = changes.pads or current.pads,
		servedByHand = changes.servedByHand or current.servedByHand,
	}
	data.onboarding = out
	return out
end

function PadService.IsAwakening(player: Player): boolean
	local profile = PlayerDataService.GetProfile(player)
	return profile ~= nil and PadRules.IsActive(profile.Data.onboarding)
end

function PadService.CountServedByHand(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile then
		setOnboarding(profile.Data, { servedByHand = profile.Data.onboarding.servedByHand + 1 })
	end
end

-- ===== Plaques (modèles P5 de l'Art, repli greybox carré : PadModels) =====

local function clearPlaques(player: Player)
	for _, model in plaques[player] or {} do
		model:Destroy()
	end
	plaques[player] = nil
end

local function makePlaque(player: Player, index: number, spec: PadSpec): Model?
	local folder = ValleyService.GetStationFolder(index)
	local spot = ValleyTemplate.Spots[LANE_SPOT[spec.lane]]
	local at = studs(spot)
	local ground = ValleyService.ToWorld(index, at)
	local origin = ValleyService.GetOriginCFrame(index)
	if folder == nil or ground == nil or origin == nil then
		return nil
	end
	-- Plaque carrée de l'Art (DEC-050) : petit plus 6 × 6 ou chantier 8 × 8, une seule copie par plaque, centre de la
	-- dalle au sol, orientée comme la vallée et le gabarit ; repli greybox carré si l'Art est absent (PadModels).
	local kind = PadRules.ModelKind(spec)
	local model = PadModels.CreatePad(kind, BuildGeometry.ObjectCFrame(origin, at, spot.rot, ground.Y))
	model.Name = `Pad_{spec.id}`
	model:SetAttribute(PADATTR.PadId, spec.id)
	model:SetAttribute(PADATTR.OwnerUserId, player.UserId)
	model:SetAttribute(PADATTR.Lane, spec.lane)
	model:SetAttribute(PADATTR.Price, spec.price)
	model:SetAttribute(PADATTR.HoldSeconds, spec.holdSeconds)
	model:SetAttribute(PADATTR.Icon, spec.target or spec.post or spec.effect)
	model:SetAttribute(PADATTR.Size, PadRules.Side[kind])
	model.Parent = folder
	return model
end

-- Attributs du joueur et plaques visibles (créées / retirées seulement si la voie change).
local function publish(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data
	local onboarding = data.onboarding
	local visible = PadRules.Visible(onboarding)
	player:SetAttribute(PATTR.Phase, PadRules.EffectivePhase(onboarding))
	player:SetAttribute(PATTR.PadsVisible, PadRules.VisibleAttribute(visible))
	player:SetAttribute(PATTR.PadsBought, PadRules.BoughtCount(onboarding))
	player:SetAttribute(PATTR.PadsTotal, #EconomyProgression.Pads)
	local index = ValleyService.GetValleyIndex(player)
	if index == nil or not ValleyService.IsOccupiedBy(player) then
		clearPlaques(player)
		return
	end
	local current = plaques[player] or {}
	plaques[player] = current
	for _, lane in { "Work", "Small" } do
		local spec: PadSpec? = (visible :: any)[lane]
		local model = current[lane]
		if model and (spec == nil or model:GetAttribute(PADATTR.PadId) ~= spec.id) then
			model:Destroy()
			current[lane] = nil
			model = nil
		end
		if spec and model == nil then
			model = makePlaque(player, index, spec)
			current[lane] = model
		end
		if spec and model then
			local condition = PadRules.Condition(spec, onboarding, data.stars)
			model:SetAttribute(PADATTR.Condition, condition)
			model:SetAttribute(PADATTR.State, if condition == "" then "Open" else "Locked")
		end
	end
end

-- ===== Effets =====

local function recordOnly(player: Player, price: number): (boolean, any)
	if price <= 0 then
		return true, nil
	end
	if EconomyService.TryDebit(player, price, "Pad") then
		return true, nil
	end
	return false, "Funds"
end

local function placeBuilding(player: Player, kind: string, spotName: string, price: number): (boolean, any)
	local spec = Buildings.Specs[kind]
	if spec and spec.placement == "Spot" then
		local spotId = SPOT_ALIAS[spotName] or spotName
		local placed, refused = ConstructionService.PlaceAtSpotForPad(player, kind, spotId, price)
		return placed, refused
	end
	local spot = ValleyTemplate.Spots[spotName]
	if spot == nil then
		warn(`[Pad] Emplacement inconnu : {spotName}`)
		return false, "Invalid"
	end
	local p = studs(spot)
	local ok, refusal = ConstructionService.PlaceForPad(player, kind, p.X, p.Y, spot.rot, price)
	return ok, refusal
end

local function build(player: Player, data: any, spec: PadSpec): (boolean, any)
	local target = spec.target or ""
	local price = spec.price
	if target == "Slope" then
		local ok, refusal = SlopeService.PlaceForPad(player, SlopeRules.ToFlat(World.GuideSlope), price)
		return ok, refusal
	elseif target == "TBar" then
		local index = ValleyService.GetValleyIndex(player)
		local slope = data.station.slopes[1]
		if index == nil or slope == nil then
			return false, "NoSlope"
		end
		local bottom, top = LiftRules.Suggest({
			zones = ValleyService.GetZones(index, "Lift"),
			liftCount = #data.station.lifts,
			slopes = data.station.slopes,
			heightAt = ValleyTemplate.HeightFn(World.StudsPerMeter),
			balance = nil,
			allowSwap = true,
			checkReach = false,
		}, slope.points[1], slope.points[#slope.points])
		if bottom == nil or top == nil then
			return false, "NotLinked"
		end
		local ok, refusal = LiftService.PlaceForPad(player, bottom, top, price)
		return ok, refusal
	elseif target == "Cafe" then
		local ok, refusal = HeritageService.RepairForPad(player, "Buvette", price)
		return ok, refusal
	end
	local kind = KIND_ALIAS[target] or target
	if Buildings.Specs[kind] ~= nil then
		return placeBuilding(player, kind, spec.spot, price)
	end
	return recordOnly(player, price)
end

local function objectIdFor(player: Player, kind: string): number?
	return UpgradeRules.FixtureIds[kind] or UpgradeService.FirstOfKind(player, kind)
end

local function applyEffect(player: Player, data: any, spec: PadSpec): (boolean, any)
	local effect = spec.effect
	if effect == "Build" or effect == "Decor" then
		return build(player, data, spec)
	elseif effect == "Step" then
		local id = objectIdFor(player, spec.target or "")
		if id == nil or spec.line == nil then
			return false, "Invalid"
		end
		local ok, refusal = UpgradeService.BuyStep(player, id, spec.line :: string, spec.price)
		return ok, refusal
	elseif effect == "LevelUp" then
		local id = UpgradeService.FirstOfKind(player, spec.target or "")
		if id == nil then
			return false, "Invalid"
		end
		local ok, refusal = ConstructionService.UpgradeForPad(player, id, spec.price)
		return ok, refusal
	elseif effect == "Hire" and spec.post then
		local ok, refusal = CrewService.Hire(player, spec.post, spec.price)
		return ok, refusal
	elseif effect == "Renfort" and spec.post then
		local ok, refusal = CrewService.Train(player, spec.post, "Extra", spec.price)
		return ok, refusal
	elseif effect == "Notebook" then
		return recordOnly(player, spec.price)
	end
	return false, "Invalid"
end

-- ===== Remote =====

local function buy(player: Player, padId: string, skipReach: boolean?): (boolean, any, number?, number?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return false, "NotLoaded", nil, nil
	end
	if ValleyService.GetValleyIndex(player) == nil or not ValleyService.IsOccupiedBy(player) then
		return false, "NotOwner", nil, nil
	end
	local data = profile.Data
	local ok, refusal, spec = PadRules.CanBuy(padId, data.onboarding, data.stars)
	if not ok or spec == nil then
		return false, refusal, if spec then spec.price else nil, nil
	end
	local here = ValleyService.GetCharacterLocal(player)
	local plate = studs(ValleyTemplate.Spots[LANE_SPOT[spec.lane]])
	if skipReach ~= true and (here == nil or (here - plate).Magnitude > PAD_REACH) then
		return false, "TooFar", spec.price, nil
	end
	if data.cents < spec.price then
		return false, "Funds", spec.price, nil
	end
	-- État avant argent : bouton inscrit, retiré si l'effet (qui débite) échoue.
	local pads = table.clone(data.onboarding.pads)
	pads[padId] = os.time()
	local marked = setOnboarding(data, { pads = pads })
	local applied, failure = applyEffect(player, data, spec)
	if not applied then
		if data.onboarding == marked then
			local restored = table.clone(pads)
			restored[padId] = nil
			setOnboarding(data, { pads = restored })
		end
		return false, failure or "Invalid", spec.price, nil
	end
	local xp = 0
	if spec.lane == "Small" then
		xp += ProgressService.AwardFixed(player, "SmallPad")
	end
	xp += ProgressService.Refresh(player)
	if spec.effect == "Notebook" then
		setOnboarding(data, { phase = "FreeBuild" })
		Net.FireClient(Network.Names.ProgressEvent, player, { kind = "FreeBuildUnlocked" })
		print(`[Pad] {player.UserId} ouvre le carnet d'Émile : construction par emplacements (DEC-048)`)
	end
	PlayerDataService.MarkDirty(player)
	publish(player)
	Net.FireClient(Network.Names.ProgressEvent, player, { kind = "PadsChanged" })
	return true, nil, spec.price, xp
end

local function onPadBuy(player: Player, padIdArg: unknown)
	local padId = padIdArg :: string -- schéma déjà vérifié par Net (RefonteRequests)
	local now = os.clock()
	local last = lastBuyAt[player]
	if last ~= nil and now - last < MIN_BUY_INTERVAL then
		return -- trop tôt après un achat : ignoré, sans réponse (le client relâche son attente après 2,5 s)
	end
	local ok, refusal, cost, xp = buy(player, padId)
	if ok then
		lastBuyAt[player] = now
	end
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{
			action = "PadBuy",
			ok = ok,
			error = refusal,
			cost = cost,
			padId = padId,
			xp = xp,
		} :: ClientContract.ActionResult
	)
end

-- ===== Studio (MET_Debug PadsUntil) =====

-- Prochain bouton du parcours : parmi les boutons visibles et ouverts, le premier dans l'ordre de la Config (l'ordre
-- du parcours conseillé). Sinon (nil, raison) : "Phase" (Réveil fini), "NotLoaded", ou la condition du premier
-- bouton visible ("Stars2", "Requires"), "None" s'il n'y a plus rien.
function PadService.NextForDebug(player: Player): (PadSpec?, string?)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil, "NotLoaded"
	end
	local data = profile.Data
	if not PadRules.IsActive(data.onboarding) then
		return nil, "Phase"
	end
	local visible = PadRules.Visible(data.onboarding)
	local blocked: string? = nil
	for _, spec in EconomyProgression.Pads do
		if (visible :: any)[spec.lane] == spec then
			local condition = PadRules.Condition(spec, data.onboarding, data.stars)
			if condition == "" then
				return spec, nil
			end
			blocked = blocked or condition
		end
	end
	return nil, blocked or "None"
end

-- Achat d'un bouton comme PadBuy, SANS contrôle de portée ni intervalle (Studio seulement : refus "Studio" ailleurs).
-- Mêmes règles sinon (Réveil, bouton visible et ouvert, prix de la Config, état avant argent, XP, événements).
function PadService.BuyForDebug(player: Player, padId: string): (boolean, any, number?)
	if not RunService:IsStudio() then
		return false, "Studio", nil
	end
	local ok, refusal, cost = buy(player, padId, true)
	Net.FireClient(
		Network.Names.ActionResult,
		player,
		{ action = "PadBuy", ok = ok, error = refusal, cost = cost, padId = padId } :: ClientContract.ActionResult
	)
	return ok, refusal, cost
end

function PadService.Init() end

function PadService.Start()
	Net.OnServerEvent(Network.Names.PadBuy, RefonteRequests.Validators.PadBuy, onPadBuy)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player)
		publish(player)
	end)
	ValleyService.ValleyOccupied:Connect(function(player: Player)
		clearPlaques(player)
		publish(player)
	end)
	ValleyService.ValleyReleased:Connect(function(player: Player)
		clearPlaques(player)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		clearPlaques(player)
		lastBuyAt[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player)
		end
	end
	-- Conditions (étoiles) : relues toutes les 2 s (attributs écrits seulement s'ils changent : Roblox l'ignore sinon).
	task.spawn(function()
		while true do
			task.wait(2)
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(publish, player)
				if not ok then
					warn(`[Pad] {err}`)
				end
			end
		end
	end)
end

return PadService
