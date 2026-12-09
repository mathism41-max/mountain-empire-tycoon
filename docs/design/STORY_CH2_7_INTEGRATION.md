# Chapitres 2 à 7 : branchement dans le jeu (serveur) et contrat de textes

Propriétaire : lead-luau-developer (document demandé par le Studio Director) · Relecteurs : ui-ux, narrative-designer, game-economy-designer · 2026-12-08 · Statut : **généré** (règles testées par `tests/unit/StoryChapters.spec`, non exécutées en Studio à la livraison ; rien n'est vérifié en jeu).

Sources : `docs/narrative/CHAPITRE_02..07_*.md`, `CHAPITRES_02_07_RESUME.md`. Code : `src/shared/Config/Story.luau` (missions, ouvertures, valeurs provisoires `Tuning`), `Types/Story.luau` (identifiants, grandeurs), `Utilities/StoryRules.luau`, `Utilities/StoryFacts.luau`, `server/Services/StoryService.luau`.

## 1. Principes

- Aucune nouvelle mécanique de jeu, aucune nouvelle Remote, aucun champ de sauvegarde (schéma v14 inchangé : `story.done` / `story.finds` gardent les identifiants ; 33 missions de 6 à 7 caractères, sous le pire cas mesuré par `SaveV8.spec` : 42 missions).
- Conditions lues par le **serveur** : objectifs existants, grandeurs du profil (`StoryFacts.Of`), attente depuis l'ouverture de la mission (`waitSeconds`) ou skieurs accueillis depuis l'ouverture (`gainSkiers`). Attente et skieurs sont comptés **en mémoire** depuis l'instant où la mission est vue « en cours » dans la session (reconnexion = l'attente repart).
- Chaque mission réussie en jeu : trouvaille de Steve (règle existante, plafonds D11) et XP fixe « Mission » (ProgressService). Rattrapage silencieux au chargement (DEC-030), **jamais** pour une condition passagère (nuit, Fête, cabane du jour).
- Une mission ne s'ouvre jamais avant son chapitre. Missions secondaires (`optional`) et secrètes : restent ouvertes après leur chapitre.

## 2. Ouverture des chapitres (`StoryRules.ChapterOf`, en chaîne)

| Ch. | Palier (grandeur) | Et fin du chapitre précédent | Remplacement |
|---|---|---|---|
| 2 | bouton `Notebook` acheté (inchangé, DEC-053) | — | — |
| 3 | `ChairSections >= 2` | `Ch02M3` réussie | aussi ouvert dès `ChairSections >= 3` (section 3 achetée) |
| 4 | `GuideBest >= 1` (1re note du Guide) | `Ch03M2` | — |
| 5 | `Treehouse = 1` (cabane achevée) | `Ch04M3` | — |
| 6 | `Hotel = 1` (hôtel achevé) | `Ch05M3` | — |
| 7 | `Lights >= 4` (lampadaires / bornes posés) | `Ch06M3` | **l'éclairage nocturne n'existe pas côté serveur** (Q-A non tranchée) : 4 décors « Lighting » |

## 3. Missions et conditions retenues

« Scène » = attente en jeu pendant laquelle l'interface montre le dialogue (la cinématique ou le figurant n'existe pas).

