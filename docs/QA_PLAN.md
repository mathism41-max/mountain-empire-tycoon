> **EN PAUSE depuis le 2026-12-06 (DEC-008)** : document gardé tel quel, plus mis à jour. Les décisions D1 à D8 de `docs/Decisions.md` priment sur son contenu.

# Plan de QA

Propriétaire : qa-engineer · Dernière mise à jour : 2026-12-06 · Statut : **v0.2 — phase 1 planifiée (30 cas), aucun test exécuté**
Références : `docs/design/PHASE1_SPEC.md` (H1–H5 acceptées), `docs/ECONOMY_DESIGN.md` v0.1, `docs/TechnicalArchitecture.md` §5–§8 et §11, `docs/ui/HUD.md` v0.1, `tests/unit/README.md`, `docs/reports/security-phase1.md`, skill `qa-testing-workflow`.

## Niveaux de test
| Niveau | Dossier | Exécuté par | État |
|---|---|---|---|
| Unitaires (modules purs : `EconomyMath`, `Format`, `PlayerData`) | `tests/unit/` (propriétaire : lead-luau-developer) | le propriétaire, dans Studio : place locale construite par `rojo build test.project.json`, puis `RunAll` dans la barre de commande — cas **TC-P1-00** | 2 specs écrites, **jamais exécutées** ; runner hors Studio (Lune) envisagé pour la CI, décision à enregistrer dans `docs/Decisions.md` |
| Intégration (services ensemble, en Studio) | `tests/integration/` | qa-engineer (rédaction), propriétaire (exécution) | aucun en phase 1 : couvert par les cas manuels E1/E2 |
| Manuels (procédures pas à pas) | `tests/manual/` | le propriétaire, dans Roblox Studio | phase 1 : `tests/manual/PHASE1_TESTS.md` (30 cas : TC-P1-00 à TC-P1-29) |

## Règles
- Pas de validation sans preuve : sortie de test, extrait de la fenêtre Output de Studio, capture d'écran, ou procédure exécutée par le propriétaire avec résultat noté. « Le code a l'air correct » n'est jamais une preuve.
- **DataStores de développement uniquement** (suffixe `_DEV`). Aucun test n'écrit jamais dans un store de production. Les extraits de code des procédures refusent de s'exécuter si le nom du store ne finit pas par `_DEV`.
- Ne jamais exécuter les extraits C-2/C-4 sur un univers qui a des joueurs réels (constat S1-02 : si le jeu public était publié sans être déclaré en production, son store `_DEV` contiendrait des données réelles).
- Chaque critère d'acceptation de la spécification devient au moins un cas de test (voir traçabilité).
- Un correctif est validé seulement après ré-exécution du cas qui échouait.
- Les résultats d'une campagne sont consignés dans `docs/reports/qa-<phase>-<date>.md` (verdict par cas + preuve).

## Environnements de test

| Env. | Mode Studio | Joueurs | Usage |
|---|---|---|---|
| E1 | **Play Solo** (onglet Test > Play / « Jouer ») | 1 (compte du propriétaire, `UserId` réel positif) | arrivée, HUD, achats, sauvegarde/rechargement, hors ligne, échecs de chargement, invites détournées |
| E2 | **Clients et serveur** (onglet Test > Clients and Servers / « Clients et serveurs », Local Server) | 2 à 6 (`Player1`…`Player6`, `UserId` négatifs : −1, −2…, à vérifier) | attribution des parcelles, départs, déconnexion brutale, fermeture du serveur, parcelle d'autrui |
| E3 | Clients et serveur | **7** | robustesse au-delà de la taille prévue (H1) |
| E4 | Play Solo avec **Device Simulator** (onglet Test > Device), ou manette physique branchée | 1 | HUD sur téléphone, tablette, console 1080p ; navigation manette |
| E0 | Mode édition (pas de Play) + barre de commande | — | lecture/modification des profils de test `_DEV` entre deux sessions |
| EU | Place locale `met-unittests.rbxl` construite par Rojo (jamais publiée) | — | tests unitaires (TC-P1-00) |

