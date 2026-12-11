# Audit de la sauvegarde et des achats Robux

QA Engineer, 2026-12-11 · Branche `prototype-d3`, code lu au commit `d3d9aa9` (fichiers audités inchangés jusqu'à `57ab487`) · Audit en **lecture seule** : aucun fichier de `src/` modifié.

Statut de tout ce rapport : **lu dans le code, non exécuté**. Studio n'a pas été lancé (RAM du PC). Chaque point « solide » ci-dessous est donc une lecture, pas une preuve en jeu. Les tests qui en feraient une preuve sont au chapitre 3.

## 1. Résumé pour le créateur

**La sauvegarde est bien construite.** Je n'ai trouvé aucun chemin où un joueur perd sa station dans une situation normale : plantage de son jeu, coupure réseau, fermeture du serveur, mise à jour, changement de serveur. Le jeu n'écrit jamais une sauvegarde à moitié, et deux serveurs ne peuvent pas écrire la même station en même temps. Les gains hors ligne et le cadeau du jour ne peuvent ni se doubler ni se perdre sur un plantage.

**Les achats Robux sont crédités une seule fois**, et le jeu ne dit « achat livré » à Roblox qu'après avoir enregistré la sauvegarde. Un pass (VIP, ×2) ne peut pas se perdre : c'est Roblox qui le garde, pas notre sauvegarde.

**Ce qu'il faut corriger, par ordre d'importance :**

1. **Avant d'ouvrir la boutique Robux (elle est éteinte aujourd'hui).** Si un joueur paie le pack Pionnier puis est déconnecté avant la livraison, Roblox représente l'achat à sa prochaine connexion. Le jeu le refuse à ce moment-là, parce que la station n'a pas fini de charger, et il n'attend pas. Le joueur risque de ne jamais recevoir son pack. Le correctif est petit (attendre la fin du chargement).
2. **Panne des serveurs de sauvegarde de Roblox.** Cela arrive quelques fois par an. Pendant la panne, le joueur continue de jouer sans être prévenu, et ce qu'il a fait pendant la panne est perdu s'il quitte avant la fin. Je propose un message à l'écran et de réessayer plus longtemps après son départ.
3. **Pass ×2 peut-être obtenable sans payer** par un tricheur, pour la durée de sa session. À vérifier dans la documentation Roblox, correctif simple.
4. **Deux filets de sécurité manquants** : une procédure pour restaurer la sauvegarde d'un joueur, et un test du verrou sur deux vrais serveurs (prévu, jamais fait).

**Rappel déjà connu, toujours bloquant pour le lancement :** aucune place de production n'est déclarée (`Deployment.luau:29`). Tant que c'est vide, le vrai jeu expulse tout le monde, ou bien, lancé sur MET_Sandbox, il écrit dans le store de test, celui de ta sauvegarde PS5.

Bilan : 1 risque S1 (boutique Robux, pas encore ouverte), 4 S2, 6 S3.

## 2. Risques

Échelle : **S1** = un joueur peut perdre un achat payé ou sa progression, à corriger avant d'ouvrir la fonction. **S2** = perte limitée ou liée à une panne, faille d'achat, ou garantie jamais prouvée. **S3** = gêne, durcissement, procédure.

### S1

**SAV-01 · Un reçu représenté à la connexion est refusé sans attendre le profil**
- Où : `src/server/Services/RobuxShopService.luau:448-450` (profil lu une seule fois), `src/shared/Utilities/RobuxShopRules.luau:145-147` (`NotProcessedYet`, « NotLoaded »). Le test `tests/unit/RobuxShop.spec.luau:251` fige ce comportement.
- Scénario : le joueur valide le pack, puis perd la connexion (sur console et mobile, la fenêtre de paiement provoque souvent une coupure), ou le serveur plante, ou la sauvegarde échoue. Le reçu reste en attente chez Roblox. À la connexion suivante, Roblox rappelle `ProcessReceipt` dès l'arrivée du joueur. Le chargement du profil prend au moins un aller-retour DataStore, et jusqu'à 30 s si le verrou est encore pris. Le reçu est refusé. Rien ne le redemande ensuite dans la session.
- Conséquence : pack payé, non livré, peut-être à chaque connexion. Le joueur peut aussi le racheter (état « pas acheté »), puis recevoir les deux reçus plus tard (le second est compensé en argent, DEC-121).
- Probabilité : faible par achat, mais presque certaine dès qu'un reçu reste en attente. **Hypothèse à vérifier** : je n'ai pas pu relire la documentation Roblox sur le moment exact où Roblox représente un reçu. Si Roblox le représente aussi plus tard dans la session, le risque retombe en S3.
- Aujourd'hui : sans effet. `Features.RobuxShop = false` (`Features.luau:129`) et les trois identifiants sont à 0 (`Monetization.luau:93-95`).
- Correctif (Lead) : dans `handleReceipt`, si le profil est absent, attendre `PlayerDataService.ProfileLoaded` tant que le joueur est présent (borne proposée : 60 s), puis continuer. Mettre la règle d'attente dans `RobuxShopRules` pour la tester.

