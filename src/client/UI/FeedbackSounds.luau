--!strict
-- FeedbackSounds : identifiants des sons courts de la sensation de jeu (DEC-020). Propriétaire : ui-ux.
-- Clés du prototype : À REMPLIR PAR LE PROPRIÉTAIRE après import (Toolbox > Audio, sons gratuits de Roblox, ou sons originaux importés).
-- Format : "rbxassetid://123456789". Une chaîne vide = pas de son pour cet événement (aucune erreur).
-- Recherches conseillées et durée visée par son : docs/ui/GAME_FEEL.md §4. Un son ne doit jamais dépasser 2 s.
-- `Tuning` (clé réservée, pas un son) : réglage PAR CLÉ d'un son réutilisé sous plusieurs clés, pour les distinguer à
-- l'oreille. volume = facteur (1 = volume de l'événement) ; pitch = hauteur de base (PlaybackSpeed, 1 = normale,
-- multipliée par la hauteur de l'événement puis bornée 0,5..2). Lu par UI/Feedback et Cinematic/SequencePlayer ;
-- clé absente = { volume = 1, pitch = 1 }.

export type Tuning = { volume: number, pitch: number }

-- 2026-12-07 (Studio Director) : PadAppear, PadReady et GuideHint reprennent le ding de PlaceBeauty100 (aucun son
-- nouveau), réglés pour se distinguer ; NON ÉCOUTÉS en jeu (à valider à l'oreille par le propriétaire).
local TUNING: { [string]: Tuning } = {
	-- 2026-12-07 soir (accord du créateur : sons gratuits de la bibliothèque officielle, style doux et chaleureux).
	-- Famille « pop » de l'interface (2026-12-18) : fichiers déjà mixés entre eux, donc même volume final (≈ 0,6) pour tous
	-- et hauteur d'origine ; `volume` compense seulement celui des profils de UI/Feedback.
	Refuse = table.freeze({ volume = 1.1, pitch = 1.0 }),
	UiConfirm = table.freeze({ volume = 1.2, pitch = 1.0 }),
	UiBack = table.freeze({ volume = 1.35, pitch = 1.0 }),
	UiMove = table.freeze({ volume = 2.0, pitch = 1.0 }),
	UiTab = table.freeze({ volume = 1.2, pitch = 1.0 }),
	UiOpen = table.freeze({ volume = 1.2, pitch = 1.0 }),
	UiClose = table.freeze({ volume = 1.35, pitch = 1.0 }),
	Purchase = table.freeze({ volume = 0.75, pitch = 1.0 }),
	Place = table.freeze({ volume = 0.85, pitch = 1.0 }),
	BuildRise = table.freeze({ volume = 0.75, pitch = 1.0 }),
	Upgrade = table.freeze({ volume = 0.75, pitch = 1.0 }),
	PadAppear = table.freeze({ volume = 0.85, pitch = 1.0 }),
	PadReady = table.freeze({ volume = 1.2, pitch = 1.0 }),
	Star = table.freeze({ volume = 0.67, pitch = 1.0 }),
	LevelUp = table.freeze({ volume = 0.67, pitch = 1.0 }),
	JoyFanfare = table.freeze({ volume = 0.75, pitch = 1.0 }),
	Gift = table.freeze({ volume = 0.75, pitch = 1.0 }),
	-- 9 sons gardés par le créateur (18/12 au soir) et leurs réutilisations : hauteur d'origine, même niveau que la famille.
	Hire = table.freeze({ volume = 0.7, pitch = 1.0 }),
	BoostOn = table.freeze({ volume = 0.75, pitch = 1.0 }),
	BoostOff = table.freeze({ volume = 1.0, pitch = 1.0 }),
	Remove = table.freeze({ volume = 0.85, pitch = 1.0 }),
	Coin = table.freeze({ volume = 1.4, pitch = 1.0 }),
	BagUse = table.freeze({ volume = 1.2, pitch = 1.0 }),
	BannerChime = table.freeze({ volume = 1.0, pitch = 1.0 }),
	GuideHint = table.freeze({ volume = 1.2, pitch = 1.0 }),
	Tick = table.freeze({ volume = 1.2, pitch = 1.0 }),
	JoyTick = table.freeze({ volume = 1.0, pitch = 1.0 }),
	BoostGet = table.freeze({ volume = 0.75, pitch = 1.0 }),
	SkillUnlock = table.freeze({ volume = 0.75, pitch = 1.0 }),
	GroomDone = table.freeze({ volume = 0.7, pitch = 1.0 }),
	Recolor = table.freeze({ volume = 1.0, pitch = 1.0 }),
	StationOpen = table.freeze({ volume = 0.8, pitch = 1.0 }),
	-- Gestes de la nouvelle boucle du début (2026-12-17) : fichiers mis au même niveau (crête vers -3 dB), NON ÉCOUTÉS
	-- en jeu ; volumes à régler à l'oreille par le créateur.
	HandsStamp = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsSkisTake = table.freeze({ volume = 0.75, pitch = 1.0 }),
	HandsSkisGive = table.freeze({ volume = 0.7, pitch = 1.0 }),
	-- Sons du paiement choisis par le créateur le 17/12 (ElevenLabs) : NON ÉCOUTÉS en jeu, volumes à régler.
	HandsPayPop = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsPayPop1 = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsPayPop2 = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsPayPop3 = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsPayPop4 = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsPayPop5 = table.freeze({ volume = 0.8, pitch = 1.0 }),
	HandsKaching = table.freeze({ volume = 0.85, pitch = 1.0 }),
	HandsPcOn = table.freeze({ volume = 1.0, pitch = 1.0 }),
	HandsMapPick = table.freeze({ volume = 0.7, pitch = 1.0 }),
	HandsPcBuy = table.freeze({ volume = 0.85, pitch = 1.0 }),
	HandsTreeFall = table.freeze({ volume = 0.85, pitch = 1.0 }),
	HandsRibbonCut = table.freeze({ volume = 0.8, pitch = 1.0 }),
	-- DEC-097 (docs/ui/RARITY_REVEAL.md §4) : un son PROPRE à chaque rareté au déblocage. PROVISOIRE : sons déjà
	-- présents repris à une hauteur différente (aucun nouvel envoi) ; 8 sons originaux demandés au créateur.
	RevealCommon = table.freeze({ volume = 0.8, pitch = 1.1 }), -- grelots clairs
	RevealRare = table.freeze({ volume = 0.9, pitch = 1.0 }), -- arpège de cloches
	RevealEpic = table.freeze({ volume = 1.0, pitch = 0.85 }), -- carillon de verre, plus grave et plus long
	RevealRise = table.freeze({ volume = 0.8, pitch = 0.9 }), -- souffle qui monte (anticipation, Épique et plus)
	RevealLegendary = table.freeze({ volume = 1.0, pitch = 1.0 }), -- fanfare de cloches
	RevealMythic = table.freeze({ volume = 1.0, pitch = 0.84 }), -- fanfare plus grave
	RevealDivine = table.freeze({ volume = 1.0, pitch = 1.12 }), -- carillon montant + souffle, plus clair
	RevealBell = table.freeze({ volume = 0.7, pitch = 0.8 }), -- cloche grave (couche finale, Mythique et plus)
	RevealLimited = table.freeze({ volume = 1.0, pitch = 0.8 }), -- scintillement grave (caméléon)
	-- DEC-097 points 13 à 18 (docs/ui/SAC_ET_REVELATION.md) : PROVISOIRES, sons déjà présents à une autre hauteur.
	RevealFrost = table.freeze({ volume = 0.8, pitch = 1.35 }), -- givre : scintillement plus aigu
	RevealDiamond = table.freeze({ volume = 1.0, pitch = 1.3 }), -- diamant givré : carillon montant, cristallin
	-- DEC-097 point 23 (docs/ui/OUVERTURE_COFFRE.md §10) : PROVISOIRES, sons déjà présents à une autre hauteur.
	ChestThud = table.freeze({ volume = 0.7, pitch = 0.8 }), -- le coffre sort de la neige et se pose
	ChestClimb = table.freeze({ volume = 0.6, pitch = 1.0 }), -- la lumière du couvercle monte d'une rareté
	ChestCreak = table.freeze({ volume = 0.8, pitch = 0.85 }), -- le couvercle s'ouvre (bois qui grince)
	ChestTick = table.freeze({ volume = 0.22, pitch = 1.8 }), -- une carte passe sous le repère de la bande
	ChestStop = table.freeze({ volume = 0.5, pitch = 1.2 }), -- une bande s'arrête (tampon sur le papier)
	IceCrack = table.freeze({ volume = 0.7, pitch = 1.9 }), -- givre : la glace craque
	IceShatter = table.freeze({ volume = 0.9, pitch = 1.6 }), -- diamant givré : la glace éclate
}

return table.freeze({
	Tuning = table.freeze(TUNING),
	Tick = "rbxassetid://132862832872546", -- petit geste, poser un point (maison, choisi par le créateur le 2026-12-18)
	Place = "rbxassetid://78957197515852", -- objet posé : choc doux et pop (maison, choisi par le créateur le 2026-12-18)
	Purchase = "rbxassetid://107223364215717", -- achat : deux pops qui montent (maison, choisi par le créateur le 2026-12-18)
	Refuse = "rbxassetid://110431921109666", -- refus doux (maison, choisi par le créateur le 2026-12-18)
	SnowSweep = "rbxassetid://9119317909", -- bâche qui glisse, neige balayée (ancien son de « Remove »)
	Remove = "rbxassetid://123544598343694", -- démolir (maison, choisi par le créateur le 2026-12-18)
	Upgrade = "rbxassetid://120440249480556", -- amélioration : trois pops, le choc à 0,4 s (maison, choisi par le créateur le 2026-12-18)
	Reward = "rbxassetid://9116394876", -- prime d'objectif (carillon 2 notes + pièces), ≤ 1 s
	Star = "rbxassetid://113168118023757", -- nouvelle étoile : piano (maison, choisi par le créateur le 2026-12-18)
	Gift = "rbxassetid://110255302471547", -- cadeau reçu : cordes pincées et grelots (maison, version B choisie par le créateur le 2026-12-18)
	Coin = "rbxassetid://108696902270900", -- pièce (maison, choisi par le créateur le 2026-12-18)
	StationOpen = "rbxassetid://9114826593", -- station ouverte (cloche de remontée), ≤ 2 s
	UiConfirm = "rbxassetid://113969847765041", -- valider : pop rond (maison, choisi par le créateur le 2026-12-18)
	UiBack = "rbxassetid://134956494042520", -- retour : pop rond qui descend (maison, choisi par le créateur le 2026-12-18)
	-- 2026-12-07 soir : toutes les clés vides remplies avec des sons GRATUITS du créateur « ProSoundEffects » (bibliothèque
	-- officielle de Roblox, userId 7462895450), accord du créateur du jeu ; famille douce et chaleureuse (bois, neige,
	-- carillons, grelots, pages). NON ÉCOUTÉS : à valider à l'oreille au prochain test PS5. Noms : Tick/Refuse « Wood Hit
	-- Giant Wood Beam », Place « Snowball Hits Lands », Purchase « Magic Glows Soft Clusters 1 », Remove « Snow Shovel »,
	-- Upgrade « Synth Sparkle Bell Tone Burst », Reward « Magic Glows 2 », Star « Magic Twirling Spinning Chime », Gift
	-- « Magical Exit Sparkling Clinking Chimes », Coin « Coins Drop Wood Table », StationOpen « Horse Harness Bells »,
	-- UiConfirm « Synth Sparkle Ding », UiBack/UiMove « Switch », Serve « Cash Register », PadHold « Magic Glow Pulsing »,
	-- BuildRise « Snow Falls Breaks Into Powder », Hire « Wood Knock On Wooden Door », BoostOn « Rising Whoosh », BoostOff
	-- « Whoosh Fast Short Dull », SkillUnlock « Synth Sparkle Ping », DailyOpen/UiOpen/UiClose « Scrapbook Open And Turn
	-- Pages », BoostGet « Magic Glows 3 », UiTab « Paper Movement ».
	-- Phase 3 : sons de la bibliothèque gratuite de Roblox (Creator Store, créateurs « Roblox » et « ProSoundEffects »,
	-- prix 0), rien à importer. Identifiants relevés le 2026-12-06 par la recherche du Creator Store ; NON ÉCOUTÉS en jeu
	-- (à valider à l'oreille par le propriétaire ; une chaîne vide coupe le son sans erreur).
	GroomDone = "rbxassetid://95254394608563", -- piste damée : même son que BannerChime (créateur, 2026-12-18 : réutiliser un son validé)
	Recolor = "rbxassetid://132862832872546", -- couleurs appliquées : même son que Tick (créateur, 2026-12-18 : réutiliser un son validé)
	PlaceBeauty100 = "rbxassetid://9126073001", -- « Synth Sparkle Tone High Pitch Bell Tone Ding » (ProSoundEffects, ≈ 1 s)
	-- Refonte (docs/ui/REFONTE_UI.md §11) : clés « neuves ». Choix à faire dans la bibliothèque gratuite de Roblox
	-- (tâche A5, famille bois, neige, cloches, grelots) ; vide = silence, aucune erreur. Aucun envoi de son par l'ui-ux.
	-- LevelUp : provisoire, reprend le « Roblox_UI_Tonal_Stinger » déjà relevé (non écouté) en attendant la tâche A5.
	LevelUp = "rbxassetid://104382282747052", -- niveau supérieur : cors de montagne (maison, choisi par le créateur le 2026-12-18)
	Serve = "rbxassetid://125077526834635", -- Cash Register Open (Universfield, Pixabay), choisi par le créateur 2026-12-11 (assets/audio/choisis)
	PadAppear = "rbxassetid://119363584982210", -- nouveau bouton au sol : pop puis note (maison, choisi par le créateur le 2026-12-18)
	PadReady = "rbxassetid://137570107287411", -- bouton devenu abordable : une note ronde (maison, choisi par le créateur le 2026-12-18)
	PadHold = "rbxassetid://9116393976", -- maintien sur un bouton > 50 € : ton qui monte, 0,5 s
	BuildRise = "rbxassetid://97511193786456", -- un bâtiment apparaît : choc et pops dès le départ (maison, choisi par le créateur le 2026-12-18)
	Hire = "rbxassetid://91172778421483", -- embauche (maison, choisi par le créateur le 2026-12-18)
	BoostOn = "rbxassetid://128730608239575", -- boost activé (maison, choisi par le créateur le 2026-12-18)
	BoostOff = "rbxassetid://105459338376615", -- boost terminé (maison, choisi par le créateur le 2026-12-18)
	SkillUnlock = "rbxassetid://128730608239575", -- compétence : même son que BoostOn (créateur, 2026-12-18 : réutiliser un son validé)
	DailyOpen = "rbxassetid://9118835414", -- fenêtre du cadeau : glissement de bois + grelots, ≤ 0,8 s
	BoostGet = "rbxassetid://128730608239575", -- boost reçu : même son que BoostOn (créateur, 2026-12-18 : réutiliser un son validé)
	GuideHint = "rbxassetid://91976547465916", -- petit conseil (maison, choisi par le créateur le 2026-12-18)
	UiMove = "rbxassetid://77350383266823", -- sélection déplacée : tout petit pop (maison, choisi par le créateur le 2026-12-18)
	UiTab = "rbxassetid://101055242176458", -- onglet : deux petits pops (maison, choisi par le créateur le 2026-12-18)
	UiOpen = "rbxassetid://111746272182010", -- fenêtre ouverte : pops qui montent (maison, choisi par le créateur le 2026-12-18)
	UiClose = "rbxassetid://119861601021171", -- fenêtre fermée : pops qui descendent (maison, choisi par le créateur le 2026-12-18)
	-- DEC-097 : déblocage par rareté (UI/RarityReveal) ; PROVISOIRES, ids repris ci-dessus (Tuning les distingue).
	RevealCommon = "rbxassetid://80485824887539", -- Shimmering Object (Pixabay), créateur 2026-12-11 (assets/audio/choisis)
	RevealRare = "rbxassetid://80485824887539", -- Shimmering Object (Pixabay), créateur 2026-12-11 (assets/audio/choisis)
	RevealEpic = "rbxassetid://118603175224910", -- Level Up 08 (Universfield, Pixabay), créateur 2026-12-11 (assets/audio/choisis)
	RevealRise = "rbxassetid://9125805579", -- BoostOn : souffle montant
	RevealLegendary = "rbxassetid://118603175224910", -- Level Up 08 (Universfield, Pixabay), créateur 2026-12-11 (assets/audio/choisis)
	RevealMythic = "rbxassetid://116648716903113", -- Magic Boom FX (Pixabay), boom à 0,49 s, créateur 2026-12-11 (assets/audio/choisis)
	RevealDivine = "rbxassetid://116648716903113", -- Magic Boom FX (Pixabay), boom à 0,49 s, créateur 2026-12-11 (assets/audio/choisis)
	RevealBell = "rbxassetid://9114826593", -- StationOpen : cloche
	RevealLimited = "rbxassetid://118259787924227", -- Epic Hybrid Logo (Ivan_Luzan, Pixabay), impact à 4,22 s, créateur 2026-12-11 (assets/audio/choisis)
	-- DEC-097 (UI/RarityReveal, UI/ServerBanner, UI/GadgetBag) : PROVISOIRES, ids repris ci-dessus (Tuning).
	RevealFrost = "rbxassetid://9126073001", -- PlaceBeauty100 : scintillement, plus aigu
	RevealDiamond = "rbxassetid://15675043410", -- LevelUp : carillon montant, plus aigu
	BannerChime = "rbxassetid://95254394608563", -- annonce sur le serveur (maison, choisi par le créateur le 2026-12-18)
	BagUse = "rbxassetid://115573814448588", -- objet du sac (maison, choisi par le créateur le 2026-12-18)
	-- DEC-095 (UI/PurchaseJoy) :
	JoyTick = "rbxassetid://132862832872546", -- niveau sans fin : même son que Tick (créateur, 2026-12-18 : réutiliser un son validé)
	JoyFanfare = "rbxassetid://125252706130977", -- très gros moment : orchestre et cloche (maison, choisi par le créateur le 2026-12-18)
	-- DEC-097 point 23 (UI/ChestOpening, UI/ChestStrips, UI/FrostScreen) : PROVISOIRES, ids repris (Tuning).
	ChestThud = "rbxassetid://9119310905", -- Place : toc feutré dans la neige
	ChestClimb = "rbxassetid://9126073001", -- PlaceBeauty100 : ding (hauteur montante à chaque montée)
	ChestCreak = "rbxassetid://9118835414", -- DailyOpen : bois qui glisse + grelots
	ChestTick = "rbxassetid://9126267420", -- Tick : petit coup de bois
	ChestStop = "rbxassetid://9119310905", -- Place : toc, plus aigu
	IceCrack = "rbxassetid://9126267420", -- Tick : coup sec très aigu (en attendant un vrai craquement)
	IceShatter = "rbxassetid://9119317909", -- Remove : souffle de poudreuse, plus aigu
	-- Gestes de la nouvelle boucle du début (interrupteur Features.HandsOnStart) : bruitages ElevenLabs choisis par le
	-- créateur le 2026-12-17 (assets/audio/candidats/gestes-elevenlabs/choisis, ECOUTE.md), envoyés le même jour
	-- (modération en cours à l'envoi). Joués par Feedback.Play(..., { sound = clé }) : tant qu'un son n'est pas chargé
	-- (modération, réseau), l'ancien son de l'événement est joué à sa place, sans erreur.
	HandsStamp = "rbxassetid://116102774450738", -- MET_Geste_Tampon (stamp v1, 0,48 s)
	HandsSkisTake = "rbxassetid://131353521145789", -- MET_Geste_Skis_Prise (skis_take v2, 0,68 s)
	-- REFUSÉ au Play du 17/12 : plus joué par le geste (la clé reste tant que le nouveau son n'est pas choisi).
	HandsSkisGive = "rbxassetid://137426885033754", -- MET_Geste_Skis_Remise (skis_give v2, 1,2 s)
	HandsPayPop = "rbxassetid://71457701134877", -- MET_Paiement_Pop (pop v2, 0,43 s) : un par client payé
	-- 5 variantes très proches du pop et caisse maison (validées par le créateur le 18/12) : fichiers prêts dans
	-- assets/audio/candidats/coffres-final, envoyés le 18/12 (pas chargés, modération : HandsPayPop et Serve).
	HandsPayPop1 = "rbxassetid://73179400857923",
	HandsPayPop2 = "rbxassetid://129763092222758",
	HandsPayPop3 = "rbxassetid://87983689950491",
	HandsPayPop4 = "rbxassetid://115488052121977",
	HandsPayPop5 = "rbxassetid://74855951382166",
	HandsRegister = "rbxassetid://131690066699045",
	HandsKaching = "rbxassetid://99971271470114", -- MET_Paiement_Kaching (ka-ching v2, 0,88 s) : gros achats du PC
	HandsPcOn = "rbxassetid://122228706777903", -- MET PC allumage doux A (clic puis deux notes de bois, 1,2 s ; choix du créateur, 19/12)
	HandsMapPick = "rbxassetid://98292291994029", -- MET_Carte_Choix (map_pick v3, 0,48 s)
	HandsPcBuy = "rbxassetid://127482647396611", -- MET_PC_Achat (pc_buy v2, 0,88 s)
	HandsTreeFall = "rbxassetid://73618924213286", -- MET_Piste_Sapin (tree_fall v3, 1,2 s)
	HandsRibbonCut = "rbxassetid://100155801047767", -- MET_Piste_Ciseaux (ribbon_cut v1, 0,48 s)
})
