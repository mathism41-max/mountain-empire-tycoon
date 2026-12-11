--!strict
-- SessionLock.spec : verrou de session de la sauvegarde (relecture QA du 2026-12-11, docs/reports/qa-sauvegarde-fable-2026-12-11.md) : TU-1 (prendre, écrire, libérer, transformation rejouée, verrou perdu), SAV-02 (essais de départ sur 8 min, instantané gardé écrit avec la libération, « sauvegarde en attente »), SAV-04 (trace d'un profil migré ou corrigé), SAV-07 (champ non fini au codage) ; relecture des correctifs (docs/reports/qa-relecture-correctifs-2026-12-11.md) : R-01 (date de la version, copie d'avant migration), R-02 (verrou étranger expiré : demander avant de prendre), R-03 (instantané réécrit en arrière-plan sous le verrou de sa session). Propriétaire : lead-luau-developer.
-- Modules PURS seulement : Utilities/SessionLock, Utilities/SaveAudit, Types/PlayerData. Le comportement réel entre deux
-- serveurs ne se vérifie que sur une place de test publiée (TM-1 à TM-3) ; en Studio : MET_Debug « SaveFail » (TP-2).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(ReplicatedStorage.Shared.Types.PlayerData)
local SaveAudit = require(ReplicatedStorage.Shared.Utilities.SaveAudit)
local SessionLock = require(ReplicatedStorage.Shared.Utilities.SessionLock)
local SessionRelease = require(ReplicatedStorage.Shared.Utilities.SessionRelease)
local TestKit = require(script.Parent.TestKit)

local Equal, True, Nil = TestKit.Equal, TestKit.True, TestKit.Nil

local NOW = 1_800_000_000
local JOB_A = "job-A"
local JOB_B = "job-B"

local function record(session: { [string]: any }?, data: unknown?): { [string]: any }
	return { data = if data == nil then { schemaVersion = 1 } else data, session = session }
end

-- ===== Oracle SAV-05 (relecture QA du 2026-12-11) =====
-- Décisions du verrou recopiées TELLES QUELLES de PlayerDataService avant le commit 7327437 (tryAcquire, writeSnapshot,
-- releaseLockOnly, clearStaleLock), pour prouver que Utilities/SessionLock garde le même comportement. Ne pas modifier
-- ces fonctions pour « suivre » SessionLock : un écart doit faire échouer la spec.
local OLD_EXPIRY = 10 * 60

local function oldAcquire(current: unknown, sessionId: string, jobId: string, now: number): (string, string?, unknown)
	if current ~= nil and typeof(current) ~= "table" then
		return "Invalid", "InvalidRecord", nil
	end
	local rec = current :: { [string]: any }?
	if rec ~= nil and rec.data == nil then
		return "Invalid", "MissingData", nil
	end
	local session = if rec then rec.session else nil
	if
		typeof(session) == "table"
		and session.sessionId ~= sessionId
		and session.jobId ~= jobId
		and typeof(session.lockedAt) == "number"
		and now - session.lockedAt < OLD_EXPIRY
	then
		return "Locked", tostring(session.jobId), nil
	end
	return "Proceed", nil, if rec then rec.data else nil
end

local function oldOwns(current: unknown, sessionId: string): boolean
	local rec = if typeof(current) == "table" then current :: { [string]: any } else nil
	local session = if rec then rec.session else nil
	return not (typeof(session) ~= "table" or session.sessionId ~= sessionId)
end

local function oldReleaseOnly(current: unknown, sessionId: string): { [string]: any }?
	if typeof(current) ~= "table" then
		return nil
	end
	local rec = current :: { [string]: any }
	local session = rec.session
	if typeof(session) ~= "table" or session.sessionId ~= sessionId then
		return nil
	end
	rec.session = nil
	return rec
end

