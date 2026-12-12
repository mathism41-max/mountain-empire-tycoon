--!strict
-- NewStartProgression : parcours des plaques du nouveau début (lot 4, NOUVEAU_DEBUT_ECONOMIE §5, plan précis §4) : ordre conseillé de Config/EconomyNewStart.Order (mêmes identifiants, mêmes prix), téléski ACCORDÉ par la fin de la cinématique (OpenTBar, jamais une plaque au sol), location sur Rental_N, buvette de la place (plaque « Buvette », prix de EconomyNewStart.PadPrices.MulledWineStand), prix de pose du nouveau départ (DEC-162 : tout PadPrices), garage et dameuse hors du début. Propriétaire : lead-luau-developer.
--
-- RÈGLE ABSOLUE : drapeau éteint (`on` faux), Config(on) rend EXACTEMENT Config/EconomyProgression (même table) :
-- rien ne change pour le joueur ni pour les profils existants. Module PUR : `on` est passé par l'appelant
-- (Utilities/NewStartLayout.IsOn()) ; testé par tests/unit/NewStart.spec.
-- Config/EconomyNewStart et Config/EconomyProgression appartiennent au game-economy-designer : LECTURE SEULE ici.
--
-- Identifiants SAUVEGARDÉS (onboarding.pads) : ceux de EconomyProgression.Pads, plus « Buvette » (nouveau bouton,
-- même ensemble, aucune nouvelle clé) ; ne jamais renommer. Le rang d'une pastille sur sa ligne (PadRules.Rank) ne
-- change pas : l'ordre relatif des plaques d'une même ligne est celui d'EconomyProgression (vérifié par la spec).
--
-- API :
--   NewStartProgression.Config(on): ProgressionConfig      -- à passer à PadRules (Visible, Shown, CanBuy, Rank…)
--   NewStartProgression.Spec(id, on): PadSpec?             -- fiche d'un bouton (client : nom, prix)
--   NewStartProgression.IsGrantPad(id, on): boolean        -- OpenTBar : accordé, jamais acheté ni posé au sol
--   NewStartProgression.Placeable(id, pads, on): boolean   -- plaque au sol permise (avant le téléski : BeforeLift)
--   NewStartProgression.LiftGrantDue(input): boolean       -- accorder OpenTBar maintenant ?
--   NewStartProgression.BoltPending(input): boolean        -- DEC-145 : réparation du téléski proposée (après le café)
--   NewStartProgression.FallbackDue(input): boolean        -- accord sans accusé (session précédente ; secours coupé)
--   NewStartProgression.LiftGainPercent(id, on): number    -- DEC-165 : « Téléski +25 % » d'une plaque de débit (0 sinon)
--   NewStartProgression.IsLiftGroundPad(id, on): boolean   -- DEC-166 : seule plaque au sol du téléski (TBar1)
--   NewStartProgression.LiftSheetOpen(lines, on): boolean  -- DEC-166 : menu Améliorer du téléski ouvert pendant le Réveil
--   NewStartProgression.TailPads: { string }               -- DEC-166 : plaques de l'ordre après le carnet (2e guichet)
--   NewStartProgression.IsTailPad(id, on): boolean
--   NewStartProgression.TailPad(onboarding, on): PadSpec?  -- plaque d'après le carnet à poser (Réveil fini)
--   NewStartProgression.CanBuy(id, onboarding, stars, on)  -- PadRules.CanBuy + plaque d'après le carnet

local EconomyNewStart = require(script.Parent.Parent.Config.EconomyNewStart)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local NewStart = require(script.Parent.Parent.Config.NewStart)
local PadRules = require(script.Parent.PadRules)
local Refonte = require(script.Parent.Parent.Types.Refonte)

type ProgressionConfig = EconomyProgression.ProgressionConfig
type PadSpec = Refonte.PadSpec

local NewStartProgression = {}

