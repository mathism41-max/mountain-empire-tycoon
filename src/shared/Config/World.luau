--!strict
-- World : noms et conventions de la carte (MET_Map, vallées, zones) et échelle du monde. Propriétaire : lead-luau-developer.
-- Lu par ValleyService (serveur) et BuildController (client). La carte elle-même est créée dans la place par
-- tools/studio/BuildGreybox.luau (outil autonome : il RECOPIE ces noms, à garder alignés).
-- docs/TechnicalArchitecture.md §1, §2.

export type WorldConfig = {
	MapName: string, -- Workspace.<MapName>
	ValleysFolderName: string, -- MET_Map.<ValleysFolderName>.<ValleyPrefix><i>
	ValleyPrefix: string,
	ValleyCount: number,
	OriginName: string, -- Part ancrée invisible : repère local de la vallée (translation seule, DEC-011)
	SpawnName: string, -- Part : apparition du joueur
	StationName: string, -- Folder : la station reconstruite par le serveur
	ZonesName: string, -- Model (ModelStreamingMode Persistent) : Parts de zone
	DressingName: string, -- Model : décor « station abandonnée » des vallées libres
	ZoneTag: string, -- tag CollectionService des Parts de zone
	DressingStoreName: string, -- ServerStorage.<DressingStoreName> : décors rangés des vallées occupées
	-- Échelle (provisoire, à confirmer par l'Art) : 1 mètre de jeu = StudsPerMeter studs. Échelle compressée
	-- (un avatar de 5 studs « mesure » 5 m) pour que 6 vallées de pistes de 150 à 400 m tiennent dans le
	-- budget mémoire mobile. Les distances de Config/Economy (mètres) sont converties avec cette valeur.
	StudsPerMeter: number,
	RaycastHeight: number, -- hauteur (studs) au-dessus de l'Origin d'où part le rayon vertical de ToWorld
	RespawnDelay: number, -- secondes avant la réapparition après une mort (CharacterAutoLoads = false)
}

local World: WorldConfig = table.freeze({
	MapName = "MET_Map",
	ValleysFolderName = "Valleys",
	ValleyPrefix = "Valley_",
	ValleyCount = 6,
	OriginName = "Origin",
	SpawnName = "Spawn",
	StationName = "Station",
	ZonesName = "Zones",
	DressingName = "Dressing_Abandoned",
	ZoneTag = "MET_BuildZone",
	DressingStoreName = "MET_DressingStore",
	StudsPerMeter = 1,
	RaycastHeight = 600,
	RespawnDelay = 3,
})

return World