-- Enregistrements de test (nouvelles tables à chaque appel : ReleaseOnly et ClearStale MUTENT leur entrée). Chaque
-- `data` porte son rang `n` pour comparer les deux résultats.
local function lockCases(): { { value: unknown } }
	local cases: { { value: unknown } } = {
		{ value = nil },
		{ value = "texte" },
		{ value = 42 },
		{ value = {} },
		{ value = { data = { n = 5 } } },
		{ value = { data = { n = 6 }, session = "texte" } },
	}
	local ages: { any } = { "absent", "texte", -10, 0, 599, 600, 601 }
	for _, sid in { "S1", "S-B" } do
		for _, job in { JOB_A, JOB_B, "" } do
			for _, age in ages do
				local session: { [string]: any } = { sessionId = sid, jobId = job }
				if typeof(age) == "number" then
					session.lockedAt = NOW - age
				elseif age == "texte" then
					session.lockedAt = "hier"
				end
				table.insert(cases, { value = { data = { n = #cases + 1 }, session = session } })
			end
		end
	end
	return cases
end

return function(test: TestKit.TestFn)
	-- ===== TU-1 : prise du verrou =====

	test("Prise : joueur neuf (aucun enregistrement) -> Proceed, data nil", function()
		local check, info, raw = SessionLock.CheckAcquire(nil, "S1", JOB_A, NOW)
		Equal(check, "Proceed")
		Nil(info)
		Nil(raw)
	end)

	test("Prise : enregistrement illisible -> Invalid (InvalidRecord, MissingData), rien de pris", function()
		Equal((SessionLock.CheckAcquire("texte", "S1", JOB_A, NOW)), "Invalid")
		local _, info = SessionLock.CheckAcquire(42, "S1", JOB_A, NOW)
		Equal(info, "InvalidRecord")
		local check, missing = SessionLock.CheckAcquire({ session = nil }, "S1", JOB_A, NOW)
		Equal(check, "Invalid")
		Equal(missing, "MissingData")
	end)

	test("Prise : verrou d'un AUTRE serveur de moins de 10 min -> Locked (JobId du détenteur)", function()
		Equal(SessionLock.ExpirySeconds, 600)
		local current = record({ jobId = JOB_B, sessionId = "S-B", lockedAt = NOW - 599 })
		local check, holder = SessionLock.CheckAcquire(current, "S1", JOB_A, NOW)
		Equal(check, "Locked")
		Equal(holder, JOB_B)
	end)

	test("Prise : verrou de 10 min ou plus -> pris ; verrou sans horodatage -> pris", function()
		local old = record({ jobId = JOB_B, sessionId = "S-B", lockedAt = NOW - 600 })
		Equal((SessionLock.CheckAcquire(old, "S1", JOB_A, NOW)), "Proceed")
		local noTime = record({ jobId = JOB_B, sessionId = "S-B" })
		Equal((SessionLock.CheckAcquire(noTime, "S1", JOB_A, NOW)), "Proceed")
	end)

	test("Prise : verrou du MÊME JobId (forcément périmé, S1-01) ou de la même session -> pris", function()
		local sameJob = record({ jobId = JOB_A, sessionId = "S-old", lockedAt = NOW - 5 })
		Equal((SessionLock.CheckAcquire(sameJob, "S1", JOB_A, NOW)), "Proceed")
		local sameSession = record({ jobId = JOB_B, sessionId = "S1", lockedAt = NOW - 5 })
		Equal((SessionLock.CheckAcquire(sameSession, "S1", JOB_A, NOW)), "Proceed")
	end)

	test("Prise : data brute rendue telle quelle ; transformation rejouée -> même décision", function()
		local data = { schemaVersion = 24, cents = 5 }
		local current = record({ jobId = JOB_B, sessionId = "S-B", lockedAt = NOW - 30 }, data)
		local first = table.pack(SessionLock.CheckAcquire(current, "S1", JOB_A, NOW))
		local again = table.pack(SessionLock.CheckAcquire(current, "S1", JOB_A, NOW))
		Equal(first[1], again[1])
		Equal(first[2], again[2])
		local free = record(nil, data)
		local check, _, raw = SessionLock.CheckAcquire(free, "S1", JOB_A, NOW)
		Equal(check, "Proceed")
		True(rawequal(raw, data), "data brute")
	end)

	-- ===== TU-1 : écriture et libération =====

	test("Écriture : verrou d'une autre session -> verrou perdu (rien n'est écrit)", function()
		True(SessionLock.Owns(record({ jobId = JOB_A, sessionId = "S1", lockedAt = NOW }), "S1"))
		True(not SessionLock.Owns(record({ jobId = JOB_A, sessionId = "S2", lockedAt = NOW }), "S1"), "autre session")
		True(not SessionLock.Owns(record(nil), "S1"), "verrou absent")
		True(not SessionLock.Owns(nil, "S1"), "clé vide")
		True(not SessionLock.Owns("x", "S1"), "illisible")
	end)

	test(
		"Écriture : verrou rafraîchi (lockedAt = now) ou retiré à la libération ; rejouée = même résultat",
		function()
			local snapshot = { cents = 7 }
			local kept = SessionLock.WriteRecord(snapshot, "S1", JOB_A, NOW, false)
			True(rawequal(kept.data, snapshot))
			local lock = kept.session :: SessionLock.Lock
			Equal(lock.sessionId, "S1")
			Equal(lock.jobId, JOB_A)
			Equal(lock.lockedAt, NOW)
			local released = SessionLock.WriteRecord(snapshot, "S1", JOB_A, NOW, true)
			Nil(released.session)
			local again = SessionLock.WriteRecord(snapshot, "S1", JOB_A, NOW, false)
			Equal((again.session :: SessionLock.Lock).lockedAt, lock.lockedAt)
		end
	)

	test(
		"Libération seule : verrou de cette session retiré, données intactes ; rejouée après succès -> rien",
		function()
			local data = { cents = 9 }
			local current = record({ jobId = JOB_A, sessionId = "S1", lockedAt = NOW }, data)
			local out = SessionLock.ReleaseOnly(current, "S1")
			True(out ~= nil)
			Nil((out :: any).session)
			True(rawequal((out :: any).data, data), "données intactes")
			-- Succès non confirmé puis UpdateAsync rejoué sur la valeur écrite : plus rien à écrire.
			Nil(SessionLock.ReleaseOnly(out, "S1"))
			Nil(SessionLock.ReleaseOnly(record({ jobId = JOB_B, sessionId = "S2", lockedAt = NOW }), "S1"))
		end
	)

	-- ===== SAV-02 : panne DataStore =====

	test("SAV-02 : essais de départ 10, 20, 40, 60, 60… s ; aucun essai après 8 min", function()
		Equal(SessionLock.DepartureWindowSeconds, 480)
		Equal(SessionLock.DepartureDelay(1, 0), 10)
		Equal(SessionLock.DepartureDelay(2, 20), 20)
		Equal(SessionLock.DepartureDelay(3, 60), 40)
		Equal(SessionLock.DepartureDelay(4, 120), 60)
		Equal(SessionLock.DepartureDelay(9, 300), 60)
		Nil(SessionLock.DepartureDelay(9, 421), "plus de place avant 8 min")
		Nil(SessionLock.DepartureDelay(0 / 0, 0), "NaN")
		-- Simulation : chaque essai (UpdateAsync et ses 4 tentatives) prend ~8 s ; tous dans la fenêtre, sous les 10 min.
		local elapsed, attempt = 0, 0
		while true do
			attempt += 1
			elapsed += 8
			local delay = SessionLock.DepartureDelay(attempt, elapsed)
			if delay == nil then
				break
			end
			elapsed += delay
		end
		True(elapsed <= SessionLock.DepartureWindowSeconds, "dernier essai dans la fenêtre")
		-- Relecture QA du 2026-12-11 : `elapsed` compte depuis le DÉPART, alors que l'expiration du verrou compte depuis la
		-- dernière écriture RÉUSSIE (lockedAt), plus ancienne pendant une panne. Cette assertion ne prouve donc pas que le
		-- verrou tient pendant tous les essais ; la sûreté vient de SessionLock.Owns (oracle SAV-05 plus bas).
		True(elapsed < SessionLock.ExpirySeconds, "fenêtre de départ plus courte que la durée du verrou")
		True(attempt >= 8, "au moins 8 essais (avant : 3)")
	end)

	test("SAV-02 : instantané gardé écrit AVEC la libération à la demande d'un autre serveur", function()
		local old = { cents = 100 }
		local kept = { cents = 250 }
		local current = record({ jobId = JOB_A, sessionId = "S1", lockedAt = NOW - 500 }, old)
		local out, wrote = SessionLock.ClearStale(current, JOB_A, { sessionId = "S1", data = kept })
		True(out ~= nil)
		True(wrote, "instantané écrit")
		True(rawequal((out :: any).data, kept))
		Nil((out :: any).session, "verrou libéré dans la même écriture")
	end)

	test("SAV-02 : instantané d'une AUTRE session ou verrou d'un autre serveur -> jamais écrit", function()
		local old = { cents = 100 }
		local current = record({ jobId = JOB_A, sessionId = "S2", lockedAt = NOW }, old)
		local out, wrote = SessionLock.ClearStale(current, JOB_A, { sessionId = "S1", data = { cents = 1 } })
		True(out ~= nil, "verrou périmé de ce serveur effacé comme avant")
		True(not wrote)
		True(rawequal((out :: any).data, old), "données d'une autre session intactes")
		local foreign = record({ jobId = JOB_B, sessionId = "S1", lockedAt = NOW })
		local none, never = SessionLock.ClearStale(foreign, JOB_A, { sessionId = "S1", data = { cents = 1 } })
		Nil(none, "verrou d'un autre serveur : rien")
		True(not never)
		Nil((SessionLock.ClearStale(record(nil), JOB_A, nil)), "aucun verrou : rien")
		Nil((SessionLock.ClearStale(record({ jobId = "", sessionId = "S1" }), "", nil)), "JobId vide (Studio)")
	end)

	test("SAV-02 : retour sur CE serveur après l'abandon -> l'instantané gardé de la même session prime", function()
		local disk = { cents = 100 }
		local kept = { cents = 250 }
		local mine = record({ jobId = JOB_A, sessionId = "S1", lockedAt = NOW - 300 }, disk)
		True(rawequal(SessionLock.PreferFinal(mine, disk, { sessionId = "S1", data = kept }), kept))
		local other = record({ jobId = JOB_A, sessionId = "S9", lockedAt = NOW }, disk)
		True(rawequal(SessionLock.PreferFinal(other, disk, { sessionId = "S1", data = kept }), disk), "autre session")
		True(rawequal(SessionLock.PreferFinal(mine, disk, nil), disk), "aucun instantané")
	end)

	test("SAV-02 : « sauvegarde en attente » à partir de 2 écritures ratées de suite", function()
		Equal(SessionLock.PendingAfterFailures, 2)
		True(not SessionLock.IsPending(0))
		True(not SessionLock.IsPending(1))
		True(SessionLock.IsPending(2))
		True(SessionLock.IsPending(7))
	end)

	-- ===== SAV-05 : même comportement que l'ancien code (oracle, relecture QA du 2026-12-11) =====

	test(
		"SAV-05 oracle : prise du verrou et contrôle d'écriture identiques à l'ancien code (48 cas x 2 JobId)",
		function()
			local compared = 0
			for _, callerJob in { JOB_A, "" } do
				local olds, news = lockCases(), lockCases()
				Equal(#news, #olds)
				for i, case in news do
					local old = olds[i]
					local label = `cas {i}, serveur "{callerJob}"`
					local c0, i0, r0 = oldAcquire(old.value, "S1", callerJob, NOW)
					-- Durée par défaut (ExpirySeconds) et durée passée par PlayerDataService (LOCK_EXPIRY_SECONDS).
					for _, useDefault in { true, false } do
						local expiry: number? = if useDefault then nil else OLD_EXPIRY
						local c1, i1, r1 = SessionLock.CheckAcquire(case.value, "S1", callerJob, NOW, expiry)
						Equal(c1, c0, `prise, {label}`)
						Equal(i1, i0, `détail, {label}`)
						Equal(r1 == nil, r0 == nil, `data, {label}`)
						if r1 ~= nil then
							True(rawequal(r1, (case.value :: any).data), `data brute, {label}`)
						end
					end
					for _, sid in { "S1", "S-B", "" } do
						Equal(SessionLock.Owns(case.value, sid), oldOwns(old.value, sid), `écriture ({sid}), {label}`)
					end
					compared += 1
				end
			end
			Equal(#lockCases(), 48, "matrice : 6 cas simples + 2 sessions x 3 JobId x 7 âges")
			Equal(compared, 96, "tous les cas comparés")
		end
	)

	test("SAV-05 oracle : libération seule et effacement d'un verrou périmé identiques à l'ancien code", function()
		for _, sid in { "S1", "S-B" } do
			local olds, news = lockCases(), lockCases()
			for i, case in news do
				local out1 = SessionLock.ReleaseOnly(case.value, sid)
				local out0 = oldReleaseOnly(olds[i].value, sid)
				Equal(out1 == nil, out0 == nil, `libération ({sid}), cas {i}`)
				if out1 ~= nil and out0 ~= nil then
					Nil(out1.session, `verrou retiré, cas {i}`)
					True(rawequal(out1, case.value), `même table mutée, cas {i}`)
					Equal(out1.data.n, out0.data.n, `données intactes, cas {i}`)
				end
			end
		end
		-- Ancien clearStaleLock : si SessionRelease.CanClear(session, JobId) -> `record.session = nil`, données intactes.
		local olds, news = lockCases(), lockCases()
		local cleared = 0
		for i, case in news do
			local rec = case.value
			local session = if typeof(rec) == "table" then (rec :: any).session else nil
			if typeof(rec) == "table" and SessionRelease.CanClear(session, JOB_A) then
				local out, wrote = SessionLock.ClearStale(rec, JOB_A, nil)
				True(out ~= nil, `effacé comme avant, cas {i}`)
				Nil((out :: any).session, `verrou retiré, cas {i}`)
				True(not wrote, `aucun instantané, cas {i}`)
				Equal((out :: any).data.n, (olds[i].value :: any).data.n, `données intactes, cas {i}`)
				cleared += 1
			else
				Nil((SessionLock.ClearStale(rec, JOB_A, nil)), `jamais effacé sans CanClear, cas {i}`)
			end
		end
		True(cleared > 0, "des verrous de ce serveur ont été effacés")
	end)

	test("SAV-02 : instantané sans données -> jamais écrit ni préféré au disque", function()
		local disk = { cents = 100 }
		local mine = record({ jobId = JOB_A, sessionId = "S1", lockedAt = NOW - 30 }, disk)
		local out, wrote = SessionLock.ClearStale(mine, JOB_A, { sessionId = "S1", data = nil })
		True(out ~= nil)
		True(not wrote)
		True(rawequal((out :: any).data, disk))
		local again = record({ jobId = JOB_A, sessionId = "S1", lockedAt = NOW - 30 }, disk)
		True(rawequal(SessionLock.PreferFinal(again, disk, { sessionId = "S1", data = nil }), disk))
	end)

	-- ===== SAV-04 : profil migré ou corrigé au chargement =====

	test("SAV-04 : version DataStore d'avant journalisée, cas comptés ; rien si rien n'a été réécrit", function()
		local none, nothing = SaveAudit.LoadNote(12, "v-1", nil, 24, 0)
		Nil(none)
		Equal(#nothing, 0)
		local migrated, counters = SaveAudit.LoadNote(12, "08DB-abc", 21, 24, 0)
		True(migrated ~= nil and string.find(migrated, '"08DB-abc"', 1, true) ~= nil, "version citée")
		True(
			string.find(migrated :: string, "v21", 1, true) ~= nil
				and string.find(migrated :: string, "v24", 1, true) ~= nil
		)
		Equal(#counters, 1)
		Equal(counters[1], "migrated")
		local fixed, both = SaveAudit.LoadNote(12, nil, 23, 24, 3)
		True(fixed ~= nil and string.find(fixed, "3 champ(s)", 1, true) ~= nil)
		True(string.find(fixed :: string, "clé neuve", 1, true) ~= nil, "version absente lisible")
		Equal(#both, 2)
		Equal(both[2], "correctedProfiles")
		local long = SaveAudit.LoadNote(12, string.rep("x", 200), 23, 24, 0) :: string
		True(#long < 400, "version bornée dans le journal")
	end)

	-- ===== SAV-07 : champ non fini au codage =====

	test("SAV-07 : cents et reputation non finis remplacés sur le disque, signalés ; profil vivant intact", function()
		local data = PlayerData.Default(NOW)
		local first, dropped = PlayerData.Encode(data)
		True(first ~= nil)
		Equal(dropped, 0)
		local _, _, none = PlayerData.Encode(data)
		Equal(#none, 0, "profil sain : rien signalé")
		data.cents = 0 / 0
		data.reputation = math.huge
		local encoded, _, fields = PlayerData.Encode(data)
		Equal(#fields, 2)
		Equal(fields[1], "cents")
		Equal(fields[2], "reputation")
		Equal(encoded.cents, 0, "NaN -> 0 (le service reprend la dernière valeur écrite)")
		Equal(encoded.reputation, 100, "+inf -> borne haute")
		True(data.cents ~= data.cents, "profil vivant non touché")
		data.cents = -math.huge
		data.reputation = 55.5
		local again, _, one = PlayerData.Encode(data)
		Equal(#one, 1)
		Equal(again.cents, 0)
		Equal(again.reputation, 55.5)
	end)

	-- ===== Relecture des correctifs du 2026-12-11 : R-01, R-02, R-03 =====

	test("R-02 : verrou étranger EXPIRÉ -> détenteur à prévenir ; valide, à nous, sans JobId -> rien", function()
		local expiry = SessionLock.ExpirySeconds
		local stale = record({ jobId = JOB_B, sessionId = "s-old", lockedAt = NOW - expiry })
		Equal(SessionLock.ExpiredForeign(stale, "s-new", JOB_A, NOW), JOB_B, "10 min pile : expiré")
		local check = SessionLock.CheckAcquire(stale, "s-new", JOB_A, NOW)
		Equal(check, "Proceed", "même cas : CheckAcquire laisse prendre (d'où la demande d'abord)")
		local noStamp = record({ jobId = JOB_B, sessionId = "s-old" })
		Equal(SessionLock.ExpiredForeign(noStamp, "s-new", JOB_A, NOW), JOB_B, "sans horodatage : à prévenir")
		local nanStamp = record({ jobId = JOB_B, sessionId = "s-old", lockedAt = 0 / 0 })
		Equal(SessionLock.ExpiredForeign(nanStamp, "s-new", JOB_A, NOW), JOB_B, "horodatage NaN : à prévenir")
		local valid = record({ jobId = JOB_B, sessionId = "s-old", lockedAt = NOW - expiry + 1 })
		Nil(SessionLock.ExpiredForeign(valid, "s-new", JOB_A, NOW), "encore valide : c'est Locked, pas ce cas")
		local mine = record({ jobId = JOB_A, sessionId = "s-old", lockedAt = NOW - expiry * 2 })
		Nil(SessionLock.ExpiredForeign(mine, "s-new", JOB_A, NOW), "notre JobId (S1-01)")
		local same = record({ jobId = JOB_B, sessionId = "s-new", lockedAt = NOW - expiry * 2 })
		Nil(SessionLock.ExpiredForeign(same, "s-new", JOB_A, NOW), "même session")
		local studio = record({ jobId = "", sessionId = "s-old", lockedAt = NOW - expiry * 2 })
		Nil(SessionLock.ExpiredForeign(studio, "s-new", "", NOW), "Studio : pas de JobId, personne à prévenir")
		Nil(SessionLock.ExpiredForeign(record(nil), "s-new", JOB_A, NOW), "aucun verrou")
		Nil(SessionLock.ExpiredForeign(nil, "s-new", JOB_A, NOW), "joueur neuf")
		Nil(SessionLock.ExpiredForeign("texte", "s-new", JOB_A, NOW), "illisible")
		Nil(SessionLock.ExpiredForeign({ data = {}, session = "verrou" }, "s-new", JOB_A, NOW), "verrou texte")
		Nil(SessionLock.ExpiredForeign(record({ jobId = 7, sessionId = "s" }), "s-new", JOB_A, NOW), "JobId non texte")
		True(SessionLock.ExpiredAskSeconds >= 5 and SessionLock.ExpiredAskSeconds <= 10, "attente de 5 à 10 s")
	end)

	test("R-02 : la fenêtre de départ peut dépasser l'expiration du verrou (cas que R-02 couvre)", function()
		-- Dernière écriture réussie 3 min avant le départ, puis 8 min d'essais : le verrou expire pendant les essais.
		local lastWrite = 3 * 60
		True(lastWrite + SessionLock.DepartureWindowSeconds > SessionLock.ExpirySeconds)
	end)

	test("R-03 : réécriture en arrière-plan seulement sous le verrou de SA session, verrou retiré", function()
		local final: SessionLock.Final = { sessionId = "s-1", data = { schemaVersion = 24, cents = 500 } }
		local own = record(
			{ jobId = JOB_A, sessionId = "s-1", lockedAt = NOW - 900 },
			{ schemaVersion = 24, cents = 1 }
		)
		local out = SessionLock.ReleaseWithFinal(own, final)
		True(out ~= nil, "verrou de la même session : écrit")
		Equal((out :: any).data, final.data, "données de l'instantané")
		Nil((out :: any).session, "verrou retiré")
		Equal(own.data.cents, 1, "enregistrement lu non modifié")
		True(own.session ~= nil, "verrou de l'enregistrement lu non modifié")
		local again = SessionLock.ReleaseWithFinal(own, final)
		True(again ~= nil and (again :: any).data == final.data, "transformation rejouée : même résultat")
		local other = record({ jobId = JOB_B, sessionId = "s-2", lockedAt = NOW })
		Nil(SessionLock.ReleaseWithFinal(other, final), "autre session (joueur repris ailleurs) : rien")
		Nil(SessionLock.ReleaseWithFinal(record(nil), final), "verrou déjà retiré : rien")
		Nil(SessionLock.ReleaseWithFinal(nil, final), "clé absente : rien")
		Nil(SessionLock.ReleaseWithFinal(own, nil), "aucun instantané")
		Nil(SessionLock.ReleaseWithFinal(own, { sessionId = "s-1", data = nil }), "instantané vide")
		Equal(SessionLock.FinalRetrySeconds, 60, "essai toutes les 60 s")
		True(SessionLock.FinalKeepSeconds >= SessionLock.ExpirySeconds, "gardé au moins la durée du verrou")
	end)

	test("R-01 : date UTC de la version lue ; valeurs absurdes ignorées", function()
		Nil(SaveAudit.UtcText(0))
		Nil(SaveAudit.UtcText(-5))
		Nil(SaveAudit.UtcText(0 / 0))
		Nil(SaveAudit.UtcText(math.huge))
		Nil(SaveAudit.UtcText("1"))
		Equal(SaveAudit.UtcText(1_800_000_000_000), "2027-01-15T08:00:00Z")
		Equal(SaveAudit.UtcText(1_800_000_000_999), "2027-01-15T08:00:00Z", "millisecondes tronquées")
	end)

	test("R-01 : la note cite la date, GetVersionAtTimeAsync et la clé de la copie", function()
		local note = SaveAudit.LoadNote(12, "08DB-abc", 21, 24, 0, 1_800_000_000_000, "premigration_12") :: string
		True(string.find(note, "2027-01-15T08:00:00Z", 1, true) ~= nil, "date de la version")
		True(string.find(note, "GetVersionAtTimeAsync", 1, true) ~= nil, "méthode de restauration")
		True(string.find(note, "1800000000000", 1, true) ~= nil, "horodatage exact à passer")
		True(string.find(note, '"premigration_12"', 1, true) ~= nil, "clé de la copie")
		local plain = SaveAudit.LoadNote(12, "08DB-abc", 21, 24, 0) :: string
		True(string.find(plain, "ListVersionsAsync", 1, true) ~= nil, "sans date : recours cité")
		Nil(string.find(plain, "premigration", 1, true), "sans copie : pas de clé citée")
		True(#note < 600, "ligne bornée")
	end)

	test("R-01 : copie d'avant migration écrite seulement pour une migration, taille et budget vérifiés", function()
		Equal(SaveAudit.BackupKey(12), "premigration_12")
		Nil(string.find(SaveAudit.BackupKey(12), "player_", 1, true), "hors du préfixe des profils")
		Equal(SaveAudit.BackupDecision(nil, 100, 100), "NotMigrated")
		Equal(SaveAudit.BackupDecision(21, 100, 100), "Write")
		Equal(SaveAudit.BackupDecision(21, 100, nil), "Write", "store en mémoire : pas de budget")
		Equal(SaveAudit.BackupDecision(21, SaveAudit.BackupMaxBytes, 100), "Write", "taille maximale incluse")
		Equal(SaveAudit.BackupDecision(21, SaveAudit.BackupMaxBytes + 1, 100), "TooBig")
		Equal(SaveAudit.BackupDecision(21, nil, 100), "TooBig", "non codable")
		Equal(SaveAudit.BackupDecision(21, 0 / 0, 100), "TooBig")
		Equal(SaveAudit.BackupDecision(21, 100, SaveAudit.BackupBudgetReserve - 1), "NoBudget")
		Equal(SaveAudit.BackupDecision(21, 100, SaveAudit.BackupBudgetReserve), "Write")
		True(SaveAudit.BackupMaxBytes < 4 * 1024 * 1024, "sous la limite d'une valeur DataStore (4 Mo)")
	end)

	test("R-01 : contenu de la copie (enregistrement brut, versions, échéance indicative)", function()
		local raw = record({ jobId = JOB_B, sessionId = "s-old", lockedAt = NOW - 30 }, { schemaVersion = 21 })
		local backup = SaveAudit.Backup(12, raw, 21, 24, "08DB-abc", 1_800_000_000_000, NOW)
		Equal(backup.userId, 12)
		Equal(backup.fromSchema, 21)
		Equal(backup.toSchema, 24)
		Equal(backup.savedAt, NOW)
		Equal(backup.expiresAt, NOW + SaveAudit.BackupKeepSeconds)
		Equal(backup.sourceVersion, "08DB-abc")
		Equal(backup.sourceUpdatedTime, 1_800_000_000_000)
		Equal(backup.record, raw, "enregistrement brut tel que lu (verrou compris)")
		local odd = SaveAudit.Backup(12, raw, 21, 24, string.rep("x", 200), 0 / 0, NOW)
		Equal(#(odd.sourceVersion :: string), 64, "version bornée")
		Nil(odd.sourceUpdatedTime, "horodatage absurde écarté")
	end)
end
