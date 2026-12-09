--!strict
-- Prestream : préchargement du décor de « L'héritage d'Émile » : Player:RequestStreamAroundAsync sur les points clés de la caméra (vallée, téléski, banc, chalet…), à l'étape 2 de la quête puis au départ ; non bloquant, ou attendu au plus N secondes pendant le noir du départ (risque 3). Propriétaire : lead-luau-developer.
--
-- Sans StreamingEnabled : rien à faire. Les accessoires de la cinématique viennent de ReplicatedStorage (jamais
-- diffusés en différé). Pendant la lecture, StreamKeeper suit la trajectoire (comme les autres cinématiques).
-- Bilan dans la sortie : « [Heritage] décor : n points demandés, x prêts en y s ».
--
-- API : Prestream.Request(points, wait): number  -- wait = secondes d'attente au plus (0 : non bloquant) ; renvoie le
--                                                 -- nombre de points prêts à la fin de l'attente

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Prestream = {}

local REQUEST_TIMEOUT = 8

function Prestream.Request(points: { Vector3 }, wait: number): number
	if not Workspace.StreamingEnabled or #points == 0 then
		return #points
	end
	local player = Players.LocalPlayer
	local done = 0
	local from = os.clock()
	for _, point in points do
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(point, REQUEST_TIMEOUT)
			end)
			done += 1
		end)
	end
	if wait > 0 then
		local deadline = from + wait
		while done < #points and os.clock() < deadline do
			task.wait(0.05)
		end
		print(
			`[Heritage] décor : {#points} point(s) demandé(s), {done} prêt(s) en {string.format(
				"%.2f",
				os.clock() - from
			)} s`
		)
	end
	return done
end

return Prestream
