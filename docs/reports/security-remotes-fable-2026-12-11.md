# Audit anti-triche des Remotes

QA Engineer, 2026-12-11. Branche `prototype-d3`, code lu au commit `10cda1e` (`src/` inchangé jusqu'à `82c30ff`). Audit en **lecture seule**. Le fichier a été écrit par le Studio Director à partir du rapport de l'agent, dont l'outil d'écriture avait refusé l'enregistrement. Version condensée : le tableau complet des 85 Remotes est dans le rapport d'origine de l'agent.

Statut : **lu dans le code, non exécuté**. Bilan : **0 S1, 2 S2, 5 S3**.

## 1. Résumé pour le créateur

Aucun moyen de tricher sur l'argent par les Remotes n'a été trouvé.

Le jeu compte 103 Remotes. 85 vont du joueur vers le serveur : 50 sont actives, 18 répondent « pas disponible » et 17 sont éteintes par un drapeau. Toutes passent par `Net`, qui :
- limite la fréquence par joueur (seau à jetons) ;
- vérifie la forme des données : NaN, infini, types, tailles, et aucune Instance acceptée ;
- appelle le gestionnaire sous `xpcall`.

Aucune Remote ne transporte un prix, un gain ou un montant. Le serveur relit lui-même le prix, la distance, la phase et l'argent. Construire hors de sa vallée ou toucher la station d'un autre joueur est refusé. `MET_Debug` n'existe que dans Studio. Le menu admin vérifie l'`UserId` du créateur côté serveur.

Le jeu n'utilise pas le mode Server Authority de Roblox : le client décide de la position de son personnage, et le serveur ne la contrôle qu'après coup. C'est la cause du défaut SEC-01.

## 2. Défauts

### S2

**SEC-01 · Le contrôle de vitesse se coupe depuis le client** (lead-luau-developer)

- Où : `MovementService.luau:300-306`. `humanoid.Sit` et `PlatformStand`, posés par le client, exemptent le joueur. `ChairRideController.luau:155,190` pose `Sit` côté client.
- Quatre faiblesses s'ajoutent :
  - un saut de plus de 120 studs en 0,5 s est pris pour une téléportation du jeu et jamais ramené (`SkiRules.luau:507-509`, `Config/Movement.luau:153`) ;
  - il faut 6 fenêtres de suite en excès pour réagir (`Config/Movement.luau:152`) ;
  - seul le déplacement à plat est mesuré ;
  - `NoteTeleport` n'est appelé que par la motoneige.
- Gain aujourd'hui : du temps de trajet seulement. Demain : des temps de course et des classements faux, dès que `Races` ou `Leaderboards` seront allumés.
- Correctif :
  1. N'exempter que les passagers connus du serveur (`SetRideExempt` appelé par `ChairRideService`, dameuse, motoneige) ;
  2. appeler `NoteTeleport` à chaque déplacement fait par le serveur (`SummitService:331,1019`, `VillageService:285,311`, `AfterChaletService:907`, `PadService:478`, `ConstructionService:667`), et ramener tout saut que le serveur n'a pas fait ;
  3. remplacer les « 6 fenêtres de suite » par un budget d'excès cumulé sur 10 s ;
  4. mesurer aussi la montée ;
  5. expulser après plusieurs retours forcés en 5 minutes (seuil à fixer) ;
  6. Server Authority plus tard, et pas pour le lancement.

**SEC-02 · Le Coup de feu au guichet se recharge en quittant le serveur** (lead-luau-developer)

- Où : `BoostService.luau:74` (état gardé en mémoire), `:412` (état effacé au départ du joueur). Règles dans `RushRules.luau:45-62`, valeurs dans `Config/EconomyProgression.luau:539`.
- Scénario : quitter puis revenir, ou passer par « Jouer seul » puis revenir. L'attente de 10 minutes disparaît. Gain estimé : 10 à 20 % de recettes en plus. Calcul fait sur la Config, non joué.
- Correctif : reprendre la règle de `SignatureService`, qui corrige le même défaut pour la cloche et le levier.
  - Garder l'état par `UserId`.
  - À l'arrivée, si `OfflineService.GetArrivalDepartedAt` date de moins de 600 s, compter le Coup de feu comme déjà utilisé.
  - Mettre cette règle dans `RushRules`, avec une spec.

### S3

| N° | Où | Défaut | Correctif |
|---|---|---|---|
| SEC-03 | `Net.luau:85-91,138-140,182` | Une inondation d'appels n'est jamais sanctionnée ; les rejets sont comptés pour tout le serveur, pas par joueur | Compteur de rejets par joueur sur 60 s, expulsion au-delà d'un seuil (par exemple 600), lignes `:error` toujours gardées dans le bilan |
| SEC-04 | `ConstructionService:1561,1570,1583`, `SlopeService:808,813`, `LiftService:892`, `GroomerRules:132`, `RobuxShopService:561` | 9 Remotes n'exigent pas le nombre exact d'arguments | `select("#", ...)` comme dans `AlphaRequests` |
| SEC-05 | `CinematicService:100`, `StoryService:306-318` | La mission 1.3 est validée sur simple accusé du client | Choix accepté (DEC-031) ; option : durée minimale vue par le serveur |
| SEC-06 | `ProgressService:397-409` | Réattribution des points de compétence gratuite et sans limite | **Traité** (DEC-136 point 3, commit `265d60b`) : 1 redistribution toutes les 20 h réelles, date sauvegardée (`progress.respecAt`, clé `ra`). Relu par la QA : `qa-seca-respec-2026-12-11.md` (un défaut S3 restant, RESP-1). RunAll vert selon le Studio Director ; non joué |
| SEC-07 | `HeritageCinematic:237,174-201` | `Repair` tourne hors du `xpcall` : une erreur laisse `repairing[player]` bloqué | `pcall`, remise à `nil` dans tous les cas, erreur journalisée |

Notes sans gain pour un tricheur :
- la commande admin « Night » est permise en production, pour le créateur seul sur le serveur ;
- `CrewService.Hire/Train` ne vérifient pas la vallée, mais n'agissent que sur le propre profil du joueur ;
- les attributs du joueur sont lisibles par tous : question de confidentialité, pas de triche.

## 3. Tests à faire (non exécutés)

| ID | Test | Attendu après correctif |
|---|---|---|
| TC-SEC-R-01 | Client : `Sit = true`, puis 60 studs/s pendant 10 s sans télésiège | Joueur ramené |
| TC-SEC-R-02 | Sauts de 130 studs toutes les 0,5 s | Ramené au premier saut |
| TC-SEC-R-03 | 2,5 s à ×3, puis 0,5 s normal, 10 fois | Ramené dans les 10 s |
| TC-SEC-R-04 | Vrai télésiège, sommet, sentier, village déplacé | Aucun faux positif |
| TC-SEC-R-05 | Coup de feu, quitter, revenir, relancer | Refus jusqu'à la fin des 600 s |
| TC-SEC-R-06 | 2 000 `FireServer`/s pendant 30 s | Expulsion au seuil, journal avec `UserId` |
| TC-SEC-R-07 | `BuildRemove(1, "x")`, `GroomerDrive(true, 0, 1)` | Rejet « invalid » |
| TC-SEC-R-08 | Arguments vides, NaN, inf, Instance, chaîne de 1 Mo, tableau de 10 000 entrées sur chaque Remote | Rejet, aucune `:error` |
| TC-SEC-R-09 | À 2 joueurs : B agit sur les objets de A | Refus, A inchangé |
| TC-SEC-R-10 | Construction pendant le Réveil | Refus « Phase » |
| TC-SEC-R-11 | `PadBuy`, `CounterServe`, `HeritageBolt` trop loin | Refus |
| TC-SEC-R-12 | Place publiée : `MET_Debug` absent ; `AdminCommand` depuis un autre compte | `nil` ; aucun effet |
| TC-SEC-R-13 | `CinematicSeen("FirstGlow")` sans la scène | Selon la décision |

## 4. Vérifications réellement faites

- Lus en entier :
  - `Net`, `Types/Network` ;
  - les modules de validation des Requests ;
  - `MovementService`, `AdminService`.
- Lus en partie : les autres gestionnaires.
- Script Python sur le catalogue : 103 Remotes, aucune sans gestionnaire, aucun `FireServer` ni `InvokeServer` hors de `Net`.
- Aucun `Touched`, `Triggered`, `ClickDetector`, `Chatted` ni `GetJoinData` dans `src/server`.
- Non vérifié :
  - le comportement en jeu ;
  - la réplication de `Sit` et de `PlatformStand` ;
  - le coût d'une inondation d'appels.
