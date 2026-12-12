--!strict
-- PlayTest1212Midi.spec : correctifs du test PS5 du créateur (2026-12-12, midi). 1. Avertissement des flashs lisible (UI/BootRules.WarningStep, WarningAcceptsInput, WarningTimerFill ; UI/BootConfig). 2. Pas guides sans « V » : cible payable ou guichet, gardée tant qu'elle reste valide (UI/GuideTargetRules) ; tracé tout droit (UI/PadGuide.trailPath -> Utilities/GuideTrailRules.Stations sur 2 points). 3. Zone d'encaissement élargie, côté joueur (UI/ServeZoneRules). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-12, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GuideTrailRules = require(Shared.Utilities.GuideTrailRules)
local GuideUi = require(Shared.Config.GuideUi)

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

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
		warn(
			`[PlayTest1212Midi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`
		)
		return nil
	end
	return (require :: any)(found)
end

return function(test: TestKit.TestFn)
	local Boot = clientModule("BootRules")
	local Config = clientModule("BootConfig")
	local Target = clientModule("GuideTargetRules")
	local Zone = clientModule("ServeZoneRules")
	if Boot == nil or Config == nil or Target == nil or Zone == nil then
		return
	end

	-- ===== 1. Avertissement des flashs =====

	test("avertissement : une image gelée par le chargement ne mange pas le temps de lecture", function()
		local step = Config.WarningMaxFrameStep
		-- Cas du créateur : 2,6 s sans rendu (la carte se charge), puis quelques images : il n'a presque rien vu.
		local visible = Boot.WarningStep(0, 2.6, step)
		for _ = 1, 20 do
			visible = Boot.WarningStep(visible, 1 / 60, step)
		end
		True(visible < 1, "2,6 s gelées + 20 images = moins d'une seconde VUE")
		True(not Boot.WarningAutoContinue(visible, false, Config.WarningSeconds), "l'avertissement reste")
		-- 3 s d'images rendues à 30 images par seconde : il part tout seul.
		visible = 0
		for _ = 1, 91 do
			visible = Boot.WarningStep(visible, 1 / 30, step)
		end
		True(Boot.WarningAutoContinue(visible, false, Config.WarningSeconds), "3 s vues : la suite")
	end)

	test("avertissement : temps invalides sans effet", function()
		Equal(Boot.WarningStep(1, 0 / 0, 0.1), 1, "NaN : rien")
		Equal(Boot.WarningStep(1, -5, 0.1), 1, "temps négatif : rien")
		Equal(Boot.WarningStep(1, math.huge, 0.1), 1, "infini : rien")
		Equal(Boot.WarningStep(0 / 0, 0.05, 0.1), 0.05, "départ NaN : repart de 0")
	end)

	test("avertissement : garde de lecture et minuteur", function()
		True(not Boot.WarningAcceptsInput(0, Config.WarningInputGuard), "pression immédiate ignorée")
		True(
			Boot.WarningAcceptsInput(Config.WarningInputGuard, Config.WarningInputGuard),
			"après la garde : acceptée"
		)
		True(Config.WarningInputGuard < Config.WarningSeconds, "la garde est plus courte que la lecture")
		True(Config.WarningInputGuard >= 0.5, "au moins une demi-seconde de lecture garantie")
		Equal(Boot.WarningTimerFill(0, 3), 1, "minuteur plein au départ")
		Near(Boot.WarningTimerFill(1.5, 3), 0.5, 1e-6, "à moitié")
		Equal(Boot.WarningTimerFill(9, 3), 0, "vide à la fin")
		Equal(Boot.WarningTimerFill(1, 0), 0, "durée nulle : vide")
	end)

	test("avertissement : réglages (au moins 3 s, fondus, image plafonnée)", function()
		True(Config.WarningSeconds >= 3, "au moins 3 s de lecture (demande du créateur)")
		True(Config.WarningMaxFrameStep > 0 and Config.WarningMaxFrameStep <= 0.1, "une image compte au plus 0,1 s")
		True(Config.WarningFadeIn > 0 and Config.WarningFadeIn <= 0.6, "fondu d'entrée court")
		True(Config.WarningFadeOut > 0 and Config.WarningFadeOut <= 0.6, "fondu de sortie court")
	end)

	-- ===== 2. Pas guides : cible =====

	local function input(payable: { string }, counter: string?, now: number, extra: { [string]: any }?): any
		local out: { [string]: any } = {
			now = now,
			payable = payable,
			counter = counter,
			marcelCounter = false,
			gone = {},
			grace = Target.Grace,
		}
		if extra then
			for key, value in extra do
				out[key] = value
			end
		end
		return out
	end

	local CABIN = Target.Key("Pad", "Cabin")
	local TICKET = Target.Key("Pad", "Ticket")
	local COUNTER = Target.Key("Counter", "Tickets")

	test("pas : jamais vers une plaque trop chère (cas du téléski)", function()
		-- Rien de payable, personne au guichet : aucun pas (avant : pas pâles vers le téléski trop cher).
		local state = Target.Step({ key = nil }, input({}, nil, 0))
		Nil(state.key, "rien d'utile ni de payable : pas de pas")
		-- Un client arrive : le guichet, tout de suite (plus d'attente de 10 s derrière une plaque trop chère).
		state = Target.Step(state, input({}, COUNTER, 1))
		Equal(state.key, COUNTER, "guichet à servir")
	end)

	test("pas : le guichet reste la cible sur le tapis et entre deux clients (pas d'aller-retour)", function()
		local state = Target.Step({ key = nil }, input({}, COUNTER, 0))
		Equal(state.key, COUNTER)
		-- Client servi, le suivant arrive dans la seconde : la cible ne bouge pas.
		state = Target.Step(state, input({}, nil, 0.5))
		Equal(state.key, COUNTER, "grâce : gardé entre deux clients")
		state = Target.Step(state, input({}, COUNTER, 1.2))
		Equal(state.key, COUNTER, "client suivant : toujours le guichet")
		Nil(state.invalidSince, "redevenu valide : grâce remise à zéro")
		-- Plus personne pendant plus que la grâce : plus de pas (rien de payable).
		state = Target.Step(state, input({}, nil, 2))
		state = Target.Step(state, input({}, nil, 2 + Target.Grace + 0.1))
		Nil(state.key, "grâce écoulée : rien")
	end)

	test("pas : une plaque payable gardée tant qu'elle reste valide", function()
		local state = Target.Step({ key = nil }, input({ CABIN }, nil, 0))
		Equal(state.key, CABIN)
		-- Une autre plaque devient payable et passe en tête de liste : on garde la Cabane (pas de V).
		state = Target.Step(state, input({ TICKET, CABIN }, nil, 0.5))
		Equal(state.key, CABIN, "gardée : pas de changement tant qu'elle reste valide")
		-- Un client attend, la Cabane reste payable : on garde la Cabane (Marcel ne dit rien).
		state = Target.Step(state, input({ TICKET, CABIN }, COUNTER, 1))
		Equal(state.key, CABIN, "pas de saut vers le guichet sans consigne de Marcel")
	end)

	test("pas : plaque achetée lâchée tout de suite, puis la suivante", function()
		local state = Target.Step({ key = nil }, input({ CABIN }, nil, 0))
		state = Target.Step(state, input({ TICKET }, nil, 0.1, { gone = { [CABIN] = true } }))
		Equal(state.key, TICKET, "achetée : la plaque suivante, sans grâce")
	end)

	test("pas : argent dépensé ailleurs : grâce puis changement", function()
		local state = Target.Step({ key = nil }, input({ CABIN }, nil, 0))
		state = Target.Step(state, input({}, COUNTER, 1))
		Equal(state.key, CABIN, "un instant sous le prix : gardée")
		state = Target.Step(state, input({}, COUNTER, 1 + Target.Grace + 0.01))
		Equal(state.key, COUNTER, "grâce écoulée : le guichet (rien de payable)")
	end)

	test("pas : Marcel envoie au guichet : il passe devant (une seule consigne)", function()
		local state = Target.Step({ key = nil }, input({ CABIN }, nil, 0))
		state = Target.Step(state, input({ CABIN }, COUNTER, 1, { marcelCounter = true }))
		Equal(state.key, COUNTER, "même consigne que Marcel")
		-- Marcel a fini, la Cabane est payable : le guichet n'est plus la consigne ; grâce puis la Cabane.
		state = Target.Step(state, input({ CABIN }, COUNTER, 2))
		Equal(state.key, COUNTER, "grâce")
		state = Target.Step(state, input({ CABIN }, COUNTER, 2 + Target.Grace + 0.01))
		Equal(state.key, CABIN, "puis la plaque payable")
	end)

	test("pas : pas d'alternance sur 60 relevés quand le joueur monte et descend du tapis", function()
		-- Ancien défaut : sur le tapis, le guichet n'était plus la cible (plaque trop chère), puis revenait. L'entrée ne
		-- dépend plus de la position du joueur : la cible ne change jamais.
		local state = Target.Step({ key = nil }, input({}, COUNTER, 0))
		local changes = 0
		local last = state.key
		for tick = 1, 60 do
			state = Target.Step(state, input({}, COUNTER, tick * 0.5))
			if state.key ~= last then
				changes += 1
				last = state.key
			end
		end
		Equal(changes, 0, "aucun changement de cible")
	end)

	-- ===== 2 bis. Pas guides : tracé tout droit =====

	test("pas : tracé tout droit des pieds à la cible (aucun pas hors de la ligne)", function()
		local T = GuideUi.Trail
		for _, case in
			{
				{ Vector2.new(0, 0), Vector2.new(60, 0) },
				{ Vector2.new(25, -170), Vector2.new(50, -82.5) },
				{ Vector2.new(-40, 10), Vector2.new(35, 90) },
			}
		do
			local feet, goal = case[1], case[2]
			local axis = (goal - feet).Unit
			local list = GuideTrailRules.Stations({ feet, goal }, T)
			True(#list >= 2, "plusieurs pas")
			for _, station in list do
				local offset = station.position - feet
				local across = math.abs(offset.X * axis.Y - offset.Y * axis.X)
				True(across < 1e-3, "pas sur la ligne joueur -> cible")
				True(station.direction:Dot(axis) > 0.999, "chaque pas pointe vers la cible")
			end
		end
	end)

	-- ===== 3. Zone d'encaissement =====

	test("encaisser : zone élargie côté joueur, pas côté clients", function()
		-- Guichet en (0, 0), tapis 10 studs derrière (côté joueur = +Z).
		local counter = Vector3.new(0, 0, 0)
		local mat = Vector3.new(0, 0, 10)
		True(Zone.Inside(Vector3.new(0, 3, 10), mat, counter, false), "sur le tapis")
		True(
			Zone.Inside(Vector3.new(6, 0, 14), mat, counter, false),
			"à côté de la caisse, côté joueur (7,2 studs)"
		)
		True(Zone.Inside(Vector3.new(8, 0, 10), mat, counter, false), "à 8 studs sur le côté")
		True(
			not Zone.Inside(Vector3.new(0, 0, 4), mat, counter, false),
			"côté clients (6 studs du tapis, au-delà du comptoir) : non"
		)
		True(not Zone.Inside(Vector3.new(0, 0, 20), mat, counter, false), "trop loin derrière : non")
		True(Zone.OnMat(Vector3.new(1, 0, 11), mat), "sur le tapis (règle d'avant)")
		True(not Zone.OnMat(Vector3.new(6, 0, 14), mat), "dans la zone mais pas sur le tapis")
	end)

	test("encaisser : hystérésis au bord, serveur plus large que le client", function()
		local counter = Vector3.new(0, 0, 0)
		local mat = Vector3.new(0, 0, 10)
		local edge = Vector3.new(Zone.Radius + 0.5, 0, 10)
		True(not Zone.Inside(edge, mat, counter, false), "dehors : n'entre qu'à Radius")
		True(Zone.Inside(edge, mat, counter, true), "dedans : ne sort qu'à Radius + Exit")
		True(Zone.Radius >= 8 and Zone.Radius <= 10, "environ 8 à 10 studs (demande du créateur)")
		True(Zone.ServerReach > Zone.Radius + Zone.Exit + 2, "marge de retard réseau côté serveur")
		True(Zone.Inside(Vector3.new(3, 0, 3), mat, nil, false), "guichet inconnu : disque entier")
		True(not Zone.Inside(Vector3.new(0 / 0, 0, 0), mat, counter, false), "position invalide : non")
	end)
end
