--!strict
-- R15Clips.spec : animations R15 de l'Art branchées (2026-12-10, DEC-115, DEC-117 ; fiche docs/reports/import-animations-r15-2026-12-10.md) : identifiants publiés, priorités de lecture, repli sur les animations par défaut de Roblox, clip de la file sur les skis, vitesses Walk et Ski, gestes de Marcel, geste de Steve après le serrage du boulon (cinématique de l'héritage). Propriétaire : lead-luau-developer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CharacterRigs = require(Shared.Config.CharacterRigs)
local HeritageCinematic = require(Shared.Config.HeritageCinematic)
local HeritageRules = require(Shared.Utilities.HeritageCinematicRules)
local R15Rules = require(Shared.Utilities.R15Rules)
local VisitorMotion = require(Shared.Utilities.VisitorMotion)
local TestKit = require(script.Parent.TestKit)

local Equal, Near, Nil, True = TestKit.Equal, TestKit.Near, TestKit.Nil, TestKit.True

-- Identifiants de la fiche (« Résultat de la publication », Studio Director, 2026-12-10).
local PUBLISHED: { [string]: number } = {
	Ski = 120861174343907,
	Queue = 129782280033901,
	Idle = 77464981577201,
	Walk = 81640905982415,
	Wave = 81336351163413,
	Sit = 96784273433210,
}