### S2

**SAV-02 · Panne DataStore : progression perdue sans avertissement, abandon rapide au départ**
- Où : `PlayerDataService.luau:764-781` (3 essais, puis la session est jetée), `:1051-1058` (l'autosauvegarde ne compte pas ses échecs), `:423-452` (à la demande d'un autre serveur, le verrou resté est effacé sans écrire les données).
- Scénario : DataStore en panne 15 minutes. Le joueur joue, rien ne l'avertit. Il quitte : 3 essais sur environ 40 à 70 s, puis sa session est oubliée. La panne se termine une minute après : plus personne n'écrit. Il retrouve sa station d'avant la panne.
- Probabilité : quelques incidents Roblox par an, tous les joueurs en ligne touchés à ce moment-là.
- Correctif (Lead, puis UI/UX pour le message) :
  1. Au départ, garder le dernier instantané et réessayer jusqu'à environ 8 minutes (le verrou tient 10 minutes, et chaque écriture vérifie le `sessionId` : aucun risque de doublon).
  2. Quand un autre serveur demande le verrou, écrire cet instantané et libérer dans la même écriture, au lieu d'effacer le verrou seul.
  3. Après 2 autosauvegardes ratées de suite : attribut joueur et bandeau « Sauvegarde en attente, ne quitte pas tout de suite », retiré au premier succès. Un compteur dans la télémétrie.

**SAV-03 · Pass accordé sur un événement que le client peut peut-être falsifier**
- Où : `RobuxShopService.luau:796-808` appelle `RobuxPasses.SetOwned` sans revérifier ; `RobuxPasses.luau:55-58` (un pass « possédé » ne se retire plus de la session) ; `RobuxShopService.luau:823-825` puis `:393-421` (conversion du ×2 du pack en argent, sauvegardée).
- Scénario : un tricheur déclenche `PromptGamePassPurchaseFinished` avec « acheté » sans payer. Il a le ×2 argent toute la session, à refaire à chaque session, et encaisse la conversion s'il a le pack.
- Probabilité : dépend de Roblox. Ce défaut est souvent signalé par des développeurs, **je ne l'ai pas vérifié dans la documentation**. À faire vérifier (outil `get_best_practices` du MCP Studio, par le Studio Director).
- Correctif (Lead) : sur l'événement, ne pas accorder tout de suite. Interroger `UserOwnsGamePassAsync` toutes les quelques secondes pendant une minute, et accorder seulement sur un « oui ». Un vrai acheteur attend quelques secondes au pire.

