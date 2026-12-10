--!strict
-- NewsRules : règles PURES de la page « Nouveautés » (UI/NewsPage) : sections, passage d'une section à l'autre (L1 / R1), lignes « Nouveau » de chaque version (la plus récente d'abord), annonces « Bientôt » encore à venir (celles dont la fonction est sortie disparaissent), secrets de la vallée. Propriétaire : ui-ux.
-- Aucun service, aucune Instance : testé par tests/unit/NewsPage.spec.luau. Spécification : docs/ui/DEMARRAGE.md §8.
-- Décision du créateur du 2026-12-10 : le chargement ne montre que les conseils de jeu ; les 9 annonces et les 6
-- secrets vont dans cette page (accessible depuis Paramètres > Interface et depuis le bandeau « NOUVEAU » du retour).
--
-- API :
--   NewsRules.Sections                                   -- { "New", "Soon", "Secrets" } (ordre des onglets)
--   NewsRules.Cycle(index, delta, count): number         -- onglet voisin, en boucle
--   NewsRules.IndexOf(section): number                   -- 1 si la section est inconnue
--   NewsRules.NewsIds(news, current): { string }         -- « News3 », « News2 », « News1 » (version courante d'abord)
--   NewsRules.Soon(teasers, flags): { TipDef }           -- annonces encore à venir (drapeau `untilOn` éteint)
--   NewsRules.Entries(section, content, flags): { Entry } -- lignes d'une section (identifiant + famille)

export type Section = "New" | "Soon" | "Secrets"
export type EntryKind = "News" | "Teaser" | "Secret"
export type Entry = { id: string, kind: EntryKind }

type TipDef = { id: string, kind: string, requires: string?, untilOn: string? }

export type Content = {
	newsId: string, -- version courante (BootConfig.NewsId)
	news: { [string]: any }, -- Strings.Boot.News (une ligne par version)
	teasers: { TipDef }, -- BootConfig.Teasers
	secrets: { TipDef }, -- BootConfig.Secrets
}

local NewsRules = {}

NewsRules.Sections = table.freeze({ "New", "Soon", "Secrets" } :: { Section })

function NewsRules.Cycle(index: number, delta: number, count: number): number
	if count <= 0 then
		return 1
	end
	local i = if typeof(index) == "number" and index == index then math.floor(index) else 1
	local d = if typeof(delta) == "number" and delta == delta then math.floor(delta) else 0
	return (i - 1 + d) % count + 1
end

function NewsRules.IndexOf(section: any): number
	return table.find(NewsRules.Sections, section) or 1
end

-- Numéro de version d'un identifiant « NewsN » (nil : identifiant d'une autre forme, rangé après, par ordre alphabétique).
local function versionNumber(id: string): number?
	local digits = string.match(id, "^News(%d+)$")
	return if digits then tonumber(digits) else nil
end

function NewsRules.NewsIds(news: { [string]: any }, current: string): { string }
	local ids: { string } = {}
	for id, text in news do
		if typeof(id) == "string" and typeof(text) == "string" and text ~= "" then
			table.insert(ids, id)
		end
	end
	table.sort(ids, function(a: string, b: string): boolean
		if a == current then
			return b ~= current
		elseif b == current then
			return false
		end
		local na, nb = versionNumber(a), versionNumber(b)
		if na and nb then
			return na > nb
		elseif na then
			return true
		elseif nb then
			return false
		end
		return a < b
	end)
	return ids
end

function NewsRules.Soon(teasers: { TipDef }, flags: { [string]: any }): { TipDef }
	local kept: { TipDef } = {}
	for _, def in teasers do
		local out = def.untilOn ~= nil and flags[def.untilOn] == true
		local missing = def.requires ~= nil and flags[def.requires] ~= true
		if not out and not missing then
			table.insert(kept, def)
		end
	end
	return kept
end

function NewsRules.Entries(section: Section, content: Content, flags: { [string]: any }): { Entry }
	local entries: { Entry } = {}
	if section == "New" then
		for _, id in NewsRules.NewsIds(content.news, content.newsId) do
			table.insert(entries, { id = id, kind = "News" })
		end
	elseif section == "Soon" then
		for _, def in NewsRules.Soon(content.teasers, flags) do
			table.insert(entries, { id = def.id, kind = "Teaser" })
		end
	elseif section == "Secrets" then
		for _, def in content.secrets do
			table.insert(entries, { id = def.id, kind = "Secret" })
		end
	end
	return entries
end

return table.freeze(NewsRules)
