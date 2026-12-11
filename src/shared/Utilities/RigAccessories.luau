--!strict
-- RigAccessories : accessoires rigides (écharpes, chapeaux, lunettes) d'un personnage R15 tenus SOUDÉS au corps : chaque poignée (Handle) reliée à la pièce du corps qui porte le repère du même nom (NeckAttachment, HatAttachment…), sans masse, sans collision ; un accessoire impossible à souder est retiré plutôt que laissé libre. Propriétaire : lead-luau-developer.
--
-- Pourquoi (test PS5 du créateur, 2026-12-10 : « des écharpes qui volent en l'air » pendant « L'héritage ») : les
-- gabarits R15 sont construits par le serveur HORS du Workspace (Players:CreateHumanoidModelFromDescriptionAsync, rangés
-- dans ReplicatedStorage), puis chaque client retire le Humanoid de sa copie (AnimationController à la place). Rien dans
-- le code ne vérifiait qu'une soudure reliait la poignée d'un accessoire au corps : une poignée sans soudure est une pièce
-- libre, non ancrée (R15Rig : seule la racine est ancrée) donc lâchée à la physique du client, et elle s'envole ou tombe
-- pendant que le corps est déplacé par le code. Le moteur ne la ressoude pas : il n'y a plus de Humanoid.
-- Correctif : contrôle explicite, une fois par modèle (gabarit du serveur, copie du client, copie de l'avatar) :
--   - « keep »   : une articulation active (Weld, Motor6D, WeldConstraint, RigidConstraint) relie déjà la poignée à une
--                  pièce du corps (hors accessoire) ;
--   - « reweld » : aucune soudure, mais le corps porte un repère du même nom que celui de la poignée : la poignée est
--                  posée sur ce repère (HandleCFrame) et soudée par un Weld « AccessoryWeld » (C0 / C1 = les deux repères,
--                  la soudure standard de Roblox) ;
--   - « drop »   : ni soudure ni repère commun (ou pas de poignée) : l'accessoire est détruit (jamais une pièce libre).
-- L'ancrage reste à l'appelant (R15Rig : racine seule ancrée ; PoseRig : membres reliés à la racine libres).
-- Tests : tests/unit/RigHold.spec et tests/unit/AccessoryAudit.spec (règles pures, puis modèles construits en Studio).
--
-- Enquête du 2026-12-11 (le créateur revoit des écharpes qui volent : « des PNJ disparaissent, mais pas leurs
-- écharpes ») : la soudure ne suffisait pas. Cause principale trouvée : R15Rig.SetDetail montrait les accessoires d'un
-- visiteur qui se rapproche de la caméra en écrivant LocalTransparencyModifier = 0 sur leurs poignées ; la cinématique
-- « L'héritage » cache les visiteurs par la MÊME propriété (LocalTransparencyModifier = 1 sur chaque pièce) et sa
-- caméra passe près de la file : corps cachés, écharpes (accessoires Neck des gabarits) remontrées seules. Correctif :
-- SetShown ci-dessous (le détail à distance passe par Transparency, jamais par LocalTransparencyModifier, qui reste aux
-- scènes qui cachent), et contrôle Audit (Studio, MET_DebugCinematic « AccessoryAudit » et chaque plan de l'héritage).
--
-- API :
--   RigAccessories.Decide(entry: Entry): Action                          -- règle pure
--   RigAccessories.HandleCFrame(bodyAttachmentWorld, handleAttachmentLocal): CFrame   -- règle pure
--   RigAccessories.Secure(model): Report                                 -- contrôle et correction d'un modèle
--   RigAccessories.Loose(model): number                                  -- poignées encore libres (0 attendu)
--   RigAccessories.SetShown(handles, base, shown)                        -- accessoires montrés / cachés au loin
--                                                                           (Transparency seulement)
--   RigAccessories.Audit(root): { Finding }                              -- débogage : poignées libres, orphelines,
--                                                                           figées ou visibles sans leur corps
--   RigAccessories.Describe(findings, max?): string                      -- résumé lisible d'un Audit

export type Action = "keep" | "reweld" | "drop"
-- welded : une articulation active relie la poignée à une pièce du corps ; attachment : repère du corps du même nom
-- qu'un repère de la poignée ; handle : la poignée existe (BasePart « Handle »).
export type Entry = { handle: boolean, welded: boolean, attachment: boolean }
export type Report = { kept: number, rewelded: number, dropped: number }
-- loose : poignée sans articulation active vers le corps (lâchée à la physique) ; orphan : accessoire (ou pièce
-- d'écharpe de mannequin, ou poignée sortie de son accessoire) sans personnage autour ; anchored : poignée ancrée alors
-- que la pièce du corps qui la tient ne l'est pas (elle reste figée quand le corps bouge) ; alone : poignée visible
-- alors que tout le corps de son personnage est caché (l'écharpe « vole » seule).
export type FindingKind = "loose" | "orphan" | "anchored" | "alone"
export type Finding = { kind: FindingKind, path: string }

local RigAccessories = {}

function RigAccessories.Decide(entry: Entry): Action
	if not entry.handle then
		return "drop"
	elseif entry.welded then
		return "keep"
	elseif entry.attachment then
		return "reweld"
	end
	return "drop"
end

-- Place de la poignée pour que son repère coïncide avec celui du corps (Handle.CFrame * a1 = Body.CFrame * a0).
function RigAccessories.HandleCFrame(bodyAttachmentWorld: CFrame, handleAttachmentLocal: CFrame): CFrame
	return bodyAttachmentWorld * handleAttachmentLocal:Inverse()
end

local function inAccessory(item: Instance): boolean
	return item:FindFirstAncestorWhichIsA("Accoutrement") ~= nil
end

local function ends(item: Instance): (BasePart?, BasePart?, boolean)
	if item:IsA("JointInstance") then
		return item.Part0, item.Part1, item.Enabled
	elseif item:IsA("WeldConstraint") then
		return item.Part0, item.Part1, item.Enabled
	elseif item:IsA("RigidConstraint") then
		local a0, a1 = item.Attachment0, item.Attachment1
		local p0 = if a0 and a0.Parent and a0.Parent:IsA("BasePart") then a0.Parent else nil
		local p1 = if a1 and a1.Parent and a1.Parent:IsA("BasePart") then a1.Parent else nil
		return p0, p1, item.Enabled
	end
	return nil, nil, false
end

local function isJoint(item: Instance): boolean
	return item:IsA("JointInstance") or item:IsA("WeldConstraint") or item:IsA("RigidConstraint")
end

-- Pièce du corps : BasePart du modèle, hors de tout accessoire.
local function isBody(part: BasePart?, model: Instance): boolean
	return part ~= nil and part:IsDescendantOf(model) and not inAccessory(part)
end

-- Poignées déjà soudées au corps (articulation active entre une poignée et une pièce du corps).
local function weldedHandles(model: Instance): { [BasePart]: boolean }
	local welded: { [BasePart]: boolean } = {}
	for _, item in model:GetDescendants() do
		if isJoint(item) then
			local p0, p1, enabled = ends(item)
			if enabled and p0 and p1 then
				if isBody(p1, model) and inAccessory(p0) then
					welded[p0] = true
				elseif isBody(p0, model) and inAccessory(p1) then
					welded[p1] = true
				end
			end
		end
	end
	return welded
end

local function handleOf(accessory: Instance): BasePart?
	local found = accessory:FindFirstChild("Handle")
	return if found and found:IsA("BasePart") then found else nil
end

local function accessories(model: Instance): { Instance }
	local list: { Instance } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Accoutrement") then
			table.insert(list, item)
		end
	end
	return list
end

function RigAccessories.Secure(model: Instance): Report
	local report: Report = { kept = 0, rewelded = 0, dropped = 0 }
	local list = accessories(model)
	if #list == 0 then
		return report
	end
	-- Repères du corps par nom (le premier trouvé), hors accessoires.
	local bodyAttachments: { [string]: Attachment } = {}
	for _, item in model:GetDescendants() do
		if item:IsA("Attachment") and item.Parent and item.Parent:IsA("BasePart") and not inAccessory(item) then
			if bodyAttachments[item.Name] == nil then
				bodyAttachments[item.Name] = item
			end
		end
	end
	local welded = weldedHandles(model)
	for _, accessory in list do
		local handle = handleOf(accessory)
		local handleAttachment: Attachment? = nil
		local bodyAttachment: Attachment? = nil
		if handle then
			for _, child in handle:GetChildren() do
				if child:IsA("Attachment") and bodyAttachments[child.Name] then
					handleAttachment, bodyAttachment = child, bodyAttachments[child.Name]
					break
				end
			end
		end
		local action = RigAccessories.Decide({
			handle = handle ~= nil,
			welded = handle ~= nil and welded[handle :: BasePart] == true,
			attachment = handleAttachment ~= nil,
		})
		if action == "drop" or handle == nil then
			accessory:Destroy()
			report.dropped += 1
			continue
		end
		local part = handle :: BasePart
		if action == "reweld" and handleAttachment and bodyAttachment then
			-- Articulations cassées de la poignée (partie manquante, désactivée) retirées avant la nouvelle soudure.
			for _, item in part:GetDescendants() do
				if isJoint(item) then
					item:Destroy()
				end
			end
			local body = bodyAttachment.Parent :: BasePart
			part.CFrame = RigAccessories.HandleCFrame(bodyAttachment.WorldCFrame, handleAttachment.CFrame)
			local weld = Instance.new("Weld")
			weld.Name = "AccessoryWeld"
			weld.Part0 = part
			weld.Part1 = body
			weld.C0 = handleAttachment.CFrame
			weld.C1 = bodyAttachment.CFrame
			weld.Parent = part
			report.rewelded += 1
		else
			report.kept += 1
		end
		part.Massless = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
	end
	return report
end

-- Poignées d'accessoires encore libres (sans articulation active vers le corps) : 0 attendu après Secure.
function RigAccessories.Loose(model: Instance): number
	local welded = weldedHandles(model)
	local loose = 0
	for _, accessory in accessories(model) do
		local handle = handleOf(accessory)
		if handle == nil or not welded[handle] then
			loose += 1
		end
	end
	return loose
end

-- Accessoires d'un figurant lointain cachés ou remontrés par leur Transparency (valeur d'origine notée dans `base` au
-- premier passage au loin). Jamais LocalTransparencyModifier : cette propriété appartient aux scènes qui cachent tout
-- le personnage (cinématiques, PlayerHider, fondus) ; l'écrire ici remontrait l'accessoire d'un corps caché.
function RigAccessories.SetShown(handles: { BasePart }, base: { [BasePart]: number }, shown: boolean)
	for _, handle in handles do
		if shown then
			local original = base[handle]
			if original ~= nil then
				handle.Transparency = original
			end
		else
			if base[handle] == nil then
				base[handle] = handle.Transparency
			end
			handle.Transparency = 1
		end
	end
end

-- ===== Contrôle de débogage (Studio) =====

-- Pièces d'écharpe des mannequins en pièces simples (client/Cinematic/Props.Mannequin : Scarf, ScarfEnd).
local WORN_PIECES: { [string]: boolean } = { Scarf = true, ScarfEnd = true }

local function visible(part: BasePart): boolean
	return part.Transparency < 1 and part.LocalTransparencyModifier < 1
end

-- Pièce du corps visible à l'écran ? (has : le personnage a au moins une pièce de corps ; shown : au moins une visible).
-- La racine invisible (HumanoidRootPart) et les pièces d'écharpe ne comptent pas.
local function bodyState(character: Instance): (boolean, boolean)
	local has = false
	for _, item in character:GetDescendants() do
		if
			item:IsA("BasePart")
			and item.Name ~= "HumanoidRootPart"
			and not WORN_PIECES[item.Name]
			and not inAccessory(item)
		then
			has = true
			if visible(item) then
				return true, true
			end
		end
	end
	return has, false
end

-- Pièce du corps qui tient la poignée (première articulation active trouvée), nil si aucune.
local function holderOf(handle: BasePart, character: Instance): BasePart?
	for _, item in character:GetDescendants() do
		if isJoint(item) then
			local p0, p1, enabled = ends(item)
			if enabled and p0 and p1 then
				if p0 == handle and isBody(p1, character) then
					return p1
				elseif p1 == handle and isBody(p0, character) then
					return p0
				end
			end
		end
	end
	return nil
end

local function bodyAttachmentChild(handle: BasePart): boolean
	for _, child in handle:GetChildren() do
		if child:IsA("Attachment") and string.sub(child.Name, -10) == "Attachment" then
			return true
		end
	end
	return false
end

-- Liste les accessoires à problème sous `root` (en général le Workspace). Lecture seule : rien n'est corrigé.
function RigAccessories.Audit(root: Instance): { Finding }
	local findings: { Finding } = {}
	local states: { [Instance]: { has: boolean, shown: boolean } } = {}
	local function state(character: Instance): { has: boolean, shown: boolean }
		local known = states[character]
		if known then
			return known
		end
		local has, shown = bodyState(character)
		local made = { has = has, shown = shown }
		states[character] = made
		return made
	end
	local function add(kind: FindingKind, item: Instance)
		table.insert(findings, { kind = kind, path = item:GetFullName() })
	end
	for _, item in root:GetDescendants() do
		if item:IsA("Accoutrement") then
			local handle = handleOf(item)
			local character = item.Parent
			if character == nil or not character:IsA("Model") or not state(character).has then
				add("orphan", item)
				continue
			end
			if handle == nil then
				continue
			end
			local holder = holderOf(handle, character)
			if holder == nil then
				add("loose", handle)
			elseif handle.Anchored and not holder.Anchored then
				add("anchored", handle)
			end
			if visible(handle) and not state(character).shown then
				add("alone", handle)
			end
		elseif item:IsA("BasePart") then
			local parent = item.Parent
			if WORN_PIECES[item.Name] then
				if parent == nil or not parent:IsA("Model") or not state(parent).has then
					add("orphan", item)
				elseif visible(item) and not state(parent).shown then
					add("alone", item)
				end
			elseif
				item.Name == "Handle"
				and parent
				and not parent:IsA("Accoutrement")
				and not parent:IsA("Tool")
				and bodyAttachmentChild(item)
			then
				add("orphan", item) -- poignée sortie de son accessoire (reparentée seule)
			end
		end
	end
	return findings
end

-- Résumé : « 0 problème » ou les nombres par genre puis les `max` premiers chemins.
function RigAccessories.Describe(findings: { Finding }, max: number?): string
	if #findings == 0 then
		return "0 problème"
	end
	local counts: { [string]: number } = {}
	for _, finding in findings do
		counts[finding.kind] = (counts[finding.kind] or 0) + 1
	end
	local parts: { string } = {}
	for _, kind in { "loose", "orphan", "anchored", "alone" } do
		if counts[kind] then
			table.insert(parts, `{kind} {counts[kind]}`)
		end
	end
	local lines = { `{#findings} problème(s) : {table.concat(parts, ", ")}` }
	for index = 1, math.min(#findings, max or 8) do
		table.insert(lines, `  {findings[index].kind} : {findings[index].path}`)
	end
	return table.concat(lines, "\n")
end

return table.freeze(RigAccessories)