**SAV-04 · Un profil corrigé ou migré est réécrit au chargement, sans trace pour le restaurer**
- Où : `PlayerDataService.luau:352-361` (migration, assainissement et écriture dans le même `UpdateAsync`), `:175-200` (valeurs d'origine seulement dans un `warn`, coupées à 40 caractères, une fois par joueur).
- Scénario : une future version abaisse un plafond ou porte une migration fausse. Chaque joueur qui se connecte voit son profil « corrigé » et réécrit. Rien n'alerte.
- Probabilité : faible (les specs SaveV6 à SaveV21 couvrent les migrations), mais l'effet toucherait tous les joueurs.
- Correctif (Lead + QA) :
  1. Journaliser la version DataStore d'avant (`keyInfo.Version`, 2e argument de la transformation) à chaque migration ou correction.
  2. Compter les anomalies « sanitized » dans la télémétrie, pour voir un pic après une publication.
  3. Écrire la procédure de restauration d'un joueur (`ListVersionsAsync`, `GetVersionAsync`, réécriture). Elle n'existe que pour la courbe B (`docs/TechnicalArchitecture.md:1136`). L'historique Roblox garde environ une version par heure pendant 30 jours.

**SAV-05 · Le verrou entre deux serveurs n'a jamais été prouvé**
- Où : `PlayerDataService.luau:325-362` et `:682-695`. La logique est écrite directement dans les transformations : aucune spec ne peut l'appeler. En Studio le verrou ne bloque jamais (`JobId` vide, `:342-351`). Le test sur deux serveurs réels (G-02 de `qa-pret-lancement-2026-12-10.md`) est « non exécuté ».
- Risque : la garantie la plus importante de la sauvegarde repose sur une lecture de code.
- Correctif : (Lead) sortir les trois décisions (prendre, écrire, libérer) dans un module pur, par exemple `Utilities/SessionLock`, sans changer le comportement ; (QA) spec TU-1 ; (créateur + Studio Director) test TM-1 sur MET_Sandbox.

### S3

| N° | Où | Risque | Correctif proposé |
|---|---|---|---|
| SAV-06 | `RobuxShopService.luau:436-447` | Boutique éteinte après coup, ou produit retiré de la Config : un reçu déjà payé n'est jamais accordé. | Décision du Studio Director : le drapeau coupe la vente, pas la livraison d'un reçu payé. |
| SAV-07 | `PlayerData.luau:1595`, `:1600` | `cents` et `reputation` partent tels quels. Un NaN ferait échouer toutes les sauvegardes de la session (non observé, `EconomyRules.IsValidAmount` protège l'argent). | Dernier contrôle « nombre fini » dans `Encode`, avec anomalie journalisée. |
| SAV-08 | `Monetization.luau:119`, `PlayerData.luau:199-200`, `RobuxShopRules.luau:10-11` | Historique de 4 reçus, alors qu'un commentaire dit 32 et qu'un autre dit qu'un reçu accordé n'est jamais renvoyé (faux si la réponse se perd). Suffisant pour un pack unique. | Passer à 20 ou plus avant tout produit achetable plusieurs fois ; corriger les deux commentaires. |
| SAV-09 | `PlayerDataService.luau:329-337`, `:632-636` | Enregistrement illisible : le joueur est expulsé à chaque connexion, sans procédure de dépannage. Aucune perte. | Même procédure que SAV-04 point 3. |
| SAV-10 | `PlayerDataService.luau:113` | Après un serveur planté, jusqu'à 10 minutes sans pouvoir jouer (déjà noté m2). | À revoir avec SAV-02 : la durée du verrou est aussi le temps laissé aux nouveaux essais. |
| SAV-11 | `tests/integration/check_field_ownership.py` | Mon outil échoue avec 6 faux positifs (tables locales `gift.cents`, `entry.level`, etc.). Il ne garde plus rien. | À corriger par moi dans un passage séparé (liste blanche). |

Déjà signalés, toujours ouverts (`qa-pret-lancement-2026-12-10.md`, `qa-multijoueur-2026-12-10.md`) : B1 place de production absente ; M1 pas de retour à une version au schéma plus ancien ; m1 jusqu'à 120 s de recettes perdues sur un plantage ; m3 bascule Studio en mémoire sur toute erreur contenant « 403 » ; B3 Studio et la place de test partagent `MET_PlayerData_DEV`, et Studio ignore le verrou.

## 3. Tests à faire

**Unitaires (specs à écrire après les correctifs, dans RunAll)**
- TU-1 `SessionLock.spec` (SAV-05) : verrou étranger récent = refus ; verrou de plus de 10 min = pris ; même `JobId` = pris ; même transformation rejouée = même résultat ; écriture avec un autre `sessionId` = verrou perdu, rien écrit ; libération rejouée après un succès non confirmé.
- TU-2 `RobuxShop.spec` (SAV-01) : profil absent puis chargé pendant l'attente = accordé une fois ; joueur parti pendant l'attente = `NotProcessedYet`, rien d'écrit. Le cycle complet : vert, correctif retiré = rouge, correctif remis = vert.
- TU-3 `RobuxShop.spec` (SAV-03) : événement « acheté » avec possession « non » = pass non accordé.
- TU-4 `PlayerData.spec` (SAV-07) : `Encode` avec `cents` ou `reputation` non finis.
- TU-5 (SAV-02) : règle « instantané gardé au départ » : réessai, puis écriture et libération ensemble.

**En Play (Studio, store `_DEV`, à lancer par le Studio Director)**
- TP-1 `MET_Debug RobuxReceipt` deux fois avec le même `PurchaseId` : « Saved » puis « Duplicate », argent versé une fois.
- TP-2 Demande au Lead : une commande Studio qui fait échouer les écritures. Avec elle : reçu = `SaveFailed`, puis écritures rétablies = accordé une fois ; départ pendant l'échec = écrit plus tard (SAV-02).
- TP-3 Arrêt du Play joueur présent : lecture brute de la clé, sans `session`, `lastLogoutAt` à l'heure de l'arrêt.
- TP-4 Demande au Lead : une commande Studio qui présente un reçu à la prochaine arrivée, avant le chargement (SAV-01).

**Sur MET_Sandbox publiée, deux vrais serveurs (action manuelle du créateur)**
- TM-1 (G-02) Changer de serveur en moins de 10 s, et « Jouer seul » : rien de perdu ni doublé. Preuve : lignes `[PlayerData]` des deux consoles.
- TM-2 Serveur planté simulé : poser à la main un verrou d'un `JobId` inventé sur sa clé `_DEV` (procédure de `tests/manual/JALON1_TESTS.md`), puis se connecter : refus pendant 10 minutes, puis chargement.
- TM-3 « Arrêter tous les serveurs » joueur présent, puis retour : rien de perdu.
- TM-4 Quand un produit de test existera (accord du créateur) : achat, puis coupure réseau avant la livraison, puis retour.

## 4. Ce qui est déjà solide (lu, non exécuté)

| Scénario demandé | Constat | Où |
|---|---|---|
| 1. Déconnexion brutale | Toute écriture est un `UpdateAsync` fait par le serveur : pas de sauvegarde à moitié écrite. Sauvegarde au départ, sous 10 s après une action, et toutes les 120 s. Aucun service n'a besoin d'écrire au moment du départ. | `PlayerDataService.luau:654-717`, `:752-787`, `:827-839` |
| 2. Arrêt du serveur | `BindToClose` : tous les joueurs en parallèle, 25 s au plus, chargements en cours compris. Une seule écriture à la fois par joueur, la libération passe en priorité, une erreur ne bloque pas la file. | `:789-803`, `:721-750` |
| 3. Deux serveurs | Verrou posé dans la même écriture que la lecture. Chaque écriture vérifie le `sessionId`, sinon elle est abandonnée et le joueur expulsé. Une session vivante n'est jamais prise à distance. Une écriture réussie sans réponse puis rejouée donne le même résultat. | `:325-362`, `:682-708`, `SessionRelease.luau:107-125` |
| 4. Échec DataStore | `pcall`, 4 essais avec attente croissante, attente du budget. Échec de chargement : expulsion sans écriture. Profil plus récent que le serveur : refusé. Instantané entièrement copié avant l'envoi. 24 Ko au pire, limite Roblox de 4 Mo. | `:245-297`, `PlayerData.luau:1069-1103`, `:1580-1646` |
| 5. Achats Robux | `ProcessReceipt` défini une seule fois. Reçu et contenu inscrits dans le même pas, puis sauvegarde ; `PurchaseGranted` seulement si elle réussit. Même reçu représenté : jamais recrédité. Joueur absent ou profil absent : `NotProcessedYet`. Pass : possession lue chez Roblox, essais sans fin. | `RobuxShopService.luau:435-491`, `:790` ; `RobuxShopRules.luau:143-177` ; `RobuxPasses.luau:79-127` |
| 6. Hors ligne, cadeau du jour | État consommé et argent versé dans le même pas, donc dans le même instantané. Un plantage avant l'écriture relit l'ancien état et l'ancien solde ensemble. | `OfflineService.luau:102-137`, `DailyGiftService.luau:111-166` |
| 7. DEV / production | Les 3 seuls accès DataStore de `src/` suivent la même règle : Studio = toujours `_DEV`, place inconnue = aucun store. Les stores Roblox sont propres à chaque expérience. | `PlayerDataService.luau:997-1035`, `SerialService.luau:147-166`, `LeaderboardService.luau:233-262` |

## 5. Vérifications réellement faites

- Lecture complète de `PlayerDataService`, `RobuxShopService`, `RobuxPasses`, `RobuxShopRules`, `SessionRelease`, `OfflineService`, `OfflineRules`, `DailyGiftService`, `Deployment`, `Monetization`, `Limits`, `Lifecycle`, `Signal`, `FeatureGate` ; lecture partielle de `PlayerData` (migrations, assainissement, codage), `EconomyService` (crédit), `SerialService`, `LeaderboardService`, `SoloService`, et des gestionnaires de départ de 10 services.
- Recherche de tous les accès `GetDataStore`, `GetOrderedDataStore` et `ProcessReceipt =` dans `src/` : 3 accès DataStore, 1 seule affectation de `ProcessReceipt`.
- `py -3 -I tests/integration/check_field_ownership.py` : code de sortie 1, 6 écritures signalées, toutes des faux positifs après lecture (SAV-11).
- `git diff --stat d3d9aa9 HEAD` sur les fichiers audités : aucun changement.
- **Non fait** : RunAll, Play, test sur place publiée, lecture de la documentation Roblox (SAV-01 et SAV-03 en dépendent). Coffres, arène et détail du cadeau du jour : hors périmètre, relus par l'autre agent QA.
