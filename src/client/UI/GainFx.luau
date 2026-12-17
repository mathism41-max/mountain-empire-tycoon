--!strict
-- GainFx : à CHAQUE gain d'argent visible, le chiffre qui saute, un son et des pièces qui volent vers l'argent (règle n° 9 de l'audit des débuts de 20 jeux, décision du créateur du 2026-12-12). Propriétaire : ui-ux.
-- Spécification : docs/ui/HUD.md §15. Règles pures : UI/GainFxRules (testées par tests/unit/GainFx.spec.luau).
-- Monté par UI/RefonteHud (Init) ; les autres modules passent par RefonteHud (FlyCoin, CoinBurst, Explain,
-- SetTrickleOrigin), jamais directement.
-- Règles :
-- - Affichage seulement : le solde vient de l'attribut Cents posé par le serveur ; rien n'est envoyé, rien n'est décidé.
-- - Gros gain (encaisser, prime, cadeau, bilan de scène, gain inconnu assez gros) : volée de 3 à 6 pièces depuis la
--   source (comptoir, carte, personnage), arrivée = son (caisse, ou pièce si le geste a déjà joué la caisse), « +x € »
--   et rebond de la plaque à chaque pièce.
-- - Petits gains automatiques (part du client à son arrivée DEC-163, Léa, café, buvette) : regroupés ; au plus une
--   petite pièce toutes les 1,75 s, MUETTE, sans message ; le « +x € » cumulé du solde reste au plus toutes les 3 s.
-- - Source inconnue : fenêtre de 0,5 s (l'attribut Cents arrive souvent avant l'événement qui l'explique), puis
--   GainFxRules.Classify.
-- - « Réduire les mouvements » (UI/Motion.IsCalm) : aucune pièce ; teinte et chiffre au solde seulement.
-- - HUD caché (cinématique, réglage) : rien ; le bilan de fin de scène (Controllers/SceneEarningsController) s'en charge.
-- - Performance : réserve FIXE de 12 pièces (GainFxRules.MaxCoins) créées à la demande puis réutilisées (aucune
--   Instance par gain) ; vol par UI/Motion.FlyTo (une connexion Heartbeat par pièce en vol, coupée à l'arrivée) ;
--   aucune boucle permanente ; rien côté serveur.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local MoneyDisplay = require(Shared:WaitForChild("Config"):WaitForChild("MoneyDisplay"))

local Feedback = require(script.Parent:WaitForChild("Feedback"))
local GainFxRules = require(script.Parent:WaitForChild("GainFxRules"))
local Icons = require(script.Parent:WaitForChild("Icons"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local MultDisplayRules = require(script.Parent:WaitForChild("MultDisplayRules"))

export type Host = {
	root: () -> GuiObject?, -- cadre du HUD sous son UIScale (repère des pièces)
	scale: () -> number, -- échelle de ce cadre
	balance: () -> GuiObject?, -- plaque d'argent (cible, rebond, « +x € »)
	visible: () -> boolean, -- HUD affiché (faux pendant une cinématique)
}

export type BurstOptions = {
	register: boolean?, -- vrai : son de caisse à l'arrivée ; faux : son de pièce (le geste a déjà joué la caisse)
	counted: boolean?, -- faux : argent déjà dans le solde AVANT (hors ligne) : rien n'est retiré du cumul
	text: boolean?, -- faux : pas de « +x € » au solde (montant déjà écrit ailleurs)
	-- vrai : AUCUN son à l'arrivée (2026-12-17, boucle du début, ajout du Lead Luau à relire par ui-ux : le geste
	-- joue déjà son « pop » par client, Controllers/HandsOnController) ; le « +x € » et le rebond restent.
	silent: boolean?,
}

local TEXT_SECONDS = 3 -- « +x € » cumulé des gains sans pièce, au plus toutes les 3 s (relecture ui-ux constat 9)
local HINT_SECONDS = 2.5 -- un point de départ donné (comptoir de Léa, café) vaut pour la prochaine petite pièce
local SMALL_SIZE = 26
local SMALL_SECONDS = 0.45
local SMALL_ARC = 90
local COIN_Z = 30

local player = Players.LocalPlayer
local ATTR = ClientContract.PlayerAttributes

local GainFx = {}

local host: Host? = nil
local pool: { Frame } = {}
local busy: { [Frame]: boolean } = {}
local active = 0
local textPending, textExplained, textScheduled = 0, 0, false
local windowGain, windowExplained, windowScheduled = 0, 0, false
local trickleDebt, trickleScheduled = 0, false
local lastTrickleAt: number? = nil
local hint: Vector2? = nil
local hintAt = 0
local originProvider: (() -> Vector2?)? = nil

-- ===== Lecture =====

local function isVisible(): boolean
	local current = host
	if current == nil then
		return false
	end
	local ok, value = pcall(current.visible)
	return ok and value == true
end

local function mode(): GainFxRules.Mode
	return GainFxRules.Mode(isVisible(), Motion.IsCalm())
end

local function incomePerSecond(): number
	-- DEC-172 / DEC-173 (lot 5) : € par seconde AFFICHÉS (× MultFactor ; drapeau éteint : valeur inchangée).
	local value =
		MultDisplayRules.Scaled(player:GetAttribute(ATTR.IncomePerMinute), player:GetAttribute(ATTR.MultFactor))
	return if typeof(value) == "number" and value == value then value / 60 else 0
end

local function balanceGui(): GuiObject?
	local current = host
	return if current then current.balance() else nil
end

-- Point d'arrivée (pixels AbsolutePosition) : la pièce de laiton à gauche de la plaque d'argent.
local function balancePoint(): Vector2?
	local plate = balanceGui()
	if plate == nil then
		return nil
	end
	return plate.AbsolutePosition + Vector2.new(26, plate.AbsoluteSize.Y / 2)
end

-- Monde -> pixels AbsolutePosition (même repère que les cadres du HUD), nil hors de l'écran.
local function screenPoint(position: Vector3): Vector2?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local point, onScreen = camera:WorldToViewportPoint(position)
	if not onScreen then
		return nil
	end
	return Vector2.new(point.X, point.Y) - GuiService:GetGuiInset()
end

-- Départ par défaut : au-dessus de la tête du joueur (l'argent « vient à lui »), sinon le centre de l'écran.
local function characterPoint(): Vector2?
	local character = player.Character
	local head = if character then character:FindFirstChild("Head") else nil
	if head and head:IsA("BasePart") then
		return screenPoint(head.Position + Vector3.new(0, 1.5, 0))
	end
	return nil
end

local function centerPoint(): Vector2
	local camera = Workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	return Vector2.new(size.X / 2, size.Y * 0.45) - GuiService:GetGuiInset()
end

-- ===== Réserve de pièces (12 au plus, réutilisées) =====

local function acquire(size: number): Frame?
	local current = host
	local root = if current then current.root() else nil
	if root == nil then
		return nil
	end
	local chosen: Frame? = nil
	for _, coin in pool do
		if not busy[coin] then
			chosen = coin
			break
		end
	end
	if chosen == nil and #pool < GainFxRules.MaxCoins then
		local created = Icons.Make(root, "MoneyCoin", { -- DEC-076 : même billet vert que la plaque d'argent
			Name = "FlyingCoin",
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = COIN_Z,
			Visible = false,
		})
		table.insert(pool, created)
		-- HUD reconstruit : la pièce détruite quitte la réserve (sa place se libère, jamais une place perdue).
		created.Destroying:Connect(function()
			if busy[created] then
				busy[created] = nil
				active = math.max(0, active - 1)
			end
			local at = table.find(pool, created)
			if at then
				table.remove(pool, at)
			end
		end)
		chosen = created
	end
	if chosen == nil then
		return nil
	end
	local coin = chosen :: Frame
	if coin.Parent ~= root then
		coin.Parent = root
	end
	coin.Size = UDim2.fromOffset(size, size)
	coin.Visible = false
	busy[coin] = true
	active += 1
	return coin
end

local function release(coin: Frame)
	if busy[coin] then
		busy[coin] = nil
		active = math.max(0, active - 1)
	end
	coin.Visible = false
end

-- Vol d'une pièce déjà réservée de `from` vers le solde (pixels AbsolutePosition).
local function fly(coin: Frame, from: Vector2, arc: number, duration: number, onArrive: () -> ())
	local current = host
	local root = if current then current.root() else nil
	local target = balancePoint()
	if current == nil or root == nil or target == nil then
		release(coin)
		onArrive()
		return
	end
	local scale = math.max(current.scale(), 0.01)
	local origin = root.AbsolutePosition
	local start = Motion.ToLocal(from, origin, scale)
	coin.Position = UDim2.fromOffset(start.X, start.Y)
	coin.Visible = true
	Motion.FlyTo(coin, start, Motion.ToLocal(target, origin, scale), {
		duration = duration,
		arc = arc,
		onArrive = function()
			release(coin)
			onArrive()
		end,
	})
end

-- ===== Arrivées =====

local function landBig(amount: number, options: BurstOptions?)
	if not isVisible() then
		return
	end
	local register = options ~= nil and options.register == true
	local text = if options and options.text == false then nil else `+{Format.Money(math.floor(amount + 0.5))}`
	if options ~= nil and options.silent == true then
		Feedback.Play("CoinLandAuto", { gui = balanceGui(), text = text })
		return
	end
	Feedback.Play(if register then "CoinRegister" else "CoinLand", { gui = balanceGui(), text = text })
end

local function landSmall()
	if isVisible() then
		Feedback.Play("CoinLandAuto", { gui = balanceGui() }) -- rebond seulement : ni son, ni texte
	end
end

-- ===== « +x € » cumulé (gains sans pièce de gros gain) =====

local function flushText()
	textScheduled = false
	local rest = textPending - textExplained
	textPending, textExplained = 0, 0
	if rest >= 1 and isVisible() then
		Feedback.Play("CoinLandAuto", { gui = balanceGui(), text = `+{Format.Money(math.floor(rest + 0.5))}` })
	end
end

local function scheduleText()
	if not textScheduled then
		textScheduled = true
		task.delay(TEXT_SECONDS, flushText)
	end
end

-- ===== Petite pièce automatique (regroupée) =====

local tryTrickle: () -> ()

local function trickleOrigin(): Vector2?
	if hint and os.clock() - hintAt <= HINT_SECONDS then
		return hint
	end
	local provider = originProvider
	if provider then
		local ok, point = pcall(provider)
		if ok and typeof(point) == "Vector2" then
			return point
		end
	end
	return characterPoint()
end

tryTrickle = function()
	if trickleDebt < 1 then
		return
	end
	local now = os.clock()
	local wait = GainFxRules.TrickleWait(now, lastTrickleAt)
	if wait > 0 then
		if not trickleScheduled then
			trickleScheduled = true
			task.delay(wait, function()
				trickleScheduled = false
				tryTrickle()
			end)
		end
		return
	end
	trickleDebt = 0
	if mode() ~= "Full" or not GainFxRules.TrickleAllowed(active) then
		return -- mouvements réduits, HUD caché ou réserve occupée : le « +x € » cumulé suffit
	end
	local from = trickleOrigin()
	if from == nil then
		return
	end
	local coin = acquire(SMALL_SIZE)
	if coin == nil then
		return
	end
	lastTrickleAt = now
	hint = nil
	fly(coin, from, SMALL_ARC, SMALL_SECONDS, landSmall)
end

-- ===== Volée =====

-- Volée de pièces de `from` (pixels AbsolutePosition ; nil : au-dessus du joueur, sinon centre de l'écran) vers le
-- solde. `amount` en unités stockées.
function GainFx.Burst(from: Vector2?, amount: number, options: BurstOptions?)
	if typeof(amount) ~= "number" or amount ~= amount or amount < 1 or amount == math.huge then
		return
	end
	if options == nil or options.counted ~= false then
		GainFx.Explain(amount)
	end
	local current = mode()
	if current == "Off" then
		return
	end
	if current == "Calm" then
		landBig(amount, options) -- teinte et chiffre seulement
		return
	end
	local start = from or characterPoint() or centerPoint()
	local wanted = GainFxRules.BurstCount(amount, MoneyDisplay.UnitsPerEuro)
	local plan = GainFxRules.BurstPlan(GainFxRules.Take(wanted, active), (os.clock() * 7) % (math.pi * 2))
	local coins: { Frame } = {}
	for _, step in plan do
		local coin = acquire(step.size)
		if coin == nil then
			break
		end
		table.insert(coins, coin)
	end
	if #coins == 0 then
		landBig(amount, options) -- réserve pleine : l'effet se joue sans pièce
		return
	end
	for index, coin in coins do
		local step = plan[index]
		local function launch()
			fly(coin, start + step.offset, step.arc, step.duration, function()
				if index == 1 then
					landBig(amount, options)
				else
					landSmall()
				end
			end)
		end
		if step.delay > 0 then
			task.delay(step.delay, launch)
		else
			launch()
		end
	end
end

-- ===== Fenêtre de classement des gains sans source =====

local function closeWindow()
	windowScheduled = false
	local fresh = windowGain - windowExplained
	windowGain, windowExplained = 0, 0
	if mode() == "Off" then
		trickleDebt = 0 -- cinématique : rien n'est rattrapé à la sortie (bilan de fin de scène)
		return
	end
	local kind = GainFxRules.Classify(fresh, incomePerSecond(), MoneyDisplay.UnitsPerEuro)
	if kind == "Big" then
		-- Filet de sécurité (prime, quête, pourboire, médaille…) : volée depuis le joueur, son de caisse. Son « +x € »
		-- remplace le cumul.
		textExplained += fresh
		GainFx.Burst(nil, fresh, { register = true, counted = false })
	elseif kind == "Small" then
		trickleDebt += fresh
		tryTrickle()
	end
end

local function scheduleWindow()
	if not windowScheduled then
		windowScheduled = true
		task.delay(GainFxRules.SettleSeconds, closeWindow)
	end
end

-- ===== API =====

function GainFx.Init(newHost: Host)
	host = newHost
end

-- Hausse du solde vue par le HUD (attribut Cents ; jamais au chargement du profil).
function GainFx.OnBalanceGain(delta: number)
	if typeof(delta) ~= "number" or delta ~= delta or delta <= 0 or delta == math.huge then
		return
	end
	textPending += delta
	windowGain += delta
	scheduleText()
	scheduleWindow()
end

-- Gain déjà montré par une volée (guichet, cadeau, bilan) : il ne repart ni en petite pièce ni en « +x € ».
function GainFx.Explain(amount: number)
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	textExplained += amount
	windowExplained += amount
	scheduleText()
	scheduleWindow()
end

-- Point de départ de la prochaine petite pièce (comptoir de Léa, café qui vient de vendre), pixels AbsolutePosition.
function GainFx.TrickleFrom(from: Vector2?)
	if typeof(from) == "Vector2" then
		hint = from
		hintAt = os.clock()
	end
end

-- Départ par défaut des petites pièces quand aucun point n'a été donné (guichet à l'écran, sinon le joueur).
function GainFx.SetTrickleOrigin(provider: (() -> Vector2?)?)
	originProvider = provider
end

-- Pièces en vol (tests, mesures).
function GainFx.Active(): number
	return active
end

return GainFx
