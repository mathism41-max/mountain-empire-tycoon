--!strict
-- Carnet1.spec : lot 1 du style « Carnet d'Émile » (DEC-076, docs/ui/STYLE_CARNET_EMILE.md) : règles PURES du HUD (UI/CarnetRules : barres de réputation et de niveau, place de Paramètres à côté des boutons de Roblox, plaques du haut, colonne de médaillons et états), contrastes des jetons (UI/CarnetTheme), textes (Strings.Carnet) et clés d'icônes. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Écrite le 2026-12-09, NON exécutée à la livraison (pas d'exécuteur Luau hors de Studio) : `stylua --check` et
-- `rojo build` seulement. À lancer dans Studio : require(game.ServerStorage.UnitTests.RunAll)().
-- Modules client cherchés dans ServerStorage.ClientUI (test.project.json) puis dans StarterPlayerScripts.Client.UI.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, True, Nil = TestKit.Equal, TestKit.Near, TestKit.True, TestKit.Nil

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
	if found == nil and name == "Strings" then
		found = ServerStorage:FindFirstChild("ClientStrings")
	end
	if found == nil or not found:IsA("ModuleScript") then
		warn(`[Carnet1.spec] UI/{name} introuvable : tests ignorés (mapper src/client/UI dans test.project.json)`)
		return nil
	end
	return (require :: any)(found)
end

-- Contraste WCAG entre deux couleurs.
local function luminance(color: Color3): number
	local function channel(c: number): number
		return if c <= 0.04045 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color.R) + 0.7152 * channel(color.G) + 0.0722 * channel(color.B)
end

local function contrast(a: Color3, b: Color3): number
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

