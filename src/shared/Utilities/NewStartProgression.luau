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

local EconomyNewStart = require(script.Parent.Parent.Config.EconomyNewStart)
local EconomyProgression = require(script.Parent.Parent.Config.EconomyProgression)
local NewStart = require(script.Parent.Parent.Config.NewStart)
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
	local config = table.clone(EconomyProgression) :: any
	config.Pads = table.freeze(pads)
	config.DisabledPads = table.freeze(disabled)
	return table.freeze(config) :: ProgressionConfig
end

local NEW_CONFIG: ProgressionConfig = build()

function NewStartProgression.Config(on: boolean): ProgressionConfig
	return if on then NEW_CONFIG else EconomyProgression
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
