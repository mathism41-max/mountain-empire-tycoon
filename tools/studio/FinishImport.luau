--!strict
-- FinishImport.luau : finition d'un modèle du kit après envoi Open Cloud + insert_asset (DEC-025, Studio Director).
-- Outil d'import en Édition, pas du code de jeu (synchronisé seulement par le projet Rojo de développement).
-- Usage (execute_luau, VM Edit) :
--   local finish = loadstring(game.ServerStorage.DevTools.FinishImport.Source)()
--   return finish({ instance = <Model inséré>, name = "MET_Sign_Marker_A", folder = "Signage",
--                   x = 0.90, y = 5.96, z = 0.43, parts = 3 })
-- Étapes : mesure de l'emprise réelle (coins des pièces dans le monde), mise à l'échelle sur la hauteur attendue,
-- contrôle des deux autres axes (± 2 %, détecte un quart de tour), palette de l'Art (ApplyPalette, copie exacte de
-- tools/blender/apply_palette_studio.luau), ancrage, pivot au sol au centre de l'emprise (Art Bible §21),
-- rangement à ReplicatedStorage.MET_Assets.<folder>.<name>. Ne remplace jamais un modèle déjà rangé sous ce nom.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")

type Args = {
	instance: Instance,
	name: string,
	folder: string,
	x: number,
	y: number,
	z: number,
	parts: number,
	groundOffset: number?, -- studs entre le sol et le bas du modèle (matelas de pylône : 1,07)
}

local TOLERANCE = 0.02

local function worldBounds(root: Instance): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, p in list do
		if p:IsA("BasePart") then
			local h = p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						lo = lo:Min(w)
						hi = hi:Max(w)
					end
				end
			end
		end
	end
	return lo, hi
end

local function close(a: number, b: number): boolean
	return math.abs(a - b) <= TOLERANCE * math.max(b, 0.05)
end

return function(args: Args): { [string]: any }
	local report: { [string]: any } = { name = args.name }
	local inst = args.instance
	local folderRoot = ReplicatedStorage:FindFirstChild("MET_Assets")
	local folder = if folderRoot then folderRoot:FindFirstChild(args.folder) else nil
	if not folder then
		report.error = "dossier MET_Assets." .. args.folder .. " absent"
		return report
	end
	if folder:FindFirstChild(args.name) then
		report.error = "déjà rangé sous ce nom : rien remplacé"
		return report
	end

	-- Un Model racine (le contenu inséré peut être une pièce seule ou un Model).
	local model: Model
	if inst:IsA("Model") then
		model = inst
	else
		model = Instance.new("Model")
		model.Parent = inst.Parent
		inst.Parent = model
	end
	model.Name = args.name
	-- insert_asset pose un lien de paquet : on garde une copie locale (sinon une mise à jour du paquet
	-- effacerait l'échelle et la palette posées ici).
	local link = model:FindFirstChildWhichIsA("PackageLink", true)
	report.packageUnlinked = link ~= nil
	if link then
		link:Destroy()
	end
	-- L'insertion tourne le modèle d'un angle quelconque autour de la verticale : on remet le repère
	-- du pivot (qui suit les axes du fichier) aligné sur les axes du monde.
	local pivot = model:GetPivot()
	local _, yaw = pivot:ToOrientation()
	report.yawRemoved = math.floor(math.deg(yaw) * 100 + 0.5) / 100
	-- Constaté le 2026-12-06 sur les 73 objets : après insertion, la façade est côté +Z ; demi-tour pour
	-- la mettre côté -Z (convention de l'Art Bible et de Roblox).
	model:PivotTo(CFrame.new(pivot.Position) * CFrame.Angles(0, math.pi, 0))
	model:SetAttribute("MET_FacadeFix", "180")

	local meshCount = 0
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			meshCount += 1
		end
	end
	report.meshParts = meshCount
	report.partsExpected = args.parts

	-- Échelle sur la hauteur, puis contrôle des deux autres axes.
	local lo, hi = worldBounds(model)
	local size = hi - lo
	report.sizeBefore = string.format("%.2f x %.2f x %.2f", size.X, size.Y, size.Z)
	if size.Y <= 0 then
		report.error = "aucune pièce mesurable"
		return report
	end
	local factor = args.y / size.Y
	report.factor = math.floor(factor * 10000 + 0.5) / 10000
	if math.abs(factor - 1) > 0.005 then
		model:ScaleTo(model:GetScale() * factor)
		lo, hi = worldBounds(model)
		size = hi - lo
	end
	report.sizeAfter = string.format("%.2f x %.2f x %.2f", size.X, size.Y, size.Z)
	report.sizeExpected = string.format("%.2f x %.2f x %.2f", args.x, args.y, args.z)
	if close(size.X, args.x) and close(size.Z, args.z) then
		report.orientation = "ok (ou demi-tour : contrôle visuel)"
	elseif close(size.X, args.z) and close(size.Z, args.x) then
		report.orientation = "QUART DE TOUR : à corriger"
	else
		report.orientation = "ÉCART DE TAILLE : à vérifier"
	end

	-- Palette de l'Art (matières, couleurs, collisions, ancrage) sur ce seul modèle.
	local palette = (game :: any).ServerStorage.DevTools:FindFirstChild("ApplyPalette")
	if palette then
		Selection:Set({ model })
		local chunk = loadstring(palette.Source)
		if chunk then
			chunk()
		end
		Selection:Set({})
	else
		report.palette = "ApplyPalette absent"
	end
	local unknown = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			if d:IsA("MeshPart") then
				local _, key = string.match(d.Name, "^(.+)_(%a+)$")
				if not key then
					table.insert(unknown, d.Name)
				end
			end
		end
	end
	report.unknownKeys = unknown

	-- Pivot au sol, au centre de l'emprise, axes du monde ; modèle posé à l'origine puis rangé.
	lo, hi = worldBounds(model)
	local centre = (lo + hi) / 2
	model.WorldPivot = CFrame.new(centre.X, lo.Y - (args.groundOffset or 0), centre.Z)
	model:PivotTo(CFrame.new(0, 0, 0))
	model.Parent = folder
	report.path = model:GetFullName()
	ChangeHistoryService:SetWaypoint("MET : import " .. args.name)
	return report
end
