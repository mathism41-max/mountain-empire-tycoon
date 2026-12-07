--!strict
-- Story (types) : contrats de l'histoire « L'héritage de la montagne » côté serveur (missions, trouvailles d'Émile, sauvegarde, messages au client). Propriétaire : lead-luau-developer.
-- Module PUR. Missions : Config/Story. Valeurs des trouvailles : Config/Economy.StoryFinds. Règles : Utilities/StoryRules.
-- Serveur : StoryService (aucune interface : boîte de dialogue, journal et bannière sont à l'ui-ux).
-- Références : D13 (DEC-028), DEC-031 point 2, DEC-032, GDD v1.4 §11.3 et §11.4, docs/narrative/CHAPITRE_01_HERITAGE.md.

-- Identifiants SAUVEGARDÉS (story.done, story.finds) : ne jamais renommer. Chapitre 1 : missions 1.1, 1.2, 1.3 et la
-- mission secrète 1.S.
export type MissionId = "Ch01M1" | "Ch01M2" | "Ch01M3" | "Ch01MS"

-- Locked : prérequis non remplis ; Open : en cours (affichable) ; Done : réussie (trouvaille tirée, ou rattrapée en
-- silence au chargement d'un profil d'avant l'histoire : aucune trouvaille).
export type MissionState = "Locked" | "Open" | "Done"

-- Trouvaille d'une mission (GDD v1.4 §11.3) : `cents` > 0 = argent crédité ; 0 = souvenir. `souvenir` = rang du
-- souvenir donné (1 = premier de Config/Story.Souvenirs ; 0 = aucun, trouvaille d'argent). `at` = os.time().
export type FindRecord = { cents: number, souvenir: number, at: number }

-- Forme en mémoire (champ de StoryService).
export type StoryData = {
	done: { [string]: number }, -- mission -> os.time() de réussite (présence = réussie)
	finds: { [string]: FindRecord }, -- mission -> trouvaille tirée (absente : mission rattrapée en silence)
	pity: number, -- missions de suite terminées SANS argent (anti-malchance)
	souvenirs: number, -- souvenirs déjà donnés (le prochain est le rang souvenirs + 1)
}

-- Forme sur disque (compacte) : d = done, f = { [mission] = { cents, souvenir, at } }, p = pity, n = souvenirs.
export type EncodedStory = {
	d: { [string]: number },
	f: { [string]: { number } },
	p: number,
	n: number,
}

-- Résultat du tirage (StoryRules.DrawFind). capped : raison pour laquelle le montant a été réduit ou annulé
-- ("roll" : tirage sans argent ; "early" : plafond des 25 premières minutes ; "share" : plafond D11 ; "min" : sous 1 €).
export type FindDraw = {
	money: boolean,
	cents: number,
	pityAfter: number,
	capped: string?,
}

-- Message serveur -> client (Remote StoryEvent), pour la bannière et le journal de l'ui-ux. Aucune autorité.
--   MissionOpened    : la mission devient « en cours » (l'interface attend un moment calme pour en parler)
--   MissionCompleted : réussie en jeu ; `find` = trouvaille ("Money" + cents, ou "Souvenir" + rang)
--   ChapterOpened    : un chapitre s'ouvre (`chapter`, `mission` = "") : bannière « Chapitre 2 : Les premiers clients »
export type StoryEventKind = "MissionOpened" | "MissionCompleted" | "ChapterOpened"
export type StoryEvent = {
	kind: StoryEventKind,
	mission: string,
	chapter: number,
	find: { kind: "Money" | "Souvenir", cents: number?, souvenir: number? }?,
}

local MISSION_STATES: { [string]: boolean } = table.freeze({ Locked = true, Open = true, Done = true })

return table.freeze({
	MissionStates = MISSION_STATES,
})
