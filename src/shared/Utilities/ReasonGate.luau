--!strict
-- ReasonGate : interrupteur à raisons CUMULÉES (coupé tant qu'au moins une raison est posée), logique pure ; l'effet est injecté. Propriétaire : lead-luau-developer.
--
-- Relecture QA S3-27 (2026-12-11) : l'arène des coffres mémorisait ProximityPromptService.Enabled puis le réécrivait à la
-- fin, écrasant un changement fait entre-temps par un autre système. Avec ce module (client : Controllers/PromptGate),
-- chaque système pose ou lève SA raison ; les invites ne reviennent que lorsque plus aucune raison ne reste (même idée
-- que le gel de BuildController). Testé : tests/unit/ChestArena.spec.

local ReasonGate = {}

export type Gate = {
	Set: (self: Gate, reason: string, on: boolean) -> boolean, -- vrai si l'état coupé / ouvert a changé
	IsBlocked: (self: Gate) -> boolean,
	Has: (self: Gate, reason: string) -> boolean,
	Count: (self: Gate) -> number,
}

type GateImpl = Gate & {
	reasons: { [string]: boolean },
	blocked: boolean,
	apply: (blocked: boolean) -> (),
}

-- `apply(blocked)` est appelé à chaque CHANGEMENT d'état (coupé <-> ouvert), jamais pour une raison de plus ou de moins
-- qui ne change rien.
function ReasonGate.new(apply: (blocked: boolean) -> ()): Gate
	local gate = {
		reasons = {},
		blocked = false,
		apply = apply,
	} :: GateImpl

	function gate.Set(self: GateImpl, reason: string, on: boolean): boolean
		if typeof(reason) ~= "string" or #reason == 0 then
			return false
		end
		self.reasons[reason] = if on then true else nil
		local blocked = next(self.reasons) ~= nil
		if blocked == self.blocked then
			return false
		end
		self.blocked = blocked
		self.apply(blocked)
		return true
	end

	function gate.IsBlocked(self: GateImpl): boolean
		return self.blocked
	end

	function gate.Has(self: GateImpl, reason: string): boolean
		return self.reasons[reason] == true
	end

	function gate.Count(self: GateImpl): number
		local n = 0
		for _ in self.reasons do
			n += 1
		end
		return n
	end

	return gate :: any
end

return table.freeze(ReasonGate)