return function(test: TestKit.TestFn)
	test("réputation : barre vers la prochaine étoile (seuils DEC-068)", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		local thresholds = Economy.Reputation.Stars
		Equal(#thresholds, 5, "5 étoiles")
		local p = Rules.Reputation(61, 1, thresholds)
		Near(p.share, (61 - 50) / (65 - 50), 1e-6, "1 étoile, 61 : entre 50 et 65")
		Equal(p.nextAt, 65)
		Equal(p.value, 61)
		Equal(p.total, 5)
		Equal(Rules.Reputation(45, 1, thresholds).share, 0, "sous le seuil acquis : barre vide, jamais négative")
		Near(Rules.Reputation(25, 0, thresholds).share, 0.5, 1e-6, "0 étoile : de 0 à 50")
		local full = Rules.Reputation(97, 5, thresholds)
		Equal(full.share, 1, "toutes les étoiles : barre pleine")
		Nil(full.nextAt)
		local missing = Rules.Reputation(nil, nil, thresholds)
		Equal(missing.share, 0, "attribut absent : barre vide")
		Equal(missing.value, 0)
		Equal(missing.stars, 0)
		Equal(Rules.Reputation(0 / 0, 9, thresholds).stars, 5, "étoiles bornées, NaN ignoré")
		Equal(Rules.Reputation(61.4, 1, thresholds).value, 61, "valeur arrondie")
		Equal(Rules.Reputation(61.5, 1, thresholds).value, 62)
	end)

	test("niveau : barre d'XP", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		local share, known = Rules.Level(30, 120)
		Near(share, 0.25, 1e-6)
		True(known)
		share, known = Rules.Level(10, 0)
		Equal(share, 0, "XP du niveau inconnue : vide")
		Equal(known, false)
		Equal((Rules.Level(200, 100)), 1, "bornée à 1")
		Equal((Rules.Level(-5, 100)), 0, "bornée à 0")
	end)

	test("échelle : même formule que le HUD", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		Near(Rules.Scale(1920, 1080, 0, 1), 1.5, 1e-6, "télé 1080p sans barre")
		Near(Rules.Scale(1920, 1080, 58, 1), 1022 / 720, 1e-6, "PC : zone sous la barre de Roblox")
		Near(Rules.Scale(1920, 1080, 0, 1.2), 1.8, 1e-6, "Taille de l'interface 120 %")
		Equal(Rules.Scale(0, 0, 0, 1), 1, "écran pas encore mesuré")
	end)

	test("ligne du haut sans barre de Roblox (console) : zone sûre télé", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		local row = Rules.TopRow(1920, 1080, 1.5, nil)
		Equal(row.mode, "Safe")
		Equal(row.settings.x, 64, "Paramètres dans la zone sûre (5 %)")
		Equal(row.settings.y, 36)
		Equal(row.settings.w, 64)
		-- 4e essai du créateur (2026-12-10) : argent seul au centre (320 × 60) ; niveau puis réputation au bord droit.
		Equal(row.money.x, 640 - 320 / 2, "argent centré")
		Equal(row.money.w, 320, "argent plus grand")
		-- Play du 2026-12-10 (« l'argent en gros ») : plaque 68 de haut, même largeur.
		Equal(row.money.h, 68)
		Equal(row.money.y, 34, "milieu de l'argent = milieu du médaillon (36 + 32 = 34 + 34)")
		Equal(row.reputation.x + row.reputation.w, 1280 - 64, "réputation au bord droit de la zone sûre")
		Equal(row.level.x + row.level.w + 12, row.reputation.x, "niveau juste à gauche de la réputation")
		Equal(row.reputation.y, 46, "réputation et niveau : 44 px, milieu du médaillon")
		Equal(row.stacked, false, "même ligne que l'argent")
		True(row.level.x >= row.money.x + row.money.w + 12, "jamais sur l'argent")
		True(row.bandBottom >= row.money.y + 60, "la bande couvre l'argent")
		True(row.bandBottom >= row.settingsLabel.y + row.settingsLabel.h - 1e-6, "et l'étiquette de Paramètres")
		Equal(row.overflow, false)
		True(row.money.x >= row.settingsLabel.x + row.settingsLabel.w, "jamais sur l'étiquette de Paramètres")
		True(
			row.settingsLabel.y >= row.settings.y + row.settings.h,
			"étiquette SOUS le médaillon (Play du 2026-12-09)"
		)
		Near(Rules.ColumnTop(row, 1.5, 400), row.bandBottom + 18, 1e-6, "console : pas de chat à éviter")
		-- Barre de hauteur nulle (console) : même résultat que sans barre.
		Equal(Rules.TopRow(1920, 1080, 1.5, { x = 0, y = 0, w = 1920, h = 0 }).mode, "Safe")
	end)

	test("ligne du haut avec la barre de Roblox : Paramètres aligné sur ses boutons", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		local s = 1022 / 720
		local row = Rules.TopRow(1920, 1080, s, { x = 200, y = 0, w = 1500, h = 58 })
		Equal(row.mode, "Topbar")
		Near(row.settings.x * s, 200 + 12, 1e-6, "juste après la zone des boutons de Roblox")
		Near(row.settings.w * s, 44, 1e-6, "même taille que les boutons de Roblox")
		Near((row.settings.y + row.settings.h / 2) * s, 29, 1e-6, "même ligne (milieu de la barre)")
		True(row.settings.y * s >= 4 - 1e-6, "jamais coupé en haut de l'écran (Play du 2026-12-09)")
		True(row.settingsLabel.y >= row.settings.y + row.settings.h, "étiquette sous le médaillon")
		Near(Rules.ColumnTop(row, s, 400), 400 / s + 12, 1e-6, "colonne sous la fenêtre du chat")
		Near(Rules.ColumnTop(row, s, nil), row.bandBottom + 18, 1e-6, "chat absent : sous la bande")
		True(
			Rules.TopRow(1920, 1080, s, { x = 200, y = 0, w = 1500, h = 30 }).settings.y * s >= 4 - 1e-6,
			"barre basse"
		)
		True(row.money.y >= 4, "plaques jamais collées au bord")
		True(row.money.x >= row.settings.x + row.settings.w, "plaques à droite de Paramètres")
		True(row.reputation.x + row.reputation.w <= 1700 / s + 1e-6, "réputation dans la barre de Roblox")
		True(row.level.x >= row.money.x + row.money.w + 12 - 1e-6, "niveau jamais sur l'argent")
		-- Zone libre trop étroite : signalé (à voir en Play), jamais d'erreur.
		Equal(Rules.TopRow(1920, 1080, s, { x = 600, y = 0, w = 100, h = 58 }).overflow, true)
		-- Taille d'interface 200 % (échelle 3) : pas la place à droite de l'argent -> 2e rangée, sous l'argent, à droite.
		local big = Rules.TopRow(1920, 1080, 3, nil)
		Equal(big.stacked, true)
		True(big.reputation.y >= big.money.y + big.money.h, "2e rangée sous l'argent")
		Near(big.reputation.x + big.reputation.w, 1920 / 3 - 64, 1e-6, "alignée à droite")
		True(big.bandBottom >= big.reputation.y + 44, "la bande couvre la 2e rangée")
	end)

	test("colonne gauche : ordre, resserrement, médaillons cachés", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		local keys = Rules.ColumnKeys(false)
		Equal(#keys, 5)
		Equal(keys[1], "Gift", "sans Boutique : le cadeau du jour prend sa case")
		Equal(keys[2], "Build")
		Equal(keys[3], "Map")
		Equal(keys[4], "Station")
		Equal(keys[5], "Journal")
		Equal(Rules.ColumnKeys(true)[1], "Shop")
		Equal(Rules.ColumnOrder[1], "Shop", "ordre de référence intact (ColumnKeys copie)")
		Equal(Rules.SlotHeight(64), 64 + 7 + 22, "médaillon + écart + étiquette")
		-- Test PS5 du créateur (2026-12-10) : médaillons de la colonne 64 -> 72 (CarnetTheme.Sizes.ColumnMedallion).
		local slot = Rules.SlotHeight(72)
		Equal(slot, 72 + 8 + 22, "médaillon + écart (10 % arrondi au-dessus) + étiquette")
		True(Rules.LabelGapShare >= 0.07, "la pastille de touche (6 % de débord) ne touche pas l'étiquette")
		local layout = Rules.Column(keys, 100, 720)
		Equal(layout.diameter, 72, "5 × 102 + 4 × 10 = 550 <= 560 : taille pleine")
		Equal(layout.tops.Gift, 100, "commence au haut donné (sous la bande et le chat)")
		Equal(layout.tops.Build - layout.tops.Gift, slot + 10, "pas normal")
		Equal(layout.overflow, false)
		local low = Rules.Column(keys, 100, 600)
		Equal(low.diameter, 56, "écran bas : écart réduit puis diamètre réduit")
		Equal(low.tops.Build - low.tops.Gift, Rules.SlotHeight(56) + 4)
		Equal(low.overflow, false)
		local tiny = Rules.Column(keys, 100, 360)
		Equal(tiny.diameter, 48, "jamais sous 48 px")
		Equal(tiny.overflow, true, "signalé, jamais d'erreur")
		local three = Rules.Column({ "Gift", "Station", "Journal" }, 100, 720)
		Equal(three.tops.Station - three.tops.Gift, slot + 10, "médaillon caché : la colonne se resserre sans trou")
		Nil(three.tops.Map)
		Equal(next(Rules.Column({}, 100, 720).tops), nil, "aucun médaillon")
		Equal(Rules.ColumnCenterX(), 64 + 150 / 2, "l'étiquette la plus large tient dans la zone sûre")
	end)

	test("médaillons : états (verrou de Construire avant le carnet d'Émile)", function()
		local Rules = clientModule("CarnetRules")
		if Rules == nil then
			return
		end
		Equal(Rules.MedallionState("Build", true, "Awakening"), "Locked")
		Equal(Rules.MedallionState("Build", true, nil), "Locked", "phase inconnue : verrouillé, jamais ouvert")
		Equal(Rules.MedallionState("Build", true, "FreeBuild"), "Normal")
		Equal(Rules.MedallionState("Map", false, "FreeBuild"), "Hidden", "sans action : caché")
		Equal(Rules.MedallionState("Gift", true, "Awakening"), "Normal")
		-- DEC-156 point 5 : Boutique cachée tant que le 1er cadeau n'est pas ouvert (DailyStreak = 0), puis montrée.
		Equal(Rules.MedallionState("Gift", true, "FreeBuild", 0), "Hidden", "1er cadeau pas ouvert : caché")
		Equal(Rules.MedallionState("Gift", true, "FreeBuild", 1), "Normal", "après le 1er cadeau")
		Equal(Rules.MedallionState("Gift", true, "FreeBuild", nil), "Normal", "série inconnue : comme avant")
		Equal(Rules.MedallionState("Build", true, "FreeBuild", 0), "Normal", "la série ne touche que la Boutique")
		Equal(Rules.LabelWidth("CARTE"), 5 * 11 + 20)
		Equal(Rules.LabelWidth("AMÉLIORATIONS"), 150, "bornée à la largeur maximale")
		Equal(Rules.SkiersKey(0), "SkiersOne", "« 0 skieur » au singulier")
		Equal(Rules.SkiersKey(1), "SkiersOne")
		Equal(Rules.SkiersKey(2), "SkiersMany")
	end)

	test("jetons : contrastes lisibles (WCAG 4,5:1 texte, 3:1 bord sur la neige)", function()
		local Theme = clientModule("CarnetTheme")
		if Theme == nil then
			return
		end
		local K = Theme.Colors
		for name, ink in { Ink = K.Ink, InkSoft = K.InkSoft, GoldInk = K.GoldInk, ForestInk = K.ForestInk } do
			True(contrast(ink, K.Paper) >= 4.5, `{name} sur Papier`)
		end
		True(contrast(K.RedInk, K.Paper) >= 4.5, "RedInk sur Papier")
		True(contrast(K.LockedInk, K.Paper) >= 4.5, "LockedInk sur Papier")
		True(contrast(K.Ink, K.PaperShade) >= 4.5, "Ink sur le bas du dégradé")
		True(contrast(K.Stitch, K.Leather) >= 4.5, "texte crème des cartouches sur le cuir")
		True(contrast(K.Gold, K.Leather) >= 4.5, "or sur le cuir")
		True(contrast(K.Leather, Color3.fromHex("F4F7FB")) >= 3, "bord de cuir visible sur la neige")
		True(Theme.TextSizes.Label >= Theme.TextSizes.Floor, "étiquettes au plancher de 18")
		True(Theme.Sizes.SafeX == 64 and Theme.Sizes.SafeY == 36, "zone sûre télé 5 %")
	end)

	test("message, carte de retour, sous-améliorations : encres et pastilles Carnet (2026-12-09)", function()
		local Theme = clientModule("CarnetTheme")
		local MessageCard = clientModule("MessageCard")
		local StepBar = clientModule("StepBar")
		local Kit = clientModule("CarnetKit")
		local Icons = clientModule("Icons")
		if Theme == nil or MessageCard == nil or StepBar == nil or Kit == nil or Icons == nil then
			return
		end
		local K = Theme.Colors
		local snow = Color3.fromHex("F4F7FB")
		-- Message (UI/MessageCard) : titre de la famille et texte à l'encre lisibles sur le papier, signet visible.
		for _, kind in { "Success", "Error", "Story", "Objective", "Progress", "Money", "Info", "Inconnue" } do
			local accent, icon = MessageCard.Style(kind)
			local titleInk, bodyInk = MessageCard.Ink(kind)
			True(contrast(titleInk, K.Paper) >= 4.5, `titre {kind} sur le papier`)
			True(contrast(titleInk, K.PaperLight) >= 4.5, `titre {kind} sur le haut du papier`)
			True(contrast(bodyInk, K.Paper) >= 4.5, `texte {kind} sur le papier`)
			True(contrast(accent, K.Paper) >= 3, `signet {kind} visible (3:1, élément graphique)`)
			True(Icons.Has(icon), `icône {kind}`)
		end
		local _, refused = MessageCard.Ink("Info", "error")
		Equal(refused, K.RedInk, "refus : texte en rouge d'encre")
		local _, plain = MessageCard.Ink("Info")
		Equal(plain, K.Ink, "message ordinaire : encre")
		True(contrast(K.LeatherDark, snow) >= 3, "bord de cuir du message visible sur la neige")
		-- Boutons des fenêtres (carte de retour, sous-améliorations) : texte à l'encre sur chaque fond.
		for name, face in Kit.ButtonColors do
			True(contrast(K.Ink, face) >= 4.5, `encre sur le bouton {name}`)
		end
		True(contrast(K.Ink, K.RepFill) >= 4.5, "texte de la barre de niveau sur l'or")
		True(contrast(K.Stitch, K.LeatherDark) >= 4.5, "titre de l'enseigne (fil sur cuir foncé)")
		-- Pastilles des sous-améliorations = celles du carrousel (palette « Carnet ») : plein et vide bien distincts.
		local full = StepBar.CellStyle(true, true, "Carnet")
		local empty = StepBar.CellStyle(false, true, "Carnet")
		Equal(full.color, K.GoldDeep, "pastille pleine : or foncé")
		Equal(empty.color, K.PaperShade, "pastille vide : papier ombré")
		True(empty.strokeOn and empty.stroke == K.Leather, "pastille vide cerclée de cuir")
		True(contrast(full.color, empty.color) >= 1.5, "plein et vide distincts sans la couleur (luminosité)")
		Equal(StepBar.CounterColor(true, "Carnet"), K.ForestInk, "ligne complète : encre verte")
		Equal(StepBar.CounterColor(false, "Carnet"), K.GoldInk, "compteur : or d'encre")
		True(contrast(K.GoldInk, K.Paper) >= 4.5, "compteur « 12 / 20 » lisible sur la cartouche")
	end)

	test("cadeau du jour, invite, planche : style Carnet lisible (lot 3, 2026-12-09)", function()
		local Theme = clientModule("CarnetTheme")
		local Rules = clientModule("CarnetRules")
		if Theme == nil or Rules == nil then
			return
		end
		local K = Theme.Colors
		-- Jour du jour prêt : contour or foncé épais et carte soulevée ; jour pris : papier ombré ; jour 7 : laiton.
		local today = Rules.DayCard(false, true, true, false)
		Equal(today.edge, K.GoldDeep, "jour du jour : or foncé")
		Equal(today.thickness, 4, "jour du jour : contour épais")
		Equal(today.scale, 1.08, "jour du jour prêt : soulevé")
		Equal(Rules.DayCard(false, true, false, false).scale, 1, "pas encore prêt : pas soulevé")
		local taken = Rules.DayCard(true, false, false, false)
		Equal(taken.face, K.PaperShade, "jour pris : papier ombré")
		Equal(taken.edge, K.Leather, "jour pris : bord de cuir")
		local big = Rules.DayCard(false, false, false, true)
		Equal(big.edge, K.Brass, "jour 7 : bord de laiton")
		Equal(big.titleInk, K.GoldInk, "jour 7 : titre en or d'encre")
		for _, card in { today, taken, big, Rules.DayCard(false, false, false, false) } do
			True(contrast(card.titleInk, card.face) >= 4.5, "titre du jour lisible sur sa carte")
			True(contrast(K.Ink, card.face) >= 4.5, "contenu du jour lisible sur sa carte")
			True(contrast(card.edge, card.face) >= 1.5, "bord visible sur la carte")
		end
		True(contrast(K.Ink, K.LevelFillLight) >= 4.5, "coche des jours pris (encre sur vert clair)")
		-- Invite, prochain achat, objectif : prêt en vert d'encre, sinon encre douce, sur le papier.
		True(contrast(K.ForestInk, K.PaperLight) >= 4.5, "prix prêt sur le haut du papier")
		True(contrast(K.InkSoft, K.PaperShade) >= 4.5, "verbe pas prêt sur le bas du papier")
		True(contrast(K.Stitch, K.LeatherDark) >= 4.5, "indice « Passer » des cinématiques (fil sur cuir sombre)")
	end)

	test("textes et icônes du carnet", function()
		local Strings = clientModule("Strings")
		local Icons = clientModule("Icons")
		local Rules = clientModule("CarnetRules")
		if Strings == nil or Icons == nil or Rules == nil then
			return
		end
		local C = Strings.Carnet
		for _, key in { "Shop", "Gift", "Build", "Map", "Station", "Journal", "Settings" } do
			local text = C.Medallions[key]
			True(typeof(text) == "string" and text ~= "", `étiquette {key}`)
			True((utf8.len(text) or 99) <= 13, `étiquette {key} : 13 caractères au plus`)
		end
		-- Créateur (2026-12-12) : skieurs retirés du HUD, lus dans Ma station (onglet Station).
		True(C.Tabs.SkiersMany == nil and C.Tabs.SkiersOne == nil, "plus de cartouche « N SKIEURS »")
		local St = Strings.MenusV2.Station
		Equal(Strings.Fill(St.SkiersMany, { n = 21 }), "21 skieurs dans ta station")
		Equal(Strings.Fill(St.SkiersOne, { n = 1 }), "1 skieur dans ta station")
		Equal(Strings.Fill(C.Tabs.Xp, { xp = 120, needed = 300 }), "120 / 300 XP")
		Equal(Strings.Fill(C.Level, { level = 14 }), "NIV. 14")
		True(#C.BuildLocked <= 120, "raison du verrou : une carte de message")
		for _, key in
			{ "MoneyCoin", "Boutique", "Map", "Gift", "Build", "Station", "Journal", "Settings", "Star", "Lock" }
		do
			True(Icons.Has(key), `icône {key}`)
		end
		Equal(
			Icons.Get("MoneyCoin").drawn,
			"Banknote",
			"argent = billet vert (créateur, 2026-12-09), provisoire avant l'image de l'Art"
		)
	end)
end
