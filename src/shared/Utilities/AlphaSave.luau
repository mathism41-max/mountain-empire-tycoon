--!strict
-- AlphaSave : défauts, codage compact et décodage défensif des champs du schéma v8 (alpha : domaine, employés, absence, retour, cabane, collection, découvertes, Guide, social). Propriétaire : lead-luau-developer.
-- Module PUR (aucun service ni Instance). Appelé par Types/PlayerData (migration v7 -> v8, assainissement, Encode).
-- Contrats : Types/Alpha. Plafonds : Config/Limits (SchemaMax*, plus larges que ceux du jeu : une baisse de plafond de
-- jeu ne détruit jamais une sauvegarde).
--
-- Règles de décodage (mêmes principes que PlayerData, J1-01) :
-- - Champ ABSENT : valeur par défaut, aucune correction (cas normal d'un profil migré).
-- - Nombre fini hors bornes ou non entier : BORNÉ (partie entière puis clamp) ; valeur non numérique, NaN, infinie :
--   défaut. Entrée de liste ou d'ensemble invalide : écartée. Chaque champ corrigé est compté (`Fix`) et journalisé
--   par PlayerDataService (anomalie "sanitized", restauration possible par l'historique des versions).
-- - Cohérence prudente (jamais de gain) : variante non possédée -> retirée ; objets d'une cabane non achetée ->
--   écartés ; point d'apparition « Chalet » sans cabane -> « Base » ; meilleur niveau du Guide < niveau actuel ->
--   relevé (« déjà récompensé », même logique que E5-01 pour les étoiles).

local Alpha = require(script.Parent.Parent.Types.Alpha)
local CollectionSave = require(script.Parent.CollectionSave)
local Limits = require(script.Parent.Parent.Config.Limits)
local MultPrices = require(script.Parent.MultPrices)
local RenownRules = require(script.Parent.RenownRules)
local Station = require(script.Parent.Parent.Types.Station)

type AlphaFields = Alpha.AlphaFields
type EncodedAlphaFields = Alpha.EncodedAlphaFields

-- Champ corrigé : `fixed` valeurs bornées ou entrées écartées.
export type Fix = { field: string, fixed: number }

local INT_MAX = 2 ^ 53
local CHALET_COORD2 = Limits.ChaletCoordinateLimit * 2

local AlphaSave = {}

local function isInteger(value: unknown, min: number, max: number): boolean
	return typeof(value) == "number" and value == value and value >= min and value <= max and math.floor(value) == value
end

local function isFinite(value: unknown): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Identifiant de catalogue sauvegardé (objet de collection, découverte, mobilier) : lettre puis lettres, chiffres, _.
function AlphaSave.IsCatalogId(value: unknown): boolean
	return typeof(value) == "string"
		and #value >= 1
		and #value <= Limits.CatalogIdMaxLength
		and string.match(value, "^%a[%w_]*$") ~= nil
end

-- Variante : "" (apparence d'origine) ou identifiant de catalogue.
local function isVariant(value: unknown): boolean
	return value == "" or AlphaSave.IsCatalogId(value)
end

-- ===== Défauts =====

-- Collection vide (v8 + champs v6 de Utilities/CollectionSave).
function AlphaSave.DefaultCollection(): Alpha.CollectionData
	local v6 = CollectionSave.Defaults()
	return {
		owned = {},
		applied = {},
		chests = 0,
		shards = 0,
		coopDay = 0,
		stars = v6.stars,
		frost = v6.frost,
		diamonds = v6.diamonds,
		bag = v6.bag,
		equip = v6.equip,
		lantern = v6.lantern,
		key = v6.key,
		friendWeek = v6.friendWeek,
		globeNext = v6.globeNext,
		compass = v6.compass,
		eggs = v6.eggs,
		notebook = v6.notebook,
		history = v6.history,
		auroraNext = v6.auroraNext,
		potions = v6.potions,
		potionEnds = v6.potionEnds,
		tip = v6.tip,
		purpleSeen = v6.purpleSeen,
		chestBonus = v6.chestBonus,
		snowSkin = v6.snowSkin,
	}
end

function AlphaSave.Defaults(): AlphaFields
	return {
		domain = { nightLightsPaid = 0, lastDawnPaid = 0 },
		staff = {},
		away = { departedAt = 0, refCents = 0, roles = 0, wasOpen = false, teleport = false },
		returnReward = { anchorAt = 0, unseen = 0 },
		chalet = { ownedAt = 0, paid = 0, spawn = "Base", nextId = 1, items = {}, stored = {} },
		collection = AlphaSave.DefaultCollection(),
		discoveries = {},
		guide = { flakes = 0, best = 0, nextVisitIn = 0, boostLeft = 0, boostPct = 0 },
		social = { likesReceived = 0, likesGiven = {} },
	}
end

-- ===== Décodage =====

-- Petit compteur de corrections par champ.
type Tally = { count: number }

-- Entier borné (J1-01) : fini -> clamp(floor) ; sinon défaut. Compte si la valeur PRÉSENTE change.
local function clampInt(value: unknown, min: number, max: number, fallback: number, tally: Tally): number
	local result = if isFinite(value) then math.clamp(math.floor(value :: number), min, max) else fallback
	if value ~= nil and value ~= result then
		tally.count += 1
	end
	return result
end

-- 0 | 1 -> booléen ; autre valeur présente : défaut (false) et correction.
local function flag(value: unknown, tally: Tally): boolean
	if value == 1 then
		return true
	end
	if value ~= nil and value ~= 0 then
		tally.count += 1
	end
	return false
end

-- Sous-table attendue ; valeur présente qui n'est pas une table : correction, table vide.
local function asTable(value: unknown, tally: Tally): { [any]: any }
	if typeof(value) == "table" then
		return value :: any
	end
	if value ~= nil then
		tally.count += 1
	end
	return {}
end

-- Liste attendue (clés 1..n) ; entrées au-delà de `max` écartées.
local function asList(value: unknown, tally: Tally): { any }
	local t = asTable(value, tally)
	local list = {}
	for _, entry in ipairs(t) do
		table.insert(list, entry)
	end
	-- Clés hors 1..n (table creuse ou mixte) : comptées comme écartées.
	local total = 0
	for _ in t do
		total += 1
	end
	if total > #list then
		tally.count += total - #list
	end
	return list
end

local function decodeDomain(raw: unknown, tally: Tally): Alpha.DomainData
	local r = asTable(raw, tally)
	return {
		nightLightsPaid = clampInt(r.l, 0, Limits.MaxCents, 0, tally),
		lastDawnPaid = clampInt(r.d, 0, INT_MAX, 0, tally),
	}
end

local function decodeStaff(raw: unknown, tally: Tally): Alpha.StaffData
	local r = asTable(raw, tally)
	local staff: Alpha.StaffData = {}
	for role, value in r do
		if
			typeof(role) == "string"
			and Alpha.StaffRoles[role] == true
			and isInteger(value, -Limits.SchemaMaxStaffGrade, Limits.SchemaMaxStaffGrade)
			and value ~= 0
		then
			staff[role] = { grade = math.abs(value :: number), hired = (value :: number) > 0 }
		else
			tally.count += 1
		end
	end
	return staff
end

local function decodeAway(raw: unknown, tally: Tally): Alpha.AwayData
	local r = asTable(raw, tally)
	return {
		departedAt = clampInt(r.t, 0, INT_MAX, 0, tally),
		-- Relecture QA MA6 : borne de DÉCODAGE = garde-fou actuel, ou plus grand plafond des paliers quand la courbe B est
		-- active (le plafond du palier du joueur s'applique au calcul : OfflineRules, RenownTier.OfflineRefCap).
		-- Audit du 17/12 (point B) : économie multiplicative : même plafond qu'au calcul (MultPrices.OfflineRefCap),
		-- sinon la référence sauvegardée retombait à 15 000 €/min à chaque rechargement.
		refCents = clampInt(
			r.r,
			0,
			if MultPrices.Enabled() then MultPrices.OfflineRefCap() else RenownRules.OfflineRefDecodeCap(),
			0,
			tally
		),
		roles = clampInt(r.n, 0, #Alpha.StaffRoleList, 0, tally),
		wasOpen = flag(r.o, tally),
		teleport = flag(r.p, tally),
	}
end

local function decodeReturn(raw: unknown, tally: Tally): Alpha.ReturnData
	local r = asTable(raw, tally)
	return {
		anchorAt = clampInt(r.a, 0, INT_MAX, 0, tally),
		unseen = clampInt(r.u, 0, Limits.SchemaMaxReturnStack, 0, tally),
	}
end

-- Ensemble { id -> os.time() } (découvertes) : clés au format de catalogue, horodatage entier >= 0, au plus `max`
-- (surplus écarté dans l'ordre alphabétique, comme les objectifs).
local function decodeTimeSet(raw: unknown, max: number, tally: Tally): { [string]: number }
	local r = asTable(raw, tally)
	local keys: { string } = {}
	for key, at in r do
		if AlphaSave.IsCatalogId(key) and isInteger(at, 0, INT_MAX) then
			table.insert(keys, key)
		else
			tally.count += 1
		end
	end
	table.sort(keys)
	local result: { [string]: number } = {}
	for index, key in keys do
		if index <= max then
			result[key] = r[key]
		else
			tally.count += 1
		end
	end
	return result
end

local function decodeCollection(raw: unknown, tally: Tally): Alpha.CollectionData
	local r = asTable(raw, tally)
	-- Liste v6 : bits `b` sur l'ordre figé + liste `o` (hors ordre ; profil v8 : migration à la lecture).
	local owned = CollectionSave.DecodeOwned(r, tally)
	local v6 = CollectionSave.DecodeExtras(r, owned, tally)
	-- Variantes appliquées, groupées par variante sur disque ({ [variante] = { objectId, ... } }) : variantes parcourues
	-- dans l'ordre alphabétique (résultat déterministe), un objet au plus une fois, variante possédée seulement.
	local applied: { Alpha.AppliedVariant } = {}
	local seenObjects: { [number]: boolean } = {}
	local groups = asTable(r.a, tally)
	local variants: { string } = {}
	for variant in groups do
		if AlphaSave.IsCatalogId(variant) and owned[variant] == true and typeof(groups[variant]) == "table" then
			table.insert(variants, variant)
		else
			tally.count += 1
		end
	end
	table.sort(variants)
	for _, variant in variants do
		for _, objectId in asList(groups[variant], tally) do
			if
				isInteger(objectId, 1, Limits.MaxId)
				and not seenObjects[objectId]
				and #applied < Limits.SchemaMaxApplied
			then
				seenObjects[objectId] = true
				table.insert(applied, { objectId = objectId, variant = variant })
			else
				tally.count += 1
			end
		end
	end
	return {
		owned = owned,
		applied = applied,
		chests = clampInt(r.c, 0, Limits.SchemaMaxChests, 0, tally),
		shards = clampInt(r.s, 0, Limits.SchemaMaxShards, 0, tally),
		coopDay = clampInt(r.k, 0, INT_MAX, 0, tally),
		stars = v6.stars,
		frost = v6.frost,
		diamonds = v6.diamonds,
		bag = v6.bag,
		equip = v6.equip,
		lantern = v6.lantern,
		key = v6.key,
		friendWeek = v6.friendWeek,
		globeNext = v6.globeNext,
		compass = v6.compass,
		eggs = v6.eggs,
		notebook = v6.notebook,
		history = v6.history,
		auroraNext = v6.auroraNext,
		potions = v6.potions,
		potionEnds = v6.potionEnds,
		tip = v6.tip,
		purpleSeen = v6.purpleSeen,
		chestBonus = v6.chestBonus,
		snowSkin = v6.snowSkin,
	}
end

local function ownedVariant(value: unknown, owned: { [string]: boolean }): boolean
	return value == "" or (AlphaSave.IsCatalogId(value) and owned[value :: string] == true)
end

local function decodeChalet(raw: unknown, owned: { [string]: boolean }, tally: Tally): Alpha.ChaletData
	local r = asTable(raw, tally)
	local ownedAt = clampInt(r.o, 0, INT_MAX, 0, tally)
	local isOwned = ownedAt > 0
	local spawn: Alpha.SpawnChoice = "Base"
	if r.s == 1 and isOwned then
		spawn = "Chalet"
	elseif r.s == 2 then
		spawn = "Summit" -- grand chalet : validé contre `gc` par PlayerData (sans le rez : front de neige)
	elseif r.s ~= nil and r.s ~= 0 then
		tally.count += 1 -- « Chalet » sans cabane, ou valeur inconnue : front de neige
	end
	local items: { Alpha.ChaletItem } = {}
	local seen: { [number]: boolean } = {}
	local maxId = 0
	for _, entry in asList(r.i, tally) do
		local e = if typeof(entry) == "table" then entry :: { any } else nil
		if
			isOwned
			and e ~= nil
			and #e == 8
			and isInteger(e[1], 1, Limits.MaxId)
			and not seen[e[1]]
			and AlphaSave.IsCatalogId(e[2])
			and isInteger(e[3], -CHALET_COORD2, CHALET_COORD2)
			and isInteger(e[4], -CHALET_COORD2, CHALET_COORD2)
			and isInteger(e[5], -CHALET_COORD2, CHALET_COORD2)
			and isInteger(e[6], 0, Limits.RotationSteps - 1)
			and isInteger(e[7], 0, Limits.MaxCents)
			and ownedVariant(e[8], owned)
			and #items < Limits.SchemaMaxChaletItems
		then
			seen[e[1]] = true
			maxId = math.max(maxId, e[1])
			table.insert(items, {
				id = e[1],
				item = e[2],
				x = e[3] / 2,
				y = e[4] / 2,
				z = e[5] / 2,
				rot = e[6],
				paid = e[7],
				variant = e[8],
			})
		else
			tally.count += 1
		end
	end
	local stored: { Alpha.StoredDecor } = {}
	for _, entry in asList(r.r, tally) do
		local e = if typeof(entry) == "table" then entry :: { any } else nil
		local valid = isOwned
			and e ~= nil
			and #e == 4 + Limits.ColorSlots
			and typeof(e[1]) == "string"
			and Station.BuildingKinds[e[1]] == true
			and isInteger(e[2], 0, Limits.MaxCents)
			and (e[3] == 0 or e[3] == 1)
			and ownedVariant(e[4], owned)
			and #stored < Limits.SchemaMaxStoredDecor
		if valid and e ~= nil then
			local colors = table.create(Limits.ColorSlots, 0)
			for slot = 1, Limits.ColorSlots do
				local c = e[4 + slot]
				if isInteger(c, 0, Limits.SchemaMaxColor) then
					colors[slot] = c
				else
					valid = false
				end
			end
			if valid then
				table.insert(stored, { kind = e[1], paid = e[2], gifted = e[3] == 1, variant = e[4], colors = colors })
			end
		end
		if not valid then
			tally.count += 1
		end
	end
	local savedNext = if isInteger(r.n, 1, Limits.MaxId) then r.n :: number else 1
	if r.n ~= nil and savedNext ~= r.n then
		tally.count += 1
	end
	return {
		ownedAt = ownedAt,
		paid = clampInt(r.p, 0, Limits.MaxCents, 0, tally),
		spawn = spawn,
		nextId = math.max(savedNext, maxId + 1),
		items = items,
		stored = stored,
	}
end

local function decodeGuide(raw: unknown, tally: Tally): Alpha.GuideData
	local r = asTable(raw, tally)
	local flakes = clampInt(r.f, 0, Limits.SchemaMaxFlakes, 0, tally)
	local best = clampInt(r.b, 0, Limits.SchemaMaxFlakes, flakes, tally)
	if best < flakes then
		best = flakes -- déjà récompensé jusqu'au niveau actuel : aucune prime reversée
		tally.count += 1
	end
	return {
		flakes = flakes,
		best = best,
		nextVisitIn = clampInt(r.v, 0, Limits.SchemaMaxGuideSeconds, 0, tally),
		boostLeft = clampInt(r.l, 0, Limits.SchemaMaxGuideSeconds, 0, tally),
		boostPct = clampInt(r.p, 0, Limits.SchemaMaxBoostPct, 0, tally),
	}
end

local function decodeSocial(raw: unknown, tally: Tally): Alpha.SocialData
	local r = asTable(raw, tally)
	local given = asTable(r.g, tally)
	local entries: { { key: string, day: number } } = {}
	for key, day in given do
		if
			typeof(key) == "string"
			and #key <= 21
			and string.match(key, "^u%d+$") ~= nil
			and isInteger(day, 0, INT_MAX)
		then
			table.insert(entries, { key = key, day = day })
		else
			tally.count += 1
		end
	end
	-- Les plus récents d'abord ; surplus oublié (il ne sert qu'à « 1 par station et par jour »).
	table.sort(entries, function(a, b)
		if a.day ~= b.day then
			return a.day > b.day
		end
		return a.key < b.key
	end)
	local likesGiven: { [string]: number } = {}
	for index, entry in entries do
		if index <= Limits.SchemaMaxLikesGiven then
			likesGiven[entry.key] = entry.day
		else
			tally.count += 1
		end
	end
	return { likesReceived = clampInt(r.r, 0, Limits.SchemaMaxLikes, 0, tally), likesGiven = likesGiven }
end

-- Décode les champs v8 d'un enregistrement (forme disque, champs au premier niveau). Ne lève jamais d'erreur.
-- Renvoie les champs en mémoire et la liste des champs corrigés.
function AlphaSave.Decode(raw: { [string]: any }): (AlphaFields, { Fix })
	local fixes: { Fix } = {}
	local function run<T>(field: string, decode: (Tally) -> T): T
		local tally: Tally = { count = 0 }
		local value = decode(tally)
		if tally.count > 0 then
			table.insert(fixes, { field = field, fixed = tally.count })
		end
		return value
	end
	local collection = run("collection", function(t)
		return decodeCollection(raw.collection, t)
	end)
	local fields: AlphaFields = {
		domain = run("domain", function(t)
			return decodeDomain(raw.domain, t)
		end),
		staff = run("staff", function(t)
			return decodeStaff(raw.staff, t)
		end),
		away = run("away", function(t)
			return decodeAway(raw.away, t)
		end),
		returnReward = run("returnReward", function(t)
			return decodeReturn(raw.returnReward, t)
		end),
		chalet = run("chalet", function(t)
			return decodeChalet(raw.chalet, collection.owned, t)
		end),
		collection = collection,
		discoveries = run("discoveries", function(t)
			return decodeTimeSet(raw.discoveries, Limits.SchemaMaxDiscoveries, t)
		end),
		guide = run("guide", function(t)
			return decodeGuide(raw.guide, t)
		end),
		social = run("social", function(t)
			return decodeSocial(raw.social, t)
		end),
	}
	return fields, fixes
end

-- ===== Codage =====

local function quantize(v: number): number
	return math.round(v * 2)
end

-- Forme disque (copie indépendante). Les entrées qui ne passeraient pas le décodage sont quand même écrites : le
-- décodage suivant les écartera et les comptera (aucune valeur NaN ne part : les nombres sont arrondis et bornés au
-- décodage). Ordre stable (identifiants triés) pour des sauvegardes comparables.
function AlphaSave.Encode(fields: AlphaFields): EncodedAlphaFields
	local staff: Alpha.EncodedStaff = {}
	for role, record in fields.staff do
		staff[role] = if record.hired then record.grade else -record.grade
	end
	local compact = CollectionSave.Encode(fields.collection :: any)
	local applied: { [string]: { number } } = {}
	for _, entry in fields.collection.applied do
		local group = applied[entry.variant]
		if group == nil then
			group = {}
			applied[entry.variant] = group
		end
		table.insert(group, entry.objectId)
	end
	local items: { { number | string } } = {}
	for _, item in fields.chalet.items do
		table.insert(items, {
			item.id,
			item.item,
			quantize(item.x),
			quantize(item.y),
			quantize(item.z),
			item.rot,
			item.paid,
			item.variant,
		})
	end
	local stored: { { number | string } } = {}
	for _, decor in fields.chalet.stored do
		local e: { number | string } = { decor.kind, decor.paid, if decor.gifted then 1 else 0, decor.variant }
		for slot = 1, Limits.ColorSlots do
			table.insert(e, decor.colors[slot] or 0)
		end
		table.insert(stored, e)
	end
	local guide = fields.guide
	local away = fields.away
	return {
		domain = { l = fields.domain.nightLightsPaid, d = fields.domain.lastDawnPaid },
		staff = staff,
		away = {
			t = away.departedAt,
			r = away.refCents,
			n = away.roles,
			o = if away.wasOpen then 1 else 0,
			p = if away.teleport then 1 else 0,
		},
		returnReward = { a = fields.returnReward.anchorAt, u = fields.returnReward.unseen },
		chalet = {
			o = fields.chalet.ownedAt,
			p = fields.chalet.paid,
			s = if fields.chalet.spawn == "Chalet" then 1 elseif fields.chalet.spawn == "Summit" then 2 else 0,
			n = fields.chalet.nextId,
			i = items,
			r = stored,
		},
		collection = {
			o = compact.o,
			a = applied,
			c = fields.collection.chests,
			s = fields.collection.shards,
			k = fields.collection.coopDay,
			b = compact.b,
			st = compact.st,
			fr = compact.fr,
			dm = compact.dm,
			bg = compact.bg,
			eq = compact.eq,
			ln = compact.ln,
			ky = compact.ky,
			kf = compact.kf,
			gb = compact.gb,
			bx = compact.bx,
			ee = compact.ee,
			cn = compact.cn,
			hi = compact.hi,
			n = compact.n,
			au = compact.au,
			pc = compact.pc,
			pa = compact.pa,
			tp = compact.tp,
			vp = compact.vp,
			cb = compact.cb, -- DEC-136 point 2 (sans cette ligne, `cb` n'arrivait jamais sur le disque)
			ms = compact.ms, -- 2026-12-11 : habillage choisi de la motoneige (absent = automatique)
		},
		discoveries = table.clone(fields.discoveries),
		guide = { f = guide.flakes, b = guide.best, v = guide.nextVisitIn, l = guide.boostLeft, p = guide.boostPct },
		social = { r = fields.social.likesReceived, g = table.clone(fields.social.likesGiven) },
	}
end

return table.freeze(AlphaSave)
