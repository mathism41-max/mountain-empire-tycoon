--!strict
-- NextActionLine : texte de « une amélioration à faire » sur la carte « Bon retour » (DEC-111 point 18 corrigé), à partir de l'attribut Player NextAction (Services/NextActionService). Propriétaire : lead-luau-developer (D5). À RELIRE par ui-ux (textes provisoires à déplacer dans UI/Strings.Refonte.Offline, ton du carnet).
--
-- Affichage seulement : aucun calcul de jeu (le serveur a choisi l'action ; Utilities/NextActionRules.Decode relit la
-- chaîne de façon défensive). Noms repris des tables existantes : plaques (Strings.Refonte.Pads.Names), postes et
-- prénoms (Strings.Refonte.Crew), objets et lignes d'amélioration (Strings.Refonte.Upgrades), missions
-- (Strings.StoryMission). Un identifiant sans nom connu donne une phrase générique (jamais l'identifiant brut).
--
-- API :
--   NextActionLine.Read(player): string?    -- ligne à montrer, nil si rien à conseiller
--   NextActionLine.Text(candidate): string

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientContract = require(Shared:WaitForChild("Types"):WaitForChild("ClientContract"))
local Format = require(Shared:WaitForChild("Utilities"):WaitForChild("Format"))
local NextActionRules = require(Shared:WaitForChild("Utilities"):WaitForChild("NextActionRules"))

local Strings = require(script.Parent:WaitForChild("Strings"))

-- Textes PROVISOIRES (ui-ux : à déplacer dans Strings.Refonte.Offline.Next).
local DEFAULT_TEXT: { [string]: string } = {
	Lead = "Une amélioration à faire :",
	Repair = "serrer le dernier boulon du téléski de Steve",
	Pad = "{name} ({price})",
	PadFree = "{name} (offert)",
	Hire = "embaucher {name}, {post} ({price})",
	Step = "{object} : {line} ({price})",
	Mission = "{title}",
	Generic = "une amélioration ({price})",
}

local NextActionLine = {}

local function text(key: string): string
	local offline = (Strings :: any).Refonte and (Strings :: any).Refonte.Offline
	local custom = if typeof(offline) == "table" and typeof(offline.Next) == "table" then offline.Next[key] else nil
	return if typeof(custom) == "string" then custom else DEFAULT_TEXT[key] or ""
end

local function lookup(path: { string }): string?
	local node: any = Strings
	for _, key in path do
		if typeof(node) ~= "table" then
			return nil
		end
		node = node[key]
	end
	return if typeof(node) == "string" then node else nil
end

local function lower(first: string): string
	-- « Relancer le téléski » -> « relancer le téléski » (suite de phrase) ; les noms propres restent tels quels.
	local head, rest = string.match(first, "^([%a])(.*)$")
	if head and rest and not string.match(rest, "^%u") then
		return string.lower(head) .. rest
	end
	return first
end

function NextActionLine.Text(candidate: NextActionRules.Candidate): string
	local price = Format.Money(candidate.cost)
	local body: string
	if candidate.kind == "Repair" then
		body = text("Repair")
	elseif candidate.kind == "Pad" then
		local name = lookup({ "Refonte", "Pads", "Names", candidate.id })
		if name == nil then
			body = Strings.Fill(text("Generic"), { price = price })
		else
			body = Strings.Fill(text(if candidate.cost == 0 then "PadFree" else "Pad"), {
				name = lower(name),
				price = price,
			})
		end
	elseif candidate.kind == "Hire" then
		local name = lookup({ "Refonte", "Crew", "Names", candidate.id })
		local post = lookup({ "Refonte", "Crew", "Posts", candidate.id })
		body = if name and post
			then Strings.Fill(text("Hire"), { name = name, post = string.lower(post), price = price })
			else Strings.Fill(text("Generic"), { price = price })
	elseif candidate.kind == "Step" then
		local kind, line = string.match(candidate.id, "^([%w_]+)%.([%w_]+)$")
		local object = if kind then lookup({ "Refonte", "Upgrades", "Kinds", kind }) else nil
		local lineName = if line then lookup({ "Refonte", "Upgrades", "Lines", line }) else nil
		body = if object and lineName
			then Strings.Fill(text("Step"), { object = object, line = lineName, price = price })
			else Strings.Fill(text("Generic"), { price = price })
	else
		local mission = Strings.StoryMission(candidate.id)
		local title = if mission and typeof(mission.Title) == "string" then mission.Title else nil
		if title == nil then
			return "" -- mission sans texte : pas de ligne plutôt qu'un identifiant
		end
		body = Strings.Fill(text("Mission"), { title = `« {title} »` })
	end
	return `{text("Lead")} {body}`
end

function NextActionLine.Read(player: Player): string?
	local candidate = NextActionRules.Decode(player:GetAttribute(ClientContract.PlayerAttributes.NextAction))
	if candidate == nil then
		return nil
	end
	local line = NextActionLine.Text(candidate)
	return if line ~= "" then line else nil
end

return NextActionLine