return function(test: TestKit.TestFn)
	test("R15 : les 6 clips de l'Art sont branchés (identifiants publiés, non nuls)", function()
		local clips = CharacterRigs.Clips :: { [string]: number }
		for clip, id in PUBLISHED do
			Equal(clips[clip], id, `{clip} : identifiant de la fiche`)
			True(R15Rules.ClipAsset(clips[clip]) ~= nil, `{clip} : identifiant jouable`)
		end
		True((clips.Run or 0) > 0, "Run déjà publié")
		local available: { [string]: boolean } = {}
		for clip in clips do
			local primary = R15Rules.ClipSources(clip)
			available[clip] = primary ~= nil
		end
		for _, clip in { "Idle", "Walk", "Run", "Sit", "Ski", "Wave", "Queue" } do
			Equal(R15Rules.Resolve(clip :: any, available), clip, `{clip} joue son propre clip`)
		end
	end)

	test("R15 : chaque clip garde la priorité de son fichier (plus de Core imposé)", function()
		Equal(R15Rules.Priority("Ski"), "Movement")
		Equal(R15Rules.Priority("Walk"), "Movement")
		Equal(R15Rules.Priority("Run"), "Movement")
		Equal(R15Rules.Priority("Queue"), "Idle")
		Equal(R15Rules.Priority("Idle"), "Idle")
		Equal(R15Rules.Priority("Sit"), "Idle")
		Equal(R15Rules.Priority("Wave"), "Action")
		Equal(R15Rules.Priority("Inconnu"), "Core", "clip inconnu : Core")
		for clip in CharacterRigs.Clips :: { [string]: number } do
			True(R15Rules.Priority(clip) ~= "Core", `{clip} : priorité de l'Art`)
		end
		Equal(R15Rules.Looped("Wave"), false, "salut joué une fois")
		for _, clip in { "Idle", "Walk", "Run", "Sit", "Ski", "Queue" } do
			Equal(R15Rules.Looped(clip), true, `{clip} en boucle`)
		end
	end)

	test("R15 : repli sur les animations par défaut de Roblox si un clip Blender ne se charge pas", function()
		local defaults = CharacterRigs.DefaultClips :: { [string]: string }
		for _, clip in { "Idle", "Walk", "Sit", "Wave" } do
			local primary, backup = R15Rules.ClipSources(clip)
			Equal(primary, R15Rules.ClipAsset(PUBLISHED[clip]), `{clip} : Blender d'abord`)
			Equal(backup, defaults[clip], `{clip} : défaut de Roblox en repli`)
		end
		for _, clip in { "Ski", "Queue" } do
			local primary, backup = R15Rules.ClipSources(clip)
			True(primary ~= nil, `{clip} : Blender`)
			Nil(backup, `{clip} : pas de défaut Roblox`)
			-- sans le clip Blender (chargement raté) : ClipFallback, puis Idle
			Equal(R15Rules.Resolve(clip :: any, { Idle = true }), "Idle", `{clip} : repli Idle`)
		end
		local primary, backup = R15Rules.ClipSources("Inconnu")
		Nil(primary)
		Nil(backup)
		-- Délai de chargement : une piste vide n'est déclarée ratée qu'après LoadTimeoutSeconds.
		local timeout = CharacterRigs.LoadTimeoutSeconds
		True(timeout >= 3 and timeout <= 20, "délai raisonnable")
		Equal(R15Rules.LoadFailed(0, timeout - 0.1), false, "encore en chargement")
		Equal(R15Rules.LoadFailed(0, timeout), true, "toujours vide : raté")
		Equal(R15Rules.LoadFailed(2, timeout + 50), false, "chargée : jamais ratée")
		Equal(R15Rules.LoadFailed(0 / 0, timeout + 1), true, "durée illisible : ratée")
		Equal(R15Rules.LoadFailed(0, 0 / 0), false, "âge illisible : on attend")
	end)

	test(
		"R15 (QA S2-1, S2-2) : préchargement lent réessayé, délai après le préchargement, rigs rejoués",
		function()
			Equal(R15Rules.PreloadVerdict("Success"), "Loaded")
			Equal(R15Rules.PreloadVerdict("Failure"), "Refused", "refus définitif")
			Equal(R15Rules.PreloadVerdict("TimedOut"), "Retry", "connexion lente : nouvel essai, pas d'abandon")
			Equal(R15Rules.PreloadVerdict("Loading"), "Pending")
			Equal(R15Rules.PreloadVerdict(nil), "Pending")
			local timeout = CharacterRigs.LoadTimeoutSeconds
			Equal(R15Rules.TrackTimedOut(0, 100, 0, true, nil), false, "préchargement en cours : jamais raté")
			Equal(
				R15Rules.TrackTimedOut(0, timeout, 0, false, nil),
				true,
				"sans préchargement : délai depuis la piste"
			)
			Equal(R15Rules.TrackTimedOut(0, timeout, 0, false, 5), false, "délai depuis la fin du préchargement")
			Equal(R15Rules.TrackTimedOut(0, 5 + timeout, 0, false, 5), true, "toujours vide après le préchargement")
			Equal(R15Rules.TrackTimedOut(1.2, 1000, 0, false, 5), false, "chargée")
			Equal(R15Rules.TrackTimedOut(0, 0 / 0, 0, false, nil), false, "heure illisible : on attend")
			local first = R15Rules.PreloadRetryDelay(1)
			True(first ~= nil and first > 0, "1er nouvel essai prévu")
			local last = #CharacterRigs.PreloadRetrySeconds
			True(last >= 3, "plusieurs essais")
			for attempt = 2, last do
				True(
					(R15Rules.PreloadRetryDelay(attempt) :: number) >= R15Rules.PreloadRetryDelay(attempt - 1) :: number,
					"délais croissants"
				)
			end
			Nil(R15Rules.PreloadRetryDelay(last + 1), "bornés")
			Nil(R15Rules.PreloadRetryDelay(0))
			Nil(R15Rules.PreloadRetryDelay(0 / 0))
			True(R15Rules.ShouldReplay("Queue", "Queue", "Queue"), "rig qui joue le clip basculé")
			True(R15Rules.ShouldReplay("Idle", "Queue", "Queue"), "rig qui joue le repli : clip de l'Art rétabli")
			True(not R15Rules.ShouldReplay("Walk", "Walk", "Queue"), "autre clip : rien")
			True(not R15Rules.ShouldReplay(nil, "Queue", "Queue"), "pose figée (au loin) : rien")
			-- Relecture QA 2, S2-3 : piste vide dont le délai est constaté = périmée (rechargée, jamais reprise).
			Equal(R15Rules.StaleTrack(0, false), true, "vide, surveillance finie : périmée")
			Equal(R15Rules.StaleTrack(0, true), false, "vide mais encore surveillée : on attend")
			Equal(R15Rules.StaleTrack(1.4, false), false, "chargée : reprise")
			Equal(R15Rules.StaleTrack(0 / 0, false), true, "durée illisible : rechargée")
			-- S3-11 : tours de surveillance gelés pendant le préchargement ; TimedOut pose le repli temporaire.
			Equal(R15Rules.WatchRound(3, true), 3, "préchargement en cours : le tour ne compte pas")
			Equal(R15Rules.WatchRound(3, false), 4)
			local round = 1
			for _ = 1, 50 do
				round = R15Rules.WatchRound(round, true)
			end
			Equal(round, 1, "préchargement long : la surveillance ne s'épuise pas")
			Equal(R15Rules.TimedOutAction(true, false), "Fallback", "clip de l'Art en place : repli tout de suite")
			Equal(R15Rules.TimedOutAction(false, false), "Retry", "repli déjà posé : nouvel essai seul")
			Equal(R15Rules.TimedOutAction(true, true), "Retry", "clip refusé : jamais un 2e repli")
		end
	)

	test("R15 lot 2 : 5 clips publiés branchés, Run v2, priorités et boucles de la fiche", function()
		local clips = CharacterRigs.Clips :: { [string]: number }
		Equal(clips.FallGetUp, 81192712841358)
		Equal(clips.TBarRide, 72677962707352)
		Equal(clips.ColdRubHands, 122655637224481)
		Equal(clips.DrinkCocoa, 85313865656269)
		Equal(clips.TicketHandover, 81708244646528)
		Equal(clips.Run, 130293876439351, "Run v2 (pied à plat) remplace 139197620090947")
		Equal(R15Rules.Priority("FallGetUp"), "Action")
		Equal(R15Rules.Priority("TBarRide"), "Movement")
		Equal(R15Rules.Priority("ColdRubHands"), "Action")
		Equal(R15Rules.Priority("DrinkCocoa"), "Idle", "même priorité qu'Idle : le remplace")
		Equal(R15Rules.Priority("TicketHandover"), "Action")
		for _, clip in { "FallGetUp", "ColdRubHands", "TicketHandover", "Wave" } do
			Equal(R15Rules.Looped(clip), false, `{clip} joué une fois`)
		end
		Equal(R15Rules.Looped("TBarRide"), true)
		Equal(R15Rules.Looped("DrinkCocoa"), true)
		-- Chaque clip garde un repli (clip de l'Art refusé) : la scène d'avant.
		Equal(R15Rules.Resolve("TBarRide", { Ski = true, Idle = true }), "Ski", "perche : glisse")
		Equal(R15Rules.Resolve("DrinkCocoa", { Idle = true }), "Idle", "chocolat : attente")
		for _, clip in { "FallGetUp", "ColdRubHands", "TicketHandover" } do
			Equal(R15Rules.Resolve(clip :: any, { Idle = true }), "Idle", `{clip} : repli Idle`)
		end
		Equal(R15Rules.NpcClip("DrinkCocoa"), "DrinkCocoa", "clip connu des PNJ")
	end)

	test("R15 lot 2 : clip par étape, chute rare qui repart sans saut, perche jusqu'au câble, forfait", function()
		Equal(R15Rules.StageClip("Ski", true, false), "TBarRide", "à la perche")
		Equal(R15Rules.StageClip("Sit", true, false), "Sit", "télésiège : assis")
		Equal(R15Rules.StageClip("Idle", false, true), "DrinkCocoa", "buvette à l'arrêt")
		Equal(R15Rules.StageClip("Walk", false, true), "Walk", "buvette en marchant : marche")
		Equal(R15Rules.StageClip("Ski", false, false), "Ski")
		local fall = CharacterRigs.Lot2.Fall
		local length = CharacterRigs.Lot2.OneShots.FallGetUp
		True(fall.ChanceShare > 0 and fall.ChanceShare <= 0.1, "chute rare (au plus une descente sur 10)")
		Equal(R15Rules.FallStarts(0, 0.3, 60), true, "tirage bas, milieu de piste, descente longue")
		Equal(R15Rules.FallStarts(fall.ChanceShare, 0.3, 60), false, "tirage au-dessus de la part")
		Equal(R15Rules.FallStarts(0, 0.05, 60), false, "trop tôt")
		Equal(R15Rules.FallStarts(0, 0.9, 60), false, "trop près du bas")
		Equal(R15Rules.FallStarts(0, 0.3, 5), false, "pas le temps de se relever et de repartir")
		Equal(R15Rules.FallStarts(0 / 0, 0.3, 60), false, "NaN")
		Equal(R15Rules.FallShownProgress(0.5, 0.3, 1), 0.3, "assis : avancement figé")
		Equal(R15Rules.FallShownProgress(0.5, 0.3, length), 0.3, "se relève : repart de sa place (aucun saut)")
		Near(R15Rules.FallShownProgress(0.5, 0.3, length + fall.RecoverSeconds), 0.5, 1e-9, "a rattrapé sa place")
		local mid = R15Rules.FallShownProgress(0.5, 0.3, length + fall.RecoverSeconds / 2)
		True(mid > 0.3 and mid < 0.5, "rattrapage progressif")
		Equal(R15Rules.FallShownProgress(0.5, 0.3, 0 / 0), 0.5, "durée illisible : avancement réel")
		-- Relecture QA 2, S3-16 : descente accélérée : écart refermé avant la fin de l'étape, sans saut.
		Near(R15Rules.FallShownProgress(1, 0.3, 0.5), 1, 1e-9, "fin d'étape pendant la chute : à sa place")
		Near(
			R15Rules.FallShownProgress(1, 0.3, length + 0.1),
			1,
			1e-9,
			"fin d'étape au début du rattrapage : à sa place"
		)
		local previous = 0.3
		for i = 1, 70 do
			local t = 0.3 + 0.7 * i / 70
			local shown = R15Rules.FallShownProgress(t, 0.3, length + 0.2)
			True(shown >= previous - 1e-9, "avancement montré jamais en arrière")
			True(shown - previous <= 0.06, "aucun saut de position")
			previous = shown
		end
		Equal(R15Rules.FallShownProgress(0.2, 0.3, 1), 0.2, "avant le point de chute : avancement réel")
		Equal(R15Rules.CanFall(true, true, true, true), true)
		Equal(R15Rules.CanFall(true, false, true, true), false, "rig gelé par le budget : jamais de chute")
		Equal(R15Rules.CanFall(false, true, true, true), false)
		Equal(R15Rules.CanFall(true, true, false, true), false, "loin de la caméra")
		Equal(R15Rules.CanFall(true, true, true, false), false, "clip pas jouable")
		local tbar = CharacterRigs.Lot2.TBar
		Equal(R15Rules.TBarCableHeight(0, 200), tbar.StationCable, "gare aval")
		Equal(R15Rules.TBarCableHeight(200, 200), tbar.StationCable, "gare amont")
		Equal(R15Rules.TBarCableHeight(100, 200), tbar.PylonCable, "entre les pylônes")
		True(tbar.PylonCable >= 12 and tbar.PylonCable <= 12.3, "câble de la fiche : 12 à 12,3 studs")
		-- Fiche : pivot à 1,16 stud de la neige, câble à 12 : tige = (12 - 1,16) / cos 36° ≈ 13,4 studs (> 5 de l'Art).
		local stem = R15Rules.TBarStemLength(12, 1.16)
		Near(stem, (12 - 1.16) / math.cos(math.rad(36)), 1e-9, "tige allongée jusqu'au câble")
		True(stem > 5, "plus longue que la perche de 5 studs : le skieur ne flotte pas")
		Near(1.16 + stem * math.cos(math.rad(tbar.TiltDegrees)), 12, 1e-9, "le haut de la tige touche le câble")
		Equal(R15Rules.TBarStemLength(0, 1.16), tbar.MinStem, "câble trop bas : longueur minimale")
		Equal(R15Rules.TBarStemLength(0 / 0, 1), tbar.MinStem, "NaN")
		local ticket = CharacterRigs.Lot2.Ticket
		Equal(R15Rules.TicketShown(ticket.ShowFrom - 0.01), false, "pas encore pris sur la pile")
		Equal(R15Rules.TicketShown(1.3), true, "tendu au client")
		Equal(R15Rules.TicketShown(ticket.ShowTo), false, "pris par le client")
		local marks = R15Rules.MarksBetween(fall.PuffAt, 0.4, 0.5)
		Equal(#marks, 1, "bouffée du bassin à 0,47 s")
		Equal(#R15Rules.MarksBetween(fall.PuffAt, 0, 3.2), #fall.PuffAt, "toutes les bouffées une fois")
		Equal(#R15Rules.MarksBetween(fall.PuffAt, 1, 1), 0, "rien sans avancer")
	end)

	test("R15 : glisse Ski sur les pistes, piétinement Queue dans la file (même sur les skis)", function()
		local function clip(patch: { [string]: any }): string
			local state = { seated = false, onSkis = false, walking = false, gesture = nil, queued = false } :: any
			for key, value in patch do
				state[key] = value
			end
			return R15Rules.Clip(state)
		end
		Equal(clip({ onSkis = true }), "Ski", "descente")
		Equal(clip({ onSkis = true, queued = true }), "Queue", "file du téléski, skis aux pieds")
		Equal(clip({ onSkis = true, queued = true, gesture = "Wave" }), "Wave", "salut dans la file")
		Equal(clip({ onSkis = true, queued = true, gesture = "Rub" }), "Queue")
		Equal(clip({ queued = true }), "Queue", "file à pied")
		Equal(clip({ queued = true, walking = true }), "Walk", "on avance dans la file à pied")
		Equal(clip({ seated = true, onSkis = true, queued = true }), "Sit", "assis passe avant tout")
		Equal(HeritageCinematic.Queue.Clip, "Queue", "file de la cinématique de l'héritage")
	end)

	test("R15 : Walk à 4 studs/s (Walk_R15 avance à 3,98), Ski au rythme des virages", function()
		Equal(CharacterRigs.WalkClipSpeed, 4)
		Near(R15Rules.WalkSpeed(3.98), 1, 0.01, "pieds sans glisse à vitesse 1")
		Near(R15Rules.WalkSpeed(6), 1.5, 1e-9)
		True(CharacterRigs.RunSpeedMin > CharacterRigs.WalkClipSpeed)
		-- Ski : un balancement par boucle de 2 s = un virage complet (VisitorMotion.CarveWavelength studs).
		Near(CharacterRigs.SkiClipSpeed * 2, VisitorMotion.CarveWavelength, 1e-9, "rythme calé sur les virages")
		Equal(R15Rules.SkiSpeed(CharacterRigs.SkiClipSpeed), 1)
		Equal(R15Rules.SkiSpeed(20), 1.2, "skieur de la piste (8 m/s x 2,5 studs/m)")
		Equal(R15Rules.SkiSpeed(1000), 1.3, "borné haut")
		Equal(R15Rules.SkiSpeed(1), 0.75, "borné bas (remontée lente)")
		Equal(R15Rules.SkiSpeed(0 / 0), 1)
		Equal(R15Rules.SkiSpeed(-3), 1)
		for v = 1, 60 do
			local speed = R15Rules.SkiSpeed(v)
			Near(speed * 20, math.floor(speed * 20 + 0.5), 1e-9, `pas de 0,05 ({v} studs/s)`)
		end
	end)

	test("R15 : gestes de Marcel publiés (montrer, tendre le coffre, applaudir)", function()
		local expected: { [string]: number } =
			{ Marcel_Point = 90148651370417, Marcel_OfferChest = 70921049691564, Marcel_Clap = 83298561386070 }
		for name, id in expected do
			local asset, spec = R15Rules.GestureAsset(name)
			assert(spec, `geste {name}`)
			Equal(spec.id, id, `{name} : identifiant de la fiche`)
			Equal(asset, `rbxassetid://{string.format("%d", id)}`)
		end
		local _, offer = R15Rules.GestureAsset("Marcel_OfferChest")
		assert(offer)
		Equal(offer.hold, 1.8, "coffre tenu tendu à 1,8 s")
		Equal(offer.looped, false)
		local _, clap = R15Rules.GestureAsset("Marcel_Clap")
		assert(clap)
		Equal(clap.looped, true, "applaudit en boucle")
		True(clap.maxSeconds ~= nil and clap.maxSeconds >= 2 and clap.maxSeconds <= 3, "2 à 3 s au plus")
		local _, point = R15Rules.GestureAsset("Marcel_Point")
		assert(point)
		Equal(point.looped, false)
		Nil(point.hold, "revient au repos")
		local none, noSpec = R15Rules.GestureAsset("Danse")
		Nil(none)
		Nil(noSpec)
	end)

	test("Héritage : Steve se penche puis regarde la ligne après le serrage, pose finale tenue", function()
		local bolt = HeritageCinematic.BoltR15
		local animations = HeritageCinematic.Animations
		True(HeritageRules.Published(animations, bolt.After), "geste After publié")
		Equal((animations[bolt.After] :: any).assetId, 92360780603140, "identifiant de la fiche")
		local plays = HeritageRules.BoltPlays(bolt, animations)
		assert(plays, "serrage Blender actif")
		Equal(#plays, 2, "serrage puis geste After")
		Equal(plays[2].gesture, bolt.After)
		Near(bolt.AfterFrom - bolt.From, 4, 1e-9, "après une boucle complète du serrage (4 s)")
		Near(bolt.AfterTo - bolt.AfterFrom, animations[bolt.After].length, 1e-9, "vitesse naturelle")
		local shot2 = HeritageCinematic.Shots[2]
		True(bolt.AfterFrom > shot2.from and bolt.AfterTo <= shot2.to, "dans le plan 2")
		-- Pose : serrage avant, geste après, pose finale (4,0 s) tenue jusqu'à la coupe et au-delà.
		local index, pose = HeritageRules.GesturePose(plays, animations, bolt.AfterFrom - 0.1)
		Equal(index, 1, "encore le serrage")
		index, pose = HeritageRules.GesturePose(plays, animations, bolt.AfterFrom + 2)
		Equal(index, 2)
		Near(pose, 2, 1e-6, "vitesse naturelle")
		index, pose = HeritageRules.GesturePose(plays, animations, bolt.AfterTo + 3)
		Equal(index, 2)
		Near(pose, 4, 1e-6, "pose finale tenue")
		-- Sans le geste After publié : serrage seul, comme avant.
		local without = table.clone(animations) :: any
		without[bolt.After] = { id = "", assetId = 0, length = 4, from = 0, to = 4 }
		local alone = HeritageRules.BoltPlays(bolt, without)
		assert(alone)
		Equal(#alone, 1, "serrage seul")
		local noBolt = table.clone(animations) :: any
		noBolt[bolt.Gesture] = { id = "", assetId = 0, length = 4, from = 0, to = 4 }
		Nil(HeritageRules.BoltPlays(bolt, noBolt), "pas de serrage Blender : poses calculées")
	end)

	test("Héritage : les cliquets se taisent pendant que Steve se penche (plan 2 seulement)", function()
		local cfg = HeritageCinematic
		local muted = HeritageRules.FoleyMuted(cfg.Foley, cfg.BoltR15, cfg.Animations)
		local count = 0
		for index in muted do
			local hit = cfg.Foley[index]
			Equal(hit.sound, "Ratchet")
			True(hit.at >= cfg.BoltR15.AfterFrom and hit.at < cfg.BoltR15.AfterTo, `cliquet à {hit.at} s`)
			count += 1
		end
		Equal(count, 2, "les deux derniers cliquets de Steve (12,4 et 14,0 s)")
		for index, hit in cfg.Foley do
			if hit.sound == "Ratchet" and hit.at < cfg.BoltR15.AfterFrom then
				Nil(muted[index], `cliquet du serrage à {hit.at} s gardé`)
			end
			if hit.sound == "Ratchet" and hit.at > cfg.Shots[4].to then
				Nil(muted[index], `cliquet du joueur à {hit.at} s gardé`)
			end
		end
		local without = table.clone(cfg.Animations) :: any
		without[cfg.BoltR15.After] = { id = "", assetId = 0, length = 4, from = 0, to = 4 }
		Equal(next(HeritageRules.FoleyMuted(cfg.Foley, cfg.BoltR15, without)), nil, "sans geste After : rien de tu")
	end)
end
