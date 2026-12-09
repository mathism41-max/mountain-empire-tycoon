--!strict
-- SkillSheetRules : règles PURES de l'interface de l'arbre v2 (lot 1) : lignes « avant → après » de la fiche en unités du jeu, prochain palier, game changer du sommet, son de branche, durée de la vue sur l'endroit, états de la cloche et du levier, textes des refus. Propriétaire : ui-ux (relecture lead-luau-developer).
-- Spécification : docs/design/ARBRE_COMPETENCES_XP.md v2 §2.3, §2.3 bis, §7.1 « UI/UX (lot 1) » ; ARBRE_ATELIER §2 ;
-- docs/ui/ARBRE_V2_UI.md. Aucun service, aucune Instance, aucun réseau : testé par tests/unit/ArbreV2Ui.spec.
-- Les chiffres viennent de Config/EconomyProgression (Tree, Patience, Staff) et Config/Economy (Snow, Groomer) ; les
-- totaux sont PLAFONNÉS (SkillTreeRules.Totals) : la fiche ne promet jamais plus que le serveur n'applique.
-- Valeurs vivantes (attributs du joueur) passées par l'appelant (`Live`) : sans elles, la ligne retombe sur les
-- pourcentages (jamais d'erreur, jamais de chiffre inventé).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Config"):WaitForChild("Economy"))
local EconomyProgression = require(Shared:WaitForChild("Config"):WaitForChild("EconomyProgression"))
local SkillTreeRules = require(Shared:WaitForChild("Utilities"):WaitForChild("SkillTreeRules"))

local Strings = require(script.Parent:WaitForChild("Strings"))

local TREE = EconomyProgression.Tree
local T = Strings.Refonte.Tree
local L = T.Sheet.Lines
local SIG = T.Signatures

local SkillSheetRules = {}

-- Valeurs vivantes lues par l'appelant (attributs du joueur) ; toutes facultatives.
export type Live = {
	arrivalsPerMinute: number?, -- ArrivalsPerMinute (arbre compris)
	ticketsHired: boolean?, -- Crew : guichet tenu
	ticketsSpeed: number?, -- Crew : pastilles Rapidité du guichet
	ticketsKindness: number?, -- Crew : pastilles Amabilité du guichet
	ticketsExtra: number?, -- Crew : Renfort du guichet
	liftWait: number?, -- LiftWaitTBar (s)
}

-- Une ligne de la fiche : texte en gros, écart en petit (« +6 % »), nil si aucun.
export type Line = { text: string, delta: string? }

export type BellView = {
	state: "Locked" | "Coming" | "Regrouping" | "Cooldown" | "Ready",
	left: number, -- secondes (Coming, Cooldown)
	share: number, -- 0..1 : anneau de recharge (1 = prête)
	regrouping: number,
}

export type LeverView = {
	state: "Locked" | "Active" | "Rest" | "Ready",
	left: number,
	share: number, -- 0..1 : Active = temps restant / durée ; Rest = levier qui remonte ; Ready = 1
	by: string, -- "Player" | "Marcel" | ""
}

-- ===== Mise en forme (virgule décimale, aucun zéro inutile) =====

local function finite(value: any): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

-- 6 -> « 6 » ; 7,35 -> « 7,4 » (au dixième) ; 0,3 -> « 0,3 ».
function SkillSheetRules.Number(value: number, decimals: number?): string
	local d = decimals or 1
	local factor = 10 ^ d
	local rounded = math.floor(value * factor + 0.5) / factor
	if rounded == math.floor(rounded) then
		return tostring(math.floor(rounded))
	end
	local text = string.format(`%.{d}f`, rounded)
	text = string.gsub(text, "0+$", "")
	return (string.gsub(text, "%.", ","))
end

local function pct(fraction: number): string
	return SkillSheetRules.Number(fraction * 100, 1)
end

local function line(template: string, before: string, after: string, delta: string?): Line
	return { text = Strings.Fill(template, { before = before, after = after }), delta = delta }
end

-- ===== Lignes « avant → après » =====

local function withSkill(owned: { [string]: number }, id: string): { [string]: number }
	local copy = table.clone(owned)
	copy[id] = 1
	return copy
end

-- Patience de base au guichet (après la 1re embauche) : Config + Amabilité du guichet.
local function counterBase(live: Live): number
	local base = EconomyProgression.Patience.AfterHireSeconds
	local steps = math.max(0, math.floor(live.ticketsKindness or 0))
	local perStep = EconomyProgression.Staff.Tickets.KindnessPatiencePerStep
	for index = 1, math.min(steps, #perStep) do
		base += perStep[index]
	end
	return base
end

-- Clients/min du guichet (sans l'équipement : la fiche compare avant et après, l'équipement ne change pas).
local function counterRate(live: Live, treeSpeed: number, helper: number): number
	local spec = EconomyProgression.Staff.Tickets
	local count = 1 + math.max(0, math.floor(live.ticketsExtra or 0))
	local speed = math.max(0, math.floor(live.ticketsSpeed or 0))
	return spec.BaseRatePerMinute
		* (count + math.clamp(helper, 0, 0.30))
		* (1 + speed * spec.SpeedPerStep)
		* (1 + treeSpeed)
end

-- Passages qu'une piste damée encaisse avant de repasser sous « Damée » (usure réduite par l'arbre).
local function groomedPassages(wear: number): number
	local snow = Economy.Snow
	local perDescent = snow.WearPerDescent * (1 - math.clamp(wear, 0, 0.95))
	if perDescent <= 0 then
		return 0
	end
	return (snow.Groomed - snow.GroomedLabel) / perDescent
end

-- Lignes de la fiche de `id` : effets chiffrés (totaux plafonnés avant et après l'achat). Une compétence déjà acquise :
-- lignes « sans elle → avec elle ». Règle sans chiffre (signatures) : liste vide (la fiche dit le texte de l'effet).
function SkillSheetRules.Lines(id: string, owned: { [string]: number }, live: Live?): { Line }
	local node = SkillTreeRules.GetNode(id)
	local lines: { Line } = {}
	if node == nil then
		return lines
	end
	local v: Live = live or {}
	local without = table.clone(owned)
	without[id] = nil
	local before = SkillTreeRules.Totals(without, true)
	local after = SkillTreeRules.Totals(withSkill(without, id), true)
	-- Les valeurs vivantes contiennent les compétences ACQUISES (celle-ci comprise si elle l'est déjà).
	local current = SkillTreeRules.Totals(owned, true)
	local done: { [string]: boolean } = {}
	for _, effect in node.effects do
		local stat = effect.stat
		if done[stat] then
			continue
		end
		done[stat] = true
		local a, b = before[stat] or 0, after[stat] or 0
		local deltaPct = `+{pct(b - a)} %`
		if stat == "Arrivals" then
			local apm = v.arrivalsPerMinute
			if finite(apm) and (apm :: number) > 0 then
				local base = (apm :: number) / (1 + (current.Arrivals or 0))
				table.insert(
					lines,
					line(
						L.Arrivals,
						SkillSheetRules.Number(base * (1 + a)),
						SkillSheetRules.Number(base * (1 + b)),
						deltaPct
					)
				)
				if effect.scope == "Shuttle" then
					-- Navette : skieurs livrés par groupes ; un passage toutes les N min (au plus 1 toutes les 2 min).
					local _, shuttleAfter = SkillTreeRules.ArrivalsSplit(withSkill(without, id), after)
					local perMinute = base * shuttleAfter
					local rules = TREE.SignatureRules.Shuttle
					if perMinute > 0 then
						local minutes = math.max(rules.IntervalSeconds / 60, rules.MinGroup / perMinute)
						local group = math.max(rules.MinGroup, math.floor(perMinute * minutes + 0.5))
						table.insert(lines, {
							text = Strings.Fill(L.Shuttle, { n = group, minutes = SkillSheetRules.Number(minutes) }),
						})
					end
				end
			else
				table.insert(lines, line(L.ArrivalsPct, pct(a), pct(b), nil))
				if effect.scope == "Shuttle" then
					table.insert(
						lines,
						{ text = Strings.Fill(L.ShuttleGroup, { n = TREE.SignatureRules.Shuttle.MinGroup }) }
					)
				end
			end
		elseif stat == "CounterPatience" then
			local base = counterBase(v)
			local pa = SkillTreeRules.CounterPatienceBonus(before, false)
			local pb = SkillTreeRules.CounterPatienceBonus(after, false)
			table.insert(
				lines,
				line(
					L.CounterPatience,
					SkillSheetRules.Number(base + pa),
					SkillSheetRules.Number(base + pb),
					`+{SkillSheetRules.Number(pb - pa)} s`
				)
			)
		elseif stat == "StaffSpeed" then
			if v.ticketsHired == true and (effect.scope == "Tickets" or effect.scope == nil) then
				local helper = after.CounterHelper or 0
				table.insert(
					lines,
					line(
						L.CounterRate,
						SkillSheetRules.Number(counterRate(v, a, helper)),
						SkillSheetRules.Number(counterRate(v, b, helper)),
						deltaPct
					)
				)
			elseif effect.scope == "Tickets" then
				table.insert(lines, line(L.CounterPct, pct(a), pct(b), nil))
			else
				table.insert(lines, line(L.StaffSpeed, pct(a), pct(b), nil))
			end
		elseif stat == "CounterHelper" then
			local count = 1 + math.max(0, math.floor(v.ticketsExtra or 0))
			table.insert(
				lines,
				line(
					L.CounterHelper,
					SkillSheetRules.Number(count + a, 2),
					SkillSheetRules.Number(count + b, 2),
					`+{SkillSheetRules.Number(b - a, 2)}`
				)
			)
		elseif stat == "LiftCapacity" then
			local wait = v.liftWait
			if finite(wait) and (wait :: number) > 0 then
				local base = (wait :: number) * (1 + (current.LiftCapacity or 0))
				table.insert(
					lines,
					line(
						L.LiftWait,
						SkillSheetRules.Number(base / (1 + a), 0),
						SkillSheetRules.Number(base / (1 + b), 0),
						`capacité {deltaPct}`
					)
				)
			else
				table.insert(lines, line(L.LiftCapacity, pct(a), pct(b), nil))
			end
		elseif stat == "LiftRepairSpeed" then
			table.insert(lines, line(L.LiftRepairSpeed, pct(1 - a), pct(1 - b), nil))
		elseif stat == "SnowWear" then
			table.insert(
				lines,
				line(
					L.SnowWear,
					SkillSheetRules.Number(groomedPassages(a), 0),
					SkillSheetRules.Number(groomedPassages(b), 0),
					`usure −{pct(b - a)} %`
				)
			)
		elseif stat == "GroomerSpeed" then
			local speed = Economy.Groomer.SpeedMps
			table.insert(
				lines,
				line(
					L.GroomerSpeed,
					SkillSheetRules.Number(speed * (1 + a)),
					SkillSheetRules.Number(speed * (1 + b)),
					deltaPct
				)
			)
		elseif
			stat == "LiftUpgradeDiscount"
			or stat == "ServiceUpgradeDiscount"
			or stat == "StaffUpgradeDiscount"
			or stat == "HireDiscount"
			or stat == "BarPrice"
			or stat == "RentalPrice"
			or stat == "SmallPrice"
		then
			table.insert(lines, line((L :: any)[stat], pct(a), pct(b), nil))
		elseif stat == "LiftPatience" or stat == "SlopeNote" or stat == "Satisfaction" then
			table.insert(lines, line((L :: any)[stat], SkillSheetRules.Number(a), SkillSheetRules.Number(b), nil))
		elseif stat == "BarShare" or stat == "SmallShare" or stat == "RentalPackShare" then
			table.insert(lines, line((L :: any)[stat], SkillSheetRules.Number(a), SkillSheetRules.Number(b), nil))
		end
		-- Autres chiffres (lot 2 : Fête, boosts, réputation, village) : le texte de l'effet suffit (fiche v1).
	end
	return lines
end

-- ===== Paliers, sommet, game changers =====

-- Nœuds d'une branche dans l'ordre d'achat (index : 1..6, SA = 6,5, 7..14, SB = 14,5).
function SkillSheetRules.BranchNodes(branch: string): { any }
	local list: { any } = {}
	for _, node in TREE.Nodes do
		if node.branch == branch then
			table.insert(list, node)
		end
	end
	table.sort(list, function(x, y)
		return x.index < y.index
	end)
	return list
end

-- Achats restants jusqu'au prochain moment fort (palier ◆, signature) de la branche, celui-ci compris ; nil si la
-- branche n'en a plus (tout est acquis).
function SkillSheetRules.NextMilestone(branch: string, owned: { [string]: number }): (number?, string?)
	local count = 0
	for _, node in SkillSheetRules.BranchNodes(branch) do
		if owned[node.id] == nil then
			count += 1
			if SkillTreeRules.IsHighlight(node) then
				return count, node.id
			end
		end
	end
	return nil, nil
end

-- Game changer du sommet : identifiant et niveau (« Au bout de la branche : Le car d'Émile · niv. 40 »).
function SkillSheetRules.Summit(branch: string): (string, number)
	local id = `{branch}_SB`
	local node = SkillTreeRules.GetNode(id)
	local level = if node then SkillTreeRules.MinLevel(node) else 0
	return id, level
end

-- Moment fort de l'achat : "Milestone" (◆), "Signature" (SA), "GameChanger" (SB) ou nil (petit achat).
function SkillSheetRules.MomentKind(id: string): ("Milestone" | "Signature" | "GameChanger")?
	local node = SkillTreeRules.GetNode(id)
	if node == nil or not SkillTreeRules.IsHighlight(node) then
		return nil
	end
	if node.stage == "SB" then
		return "GameChanger"
	elseif node.stage == "SA" then
		return "Signature"
	end
	return "Milestone"
end

-- Branches dont le game changer DEVIENT achetable : 14 maillons acquis, SB pas encore, niveau qui passe le seuil
-- (levelBefore < seuil <= levelAfter). Appelé au passage de niveau, et après l'achat du maillon 14 (levelBefore =
-- levelAfter - 0 : passer levelBefore = 0 pour « le seuil est déjà atteint »).
function SkillSheetRules.GameChangersReady(
	owned: { [string]: number },
	levelBefore: number,
	levelAfter: number
): { string }
	local ready: { string } = {}
	for _, branch in { "ACC", "REM", "SER", "PIS", "EQU", "EVE", "REP", "VIL" } do
		local id, level = SkillSheetRules.Summit(branch)
		if
			owned[id] == nil
			and owned[`{branch}_14`] ~= nil
			and SkillTreeRules.IsBranchOpen(branch, levelAfter)
			and levelBefore < level
			and level <= levelAfter
		then
			table.insert(ready, branch)
		end
	end
	return ready
end

-- Son propre à la branche (événement de UI/Feedback + hauteur) : bannière « Palier ! ». Sons existants de la
-- bibliothèque gratuite (FeedbackSounds), distingués par le genre et la hauteur ; à remplacer par des sons dédiés.
local BRANCH_SOUNDS: { [string]: { event: string, pitch: number } } = {
	ACC = { event = "StationOpen", pitch = 1.1 }, -- grelots : la cloche du guichet
	REM = { event = "Upgrade", pitch = 0.9 }, -- arpège mécanique, plus grave
	SER = { event = "Gift", pitch = 1.05 }, -- tintement des tasses
	PIS = { event = "GroomDone", pitch = 1 }, -- coup de la dameuse
	EQU = { event = "Hire", pitch = 1 },
	EVE = { event = "BoostOn", pitch = 1 },
	REP = { event = "Star", pitch = 1.1 },
	VIL = { event = "Star", pitch = 0.9 },
}

function SkillSheetRules.BranchSound(branch: string): (string, number)
	local sound = BRANCH_SOUNDS[branch]
	if sound == nil then
		return "Star", 1
	end
	return sound.event, sound.pitch
end

-- Durée de la vue sur l'endroit selon le réglage « Cinématiques » (Types/Settings.Enums.Cinematics : 0 complètes,
-- 1 courtes, 2 désactivées) : 2 s, 1 s, 0 (bannière seulement).
function SkillSheetRules.ViewSeconds(cinematics: number?): number
	if cinematics == 2 then
		return 0
	elseif cinematics == 1 then
		return 1
	end
	return 2
end

-- ===== Cloche du car d'Émile (ACC_SB) et levier de l'Heure de pointe (REM_SB) =====

local function num(value: any): number
	return if finite(value) then value else 0
end

function SkillSheetRules.Bell(owned: boolean, readyAt: any, arrivesAt: any, regrouping: any, now: number): BellView
	local cooldown = TREE.SignatureRules.EmileBus.CooldownSeconds
	if not owned then
		return { state = "Locked", left = 0, share = 0, regrouping = 0 }
	end
	local arrive = num(arrivesAt)
	local ready = num(readyAt)
	local waiting = math.max(0, math.floor(num(regrouping)))
	if arrive > now then
		local left = ready - now
		return {
			state = "Coming",
			left = arrive - now,
			share = if left > 0 then math.clamp(1 - left / cooldown, 0, 1) else 0,
			regrouping = waiting,
		}
	end
	if ready > now then
		local left = ready - now
		return { state = "Cooldown", left = left, share = math.clamp(1 - left / cooldown, 0, 1), regrouping = waiting }
	end
	if waiting > 0 then
		return { state = "Regrouping", left = 0, share = 1, regrouping = waiting }
	end
	return { state = "Ready", left = 0, share = 1, regrouping = 0 }
end

function SkillSheetRules.Lever(owned: boolean, endsAt: any, readyAt: any, by: any, now: number): LeverView
	local rules = TREE.SignatureRules.RushHour
	local who = if typeof(by) == "string" then by else ""
	if not owned then
		return { state = "Locked", left = 0, share = 0, by = who }
	end
	local ends = num(endsAt)
	local ready = num(readyAt)
	if ends > now then
		local duration = if who == "Marcel" then rules.AutoDurationSeconds else rules.DurationSeconds
		return { state = "Active", left = ends - now, share = math.clamp((ends - now) / duration, 0, 1), by = who }
	end
	if ready > now then
		local left = ready - now
		return { state = "Rest", left = left, share = math.clamp(1 - left / rules.RestSeconds, 0, 1), by = who }
	end
	return { state = "Ready", left = 0, share = 1, by = who }
end

-- « 7:42 » (minutes:secondes), arrondi au-dessus.
function SkillSheetRules.Clock(seconds: number): string
	local total = math.max(0, math.ceil(num(seconds)))
	return string.format("%d:%02d", total // 60, total % 60)
end

-- Étiquette du médaillon (capitales, 13 caractères au plus).
function SkillSheetRules.BellLabel(view: BellView): string
	if view.state == "Coming" then
		return Strings.Fill(SIG.Coming, { time = SkillSheetRules.Clock(view.left) })
	elseif view.state == "Cooldown" then
		return Strings.Fill(SIG.Cooldown, { time = SkillSheetRules.Clock(view.left) })
	elseif view.state == "Regrouping" then
		return Strings.Fill(SIG.Regrouping, { n = view.regrouping })
	elseif view.state == "Ready" then
		return SIG.Ready
	end
	return SIG.BellLabel
end

function SkillSheetRules.LeverLabel(view: LeverView): string
	if view.state == "Active" then
		return Strings.Fill(if view.by == "Marcel" then SIG.ActiveMarcel else SIG.Active, {
			time = SkillSheetRules.Clock(view.left),
		})
	elseif view.state == "Rest" then
		return Strings.Fill(SIG.Rest, { time = SkillSheetRules.Clock(view.left) })
	elseif view.state == "Ready" then
		return SIG.LeverReady
	end
	return SIG.LeverLabel
end

-- Texte d'un refus du serveur (ActionResult « SignatureUse ») : jamais muet, toujours ce qu'il faut faire.
function SkillSheetRules.RefusalText(use: string?, error: string?, left: number?): string
	local R = SIG.Refusals
	local isBell = use == "Bell"
	if error == "Busy" then
		return if isBell then R.BellBusy else R.LeverBusy
	elseif error == "NotReady" then
		if isBell and (left == nil or left <= 0) then
			return R.Regrouping
		end
		return Strings.Fill(if isBell then R.BellNotReady else R.LeverNotReady, {
			time = SkillSheetRules.Clock(left or 0),
		})
	end
	local text = if typeof(error) == "string" then (R :: any)[error] else nil
	return if typeof(text) == "string" then text else R.Unavailable
end

-- ===== Contrôle des textes (tests) =====

-- Fragments que le texte d'effet d'une compétence doit contenir (chiffres de la Config v2) : « 6 % », « 10 s »,
-- « 0,3 », « 2 fois », « +1 », « 3 points ». Sert au test « 64 textes à jour ».
function SkillSheetRules.ExpectedFragments(id: string): { string }
	local node = SkillTreeRules.GetNode(id)
	local fragments: { string } = {}
	if node == nil then
		return fragments
	end
	for _, effect in node.effects do
		local stat, amount = effect.stat, effect.amount
		if stat == "CounterPatience" or stat == "LiftPatience" then
			table.insert(fragments, `{SkillSheetRules.Number(amount)} s`)
		elseif stat == "CounterHelper" then
			table.insert(fragments, SkillSheetRules.Number(amount))
		elseif stat == "LiftRepairSpeed" then
			table.insert(fragments, `{SkillSheetRules.Number(1 / (1 - amount))} fois`)
		elseif stat == "SlopeNote" or stat == "Satisfaction" then
			table.insert(fragments, `+{SkillSheetRules.Number(amount)}`)
		elseif stat == "BarShare" or stat == "SmallShare" or stat == "RentalPackShare" then
			table.insert(fragments, `{SkillSheetRules.Number(amount)} point`)
		else
			table.insert(fragments, `{pct(amount)} %`)
		end
	end
	return fragments
end

return table.freeze(SkillSheetRules)
