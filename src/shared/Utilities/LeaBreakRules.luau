--!strict
-- LeaBreakRules : règles PURES de la pause café de Léa (quand elle part et revient, quels clients elle laisse au joueur, bonus). Aucune horloge, aucun argent crédité ici. Propriétaire : lead-luau-developer.
--
-- Décision du créateur (2026-12-18) : toutes les 5 min pendant 15 s, la 1re après 10 min de jeu. Jamais une perte : elle
-- encaisse à moitié (un client sur deux), les autres ATTENDENT ; le joueur peut les tamponner, sinon elle les reprend à
-- son retour. Le joueur en a tamponné au moins un : bonus et « Merci patron ! ».
-- Retour du créateur (19/12) : jamais pendant l'ouverture d'un coffre. `held` (coffre à l'écran) repousse la pause à
-- AfterChestSeconds après sa fermeture ; une pause déjà commencée que le joueur n'a pas pu aider est annulée et
-- repoussée de même (s'il a déjà tamponné un client, elle finit normalement et il garde son bonus).
-- État de session seulement (rien n'est sauvegardé).
--
--   LeaBreakRules.New(): Break
--   LeaBreakRules.Step(state, now, playSeconds, working, held?): "Start" | "End" | nil   -- fait avancer `state`
--   LeaBreakRules.Kept(state, ready): { [number]: boolean }?   -- clients laissés au joueur (nil : pas en pause)
--   LeaBreakRules.Served(state)                                -- le joueur vient de tamponner un client
--   LeaBreakRules.Bonus(state, cents?): number                 -- à lire après "End"

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LeaBreak = require(ReplicatedStorage.Shared.Config.LeaBreak)

export type Break = {
	nextAt: number?, -- début de la prochaine pause (nil : pas encore fixé)
	endsAt: number?, -- fin de la pause en cours (nil : elle travaille)
	seen: { [number]: boolean }, -- clients déjà répartis dans cette pause : vrai = laissé au joueur
	turn: number, -- clients répartis (le 1er de la 1re pause est laissé au joueur)
	byHand: number, -- clients tamponnés par le joueur pendant la pause en cours ou la dernière finie
}

local LeaBreakRules = {}

local function finite(value: number?): boolean
	return value ~= nil and value == value and math.abs(value) < math.huge
end

function LeaBreakRules.New(): Break
	return { nextAt = nil, endsAt = nil, seen = {}, turn = 0, byHand = 0 }
end

-- `working` : Léa embauchée, interrupteur allumé. Faux pendant une pause : elle revient tout de suite.
function LeaBreakRules.Step(
	state: Break,
	now: number,
	playSeconds: number?,
	working: boolean,
	held: boolean?
): ("Start" | "End")?
	if not finite(now) then
		return nil
	end
	local endsAt = state.endsAt
	if endsAt ~= nil then
		local missed = held == true and state.byHand == 0
		if working and now < endsAt and not missed then
			return nil
		end
		state.endsAt = nil
		state.seen = {}
		if not working then
			state.nextAt = nil
		elseif missed then
			state.nextAt = now + LeaBreak.AfterChestSeconds
		end
		return "End"
	end
	if not working then
		state.nextAt = nil
		return nil
	end
	local nextAt = state.nextAt
	if nextAt == nil then
		if not finite(playSeconds) then
			return nil -- temps de jeu pas encore connu : jamais de pause trop tôt
		end
		-- 10 min déjà passées quand elle se met au travail (embauche tardive, joueur qui revient) : un intervalle entier.
		local left = LeaBreak.FirstPlaySeconds - (playSeconds :: number)
		state.nextAt = now + (if left > 0 then left else LeaBreak.EverySeconds)
		return nil
	end
	if held then
		state.nextAt = math.max(nextAt, now + LeaBreak.AfterChestSeconds)
		return nil
	end
	if now < nextAt then
		return nil
	end
	state.endsAt = now + LeaBreak.LastSeconds
	state.nextAt = now + LeaBreak.EverySeconds
	state.seen = {}
	state.byHand = 0
	return "Start"
end

-- `ready` : clients qui attendent leur tampon, dans l'ordre. Chacun est réparti UNE fois par pause.
function LeaBreakRules.Kept(state: Break, ready: { number }): { [number]: boolean }?
	if state.endsAt == nil then
		return nil
	end
	local kept: { [number]: boolean } = {}
	for _, id in ready do
		local left = state.seen[id]
		if left == nil then
			state.turn += 1
			left = state.turn % LeaBreak.ServeOneIn ~= 0
			state.seen[id] = left
		end
		if left then
			kept[id] = true
		end
	end
	return kept
end

function LeaBreakRules.Served(state: Break)
	if state.endsAt ~= nil then
		state.byHand += 1
	end
end

function LeaBreakRules.Bonus(state: Break, cents: number?): number
	return if state.byHand > 0 then cents or LeaBreak.BonusCents else 0
end

return LeaBreakRules
