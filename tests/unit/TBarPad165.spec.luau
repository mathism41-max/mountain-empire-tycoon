--!strict
-- TBarPad165.spec : DEC-165 / DEC-166 (créateur, 2026-12-12) : UNE SEULE plaque au sol pour le téléski de Steve, TBar1 « Perches rapprochées » (500 €, ligne Poles, LiftCapacity +25 %), juste après Welcome2, devant la gare aval ; ensuite plus aucune plaque autour du téléski (pastilles coupées du Réveil, menu Améliorer de la fiche). Ancien profil (Poles déjà à 1) : pas de plaque. Affichage « Téléski +25 % » (NewStartProgression.LiftGainPercent, Strings.Carnet.Income.LiftGain). Pas guides vers TBar1 payable (UI/GuideTargetRules). Propriétaire : lead-luau-developer.
-- Aucune valeur copiée : ordre, prix et effets relus dans la Config (Config/EconomyNewStart, Config/EconomyProgression,
-- Config/NewStart). Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) :
-- `stylua --check` et `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyNewStart = require(Shared.Config.EconomyNewStart)
local NewStartConfig = require(Shared.Config.NewStart)
local ValleyTemplate = require(Shared.Config.ValleyTemplate)
local World = require(Shared.Config.World)
local Refonte = require(Shared.Types.Refonte)
local ArchRules = require(Shared.Utilities.ArchRules)
local BuildGeometry = require(Shared.Utilities.BuildGeometry)
local NewStartLayout = require(Shared.Utilities.NewStartLayout)
local NewStartProgression = require(Shared.Utilities.NewStartProgression)
local PadPlaces = require(Shared.Utilities.PadPlaces)
local PadRules = require(Shared.Utilities.PadRules)
local UpgradeRules = require(Shared.Utilities.UpgradeRules)

local TestKit = require(script.Parent.TestKit)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

type PadSpec = Refonte.PadSpec

local PAD = "TBar1"
local S = World.StudsPerMeter
local LIFT_STATION_HALF = 12 / 2 / S -- m : socle de la gare aval (TrackModels.StationSizes.Bottom = 12 studs)

-- Drapeau forcé le temps de `body`, puis la dérogation précédente rendue même en cas d'échec (comme NewStart.spec).
local function with(on: boolean?, body: () -> ())
	local previous = NewStartLayout.GetTestOverride()
	NewStartLayout.SetTestOverride(on)
	local ok, err = pcall(body)
	NewStartLayout.SetTestOverride(previous)
	if not ok then
		error(err, 0)
	end
end

local function clientModule(name: string): any
	-- ServerStorage.ClientUI (test.project.json), sinon StarterPlayerScripts.Client.UI (place servi par default.project.json).
	local folder = ServerStorage:FindFirstChild("ClientUI")
	if folder == nil then
		local scripts = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		local client = if scripts then scripts:FindFirstChild("Client") else nil
		folder = if client then client:FindFirstChild("UI") else nil
	end
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[TBarPad165.spec] UI/{name} introuvable : test ignoré (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function isLiftStep(spec: PadSpec): boolean
	return spec.effect == "Step" and spec.target == "TBar"
end

local function onboarding(pads: { [string]: number }): any
	return { phase = "Awakening", pads = pads, servedByHand = 0 }
end

-- Plaques de la voie Chantier achetées AVANT TBar1 dans le parcours du nouveau début (OpenTBar compris), coupées exclues.
local function padsBeforeTBar1(cfg: any): { [string]: number }
	local pads: { [string]: number } = {}
	for _, spec in cfg.Pads do
		if spec.id == PAD then
			break
		end
		if spec.lane == "Work" and not PadRules.IsDisabled(spec, cfg) then
			pads[spec.id] = 1
		end
	end
	return pads
end

local function lineOf(cfg: any, spec: PadSpec): Refonte.UpgradeLineSpec?
	local target = UpgradeRules.Target("TBar", cfg)
	return if target and spec.line then UpgradeRules.Line(target, spec.line) else nil
end

return function(test: TestKit.TestFn)
	test("DEC-165 : TBar1 juste après Welcome2 dans la voie Chantier (ordre relu dans la Config)", function()
		local cfg = NewStartProgression.Config(true)
		local work: { string } = {}
		for _, spec in cfg.Pads do
			if spec.lane == "Work" and not PadRules.IsDisabled(spec, cfg) then
				table.insert(work, spec.id)
			end
		end
		local at = table.find(work, "Welcome2")
		True(at ~= nil, "Welcome2 dans le parcours")
		Equal(work[(at or 0) + 1], PAD, "TBar1 suit Welcome2")
		local order = table.find(EconomyNewStart.Order, PAD)
		Equal(
			order,
			(table.find(EconomyNewStart.Order, "Welcome2") or -1) + 1,
			"EconomyNewStart.Order : Welcome2 puis TBar1"
		)
	end)

	test("DEC-166 : une seule plaque du téléski (TBar1) ; toutes les autres pastilles coupées du Réveil", function()
		Equal(table.concat(NewStartConfig.LiftGroundPads, ","), PAD, "Config/NewStart.LiftGroundPads")
		local cfg = NewStartProgression.Config(true)
		local lifts = 0
		for _, spec in cfg.Pads do
			if isLiftStep(spec) then
				lifts += 1
				if spec.id == PAD then
					Equal(PadRules.IsDisabled(spec, cfg), false, "TBar1 au sol")
					True(NewStartProgression.IsLiftGroundPad(spec.id, true), "TBar1 : plaque au sol")
				else
					True(PadRules.IsDisabled(spec, cfg), `{spec.id} coupée (menu Améliorer)`)
					Equal(NewStartProgression.IsLiftGroundPad(spec.id, true), false, `{spec.id} : pas au sol`)
				end
			end
		end
		True(lifts >= 2, `pastilles du téléski trouvées : {lifts}`)
		Equal(NewStartProgression.IsLiftGroundPad(PAD, false), false, "drapeau éteint : règle d'aujourd'hui")
		Equal(NewStartProgression.IsLiftGroundPad(nil, true), false, "pas un identifiant")
		-- Drapeau éteint : la Config d'aujourd'hui, aucune pastille du téléski coupée par cette règle.
		local old = NewStartProgression.Config(false)
		for _, spec in old.Pads do
			if isLiftStep(spec) then
				Equal(PadRules.IsDisabled(spec, old), false, `{spec.id} : drapeau éteint, inchangée`)
			end
		end
	end)

	test("DEC-165 : TBar1 plaque au sol COURANTE après Welcome2 (pas une suggestion), chemin Step existant", function()
		local cfg = NewStartProgression.Config(true)
		local pads = padsBeforeTBar1(cfg)
		True(pads.Welcome2 ~= nil and pads.OpenTBar ~= nil, "Welcome2 et téléski accordé avant")
		local state = onboarding(pads)
		local work = PadRules.Visible(state, cfg).Work
		Equal(if work then work.id else nil, PAD, "voie Chantier : TBar1")
		Equal(ArchRules.IsHintPad(PAD, true), false, "pas une suggestion de l'arche (exception à DEC-141 point 1)")
		True(NewStartProgression.Placeable(PAD, pads, true), "plaque au sol permise (téléski accordé)")
		local shownAsPad = false
		for _, shown in PadRules.Shown(state, cfg) do
			if shown.spec.id == PAD then
				shownAsPad = not shown.preview
			end
		end
		True(shownAsPad, "posée comme plaque courante (PadService.publish)")
		local ok, refusal = PadRules.CanBuy(PAD, state, 0, cfg)
		True(ok, `achetable : {tostring(refusal)}`)
		-- Achat : PadService.applyEffect (Step) -> UpgradeService.BuyStep(id du téléski, ligne, prix), 1re pastille.
		local spec = NewStartProgression.Spec(PAD, true) :: PadSpec
		Equal(spec.effect, "Step", "effet Step")
		Equal(spec.target, "TBar", "cible : le téléski")
		Equal(spec.spot, "EmileTBar", "ligne du téléski de Steve")
		Equal(PadRules.Rank(spec, cfg), 1, "1re pastille de sa ligne")
		local line = lineOf(cfg, spec)
		True(line ~= nil, `ligne {tostring(spec.line)} dans Upgrades.TBar`)
		if line then
			Equal(line.effect, "LiftCapacity", "effet : débit du téléski")
			Equal(spec.price, line.steps[1], "prix de la plaque = 1re pastille de la ligne (Config)")
		end
	end)

	test("DEC-166 : après TBar1, plus aucune plaque du téléski jusqu'au carnet (tout le parcours)", function()
		local cfg = NewStartProgression.Config(true)
		local pads: { [string]: number } = {}
		local state = onboarding(pads)
		local seenTBar1 = false
		local steps = 0
		for _ = 1, 300 do
			for _, shown in PadRules.Shown(state, cfg) do
				if isLiftStep(shown.spec) then
					Equal(shown.spec.id, PAD, "seule plaque du téléski montrée (courante ou aperçu)")
					seenTBar1 = true
				end
			end
			local visible = PadRules.Visible(state, cfg)
			local nextPad = visible.Work or visible.Small
			if nextPad == nil then
				break
			end
			pads[nextPad.id] = 1
			steps += 1
		end
		True(seenTBar1, "TBar1 montrée")
		True(pads.Notebook ~= nil, `parcours mené jusqu'au carnet ({steps} achats)`)
		Nil(pads.TBar2, "TBar2 jamais une plaque")
	end)

	test("ancien profil : Poles déjà à 1 -> TBar1 marquée faite, jamais posée ; menu Améliorer ouvert", function()
		local cfg = NewStartProgression.Config(true)
		local pads = padsBeforeTBar1(cfg)
		local marked = PadRules.MarkDonePads(onboarding(pads), function(spec: PadSpec): number?
			if spec.effect ~= "Step" then
				return nil
			end
			return if spec.target == "TBar" and spec.line == "Poles" then 1 else 0
		end, 1, cfg)
		True(marked ~= nil and marked[PAD] ~= nil, "TBar1 inscrite gratuitement (syncDonePads)")
		local work = PadRules.Visible(onboarding(marked or pads), cfg).Work
		True(work == nil or work.id ~= PAD, "TBar1 n'est plus la plaque courante")
		-- Menu Améliorer du téléski pendant le Réveil (UI/UpgradePanel.AwakeningOffer).
		local spec = NewStartProgression.Spec(PAD, true) :: PadSpec
		local line = spec.line :: string
		True(NewStartProgression.LiftSheetOpen({ [line] = 1 }, true), "TBar1 faite : menu ouvert")
		True(NewStartProgression.LiftSheetOpen({ [line] = 4 }, true), "plus de pastilles : ouvert")
		Equal(NewStartProgression.LiftSheetOpen({}, true), false, "avant TBar1 : la plaque est la consigne")
		Equal(NewStartProgression.LiftSheetOpen(nil, true), false, "attribut absent : fermé")
		Equal(NewStartProgression.LiftSheetOpen({ Motor = 3 }, true), false, "autre ligne : fermé")
		Equal(NewStartProgression.LiftSheetOpen({ [line] = 1 }, false), false, "drapeau éteint : règle d'aujourd'hui")
	end)

	test(
		"place : devant la gare aval du téléski de Steve, hors de la gare, de la ligne, des allées et de la location",
		function()
			with(true, function()
				local bottom, top = NewStartLayout.LiftLine()
				True(bottom ~= nil and top ~= nil, "ligne fixe du nouveau début")
				local spec = NewStartProgression.Spec(PAD, true) :: PadSpec
				Nil(NewStartLayout.PadAt(PAD, spec.target), "aucune place forcée : règle de PadPlaces")
				local place = PadPlaces.Place(spec, { liftBottom = bottom })
				True(place ~= nil, "place trouvée")
				if place == nil or bottom == nil or top == nil then
					return
				end
				Equal(place.anchor, "TBar", "objet : le téléski")
				Equal(place.mode, "Front", "devant (pas sur l'objet)")
				local away = place.at - bottom
				True(away.Magnitude <= 10, `à {math.floor(away.Magnitude * 10) / 10} m de la gare aval (10 m au plus)`)
				local reach = LIFT_STATION_HALF + place.half
				True(math.abs(away.X) >= reach or math.abs(away.Y) >= reach, "hors du socle de la gare aval")
				True(
					BuildGeometry.DistanceToSegment(place.at, bottom, top) > place.half + 1,
					"hors de la ligne du téléski"
				)
				for _, alley in NewStartLayout.Alleys() do
					local gap = BuildGeometry.DistanceToSegment(place.at, alley.a, alley.b)
					True(gap > NewStartLayout.AlleyHalfWidth(alley.id) + place.half, `hors de l'allée {alley.id}`)
				end
				local rental = NewStartLayout.Emplacement(NewStartProgression.RentalSpot)
				True(rental ~= nil, "emplacement de la location")
				if rental then
					local size = rental.size / ValleyTemplate.SpotStudsPerMeter
					local gap = BuildGeometry.DistanceToRect(
						place.at,
						Vector2.new(rental.x, rental.z),
						size,
						BuildGeometry.YawOf(rental.rot)
					)
					True(gap > place.half * math.sqrt(2), "hors de l'emplacement de la location")
				end
			end)
		end
	)

	test("affichage : « Téléski +25 % » au lieu d'un gain en €/s (valeur de la Config)", function()
		local cfg = NewStartProgression.Config(true)
		local spec = NewStartProgression.Spec(PAD, true) :: PadSpec
		local line = lineOf(cfg, spec)
		True(line ~= nil, "ligne de TBar1")
		local expected = if line then line.perStep[1] * 100 else -1
		Near(NewStartProgression.LiftGainPercent(PAD, true), expected, 1e-6, "gain de débit de la 1re pastille")
		Equal(NewStartProgression.LiftGainPercent(PAD, false), 0, "drapeau éteint : rien")
		Equal(NewStartProgression.LiftGainPercent("Welcome1", true), 0, "arche : pas un gain de débit")
		Equal(NewStartProgression.LiftGainPercent("NoSuchPad", true), 0, "plaque inconnue")
		local income = (EconomyNewStart :: any).PadIncomePerSecond
		Nil(
			if typeof(income) == "table" then income[PAD] else nil,
			"aucun €/s pour TBar1 (le téléski n'encaisse rien)"
		)
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local pct = NewStartProgression.LiftGainPercent(PAD, true)
		local shown = if pct % 1 == 0 then string.format("%d", pct) else tostring(pct)
		local text = Strings.Fill(Strings.Carnet.Income.LiftGain, { pct = shown })
		True(string.find(text, "Téléski", 1, true) ~= nil, `texte : {text}`)
		True(string.find(text, `+{shown} %`, 1, true) ~= nil, `pourcentage : {text}`)
	end)

	test("pas guides : l'arche achetée, TBar1 payable devient la cible", function()
		local Target = clientModule("GuideTargetRules")
		if Target == nil then
			return
		end
		local arch = Target.Key("Arch", "Welcome2")
		local pad = Target.Key("Pad", PAD)
		local after = Target.Step({ key = arch, invalidSince = nil }, {
			now = 10,
			payable = { pad },
			counter = nil,
			marcelCounter = false,
			gone = { [arch] = true },
			grace = Target.Grace,
		})
		Equal(after.key, pad, "pas vers TBar1")
		local fresh = Target.Step({ key = nil, invalidSince = nil }, {
			now = 10,
			payable = { pad },
			counter = nil,
			marcelCounter = false,
			gone = {},
			grace = Target.Grace,
		})
		Equal(fresh.key, pad, "sans cible : TBar1")
	end)
end