Prérequis communs (à faire une fois, par le propriétaire) :
1. Code synchronisé dans Studio par Rojo (`rojo serve` + plugin Rojo connecté). Procédure exacte : lead-luau-developer / technical-writer. Sur ce poste, `rojo` peut ne pas être dans le PATH : chemin complet `%LOCALAPPDATA%\RobloxTools\bin\rojo.exe`.
2. **« Enable Studio Access to API Services »** activé (Game Settings / Paramètres du jeu > Security / Sécurité). Sans cette option, le jeu bascule sur un store **en mémoire** (rien n'est sauvegardé) : les cas de sauvegarde sont alors **Bloqués**. Cette option exige que la place soit enregistrée sur Roblox (expérience privée, non publiée). Enregistrer la place sur Roblox est une **action du propriétaire**, à décider avec le Studio Director ; aucun agent ne le fait.
3. Le serveur affiche au démarrage `[PlayerData] Store : PlayerData_v1_DEV` (cas TC-P1-01). Tant que ce n'est pas confirmé, aucun autre cas de sauvegarde n'est exécuté.
4. Fenêtres utiles : Explorer, Properties (section Attributes), Output, Command Bar (menu View / Affichage).

Données : aucune donnée de production n'existe à ce jour (place jamais publiée). Les profils de test sont ceux du compte du propriétaire (E1) et des joueurs locaux `Player1…Player7` (E2, E3), tous dans le store `PlayerData_v1_DEV`.

## Phase 1 — Parcelles, données joueur, économie de base, HUD

### Périmètre
Spécification `docs/design/PHASE1_SPEC.md` §1–§8 (16 critères d'acceptation), valeurs `docs/ECONOMY_DESIGN.md` §1–§2 (solde de départ 150 €, revenu de base 10 €/min, versement toutes les 2 s, hors ligne 25 % plafonné à 7 200 s), écran `docs/ui/HUD.md` (solde, revenu, toasts, carte de gain hors ligne, appareils, manette). Hors périmètre : construction libre, pistes, visiteurs, employés, Robux (aucun en phase 1).

### Traçabilité critère → cas de test

| # | Critère d'acceptation (spec §8, résumé) | Cas de test | Environnement |
|---|---|---|---|
| 1 | Parcelle libre attribuée, apparition dessus en < 5 s | TC-P1-02, TC-P1-11 | E1, E2 |
| 2 | 6 joueurs → 6 parcelles distinctes, jamais deux fois la même | TC-P1-11 (et TC-P1-13 pour le 7e) | E2, E3 |
| 3 | Départ → parcelle vide et libre en < 10 s, réattribuable | TC-P1-12, TC-P1-14 | E2 |
| 4 | Nouveau joueur : 6 éléments au niveau 0 + solde de départ | TC-P1-02 | E1 |
| 5 | Réapparition sur sa propre parcelle | TC-P1-04 | E1, E2 |
| 6 | HUD `X XXX €` et `€/min` ; solde qui monte sans action | TC-P1-03, TC-P1-24, TC-P1-28 (TC-P1-00 pour `Format`) | E1, E4, EU |
| 7 | Achat avec fonds : débit exact, aspect changé, revenu augmenté | TC-P1-05, TC-P1-25, TC-P1-29 | E1, E4 |
| 8 | Achat sans fonds : rien débité, montant manquant affiché | TC-P1-06, TC-P1-26 | E1 |
| 9 | Deux requêtes simultanées → un seul achat | TC-P1-17 (partie B : deux déclenchements forcés dans la même seconde) | E1 |
| 10 | Requête forgée refusée (en phase 1 : invite réactivée, hors de portée, niveau max, rafale, parcelle d'autrui) | TC-P1-16, TC-P1-18 | E1, E2 |
| 11 | Reconnexion : solde (± hors ligne), niveaux, tutoriel identiques | TC-P1-07, TC-P1-14, TC-P1-23 | E1, E2 |
| 12 | Gain hors ligne = `min(D, plafond) × revenu/min × taux` (± 1 €), versé une fois | TC-P1-09, TC-P1-10, TC-P1-27 (TC-P1-00 pour la formule) | E1 + E0, EU |
| 13 | Échec de chargement simulé → message d'erreur, profil non modifié | TC-P1-20 (profil de version inconnue), TC-P1-19 (A : mode mémoire sans écriture ; B : panne simulée, **Bloqué** sans `[B-10]`) | E1 + E0 |
| 14 | Profil sauvegardé complet (`schemaVersion`, `createdAt`, `lastSavedAt`, champs §2) | TC-P1-08 (TC-P1-00 pour défauts et migration) | E0, EU |
| 15 | Fermeture du serveur → données de tous les joueurs sauvegardées | TC-P1-15 | E2 + E0 |
| 16 | Le vieux téléski ne transporte personne, à tous les niveaux | TC-P1-22 | E1 + E0 |

Cas hors critères numérotés : TC-P1-00 (tests unitaires), TC-P1-01 (store `_DEV`), TC-P1-13 (7e joueur), TC-P1-16 (parcelle d'autrui, spec §1), TC-P1-21 (départ pendant le chargement, §7), TC-P1-14 (départ juste après un achat, §7), TC-P1-23 (tutoriel, §6), TC-P1-24 à 29 (HUD, `docs/ui/HUD.md`).

Non couvert en phase 1 (limites de Studio, voir risques R4 et R12) : verrou de session entre **deux serveurs** (spec §7, dernier point ; en Studio `game.JobId` est vide, constat S1-05) ; comportement réel de `MaxPlayers` sur les serveurs Roblox ; latence réseau réelle. Élément inconnu (`unknownElement`) : inatteignable depuis le client, l'élément étant fixé côté serveur ; couvert uniquement par TC-P1-00 (`EvaluatePurchase`).

### Ordre d'exécution recommandé
TC-P1-00 (tests unitaires, sans données) → TC-P1-01 (bloquant pour toute sauvegarde) → TC-P1-02 à 08 (E1) → TC-P1-24 à 27 (HUD) → TC-P1-09, 10, 19, 20, 21 (sauvegarde / hors ligne / échecs) → TC-P1-17, 18, 22, 23 → TC-P1-11 à 16 (E2/E3) → TC-P1-28, 29 (appareils, manette).

### Critères de sortie de la phase 1
- TC-P1-00 réussi (0 test unitaire en échec).
- Les 16 critères ont au moins un cas **Réussi** avec preuve citée.
- TC-P1-16 et TC-P1-18 réussis **avec** les lignes serveur `notOwner`, `tooFar` (ou constat que le moteur filtre le déclenchement), `MaxLevel` et `rate` citées en preuve.
- Aucun bug bloquant ou majeur ouvert.
- Les cas Bloqués sont listés avec leur cause et acceptés explicitement par le Studio Director.

### Risques principaux

| ID | Risque | Impact | Mitigation / test |
|---|---|---|---|
| R1 | Profil vide ou par défaut sauvegardé par-dessus une vraie progression (échec de chargement, départ pendant le chargement) | Critique : perte de progression | TC-P1-19, 20, 21 ; comparaison du profil avant/après (extrait E0) |
| R2 | Écriture dans un store de production | Critique | Store `_DEV` forcé en Studio (architecture §5) ; vérifié par TC-P1-01 ; extraits avec garde `_DEV`. Cas inverse (jeu public dans `_DEV`) : constat S1-02, checklist de publication (Studio Director) |
| R3 | Duplication ou perte d'euros : achats concurrents, double versement hors ligne, sauvegarde de sortie concurrente | Majeur | TC-P1-10 (versé une fois), 14, 15, 17 |
| R4 | Verrou de session non testable en Studio : `game.JobId` vide pour toutes les sessions Studio (S1-05), le verrou ne bloque jamais en Studio | Majeur | Test sur une place de test publiée avec deux serveurs réels (décision du propriétaire) ; demander au lead-luau-developer un test unitaire de la transformation `UpdateAsync` (horloge et JobId injectés) |
| R5 | Parcelle jamais libérée après une déconnexion brutale → serveur « plein » avec des places vides | Majeur | TC-P1-12, 14 |
| R6 | Client modifié : invite d'une autre parcelle réactivée, portée agrandie, maintien supprimé, rafale, téléportation. Il n'existe aucune Remote d'achat : la seule surface est `ProximityPrompt.Triggered` (S1-03) | Majeur | TC-P1-16 (B, C), 17 (B), 18 avec l'extrait C-3 ; preuve par les lignes `[Economy] Premier refus d'achat …` |
| R7 | Sauvegardes de fermeture incomplètes (6 joueurs, tentatives avec attente, budget DataStore, ~25 s max ; S1-04) | Majeur | TC-P1-15 avec 6 joueurs |
| R8 | Hors ligne : horloge incohérente (durée négative), plafond non appliqué | Majeur | TC-P1-10 (étapes plafond et durée négative), TC-P1-27 |
| R9 | Cas manuels dépendants d'informations techniques | Réduit : annexe B renseignée le 2026-12-06 depuis l'architecture et `ClientContract.luau` ; restent `[B-6]` (UserId en Studio, à vérifier) et `[B-10]` (interrupteur de test, absent) | Reconfirmer l'annexe B après les correctifs en cours du lead-luau-developer |
| R10 | Tests unitaires jamais exécutés ; aucune vérification de types automatique | Moyen | TC-P1-00 en premier ; runner hors Studio à décider |
| R11 | Machine du propriétaire saturée avec 7 fenêtres Studio (E3) | Moyen : test non exécutable | Exécuter 6 et 7 joueurs en dernier ; à défaut, marquer Bloqué |
| R12 | Studio ≠ serveurs Roblox (latence, `Kick`, `MaxPlayers`, `BindToClose`) | Moyen | Test en ligne privé à prévoir en fin de phase, sur décision du propriétaire |
| R13 | Échec réel de DataStore impossible à simuler en Studio : sans accès API, le jeu bascule en mémoire au lieu de renvoyer le joueur | Moyen : critère 13 couvert seulement par le cas « schéma inconnu » (TC-P1-20) | Demander l'interrupteur `[B-10]` (échec simulé, chargement lent) ; TC-P1-19 B et TC-P1-21 **Bloqués** d'ici là |
| R14 | Extrait C-3 : `InputHoldBegin` appelé depuis la barre de commande peut ne pas déclencher une invite hors de portée | Faible : méthode de secours (téléportation + touche E) | À confirmer à la première exécution de TC-P1-16 ; noter le résultat dans le rapport |
| R15 | Fonctions non livrées : tutoriel (ProgressionService absent), texte flottant remplacé par un toast | Moyen : TC-P1-23 Bloqué, point tutoriel de TC-P1-02 Bloqué | Réexécuter quand ProgressionService sera livré |

### Points de la spécification à clarifier (relevés en rédigeant les cas)
- **Q1 — `schemaVersion` inconnu** : résolu. L'architecture §5 (mise à jour) applique la spec §2 : renvoi du joueur, aucune écriture. TC-P1-20 vérifie les deux.
- **Q2 — 7e joueur** : l'architecture §6 prévoit un renvoi « Ce serveur est complet » ; TC-P1-13 le vérifie. La spec ne le mentionne pas : à y reporter (game-designer).
- **Q3 — Critère 9** : résolu. Le client n'envoie aucun argument ; un déclenchement achète toujours le niveau suivant. Le double achat est empêché par la limite d'un achat par seconde ; TC-P1-17 B se place donc avec assez d'argent pour deux niveaux.
- **Q4 — Tutoriel** : « guichet niveau 1 imposé » interdit-il les autres achats avant lui, ou est-ce un simple guidage ? TC-P1-23 note le comportement observé (quand ProgressionService existera).
- **Q5 — Tentatives de chargement** : spec §2 « 3 essais sur ~10 s » ; architecture §5 « 4 tentatives, attentes 1, 2, 4 s » et jusqu'à 30 s si verrou actif. Sans incidence sur les cas, à aligner dans la spec.
- **Q6 — Achat ignoré sans retour** : un achat légitime fait moins d'une seconde après le précédent est ignoré sans message (risque accepté de l'audit). À arbitrer par l'ui-ux-designer / game-designer ; observé dans TC-P1-17 A et TC-P1-25.

## Couverture prévue par phase
| Phase | Document de cas | État |
|---|---|---|
| 1 | `tests/manual/PHASE1_TESTS.md` (TC-P1-00 à 29) | rédigé (v0.2), non exécuté |
| 2 et suivantes | — | à rédiger au démarrage de chaque phase |