| Id | Mission | Ouverture | Réussite retenue | Écart avec le texte |
|---|---|---|---|---|
| Ch02M1 | Les sièges de Steve | chapitre 2 | `ChairSections >= 2` | aucun |
| Ch02M2 | Les rumeurs du guichet | `Ch01M3` | attente 180 s | rumeurs envoyées par le serveur -> attente ; l'interface montre 3 rumeurs |
| Ch02M3 | Les empreintes | `Ch02M1` + `Ch02M2`, ou `ChairSections >= 3` | scène 60 s | empreintes, proximité 10 m et cinématique n° 3 absentes |
| Ch02MS | Le banc des habitués (secrète) | `Ch02M2` | `Benches >= 1` | Firmin absent ; un banc déjà posé suffit |
| Ch03M1 | Le haut de la ligne | chapitre 3 | `ChairSections >= 3` | aucun |
| Ch03M2 | La photo | `Ch03M1` | scène 60 s | cinématique n° 4 absente |
| Ch03MS | La pierre de Steve (secrète) | `Ch03M1` | `SummitFound = 1` | aucun (découverte du site existante) |
| Ch03MA | La deuxième piste (secondaire) | `Ch03M1` | `Slopes >= 2` | `SecondSlopeColor` n'existe pas : couleur non vérifiée |
| Ch04M1 | L'homme au carnet rouge | chapitre 4 | scène 60 s | inspecteur absent |
| Ch04M2 | Deux flocons | `Ch04M1` | `GuideBest >= 2` | aucun ; tant qu'elle est ouverte, `GuideService` avance la visite (sonde `SetMissionProbe`) |
| Ch04M3 | Le code des couleurs | `Ch04M2` | attente 120 s | cadenas et Remote `StoryLockTry` absents : énigme montrée par l'interface (indices puis solution) |
| Ch04MA | Les enfants du village (4.A1) | chapitre 4 | objectif `OpenSkiSchool` | `BuildSchool` -> `OpenSkiSchool` |
| Ch04MB | La piste du haut (4.A2) | chapitre 4 | objectif `ThirdSlope` | `OpenThirdSlope` -> `ThirdSlope` |
| Ch05M1 | Le carnet du gardien | chapitre 5 | `CabinToday = 1` (chocolat de Steve pris aujourd'hui = entrée dans la cabane) | pierre 1 absente : le carnet est « posé dans ta cabane » |
| Ch05M2 | Six pierres | `Ch05M1` | `SummitFound = 1` + attente 120 s | 6 pierres absentes : la pierre de Steve (site du sommet) |
| Ch05M3 | Quelqu'un d'autre cherche | `Ch05M2` | scène 60 s | 6e pierre et scène « Les traces » absentes |
| Ch05MA | Le chocolat d'altitude | chapitre 5 | objectif `OpenAltBar` | `BuildAltitudeBar` -> `OpenAltBar` |
| Ch05MS | Les empreintes reviennent (secrète) | `Ch05M1` | `Night = 1` | nuits de Lueur et empreintes absentes : être là une nuit |
| Ch06M1 | L'offre | chapitre 6 | scène 60 s | lettres, cinématique n° 5 et réponse à Victor (non sauvegardée) |
| Ch06M2a | Défi Darmont, manche 1 | `Ch06M1` | objectif `Star4` | cible de réputation calculée absente |
| Ch06M2b | Manche 2 | `Ch06M2a` | 100 skieurs accueillis depuis l'ouverture | fenêtre de 10 min et cible absentes |
| Ch06M2c | Manche 3 | `Ch06M2b` | `Party = 1` (une Fête en cours) | cible de clients pendant la Fête absente |
| Ch06M3 | La montre | `Ch06M2c` | scène 60 s | Victor et scène « La montre » absents |
| Ch06MS | Les lumières d'en face (secrète) | `Ch06M1` | `Night = 1` | point haut et 10 s de présence absents |
| Ch07M1 | La dameuse de nuit | chapitre 7 | `Night = 1` + attente 30 s | Marmotte et Lina absentes |
| Ch07M2 | Le marché de Lina | `Ch07M1` | `Night = 1` + `MinSnow >= 60` (toutes les pistes « Damées ») | session de damage dédiée absente |
| Ch07M3 | La grande nuit | `Ch07M2` | `Night = 1` + `Party = 1` + 30 skieurs depuis l'ouverture | cinématique n° 6 absente |
| Ch07MS | Le garage de Marmotte (secrète) | `Ch07M1` | `Garage = 1` (garage de la dameuse acheté) | vieux garage en forêt absent |
| Ch07MA | Les leçons de Lina (secondaire) | `Ch07M3` | `Night = 1` + `MaxSnow >= 95` | piste choisie par Lina absente |

Mission 7.4 « La vallée de Lina » : non branchée (nouvelle vallée absente de la V1). Souvenirs 5 à 16 ajoutés à `Config/Story.Souvenirs` (identifiants ci-dessous).

Valeurs provisoires (`Config/Story`, table `Tuning`, à valider par le game-economy-designer) : scènes 60 s, rumeurs 180 s, énigme 120 s, marche 120 s, rencontre de nuit 30 s, manche 2 = 100 skieurs, grande nuit = 30 skieurs, chapitre 7 = 4 éclairages, neige lisse 60, neige parfaite 95.

## 4. Contrat de textes pour l'ui-ux (`src/client/UI/Strings.luau`)

Même schéma que le chapitre 1 ; `Strings.StoryMission(id)` découpe `ChNN` + `M…` :
- Par chapitre `N` = 02..07 : `Strings.Story.ChNN.Title` (journal), `Strings.Story.ChNN.Opened` (bannière « Chapitre N : … »), `Strings.Story.ChNN.Soon` si utile.
- Par mission : `Strings.Story.ChNN.<suffixe>.Title`, `.Goal` (ligne du HUD), `.Before` / `.After` (journal), dialogues d'ouverture et de réussite (`.Open` / `.Done` : listes de répliques, comme le chapitre 1). Suffixes : Ch02 `M1 M2 M3 MS` ; Ch03 `M1 M2 MS MA` ; Ch04 `M1 M2 M3 MA MB` ; Ch05 `M1 M2 M3 MA MS` ; Ch06 `M1 M2a M2b M2c M3 MS` ; Ch07 `M1 M2 M3 MS MA`.
- Lieux des trouvailles : `Strings.Story.Find.Place.ChNN.<suffixe>` (= `findPlace` « ChNN.<suffixe> »).
- Souvenirs 5 à 16 : `Strings.Story.Souvenirs.<id>` pour `EnamelPlate7`, `PatrolWhistle`, `OldPostcard`, `RedMittens`, `TablePlan`, `NightTicket`, `FirstRaceMedal`, `InstructorBeanie`, `MusicBox`, `StationKeys`, `YellowGoggles`, `PatrolMug`.
- Scènes (missions à attente) : le dialogue de la scène s'affiche à l'ouverture (`StoryEvent MissionOpened`) ; texte d'objectif sans « approche-toi de… » (rien à trouver dans le monde). 2.2 : 3 rumeurs (`Ch02.M2.Rumor1..3`) montrées pendant les 180 s. 4.3 : énigme des couleurs avec indices puis solution, sans saisie vérifiée.
- À adapter côté interface (non touché ici) : `StoryHud.currentMission` / `chapterDone` et `StoryJournal.fillStory` parcourent **toutes** les missions de `Config/Story.Order` : regrouper par `spec.chapter`, ignorer `spec.optional` pour la mission principale ; bannière d'ouverture codée en dur sur `Story.Ch02.Opened` à généraliser à `Story.ChNN.Opened` (l'événement `ChapterOpened` porte `chapter` = 3..7). En attendant, l'interface affiche l'identifiant brut (`Ch02M1`) faute de texte : **à brancher avant un test de l'histoire par le créateur**.
- Lecture seule pour l'interface : attributs `StoryChapter` (1..7), `StoryMissions`, `StoryFinds`, `StorySouvenirs` ; aucune Remote nouvelle.

## 5. Cinématiques manquantes (non codées)

`Footprints` (n° 3, fin du ch. 2), `ChairWakes` (n° 4, fin du ch. 3), `EmileBox` (fin du ch. 4), `SledTracks` (fin du ch. 5), `DarmontArrives` (n° 5, début du ch. 6), `TheWatch` (fin du ch. 6), `Alliance` (n° 6, fin du ch. 7). Quand l'une existe : ajouter son identifiant à `Config/Cinematics.SeenIds` et remplacer l'attente de la mission par `ack = "<Id>"` (même mécanisme que `FirstGlow`).

## 6. Vérification en Play (Studio Director)

`MET_Debug Story` : `chapter`, `facts` (grandeurs lues), `opened` (missions en cours, secondes et skieurs depuis l'ouverture), `missions`. `MET_Debug StoryComplete <id>` (réussite forcée, trouvaille tirée) pour avancer vite ; `GuideMission` force la sonde du Guide (mission 4.2) ; `GuideSet` fixe les flocons.
