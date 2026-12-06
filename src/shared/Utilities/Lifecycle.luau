--!strict
-- Lifecycle : charge les ModuleScripts d'un dossier puis appelle Init() de tous, puis Start() de tous. Propriétaire : lead-luau-developer.
-- Utilisé par main.server (Services) et main.client (Controllers). Ordre déterministe : alphabétique.
-- Init() : références et état local uniquement, synchrone (ne doit pas yield). Start() : connexions, boucles ;
-- chaque Start() tourne dans son propre thread (task.spawn) pour qu'un module lent ne bloque pas les autres.

export type Module = {
	Init: (() -> ())?,
	Start: (() -> ())?,
}

local Lifecycle = {}

function Lifecycle.Run(container: Instance, label: string)
	local prefix = `[{label}]`
	local loaded: { { name: string, module: Module } } = {}

	local children = container:GetChildren()
	table.sort(children, function(a, b)
		return a.Name < b.Name
	end)

	-- 1. require
	for _, child in children do
		if child:IsA("ModuleScript") then
			local ok, result = pcall(require, child)
			if not ok then
				warn(`{prefix} Échec require {child.Name} : {result}`)
			elseif typeof(result) ~= "table" then
				warn(`{prefix} {child.Name} ne renvoie pas une table, ignoré`)
			else
				table.insert(loaded, { name = child.Name, module = result :: Module })
			end
		end
	end

	-- 2. Init (un module dont Init échoue n'est pas démarré)
	local initialized: { { name: string, module: Module } } = {}
	for _, entry in loaded do
		local init = entry.module.Init
		local ok, err = true, nil :: unknown
		if init then
			ok, err = pcall(init)
		end
		if ok then
			table.insert(initialized, entry)
		else
			warn(`{prefix} Échec Init {entry.name} : {err}`)
		end
	end

	-- 3. Start
	for _, entry in initialized do
		local start = entry.module.Start
		if start then
			task.spawn(function()
				local ok, err = pcall(start)
				if not ok then
					warn(`{prefix} Échec Start {entry.name} : {err}`)
				end
			end)
		end
	end

	print(`{prefix} {#initialized}/{#loaded} module(s) initialisé(s) et démarré(s)`)
end

return Lifecycle
