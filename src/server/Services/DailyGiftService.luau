--!strict
-- DailyGiftService : cadeau du jour sur 7 jours (argent, boosts gratuits, décoration offerte) et revenu de référence (refonte B2, ARBRE §3.1 ; remplace la récompense de retour de DEC-029 point 6, DEC-047). Propriétaire : lead-luau-developer.
--
-- Garanties (D11, DEC-009 ; docs/TechnicalArchitecture.md §8 novodecies ; skill roblox-security-review) :
-- - SEUL écrivain du champ `daily` (table neuve). Horloge SERVEUR : prêt 20 h après la dernière ouverture
--   (DailyRules.ReadyAt) ; un jour manqué ne fait rien perdre ; rien ne s'achète (aucun « passer un jour »).
-- - DailyGiftOpen() : rien n'est accepté du client ; contenu et montant décidés ici. L'argent passe par un payeur
--   RÉSERVÉ (EconomyService.IssueDailyGiftPayer, raison "DailyGift"), jamais par Credit public.
-- - « État avant argent » : le nouvel état (jour suivant, lastAt) est écrit AVANT le crédit ; rétabli si le crédit
--   est refusé (plafond du solde) : le cadeau reste prêt.
-- - Revenu de référence : centimes payés par les clients (BalanceChanged, raison "Customer") pendant les
--   Daily.RefWindowSeconds dernières secondes de station OUVERTE hors Fête ; enregistré toutes les 30 s pendant la
--   session (le profil n'est plus lisible au départ). COFFRES_V7 §20.4 (m4) : hors de TOUT temporaire du groupe (Fête,
--   Coup de feu, boost gagné, ×2 du pack), affiche et soir divisés ; la prime du pack (raison "Pack") n'y entre jamais.
-- - Décoration offerte : ConstructionService.GrantGift (décoration gratuite en attente, mécanisme du jalon 5) ;
--   `decorsOwed` (liste des décors du calendrier) reste vide tant que l'économie n'a pas fixé la liste.
--
-- - [Remplacé par DEC-155, voir plus bas] U1 (ACCUEIL_10_MIN §6, DEC-110 A) : le TOUT 1er cadeau (cagnotte de Steve, 20 €) attend la fin de l'accueil
--   (WelcomeService) ou la 2e session (WelcomeRules.FirstGiftAllowed). En attendant, DailyReadyAt annonce au plus tard
--   la fin de l'accueil (10:00 de jeu) ; il passe à 0 (prêt, l'icône pulse) dès WelcomeService.Ended. Refus
--   « NotReady » si le client l'ouvre avant. Le bonnet de Steve n'est PAS encore donné (contradiction DEC-100 à
--   trancher : rapport U1 du Lead).
--
-- - DEC-119 / DEC-120 (CALENDRIER_CADEAUX §10, §11 depuis le 2026-12-10 soir ; DailyRules.IceGift) : le cadeau OUVERT
--   n° 1 donne les 20 € de Steve + la Fête ×2 de 300 s lancée à l'ouverture (jour 1 du cycle, partyAtOpen), aucun
--   coffre de glace (celui de Marcel, Config/EarlyMoments, en tient lieu) ; le n° 2 un coffre de glace « Épique ou
--   mieux » SEUL, le n° 3 la clé de glace SEULE (ni Fête ni argent), le n° 14 une clé de glace EN PLUS du cycle.
--   Le coffre est ouvert TOUT DE SUITE (ChestService.OpenIce) dans le même pas que l'état du
--   cadeau : le numéro du cadeau (`streak`) ne revient jamais, aucun coffre de glace n'est redonné après une reconnexion
--   ou un changement de serveur. Coffres éteints pour le joueur (Features.Chests) : cadeau du cycle inchangé.
--   Ordre : état du cadeau -> coffre de glace (refus : état rétabli, cadeau toujours prêt) -> argent. Si l'argent est
--   refusé APRÈS le coffre (plafond du solde), le coffre reste donné et le cadeau consommé (argent 0, journalisé) : pas
--   de 2e coffre possible.
--
-- - Relecture QA du 2026-12-11 (docs/reports/qa-sensibles-fable-2026-12-11.md) : l'enchaînement état -> coffre de glace
--   -> argent passe par Utilities/DailyOpenRules (chemin pur testé, S3-29). Erreur du coffre de glace (S3-21) ou refus
--   DURABLE (Invalid, Cap : S3-22, S3-24) : cadeau consommé, contenu RÉDUIT de §11 sans le coffre, journalisé ; refus
--   passager : état rétabli. Boosts et décor sous pcall : le client reçoit TOUJOURS une réponse (S3-21).
--   MET_Debug « DailySet(série?, jour?, prêtDans?, joueur?) » (Studio ET store de test) règle la série, le jour et l'heure
--   du cadeau (S3-29, tests Play P-32 à P-34).
--
-- - Créateur, 2026-12-11 (CARTE_6_HEURES §5.B ; CALENDRIER_CADEAUX §11.2 option C ; Daily.FirstPartyAtNotebook) : le
--   TOUT 1er cadeau ouvert AVANT le carnet de Steve ne lance pas sa Fête (réponse : party 0, partyAtNotebook = 300) ;
--   PadService appelle OnNotebookBought à l'achat du carnet : Fête de 300 s exactes (StartTimed ; réserve si rien n'a pu
--   démarrer), ProgressEvent "NotebookParty". Aucune nouvelle clé de sauvegarde (DailyRules.NotebookParty : au moins
--   1 cadeau ouvert au moment du carnet). Ouvert après le carnet : Fête à l'ouverture, comme avant.
--
-- - DEC-146 (créateur, 2026-12-11 ; CALENDRIER_SEMAINES v2.0, variante A) : le contenu se lit au NUMÉRO du cadeau
--   (streak + 1 : Daily.FirstWeek, Daily.SecondWeek, puis Daily.Days qui boucle ; DailyRules.SpecFor). Après l'état et
--   l'argent, giveRest range aussi les éléments en plus, chacun sous son pcall (une erreur n'empêche pas les autres) :
--   coffres gagnés (ChestService.GrantEarned, réserve, mêmes chances et bonus qu'ailleurs), boost gagné ×3
--   (BoostService.GrantEarned : profils de la courbe B SEULEMENT ; sinon réponse earnedBoostMissed, journalisé) et
--   chocolats de chance (ItemsV7Service.AddCharges : charges dans le sac, jamais bues d'office). Jamais redonnés : l'état
--   (streak) est écrit AVANT. Migration au chargement : nextDay et cycle déduits de streak (DailyRules.Migrate), le
--   joueur garde son numéro de cadeau.
--
-- - DEC-147 (créateur, 2026-12-11 ; CALENDRIER_SEMAINES v3.0) : cosmétiques « Héritage de Steve » (skins des skis et
--   de la traînée de Steve, cabine-œuf, chien ; Config/SteveLegacy, Utilities/LegacyRules). Donnés par DailyRules.Open
--   DANS le nouvel état du cadeau (daily.legacy, même écriture que la série : jamais redonnés après une reconnexion ou
--   un changement de serveur ; état rétabli = cosmétique pas donné). DEC-148 : cadeaux gratuits, aucune piste payante.
--   Migration au chargement : cosmétiques des cadeaux déjà ouverts (DailyRules.RetroLegacy). LegacyWear(object, choice) : choix du skin porté parmi ceux possédés
--   (LegacyRules.Choose ; refus "NotLoaded" | "Invalid" | "NotOwned"). Attributs publiés pour tous les clients
--   (LegacyRules.Publish) : le skin porté se voit sur les autres joueurs (Controllers/LegacyController).
--
-- - DEC-155 / DEC-156 (créateur, 2026-12-11) : le TOUT 1er cadeau (×2 + lagopède, sans coffre ni cagnotte) est RETENU
--   jusqu'au « moment du besoin » (Utilities/GiftMomentRules, Config/EarlyMoments.FirstGift) : 1re attente d'argent de
--   20 s (aucune dépense, aucun client à encaisser au guichet), comptée seulement après le carnet, au moins 60 s après un
--   nouveau menu (carnet ; Collection au coffre de Marcel) ; filet : 10 min après le carnet. Évalué chaque seconde, en
--   mémoire de session (aucune clé de sauvegarde). Remplace la retenue par l'accueil (WelcomeRules.FirstGiftAllowed).
--   Au moment venu, DailyReadyAt passe à 0 : le client ouvre le cadeau tout seul (UI/Refonte.tryAutoDaily) et montre
--   ensuite le bouton Boutique (UI/RefonteHud, une seule lueur).
-- - DEC-155 point 2 : objets OFFERTS du cadeau (`items` : le lagopède) possédés et équipés tout de suite
--   (ChestService.GrantGiftItem, sous pcall, après l'état du cadeau : jamais redonnés) ; rattrapés au chargement pour un
--   profil qui a déjà ouvert ce cadeau (sans changer son équipement).
--
-- Signaux (DEC-156, file unique des nouveautés du début) : DailyGiftService.FirstGiftReady (Player) ;
-- DailyGiftService.GiftOpened (Player, numéro du cadeau) ; DailyGiftService.NoteNewMenu(player) : un nouveau menu.
-- Remotes : DailyGiftOpen, LegacyWear. Attributs Player : DailyNextDay, DailyStreak, DailyReadyAt, DecorsOwed, DailyIce,
-- LegacyOwned, LegacySkis, LegacyTrail, LegacyDog, LegacyCabin.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ClientContract = require(Shared.Types.ClientContract)
local DailyOpenRules = require(Shared.Utilities.DailyOpenRules)
local Chest = require(Shared.Types.Chest)
local ChestOpenRules = require(Shared.Utilities.ChestOpenRules)
local DailyRules = require(Shared.Utilities.DailyRules)
local EarlyMomentRules = require(Shared.Utilities.EarlyMomentRules)
local EarlyMoments = require(Shared.Config.EarlyMoments)
local EconomyProgression = require(Shared.Config.EconomyProgression)
local GiftMomentRules = require(Shared.Utilities.GiftMomentRules)
local LegacyRules = require(Shared.Utilities.LegacyRules)
local Net = require(Shared.Net)
local Signal = require(Shared.Utilities.Signal)
local Network = require(Shared.Types.Network)
local PadRules = require(Shared.Utilities.PadRules)
local PotionRules = require(Shared.Utilities.PotionRules)
local Refonte = require(Shared.Types.Refonte)
local RefonteRequests = require(Shared.Utilities.RefonteRequests)

local BoostService = require(script.Parent.BoostService)
local ChestService = require(script.Parent.ChestService)
local ConstructionService = require(script.Parent.ConstructionService)
local CustomerSpend = require(script.Parent.CustomerSpend)
local EconomyService = require(script.Parent.EconomyService)
local FeatureGate = require(script.Parent.FeatureGate)
local ItemsV7Service = require(script.Parent.ItemsV7Service)
local PlayerDataService = require(script.Parent.PlayerDataService)
local StationService = require(script.Parent.StationService)
local VisitorService = require(script.Parent.VisitorService)
local WelcomeService = require(script.Parent.WelcomeService)

type DailyData = Refonte.DailyData
type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local PATTR = ClientContract.PlayerAttributes
local SAVE_EVERY = 30

-- Fenêtre glissante par seconde de station ouverte hors Fête : centimes de chaque seconde.
type Window = { cents: { number }, pending: number }

local DailyGiftService = {}

-- DEC-155 / DEC-156 : signaux serveur pour la file unique des nouveautés du début (aucun état, affichage et suivi).
-- FirstGiftReady : le tout 1er cadeau vient d'être libéré (moment du besoin) ; GiftOpened : un cadeau ouvert (numéro).
DailyGiftService.FirstGiftReady = Signal.new() :: Signal.Signal<Player>
DailyGiftService.GiftOpened = Signal.new() :: Signal.Signal<Player, number>

local payDailyGift: ((Player, number) -> boolean)? = nil
local windows: { [Player]: Window } = {}
-- Relecture QA du 2026-12-11 : anomalies de l'ouverture (DailyOpenRules : IceError, IceRefused:<raison>, PayError,
-- PayRefusedAfterIce ; RestError = erreur des boosts ou du décor après l'ouverture). MET_Debug « DailySet » les montre.
local stats: { [string]: number } = {}
-- DEC-155 : moment du 1er cadeau (session), dépense vue depuis le pas précédent, coffre de Marcel déjà vu.
local moments: { [Player]: GiftMomentRules.State } = {}
local spent: { [Player]: boolean } = {}
local marcelSeen: { [Player]: boolean } = {}

local function firstEver(daily: DailyData): boolean
	return daily.lastAt <= 0 and daily.streak <= 0
end

-- DEC-155 : le tout 1er cadeau est-il retenu (moment du besoin pas encore venu dans cette session) ?
local function heldFirst(player: Player, daily: DailyData): boolean
	if not firstEver(daily) then
		return false
	end
	local moment = moments[player]
	return moment == nil or not moment.ready
end

local function readyAtFor(player: Player, daily: DailyData): number
	if heldFirst(player, daily) then
		-- Affichage seulement (le bouton Boutique est caché tant que ce cadeau n'est pas ouvert) : au plus tard le filet.
		return os.time() + EarlyMoments.FirstGift.FallbackSeconds
	end
	return DailyRules.ReadyAt(daily)
end

local function publish(player: Player, daily: DailyData)
	player:SetAttribute(PATTR.DailyNextDay, daily.nextDay)
	player:SetAttribute(PATTR.DailyStreak, daily.streak)
	player:SetAttribute(PATTR.DailyReadyAt, readyAtFor(player, daily))
	-- Relecture QA du 2026-12-12 : 1er cadeau retenu -> « Bientôt » côté client, sans minuteur (l'heure publiée est
	-- repoussée sans fin par GiftMomentRules.HeldReadyAt : un compte à rebours bouclerait de 10:00 à 1:00).
	player:SetAttribute(PATTR.DailyHeld, heldFirst(player, daily))
	player:SetAttribute(PATTR.DecorsOwed, table.concat(daily.decorsOwed, ","))
	-- Coffre de glace du prochain cadeau (genre de ChestOddsRequest, « Détails » avant l'ouverture).
	local floor = DailyRules.IceGift(daily.streak)
	local ice = if floor ~= nil and ChestService.IsOn(player)
		then (if floor == "Epic" then "IceEpic" else "IceKey")
		else ""
	player:SetAttribute(PATTR.DailyIce, ice)
	-- DEC-147 : famille « Héritage de Steve » (lue par tous les clients : skins portés visibles des autres joueurs).
	local legacy = LegacyRules.Publish(daily.legacy)
	player:SetAttribute(PATTR.LegacyOwned, legacy.owned)
	player:SetAttribute(PATTR.LegacySkis, legacy.skis)
	player:SetAttribute(PATTR.LegacyTrail, legacy.trail)
	player:SetAttribute(PATTR.LegacyDog, legacy.dog)
	player:SetAttribute(PATTR.LegacyCabin, legacy.cabin)
end

local function store(player: Player, data: any, daily: DailyData)
	data.daily = daily
	PlayerDataService.MarkDirty(player)
	publish(player, daily)
end

-- DEC-146 : au chargement, jour et cycle déduits de la série (le numéro du cadeau ne change jamais), puis publiés.
local function migrate(player: Player, data: any)
	local before = data.daily
	local daily, changed = DailyRules.Migrate(before)
	if changed then
		print(
			`[DailyGift] {player.UserId} : jour du cadeau recalé sur la série {daily.streak} (jour {daily.nextDay})`
		)
		-- DEC-147 : cosmétiques des cadeaux déjà ouverts, donnés une fois (journalisés).
		local _, retro = DailyRules.RetroLegacy(before.legacy, before.streak)
		if #retro > 0 then
			print(`[DailyGift] {player.UserId} : héritage de Steve rattrapé : {table.concat(retro, ", ")}`)
		end
		store(player, data, daily)
	else
		publish(player, daily)
	end
	-- DEC-155 : objets offerts des cadeaux déjà ouverts (lagopède), rattrapés sans toucher à l'équipement.
	for _, item in DailyRules.GiftItemsDue(data.daily.streak) do
		if data.collection.owned[item] ~= true then
			local ok, granted = pcall(ChestService.GrantGiftItem, player, item, false)
			if ok and granted then
				print(`[DailyGift] {player.UserId} : objet offert rattrapé : {item}`)
			else
				warn(`[DailyGift] {player.UserId} : objet offert {item} non rattrapé ({granted})`)
			end
		end
	end
end

-- DEC-155 : objets offerts du cadeau déjà consommé (lagopède), possédés et équipés ; renvoie ceux réellement donnés.
local function giveItems(player: Player, gift: Refonte.DailyGiftResult): Refonte.DailyGiftResult
	local items = gift.items
	if items == nil then
		return gift
	end
	local given: { string } = {}
	for _, item in items do
		local ok, granted = pcall(ChestService.GrantGiftItem, player, item, true)
		if ok and granted then
			table.insert(given, item)
		else
			stats.ItemRefused = (stats.ItemRefused or 0) + 1
			warn(`[DailyGift] {player.UserId} : objet offert {item} non donné ({granted}) : rattrapé au chargement`)
		end
	end
	local out = table.clone(gift)
	out.items = if #given > 0 then given else nil
	return out
end

local function reply(player: Player, result: ClientContract.ActionResult)
	Net.FireClient(Network.Names.ActionResult, player, result)
end

-- Play du 2026-12-11 (DEC-146) : réserve RELUE dans le profil après la remise, pour le journal et MET_Debug « Daily ».
-- Coffres en pin : collection.chests (sauvegarde `c` de la collection) ; alpin, sommet, aurore : chestStock[1..3]
-- (Chest.StockKinds) ; chocolats : collection.potions.PotionLuckCocoa (sauvegarde `pc`, charges dans le sac).
local function reserveText(player: Player): string
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return "profil absent"
	end
	local data = profile.Data :: any
	local parts: { string } = {}
	for _, kind in Chest.ChestKindList do
		local count = ChestOpenRules.StockOf(data.collection.chests, data.chestStock, kind)
		table.insert(parts, `{kind} {count}`)
	end
	local potions = data.collection.potions
	local cocoa = if typeof(potions) == "table" then potions[PotionRules.CocoaId] or 0 else 0
	return `{table.concat(parts, ", ")} ; chocolats dans le sac {cocoa}`
end

-- DEC-146 : coffres gagnés, boost gagné et chocolats du cadeau déjà consommé, chacun sous pcall ; renvoie la réponse
-- (DailyRules.ExtrasReply : ce qui a RÉELLEMENT été rangé).
local function giveExtras(player: Player, gift: Refonte.DailyGiftResult): Refonte.DailyGiftResult
	local function attempt(what: string, fn: () -> ())
		local ok, err = pcall(fn)
		if not ok then
			stats.ExtrasError = (stats.ExtrasError or 0) + 1
			warn(`[DailyGift] {player.UserId} : {what} du cadeau en erreur : {err}`)
		end
	end
	local chestsGiven: { string } = {}
	for _, group in DailyRules.ChestGroups(gift.chests) do
		attempt("coffre", function()
			local added, _, refusal = ChestService.GrantEarned(player, group.kind :: any, group.count, 0)
			for _ = 1, added do
				table.insert(chestsGiven, group.kind)
			end
			if added < group.count then
				stats.ChestRefused = (stats.ChestRefused or 0) + 1
				warn(
					`[DailyGift] {player.UserId} : {group.count - added} coffre(s) {group.kind} non rangé(s) ({refusal})`
				)
			end
		end)
	end
	local boostGiven = 0
	local multiplier = gift.earnedBoost
	if multiplier ~= nil then
		attempt("boost gagné", function()
			boostGiven = BoostService.GrantEarned(player, multiplier, 1)
		end)
		if boostGiven <= 0 then
			-- Profil sans courbe B (v17 : aucune réserve de boosts gagnés) ou réserve pleine : non rangé, dit au client.
			stats.EarnedBoostMissed = (stats.EarnedBoostMissed or 0) + 1
			warn(
				`[DailyGift] {player.UserId} : boost gagné ×{multiplier} du cadeau non rangé (profil sans courbe B ?)`
			)
		end
	end
	local cocoaGiven = 0
	local cocoa = gift.cocoa
	if cocoa ~= nil and cocoa > 0 then
		attempt("chocolat", function()
			cocoaGiven = ItemsV7Service.AddCharges(player, PotionRules.CocoaId, cocoa)
		end)
		if cocoaGiven < cocoa then
			stats.CocoaRefused = (stats.CocoaRefused or 0) + 1
			warn(`[DailyGift] {player.UserId} : {cocoa - cocoaGiven} chocolat(s) non rangé(s) (sac plein ?)`)
		end
	end
	return DailyRules.ExtrasReply(gift, chestsGiven, boostGiven, cocoaGiven)
end

-- Boosts (Fête, Vitesse) et décor du cadeau déjà consommé ; renvoie la réponse (ce qui a réellement été donné).
local function giveRest(player: Player, opened: Refonte.DailyGiftResult): Refonte.DailyGiftResult
	local gift = opened
	local partyNow = gift.partyNow
	local started, storedParty, storedSpeed = 0, 0, 0
	local activatedParty, activatedSpeed = 0, 0 -- QA 2, S3-12 : boosts activés tout de suite (réserve pleine)
	if gift.party > 0 and partyNow ~= nil then
		-- CALENDRIER_CADEAUX §11 (option A) : Fête lancée à l'ouverture, durée exacte ; si rien n'a pu démarrer
		-- (reste max ou plafond du jour atteints), elle va dans la réserve plutôt que d'être perdue.
		started = BoostService.StartTimed(player, "Party", partyNow)
		if started <= 0 then
			storedParty, activatedParty = BoostService.Grant(player, "Party", gift.party)
		elseif started < partyNow then
			print(`[DailyGift] {player.UserId} : Fête du cadeau bornée à {started} s sur {partyNow} (limites)`)
		end
	elseif gift.party > 0 then
		storedParty, activatedParty = BoostService.Grant(player, "Party", gift.party)
	end
	if gift.party > 0 and started <= 0 and storedParty <= 0 then
		-- Relecture QA S3-2 : réserve pleine ET plafond du jour atteint : rien n'a pu être donné (à trancher par
		-- l'économie : garder la Fête pour le lendemain ?). Journalisé pour ne plus passer inaperçu.
		warn(`[DailyGift] {player.UserId} : Fête du cadeau perdue (réserve pleine, plafond du jour atteint)`)
	end
	if gift.speed > 0 then
		storedSpeed, activatedSpeed = BoostService.Grant(player, "Speed", gift.speed)
		if storedSpeed <= 0 then
			-- QA 2, S3-12 : réserve pleine seule = Vitesse activée tout de suite (donnée) ; perdue seulement si
			-- l'activation est refusée aussi (limites du boost).
			warn(`[DailyGift] {player.UserId} : Vitesse du cadeau perdue (réserve pleine et activation refusée)`)
		end
	end
	-- Relecture QA S3-1 : la réponse annonce ce qui a vraiment été donné (durée réelle de la Fête, ou réserve).
	gift = DailyRules.BoostReply(gift, started, storedParty, storedSpeed, activatedParty, activatedSpeed)
	if gift.decor ~= nil then
		ConstructionService.GrantGift(player)
	end
	return gift
end

local function onDailyGiftOpen(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	local pay = payDailyGift
	if profile == nil or pay == nil then
		reply(player, { action = "DailyGiftOpen", ok = false, error = "NotLoaded" })
		return
	end
	local payNow: (Player, number) -> boolean = pay
	local data = profile.Data
	local before: DailyData = data.daily
	if heldFirst(player, before) then
		reply(player, { action = "DailyGiftOpen", ok = false, error = "NotReady" })
		return
	end
	-- Relecture QA du 2026-12-11 (S3-21, S3-22, S3-24, S3-29) : état -> coffre de glace -> argent par le chemin pur et
	-- testé Utilities/DailyOpenRules (effets réels injectés). Erreur ou refus durable du coffre : cadeau consommé, contenu
	-- réduit sans le coffre, journalisé ; refus passager : état rétabli, cadeau toujours prêt.
	local outcome = DailyOpenRules.Open({
		before = before,
		now = os.time(),
		chestsOn = ChestService.IsOn(player),
		store = function(daily: DailyData)
			store(player, data, daily)
		end,
		current = function(): DailyData
			return data.daily
		end,
		openIce = function(floor: string): (boolean, string?)
			-- DEC-156 : coffres de glace des 2e et 3e cadeaux sans doublon (DailyRules.IceNoDuplicate).
			return ChestService.OpenIce(player, floor, DailyRules.IceNoDuplicate(before.streak))
		end,
		pay = function(cents: number): boolean
			return payNow(player, cents)
		end,
		log = function(message: string)
			warn(`[DailyGift] {player.UserId} : {message}`)
		end,
	})
	for _, note in outcome.notes do
		stats[note] = (stats[note] or 0) + 1
	end
	local opened = outcome.gift
	if not outcome.ok or opened == nil then
		reply(player, { action = "DailyGiftOpen", ok = false, error = (outcome.error or "NotReady") :: any })
		return
	end
	-- Créateur, 2026-12-11 (option C) : 1er cadeau ouvert avant le carnet : la Fête attend l'achat du carnet.
	local notebookOwned = PadRules.EffectivePhase(data.onboarding) == "FreeBuild"
	if DailyRules.PartyWaitsForNotebook(opened, before.streak, notebookOwned) then
		opened = DailyRules.DeferPartyToNotebook(opened)
		print(`[DailyGift] {player.UserId} : Fête du 1er cadeau gardée pour l'achat du carnet`)
	end
	-- S3-21 : à partir d'ici le cadeau est consommé et écrit ; une erreur des boosts ou du décor ne doit jamais
	-- laisser le client sans réponse.
	local granted, result = pcall(giveRest, player, opened)
	if not granted then
		stats.RestError = (stats.RestError or 0) + 1
		warn(`[DailyGift] {player.UserId} : erreur après l'ouverture (boosts, décor) : {result}`)
	end
	local rest = if granted then result :: Refonte.DailyGiftResult else opened
	-- DEC-146 : coffres, boost gagné et chocolats, même si les boosts ou le décor ont échoué (chacun sous pcall).
	-- DEC-155 : puis les objets offerts (lagopède).
	local gift = giveItems(player, giveExtras(player, rest))
	-- Play du 2026-12-11 : un résumé par cadeau (ce qui a VRAIMENT été donné) et la réserve relue dans le profil.
	local chestsOff = if table.find(outcome.notes, "ChestsOff") then " (coffres éteints : coffres non donnés)" else ""
	print(`[DailyGift] {player.UserId} ouvre le {DailyRules.Summary(gift)}{chestsOff}`)
	print(`[DailyGift] {player.UserId} réserve après le cadeau : {reserveText(player)}`)
	reply(player, { action = "DailyGiftOpen", ok = true, gift = gift, cost = nil })
	DailyGiftService.GiftOpened:Fire(player, gift.giftNumber or 0)
end

-- DEC-147 : LegacyWear(object, choice) : skin porté parmi ceux possédés (forme vérifiée par Net :
-- LegacyRules.IsValidWearRequest ; possession et objet : LegacyRules.Choose). Rien ne s'achète, aucun argent.
local function onLegacyWear(player: Player, object: string, choice: string)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		reply(player, { action = "LegacyWear", ok = false, error = "NotLoaded" })
		return
	end
	local data = profile.Data
	local ok, refusal, legacy = LegacyRules.Choose(data.daily.legacy, object, choice)
	if not ok or legacy == nil then
		reply(player, { action = "LegacyWear", ok = false, error = (refusal or "Invalid") :: any })
		return
	end
	local daily = table.clone(data.daily)
	daily.legacy = legacy
	store(player, data, daily)
	reply(player, { action = "LegacyWear", ok = true })
end

-- Créateur, 2026-12-11 (option C) : achat du carnet (PadService, plaque « Notebook », une seule fois par profil). Si au
-- moins un cadeau a déjà été ouvert, la Fête du 1er cadeau (gardée à son ouverture) démarre maintenant, durée exacte
-- (Days[1].partySeconds) ; rien n'a pu démarrer (reste max, plafond du jour) : réserve, comme à l'ouverture. Renvoie les
-- secondes lancées (nil : aucune Fête due). Aucun argent (D11) : la Fête multiplie seulement ce que paient les clients.
function DailyGiftService.OnNotebookBought(player: Player): number?
	-- DEC-155 : le carnet ouvre un nouveau menu (Construire) : le 1er cadeau attend au moins MenuCalmSeconds.
	DailyGiftService.NoteNewMenu(player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return nil
	end
	local seconds = DailyRules.NotebookParty(profile.Data.daily.streak)
	if seconds == nil then
		return nil
	end
	local started = BoostService.StartTimed(player, "Party", seconds)
	local stored = 0
	if started <= 0 then
		stored = BoostService.Grant(player, "Party", 1)
		if stored <= 0 then
			warn(`[DailyGift] {player.UserId} : Fête du carnet perdue (réserve pleine, plafond du jour atteint)`)
		end
	end
	Net.FireClient(Network.Names.ProgressEvent, player, {
		kind = "NotebookParty",
		boost = "Party",
		count = started,
		points = if stored > 0 then 1 else 0,
	})
	print(`[DailyGift] {player.UserId} : Fête du 1er cadeau lancée à l'achat du carnet : {started} s sur {seconds}`)
	return started
end

-- DEC-155 : un nouveau menu vient d'apparaître (carnet, Collection) : le 1er cadeau attend MenuCalmSeconds de plus.
function DailyGiftService.NoteNewMenu(player: Player)
	moments[player] = GiftMomentRules.NoteMenu(moments[player] or GiftMomentRules.New(), os.clock())
end

local function onBalanceChanged(player: Player, _balance: number, delta: number, reason: string)
	local window = windows[player]
	if window and reason == "Customer" and delta > 0 then
		window.pending += delta
	end
	if delta < 0 then
		spent[player] = true -- DEC-155 : toute dépense interrompt l'attente d'argent
	end
end

-- DEC-155 : un client attend-il d'être encaissé par le joueur (file non vide, aucun employé au guichet) ?
local function customerWaiting(player: Player): boolean
	local view = VisitorService.GetCounterView(player)
	return view ~= nil and view.queue > 0 and view.staffCount <= 0
end

-- DEC-155 : un pas du moment du 1er cadeau (chaque seconde) pour un joueur dont ce cadeau est encore retenu.
local function stepMoment(player: Player)
	local profile = PlayerDataService.GetProfile(player)
	if profile == nil then
		return
	end
	local data = profile.Data :: any
	local daily: DailyData = data.daily
	local didSpend = spent[player] == true
	spent[player] = nil
	if not firstEver(daily) then
		return
	end
	-- Coffre de Marcel ouvert pendant la session : la Collection est un nouveau menu.
	local marcel = EarlyMomentRules.Has(data.onboarding.moments, "Chest")
	local seen = marcelSeen[player]
	marcelSeen[player] = marcel
	if marcel and seen == false then
		DailyGiftService.NoteNewMenu(player)
	end
	local state, fired = GiftMomentRules.Step(moments[player] or GiftMomentRules.New(), {
		now = os.clock(),
		notebookOwned = PadRules.EffectivePhase(data.onboarding) == "FreeBuild",
		spent = didSpend,
		customerWaiting = customerWaiting(player),
	})
	moments[player] = state
	if fired then
		print(`[DailyGift] {player.UserId} : moment du 1er cadeau (attente {math.floor(state.waited)} s) : prêt`)
		publish(player, daily)
		DailyGiftService.FirstGiftReady:Fire(player)
	elseif not state.ready then
		-- Test PS5 du 2026-12-12 : encore retenu, l'heure publiée ne doit jamais passer (sinon le client le croit prêt
		-- et le serveur refuse « NotReady ») : GiftMomentRules.HeldReadyAt.
		local refreshed = GiftMomentRules.HeldReadyAt(player:GetAttribute(PATTR.DailyReadyAt), os.time())
		if refreshed ~= nil then
			player:SetAttribute(PATTR.DailyReadyAt, refreshed)
		end
	end
end

-- Chaque seconde : la seconde écoulée entre dans la fenêtre (station ouverte, hors Fête) ; toutes les 30 s, le
-- revenu de référence est enregistré dans le profil.
local function tick(count: number)
	local size = math.max(60, EconomyProgression.Daily.RefWindowSeconds)
	for player, window in windows do
		-- COFFRES_V7 §20.4 (m4) : aucun facteur temporaire dans la référence. Les secondes sous un temporaire du GROUPE
		-- (Fête, Coup de feu, boost gagné, ×2 du pack « Pionnier ») ne comptent pas (règle « hors Fête » étendue) ; la
		-- recette sous affiche ou soir est divisée par leur facteur (CustomerSpend.Temporary, 1 drapeaux éteints).
		local counted = StationService.IsOpen(player) and BoostService.GetSpendMultiplier(player) <= 1
		if counted then
			local temporary = CustomerSpend.Temporary(player)
			local cents = if temporary > 1 then math.floor(window.pending / temporary) else window.pending
			table.insert(window.cents, cents)
			if #window.cents > size then
				table.remove(window.cents, 1)
			end
		end
		window.pending = 0
		local ok, err = pcall(stepMoment, player)
		if not ok then
			warn(`[DailyGift] moment du 1er cadeau ({player.UserId}) : {err}`)
		end
		if count % SAVE_EVERY == 0 then
			local total = 0
			for _, cents in window.cents do
				total += cents
			end
			local ref = DailyRules.RefFromWindow(total, #window.cents)
			local profile = PlayerDataService.GetProfile(player)
			if ref ~= nil and profile and ref ~= profile.Data.daily.refCentsPerMin then
				local daily = table.clone(profile.Data.daily)
				daily.refCentsPerMin = ref
				store(player, profile.Data, daily)
			end
		end
	end
end

-- ===== MET_Debug (Studio ET store de test seulement) =====

DailyGiftService.Help = table.freeze({
	"DailySet(série?, jour?, prêtDans?, joueur?) : Studio + store de test : cadeaux déjà ouverts (0..100000), prochain "
		.. "jour (1..7, DEC-146 : place la série sur ce jour de sa semaine), secondes avant « prêt » (0 = prêt maintenant, -1 = jamais ouvert) ; nil = inchangé (S3-29)",
	"Daily(joueur?) : état du cadeau du jour, prochain coffre de glace, héritage de Steve, anomalies d'ouverture",
})

function DailyGiftService.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	local function describe(player: Player): Reply
		local profile = PlayerDataService.GetProfile(player)
		local daily = if profile then profile.Data.daily else nil
		local ice = if daily then DailyRules.IceGift(daily.streak) else nil
		return {
			ok = true,
			daily = if daily then table.clone(daily) else nil,
			readyAt = if daily then readyAtFor(player, daily) else nil,
			now = os.time(),
			nextIce = ice,
			chestsOn = ChestService.IsOn(player),
			reserve = reserveText(player), -- DEC-146 : coffres par genre et chocolats dans le sac
			-- DEC-147 : héritage de Steve (possédés, portés).
			legacy = if daily then LegacyRules.Publish(daily.legacy) else nil,
			legacyWorn = if daily and daily.legacy then table.clone(daily.legacy.worn) else nil,
			-- DEC-155 : moment du 1er cadeau (attente continue, prêt, calme du menu).
			firstGiftMoment = if moments[player] then table.clone(moments[player]) else nil,
			anomalies = table.clone(stats),
		}
	end
	commands.DailySet = function(streak: unknown, nextDay: unknown, readyIn: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local profile = PlayerDataService.GetProfile(player)
		if not FeatureGate.OverridesAllowed() or profile == nil then
			return { ok = false, error = "Studio + store _DEV ou mémoire seulement, profil chargé" }
		end
		local daily = DailyOpenRules.DebugState(
			profile.Data.daily,
			streak,
			nextDay,
			readyIn,
			os.time(),
			EconomyProgression.Daily.CooldownSeconds,
			#EconomyProgression.Daily.Days
		)
		if daily == nil then
			return { ok = false, error = "série 0..100000, jour 1..7, prêtDans 0..cooldown ou -1" }
		end
		store(player, profile.Data, daily)
		print(
			`[DailyGift] MET_Debug DailySet {player.UserId} : série {daily.streak}, jour {daily.nextDay}, lastAt {daily.lastAt}`
		)
		return describe(player)
	end
	commands.Daily = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		return describe(player)
	end
end

function DailyGiftService.Init()
	payDailyGift = EconomyService.IssueDailyGiftPayer()
end

function DailyGiftService.Start()
	Net.OnServerEvent(Network.Names.DailyGiftOpen, RefonteRequests.Validators.DailyGiftOpen, onDailyGiftOpen)
	Net.OnServerEvent(Network.Names.LegacyWear, LegacyRules.IsValidWearRequest, onLegacyWear)
	EconomyService.BalanceChanged:Connect(onBalanceChanged)
	PlayerDataService.ProfileLoaded:Connect(function(player: Player, profile: PlayerDataService.Profile)
		windows[player] = { cents = {}, pending = 0 }
		migrate(player, profile.Data)
	end)
	for _, player in Players:GetPlayers() do
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			windows[player] = { cents = {}, pending = 0 }
			migrate(player, profile.Data)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		windows[player] = nil
		moments[player] = nil
		spent[player] = nil
		marcelSeen[player] = nil
	end)
	-- Fin de l'accueil : republie l'état (DEC-155 : le 1er cadeau attend toujours son moment, GiftMomentRules).
	WelcomeService.Ended:Connect(function(player: Player)
		local profile = PlayerDataService.GetProfile(player)
		if profile then
			publish(player, profile.Data.daily)
		end
	end)
	task.spawn(function()
		local count = 0
		while true do
			task.wait(1)
			count += 1
			local ok, err = pcall(tick, count)
			if not ok then
				warn(`[DailyGift] {err}`)
			end
		end
	end)
end

return DailyGiftService
