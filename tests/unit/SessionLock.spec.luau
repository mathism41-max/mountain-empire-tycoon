--!strict
-- SessionLock.spec : verrou de session de la sauvegarde (relecture QA du 2026-12-11, docs/reports/qa-sauvegarde-fable-2026-12-11.md) : TU-1 (prendre, écrire, libérer, transformation rejouée, verrou perdu), SAV-02 (essais de départ sur 8 min, instantané gardé écrit avec la libération, « sauvegarde en attente »), SAV-04 (trace d'un profil migré ou corrigé), SAV-07 (champ non fini au codage). Propriétaire : lead-luau-developer.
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
end
