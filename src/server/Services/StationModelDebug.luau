--!strict
-- StationModelDebug : commandes MET_Debug des modèles de station (DEC-098 ; dérogation ModelsOn, état, adoption et décors par le chemin du serveur). Propriétaire : lead-luau-developer.
-- Enregistrées par Services/DebugService (Studio seulement : la BindableFunction MET_Debug n'existe qu'en Studio).
-- Chaque commande qui ÉCRIT passe par le même chemin que les Remotes (StationModelService) et exige la dérogation
-- « StationModels » (Studio + store de test) ou le drapeau de la Config. Aucune Remote.
--
-- Commandes (D = ServerScriptService.MET_Debug) :
--   D:Invoke("ModelsOn", on?, cible?)                   -> dérogation « StationModels » du joueur
--   D:Invoke("Models", cible?)                          -> modèle, débloqués, étape, emplacements ouverts / remplis, faits
--   D:Invoke("ModelAdopt", id, cible?)                  -> adoption (même chemin que la Remote ; attente remise à 0)
--   D:Invoke("DecorSet", slotId, index, baseKey?, cible?) -> pose (même chemin que la Remote)
--   D:Invoke("DecorClear", slotId, cible?)              -> retrait
--   D:Invoke("DecorAuto", "Fill" | "Redo", cible?)      -> « Décorer pour moi » (aperçu puis action)
--
-- API publique :
--   StationModelDebug.Register(commands, resolvePlayer, noPlayer)
--   StationModelDebug.Help: { string }

local FeatureGate = require(script.Parent.FeatureGate)
local StationModelService = require(script.Parent.StationModelService)

type Reply = { [string]: any }
type Commands = { [string]: (...unknown) -> Reply }

local StationModelDebug = {}

StationModelDebug.Help = table.freeze({
	"ModelsOn [true|false] [cible]  (Studio + store de test : drapeau StationModels ignoré pour ce joueur)",
	"Models [cible]  (modèle, débloqués, étape, emplacements, faits)",
	"ModelAdopt <id> [cible]  (chemin du serveur, comme la Remote)",
	"DecorSet <slotId> <index 0..256> [baseKey] [cible]",
	"DecorClear <slotId> [cible]",
	"DecorAuto <Fill|Redo> [cible]",
})

function StationModelDebug.Register(
	commands: Commands,
	resolvePlayer: (unknown) -> Player?,
	noPlayer: (unknown) -> Reply
)
	commands.ModelsOn = function(on: unknown, target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local done = FeatureGate.SetOverride("StationModels", player, on ~= false)
		return {
			ok = done,
			error = if done then nil else "Studio + store _DEV ou mémoire seulement",
			on = FeatureGate.IsOn("StationModels", player),
		}
	end

	commands.Models = function(target: unknown): Reply
		local player = resolvePlayer(target)
		if player == nil then
			return noPlayer(target)
		end
		local state = StationModelService.GetDebugState(player)
		state.ok = true
		return state
	end

	local function guarded(player: Player?, target: unknown, fn: (Player) -> Reply): Reply
		if player == nil then
			return noPlayer(target)
		end
		if not StationModelService.IsEnabled(player) then
			return { ok = false, error = "drapeau StationModels éteint (ModelsOn d'abord)" }
		end
		return fn(player)
	end

	commands.ModelAdopt = function(id: unknown, target: unknown): Reply
		return guarded(resolvePlayer(target), target, function(player: Player): Reply
			local ok, err = StationModelService.Adopt(player, id)
			return { ok = ok, error = err }
		end)
	end

	commands.DecorSet = function(slotId: unknown, index: unknown, baseKey: unknown, target: unknown): Reply
		-- 3e argument facultatif : un nom de joueur à la place de baseKey est accepté (objet de coffre).
		if target == nil and typeof(baseKey) == "string" and resolvePlayer(baseKey) ~= nil and index ~= 0 then
			target, baseKey = baseKey, nil
		end
		return guarded(resolvePlayer(target), target, function(player: Player): Reply
			local ok, err, cost = StationModelService.SetDecor(player, slotId, tonumber(index :: any), baseKey)
			return { ok = ok, error = err, cost = cost }
		end)
	end

	commands.DecorClear = function(slotId: unknown, target: unknown): Reply
		return guarded(resolvePlayer(target), target, function(player: Player): Reply
			local ok, err = StationModelService.ClearDecor(player, slotId)
			return { ok = ok, error = err }
		end)
	end

	commands.DecorAuto = function(scope: unknown, target: unknown): Reply
		return guarded(resolvePlayer(target), target, function(player: Player): Reply
			local preview = StationModelService.Preview(player, scope)
			local ok, err, plan = StationModelService.Auto(player, scope)
			return {
				ok = ok,
				error = err,
				preview = preview,
				cost = if plan then plan.cost else nil,
				placed = if plan then plan.placed else nil,
				empty = if plan then plan.empty else nil,
			}
		end)
	end
end

return StationModelDebug