NewStartProgression.GrantPad = "OpenTBar"
NewStartProgression.BuvettePad = "Buvette" -- identifiant SAUVEGARDÉ (onboarding.pads)
NewStartProgression.BuvetteKind = "MulledWineStand"
NewStartProgression.BuvetteSpot = (function(): string
	-- Emplacement ajouté qui porte le modèle de la buvette (Config/NewStart.SpotModels : Shop_N).
	for id, model in NewStart.SpotModels do
		if model.kind == NewStartProgression.BuvetteKind then
			return id
		end
	end
	error("[NewStartProgression] Config/NewStart.SpotModels : aucun emplacement pour la buvette")
end)()
NewStartProgression.RentalSpot = NewStart.Layout.rentalSpot -- Rental_N
-- Sans accusé du client (cinématique de 44 s, chargement compris), le téléski est accordé ce délai après l'ordre
-- (même marge que la fin de l'accueil sans accusé, WelcomeRules.AckGraceSeconds).
NewStartProgression.GrantFallbackSeconds = 90
-- DEC-145 (2026-12-11) : secours de 90 s DÉSACTIVÉ (gardé) : le téléski n'est accordé qu'à la fin de la cinématique
-- (accusé du client : finie, passée ou désactivée), au repli « cinématiques désactivées » du serveur, ou au chargement
-- suivant si « L'héritage » a été vue dans une session précédente.
NewStartProgression.GrantFallbackEnabled = false
-- Plaque après laquelle la réparation du téléski est proposée (dernière plaque d'avant le téléski : le café).
NewStartProgression.BoltAfterPad = "CafeCrepes"

local OLD_RENTAL_SPOT = "Rental_A"
local HOLD_ABOVE = 5_000 -- même règle que la Config : maintien de 0,5 s au-delà de 5 000 € (DEC-126 : euros entiers)

local BEFORE_LIFT: { [string]: boolean } = {}
for _, id in EconomyNewStart.BeforeLift do
	BEFORE_LIFT[id] = true
end
table.freeze(BEFORE_LIFT)

-- DEC-162 (NOUVEAU_DEBUT_ECONOMIE §12.3, §12.6 point 3) : prix de pose du nouveau départ, par identifiant de plaque
-- (Config/EconomyNewStart.PadPrices ; la clé MulledWineStand vaut pour la plaque « Buvette », lue par buvetteSpec).
-- Prix absent, pas un entier positif fini : prix de la Config. Maintien recalculé : 0,5 s au-delà de HOLD_ABOVE.
local function newStartPrice(id: string): number?
	local price = (EconomyNewStart.PadPrices :: any)[id]
	if typeof(price) ~= "number" or price ~= price or price <= 0 or price == math.huge or price % 1 ~= 0 then
		return nil
	end
	return price
end

-- Plaque « Buvette » : genre MulledWineStand posé sur Shop_N au prix du nouveau départ (DEC-143 point 1).
local function buvetteSpec(): PadSpec
	local price = newStartPrice(NewStartProgression.BuvetteKind) or EconomyNewStart.PadPrices.MulledWineStand
	return table.freeze({
		id = NewStartProgression.BuvettePad,
		lane = "Work",
		price = price,
		effect = "Build",
		target = NewStartProgression.BuvetteKind,
		spot = NewStartProgression.BuvetteSpot,
		holdSeconds = if price > HOLD_ABOVE then 0.5 else 0,
	} :: any) :: PadSpec
end

-- Location et ses pastilles : emplacement Rental_N au lieu de Rental_A (fermé à la pose quand le drapeau est allumé) ;
-- DEC-162 : prix de PadPrices et maintien recalculé.
local function moved(spec: PadSpec): PadSpec
	local price = newStartPrice(spec.id)
	local respot = spec.spot == OLD_RENTAL_SPOT
	if not respot and (price == nil or price == spec.price) then
		return spec
	end
	local copy = table.clone(spec) :: any
	if respot then
		copy.spot = NewStartProgression.RentalSpot
	end
	if price ~= nil then
		copy.price = price
		copy.holdSeconds = if price > HOLD_ABOVE then 0.5 else 0
	end
	return table.freeze(copy) :: PadSpec
end

-- DEC-166 : pastilles du téléski (Step, cible TBar) ; seules celles de NewStart.LiftGroundPads restent au sol.
local LIFT_GROUND: { [string]: boolean } = {}
for _, id in NewStart.LiftGroundPads do
	LIFT_GROUND[id] = true
end
table.freeze(LIFT_GROUND)

local function isLiftStep(spec: PadSpec): boolean
	return spec.effect == "Step" and spec.target == "TBar"
end

local function build(): ProgressionConfig
	local byId: { [string]: PadSpec } = {}
	for _, spec in EconomyProgression.Pads do
		byId[spec.id] = spec
	end
	local pads: { PadSpec } = {}
	local placed: { [string]: boolean } = {}
	local function add(spec: PadSpec?)
		if spec ~= nil and not placed[spec.id] then
			placed[spec.id] = true
			table.insert(pads, moved(spec))
		end
	end
	for _, id in EconomyNewStart.Order do
		add(if id == NewStartProgression.BuvettePad then buvetteSpec() else byId[id])
		-- Téléski accordé juste après la dernière plaque d'avant le téléski (le café) : tant qu'il ne l'est pas, c'est
		-- la plaque « courante » de la voie (aucune plaque au sol : PadService), donc rien d'autre ne s'ouvre.
		if id == EconomyNewStart.BeforeLift[#EconomyNewStart.BeforeLift] then
			add(byId[NewStartProgression.GrantPad])
		end
	end
	add(byId[NewStartProgression.GrantPad])
	for _, id in EconomyNewStart.AfterNotebook do
		add(byId[id])
	end
	for _, spec in EconomyProgression.Pads do
		add(spec) -- petits plus (déjà coupés) et tout bouton absent de l'ordre : à la fin, ordre d'origine
	end
	local disabled: { [string]: boolean } = table.clone(EconomyProgression.DisabledPads or {})
	for _, id in EconomyNewStart.AfterNotebook do
		disabled[id] = true -- garage et dameuse : par le menu après le carnet (plan précis §1 point 13)
	end
	-- DEC-166 : une seule plaque au sol pour le téléski (NewStart.LiftGroundPads) ; ses autres pastilles sont coupées
	-- du Réveil, qu'elles soient dans l'ordre ou non (menu Améliorer de la fiche : UpgradeService.BuyStep).
	for _, spec in pads do
		if isLiftStep(spec) and not LIFT_GROUND[spec.id] then
			disabled[spec.id] = true
		end
	end
	local config = table.clone(EconomyProgression) :: any
	config.Pads = table.freeze(pads)
	config.DisabledPads = table.freeze(disabled)
	return table.freeze(config) :: ProgressionConfig
end

local NEW_CONFIG: ProgressionConfig = build()

-- DEC-166 (Play du 2026-12-12) : plaques de EconomyNewStart.Order placées APRÈS le carnet (2e guichet). L'achat du
-- carnet passe la phase à "FreeBuild" (PadService), ce qui coupait toutes les plaques du Réveil (PadRules.IsActive) :
-- elles restent posées et achetables, une à la fois dans l'ordre, après le carnet. Les autres plaques d'après le carnet
-- (AfterNotebook, coupées, hors de l'ordre) ne changent pas.
local TAIL: { string } = {}
do
	local byId: { [string]: PadSpec } = {}
	for _, spec in NEW_CONFIG.Pads do
		byId[spec.id] = spec
	end
	local afterNotebook = false
	for _, id in EconomyNewStart.Order do
		local spec = byId[id]
		if afterNotebook and spec ~= nil and not PadRules.IsDisabled(spec, NEW_CONFIG) then
			table.insert(TAIL, id)
		elseif spec ~= nil and spec.effect == "Notebook" then
			afterNotebook = true
		end
	end
end
table.freeze(TAIL)
NewStartProgression.TailPads = TAIL

local NOTEBOOK_ID: string? = nil
for _, spec in NEW_CONFIG.Pads do
	if spec.effect == "Notebook" then
		NOTEBOOK_ID = spec.id
		break
	end
end

function NewStartProgression.Config(on: boolean): ProgressionConfig
	return if on then NEW_CONFIG else EconomyProgression
end

-- Plaque de l'ordre placée après le carnet (DEC-166) ? Faux drapeau éteint.
function NewStartProgression.IsTailPad(id: unknown, on: boolean): boolean
	return on and typeof(id) == "string" and table.find(TAIL, id) ~= nil
end

-- Plaque d'après le carnet à poser maintenant : drapeau allumé, Réveil FINI (PadRules.IsActive faux), carnet acheté ;
-- la première plaque de TailPads non achetée. nil sinon (pendant le Réveil, PadRules.Shown la pose déjà).
function NewStartProgression.TailPad(onboarding: Refonte.OnboardingData, on: boolean): PadSpec?
	if not on or NOTEBOOK_ID == nil or PadRules.IsActive(onboarding, NEW_CONFIG) then
		return nil
	end
	if onboarding.pads[NOTEBOOK_ID :: string] == nil then
		return nil
	end
	for _, id in TAIL do
		if onboarding.pads[id] == nil then
			return PadRules.Spec(id, NEW_CONFIG)
		end
	end
	return nil
end

-- Achat d'une plaque : PadRules.CanBuy, plus la plaque d'après le carnet (refus "Phase" levé pour elle seule ;
-- "Locked" si sa condition n'est pas remplie, ou si ce n'est pas la prochaine de TailPads).
function NewStartProgression.CanBuy(
	id: string,
	onboarding: Refonte.OnboardingData,
	stars: number,
	on: boolean
): (boolean, string?, PadSpec?)
	local config = NewStartProgression.Config(on)
	local ok, refusal, spec = PadRules.CanBuy(id, onboarding, stars, config)
	if ok or refusal ~= "Phase" or not NewStartProgression.IsTailPad(id, on) then
		return ok, refusal, spec
	end
	local tailSpec = PadRules.Spec(id, config)
	if onboarding.pads[id] ~= nil then
		return false, "Owned", tailSpec
	end
	local tail = NewStartProgression.TailPad(onboarding, on)
	if tail == nil then
		return false, "Phase", tailSpec
	end
	if tail.id ~= id or PadRules.Condition(tail, onboarding, stars) ~= "" then
		return false, "Locked", tailSpec
	end
	return true, nil, tail
end

function NewStartProgression.Spec(id: unknown, on: boolean): PadSpec?
	if typeof(id) ~= "string" then
		return nil
	end
	for _, spec in NewStartProgression.Config(on).Pads do
		if spec.id == id then
			return spec
		end
	end
	return nil
end

function NewStartProgression.IsGrantPad(id: unknown, on: boolean): boolean
	return on and id == NewStartProgression.GrantPad
end

-- Plaque au sol (ou aperçu) permise ? Drapeau éteint : toujours. Allumé : jamais OpenTBar ; avant le téléski, seulement
-- les plaques de EconomyNewStart.BeforeLift (piste, arche, café : « seules ces plaques existent »).
function NewStartProgression.Placeable(id: string, pads: { [string]: any }, on: boolean): boolean
	if not on then
		return true
	end
	if id == NewStartProgression.GrantPad then
		return false
	end
	return pads[NewStartProgression.GrantPad] ~= nil or BEFORE_LIFT[id] == true
end

-- Accorder le téléski (OpenTBar, 0 €) ? Nouveau début allumé, Réveil en cours, pas encore accordé, « L'héritage » vue,
-- et la cinématique finie : accusé du client (fin, passée, désactivée) OU `fallbackDue` (délai serveur dépassé, ou
-- vue lors d'une session précédente : départ pendant la cinématique).
export type LiftGrantInput = {
	on: boolean,
	awakening: boolean,
	granted: boolean, -- onboarding.pads.OpenTBar présent
	heritageSeen: boolean,
	acked: boolean, -- accusé « Heritage » reçu pendant cette session
	fallbackDue: boolean,
}

function NewStartProgression.LiftGrantDue(input: LiftGrantInput): boolean
	if not input.on or not input.awakening or input.granted or not input.heritageSeen then
		return false
	end
	return input.acked or input.fallbackDue
end

-- Accord sans accusé du client ? « L'héritage » DÉJÀ vue AU CHARGEMENT du profil (`seenAtLoad` : vue lors d'une
-- session précédente, départ pendant la cinématique), ou, si GrantFallbackEnabled (coupé par DEC-145),
-- GrantFallbackSeconds après l'ordre. `cineAt`, `now` : même horloge (os.clock du serveur).
-- Play du 2026-12-11 (bug) : la réparation écrit « Heritage » vu AVANT l'ordre de la cinématique ; lire l'état
-- COURANT (« vue, ordre pas encore parti ») accordait le téléski 0,3 s après le boulon, avant la cinématique. Seul
-- l'état relevé au chargement compte : dans la session de la réparation, seuls l'accusé de fin du client et le repli
-- « cinématiques désactivées » accordent le téléski.
export type FallbackInput = { seenAtLoad: boolean, fired: boolean, cineAt: number?, now: number }

function NewStartProgression.FallbackDue(input: FallbackInput): boolean
	local cineAt = input.cineAt
	if cineAt == nil then
		return input.seenAtLoad and not input.fired
	end
	return NewStartProgression.GrantFallbackEnabled and input.now - cineAt >= NewStartProgression.GrantFallbackSeconds
end

-- DEC-165 (test PS5 du créateur, 2026-12-12 midi ; NOUVEAU_DEBUT_ECONOMIE §13.9) : la 1re amélioration du téléski (TBar1,
-- « Perches rapprochées ») est une PLAQUE AU SOL juste après Welcome2, devant la gare aval (Utilities/PadPlaces, objet
-- « TBar », mode Front ; exception à DEC-141 point 1, qui ne vaut que pour l'arche). Le téléski n'ajoute aucune recette
-- (les clients paient au guichet, D11) : au lieu d'un « +X €/s », la plaque montre le gain de DÉBIT de sa pastille,
-- « Téléski +25 % » (UI/PadGuide). Valeur lue dans la Config (Upgrades.TBar, ligne de la plaque, effet LiftCapacity,
-- perStep au rang de la plaque sur sa ligne : PadRules.Rank), jamais copiée. 0 : drapeau éteint, plaque inconnue,
-- pas une pastille de débit du téléski (TBar2 « Motor », arche, bâtiments…), valeur abîmée.
function NewStartProgression.LiftGainPercent(id: unknown, on: boolean): number
	if not on then
		return 0
	end
	local spec = NewStartProgression.Spec(id, on)
	if spec == nil or spec.effect ~= "Step" or spec.target ~= "TBar" or spec.line == nil then
		return 0
	end
	local config = NewStartProgression.Config(on)
	local target = config.Upgrades.TBar
	if target == nil then
		return 0
	end
	local line: Refonte.UpgradeLineSpec? = nil
	for _, candidate in target.lines do
		if candidate.id == spec.line then
			line = candidate
		end
	end
	local rank = PadRules.Rank(spec, config)
	if line == nil or line.effect ~= "LiftCapacity" or rank == nil then
		return 0
	end
	local value = line.perStep[rank]
	if typeof(value) ~= "number" or value ~= value or value <= 0 or value > 10 then
		return 0
	end
	return math.round(value * 1000) / 10 -- 0,25 -> 25 ; 0,025 -> 2,5
end

-- DEC-166 : plaque au sol du téléski (TBar1) ? Faux drapeau éteint (toutes les plaques d'aujourd'hui restent).
function NewStartProgression.IsLiftGroundPad(id: unknown, on: boolean): boolean
	return on and typeof(id) == "string" and LIFT_GROUND[id] == true
end

-- DEC-166 : menu Améliorer du téléski proposé PENDANT le Réveil (UI/UpgradePanel ; sinon seule l'arche suggérée l'est) ?
-- Oui dès que chaque plaque au sol du téléski est faite : pastilles de sa ligne >= son rang (`lines` : attribut Steps du
-- téléski lu par le client, « Poles=1 » ; un ancien profil qui a déjà Poles 1 l'a donc tout de suite). Avant TBar1, non :
-- la plaque au sol est la seule consigne. Drapeau éteint : faux (règle d'aujourd'hui inchangée). Affichage seulement :
-- le serveur revérifie tout achat (StepBuy).
function NewStartProgression.LiftSheetOpen(lines: { [string]: number }?, on: boolean): boolean
	if not on then
		return false
	end
	local config = NewStartProgression.Config(on)
	for _, id in NewStart.LiftGroundPads do
		local spec = NewStartProgression.Spec(id, on)
		local rank = if spec then PadRules.Rank(spec, config) else nil
		if spec == nil or spec.line == nil or rank == nil then
			continue -- plaque inconnue de la Config : ne bloque pas le menu
		end
		local have = if lines then lines[spec.line :: string] else nil
		if typeof(have) ~= "number" or have < rank then
			return false
		end
	end
	return true
end

-- DEC-145 : réparation jouée du téléski de Steve proposée (grand bouton R2 / F à la gare aval de la ligne fixe) ?
-- Nouveau début allumé, Réveil en cours, café acheté, téléski pas encore accordé, « L'héritage » pas encore vue.
export type BoltInput = {
	on: boolean,
	awakening: boolean,
	pads: { [string]: any }?, -- onboarding.pads
	heritageSeen: boolean,
}

function NewStartProgression.BoltPending(input: BoltInput): boolean
	local pads = input.pads
	if not input.on or not input.awakening or input.heritageSeen or typeof(pads) ~= "table" then
		return false
	end
	return pads[NewStartProgression.BoltAfterPad] ~= nil and pads[NewStartProgression.GrantPad] == nil
end

return table.freeze(NewStartProgression)
