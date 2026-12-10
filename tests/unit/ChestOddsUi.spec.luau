--!strict
-- ChestOddsUi.spec : fenêtre « Détails » des coffres (DEC-118, chances par objet) : UI/ChestOddsRules (pourcentages à la française sans jamais « 0 % » pour une chance non nulle, arrondi de CHANCES_PAR_OBJET §2.3, 1 sur N, groupement par rareté avec la chance commune écrite une fois, doublons « déjà possédé → N éclats », garantie chiffrée, chocolat de chance, joueur restreint, contrat mal formé) et les textes Strings.Odds / RobuxShop (×2 de COFFRES_V7 §22, VIP de DEC-121). Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-10, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

local NBSP = "\u{00A0}"
local NNBSP = "\u{202F}"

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
		warn(`[ChestOddsUi.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

local function fr(text: string): string
	return text .. NBSP .. "%"
end

-- Coffre alpin (CHANCES_PAR_OBJET §3) : 28 / 18 / 25 / 21 / 15 / 8 objets, 5 Limited à 1 sur 25 000.
local ALPINE = {
	{ "Common", 55, 28, 5 },
	{ "Rare", 30, 18, 25 },
	{ "Epic", 11, 25, 60 },
	{ "Legendary", 3.3, 21, 150 },
	{ "Mythic", 0.6, 15, 400 },
	{ "Divine", 0.1, 8, 1000 },
}

local function alpineView(limited: number, ownedFirst: boolean?): any
	local share = 1 - limited / 25_000
	local rarities = {}
	-- Ordre reçu volontairement mélangé (Divin d'abord) : l'écran range par Config/Rarities.
	for index = #ALPINE, 1, -1 do
		local row = ALPINE[index]
		local rarity, weight, count, shards = row[1] :: string, row[2] :: number, row[3] :: number, row[4] :: number
		local items = {}
		for n = 1, count do
			local owned = ownedFirst == true and n == 1
			table.insert(items, {
				id = `{rarity}{n}`,
				pct = share * weight / count,
				owned = owned,
				shards = if owned then shards else nil,
			})
		end
		table.insert(rarities, { rarity = rarity, pct = share * weight, items = items })
	end
	if limited > 0 then
		local items = {}
		for n = 1, limited do
			table.insert(items, { id = `Ltd{n}`, pct = 100 / 25_000, owned = false })
		end
		table.insert(rarities, { rarity = "Limited", pct = 100 * limited / 25_000, items = items })
	end
	return { kind = "Alpine", total = 100, rounded = true, rarities = rarities, restricted = false }
end

local function nameOf(id: string): string
	return id
end

return function(test: TestKit.TestFn)
	test("pourcentages : virgule, espace insécable, arrondi de CHANCES_PAR_OBJET §2.3", function()
		local R = clientModule("ChestOddsRules")
		if R == nil then
			return
		end
		Equal(R.Pct(3.0714285714), fr("3,0714"), "4 décimales dès 1 %")
		Equal(R.Pct(55 / 28 * (1 - 5 / 25_000)), fr("1,9639"), "Commun alpin, 5 Limited (§3)")
		Equal(R.Pct(30 / 18 * (1 - 5 / 25_000)), fr("1,6663"), "Rare alpin, 5 Limited (§3)")
		Equal(R.Pct(0.6 / 15 * (1 - 5 / 25_000)), fr("0,039992"), "Mythique alpin, 5 Limited (§3)")
		Equal(R.Pct(0.05), fr("0,05"))
		Equal(R.Pct(0.0021), fr("0,0021"))
		Equal(R.Pct(0.0214285714), fr("0,021429"))
		Equal(R.Pct(100 / 12_000), fr("0,0083333"), "1 sur 12 000")
		Equal(R.Pct(100 / 50_000), fr("0,002"), "1 sur 50 000")
		Equal(R.Pct(47.5), fr("47,5"))
		Equal(R.Pct(11), fr("11"))
		Equal(R.Pct(100), fr("100"))
		Equal(R.Pct(250), fr("100"), "borné à 100")
		Equal(R.Pct(0), fr("0"), "chance nulle")
		Equal(R.Pct(-1), fr("0"))
		Equal(R.Pct(0 / 0), fr("0"), "NaN")
		Equal(R.Pct(3.0714285714, true), "3.0714%", "anglais")
		Equal(R.Pct(0.05, true), "0.05%")
	end)

	test("jamais « 0 % » pour une chance non nulle, aussi petite soit-elle", function()
		local R = clientModule("ChestOddsRules")
		if R == nil then
			return
		end
		for exponent = 0, 14 do
			for _, mantissa in { 1, 2.5, 3.7, 9.99 } do
				local pct = mantissa * 10 ^ -exponent
				local text = R.Pct(pct)
				True(text ~= fr("0"), `{pct} ne s'affiche pas « 0 % » ({text})`)
				True(string.find(text, "[1-9]") ~= nil, `{pct} : un chiffre non nul ({text})`)
				Nil(string.find(text, ".", 1, true), `{pct} : virgule française ({text})`)
			end
		end
		Equal(R.Pct(1e-12), "< 0,0000000001" .. NBSP .. "%", "sous le plancher : « < »")
	end)

	test("1 sur N, milliers et rangs ordinaux", function()
		local R = clientModule("ChestOddsRules")
		if R == nil then
			return
		end
		Equal(R.OneIn(0.004), 25_000)
		Equal(R.OneIn(100 / 12_000), 12_000)
		Equal(R.OneIn(100 / 6_000), 6_000)
		Nil(R.OneIn(0.61111), "pas un 1 sur N exact")
		Nil(R.OneIn(0), "nulle")
		Nil(R.OneIn(75), "trop grande")
		Equal(R.Group(25_000), "25" .. NNBSP .. "000", "espace fine insécable (U+202F intact)")
		Equal(R.Group(1_000), "1" .. NNBSP .. "000")
		Equal(R.Group(60), "60")
		Equal(R.Group(25_000, true), "25,000")
		Equal(R.Ordinal(1), "1er")
		Equal(R.Ordinal(10), "10e")
		Equal(R.Ordinal(1, true), "1st")
		Equal(R.Ordinal(2, true), "2nd")
		Equal(R.Ordinal(3, true), "3rd")
		Equal(R.Ordinal(11, true), "11th")
		Equal(R.Ordinal(13, true), "13th")
		Equal(R.Ordinal(22, true), "22nd")
	end)

	test("contrat mal formé : écarté sans erreur, chance nulle retirée, doublons ignorés", function()
		local R = clientModule("ChestOddsRules")
		if R == nil then
			return
		end
		Nil(R.Sanitize(nil))
		Nil(R.Sanitize("x"))
		Nil(R.Sanitize({ rarities = {} }), "aucune issue")
		Nil(R.Sanitize({ rarities = { { rarity = "Rare", pct = 0, items = {} } } }), "rareté à 0 sans objet")
		local view = R.Sanitize({
			kind = "Pine",
			rounded = 1, -- pas un booléen : faux
			restricted = "yes", -- pas un booléen : faux
			rarities = {
				"bruit",
				{
					rarity = "Rare",
					pct = 30,
					items = {
						{ id = "A", pct = 15, owned = true, shards = 25 },
						{ id = "A", pct = 15 }, -- doublon : ignoré
						{ id = "B", pct = 0 }, -- chance nulle : pas une issue
						{ id = "", pct = 1 },
						{ id = "C", pct = 0 / 0 },
						{ id = "D", pct = 15, shards = -3 },
					},
				},
				{ rarity = "Common", items = { { id = "E", pct = 70 } } }, -- pct absent : somme des objets
			},
			pity = { opens = -4, threshold = 10, guarantee = "Epic", pctNext = 0 },
			luck = { cups = 0, bonusPct = 25 },
		})
		True(view ~= nil, "vue lisible")
		if view == nil then
			return
		end
		Equal(view.kind, "Pine")
		Equal(view.rounded, false)
		Equal(view.restricted, false)
		Equal(#view.rarities, 2)
		Equal(#view.rarities[1].items, 2, "A et D seulement")
		Equal(view.rarities[1].items[1].shards, 25)
		Nil(view.rarities[1].items[2].shards, "éclats négatifs ignorés")
		Equal(view.rarities[2].pct, 70, "chance de la rareté = somme de ses objets")
		True(view.pity ~= nil)
		Equal((view.pity :: any).opens, 0, "compteur négatif ramené à 0")
		Nil((view.pity :: any).pctNext, "pctNext nul ignoré")
		Nil(view.luck, "0 tasse : pas de chocolat")
		local restricted =
			R.Sanitize({ kind = "Glow", restricted = true, rarities = { { rarity = "Epic", pct = 100 } } })
		True(restricted ~= nil and restricted.restricted, "restricted = true lu")
	end)

	test(
		"groupes : ordre de Config/Rarities, chance commune écrite une fois, chances différentes ligne à ligne",
		function()
			local R = clientModule("ChestOddsRules")
			local Strings = clientModule("Strings")
			if R == nil or Strings == nil then
				return
			end
			local view = R.Sanitize(alpineView(5, true))
			True(view ~= nil)
			if view == nil then
				return
			end
			local groups = R.Groups(view)
			Equal(#groups, 7)
			local expected = { "Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited" }
			for index, rarity in expected do
				Equal(groups[index].rarity, rarity, `groupe {index}`)
				True(groups[index].shared ~= nil, `{rarity} : chance commune`)
			end
			local rows = R.Rows(view, Strings.Odds, Strings.Rarity, nameOf)
			Equal(#rows, 7 + 28 + 18 + 25 + 21 + 15 + 8 + 5, "un en-tête par rareté + une ligne par objet")
			Equal(rows[1].kind, "Group")
			Equal(rows[1].detail, "Chance de chaque objet ci-dessous : " .. fr("1,9639"), "écrite une fois en tête")
			True(string.find(rows[1].title, "Commun", 1, true) ~= nil, "le MOT de la rareté (jamais la couleur seule)")
			True(string.find(rows[1].title, "◆", 1, true) ~= nil, "et ses losanges")
			Equal(rows[2].kind, "Item")
			Nil(rows[2].pct, "chance commune : pas répétée sur chaque objet")
			Equal(rows[2].detail, "déjà possédé → 5 éclats", "doublon : éclats")
			Nil(rows[3].detail, "objet non possédé : aucune note")
			-- Limited : 1 sur N sur chaque ligne.
			local last = rows[#rows]
			Equal(last.rarity, "Limited")
			Equal(last.detail, "1 sur 25" .. NNBSP .. "000")
			-- Chances différentes dans un groupe : chaque objet porte la sienne, l'en-tête compte les objets.
			local mixed = R.Sanitize({
				kind = "Glow",
				rarities = { { rarity = "Epic", pct = 3, items = { { id = "X", pct = 2 }, { id = "Y", pct = 1 } } } },
			})
			local mixedRows = R.Rows(mixed, Strings.Odds, Strings.Rarity, nameOf)
			Equal(mixedRows[1].detail, "2 objets")
			Equal(mixedRows[2].pct, fr("2"))
			Equal(mixedRows[3].pct, fr("1"))
			-- Doublon sans nombre d'éclats.
			local bare = R.Sanitize({
				kind = "Glow",
				rarities = { { rarity = "Rare", items = { { id = "Z", pct = 100, owned = true } } } },
			})
			local bareRows = R.Rows(bare, Strings.Odds, Strings.Rarity, nameOf)
			Equal(bareRows[1].detail, "1 objet")
			Equal(bareRows[2].detail, "déjà possédé")
			Equal(bareRows[2].pct, fr("100"), "objet seul : sa chance sur sa ligne")
		end
	)

	test("sauts de rareté (L1 / R1, croix gauche / droite) : bornés, jamais hors de la liste", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		local rows = R.Rows(R.Sanitize(alpineView(5)), Strings.Odds, Strings.Rarity, nameOf)
		local starts = R.GroupStarts(rows)
		Equal(#starts, 7)
		Equal(starts[1], 1)
		Equal(starts[2], 1 + 1 + 28)
		Equal(R.JumpTarget(rows, 1, 1), starts[2])
		Equal(R.JumpTarget(rows, 5, -1), 1, "dans les Communs : retour à leur en-tête")
		Equal(R.JumpTarget(rows, starts[3], -1), starts[2])
		Equal(R.JumpTarget(rows, 1, -1), 1, "borné en haut")
		Equal(R.JumpTarget(rows, #rows, 1), starts[7], "borné en bas")
		Nil(R.JumpTarget({}, 1, 1))
	end)

	test("total affiché proche de 100 % et mention d'arrondi obligatoire", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		for limited = 0, 5 do
			local view = R.Sanitize(alpineView(limited))
			local exact = 0
			for _, rarity in view.rarities do
				for _, item in rarity.items do
					exact += item.pct
				end
			end
			Near(exact, 100, 1e-9, `{limited} Limited : somme exacte reçue`)
			Near(R.DisplayedTotal(view), 100, 0.01, `{limited} Limited : total affiché (arrondi)`)
			Equal(
				R.RoundedNote(view, Strings.Odds),
				"Chances arrondies : le total affiché peut ne pas faire exactement 100 %."
			)
		end
		local exactView = R.Sanitize({ kind = "Ice", rounded = false, rarities = { { rarity = "Epic", pct = 100 } } })
		Nil(R.RoundedNote(exactView, Strings.Odds), "chances exactes : pas de mention")
	end)

	test("garantie en chiffres : seuil, où en est le joueur, garantie active, « ou mieux »", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		local raw = alpineView(5)
		raw.pity = { opens = 6, threshold = 10, guarantee = "Epic" }
		local lines = R.PityLines(R.Sanitize(raw), Strings.Odds, Strings.Rarity)
		Equal(lines[1], "Garanti : Épique ou mieux au plus tard au 10e coffre (encore 4)")
		Equal(lines[2], "Où tu en es : 6 / 10")
		Equal(#lines, 2)
		raw.pity = { opens = 9, threshold = 10, guarantee = "Epic", pctNext = 14.6627 }
		local active = R.PityLines(R.Sanitize(raw), Strings.Odds, Strings.Rarity)
		Equal(active[1], "Garantie active : cette ouverture donne au moins un objet Épique")
		Equal(active[2], "Chance d'avoir Épique ou mieux à la prochaine ouverture : " .. fr("14,6627"))
		raw.pity = { opens = 2, threshold = 30, guarantee = "Divine" }
		local top = R.PityLines(R.Sanitize(raw), Strings.Odds, Strings.Rarity)
		Equal(
			top[1],
			"Garanti : Divin au plus tard au 30e coffre (encore 28)",
			"rareté la plus haute : pas « ou mieux »"
		)
		raw.pity = nil
		Equal(#R.PityLines(R.Sanitize(raw), Strings.Odds, Strings.Rarity), 0, "coffre sans garantie")
		local english = R.PityLines(
			R.Sanitize({
				kind = "Alpine",
				rarities = { { rarity = "Epic", pct = 50 }, { rarity = "Divine", pct = 50 } },
				pity = { opens = 6, threshold = 10, guarantee = "Epic" },
			}),
			Strings.Odds.English,
			Strings.Rarity
		)
		True(string.find(english[1], "10th", 1, true) ~= nil, "anglais : 10th")
		-- Ton neutre (ECONOMIE_BOUTIQUE_V2 §2.8) : ni point d'exclamation, ni « plus que ».
		for _, key in { "PityDue", "PityCount", "PityActive", "PityNextPct", "Luck", "Restricted", "Rounded" } do
			local text = string.lower(Strings.Odds[key])
			Nil(string.find(text, "!", 1, true), `{key} sans point d'exclamation`)
			Nil(string.find(text, "plus que", 1, true), `{key} sans « plus que »`)
		end
	end)

	test("chocolat de chance : ligne « chances mises à jour » et effet chiffré", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		local raw = alpineView(0)
		Equal(#R.LuckLines(R.Sanitize(raw), Strings.Odds), 0, "sans chocolat : rien")
		raw.luck = { cups = 2, bonusPct = 50 }
		local lines = R.LuckLines(R.Sanitize(raw), Strings.Odds)
		Equal(lines[1], "Chocolat de chance actif : chances mises à jour")
		Equal(lines[2], "2 tasses : +" .. fr("50") .. " de chances de variantes (givré, diamant)")
		raw.luck = { cups = 1, bonusPct = 25 }
		Equal(
			R.LuckLines(R.Sanitize(raw), Strings.Odds)[2],
			"1 tasse : +" .. fr("25") .. " de chances de variantes (givré, diamant)"
		)
		local summary = R.SummaryLines(R.Sanitize(raw), Strings.Odds, Strings.Rarity, Strings.Chest.OddsLine)
		Equal(#summary, 6 + 1, "une ligne par rareté + chocolat")
		Equal(summary[#summary], "Chocolat de chance actif : chances mises à jour")
	end)

	test("joueur restreint : message bienveillant à la place de l'achat", function()
		local R = clientModule("ChestOddsRules")
		local Strings = clientModule("Strings")
		if R == nil or Strings == nil then
			return
		end
		local raw = alpineView(0)
		local open = R.Sanitize(raw)
		Equal(R.BuyArea(open, true), "Buy")
		Equal(R.BuyArea(open, false), "None", "menu des coffres : ouvrir seulement")
		raw.restricted = true
		local restricted = R.Sanitize(raw)
		Equal(R.BuyArea(restricted, true), "Restricted", "jamais de bouton d'achat")
		Equal(R.BuyArea(restricted, false), "Restricted")
		Equal(R.BuyArea(nil, true), "Buy", "chances pas encore reçues")
		Equal(Strings.Odds.Restricted, "Ici, les coffres se gagnent avec les quêtes et les cadeaux.")
		-- Les chances restent affichées au joueur restreint (coffres gagnés).
		True(#R.Rows(restricted, Strings.Odds, Strings.Rarity, nameOf) > 0)
	end)

	test("textes : bouton « Détails », anglais complet, coffre = chest, ×2 et VIP du lancement", function()
		local Strings = clientModule("Strings")
		if Strings == nil then
			return
		end
		local O = Strings.Odds
		Equal(O.Details, "Détails", "un MOT, pas un (i)")
		Equal(O.English.Details, "Details")
		for key, value in O do
			if key ~= "English" and key ~= "IsEnglish" then
				True(O.English[key] ~= nil, `Odds.English.{key}`)
				if typeof(value) == "string" then
					local placeholders: { [string]: boolean } = {}
					for name in string.gmatch(value, "{(%w+)}") do
						placeholders[name] = true
					end
					for name in pairs(placeholders) do
						True(string.find(O.English[key], `\{{name}\}`, 1, true) ~= nil, `EN {key} garde {name}`)
					end
				end
			end
		end
		for _, device in { "Gamepad", "KeyboardMouse", "Touch" } do
			True(typeof(O.Hint[device]) == "string", `aide ({device})`)
			True(typeof(O.English.Hint[device]) == "string", `aide EN ({device})`)
		end
		local function noCrate(node: any, path: string)
			if typeof(node) == "string" then
				Nil(string.find(string.lower(node), "crate", 1, true), `{path} : « chest », jamais « crate »`)
			elseif typeof(node) == "table" then
				for key, value in node do
					noCrate(value, `{path}.{key}`)
				end
			end
		end
		noCrate(O.English, "Odds.English")
		noCrate(Strings.RobuxShop.English, "RobuxShop.English")
		-- ×2 (COFFRES_V7 §22).
		local S = Strings.RobuxShop
		Equal(S.Offers.X2.Lines[1], "Tes clients paient ×2, pour toujours")
		Equal(S.Offers.X2.Lines[2], "Primes, cadeaux, hors ligne aussi")
		Equal(S.Offers.Pack.Lines[2], "Clients ×2 pendant 30 min de jeu")
		Equal(S.English.Offers.X2.Lines[1], "Your customers pay ×2, forever")
		Equal(S.English.Offers.Pack.Lines[2], "Customers ×2 for 30 min of play")
		Equal(Strings.PackCelebration.Items[2], "Clients ×2 pendant 30 min de jeu")
		for _, line in S.Offers.X2.Lines do
			Nil(string.find(line, "compte double", 1, true), "ancien texte retiré")
		end
		-- Pass VIP au lancement (DEC-121) : titre doré et tag « VIP », pas de belvédère.
		Equal(#S.Offers.Vip.Lines, 2)
		for _, line in S.Offers.Vip.Lines do
			Nil(string.find(string.lower(line), "belvédère", 1, true), `VIP : « {line} » sans belvédère`)
		end
		for _, line in S.English.Offers.Vip.Lines do
			Nil(string.find(string.lower(line), "lookout", 1, true), `VIP EN : « {line} » sans belvédère`)
		end
	end)
end
