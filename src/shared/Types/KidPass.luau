--!strict
-- KidPass (Types) : CONTRAT de la petite vue du forfait de l'enfant (lot Lead « monde vivant 2 », 2026-12-10) : données passées par Controllers/KidPassController à la vue d'interface (UI/KidPassView, à reprendre par ui-ux). Propriétaire : lead-luau-developer.
--
-- Affichage seulement, données LOCALES (aucune Remote, rien de sauvegardé, rien de vérifié par le serveur) :
--   kidName      : prénom de l'enfant (Config/KidPass.Names, tiré au hasard à chaque apparition)
--   ownerName    : DisplayName du joueur (la vue écrit « La station de {name} » : UI/Strings.Return.Station)
--   day, month, year : date du jour (horloge LOCALE du joueur, os.date("*t")) ; la vue la met en forme
-- La vue fournit aussi le texte imprimé sur la carte du monde (SurfaceGui PassGui : Title, Sub), pour que les deux
-- disent la même chose.
--
-- Interface attendue d'une vue (UI/KidPassView aujourd'hui, vue minimale du Lead) :
--   View.Show(data: PassData, onClose: () -> ())   -- ouvre la vue ; onClose appelé une fois à la fermeture
--   View.Hide()                                    -- ferme (sans effet si fermée)
--   View.IsOpen(): boolean
--   View.CardTexts(data: PassData): CardTexts      -- textes imprimés sur la carte du monde
--   View.PromptVerb(): string                      -- verbe de l'invite (« Voir son forfait »)

export type PassData = {
	kidName: string,
	ownerName: string,
	day: number, -- 1..31
	month: number, -- 1..12
	year: number,
}

export type CardTexts = { title: string, sub: string }

return {}
