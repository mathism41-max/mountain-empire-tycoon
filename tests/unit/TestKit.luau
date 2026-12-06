--!strict
-- TestKit : micro-framework de tests unitaires (assertions + exécution des specs). Propriétaire : lead-luau-developer.
-- Aucune dépendance. Une spec est un ModuleScript "<Nom>.spec" qui renvoie function(test: TestKit.TestFn).

export type TestFn = (name: string, body: () -> ()) -> ()
export type Spec = (test: TestFn) -> ()
export type Result = { passed: number, failed: number, failures: { string } }

local TestKit = {}

local function describe(value: unknown): string
	if typeof(value) == "string" then
		return `"{value}"`
	end
	return tostring(value)
end

function TestKit.Equal(actual: unknown, expected: unknown, label: string?)
	if actual ~= expected then
		error(`{label or "Equal"} : attendu {describe(expected)}, obtenu {describe(actual)}`, 2)
	end
end

function TestKit.Near(actual: number, expected: number, tolerance: number, label: string?)
	if typeof(actual) ~= "number" or math.abs(actual - expected) > tolerance then
		error(`{label or "Near"} : attendu {expected} ± {tolerance}, obtenu {describe(actual)}`, 2)
	end
end

function TestKit.True(value: unknown, label: string?)
	if value ~= true then
		error(`{label or "True"} : attendu true, obtenu {describe(value)}`, 2)
	end
end

function TestKit.Nil(value: unknown, label: string?)
	if value ~= nil then
		error(`{label or "Nil"} : attendu nil, obtenu {describe(value)}`, 2)
	end
end

-- Exécute une liste de specs nommées ; chaque test tourne sous pcall et n'interrompt pas les autres.
function TestKit.Run(specs: { { name: string, spec: Spec } }): Result
	local result: Result = { passed = 0, failed = 0, failures = {} }
	for _, entry in specs do
		entry.spec(function(name: string, body: () -> ())
			local ok, err = pcall(body)
			if ok then
				result.passed += 1
			else
				result.failed += 1
				table.insert(result.failures, `[{entry.name}] {name} : {err}`)
			end
		end)
	end
	return result
end

return table.freeze(TestKit)
