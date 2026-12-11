--!strict
-- EveningBadgeRules : règles PURES du bandeau des soirs orangés et violets (UI/EveningBadge, DEC-105, docs/design/SOIREES.md §2 et §6.8) : état du soir, temps restant, lignes des bonus. Propriétaire : ui-ux.
-- Aucune Instance, aucun service : lisible par les tests (tests/unit/QuestBook.spec). Les valeurs des bonus viennent
-- de Config/Evenings (jamais recopiées ici) ; le serveur décide du soir (attributs de Workspace Evening, EveningEnds).

local EveningBadgeRules = {}

export type Kind = "Orange" | "Purple"
export type State = { kind: Kind, remaining: number? } -- remaining nil : fin inconnue (pas de minuteur)
export type Words = { Spend: string, Tip: string, Luck: string }

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function fill(template: string, values: { [string]: any }): string
	return (
		string.gsub(template, "{(%w+)}", function(key: string): string?
			local value = values[key]
			return if value ~= nil then tostring(value) else nil
		end)
	)
end

-- Soir en cours d'après les attributs : nil hors soir (Evening absent ou ""), ou si la fin connue est passée (le
-- serveur efface l'attribut un instant après : le bandeau ne reste pas à « 0:00 »).
function EveningBadgeRules.State(evening: any, endsAt: any, now: number): State?
	if evening ~= "Orange" and evening ~= "Purple" then
		return nil
	end
	if finite(endsAt) and endsAt > 0 and finite(now) then
		local remaining = math.ceil(endsAt - now)
		if remaining <= 0 then
			return nil
		end
		return { kind = evening, remaining = remaining }
	end
	return { kind = evening, remaining = nil }
end

-- Minuteur « m:ss » (le soir dure ≈ 3 min).
function EveningBadgeRules.Clock(seconds: number): string
	local total = if finite(seconds) then math.max(0, math.floor(seconds)) else 0
	return string.format("%d:%02d", total // 60, total % 60)
end

-- Nombre à virgule française sans zéros inutiles : 1.5 -> « 1,5 », 2 -> « 2 ».
function EveningBadgeRules.Decimal(value: number): string
	if not finite(value) then
		return "0"
	end
	local rounded = math.floor(value * 100 + 0.5) / 100
	if rounded == math.floor(rounded) then
		return string.format("%d", rounded)
	end
	local text = string.format("%.2f", rounded)
	text = string.gsub(text, "0+$", "")
	return (string.gsub(text, "%.", ","))
end

-- Lignes des bonus (§6.8 : le HUD montre le type de soir et ses bonus pendant toute sa durée) : 1re ligne dépense et
-- pourboire, 2e ligne chance des coffres. Un bonus nul est omis ; aucune ligne vide.
function EveningBadgeRules.Lines(bonus: any, words: Words): { string }
	local lines: { string } = {}
	if typeof(bonus) ~= "table" then
		return lines
	end
	local first: { string } = {}
	if finite(bonus.SpendPct) and bonus.SpendPct > 0 then
		table.insert(first, fill(words.Spend, { n = EveningBadgeRules.Decimal(bonus.SpendPct) }))
	end
	if finite(bonus.TipMult) and bonus.TipMult > 1 then
		table.insert(first, fill(words.Tip, { n = EveningBadgeRules.Decimal(bonus.TipMult) }))
	end
	if #first > 0 then
		table.insert(lines, table.concat(first, " · "))
	end
	if finite(bonus.LuckPct) and bonus.LuckPct > 0 then
		table.insert(lines, fill(words.Luck, { n = EveningBadgeRules.Decimal(bonus.LuckPct) }))
	end
	return lines
end

-- Messages d'une ligne : annonce du soir violet (EveningAnnounce passe à vrai) et début d'un soir violet (une fois par
-- soir). Le soir orangé (chaque cycle) n'a pas de message : le bandeau suffit (discret).
function EveningBadgeRules.ShouldToastStart(previous: Kind?, current: Kind?): boolean
	return current == "Purple" and previous ~= "Purple"
end

return table.freeze(EveningBadgeRules)
