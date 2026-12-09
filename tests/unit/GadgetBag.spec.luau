--!strict
-- GadgetBag.spec : sac de 4 places (DEC-097 points 18 et 20), carte de révélation v2 (points 13 à 17), annonces sur le serveur, réglage des boules de neige, libellés de la Collection (docs/ui/SAC_ET_REVELATION.md) : UI/GadgetBagRules, UI/RarityRevealRules (boutons, doublons, givré, secret), UI/ServerBannerRules, UI/Strings. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local HudLayout = require(ReplicatedStorage.Shared.Utilities.HudLayout)
local InputActions = require(ReplicatedStorage.Shared.Config.InputActions)
local Settings = require(ReplicatedStorage.Shared.Types.Settings)
local Shop = require(ReplicatedStorage.Shared.Types.Shop)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local function uiFolder(): Instance?
	local mapped = ServerStorage:FindFirstChild("ClientUI")
	if mapped then
		return mapped
	end
	local scripts = StarterPlayer:FindFirstChild("StarterPlayerScripts")
	local client = if scripts then scripts:FindFirstChild("Client") else nil
	return if client then client:FindFirstChild("UI") else nil
end

local function clientModule(name: string): any
	local folder = uiFolder()
	local found = if folder then folder:FindFirstChild(name) else nil
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[GadgetBag.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Touches liées dans les contextes actifs en exploration (Explore, Heritage, Interact).
local function exploreKeys(): { [string]: string }
	local keys: { [string]: string } = {}
	for _, context in InputActions.Contexts do
		if context.name == "Explore" or context.name == "Heritage" or context.name == "Interact" then
			for _, action in context.actions do
				for _, binding in action.bindings do
					if binding.key then
						keys[binding.key] = action.name
					end
				end
			end
		end
	end
	return keys
end

-- Toutes les chaînes d'une table (récursif).
local function eachString(value: any, out: { string })
	if typeof(value) == "string" then
		table.insert(out, value)
	elseif typeof(value) == "table" then
		for _, child in value do
			eachString(child, out)
		end
	end
end

return function(test: TestKit.TestFn)
	test("sac : 4 places, 5 avec l'objet qui en ajoute une, jamais plus", function()
		local Rules = clientModule("GadgetBagRules")
		if Rules == nil then
			return
		end
		Equal(Rules.SlotCount(nil), 4)
		Equal(Rules.SlotCount(0), 4)
		Equal(Rules.SlotCount(1), 5, "point 20 : une place de plus")
		Equal(Rules.SlotCount(3), 5, "jamais plus de 5")
		Equal(Rules.SlotCount(-2), 4, "jamais moins de 4")
		Equal(Rules.SlotCount(0 / 0), 4, "NaN : 4")
	end)

	test("sac : une place par direction de la croix, 1 à 5 au clavier", function()
		local Rules = clientModule("GadgetBagRules")
		if Rules == nil then
			return
		end
		local expected = { "DPadUp", "DPadRight", "DPadDown", "DPadLeft", "ButtonR2" }
		local digits = { "One", "Two", "Three", "Four", "Five" }
		for slot = 1, 5 do
			Equal(Rules.PadKey(slot), expected[slot], `manette, place {slot}`)
			Equal(Rules.KeyboardKey(slot), digits[slot], `clavier, place {slot}`)
			Equal(Rules.SlotForKey(expected[slot], 5), slot)
			Equal(Rules.SlotForKey(digits[slot], 5), slot)
			Equal(Rules.KeyLabel(slot), tostring(slot))
			True((Enum.KeyCode :: any)[expected[slot]] ~= nil, `KeyCode {expected[slot]} existe`)
		end
		Nil(Rules.SlotForKey("Five", 4), "5e touche sans 5e place")
		Nil(Rules.SlotForKey("ButtonR2", 4))
		Equal(Rules.Direction(1), "Up")
		Equal(Rules.Direction(4), "Left")
		Equal(Rules.Direction(5), "Center")
	end)

	test("sac : touches libres en exploration (conflit de la croix relevé, mode Maintien)", function()
		local Rules = clientModule("GadgetBagRules")
		if Rules == nil then
			return
		end
		local keys = exploreKeys()
		-- Clavier 1 à 5 : libres en exploration.
		for slot = 1, 5 do
			Nil(
				keys[Rules.KeyboardKey(slot)],
				`{Rules.KeyboardKey(slot)} déjà pris par {keys[Rules.KeyboardKey(slot)]}`
			)
		end
		-- R2 (5e place) et L2 (maintien) : libres en exploration.
		Nil(keys.ButtonR2, "R2 déjà pris en exploration")
		Nil(keys[Rules.ModifierKey], "L2 déjà pris en exploration")
		-- La croix seule est prise (Ma station, Paramètres, Quêtes, Cadeaux) : le mode Direct demande de les déplacer.
		local dpadTaken = keys.DPadUp ~= nil or keys.DPadDown ~= nil or keys.DPadLeft ~= nil or keys.DPadRight ~= nil
		if dpadTaken then
			Equal(Rules.GamepadMode, "Hold", "croix prise en exploration : mode Maintien (L2 + croix)")
		end
	end)

	test("sac : état d'une place (vide, prête, en main, recharge, bloquée)", function()
		local Rules = clientModule("GadgetBagRules")
		if Rules == nil then
			return
		end
		local item = { id = "A", name = "A" }
		Equal(Rules.State({}, 10, false), "Empty")
		Equal(Rules.State({ item = item }, 10, false), "Ready")
		Equal(Rules.State({ item = item }, 10, true), "InHand")
		Equal(Rules.State({ item = item, cooldownEnds = 12 }, 10, true), "Cooldown", "recharge avant « en main »")
		Equal(Rules.State({ item = item, cooldownEnds = 9 }, 10, false), "Ready", "recharge finie")
		Equal(Rules.State({ item = item, blocked = "Race" }, 10, false), "Blocked")
		Equal(Rules.CooldownLeft({ item = item, cooldownEnds = 12.2 }, 10), 3)
		Equal(Rules.CooldownLeft({ item = item }, 10), 0)
		Equal(Rules.Press({ item = item }, 10), "Use")
		Equal(Rules.Press({}, 10), "Empty")
		Equal(Rules.Press({ item = item, cooldownEnds = 11 }, 10), "Cooldown")
		Equal(Rules.Press({ item = item, blocked = "Interior" }, 10), "Blocked")
	end)

	test("sac : rangement (1re place vide, échange quand le sac est plein)", function()
		local Rules = clientModule("GadgetBagRules")
		if Rules == nil then
			return
		end
		local function view(id: string?): any
			return if id then { item = { id = id, name = id } } else {}
		end
		local partial = Rules.Normalize({ view("A"), view(nil), view("C") }, 4)
		Equal(#partial, 4, "places manquantes : vides")
		Equal(Rules.FirstFree(partial, 4), 2)
		Equal(Rules.PickStart(partial, 4, "Z"), 2, "objet nouveau : 1re place vide")
		Equal(Rules.PickStart(partial, 4, "C"), 3, "objet déjà rangé : sa place")
		local full = Rules.Normalize({ view("A"), view("B"), view("C"), view("D") }, 4)
		Nil(Rules.FirstFree(full, 4), "sac plein")
		Equal(Rules.PickStart(full, 4, "Z"), 1, "sac plein : 1re place")
		local invalid = Rules.Normalize({ { item = { id = 3 } } :: any }, 4)
		Nil(invalid[1].item, "objet invalide ignoré")
		Equal(Rules.Visible(true, false, Rules.Normalize(nil, 4), 4, false), false, "sac vide : barre cachée")
		Equal(
			Rules.Visible(true, false, Rules.Normalize(nil, 4), 4, true),
			true,
			"L2 maintenu : places vides montrées"
		)
		Equal(Rules.Visible(false, false, full, 4, true), false, "drapeau éteint : rien")
		Equal(Rules.Visible(true, true, full, 4, true), false, "caché (fenêtre, cinématique…)")
	end)

	test("sac : la barre ne gêne pas le HUD (boosts, invite du bas), zone sûre", function()
		local Rules = clientModule("GadgetBagRules")
		if Rules == nil then
			return
		end
		local W, H = 1280, 720
		local mx, my = HudLayout.MarginX, HudLayout.MarginY
		-- Colonne des boosts (2 tuiles + étiquette) et invite du bas (UI/RefonteHud : 400 × 68, centrée).
		local boosts = {
			x = W - mx - HudLayout.RightColumn,
			y = HudLayout.BoostY(1),
			w = HudLayout.RightColumn,
			h = HudLayout.BoostY(2) + HudLayout.Tile + 4 + HudLayout.BoostLabelHeight - HudLayout.BoostY(1),
		}
		local prompt = { x = W / 2 - 200, y = H - my - 68, w = 400, h = 68 }
		for _, device in { "Gamepad", "KeyboardMouse" } do
			for _, slots in { 4, 5 } do
				for _, expanded in { false, true } do
					local barBox, legendBox = Rules.ScreenBoxes(device, slots, expanded, W, H, mx, my)
					local label = `{device} {slots} places {if expanded then "dépliée" else "compacte"}`
					True(barBox.x >= mx and barBox.y >= my, `{label} : dans la zone sûre`)
					Equal(Rules.Overlaps(barBox, boosts), false, `{label} : sous les boosts`)
					Equal(Rules.Overlaps(barBox, prompt), false, `{label} : à côté de l'invite`)
					if legendBox then
						True(legendBox.x >= mx, `{label} : légende dans l'écran`)
						Equal(Rules.Overlaps(legendBox, boosts), false, `{label} : légende / boosts`)
						Equal(Rules.Overlaps(legendBox, prompt), false, `{label} : légende / invite`)
					end
				end
			end
		end
		True(Rules.Sizes.Touch >= 44, "tactile : 44 px au moins")
	end)

	test("carte v2 : bouton selon le genre de l'objet, « Plus tard » toujours", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		local all = { Place = true, Equip = true, Bag = true }
		local cases = {
			Decor = "Place",
			Monument = "Place",
			Outfit = "Equip",
			Ride = "Equip",
			Companion = "Equip",
			Effect = "Equip",
			Emote = "Equip",
			Gadget = "Bag",
		}
		for category, action in cases do
			Equal(Rules.ActionFor(category), action, category)
			local buttons = Rules.Buttons({ category = category }, all)
			Equal(buttons.primary, action, `{category} : bouton principal`)
			Equal(buttons.secondary, "Later", `{category} : « Plus tard »`)
		end
		Nil(Rules.ActionFor("Inconnue"), "genre inconnu : aucun bouton principal")
		Equal(Rules.ActionFor("Decor", "Bag"), "Bag", "action forcée par l'appelant")
		-- Sans rappel (serveur pas branché) : carte d'avant.
		local off = Rules.Buttons({ category = "Gadget" }, {})
		Nil(off.primary)
		Equal(off.secondary, "Continue", "sans rappel : « Super ! »")
		-- Ancien champ canPlace (U10).
		Equal(Rules.Buttons({ canPlace = true }, { Place = true }).primary, "Place")
		-- Doublon : aucune place prise, aucun bouton principal.
		local dup = Rules.Buttons({ category = "Decor", duplicate = true }, all)
		Nil(dup.primary, "doublon : pas de bouton principal")
		Equal(dup.secondary, "Continue")
	end)

	test("carte v2 : doublons (+1 étoile, 3 au plus, éclats)", function()
		local Rules = clientModule("RarityRevealRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local R = Strings.Rarity
		Equal(Rules.StarsText(0), "☆☆☆")
		Equal(Rules.StarsText(2), "★★☆")
		Equal(Rules.StarsText(3), "★★★")
		Equal(Rules.StarsText(7), "★★★", "3 étoiles au plus")
		Equal(Rules.StarsText(nil), "☆☆☆")
		Equal(Rules.DuplicateNote({ stars = 1, starAdded = true, shards = 12 }, R), `{R.StarGained} · +12 éclats`)
		Equal(Rules.DuplicateNote({ stars = 3, starAdded = true, shards = 12 }, R), `{R.StarsFull} · +12 éclats`)
		Equal(Rules.DuplicateNote({ stars = 3, starAdded = false, shards = 30 }, R), `{R.StarsMax} · +30 éclats`)
		Equal(Rules.DuplicateNote({ stars = 2, starAdded = true, shards = 0 }, R), R.StarGained, "sans éclats")
		Equal(
			Rules.DuplicateNote({ shards = 5 }, R),
			(string.gsub(R.Duplicate, "{shards}", "5")),
			"étoiles inconnues : ancienne ligne"
		)
	end)

	test("carte v2 : givré et diamant givré au-dessus de l'ordinaire, réglages respectés", function()
		local Rules = clientModule("RarityRevealRules")
		if Rules == nil then
			return
		end
		for _, id in { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine" } do
			local plain = Rules.Plan(id)
			local frost = Rules.Plan(id, nil, { variant = "Frost" })
			Equal(plain.frost, 0, `{id} : ordinaire`)
			Equal(frost.frost, 1, `{id} : givré`)
			True(frost.duration > plain.duration, `{id} : givré plus long`)
			True(Rules.Intensity(frost) > Rules.Intensity(plain), `{id} : givré plus fort`)
			True(frost.variantSound ~= nil, `{id} : son du givre`)
		end
		-- Diamant givré : dès Légendaire seulement (sinon ramené à givré).
		Equal(Rules.Variant("Epic", "DiamondFrost"), "Frost")
		Equal(Rules.Variant("Legendary", "DiamondFrost"), "DiamondFrost")
		Nil(Rules.Variant("Legendary", "Gold"), "version inconnue ignorée")
		local frost = Rules.Plan("Legendary", nil, { variant = "Frost" })
		local diamond = Rules.Plan("Legendary", nil, { variant = "DiamondFrost" })
		Equal(diamond.frost, 2)
		True(Rules.Intensity(diamond) > Rules.Intensity(frost), "diamant au-dessus du givré")
		True(diamond.twinkle, "diamant : scintillement")
		-- Réglages : effets désactivés -> aucun cristal ; mouvement réduit -> aucun scintillement ; flashs réduits.
		Equal(Rules.Plan("Legendary", { visualEffects = "Off" }, { variant = "DiamondFrost" }).frostParticles, 0)
		Equal(Rules.Plan("Legendary", { reducedMotion = true }, { variant = "DiamondFrost" }).twinkle, false)
		Equal(Rules.Plan("Legendary", { reduceFlashes = true }, { variant = "DiamondFrost" }).flash, 0)
		True(Rules.Plan("Divine", nil, { variant = "DiamondFrost" }).flash <= 0.8, "éclair borné")
		-- Ordinaire : plan inchangé par la v2 (mêmes durées que RARITY_REVEAL §2).
		Equal(Rules.Plan("Legendary").duration, Rules.Plan("Legendary", nil, {}).duration)
	end)

	test("carte v2 : objet secret, nom caché jusqu'après l'éclatement", function()
		local Rules = clientModule("RarityRevealRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local plain = Rules.Plan("Mythic")
		True(Rules.NameVisible(plain, plain.build), "ordinaire : nom visible à l'éclatement")
		local secret = Rules.Plan("Mythic", nil, { secret = true })
		True(secret.secret)
		Equal(Rules.NameVisible(secret, secret.build + secret.burst), false, "secret : caché à l'éclatement")
		True(Rules.NameVisible(secret, secret.nameAt), "secret : révélé ensuite")
		True(secret.nameAt < secret.duration, "révélé avant la carte finale")
		Equal(Strings.Rarity.Secret.Hidden, "???")
	end)

	test("annonces : une par minute, une seule en attente, jamais la sienne", function()
		local Rules = clientModule("ServerBannerRules")
		local Strings = clientModule("Strings")
		if Rules == nil or Strings == nil then
			return
		end
		local state = Rules.NewState()
		local diamond = { kind = "DiamondFrost", playerName = "Léa", userId = 2, itemName = "Lanterne", serial = 12 }
		local snow = { kind = "GoldenSnow", playerName = "Marc", userId = 3 }
		Equal(Rules.Offer(state, diamond, 0, 1), "Show")
		Equal(Rules.Offer(state, snow, 10, 1), "Queue", "dans la minute : en attente")
		Equal(Rules.Offer(state, { kind = "GoldenSnow", playerName = "Zoé", userId = 4 }, 12, 1), "Drop", "une seule")
		Equal(Rules.Offer(state, diamond, 15, 1), "Queue", "le diamant passe devant la neige dorée")
		Nil(Rules.Due(state, 30, false), "pas avant la minute")
		Nil(Rules.Due(state, 60, true), "fenêtre ouverte : attendre")
		local due = Rules.Due(state, 60, false)
		True(due ~= nil and due.kind == "DiamondFrost", "montrée après la minute")
		Nil(Rules.Due(state, 62, false), "plus rien en attente")
		-- Trop vieille : oubliée.
		Equal(Rules.Offer(state, snow, 70, 1), "Queue")
		Nil(Rules.Due(state, 70 + Rules.MaxWait + 1, false), "attente > 45 s : oubliée")
		-- La sienne, ou invalide : jamais.
		Equal(Rules.Offer(Rules.NewState(), snow, 0, 3), "Drop", "sa propre annonce")
		Equal(Rules.Offer(Rules.NewState(), { kind = "GoldenSnow", playerName = "" }, 0, 1), "Drop")
		Equal(Rules.Offer(Rules.NewState(), { kind = "DiamondFrost", playerName = "A", serial = 1.5 }, 0, 1), "Drop")
		Equal(Rules.Offer(Rules.NewState(), snow, 0, 1, true), "Queue", "bloquée : jamais montrée tout de suite")
		-- Textes.
		local text = Rules.Text(diamond, Strings.Banner)
		True(text ~= nil and string.find(text, "Léa", 1, true) ~= nil and string.find(text, "12", 1, true) ~= nil)
		True(Rules.Text(snow, Strings.Banner) ~= nil)
		Nil(Rules.Text({ kind = "Autre", playerName = "A" }, Strings.Banner))
		Equal(Rules.MinGap, 60, "une fois par minute au plus")
	end)

	test("libellés : Glisse, Objets à utiliser, 17 pages d'album (liste v6), réglage des boules", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		Equal(Strings.Collection.Categories.Ride, "Glisse")
		Equal(Strings.Collection.Categories.Gadget, "Objets à utiliser")
		Equal(#Shop.AlbumOrder, 17, "17 pages (liste v6 : 6 raretés + 11 catégories)")
		for index, key in Shop.AlbumOrder do
			local name = Strings.AlbumPageName(key)
			True(name ~= key and name ~= "", `page {index} ({key}) nommée`)
		end
		Equal(Strings.AlbumPageName(Shop.AlbumOrder[10]), "Glisse", "10e page")
		Equal(Strings.AlbumPageName(Shop.AlbumOrder[13]), "Objets à utiliser", "13e page")
		-- Réglage « Les boules de neige peuvent me toucher » : 3 valeurs, défaut Amis seulement.
		local hits = Settings.Enums.SnowballHits
		local values = Strings.Settings.Values.SnowballHits
		Equal(values[hits.Everyone], "Tout le monde")
		Equal(values[hits.Friends], "Amis seulement")
		Equal(values[hits.Nobody], "Personne")
		Equal(Strings.Settings.Rows.snowballHits.label, "Les boules de neige peuvent me toucher")
		True(Strings.Bag.Throw ~= nil and Strings.Bag.Throw ~= "", "bouton tactile « Lancer »")
		-- Boutons de la carte : 20 caractères au plus.
		for _, key in { "Later", "Equip", "ToBag", "PlaceNow", "Continue" } do
			local text = Strings.Rarity[key]
			True(typeof(text) == "string" and (utf8.len(text) :: number) <= 20, `bouton {key}`)
		end
	end)

	test("vocabulaire : un jouet de neige, aucun mot de combat dans tout Strings", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local texts: { string } = {}
		eachString(Strings, texts)
		True(#texts > 100, "chaînes lues")
		local forbidden = { "armes?", "fusils?", "tuer", "munitions?" }
		for _, text in texts do
			local lower = string.lower(text)
			for _, word in forbidden do
				Nil(string.match(lower, `%f[%a]{word}%f[%A]`), `« {text} » contient un mot interdit`)
			end
		end
	end)
end
