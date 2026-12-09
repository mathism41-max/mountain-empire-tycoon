# Plan d'intégration des 7 scripts Gemini V2

Auteur : lead-luau-developer · Date : 2026-12-09 · Statut : **plan seulement, aucun code écrit ni exécuté**.
Sources lues : `docs/gemini/TOUS_LES_SCRIPTS_V2.txt` (2 734 lignes, 7 fichiers complets), `RELECTURE_V2.md`, `RELECTURE_GEMINI.md`, `docs/Decisions.md` (jusqu'à DEC-088), `docs/Audit_2026-12-06.md` (Boutique et fidélisation, Courses), `docs/design/PHASE4_ALPHA_SPEC.md` §B4, `docs/PLAN_ULTRA.md`, et le code de `src/` (Net, RateLimiter, EconomyService, PlayerData v14, AlphaSave, Feedback, DailyGiftService, MovementService, ValleyService, Network).

## 0. En bref

| # | Script Gemini | Verdict | Cible dans le projet | Taille du lot |
|---|---|---|---|---|
| 1 | TweenUtils | **Fusionner** (3 fonctions sur 6) dans l'interface existante | `src/client/UI/Feedback.luau` ou nouveau `src/client/UI/Motion.luau` (**propriétaire ui-ux**) | S : 2 à 3 h |
| 2 | RateLimiter | **Ne pas intégrer** : doublon | rien (déjà `Utilities/RateLimiter` + `Net`) | 0 h (rayer la ligne U0 du plan Ultra) |
| 3 | CoffreService | **Fusionner** avec le système de coffres déjà prévu (champ `collection`, Remotes `ChestOpen` / `ShardCraft`) | `Services/ChestService` + `Utilities/ChestRules` | L : 6 à 8 h |
| 4 | BoutiqueJourService | **Adapter** | `Services/ShopService` + `Utilities/ShopRules` | M : 4 à 5 h |
| 5 | QueteService | **Adapter** (très bonne base) | `Services/QuestService` + `Utilities/QuestRules` | M : 5 à 6 h |
| 6 | ClassementService | **Adapter** (stores, écriture, budget) | `Services/LeaderboardService` | M : 3 à 4 h |
| 7 | CourseService | **Adapter lourdement, et bloqué** : pas de skis du joueur, coordonnées fictives, une vallée par joueur | `Services/RaceService` + `Utilities/RaceRules` | L : 7 à 9 h, **après** les skis et les pistes du haut |

Règle commune aux 5 services : on garde la **logique** de Gemini (tirage, pity, vitrine, reset des quêtes, portes), mais on la range comme le reste du jeu :
- une **règle pure** testable dans `src/shared/Utilities/XxxRules.luau` (aucun service, aucune Instance) ;
- un **service** dans `src/server/Services/` qui possède seul son champ de sauvegarde, ses Remotes (via `Net`, catalogue `Types/Network`, `Guard`) et son **payeur réservé** (`EconomyService.IssueXxxPayer`, comme le cadeau du jour) ;
- noms de modules, de fonctions et de champs **en anglais** comme le reste du code (commentaires en français) ;
- **aucun nouveau DataStore** pour les données joueur : tout va dans le profil existant (verrou de session, `SessionRelease`, codec compact) ;
- argent en **centimes entiers**, débit synchrone par `EconomyService.TryDebit`, crédit seulement par payeur réservé ;
- un drapeau par système dans `Config/Features.luau`, **éteint par défaut** (Chests, Shop, Quests, Leaderboards, Races).

Les verrous de Gemini (`verrousOuverture`) deviennent inutiles : nos gestionnaires sont **synchrones** (aucun `yield` entre la vérification, le débit et l'écriture), comme `DailyGiftService`. On applique à la place la règle maison « **tout calculer, puis débiter, puis écrire** » (voir §3).

---

## 1. TweenUtils : fusionner, ne pas coller

**Existant** : `src/client/UI/Feedback.luau` (ui-ux) fait déjà `pop` (réutilise l'UIScale existant et garde sa valeur d'origine dans un attribut), `shake` (rotation, compatible avec les `UIListLayout`), respecte `GuiService.ReducedMotionEnabled` et le réglage Confort « réduire les secousses ». `Utilities/Format.Money` formate déjà l'argent.

**Problèmes du script** :
1. `FormaterCentimes` double `Format.Money` (et l'affichage de l'argent suit DEC-081, billet vert) : **retirer**.
2. `Pop` ajoute un **2e UIScale** (« PopScale ») à côté de celui de l'interface. À vérifier en Play, mais Roblox n'applique en principe qu'un seul modificateur d'un même type par GuiObject : soit le pop ne se voit pas, soit il écrase l'échelle PS5. **Garder le `pop` de Feedback.**
3. Tables à **clés faibles sur des Instances** (`positionsBase`, `tweensActifs`…) : c'est exactement le défaut corrigé dans notre RateLimiter (revue QA m4 du 2026-12-09 : sous Roblox, l'entrée peut disparaître alors que l'objet existe). Conséquence ici : l'ancre de `Slide` / `Shake` se perd et le panneau dérive. Remplacer par des tables fortes nettoyées sur `Destroying`.
4. `Slide` et `Shake` écrivent `Position` : sans effet (ou cassé) dans un cadre géré par `UIListLayout`. Le `Shake` de Feedback (rotation) reste le bon.
5. Ni `ReducedMotionEnabled` ni le réglage Confort ne sont lus.

**À garder** (nouveau, utile pour la boutique, les coffres, les quêtes) : `CountUp` (compteur qui défile, annulable), `FlyTo` (billet ou coffre qui vole vers le compteur), `Slide` (entrée d'un panneau), avec les corrections 3 à 5.

**Lot** : ui-ux, 2 à 3 h, indépendant de tout le reste (peut partir en parallèle). Tests : la partie pure (courbe d'accélération, valeurs intermédiaires du compteur, formateur injecté) dans une spec ; le reste en Play.

---

## 2. RateLimiter : ne pas intégrer

**Existant** : `src/shared/Utilities/RateLimiter.luau` (seau à jetons par joueur et par Remote, horloge injectable, `Clear` au départ appelé par `Net`, `Purge` automatique, références fortes). `Net.OnServerEvent` l'applique à **chaque** Remote à partir de `rateLimit` du catalogue `Types/Network`, avec rejet silencieux compté. Les drapeaux existent aussi (`Config/Features.luau`).

**Pourquoi pas** : doublon ; la version Gemini est indexée par `UserId` (pas de lien avec `Net`), fait `table.remove(liste, 1)` (coût linéaire), et son registre global est à clés faibles. La « pénalité après 3 infractions » n'apporte rien tant que les Remotes sont rejetées sans effet.

**Action** : la ligne « Intégrer RateLimiter et FeatureFlags (Gemini V2) » de `PLAN_ULTRA.md` U0 est déjà couverte : à rayer (Studio Director).

---

## 3. CoffreService : fusionner avec les coffres déjà prévus

**Existant** (jamais branché) : champ sauvegardé `collection` (v8 : `owned`, `applied`, `chests`, `shards`, `coopDay`), types `CosmeticRarity` (4 raretés), Remotes `ChestOpen` et `ShardCraft` au catalogue (sans gestionnaire), `Config/EconomyAlpha.Chests` (70 / 22 / 7 / 1 %, éclats 5 / 15 / 40 / 120, atelier 20 / 60 / 160 / 480). Spec validée : PHASE4_ALPHA_SPEC §B4, **DEC-029 point 9** (« apparences seulement, 24 objets, 70/22/7/1 %, éclats, aucun achat »).

**Conflits avec des décisions du créateur (à trancher avant le code, voir §9)** :
- **Raretés** : Gemini 8 (Basique → Lueur bleue) ; Audit « Commun, Rare, Épique, Légendaire » et DEC-029 : 4 ; PLAN_ULTRA (validé par DEC-071) : « 8 raretés ».
- **Doublons** : Gemini **fusion 3 → 1** au hasard ; Audit (règle du créateur) : « un doublon donne des éclats ; avec assez d'éclats, on **choisit** l'objet voulu ».
- **Coffres achetés en euros du jeu, 4 coffres aux chances différentes** : DEC-029 dit « aucun achat » (au sens Robux, DEC-009). L'Audit exige que les coffres payants (Robux, plus tard) aient **les mêmes chances** que les coffres gagnés : 4 tiers aux chances différentes restent possibles, à condition que chaque tier soit identique qu'il soit gagné, acheté en euros ou en Robux.
- **Pity** : absent des décisions (seules les trouvailles d'Émile en ont un). Compatible, mais il change les chances réelles : il doit être **affiché** (règle Roblox des objets aléatoires payants, et honnêteté envers un public jeune).

**Adaptations (quelle que soit la réponse)** :
1. **Argent perdu en cas d'erreur après débit** (RELECTURE_V2) : ordre imposé « tirer sur une **copie** du pity et choisir l'objet → `TryDebit` → écrire pity et inventaire ». Après le débit il n'y a plus que des affectations : aucune erreur possible. Filet de sécurité : `pcall` autour de l'écriture, et remboursement par `EconomyService.Credit(player, prix, "Refund")` si elle échoue.
2. **Aucun inventaire de départ** (`skis_basique`, `bonnet_basique` : retirer) ; pas de « quantité » par objet : l'ensemble `owned` existant + éclats suffit (si la fusion est gardée, il faut un compteur de doublons : +300 à 600 octets, voir §8).
3. `histoireTerminee` (copie) : **supprimé**. Si une condition d'histoire est gardée, la lire dans `StoryService` (source unique). Note : la fin de l'histoire (chapitres 8 à 10) arrive en MàJ 4 ; à la V1, la fusion vers Lueur bleue serait donc impossible.
4. **Coffre gratuit quotidien** : il fait doublon avec le cadeau du jour (`DailyGiftService`, calendrier de 7 jours, « prêt 20 h après la dernière ouverture », rien n'est perdu). Proposition : le coffre gratuit devient **+1 coffre en stock** (`collection.chests`) donné par le cadeau du jour (un jour du calendrier ou chaque jour), et non un « jour UTC » qui se perd. Aucune Remote de plus.
5. **Pity sur le coffre gratuit** (question de la relecture) : décision de l'économie ; proposition : oui (le joueur ne perd rien).
6. Catalogue par rareté lu dans une Config gelée et vérifiée au démarrage (`Utilities/ConfigChecks` : somme des chances = 100 % en entiers sur 10 000, chaque rareté tirable non vide), et non passé en paramètre à chaque appel.
7. Chances en **entiers** (1/10 000) plutôt qu'en flottants (`0.0045`), comme le reste de la Config.
8. Résultat tiré **avant** l'animation et envoyé par la `Notice` existante `ChestOpened` (déjà au contrat : item, rarity, duplicate, shards).
9. Les objets de coffre restent **sans effet de jeu**. Attention à **DEC-087 « la beauté rapporte »** : une variante de décoration doit avoir exactement la beauté de l'objet gratuit (règle déjà écrite pour les variantes, PHASE4 §B4). Sinon, le jour où les coffres passent en Robux, ce serait un avantage payant (contraire à D11 et DEC-009).
10. DEC-050 : aucun nom de marque dans le catalogue (skis, tenues, enseignes).

**Contrats (écrits par le Lead avant tout autre code)** :
- `Types/Alpha.luau` : `CosmeticRarity` étendu seulement si les 8 raretés sont confirmées (ajout à la fin, valeurs sauvegardées inchangées) ; `ChestKind = "Pine" | "Alpine" | "Summit" | "Glow"` ; `CollectionData` + `chests: { [ChestKind]: number }` (ou un nombre si un seul type), `pity: { number }` (5 compteurs).
- `Types/Network.luau` : `ChestOpen(kind: ChestKind)` (le contrat actuel ne prend aucun argument : à changer avant toute utilisation), `ChestBuy(kind)` (débit + tirage en un pas), `ShardCraft(itemId)` gardé si les éclats sont gardés. Seaux : ceux de `ChestOpen` (2, 0,5/s).
- `Types/Economy.luau` : `DebitReason` + `"Chest"` (compté dans `totalSpent`, jamais remboursé sauf échec technique).
- Attributs Player : `Chests`, `Shards` existent déjà (ClientContract) ; + `ChestPity` (texte court) si le pity est affiché.

**Dépend de l'économie** (game-economy-designer, `ECONOMIE_BOUTIQUE_V2.md` attendu de Gemini, absent) : prix des 4 coffres sur la vraie courbe (premiers achats de quelques dizaines d'euros, ≈ 2 300 €/min à 3 h, partie de 6 h) ; seuils de pity (aujourd'hui : Mythique garanti au 60e coffre en Pin = 15 000 €, alors que la boutique vend un Mythique 30 000 € : arbitrage à corriger) ; liste des objets (sans activités absentes : parapente, snowboard, pêche…) ; éclats si on passe à 8 raretés ; simulation du nombre d'ouvertures pour tout avoir.

**Tests** (`tests/unit/Chest.spec.luau`) : chances = 100 % ; 10 000 tirages à ± 1,5 point ; seuils de pity déclenchés au bon tirage et remis à zéro ; fonds insuffisants → rien ne change (ni pity, ni inventaire) ; doublon → bons éclats ; atelier refuse un objet possédé ou des éclats insuffisants ; échec simulé après débit → remboursé ; Config rejetée si une rareté tirable est vide. Play : `MET_Debug Chest…` (ouvrir, acheter, pity forcé), test 2 joueurs.

**Relecture** : système sensible (argent, sauvegarde, boutique, DEC-071 point 5) → relecture qa-engineer obligatoire.

---

## 4. BoutiqueJourService : adapter

**Bon** : vitrine identique sur tous les serveurs (générateur déterministe par jour), calcul du dimanche juste (jour 3 depuis 1970 = dimanche), prix entiers.

**Adaptations** :
1. **Clés des pages d'album jamais créditées** (RELECTURE_V2) : il n'existe **aucune monnaie « clé »** dans le jeu. Proposition : une clé = **un coffre en stock** (`collection.chests`), ou supprimer les clés. Décision de l'économie.
2. Récompenses d'album en argent : par un **payeur réservé** `IssueAlbumPayer` (raison `"Album"`, comptée comme prime dans `bonusEarned`), page marquée réclamée **avant** le crédit, rétablie si le crédit est refusé (plafond du solde), comme le cadeau du jour.
3. Les **titres** (« Collectionneur d'Or ») n'existent pas dans le jeu : retirer, ou garder pour plus tard.
4. Clé de page envoyée par le client (`"Rarete:Rare"`) : remplacer par un **indice entier** dans une liste fermée de pages (`Guard.Integer`) ; plus de `string.match` sur une chaîne du client.
5. Vitrine **calculée une fois par jour** et gardée en mémoire du serveur (aujourd'hui recalculée à chaque achat).
6. **Rotation garantie** : chaque objet doit revenir en vitrine en N jours au plus (cycle mélangé plutôt que hasard pur), pour ne pas punir celui qui a manqué un jour (Audit : « les objets reviennent plus tard dans une rotation »).
7. **Pas de compte à rebours** affiché ni de message pressant (Audit : « Pas de compte à rebours ni de message culpabilisant pour pousser à l'achat ») ; l'offre −25 % reste, présentée simplement (« La vitrine change chaque jour »). À confirmer par le créateur (§9).
8. Objets Celeste et Lueur bleue à prix 0 dans la table : interdits en vitrine par la Config (vérifié au démarrage), pas par un prix nul.
9. Achat : ordre « vérifier → `TryDebit` → écrire » sans yield ; raison `"Shop"`.

**Contrats** : `Types/Shop.luau` (vitrine, emplacement, page d'album) ; Remotes `ShopBuy(slot: 1..6)` (seau 3, 1/s), `AlbumClaim(page: entier)` (seau 2, 0,5/s) ; vitrine publiée au client par attribut texte ou par une Remote ToClient au changement de jour ; `DebitReason` + `"Shop"`, `CreditReason` + `"Album"`.

**Dépend de l'économie** : prix par rareté (Gemini : 150 € à 30 000 €), récompenses de pages (600 € à 25 000 €, soit jusqu'à ~11 min de revenu à 3 h, mais énorme au début : les lier au **revenu de référence** `daily.refCentsPerMin`, comme le cadeau du jour, avec plancher et plafond), part des primes sous le plafond D11 (35 %, `StoryRules.BonusCap`), effet sur la courbe des 6 h (les cosmétiques ne doivent pas retarder les constructions).

**Tests** (`Shop.spec`) : même vitrine pour deux horodatages du même jour ; dimanche → Mythique ; emplacement déjà acheté refusé ; objet déjà possédé refusé ; page incomplète refusée ; page réclamée une seule fois ; indice de page hors liste refusé ; crédit refusé → page de nouveau réclamable.

**Relecture** qa-engineer obligatoire (argent, boutique).

---

## 5. QueteService : adapter

**Bon** : lundi UTC juste, 1 facile / 1 moyenne / 1 difficile sans doublon d'événement, migration euros → centimes, double réclamation refusée.

**Adaptations** :
1. **Quêtes finies mais pas réclamées perdues au reset** (RELECTURE_V2) : au changement de jour ou de semaine (en jeu ou au chargement), la récompense d'une quête terminée non réclamée est **versée automatiquement** avant le nouveau tirage, avec une carte « Quête réclamée pour toi ». Conforme à l'Audit (« ne punit jamais l'absence »).
2. **Sauvegarde compacte** : Gemini range le texte, l'événement et la récompense de chaque quête dans le profil (~150 octets × 6). On ne garde que `{ jour, semaine, ids des 6 quêtes, progressions, bits « réclamée » }` ; le texte et la récompense sont relus dans `Config/Quests.luau` (ids jamais renommés, comme les objectifs).
3. **Événements branchés par signaux existants**, sans modifier les autres services : `EconomyService.BalanceChanged` (raison `"Customer"` : clients servis, euros encaissés, euros pendant la Fête), `VisitorService.GroupArrived`, `ObjectiveService.ObjectiveCompleted`, `StoryService.MissionCompleted`, compteurs de `stats` (chocolats, skieurs). Les événements sans source aujourd'hui (`VipServi` : pas de VIP ; `MorceauChaletConstruit` : à brancher sur le grand chalet) sont exclus du catalogue tant que leur source n'existe pas.
4. `assert` du tirage (« catalogue insuffisant ») déplacé dans la vérification de la Config au démarrage : jamais d'erreur dans un gestionnaire.
5. **XP** : par `ProgressService.AwardFixed` avec une nouvelle source `"Quest"` (montants dans la Config de l'arbre, game-economy-designer).
6. **Clés** : même question que l'album (coffre en stock ou rien).
7. Argent par payeur réservé `IssueQuestPayer` (raison `"Quest"`, prime), quête marquée réclamée **avant** le crédit.

**Contrats** : `Types/Quest.luau` ; champ sauvegardé `quests` ; Remote `QuestClaim(index: 1..6)` (seau 3, 1/s) ; attribut Player texte des progressions (ou `ProgressEvent` existant) ; `CreditReason` + `"Quest"`.

**Dépend de l'économie** : le vrai catalogue `QUETES_V2.md` (absent) ; récompenses en **minutes du revenu de référence** (ordre de grandeur à simuler : 1 / 2 / 4 min par jour, 5 / 8 / 12 min par semaine) ; part des primes sous 35 % ; objectifs atteignables à chaque moment de la partie (pas de « 5 VIP » avant les VIP).

**Tests** (`Quest.spec`) : reset à minuit UTC et lundi 00:00 UTC ; horloge qui recule → aucun reset ; réclamation automatique avant reset ; double réclamation refusée ; migration ; taille du champ au pire cas.

**Relecture** qa-engineer obligatoire (missions + argent).

---

## 6. ClassementService : adapter

**Bon** : valeurs entières, `pcall` + retries, faux store injectable pour les tests, cache local.

**Adaptations** :
1. **Noms des stores** : `MET_Top_…_v1` écrirait dans les **classements de production depuis Studio**. Appliquer la règle « fermé par défaut » de `Config/Deployment` : Studio et places de test → suffixe `_DEV` ; place inconnue → aucun store (classement local seulement).
2. **Garder le meilleur score** : `SetAsync` peut écraser un meilleur record (chrono plus lent). Utiliser `UpdateAsync` (garde le max, ou le min pour un chrono).
3. **Budget** : écrire toutes les 2 à 5 min par joueur et au départ (`PlayerRemoving`, `BindToClose` borné dans le temps), après `DataStoreService:GetRequestBudgetForRequestType` ; avec 6 joueurs et 4 classements, rester sous le budget des écritures triées (≈ 60 par minute et par serveur). Les retries ne font pas de `task.wait` dans un gestionnaire de Remote : file d'écriture dans une tâche à part.
4. **Noms des joueurs hors ligne** (« Joueur #id ») : `Players:GetNameFromUserIdAsync` en `pcall`, mis en cache.
5. **Fuite** : `derniereEcritureParJoueur` et `scoresServeur` vidés au départ du joueur.
6. **Aucune Remote client** : le serveur pousse le top (Remote ToClient toutes les 2 à 5 min, ou attributs) ; lecture `GetSortedAsync` 1 fois par catégorie toutes les 5 min.
7. Sources des valeurs : `stats.totalEarned` (station riche), `stats.skiersWelcomed` (clients), `ProgressService.GetLevel` (niveau) ; `RecordDescenteMs` seulement quand les courses existent, et en se méfiant de la vitesse du personnage, réglable par un client modifié (MovementService le dit) : à garder hors du tableau mondial tant que l'anti-triche du §7 n'est pas mesuré.

**Contrats** : `Types/Leaderboard.luau`, `Config/Leaderboards.luau` (noms, intervalles), Remote ToClient `LeaderboardUpdate` ; rien n'est sauvegardé dans le profil.

**Dépend** : rien de l'économie. ui-ux (écran ou panneau du monde) et Art si panneau dans la station.

**Tests** (`Leaderboard.spec`, faux store) : entier tronqué ; record plus lent ignoré ; une écriture par intervalle ; budget nul → écriture reportée ; nom en cache ; nettoyage au départ. Play : place de test publiée (stores `_DEV`), 2 joueurs.

**Relecture** qa-engineer (DataStore).

---

## 7. CourseService : adapter, et bloqué aujourd'hui

**Bon** : départ et portes détectés côté serveur, pénalité par porte manquée, temps minimum.

**Bloquants** :
1. **Le joueur ne skie pas encore** : `MovementService` le dit (« aucun outil de déplacement n'existe encore ; les skis du chapitre 2 sont à venir ») et `PLAN_ULTRA.md` place les skis du joueur **après le lancement** (« En continu »), alors que les courses sont dans U5 (lancement). Contradiction du plan à trancher (§9).
2. **Coordonnées fixes dans le monde** : chaque joueur a sa vallée (D1, 4 à 6 par serveur). Les portes doivent être en coordonnées **locales de la vallée** (`ValleyService.GetOriginCFrame`), sinon une seule vallée a des courses.
3. **Quelles pistes ?** Gemini : 3 pistes inventées. Le jeu : pistes tracées librement par le joueur en bas, et **pistes rouges et noires déjà dessinées en haut** (DEC-073, U3, pas encore faites). Proposition : les courses sur les pistes dessinées du haut (records comparables), portes posées dans le gabarit de vallée par l'Art et le level design ; plus tard, des slaloms sur ses propres pistes (Audit §6).

**Adaptations** :
4. **Gains répétables sans limite** (750 € toutes les ~55 s) : prime **seulement à la 1re médaille de chaque niveau** et par piste (bronze, argent, or : au plus 3 primes par piste, à vie), payeur réservé `IssueRacePayer` (raison `"Race"`, prime) ; la prime de participation de 40 € à chaque descente est **supprimée**.
5. **Sessions bornées** : abandon après 3 min, au `PlayerRemoving`, à la mort ou au retrait du personnage, en quittant sa vallée, en montant dans la dameuse ou un siège.
6. **Détection à chaque pas** : une seule connexion `RunService.Heartbeat` pour les joueurs **en course seulement**, avec test du **segment** entre la position précédente et la position actuelle contre chaque porte (une porte ne peut plus être ratée à grande vitesse ou à cause de la réplication).
7. **Anti-triche** : en plus du temps minimum (calculé depuis la longueur de la piste et la vitesse maximale légitime), course invalidée si un pas dépasse la distance possible (téléportation, vitesse modifiée).
8. Départ : détecté au passage du **portique de départ** (DEC-078) par le serveur ; aucune Remote de départ. Remote `RaceCancel()` seulement (seau 1, 1/5 s).
9. État partagé `configsPistes` modifiable (`DefinirConfigsPistes`) : remplacé par une Config gelée.

**Contrats** : `Types/Race.luau` ; champ sauvegardé `races` (meilleur temps en ms et meilleure médaille par piste, 2 compteurs) ; `Notice` + `"RaceResult"` ; `CreditReason` + `"Race"`.

**Dépend de l'économie** : primes de médaille en minutes du revenu de référence (ordre de grandeur : 2 / 3 / 5 min), seuils de temps après mesure en Play sur les vraies pistes.

**Tests** (`Race.spec`, règles pures) : segment qui traverse une porte entre deux pas ; porte sautée → pénalité ; arrivée avant le temps minimum → invalide ; saut de position → invalide ; prime une seule fois par médaille ; session expirée à 3 min. Play : 2 joueurs dans 2 vallées en même temps.

**Relecture** qa-engineer obligatoire (argent).

---

## 8. Sauvegarde : champs et taille (budget DEC-065 : 24 576 octets)

Dernier pire cas mesuré : ≈ 20 100 octets (rapports du 2026-12-08 ; le lot beauté et niveaux du village en cours peut ajouter un peu). Marge ≈ 4 Ko. **À remesurer par `SaveV8.spec` en Studio avant et après chaque lot.**

| Champ | Contenu codé | Pire cas estimé |
|---|---|---|
| `collection` (existant, étendu) | + coffres par type (4 nombres), pity (5 nombres) ; catalogue plus grand (ids courts ≤ 8 caractères) | + 100 octets ; + 400 à 600 si le catalogue passe de 24 à ~60 objets ; + 300 à 600 de plus si la fusion (compteurs de doublons) est gardée |
| `shop` (nouveau) | jour, 6 bits achetés, bits des pages d'album | ≈ 40 octets |
| `quests` (nouveau) | jour, semaine, 6 ids courts, 6 progressions, bits réclamés | ≈ 120 octets |
| `races` (nouveau) | par piste : temps ms + médaille ; 2 compteurs | ≈ 60 à 100 octets |
| Classements | rien dans le profil | 0 |

Total : **+ 0,8 à 1,4 Ko** → ≈ 21 à 21,5 Ko, sous le budget. Une seule montée de schéma (v15, ou v16 si le lot beauté prend v15) avec migration pure (valeurs par défaut) et spec `SaveV15.spec` ; numéro à prendre **après** le lot du village en cours, pour ne pas se croiser.

---

## 9. Points à faire trancher par le créateur

1. **Coffres : 4 ou 8 raretés ?** DEC-029 et l'Audit disent 4 (70/22/7/1 %) ; le plan Ultra validé dit 8. Recommandation : 8 si le catalogue est assez riche (l'économie le dira), sinon 4.
2. **Doublons : éclats (règle de l'Audit) ou fusion 3 → 1 (Gemini) ?** Recommandation : garder les éclats et l'atelier (on finit toujours par avoir l'objet voulu, sauvegarde plus légère) ; pas de fusion.
3. **Coffres achetés avec l'argent du jeu, 4 coffres aux chances différentes, avec pity affiché ?** DEC-029 disait « aucun achat ». Recommandation : oui en euros du jeu (c'est gagné en jouant), chances et pity affichés, mêmes chances par type de coffre le jour où ils passent en Robux (U6, accord du créateur).
4. **Boutique du jour** : vitrine qui change chaque jour avec une offre −25 % : d'accord, **sans compte à rebours** ni message pressant (règle de l'Audit) ?
5. **Courses au lancement** : elles demandent les skis du joueur (placés après le lancement dans le plan Ultra) et les pistes du haut (U3). Avancer les skis avant U5 (≈ 1 à 2 jours de Lead + Art), ou repousser les courses (et le classement des chronos) à une MàJ ?
6. **Lueur bleue comme rareté de coffre** (et titre « Couronne de la Lueur bleue ») : la Lueur est un élément central de l'histoire (chapitres 8 à 10). À valider avec le narrative-designer ; sinon, un autre nom.

---

## 10. Ordre d'intégration en lots

| Lot | Contenu | Qui | Dépend de | Taille |
|---|---|---|---|---|
| G0 | Réponses du §9 ; `ECONOMIE_BOUTIQUE_V2.md` et `QUETES_V2.md` recalés (prix, pity, album, récompenses en minutes de revenu, part des primes ≤ 35 %) | Studio Director, créateur, game-economy-designer | — | 3 à 4 h (économie) |
| G1 | Contrats : Types (Shop, Quest, Race, Leaderboard, Alpha étendu), Remotes au catalogue, raisons d'argent et payeurs réservés, drapeaux éteints, schéma v15/v16 + migration + spec de taille | Lead | G0 (choix 1 à 3) ; après le lot village en cours | 3 h |
| G2 | TweenUtils fusionné (CountUp, FlyTo, Slide corrigés) | ui-ux | — (parallèle) | 2 à 3 h |
| G3 | **MàJ 1a** : ChestService + ChestRules (coffres gagnés et achetés, pity, éclats, coffre via le cadeau du jour) ; relecture QA | Lead, puis QA | G1 | 6 à 8 h + 1 h QA |
| G4 | **MàJ 1b** : ShopService + ShopRules (vitrine, album) ; relecture QA | Lead, puis QA | G3 (catalogue) | 4 à 5 h + 1 h QA |
| G5 | **MàJ 2a** : QuestService + QuestRules (signaux existants, réclamation automatique) ; relecture QA | Lead, puis QA | G1, `QUETES_V2.md` | 5 à 6 h + 1 h QA |
| G6 | **MàJ 2b** : LeaderboardService (stores `_DEV`, UpdateAsync, budget) | Lead, puis QA | G1 | 3 à 4 h + 1 h QA |
| G7 | **MàJ 2c** : RaceService + RaceRules | Lead, puis QA | skis du joueur, pistes du haut (U3), choix 5 | 7 à 9 h + 1 h QA |
| — | Écrans (boutique, ouverture de coffre, album, journal de quêtes, classements, résultat de course), modèles des coffres et des cosmétiques | ui-ux, Art | contrats G1 | hors de ce plan |

Total Lead (G1 + G3 à G7) : ≈ 28 à 35 h, dont ≈ 21 à 26 h faisables sans les skis. Play à la fin de chaque lot ; test PS5 au jalon n° 5 du plan Ultra.

Tests communs à chaque lot : spec pure dans `tests/unit/` ajoutée à `EXPECTED_SPECS` de `RunAll.luau` ; commandes `MET_Debug` pour forcer les cas (pity, changement de jour, fin de course) ; test « Clients et serveur » avec 2 joueurs pour les lots G3 à G7.

---

## 11. Ce qui n'a pas été vérifié

- Le code Gemini n'a **pas été exécuté** ni analysé (`luau-analyze` absent ; Selene ne fonctionne pas encore). Les bugs cités viennent de la lecture.
- Le comportement de deux UIScale sur un même GuiObject est à confirmer en Play.
- La taille actuelle du pire cas de sauvegarde est celle des derniers rapports, pas une nouvelle mesure.
