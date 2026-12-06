# T3 — Relecture sécurité de TECHNICAL_ARCHITECTURE.md

Auteur : security-engineer · Date : 2026-12-06 · Statut : `généré` (revue documentaire, aucun code dans `src/`, seulement des `.gitkeep`)
Cible : `docs/TECHNICAL_ARCHITECTURE.md` (squelette, 41 lignes). Format : `[GRAVITÉ] section:ligne — risque — scénario — proposition`.

## Critique
- **[CRITIQUE] « Services serveur prévus » l.15-28** — Aucun service d'achat (`ProcessReceipt`) n'est prévu ni attribué. — Si chaque service gère ses propres achats, plusieurs `ProcessReceipt` s'écrasent ou un achat est accordé sans `PurchaseId` enregistré : doublons ou pertes de Robux. — Ajouter `MonetizationService` (propriétaire lead-luau, relecteur security) : seul point d'entrée `ProcessReceipt`, `PurchaseId` écrit dans les données joueur avant `PurchaseGranted`, `NotProcessedYet` si données non chargées ou sauvegarde en échec, gamepass vérifiés serveur avec cache + pcall.
- **[CRITIQUE] « Services serveur prévus » l.18 (PlayerDataService)** — Aucune exigence de persistance. — Rejoindre un 2e serveur avant la sauvegarde du 1er permet de dupliquer argent/bâtiments. — Ajouter une section « Persistance » : `UpdateAsync` + verrou de session (jobId, horodatage, expiration), retries avec backoff et `GetRequestBudgetForRequestType`, sauvegarde à `PlayerRemoving` et `BindToClose`, schéma versionné + migrations, nom de DataStore suffixé `_DEV` hors production.

## Haute
- **[HAUTE] « Contrats d'interface » l.33-34** — Aucun catalogue de Remotes. — Remotes créés au fil de l'eau, sans schéma ni validation commune : un exploiteur envoie NaN, inf, chaînes géantes ou tables imbriquées. — Imposer `src/shared/Types/Network*` (multiplayer-engineer) : nom, sens, schéma d'arguments ; Remotes créés uniquement par le serveur ; module de validation partagé (type, `x == x`, bornes, longueur) ; `InvokeClient` (RemoteFunction serveur→client) interdit.
- **[HAUTE] « Services serveur prévus » l.20-21 (Economy, Build)** — Aucune règle « le serveur calcule ». — Un client envoie `Build(id, prix=0)` ou `AddMoney(1e9)`. — Écrire noir sur blanc : le client n'envoie que des intentions (id de catalogue, position) ; prix lus depuis la Config côté serveur ; vérification de fonds, de propriété de parcelle (PlotService) et de zone constructible.
- **[HAUTE] « Services serveur prévus » l.26-28 (Visitor, Employee, Multiplayer)** — Revenus de simulation et permissions de visite non cadrés. — Un visiteur ami lance des Remotes de construction/vente sur la parcelle d'un autre ; un client signale lui-même des revenus de visiteurs. — Simulation et revenus 100 % serveur ; matrice de permissions (propriétaire / co-op / visiteur) consultée par BuildService et EconomyService avant toute action ; dossier `src/server/Permissions/` cité dans l'architecture.

## Moyenne
- **[MOYENNE] « Arborescence Rojo » l.8-13** — Seul `src/shared` → ReplicatedStorage est prévu ; aucun emplacement serveur seul (ServerStorage). — Seuils anti-triche, mapping produits→récompenses ou logique sensible placés dans `Shared` sont lisibles par tout client. — Ajouter `src/server` pour la logique et une règle : rien de secret dans `src/shared` ; option `ServerStorage` pour les données serveur seules (relecture lead-luau).
- **[MOYENNE] « Cycle de vie » l.30-31** — Ordre Init/Start sans garde de chargement. — Remote reçu avant chargement des données : écriture sur un profil vide puis sauvegarde qui écrase la vraie progression. — Règle : tout handler rejette si les données du joueur ne sont pas chargées ; Remotes connectés en `Start()` après `PlayerDataService`.
- **[MOYENNE] Absent (aucune section)** — Pas de rate limit ni de détection d'anomalies économiques. — Spam de Remotes (déni de service, budget DataStore épuisé) ; boucle construire/vendre rentable. — Utilitaire `RateLimiter` (seau de jetons par joueur et par Remote, rejet silencieux + compteur) dans `src/shared/Utilities` ou `src/server` ; plafond de gain par minute journalisé ; remboursement à la vente < prix d'achat (economy-designer).

## Basse
- **[BASSE] « Décisions en attente » l.40 + GDD l.21 (Mountain Creator, défis entre amis)** — Textes saisis par les joueurs (nom de station, panneaux) non mentionnés. — Texte non filtré visible par d'autres joueurs : non-conformité Roblox. — Filtrage `TextService:FilterStringAsync` côté serveur avant tout affichage ou sauvegarde partagée.

Hors périmètre sécurité (non traité) : budgets de performance, choix du framework.
